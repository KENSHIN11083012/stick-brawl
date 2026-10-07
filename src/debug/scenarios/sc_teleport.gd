extends Scenario
## Teletransporta un stickman vivo 200 px varias veces (lo que hara la habilidad Blink), quieto y en
## movimiento. Debe aparecer en el sitio pedido, con la misma velocidad y sin estirar articulaciones.
## No es obligatoria para elegir motor: decide si Blink es viable o pasa a ser un impulso aereo.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const START: Vector2 = Vector2(-300.0, 0.0)
const JUMPS: int = 6
const JUMP_EVERY_TICKS: int = 90
const JUMP_DISTANCE: float = 200.0
const DRIFT_SPEED: float = 300.0
const CHECK_AFTER_TICKS: int = 3

const PEAK_SEPARATION: float = 6.0
const MAX_POSITION_ERROR: float = 8.0
const MAX_SPEED_CHANGE: float = 30.0

var _stickman: Stickman = null
var _expected: Vector2 = Vector2.ZERO
var _velocity_before: Vector2 = Vector2.ZERO
var _jump: int = 0
var _jump_tick: int = -1
var _max_separation: float = 0.0
var _max_position_error: float = 0.0
var _max_speed_change: float = 0.0
var _invalid: bool = false


func max_ticks() -> int:
	return (JUMPS + 1) * JUMP_EVERY_TICKS


func setup() -> void:
	frame_camera(Rect2(-700.0, -300.0, 1400.0, 600.0))
	_stickman = spawn_stickman(CONFIG, START)
	_stickman.name = "P0_L0"
	for segment: Segment in _stickman.segments:
		segment.gravity_scale = 0.0


func step(tick: int) -> void:
	_invalid = _invalid or _stickman.has_invalid_state()
	_max_separation = maxf(_max_separation, _stickman.get_max_joint_separation())

	if tick % JUMP_EVERY_TICKS == 0 and _jump < JUMPS:
		# Los saltos pares se hacen parado; los impares, desplazandose a 300 px/s.
		var moving: bool = _jump % 2 == 1
		_stickman.set_uniform_velocity(Vector2(DRIFT_SPEED, 0.0) if moving else Vector2.ZERO)
		var direction: float = 1.0 if _jump % 2 == 0 else -1.0
		var offset: Vector2 = Vector2(JUMP_DISTANCE * direction, 0.0)
		_velocity_before = Vector2(DRIFT_SPEED, 0.0) if moving else Vector2.ZERO
		var travel: Vector2 = _velocity_before * (
			float(CHECK_AFTER_TICKS) / Engine.physics_ticks_per_second
		)
		_expected = _stickman.get_center() + offset + travel
		_stickman.teleport(offset)
		_jump += 1
		_jump_tick = tick
	elif _jump_tick >= 0 and tick == _jump_tick + CHECK_AFTER_TICKS:
		var position_error: float = _stickman.get_center().distance_to(_expected)
		var speed_change: float = (_stickman.get_velocity() - _velocity_before).length()
		_max_position_error = maxf(_max_position_error, position_error)
		_max_speed_change = maxf(_max_speed_change, speed_change)

	if tick < max_ticks():
		return
	metrics["jumps"] = _jump
	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
	metrics["max_position_error_px"] = snappedf(_max_position_error, 0.01)
	metrics["max_speed_change_px_s"] = snappedf(_max_speed_change, 0.1)
	metrics["invalid_state"] = _invalid
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if _max_separation > PEAK_SEPARATION:
		problems.append("pico de separacion %.2f px" % _max_separation)
	if _max_position_error > MAX_POSITION_ERROR:
		problems.append("aparece a %.1f px de donde debia" % _max_position_error)
	if _max_speed_change > MAX_SPEED_CHANGE:
		problems.append("la velocidad cambia %.0f px/s al teletransportar" % _max_speed_change)
	finish(problems.is_empty(), "; ".join(problems))
