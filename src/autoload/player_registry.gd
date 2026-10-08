extends Node
## Quien juega la partida: 4 slots, uno por player_id (0-3). Solo el host cambia la tabla y la difunde
## entera en cada cambio; todos (el host incluido) la aplican al recibirla. Las altas solo se
## atienden en el lobby (MatchState): con la partida en marcha se rechazan. Las bajas, siempre.
##
## Un mismo peer puede aportar varios jugadores locales. Son tres identificadores distintos:
##   player_id   0-3, lo asigna el host; es el que viaja en todos los mensajes del juego
##   peer_id     de que proceso es ese jugador (1 = host o partida local)
##   local_index que jugador local es dentro de su peer; cada peer lo enlaza con un dispositivo

signal changed
signal player_added(player_id: int)
signal player_removed(player_id: int)
## El host rechazo una peticion de este peer (sin hueco, jugador ajeno...).
signal request_denied(request_kind: int)

const NO_PLAYER: int = -1
## Color de cada color_id: amarillo, rojo, verde, azul.
const COLORS: Array[Color] = [
	Color(1.0, 0.85, 0.2),
	Color(0.95, 0.3, 0.25),
	Color(0.35, 0.85, 0.4),
	Color(0.3, 0.6, 1.0),
]

var _slots: Array[Protocol.PlayerSlot] = []


func _ready() -> void:
	_slots = _make_empty_table()
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.peer_left.connect(host_remove_peer)
	NetManager.session_ended.connect(_on_session_ended)

# --- Peticiones (las puede hacer cualquier peer; decide el host) ---


## Pide un hueco para un jugador local de este peer. La respuesta llega como player_added o request_denied.
func request_add_player(local_index: int, color_preference: int = 0) -> void:
	NetManager.send_request(
		Protocol.Request.ADD_PLAYER,
		Protocol.encode_add_player(local_index, color_preference),
	)


## Pide quitar a un jugador propio.
func request_remove_player(player_id: int) -> void:
	NetManager.send_request(Protocol.Request.REMOVE_PLAYER, Protocol.encode_player_ref(player_id))

# --- Host ---


## (Host) Da de alta un jugador del peer indicado. Devuelve su player_id, o NO_PLAYER si no hay hueco
## o ese peer ya tiene un jugador con ese indice local.
func host_add_player(peer_id: int, local_index: int, color_preference: int) -> int:
	if not NetManager.is_host() or find_player(peer_id, local_index) != NO_PLAYER:
		return NO_PLAYER
	var player_id: int = _find_free_slot()
	if player_id == NO_PLAYER:
		return NO_PLAYER
	var table: Array[Protocol.PlayerSlot] = _copy_table()
	table[player_id].joined = true
	table[player_id].peer_id = peer_id
	table[player_id].local_index = local_index
	table[player_id].color_id = _find_free_color(color_preference)
	_broadcast(table)
	return player_id


## (Host) Da de baja a un jugador.
func host_remove_player(player_id: int) -> void:
	if not NetManager.is_host() or not is_joined(player_id):
		return
	var table: Array[Protocol.PlayerSlot] = _copy_table()
	table[player_id] = Protocol.PlayerSlot.new()
	_broadcast(table)


## (Host) Da de baja a todos los jugadores de un peer (se desconecto).
func host_remove_peer(peer_id: int) -> void:
	if not NetManager.is_host():
		return
	var table: Array[Protocol.PlayerSlot] = _copy_table()
	var removed: bool = false
	for player_id: int in Protocol.MAX_PLAYERS:
		if table[player_id].joined and table[player_id].peer_id == peer_id:
			table[player_id] = Protocol.PlayerSlot.new()
			removed = true
	if removed:
		_broadcast(table)


## (Host) Vacia la tabla.
func host_clear() -> void:
	if NetManager.is_host() and get_player_count() > 0:
		_broadcast(_make_empty_table())

# --- Consultas ---


func is_joined(player_id: int) -> bool:
	return player_id >= 0 and player_id < Protocol.MAX_PLAYERS and _slots[player_id].joined


func get_player_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	for player_id: int in Protocol.MAX_PLAYERS:
		if _slots[player_id].joined:
			ids.append(player_id)
	return ids


func get_player_count() -> int:
	return get_player_ids().size()


## Verdadero si ese jugador lo controla este proceso (y por tanto lo simula el).
func is_local(player_id: int) -> bool:
	return is_joined(player_id) and _slots[player_id].peer_id == NetManager.get_local_peer_id()


func get_local_player_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array()
	for player_id: int in get_player_ids():
		if is_local(player_id):
			ids.append(player_id)
	return ids


## Peer dueno del jugador, o 0 si el slot esta vacio.
func get_owner_peer(player_id: int) -> int:
	return _slots[player_id].peer_id if is_joined(player_id) else 0


func get_local_index(player_id: int) -> int:
	return _slots[player_id].local_index if is_joined(player_id) else NO_PLAYER


func get_color_id(player_id: int) -> int:
	return _slots[player_id].color_id if is_joined(player_id) else 0


func get_color(player_id: int) -> Color:
	return COLORS[get_color_id(player_id)]


## player_id del jugador con ese indice local en ese peer, o NO_PLAYER.
func find_player(peer_id: int, local_index: int) -> int:
	for player_id: int in Protocol.MAX_PLAYERS:
		var slot: Protocol.PlayerSlot = _slots[player_id]
		if slot.joined and slot.peer_id == peer_id and slot.local_index == local_index:
			return player_id
	return NO_PLAYER


## Texto de la tabla, igual en todos los peers si estan de acuerdo (para volcados y comparaciones).
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in Protocol.MAX_PLAYERS:
		var slot: Protocol.PlayerSlot = _slots[player_id]
		if slot.joined:
			parts.append(
				"%d:p%d/%d/c%d" % [player_id, slot.peer_id, slot.local_index, slot.color_id]
			)
		else:
			parts.append("%d:-" % player_id)
	return " ".join(parts)

# --- Mensajes ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind == Protocol.Request.ADD_PLAYER:
		var request: Protocol.AddPlayer = Protocol.decode_add_player(data)
		# Solo se entra en el lobby: con la partida en marcha el alta se rechaza.
		var added: bool = request.valid and MatchState.is_in_lobby()
		if added:
			added = host_add_player(sender, request.local_index, request.color_preference) != NO_PLAYER
		if not added:
			_deny(sender, kind)
	elif kind == Protocol.Request.REMOVE_PLAYER:
		var target: Protocol.PlayerRef = Protocol.decode_player_ref(data)
		# Solo el dueno puede quitar a su jugador.
		if (
			target.valid and is_joined(target.player_id)
			and _slots[target.player_id].peer_id == sender
		):
			host_remove_player(target.player_id)
		else:
			_deny(sender, kind)


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind == Protocol.Event.REGISTRY:
		var table: Array[Protocol.PlayerSlot] = Protocol.decode_registry(data)
		if table.size() == Protocol.MAX_PLAYERS:
			_apply(table)
	elif kind == Protocol.Event.DENIED and data.size() == 1:
		request_denied.emit(data[0])


## (Host) Un peer nuevo recibe la tabla actual solo para el: los eventos anteriores no le llegaron.
func _on_peer_joined(peer_id: int) -> void:
	NetManager.send_event_to(peer_id, Protocol.Event.REGISTRY, Protocol.encode_registry(_slots))


func _on_session_ended(_reason: StringName) -> void:
	_apply(_make_empty_table())


func _deny(peer_id: int, request_kind: int) -> void:
	NetManager.send_event_to(peer_id, Protocol.Event.DENIED, PackedByteArray([request_kind & 0xFF]))


func _broadcast(table: Array[Protocol.PlayerSlot]) -> void:
	NetManager.broadcast_event(Protocol.Event.REGISTRY, Protocol.encode_registry(table))


## Sustituye la tabla y avisa de quien entro y quien salio. Si un slot cambia de dueno cuenta como
## salida y entrada.
func _apply(table: Array[Protocol.PlayerSlot]) -> void:
	var previous: Array[Protocol.PlayerSlot] = _slots
	_slots = table
	for player_id: int in Protocol.MAX_PLAYERS:
		var before: Protocol.PlayerSlot = previous[player_id]
		var after: Protocol.PlayerSlot = table[player_id]
		var same_owner: bool = (
			before.peer_id == after.peer_id and before.local_index == after.local_index
		)
		if before.joined and (not after.joined or not same_owner):
			player_removed.emit(player_id)
		if after.joined and (not before.joined or not same_owner):
			player_added.emit(player_id)
	changed.emit()


func _find_free_slot() -> int:
	for player_id: int in Protocol.MAX_PLAYERS:
		if not _slots[player_id].joined:
			return player_id
	return NO_PLAYER


## El color pedido si esta libre; si no, el siguiente libre.
func _find_free_color(preference: int) -> int:
	for offset: int in Protocol.MAX_PLAYERS:
		var color_id: int = (preference + offset) % Protocol.MAX_PLAYERS
		var taken: bool = false
		for slot: Protocol.PlayerSlot in _slots:
			taken = taken or (slot.joined and slot.color_id == color_id)
		if not taken:
			return color_id
	return 0


func _copy_table() -> Array[Protocol.PlayerSlot]:
	var copy: Array[Protocol.PlayerSlot] = []
	for slot: Protocol.PlayerSlot in _slots:
		copy.append(slot.duplicate())
	return copy


func _make_empty_table() -> Array[Protocol.PlayerSlot]:
	var table: Array[Protocol.PlayerSlot] = []
	for player_id: int in Protocol.MAX_PLAYERS:
		table.append(Protocol.PlayerSlot.new())
	return table
