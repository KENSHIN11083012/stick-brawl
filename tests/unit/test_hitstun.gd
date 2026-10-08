extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")

var _stickman: Stickman


func before_each() -> void:
	# Dentro del arbol para que las posiciones globales sean validas; el test no deja pasar ticks de fisica.
	_stickman = Stickman.create(CONFIG, 0, Vector2.ZERO, Color.WHITE)
	add_child_autofree(_stickman)


func test_strength_is_minimal_while_stunned() -> void:
	assert_eq(Stickman.compute_strength(CONFIG, 1.0, 50, 0), CONFIG.hitstun_strength)
	assert_eq(Stickman.compute_strength(CONFIG, 1.0, 1, 0), CONFIG.hitstun_strength)


func test_strength_ramps_back_after_the_stun() -> void:
	var previous: float = CONFIG.hitstun_strength
	for ticks_left: int in range(CONFIG.hitstun_recover_ticks, 0, -1):
		var strength: float = Stickman.compute_strength(CONFIG, 1.0, 0, ticks_left)
		assert_gte(strength, previous, "la rampa nunca baja (quedan %d ticks)" % ticks_left)
		assert_lt(strength, 1.0)
		previous = strength
	assert_eq(Stickman.compute_strength(CONFIG, 1.0, 0, 0), 1.0, "al terminar, fuerza normal")


func test_stun_never_raises_a_lower_base_strength() -> void:
	assert_eq(Stickman.compute_strength(CONFIG, 0.0, 50, 0), 0.0, "un ragdoll flojo sigue flojo")
	assert_eq(Stickman.compute_strength(CONFIG, 0.0, 0, 10), 0.0)


func test_knockback_gives_every_body_the_same_velocity() -> void:
	_stickman.apply_knockback(Vector2(900.0, -300.0), 0.5)
	for segment: Segment in _stickman.segments:
		assert_eq(segment.linear_velocity, Vector2(900.0, -300.0), "%s" % segment.name)
	assert_true(_stickman.is_stunned())


func test_knockback_is_capped() -> void:
	_stickman.apply_knockback(Vector2(9000.0, 0.0), 0.5)
	var speed: float = _stickman.segments[Segment.Id.HIP].linear_velocity.length()
	assert_almost_eq(speed, CONFIG.max_launch_speed, 0.01)


func test_knockback_keeps_a_fraction_of_the_previous_velocity() -> void:
	_stickman.set_uniform_velocity(Vector2(-500.0, 0.0))
	_stickman.apply_knockback(Vector2(1000.0, 0.0), 0.5)
	var expected: float = 1000.0 - 500.0 * CONFIG.knockback_carry
	assert_almost_eq(_stickman.segments[Segment.Id.HIP].linear_velocity.x, expected, 0.01)


func test_knockback_spins_the_torso_towards_the_launch() -> void:
	_stickman.apply_knockback(Vector2(800.0, 0.0), 0.5)
	assert_eq(_stickman.segments[Segment.Id.CHEST].angular_velocity, CONFIG.knockback_spin)
	_stickman.apply_knockback(Vector2(-800.0, 0.0), 0.5)
	assert_eq(_stickman.segments[Segment.Id.CHEST].angular_velocity, -CONFIG.knockback_spin)
	assert_eq(
		_stickman.segments[Segment.Id.SHIN_NEAR].angular_velocity,
		0.0,
		"las extremidades no giran",
	)


func test_hit_point_gives_the_nearest_body_extra_speed() -> void:
	var head: Segment = _stickman.segments[Segment.Id.HEAD]
	_stickman.apply_knockback(Vector2(1000.0, 0.0), 0.5, head.global_position)
	assert_almost_eq(head.linear_velocity.x, 1000.0 * (1.0 + CONFIG.knockback_hit_bonus), 0.01)
	assert_almost_eq(_stickman.segments[Segment.Id.HIP].linear_velocity.x, 1000.0, 0.01)


func test_zero_hitstun_does_not_stun() -> void:
	_stickman.apply_knockback(Vector2(200.0, 0.0), 0.0)
	assert_false(_stickman.is_stunned())


func test_flinch_bends_the_torso_without_moving_the_whole_body() -> void:
	_stickman.set_uniform_velocity(Vector2(120.0, -30.0))
	var before: Vector2 = _stickman.get_velocity()
	_stickman.apply_flinch(1, 0.1)
	var recoil: float = CONFIG.flinch_recoil_speed
	assert_gt(recoil, 0.0)
	var chest: Segment = _stickman.segments[Segment.Id.CHEST]
	var head: Segment = _stickman.segments[Segment.Id.HEAD]
	var hip: Segment = _stickman.segments[Segment.Id.HIP]
	assert_almost_eq(chest.linear_velocity.x, 120.0 + recoil, 0.01, "el pecho, hacia atras")
	# Desde el pase de "cuerpos de gelatina" la cabeza no recibe el empujon: va detras del pecho con
	# retraso (latigazo). Los antebrazos salen hacia el lado contrario.
	assert_almost_eq(head.linear_velocity.x, 120.0, 0.01, "la cabeza se queda atras")
	assert_almost_eq(
		_stickman.segments[Segment.Id.FOREARM_NEAR].linear_velocity.x,
		120.0 - CONFIG.flinch_arm_fling_speed,
		0.01,
		"los antebrazos, al lado contrario",
	)
	assert_lt(hip.linear_velocity.x, 120.0, "la cadera, al reves")
	assert_almost_eq(
		_stickman.segments[Segment.Id.SHIN_NEAR].linear_velocity.x,
		120.0,
		0.01,
		"las piernas ni se enteran",
	)
	var after: Vector2 = _stickman.get_velocity()
	assert_almost_eq(after.x, before.x, 0.01, "el conjunto sigue con la velocidad que llevaba")
	assert_almost_eq(after.y, before.y, 0.01)
	assert_almost_eq(chest.linear_velocity.y, -30.0, 0.01, "no lanza hacia arriba")


func test_flinch_does_not_spin_and_stuns_the_minimum() -> void:
	var flinches: Array = []
	var launches: Array = []
	_stickman.flinched.connect(
		func(direction: int) -> void:
			flinches.append(direction),
	)
	_stickman.knocked_back.connect(
		func(launch: Vector2) -> void:
			launches.append(launch),
	)
	_stickman.apply_flinch(-1, Knockback.HITSTUN_MIN)
	for segment: Segment in _stickman.segments:
		assert_eq(segment.angular_velocity, 0.0, "%s no gira" % segment.name)
	assert_true(_stickman.is_stunned())
	assert_lt(
		_stickman.segments[Segment.Id.CHEST].linear_velocity.x,
		0.0,
		"hacia donde miraba el atacante",
	)
	assert_eq(flinches, [-1])
	assert_eq(launches, [], "un flinch no es un lanzamiento")


func test_flinch_does_not_shorten_a_longer_stun() -> void:
	_stickman.apply_knockback(Vector2(600.0, -300.0), 0.8)
	_stickman.apply_flinch(1, 0.1)
	assert_eq(_stickman.get_hitstun_ticks_left(), 96, "siguen siendo los 0.8 s del lanzamiento")
	_stickman.apply_flinch(1, 1.0)
	assert_eq(_stickman.get_hitstun_ticks_left(), 120, "uno mas largo si lo alarga")


func test_downward_knockback_in_the_air_keeps_its_direction() -> void:
	# Recien creado no hay suelo detectado: cuenta como estar en el aire.
	_stickman.apply_knockback(Vector2(600.0, 800.0), 0.5)
	assert_eq(_stickman.segments[Segment.Id.HIP].linear_velocity, Vector2(600.0, 800.0))
