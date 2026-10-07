extends Scenario
## Prueba el salto con la entrada del jugador, en seis fases y con un stickman nuevo en cada una:
##   0 apice         salto simple: altura y tiempo en volver a estar de pie
##   1 salto aereo   uno por vuelo, se recarga al aterrizar
##   2 coyote 8      correr fuera de un borde y saltar 8 ticks despues -> salto de suelo
##   3 coyote 16     lo mismo 16 ticks despues -> ya es el salto aereo
##   4 buffer 12     pulsar 12 ticks antes de aterrizar (sin salto aereo) -> salta al aterrizar
##   5 buffer 24     pulsar 24 ticks antes -> no salta

enum Phase {
	APEX,
	AIR_JUMP,
	COYOTE_8,
	COYOTE_16,
	BUFFER_12,
	BUFFER_24,
	DONE,
}

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
## Suelo principal que termina en un borde en x = 0, y un suelo mas abajo para recoger la caida.
const UPPER_FLOOR: Rect2 = Rect2(-2400.0, 0.0, 2400.0, 48.0)
const LOWER_FLOOR: Rect2 = Rect2(-2400.0, 520.0, 4800.0, 48.0)
const OPEN_START_X: float = -700.0
const LEDGE_START_X: float = -150.0
const SPAWN_HEIGHT: float = 70.0
const FIRST_JUMP_TICK: int = 90
## Las fases de buffer hacen dos saltos seguidos: el vuelo dura mas.
const PHASE_TICKS: Array[int] = [330, 560, 260, 260, 420, 420]

const APEX_TARGET: float = 200.0
const APEX_TOLERANCE: float = 20.0
const MAX_SETTLE_TICKS: int = 120
const PEAK_SEPARATION: float = 6.0

var _stickman: Stickman = null
var _input: PlayerInput = null
var _phase: Phase = Phase.APEX
var _phase_tick: int = 0
var _release_jump: bool = false
var _ground_jumps: int = 0
var _air_jumps: int = 0
var _was_grounded: bool = false
var _stand_y: float = 0.0
var _min_y: float = 0.0
var _land_tick: int = -1
var _settle_ticks: int = -1
var _air_press_tick: int = -1
var _second_flight: bool = false
var _leave_tick: int = -1
var _buffer_pressed: bool = false
var _max_separation: float = 0.0
var _invalid: bool = false
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	var total: int = 0
	for ticks: int in PHASE_TICKS:
		total += ticks
	return total + 1


func setup() -> void:
	frame_camera(Rect2(-1000.0, -520.0, 1400.0, 640.0))
	add_static_box(UPPER_FLOOR)
	add_static_box(LOWER_FLOOR)
	_begin_phase(Phase.APEX)


func step(_tick: int) -> void:
	_input.end_tick()
	if _release_jump:
		_input.set_held(&"jump", false)
		_release_jump = false
	_phase_tick += 1
	_invalid = _invalid or _stickman.has_invalid_state()
	_max_separation = maxf(_max_separation, _stickman.get_max_joint_separation())
	_min_y = minf(_min_y, _stickman.get_center().y)

	match _phase:
		Phase.APEX:
			_step_apex()
		Phase.AIR_JUMP:
			_step_air_jump()
		Phase.COYOTE_8:
			_step_coyote(8)
		Phase.COYOTE_16:
			_step_coyote(16)
		Phase.BUFFER_12:
			_step_buffer(12)
		Phase.BUFFER_24:
			_step_buffer(24)
	_was_grounded = _stickman.is_grounded()

	if _phase_tick < PHASE_TICKS[_phase]:
		return
	_close_phase()
	var next: Phase = (_phase + 1) as Phase
	if next == Phase.DONE:
		metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
		metrics["invalid_state"] = _invalid
		if _invalid:
			_problems.append("estado no finito")
		if _max_separation > PEAK_SEPARATION:
			_problems.append("pico de separacion %.2f px" % _max_separation)
		finish(_problems.is_empty(), "; ".join(_problems))
	else:
		_begin_phase(next)


func _begin_phase(phase: Phase) -> void:
	if _stickman != null:
		_stickman.queue_free()
	_phase = phase
	_phase_tick = 0
	_release_jump = false
	_ground_jumps = 0
	_air_jumps = 0
	_was_grounded = false
	_land_tick = -1
	_settle_ticks = -1
	_air_press_tick = -1
	_second_flight = false
	_leave_tick = -1
	_buffer_pressed = false
	var on_ledge: bool = phase == Phase.COYOTE_8 or phase == Phase.COYOTE_16
	var start_x: float = LEDGE_START_X if on_ledge else OPEN_START_X
	_input = PlayerInput.new()
	_stickman = spawn_stickman(CONFIG, Vector2(start_x, -SPAWN_HEIGHT))
	_stickman.name = "P0_L%d" % phase
	_stickman.input = _input
	_stickman.jumped.connect(_on_jumped)
	_min_y = _stickman.get_center().y


func _tap_jump() -> void:
	_input.set_held(&"jump", true)
	_release_jump = true


func _on_jumped(air: bool) -> void:
	if air:
		_air_jumps += 1
	else:
		_ground_jumps += 1


func _step_apex() -> void:
	if _phase_tick == FIRST_JUMP_TICK:
		_stand_y = _stickman.get_center().y
		_min_y = _stand_y
		_tap_jump()
	elif _phase_tick > FIRST_JUMP_TICK + 10:
		if _land_tick < 0 and _stickman.is_grounded() and not _was_grounded:
			_land_tick = _phase_tick
		elif _land_tick >= 0 and _settle_ticks < 0 and _is_standing():
			_settle_ticks = _phase_tick - _land_tick


func _step_air_jump() -> void:
	var falling: bool = _stickman.get_velocity().y >= 0.0
	var airborne: bool = not _stickman.is_grounded()
	if _phase_tick == FIRST_JUMP_TICK:
		_tap_jump()
	elif _air_press_tick < 0 and _phase_tick > FIRST_JUMP_TICK + 10 and airborne and falling:
		# En el apice: salto aereo.
		_air_press_tick = _phase_tick
		_tap_jump()
	elif _air_press_tick >= 0 and _phase_tick == _air_press_tick + 20 and not _second_flight:
		# Tercera pulsacion en el mismo vuelo: no debe hacer nada.
		_tap_jump()
		metrics["air_jumps_after_extra_press"] = _air_jumps
	elif (
		_air_press_tick >= 0 and not _second_flight
		and _is_standing() and _phase_tick > _air_press_tick + 60
	):
		# De vuelta en el suelo: el salto aereo debe estar recargado.
		_second_flight = true
		_air_press_tick = -1
		_land_tick = _phase_tick
		_tap_jump()
	elif (
		_second_flight and _air_press_tick < 0
		and _phase_tick > _land_tick + 10 and airborne and falling
	):
		_air_press_tick = _phase_tick
		_tap_jump()


func _step_coyote(delay_ticks: int) -> void:
	if _phase_tick == 60:
		_input.move = Vector2.RIGHT
	if _leave_tick < 0:
		if _was_grounded and not _stickman.is_grounded() and _stickman.get_center().x > -60.0:
			_leave_tick = _phase_tick
	elif _phase_tick == _leave_tick + delay_ticks - 1:
		# _leave_tick es el primer tick sin suelo; pulsar `delay_ticks` ticks despues de dejar el borde.
		_tap_jump()
		_input.move = Vector2.ZERO


func _step_buffer(ticks_before_landing: int) -> void:
	var velocity_y: float = _stickman.get_velocity().y
	var airborne: bool = not _stickman.is_grounded()
	if _phase_tick == FIRST_JUMP_TICK:
		_tap_jump()
	elif (
		_air_press_tick < 0 and _phase_tick > FIRST_JUMP_TICK + 10
		and airborne and velocity_y >= 0.0
	):
		# Gastar el salto aereo en el apice, para que la siguiente pulsacion solo pueda ser de buffer.
		_air_press_tick = _phase_tick
		_tap_jump()
	elif _air_press_tick >= 0 and not _buffer_pressed and _phase_tick > _air_press_tick + 10:
		if airborne and velocity_y > 0.0 and _ticks_to_ground(velocity_y) <= ticks_before_landing:
			_buffer_pressed = true
			_tap_jump()


## Ticks que faltan para que la deteccion de suelo se active, cayendo a `velocity_y` (px/s, hacia abajo).
func _ticks_to_ground(velocity_y: float) -> float:
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var ground_hip_y: float = UPPER_FLOOR.position.y - CONFIG.stand_height - CONFIG.ground_enter_margin
	var drop: float = maxf(ground_hip_y - _stickman.get_center().y, 0.0)
	var seconds: float = (-velocity_y + sqrt(velocity_y * velocity_y + 2.0 * gravity * drop)) / gravity
	return seconds * Engine.physics_ticks_per_second


func _is_standing() -> bool:
	if not _stickman.is_grounded():
		return false
	var height_error: float = absf(_stickman.get_ground_distance() - CONFIG.stand_height)
	return height_error < 5.0 and _stickman.get_velocity().length() < 30.0


func _close_phase() -> void:
	match _phase:
		Phase.APEX:
			var apex: float = _stand_y - _min_y
			metrics["apex_px"] = snappedf(apex, 0.1)
			metrics["settle_ticks_after_landing"] = _settle_ticks
			if absf(apex - APEX_TARGET) > APEX_TOLERANCE:
				_problems.append(
					"apice de %.0f px (objetivo %.0f +-%.0f)" % [apex, APEX_TARGET, APEX_TOLERANCE]
				)
			if _settle_ticks < 0 or _settle_ticks > MAX_SETTLE_TICKS:
				_problems.append(
					"tarda %d ticks en volver a estar de pie (max %d)"
					% [_settle_ticks, MAX_SETTLE_TICKS]
				)
			_expect_jumps("apice", 1, 0)
		Phase.AIR_JUMP:
			metrics["air_phase_ground_jumps"] = _ground_jumps
			metrics["air_phase_air_jumps"] = _air_jumps
			var after_extra: int = metrics.get("air_jumps_after_extra_press", -1)
			if after_extra != 1:
				_problems.append(
					"salto aereo: tras la tercera pulsacion van %d saltos aereos (deberia ser 1)"
					% after_extra
				)
			_expect_jumps("salto aereo", 2, 2)
		Phase.COYOTE_8:
			metrics["coyote_8"] = "suelo %d, aire %d" % [_ground_jumps, _air_jumps]
			_expect_jumps("coyote 8", 1, 0)
		Phase.COYOTE_16:
			metrics["coyote_16"] = "suelo %d, aire %d" % [_ground_jumps, _air_jumps]
			_expect_jumps("coyote 16", 0, 1)
		Phase.BUFFER_12:
			metrics["buffer_12"] = "suelo %d, aire %d" % [_ground_jumps, _air_jumps]
			_expect_jumps("buffer 12", 2, 1)
		Phase.BUFFER_24:
			metrics["buffer_24"] = "suelo %d, aire %d" % [_ground_jumps, _air_jumps]
			_expect_jumps("buffer 24", 1, 1)


func _expect_jumps(label: String, ground: int, air: int) -> void:
	if _ground_jumps != ground or _air_jumps != air:
		_problems.append(
			"%s: %d saltos de suelo y %d aereos (se esperaban %d y %d)"
			% [label, _ground_jumps, _air_jumps, ground, air]
		)
