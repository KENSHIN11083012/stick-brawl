extends GutTest
## Laser de barrido (MechSweepLaser y sus datos, MechSweep): hacia donde apunta el rayo es funcion
## pura de la hora de la ronda (periodo y fase), a quien toca, hacia donde empuja y los numeros de
## su golpe. El dano de verdad lo prueba el escenario mech_sweep.

const ZONE: Rect2 = Rect2(-2830.0, -360.0, 460.0, 350.0)
const PIVOT: Vector2 = Vector2(-2600.0, -360.0)


func _make(sweep: MechSweep = MechSweep.new()) -> MechSweepLaser:
	var laser: MechSweepLaser = MechSweepLaser.new()
	laser.setup(
		1,
		HazardAnchor.Kind.SWEEP_LASER,
		ZONE,
		TrapAuthority.ATTACKS[HazardAnchor.Kind.SWEEP_LASER],
	)
	laser.configure(sweep)
	return laser


func _standing(hip: Vector2) -> PackedFloat32Array:
	return StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, hip)


func test_sweep_data_validation() -> void:
	var sweep: MechSweep = MechSweep.new()
	assert_eq(sweep.validate().size(), 0, "los valores por defecto valen")
	sweep.period_ms = 0
	assert_gt(sweep.validate().size(), 0)
	sweep.period_ms = -3000
	assert_gt(sweep.validate().size(), 0, "periodo negativo solo dando vueltas")
	sweep.spin = true
	assert_eq(sweep.validate().size(), 0)
	sweep.beam_width = 1.0
	assert_gt(sweep.validate().size(), 0)


func test_attack_numbers_are_registered() -> void:
	var attack: AttackData = TrapAuthority.ATTACKS[HazardAnchor.Kind.SWEEP_LASER]
	assert_eq(attack.id, TrapAuthority.ATTACK_SWEEP_LASER)
	assert_eq(attack.id, 45)
	assert_eq(attack.damage, 10.0)
	assert_eq(attack.cooldown_ticks, 30, "un golpe cada 0.25 s a quien siga dentro")
	assert_eq(attack.validate().size(), 0)
	assert_eq(TrapAuthority.validate_attacks().size(), 0)
	assert_false(Knockback.is_flinch(attack.compute_knockback(attack.damage)), "al 0 % lanza")


func test_angle_is_a_pure_function_of_the_round_clock() -> void:
	var laser: MechSweepLaser = _make()
	autofree(laser)
	assert_eq(laser.get_pivot(), PIVOT, "el emisor, en el centro del lado de arriba")
	assert_eq(laser.get_length(), 350.0)
	assert_almost_eq(laser.get_angle_at(0.0), 0.0, 0.0001, "a la hora 0, recto hacia abajo")
	assert_gt(laser.get_spin_at(0.0), 0.0, "y yendo hacia la derecha")
	assert_almost_eq(laser.get_angle_at(1250.0), deg_to_rad(40.0), 0.0001)
	assert_almost_eq(laser.get_spin_at(1250.0), 0.0, 0.0001, "en el extremo se para")
	assert_almost_eq(laser.get_angle_at(2500.0), 0.0, 0.0001)
	assert_lt(laser.get_spin_at(2500.0), 0.0, "vuelve hacia la izquierda")
	assert_almost_eq(laser.get_angle_at(3750.0), deg_to_rad(-40.0), 0.0001)
	assert_almost_eq(laser.get_tip_at(0.0).y, -10.0, 0.001)
	assert_almost_eq(laser.get_tip_at(1250.0).x, PIVOT.x + 350.0 * sin(deg_to_rad(40.0)), 0.001)
	for time_ms: int in range(-6000, 14000, 211):
		assert_eq(laser.get_angle_at(time_ms), laser.get_angle_at(time_ms), "misma hora")
		assert_almost_eq(
			laser.get_angle_at(time_ms),
			laser.get_angle_at(time_ms + 5000),
			0.0001,
			"se repite cada periodo (%d)" % time_ms,
		)
		assert_between(laser.get_angle_at(time_ms), deg_to_rad(-40.001), deg_to_rad(40.001))
	assert_eq(laser.describe_at(1250), "40.00")
	assert_true(laser.is_active_at(0), "siempre encendido")
	assert_true(laser.is_active_at(3333))


func test_phase_and_spin() -> void:
	var late: MechSweep = MechSweep.new()
	late.phase_ms = 1000
	var laser: MechSweepLaser = _make(late)
	autofree(laser)
	assert_almost_eq(laser.get_angle_at(1000.0), 0.0, 0.0001)
	assert_almost_eq(laser.get_angle_at(2250.0), deg_to_rad(40.0), 0.0001)
	var round_trip: MechSweep = MechSweep.new()
	round_trip.spin = true
	round_trip.period_ms = 4000
	var spinner: MechSweepLaser = _make(round_trip)
	autofree(spinner)
	assert_eq(spinner.get_pivot(), ZONE.get_center(), "dando vueltas, el emisor va en el centro")
	assert_eq(spinner.get_length(), 175.0)
	assert_almost_eq(spinner.get_angle_at(1000.0), PI * 0.5, 0.0001)
	assert_almost_eq(spinner.get_spin_at(123.0), TAU / 4.0, 0.0001)
	var reach: Rect2 = spinner.get_reach_rect()
	assert_almost_eq(reach.size.x, 350.0 + 14.0, 0.5, "barre un circulo")
	assert_almost_eq(reach.size.y, 350.0 + 14.0, 0.5)


func test_reach_covers_the_sweep_and_fits_the_anchor() -> void:
	var laser: MechSweepLaser = _make()
	autofree(laser)
	var reach: Rect2 = laser.get_reach_rect()
	assert_true(
		ZONE.grow(8.0).encloses(reach),
		"el rectangulo del ancla cubre el barrido: %s" % reach,
	)
	for time_ms: int in range(0, 5000, 37):
		assert_true(reach.has_point(laser.get_tip_at(time_ms)), "la punta a los %d ms" % time_ms)


func test_it_touches_who_the_beam_crosses_and_pushes_the_way_it_sweeps() -> void:
	var laser: MechSweepLaser = _make()
	autofree(laser)
	var below: Vector2 = Vector2(PIVOT.x, -56.0)
	assert_ne(laser.find_touch(_standing(below), 0), Trap.NO_TOUCH, "bajo el emisor, a la hora 0")
	assert_eq(laser.find_touch(_standing(below), 1250), Trap.NO_TOUCH, "con el rayo en el extremo")
	var far: Vector2 = Vector2(PIVOT.x + 330.0, -56.0)
	for time_ms: int in range(0, 5000, 50):
		assert_eq(laser.find_touch(_standing(far), time_ms), Trap.NO_TOUCH, "fuera del barrido")
	assert_eq(laser.get_gap_at(PIVOT + Vector2(0.0, 100.0), 0), 0.0)
	assert_almost_eq(laser.get_gap_at(PIVOT + Vector2(27.0, 100.0), 0), 20.0, 0.001)
	assert_almost_eq(
		laser.get_gap_at(PIVOT + Vector2(0.0, 400.0), 0),
		43.0,
		0.001,
		"pasada la punta",
	)
	# Empuja hacia donde barre: a la hora 0 hacia la derecha, medio periodo despues hacia la izquierda.
	assert_eq(laser.get_push_side(below, 0), 1)
	assert_eq(laser.get_push_side(below, 2500), -1)
	# En el extremo (casi parado), hacia el lado del rayo en el que esta la victima.
	var tip: Vector2 = laser.get_tip_at(1250.0)
	assert_eq(laser.get_push_side(tip + Vector2(-60.0, -20.0), 1250), -1)
	assert_eq(laser.get_push_side(tip + Vector2(30.0, -40.0), 1250), 1)
	assert_eq(laser.get_source_point(below, 0), below, "de donde viene el golpe: el punto del rayo")
