extends GutTest
## Las armas dadas de alta en ContentDB y los numeros de cada una. Los del plan 5.7 se comparan uno
## a uno: son reglas del juego, no ajustes.


func test_weapon_ids_are_stable() -> void:
	# Estos numeros viajan por la red: cambiarlos rompe la compatibilidad entre versiones.
	assert_eq(ContentDB.WEAPON_PISTOL, 1)
	assert_eq(ContentDB.get_weapon(ContentDB.WEAPON_PISTOL).display_name, "Pistola")
	assert_eq(ContentDB.WEAPON_IDS.size(), ContentDB.get_weapons().size())


func test_every_weapon_is_valid_and_unique() -> void:
	var seen: Dictionary[int, bool] = { }
	assert_gt(ContentDB.get_weapons().size(), 0, "hay armas")
	for weapon: WeaponData in ContentDB.get_weapons():
		assert_eq(weapon.validate().size(), 0, "%s: %s" % [weapon.display_name, weapon.validate()])
		assert_gt(weapon.id, 0, weapon.display_name)
		assert_lte(weapon.id, WeaponData.MAX_ID, "%s cabe en un byte" % weapon.display_name)
		assert_false(seen.has(weapon.id), "id %d repetido" % weapon.id)
		seen[weapon.id] = true
		assert_same(ContentDB.get_weapon(weapon.id), weapon)
		assert_true(ContentDB.has_weapon(weapon.id))
	assert_eq(ContentDB.validate().size(), 0, "contenido: %s" % ContentDB.validate())


func test_unknown_weapon_id_returns_null_without_error() -> void:
	for id: int in [0, -1, 200, 255, 256, 70000]:
		assert_null(ContentDB.get_weapon(id), "id %d" % id)
		assert_false(ContentDB.has_weapon(id))


func test_pistol_has_the_plan_numbers() -> void:
	var pistol: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)
	assert_eq(pistol.kind, WeaponData.Kind.HITSCAN)
	assert_eq(pistol.ammo, 15)
	assert_eq(pistol.damage, 6.0)
	assert_eq(pistol.throw_damage, 9.0, "lanzar cualquier arma: 9 %")
	assert_false(pistol.auto_fire, "semiautomatica")
	assert_almost_eq(pistol.get_fire_cooldown_seconds(), 0.25, 0.0001)
	assert_eq(pistol.get_fire_cooldown_ms(), 250)
	assert_true(pistol.uses_ammo())
	assert_gt(pistol.spawn_weight, 0.0, "cae sola")


func test_thrown_weapon_launches_even_at_zero_percent() -> void:
	# Un arma lanzada debe lanzar (KB de 30 o mas), no solo sacudir, a una victima que estaba al 0 %.
	for weapon: WeaponData in ContentDB.get_weapons():
		var kb: float = weapon.compute_throw_knockback(weapon.throw_damage)
		assert_gte(kb, Knockback.FLINCH_KB, "%s lanzada: KB %.1f" % [weapon.display_name, kb])


func test_pistol_shot_is_a_flinch_at_low_percent_and_launches_later() -> void:
	var pistol: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)
	assert_lt(pistol.compute_knockback(pistol.damage), Knockback.FLINCH_KB, "al 6 % solo sacude")
	assert_gt(pistol.compute_knockback(120.0), Knockback.FLINCH_KB, "al 120 % ya desplaza")
	assert_gt(pistol.compute_knockback(120.0), pistol.compute_knockback(60.0), "crece con el %")


func test_validate_reports_broken_numbers() -> void:
	var weapon: WeaponData = WeaponData.new()
	var problems: PackedStringArray = weapon.validate()
	assert_gt(problems.size(), 5, "un arma vacia no vale: %s" % problems)
	var copy: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL).duplicate() as WeaponData
	assert_eq(copy.validate().size(), 0)
	copy.ammo = 0
	assert_eq(copy.validate().size(), 1, "un arma de fuego sin municion")
	copy.ammo = 15
	copy.throw_speed = 0.0
	assert_eq(copy.validate().size(), 1, "sin velocidad de lanzamiento")
	copy.throw_speed = 900.0
	copy.id = 300
	assert_eq(copy.validate().size(), 1, "id fuera de un byte")


func test_validate_weapons_reports_list_problems() -> void:
	var pistol: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)
	var twice: Array[WeaponData] = [pistol, pistol]
	var declared: Array[int] = [ContentDB.WEAPON_PISTOL]
	assert_eq(ContentDB.validate_weapons(twice, declared).size(), 1, "id repetido")
	var none: Array[WeaponData] = []
	assert_eq(ContentDB.validate_weapons(none, declared).size(), 1, "declarado sin recurso")
	var single: Array[WeaponData] = [pistol]
	var undeclared: Array[int] = []
	assert_eq(ContentDB.validate_weapons(single, undeclared).size(), 1, "recurso sin declarar")
	assert_eq(ContentDB.validate_weapons(single, declared).size(), 0)


func test_pistol_drawing_fits_its_collision_box() -> void:
	var pistol: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)
	var box: Rect2 = Rect2(pistol.body_center - pistol.body_size * 0.5, pistol.body_size).grow(0.01)
	var polygons: Array[PackedVector2Array] = WeaponView.build_polygons(pistol.look)
	assert_gt(polygons.size(), 1, "la pistola son varias formas")
	for polygon: PackedVector2Array in polygons:
		for point: Vector2 in polygon:
			assert_true(box.has_point(point), "%s queda dentro de la caja %s" % [point, box])
	assert_true(box.has_point(pistol.muzzle_offset), "la boca del canon esta en el arma")
	assert_gt(pistol.muzzle_offset.x, pistol.body_size.x * 0.5, "y en su extremo delantero")
