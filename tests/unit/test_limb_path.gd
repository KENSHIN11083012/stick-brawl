extends GutTest
## La geometria del dibujo del stickman (LimbPath) y como la usa StickmanView: cada brazo y pierna es
## una linea que pasa por sus articulaciones, el trazo y la cabeza salen de los datos, y todos los
## miembros llevan el mismo color.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const NEAR: float = 0.001


func _standing() -> PackedFloat32Array:
	return StickmanPuppet.make_standing_pose(CONFIG, Vector2(200.0, -100.0))


## Una pose de pie con un segmento girado.
func _bent(id: int, turn: float) -> PackedFloat32Array:
	var pose: PackedFloat32Array = _standing()
	pose[id * 3 + 2] = turn
	return pose


func _view_for(config: StickmanConfig, color: Color) -> StickmanView:
	var view: StickmanView = StickmanView.new()
	view.setup(config, color)
	add_child_autofree(view)
	return view


func _line(view: StickmanView, limb: int) -> Line2D:
	return view.get_node(NodePath(LimbPath.NAMES[limb])) as Line2D


func test_standing_arm_goes_shoulder_elbow_hand() -> void:
	var pose: PackedFloat32Array = _standing()
	var pivots: PackedVector2Array = CONFIG.get_pivot_offsets()
	var hip: Vector2 = Vector2(200.0, -100.0)
	var path: PackedVector2Array = LimbPath.raw_path(
		pose,
		CONFIG,
		LimbPath.Limb.ARM_NEAR,
		CONFIG.head_draw_radius,
	)
	assert_eq(path.size(), 3)
	assert_almost_eq(path[0], hip + pivots[StickmanConfig.Joint.SHOULDER_NEAR], Vector2(NEAR, NEAR))
	assert_almost_eq(path[1], hip + pivots[StickmanConfig.Joint.ELBOW_NEAR], Vector2(NEAR, NEAR))
	var hand: Vector2 = path[1] + Vector2(0.0, CONFIG.bone_lengths[Segment.Id.FOREARM_NEAR])
	assert_almost_eq(path[2], hand, Vector2(NEAR, NEAR))


func test_standing_leg_goes_hip_knee_foot_and_both_legs_start_together() -> void:
	var pose: PackedFloat32Array = _standing()
	var pivots: PackedVector2Array = CONFIG.get_pivot_offsets()
	var hip: Vector2 = Vector2(200.0, -100.0)
	var near: PackedVector2Array = LimbPath.raw_path(
		pose,
		CONFIG,
		LimbPath.Limb.LEG_NEAR,
		CONFIG.head_draw_radius,
	)
	var far: PackedVector2Array = LimbPath.raw_path(
		pose,
		CONFIG,
		LimbPath.Limb.LEG_FAR,
		CONFIG.head_draw_radius,
	)
	assert_almost_eq(near[0], hip + pivots[StickmanConfig.Joint.HIP_NEAR], Vector2(NEAR, NEAR))
	assert_eq(near[0], far[0], "las dos piernas nacen del mismo punto")
	assert_almost_eq(near[1], hip + pivots[StickmanConfig.Joint.KNEE_NEAR], Vector2(NEAR, NEAR))
	var foot: Vector2 = near[1] + Vector2(0.0, CONFIG.bone_lengths[Segment.Id.SHIN_NEAR])
	assert_almost_eq(near[2], foot, Vector2(NEAR, NEAR))


func test_torso_runs_from_the_head_to_the_hip_through_neck_and_waist() -> void:
	var pose: PackedFloat32Array = _standing()
	var pivots: PackedVector2Array = CONFIG.get_pivot_offsets()
	var hip: Vector2 = Vector2(200.0, -100.0)
	var path: PackedVector2Array = LimbPath.raw_path(
		pose,
		CONFIG,
		LimbPath.Limb.TORSO,
		CONFIG.head_draw_radius,
	)
	assert_eq(path.size(), 4)
	assert_almost_eq(path[1], hip + pivots[StickmanConfig.Joint.NECK], Vector2(NEAR, NEAR))
	assert_almost_eq(path[2], hip + pivots[StickmanConfig.Joint.WAIST], Vector2(NEAR, NEAR))
	assert_almost_eq(path[3].y, hip.y + CONFIG.bone_lengths[Segment.Id.HIP] * 0.5, NEAR)
	# Arranca dentro del circulo de la cabeza (sin hueco entre la cabeza y el cuello).
	var head: Vector2 = LimbPath.head_center(pose)
	assert_lte(path[0].distance_to(head), CONFIG.head_draw_radius)
	assert_gt(path[0].distance_to(head), 0.0)


func test_a_bent_elbow_joins_both_bones_at_their_midpoint() -> void:
	# Se gira el antebrazo: sus extremos ya no coinciden con los del brazo, y la linea pasa por medio.
	var pose: PackedFloat32Array = _bent(Segment.Id.FOREARM_NEAR, 1.2)
	var upper_end: Vector2 = LimbPath.segment_end(pose, CONFIG, Segment.Id.UPPER_ARM_NEAR, 1.0)
	var fore_start: Vector2 = LimbPath.segment_end(pose, CONFIG, Segment.Id.FOREARM_NEAR, -1.0)
	assert_gt(upper_end.distance_to(fore_start), 1.0, "con la pose girada los huesos se separan")
	var path: PackedVector2Array = LimbPath.raw_path(
		pose,
		CONFIG,
		LimbPath.Limb.ARM_NEAR,
		CONFIG.head_draw_radius,
	)
	assert_almost_eq(path[1], (upper_end + fore_start) * 0.5, Vector2(NEAR, NEAR))
	assert_almost_eq(
		path[2],
		LimbPath.segment_end(pose, CONFIG, Segment.Id.FOREARM_NEAR, 1.0),
		Vector2(NEAR, NEAR),
	)


func test_smooth_with_zero_corner_is_the_same_line() -> void:
	var path: PackedVector2Array = PackedVector2Array(
		[Vector2(0.0, 0.0), Vector2(0.0, 20.0), Vector2(15.0, 30.0)]
	)
	assert_eq(LimbPath.smooth(path, 0.0, 4), path)
	assert_eq(LimbPath.smooth(path, 5.0, 0), path)
	assert_eq(LimbPath.smooth(PackedVector2Array([Vector2.ZERO, Vector2.ONE]), 5.0, 4).size(), 2)


func test_smooth_keeps_the_ends_and_stays_close_to_the_joints() -> void:
	var path: PackedVector2Array = PackedVector2Array(
		[Vector2(0.0, 0.0), Vector2(0.0, 20.0), Vector2(18.0, 30.0), Vector2(20.0, 60.0)]
	)
	var corner: float = 5.0
	var line: PackedVector2Array = LimbPath.smooth(path, corner, 4)
	assert_eq(line[0], path[0])
	assert_eq(line[line.size() - 1], path[path.size() - 1])
	assert_eq(line.size(), 2 + 2 * 5, "dos dobleces de 5 puntos y los dos extremos")
	for index: int in range(1, path.size() - 1):
		assert_lte(
			LimbPath.distance_to_line(path[index], line),
			corner * 0.5 + NEAR,
			"la curva roza la articulacion %d" % index,
		)
	# Y ningun punto se sale del casco de la linea original mas alla del grosor de una esquina.
	for point: Vector2 in line:
		assert_lte(LimbPath.distance_to_line(point, path), corner * 0.5 + NEAR)


func test_smooth_leaves_straight_joints_alone() -> void:
	var path: PackedVector2Array = PackedVector2Array(
		[Vector2(0.0, 0.0), Vector2(0.0, 20.0), Vector2(0.0, 44.0)]
	)
	assert_eq(LimbPath.smooth(path, 5.0, 4), path, "un brazo estirado no gasta puntos")


func test_short_bones_limit_the_rounding() -> void:
	var path: PackedVector2Array = PackedVector2Array(
		[Vector2(0.0, 0.0), Vector2(0.0, 2.0), Vector2(2.0, 2.0)]
	)
	var line: PackedVector2Array = LimbPath.smooth(path, 5.0, 4)
	assert_lte(LimbPath.distance_to_line(path[1], line), 1.0)
	for point: Vector2 in line:
		assert_gte(point.y, -NEAR)
		assert_lte(point.y, 2.0 + NEAR)


func test_get_line_follows_the_pose_and_the_data() -> void:
	var pose: PackedFloat32Array = _bent(Segment.Id.SHIN_NEAR, -1.0)
	var line: PackedVector2Array = LimbPath.get_line(pose, CONFIG, LimbPath.Limb.LEG_NEAR)
	var raw: PackedVector2Array = LimbPath.raw_path(
		pose,
		CONFIG,
		LimbPath.Limb.LEG_NEAR,
		CONFIG.head_draw_radius,
	)
	assert_eq(line[0], raw[0])
	assert_eq(line[line.size() - 1], raw[2])
	assert_lte(LimbPath.distance_to_line(raw[1], line), CONFIG.limb_corner_px * 0.5 + NEAR)
	var sharp: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	sharp.limb_corner_px = 0.0
	assert_eq(
		LimbPath.get_line(pose, sharp, LimbPath.Limb.LEG_NEAR),
		raw,
		"sin suavizado, esquina viva",
	)


func test_default_proportions_follow_the_original() -> void:
	var head_diameter: float = CONFIG.head_draw_radius * 2.0
	assert_between(CONFIG.line_width / head_diameter, 0.2, 0.34, "trazo de 1/4 a 1/3 de la cabeza")
	assert_between(CONFIG.get_total_height() / head_diameter, 5.5, 7.5, "cabeza de ~1/6 del cuerpo")
	assert_lt(CONFIG.head_draw_radius, CONFIG.radii[Segment.Id.HEAD], "mas pequena que la fisica")
	assert_eq(CONFIG.validate(), PackedStringArray())


func test_all_limbs_and_the_head_share_one_flat_color() -> void:
	for color: Color in PlayerRegistry.COLORS:
		var view: StickmanView = _view_for(CONFIG, color)
		var expected: Color = StickmanView.body_color(color, CONFIG.draw_peak)
		var strongest: float = maxf(maxf(expected.r, expected.g), expected.b)
		assert_almost_eq(strongest, CONFIG.draw_peak, 0.0001)
		assert_almost_eq(expected.h, color.h, 0.002, "mismo tono")
		for limb: int in LimbPath.COUNT:
			assert_eq(_line(view, limb).default_color, expected, "%s" % LimbPath.NAMES[limb])
		assert_eq((view.get_node("Head") as Polygon2D).color, expected)


func test_stroke_and_head_come_from_the_data() -> void:
	var custom: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	custom.line_width = 7.0
	custom.head_draw_radius = 12.0
	var view: StickmanView = _view_for(custom, Color(0.2, 0.8, 0.3))
	for limb: int in LimbPath.COUNT:
		assert_almost_eq(_line(view, limb).width, 7.0, NEAR)
	assert_almost_eq((view.get_node("Head") as Polygon2D).polygon[0].length(), 12.0, NEAR)
	assert_eq(Crown.get_lift(custom), 12.0 + Crown.HEAD_GAP, "la corona sigue a la cabeza dibujada")
	assert_eq(Crown.get_lift(CONFIG), CONFIG.head_draw_radius + Crown.HEAD_GAP)


func test_far_side_darkening_is_optional_data() -> void:
	var custom: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	custom.far_side_darken = 0.3
	var view: StickmanView = _view_for(custom, Color(1.0, 0.3, 0.3))
	assert_lt(
		_line(view, LimbPath.Limb.ARM_FAR).default_color.r,
		_line(view, LimbPath.Limb.ARM_NEAR).default_color.r,
	)
	assert_lt(
		_line(view, LimbPath.Limb.LEG_FAR).default_color.r,
		_line(view, LimbPath.Limb.LEG_NEAR).default_color.r,
	)
	assert_eq(
		_line(view, LimbPath.Limb.TORSO).default_color,
		_line(view, LimbPath.Limb.ARM_NEAR).default_color,
	)


func test_a_limb_can_glow_on_its_own() -> void:
	var view: StickmanView = _view_for(CONFIG, Color(0.2, 0.4, 1.0))
	var before: Color = _line(view, LimbPath.Limb.ARM_FAR).default_color
	view._limb_glow[LimbPath.Limb.ARM_NEAR] = 0.5
	view._apply_colors()
	assert_almost_eq(_line(view, LimbPath.Limb.ARM_NEAR).default_color.b, before.b * 1.5, 0.0001)
	assert_eq(_line(view, LimbPath.Limb.ARM_FAR).default_color, before, "los demas no cambian")
	assert_eq(_line(view, LimbPath.Limb.LEG_NEAR).default_color, before)


func test_the_view_redraws_once_per_frame_not_once_per_pose() -> void:
	var view: StickmanView = _view_for(CONFIG, Color.WHITE)
	var pose: PackedFloat32Array = _standing()
	view.set_pose(pose)
	assert_eq(_line(view, LimbPath.Limb.ARM_NEAR).points.size(), 0, "aun no se ha rehecho")
	view._process(0.0)
	assert_gt(_line(view, LimbPath.Limb.ARM_NEAR).points.size(), 2)
	# Dos poses seguidas dentro del mismo frame: se dibuja la ultima.
	view.set_pose(_bent(Segment.Id.FOREARM_NEAR, 0.5))
	var latest: PackedFloat32Array = _bent(Segment.Id.FOREARM_NEAR, 1.0)
	view.set_pose(latest)
	view._process(0.0)
	assert_eq(
		_line(view, LimbPath.Limb.ARM_NEAR).points,
		LimbPath.get_line(latest, CONFIG, LimbPath.Limb.ARM_NEAR),
	)
	assert_false(view.is_processing())
