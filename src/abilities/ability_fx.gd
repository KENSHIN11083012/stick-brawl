class_name AbilityFx
extends Node2D
## Lo que se ve y se oye de las habilidades. Nodo hijo de AbilityAuthority, de cada proceso. Solo
## adorno: no decide nada, no viaja nada por la red y no toca cuerpos ni entrada.
##
## De donde sale cada efecto:
##   - de un jugador de ESTE PC, en el mismo tick en que dispara (AbilityAuthority.ability_predicted),
##     sin esperar al host: el que pulsa lo ve y lo oye ya. Cuando despues llega el evento del host
##     no se repite (mismo jugador, numero de uso y tiempo). Si el host rechaza el uso, no pasa nada
##     mas: los demas nunca lo ven;
##   - de un jugador de OTRO PC, solo del evento del host (AbilityAuthority.ability_used), nunca de
##     adivinar por como se mueve su titere. Como al titere se le ve con retraso (100-300 ms), el
##     efecto espera a que el titere llegue a la hora del uso: asi sale pegado a lo que se ve, y no
##     antes. Si en REMOTE_WAIT_MAX_MS no llega (o no hay titere), sale igual.
##
## Efectos, pocos y sobrios (docs/ESTILO.md):
##   embestida   una estela corta de rayas del color del jugador mientras dura, y su sonido
##   blink       un anillo pequeno con un fogonazo flojo donde desaparece y otro donde aparece,
##               y su sonido
##   pisoton     unas rayas hacia arriba mientras cae; al aterrizar, un arco bajo que se abre a
##               ras de suelo hasta el alcance de la onda (dibujado aqui, por codigo), dos
##               bocanadas de polvo y su sonido
##   onda        tres arcos finos que se abren en cono hacia donde se apunto, hasta su alcance
##               (dibujados aqui), y su sonido
##
## Los contadores publicos son para las pruebas (cuentan igual sin pantalla ni audio).

## Ticks entre dos rafagas de la estela de la embestida.
const TRAIL_INTERVAL_TICKS: int = 3
## Lo mas que espera el efecto de un jugador de otro PC a que su titere llegue a la hora del uso.
const REMOTE_WAIT_MAX_MS: int = 400
## Ticks que se recuerda un efecto adelantado a la espera de su evento (2 s).
const PREDICTION_TICKS: int = 240
const VIEW_NODE: NodePath = ^"View"
const COUNT_DASH: StringName = &"dash"
## Rafagas de estela, de la embestida y de la caida del pisoton.
const COUNT_TRAIL: StringName = &"trail"
const COUNT_BLINK: StringName = &"blink"
const COUNT_STOMP: StringName = &"stomp"
const COUNT_STOMP_IMPACT: StringName = &"stomp_impact"
const COUNT_WAVE: StringName = &"wave"
## La onda de choque: lo que dura (s), a que parte del alcance llega cada uno de sus arcos, de
## que parte de su radio sale cada arco, su grosor (px) y su opacidad al nacer.
const CONE_SECONDS: float = 0.2
const CONE_ARCS: Array[float] = [0.45, 0.72, 1.0]
const CONE_START_RATIO: float = 0.3
const CONE_WIDTH: float = 2.5
const CONE_ALPHA: float = 0.8
const CONE_POINTS: int = 14
## De donde salen los arcos de la onda, respecto a la cadera (el centro del torso).
const CONE_OFFSET: Vector2 = Vector2(0.0, -16.0)
## Ticks entre dos rafagas de la estela de la caida del pisoton.
const DIVE_TRAIL_INTERVAL_TICKS: int = 4
## La onda del pisoton: lo que dura (s), de que radio parte (px), lo alto que es el arco
## respecto a su radio, su grosor (px) y su opacidad al nacer.
const RING_SECONDS: float = 0.26
const RING_START_RADIUS: float = 20.0
const RING_HEIGHT_RATIO: float = 0.3
const RING_WIDTH: float = 3.0
const RING_ALPHA: float = 0.85
const RING_POINTS: int = 28
## A que distancia del impacto salen las dos bocanadas de polvo (px).
const IMPACT_DUST_OFFSET: float = 34.0
## Por encima de la vista de los stickmen.
const Z_INDEX: int = 4
## Altura sobre la cadera a la que salen los destellos del blink (el centro del torso).
const TORSO_OFFSET: Vector2 = Vector2(0.0, -22.0)

## Efectos adelantados por un jugador de este proceso, y eventos que por eso no repitieron nada.
var predicted: int = 0
var deduped: int = 0
## De los efectos de jugadores de otro PC: ms desde la hora del uso hasta que empezo a verse aqui,
## y el retraso con el que se dibujaba su titere en ese momento. En orden.
var remote_show_late_ms: PackedInt32Array = PackedInt32Array()
var remote_show_delay_ms: PackedInt32Array = PackedInt32Array()

var _authority: AbilityAuthority = null
var _spawner: SpawnManager = null
var _sfx: SfxPlayer = null
var _relay: RagdollRelay = null
var _counts: Dictionary[StringName, int] = { }
## Efectos adelantados que esperan su evento: clave del uso -> tick en que se olvida.
var _predictions: Dictionary[int, int] = { }
## Efectos de otros PCs que esperan a su titere, y efectos en marcha.
var _waiting: Array[Show] = []
var _running: Array[Show] = []
## Formas que se estan dibujando (la onda del pisoton).
var _shapes: Array[Shape] = []


## Un efecto: el uso que lo causa y lo que le queda.
class Show:
	extends RefCounted

	var use: AbilityMessage = null
	var ability: Ability = null
	## Hora de red a la que llego a este proceso.
	var arrived_ms: int = 0
	var ticks_left: int = 0
	var elapsed_ticks: int = 0


## Una forma dibujada por codigo que se abre y se apaga.
class Shape:
	extends RefCounted

	## Verdadero: un cono hacia `direction` (la onda de choque). Falso: la onda del pisoton.
	var cone: bool = false
	var direction: Vector2 = Vector2.RIGHT
	var half_angle: float = 0.0
	var at: Vector2 = Vector2.ZERO
	var radius: float = 0.0
	var color: Color = Color.WHITE
	var age: float = 0.0
	var span: float = 0.2


static func create(authority: AbilityAuthority, spawner: SpawnManager) -> AbilityFx:
	var fx: AbilityFx = AbilityFx.new()
	fx.name = "AbilityFx"
	fx.z_index = Z_INDEX
	fx._authority = authority
	fx._spawner = spawner
	return fx


func _ready() -> void:
	_sfx = _authority.get_node_or_null("../SfxPlayer") as SfxPlayer
	if _sfx != null:
		AbilitySfx.register_all(_sfx)
	_relay = _authority.get_node_or_null("../RagdollRelay") as RagdollRelay
	_authority.ability_predicted.connect(_on_predicted)
	_authority.ability_used.connect(_on_used)
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(_delta: float) -> void:
	if not _predictions.is_empty():
		var now: int = Engine.get_physics_frames()
		for key: int in _predictions.keys():
			if now >= _predictions[key]:
				_predictions.erase(key)
	if not _waiting.is_empty():
		_step_waiting()
	if not _running.is_empty():
		_step_running()


func _process(delta: float) -> void:
	if _shapes.is_empty():
		return
	var alive: Array[Shape] = []
	for shape: Shape in _shapes:
		shape.age += delta
		if shape.age < shape.span:
			alive.append(shape)
	_shapes = alive
	queue_redraw()


func _draw() -> void:
	for shape: Shape in _shapes:
		if shape.cone:
			_draw_cone(shape)
		else:
			_draw_ring(shape)

# --- Consultas (pruebas) ---


## Veces que salio un efecto de ese tipo (COUNT_*).
func get_count(what: StringName) -> int:
	return _counts.get(what, 0)


## Formas que se estan dibujando ahora.
func get_shape_count() -> int:
	return _shapes.size()


## Efectos de otros PCs que aun esperan a su titere.
func get_waiting_count() -> int:
	return _waiting.size()


## Los efectos empezados, por tipo, en una linea igual en todos los procesos que vieron los mismos
## usos: "dash=2". (Las rafagas de cada estela no entran: dependen de los frames de cada proceso.)
func describe() -> String:
	return "dash=%d blink=%d stomp=%d/%d wave=%d" % [
		get_count(COUNT_DASH),
		get_count(COUNT_BLINK),
		get_count(COUNT_STOMP),
		get_count(COUNT_STOMP_IMPACT),
		get_count(COUNT_WAVE),
	]


## Lo que identifica un uso en el proceso del dueno y en el evento del host.
static func make_key(player_id: int, use_seq: int, stage: int) -> int:
	return (use_seq << 8) | ((stage & 0xF) << 4) | (player_id & 0xF)

# --- De donde salen ---


func _on_predicted(use: AbilityMessage) -> void:
	_predictions[make_key(use.player_id, use.use_seq, use.stage)] = (
		Engine.get_physics_frames() + PREDICTION_TICKS
	)
	predicted += 1
	_begin(_make_show(use))


func _on_used(use: AbilityMessage) -> void:
	if _predictions.erase(make_key(use.player_id, use.use_seq, use.stage)):
		deduped += 1
		return
	var show: Show = _make_show(use)
	if show.ability == null:
		return
	if _get_driver(use.player_id) != null:
		_waiting.append(show)
		# Si su titere ya va por esa hora, empieza en este mismo tick.
		_step_waiting()
	else:
		_begin(show)


func _make_show(use: AbilityMessage) -> Show:
	var show: Show = Show.new()
	show.use = use
	show.ability = AbilityDB.get_by_id(use.ability_id)
	show.arrived_ms = NetManager.now_ms()
	return show


## Empieza los efectos cuyo titere ya ensena la hora del uso, o que ya esperaron bastante.
func _step_waiting() -> void:
	var still: Array[Show] = []
	var now_ms: int = NetManager.now_ms()
	for show: Show in _waiting:
		var driver: PuppetDriver = _get_driver(show.use.player_id)
		var shown: bool = driver == null or driver.get_render_ms() >= show.use.time_ms
		if shown or now_ms - show.arrived_ms >= REMOTE_WAIT_MAX_MS:
			remote_show_late_ms.append(now_ms - show.use.time_ms)
			remote_show_delay_ms.append(driver.get_delay_ms() if driver != null else 0)
			_begin(show)
		else:
			still.append(show)
	_waiting = still


func _get_driver(player_id: int) -> PuppetDriver:
	return _relay.get_driver(player_id) if _relay != null else null

# --- Los efectos ---


func _begin(show: Show) -> void:
	if show.ability == null:
		return
	match show.use.ability_id:
		Ability.Id.DASH:
			_begin_dash(show)
		Ability.Id.BLINK:
			_begin_blink(show)
		Ability.Id.STOMP:
			if show.use.stage == Ability.Stage.IMPACT:
				_begin_stomp_impact(show)
			else:
				_begin_stomp_dive(show)
		Ability.Id.SHOCKWAVE:
			_begin_wave(show)


func _step_running() -> void:
	var still: Array[Show] = []
	for show: Show in _running:
		show.elapsed_ticks += 1
		show.ticks_left -= 1
		match show.use.ability_id:
			Ability.Id.DASH:
				_step_dash(show)
			Ability.Id.STOMP:
				_step_stomp_dive(show)
		if show.ticks_left > 0:
			still.append(show)
	_running = still


## Embestida: el sonido al arrancar y una estela mientras dura.
func _begin_dash(show: Show) -> void:
	var dash: AbilityDash = show.ability as AbilityDash
	if dash == null:
		return
	_count(COUNT_DASH)
	_play(AbilitySfx.DASH, show.use.origin.x)
	show.ticks_left = dash.duration_ticks
	_running.append(show)
	_emit_trail(show, -show.use.vector)


func _step_dash(show: Show) -> void:
	if show.elapsed_ticks % TRAIL_INTERVAL_TICKS == 0:
		_emit_trail(show, -show.use.vector)


## Blink: un destello donde estaba y otro donde aparece, y el sonido en el destino.
func _begin_blink(show: Show) -> void:
	_count(COUNT_BLINK)
	var color: Color = PlayerRegistry.get_color(show.use.player_id)
	var from: Vector2 = show.use.origin + TORSO_OFFSET
	var to: Vector2 = from + show.use.vector
	FxRig.spawn_burst(FxParticles.KIND_BLINK, from, color)
	FxRig.spawn_burst(FxParticles.KIND_BLINK, to, color)
	_play(AbilitySfx.BLINK, to.x)


## Pisoton, la caida: unas rayas hacia arriba mientras baja, hasta que aterriza (o se rinde).
func _begin_stomp_dive(show: Show) -> void:
	var stomp: AbilityStomp = show.ability as AbilityStomp
	if stomp == null:
		return
	_count(COUNT_STOMP)
	show.ticks_left = stomp.max_dive_ticks
	_running.append(show)


func _step_stomp_dive(show: Show) -> void:
	if show.elapsed_ticks % DIVE_TRAIL_INTERVAL_TICKS == 0:
		_emit_trail(show, Vector2.UP)


## Pisoton, el impacto: la onda a ras de suelo, polvo a los lados y el golpe sordo.
func _begin_stomp_impact(show: Show) -> void:
	var stomp: AbilityStomp = show.ability as AbilityStomp
	if stomp == null:
		return
	_count(COUNT_STOMP_IMPACT)
	# La caida de ese jugador ya termino: se acabo su estela.
	var still: Array[Show] = []
	for other: Show in _running:
		var same: bool = (
			other.use.player_id == show.use.player_id and other.use.ability_id == Ability.Id.STOMP
		)
		if not same:
			still.append(other)
	_running = still
	var color: Color = PlayerRegistry.get_color(show.use.player_id)
	var at: Vector2 = show.use.origin
	var ring: Shape = Shape.new()
	ring.at = at
	ring.radius = stomp.radius
	ring.color = StickmanView.boost(color)
	ring.span = RING_SECONDS
	_shapes.append(ring)
	queue_redraw()
	for side: float in [-1.0, 1.0]:
		FxRig.spawn_burst(
			FxParticles.KIND_DUST,
			at + Vector2(side * IMPACT_DUST_OFFSET, 0.0),
			color,
			Vector2(side, -0.4),
		)
	_play(AbilitySfx.STOMP, at.x)


## Onda de choque: tres arcos que se abren en cono hacia donde se apunto, y su sonido.
func _begin_wave(show: Show) -> void:
	var wave: AbilityShockwave = show.ability as AbilityShockwave
	if wave == null:
		return
	_count(COUNT_WAVE)
	var cone: Shape = Shape.new()
	cone.cone = true
	cone.at = show.use.origin + CONE_OFFSET
	cone.direction = show.use.vector
	cone.half_angle = deg_to_rad(wave.half_angle_degrees)
	cone.radius = wave.cone_range
	cone.color = StickmanView.boost(PlayerRegistry.get_color(show.use.player_id))
	cone.span = CONE_SECONDS
	_shapes.append(cone)
	queue_redraw()
	_play(AbilitySfx.WAVE, show.use.origin.x)


## El cono: arcos finos, cada uno hasta una parte del alcance, que avanzan y se apagan.
func _draw_cone(shape: Shape) -> void:
	var progress: float = clampf(shape.age / shape.span, 0.0, 1.0)
	var eased: float = 1.0 - (1.0 - progress) * (1.0 - progress)
	var tint: Color = shape.color.lerp(Color.WHITE, 0.6)
	var middle: float = shape.direction.angle()
	for reach: float in CONE_ARCS:
		var radius: float = shape.radius * reach * lerpf(CONE_START_RATIO, 1.0, eased)
		tint.a = CONE_ALPHA * (1.0 - progress) * reach
		draw_arc(
			shape.at,
			radius,
			middle - shape.half_angle,
			middle + shape.half_angle,
			CONE_POINTS,
			tint,
			lerpf(CONE_WIDTH, 1.0, progress),
			true,
		)


## La onda: un arco bajo, pegado al suelo, que se abre hasta su radio y se apaga.
func _draw_ring(shape: Shape) -> void:
	var progress: float = clampf(shape.age / shape.span, 0.0, 1.0)
	var eased: float = 1.0 - (1.0 - progress) * (1.0 - progress)
	var radius: float = lerpf(RING_START_RADIUS, shape.radius, eased)
	var tint: Color = shape.color.lerp(Color.WHITE, 0.6)
	tint.a = RING_ALPHA * (1.0 - progress)
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in RING_POINTS + 1:
		var angle: float = PI + PI * index / RING_POINTS
		points.append(
			shape.at + Vector2(cos(angle) * radius, sin(angle) * radius * RING_HEIGHT_RATIO)
		)
	draw_polyline(points, tint, lerpf(RING_WIDTH, 1.2, progress), true)


func _emit_trail(show: Show, direction: Vector2) -> void:
	var node: Node2D = _spawner.get_player_node(show.use.player_id) if _spawner != null else null
	if node == null:
		return
	_count(COUNT_TRAIL)
	FxRig.spawn_burst(
		FxParticles.KIND_TRAIL,
		get_body_point(node, Segment.Id.CHEST),
		PlayerRegistry.get_color(show.use.player_id),
		direction,
	)

# --- Utilidades ---


## Donde se DIBUJA ahora un segmento de un jugador (Stickman o StickmanPuppet): durante una pausa
## de golpe la figura esta clavada y lo que cuelga de ella debe quedarse pegado (ver HitFeel).
static func get_body_point(node: Node2D, segment_id: int) -> Vector2:
	var view: StickmanView = node.get_node_or_null(VIEW_NODE) as StickmanView
	if view != null:
		var pose: PackedFloat32Array = view.get_drawn_pose()
		if pose.size() == StickmanView.POSE_FLOATS:
			return Vector2(pose[segment_id * 3], pose[segment_id * 3 + 1])
	return FxRig.get_node_center(node)


func _count(what: StringName) -> void:
	_counts[what] = get_count(what) + 1


func _play(sound: StringName, world_x: float) -> void:
	if _sfx != null:
		_sfx.play(sound, world_x)


## Al cargar una ronda y al volver al lobby no queda nadie a quien ponerle efectos.
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_waiting.clear()
		_running.clear()
		_predictions.clear()
		_shapes.clear()
		queue_redraw()
