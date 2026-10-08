extends GutTest

var _attack: AttackData


func before_each() -> void:
	_attack = AttackData.new()
	_attack.id = 1
	_attack.display_name = "Prueba"
	_attack.damage = 5.0
	_attack.base_knockback = 20.0
	_attack.knockback_growth = 40.0
	_attack.angle_degrees = 30.0
	_attack.reach = 60.0
	_attack.hitbox_radius = 14.0
	_attack.charge_ticks = 0
	_attack.startup_ticks = 8
	_attack.active_ticks = 6
	_attack.recovery_ticks = 18
	_attack.cooldown_ticks = 36
	_attack.strike_pose_ticks = 12


func test_a_sane_attack_has_no_problems() -> void:
	assert_eq(_attack.validate().size(), 0, "%s" % ", ".join(_attack.validate()))


func test_an_empty_attack_is_not_valid() -> void:
	# Un .tres al que le falte un campo se queda con el valor por defecto, que nunca es valido.
	assert_gt(AttackData.new().validate().size(), 0)


func test_id_must_fit_in_a_byte_and_not_be_zero() -> void:
	for bad: int in [0, -1, 256]:
		_attack.id = bad
		assert_eq(_attack.validate().size(), 1, "id %d" % bad)
	for good: int in [1, 255]:
		_attack.id = good
		assert_eq(_attack.validate().size(), 0, "id %d" % good)


func test_name_is_required() -> void:
	_attack.display_name = "  "
	assert_eq(_attack.validate().size(), 1)


func test_hit_numbers_out_of_range_are_reported() -> void:
	_attack.damage = 0.0
	assert_eq(_attack.validate().size(), 1, "dano cero")
	_attack.damage = 150.0
	assert_eq(_attack.validate().size(), 1, "dano enorme")
	_attack.damage = NAN
	assert_eq(_attack.validate().size(), 1, "dano no finito")
	_attack.damage = 5.0
	_attack.base_knockback = -1.0
	assert_eq(_attack.validate().size(), 1, "bkb negativo")
	_attack.base_knockback = 20.0
	_attack.knockback_growth = 500.0
	assert_eq(_attack.validate().size(), 1, "kbg enorme")
	_attack.knockback_growth = 40.0
	_attack.angle_degrees = 120.0
	assert_eq(_attack.validate().size(), 1, "angulo hacia atras")


func test_reach_and_radius_out_of_range_are_reported() -> void:
	_attack.reach = 0.0
	assert_eq(_attack.validate().size(), 1, "sin alcance")
	_attack.reach = 5000.0
	assert_eq(_attack.validate().size(), 1, "alcance enorme")
	_attack.reach = 20.0
	assert_eq(_attack.validate().size(), 1, "mas corto que su diametro")
	_attack.reach = 60.0
	_attack.hitbox_radius = 0.0
	assert_eq(_attack.validate().size(), 1, "sin radio")


func test_timing_out_of_range_is_reported() -> void:
	_attack.active_ticks = 0
	assert_gt(_attack.validate().size(), 0, "sin ticks activos nunca golpea")
	_attack.active_ticks = 6
	_attack.startup_ticks = -1
	assert_eq(_attack.validate().size(), 1, "preparacion negativa")
	_attack.startup_ticks = 8
	_attack.charge_ticks = -1
	assert_eq(_attack.validate().size(), 1, "carga negativa")
	_attack.charge_ticks = 0
	_attack.cooldown_ticks = 31
	assert_eq(_attack.validate().size(), 1, "cooldown mas corto que el ataque")
	_attack.cooldown_ticks = 32
	assert_eq(_attack.validate().size(), 0, "cooldown igual a la duracion total")


func test_strike_pose_lasts_at_least_the_active_window() -> void:
	_attack.strike_pose_ticks = 5
	assert_eq(_attack.validate().size(), 1, "mas corta que el hitbox")
	_attack.strike_pose_ticks = 25
	assert_eq(_attack.validate().size(), 1, "mas larga que el ataque")
	_attack.strike_pose_ticks = 24
	assert_eq(_attack.validate().size(), 0)


func test_derived_times() -> void:
	assert_eq(_attack.get_total_ticks(), 32)
	assert_almost_eq(_attack.get_cooldown_seconds(), 0.3, 0.0001)
	assert_almost_eq(_attack.get_charge_seconds(), 0.0, 0.0001)


func test_knockback_uses_the_attack_numbers() -> void:
	assert_almost_eq(
		_attack.compute_knockback(55.0),
		Knockback.compute(55.0, 5.0, 100.0, 40.0, 20.0),
		0.0001,
	)
	assert_almost_eq(_attack.compute_knockback(55.0), 37.98, 0.01)
	assert_lt(_attack.compute_knockback(55.0, 130.0), _attack.compute_knockback(55.0), "mas peso")
