extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")


func test_effective_inertias_match_the_spec() -> void:
	var inertias: PackedFloat32Array = Muscles.compute_effective_inertias(CONFIG)
	assert_eq(inertias.size(), Segment.COUNT)
	assert_almost_eq(inertias[Segment.Id.SHIN_NEAR], 188.0, 1.0, "rodilla")
	assert_almost_eq(inertias[Segment.Id.THIGH_NEAR], 696.0, 1.0, "cadera-muslo")
	assert_almost_eq(inertias[Segment.Id.FOREARM_NEAR], 85.0, 1.0, "codo")
	assert_almost_eq(inertias[Segment.Id.UPPER_ARM_NEAR], 302.0, 1.0, "hombro")
	assert_almost_eq(inertias[Segment.Id.HEAD], 150.0, 1.0, "cuello")
	assert_almost_eq(inertias[Segment.Id.CHEST], 3124.0, 10.0, "cintura")
	assert_almost_eq(inertias[Segment.Id.HIP], 627.0, 2.0, "cadera (raiz)")


func test_near_and_far_limbs_have_the_same_effective_inertia() -> void:
	var inertias: PackedFloat32Array = Muscles.compute_effective_inertias(CONFIG)
	assert_almost_eq(inertias[Segment.Id.THIGH_NEAR], inertias[Segment.Id.THIGH_FAR], 0.001)
	assert_almost_eq(inertias[Segment.Id.FOREARM_NEAR], inertias[Segment.Id.FOREARM_FAR], 0.001)


func test_every_muscle_is_stable_at_the_physics_tick() -> void:
	assert_eq(Engine.physics_ticks_per_second, 120, "los margenes estan calculados para 120 Hz")
	for segment: int in Segment.COUNT:
		var alone: float = Muscles.get_stability(CONFIG, segment, false)
		var with_limit: float = Muscles.get_stability(CONFIG, segment, true)
		assert_lte(alone, Muscles.MAX_STABILITY, "%s: S = %.2f" % [Segment.NAMES[segment], alone])
		assert_lte(
			with_limit,
			Muscles.MAX_STABILITY_WITH_LIMIT,
			"%s con limite: S = %.2f" % [Segment.NAMES[segment], with_limit],
		)


func test_five_hertz_muscle_matches_the_worked_example() -> void:
	# Ejemplo de docs/TUNING.md: un musculo a 5 Hz y zeta 1 -> S = 1.12. Asi iban los brazos hasta el
	# pase de "cuerpos de gelatina" y asi sigue yendo el brazo que golpea (antes de acelerarlo).
	var config: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	# Los arrays empaquetados se comparten al duplicar: copias propias para no tocar la configuracion real.
	config.muscle_freqs_hz = CONFIG.muscle_freqs_hz.duplicate()
	config.muscle_zetas = CONFIG.muscle_zetas.duplicate()
	config.muscle_freqs_hz[Segment.Id.UPPER_ARM_NEAR] = config.attack_muscle_freq_hz
	config.muscle_zetas[Segment.Id.UPPER_ARM_NEAR] = config.attack_muscle_zeta
	assert_almost_eq(config.attack_muscle_freq_hz, 5.0, 0.001)
	assert_almost_eq(config.attack_muscle_zeta, 1.0, 0.001)
	assert_almost_eq(Muscles.get_stability(config, Segment.Id.UPPER_ARM_NEAR, false), 1.12, 0.01)


func test_implicit_torque_matches_classic_pd_for_low_gains() -> void:
	var error: float = 0.3
	var speed: float = -1.5
	var kp: float = 20.0
	var kd: float = 2.0
	# El implicito usa el error previsto al final del tick: error - velocidad * dt.
	var dt: float = 1.0 / Engine.physics_ticks_per_second
	var classic: float = kp * (error - speed * dt) - kd * speed
	var implicit: float = Muscles.implicit_torque(error, speed, kp, kd, 1.0 / 500.0)
	assert_almost_eq(
		implicit,
		classic,
		absf(classic) * 0.01,
		"con ganancias bajas es el PD de siempre",
	)


func test_implicit_torque_is_zero_at_rest_on_target() -> void:
	assert_almost_eq(Muscles.implicit_torque(0.0, 0.0, 1.0e6, 1.0e4, 0.02), 0.0, 0.0001)


func test_implicit_pd_converges_without_growing_for_any_gain() -> void:
	# Un cuerpo aislado de inercia 50 con ganancias 1, 100 y 10000 veces las "razonables".
	var dt: float = 1.0 / Engine.physics_ticks_per_second
	var inertia: float = 50.0
	var wn: float = TAU * 5.0
	for scale: float in [1.0, 100.0, 10000.0]:
		var kp: float = scale * inertia * wn * wn
		var kd: float = scale * 2.0 * inertia * wn
		var angle: float = 1.0
		var speed: float = 8.0
		var worst: float = 0.0
		for tick: int in 600:
			var torque: float = Muscles.implicit_torque(-angle, speed, kp, kd, 1.0 / inertia)
			speed += torque / inertia * dt
			angle += speed * dt
			if tick > 60:
				worst = maxf(worst, absf(angle))
		assert_lt(worst, 0.1, "ganancia x%d: tras 0.5 s sigue cerca del objetivo" % int(scale))
		assert_almost_eq(angle, 0.0, 0.01, "ganancia x%d: converge" % int(scale))
		assert_almost_eq(speed, 0.0, 0.05, "ganancia x%d: se aquieta" % int(scale))
