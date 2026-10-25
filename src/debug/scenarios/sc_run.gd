extends Scenario
## El stickman corre a la derecha 2 s, frena, corre a la izquierda 2 s y frena, controlado por un
## guion de entrada (el mismo camino que usara el teclado o el mando). Mide distancia, frenado,
## simetria entre lados, inclinacion del torso y que mire hacia donde corre.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-2400.0, 0.0, 4800.0, 48.0)
const START_HIP: Vector2 = Vector2(-450.0, -70.0)
const SETTLE_TICKS: int = 120
const RUN_TICKS: int = 240
const REST_TICKS: int = 120
## 1.7 s a 120 Hz.
const DISTANCE_WINDOW_TICKS: int = 204
const BRAKE_LIMIT_TICKS: int = 36

const MIN_DISTANCE: float = 600.0
const BRAKE_SPEED: float = 30.0
const MAX_SIDE_DIFFERENCE: float = 0.10
## Era 0.6 (34 grados). Desde P6d se corre inclinado como el original (30-45 de media, picos de 45-60):
## tope a 1.0 (57 grados), como en `motion` (OK de Erick, 2026-10-25).
const MAX_CHEST_TILT: float = 1.0
const MAX_AIRBORNE_RATIO: float = 0.25
## Las piernas deben balancearse de verdad: al menos la mitad de los 38 grados que pide la pose.
const MIN_THIGH_SWING: float = 0.33
const PEAK_SEPARATION: float = 6.0
const MAX_FINAL_SPEED: float = 20.0

var _stickman: Stickman = null
var _input: PlayerInput = PlayerInput.new()
var _script: ScriptInputProvider = ScriptInputProvider.new()
var _run_start_tick: Array[int] = [0, 0]
var _run_start_x: Array[float] = [0.0, 0.0]
var _distance: Array[float] = [0.0, 0.0]
var _brake_ticks: Array[int] = [-1, -1]
var _wrong_facing_ticks: int = 0
var _airborne_ticks: int = 0
var _running_ticks: int = 0
var _max_chest_tilt: float = 0.0
var _thigh_forward: float = 0.0
var _thigh_backward: float = 0.0
var _max_speed: float = 0.0
var _max_separation: float = 0.0
var _invalid: bool = false


func max_ticks() -> int:
	return SETTLE_TICKS + 2 * (RUN_TICKS + REST_TICKS)


func setup() -> void:
	frame_camera(Rect2(-700.0, -420.0, 1400.0, 560.0))
	add_static_box(FLOOR_RECT)
	_stickman = spawn_stickman(CONFIG, START_HIP + Vector2(float(seed_value) * 7.0, 0.0))
	_stickman.name = "P0_L0"
	_stickman.input = _input
	_run_start_tick[0] = SETTLE_TICKS
	_run_start_tick[1] = SETTLE_TICKS + RUN_TICKS + REST_TICKS
	_script.move(_run_start_tick[0], Vector2.RIGHT).move(
		_run_start_tick[0] + RUN_TICKS,
		Vector2.ZERO,
	)
	_script.move(_run_start_tick[1], Vector2.LEFT).move(
		_run_start_tick[1] + RUN_TICKS,
		Vector2.ZERO,
	)


func step(tick: int) -> void:
	# Mismo ciclo que el juego: cerrar el tick anterior y leer la entrada de este.
	_input.end_tick()
	_script.poll(_input, tick)

	_invalid = _invalid or _stickman.has_invalid_state()
	_max_separation = maxf(_max_separation, _stickman.get_max_joint_separation())
	var speed_x: float = _stickman.get_velocity().x
	for side: int in 2:
		var since_start: int = tick - _run_start_tick[side]
		if since_start == 0:
			_run_start_x[side] = _stickman.get_center().x
		elif since_start == DISTANCE_WINDOW_TICKS:
			_distance[side] = absf(_stickman.get_center().x - _run_start_x[side])
		var since_release: int = since_start - RUN_TICKS
		if since_release >= 0 and _brake_ticks[side] < 0 and absf(speed_x) < BRAKE_SPEED:
			_brake_ticks[side] = since_release
		if since_start > 12 and since_start < RUN_TICKS:
			_measure_running(1 if side == 0 else -1, speed_x)
	if tick < max_ticks():
		return
	_report()


func _measure_running(expected_facing: int, speed_x: float) -> void:
	_running_ticks += 1
	_max_speed = maxf(_max_speed, absf(speed_x))
	if _stickman.facing != expected_facing:
		_wrong_facing_ticks += 1
	if not _stickman.is_grounded():
		_airborne_ticks += 1
	var chest: Segment = _stickman.segments[Segment.Id.CHEST]
	_max_chest_tilt = maxf(_max_chest_tilt, absf(angle_difference(0.0, chest.global_rotation)))
	# Angulo del muslo cercano con "hacia delante" positivo, para cualquiera de los dos lados.
	var thigh: Segment = _stickman.segments[Segment.Id.THIGH_NEAR]
	var forward: float = -angle_difference(0.0, thigh.global_rotation) * expected_facing
	_thigh_forward = maxf(_thigh_forward, forward)
	_thigh_backward = maxf(_thigh_backward, -forward)


func _report() -> void:
	var difference: float = absf(_distance[0] - _distance[1]) / maxf(
		maxf(_distance[0], _distance[1]),
		1.0,
	)
	var airborne_ratio: float = float(_airborne_ticks) / maxf(float(_running_ticks), 1.0)
	var final_speed: float = _stickman.get_velocity().length()
	metrics["distance_right_px"] = snappedf(_distance[0], 0.1)
	metrics["distance_left_px"] = snappedf(_distance[1], 0.1)
	metrics["side_difference"] = snappedf(difference, 0.001)
	metrics["brake_ticks_right"] = _brake_ticks[0]
	metrics["brake_ticks_left"] = _brake_ticks[1]
	metrics["max_speed_px_s"] = snappedf(_max_speed, 0.1)
	metrics["max_chest_tilt_rad"] = snappedf(_max_chest_tilt, 0.001)
	metrics["thigh_swing_forward_rad"] = snappedf(_thigh_forward, 0.001)
	metrics["thigh_swing_backward_rad"] = snappedf(_thigh_backward, 0.001)
	metrics["wrong_facing_ticks"] = _wrong_facing_ticks
	metrics["airborne_ratio"] = snappedf(airborne_ratio, 0.001)
	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
	metrics["final_speed_px_s"] = snappedf(final_speed, 0.1)
	metrics["grounded_at_end"] = _stickman.is_grounded()
	metrics["invalid_state"] = _invalid
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	for side: int in 2:
		var label: String = "derecha" if side == 0 else "izquierda"
		if _distance[side] < MIN_DISTANCE:
			problems.append(
				"%s: %.0f px en 1.7 s (min %.0f)" % [label, _distance[side], MIN_DISTANCE]
			)
		if _brake_ticks[side] < 0 or _brake_ticks[side] > BRAKE_LIMIT_TICKS:
			problems.append(
				"%s: tarda %d ticks en frenar (max %d)"
				% [label, _brake_ticks[side], BRAKE_LIMIT_TICKS]
			)
	if difference > MAX_SIDE_DIFFERENCE:
		problems.append("los dos lados difieren un %.0f %%" % (difference * 100.0))
	if _max_chest_tilt > MAX_CHEST_TILT:
		problems.append(
			"pecho inclinado %.2f rad corriendo (max %.1f)" % [_max_chest_tilt, MAX_CHEST_TILT]
		)
	if _wrong_facing_ticks > 0:
		problems.append("%d ticks mirando al lado contrario" % _wrong_facing_ticks)
	if minf(_thigh_forward, _thigh_backward) < MIN_THIGH_SWING:
		problems.append(
			"las piernas apenas se balancean (%.2f / %.2f rad)" % [_thigh_forward, _thigh_backward]
		)
	if airborne_ratio > MAX_AIRBORNE_RATIO:
		problems.append("sin suelo el %.0f %% del tiempo corriendo" % (airborne_ratio * 100.0))
	if _max_separation > PEAK_SEPARATION:
		problems.append("pico de separacion %.2f px" % _max_separation)
	if final_speed > MAX_FINAL_SPEED or not _stickman.is_grounded():
		problems.append("no acaba de pie y quieto (%.0f px/s)" % final_speed)
	finish(problems.is_empty(), "; ".join(problems))
