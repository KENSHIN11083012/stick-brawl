extends GutTest
## Plataformas que se mueven (MechPlatform y sus datos, MechPath): donde esta cada una es funcion
## pura de la hora de la ronda (mismo reloj, misma posicion; periodo y fase), lo que llega a ocupar,
## las tres del nivel de prueba y lo que se desplaza un titere que va subido. Lo que depende de la
## fisica (viajar encima sin resbalar, correr, saltar) lo prueban los escenarios mech_platform y
## mech_spin; la superficie y el reloj del cuerpo, test_mech_surface.gd.

const SIZE: Vector2 = Vector2(200.0, 32.0)


func _make_path(travel: Vector2, period_ms: int, phase_ms: int = 0) -> MechPath:
	var path: MechPath = MechPath.new()
	path.travel = travel
	path.period_ms = period_ms
	path.phase_ms = phase_ms
	return path


func _make_platform(center: Vector2, path: MechPath) -> MechPlatform:
	var platform: MechPlatform = MechPlatform.new()
	platform.setup(1, HazardAnchor.Kind.PLATFORM, Rect2(center - SIZE * 0.5, SIZE), null)
	platform.configure(path)
	return platform

# --- MechPath: la funcion del reloj ---


func test_shuttle_is_a_pure_function_of_the_round_clock() -> void:
	var path: MechPath = _make_path(Vector2(240.0, 0.0), 4000)
	for time_ms: float in [-7000.0, -1.0, 0.0, 333.3, 1000.0, 2000.0, 3999.0, 123456.5]:
		assert_eq(path.get_offset_at(time_ms), path.get_offset_at(time_ms), "misma hora")
		assert_almost_eq(
			path.get_offset_at(time_ms).x,
			path.get_offset_at(time_ms + 4000.0).x,
			0.001,
			"se repite cada periodo (%.1f)" % time_ms,
		)
		assert_eq(path.get_offset_at(time_ms).y, 0.0)
	assert_eq(path.get_offset_at(0.0), Vector2.ZERO, "a la hora 0, en el ancla")
	assert_almost_eq(path.get_offset_at(1000.0).x, 120.0, 0.001, "a un cuarto, a medio camino")
	assert_almost_eq(
		path.get_offset_at(2000.0).x,
		240.0,
		0.001,
		"a medio periodo, en el otro extremo",
	)
	assert_almost_eq(path.get_offset_at(3000.0).x, 120.0, 0.001)
	assert_almost_eq(
		path.get_offset_at(-2000.0).x,
		240.0,
		0.001,
		"la cuenta atras sigue la funcion",
	)
	assert_almost_eq(path.get_max_speed(), 240.0 * PI / 4.0, 0.001)


func test_phase_shifts_the_shuttle_and_never_leaves_the_segment() -> void:
	var path: MechPath = _make_path(Vector2(0.0, -240.0), 5000, 1250)
	assert_eq(path.get_offset_at(1250.0), Vector2.ZERO, "en el ancla a la hora de su fase")
	assert_almost_eq(path.get_offset_at(3750.0).y, -240.0, 0.001)
	for step: int in 400:
		var offset: Vector2 = path.get_offset_at(step * 37.0 - 3000.0)
		assert_eq(offset.x, 0.0)
		assert_between(offset.y, -240.0001, 0.0001)


func test_spin_turns_once_per_period_and_backwards_when_negative() -> void:
	var path: MechPath = MechPath.new()
	path.period_ms = 0
	path.spin_period_ms = 8000
	assert_eq(path.get_offset_at(1234.0), Vector2.ZERO, "sin periodo no se desplaza")
	assert_eq(path.get_angle_at(0.0), 0.0)
	assert_almost_eq(path.get_angle_at(2000.0), PI * 0.5, 0.0001)
	assert_almost_eq(absf(path.get_angle_at(4000.0)), PI, 0.0001)
	assert_almost_eq(path.get_angle_at(6000.0), -PI * 0.5, 0.0001)
	assert_almost_eq(path.get_angle_at(8000.0 + 500.0), path.get_angle_at(500.0), 0.0001)
	assert_almost_eq(path.get_max_spin(), TAU / 8.0, 0.0001)
	assert_false(path.is_oneway(), "una que gira es solida")
	path.spin_period_ms = -8000
	assert_almost_eq(path.get_angle_at(2000.0), -PI * 0.5, 0.0001)


func test_swing_rocks_between_its_limits() -> void:
	var path: MechPath = MechPath.new()
	path.period_ms = 0
	path.spin_period_ms = 4000
	path.swing_degrees = 30.0
	assert_almost_eq(path.get_angle_at(0.0), 0.0, 0.0001)
	assert_almost_eq(path.get_angle_at(1000.0), deg_to_rad(30.0), 0.0001)
	assert_almost_eq(path.get_angle_at(3000.0), deg_to_rad(-30.0), 0.0001)
	for step: int in 200:
		assert_between(path.get_angle_at(step * 53.0), deg_to_rad(-30.001), deg_to_rad(30.001))


func test_path_validation() -> void:
	assert_eq(MechPath.new().validate().size(), 0, "los valores por defecto valen")
	var still: MechPath = _make_path(Vector2.ZERO, 0)
	assert_gt(still.validate().size(), 0, "ni se desplaza ni gira")
	var no_travel: MechPath = _make_path(Vector2.ZERO, 4000)
	assert_gt(no_travel.validate().size(), 0)
	var wild: MechPath = MechPath.new()
	wild.spin_period_ms = 1000
	wild.swing_degrees = 120.0
	assert_gt(wild.validate().size(), 0)

# --- MechPlatform ---


func test_platform_follows_its_path_from_its_anchor() -> void:
	var platform: MechPlatform = _make_platform(
		Vector2(100.0, -150.0),
		_make_path(Vector2(240.0, 0.0), 4000),
	)
	autofree(platform)
	assert_false(platform.hurts(), "no hace dano")
	assert_eq(platform.get_center_at(0), Vector2(100.0, -150.0))
	assert_almost_eq(platform.get_center_at(2000).x, 340.0, 0.001)
	assert_eq(platform.describe_at(1000), "220.00,-150.00,0.00")
	assert_eq(platform.describe_at(1000), platform.describe_at(5000))
	var reach: Rect2 = platform.get_reach_rect()
	assert_almost_eq(reach.position.x, 0.0, 0.001)
	assert_almost_eq(reach.end.x, 440.0, 0.001)
	assert_almost_eq(reach.position.y, -166.0, 0.001)
	assert_almost_eq(reach.end.y, -134.0, 0.001)
	for step: int in 300:
		var time_ms: float = step * 41.0
		var box: Rect2 = Rect2(platform.get_body_transform_at(time_ms).origin - SIZE * 0.5, SIZE)
		assert_true(reach.grow(0.001).encloses(box), "a los %.0f ms" % time_ms)


func test_spinning_platform_reaches_a_circle() -> void:
	var path: MechPath = MechPath.new()
	path.period_ms = 0
	path.spin_period_ms = 8000
	var platform: MechPlatform = _make_platform(Vector2.ZERO, path)
	autofree(platform)
	var half_diagonal: float = SIZE.length() * 0.5
	assert_almost_eq(platform.get_reach_rect().size.x, 2.0 * half_diagonal, 0.001)
	assert_almost_eq(platform.get_body_transform_at(2000.0).get_rotation(), PI * 0.5, 0.0001)
	assert_eq(platform.get_body_transform_at(2000.0).origin, Vector2.ZERO)


func test_test_level_declares_three_platforms() -> void:
	assert_true(LevelLoader.has_level(LevelLoader.LEVEL_MECH))
	assert_eq(LevelLoader.get_level_count(), 6, "no entra en la lista de niveles")
	assert_eq(LevelLoader.get_level_name(LevelLoader.LEVEL_MECH), "Mecanicas (prueba)")
	assert_eq(LevelLoader.get_round_level(LevelLoader.LEVEL_MECH, 3), LevelLoader.LEVEL_MECH)
	assert_eq(LevelLoader.get_round_level(LevelLoader.LEVEL_04, 1), LevelLoader.LEVEL_04)
	assert_eq(LevelLoader.get_round_level(LevelLoader.LEVEL_04, 3), LevelLoader.LEVEL_TEST)
	assert_false(LevelLoader.has_level(199))
	var level: Level = LevelLoader.get_scene(LevelLoader.LEVEL_MECH).instantiate() as Level
	add_child_autofree(level)
	# Como nivel solo le sobra anchura (no cabe en pantalla: es un banco de pruebas).
	for problem: String in level.validate():
		assert_true(problem.begins_with("el encuadre"), problem)
	var traps: Array[Trap] = TrapAuthority.build_traps(level)
	assert_gte(traps.size(), 3)
	for index: int in 3:
		autofree(traps[index])
		var platform: MechPlatform = traps[index] as MechPlatform
		assert_not_null(platform, "la trampa %d es una plataforma" % (index + 1))
		assert_eq(platform.path.validate().size(), 0)
		assert_true(level.blast_rect.encloses(platform.get_reach_rect()))
	for index: int in range(3, traps.size()):
		autofree(traps[index])
	assert_almost_eq((traps[0] as MechPlatform).path.travel.x, 240.0, 0.001)
	assert_almost_eq((traps[1] as MechPlatform).path.travel.y, -240.0, 0.001)
	assert_true((traps[2] as MechPlatform).path.spins())

# --- El titere que va subido ---


func test_a_rider_is_carried_from_where_the_platform_was() -> void:
	var platform: MechPlatform = _make_platform(
		Vector2(0.0, 100.0),
		_make_path(Vector2(240.0, 0.0), 4000),
	)
	add_child_autofree(platform)
	var surface: MechSurface = platform.get_surface()
	# El cuerpo esta donde dice la funcion a la hora que ensena (la del reloj de red al entrar).
	var now: Transform2D = surface.get_body().global_transform
	assert_almost_eq(platform.get_show_error(), 0.0, 0.001)
	# Un titere dibujado con la pose de hace 500 ms, de pie donde estaba entonces la plataforma.
	var then_ms: float = platform.shown_time_ms - 500.0
	var then: Transform2D = platform.get_body_transform_at(then_ms)
	var hip: Vector2 = then.origin + Vector2(20.0, -16.0 - 56.0)
	var carry: Vector2 = MechSurface.find_carry(hip, then_ms)
	assert_almost_eq(carry.x, now.origin.x - then.origin.x, 0.001)
	assert_almost_eq(carry.y, 0.0, 0.001)
	# En el aire (lejos por encima) o al lado, nada.
	assert_eq(MechSurface.find_carry(hip - Vector2(0.0, 120.0), then_ms), Vector2.ZERO)
	assert_eq(MechSurface.find_carry(hip + Vector2(400.0, 0.0), then_ms), Vector2.ZERO)
