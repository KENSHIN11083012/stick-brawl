extends GutTest
## Cuerpo como el original (sub-fase P6a): libre en el aire, quieto firme, peso muerto tras un golpe
## fuerte y brazos amortiguados al levantarse. El cuerpo entero, con fisica, lo mide `body_feel`.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const CALM: Array[int] = [
	Segment.Id.HEAD,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
]

var _stickman: Stickman
var _muscles: Muscles


func before_each() -> void:
	_stickman = Stickman.create(CONFIG, 0, Vector2.ZERO, Color.WHITE)
	add_child_autofree(_stickman)
	_muscles = Muscles.new()
	_muscles.setup(CONFIG, _stickman.segments)


func test_the_air_lets_the_body_turn_and_the_ground_brings_it_back_in_a_ramp() -> void:
	assert_lt(CONFIG.air_upright_strength, 0.5, "en el aire casi no se sostiene derecho")
	assert_gt(CONFIG.air_upright_return_ticks, 0, "al tocar suelo vuelve en rampa, sin latigazo")
	# Recien creado no hay suelo detectado: cuenta como estar en el aire.
	await wait_physics_frames(2)
	assert_almost_eq(_stickman.get_air_upright(), CONFIG.air_upright_strength, 0.0001)


func test_calm_zeta_firms_head_and_arms_but_a_hit_still_softens_them() -> void:
	_muscles.calm_zeta = CONFIG.idle_calm_zeta
	for id: int in CALM:
		assert_almost_eq(
			_muscles.get_segment_damping(id, 1.0),
			maxf(CONFIG.idle_calm_zeta, CONFIG.muscle_zetas[id]),
			0.0001,
			"%s firme" % Segment.NAMES[id],
		)
	var thigh: int = Segment.Id.THIGH_NEAR
	assert_almost_eq(
		_muscles.get_segment_damping(thigh, 1.0),
		CONFIG.muscle_zetas[thigh],
		0.0001,
		"las piernas no cambian",
	)
	_muscles.softness = 1.0
	var arm: int = Segment.Id.FOREARM_NEAR
	assert_lt(
		_muscles.get_segment_damping(arm, 1.0),
		CONFIG.idle_calm_zeta,
		"recien golpeado, el brazo vuelve a estar suelto",
	)


func test_hold_zeta_damps_head_and_arms_even_when_soft() -> void:
	_muscles.softness = 1.0
	_muscles.hold_zeta = CONFIG.recover_hold_zeta
	for id: int in CALM:
		assert_gte(_muscles.get_segment_damping(id, 1.0), CONFIG.recover_hold_zeta - 0.0001)


func test_a_strong_launch_is_dead_weight_but_leaves_a_normal_stun_before_getting_up() -> void:
	var stun_ticks: int = 66
	_stickman.apply_knockback(Vector2(700.0, -300.0), stun_ticks / 120.0)
	assert_eq(_stickman.get_effective_strength(), CONFIG.hitstun_dead_strength)
	var dead: int = mini(CONFIG.hitstun_dead_ticks, stun_ticks - CONFIG.hitstun_dead_margin_ticks)
	await wait_physics_frames(dead + 2)
	assert_true(_stickman.is_stunned(), "aun aturdido")
	assert_eq(
		_stickman.get_effective_strength(),
		CONFIG.hitstun_strength,
		"los ultimos ticks del aturdimiento, con la fuerza minima de siempre",
	)


func test_a_weak_launch_is_not_dead_weight() -> void:
	_stickman.apply_knockback(Vector2(CONFIG.limp_min_speed, 0.0), 0.5)
	assert_eq(_stickman.get_effective_strength(), CONFIG.hitstun_strength)
