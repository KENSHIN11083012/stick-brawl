class_name BoxAuthority
extends Node
## Las cajas fisicas (MechBoxes), de punta a punta. Nodo hijo de TrapAuthority, que es quien tiene
## las piezas del nivel. El host es el dueno de la verdad, como con las armas sueltas:
##
##   - (host) simula las cajas en un mundo de fisica APARTE (su propio espacio, World2D sin
##     ventana) donde solo estan las cajas y la geometria fija del nivel: las cajas caen, se apilan,
##     chocan entre ellas y vuelcan, pero los cuerpos de los jugadores no las tocan. En el mundo del
##     juego cada caja es un cuerpo cinematico (MechBoxes) que copia, tick a tick, la pose de su caja
##     simulada. Asi el host y los clientes tratan igual a las cajas: para un jugador son un suelo
##     que se mueve (se viaja encima y se cae con ellas), nunca algo que empujar con el cuerpo;
##   - (host) una caja quieta esta congelada (no gasta fisica ni tiembla). Se despierta cuando le
##     llega un golpe, una bala o una explosion, cuando una caja que se mueve deprisa la toca y
##     cuando desaparece una caja que tocaba. Una caja despierta que lleva REST_TICKS ticks casi
##     sin moverse se congela otra vez y el host lo anuncia con su pose exacta (evento BOX_REST);
##   - (host) mientras alguna caja esta despierta, envia por el canal de estado (no fiable) la pose
##     de las despiertas cada STATE_INTERVAL_TICKS ticks. Nada mas: las quietas no gastan red;
##   - (los demas) dibujan y mueven cada caja con la pose de hace un momento, mezclando las dos que
##     la rodean (LooseWeapon.Track, como las armas sueltas), y la dejan en su pose exacta cuando
##     llega el BOX_REST;
##   - (quien maneja al que pega) si el ataque en curso de uno de sus stickmen toca una caja, avisa
##     al host (peticion BOX_STRIKE); el host lo valida (como las cajas rompibles) y le da a la caja
##     una velocidad en la direccion del golpe, en el punto donde la toca (asi una torre vuelca);
##   - (host) las explosiones (ProjectileAuthority) y las balas (WeaponAuthority) avisan aqui a
##     traves de TrapAuthority (host_notice_blast, host_notice_bullet);
##   - (host) una caja que sale de la zona de muerte deja de existir (evento BOX_GONE).
##
## Al cargar el nivel cada proceso crea las cajas quietas donde dice el mapa, sin mensajes. Nadie
## entra a mitad de partida, asi que no hace falta enviar nada a quien llega.

## Motivos por los que el host descarta un aviso de golpe a una caja, en el orden en que se miran.
enum Discard {
	MALFORMED,
	PHASE,
	NOT_OWNER,
	LIFE,
	UNKNOWN_ATTACK,
	## Esa caja no existe (o ya no) en el nivel cargado.
	UNKNOWN_BOX,
	DUPLICATE,
	COOLDOWN,
	DISTANCE,
}

## Una caja se quedo quieta: llego su pose definitiva (en todos los procesos).
signal box_rested(box_id: int)
## Una caja dejo de existir (en todos los procesos).
signal box_gone(box_id: int)
## (Host) Se acepto un golpe a una caja.
signal box_struck(box_id: int, player_id: int)

const DISCARD_NAMES: PackedStringArray = [
	"MALFORMED",
	"PHASE",
	"NOT_OWNER",
	"LIFE",
	"UNKNOWN_ATTACK",
	"UNKNOWN_BOX",
	"DUPLICATE",
	"COOLDOWN",
	"DISTANCE",
]
const NO_DISCARD: int = -1
## Cajas por nivel como mucho (su numero viaja en un byte; un paquete de estado con todas cabe de
## sobra en Protocol.MAX_UNRELIABLE_BYTES).
const MAX_BOXES: int = 64
## Peso de una caja de 64 x 64 con densidad 1. Solo cuenta entre cajas.
const BASE_MASS: float = 10.0
const BASE_AREA: float = 64.0 * 64.0
## Freno de las cajas simuladas (1/s): sin el, una caja empujada resbala y gira demasiado.
const LINEAR_DAMP: float = 0.2
const ANGULAR_DAMP: float = 1.5
## Estado de las cajas que se mueven: cada 8 ticks de fisica = 15 veces por segundo (como las armas).
const STATE_INTERVAL_TICKS: int = 8
## Lo que se suma a la edad de cada paquete para el retraso con que se dibujan (ver WeaponAuthority).
const STATE_AGE_EXTRA_MS: int = 34
## Una caja que se despierta en un cliente arranca desde su pose quieta este rato antes del primer
## estado que llega (un intervalo de envio): asi no se adelanta a la del host.
const WAKE_LEAD_MS: int = 67
## (Cliente) La hora que se ensena avanza un tick de fisica exacto por tick y se acerca a la pedida
## esta fraccion de la diferencia por tick: por detras, como mucho RENDER_MAX_CORRECTION de un tick mas
## deprisa; por delante (el retraso acaba de subir), puede frenar hasta pararse, nunca retroceder (si
## no, ensenaria horas de las que aun no hay datos y la caja seguiria una caida inventada). La pedida sale
## del reloj de red en ms enteros: seguirla tal cual hacia avanzar la hora 7-10 ms por tick (en vez de
## 8.33), la velocidad de la caja saltaba un 25 % de un tick a otro y quien iba subido a una caja que
## cae en su propio PC se despegaba poco a poco (medido: 45-72 px; en el host, 22).
const RENDER_CATCH_UP: float = 0.1
const RENDER_MAX_CORRECTION: float = 0.05
## Por debajo de esta velocidad (px/s) y de este giro (rad/s) una caja cuenta como quieta, y los
## ticks seguidos que tiene que estarlo para congelarla (0.2 s).
const REST_SPEED: float = 6.0
const REST_SPIN: float = 0.15
const REST_TICKS: int = 24
## Una caja que va mas deprisa que esto (px/s, contando lo que barren sus esquinas al girar)
## despierta a las congeladas que toca (a menos de WAKE_MARGIN px).
const WAKE_SPEED: float = 25.0
const WAKE_MARGIN: float = 3.0
## Lo que sube (en unidades del vector unitario) el empuje de un golpe y el de una explosion.
const HIT_LIFT: float = 0.25
const BLAST_LIFT: float = 0.5
## Una bala acaba "en" una caja si su punto final queda a menos de esto (px): el tirador ve las
## cajas con algo de retraso.
const BULLET_REACH: float = 24.0
## Holgura al comparar con lo que ve el host (px), la de las trampas.
const REACH_MARGIN: float = 250.0
const COOLDOWN_TOLERANCE_MS: int = 100
const SEQ_HALF: int = 0x8000
const STRIKE_BYTES: int = 22
const REST_BYTES: int = 17
const GONE_BYTES: int = 1
const STATE_HEADER_BYTES: int = 4
const STATE_ENTRY_BYTES: int = 7
const STATE_COUNT_MASK: int = 0x7F
## b7 del byte de la cuenta: alguna de estas cajas choco desde el paquete anterior (su caida ya no se
## puede seguir: el cliente mezcla en linea recta). Sin el, entre dos poses se sigue la caida libre,
## como con las armas sueltas: medido, una caja que cae con alguien encima en un cliente iba a
## tirones (en linea recta por tramos) y el jugador perdia el pie 56 ticks.
const STATE_FLAG_CONTACT: int = 0x80
## Cambio brusco de velocidad en un tick (px/s), descontada la gravedad: un choque (como las armas).
const KINK_SPEED: float = 150.0

## Avisos de golpe enviados por este proceso.
var strikes_sent: int = 0
## (Host) Avisos aceptados, empujones dados (golpes, balas y explosiones) y despertares.
var strikes_accepted: int = 0
var pushes: int = 0
var wakes: int = 0
## (Host) Paquetes de estado enviados (uno por cliente y turno) y poses que llevaban.
var state_packets_sent: int = 0
var state_entries_sent: int = 0
## (Cliente) Paquetes recibidos, poses aplicadas y paquetes que no valian.
var state_packets_received: int = 0
var state_entries_applied: int = 0
var state_packets_malformed: int = 0
## Reposos que han llegado a este proceso, en orden: "caja:x:y:giro" (decimas de px y de grado).
var rest_log: PackedStringArray = PackedStringArray()
## Cajas que dejaron de existir, en orden.
var gone_log: PackedStringArray = PackedStringArray()
## Lo que tarda el trabajo de este nodo en cada tick (us): el ultimo y la suma con su cuenta.
var step_usec: int = 0
var step_usec_total: int = 0
var step_count: int = 0
## Cajas despiertas (o moviendose, en los clientes) en el ultimo tick y lo mas que llego a haber.
var awake_count: int = 0
var awake_peak: int = 0

var _traps: TrapAuthority = null
var _spawner: SpawnManager = null
var _pieces: Array[MechBoxes] = []
## Las cajas del nivel por su numero, y la pieza de cada una.
var _boxes: Array[MechBoxes.Box] = []
var _owners: Array[MechBoxes] = []
var _discards: PackedInt32Array = PackedInt32Array()
var _marks: Dictionary[int, int] = { }
var _last: Dictionary[int, CrateAuthority.Accepted] = { }
## Ultima pose definitiva anunciada de cada caja (las que se han movido alguna vez).
var _rest_poses: Dictionary[int, Transform2D] = { }
## (Host) El mundo de la simulacion y lo que hay en el.
var _world: World2D = null
var _rids: Array[RID] = []
## (Host) Empujones a la espera del tick siguiente: una caja que se acaba de despertar no es aun un
## cuerpo que se mueve para el motor hasta el paso siguiente. Caja -> [velocidad, punto].
var _pending: Dictionary[int, Array] = { }
## (Cliente) Retraso con que se dibujan las cajas que se mueven y hora que se esta ensenando.
var _delay: InterpDelay = InterpDelay.new()
var _render_ms: float = 0.0
var _render_started: bool = false
var _gravity: float = 980.0


## Crea el nodo. `traps`: quien tiene las piezas del nivel; `spawn_manager`: los jugadores.
static func create(traps: TrapAuthority, spawn_manager: SpawnManager) -> BoxAuthority:
	var authority: BoxAuthority = BoxAuthority.new()
	authority.name = "BoxAuthority"
	authority._traps = traps
	authority._spawner = spawn_manager
	return authority


## Peso de una caja de ese tamano y densidad.
static func get_mass_of(size: Vector2, density: float) -> float:
	return BASE_MASS * density * size.x * size.y / BASE_AREA


func _ready() -> void:
	_gravity = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	_discards.resize(Discard.size())
	_traps.traps_loaded.connect(_on_traps_loaded)
	_traps.traps_cleared.connect(_on_traps_cleared)
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.state_received.connect(_on_state)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(delta: float) -> void:
	if _boxes.is_empty():
		return
	var started: int = Time.get_ticks_usec()
	if _world != null:
		_host_step(delta)
	elif NetManager.mode == NetManager.Mode.CLIENT:
		_mirror_step(delta)
	_settle_solidity()
	if MatchState.phase == MatchState.Phase.PLAYING:
		watch_own_attacks()
	step_usec = Time.get_ticks_usec() - started
	step_usec_total += step_usec
	step_count += 1

# --- Consultas ---


## Cajas del nivel cargado (las que existen y las que ya no), por su numero.
func get_box_count() -> int:
	return _boxes.size()


## La caja con ese numero, o null.
func get_box(box_id: int) -> MechBoxes.Box:
	return _boxes[box_id] if box_id >= 0 and box_id < _boxes.size() else null


## La pieza de la caja con ese numero, o null.
func get_piece_of(box_id: int) -> MechBoxes:
	return _owners[box_id] if box_id >= 0 and box_id < _owners.size() else null


func get_pieces() -> Array[MechBoxes]:
	return _pieces


## Centro de la caja en este proceso (lo que se ensena y se pisa).
func get_box_center(box_id: int) -> Vector2:
	var box: MechBoxes.Box = get_box(box_id)
	return box.last_xf.origin if box != null else Vector2.INF


## Verdadero si la caja esta quieta en este proceso (congelada en el host; con su pose definitiva
## ya ensenada en los demas).
func is_box_resting(box_id: int) -> bool:
	var box: MechBoxes.Box = get_box(box_id)
	return box != null and (box.gone or box.resting)


## Verdadero si el host ya anuncio algun reposo de esa caja (se movio alguna vez y se paro).
func has_rested(box_id: int) -> bool:
	return _rest_poses.has(box_id)


## Verdadero si todas las cajas estan quietas en este proceso.
func are_all_resting() -> bool:
	for box: MechBoxes.Box in _boxes:
		if not box.gone and not box.resting:
			return false
	return true


## Lo mas que se aparta (px) una caja de este proceso de su ultima pose definitiva anunciada por el
## host (o, si nunca se ha movido, de donde empezo). Con todo quieto debe ser 0 en todos los
## procesos: es la tolerancia entre procesos.
func get_rest_error() -> float:
	var worst: float = 0.0
	for box: MechBoxes.Box in _boxes:
		if box.gone:
			continue
		var wanted: Transform2D = _rest_poses.get(
			box.box_id,
			Transform2D(0.0, box.home.get_center()),
		)
		worst = maxf(worst, box.last_xf.origin.distance_to(wanted.origin))
		var corner: float = box.size.length() * 0.5
		worst = maxf(
			worst,
			absf(angle_difference(box.last_xf.get_rotation(), wanted.get_rotation())) * corner,
		)
	return worst


## Las poses de todas las cajas, pieza a pieza (MechBoxes.describe_at), separadas por "|".
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for piece: MechBoxes in _pieces:
		parts.append(piece.describe_at(0))
	return "|".join(parts)


## (Host) Lo que se ha descartado, en texto: "DUPLICATE:1 DISTANCE:2".
func describe_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in _discards.size():
		if _discards[reason] > 0:
			parts.append("%s:%d" % [DISCARD_NAMES[reason], _discards[reason]])
	return " ".join(parts)

# --- Los mensajes ---


## Aviso de golpe a una caja, 22 bytes: jugador (u8), su vida (u8), numero de la caja (u8), id del
## ataque (u8), numero de ataque (u16), donde toca (f32 x, f32 y) y hacia donde va el golpe (f32 x,
## f32 y).
static func encode_strike(strike: Strike) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(strike.player_id & 0xFF)
	buffer.put_u8(strike.life_id & 0xFF)
	buffer.put_u8(strike.box_id & 0xFF)
	buffer.put_u8(strike.attack_id & 0xFF)
	buffer.put_u16(strike.attack_seq & Protocol.MAX_SEQ_16)
	buffer.put_float(strike.point.x)
	buffer.put_float(strike.point.y)
	buffer.put_float(strike.direction.x)
	buffer.put_float(strike.direction.y)
	return buffer.data_array


## Datos malformados (tamano, jugador o caja imposibles, numero de ataque 0, numeros no finitos o
## direccion nula) -> valid = false.
static func decode_strike(data: PackedByteArray) -> Strike:
	var strike: Strike = Strike.new()
	if data.size() != STRIKE_BYTES or data[0] >= Protocol.MAX_PLAYERS or data[2] >= MAX_BOXES:
		return strike
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	strike.player_id = buffer.get_u8()
	strike.life_id = buffer.get_u8()
	strike.box_id = buffer.get_u8()
	strike.attack_id = buffer.get_u8()
	strike.attack_seq = buffer.get_u16()
	strike.point = Vector2(buffer.get_float(), buffer.get_float())
	strike.direction = Vector2(buffer.get_float(), buffer.get_float())
	strike.valid = (
		strike.attack_seq > 0 and strike.point.is_finite()
		and strike.direction.is_finite() and strike.direction.length_squared() > 0.0001
	)
	return strike


## Una caja quieta, 17 bytes: numero (u8), hora de red (u32, ms) y su pose exacta (f32 x, f32 y,
## f32 giro en radianes).
static func encode_rest(box_id: int, time_ms: int, xf: Transform2D) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(box_id & 0xFF)
	buffer.put_u32(time_ms & 0xFFFFFFFF)
	buffer.put_float(xf.origin.x)
	buffer.put_float(xf.origin.y)
	buffer.put_float(xf.get_rotation())
	return buffer.data_array


static func decode_rest(data: PackedByteArray) -> Rest:
	var rest: Rest = Rest.new()
	if data.size() != REST_BYTES or data[0] >= MAX_BOXES:
		return rest
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	rest.box_id = buffer.get_u8()
	rest.time_ms = buffer.get_u32()
	var origin: Vector2 = Vector2(buffer.get_float(), buffer.get_float())
	var angle: float = buffer.get_float()
	rest.valid = origin.is_finite() and is_finite(angle)
	rest.xf = Transform2D(angle, origin)
	return rest


## Paquete del canal de estado con la pose de las cajas despiertas a la hora `time_ms`:
##   u8 marca (Protocol.STATE_PACKET_BOXES) | u16 hora de red (16 bits bajos) | u8 n |
##   n x (caja u8, s16 x, s16 y, s16 giro)
## Posicion en cuartos de pixel y giro en 1/32767 de media vuelta, como el snapshot del ragdoll.
static func encode_state(
	time_ms: int,
	ids: PackedInt32Array,
	poses: Array[Transform2D],
	contact: bool = true,
) -> PackedByteArray:
	var count: int = mini(ids.size(), MAX_BOXES)
	var data: PackedByteArray = PackedByteArray()
	data.resize(STATE_HEADER_BYTES + count * STATE_ENTRY_BYTES)
	data.encode_u8(0, Protocol.STATE_PACKET_BOXES)
	data.encode_u16(1, time_ms & RagdollCodec.TIME_MASK)
	data.encode_u8(3, count | (STATE_FLAG_CONTACT if contact else 0))
	for index: int in count:
		var at: int = STATE_HEADER_BYTES + index * STATE_ENTRY_BYTES
		var xf: Transform2D = poses[index]
		data.encode_u8(at, ids[index] & 0xFF)
		data.encode_s16(at + 1, _pack(xf.origin.x * RagdollCodec.POSITION_SCALE))
		data.encode_s16(at + 3, _pack(xf.origin.y * RagdollCodec.POSITION_SCALE))
		data.encode_s16(
			at + 5,
			_pack(wrapf(xf.get_rotation(), -PI, PI) * RagdollCodec.ROTATION_SCALE),
		)
	return data


static func is_state_packet(data: PackedByteArray) -> bool:
	return not data.is_empty() and data[0] == Protocol.STATE_PACKET_BOXES


## Paquete con un tamano que no cuadra o una caja imposible -> valid = false.
static func decode_state(data: PackedByteArray) -> State:
	var state: State = State.new()
	if data.size() < STATE_HEADER_BYTES or not is_state_packet(data):
		return state
	var count: int = data.decode_u8(3) & STATE_COUNT_MASK
	state.contact = data.decode_u8(3) & STATE_FLAG_CONTACT != 0
	if count > MAX_BOXES or data.size() != STATE_HEADER_BYTES + count * STATE_ENTRY_BYTES:
		return state
	state.time_ms = data.decode_u16(1)
	for index: int in count:
		var at: int = STATE_HEADER_BYTES + index * STATE_ENTRY_BYTES
		var box_id: int = data.decode_u8(at)
		if box_id >= MAX_BOXES:
			return state
		state.ids.append(box_id)
		state.poses.append(
			Transform2D(
				data.decode_s16(at + 5) / RagdollCodec.ROTATION_SCALE,
				Vector2(
					data.decode_s16(at + 1) / RagdollCodec.POSITION_SCALE,
					data.decode_s16(at + 3) / RagdollCodec.POSITION_SCALE,
				),
			)
		)
	state.valid = true
	return state


static func _pack(value: float) -> int:
	if not is_finite(value):
		return 0
	return clampi(roundi(value), -32768, 32767)

# --- Carga del nivel ---


func _on_traps_loaded(level: Level) -> void:
	_forget()
	for trap: Trap in _traps.get_traps():
		var piece: MechBoxes = trap as MechBoxes
		if piece == null:
			continue
		_pieces.append(piece)
		piece.first_box_id = _boxes.size()
		for box: MechBoxes.Box in piece.get_boxes():
			if _boxes.size() >= MAX_BOXES:
				# No cabe en los mensajes: esa caja no existe (lo dice tambien la revision del mapa).
				piece.remove_box(box)
				continue
			box.box_id = _boxes.size()
			_boxes.append(box)
			_owners.append(piece)
	if not _boxes.is_empty() and NetManager.is_host():
		_build_world(level)


func _on_traps_cleared() -> void:
	_forget()


func _forget() -> void:
	_free_world()
	_pieces.clear()
	_boxes.clear()
	_owners.clear()
	_marks.clear()
	_last.clear()
	_rest_poses.clear()
	_render_started = false
	awake_count = 0


## (Host) El mundo de la simulacion: la geometria fija del nivel (lo atravesable tambien es suelo
## para una caja) y una caja simulada por caja, congelada donde dice el mapa.
func _build_world(level: Level) -> void:
	_world = World2D.new()
	var space: RID = _world.space
	for rect: Rect2 in level.get_world_rects():
		var body: RID = PhysicsServer2D.body_create()
		PhysicsServer2D.body_set_mode(body, PhysicsServer2D.BODY_MODE_STATIC)
		_add_box_shape(body, rect.size)
		PhysicsServer2D.body_set_state(
			body,
			PhysicsServer2D.BODY_STATE_TRANSFORM,
			Transform2D(0.0, rect.get_center()),
		)
		PhysicsServer2D.body_set_collision_layer(body, 1)
		PhysicsServer2D.body_set_collision_mask(body, 0)
		PhysicsServer2D.body_set_space(body, space)
		_rids.append(body)
	for box: MechBoxes.Box in _boxes:
		var stack: MechStack = _owners[box.box_id].stack
		var body: RID = PhysicsServer2D.body_create()
		PhysicsServer2D.body_set_mode(body, PhysicsServer2D.BODY_MODE_STATIC)
		_add_box_shape(body, box.size)
		PhysicsServer2D.body_set_state(body, PhysicsServer2D.BODY_STATE_TRANSFORM, box.last_xf)
		PhysicsServer2D.body_set_collision_layer(body, 1)
		PhysicsServer2D.body_set_collision_mask(body, 1)
		PhysicsServer2D.body_set_param(body, PhysicsServer2D.BODY_PARAM_FRICTION, stack.friction)
		PhysicsServer2D.body_set_param(body, PhysicsServer2D.BODY_PARAM_BOUNCE, stack.bounce)
		PhysicsServer2D.body_set_continuous_collision_detection_mode(
			body,
			PhysicsServer2D.CCD_MODE_CAST_RAY,
		)
		PhysicsServer2D.body_set_space(body, space)
		box.sim = body
		box.resting = true
		_rids.append(body)


func _add_box_shape(body: RID, size: Vector2) -> void:
	var shape: RID = PhysicsServer2D.rectangle_shape_create()
	PhysicsServer2D.shape_set_data(shape, size * 0.5)
	PhysicsServer2D.body_add_shape(body, shape)
	_rids.append(shape)


func _free_world() -> void:
	_pending.clear()
	# Primero los cuerpos y despues las formas (se apuntaron en orden: forma antes que su cuerpo).
	for index: int in range(_rids.size() - 1, -1, -1):
		PhysicsServer2D.free_rid(_rids[index])
	_rids.clear()
	for box: MechBoxes.Box in _boxes:
		box.sim = RID()
	_world = null

# --- Host: la simulacion ---


func _host_step(delta: float) -> void:
	_apply_pending_pushes()
	var level: Level = _traps.get_level()
	var elapsed_ms: float = float(Trap.get_elapsed_ms())
	var moving: Array[MechBoxes.Box] = []
	var fast: Array[MechBoxes.Box] = []
	for box: MechBoxes.Box in _boxes:
		if box.gone or box.resting:
			continue
		var xf: Transform2D = PhysicsServer2D.body_get_state(
			box.sim,
			PhysicsServer2D.BODY_STATE_TRANSFORM,
		)
		if level != null and not level.blast_rect.has_point(xf.origin):
			_host_remove(box)
			continue
		var velocity: Vector2 = PhysicsServer2D.body_get_state(
			box.sim,
			PhysicsServer2D.BODY_STATE_LINEAR_VELOCITY,
		)
		var spin: float = PhysicsServer2D.body_get_state(
			box.sim,
			PhysicsServer2D.BODY_STATE_ANGULAR_VELOCITY,
		)
		_owners[box.box_id].move_box(box, xf, elapsed_ms, delta)
		var expected: Vector2 = box.last_velocity + Vector2(0.0, _gravity * delta)
		if (velocity - expected).length() > KINK_SPEED:
			box.kinked = true
		box.last_velocity = velocity
		var still: bool = velocity.length() < REST_SPEED and absf(spin) < REST_SPIN
		box.still_ticks = box.still_ticks + 1 if still else 0
		moving.append(box)
		if velocity.length() + absf(spin) * box.size.length() * 0.5 > WAKE_SPEED:
			fast.append(box)
	# Se congelan juntas: una caja quieta solo se congela si las despiertas que toca tambien lo estan
	# (si no, la siguiente que se moviera la volveria a despertar, y asi una y otra vez).
	var frozen: Array[MechBoxes.Box] = []
	for box: MechBoxes.Box in moving:
		if box.still_ticks >= REST_TICKS and _are_neighbours_still(box, moving):
			frozen.append(box)
	for box: MechBoxes.Box in frozen:
		_host_freeze(box)
		moving.erase(box)
	awake_count = moving.size()
	awake_peak = maxi(awake_peak, awake_count)
	for box: MechBoxes.Box in _boxes:
		if box.gone or not box.resting:
			continue
		for other: MechBoxes.Box in fast:
			if _are_touching(box, other):
				_host_wake_cluster(box)
				break
	_host_send_state(moving)


## Verdadero si todas las cajas despiertas que toca `box` llevan REST_TICKS quietas.
func _are_neighbours_still(box: MechBoxes.Box, awake: Array[MechBoxes.Box]) -> bool:
	for other: MechBoxes.Box in awake:
		if other != box and other.still_ticks < REST_TICKS and _are_touching(other, box):
			return false
	return true


## Verdadero si dos cajas estan a menos de WAKE_MARGIN px (con las cajas que envuelven a cada una).
func _are_touching(a: MechBoxes.Box, b: MechBoxes.Box) -> bool:
	var rect_a: Rect2 = a.last_xf * Rect2(-a.size * 0.5, a.size)
	var rect_b: Rect2 = b.last_xf * Rect2(-b.size * 0.5, b.size)
	return rect_a.grow(WAKE_MARGIN).intersects(rect_b)


## Las cajas quietas que esperan volver a ser solidas lo son en cuanto no hay nadie dentro.
func _settle_solidity() -> void:
	for box: MechBoxes.Box in _boxes:
		if not box.want_solid or box.gone:
			continue
		var piece: MechBoxes = _owners[box.box_id]
		if piece.has_stickman_inside(box):
			continue
		box.want_solid = false
		piece.set_box_solid(box, true)


## Una caja empieza a moverse: atravesable hasta que se quede quieta.
## Si un stickman de este proceso esta de pie encima, sigue solida (va subido: no hay nada que
## aplastar, y cambiarla de capa bajo sus pies lo hacia caer a traves de ella en los clientes).
func _set_moving(box: MechBoxes.Box) -> void:
	box.want_solid = false
	for node: Node in get_tree().get_nodes_in_group(Stickman.GROUP):
		var stickman: Stickman = node as Stickman
		if stickman != null and stickman.get_ground_surface() == box.surface:
			return
	_owners[box.box_id].set_box_solid(box, false)


## (Host) Despierta una caja congelada: vuelve a ser un cuerpo que cae y choca.
func _host_wake(box: MechBoxes.Box) -> void:
	if box.gone or not box.resting:
		return
	_set_moving(box)
	box.resting = false
	box.still_ticks = 0
	box.last_velocity = Vector2.ZERO
	box.kinked = false
	wakes += 1
	PhysicsServer2D.body_set_mode(box.sim, PhysicsServer2D.BODY_MODE_RIGID)
	PhysicsServer2D.body_set_param(box.sim, PhysicsServer2D.BODY_PARAM_MASS, box.mass)
	PhysicsServer2D.body_set_param(box.sim, PhysicsServer2D.BODY_PARAM_LINEAR_DAMP, LINEAR_DAMP)
	PhysicsServer2D.body_set_param(box.sim, PhysicsServer2D.BODY_PARAM_ANGULAR_DAMP, ANGULAR_DAMP)
	PhysicsServer2D.body_set_state(box.sim, PhysicsServer2D.BODY_STATE_SLEEPING, false)


## (Host) Despierta una caja y todas las congeladas que la tocan, y las que tocan a esas... (un
## monton entero). Una caja congelada es un cuerpo fijo: si quedara alguna tocando a otra que se
## mueve, la sujetaria (medido: una caja empujada a 600 px/s bajo una torre se paraba en 5 px).
func _host_wake_cluster(first: MechBoxes.Box) -> void:
	var queue: Array[MechBoxes.Box] = [first]
	_host_wake(first)
	while not queue.is_empty():
		var box: MechBoxes.Box = queue.pop_back()
		for other: MechBoxes.Box in _boxes:
			if other.gone or not other.resting or not _are_touching(other, box):
				continue
			_host_wake(other)
			queue.append(other)


## (Host) Congela una caja quieta donde esta y anuncia su pose exacta.
func _host_freeze(box: MechBoxes.Box) -> void:
	var xf: Transform2D = PhysicsServer2D.body_get_state(
		box.sim,
		PhysicsServer2D.BODY_STATE_TRANSFORM,
	)
	PhysicsServer2D.body_set_mode(box.sim, PhysicsServer2D.BODY_MODE_STATIC)
	box.resting = true
	box.still_ticks = 0
	var piece: MechBoxes = _owners[box.box_id]
	piece.move_box(box, xf, float(Trap.get_elapsed_ms()), 1.0 / Engine.physics_ticks_per_second)
	piece.stop_box(box)
	box.want_solid = true
	var relay: RagdollRelay = _get_relay()
	var time_ms: int = roundi(relay.get_tick_time_ms()) if relay != null else NetManager.now_ms()
	NetManager.broadcast_event(Protocol.Event.BOX_REST, encode_rest(box.box_id, time_ms, xf))


## (Host) La caja se salio del nivel: deja de existir en todos los procesos. Las que tocaba se
## despiertan (se quedaron sin apoyo).
func _host_remove(box: MechBoxes.Box) -> void:
	if box.gone:
		return
	for other: MechBoxes.Box in _boxes:
		if other != box and not other.gone and other.resting and _are_touching(other, box):
			_host_wake_cluster(other)
	PhysicsServer2D.body_set_space(box.sim, RID())
	box.resting = true
	_owners[box.box_id].remove_box(box)
	NetManager.broadcast_event(Protocol.Event.BOX_GONE, PackedByteArray([box.box_id & 0xFF]))


## (Host) Da a la caja una velocidad mas (`push`, px/s) aplicada en `point` (en el mundo): si no
## es su centro, ademas gira. La despierta a ella y a las que toca (las de encima, sobre todo: si
## siguieran congeladas la sujetarian), y el empujon se da en el tick siguiente.
func host_push_box(box_id: int, push: Vector2, point: Vector2) -> void:
	var box: MechBoxes.Box = get_box(box_id)
	if _world == null or box == null or box.gone or not push.is_finite():
		return
	_host_wake_cluster(box)
	var clamped: Vector2 = push.limit_length(MechStack.MAX_PUSH_SPEED)
	var waiting: Array = _pending.get(box_id, [Vector2.ZERO, point])
	var total: Vector2 = waiting[0]
	_pending[box_id] = [total + clamped, point]
	pushes += 1


## (Host) Los empujones pendientes, ya con las cajas despiertas para el motor.
func _apply_pending_pushes() -> void:
	if _pending.is_empty():
		return
	for box_id: int in _pending:
		var box: MechBoxes.Box = get_box(box_id)
		if box == null or box.gone:
			continue
		var push: Vector2 = _pending[box_id][0]
		var point: Vector2 = _pending[box_id][1]
		# El punto, dentro de la caja tal como esta en la simulacion.
		var xf: Transform2D = PhysicsServer2D.body_get_state(
			box.sim,
			PhysicsServer2D.BODY_STATE_TRANSFORM,
		)
		var local: Vector2 = (xf.affine_inverse() * point).clamp(-box.size * 0.5, box.size * 0.5)
		PhysicsServer2D.body_apply_impulse(box.sim, push * box.mass, xf.basis_xform(local))
		box.still_ticks = 0
	_pending.clear()


## (Host, pruebas) Despierta una caja sin empujarla.
func host_wake_box(box_id: int) -> void:
	var box: MechBoxes.Box = get_box(box_id)
	if _world != null and box != null:
		_host_wake_cluster(box)


## (Host, pruebas) Quita una caja como si se hubiera salido del nivel.
func host_remove_box(box_id: int) -> void:
	var box: MechBoxes.Box = get_box(box_id)
	if _world != null and box != null:
		_host_remove(box)


## (Host) Una explosion con el centro en `center` y ese radio: cada caja dentro sale alejandose del
## centro (y algo hacia arriba) con una velocidad que baja en linea recta hasta el borde.
func host_notice_blast(center: Vector2, radius: float) -> void:
	if _world == null or radius <= 0.0 or not center.is_finite():
		return
	for box: MechBoxes.Box in _boxes:
		if box.gone:
			continue
		var piece: MechBoxes = _owners[box.box_id]
		var gap: float = piece.get_box_gap(box, center)
		if gap > radius:
			continue
		var factor: float = 1.0 - gap / radius
		var away: Vector2 = box.last_xf.origin - center
		if away.length() < 1.0:
			away = Vector2.UP
		var direction: Vector2 = (away.normalized() + Vector2(0.0, -BLAST_LIFT)).normalized()
		# En el punto de la caja mas cercano al centro: asi la explosion tambien la hace girar.
		var near: Vector2 = box.last_xf * (
			box.last_xf.affine_inverse() * center
		).clamp(-box.size * 0.5, box.size * 0.5)
		host_push_box(box.box_id, direction * piece.stack.blast_speed * factor, near)


## (Host) Una bala de `from` a `to` con ese dano: si acaba en una caja, la empuja hacia donde iba.
func host_notice_bullet(from: Vector2, to: Vector2, damage: float) -> void:
	if _world == null or not from.is_finite() or not to.is_finite():
		return
	var best: MechBoxes.Box = null
	var best_gap: float = BULLET_REACH
	for box: MechBoxes.Box in _boxes:
		if box.gone:
			continue
		var gap: float = _owners[box.box_id].get_box_gap(box, to)
		if gap <= best_gap:
			best = box
			best_gap = gap
	if best == null:
		return
	var direction: Vector2 = (to - from).normalized()
	host_push_box(best.box_id, direction * damage * _owners[best.box_id].stack.bullet_speed, to)


## (Host) Envia a cada cliente la pose de las cajas despiertas: en su turno.
func _host_send_state(moving: Array[MechBoxes.Box]) -> void:
	if NetManager.mode != NetManager.Mode.HOSTING or moving.is_empty():
		return
	if Engine.get_physics_frames() % STATE_INTERVAL_TICKS != 0:
		return
	var peers: PackedInt32Array = NetManager.get_peers()
	if peers.is_empty():
		return
	var ids: PackedInt32Array = PackedInt32Array()
	var poses: Array[Transform2D] = []
	var contact: bool = false
	for box: MechBoxes.Box in moving:
		ids.append(box.box_id)
		poses.append(box.last_xf)
		contact = contact or box.kinked
		box.kinked = false
	var relay: RagdollRelay = _get_relay()
	var time_ms: int = roundi(relay.get_tick_time_ms()) if relay != null else NetManager.now_ms()
	var packet: PackedByteArray = encode_state(time_ms, ids, poses, contact)
	for peer_id: int in peers:
		NetManager.send_state_to_peer(peer_id, packet)
		state_packets_sent += 1
	state_entries_sent += ids.size()


func _get_relay() -> RagdollRelay:
	return get_node_or_null("../../RagdollRelay") as RagdollRelay

# --- Los demas: lo que llega del host ---


func _on_state(_sender: int, data: PackedByteArray) -> void:
	if not is_state_packet(data):
		return
	state_packets_received += 1
	if NetManager.mode != NetManager.Mode.CLIENT or not NetManager.clock.is_synced():
		return
	var state: State = decode_state(data)
	if not state.valid:
		state_packets_malformed += 1
		return
	var now_ms: int = NetManager.now_ms()
	var time_ms: int = now_ms + RagdollCodec.time_diff_ms(state.time_ms, now_ms)
	_delay.add_sample(now_ms - time_ms + STATE_AGE_EXTRA_MS, Time.get_ticks_msec())
	for index: int in state.ids.size():
		var box: MechBoxes.Box = get_box(state.ids[index])
		if box == null or box.gone:
			continue
		var xf: Transform2D = state.poses[index]
		if box.rest_ms >= 0 and time_ms <= box.rest_ms:
			# De antes de quedarse quieta: ya no vale.
			continue
		if box.track == null or box.rest_ms >= 0:
			# Se despierta: arranca desde donde estaba quieta, un intervalo antes de esta pose.
			box.track = LooseWeapon.Track.new()
			box.track.push(
				time_ms - WAKE_LEAD_MS,
				box.last_xf.origin,
				box.last_xf.get_rotation(),
				false,
			)
			box.rest_ms = -1
			box.resting = false
			_set_moving(box)
		box.track.push(time_ms, xf.origin, xf.get_rotation(), state.contact)
		state_entries_applied += 1


## (Cliente) Mueve cada caja que se mueve a la pose de la hora que se ensena.
func _mirror_step(delta: float) -> void:
	var wanted_ms: float = NetManager.now_ms() - _delay.advance(Time.get_ticks_msec())
	_render_ms = next_render_ms(_render_ms, wanted_ms, delta * 1000.0) if _render_started else wanted_ms
	_render_started = true
	var pose_ms: float = _render_ms - MatchState.start_time_ms
	var count: int = 0
	for box: MechBoxes.Box in _boxes:
		if box.gone or box.resting or box.track == null:
			continue
		count += 1
		var sample: LooseWeapon.Sample = sample_between(box.track, _render_ms)
		var piece: MechBoxes = _owners[box.box_id]
		piece.move_box(box, Transform2D(sample.angle, sample.center), pose_ms, delta)
		if sample.final:
			box.resting = true
			piece.stop_box(box)
			box.want_solid = true
	awake_count = count
	awake_peak = maxi(awake_peak, awake_count)


## (Cliente) La hora que se ensena tras un tick de `tick_ms`: avanza el tick entero y se acerca a la
## pedida poco a poco (ver RENDER_CATCH_UP). Nunca retrocede; si el reloj de red salta lejos, la sigue.
static func next_render_ms(shown_ms: float, wanted_ms: float, tick_ms: float) -> float:
	if absf(wanted_ms - shown_ms) > PuppetDriver.CLOCK_JUMP_MS:
		return wanted_ms
	var faster: float = tick_ms * RENDER_MAX_CORRECTION
	var correction: float = clampf(
		(wanted_ms - shown_ms - tick_ms) * RENDER_CATCH_UP,
		-tick_ms,
		faster,
	)
	return shown_ms + tick_ms + correction


## (Cliente) La pose de la caja a una hora con fraccion de ms (el historial va en ms enteros).
static func sample_between(track: LooseWeapon.Track, render_ms: float) -> LooseWeapon.Sample:
	var whole: int = floori(render_ms)
	var sample: LooseWeapon.Sample = track.sample(whole)
	var weight: float = render_ms - whole
	if sample.final or weight <= 0.0:
		return sample
	var after: LooseWeapon.Sample = track.sample(whole + 1)
	sample.center = sample.center.lerp(after.center, weight)
	sample.angle = lerp_angle(sample.angle, after.angle, weight)
	return sample


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind == Protocol.Event.BOX_REST:
		_apply_rest(decode_rest(data))
	elif kind == Protocol.Event.BOX_GONE:
		var box: MechBoxes.Box = get_box(data[0]) if data.size() == GONE_BYTES else null
		if box == null:
			return
		gone_log.append(str(box.box_id))
		_owners[box.box_id].remove_box(box)
		box_gone.emit(box.box_id)


func _apply_rest(rest: Rest) -> void:
	var box: MechBoxes.Box = get_box(rest.box_id) if rest.valid else null
	if box == null or box.gone:
		return
	rest_log.append(
		"%d:%d:%d:%d"
		% [
			rest.box_id,
			roundi(rest.xf.origin.x * 10.0),
			roundi(rest.xf.origin.y * 10.0),
			roundi(rad_to_deg(rest.xf.get_rotation()) * 10.0),
		],
	)
	_rest_poses[rest.box_id] = rest.xf
	if NetManager.is_host():
		box_rested.emit(rest.box_id)
		return
	box.rest_ms = rest.time_ms
	if box.track == null:
		box.track = LooseWeapon.Track.new()
	box.track.finish(rest.time_ms, rest.xf.origin, rest.xf.get_rotation())
	if box.resting:
		# Ya estaba quieta aqui (no llego ningun estado): se pone en su sitio ya.
		box.resting = false
		_set_moving(box)
	box_rested.emit(rest.box_id)

# --- Quien maneja al que pega: detectar y avisar ---


## Mira el ataque en curso de los stickmen de este proceso contra las cajas. Cada ataque avisa
## como mucho de una caja y una sola vez.
func watch_own_attacks() -> void:
	if _spawner == null:
		return
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var hitbox: Hitbox = stickman.get_hitbox()
		if not hitbox.is_active():
			continue
		var mark: int = (stickman.life_id << 16) | hitbox.attack_seq
		if _marks.get(player_id, -1) == mark:
			continue
		for box: MechBoxes.Box in _boxes:
			var piece: MechBoxes = _owners[box.box_id]
			if not piece.touches_capsule(
				box,
				hitbox.global_position,
				hitbox.direction,
				hitbox.get_reach(),
				hitbox.get_radius(),
			):
				continue
			_marks[player_id] = mark
			var strike: Strike = Strike.new()
			strike.valid = true
			strike.player_id = player_id
			strike.life_id = stickman.life_id
			strike.box_id = box.box_id
			strike.attack_id = hitbox.attack_id
			strike.attack_seq = hitbox.attack_seq
			strike.point = hitbox.global_position + hitbox.direction * hitbox.get_reach() * 0.5
			strike.direction = hitbox.direction
			send_strike(strike)
			break


## Envia un aviso al host. (Los escenarios lo usan tambien para enviar avisos falsos.)
func send_strike(strike: Strike) -> void:
	strikes_sent += 1
	NetManager.send_request(Protocol.Request.BOX_STRIKE, encode_strike(strike))

# --- Host: validar el golpe ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.BOX_STRIKE:
		return
	var strike: Strike = decode_strike(data)
	var now_ms: int = NetManager.now_ms()
	var reason: int = _find_discard_reason(sender, strike, now_ms)
	if reason != NO_DISCARD:
		_discards[reason] += 1
		return
	var attack: AttackData = ContentDB.get_attack(strike.attack_id)
	var accepted: CrateAuthority.Accepted = CrateAuthority.Accepted.new()
	accepted.life_id = strike.life_id
	accepted.attack_seq = strike.attack_seq
	accepted.time_ms = now_ms
	accepted.cooldown_ms = roundi(attack.get_cooldown_seconds() * 1000.0)
	_last[strike.player_id] = accepted
	strikes_accepted += 1
	var piece: MechBoxes = _owners[strike.box_id]
	var direction: Vector2 = (strike.direction.normalized() + Vector2(0.0, -HIT_LIFT)).normalized()
	host_push_box(strike.box_id, direction * attack.damage * piece.stack.hit_speed, strike.point)
	box_struck.emit(strike.box_id, strike.player_id)


func _find_discard_reason(sender: int, strike: Strike, now_ms: int) -> int:
	if not strike.valid:
		return Discard.MALFORMED
	if MatchState.phase != MatchState.Phase.PLAYING:
		return Discard.PHASE
	if PlayerRegistry.get_owner_peer(strike.player_id) != sender:
		return Discard.NOT_OWNER
	if _spawner == null or _spawner.get_life_id(strike.player_id) != strike.life_id:
		return Discard.LIFE
	var attack: AttackData = ContentDB.get_attack(strike.attack_id)
	if attack == null:
		return Discard.UNKNOWN_ATTACK
	var box: MechBoxes.Box = get_box(strike.box_id)
	if box == null or box.gone or _world == null:
		return Discard.UNKNOWN_BOX
	var last: CrateAuthority.Accepted = _last.get(strike.player_id)
	if last != null and last.life_id == strike.life_id:
		var ahead: int = (strike.attack_seq - last.attack_seq) & Protocol.MAX_SEQ_16
		if ahead == 0 or ahead >= SEQ_HALF:
			return Discard.DUPLICATE
		if now_ms - last.time_ms < last.cooldown_ms - COOLDOWN_TOLERANCE_MS:
			return Discard.COOLDOWN
	var center: Vector2 = _spawner.get_player_center(strike.player_id)
	if _owners[box.box_id].get_box_gap(box, center) > attack.reach + REACH_MARGIN:
		return Discard.DISTANCE
	return NO_DISCARD

# --- Limpieza ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_marks.clear()
		_last.clear()


func _on_session_changed(_what: Variant) -> void:
	_marks.clear()
	_last.clear()
	_discards.fill(0)
	strikes_sent = 0
	strikes_accepted = 0
	pushes = 0
	wakes = 0
	state_packets_sent = 0
	state_entries_sent = 0
	state_packets_received = 0
	state_entries_applied = 0
	state_packets_malformed = 0
	rest_log.clear()
	gone_log.clear()
	step_usec_total = 0
	step_count = 0
	awake_peak = 0
	_delay = InterpDelay.new()
	_render_started = false


## Aviso de que el ataque de un jugador toca una caja.
class Strike:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	var box_id: int = 0
	var attack_id: int = 0
	var attack_seq: int = 0
	## Donde la toca y hacia donde va el golpe (unitaria o casi).
	var point: Vector2 = Vector2.ZERO
	var direction: Vector2 = Vector2.RIGHT


## Una caja quieta, tal como la anuncia el host.
class Rest:
	var valid: bool = false
	var box_id: int = 0
	var time_ms: int = 0
	var xf: Transform2D = Transform2D.IDENTITY


## Un paquete de estado de las cajas.
class State:
	var valid: bool = false
	## 16 bits bajos de la hora de red.
	var time_ms: int = 0
	## Alguna de estas cajas choco desde el paquete anterior.
	var contact: bool = true
	var ids: PackedInt32Array = PackedInt32Array()
	var poses: Array[Transform2D] = []
