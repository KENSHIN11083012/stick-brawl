extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const TOLERANCE: float = 0.05
## La tabla de docs/PLAN.md 5.8: [p, d, w, kbg, bkb, KB esperado].
const TABLE: Array[Array] = [
	[10.0, 10.0, 100.0, 100.0, 0.0, 26.4],
	[10.0, 10.0, 100.0, 100.0, 30.0, 56.4],
	[50.0, 10.0, 100.0, 100.0, 30.0, 90.0],
	[120.0, 10.0, 100.0, 100.0, 30.0, 148.8],
	[120.0, 10.0, 80.0, 100.0, 30.0, 160.0],
	[120.0, 10.0, 100.0, 50.0, 0.0, 59.4],
]


func test_formula_matches_the_plan_table() -> void:
	for row: Array in TABLE:
		var p: float = row[0]
		var d: float = row[1]
		var w: float = row[2]
		var kbg: float = row[3]
		var bkb: float = row[4]
		var expected: float = row[5]
		assert_almost_eq(
			Knockback.compute(p, d, w, kbg, bkb),
			expected,
			TOLERANCE,
			"p %s, d %s, w %s, kbg %s, bkb %s" % [p, d, w, kbg, bkb],
		)


func test_knockback_grows_strictly_with_percent() -> void:
	var previous: float = Knockback.compute(0.0, 10.0, 100.0, 100.0, 30.0)
	for percent: int in range(1, 301):
		var kb: float = Knockback.compute(float(percent), 10.0, 100.0, 100.0, 30.0)
		assert_gt(kb, previous, "al %d %%" % percent)
		previous = kb


func test_knockback_grows_with_percent_for_a_weak_attack() -> void:
	# El jab (5 %, kbg 40): crece poco, pero crece siempre.
	var previous: float = Knockback.compute(0.0, 5.0, 100.0, 40.0, 20.0)
	for percent: int in range(1, 301):
		var kb: float = Knockback.compute(float(percent), 5.0, 100.0, 40.0, 20.0)
		assert_gt(kb, previous, "al %d %%" % percent)
		previous = kb


func test_zero_percent_leaves_only_the_fixed_part() -> void:
	assert_almost_eq(Knockback.compute(0.0, 10.0, 100.0, 100.0, 0.0), 18.0, 0.0001)
	assert_almost_eq(Knockback.compute(0.0, 10.0, 100.0, 100.0, 30.0), 48.0, 0.0001)


func test_heavier_weight_takes_less_knockback() -> void:
	var light: float = Knockback.compute(80.0, 10.0, 70.0, 100.0, 30.0)
	var normal: float = Knockback.compute(80.0, 10.0, Knockback.DEFAULT_WEIGHT, 100.0, 30.0)
	var heavy: float = Knockback.compute(80.0, 10.0, 130.0, 100.0, 30.0)
	assert_gt(light, normal)
	assert_gt(normal, heavy)


func test_more_damage_growth_and_base_give_more_knockback() -> void:
	var reference: float = Knockback.compute(60.0, 10.0, 100.0, 100.0, 30.0)
	assert_gt(Knockback.compute(60.0, 13.0, 100.0, 100.0, 30.0), reference, "mas dano")
	assert_gt(Knockback.compute(60.0, 10.0, 100.0, 120.0, 30.0), reference, "mas crecimiento")
	assert_gt(Knockback.compute(60.0, 10.0, 100.0, 100.0, 40.0), reference, "mas base")


func test_launch_factor_is_the_tuned_one() -> void:
	# Afinado en 4e (docs/TUNING.md): el plan partia de 7.2 y el golpe fuerte mataba desde el 60 %.
	# Reafinado de 3.6 a 3.9 al ablandar los cuerpos: el golpeado resbala menos tras aterrizar.
	assert_almost_eq(Knockback.LAUNCH_FACTOR, 3.9, 0.0001)
	assert_almost_eq(Knockback.BASE_GRAVITY, 980.0, 0.0001)


func test_launch_speed_is_proportional_until_the_cap() -> void:
	var cap: float = CONFIG.max_launch_speed
	var factor: float = Knockback.LAUNCH_FACTOR
	assert_almost_eq(cap, 2600.0, 0.001, "el tope sale de la configuracion del stickman")
	assert_almost_eq(Knockback.get_launch_speed(100.0, cap), 100.0 * factor, 0.001)
	assert_almost_eq(Knockback.get_launch_speed(148.8, cap), 148.8 * factor, 0.01)
	assert_almost_eq(
		Knockback.get_launch_speed(200.0, cap),
		2.0 * Knockback.get_launch_speed(100.0, cap),
		0.001,
		"el doble de KB, el doble de velocidad",
	)
	# El tope se alcanza con KB = tope / factor.
	var cap_kb: float = cap / factor
	assert_almost_eq(
		Knockback.get_launch_speed(cap_kb - 1.0, cap),
		cap - factor,
		0.01,
		"justo por debajo",
	)
	assert_almost_eq(Knockback.get_launch_speed(cap_kb + 1.0, cap), cap, 0.001, "justo por encima")
	assert_almost_eq(Knockback.get_launch_speed(5000.0, cap), cap, 0.001)
	assert_eq(Knockback.get_launch_speed(-10.0, cap), 0.0, "un KB negativo no lanza hacia atras")


func test_launch_k_scales_with_the_square_root_of_gravity() -> void:
	var factor: float = Knockback.LAUNCH_FACTOR
	assert_almost_eq(Knockback.get_launch_k(), factor, 0.0001)
	assert_almost_eq(Knockback.get_launch_k(980.0), factor, 0.0001)
	assert_almost_eq(Knockback.get_launch_k(1400.0), factor * sqrt(1400.0 / 980.0), 0.0001)
	assert_almost_eq(Knockback.get_launch_k(4.0 * 980.0), 2.0 * factor, 0.0001, "4 g, el doble")
	assert_almost_eq(
		Knockback.get_launch_speed(100.0, 2600.0, 1400.0),
		100.0 * factor * sqrt(1400.0 / 980.0),
		0.01,
	)


func test_launch_direction_follows_the_angle() -> void:
	var flat: Vector2 = Knockback.get_launch_direction(0.0, 1)
	assert_almost_eq(flat.x, 1.0, 0.0001)
	assert_almost_eq(flat.y, 0.0, 0.0001)
	var up: Vector2 = Knockback.get_launch_direction(90.0, 1)
	assert_almost_eq(up.x, 0.0, 0.0001)
	assert_almost_eq(up.y, -1.0, 0.0001, "hacia arriba es Y negativa")
	var diagonal: Vector2 = Knockback.get_launch_direction(30.0, 1)
	assert_almost_eq(diagonal.x, cos(deg_to_rad(30.0)), 0.0001)
	assert_almost_eq(diagonal.y, -0.5, 0.0001)
	var down: Vector2 = Knockback.get_launch_direction(-45.0, 1)
	assert_gt(down.y, 0.0, "un angulo negativo lanza hacia abajo")


func test_facing_mirrors_the_launch() -> void:
	for angle: float in [0.0, 30.0, 40.0, 90.0, -45.0]:
		var right: Vector2 = Knockback.get_launch_direction(angle, 1)
		var left: Vector2 = Knockback.get_launch_direction(angle, -1)
		assert_almost_eq(left.x, -right.x, 0.0001, "x espejada a %s grados" % angle)
		assert_almost_eq(left.y, right.y, 0.0001, "misma altura a %s grados" % angle)
		assert_almost_eq(right.length(), 1.0, 0.0001)
	assert_gt(Knockback.get_launch_direction(30.0, 1).x, 0.0, "mirando a la derecha, a la derecha")
	assert_lt(Knockback.get_launch_direction(30.0, -1).x, 0.0)


func test_launch_velocity_combines_speed_and_direction() -> void:
	var velocity: Vector2 = Knockback.get_launch_velocity(100.0, 40.0, -1, CONFIG.max_launch_speed)
	var speed: float = 100.0 * Knockback.LAUNCH_FACTOR
	assert_almost_eq(velocity.length(), speed, 0.01)
	assert_almost_eq(velocity.x, -speed * cos(deg_to_rad(40.0)), 0.01)
	assert_almost_eq(velocity.y, -speed * sin(deg_to_rad(40.0)), 0.01)
	var capped: Vector2 = Knockback.get_launch_velocity(9000.0, 40.0, 1, CONFIG.max_launch_speed)
	assert_almost_eq(
		capped.length(),
		CONFIG.max_launch_speed,
		0.01,
		"tambien recortada en diagonal",
	)


func test_hitstun_is_clamped() -> void:
	assert_almost_eq(Knockback.get_hitstun_seconds(0.0), 0.1, 0.0001, "minimo")
	assert_almost_eq(Knockback.get_hitstun_seconds(15.0), 0.1, 0.0001, "justo en el minimo")
	assert_almost_eq(Knockback.get_hitstun_seconds(60.0), 0.4, 0.0001)
	assert_almost_eq(Knockback.get_hitstun_seconds(90.0), 0.6, 0.0001)
	assert_almost_eq(Knockback.get_hitstun_seconds(135.0), 0.9, 0.0001)
	# El tope se subio de 0.9 a 1.2 s en 4e (docs/TUNING.md).
	assert_almost_eq(Knockback.HITSTUN_MAX, 1.2, 0.0001)
	assert_almost_eq(Knockback.get_hitstun_seconds(180.0), 1.2, 0.0001, "justo en el maximo")
	assert_almost_eq(Knockback.get_hitstun_seconds(400.0), 1.2, 0.0001, "maximo")


func test_low_knockback_is_only_a_flinch() -> void:
	assert_true(Knockback.is_flinch(29.9))
	assert_false(Knockback.is_flinch(30.0))
	var flinch: Knockback.Result = Knockback.resolve(28.0, 30.0, 1, CONFIG.max_launch_speed)
	assert_true(flinch.flinch)
	assert_eq(flinch.velocity, Vector2.ZERO, "un flinch no lanza")
	assert_almost_eq(flinch.hitstun_seconds, Knockback.HITSTUN_MIN, 0.0001)
	assert_almost_eq(flinch.kb, 28.0, 0.0001)


func test_resolve_gives_velocity_and_hitstun_for_a_real_hit() -> void:
	var hit: Knockback.Result = Knockback.resolve(90.0, 40.0, -1, CONFIG.max_launch_speed)
	assert_false(hit.flinch)
	assert_almost_eq(hit.velocity.length(), 90.0 * Knockback.LAUNCH_FACTOR, 0.01)
	assert_lt(hit.velocity.x, 0.0)
	assert_lt(hit.velocity.y, 0.0)
	assert_almost_eq(hit.hitstun_seconds, 0.6, 0.0001)
	# El aturdimiento dura mas que el vuelo mientras no llegue a su tope: asi la victima aterriza
	# todavia aturdida (docs/TUNING.md).
	var flight_seconds: float = 2.0 * absf(hit.velocity.y) / Knockback.BASE_GRAVITY
	assert_gt(hit.hitstun_seconds, flight_seconds)
