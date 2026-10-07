extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")


func test_config_is_valid() -> void:
	var problems: PackedStringArray = CONFIG.validate()
	assert_eq(problems.size(), 0, "problemas: %s" % ", ".join(problems))


func test_body_measures_match_the_spec() -> void:
	assert_almost_eq(CONFIG.get_total_height(), 110.0, 0.01, "altura de pie")
	assert_almost_eq(CONFIG.get_total_mass(), 11.8, 0.01, "masa total")
	assert_almost_eq(CONFIG.get_hip_height(), 55.0, 0.01, "cadera sobre la planta del pie")


func test_mass_ratio_is_at_most_five_to_one() -> void:
	var lightest: float = INF
	var heaviest: float = 0.0
	for mass: float in CONFIG.masses:
		lightest = minf(lightest, mass)
		heaviest = maxf(heaviest, mass)
	assert_lte(heaviest / lightest, 5.001)


func test_inertias_match_the_spec() -> void:
	assert_almost_eq(CONFIG.get_inertia(Segment.Id.HEAD), 50.0, 0.5)
	assert_almost_eq(CONFIG.get_inertia(Segment.Id.CHEST), 363.0, 0.5)
	assert_almost_eq(CONFIG.get_inertia(Segment.Id.HIP), 171.0, 0.5)
	assert_almost_eq(CONFIG.get_inertia(Segment.Id.UPPER_ARM_NEAR), 42.4, 0.1)
	assert_almost_eq(CONFIG.get_inertia(Segment.Id.FOREARM_FAR), 35.3, 0.1)
	assert_almost_eq(CONFIG.get_inertia(Segment.Id.THIGH_NEAR), 90.7, 0.1)
	assert_almost_eq(CONFIG.get_inertia(Segment.Id.SHIN_FAR), 72.5, 0.1)


func test_every_segment_except_the_hip_hangs_from_exactly_one_joint() -> void:
	var parents_per_segment: PackedInt32Array = PackedInt32Array()
	parents_per_segment.resize(Segment.COUNT)
	for joint: int in StickmanConfig.JOINT_COUNT:
		parents_per_segment[StickmanConfig.JOINT_CHILD[joint]] += 1
	for segment: int in Segment.COUNT:
		var expected: int = 0 if segment == Segment.Id.HIP else 1
		assert_eq(parents_per_segment[segment], expected, "%s" % Segment.NAMES[segment])


func test_every_pivot_sits_on_an_end_of_its_child_bone() -> void:
	var centers: PackedVector2Array = CONFIG.get_center_offsets()
	var pivots: PackedVector2Array = CONFIG.get_pivot_offsets()
	for joint: int in StickmanConfig.JOINT_COUNT:
		var child: int = StickmanConfig.JOINT_CHILD[joint]
		var distance: float = pivots[joint].distance_to(centers[child])
		assert_almost_eq(
			distance,
			CONFIG.bone_lengths[child] * 0.5,
			0.001,
			"%s" % StickmanConfig.JOINT_NAMES[joint],
		)


func test_near_and_far_limbs_are_symmetric() -> void:
	var centers: PackedVector2Array = CONFIG.get_center_offsets()
	assert_eq(centers[Segment.Id.UPPER_ARM_NEAR], centers[Segment.Id.UPPER_ARM_FAR])
	assert_eq(centers[Segment.Id.FOREARM_NEAR], centers[Segment.Id.FOREARM_FAR])
	assert_eq(centers[Segment.Id.THIGH_NEAR], centers[Segment.Id.THIGH_FAR])
	assert_eq(centers[Segment.Id.SHIN_NEAR], centers[Segment.Id.SHIN_FAR])


func test_built_stickman_has_eleven_bodies_and_ten_joints() -> void:
	var stickman: Stickman = Stickman.create(CONFIG, 2, Vector2(100.0, -50.0), Color.WHITE)
	assert_eq(stickman.segments.size(), 11)
	assert_eq(stickman.joints.size(), 10)
	assert_eq(stickman.position, Vector2(100.0, -50.0), "la raiz queda en el punto de aparicion")
	for id: int in Segment.COUNT:
		var segment: Segment = stickman.segments[id]
		assert_eq(segment.segment_id, id, "orden de Segment.Id")
		assert_eq(segment.collision_layer, Layers.BODY_P3, "capa del jugador 2")
		assert_eq(segment.collision_mask, Layers.WORLD, "solo choca con el mundo")
		assert_eq(segment.get_parent(), stickman, "hijo directo de la raiz")
	for joint: PinJoint2D in stickman.joints:
		assert_false(joint.angular_limit_enabled, "sin limites del motor")
		assert_false(joint.motor_enabled, "sin motor del motor")
	stickman.free()
