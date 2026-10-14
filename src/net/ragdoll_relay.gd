class_name RagdollRelay
extends Node
## Unico camino de los snapshots. Cada proceso envia 30 veces por segundo la pose de los stickmen
## que simula; el host reenvia a cada cliente los de los demas; quien recibe se los da al titere
## correspondiente. En partida local no se envia nada.
##
## Paquete: u8 n + n snapshots de 74 bytes (RagdollCodec). Cliente -> host: sus jugadores. Host ->
## cliente: los jugadores que no son de ese cliente (los propios del host, y los de otro cliente en
## cuanto llegan).
##
## Un cliente recien conectado no envia ni acepta snapshots hasta tener el reloj de red sincronizado
## (NetClock.is_synced, medio segundo): la hora de un snapshot solo vale si los dos lados miden con
## el mismo reloj, y el retraso de cada titere se calcula con ella.

## Un snapshot cada 4 ticks de fisica = 30 por segundo.
const SEND_INTERVAL_TICKS: int = 4
const TICK_MS: float = 1000.0 / 120.0
## Si la hora por ticks se aleja mas que esto de la hora de red, salta a ella; si no, se acerca poco a poco.
const CLOCK_SNAP_MS: float = 50.0
const CLOCK_PULL: float = 0.02

var packets_sent: int = 0
var packets_received: int = 0
var snapshots_applied: int = 0
## Paquetes con tamano o cuenta imposibles.
var rejected_malformed: int = 0
## Snapshots de un jugador que no es de quien lo envia.
var rejected_owner: int = 0
## Snapshots de una vida que no es la actual.
var rejected_life: int = 0
## Snapshots de un jugador que aqui todavia no ha aparecido: se adelantaron al evento de aparicion,
## que viaja por otro canal. Con mala red pasa y no es un error; se tiran igual.
var rejected_unspawned: int = 0
## Paquetes que llegaron a un cliente que aun no tenia el reloj de red sincronizado: se tiran enteros.
var rejected_unsynced: int = 0
## Solo para pruebas: este proceso deja de enviar snapshots de sus jugadores sin desconectarse (como
## un PC colgado a medias). Lo que recibe lo sigue atendiendo y reenviando.
var debug_mute_send: bool = false

var _drivers: Dictionary[int, PuppetDriver] = { }
var _clock_frame: int = -1
var _clock_ms: float = 0.0

@onready var _spawner: SpawnManager = get_node("../SpawnManager") as SpawnManager


func _ready() -> void:
	NetManager.state_received.connect(receive)
	_spawner.player_spawned.connect(_on_player_spawned)
	_spawner.player_despawned.connect(_on_player_despawned)


func _physics_process(_delta: float) -> void:
	var time_ms: float = get_tick_time_ms()
	if not NetManager.is_online() or Engine.get_physics_frames() % SEND_INTERVAL_TICKS != 0:
		return
	if not NetManager.clock.is_synced() or debug_mute_send:
		return
	var own: Array[PackedByteArray] = []
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman != null:
			var life_id: int = _spawner.get_life_id(player_id)
			var snapshot: RagdollCodec.Snapshot = RagdollCodec.capture(
				stickman,
				life_id,
				roundi(time_ms),
			)
			# La invencibilidad no es cosa del stickman: la decide el host (MatchState) y viaja en la
			# marca del snapshot, para que los demas la vean a la vez que la pose.
			if MatchState.is_invincible(player_id, NetManager.now_ms()):
				snapshot.flags |= RagdollCodec.Flag.INVINCIBLE
			own.append(RagdollCodec.encode(snapshot))
	if own.is_empty():
		return
	var packet: PackedByteArray = RagdollCodec.encode_packet(own)
	if NetManager.mode == NetManager.Mode.CLIENT:
		NetManager.send_state_to_host(packet)
		packets_sent += 1
	else:
		for peer_id: int in NetManager.get_peers():
			NetManager.send_state_to_peer(peer_id, packet)
			packets_sent += 1


## Hora de red del tick de fisica actual (ms). Avanza exactamente 1/120 s por tick y sigue de lejos a
## NetManager.now_ms(): los snapshots salen con horas regulares aunque un frame se retrase. Da lo
## mismo a todo el que pregunte dentro del mismo tick.
func get_tick_time_ms() -> float:
	var frame: int = Engine.get_physics_frames()
	if frame == _clock_frame:
		return _clock_ms
	_clock_ms += (frame - _clock_frame) * TICK_MS
	_clock_frame = frame
	var error: float = NetManager.now_ms() - _clock_ms
	if absf(error) > CLOCK_SNAP_MS:
		_clock_ms += error
	else:
		_clock_ms += error * CLOCK_PULL
	return _clock_ms


## Conductor del titere de un jugador, o null si ese jugador no es un titere aqui.
func get_driver(player_id: int) -> PuppetDriver:
	return _drivers.get(player_id)


## Procesa un paquete de snapshots de `sender`. Un cliente solo los recibe del host; el host comprueba
## que cada jugador sea de quien lo envia y reenvia los validos a los demas clientes.
func receive(sender: int, data: PackedByteArray) -> void:
	# Por el mismo canal viaja el estado de las armas sueltas (WeaponAuthority) y el de las cajas
	# fisicas (BoxAuthority).
	if (
		not data.is_empty()
		and (data[0] == Protocol.STATE_PACKET_WEAPONS or data[0] == Protocol.STATE_PACKET_BOXES)
	):
		return
	packets_received += 1
	if not NetManager.clock.is_synced():
		rejected_unsynced += 1
		return
	var count: int = RagdollCodec.get_packet_count(data)
	if count == 0:
		rejected_malformed += 1
		return
	var accepted: Array[PackedByteArray] = []
	for index: int in count:
		var offset: int = 1 + index * RagdollCodec.SIZE
		var snapshot: RagdollCodec.Snapshot = RagdollCodec.decode(data, offset)
		if not snapshot.valid:
			rejected_malformed += 1
			continue
		var owner_peer: int = PlayerRegistry.get_owner_peer(snapshot.player_id)
		var from_owner: bool = NetManager.mode == NetManager.Mode.CLIENT or owner_peer == sender
		if owner_peer == 0 or PlayerRegistry.is_local(snapshot.player_id) or not from_owner:
			rejected_owner += 1
			continue
		var current_life: int = _spawner.get_life_id(snapshot.player_id)
		if current_life == SpawnManager.NO_LIFE:
			rejected_unspawned += 1
			continue
		if current_life != snapshot.life_id:
			rejected_life += 1
			continue
		accepted.append(data.slice(offset, offset + RagdollCodec.SIZE))
		var driver: PuppetDriver = _drivers.get(snapshot.player_id)
		if driver != null and driver.push(snapshot):
			snapshots_applied += 1
	if NetManager.mode != NetManager.Mode.HOSTING or accepted.is_empty():
		return
	var packet: PackedByteArray = RagdollCodec.encode_packet(accepted)
	for peer_id: int in NetManager.get_peers():
		if peer_id != sender:
			NetManager.send_state_to_peer(peer_id, packet)
			packets_sent += 1


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	if node is StickmanPuppet:
		_drivers[player_id] = PuppetDriver.attach(node as StickmanPuppet)


func _on_player_despawned(player_id: int) -> void:
	_drivers.erase(player_id)
