extends Scenario
## Knockback completo sobre un stickman controlado por un jugador: lanzado a 1080 y a 2600 px/s contra
## una pared (estando de pie) y contra el suelo a 45 grados (estando en el aire), queda aturdido 0.9 s (con el jugador intentando
## moverse y saltar, que debe ignorarse), recupera la fuerza y se levanta solo.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-2000.0, 0.0, 4000.0, 48.0)
const WALL_RECT: Rect2 = Rect2(300.0, -700.0, 48.0, 700.0)
const SPAWN_HEIGHT: float = 70.0
const KNOCK_TICK: int = 90
const HITSTUN_SECONDS: float = 0.9
const CASE_TICKS: int = 600
const SPEEDS: Array[float] = [1080.0, 2600.0, 1080.0, 2600.0]
const DIAGONAL: Vector2 = Vector2(0.7071, 0.7071)
const DIRECTIONS: Array[Vector2] = [Vector2.RIGHT, Vector2.RIGHT, DIAGONAL, DIAGONAL]
const CASE_NAMES: Array[String] = ["wall_1080", "wall_2600", "air_slam_1080", "air_slam_2600"]
## En los dos ultimos casos aparece en el aire y recibe el golpe mientras cae: asi el choque contra el
## suelo es real. De pie en el suelo, un golpe hacia abajo rebota hacia arriba (lo prueba test_hitstun).
const AIR_SPAWN_HEIGHT: float = 320.0
const AIR_KNOCK_TICK: int = 20

const PEAK_SEPARATION: float = 6.0
const SPEED_CEILING: float = 3250.0
const MAX_GET_UP_TICKS: int = 360
const MAX_STANDING_TILT: float = 0.3
const GEOMETRY_TOLERANCE: float = 1.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stickman: Stickman = null
var _input: PlayerInput = null
var _case: int = -1
var _case_tick: int = 0
var _release_jump: bool = false
var _jumps: int = 0
var _jumps_while_stunned: int = 0
var _facing_changed_while_stunned: bool = false
var _stun_ticks: int = 0
var _stun_end_tick: int = -1
var _ground_tick: int = -1
var _get_up_ticks: int = -1
var _lowest_hip: float = INF
var _max_tilt: float = 0.0
var _peak_separation: float = 0.0
var _max_speed: float = 0.0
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
	_input.end_tick()
	if _release_jump:
		_input.set_held(&"jump", false)
		_release_jump = false
	_case_tick += 1
	_measure()

	if _case_tick == _knock_tick():
		_stickman.apply_knockback(
			DIRECTIONS[_case] * SPEEDS[_case],
			HITSTUN_SECONDS,
			_stickman.get_center(),
		)
	# Durante el aturdimiento el jugador intenta correr a la izquierda y saltar: no debe pasar nada.
	if _case_tick == _knock_tick() + 10:
		_input.move = Vector2.LEFT
	elif _case_tick == _knock_tick() + 30:
		_input.set_held(&"jump", true)
		_release_jump = true
	elif _case_tick == _knock_tick() + 70:
		_input.move = Vector2.ZERO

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
	_release_jump = false
	_jumps = 0
	_jumps_while_stunned = 0
	_facing_changed_while_stunned = false
	_stun_ticks = 0
	_stun_end_tick = -1
	_ground_tick = -1
	_get_up_ticks = -1
	_lowest_hip = INF
	_max_tilt = 0.0
	_peak_separation = 0.0
	_max_speed = 0.0
	_tunnelled = 0
	_input = PlayerInput.new()
	var height: float = AIR_SPAWN_HEIGHT if index >= 2 else SPAWN_HEIGHT
	var start: Vector2 = Vector2(_rng.randf_range(-40.0, 40.0), -height)
	_stickman = spawn_stickman(CONFIG, start)
	_stickman.name = "P0_L%d" % index
	_stickman.input = _input
	_stickman.jumped.connect(_on_jumped)


func _knock_tick() -> int:
	return AIR_KNOCK_TICK if _case >= 2 else KNOCK_TICK


func _on_jumped(_air: bool) -> void:
	_jumps += 1
	if _stickman.is_stunned():
		_jumps_while_stunned += 1


func _measure() -> void:
	_invalid = _invalid or _stickman.has_invalid_state()
	_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
	_max_speed = maxf(_max_speed, _stickman.get_max_segment_speed())
	for segment: Segment in _stickman.segments:
		var center: Vector2 = segment.global_position
		var past_wall: bool = center.x > WALL_RECT.end.x + GEOMETRY_TOLERANCE
		past_wall = past_wall and center.y > WALL_RECT.position.y
		if past_wall or center.y > FLOOR_RECT.position.y + GEOMETRY_TOLERANCE:
			_tunnelled += 1

	if _case_tick > _knock_tick():
		# Cuanto llega a caer: altura minima de la cadera sobre el suelo e inclinacion maxima del pecho.
		_lowest_hip = minf(_lowest_hip, FLOOR_RECT.position.y - _stickman.get_center().y)
		var chest: Segment = _stickman.segments[Segment.Id.CHEST]
		_max_tilt = maxf(_max_tilt, absf(angle_difference(0.0, chest.global_rotation)))
	if _stickman.is_stunned():
		_stun_ticks += 1
		if _stickman.facing != 1:
			_facing_changed_while_stunned = true
	elif _stun_ticks > 0 and _stun_end_tick < 0:
		_stun_end_tick = _case_tick
	if _stun_end_tick >= 0 and _get_up_ticks < 0:
		# El plazo para levantarse cuenta desde que toca suelo ya sin aturdimiento.
		if _ground_tick < 0 and _stickman.is_grounded():
			_ground_tick = _case_tick
		if _ground_tick >= 0 and _is_standing():
			_get_up_ticks = _case_tick - _ground_tick


func _is_standing() -> bool:
	if not _stickman.is_grounded():
		return false
	var height_error: float = absf(_stickman.get_ground_distance() - CONFIG.stand_height)
	var chest: Segment = _stickman.segments[Segment.Id.CHEST]
	var tilt: float = absf(angle_difference(0.0, chest.global_rotation))
	return (
		height_error < 5.0 and tilt < MAX_STANDING_TILT and _stickman.get_velocity().length() < 30.0
	)


func _close_case() -> void:
	var label: String = CASE_NAMES[_case]
	metrics[label] = {
		"peak_separation_px": snappedf(_peak_separation, 0.01),
		"max_speed_px_s": snappedf(_max_speed, 1.0),
		"tunnelled_samples": _tunnelled,
		"stun_ticks": _stun_ticks,
		"jumps_while_stunned": _jumps_while_stunned,
		"get_up_ticks": _get_up_ticks,
		"lowest_hip_px": snappedf(_lowest_hip, 0.1),
		"max_chest_tilt_rad": snappedf(_max_tilt, 0.01),
		"standing_at_end": _is_standing(),
	}
	if _invalid:
		_problems.append("%s: estado no finito" % label)
	if _peak_separation > PEAK_SEPARATION:
		_problems.append("%s: pico de separacion %.2f px" % [label, _peak_separation])
	if _max_speed > SPEED_CEILING + 1.0:
		_problems.append("%s: un cuerpo llego a %.0f px/s" % [label, _max_speed])
	if _tunnelled > 0:
		_problems.append("%s: %d muestras al otro lado de la geometria" % [label, _tunnelled])
	var expected_stun: int = roundi(HITSTUN_SECONDS * Engine.physics_ticks_per_second)
	if absi(_stun_ticks - expected_stun) > 1:
		_problems.append(
			"%s: aturdido %d ticks (se esperaban %d)" % [label, _stun_ticks, expected_stun]
		)
	if _jumps_while_stunned > 0 or _facing_changed_while_stunned:
		_problems.append("%s: la entrada del jugador tuvo efecto durante el aturdimiento" % label)
	if _get_up_ticks < 0 or _get_up_ticks > MAX_GET_UP_TICKS:
		_problems.append(
			"%s: tarda %d ticks en levantarse (max %d)" % [label, _get_up_ticks, MAX_GET_UP_TICKS]
		)
	if not _is_standing():
		_problems.append("%s: no acaba de pie" % label)
