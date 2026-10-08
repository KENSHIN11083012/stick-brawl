class_name SpawnManager
extends Node
## Unico sitio que crea y libera stickmen. El host decide cuando aparece y desaparece cada jugador
## y lo anuncia con eventos; cada proceso crea un Stickman simulado para sus jugadores y un titere
## para los de los demas. En partida local todos son simulados.
##
## Cada aparicion de un jugador es una "vida" con su numero: los mensajes que hablen de una vida
## anterior se descartan. Reaparecer = desaparecer y aparecer con la vida siguiente.
##
## Quien simula a un jugador puede pedir otra vida para el (request_respawn: se salio del nivel). El
## host comprueba que el jugador es de quien lo pide y que habla de su vida actual, y avisa con
## respawn_requested; donde reaparece lo decide quien lleve las reglas (RoundFlow).

signal player_spawned(player_id: int, node: Node2D)
signal player_despawned(player_id: int)
## (Host) El dueno de un jugador pide otra vida para el y la peticion es valida.
signal respawn_requested(player_id: int)

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const NO_LIFE: int = -1

var _nodes: Dictionary[int, Node2D] = { }
var _life_ids: Dictionary[int, int] = { }
var _next_life: Dictionary[int, int] = { }
var _inputs: Dictionary[int, PlayerInput] = { }
## Vida por la que este proceso ya pidio reaparecer, por jugador: no se repite mientras no cambie.
var _respawn_asked: Dictionary[int, int] = { }
## (Host) Peticiones de reaparicion rechazadas: jugador ajeno, fuera de juego o de otra vida.
var _rejected_respawns: int = 0

@onready var _players_root: Node = get_node("../World/Players")


func _ready() -> void:
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.session_ended.connect(_on_session_ended)
	PlayerRegistry.player_removed.connect(_on_player_removed)
	MatchState.phase_changed.connect(_on_phase_changed)


## Entrada que usara el stickman de un jugador local cuando aparezca (y si ya existe, desde ahora).
func set_player_input(player_id: int, input: PlayerInput) -> void:
	_inputs[player_id] = input
	var stickman: Stickman = get_stickman(player_id)
	if stickman != null:
		stickman.input = input


## (Host) Hace aparecer a un jugador con la cadera en `hip_position`. Si ya estaba, empieza otra vida.
func host_spawn_player(player_id: int, hip_position: Vector2) -> void:
	if not NetManager.is_host() or not PlayerRegistry.is_joined(player_id):
		return
	if _nodes.has(player_id):
		host_despawn_player(player_id)
	var life_id: int = _next_life.get(player_id, 0)
	_next_life[player_id] = (life_id + 1) % 256
	NetManager.broadcast_event(
		Protocol.Event.SPAWN_PLAYER,
		Protocol.encode_spawn_player(player_id, life_id, hip_position),
	)


## (Host) Hace desaparecer a un jugador.
func host_despawn_player(player_id: int) -> void:
	if not NetManager.is_host() or not _nodes.has(player_id):
		return
	NetManager.broadcast_event(
		Protocol.Event.DESPAWN_PLAYER,
		Protocol.encode_player_ref(player_id, _life_ids[player_id]),
	)


## Pide al host otra vida para un jugador de este proceso (se salio del nivel, tecla de prueba). La
## respuesta llega como una aparicion nueva. Pedirlo otra vez por la misma vida no hace nada.
func request_respawn(player_id: int) -> void:
	var life_id: int = get_life_id(player_id)
	if life_id == NO_LIFE or not PlayerRegistry.is_local(player_id):
		return
	if _respawn_asked.get(player_id, NO_LIFE) == life_id:
		return
	_respawn_asked[player_id] = life_id
	NetManager.send_request(
		Protocol.Request.RESPAWN,
		Protocol.encode_player_ref(player_id, life_id),
	)


## (Host) Peticiones de reaparicion que no se atendieron.
func get_rejected_respawn_count() -> int:
	return _rejected_respawns


## Nodo del jugador (Stickman o StickmanPuppet), o null si no esta en juego.
func get_player_node(player_id: int) -> Node2D:
	return _nodes.get(player_id)


## Stickman simulado del jugador, o null si no esta en juego o es un titere.
func get_stickman(player_id: int) -> Stickman:
	return _nodes.get(player_id) as Stickman


## Vida actual del jugador, o NO_LIFE si no esta en juego.
func get_life_id(player_id: int) -> int:
	return _life_ids.get(player_id, NO_LIFE)


## Centro de la cadera del jugador (simulado o titere), o cero si no esta en juego.
func get_player_center(player_id: int) -> Vector2:
	var node: Node2D = _nodes.get(player_id)
	if node is Stickman:
		return (node as Stickman).get_center()
	if node is StickmanPuppet:
		return (node as StickmanPuppet).get_center()
	return Vector2.ZERO


func get_spawned_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array(_nodes.keys())
	ids.sort()
	return ids


## Nombres de los nodos de jugador, ordenados: iguales en todos los peers si estan de acuerdo.
func describe() -> String:
	var names: PackedStringArray = PackedStringArray()
	for player_id: int in get_spawned_ids():
		names.append(String(_nodes[player_id].name))
	return " ".join(names)


## Libera a todos los jugadores (fin de sesion, cambio de ronda, vuelta al lobby). Con `keep_lives`
## la cuenta de vidas de cada jugador sigue donde estaba: entre rondas de una misma sesion, para que
## un snapshot atrasado de la ronda anterior no pueda pasar por uno de la nueva.
func clear_world(keep_lives: bool = false) -> void:
	for player_id: int in get_spawned_ids():
		_remove(player_id)
	if not keep_lives:
		_next_life.clear()
	_respawn_asked.clear()


## (Host) Solo el dueno de un jugador puede pedir otra vida para el, y solo para la vida actual: una
## peticion repetida o que llega cuando ya reaparecio no vale. Se rechaza sin tratarlo como error.
func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.RESPAWN:
		return
	var target: Protocol.PlayerRef = Protocol.decode_player_ref(data)
	var valid: bool = (
		target.valid and PlayerRegistry.get_owner_peer(target.player_id) == sender
		and _nodes.has(target.player_id) and get_life_id(target.player_id) == target.life_id
	)
	if valid:
		respawn_requested.emit(target.player_id)
	else:
		_rejected_respawns += 1
		NetManager.send_event_to(sender, Protocol.Event.DENIED, PackedByteArray([kind & 0xFF]))


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind == Protocol.Event.SPAWN_PLAYER:
		var spawn: Protocol.SpawnPlayer = Protocol.decode_spawn_player(data)
		if spawn.valid and PlayerRegistry.is_joined(spawn.player_id):
			_create(spawn.player_id, spawn.life_id, spawn.hip_position)
	elif kind == Protocol.Event.DESPAWN_PLAYER:
		var target: Protocol.PlayerRef = Protocol.decode_player_ref(data)
		if target.valid and get_life_id(target.player_id) == target.life_id:
			_remove(target.player_id)


func _create(player_id: int, life_id: int, hip_position: Vector2) -> void:
	if _nodes.has(player_id):
		_remove(player_id)
	var color: Color = PlayerRegistry.get_color(player_id)
	var node: Node2D = null
	if PlayerRegistry.is_local(player_id):
		var stickman: Stickman = Stickman.create(CONFIG, player_id, hip_position, color)
		stickman.input = _inputs.get(player_id)
		# Sus hurtbox dicen de que vida son: un golpe propuesto contra una vida anterior no vale.
		stickman.life_id = life_id
		node = stickman
	else:
		var other: StickmanPuppet = StickmanPuppet.create(CONFIG, player_id, hip_position, color)
		other.life_id = life_id
		node = other
	node.name = "P%d_L%d" % [player_id, life_id]
	# Solo indica quien simula este jugador; ningun mensaje depende de ello.
	node.set_multiplayer_authority(PlayerRegistry.get_owner_peer(player_id))
	_players_root.add_child(node)
	_nodes[player_id] = node
	_life_ids[player_id] = life_id
	_respawn_asked.erase(player_id)
	player_spawned.emit(player_id, node)


func _remove(player_id: int) -> void:
	var node: Node2D = _nodes.get(player_id)
	if node == null:
		return
	_nodes.erase(player_id)
	_life_ids.erase(player_id)
	# Se saca del arbol ya (para que su nombre quede libre) y se libera al final del frame.
	_players_root.remove_child(node)
	node.queue_free()
	player_despawned.emit(player_id)


## Un jugador dejo la partida: el host lo hace desaparecer; su entrada ya no hace falta.
func _on_player_removed(player_id: int) -> void:
	_inputs.erase(player_id)
	_respawn_asked.erase(player_id)
	if NetManager.is_host():
		host_despawn_player(player_id)
	else:
		_remove(player_id)


## (Host) Un peer nuevo no vio las apariciones anteriores: se le envian solo a el, donde esta cada uno.
## El registro le llega antes (PlayerRegistry se conecto primero a la misma senal).
func _on_peer_joined(peer_id: int) -> void:
	for player_id: int in get_spawned_ids():
		NetManager.send_event_to(
			peer_id,
			Protocol.Event.SPAWN_PLAYER,
			Protocol.encode_spawn_player(
				player_id,
				_life_ids[player_id],
				get_player_center(player_id),
			),
		)


func _on_session_ended(_reason: StringName) -> void:
	clear_world()


## Al cargar el nivel de una ronda y al volver al lobby el mundo se queda sin jugadores, en cada
## proceso por su cuenta (no hay un evento de desaparicion por jugador). Los de la ronda aparecen
## despues, con los eventos del host.
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		clear_world(true)
