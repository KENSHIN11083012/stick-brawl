extends GutTest


func test_content_is_valid() -> void:
	var problems: PackedStringArray = ContentDB.validate()
	assert_eq(problems.size(), 0, "problemas: %s" % ", ".join(problems))
	assert_eq(ContentDB.report_problems(), 0)


func test_every_attack_id_is_unique_and_positive() -> void:
	var seen: Dictionary[int, bool] = { }
	assert_gt(ContentDB.get_attacks().size(), 0, "hay ataques")
	for attack: AttackData in ContentDB.get_attacks():
		assert_gt(attack.id, 0, "%s" % attack.display_name)
		assert_lte(attack.id, AttackData.MAX_ID, "%s cabe en un byte" % attack.display_name)
		assert_false(seen.has(attack.id), "id %d repetido" % attack.id)
		seen[attack.id] = true


func test_lookup_by_id_returns_the_same_resource() -> void:
	for attack: AttackData in ContentDB.get_attacks():
		assert_same(ContentDB.get_attack(attack.id), attack, "%s" % attack.display_name)
		assert_true(ContentDB.has_attack(attack.id))
	assert_same(ContentDB.get_attack(ContentDB.ATTACK_JAB), ContentDB.get_attack(1))


func test_unknown_id_returns_null_without_error() -> void:
	for id: int in [0, -1, 99, 200, 255, 256, 70000]:
		assert_null(ContentDB.get_attack(id), "id %d" % id)
		assert_false(ContentDB.has_attack(id))


func test_declared_ids_are_stable() -> void:
	# Estos numeros viajan por la red: cambiarlos rompe la compatibilidad entre versiones.
	assert_eq(ContentDB.ATTACK_JAB, 1)
	assert_eq(ContentDB.ATTACK_STRONG_PUNCH, 2)
	assert_eq(ContentDB.get_attack(ContentDB.ATTACK_JAB).display_name, "Jab")
	assert_eq(ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH).display_name, "Golpe fuerte")
	assert_eq(ContentDB.ATTACK_IDS.size(), ContentDB.get_attacks().size())


func test_jab_has_exactly_the_plan_numbers() -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	assert_eq(jab.damage, 5.0)
	assert_eq(jab.base_knockback, 20.0)
	assert_eq(jab.knockback_growth, 40.0)
	assert_eq(jab.angle_degrees, 30.0)
	assert_eq(jab.reach, 60.0)
	assert_eq(jab.active_ticks, 6)
	assert_eq(jab.cooldown_ticks, 36)
	assert_almost_eq(jab.get_cooldown_seconds(), 0.30, 0.0001)
	assert_eq(jab.charge_ticks, 0, "sale con un toque")


func test_strong_punch_has_exactly_the_plan_numbers() -> void:
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	assert_eq(strong.damage, 13.0)
	assert_eq(strong.base_knockback, 30.0)
	assert_eq(strong.knockback_growth, 100.0)
	assert_eq(strong.angle_degrees, 40.0)
	assert_eq(strong.reach, 70.0)
	assert_eq(strong.active_ticks, 8)
	assert_eq(strong.cooldown_ticks, 72)
	assert_almost_eq(strong.get_cooldown_seconds(), 0.60, 0.0001)
	assert_eq(strong.charge_ticks, 36)
	assert_almost_eq(strong.get_charge_seconds(), 0.30, 0.0001, "mantener 0.30 s")


func test_punch_timing_follows_the_plan() -> void:
	# Solo los punetazos: los ataques de las armas (6b) tienen sus propios tiempos.
	for id: int in [ContentDB.ATTACK_JAB, ContentDB.ATTACK_STRONG_PUNCH]:
		var attack: AttackData = ContentDB.get_attack(id)
		# 0.07 s de preparacion, 0.10 s de pose de golpe y 0.15 s de recuperacion, en ticks de 120 Hz.
		assert_eq(attack.startup_ticks, 8, "%s" % attack.display_name)
		assert_eq(attack.strike_pose_ticks, 12, "%s" % attack.display_name)
		assert_eq(attack.recovery_ticks, 18, "%s" % attack.display_name)
		assert_eq(attack.pose, PoseLibrary.AttackPose.PUNCH)
		assert_lte(attack.get_total_ticks(), attack.cooldown_ticks, "%s" % attack.display_name)


func test_duplicate_ids_are_reported() -> void:
	var first: AttackData = _make_valid(7)
	var second: AttackData = _make_valid(7)
	var problems: PackedStringArray = ContentDB.validate_attacks([first, second], [7])
	assert_eq(problems.size(), 1, "%s" % ", ".join(problems))
	assert_string_contains(problems[0], "repetido")


func test_undeclared_and_missing_ids_are_reported() -> void:
	var undeclared: PackedStringArray = ContentDB.validate_attacks([_make_valid(9)], [])
	assert_eq(undeclared.size(), 1, "%s" % ", ".join(undeclared))
	assert_string_contains(undeclared[0], "no esta declarado")
	var missing: PackedStringArray = ContentDB.validate_attacks([_make_valid(9)], [9, 10])
	assert_eq(missing.size(), 1, "%s" % ", ".join(missing))
	assert_string_contains(missing[0], "no tiene recurso")


func test_a_missing_resource_is_reported() -> void:
	var problems: PackedStringArray = ContentDB.validate_attacks([null, _make_valid(4)], [4])
	assert_eq(problems.size(), 1, "%s" % ", ".join(problems))
	assert_string_contains(problems[0], "no se pudo cargar")


func test_invalid_attack_numbers_are_reported_with_the_attack_name() -> void:
	var broken: AttackData = _make_valid(5)
	broken.damage = -1.0
	var problems: PackedStringArray = ContentDB.validate_attacks([broken], [5])
	assert_eq(problems.size(), 1, "%s" % ", ".join(problems))
	assert_string_contains(problems[0], "Prueba")
	assert_string_contains(problems[0], "dano")


func _make_valid(id: int) -> AttackData:
	var attack: AttackData = AttackData.new()
	attack.id = id
	attack.display_name = "Prueba"
	attack.damage = 5.0
	attack.base_knockback = 20.0
	attack.knockback_growth = 40.0
	attack.angle_degrees = 30.0
	attack.reach = 60.0
	attack.hitbox_radius = 14.0
	attack.startup_ticks = 8
	attack.active_ticks = 6
	attack.recovery_ticks = 18
	attack.cooldown_ticks = 36
	attack.strike_pose_ticks = 12
	return attack
