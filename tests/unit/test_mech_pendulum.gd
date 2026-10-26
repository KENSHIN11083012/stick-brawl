extends GutTest
## Bola de pinchos en pendulo (MechPendulum y sus datos, MechSwing): donde esta la bola es funcion
## pura de la hora de la ronda (periodo y fase), a quien toca, hacia donde lanza y los numeros de
## su golpe. El dano de verdad lo prueba el escenario mech_pendulum.

const ZONE: Rect2 = Rect2(-3480.0, -390.0, 560.0, 330.0)
const PIVOT: Vector2 = Vector2(-3200.0, -390.0)
const LENGTH: float = 296.0


func _make(swing: MechSwing = MechSwing.new()) -> MechPendulum:
	var pendulum: MechPendulum = MechPendulum.new()
	pendulum.setup(
		1,
		HazardAnchor.Kind.PENDULUM,
		ZONE,
		TrapAuthority.ATTACKS[HazardAnchor.Kind.PENDULUM],
	)
	pendulum.configure(swing)
	return pendulum


func _standing(hip: Vector2) -> PackedFloat32Array:
	return StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, hip)


func test_swing_data_validation() -> void:
	var swing: MechSwing = MechSwing.new()
	assert_eq(swing.validate().size(), 0, "los valores por defecto valen")
	swing.swing_degrees = 120.0
	assert_gt(swing.validate().size(), 0)
	swing.swing_degrees = 55.0
	swing.period_ms = 100
	assert_gt(swing.validate().size(), 0)
	swing.period_ms = 3200
	swing.ball_radius = 4.0
	assert_gt(swing.validate().size(), 0)


func test_attack_numbers_are_registered() -> void:
	var attack: AttackData = TrapAuthority.ATTACKS[HazardAnchor.Kind.PENDULUM]
	assert_eq(attack.id, TrapAuthority.ATTACK_PENDULUM)
	assert_eq(attack.id, 46)
	assert_eq(attack.damage, 40.0, "sub-fase P7: castiga mas")
	assert_eq(attack.validate().size(), 0)
	assert_eq(TrapAuthority.validate_attacks().size(), 0)
	assert_false(Knockback.is_flinch(attack.compute_knockback(attack.damage)), "al 0 % lanza")


func test_ball_is_a_pure_function_of_the_round_clock() -> void:
	var pendulum: MechPendulum = _make()
	autofree(pendulum)
	assert_eq(pendulum.get_pivot(), PIVOT, "cuelga del centro del lado de arriba")
	assert_eq(pendulum.get_length(), LENGTH)
	assert_almost_eq(
		pendulum.get_angle_at(0.0),
		deg_to_rad(55.0),
		0.0001,
		"a la hora 0, a la derecha",
	)
	assert_almost_eq(pendulum.get_angle_at(800.0), 0.0, 0.0001, "a un cuarto, abajo")
	assert_lt(pendulum.get_ball_speed_x_at(800.0), 0.0, "y yendo hacia la izquierda")
	assert_almost_eq(pendulum.get_angle_at(1600.0), deg_to_rad(-55.0), 0.0001)
	assert_almost_eq(pendulum.get_ball_speed_x_at(1600.0), 0.0, 0.01, "en el extremo se para")
	assert_gt(pendulum.get_ball_speed_x_at(2400.0), 0.0, "vuelve hacia la derecha")
	var bottom: Vector2 = pendulum.get_ball_at(800.0)
	assert_almost_eq(bottom.x, PIVOT.x, 0.001)
	assert_almost_eq(bottom.y, PIVOT.y + LENGTH, 0.001)
	assert_almost_eq(bottom.y + 34.0, ZONE.end.y, 0.001, "abajo del todo toca el fondo del ancla")
	for time_ms: int in range(-4000, 9000, 173):
		assert_eq(pendulum.get_ball_at(time_ms), pendulum.get_ball_at(time_ms), "misma hora")
		assert_almost_eq(
			pendulum.get_angle_at(time_ms),
			pendulum.get_angle_at(time_ms + 3200),
			0.0001,
			"se repite cada periodo (%d)" % time_ms,
		)
		assert_almost_eq(pendulum.get_ball_at(time_ms).distance_to(PIVOT), LENGTH, 0.001)
	assert_eq(pendulum.describe_at(800), "-3200.00,-94.00")
	assert_true(pendulum.is_active_at(123), "siempre hace dano")


func test_phase_shifts_the_swing() -> void:
	var late: MechSwing = MechSwing.new()
	late.phase_ms = 1600
	var pendulum: MechPendulum = _make(late)
	autofree(pendulum)
	assert_almost_eq(pendulum.get_angle_at(1600.0), deg_to_rad(55.0), 0.0001)
	assert_almost_eq(pendulum.get_angle_at(0.0), deg_to_rad(-55.0), 0.0001)
	# Con medio periodo de diferencia, dos pendulos van siempre uno en espejo del otro.
	var other: MechPendulum = _make()
	autofree(other)
	for time_ms: int in range(0, 6400, 131):
		assert_almost_eq(pendulum.get_angle_at(time_ms), -other.get_angle_at(time_ms), 0.0001)


func test_reach_covers_the_swing_and_fits_the_anchor() -> void:
	var pendulum: MechPendulum = _make()
	autofree(pendulum)
	var reach: Rect2 = pendulum.get_reach_rect()
	assert_true(
		ZONE.grow(1.0).encloses(reach),
		"el rectangulo del ancla cubre el vaiven: %s" % reach,
	)
	for time_ms: int in range(0, 3200, 29):
		var ball: Vector2 = pendulum.get_ball_at(time_ms)
		assert_true(
			reach.grow(0.001).encloses(Rect2(ball - Vector2.ONE * 34.0, Vector2.ONE * 68.0)),
			"la bola a los %d ms" % time_ms,
		)


func test_it_touches_who_the_ball_reaches_and_throws_the_way_it_goes() -> void:
	var pendulum: MechPendulum = _make()
	autofree(pendulum)
	var below: Vector2 = Vector2(PIVOT.x, -56.0)
	assert_ne(
		pendulum.find_touch(_standing(below), 800),
		Trap.NO_TOUCH,
		"bajo el eje, con la bola abajo",
	)
	assert_eq(pendulum.find_touch(_standing(below), 0), Trap.NO_TOUCH, "con la bola en el extremo")
	var far: Vector2 = Vector2(PIVOT.x + 360.0, -56.0)
	for time_ms: int in range(0, 3200, 40):
		assert_eq(pendulum.find_touch(_standing(far), time_ms), Trap.NO_TOUCH, "fuera del vaiven")
	assert_eq(pendulum.get_gap_at(Vector2(PIVOT.x, -94.0), 800), 0.0)
	assert_almost_eq(pendulum.get_gap_at(Vector2(PIVOT.x + 50.0, -94.0), 800), 16.0, 0.001)
	# Lanza hacia donde va la bola: a los 0.8 s hacia la izquierda, a los 2.4 s hacia la derecha.
	assert_eq(pendulum.get_push_side(below, 800), -1)
	assert_eq(pendulum.get_push_side(below, 2400), 1)
	# Parada en el extremo, hacia el lado de la bola en el que esta la victima.
	var ball: Vector2 = pendulum.get_ball_at(0.0)
	assert_eq(pendulum.get_push_side(ball + Vector2(-20.0, 0.0), 0), -1)
	assert_eq(pendulum.get_push_side(ball + Vector2(20.0, 0.0), 0), 1)
	var source: Vector2 = pendulum.get_source_point(Vector2(PIVOT.x + 100.0, -94.0), 800)
	assert_almost_eq(
		source.x,
		PIVOT.x + 34.0,
		0.001,
		"de donde viene el golpe: el borde de la bola",
	)
	assert_almost_eq(source.y, -94.0, 0.001)
