class_name PillarAuthority
extends Node
## Los pilares que se hunden (MechPillar), de punta a punta. Nodo hijo de TrapAuthority, que es
## quien tiene las trampas del nivel. Un pilar baja mientras hay alguien encima y sube cuando no:
## eso depende de donde estan los jugadores, asi que lo decide el host y no viaja ninguna peticion:
##
##   - (host) en cada tick de fisica, con la ronda en juego, mira si hay alguien de pie sobre cada
##     pilar: sus propios stickmen (lo dice su Balance) y los titeres de los demas (en el suelo y
##     con el pilar bajo la cadera). Cuando lo que ve lleva `load_delay_ms` (alguien encima) o
##     `release_delay_ms` (nadie) sin coincidir con lo que hace el pilar, difunde el cambio (evento
##     MECH_STATE, numerado) con el sentido nuevo, lo hundido que esta en ese instante y la hora;
##   - (todos, el host incluido) aplican el evento (MechPillar.apply_state) y lo apuntan en
##     `state_log`. Desde ahi cada proceso mueve su pilar con su reloj: baja o sube a velocidad
##     constante desde el punto que dice el evento.
##
## A un jugador de un cliente el host lo ve con el retraso de su titere (unos 100 ms): su pilar
## empieza a bajar ese rato mas tarde. Un pilar vuelve arriba al cargarse el nivel otra vez (la
## ronda siguiente): cada proceso crea los suyos, sin mensajes. Nadie entra a mitad de partida.

## Cambio el sentido de un pilar. En todos los procesos.
signal pillar_changed(trap_id: int, loaded: bool)

## Bytes del evento MECH_STATE.
const STATE_BYTES: int = 8
const FLAG_LOADED: int = 1
const DEPTH_TENTHS: float = 10.0
const NOT_PENDING: int = -1

## Cambios que han llegado a este proceso, en orden: "trampa:sentido:decimas de px@ms de ronda"
## (sentido: 1 baja, 0 sube).
var state_log: PackedStringArray = PackedStringArray()
## (Host) Cambios difundidos.
var changes_sent: int = 0

var _traps: TrapAuthority = null
var _spawner: SpawnManager = null
## (Host) Hora de red desde la que lo que se ve sobre cada pilar no coincide con lo que hace: clave,
## el numero de trampa.
var _pending_since: Dictionary[int, int] = { }


## Crea el nodo. `traps`: quien tiene las trampas del nivel; `spawn_manager`: los jugadores.
static func create(traps: TrapAuthority, spawn_manager: SpawnManager) -> PillarAuthority:
	var authority: PillarAuthority = PillarAuthority.new()
	authority.name = "PillarAuthority"
	authority._traps = traps
	authority._spawner = spawn_manager
	return authority


func _ready() -> void:
	NetManager.event_received.connect(_on_event)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(_delta: float) -> void:
	if NetManager.is_host() and MatchState.phase == MatchState.Phase.PLAYING:
		host_watch(NetManager.now_ms())

# --- Consultas ---


## Pilar con ese numero de trampa en el nivel cargado, o null si no existe o no es un pilar.
func get_pillar(trap_id: int) -> MechPillar:
	return _traps.get_trap(trap_id) as MechPillar if _traps != null else null


## Los pilares del nivel cargado, en orden de trampa.
func get_pillars() -> Array[MechPillar]:
	var pillars: Array[MechPillar] = []
	if _traps == null:
		return pillars
	for trap: Trap in _traps.get_traps():
		var pillar: MechPillar = trap as MechPillar
		if pillar != null:
			pillars.append(pillar)
	return pillars


## Verdadero si este proceso ve a algun jugador de pie sobre el pilar ahora mismo.
func is_someone_on(pillar: MechPillar) -> bool:
	if _spawner == null:
		return false
	var surface: MechSurface = pillar.get_surface()
	for player_id: int in _spawner.get_spawned_ids():
		var node: Node2D = _spawner.get_player_node(player_id)
		var stickman: Stickman = node as Stickman
		if stickman != null:
			if stickman.get_ground_surface() == surface:
				return true
			continue
		var puppet_node: StickmanPuppet = node as StickmanPuppet
		if puppet_node != null and puppet_node.has_flag(RagdollCodec.Flag.GROUNDED) \
				and surface.is_under(puppet_node.get_center()):
			return true
	return false

# --- El evento (MECH_STATE) ---


## Cambio de un pilar, 8 bytes: numero de la trampa (u8), marcas (u8: b0 = baja, hay alguien
## encima), lo hundido que esta en ese instante (u16, decimas de px) y la hora de red (u32, ms).
static func encode_state(trap_id: int, loaded: bool, depth: float, time_ms: int) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(trap_id & 0xFF)
	buffer.put_u8(FLAG_LOADED if loaded else 0)
	buffer.put_u16(clampi(roundi(depth * DEPTH_TENTHS), 0, 0xFFFF))
	buffer.put_u32(time_ms & 0xFFFFFFFF)
	return buffer.data_array


## Datos malformados (tamano, trampa 0, marca desconocida) -> valid = false.
static func decode_state(data: PackedByteArray) -> State:
	var state: State = State.new()
	if data.size() != STATE_BYTES or data[0] == 0 or data[1] > FLAG_LOADED:
		return state
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	state.valid = true
	state.trap_id = buffer.get_u8()
	state.loaded = buffer.get_u8() == FLAG_LOADED
	state.depth = buffer.get_u16() / DEPTH_TENTHS
	state.time_ms = buffer.get_u32()
	return state

# --- Host: decidir ---


## (Host) Mira cada pilar a la hora de red `now_ms` y difunde los cambios que tocan.
func host_watch(now_ms: int) -> void:
	for pillar: MechPillar in get_pillars():
		var wanted: bool = is_someone_on(pillar)
		if wanted == pillar.is_loaded():
			_pending_since.erase(pillar.trap_id)
			continue
		var since: int = _pending_since.get(pillar.trap_id, NOT_PENDING)
		if since == NOT_PENDING:
			_pending_since[pillar.trap_id] = now_ms
			since = now_ms
		var delay_ms: int = pillar.sink.load_delay_ms if wanted else pillar.sink.release_delay_ms
		if now_ms - since < delay_ms:
			continue
		_pending_since.erase(pillar.trap_id)
		changes_sent += 1
		var depth: float = pillar.get_depth_at(now_ms - MatchState.start_time_ms)
		NetManager.broadcast_event(
			Protocol.Event.MECH_STATE,
			encode_state(pillar.trap_id, wanted, depth, now_ms),
		)

# --- Todos ---


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Event.MECH_STATE:
		return
	var state: State = decode_state(data)
	var pillar: MechPillar = get_pillar(state.trap_id) if state.valid else null
	if pillar == null:
		return
	var from_ms: int = state.time_ms - MatchState.start_time_ms
	pillar.apply_state(state.loaded, state.depth, from_ms)
	state_log.append(
		"%d:%d:%d@%d"
		% [state.trap_id, int(state.loaded), roundi(state.depth * DEPTH_TENTHS), from_ms],
	)
	pillar_changed.emit(state.trap_id, state.loaded)

# --- Limpieza ---


## Al cargar una ronda y al volver al lobby lo que estaba pendiente ya no vale. (Los pilares los
## pone arriba del todo la carga del nivel.)
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_pending_since.clear()


func _on_session_changed(_what: Variant) -> void:
	_pending_since.clear()
	state_log.clear()
	changes_sent = 0


## Cambio de un pilar, tal como viaja.
class State:
	var valid: bool = false
	var trap_id: int = 0
	## Baja (hay alguien encima); si no, sube.
	var loaded: bool = false
	## Lo hundido que estaba (px) a la hora del cambio.
	var depth: float = 0.0
	## Hora de red del cambio (ms).
	var time_ms: int = 0
