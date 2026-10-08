extends Scenario
## Mide con numeros lo "de gelatina" que es el stickman (docs/ESTILO.md, "Cuerpos de gelatina"), en
## siete fases y con un stickman nuevo en cada una:
##   0 flinch       un golpe flojo a una victima de pie: el brazo y la cabeza deben bambolearse y el
##                  cuerpo volver a estar de pie en 1 s
##   1 run          correr a fondo y parar en seco: los brazos van con retraso y, al parar, oscilan
##   2 jump         un salto entero: al aterrizar la cadera cede y vuelve, sin rebotar
##   3-5 launch     golpe fuerte al 20, 60 y 100 %: el cuerpo se deforma en el vuelo y, cuando se acaba
##                  el aturdimiento, se levanta sin salir despedido
##   6 jab          un jab al aire: al acabar, el que golpea se echa atras y la cabeza se bambolea
## Los golpes se aplican como lo hace CombatAuthority (Knockback.resolve y apply_flinch o
## apply_knockback), sin pasar por la cadena de red: aqui solo se mide el cuerpo.
##
## "Vaivenes": veces que un angulo relativo (el antebrazo o la cabeza respecto al pecho) cambia de
## sentido despues de haber recorrido al menos MIN_REVERSAL en el sentido anterior. Un cuerpo que se
## hunde despacio y vuelve da 1 o 2; uno que se bambolea, 3 o mas en el mismo tiempo.
##
## Ademas deja en World/Fx tres filas de siluetas (el flinch, el vuelo del golpe al 60 % y como se
## levanta despues), una cada STRIP_STEP ticks, y acaba con la camara sobre ellas: con -Visual, la
## captura final es la tira para comparar a ojo.
##
## Las semillas cambian el lado (las pares, el golpe llega desde la derecha), unos px el sitio y los
## ticks de espera.

enum Phase {
	FLINCH,
	RUN,
	JUMP,
	LAUNCH_20,
	LAUNCH_60,
	LAUNCH_100,
	JAB,
	BOARD,
	DONE,
}

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-2400.0, 0.0, 4800.0, 48.0)
const VIEW_RECT: Rect2 = Rect2(-700.0, -420.0, 1400.0, 560.0)
const SPAWN_HEIGHT: float = 70.0
const PHASE_NAMES: Array[String] = [
	"flinch",
	"run",
	"jump",
	"launch_20",
	"launch_60",
	"launch_100",
	"jab",
	"board",
]
const PHASE_TICKS: Array[int] = [330, 560, 420, 780, 780, 780, 330, 12]
const LAUNCH_PERCENTS: Array[int] = [20, 60, 100]
const SETTLE_TICKS: int = 120
const MAX_EXTRA_SETTLE_TICKS: int = 20
const MAX_SPAWN_JITTER: float = 20.0
const RUN_TICKS: int = 240
## Ventana "a toda velocidad": la segunda mitad de la carrera.
const RUN_MEASURE_FROM: int = 120
const TAP_TICKS: int = 2

## Recorrido minimo (rad, unos 3 grados) para que un cambio de sentido cuente como vaiven.
const MIN_REVERSAL: float = 0.05
## 0.6 s.
const WOBBLE_WINDOW_TICKS: int = 72
## 0.8 s tras soltar el mando.
const STOP_WINDOW_TICKS: int = 96
## 1 s.
const STANDING_AFTER_TICKS: int = 120
const FLINCH_MOVE_WINDOW_TICKS: int = 60
const LAND_WINDOW_TICKS: int = 60
const LAND_TILT_FROM_TICKS: int = 72
const POP_WINDOW_TICKS: int = 30
const MAX_GET_UP_TICKS: int = 360
## Con el punto mas bajo del cuerpo a mas de esto del suelo, "esta en el aire"; a menos de TOUCH, lo toca.
const AIRBORNE_CLEARANCE: float = 4.0
const TOUCH_TOLERANCE: float = 1.5

# --- Umbrales (fijados antes de afinar; docs/TUNING.md tiene la tabla de antes y despues) ---
# Flinch, en los 0.6 s siguientes. Antes de afinar: antebrazo 1 vaiven y cabeza 2 (recorridos
# 0.50-0.52 y 0.26-0.27 rad).
const MIN_HIT_REVERSALS: int = 3
const MIN_HIT_SWING: float = 0.25
const MAX_FLINCH_MOVE: float = 20.0
const MAX_HEIGHT_ERROR: float = 5.0
const MAX_CHEST_TILT: float = 0.15
## El doble de lo medido antes de afinar (0.195-0.196 rad en las tres semillas).
const MIN_ARM_LAG_RMS: float = 0.39
## Antes de afinar: 2.
const MIN_STOP_REVERSALS: int = 3
## Antes de afinar ya cedia 12.2 px y volvia en 20 ticks sin rebotar: aqui solo no debe empeorar.
const MIN_LAND_DIP: float = 8.0
const MAX_FOOT_GAP: float = 4.0
## Lo que puede acelerar un cuerpo en los 30 ticks siguientes a acabarse el aturdimiento. Antes de
## afinar: 164-175 px/s al 20 %, 414-438 al 60 % y 287-292 al 100 %.
const MAX_POP_SPEED_GAIN: float = 150.0
## Lo mismo, pero mirando hasta que vuelve a estar de pie (el tiron no debe solo llegar mas tarde).
const MAX_GET_UP_SPEED_GAIN: float = 300.0
## Lo que se aleja de donde estaba al acabar el aturdimiento. Antes de afinar: 57-58, 74-90 y 70 px.
const MAX_REST_DISTANCE: float = 60.0
const MAX_STANDING_TILT: float = 0.3
const MAX_STANDING_SPEED: float = 30.0
## Lo que cambian de media los 10 angulos de articulacion durante el vuelo, en su peor momento: al
## menos el doble de lo medido antes de afinar (0.063-0.088 rad) y nunca menos de 0.25 rad.
const MIN_FLIGHT_DEFORMATION: float = 0.25
## Lo que el punto mas bajo del cuerpo vuelve a separarse del suelo tras aterrizar aturdido. Antes de
## afinar: 49-50 px al 20 %, 34-41 al 60 % y 19 al 100 % (caia con las piernas estiradas y botaba).
const MAX_LAND_REBOUND: float = 20.0
## Quien golpea, en los 0.6 s siguientes a apagarse el hitbox. Antes de afinar la cabeza daba 2
## vaivenes y el pecho se echaba atras 0.033 rad (aqui, el doble). Los brazos no se miran: durante
## un ataque van firmes los dos (ver StickmanConfig.attack_firm_ticks).
const MIN_JAB_HEAD_REVERSALS: int = 3
const MIN_JAB_BACK_LEAN: float = 0.066
const PEAK_SEPARATION: float = 6.0

# --- Tira de siluetas ---
const STRIP_STEP: int = 8
const STRIP_FRAMES: int = 6
const STRIP_SPACING: float = 150.0
const STRIP_ROW_HEIGHT: float = 210.0
const STRIP_ORIGIN: Vector2 = Vector2(0.0, -4000.0)
const STRIP_VIEW: Rect2 = Rect2(-160.0, -4190.0, 1150.0, 647.0)
const STRIP_ROW_FLINCH: int = 0
const STRIP_ROW_FLIGHT: int = 1
const STRIP_ROW_GET_UP: int = 2
const STRIP_COLOR: Color = Color(1.0, 0.85, 0.2)
const STRIP_FLOOR_COLOR: Color = Color(0.45, 0.5, 0.6)

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _side: int = 1
var _stickman: Stickman = null
var _input: PlayerInput = null
var _script: ScriptInputProvider = null
var _phase: Phase = Phase.FLINCH
var _phase_tick: int = 0
var _event_tick: int = 0
var _invalid: bool = false
var _peak_separation: float = 0.0
var _problems: PackedStringArray = PackedStringArray()

# Lo que mide cada fase (se reinicia en _begin_phase).
var _arm: Swing = null
var _head: Swing = null
var _start: Vector2 = Vector2.ZERO
var _max_move: float = 0.0
var _max_tilt: float = 0.0
var _ungrounded_ticks: int = 0
var _elbow_sum: PackedFloat64Array = PackedFloat64Array()
var _elbow_squares: PackedFloat64Array = PackedFloat64Array()
var _elbow_samples: int = 0
var _was_airborne: bool = false
var _land_tick: int = -1
var _apex: float = 0.0
var _min_hip_height: float = INF
var _min_hip_tick: int = -1
var _recover_tick: int = -1
var _late_height_error: float = 0.0
var _rebound_ticks: int = 0
var _late_tilt: float = 0.0
var _hitstun_ticks: int = 0
var _launch_speed: float = 0.0
var _launch_angles: PackedFloat32Array = PackedFloat32Array()
var _launch_chest: float = 0.0
var _flight_deformation: float = 0.0
var _flight_turn: float = 0.0
var _land_distance: float = 0.0
var _stun_end_tick: int = -1
var _stun_end_x: float = 0.0
var _stun_end_speeds: PackedFloat32Array = PackedFloat32Array()
var _stun_end_peak: float = 0.0
var _pop_gain: float = 0.0
var _get_up_gain: float = 0.0
var _land_rebound: float = 0.0
var _stun_end_com_speed: float = 0.0
var _com_gain: float = 0.0
var _get_up_tick: int = -1
var _attack_tick: int = -1
var _back_lean: float = 0.0
var _attack_seq: int = 0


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
	_begin_phase(Phase.FLINCH)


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
		Phase.FLINCH:
			_step_flinch()
		Phase.RUN:
			_step_run()
		Phase.JUMP:
			_step_jump()
		Phase.LAUNCH_20, Phase.LAUNCH_60, Phase.LAUNCH_100:
			_step_launch()
		Phase.JAB:
			_step_jab()
	if _phase_tick < PHASE_TICKS[_phase]:
		return
	_close_phase()
	_begin_phase((_phase + 1) as Phase)


func _begin_phase(phase: Phase) -> void:
	if _stickman != null:
		_stickman.queue_free()
		_stickman = null
	_phase = phase
	_phase_tick = 0
	_peak_separation = 0.0
	if phase == Phase.BOARD:
		frame_camera(STRIP_VIEW)
		return
	_event_tick = SETTLE_TICKS + _rng.randi_range(0, MAX_EXTRA_SETTLE_TICKS)
	_arm = Swing.new(MIN_REVERSAL)
	_head = Swing.new(MIN_REVERSAL)
	_max_move = 0.0
	_max_tilt = 0.0
	_ungrounded_ticks = 0
	_elbow_sum = PackedFloat64Array([0.0, 0.0])
	_elbow_squares = PackedFloat64Array([0.0, 0.0])
	_elbow_samples = 0
	_was_airborne = false
	_land_tick = -1
	_apex = 0.0
	_min_hip_height = INF
	_min_hip_tick = -1
	_recover_tick = -1
	_late_height_error = 0.0
	_rebound_ticks = 0
	_late_tilt = 0.0
	_flight_deformation = 0.0
	_flight_turn = 0.0
	_land_distance = 0.0
	_stun_end_tick = -1
	_pop_gain = 0.0
	_get_up_gain = 0.0
	_land_rebound = 0.0
	_com_gain = 0.0
	_get_up_tick = -1
	_attack_tick = -1
	_back_lean = 0.0
	_input = PlayerInput.new()
	_script = ScriptInputProvider.new()
	var x: float = _rng.randf_range(-MAX_SPAWN_JITTER, MAX_SPAWN_JITTER)
	# La carrera sale de un lado para acabar cerca del centro de la vista.
	if phase == Phase.RUN:
		x -= _side * 400.0
	_stickman = spawn_stickman(CONFIG, Vector2(x, -SPAWN_HEIGHT))
	_stickman.name = "P0_L%d" % phase
	_stickman.input = _input
	match phase:
		Phase.RUN:
			_script.move(_event_tick, Vector2(_side, 0.0))
			_script.move(_event_tick + RUN_TICKS, Vector2.ZERO)
		Phase.JUMP:
			_script.tap(_event_tick, &"jump")
		Phase.JAB:
			_stickman.set_facing(_side)
			_script.tap(_event_tick, AttackController.BUTTON, TAP_TICKS)
		_:
			# Las victimas miran a quien les pega: el golpe llega de frente.
			_stickman.set_facing(-_side)

# --- Fases ---


func _step_flinch() -> void:
	var since: int = _phase_tick - _event_tick
	if since < 0:
		return
	if _strip_column(since) >= 0:
		_add_ghost(STRIP_ROW_FLINCH, _strip_column(since), _start.x if since > 0 else _hip().x)
	if since == 0:
		_start = _hip()
		_stickman.apply_flinch(_side, Knockback.HITSTUN_MIN)
		return
	if since <= WOBBLE_WINDOW_TICKS:
		_track_arm_and_head()
	if since <= FLINCH_MOVE_WINDOW_TICKS:
		_max_move = maxf(_max_move, _hip().distance_to(_start))
		_max_tilt = maxf(_max_tilt, _chest_tilt())
		if not _stickman.is_grounded():
			_ungrounded_ticks += 1
	if since == STANDING_AFTER_TICKS:
		_expect_standing("flinch: 1 s despues")


func _step_run() -> void:
	var since: int = _phase_tick - _event_tick
	if since >= RUN_MEASURE_FROM and since < RUN_TICKS:
		for arm: int in 2:
			var angle: float = _joint_angle(
				StickmanConfig.Joint.ELBOW_NEAR if arm == 0 else StickmanConfig.Joint.ELBOW_FAR
			)
			_elbow_sum[arm] += angle
			_elbow_squares[arm] += angle * angle
		_elbow_samples += 1
	var since_stop: int = since - RUN_TICKS
	if since_stop > 0 and since_stop <= STOP_WINDOW_TICKS:
		_track_arm_and_head()
	if _phase_tick == PHASE_TICKS[_phase]:
		_expect_standing("run: al acabar")


func _step_jump() -> void:
	var since: int = _phase_tick - _event_tick
	if since < 0:
		return
	if since == 0:
		_start = _hip()
		return
	_apex = maxf(_apex, _start.y - _hip().y)
	var gap: float = _foot_gap()
	if gap > AIRBORNE_CLEARANCE:
		_was_airborne = true
	if _land_tick < 0:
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
		# Vuelve a su altura despues de haber cedido (mientras baja, _min_hip_tick va con el tick).
		_recover_tick = _phase_tick
	elif _recover_tick >= 0:
		_late_height_error = maxf(_late_height_error, error)
	if after > 2 and (gap > MAX_FOOT_GAP or not _stickman.is_grounded()):
		_rebound_ticks += 1
	if after >= LAND_TILT_FROM_TICKS:
		_late_tilt = maxf(_late_tilt, _chest_tilt())


func _step_launch() -> void:
	var since: int = _phase_tick - _event_tick
	if since < 0:
		return
	var strip: bool = _phase == Phase.LAUNCH_60
	if strip and _strip_column(since) >= 0:
		_add_ghost(STRIP_ROW_FLIGHT, _strip_column(since), _start.x if since > 0 else _hip().x)
	if since == 0:
		_launch()
		return
	if _stickman.is_stunned():
		pass
	elif _stun_end_tick < 0:
		_stun_end_tick = _phase_tick
		_stun_end_x = _hip().x
		_stun_end_speeds = _segment_speeds()
		_stun_end_peak = _stickman.get_max_segment_speed()
		_stun_end_com_speed = _stickman.get_velocity().length()
	var gap: float = _foot_gap()
	if gap > AIRBORNE_CLEARANCE:
		_was_airborne = true
	if _land_tick < 0:
		if _was_airborne and gap <= TOUCH_TOLERANCE:
			_land_tick = _phase_tick
			_land_distance = absf(_hip().x - _start.x)
		else:
			# En el vuelo: cuanto se deforma y cuanto gira el torso respecto a como salio.
			_flight_deformation = maxf(_flight_deformation, _deformation())
			var chest: float = _stickman.segments[Segment.Id.CHEST].global_rotation
			_flight_turn = maxf(_flight_turn, absf(angle_difference(_launch_chest, chest)))
	elif _stun_end_tick < 0:
		# Aterrizo aturdido: lo que vuelve a separarse del suelo antes de que se le pase.
		_land_rebound = maxf(_land_rebound, gap)
	if _stun_end_tick < 0:
		return
	var after: int = _phase_tick - _stun_end_tick
	if strip and _strip_column(after) >= 0:
		_add_ghost(STRIP_ROW_GET_UP, _strip_column(after), _stun_end_x)
	if _get_up_tick < 0 and _land_tick >= 0 and _is_standing():
		_get_up_tick = _phase_tick
	if after == 0:
		return
	# El "salto al levantarse": cuanto acelera cada cuerpo respecto a como iba al acabar el aturdimiento.
	var speeds: PackedFloat32Array = _segment_speeds()
	for id: int in Segment.COUNT:
		var gain: float = speeds[id] - _stun_end_speeds[id]
		if after <= POP_WINDOW_TICKS:
			_pop_gain = maxf(_pop_gain, gain)
	if _get_up_tick < 0 or _phase_tick == _get_up_tick:
		_get_up_gain = maxf(_get_up_gain, _stickman.get_max_segment_speed() - _stun_end_peak)
		_com_gain = maxf(_com_gain, _stickman.get_velocity().length() - _stun_end_com_speed)


func _step_jab() -> void:
	if _attack_tick < 0:
		if _phase_tick == 1:
			_attack_seq = _stickman.get_attack_seq()
		elif _stickman.get_attack_seq() != _attack_seq:
			_attack_tick = _phase_tick
		return
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var since: int = _phase_tick - _attack_tick
	# El retroceso llega cuando el hitbox deja de detectar; se mira lo que pasa en los 0.6 s siguientes.
	var after_hit: int = since - (jab.startup_ticks + jab.active_ticks)
	var chest: Segment = _stickman.segments[Segment.Id.CHEST]
	if since <= jab.startup_ticks + jab.active_ticks + WOBBLE_WINDOW_TICKS:
		if not _stickman.is_grounded():
			_ungrounded_ticks += 1
	if after_hit > 0 and after_hit <= WOBBLE_WINDOW_TICKS:
		# La cabeza, y el brazo que no golpea solo como dato (los dos brazos van firmes al atacar).
		var head: Segment = _stickman.segments[Segment.Id.HEAD]
		var forearm: Segment = _stickman.segments[Segment.Id.FOREARM_FAR]
		_head.add(angle_difference(chest.global_rotation, head.global_rotation))
		_arm.add(angle_difference(chest.global_rotation, forearm.global_rotation))
		# Cuanto se echa el pecho hacia atras (el golpe lo habia inclinado hacia delante).
		var forward: float = angle_difference(0.0, chest.global_rotation) * _side
		_back_lean = maxf(_back_lean, -forward)
	if since == jab.get_total_ticks() + STANDING_AFTER_TICKS:
		_expect_standing("jab: 1 s despues de acabar")


## Golpe fuerte a una victima con el % de la fase, calculado y aplicado como lo hace CombatAuthority.
func _launch() -> void:
	var percent: int = LAUNCH_PERCENTS[_phase - Phase.LAUNCH_20]
	var attack: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var hit: Knockback.Result = Knockback.resolve(
		attack.compute_knockback(percent + attack.damage),
		attack.angle_degrees,
		_side,
		CONFIG.max_launch_speed,
		gravity,
	)
	_start = _hip()
	_launch_speed = hit.velocity.length()
	_hitstun_ticks = roundi(hit.hitstun_seconds * Engine.physics_ticks_per_second)
	_launch_chest = _stickman.segments[Segment.Id.CHEST].global_rotation
	_launch_angles.resize(StickmanConfig.JOINT_COUNT)
	for joint: int in StickmanConfig.JOINT_COUNT:
		_launch_angles[joint] = _joint_angle(joint)
	# El golpe da en el pecho, por delante.
	var hit_point: Vector2 = _stickman.segments[Segment.Id.CHEST].global_position
	_stickman.apply_knockback(hit.velocity, hit.hitstun_seconds, hit_point)

# --- Cierre de cada fase ---


func _close_phase() -> void:
	var label: String = PHASE_NAMES[_phase]
	var row: Dictionary = { "peak_separation_px": snappedf(_peak_separation, 0.01) }
	if _peak_separation > PEAK_SEPARATION:
		_problems.append("%s: pico de separacion %.2f px" % [label, _peak_separation])
	match _phase:
		Phase.FLINCH:
			_close_flinch(label, row)
		Phase.RUN:
			_close_run(label, row)
		Phase.JUMP:
			_close_jump(label, row)
		Phase.LAUNCH_20, Phase.LAUNCH_60, Phase.LAUNCH_100:
			_close_launch(label, row)
		Phase.JAB:
			_close_jab(label, row)
	metrics[label] = row


func _close_flinch(label: String, row: Dictionary) -> void:
	_report_swing(row, "arm", _arm)
	_report_swing(row, "head", _head)
	row["max_move_px"] = snappedf(_max_move, 0.1)
	row["max_chest_tilt_rad"] = snappedf(_max_tilt, 0.001)
	row["ungrounded_ticks"] = _ungrounded_ticks
	_expect_wobble(label, "el antebrazo", _arm, MIN_HIT_REVERSALS, MIN_HIT_SWING)
	_expect_wobble(label, "la cabeza", _head, MIN_HIT_REVERSALS, MIN_HIT_SWING)
	if _max_move > MAX_FLINCH_MOVE:
		_problems.append(
			"%s: la cadera se mueve %.1f px (max %.0f)" % [label, _max_move, MAX_FLINCH_MOVE]
		)
	if _ungrounded_ticks > 0:
		_problems.append("%s: pierde el suelo %d ticks" % [label, _ungrounded_ticks])


func _close_run(label: String, row: Dictionary) -> void:
	var rms: float = 0.0
	for arm: int in 2:
		var samples: float = maxf(float(_elbow_samples), 1.0)
		var mean: float = _elbow_sum[arm] / samples
		rms += sqrt(maxf(_elbow_squares[arm] / samples - mean * mean, 0.0)) * 0.5
	row["arm_lag_rms_rad"] = snappedf(rms, 0.001)
	_report_swing(row, "stop_arm", _arm)
	_report_swing(row, "stop_head", _head)
	if rms < MIN_ARM_LAG_RMS:
		_problems.append(
			"%s: el antebrazo solo se mueve %.3f rad (RMS) respecto al brazo corriendo (min %.3f)"
			% [label, rms, MIN_ARM_LAG_RMS]
		)
	if _arm.reversals < MIN_STOP_REVERSALS:
		_problems.append(
			"%s: al parar el brazo da %d vaivenes (min %d)"
			% [label, _arm.reversals, MIN_STOP_REVERSALS]
		)


func _close_jump(label: String, row: Dictionary) -> void:
	var dip: float = CONFIG.stand_height - _min_hip_height
	var recover: int = _recover_tick - _land_tick if _recover_tick >= 0 else -1
	row["apex_px"] = snappedf(_apex, 0.1)
	row["land_dip_px"] = snappedf(dip, 0.1)
	row["recover_ticks"] = recover
	row["late_height_error_px"] = snappedf(_late_height_error, 0.1)
	row["rebound_ticks"] = _rebound_ticks
	row["late_chest_tilt_rad"] = snappedf(_late_tilt, 0.001)
	if _land_tick < 0:
		_problems.append("%s: no llego a aterrizar" % label)
		return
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
	if _late_tilt > MAX_CHEST_TILT:
		_problems.append(
			"%s: pecho inclinado %.2f rad pasados 0.6 s (max %.2f)"
			% [label, _late_tilt, MAX_CHEST_TILT]
		)


func _close_launch(label: String, row: Dictionary) -> void:
	var rest: float = absf(_hip().x - _stun_end_x)
	var get_up: int = -1
	if _get_up_tick >= 0:
		get_up = _get_up_tick - maxi(_land_tick, _stun_end_tick)
	row["launch_px_s"] = snappedf(_launch_speed, 0.1)
	row["hitstun_ticks"] = _hitstun_ticks
	row["flight_deformation_rad"] = snappedf(_flight_deformation, 0.001)
	row["flight_chest_turn_rad"] = snappedf(_flight_turn, 0.001)
	row["land_ticks"] = _land_tick - _event_tick if _land_tick >= 0 else -1
	row["land_distance_px"] = snappedf(_land_distance, 0.1)
	row["stun_end_distance_px"] = snappedf(absf(_stun_end_x - _start.x), 0.1)
	row["final_distance_px"] = snappedf(absf(_hip().x - _start.x), 0.1)
	row["rest_from_stun_end_px"] = snappedf(rest, 0.1)
	row["pop_speed_gain_px_s"] = snappedf(_pop_gain, 1.0)
	row["get_up_speed_gain_px_s"] = snappedf(_get_up_gain, 1.0)
	row["get_up_com_speed_gain_px_s"] = snappedf(_com_gain, 1.0)
	row["land_rebound_px"] = snappedf(_land_rebound, 0.1)
	row["get_up_ticks"] = get_up
	if _stun_end_tick < 0 or _land_tick < 0:
		_problems.append("%s: no aterriza o no se le pasa el aturdimiento" % label)
		return
	if _flight_deformation < MIN_FLIGHT_DEFORMATION:
		_problems.append(
			"%s: en el vuelo las articulaciones solo cambian %.3f rad de media (min %.2f)"
			% [label, _flight_deformation, MIN_FLIGHT_DEFORMATION]
		)
	if _land_rebound > MAX_LAND_REBOUND:
		_problems.append(
			"%s: tras aterrizar aturdido vuelve a separarse %.0f px del suelo (max %.0f)"
			% [label, _land_rebound, MAX_LAND_REBOUND]
		)
	if _pop_gain > MAX_POP_SPEED_GAIN:
		_problems.append(
			"%s: al acabar el aturdimiento un cuerpo acelera %.0f px/s en %d ticks (max %.0f)"
			% [label, _pop_gain, POP_WINDOW_TICKS, MAX_POP_SPEED_GAIN]
		)
	if _get_up_gain > MAX_GET_UP_SPEED_GAIN:
		_problems.append(
			"%s: al levantarse un cuerpo va %.0f px/s mas rapido que al acabar el aturdimiento (max %.0f)"
			% [label, _get_up_gain, MAX_GET_UP_SPEED_GAIN]
		)
	if rest > MAX_REST_DISTANCE:
		_problems.append(
			"%s: acaba a %.0f px de donde estaba al acabar el aturdimiento (max %.0f)"
			% [label, rest, MAX_REST_DISTANCE]
		)
	if get_up < 0 or get_up > MAX_GET_UP_TICKS:
		_problems.append(
			"%s: tarda %d ticks en levantarse (max %d)" % [label, get_up, MAX_GET_UP_TICKS]
		)
	if not _is_standing():
		_problems.append("%s: no acaba de pie" % label)


func _close_jab(label: String, row: Dictionary) -> void:
	_report_swing(row, "arm", _arm)
	_report_swing(row, "head", _head)
	row["chest_back_lean_rad"] = snappedf(_back_lean, 0.001)
	row["ungrounded_ticks"] = _ungrounded_ticks
	if _attack_tick < 0:
		_problems.append("%s: el ataque no llego a salir" % label)
		return
	if _back_lean < MIN_JAB_BACK_LEAN:
		_problems.append(
			"%s: tras el golpe el pecho solo se echa atras %.3f rad (min %.2f)"
			% [label, _back_lean, MIN_JAB_BACK_LEAN]
		)
	if _head.reversals < MIN_JAB_HEAD_REVERSALS:
		_problems.append(
			"%s: la cabeza da %d vaivenes (min %d)"
			% [label, _head.reversals, MIN_JAB_HEAD_REVERSALS]
		)
	if _ungrounded_ticks > 0:
		_problems.append("%s: pierde el suelo %d ticks al golpear" % [label, _ungrounded_ticks])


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


## Distancia del punto mas bajo del cuerpo al suelo (positiva = por encima).
func _foot_gap() -> float:
	return FLOOR_RECT.position.y - _stickman.get_bottom_y()


## Angulo del hijo de una articulacion respecto a su padre (rad).
func _joint_angle(joint: int) -> float:
	var parent: Segment = _stickman.segments[StickmanConfig.JOINT_PARENT[joint]]
	var child: Segment = _stickman.segments[StickmanConfig.JOINT_CHILD[joint]]
	return angle_difference(parent.global_rotation, child.global_rotation)


## Cuanto han cambiado, de media, los angulos de las 10 articulaciones desde el lanzamiento (rad).
func _deformation() -> float:
	var total: float = 0.0
	for joint: int in StickmanConfig.JOINT_COUNT:
		total += absf(angle_difference(_launch_angles[joint], _joint_angle(joint)))
	return total / StickmanConfig.JOINT_COUNT


func _segment_speeds() -> PackedFloat32Array:
	var speeds: PackedFloat32Array = PackedFloat32Array()
	speeds.resize(Segment.COUNT)
	for id: int in Segment.COUNT:
		speeds[id] = _stickman.segments[id].linear_velocity.length()
	return speeds


## El antebrazo cercano y la cabeza, los dos respecto al pecho.
func _track_arm_and_head() -> void:
	var chest: Segment = _stickman.segments[Segment.Id.CHEST]
	var forearm: Segment = _stickman.segments[Segment.Id.FOREARM_NEAR]
	var head: Segment = _stickman.segments[Segment.Id.HEAD]
	_arm.add(angle_difference(chest.global_rotation, forearm.global_rotation))
	_head.add(angle_difference(chest.global_rotation, head.global_rotation))


func _is_standing() -> bool:
	if not _stickman.is_grounded() or _stickman.is_stunned():
		return false
	var height_error: float = absf(_stickman.get_ground_distance() - CONFIG.stand_height)
	return (
		height_error < MAX_HEIGHT_ERROR and _chest_tilt() < MAX_STANDING_TILT
		and _stickman.get_velocity().length() < MAX_STANDING_SPEED
	)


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


func _expect_wobble(
	label: String,
	part: String,
	swing: Swing,
	changes: int,
	range_rad: float,
) -> void:
	if swing.reversals < changes:
		_problems.append("%s: %s da %d vaivenes (min %d)" % [label, part, swing.reversals, changes])
	if swing.get_range() < range_rad:
		_problems.append(
			"%s: %s solo se mueve %.3f rad respecto al pecho (min %.2f)"
			% [label, part, swing.get_range(), range_rad]
		)


func _report_swing(row: Dictionary, key: String, swing: Swing) -> void:
	row["%s_reversals" % key] = swing.reversals
	row["%s_reversal_ticks" % key] = swing.reversal_samples
	row["%s_swing_rad" % key] = snappedf(swing.get_range(), 0.001)

# --- Tira de siluetas ---


## Columna de la tira que toca `ticks` despues del suceso, o -1 si en este tick no hay silueta.
func _strip_column(ticks: int) -> int:
	if ticks < 0 or ticks % STRIP_STEP != 0:
		return -1
	var column: int = floori(float(ticks) / STRIP_STEP)
	return column if column < STRIP_FRAMES else -1


## Copia la pose actual a una silueta fija de la fila `row`, columna `column`. `anchor_x`: la x del
## mundo que cae en el origen de la tira (asi se conserva lo que el cuerpo se ha desplazado).
func _add_ghost(row: int, column: int, anchor_x: float) -> void:
	var view: StickmanView = StickmanView.new()
	view.name = "Ghost_%d_%d" % [row, column]
	view.setup(CONFIG, STRIP_COLOR)
	get_world_slot("Fx").add_child(view)
	var shift: Vector2 = STRIP_ORIGIN + Vector2(column * STRIP_SPACING, row * STRIP_ROW_HEIGHT)
	shift.x -= anchor_x
	var pose: PackedFloat32Array = _stickman.get_pose()
	for id: int in Segment.COUNT:
		pose[id * 3] += shift.x
		pose[id * 3 + 1] += shift.y
	view.set_pose(pose)


func _draw_strip_floors() -> void:
	for row: int in 3:
		var line: Line2D = Line2D.new()
		var y: float = STRIP_ORIGIN.y + row * STRIP_ROW_HEIGHT + 2.0
		line.points = PackedVector2Array(
			[Vector2(STRIP_VIEW.position.x, y), Vector2(STRIP_VIEW.end.x, y)]
		)
		line.width = 3.0
		line.default_color = STRIP_FLOOR_COLOR
		get_world_slot("Fx").add_child(line)


## Sigue un angulo relativo: su recorrido total y sus vaivenes (cambios de sentido tras recorrer al
## menos `min_reversal` rad; el primer movimiento solo fija el sentido).
class Swing:
	var reversals: int = 0
	## Muestra (1 = la primera) en la que se conto cada vaiven: dice cuanto margen de tiempo queda.
	var reversal_samples: PackedInt32Array = PackedInt32Array()
	var _samples: int = 0
	var _min_reversal: float = 0.0
	var _direction: float = 0.0
	var _extreme: float = NAN
	var _low: float = INF
	var _high: float = -INF


	func _init(min_reversal: float) -> void:
		_min_reversal = min_reversal


	func add(angle: float) -> void:
		_samples += 1
		_low = minf(_low, angle)
		_high = maxf(_high, angle)
		if is_nan(_extreme):
			_extreme = angle
			return
		var travelled: float = angle - _extreme
		if _direction != 0.0 and travelled * _direction > 0.0:
			# Sigue en el mismo sentido: nuevo extremo.
			_extreme = angle
		elif absf(travelled) >= _min_reversal:
			if _direction != 0.0:
				reversals += 1
				reversal_samples.append(_samples)
			_direction = signf(travelled)
			_extreme = angle


	func get_range() -> float:
		return maxf(_high - _low, 0.0)
