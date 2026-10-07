extends Scenario
## Prueba los musculos y los limites sin gravedad, con el stickman flotando:
##   fase 1 (control): fuerza muscular 0 -> NO debe alcanzar la pose (prueba de que mueven los musculos);
##   fase 2: fuerza 1 hacia la pose de salto desde un giro inicial aleatorio -> debe alcanzarla y aquietarse;
##   fase 3: cambio a la pose de pie -> debe alcanzarla (y es lo que se ve en la captura).

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const START: Vector2 = Vector2(0.0, -330.0)
const MAX_SPIN: float = 6.0

const LIMP_TICKS: int = 120
const HOLD_TICKS: int = 360
const STAND_TICKS: int = 180
const REACH_TICK: int = 120
const QUIET_FROM_TICK: int = 240

const MAX_REACH_ERROR: float = 0.10
const MAX_QUIET_SPEED: float = 0.5
const MIN_LIMP_ERROR: float = 0.5
const MAX_LIMIT_EXCESS: float = 0.35
const PEAK_SEPARATION: float = 6.0

var _stickman: Stickman = null
var _players: Node = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _error_at_reach: float = -1.0
var _quiet_speed_sum: float = 0.0
var _quiet_samples: int = 0
var _max_separation: float = 0.0
var _max_limit_excess: float = 0.0
var _invalid: bool = false


func max_ticks() -> int:
	return LIMP_TICKS + HOLD_TICKS + STAND_TICKS


func setup() -> void:
	var main: Node = get_tree().current_scene
	var level: Level = LEVEL_SCENE.instantiate() as Level
	level.name = "Level"
	main.get_node("World/LevelSlot").add_child(level)
	(main.get_node("CameraRig") as FixedCamera).frame(level.get_camera_rect())
	_players = main.get_node("World/Players")
	_rng.seed = seed_value
	_spawn(0.0)


func step(tick: int) -> void:
	_invalid = _invalid or _stickman.has_invalid_state()
	_max_separation = maxf(_max_separation, _stickman.get_max_joint_separation())

	if tick == LIMP_TICKS:
		metrics["limp_error_rad"] = snappedf(_stickman.get_pose_error(), 0.001)
		_stickman.queue_free()
		_spawn(1.0)
		return
	if tick < LIMP_TICKS:
		return

	var hold_tick: int = tick - LIMP_TICKS
	if hold_tick <= HOLD_TICKS:
		_max_limit_excess = maxf(_max_limit_excess, _stickman.get_max_limit_excess())
		if hold_tick == REACH_TICK:
			_error_at_reach = _stickman.get_pose_error()
		if hold_tick > QUIET_FROM_TICK:
			_quiet_speed_sum += _stickman.get_mean_angular_speed()
			_quiet_samples += 1
		if hold_tick == HOLD_TICKS:
			_stickman.set_target_pose(PoseLibrary.stand())
		return

	if tick < max_ticks():
		return
	_report()


func _spawn(strength: float) -> void:
	_stickman = Stickman.create(CONFIG, 0, START, Color(1.0, 0.85, 0.2))
	_stickman.name = "P0_L%d" % int(strength)
	_stickman.muscle_strength = strength
	_stickman.set_target_pose(PoseLibrary.jump_rise())
	for segment: Segment in _stickman.segments:
		segment.gravity_scale = 0.0
	_players.add_child(_stickman)
	for segment: Segment in _stickman.segments:
		segment.angular_velocity = _rng.randf_range(-MAX_SPIN, MAX_SPIN)


func _report() -> void:
	var limp_error: float = metrics["limp_error_rad"]
	var quiet_speed: float = _quiet_speed_sum / maxi(_quiet_samples, 1)
	var stand_error: float = _stickman.get_pose_error()
	metrics["error_at_tick_120_rad"] = snappedf(_error_at_reach, 0.001)
	metrics["quiet_angular_speed_rad_s"] = snappedf(quiet_speed, 0.001)
	metrics["stand_error_rad"] = snappedf(stand_error, 0.001)
	metrics["max_limit_excess_rad"] = snappedf(_max_limit_excess, 0.001)
	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.001)
	metrics["invalid_state"] = _invalid

	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if limp_error < MIN_LIMP_ERROR:
		problems.append(
			"sin fuerza muscular el error es %.2f rad (deberia ser > %.1f)"
			% [limp_error, MIN_LIMP_ERROR]
		)
	if _error_at_reach > MAX_REACH_ERROR:
		problems.append(
			"error %.3f rad en el tick %d (max %.2f)"
			% [_error_at_reach, REACH_TICK, MAX_REACH_ERROR]
		)
	if quiet_speed > MAX_QUIET_SPEED:
		problems.append(
			"velocidad angular media %.2f rad/s (max %.1f)" % [quiet_speed, MAX_QUIET_SPEED]
		)
	if stand_error > MAX_REACH_ERROR:
		problems.append(
			"error %.3f rad en la pose de pie (max %.2f)" % [stand_error, MAX_REACH_ERROR]
		)
	if _max_limit_excess > MAX_LIMIT_EXCESS:
		problems.append(
			"una articulacion se salio %.2f rad de su rango (max %.2f)"
			% [_max_limit_excess, MAX_LIMIT_EXCESS]
		)
	if _max_separation > PEAK_SEPARATION:
		problems.append(
			"pico de separacion %.2f px (max %.1f)" % [_max_separation, PEAK_SEPARATION]
		)
	finish(problems.is_empty(), "; ".join(problems))
