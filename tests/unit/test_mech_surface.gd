extends GutTest
## Suelo que se mueve (MechSurface): lo que dice una superficie del punto que pisa un stickman
## (si es suyo, a que velocidad va, hacia donde mira su cara), el rayo con que se decide si un
## titere va subido, el reloj con que un cuerpo sigue la hora de la ronda tick a tick, y cuanto
## se agarra Balance a un suelo inclinado. Sin simular: son cuentas.

const TICK: float = 1.0 / 120.0
const SIZE: Vector2 = Vector2(200.0, 32.0)


func _make_surface(at: Vector2, angle: float = 0.0, kinematic: bool = false) -> MechSurface:
	var surface: MechSurface = MechSurface.create(SIZE, false, kinematic)
	var body: StaticBody2D = surface.get_body()
	body.position = at
	body.rotation = angle
	add_child_autofree(body)
	return surface

# --- MechSurface ---


func test_surface_knows_its_points_and_the_ground_velocity() -> void:
	var surface: MechSurface = _make_surface(Vector2(500.0, 100.0))
	assert_true(MechSurface.has_any())
	assert_true(MechSurface.get_live().has(surface))
	var top: Vector2 = Vector2(540.0, 84.0)
	assert_true(surface.has_point(top))
	assert_false(surface.has_point(Vector2(540.0, 60.0)))
	assert_true(surface.has_point(Vector2(540.0, 76.0), MechSurface.TOUCH_TOLERANCE))
	assert_eq(MechSurface.find_at(top), surface)
	assert_null(MechSurface.find_at(Vector2(540.0, -200.0)))
	assert_eq(surface.get_normal_at(top), Vector2.UP)
	assert_eq(surface.get_normal_at(Vector2(540.0, 116.0)), Vector2.DOWN)
	assert_eq(surface.get_normal_at(Vector2(600.0, 100.0)), Vector2.RIGHT)
	surface.linear_velocity = Vector2(150.0, -20.0)
	assert_eq(surface.get_velocity_at(top), Vector2(150.0, -20.0))
	# Girando a 1 rad/s, un punto 40 px a la derecha del centro baja a 40 px/s.
	surface.linear_velocity = Vector2.ZERO
	surface.angular_velocity = 1.0
	var spin: Vector2 = surface.get_velocity_at(Vector2(540.0, 100.0))
	assert_almost_eq(spin.x, 0.0, 0.001)
	assert_almost_eq(spin.y, 40.0, 0.001)
	surface.angular_velocity = 0.0
	surface.belt_speed = 140.0
	assert_eq(surface.get_velocity_at(top), Vector2(140.0, 0.0), "la cinta arrastra a lo largo")


func test_tilted_surface_reports_its_normal() -> void:
	var surface: MechSurface = _make_surface(Vector2.ZERO, deg_to_rad(30.0))
	var normal: Vector2 = surface.get_normal_at(Vector2(0.0, -16.0))
	assert_almost_eq(normal.x, sin(deg_to_rad(30.0)), 0.0001, "cuesta abajo hacia la derecha")
	assert_almost_eq(normal.y, -cos(deg_to_rad(30.0)), 0.0001)
	assert_almost_eq(atan2(normal.x, -normal.y), deg_to_rad(30.0), 0.0001)


func test_ray_drop_measures_the_fall_onto_a_box() -> void:
	var flat: Transform2D = Transform2D(0.0, Vector2(0.0, 100.0))
	assert_almost_eq(MechSurface.ray_drop(flat, SIZE, Vector2(30.0, 28.0), 84.0), 56.0, 0.001)
	assert_eq(MechSurface.ray_drop(flat, SIZE, Vector2(30.0, -50.0), 84.0), MechSurface.NO_HIT)
	assert_eq(MechSurface.ray_drop(flat, SIZE, Vector2(130.0, 28.0), 84.0), MechSurface.NO_HIT)
	assert_eq(
		MechSurface.ray_drop(flat, SIZE, Vector2(0.0, 100.0), 84.0),
		MechSurface.NO_HIT,
		"dentro",
	)
	assert_eq(
		MechSurface.ray_drop(flat, SIZE, Vector2(0.0, 140.0), 84.0),
		MechSurface.NO_HIT,
		"debajo",
	)
	# Girada 90 grados es una columna de 32 de ancho y 200 de alto.
	var upright: Transform2D = Transform2D(PI * 0.5, Vector2(0.0, 100.0))
	assert_almost_eq(MechSurface.ray_drop(upright, SIZE, Vector2(10.0, -50.0), 84.0), 50.0, 0.001)
	assert_eq(MechSurface.ray_drop(upright, SIZE, Vector2(30.0, -50.0), 84.0), MechSurface.NO_HIT)

# --- El reloj del cuerpo ---


func test_clock_ticks_exactly_while_the_round_clock_agrees() -> void:
	var clock: MechSurface.Clock = MechSurface.Clock.new()
	assert_eq(clock.advance(1000, TICK), 1000.0, "la primera vez se pone en hora")
	assert_true(clock.snapped)
	var previous: float = clock.time_ms
	for tick: int in range(1, 600):
		# El reloj de red en ms enteros, como en una corrida por ticks.
		@warning_ignore("integer_division")
		var elapsed_ms: int = 1000 + tick * 1000 / 120
		var time_ms: float = clock.advance(elapsed_ms, TICK)
		assert_false(clock.snapped)
		assert_almost_eq(time_ms - previous, 1000.0 * TICK, 0.05, "tick %d" % tick)
		assert_almost_eq(time_ms, float(elapsed_ms), 2.0)
		previous = time_ms


func test_clock_catches_up_slowly_and_snaps_when_far() -> void:
	var clock: MechSurface.Clock = MechSurface.Clock.new()
	clock.advance(0, TICK)
	# El reloj de red va 40 ms por delante: se acerca sin saltos, mas deprisa que un tick por tick.
	var elapsed: float = 40.0
	var previous: float = clock.time_ms
	for tick: int in 600:
		elapsed += 1000.0 * TICK
		var time_ms: float = clock.advance(roundi(elapsed), TICK)
		assert_false(clock.snapped)
		var step: float = time_ms - previous
		assert_between(step, 1000.0 * TICK * 0.75, 1000.0 * TICK * 1.25)
		previous = time_ms
	assert_almost_eq(clock.time_ms, elapsed, 2.0, "en 5 s ya va en hora")
	clock.advance(roundi(elapsed) + 3000, TICK)
	assert_true(clock.snapped, "un salto de 3 s se corrige de golpe")
	assert_eq(clock.time_ms, float(roundi(elapsed) + 3000))

# --- Balance en cuesta ---


func test_slope_grip_fades_between_the_two_angles() -> void:
	assert_eq(Balance.compute_slide(0.0), 0.0)
	assert_eq(Balance.compute_slide(deg_to_rad(Balance.SLIDE_START_DEGREES)), 0.0)
	assert_eq(Balance.compute_slide(deg_to_rad(-20.0)), 0.0)
	assert_eq(Balance.compute_slide(deg_to_rad(Balance.SLIDE_FULL_DEGREES)), 1.0)
	assert_eq(Balance.compute_slide(deg_to_rad(-80.0)), 1.0)
	var middle: float = (Balance.SLIDE_START_DEGREES + Balance.SLIDE_FULL_DEGREES) * 0.5
	assert_almost_eq(Balance.compute_slide(deg_to_rad(middle)), 0.5, 0.0001)
	assert_eq(Balance.compute_slope_pull(980.0, 0.0), 0.0, "en llano la cuesta no tira")
	assert_eq(Balance.compute_slope_pull(980.0, deg_to_rad(15.0)), 0.0)
	assert_almost_eq(
		Balance.compute_slope_pull(980.0, deg_to_rad(60.0)),
		980.0 * sin(PI / 3.0) * 0.5,
		0.01,
	)
	assert_lt(
		Balance.compute_slope_pull(980.0, deg_to_rad(-60.0)),
		0.0,
		"cuesta abajo a la izquierda",
	)
