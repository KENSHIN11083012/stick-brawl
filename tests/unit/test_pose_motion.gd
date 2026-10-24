extends GutTest
## PoseMotion: la capa que hace que el stickman se vea vivo cuando nadie le pega. Aqui solo las
## cuentas (ondas, inclinaciones, mezclas); el cuerpo de verdad lo mide el escenario `motion`.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const RIGHT: int = 1
## Ticks que se recorren para ver una onda entera de respiracion y de balanceo varias veces.
const SWEEP_TICKS: int = 3000
const STILL: Vector2 = Vector2.ZERO

var _motion: PoseMotion


func before_each() -> void:
	_motion = PoseMotion.new()


func test_idle_waves_are_bounded_and_periodic() -> void:
	var low: float = INF
	var high: float = -INF
	for tick: int in SWEEP_TICKS:
		var breath: float = PoseMotion.breath_wave(CONFIG, tick)
		var sway: float = PoseMotion.sway_wave(CONFIG, tick)
		low = minf(low, minf(breath, sway))
		high = maxf(high, maxf(breath, sway))
	assert_gte(low, -1.0001, "nunca por debajo de -1")
	assert_lte(high, 1.0001, "nunca por encima de 1")
	assert_gt(high - low, 1.5, "se mueven de verdad")
	assert_almost_eq(
		PoseMotion.breath_wave(CONFIG, 37),
		PoseMotion.breath_wave(CONFIG, 37 + CONFIG.idle_breath_ticks),
		0.0001,
		"la respiracion se repite cada idle_breath_ticks",
	)
	assert_almost_eq(
		PoseMotion.sway_wave(CONFIG, 91),
		PoseMotion.sway_wave(CONFIG, 91 + CONFIG.idle_sway_ticks),
		0.0001,
		"el balanceo se repite cada idle_sway_ticks",
	)


func test_idle_waves_depend_only_on_the_tick() -> void:
	for tick: int in [0, 1, 77, 1234, 99999]:
		assert_eq(PoseMotion.breath_wave(CONFIG, tick), PoseMotion.breath_wave(CONFIG, tick))
		assert_eq(PoseMotion.idle_pose(CONFIG, tick), PoseMotion.idle_pose(CONFIG, tick))
		assert_eq(
			PoseMotion.idle_hip_offset(CONFIG, tick),
			PoseMotion.idle_hip_offset(CONFIG, tick),
		)


func test_idle_hip_only_goes_down_and_stays_inside_the_standing_tolerance() -> void:
	var lowest: float = 0.0
	var highest: float = -INF
	for tick: int in SWEEP_TICKS:
		var offset: float = PoseMotion.idle_hip_offset(CONFIG, tick)
		lowest = minf(lowest, offset)
		highest = maxf(highest, offset)
	assert_lte(highest, 0.0, "la cadera nunca se sostiene por encima de stand_height")
	assert_almost_eq(highest, -CONFIG.idle_crouch, 0.01, "arriba del todo: solo la flexion fija")
	assert_almost_eq(lowest, -(CONFIG.idle_crouch + CONFIG.idle_breath_px), 0.01)
	# Los escenarios dan por "de pie" una cadera a menos de 5 px de stand_height.
	assert_gt(lowest, -4.0, "en reposo queda margen hasta los 5 px")
	# Desde P6a, quieto como en el original: la respiracion casi no se ve.
	assert_lte(highest - lowest, 1.0, "casi quieto")


## Desde P6a la pose de reposo es la del original: recta y quieta (sin balanceo de brazos ni
## rodillas que ceden). Las ondas siguen ahi por si se vuelven a querer: ver las pruebas de arriba.
func test_idle_pose_stays_still_near_its_base_and_inside_the_limits() -> void:
	var widest: float = 0.0
	var low: PackedFloat32Array = CONFIG.pose_idle.duplicate()
	var high: PackedFloat32Array = CONFIG.pose_idle.duplicate()
	for tick: int in SWEEP_TICKS:
		var pose: PackedFloat32Array = PoseMotion.idle_pose(CONFIG, tick)
		if tick % 25 == 0:
			_assert_inside_limits(pose, "reposo, tick %d" % tick)
		for id: int in Segment.COUNT:
			low[id] = minf(low[id], pose[id])
			high[id] = maxf(high[id], pose[id])
			widest = maxf(widest, absf(pose[id] - CONFIG.pose_idle[id]))
	assert_lt(widest, 1.0, "ningun angulo se aleja 1 grado de la pose de reposo")
	var arm: int = Segment.Id.UPPER_ARM_NEAR
	assert_lt(high[arm] - low[arm], 1.0, "el brazo no se mece")
	assert_lt(high[Segment.Id.SHIN_NEAR] - low[Segment.Id.SHIN_NEAR], 1.0, "la rodilla no cede")
	assert_almost_eq(high[Segment.Id.HIP], low[Segment.Id.HIP], 0.0001, "la cadera no gira")


func test_idle_pose_has_almost_straight_legs_and_arms_down() -> void:
	var pose: PackedFloat32Array = PoseMotion.idle_pose(CONFIG, 0)
	for id: int in [Segment.Id.SHIN_NEAR, Segment.Id.SHIN_FAR]:
		assert_gte(pose[id], PoseLibrary.STAND[id], "rodilla menos doblada que STAND")
	for id: int in [Segment.Id.UPPER_ARM_NEAR, Segment.Id.UPPER_ARM_FAR]:
		assert_lt(absf(pose[id]), 20.0, "el brazo cuelga junto al cuerpo")


func test_run_lean_is_proportional_to_speed_and_capped() -> void:
	var speed: float = CONFIG.run_speed
	assert_almost_eq(PoseMotion.run_lean(CONFIG, 0.0), CONFIG.run_lean_min, 0.001, "parado")
	assert_almost_eq(PoseMotion.run_lean(CONFIG, speed), CONFIG.run_lean_max, 0.001, "a fondo")
	assert_almost_eq(
		PoseMotion.run_lean(CONFIG, speed * 0.5),
		(CONFIG.run_lean_min + CONFIG.run_lean_max) * 0.5,
		0.001,
		"a media velocidad, la mitad del recorrido",
	)
	assert_almost_eq(
		PoseMotion.run_lean(CONFIG, speed * 3.0),
		CONFIG.run_lean_max,
		0.001,
		"mas deprisa no se inclina mas",
	)
	assert_almost_eq(
		PoseMotion.run_lean(CONFIG, -speed),
		CONFIG.run_lean_min,
		0.001,
		"yendo hacia atras, el minimo",
	)
	var previous: float = -INF
	for step: int in 21:
		var lean: float = PoseMotion.run_lean(CONFIG, speed * step / 20.0)
		assert_gte(lean, previous, "nunca baja al ir mas deprisa")
		previous = lean
	assert_lte(CONFIG.run_lean_max, StickmanConfig.MAX_LEAN_DEG)


func test_brake_lean_goes_against_the_slide_and_is_capped() -> void:
	var speed: float = CONFIG.run_speed
	assert_eq(PoseMotion.brake_lean(CONFIG, 0.0), 0.0, "parado no se inclina")
	assert_almost_eq(PoseMotion.brake_lean(CONFIG, speed), -CONFIG.brake_lean, 0.001)
	assert_almost_eq(PoseMotion.brake_lean(CONFIG, speed * 0.5), -CONFIG.brake_lean * 0.5, 0.001)
	assert_almost_eq(PoseMotion.brake_lean(CONFIG, speed * 4.0), -CONFIG.brake_lean, 0.001, "tope")
	assert_almost_eq(PoseMotion.brake_lean(CONFIG, -speed), CONFIG.brake_lean, 0.001, "de espaldas")
	assert_lte(CONFIG.brake_lean, StickmanConfig.MAX_LEAN_DEG)


func test_run_pose_keeps_the_leg_cycle_and_stays_inside_the_limits() -> void:
	for step: int in 16:
		var base: PackedFloat32Array = PoseLibrary.run(TAU * step / 16.0)
		for speed: float in [0.0, CONFIG.run_speed * 0.5, CONFIG.run_speed]:
			var pose: PackedFloat32Array = PoseMotion.run_pose(CONFIG, base, speed)
			for id: int in PoseLibrary.LEG_SEGMENTS:
				assert_eq(pose[id], base[id], "las piernas son las de PoseLibrary.run")
			assert_eq(pose[Segment.Id.HIP], base[Segment.Id.HIP], "y la cadera tambien")
			assert_eq(pose[Segment.Id.UPPER_ARM_NEAR], base[Segment.Id.UPPER_ARM_NEAR])
			assert_almost_eq(pose[Segment.Id.CHEST], PoseMotion.run_lean(CONFIG, speed), 0.001)
			assert_lte(pose[Segment.Id.HEAD], 0.0, "la cabeza compensa la inclinacion")
			_assert_inside_limits(pose, "carrera, fase %d a %.0f px/s" % [step, speed])


func test_the_elbow_closes_when_its_arm_swings_forward() -> void:
	# En la fase 3/4 de vuelta el brazo cercano va delante del todo y el lejano detras.
	var base: PackedFloat32Array = PoseLibrary.run(TAU * 0.75)
	var pose: PackedFloat32Array = PoseMotion.run_pose(CONFIG, base, CONFIG.run_speed)
	assert_gt(base[Segment.Id.UPPER_ARM_NEAR], 0.0)
	assert_gt(pose[Segment.Id.FOREARM_NEAR], base[Segment.Id.FOREARM_NEAR])
	assert_lt(pose[Segment.Id.FOREARM_FAR], base[Segment.Id.FOREARM_FAR])


func test_air_pose_follows_the_vertical_speed_without_a_jump_at_the_apex() -> void:
	assert_eq(PoseMotion.air_pose(CONFIG, -CONFIG.jump_speed), CONFIG.pose_air_rise, "subiendo")
	_assert_same_pose(
		PoseMotion.air_pose(CONFIG, CONFIG.air_tuck_speed),
		CONFIG.pose_air_tuck,
		"recogido",
	)
	_assert_same_pose(
		PoseMotion.air_pose(CONFIG, CONFIG.air_land_speed + 300.0),
		CONFIG.pose_air_land,
		"para aterrizar",
	)
	var before: PackedFloat32Array = PoseMotion.air_pose(CONFIG, -4.0)
	var after: PackedFloat32Array = PoseMotion.air_pose(CONFIG, 4.0)
	for id: int in Segment.COUNT:
		assert_almost_eq(before[id], after[id], 3.0, "sin salto de pose en el apice")
	for step: int in 41:
		var speed_y: float = lerpf(-800.0, 1200.0, step / 40.0)
		_assert_inside_limits(PoseMotion.air_pose(CONFIG, speed_y), "aire a %.0f px/s" % speed_y)


func test_air_legs_tuck_at_the_top_and_reach_down_again_to_land() -> void:
	var knee: int = Segment.Id.SHIN_NEAR
	var rise: float = PoseMotion.air_pose(CONFIG, -CONFIG.jump_speed)[knee]
	var tuck: float = PoseMotion.air_pose(CONFIG, CONFIG.air_tuck_speed)[knee]
	var land: float = PoseMotion.air_pose(CONFIG, CONFIG.air_land_speed)[knee]
	assert_lt(tuck, rise - 30.0, "recogido dobla mucho mas la rodilla que estirado")
	assert_gt(land, tuck + 20.0, "y la vuelve a abrir para aterrizar")
	assert_eq(PoseMotion.air_tuck(CONFIG, -CONFIG.jump_speed), 0.0)
	assert_eq(PoseMotion.air_tuck(CONFIG, CONFIG.air_tuck_speed), 1.0)
	assert_eq(PoseMotion.air_reach(CONFIG, 0.0), 0.0)
	assert_eq(PoseMotion.air_reach(CONFIG, CONFIG.air_land_speed), 1.0)


func test_two_stickmen_with_the_same_ticks_move_the_same() -> void:
	var other: PoseMotion = PoseMotion.new()
	var base: PackedFloat32Array = PoseLibrary.stand()
	for tick: int in 400:
		var mine: PackedFloat32Array = _motion.update(CONFIG, base, true, false, STILL, RIGHT)
		var theirs: PackedFloat32Array = other.update(CONFIG, base, true, false, STILL, RIGHT)
		if mine != theirs or _motion.hip_offset != other.hip_offset:
			fail_test("dos capas iguales difieren en el tick %d" % tick)
			return
	pass_test("misma pose y misma altura en los 400 ticks")


func test_a_tick_offset_shifts_the_breathing() -> void:
	var other: PoseMotion = PoseMotion.new()
	other.set_tick_offset(roundi(CONFIG.idle_breath_ticks * 0.5))
	var base: PackedFloat32Array = PoseLibrary.stand()
	var widest: float = 0.0
	for tick: int in CONFIG.idle_breath_ticks:
		_motion.update(CONFIG, base, true, false, STILL, RIGHT)
		other.update(CONFIG, base, true, false, STILL, RIGHT)
		widest = maxf(widest, absf(_motion.hip_offset - other.hip_offset))
	assert_almost_eq(widest, CONFIG.idle_breath_px, 0.05, "a media onda van al reves")


func test_changing_mode_blends_instead_of_snapping() -> void:
	var base: PackedFloat32Array = PoseLibrary.stand()
	var idle: PackedFloat32Array = PackedFloat32Array()
	for tick: int in 40:
		idle = _motion.update(CONFIG, base, true, false, STILL, RIGHT)
	assert_eq(_motion.get_mode(), PoseMotion.Mode.IDLE)
	# Salta: la pose del aire queda lejos (los brazos suben mas de 100 grados).
	var rising: Vector2 = Vector2(0.0, -CONFIG.jump_speed)
	var first: PackedFloat32Array = _motion.update(CONFIG, base, false, false, rising, RIGHT)
	assert_eq(_motion.get_mode(), PoseMotion.Mode.AIR)
	var arm: int = Segment.Id.UPPER_ARM_NEAR
	var full: float = absf(CONFIG.pose_air_rise[arm] - idle[arm])
	assert_gt(full, 100.0)
	assert_lt(absf(first[arm] - idle[arm]), full * 0.2, "el primer tick apenas se mueve")
	var last: PackedFloat32Array = first
	for tick: int in CONFIG.pose_blend_ticks:
		last = _motion.update(CONFIG, base, false, false, rising, RIGHT)
	_assert_same_pose(last, CONFIG.pose_air_rise, "acabada la mezcla es la pose del aire")


func test_running_takes_the_leg_cycle_from_locomotion() -> void:
	var run: PackedFloat32Array = PoseLibrary.run(1.0)
	var velocity: Vector2 = Vector2(CONFIG.run_speed, 0.0)
	var pose: PackedFloat32Array = PackedFloat32Array()
	for tick: int in CONFIG.pose_blend_ticks + 2:
		pose = _motion.update(CONFIG, run, true, true, velocity, RIGHT)
	assert_eq(_motion.get_mode(), PoseMotion.Mode.RUN)
	assert_almost_eq(pose[Segment.Id.THIGH_NEAR], run[Segment.Id.THIGH_NEAR], 0.001)
	assert_almost_eq(pose[Segment.Id.CHEST], CONFIG.run_lean_max, 0.001)
	assert_eq(_motion.hip_offset, 0.0, "corriendo la cadera va a su altura")


func test_sliding_without_input_leans_back() -> void:
	var base: PackedFloat32Array = PoseLibrary.stand()
	var sliding: Vector2 = Vector2(CONFIG.run_speed, 0.0)
	var slide: PackedFloat32Array = PackedFloat32Array()
	var still: PackedFloat32Array = PackedFloat32Array()
	var other: PoseMotion = PoseMotion.new()
	for tick: int in CONFIG.pose_blend_ticks + 2:
		slide = _motion.update(CONFIG, base, true, false, sliding, RIGHT)
		still = other.update(CONFIG, base, true, false, STILL, RIGHT)
	assert_almost_eq(
		slide[Segment.Id.CHEST],
		still[Segment.Id.CHEST] - CONFIG.brake_lean,
		0.001,
		"el pecho se echa atras lo que diga brake_lean",
	)
	# Mirando al otro lado, resbalar hacia la derecha es ir de espaldas: se inclina hacia delante.
	var left: PackedFloat32Array = PoseMotion.idle_pose(CONFIG, 5)
	var plain: float = left[Segment.Id.CHEST]
	PoseMotion.add_brake_lean(CONFIG, left, -CONFIG.run_speed)
	assert_gt(left[Segment.Id.CHEST], plain)


func test_landing_squashes_for_a_moment_and_recovers() -> void:
	var base: PackedFloat32Array = PoseLibrary.stand()
	for tick: int in 30:
		_motion.update(CONFIG, base, true, false, STILL, RIGHT)
	assert_eq(_motion.get_squash(), 0.0, "sin aterrizar no hay aplastamiento")
	_motion.notify_landing(CONFIG, 1.0)
	assert_almost_eq(_motion.get_squash(), 1.0, 0.001)
	var deepest: float = 0.0
	var previous: float = 1.0
	var bent: float = 0.0
	for tick: int in CONFIG.land_squash_ticks:
		var pose: PackedFloat32Array = _motion.update(CONFIG, base, true, false, STILL, RIGHT)
		deepest = minf(deepest, _motion.hip_offset)
		bent = minf(bent, pose[Segment.Id.SHIN_NEAR])
		assert_lte(_motion.get_squash(), previous, "solo baja")
		previous = _motion.get_squash()
	assert_eq(_motion.get_squash(), 0.0, "se acaba en land_squash_ticks")
	var rest_low: float = -(CONFIG.idle_crouch + CONFIG.idle_breath_px)
	assert_lt(deepest, rest_low - CONFIG.land_squash_px * 0.5, "la cadera baja mas que en reposo")
	assert_gte(deepest, rest_low - CONFIG.land_squash_px - 0.001, "pero no mas de land_squash_px")
	assert_gte(deepest, -StickmanConfig.MAX_HIP_DROP)
	assert_lt(bent, CONFIG.pose_idle[Segment.Id.SHIN_NEAR] - 15.0, "y las rodillas se doblan")


func test_a_soft_landing_does_not_squash() -> void:
	_motion.notify_landing(CONFIG, 0.0)
	assert_eq(_motion.get_squash(), 0.0)
	_motion.notify_landing(CONFIG, -3.0)
	assert_eq(_motion.get_squash(), 0.0)
	_motion.notify_landing(CONFIG, 7.0)
	assert_almost_eq(_motion.get_squash(), 1.0, 0.001, "el impacto se recorta a 1")


func test_resting_gives_no_offset_and_blends_back() -> void:
	var base: PackedFloat32Array = PoseLibrary.stand()
	for tick: int in 20:
		_motion.update(CONFIG, base, true, false, STILL, RIGHT)
	assert_lt(_motion.hip_offset, 0.0)
	_motion.rest(PoseLibrary.tumble())
	assert_eq(_motion.hip_offset, 0.0, "aturdido, la cadera a su altura de siempre")
	assert_eq(_motion.get_base_softness(CONFIG), 0.0, "y sin blandura de base")
	var back: PackedFloat32Array = _motion.update(CONFIG, base, true, false, STILL, RIGHT)
	var knee: int = Segment.Id.SHIN_NEAR
	var from_tumble: float = absf(back[knee] - PoseLibrary.TUMBLE[knee])
	var to_idle: float = absf(back[knee] - PoseMotion.idle_pose(CONFIG, 22)[knee])
	assert_lt(from_tumble, to_idle, "al volver empieza cerca de la pose que tenia")


func test_after_a_standing_attack_limbs_blend_back_and_the_chest_does_not() -> void:
	var base: PackedFloat32Array = PoseLibrary.stand()
	var idle: PackedFloat32Array = PackedFloat32Array()
	for tick: int in 20:
		idle = _motion.update(CONFIG, base, true, false, STILL, RIGHT)
	var strike: PackedFloat32Array = PoseLibrary.attack_strike(PoseLibrary.AttackPose.PUNCH)
	var held: PackedFloat32Array = PoseMotion.with_torso(strike, idle)
	assert_eq(held[Segment.Id.CHEST], idle[Segment.Id.CHEST], "el pecho es el de reposo")
	assert_eq(held[Segment.Id.UPPER_ARM_NEAR], strike[Segment.Id.UPPER_ARM_NEAR])
	assert_eq(held[Segment.Id.THIGH_FAR], strike[Segment.Id.THIGH_FAR])
	_motion.hold(held, CONFIG.attack_blend_ticks)
	assert_eq(_motion.hip_offset, 0.0, "atacando de pie, la cadera a su altura de siempre")
	var back: PackedFloat32Array = _motion.update(CONFIG, base, true, false, STILL, RIGHT)
	var arm: int = Segment.Id.UPPER_ARM_NEAR
	var full: float = absf(strike[arm] - idle[arm])
	assert_gt(full, 50.0)
	assert_lt(absf(back[arm] - strike[arm]), full * 0.1, "el brazo empieza donde lo dejo el golpe")
	assert_almost_eq(back[Segment.Id.CHEST], idle[Segment.Id.CHEST], 1.0, "el pecho ya ha vuelto")
	assert_gt(_motion.hip_offset, -0.3, "y la cadera aun no ha bajado")
	for tick: int in CONFIG.attack_blend_ticks:
		back = _motion.update(CONFIG, base, true, false, STILL, RIGHT)
	assert_lt(absf(back[arm] - idle[arm]), CONFIG.idle_arm_sway * 2.0 + 1.0, "acaba en reposo")
	assert_lte(_motion.hip_offset, -CONFIG.idle_crouch + 0.001, "con la cadera otra vez baja")


func test_base_softness_is_small_and_inside_its_range() -> void:
	for mode: PoseMotion.Mode in PoseMotion.Mode.values():
		var value: float = PoseMotion.base_softness(CONFIG, mode)
		assert_between(value, 0.0, StickmanConfig.MAX_BASE_SOFTNESS, "modo %d" % mode)
	var wild: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	wild.idle_softness = 5.0
	wild.run_softness = -2.0
	assert_eq(PoseMotion.base_softness(wild, PoseMotion.Mode.IDLE), 1.0, "se recorta a 1")
	assert_eq(PoseMotion.base_softness(wild, PoseMotion.Mode.RUN), 0.0, "y a 0")
	assert_gt(wild.validate().size(), 0, "y la configuracion lo da por malo")


func test_base_softness_reaches_spine_and_head_and_never_hip_or_legs() -> void:
	var base: PackedFloat32Array = PoseLibrary.stand()
	assert_eq(_motion.get_soft_segments().size(), 0, "sin animar no hay blandura de base")
	_motion.update(CONFIG, base, true, false, STILL, RIGHT)
	var idle: Array[int] = _motion.get_soft_segments()
	_motion.update(CONFIG, PoseLibrary.run(1.0), true, true, Vector2(300.0, 0.0), RIGHT)
	var running: Array[int] = _motion.get_soft_segments()
	_motion.update(CONFIG, base, false, false, Vector2(0.0, -300.0), RIGHT)
	var flying: Array[int] = _motion.get_soft_segments()
	for segments: Array[int] in [idle, running, flying]:
		assert_true(segments.has(Segment.Id.CHEST) and segments.has(Segment.Id.HEAD))
		assert_false(segments.has(Segment.Id.HIP), "la cadera sigue firme")
		for id: int in PoseLibrary.LEG_SEGMENTS:
			assert_false(segments.has(id), "%s sigue firme" % Segment.NAMES[id])
	assert_false(idle.has(Segment.Id.FOREARM_NEAR), "en el suelo los brazos se quedan como estan")
	assert_false(running.has(Segment.Id.UPPER_ARM_FAR))
	assert_true(flying.has(Segment.Id.FOREARM_NEAR), "en el aire tambien los brazos")
	assert_true(flying.has(Segment.Id.UPPER_ARM_FAR))


func test_muscles_take_the_larger_of_hit_softness_and_base_softness() -> void:
	var stickman: Stickman = Stickman.create(CONFIG, 0, Vector2.ZERO, Color.WHITE)
	add_child_autofree(stickman)
	var muscles: Muscles = Muscles.new()
	muscles.setup(CONFIG, stickman.segments)
	var chest: int = Segment.Id.CHEST
	var arm: int = Segment.Id.FOREARM_NEAR
	var thigh: int = Segment.Id.THIGH_NEAR
	muscles.base_softness = 0.3
	muscles.base_segments = PoseMotion.SPINE_SEGMENTS
	assert_almost_eq(muscles.get_segment_softness(chest), 0.3, 0.0001)
	assert_eq(muscles.get_segment_softness(arm), 0.0, "el brazo no esta en la lista")
	assert_eq(muscles.get_segment_softness(thigh), 0.0)
	assert_almost_eq(
		muscles.get_segment_damping(chest, 1.0),
		CONFIG.muscle_zetas[chest] * lerpf(1.0, CONFIG.soft_zeta_scales[chest], 0.3),
		0.0001,
		"el pecho se amortigua menos",
	)
	assert_eq(muscles.get_segment_strength(arm, 1.0), 1.0)
	assert_eq(muscles.get_segment_strength(thigh, 1.0), 1.0, "las piernas, enteras")
	# Un golpe (blandura 0.9) manda sobre la de base en todo el cuerpo.
	muscles.softness = 0.9
	assert_almost_eq(muscles.get_segment_softness(chest), 0.9, 0.0001)
	assert_almost_eq(muscles.get_segment_softness(arm), 0.9, 0.0001)
	# Y un brazo que golpea no usa ninguna.
	muscles.softness = 0.0
	muscles.base_segments = PoseMotion.SOFT_SEGMENTS
	assert_lt(muscles.get_segment_damping(arm, 1.0), CONFIG.muscle_zetas[arm])
	assert_eq(muscles.get_segment_damping(arm, 1.0, true), CONFIG.attack_muscle_zeta)
	assert_eq(muscles.get_segment_strength(arm, 1.0, true), 1.0)


func test_config_rejects_values_that_break_the_standing_tolerance() -> void:
	var deep: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	deep.idle_breath_px = StickmanConfig.MAX_HIP_DROP
	assert_gt(deep.validate().size(), 0, "bajar demasiado la cadera")
	var steep: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	steep.run_lean_max = StickmanConfig.MAX_LEAN_DEG + 1.0
	assert_gt(steep.validate().size(), 0, "inclinarse demasiado")
	var short: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	short.pose_idle = PackedFloat32Array([0.0, 0.0])
	assert_gt(short.validate().size(), 0, "una pose con angulos de menos")


func test_lift_with_an_offset_holds_the_hip_lower() -> void:
	var mass: float = CONFIG.get_total_mass()
	var plain: float = Balance.compute_lift(CONFIG, mass, 980.0, CONFIG.stand_height, 0.0)
	var lowered: float = Balance.compute_lift(
		CONFIG,
		mass,
		980.0,
		CONFIG.stand_height - 3.0,
		0.0,
		-3.0,
	)
	assert_almost_eq(lowered, plain, 0.01, "3 px mas abajo con -3 de objetivo pesa lo mismo")
	var same_height: float = Balance.compute_lift(
		CONFIG,
		mass,
		980.0,
		CONFIG.stand_height,
		0.0,
		-3.0,
	)
	assert_lt(same_height, plain, "a la misma altura, con el objetivo mas bajo sostiene menos")


func test_idle_anchor_pulls_back_and_is_capped() -> void:
	assert_eq(Balance.compute_anchor(CONFIG, 0.0), 0.0)
	assert_lt(
		Balance.compute_anchor(CONFIG, 2.0),
		0.0,
		"a la derecha del ancla tira a la izquierda",
	)
	assert_gt(Balance.compute_anchor(CONFIG, -2.0), 0.0)
	var at_slack: float = Balance.compute_anchor(CONFIG, CONFIG.idle_anchor_slack)
	assert_almost_eq(Balance.compute_anchor(CONFIG, 500.0), at_slack, 0.001, "no ve mas lejos")
	assert_lt(absf(at_slack), CONFIG.move_accel_ground * 0.2, "y es flojo frente al freno")


func _assert_same_pose(
	pose: PackedFloat32Array,
	expected: PackedFloat32Array,
	label: String,
) -> void:
	assert_eq(pose.size(), expected.size(), label)
	for id: int in mini(pose.size(), expected.size()):
		assert_almost_eq(pose[id], expected[id], 0.01, "%s: %s" % [label, Segment.NAMES[id]])


func _assert_inside_limits(pose: PackedFloat32Array, label: String) -> void:
	for joint: int in StickmanConfig.JOINT_COUNT:
		var child: int = StickmanConfig.JOINT_CHILD[joint]
		var parent: int = StickmanConfig.JOINT_PARENT[joint]
		var relative: float = CONFIG.to_godot_angle(child, pose[child], RIGHT)
		if CONFIG.muscle_spaces[child] == Muscles.Space.WORLD:
			relative -= CONFIG.to_godot_angle(parent, pose[parent], RIGHT)
		var limits: Vector2 = CONFIG.get_limit_range(joint, RIGHT)
		assert_between(
			relative,
			limits.x - 0.0001,
			limits.y + 0.0001,
			"%s: %s" % [label, StickmanConfig.JOINT_NAMES[joint]],
		)
