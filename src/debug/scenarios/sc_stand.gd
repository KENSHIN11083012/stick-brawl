extends Scenario
## El stickman aparece un poco por encima del suelo, cae, se queda de pie 10 s y recibe un empujon
## lateral a mitad. Debe sostener la cadera a su altura, con el torso vertical y los pies apoyados,
## y recuperarse del empujon.

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const TICKS: int = 1200
const SETTLE_TICKS: int = 120
const PUSH_TICK: int = 300
const RECOVER_TICKS: int = 90
const MIN_PUSH: float = 50.0
const MAX_PUSH: float = 150.0

const MAX_HEIGHT_ERROR: float = 5.0
const MAX_CHEST_TILT: float = 0.15
const MAX_FOOT_GAP: float = 4.0
const MAX_FINAL_SPEED: float = 20.0
const PEAK_SEPARATION: float = 6.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stickman: Stickman = null
var _grounded_at_spawn: bool = true
var _max_height_error: float = 0.0
var _max_height_error_tick: int = 0
var _ungrounded_ticks: int = 0
var _max_foot_gap: float = 0.0
var _max_separation: float = 0.0
var _recover_speed: float = 0.0
var _push: float = 0.0
var _invalid: bool = false


func max_ticks() -> int:
	return TICKS


func setup() -> void:
	var level: Level = add_level(LEVEL_SCENE)
	_rng.seed = seed_value
	var points: Array[SpawnPoint] = level.get_spawn_points()
	var point: SpawnPoint = points[seed_value % points.size()]
	_stickman = spawn_stickman(CONFIG, point.global_position)
	_stickman.name = "P0_L0"
	metrics["spawn_index"] = point.index


func step(tick: int) -> void:
	_invalid = _invalid or _stickman.has_invalid_state()
	_max_separation = maxf(_max_separation, _stickman.get_max_joint_separation())
	if tick == 1:
		_grounded_at_spawn = _stickman.is_grounded()
	if tick == PUSH_TICK:
		var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
		_push = side * _rng.randf_range(MIN_PUSH, MAX_PUSH)
		_stickman.set_uniform_velocity(Vector2(_push, 0.0))
	if tick == PUSH_TICK + RECOVER_TICKS:
		_recover_speed = absf(_stickman.get_velocity().x)

	var recovering: bool = tick >= PUSH_TICK and tick < PUSH_TICK + RECOVER_TICKS
	if tick >= SETTLE_TICKS and not recovering:
		if not _stickman.is_grounded():
			_ungrounded_ticks += 1
		else:
			var error: float = absf(_stickman.get_ground_distance() - CONFIG.stand_height)
			if error > _max_height_error:
				_max_height_error = error
				_max_height_error_tick = tick
			# Los pies deben tocar el suelo: la parte mas baja del cuerpo, a la altura del suelo.
			var ground_y: float = _stickman.get_center().y + _stickman.get_ground_distance()
			_max_foot_gap = maxf(_max_foot_gap, absf(ground_y - _stickman.get_bottom_y()))
	if tick < TICKS:
		return

	var chest_tilt: float = absf(
		angle_difference(0.0, _stickman.segments[Segment.Id.CHEST].global_rotation)
	)
	var final_speed: float = _stickman.get_velocity().length()
	metrics["push_px_s"] = snappedf(_push, 0.1)
	metrics["grounded_at_spawn"] = _grounded_at_spawn
	metrics["ungrounded_ticks"] = _ungrounded_ticks
	metrics["max_height_error_px"] = snappedf(_max_height_error, 0.01)
	metrics["max_height_error_tick"] = _max_height_error_tick
	metrics["max_foot_gap_px"] = snappedf(_max_foot_gap, 0.01)
	metrics["chest_tilt_rad"] = snappedf(chest_tilt, 0.001)
	metrics["speed_90_ticks_after_push_px_s"] = snappedf(_recover_speed, 0.1)
	metrics["final_speed_px_s"] = snappedf(final_speed, 0.1)
	metrics["pose_error_rad"] = snappedf(_stickman.get_pose_error(), 0.001)
	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
	metrics["invalid_state"] = _invalid
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if _grounded_at_spawn:
		problems.append("is_grounded() era verdadero en el aire, al aparecer")
	if _ungrounded_ticks > 0:
		problems.append("%d ticks sin suelo estando de pie" % _ungrounded_ticks)
	if _max_height_error > MAX_HEIGHT_ERROR:
		problems.append(
			"cadera a %.1f px de su altura en el tick %d (max %.0f)"
			% [_max_height_error, _max_height_error_tick, MAX_HEIGHT_ERROR]
		)
	if chest_tilt > MAX_CHEST_TILT:
		problems.append("pecho inclinado %.2f rad (max %.2f)" % [chest_tilt, MAX_CHEST_TILT])
	if _max_foot_gap > MAX_FOOT_GAP:
		problems.append(
			"los pies quedan a %.1f px del suelo (max %.0f)" % [_max_foot_gap, MAX_FOOT_GAP]
		)
	if final_speed > MAX_FINAL_SPEED:
		problems.append("sigue moviendose a %.0f px/s al final" % final_speed)
	if _max_separation > PEAK_SEPARATION:
		problems.append("pico de separacion %.2f px" % _max_separation)
	finish(problems.is_empty(), "; ".join(problems))
