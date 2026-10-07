extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const DELTA: float = 1.0 / 120.0

var _locomotion: Locomotion
var _input: PlayerInput


func before_each() -> void:
	_locomotion = Locomotion.new()
	_input = PlayerInput.new()


func test_no_input_stands_still_facing_right() -> void:
	_locomotion.update(CONFIG, _input, true, Vector2(0.0, 0.0), DELTA)
	assert_eq(_locomotion.target_speed, 0.0)
	assert_eq(_locomotion.facing, 1)
	assert_eq(_locomotion.pose, PoseLibrary.stand())


func test_move_sets_speed_and_facing() -> void:
	_input.move = Vector2.RIGHT
	_locomotion.update(CONFIG, _input, true, Vector2(0.0, 0.0), DELTA)
	assert_eq(_locomotion.target_speed, CONFIG.run_speed)
	assert_eq(_locomotion.facing, 1)
	_input.move = Vector2.LEFT
	_locomotion.update(CONFIG, _input, true, Vector2(0.0, 0.0), DELTA)
	assert_eq(_locomotion.target_speed, -CONFIG.run_speed)
	assert_eq(_locomotion.facing, -1)


func test_facing_is_kept_after_releasing() -> void:
	_input.move = Vector2.LEFT
	_locomotion.update(CONFIG, _input, true, Vector2(0.0, 0.0), DELTA)
	_input.move = Vector2.ZERO
	_locomotion.update(CONFIG, _input, true, Vector2(-200.0, 0.0), DELTA)
	assert_eq(_locomotion.facing, -1, "sigue mirando a la izquierda")
	assert_eq(_locomotion.target_speed, 0.0)


func test_small_stick_values_are_ignored() -> void:
	_input.move = Vector2(CONFIG.move_deadzone * 0.5, 0.0)
	_locomotion.update(CONFIG, _input, true, Vector2(0.0, 0.0), DELTA)
	assert_eq(_locomotion.target_speed, 0.0)
	assert_eq(_locomotion.pose, PoseLibrary.stand())


func test_analog_stick_scales_the_speed() -> void:
	_input.move = Vector2(0.5, 0.0)
	_locomotion.update(CONFIG, _input, true, Vector2(0.0, 0.0), DELTA)
	assert_almost_eq(_locomotion.target_speed, CONFIG.run_speed * 0.5, 0.001)


func test_airborne_pose_depends_on_vertical_speed() -> void:
	_input.move = Vector2.RIGHT
	_locomotion.update(CONFIG, _input, false, Vector2(300.0, -200.0), DELTA)
	assert_eq(_locomotion.pose, PoseLibrary.jump_rise(), "subiendo")
	_locomotion.update(CONFIG, _input, false, Vector2(300.0, 200.0), DELTA)
	assert_eq(_locomotion.pose, PoseLibrary.fall(), "cayendo")
	assert_eq(
		_locomotion.target_speed,
		CONFIG.run_speed,
		"la velocidad pedida se mantiene en el aire",
	)


func test_cadence_follows_speed_within_limits() -> void:
	assert_eq(
		Locomotion.get_cadence(CONFIG, 0.0),
		CONFIG.run_cadence_min,
		"al arrancar, cadencia minima",
	)
	assert_almost_eq(Locomotion.get_cadence(CONFIG, 140.0), 140.0 / CONFIG.run_stride, 0.001)
	assert_almost_eq(Locomotion.get_cadence(CONFIG, -140.0), 140.0 / CONFIG.run_stride, 0.001)
	assert_eq(Locomotion.get_cadence(CONFIG, 5000.0), CONFIG.run_cadence_max)


func test_run_cycle_advances_and_resets_when_stopping() -> void:
	_input.move = Vector2.RIGHT
	for tick: int in 30:
		_locomotion.update(CONFIG, _input, true, Vector2(CONFIG.run_speed, 0.0), DELTA)
	assert_gt(_locomotion.get_phase(), 0.0)
	_input.move = Vector2.ZERO
	_locomotion.update(CONFIG, _input, true, Vector2(0.0, 0.0), DELTA)
	assert_eq(_locomotion.get_phase(), 0.0)


func test_run_pose_legs_move_in_opposite_phase() -> void:
	for step: int in 16:
		var pose: PackedFloat32Array = PoseLibrary.run(TAU * step / 16.0)
		assert_almost_eq(pose[Segment.Id.THIGH_NEAR], -pose[Segment.Id.THIGH_FAR], 0.001)
		assert_almost_eq(pose[Segment.Id.UPPER_ARM_NEAR], -pose[Segment.Id.UPPER_ARM_FAR], 0.001)
		# Cada brazo acompana a la pierna contraria.
		assert_lte(pose[Segment.Id.UPPER_ARM_NEAR] * pose[Segment.Id.THIGH_NEAR], 0.0)


func test_run_pose_stays_inside_joint_limits() -> void:
	for step: int in 32:
		var pose: PackedFloat32Array = PoseLibrary.run(TAU * step / 32.0)
		for joint: int in StickmanConfig.JOINT_COUNT:
			var child: int = StickmanConfig.JOINT_CHILD[joint]
			var parent: int = StickmanConfig.JOINT_PARENT[joint]
			var relative: float = CONFIG.to_godot_angle(child, pose[child], 1)
			if CONFIG.muscle_spaces[child] == Muscles.Space.WORLD:
				relative -= CONFIG.to_godot_angle(parent, pose[parent], 1)
			var limits: Vector2 = CONFIG.get_limit_range(joint, 1)
			assert_between(
				relative,
				limits.x - 0.0001,
				limits.y + 0.0001,
				"%s en la fase %d" % [StickmanConfig.JOINT_NAMES[joint], step],
			)
