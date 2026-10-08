extends GutTest
## Cuentas de la camara de grupo (CameraFraming) y las fases en las que se enciende (CameraRig).

const SCREEN: Vector2 = Vector2(1920.0, 1080.0)
## Zona de muerte de level_test con el margen de CameraRig.
const LEVEL_LIMITS: Rect2 = Rect2(-1380.0, -1120.0, 2760.0, 1920.0)
const BIG_LIMITS: Rect2 = Rect2(-4000.0, -3000.0, 8000.0, 6000.0)
const TICK: float = 1.0 / 120.0

var _framing: CameraFraming = null


func before_each() -> void:
	_framing = CameraFraming.new()


func test_bounds_of_no_points_is_empty() -> void:
	assert_false(CameraFraming.bounds_of(PackedVector2Array()).has_area())


func test_bounds_of_wraps_every_point() -> void:
	var points: PackedVector2Array = PackedVector2Array(
		[Vector2(-330.0, -240.0), Vector2(100.0, -80.0), Vector2(330.0, 40.0)]
	)
	var box: Rect2 = CameraFraming.bounds_of(points)
	assert_eq(box.position, Vector2(-330.0, -240.0))
	assert_eq(box.end, Vector2(330.0, 40.0))


func test_box_of_adds_the_margins() -> void:
	var box: Rect2 = _framing.box_of(PackedVector2Array([Vector2(10.0, 20.0)]))
	assert_eq(box.position, Vector2(10.0 - _framing.margin_side, 20.0 - _framing.margin_top))
	assert_eq(box.end, Vector2(10.0 + _framing.margin_side, 20.0 + _framing.margin_bottom))


func test_fit_zoom_shows_the_whole_area() -> void:
	assert_almost_eq(CameraFraming.fit_zoom(Vector2(1600.0, 758.0), SCREEN), 1.2, 0.0001)
	assert_almost_eq(CameraFraming.fit_zoom(Vector2(960.0, 1080.0), SCREEN), 1.0, 0.0001)


func test_cover_zoom_keeps_the_view_inside_the_area() -> void:
	var zoom: float = CameraFraming.cover_zoom(LEVEL_LIMITS.size, SCREEN)
	assert_almost_eq(zoom, 1920.0 / 2760.0, 0.0001)
	var view: Rect2 = CameraFraming.view_rect(LEVEL_LIMITS.get_center(), zoom, SCREEN)
	assert_true(LEVEL_LIMITS.grow(0.01).encloses(view), "la vista cabe en los limites")


func test_view_rect_is_centered_and_scaled() -> void:
	var view: Rect2 = CameraFraming.view_rect(Vector2(100.0, -50.0), 0.5, SCREEN)
	assert_eq(view.size, Vector2(3840.0, 2160.0))
	assert_eq(view.get_center(), Vector2(100.0, -50.0))


func test_a_single_player_gets_the_closest_zoom() -> void:
	var box: Rect2 = _framing.box_of(PackedVector2Array([Vector2(-330.0, -216.0)]))
	assert_almost_eq(_framing.zoom_for(box.size, SCREEN, LEVEL_LIMITS), 1.1, 0.0001)


func test_four_players_at_the_corners_fit_with_margin() -> void:
	var points: PackedVector2Array = PackedVector2Array(
		[
			Vector2(-800.0, -560.0),
			Vector2(800.0, -560.0),
			Vector2(-800.0, 198.0),
			Vector2(800.0, 198.0),
		]
	)
	var box: Rect2 = _framing.box_of(points)
	var zoom: float = _framing.zoom_for(box.size, SCREEN, LEVEL_LIMITS)
	assert_between(zoom, 0.45, 1.1)
	var center: Vector2 = CameraFraming.clamp_center(box.get_center(), zoom, SCREEN, LEVEL_LIMITS)
	var view: Rect2 = CameraFraming.view_rect(center, zoom, SCREEN)
	for point: Vector2 in points:
		assert_true(view.grow(-200.0).has_point(point), "%s a mas de 200 px del borde" % point)


func test_players_too_far_apart_stop_at_the_minimum_zoom() -> void:
	var points: PackedVector2Array = PackedVector2Array(
		[Vector2(0.0, -1500.0), Vector2(0.0, 1500.0)]
	)
	var box: Rect2 = _framing.box_of(points)
	assert_almost_eq(_framing.zoom_for(box.size, SCREEN), 0.45, 0.0001, "sin limites")
	assert_almost_eq(_framing.zoom_for(box.size, SCREEN, BIG_LIMITS), 0.45, 0.0001, "nivel grande")


func test_a_small_level_raises_the_minimum_zoom() -> void:
	var points: PackedVector2Array = PackedVector2Array(
		[Vector2(-1200.0, -900.0), Vector2(1200.0, 600.0)]
	)
	var box: Rect2 = _framing.box_of(points)
	var zoom: float = _framing.zoom_for(box.size, SCREEN, LEVEL_LIMITS)
	assert_almost_eq(zoom, 1920.0 / 2760.0, 0.0001)
	var center: Vector2 = CameraFraming.clamp_center(box.get_center(), zoom, SCREEN, LEVEL_LIMITS)
	var view: Rect2 = CameraFraming.view_rect(center, zoom, SCREEN)
	assert_true(LEVEL_LIMITS.grow(0.01).encloses(view), "la vista no se sale de los limites")


func test_a_level_smaller_than_the_closest_view_stops_at_the_maximum_zoom() -> void:
	var tiny: Rect2 = Rect2(-400.0, -300.0, 800.0, 600.0)
	assert_almost_eq(_framing.zoom_for(Vector2(600.0, 480.0), SCREEN, tiny), 1.1, 0.0001)
	var center: Vector2 = CameraFraming.clamp_center(Vector2(300.0, 200.0), 1.1, SCREEN, tiny)
	assert_eq(center, tiny.get_center(), "vista mas grande que los limites: centrada en ellos")


func test_clamp_center_leaves_a_view_that_fits_alone() -> void:
	var center: Vector2 = Vector2(-330.0, -236.0)
	assert_eq(CameraFraming.clamp_center(center, 1.1, SCREEN, LEVEL_LIMITS), center)
	assert_eq(CameraFraming.clamp_center(center, 1.1, SCREEN, Rect2()), center, "sin limites")


func test_clamp_center_stops_at_the_limits() -> void:
	var center: Vector2 = CameraFraming.clamp_center(
		Vector2(1200.0, 580.0),
		1.1,
		SCREEN,
		LEVEL_LIMITS,
	)
	assert_almost_eq(center.x, 1380.0 - 1920.0 / 1.1 * 0.5, 0.01)
	assert_almost_eq(center.y, 800.0 - 1080.0 / 1.1 * 0.5, 0.01)
	var low: Vector2 = CameraFraming.clamp_center(
		Vector2(-5000.0, -5000.0),
		1.1,
		SCREEN,
		LEVEL_LIMITS,
	)
	assert_almost_eq(low.x, -1380.0 + 1920.0 / 1.1 * 0.5, 0.01)
	assert_almost_eq(low.y, -1120.0 + 1080.0 / 1.1 * 0.5, 0.01)


func test_clamp_center_on_one_axis_only() -> void:
	# A 0.6 la vista (3200 x 1800) es mas ancha que los limites pero no mas alta.
	var center: Vector2 = CameraFraming.clamp_center(
		Vector2(900.0, -100.0),
		0.6,
		SCREEN,
		LEVEL_LIMITS,
	)
	assert_almost_eq(center.x, LEVEL_LIMITS.get_center().x, 0.01)
	assert_almost_eq(center.y, -100.0, 0.01)


func test_random_groups_stay_in_range_inside_the_limits_and_in_view() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var fully_framed: int = 0
	for i: int in 300:
		var points: PackedVector2Array = PackedVector2Array()
		for j: int in rng.randi_range(1, 4):
			points.append(
				Vector2(rng.randf_range(-1260.0, 1260.0), rng.randf_range(-1000.0, 680.0))
			)
		var box: Rect2 = _framing.box_of(points)
		var zoom: float = _framing.zoom_for(box.size, SCREEN, LEVEL_LIMITS)
		var center: Vector2 = CameraFraming.clamp_center(
			box.get_center(),
			zoom,
			SCREEN,
			LEVEL_LIMITS,
		)
		var view: Rect2 = CameraFraming.view_rect(center, zoom, SCREEN)
		assert_between(zoom, 0.45, 1.1, "zoom del grupo %d" % i)
		assert_true(LEVEL_LIMITS.grow(0.01).encloses(view), "vista %d dentro de los limites" % i)
		# Un grupo que cabe con sus margenes a zoom_min o mas se ve entero, margenes incluidos,
		# salvo que este pegado al borde del nivel (ahi los limites mandan sobre el margen).
		var fits: bool = CameraFraming.fit_zoom(box.size, SCREEN) >= zoom - 0.0001
		if fits and center.is_equal_approx(box.get_center()):
			fully_framed += 1
			assert_true(view.grow(0.01).encloses(box), "grupo %d con todos sus margenes" % i)
	assert_gt(fully_framed, 20, "hay grupos que caben con todos sus margenes")


func test_spring_reaches_the_target_without_overshoot() -> void:
	var offset: float = -600.0
	var velocity: float = 0.0
	var max_step: float = 0.0
	for i: int in 120:
		var next: float = CameraFraming.spring_offset(offset, velocity, 8.0, TICK)
		velocity = CameraFraming.spring_velocity(offset, velocity, 8.0, TICK)
		max_step = maxf(max_step, absf(next - offset))
		offset = next
		assert_lte(offset, 0.0, "tick %d: no se pasa del objetivo" % i)
	assert_almost_eq(offset, 0.0, 2.0, "a 1 s esta en el objetivo")
	# Velocidad maxima de un muelle critico que parte de parado: distancia * omega / e.
	assert_almost_eq(max_step, 600.0 * 8.0 / exp(1.0) * TICK, 0.2)


func test_spring_does_not_depend_on_the_step_size() -> void:
	var offset: float = 250.0
	var velocity: float = -90.0
	for i: int in 24:
		var next: float = CameraFraming.spring_offset(offset, velocity, 6.0, TICK)
		velocity = CameraFraming.spring_velocity(offset, velocity, 6.0, TICK)
		offset = next
	assert_almost_eq(offset, CameraFraming.spring_offset(250.0, -90.0, 6.0, 0.2), 0.001)
	assert_almost_eq(velocity, CameraFraming.spring_velocity(250.0, -90.0, 6.0, 0.2), 0.001)


func test_spring_2d_matches_the_scalar_one() -> void:
	var offset: Vector2 = Vector2(300.0, -120.0)
	var velocity: Vector2 = Vector2(-40.0, 15.0)
	var moved: Vector2 = CameraFraming.spring_offset_2d(offset, velocity, 8.0, TICK)
	var speed: Vector2 = CameraFraming.spring_velocity_2d(offset, velocity, 8.0, TICK)
	assert_almost_eq(moved.x, CameraFraming.spring_offset(300.0, -40.0, 8.0, TICK), 0.001)
	assert_almost_eq(moved.y, CameraFraming.spring_offset(-120.0, 15.0, 8.0, TICK), 0.001)
	assert_almost_eq(speed.x, CameraFraming.spring_velocity(300.0, -40.0, 8.0, TICK), 0.001)
	assert_almost_eq(speed.y, CameraFraming.spring_velocity(-120.0, 15.0, 8.0, TICK), 0.001)


func test_group_mode_follows_the_match_phases() -> void:
	assert_false(CameraRig.wants_group(MatchState.Phase.LOBBY), "LOBBY")
	assert_false(CameraRig.wants_group(MatchState.Phase.LOADING), "LOADING")
	assert_true(CameraRig.wants_group(MatchState.Phase.COUNTDOWN), "COUNTDOWN")
	assert_true(CameraRig.wants_group(MatchState.Phase.PLAYING), "PLAYING")
	assert_true(CameraRig.wants_group(MatchState.Phase.ROUND_END), "ROUND_END")
	assert_true(CameraRig.wants_group(MatchState.Phase.MATCH_END), "MATCH_END")


func test_rig_zoom_range_is_the_one_of_the_plan() -> void:
	assert_eq(CameraRig.ZOOM_MIN, 0.45)
	assert_eq(CameraRig.ZOOM_MAX, 1.1)
