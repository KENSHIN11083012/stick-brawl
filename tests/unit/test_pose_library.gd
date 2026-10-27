extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const RIGHT: int = 1
const LEFT: int = -1


func test_every_pose_has_one_angle_per_segment() -> void:
	assert_eq(PoseLibrary.stand().size(), Segment.COUNT)
	assert_eq(PoseLibrary.jump_rise().size(), Segment.COUNT)
	assert_eq(PoseLibrary.fall().size(), Segment.COUNT)
	for pose: PoseLibrary.AttackPose in PoseLibrary.AttackPose.values():
		assert_eq(PoseLibrary.attack_prep(pose).size(), Segment.COUNT)
		assert_eq(PoseLibrary.attack_strike(pose).size(), Segment.COUNT)


func test_mirrored_pose_has_opposite_angles() -> void:
	var pose: PackedFloat32Array = PoseLibrary.jump_rise()
	for segment: int in Segment.COUNT:
		var right: float = CONFIG.to_godot_angle(segment, pose[segment], RIGHT)
		var left: float = CONFIG.to_godot_angle(segment, pose[segment], LEFT)
		assert_almost_eq(left, -right, 0.0001, "%s" % Segment.NAMES[segment])


func test_forward_means_towards_facing_for_hanging_and_upright_bones() -> void:
	# Un muslo cuelga: hacia delante (derecha) es rotacion negativa en Godot.
	var thigh: float = CONFIG.to_godot_angle(Segment.Id.THIGH_NEAR, 30.0, RIGHT)
	assert_lt(thigh, 0.0, "rotacion negativa")
	assert_gt(_tip_x(Vector2.DOWN, thigh), 0.0, "el pie va hacia la derecha")
	# El pecho apunta hacia arriba: inclinarse hacia delante es rotacion positiva.
	var chest: float = CONFIG.to_godot_angle(Segment.Id.CHEST, 30.0, RIGHT)
	assert_gt(_tip_x(Vector2.UP, chest), 0.0, "el cuello va hacia la derecha")
	# Mirando a la izquierda, ambos van hacia la izquierda.
	assert_lt(_tip_x(Vector2.DOWN, CONFIG.to_godot_angle(Segment.Id.THIGH_NEAR, 30.0, LEFT)), 0.0)
	assert_lt(_tip_x(Vector2.UP, CONFIG.to_godot_angle(Segment.Id.CHEST, 30.0, LEFT)), 0.0)


func test_limit_range_flips_when_facing_left() -> void:
	for joint: int in StickmanConfig.JOINT_COUNT:
		var right: Vector2 = CONFIG.get_limit_range(joint, RIGHT)
		var left: Vector2 = CONFIG.get_limit_range(joint, LEFT)
		assert_lte(right.x, right.y, "%s: minimo <= maximo" % StickmanConfig.JOINT_NAMES[joint])
		assert_almost_eq(left.x, -right.y, 0.0001)
		assert_almost_eq(left.y, -right.x, 0.0001)


func test_knee_only_bends_backwards() -> void:
	# Mirando a la derecha la pantorrilla solo puede ir hacia atras (izquierda) respecto al muslo.
	var knee: Vector2 = CONFIG.get_limit_range(StickmanConfig.Joint.KNEE_NEAR, RIGHT)
	assert_almost_eq(knee.x, 0.0, 0.0001, "no se dobla hacia delante")
	assert_lt(_tip_x(Vector2.DOWN, knee.y), 0.0, "el pie va hacia atras")


func test_standing_pose_is_inside_every_joint_limit() -> void:
	var pose: PackedFloat32Array = PoseLibrary.stand()
	for joint: int in StickmanConfig.JOINT_COUNT:
		var child: int = StickmanConfig.JOINT_CHILD[joint]
		var parent: int = StickmanConfig.JOINT_PARENT[joint]
		var relative: float = CONFIG.to_godot_angle(child, pose[child], RIGHT)
		# Si el hijo se da en espacio mundo, su angulo relativo es respecto al objetivo del padre.
		if CONFIG.muscle_spaces[child] == Muscles.Space.WORLD:
			relative -= CONFIG.to_godot_angle(parent, pose[parent], RIGHT)
		var limits: Vector2 = CONFIG.get_limit_range(joint, RIGHT)
		assert_between(
			relative,
			limits.x - 0.0001,
			limits.y + 0.0001,
			"%s" % StickmanConfig.JOINT_NAMES[joint],
		)


func test_attack_poses_are_inside_every_joint_limit() -> void:
	for column: PoseLibrary.AttackPose in PoseLibrary.AttackPose.values():
		_assert_inside_limits(PoseLibrary.attack_prep(column), "preparacion %d" % column)
		_assert_inside_limits(PoseLibrary.attack_strike(column), "golpe %d" % column)


func test_punch_follows_the_plan_table() -> void:
	var prep: PackedFloat32Array = PoseLibrary.attack_prep(PoseLibrary.AttackPose.PUNCH)
	var strike: PackedFloat32Array = PoseLibrary.attack_strike(PoseLibrary.AttackPose.PUNCH)
	assert_eq(prep[Segment.Id.HIP], 0.0)
	assert_eq(strike[Segment.Id.HIP], 8.0)
	assert_eq(prep[Segment.Id.CHEST], -10.0)
	assert_eq(strike[Segment.Id.CHEST], 15.0)
	assert_eq(prep[Segment.Id.UPPER_ARM_NEAR], -30.0)
	assert_eq(strike[Segment.Id.UPPER_ARM_NEAR], 85.0)
	assert_eq(prep[Segment.Id.FOREARM_NEAR], 110.0)
	assert_eq(strike[Segment.Id.FOREARM_NEAR], 5.0)
	for pose: PackedFloat32Array in [prep, strike]:
		assert_eq(pose[Segment.Id.UPPER_ARM_FAR], 20.0)
	assert_eq(prep[Segment.Id.THIGH_NEAR], 10.0)
	assert_eq(prep[Segment.Id.THIGH_FAR], -15.0)
	assert_eq(prep[Segment.Id.SHIN_NEAR], -15.0)
	assert_eq(prep[Segment.Id.SHIN_FAR], -15.0)
	# Golpe (P6c): zancada, la pierna de delante adelantada y doblada, la de atras estirada atras.
	assert_eq(strike[Segment.Id.THIGH_NEAR], 35.0)
	assert_eq(strike[Segment.Id.SHIN_NEAR], -30.0)
	assert_eq(strike[Segment.Id.THIGH_FAR], -35.0)
	assert_eq(strike[Segment.Id.SHIN_FAR], -5.0)


func test_attack_pose_ids_are_known() -> void:
	assert_true(PoseLibrary.has_attack_pose(PoseLibrary.AttackPose.PUNCH))
	assert_false(PoseLibrary.has_attack_pose(-1))
	assert_false(PoseLibrary.has_attack_pose(PoseLibrary.AttackPose.size()))


func _assert_inside_limits(pose: PackedFloat32Array, label: String) -> void:
	for joint: int in StickmanConfig.JOINT_COUNT:
		var child: int = StickmanConfig.JOINT_CHILD[joint]
		var parent: int = StickmanConfig.JOINT_PARENT[joint]
		var relative: float = CONFIG.to_godot_angle(child, pose[child], RIGHT)
		if CONFIG.muscle_spaces[child] == Muscles.Space.WORLD:
			relative -= CONFIG.to_godot_angle(parent, pose[parent], RIGHT)
		var limits: Vector2 = CONFIG.get_limit_range(joint, RIGHT)
		assert_between(
			relative,
			limits.x - 0.0001,
			limits.y + 0.0001,
			"%s: %s" % [label, StickmanConfig.JOINT_NAMES[joint]],
		)


## Componente X del extremo de un hueso que en reposo apunta a `rest` y se gira `angle`.
func _tip_x(rest: Vector2, angle: float) -> float:
	return rest.rotated(angle).x
