extends Scenario
## Mide con numeros lo "vivo" que se ve el stickman cuando nadie le pega (pase de animacion,
## docs/TUNING.md "Cuerpo vivo"), en cuatro fases y con un stickman nuevo en cada una:
##   0 idle       de pie y sin tocar el mando: recto y quieto, como en el original (desde P6a; antes
##                respiraba y balanceaba los brazos), sin caerse ni irse del sitio. Un titere que
##                recibe su pose por el codec de red se queda igual de quieto
##   1 run        correr a fondo y soltar: se inclina hacia donde corre, los brazos van al reves que
##                las piernas, y al frenar el torso se echa atras
##   2 run_half   correr con el mando a medias: se inclina menos que a fondo
##   3 jump       un salto entero: estirado al subir, recogido al caer, y al aterrizar cede y vuelve
## En las fases 1 y 3 se anotan ademas las medidas de control (distancia, velocidad, frenada, apice
## y ticks de vuelo): no deben cambiar con el aspecto.
##
## Ademas deja en World/Fx cuatro filas de siluetas (reposo, carrera, frenada y salto) y acaba con
## la camara sobre ellas: con -Visual, la captura final es la tira para comparar a ojo. Las semillas
## 101, 102 y 103 son las mismas medidas con la camara mas cerca (reposo y carrera; frenada y
## despegue; vuelo y aterrizaje).
##
## Las semillas cambian el lado (las pares miran y corren a la izquierda) y unos px el sitio.

enum Phase {
	IDLE,
	RUN,
	RUN_HALF,
	JUMP,
	BOARD,
	DONE,
}

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-2400.0, 0.0, 4800.0, 48.0)
const VIEW_RECT: Rect2 = Rect2(-700.0, -420.0, 1400.0, 560.0)
const SPAWN_HEIGHT: float = 70.0
const MAX_SPAWN_JITTER: float = 20.0
const PHASE_NAMES: Array[String] = ["idle", "run", "run_half", "jump", "board"]
const PHASE_TICKS: Array[int] = [800, 520, 520, 440, 12]
const SETTLE_TICKS: int = 180
## Ventana de reposo: 5 s (dos respiraciones largas).
const IDLE_WINDOW_TICKS: int = 600
const RUN_TICKS: int = 240
## Ventana "a toda velocidad": la segunda mitad de la carrera.
const RUN_MEASURE_FROM: int = 120
## 1.7 s, como en el escenario `run`.
const DISTANCE_WINDOW_TICKS: int = 204
const BRAKE_WINDOW_TICKS: int = 40
const HALF_STICK: float = 0.5
const LAND_WINDOW_TICKS: int = 60
const TOUCH_TOLERANCE: float = 1.5
const AIRBORNE_CLEARANCE: float = 4.0
## El cuerpo se mide "subiendo" con la velocidad vertical entre estos valores (px/s, hacia arriba);
## "recogido" es lo mas corto que llega a medir mientras cae.
const AIR_SPEED_MIN: float = 200.0
const AIR_SPEED_MAX: float = 500.0
const HEAD_RADIUS: float = 10.0
const TICK_MS: float = 1000.0 / 120.0

# --- Umbrales (fijados antes de afinar; docs/TUNING.md tiene la tabla de antes y despues) ---
# Reposo. Antes del pase de animacion (2026-10-12): la cadera subia y bajaba 0.75 px, el antebrazo
# se movia 0.03 rad, las rodillas iban a 0.35 rad y el cuerpo se iba 10 px del sitio en los 5 s. El
# pase pedia moverse (cadera >= 1.5 px, antebrazo >= 0.1 rad, rodillas >= 0.5 rad: 2.15 / 0.21 /
# 0.75). Desde P6a (2026-10-24, OK de Erick) es al reves, como en el original: recto y quieto.
const MAX_IDLE_HIP_TRAVEL: float = 1.0
const MAX_IDLE_ARM_TRAVEL: float = 0.1
const MAX_IDLE_KNEE_FLEX: float = 0.25
## Por debajo de esto el original casi no se mueve y la razon titere/original no dice nada: el
## titere solo tiene que quedarse igual de quieto.
const MIRROR_MIN_HIP: float = 0.5
const MIRROR_MIN_ARM: float = 0.05
const MAX_IDLE_DRIFT: float = 3.0
const MAX_HEIGHT_ERROR: float = 5.0
const MAX_CHEST_TILT: float = 0.15
const MAX_FOOT_GAP: float = 4.0
const MAX_IDLE_SPEED: float = 20.0
const MIN_MIRROR_RATIO: float = 0.8
# Carrera. Antes: inclinacion media 0.19 rad a fondo y lo mismo a medias (x1.00); al frenar el pecho
# se echaba atras 0.04 rad; correlacion brazo-pierna -0.85. Control (no debe cambiar): 660 px en
# 1.7 s, frena en 21 ticks y la cadera recorre 32 px desde que se suelta el mando.
const MIN_RUN_LEAN: float = 0.3
## Era 0.6 (34 grados). Desde P6d se corre inclinado como el original (30-45 de media, picos de 45-60):
## tope a 1.0 (57 grados), que sigue detectando un muneco que se cae de bruces (OK de Erick, 2026-10-25).
const MAX_RUN_CHEST_TILT: float = 1.0
const MIN_HALF_LEAN_RATIO: float = 0.3
const MAX_HALF_LEAN_RATIO: float = 0.8
const MIN_BRAKE_BACK_LEAN: float = 0.08
const MAX_ARM_LEG_CORRELATION: float = -0.3
const MIN_DISTANCE: float = 600.0
const BRAKE_SPEED: float = 30.0
const BRAKE_LIMIT_TICKS: int = 36
# Salto. Antes: el cuerpo media 110.4 px subiendo y 109.4 en su momento mas corto (1 px). Control (no
# debe cambiar): apice 200.5 px (207.2 el centro de masas) y 156 ticks de vuelo.
const MIN_STRETCH: float = 6.0
const APEX_TARGET: float = 200.0
const APEX_TOLERANCE: float = 20.0
const MIN_LAND_DIP: float = 8.0
const PEAK_SEPARATION: float = 6.0

# --- Tira de siluetas ---
const STRIP_ORIGIN: Vector2 = Vector2(0.0, -4000.0)
const STRIP_ROW_Y: Array[float] = [0.0, 150.0, 300.0, 500.0]
const STRIP_SPACING: Array[float] = [86.0, 86.0, 86.0, 92.0]
const STRIP_FRAMES: Array[int] = [7, 7, 7, 12]
const STRIP_STEP: Array[int] = [48, 8, 4, 17]
const STRIP_ROW_IDLE: int = 0
const STRIP_ROW_RUN: int = 1
const STRIP_ROW_BRAKE: int = 2
const STRIP_ROW_JUMP: int = 3
## Parte de la altura del salto que se conserva en la tira (entera no cabria).
const STRIP_RISE_SCALE: float = 0.3
const STRIP_VIEW: Rect2 = Rect2(-90.0, -4135.0, 1150.0, 647.0)
const STRIP_ZOOM_VIEWS: Dictionary[int, Rect2] = {
	101: Rect2(-52.0, -4130.0, 620.0, 349.0),
	102: Rect2(-52.0, -3840.0, 620.0, 349.0),
	103: Rect2(450.0, -3840.0, 620.0, 349.0),
}
const STRIP_COLOR: Color = Color(1.0, 0.85, 0.2)
const STRIP_FLOOR_COLOR: Color = Color(0.45, 0.5, 0.6)
const MIRROR_OFFSET: Vector2 = Vector2(0.0, -220.0)
const MIRROR_COLOR: Color = Color(0.3, 0.6, 1.0)

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _side: int = 1
var _stickman: Stickman = null
var _mirror: StickmanPuppet = null
var _input: PlayerInput = null
var _script: ScriptInputProvider = null
var _phase: Phase = Phase.IDLE
var _phase_tick: int = 0
var _invalid: bool = false
var _peak_separation: float = 0.0
var _problems: PackedStringArray = PackedStringArray()

# Lo que mide cada fase (se reinicia en _begin_phase).
var _start: Vector2 = Vector2.ZERO
var _hip_height: Span = null
var _arm_angle: Span = null
var _head_angle: Span = null
var _chest_angle: Span = null
var _mirror_height: Span = null
var _mirror_arm: Span = null
var _knee_sum: float = 0.0
var _samples: int = 0
var _max_drift: float = 0.0
var _max_height_error: float = 0.0
var _max_tilt: float = 0.0
var _max_foot_gap: float = 0.0
var _max_speed: float = 0.0
var _ungrounded_ticks: int = 0
var _lean_sum: float = 0.0
var _lean_samples: int = 0
var _back_lean: float = 0.0
var _distance: float = 0.0
var _brake_ticks: int = -1
var _hip_brake_ticks: int = -1
var _release_x: float = 0.0
var _stop_distance: float = 0.0
var _arm_swing: Span = null
var _arm_values: PackedFloat32Array = PackedFloat32Array()
var _thigh_values: PackedFloat32Array = PackedFloat32Array()
var _full_lean: float = 0.0
var _apex: float = 0.0
var _com_start_y: float = 0.0
var _com_apex: float = 0.0
var _was_airborne: bool = false
var _land_tick: int = -1
var _rise_extent_sum: float = 0.0
var _rise_samples: int = 0
var _tuck_extent: float = INF
var _min_hip_height: float = INF
var _min_hip_tick: int = -1
var _recover_tick: int = -1
var _late_height_error: float = 0.0
var _rebound_ticks: int = 0


func max_ticks() -> int:
	var total: int = 0
	for ticks: int in PHASE_TICKS:
		total += ticks
	return total + 1


func setup() -> void:
	frame_camera(VIEW_RECT)
	add_static_box(FLOOR_RECT)
	_rng.seed = seed_value
	_side = -1 if seed_value % 2 == 0 else 1
	metrics["side"] = _side
	_draw_strip_floors()
	_begin_phase(Phase.IDLE)


func step(_tick: int) -> void:
	_phase_tick += 1
	if _phase == Phase.BOARD:
		if _phase_tick >= PHASE_TICKS[_phase]:
			_finish()
		return
	# Mismo ciclo que el juego: cerrar el tick anterior y leer la entrada de este.
	_input.end_tick()
	_script.poll(_input, _phase_tick)
	_invalid = _invalid or _stickman.has_invalid_state()
	_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
	match _phase:
		Phase.IDLE:
			_step_idle()
		Phase.RUN, Phase.RUN_HALF:
			_step_run()
		Phase.JUMP:
			_step_jump()
	if _phase_tick < PHASE_TICKS[_phase]:
		return
	_close_phase()
	_begin_phase((_phase + 1) as Phase)


func _begin_phase(phase: Phase) -> void:
	if _stickman != null:
		_stickman.queue_free()
		_stickman = null
	if _mirror != null:
		_mirror.queue_free()
		_mirror = null
	_phase = phase
	_phase_tick = 0
	_peak_separation = 0.0
	if phase == Phase.BOARD:
		var view: Rect2 = STRIP_VIEW
		if STRIP_ZOOM_VIEWS.has(seed_value):
			view = STRIP_ZOOM_VIEWS[seed_value]
		frame_camera(view)
		return
	_hip_height = Span.new()
	_arm_angle = Span.new()
	_head_angle = Span.new()
	_chest_angle = Span.new()
	_mirror_height = Span.new()
	_mirror_arm = Span.new()
	_arm_swing = Span.new()
	_knee_sum = 0.0
	_samples = 0
	_max_drift = 0.0
	_max_height_error = 0.0
	_max_tilt = 0.0
	_max_foot_gap = 0.0
	_max_speed = 0.0
	_ungrounded_ticks = 0
	_lean_sum = 0.0
	_lean_samples = 0
	_back_lean = 0.0
	_distance = 0.0
	_brake_ticks = -1
	_hip_brake_ticks = -1
	_stop_distance = 0.0
	_arm_values = PackedFloat32Array()
	_thigh_values = PackedFloat32Array()
	_apex = 0.0
	_com_apex = 0.0
	_was_airborne = false
	_land_tick = -1
	_rise_extent_sum = 0.0
	_rise_samples = 0
	_tuck_extent = INF
	_min_hip_height = INF
	_min_hip_tick = -1
	_recover_tick = -1
	_late_height_error = 0.0
	_rebound_ticks = 0
	_input = PlayerInput.new()
	_script = ScriptInputProvider.new()
	var x: float = _rng.randf_range(-MAX_SPAWN_JITTER, MAX_SPAWN_JITTER)
	# Las carreras salen de un lado para acabar cerca del centro de la vista.
	if phase == Phase.RUN or phase == Phase.RUN_HALF:
		x -= _side * 400.0
	_stickman = spawn_stickman(CONFIG, Vector2(x, -SPAWN_HEIGHT))
	_stickman.name = "P0_L%d" % phase
	_stickman.input = _input
	_stickman.set_facing(_side)
	match phase:
		Phase.IDLE:
			_mirror = StickmanPuppet.create(
				CONFIG,
				1,
				Vector2(x, -SPAWN_HEIGHT) + MIRROR_OFFSET,
				MIRROR_COLOR,
			)
			_mirror.name = "Mirror"
			get_world_slot("Players").add_child(_mirror)
		Phase.RUN:
			_script.move(SETTLE_TICKS, Vector2(_side, 0.0))
			_script.move(SETTLE_TICKS + RUN_TICKS, Vector2.ZERO)
		Phase.RUN_HALF:
			_script.move(SETTLE_TICKS, Vector2(_side * HALF_STICK, 0.0))
			_script.move(SETTLE_TICKS + RUN_TICKS, Vector2.ZERO)
		Phase.JUMP:
			_script.tap(SETTLE_TICKS, &"jump")

# --- Fases ---


func _step_idle() -> void:
	var since: int = _phase_tick - SETTLE_TICKS
	if since < 0 or since >= IDLE_WINDOW_TICKS:
		return
	var column: int = _strip_column(STRIP_ROW_IDLE, since)
	if column >= 0:
		_add_ghost(STRIP_ROW_IDLE, column, 0.0)
	if since == 0:
		_start = _hip()
	_hip_height.add(-_hip().y)
	_arm_angle.add(_stickman.segments[Segment.Id.FOREARM_NEAR].global_rotation)
	_head_angle.add(_stickman.segments[Segment.Id.HEAD].global_rotation)
	_chest_angle.add(_stickman.segments[Segment.Id.CHEST].global_rotation)
	_knee_sum += (
		_knee_flex(StickmanConfig.Joint.KNEE_NEAR) + _knee_flex(StickmanConfig.Joint.KNEE_FAR)
	) * 0.5
	_samples += 1
	_max_drift = maxf(_max_drift, absf(_hip().x - _start.x))
	_max_height_error = maxf(
		_max_height_error,
		absf(_stickman.get_ground_distance() - CONFIG.stand_height),
	)
	_max_tilt = maxf(_max_tilt, _chest_tilt())
	_max_foot_gap = maxf(_max_foot_gap, absf(_foot_gap()))
	_max_speed = maxf(_max_speed, _stickman.get_velocity().length())
	if not _stickman.is_grounded():
		_ungrounded_ticks += 1
	# Lo que veria el otro PC: la misma pose, pasada por el codec de red.
	var time_ms: int = roundi(_phase_tick * TICK_MS)
	var sent: PackedByteArray = RagdollCodec.encode(RagdollCodec.capture(_stickman, 0, time_ms))
	var received: RagdollCodec.Snapshot = RagdollCodec.decode(sent)
	_mirror_height.add(-received.pose[Segment.Id.HIP * 3 + 1])
	_mirror_arm.add(received.pose[Segment.Id.FOREARM_NEAR * 3 + 2])
	var shifted: PackedFloat32Array = received.pose.duplicate()
	for id: int in Segment.COUNT:
		shifted[id * 3] += MIRROR_OFFSET.x
		shifted[id * 3 + 1] += MIRROR_OFFSET.y
	_mirror.set_pose(shifted)


func _step_run() -> void:
	var since: int = _phase_tick - SETTLE_TICKS
	if since < 0:
		return
	var full: bool = _phase == Phase.RUN
	var speed_x: float = _stickman.get_velocity().x
	if since == 0:
		_start = _hip()
	elif since == DISTANCE_WINDOW_TICKS:
		_distance = absf(_hip().x - _start.x)
	if since > 12 and since < RUN_TICKS:
		_max_speed = maxf(_max_speed, absf(speed_x))
		_max_tilt = maxf(_max_tilt, _chest_tilt())
	if since >= RUN_MEASURE_FROM and since < RUN_TICKS:
		_lean_sum += _chest_lean()
		_lean_samples += 1
		var arm: float = _forward_angle(Segment.Id.UPPER_ARM_NEAR, Segment.Id.CHEST)
		_arm_swing.add(arm)
		_arm_values.append(arm)
		_thigh_values.append(_forward_angle(Segment.Id.THIGH_NEAR, -1))
		_hip_height.add(-_hip().y)
		if full:
			var column: int = _strip_column(STRIP_ROW_RUN, since - RUN_MEASURE_FROM)
			if column >= 0:
				_add_ghost(STRIP_ROW_RUN, column, 0.0)
	var since_release: int = since - RUN_TICKS
	if since_release == 0:
		_release_x = _hip().x
	if since_release >= 0:
		if _brake_ticks < 0 and absf(speed_x) < BRAKE_SPEED:
			_brake_ticks = since_release
		var hip_speed: float = _stickman.segments[Segment.Id.HIP].linear_velocity.x
		if _hip_brake_ticks < 0 and absf(hip_speed) < BRAKE_SPEED:
			_hip_brake_ticks = since_release
		_stop_distance = absf(_hip().x - _release_x)
		if since_release <= BRAKE_WINDOW_TICKS:
			_back_lean = maxf(_back_lean, -_chest_lean())
		if full:
			var column: int = _strip_column(STRIP_ROW_BRAKE, since_release)
			if column >= 0:
				_add_ghost(STRIP_ROW_BRAKE, column, 0.0)
	if _phase_tick == PHASE_TICKS[_phase]:
		_expect_standing("%s: al acabar" % PHASE_NAMES[_phase])


func _step_jump() -> void:
	var since: int = _phase_tick - SETTLE_TICKS
	if since < 0:
		return
	if since == 0:
		_start = _hip()
		_com_start_y = _stickman.get_center_of_mass().y
	var rise: float = _start.y - _hip().y
	var column: int = _strip_column(STRIP_ROW_JUMP, since)
	if column >= 0:
		_add_ghost(STRIP_ROW_JUMP, column, rise * (1.0 - STRIP_RISE_SCALE))
	if since == 0:
		return
	_apex = maxf(_apex, rise)
	_com_apex = maxf(_com_apex, _com_start_y - _stickman.get_center_of_mass().y)
	var gap: float = _foot_gap()
	if gap > AIRBORNE_CLEARANCE:
		_was_airborne = true
	if _land_tick < 0:
		var speed_y: float = _stickman.get_velocity().y
		if _was_airborne and -speed_y >= AIR_SPEED_MIN and -speed_y <= AIR_SPEED_MAX:
			_rise_extent_sum += _body_extent()
			_rise_samples += 1
		elif _was_airborne and speed_y > 0.0:
			_tuck_extent = minf(_tuck_extent, _body_extent())
		if _was_airborne and gap <= TOUCH_TOLERANCE and since > 10:
			_land_tick = _phase_tick
		else:
			return
	var after: int = _phase_tick - _land_tick
	var height: float = -_hip().y
	if after <= LAND_WINDOW_TICKS and height < _min_hip_height:
		_min_hip_height = height
		_min_hip_tick = _phase_tick
	var error: float = absf(height - CONFIG.stand_height)
	if _recover_tick < 0 and _phase_tick > _min_hip_tick and error <= MAX_HEIGHT_ERROR:
		_recover_tick = _phase_tick
	elif _recover_tick >= 0:
		_late_height_error = maxf(_late_height_error, error)
	if after > 2 and (gap > MAX_FOOT_GAP or not _stickman.is_grounded()):
		_rebound_ticks += 1
	if _phase_tick == PHASE_TICKS[_phase]:
		_expect_standing("jump: al acabar")

# --- Cierre de cada fase ---


func _close_phase() -> void:
	var label: String = PHASE_NAMES[_phase]
	var row: Dictionary = { "peak_separation_px": snappedf(_peak_separation, 0.01) }
	if _peak_separation > PEAK_SEPARATION:
		_problems.append("%s: pico de separacion %.2f px" % [label, _peak_separation])
	match _phase:
		Phase.IDLE:
			_close_idle(label, row)
		Phase.RUN, Phase.RUN_HALF:
			_close_run(label, row)
		Phase.JUMP:
			_close_jump(label, row)
	metrics[label] = row


func _close_idle(label: String, row: Dictionary) -> void:
	var knee: float = _knee_sum / maxf(float(_samples), 1.0)
	var hip_ratio: float = _mirror_height.get_range() / maxf(_hip_height.get_range(), 0.001)
	var arm_ratio: float = _mirror_arm.get_range() / maxf(_arm_angle.get_range(), 0.001)
	row["hip_travel_px"] = snappedf(_hip_height.get_range(), 0.01)
	row["arm_travel_rad"] = snappedf(_arm_angle.get_range(), 0.001)
	row["head_travel_rad"] = snappedf(_head_angle.get_range(), 0.001)
	row["chest_travel_rad"] = snappedf(_chest_angle.get_range(), 0.001)
	row["knee_flex_rad"] = snappedf(knee, 0.001)
	row["drift_px"] = snappedf(_max_drift, 0.01)
	row["max_height_error_px"] = snappedf(_max_height_error, 0.01)
	row["max_chest_tilt_rad"] = snappedf(_max_tilt, 0.001)
	row["max_foot_gap_px"] = snappedf(_max_foot_gap, 0.01)
	row["max_speed_px_s"] = snappedf(_max_speed, 0.1)
	row["ungrounded_ticks"] = _ungrounded_ticks
	row["mirror_hip_ratio"] = snappedf(hip_ratio, 0.01)
	row["mirror_arm_ratio"] = snappedf(arm_ratio, 0.01)
	if _hip_height.get_range() > MAX_IDLE_HIP_TRAVEL:
		_problems.append(
			"%s: la cadera sube y baja %.2f px (max %.1f)"
			% [label, _hip_height.get_range(), MAX_IDLE_HIP_TRAVEL]
		)
	if _arm_angle.get_range() > MAX_IDLE_ARM_TRAVEL:
		_problems.append(
			"%s: el antebrazo se mueve %.3f rad (max %.2f)"
			% [label, _arm_angle.get_range(), MAX_IDLE_ARM_TRAVEL]
		)
	if knee > MAX_IDLE_KNEE_FLEX:
		_problems.append(
			"%s: rodillas flexionadas %.2f rad de media (max %.2f)"
			% [label, knee, MAX_IDLE_KNEE_FLEX]
		)
	if _max_drift > MAX_IDLE_DRIFT:
		_problems.append(
			"%s: se va %.1f px del sitio (max %.0f)" % [label, _max_drift, MAX_IDLE_DRIFT]
		)
	if _max_height_error > MAX_HEIGHT_ERROR:
		_problems.append(
			"%s: cadera a %.1f px de su altura (max %.0f)"
			% [label, _max_height_error, MAX_HEIGHT_ERROR]
		)
	if _max_tilt > MAX_CHEST_TILT:
		_problems.append(
			"%s: pecho inclinado %.2f rad (max %.2f)" % [label, _max_tilt, MAX_CHEST_TILT]
		)
	if _max_foot_gap > MAX_FOOT_GAP:
		_problems.append(
			"%s: los pies quedan a %.1f px del suelo (max %.0f)"
			% [label, _max_foot_gap, MAX_FOOT_GAP]
		)
	if _max_speed > MAX_IDLE_SPEED:
		_problems.append(
			"%s: se mueve a %.0f px/s (max %.0f)" % [label, _max_speed, MAX_IDLE_SPEED]
		)
	if _ungrounded_ticks > 0:
		_problems.append("%s: %d ticks sin suelo" % [label, _ungrounded_ticks])
	var hip_still: bool = _hip_height.get_range() < MIRROR_MIN_HIP
	var arm_still: bool = _arm_angle.get_range() < MIRROR_MIN_ARM
	if hip_still and _mirror_height.get_range() > MAX_IDLE_HIP_TRAVEL:
		_problems.append(
			"%s: el titere sube y baja %.2f px (max %.1f)"
			% [label, _mirror_height.get_range(), MAX_IDLE_HIP_TRAVEL]
		)
	if arm_still and _mirror_arm.get_range() > MAX_IDLE_ARM_TRAVEL:
		_problems.append(
			"%s: el antebrazo del titere se mueve %.3f rad (max %.2f)"
			% [label, _mirror_arm.get_range(), MAX_IDLE_ARM_TRAVEL]
		)
	if (
		(not hip_still and hip_ratio < MIN_MIRROR_RATIO)
		or (not arm_still and arm_ratio < MIN_MIRROR_RATIO)
	):
		_problems.append(
			"%s: el titere se mueve menos que el original (cadera x%.2f, brazo x%.2f; min x%.1f)"
			% [label, hip_ratio, arm_ratio, MIN_MIRROR_RATIO]
		)


func _close_run(label: String, row: Dictionary) -> void:
	var lean: float = _lean_sum / maxf(float(_lean_samples), 1.0)
	var correlation: float = _correlation(_arm_values, _thigh_values)
	row["lean_rad"] = snappedf(lean, 0.001)
	row["max_chest_tilt_rad"] = snappedf(_max_tilt, 0.001)
	row["brake_back_lean_rad"] = snappedf(_back_lean, 0.001)
	row["arm_swing_rad"] = snappedf(_arm_swing.get_range(), 0.001)
	row["arm_leg_correlation"] = snappedf(correlation, 0.01)
	row["hip_bob_px"] = snappedf(_hip_height.get_range(), 0.01)
	row["distance_px"] = snappedf(_distance, 0.1)
	row["max_speed_px_s"] = snappedf(_max_speed, 0.1)
	row["brake_ticks"] = _brake_ticks
	row["hip_brake_ticks"] = _hip_brake_ticks
	row["stop_distance_px"] = snappedf(_stop_distance, 0.1)
	if _max_tilt > MAX_RUN_CHEST_TILT:
		_problems.append(
			"%s: pecho inclinado %.2f rad corriendo (max %.1f)"
			% [label, _max_tilt, MAX_RUN_CHEST_TILT]
		)
	if _brake_ticks < 0 or _brake_ticks > BRAKE_LIMIT_TICKS:
		_problems.append(
			"%s: tarda %d ticks en frenar (max %d)" % [label, _brake_ticks, BRAKE_LIMIT_TICKS]
		)
	if _phase == Phase.RUN_HALF:
		var ratio: float = lean / maxf(_full_lean, 0.001)
		row["lean_ratio"] = snappedf(ratio, 0.01)
		if ratio < MIN_HALF_LEAN_RATIO or ratio > MAX_HALF_LEAN_RATIO:
			_problems.append(
				"%s: a media velocidad se inclina x%.2f de lo que a fondo (entre x%.1f y x%.1f)"
				% [label, ratio, MIN_HALF_LEAN_RATIO, MAX_HALF_LEAN_RATIO]
			)
		return
	_full_lean = lean
	if lean < MIN_RUN_LEAN:
		_problems.append(
			"%s: corriendo a fondo se inclina %.2f rad de media (min %.2f)"
			% [label, lean, MIN_RUN_LEAN]
		)
	if _back_lean < MIN_BRAKE_BACK_LEAN:
		_problems.append(
			"%s: al frenar el pecho solo se echa atras %.3f rad (min %.2f)"
			% [label, _back_lean, MIN_BRAKE_BACK_LEAN]
		)
	if correlation > MAX_ARM_LEG_CORRELATION:
		_problems.append(
			"%s: el brazo no va al reves que la pierna de su lado (correlacion %.2f, max %.1f)"
			% [label, correlation, MAX_ARM_LEG_CORRELATION]
		)
	if _distance < MIN_DISTANCE:
		_problems.append("%s: %.0f px en 1.7 s (min %.0f)" % [label, _distance, MIN_DISTANCE])


func _close_jump(label: String, row: Dictionary) -> void:
	var rise_extent: float = _rise_extent_sum / maxf(float(_rise_samples), 1.0)
	var fall_extent: float = _tuck_extent if is_finite(_tuck_extent) else rise_extent
	var dip: float = CONFIG.stand_height - _min_hip_height
	var recover: int = _recover_tick - _land_tick if _recover_tick >= 0 else -1
	row["apex_px"] = snappedf(_apex, 0.1)
	row["com_apex_px"] = snappedf(_com_apex, 0.1)
	row["flight_ticks"] = _land_tick - SETTLE_TICKS if _land_tick >= 0 else -1
	row["rise_extent_px"] = snappedf(rise_extent, 0.1)
	row["tuck_extent_px"] = snappedf(fall_extent, 0.1)
	row["stretch_px"] = snappedf(rise_extent - fall_extent, 0.1)
	row["land_dip_px"] = snappedf(dip, 0.1)
	row["recover_ticks"] = recover
	row["late_height_error_px"] = snappedf(_late_height_error, 0.1)
	row["rebound_ticks"] = _rebound_ticks
	if _land_tick < 0:
		_problems.append("%s: no llego a aterrizar" % label)
		return
	if absf(_apex - APEX_TARGET) > APEX_TOLERANCE:
		_problems.append(
			"%s: apice de %.0f px (objetivo %.0f +-%.0f)"
			% [label, _apex, APEX_TARGET, APEX_TOLERANCE]
		)
	if rise_extent - fall_extent < MIN_STRETCH:
		_problems.append(
			"%s: subiendo mide %.1f px y recogido %.1f (deben diferir al menos %.0f px)"
			% [label, rise_extent, fall_extent, MIN_STRETCH]
		)
	if dip < MIN_LAND_DIP:
		_problems.append(
			"%s: al aterrizar la cadera solo baja %.1f px de su altura (min %.0f)"
			% [label, dip, MIN_LAND_DIP]
		)
	if recover < 0 or recover > LAND_WINDOW_TICKS:
		_problems.append(
			"%s: tarda %d ticks en volver a su altura (max %d)"
			% [label, recover, LAND_WINDOW_TICKS]
		)
	if _late_height_error > MAX_HEIGHT_ERROR:
		_problems.append(
			"%s: tras recuperarse la cadera se va a %.1f px de su altura (max %.0f)"
			% [label, _late_height_error, MAX_HEIGHT_ERROR]
		)
	if _rebound_ticks > 0:
		_problems.append(
			"%s: rebota (%d ticks sin apoyar tras aterrizar)" % [label, _rebound_ticks]
		)


func _finish() -> void:
	metrics["invalid_state"] = _invalid
	if _invalid:
		_problems.append("estado no finito")
	finish(_problems.is_empty(), "; ".join(_problems))

# --- Medidas ---


func _hip() -> Vector2:
	return _stickman.get_center()


func _chest_tilt() -> float:
	return absf(angle_difference(0.0, _stickman.segments[Segment.Id.CHEST].global_rotation))


## Inclinacion del pecho hacia el lado de la prueba (rad): positiva = hacia donde mira o corre.
func _chest_lean() -> float:
	return angle_difference(0.0, _stickman.segments[Segment.Id.CHEST].global_rotation) * _side


## Angulo de un hueso que cuelga (brazo, muslo) con "hacia delante" positivo, respecto a otro
## segmento o, con `reference` negativo, respecto a la vertical.
func _forward_angle(segment: int, reference: int) -> float:
	var from: float = 0.0
	if reference >= 0:
		from = _stickman.segments[reference].global_rotation
	return -angle_difference(from, _stickman.segments[segment].global_rotation) * _side


## Lo doblada que esta una rodilla (rad, 0 = pierna recta).
func _knee_flex(joint: int) -> float:
	var thigh: Segment = _stickman.segments[StickmanConfig.JOINT_PARENT[joint]]
	var shin: Segment = _stickman.segments[StickmanConfig.JOINT_CHILD[joint]]
	return absf(angle_difference(thigh.global_rotation, shin.global_rotation))


## Distancia del punto mas bajo del cuerpo al suelo (positiva = por encima).
func _foot_gap() -> float:
	return FLOOR_RECT.position.y - _stickman.get_bottom_y()


## Alto del cuerpo (px), de la coronilla al punto mas bajo.
func _body_extent() -> float:
	var head: Segment = _stickman.segments[Segment.Id.HEAD]
	return _stickman.get_bottom_y() - (head.global_position.y - HEAD_RADIUS)


## Correlacion (de -1 a 1) entre dos series de la misma longitud.
static func _correlation(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var count: int = mini(a.size(), b.size())
	if count < 2:
		return 0.0
	var mean_a: float = 0.0
	var mean_b: float = 0.0
	for index: int in count:
		mean_a += a[index]
		mean_b += b[index]
	mean_a /= count
	mean_b /= count
	var cross: float = 0.0
	var square_a: float = 0.0
	var square_b: float = 0.0
	for index: int in count:
		var da: float = a[index] - mean_a
		var db: float = b[index] - mean_b
		cross += da * db
		square_a += da * da
		square_b += db * db
	if square_a <= 0.0 or square_b <= 0.0:
		return 0.0
	return cross / sqrt(square_a * square_b)


## De pie con los limites de sc_stand: cadera a su altura y pecho vertical.
func _expect_standing(label: String) -> void:
	if not _stickman.is_grounded():
		_problems.append("%s: no tiene suelo" % label)
		return
	var height_error: float = absf(_stickman.get_ground_distance() - CONFIG.stand_height)
	metrics["%s (altura, pecho)" % label] = "%.1f px, %.3f rad" % [height_error, _chest_tilt()]
	if height_error > MAX_HEIGHT_ERROR:
		_problems.append(
			"%s: cadera a %.1f px de su altura (max %.0f)" % [label, height_error, MAX_HEIGHT_ERROR]
		)
	if _chest_tilt() > MAX_CHEST_TILT:
		_problems.append(
			"%s: pecho inclinado %.2f rad (max %.2f)" % [label, _chest_tilt(), MAX_CHEST_TILT]
		)

# --- Tira de siluetas ---


## Columna de la fila `row` que toca `ticks` despues de empezar, o -1 si en este tick no hay silueta.
func _strip_column(row: int, ticks: int) -> int:
	if ticks < 0 or ticks % STRIP_STEP[row] != 0:
		return -1
	var column: int = floori(float(ticks) / STRIP_STEP[row])
	return column if column < STRIP_FRAMES[row] else -1


## Copia la pose actual a una silueta fija de la fila `row`, columna `column`, con la cadera sobre
## su columna. `lower`: px que se baja la silueta (para que un salto entero quepa en su fila).
func _add_ghost(row: int, column: int, lower: float) -> void:
	var view: StickmanView = StickmanView.new()
	view.name = "Ghost_%d_%d" % [row, column]
	view.setup(CONFIG, STRIP_COLOR)
	get_world_slot("Fx").add_child(view)
	var shift: Vector2 = STRIP_ORIGIN + Vector2(column * STRIP_SPACING[row], STRIP_ROW_Y[row])
	shift.x -= _hip().x
	shift.y += lower
	var pose: PackedFloat32Array = _stickman.get_pose()
	for id: int in Segment.COUNT:
		pose[id * 3] += shift.x
		pose[id * 3 + 1] += shift.y
	view.set_pose(pose)


func _draw_strip_floors() -> void:
	for row: int in STRIP_ROW_Y.size():
		var line: Line2D = Line2D.new()
		var y: float = STRIP_ORIGIN.y + STRIP_ROW_Y[row] + 2.0
		line.points = PackedVector2Array(
			[Vector2(STRIP_VIEW.position.x, y), Vector2(STRIP_VIEW.end.x, y)]
		)
		line.width = 3.0
		line.default_color = STRIP_FLOOR_COLOR
		get_world_slot("Fx").add_child(line)


## Minimo y maximo de una medida.
class Span:
	var _low: float = INF
	var _high: float = -INF


	func add(value: float) -> void:
		_low = minf(_low, value)
		_high = maxf(_high, value)


	func get_range() -> float:
		return maxf(_high - _low, 0.0)
