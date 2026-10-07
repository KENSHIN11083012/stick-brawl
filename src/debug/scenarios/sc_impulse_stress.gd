extends Scenario
## Lanza un stickman aturdido (fuerza muscular 0.1) a 1080 y a 2600 px/s contra una pared de 48 px
## y contra el suelo a 45 grados. Mide lo que hace falta para el knockback: que las articulaciones
## aguanten, que nadie atraviese la geometria y que el tope de velocidad se respete.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-2000.0, 0.0, 4000.0, 48.0)
const WALL_RECT: Rect2 = Rect2(300.0, -700.0, 48.0, 700.0)
const START: Vector2 = Vector2(0.0, -150.0)
const CASE_TICKS: int = 240
const SETTLE_FROM_TICK: int = 120
const STUN_STRENGTH: float = 0.1
const SPEEDS: Array[float] = [1080.0, 2600.0, 1080.0, 2600.0]
const DIAGONAL: Vector2 = Vector2(0.7071, 0.7071)
const DIRECTIONS: Array[Vector2] = [Vector2.RIGHT, Vector2.RIGHT, DIAGONAL, DIAGONAL]
const CASE_NAMES: Array[String] = ["wall_1080", "wall_2600", "floor45_1080", "floor45_2600"]

const PEAK_SEPARATION: float = 6.0
const SETTLED_SEPARATION: float = 1.0
const SPEED_CEILING: float = 3250.0
const LAUNCH_MIN_RATIO: float = 0.97
const LAUNCH_MAX_RATIO: float = 1.01
const GEOMETRY_TOLERANCE: float = 1.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stickman: Stickman = null
var _case: int = -1
var _case_tick: int = 0
var _peak_separation: float = 0.0
var _settled_separation: float = 0.0
var _max_speed: float = 0.0
var _launch_ratio: float = 0.0
var _tunnelled: int = 0
var _invalid: bool = false
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return CASE_TICKS * SPEEDS.size() + 1


func setup() -> void:
	frame_camera(Rect2(-700.0, -560.0, 1400.0, 700.0))
	add_static_box(FLOOR_RECT)
	add_static_box(WALL_RECT)
	_rng.seed = seed_value
	_start_case(0)


func step(_tick: int) -> void:
	_case_tick += 1
	_measure()
	if _case_tick < CASE_TICKS:
		return
	_close_case()
	if _case + 1 < SPEEDS.size():
		_start_case(_case + 1)
	else:
		finish(_problems.is_empty(), "; ".join(_problems))


func _start_case(index: int) -> void:
	if _stickman != null:
		_stickman.queue_free()
	_case = index
	_case_tick = 0
	_peak_separation = 0.0
	_settled_separation = 0.0
	_max_speed = 0.0
	_launch_ratio = 0.0
	_tunnelled = 0
	var start: Vector2 = START + Vector2(0.0, _rng.randf_range(-20.0, 20.0))
	_stickman = spawn_stickman(CONFIG, start)
	_stickman.name = "P0_L%d" % index
	_stickman.muscle_strength = STUN_STRENGTH
	for segment: Segment in _stickman.segments:
		segment.angular_velocity = _rng.randf_range(-2.0, 2.0)
	_stickman.set_uniform_velocity(DIRECTIONS[index] * SPEEDS[index])


func _measure() -> void:
	_invalid = _invalid or _stickman.has_invalid_state()
	var separation: float = _stickman.get_max_joint_separation()
	_peak_separation = maxf(_peak_separation, separation)
	if _case_tick >= SETTLE_FROM_TICK:
		_settled_separation = maxf(_settled_separation, separation)
	_max_speed = maxf(_max_speed, _stickman.get_max_segment_speed())
	if _case_tick == 1:
		var hip_speed: float = _stickman.segments[Segment.Id.HIP].linear_velocity.length()
		_launch_ratio = hip_speed / SPEEDS[_case]
	for segment: Segment in _stickman.segments:
		var center: Vector2 = segment.global_position
		var past_wall: bool = center.x > WALL_RECT.end.x + GEOMETRY_TOLERANCE
		past_wall = past_wall and center.y > WALL_RECT.position.y
		var under_floor: bool = center.y > FLOOR_RECT.position.y + GEOMETRY_TOLERANCE
		if past_wall or under_floor:
			_tunnelled += 1


func _close_case() -> void:
	var label: String = CASE_NAMES[_case]
	metrics[label] = {
		"peak_separation_px": snappedf(_peak_separation, 0.01),
		"settled_separation_px": snappedf(_settled_separation, 0.01),
		"max_speed_px_s": snappedf(_max_speed, 1.0),
		"launch_ratio": snappedf(_launch_ratio, 0.001),
		"tunnelled_samples": _tunnelled,
	}
	if _invalid:
		_problems.append("%s: estado no finito" % label)
	if _peak_separation > PEAK_SEPARATION:
		_problems.append("%s: pico de separacion %.2f px" % [label, _peak_separation])
	if _settled_separation > SETTLED_SEPARATION:
		_problems.append("%s: separacion %.2f px tras asentarse" % [label, _settled_separation])
	if _max_speed > SPEED_CEILING + 1.0:
		_problems.append("%s: un cuerpo llego a %.0f px/s" % [label, _max_speed])
	if _launch_ratio < LAUNCH_MIN_RATIO or _launch_ratio > LAUNCH_MAX_RATIO:
		_problems.append(
			"%s: tras lanzar, la cadera va al %.1f %% de lo pedido" % [label, _launch_ratio * 100.0]
		)
	if _tunnelled > 0:
		_problems.append("%s: %d muestras al otro lado de la geometria" % [label, _tunnelled])
