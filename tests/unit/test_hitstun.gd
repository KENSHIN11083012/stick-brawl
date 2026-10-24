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


## Desde P6a todo el cuerpo gira como una pieza: cada cuerpo lleva la velocidad del lanzamiento mas
## la que le toca por el giro alrededor del centro de masas, que sale justo con la del lanzamiento.
func test_knockback_launches_the_center_of_mass_and_spins_the_body_as_one_piece() -> void:
	var center: Vector2 = _stickman.get_center_of_mass()
	_stickman.apply_knockback(Vector2(900.0, -300.0), 0.5)
	var spin: float = Stickman.compute_spin(CONFIG, Vector2(900.0, -300.0))
	for segment: Segment in _stickman.segments:
		var arm: Vector2 = segment.global_position - center
		var expected: Vector2 = Vector2(900.0, -300.0) + Vector2(-arm.y, arm.x) * spin
		assert_almost_eq(segment.linear_velocity.x, expected.x, 0.01, "%s x" % segment.name)
		assert_almost_eq(segment.linear_velocity.y, expected.y, 0.01, "%s y" % segment.name)
	assert_almost_eq(_stickman.get_velocity().x, 900.0, 0.01)
	assert_almost_eq(_stickman.get_velocity().y, -300.0, 0.01)
	assert_true(_stickman.is_stunned())


func test_knockback_is_capped() -> void:
	_stickman.apply_knockback(Vector2(9000.0, 0.0), 0.5)
	var speed: float = _stickman.get_velocity().length()
	assert_almost_eq(speed, CONFIG.max_launch_speed, 0.01)


func test_knockback_keeps_a_fraction_of_the_previous_velocity() -> void:
	_stickman.set_uniform_velocity(Vector2(-500.0, 0.0))
	_stickman.apply_knockback(Vector2(1000.0, 0.0), 0.5)
	var expected: float = 1000.0 - 500.0 * CONFIG.knockback_carry
	assert_almost_eq(_stickman.get_velocity().x, expected, 0.01)


func test_the_strongest_launches_splay_less() -> void:
	assert_eq(Stickman.get_splay_ratio(CONFIG, CONFIG.knockback_spin_full_speed), 1.0)
	assert_eq(Stickman.get_splay_ratio(CONFIG, 200.0), 1.0)
	assert_almost_eq(
		Stickman.get_splay_ratio(CONFIG, CONFIG.max_launch_speed),
		CONFIG.knockback_splay_min_ratio,
		0.0001,
	)


## Un empujon sin aturdimiento (retroceso de un arma) sale recto: solo el torso gira, como antes.
func test_a_push_without_stun_does_not_spin_the_whole_body() -> void:
	_stickman.apply_knockback(Vector2(-800.0, 0.0), 0.0)
	var segs: Array[Segment] = _stickman.segments
	assert_eq(segs[Segment.Id.CHEST].angular_velocity, -CONFIG.knockback_torso_spin)
	assert_eq(segs[Segment.Id.HIP].angular_velocity, -CONFIG.knockback_torso_spin)
	assert_eq(segs[Segment.Id.SHIN_NEAR].angular_velocity, 0.0, "las extremidades no giran")
	assert_eq(segs[Segment.Id.HEAD].linear_velocity, segs[Segment.Id.SHIN_FAR].linear_velocity)


## Un golpe del nivel (trampa, sin atacante) no hace girar el cuerpo entero: solo el torso.
func test_a_level_hit_does_not_spin_the_whole_body() -> void:
	_stickman.apply_knockback(Vector2(600.0, -300.0), 0.5, Vector2.INF, false)
	var segs: Array[Segment] = _stickman.segments
	assert_eq(segs[Segment.Id.HEAD].angular_velocity, 0.0)
	assert_eq(segs[Segment.Id.CHEST].angular_velocity, CONFIG.knockback_torso_spin)
	assert_eq(segs[Segment.Id.HEAD].linear_velocity, segs[Segment.Id.HIP].linear_velocity)


func test_spin_grows_with_the_launch_speed() -> void:
	var full: float = CONFIG.knockback_spin_full_speed
	assert_almost_eq(
		Stickman.compute_spin(CONFIG, Vector2(full, 0.0)),
		CONFIG.knockback_spin,
		0.0001,
	)
	assert_almost_eq(
		Stickman.compute_spin(CONFIG, Vector2(full * 3.0, 0.0)),
		CONFIG.knockback_spin,
		0.0001,
		"no pasa del tope",
	)
	assert_almost_eq(
		Stickman.compute_spin(CONFIG, Vector2(-full * 0.5, 0.0)),
		-CONFIG.knockback_spin * maxf(0.5, CONFIG.knockback_spin_min_ratio),
		0.0001,
		"hacia la izquierda, al reves",
	)
	assert_almost_eq(
		Stickman.compute_spin(CONFIG, Vector2(1.0, 0.0)),
		CONFIG.knockback_spin * CONFIG.knockback_spin_min_ratio,
		0.0001,
		"un golpe flojo gira el minimo",
	)


## El cuerpo entero gira con compute_spin; el torso un poco mas, brazos y piernas se quedan atras y
## los de un lado se abren al reves que los del otro.
func test_knockback_spins_the_body_and_splays_the_limbs() -> void:
	var launch: Vector2 = Vector2(800.0, 0.0)
	_stickman.apply_knockback(launch, 0.5)
	var spin: float = Stickman.compute_spin(CONFIG, launch)
	var torso: float = CONFIG.knockback_torso_spin
	var amount: float = Stickman.get_splay_ratio(CONFIG, launch.length())
	var lag: float = torso * CONFIG.knockback_leg_lag * amount
	var splay: float = CONFIG.knockback_limb_splay * amount
	var segs: Array[Segment] = _stickman.segments
	assert_almost_eq(segs[Segment.Id.HEAD].angular_velocity, spin, 0.0001)
	assert_almost_eq(segs[Segment.Id.CHEST].angular_velocity, spin + torso, 0.0001)
	assert_almost_eq(segs[Segment.Id.HIP].angular_velocity, spin + torso, 0.0001)
	assert_almost_eq(segs[Segment.Id.SHIN_NEAR].angular_velocity, spin - lag, 0.0001)
	assert_almost_eq(segs[Segment.Id.FOREARM_FAR].angular_velocity, spin - lag, 0.0001)
	assert_almost_eq(segs[Segment.Id.UPPER_ARM_NEAR].angular_velocity, spin - lag + splay, 0.0001)
	assert_almost_eq(segs[Segment.Id.THIGH_FAR].angular_velocity, spin - lag - splay, 0.0001)
	_stickman.apply_knockback(-launch, 0.5)
	assert_almost_eq(segs[Segment.Id.CHEST].angular_velocity, -spin - torso, 0.0001)


func test_hit_point_gives_the_nearest_body_extra_speed() -> void:
	var head: Segment = _stickman.segments[Segment.Id.HEAD]
	var hip: Segment = _stickman.segments[Segment.Id.HIP]
	var center: Vector2 = _stickman.get_center_of_mass()
	var spin: float = Stickman.compute_spin(CONFIG, Vector2(1000.0, 0.0))
	var head_arm: Vector2 = head.global_position - center
	var hip_arm: Vector2 = hip.global_position - center
	_stickman.apply_knockback(Vector2(1000.0, 0.0), 0.5, head.global_position)
	# Lo que lleva por el giro (ver arriba) mas el extra del impacto, solo en la cabeza.
	var head_x: float = 1000.0 - head_arm.y * spin + 1000.0 * CONFIG.knockback_hit_bonus
	assert_almost_eq(head.linear_velocity.x, head_x, 0.01)
	assert_almost_eq(hip.linear_velocity.x, 1000.0 - hip_arm.y * spin, 0.01)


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
	assert_almost_eq(_stickman.get_velocity().x, 600.0, 0.01)
	assert_almost_eq(_stickman.get_velocity().y, 800.0, 0.01)
