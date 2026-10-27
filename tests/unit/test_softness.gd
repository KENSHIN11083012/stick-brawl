extends GutTest
## "Cuerpos de gelatina" (docs/ESTILO.md): blandura al recibir un golpe, lanzamientos que dejan flojo
## segun lo fuerte que fueron, y levantarse sin tirones.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const LEGS: Array[int] = [
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]

var _stickman: Stickman
var _muscles: Muscles


func before_each() -> void:
	_stickman = Stickman.create(CONFIG, 0, Vector2.ZERO, Color.WHITE)
	add_child_autofree(_stickman)
	_muscles = Muscles.new()
	_muscles.setup(CONFIG, _stickman.segments)


func test_arms_and_head_are_underdamped_and_legs_are_not() -> void:
	for id: int in [Segment.Id.HEAD, Segment.Id.UPPER_ARM_NEAR, Segment.Id.FOREARM_FAR]:
		assert_lt(CONFIG.muscle_zetas[id], 0.6, "%s oscila antes de parar" % Segment.NAMES[id])
	for id: int in LEGS:
		assert_eq(CONFIG.muscle_zetas[id], 1.0, "%s: estar de pie manda" % Segment.NAMES[id])
		assert_gte(CONFIG.soft_strengths[id], 0.8, "%s casi no cede" % Segment.NAMES[id])


func test_without_softness_every_muscle_has_its_own_strength_and_damping() -> void:
	for id: int in Segment.COUNT:
		assert_eq(_muscles.get_segment_strength(id, 1.0), 1.0, "%s" % Segment.NAMES[id])
		assert_almost_eq(_muscles.get_segment_damping(id, 1.0), CONFIG.muscle_zetas[id], 0.0001)


func test_full_softness_scales_strength_and_damping() -> void:
	_muscles.softness = 1.0
	for id: int in Segment.COUNT:
		assert_almost_eq(
			_muscles.get_segment_strength(id, 1.0),
			CONFIG.soft_strengths[id],
			0.0001,
			"%s" % Segment.NAMES[id],
		)
		assert_almost_eq(
			_muscles.get_segment_damping(id, 1.0),
			CONFIG.muscle_zetas[id] * CONFIG.soft_zeta_scales[id],
			0.0001,
			"%s" % Segment.NAMES[id],
		)
	_muscles.softness = 0.5
	var chest: int = Segment.Id.CHEST
	assert_almost_eq(
		_muscles.get_segment_strength(chest, 1.0),
		lerpf(1.0, CONFIG.soft_strengths[chest], 0.5),
		0.0001,
		"entre 0 y 1 se interpola",
	)


func test_a_striking_segment_ignores_softness() -> void:
	_muscles.softness = 1.0
	var forearm: int = Segment.Id.FOREARM_NEAR
	assert_eq(_muscles.get_segment_strength(forearm, 1.0, true), 1.0)
	assert_almost_eq(
		_muscles.get_segment_damping(forearm, 1.0, true),
		CONFIG.attack_muscle_zeta,
		0.0001,
		"el brazo que golpea va con los musculos del golpe",
	)


func test_upright_strength_only_changes_the_world_space_muscles() -> void:
	_muscles.upright_strength = 0.0
	for id: int in Segment.COUNT:
		var world: bool = CONFIG.muscle_spaces[id] == Muscles.Space.WORLD
		var expected: float = 0.0 if world else 0.5
		assert_eq(_muscles.get_segment_strength(id, 0.5), expected, "%s" % Segment.NAMES[id])
	assert_almost_eq(
		_muscles.get_segment_damping(Segment.Id.CHEST, 0.5),
		CONFIG.muscle_base_damp_world * CONFIG.muscle_zetas[Segment.Id.CHEST],
		0.0001,
		"sin fuerza para mantenerse derecho, el pecho solo conserva su amortiguacion base",
	)
	assert_lt(
		CONFIG.muscle_base_damp_world,
		CONFIG.muscle_base_damp,
		"flojo, el torso puede girar en el aire",
	)


func test_a_flinch_stuns_and_softens_but_does_not_go_limp() -> void:
	_stickman.apply_flinch(1, Knockback.HITSTUN_MIN)
	assert_true(_stickman.is_stunned())
	assert_eq(_stickman.get_effective_strength(), 1.0, "los musculos siguen con su fuerza")
	assert_eq(_stickman.get_upright_strength(), 1.0, "y sigue sosteniendose")
	assert_almost_eq(_stickman.get_softness(), CONFIG.flinch_softness, 0.0001)
	assert_eq(_stickman.get_recover_max_error(), INF, "sin tope de error: no se esta levantando")


## Desde P6a un lanzamiento fuerte deja primero peso muerto (`hitstun_dead_ticks`, todo a 0) y luego la
## fuerza minima del aturdimiento.
func test_a_strong_launch_goes_limp() -> void:
	_stickman.apply_knockback(Vector2(600.0, -300.0), 1.0)
	assert_eq(_stickman.get_effective_strength(), 0.0, "peso muerto")
	assert_eq(_stickman.get_upright_strength(), 0.0, "peso muerto")
	assert_eq(_stickman.get_brake_strength(), CONFIG.hitstun_upright_strength, "sin freno")
	assert_eq(_stickman.get_softness(), 1.0)
	assert_eq(_stickman.get_recover_max_error(), CONFIG.recover_max_error)
	await wait_physics_frames(CONFIG.hitstun_dead_ticks + 2)
	assert_true(_stickman.is_stunned(), "sigue aturdido")
	assert_eq(_stickman.get_effective_strength(), CONFIG.hitstun_strength, "luego, la minima")
	assert_eq(_stickman.get_upright_strength(), CONFIG.hitstun_upright_strength)


func test_a_weak_launch_keeps_part_of_the_upright_strength() -> void:
	_stickman.apply_knockback(Vector2(CONFIG.limp_min_speed, 0.0), 0.2)
	assert_almost_eq(_stickman.get_upright_strength(), CONFIG.hitstun_light_upright, 0.0001)
	assert_gt(CONFIG.hitstun_light_upright, CONFIG.hitstun_upright_strength)
	assert_eq(_stickman.get_brake_strength(), CONFIG.hitstun_upright_strength, "pero no frena")


func test_limpness_grows_with_the_launch_speed() -> void:
	assert_eq(Stickman.compute_limpness(CONFIG, 0.0), 0.0)
	assert_eq(Stickman.compute_limpness(CONFIG, CONFIG.limp_min_speed), 0.0)
	assert_eq(Stickman.compute_limpness(CONFIG, CONFIG.limp_full_speed), 1.0)
	assert_eq(Stickman.compute_limpness(CONFIG, CONFIG.max_launch_speed), 1.0)
	var middle: float = (CONFIG.limp_min_speed + CONFIG.limp_full_speed) * 0.5
	assert_almost_eq(Stickman.compute_limpness(CONFIG, middle), 0.5, 0.0001)
	# El golpe fuerte tumba siempre: al 0 % ya lanza a mas de limp_full_speed.
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var weakest: float = Knockback.get_launch_speed(
		strong.compute_knockback(strong.damage),
		CONFIG.max_launch_speed,
	)
	assert_eq(Stickman.compute_limpness(CONFIG, weakest), 1.0)


func test_softness_never_goes_down_when_added() -> void:
	_stickman.add_softness(0.8)
	_stickman.add_softness(0.3)
	assert_almost_eq(_stickman.get_softness(), 0.8, 0.0001)
	_stickman.add_softness(5.0)
	assert_eq(_stickman.get_softness(), 1.0, "nunca pasa de 1")
	_stickman.add_softness(-1.0)
	assert_eq(_stickman.get_softness(), 1.0)


func test_softness_fades_on_its_own() -> void:
	var half: int = CONFIG.soft_recover_ticks >> 1
	_stickman.add_softness(1.0)
	await wait_physics_frames(CONFIG.soft_hold_ticks - 2)
	assert_eq(_stickman.get_softness(), 1.0, "se mantiene unos ticks")
	await wait_physics_frames(half + 2)
	assert_between(_stickman.get_softness(), 0.2, 0.8, "y baja en rampa")
	await wait_physics_frames(half + 6)
	assert_eq(_stickman.get_softness(), 0.0)


func test_without_a_launch_nothing_limits_the_drive() -> void:
	assert_eq(_stickman.get_drive_limit(), CONFIG.move_accel_ground)
	assert_eq(_stickman.get_brake_strength(), 1.0)
	assert_lt(CONFIG.recover_brake_accel, CONFIG.move_accel_ground)


func test_lift_does_not_throw_a_body_that_lies_on_the_floor() -> void:
	var mass: float = CONFIG.get_total_mass()
	var lying: float = 8.0
	var still: float = Balance.compute_lift(CONFIG, mass, 980.0, lying, 0.0)
	assert_gt(still, mass * 980.0, "tumbado y quieto, la fuerza lo levanta")
	# Subiendo ya a 11 px/s por px de tope (mas un margen), la fuerza no sigue acelerando.
	var rise_speed: float = CONFIG.stand_max_rise_error * TAU * CONFIG.stand_freq_hz * 0.5 * 1.2
	var rising: float = Balance.compute_lift(CONFIG, mass, 980.0, lying, rise_speed)
	assert_lt(
		rising,
		mass * 980.0,
		"subiendo a %.0f px/s ya no empuja mas que el peso" % rise_speed,
	)
	assert_lt(rise_speed, 250.0, "y eso es mucho menos que salir despedido")
