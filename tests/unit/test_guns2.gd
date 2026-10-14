extends GutTest
## Las armas de fuego de la segunda tanda (ids 10 a 19): sus numeros, su dibujo y las piezas nuevas
## que usan (rafaga, municion infinita, explosion de la bala, empuje del retroceso, rebotes). Lo que
## depende de la fisica y de la red (a quien da cada bala, cuanto vuela el tirador) lo prueba el
## escenario guns2.

## Equivalencia con el original: 25 de dano de su pistola = el 6 % de la nuestra.
const SCALE: float = 6.0 / 25.0


func _gun(id: int) -> WeaponData:
	return ContentDB.get_weapon(id)


func test_group_one_ids_are_stable() -> void:
	assert_eq(ContentDB.WEAPON_BOUNCER, 19)
	assert_eq(ContentDB.WEAPON_MINIGUN, 17)
	assert_eq(ContentDB.WEAPON_LASER, 18)
	assert_eq(ContentDB.WEAPON_GOLD_PISTOL, 16)
	assert_eq(ContentDB.WEAPON_M16, 15)
	assert_eq(ContentDB.WEAPON_REVOLVER, 10)
	assert_eq(ContentDB.WEAPON_DESERT_EAGLE, 11)
	assert_eq(ContentDB.WEAPON_AK47, 12)
	assert_eq(ContentDB.WEAPON_M1, 13)
	assert_eq(ContentDB.WEAPON_MILITARY_SHOTGUN, 14)
	for id: int in [10, 11, 12, 13, 14]:
		assert_not_null(_gun(id), "arma %d" % id)
		assert_eq(_gun(id).id, id)
		assert_eq(
			_gun(id).validate().size(),
			0,
			"%s: %s" % [_gun(id).display_name, _gun(id).validate()],
		)


func test_group_one_numbers_follow_the_original() -> void:
	# [id, municion, dano original, cadencia en ticks maxima, automatica]
	var table: Array = [
		[ContentDB.WEAPON_REVOLVER, 6, 35.0, 12, false],
		[ContentDB.WEAPON_DESERT_EAGLE, 15, 70.0, 14, false],
		[ContentDB.WEAPON_AK47, 30, 23.0, 16, true],
		[ContentDB.WEAPON_M1, 8, 40.0, 12, false],
	]
	for row: Array in table:
		var gun: WeaponData = _gun(row[0] as int)
		var original_damage: float = row[2] as float
		var max_cooldown: int = row[3] as int
		assert_eq(gun.kind, WeaponData.Kind.HITSCAN, gun.display_name)
		assert_eq(gun.ammo, row[1] as int, "%s: municion" % gun.display_name)
		var proportional: float = original_damage * SCALE
		assert_almost_eq(gun.damage, proportional, 0.3, "%s: %% proporcional" % gun.display_name)
		assert_eq(fposmod(gun.damage * 2.0, 1.0), 0.0, "%s: redondeado a 0.5" % gun.display_name)
		assert_lte(gun.fire_cooldown_ticks, max_cooldown, "%s: cadencia" % gun.display_name)
		assert_eq(gun.auto_fire, row[4] as bool, "%s: automatica" % gun.display_name)
		assert_eq(gun.pellets, 1)
		assert_lt(gun.damage, WeaponData.MAX_DAMAGE)


func test_nothing_kills_in_one_shot() -> void:
	for weapon: WeaponData in ContentDB.get_weapons():
		if weapon.kind != WeaponData.Kind.HITSCAN:
			continue
		var per_trigger: float = weapon.damage * weapon.pellets * weapon.burst_count
		assert_lt(per_trigger, 40.0, "%s: %% por pulsacion" % weapon.display_name)


func test_revolver_hits_harder_than_the_pistol_and_shoots_as_fast_as_it_is_pressed() -> void:
	var revolver: WeaponData = _gun(ContentDB.WEAPON_REVOLVER)
	var pistol: WeaponData = _gun(ContentDB.WEAPON_PISTOL)
	assert_gt(revolver.damage, pistol.damage)
	assert_lt(revolver.fire_cooldown_ticks, pistol.fire_cooldown_ticks, "mas rapido que la pistola")
	assert_lte(revolver.fire_cooldown_ticks, 10, "al ritmo del clic")
	assert_gt(revolver.recoil_degrees, pistol.recoil_degrees, "mucho retroceso de punteria")
	assert_gt(revolver.inaccuracy_degrees, 0.0, "inestable")
	assert_lt(revolver.ammo, pistol.ammo)


func test_desert_eagle_hits_hardest_and_pushes_most() -> void:
	var eagle: WeaponData = _gun(ContentDB.WEAPON_DESERT_EAGLE)
	var revolver: WeaponData = _gun(ContentDB.WEAPON_REVOLVER)
	assert_gt(eagle.damage, revolver.damage)
	assert_gt(eagle.base_knockback, revolver.base_knockback)
	assert_gt(eagle.knockback_growth, revolver.knockback_growth)
	assert_gt(eagle.recoil_thrust, revolver.recoil_thrust, "mas retroceso")
	assert_gt(eagle.compute_knockback(eagle.damage), Knockback.FLINCH_KB, "ya lanza al 17 %")


func test_ak47_is_automatic_with_medium_recoil() -> void:
	var ak: WeaponData = _gun(ContentDB.WEAPON_AK47)
	var uzi: WeaponData = _gun(ContentDB.WEAPON_UZI)
	assert_true(ak.auto_fire)
	assert_gt(ak.damage, uzi.damage, "pega mas que la uzi")
	assert_gt(ak.fire_cooldown_ticks, uzi.fire_cooldown_ticks, "dispara mas despacio que la uzi")
	assert_lt(ak.compute_knockback(ak.damage), Knockback.FLINCH_KB, "sacude, no lanza")
	assert_gt(ak.recoil_thrust, 0.0)
	assert_lt(ak.recoil_thrust, _gun(ContentDB.WEAPON_DESERT_EAGLE).recoil_thrust)


func test_m1_is_precise_and_quick() -> void:
	var m1: WeaponData = _gun(ContentDB.WEAPON_M1)
	assert_false(m1.auto_fire, "semiautomatica")
	assert_eq(m1.inaccuracy_degrees, 0.0, "preciso")
	assert_eq(m1.recoil_thrust, 0.0)
	assert_lte(m1.fire_cooldown_ticks, 8, "rapida")
	assert_gt(
		m1.max_range,
		_gun(ContentDB.WEAPON_PISTOL).max_range,
		"llega mas lejos que la pistola",
	)


func test_military_shotgun_is_the_opposite_of_the_sawed_off() -> void:
	var military: WeaponData = _gun(ContentDB.WEAPON_MILITARY_SHOTGUN)
	var sawed: WeaponData = _gun(ContentDB.WEAPON_SHOTGUN)
	assert_eq(military.ammo, 10, "10 cartuchos")
	assert_eq(military.pellets, 5, "5 perdigones")
	assert_lt(military.spread_degrees, sawed.spread_degrees, "abanico estrecho")
	assert_gt(military.max_range, sawed.max_range, "llega mas lejos")
	var military_kick: float = military.recoil_push + military.recoil_thrust
	assert_lt(military_kick, sawed.recoil_push * 0.5, "poco retroceso")
	assert_false(military.auto_fire)
	var aim: Vector2 = Vector2.RIGHT
	var half: float = deg_to_rad(military.spread_degrees) * 0.5
	assert_almost_eq(military.get_pellet_direction(aim, 0).angle(), -half, 0.0001)
	assert_almost_eq(military.get_pellet_direction(aim, 4).angle(), half, 0.0001)


func test_m16_fires_three_bullets_per_press() -> void:
	var m16: WeaponData = _gun(ContentDB.WEAPON_M16)
	assert_eq(m16.display_name, "M16")
	assert_eq(m16.ammo, 90)
	assert_eq(m16.burst_count, 3)
	assert_true(m16.is_burst())
	assert_almost_eq(m16.damage, 15.0 * SCALE, 0.3, "15 de dano original")
	assert_eq(m16.damage * m16.burst_count, 10.5, "una rafaga entera, 10.5 %")
	assert_gte(
		m16.fire_cooldown_ticks,
		(m16.burst_count - 1) * m16.burst_interval_ticks,
		"la cadencia cubre la rafaga",
	)
	assert_gt(
		m16.fire_cooldown_ticks,
		m16.burst_interval_ticks * 3,
		"y deja un respiro entre rafagas",
	)
	assert_false(m16.auto_fire, "una rafaga por pulsacion")
	assert_lt(m16.recoil_thrust, _gun(ContentDB.WEAPON_AK47).recoil_thrust, "poco retroceso")
	assert_eq(m16.validate().size(), 0, "%s" % m16.validate())
	for id: int in [1, 4, 5, 6, 10, 11, 12, 13, 14]:
		assert_false(_gun(id).is_burst(), _gun(id).display_name)


func test_gold_pistol_never_runs_out_and_its_bullet_explodes() -> void:
	var gold: WeaponData = _gun(ContentDB.WEAPON_GOLD_PISTOL)
	var pistol: WeaponData = _gun(ContentDB.WEAPON_PISTOL)
	assert_eq(gold.display_name, "Pistola dorada")
	assert_true(gold.infinite_ammo)
	assert_false(gold.uses_ammo(), "no gasta")
	assert_gt(gold.ammo, 0, "la cifra con la que aparece")
	assert_almost_eq(gold.damage, 35.0 * SCALE, 0.3, "35 de dano original")
	assert_gt(gold.damage, pistol.damage)
	assert_lte(gold.fire_cooldown_ticks, 10, "al ritmo del clic")
	assert_true(gold.has_blast())
	assert_gt(gold.blast_radius, 0.0)
	assert_lte(gold.blast_radius, 100.0, "diminuta")
	assert_lt(gold.blast_damage, gold.damage, "menos que la bala")
	var blast_kb: float = Knockback.compute(
		gold.blast_damage,
		gold.blast_damage,
		Knockback.DEFAULT_WEIGHT,
		gold.blast_knockback_growth,
		gold.blast_base_knockback,
	)
	assert_gt(blast_kb, Knockback.FLINCH_KB, "la explosion empuja, no solo sacude")
	assert_lt(gold.spawn_weight, pistol.spawn_weight, "es rara")
	for weapon: WeaponData in ContentDB.get_weapons():
		if weapon != gold:
			assert_false(weapon.infinite_ammo, weapon.display_name)
			assert_false(weapon.has_blast(), weapon.display_name)
	assert_eq(gold.validate().size(), 0, "%s" % gold.validate())


func test_minigun_is_fast_imprecise_and_pushes_its_shooter() -> void:
	var minigun: WeaponData = _gun(ContentDB.WEAPON_MINIGUN)
	var uzi: WeaponData = _gun(ContentDB.WEAPON_UZI)
	assert_eq(minigun.ammo, 200)
	assert_true(minigun.auto_fire)
	assert_almost_eq(minigun.damage, 12.0 * SCALE, 0.3, "12 de dano original")
	assert_lt(minigun.fire_cooldown_ticks, uzi.fire_cooldown_ticks, "cadencia altisima")
	assert_lte(minigun.fire_cooldown_ticks, 4, "30 balas por segundo")
	assert_gte(minigun.inaccuracy_degrees, 5.0, "muy imprecisa")
	assert_gt(minigun.recoil_thrust, 0.0, "cada bala empuja al tirador")
	# Apuntando abajo debe ganar a la gravedad: lo que suma por segundo supera 980 px/s.
	var per_second: float = minigun.recoil_thrust * 120.0 / minigun.fire_cooldown_ticks
	assert_gt(per_second, 980.0 * 1.3, "el empuje vence a la gravedad con margen")
	assert_gt(minigun.recoil_thrust_max_speed, 300.0, "y llega a una velocidad que se nota")
	assert_eq(minigun.validate().size(), 0, "%s" % minigun.validate())


func test_laser_hardly_hurts_but_throws_far_and_pushes_objects() -> void:
	var laser: WeaponData = _gun(ContentDB.WEAPON_LASER)
	var pistol: WeaponData = _gun(ContentDB.WEAPON_PISTOL)
	assert_eq(laser.ammo, 60)
	assert_almost_eq(laser.damage, 10.0 * SCALE, 0.3, "10 de dano original")
	assert_lt(laser.damage, pistol.damage, "poco dano")
	assert_true(laser.auto_fire)
	assert_lte(laser.fire_cooldown_ticks, 6)
	var kb: float = laser.compute_knockback(laser.damage)
	assert_gt(kb, 100.0, "un solo laser lanza a un rival al 2.5 %")
	for id: int in [4, 6, 11]:
		var other: WeaponData = _gun(id)
		assert_gt(
			kb,
			other.compute_knockback(other.damage),
			"mas empuje que %s" % other.display_name,
		)
	assert_gt(laser.object_push, 0.0, "mueve objetos")
	assert_eq(laser.validate().size(), 0, "%s" % laser.validate())
	for weapon: WeaponData in ContentDB.get_weapons():
		if weapon != laser:
			assert_eq(weapon.object_push, 0.0, weapon.display_name)


func test_bouncer_bullet_bounces_six_times() -> void:
	var bouncer: WeaponData = _gun(ContentDB.WEAPON_BOUNCER)
	assert_eq(bouncer.ammo, 30)
	assert_eq(bouncer.bounces, 6)
	assert_true(bouncer.is_bouncing())
	assert_almost_eq(bouncer.damage, 35.0 * SCALE, 0.3, "35 de dano original")
	assert_eq(bouncer.pellets, 1)
	assert_lte(bouncer.bounces + 1, WeaponMessages.MAX_PATH_POINTS, "el recorrido cabe en el aviso")
	assert_gt(bouncer.max_range, 2500.0, "alcance para los rebotes de un pasillo")
	assert_eq(bouncer.validate().size(), 0, "%s" % bouncer.validate())
	for weapon: WeaponData in ContentDB.get_weapons():
		if weapon != bouncer:
			assert_false(weapon.is_bouncing(), weapon.display_name)


func test_the_sawed_off_is_untouched() -> void:
	# El original tiene 5 perdigones muy abiertos; la nuestra, 6 y 18 grados: queda como estaba (Erick decide).
	var sawed: WeaponData = _gun(ContentDB.WEAPON_SHOTGUN)
	assert_eq(sawed.pellets, 6)
	assert_eq(sawed.spread_degrees, 18.0)
	assert_eq(sawed.recoil_push, 800.0)
	assert_eq(sawed.damage, 3.0)


func test_every_new_gun_can_drop_and_has_a_rarity() -> void:
	for id: int in range(10, 20):
		var gun: WeaponData = _gun(id)
		if gun == null:
			continue
		assert_gt(gun.spawn_weight, 0.0, "%s cae sola" % gun.display_name)
		assert_lte(gun.spawn_weight, 1.0, "%s no es mas comun que la pistola" % gun.display_name)


func test_inaccuracy_is_fixed_and_bounded() -> void:
	var revolver: WeaponData = _gun(ContentDB.WEAPON_REVOLVER)
	var limit: float = deg_to_rad(revolver.inaccuracy_degrees)
	var seen: Dictionary[int, bool] = { }
	for seq: int in range(1, 200):
		var offset: float = revolver.get_inaccuracy_offset(seq)
		assert_lte(absf(offset), limit + 0.00001, "seq %d" % seq)
		assert_eq(offset, revolver.get_inaccuracy_offset(seq), "siempre igual")
		seen[roundi(offset * 100000.0)] = true
	assert_gt(seen.size(), 100, "no se repite un patron corto")
	assert_eq(_gun(ContentDB.WEAPON_M1).get_inaccuracy_offset(7), 0.0)


func test_new_looks_are_drawn_and_distinct() -> void:
	var seen: Dictionary[String, int] = { }
	for id: int in range(10, 20):
		var gun: WeaponData = _gun(id)
		if gun == null:
			continue
		var polygons: Array[PackedVector2Array] = WeaponView.build_polygons(gun.look)
		assert_gt(polygons.size(), 2, "%s: son varias formas" % gun.display_name)
		var box: Rect2 = Rect2(gun.body_center - gun.body_size * 0.5, gun.body_size).grow(0.01)
		var key: String = ""
		for polygon: PackedVector2Array in polygons:
			key += str(polygon)
			for point: Vector2 in polygon:
				assert_true(
					box.has_point(point),
					"%s: %s fuera de %s" % [gun.display_name, point, box],
				)
		assert_true(
			box.has_point(gun.muzzle_offset),
			"%s: la boca esta en el arma" % gun.display_name,
		)
		assert_gt(gun.muzzle_offset.x, gun.body_size.x * 0.5 + gun.body_center.x - 12.0)
		assert_false(seen.has(key), "%s se dibuja como otra" % gun.display_name)
		seen[key] = id
	# Ninguna se dibuja como una de las seis de antes.
	for old: int in [1, 4, 5, 6]:
		var old_look: WeaponData.Look = _gun(old).look
		for id: int in seen.values():
			assert_ne(_gun(id).look, old_look)


func test_looks_have_unique_numbers_and_ids_fit_the_range() -> void:
	var looks: Dictionary[int, int] = { }
	for weapon: WeaponData in ContentDB.get_weapons():
		assert_false(
			looks.has(weapon.look) and weapon.kind != WeaponData.Kind.MELEE,
			weapon.display_name,
		)
		looks[weapon.look] = weapon.id
		if weapon.id >= 10 and weapon.id <= 19:
			assert_true(
				weapon.look >= 20 and weapon.look <= 29,
				"%s: dibujo del 20 al 29" % weapon.display_name,
			)

# --- Validacion de los campos nuevos


func test_validate_rejects_bad_extras() -> void:
	var gun: WeaponData = _gun(ContentDB.WEAPON_PISTOL).duplicate() as WeaponData
	assert_eq(gun.validate().size(), 0)
	gun.burst_count = 3
	assert_gt(gun.validate().size(), 0, "una rafaga necesita intervalo")
	gun.burst_interval_ticks = 5
	assert_eq(gun.validate().size(), 0, "%s" % gun.validate())
	gun.burst_interval_ticks = 20
	assert_gt(gun.validate().size(), 0, "la cadencia no cubre la rafaga")
	gun.burst_interval_ticks = 5
	gun.burst_count = 9
	assert_gt(gun.validate().size(), 0, "demasiadas balas")
	gun.burst_count = 1
	assert_gt(gun.validate().size(), 0, "intervalo sin rafaga")
	gun.burst_interval_ticks = 0
	gun.bounces = 9
	assert_gt(gun.validate().size(), 0, "demasiados rebotes")
	gun.bounces = 3
	assert_eq(gun.validate().size(), 0)
	gun.pellets = 3
	gun.spread_degrees = 10.0
	assert_gt(gun.validate().size(), 0, "rebotes y perdigones")
	gun.pellets = 1
	gun.spread_degrees = 0.0
	gun.blast_radius = 50.0
	assert_gt(gun.validate().size(), 0, "una explosion necesita sus numeros")
	gun.blast_damage = 3.0
	assert_eq(gun.validate().size(), 0, "%s" % gun.validate())
	gun.recoil_thrust = 100.0
	assert_gt(gun.validate().size(), 0, "un empuje necesita velocidad maxima")
	gun.recoil_thrust_max_speed = 300.0
	assert_eq(gun.validate().size(), 0, "%s" % gun.validate())
	gun.inaccuracy_degrees = 45.0
	assert_gt(gun.validate().size(), 0)
	gun.inaccuracy_degrees = 2.0
	gun.look = 7 as WeaponData.Look
	assert_gt(gun.validate().size(), 0, "dibujo desconocido")


func test_infinite_ammo_is_not_shown_as_a_count() -> void:
	var gun: WeaponData = _gun(ContentDB.WEAPON_PISTOL).duplicate() as WeaponData
	assert_true(gun.uses_ammo())
	gun.infinite_ammo = true
	assert_false(gun.uses_ammo(), "no gasta")

# --- Mensajes


func test_fire_request_carries_the_burst_index() -> void:
	var fire: WeaponMessages.Fire = WeaponMessages.Fire.new()
	fire.player_id = 1
	fire.life_id = 2
	fire.weapon_id = 9
	fire.shot_seq = 300
	fire.pellet = 4
	fire.burst = 2
	fire.origin = Vector2(10.0, -20.0)
	fire.direction = Vector2.LEFT
	fire.distance = 123.0
	var bytes: PackedByteArray = WeaponMessages.encode_fire_request(fire)
	assert_eq(bytes.size(), WeaponMessages.FIRE_REQUEST_BYTES, "mismo tamano de siempre")
	var back: WeaponMessages.Fire = WeaponMessages.decode_fire_request(bytes)
	assert_true(back.valid)
	assert_eq([back.shot_seq, back.pellet, back.burst], [300, 4, 2])
	fire.burst = 0
	assert_eq(WeaponMessages.decode_fire_request(WeaponMessages.encode_fire_request(fire)).burst, 0)


func test_a_shot_without_a_path_keeps_its_old_size() -> void:
	var shot: WeaponMessages.Shot = WeaponMessages.Shot.new()
	shot.weapon_id = 3
	shot.player_id = 0
	shot.shot_seq = 4
	shot.distance = 50.0
	var bytes: PackedByteArray = WeaponMessages.encode_shot(shot)
	assert_eq(bytes.size(), WeaponMessages.SHOT_BYTES)
	var back: WeaponMessages.Shot = WeaponMessages.decode_shot(bytes)
	assert_true(back.valid)
	assert_true(back.points.is_empty())
	assert_eq(back.get_end(), back.origin + back.direction * 50.0)


func test_a_shot_carries_its_bounce_points() -> void:
	var shot: WeaponMessages.Shot = WeaponMessages.Shot.new()
	shot.weapon_id = 3
	shot.player_id = 1
	shot.shot_seq = 4
	shot.impact = true
	shot.origin = Vector2(5.0, 6.0)
	shot.direction = Vector2.RIGHT
	shot.distance = 900.0
	shot.points = PackedVector2Array(
		[Vector2(300.0, 6.0), Vector2(0.5, 6.0), Vector2(-120.25, 6.0)]
	)
	var bytes: PackedByteArray = WeaponMessages.encode_shot(shot)
	assert_eq(bytes.size(), WeaponMessages.SHOT_BYTES + 1 + 3 * 8)
	var back: WeaponMessages.Shot = WeaponMessages.decode_shot(bytes)
	assert_true(back.valid)
	assert_eq(back.points, shot.points, "los puntos llegan exactos")
	assert_eq(back.get_end(), Vector2(-120.25, 6.0), "el trazo acaba en el ultimo punto")
	assert_true(back.impact)
	assert_eq(back.distance, 900.0)


func test_a_broken_path_is_rejected() -> void:
	var shot: WeaponMessages.Shot = WeaponMessages.Shot.new()
	shot.weapon_id = 3
	shot.points = PackedVector2Array([Vector2(1.0, 1.0), Vector2(2.0, 2.0)])
	var bytes: PackedByteArray = WeaponMessages.encode_shot(shot)
	assert_true(WeaponMessages.decode_shot(bytes).valid)
	assert_false(WeaponMessages.decode_shot(bytes.slice(0, bytes.size() - 1)).valid, "corto")
	var longer: PackedByteArray = bytes.duplicate()
	longer.append(0)
	assert_false(WeaponMessages.decode_shot(longer).valid, "largo")
	var zero: PackedByteArray = bytes.duplicate()
	zero[WeaponMessages.SHOT_BYTES] = 0
	assert_false(WeaponMessages.decode_shot(zero).valid, "cero puntos")
	var many: PackedByteArray = bytes.duplicate()
	many[WeaponMessages.SHOT_BYTES] = 200
	assert_false(WeaponMessages.decode_shot(many).valid, "demasiados puntos")
	var plain: PackedByteArray = bytes.slice(0, WeaponMessages.SHOT_BYTES)
	assert_false(WeaponMessages.decode_shot(plain).valid, "marca de recorrido sin recorrido")
	var extra: PackedByteArray = WeaponMessages.encode_shot(WeaponMessages.Shot.new())
	extra.append(7)
	assert_false(WeaponMessages.decode_shot(extra).valid, "bytes de mas sin marca")
	var nan_shot: WeaponMessages.Shot = WeaponMessages.Shot.new()
	nan_shot.weapon_id = 3
	nan_shot.points = PackedVector2Array([Vector2(NAN, 1.0)])
	assert_false(WeaponMessages.decode_shot(WeaponMessages.encode_shot(nan_shot)).valid, "punto no finito")

# --- Recorrido de una bala que rebota (sin fisica)


func test_path_helpers_walk_the_polyline() -> void:
	var origin: Vector2 = Vector2.ZERO
	var points: PackedVector2Array = PackedVector2Array([Vector2(100.0, 0.0), Vector2(100.0, 50.0)])
	assert_eq(BulletPath.get_length(origin, points), 150.0)
	assert_eq(BulletPath.get_point_at(origin, points, 40.0), Vector2(40.0, 0.0))
	assert_eq(BulletPath.get_point_at(origin, points, 125.0), Vector2(100.0, 25.0))
	assert_eq(
		BulletPath.get_point_at(origin, points, 999.0),
		Vector2(100.0, 50.0),
		"recorta al final",
	)
	assert_eq(BulletPath.get_point_at(origin, points, -5.0), origin)
	assert_eq(BulletPath.cut(origin, points, 40.0), PackedVector2Array([Vector2(40.0, 0.0)]))
	assert_eq(
		BulletPath.cut(origin, points, 125.0),
		PackedVector2Array([Vector2(100.0, 0.0), Vector2(100.0, 25.0)]),
	)
	assert_eq(BulletPath.cut(origin, points, 150.0), points, "entero")
	assert_eq(BulletPath.get_last_direction(origin, points, Vector2.UP), Vector2.DOWN)
	assert_eq(
		BulletPath.get_last_direction(origin, PackedVector2Array([Vector2(0, 3)]), Vector2.UP),
		Vector2.DOWN,
	)
	assert_eq(BulletPath.get_last_direction(origin, PackedVector2Array(), Vector2.UP), Vector2.UP)

# --- Recorrido con fisica: dos paredes


func _add_wall(center: Vector2, size: Vector2) -> StaticBody2D:
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = Layers.WORLD_SOLID
	wall.collision_mask = 0
	wall.position = center
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	wall.add_child(shape_node)
	add_child_autofree(wall)
	return wall


func test_bullet_path_bounces_between_two_walls_deterministically() -> void:
	var left: StaticBody2D = _add_wall(Vector2(-300.0, 0.0), Vector2(20.0, 4000.0))
	_add_wall(Vector2(300.0, 0.0), Vector2(20.0, 4000.0))
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState2D = left.get_world_2d().direct_space_state
	var none: Array[RID] = []
	var direction: Vector2 = Vector2.from_angle(deg_to_rad(-20.0))
	var first: BulletPath.Trace = BulletPath.trace(space, Vector2.ZERO, direction, 4000.0, 4, none)
	assert_eq(first.bounces, 4, "cuatro rebotes")
	assert_eq(first.points.size(), 5, "cuatro rebotes y el final")
	assert_true(first.blocked, "acaba en la pared, no en el aire")
	for index: int in first.points.size():
		var wall_x: float = 290.0 if index % 2 == 0 else -290.0
		assert_almost_eq(
			first.points[index].x,
			wall_x,
			1.0,
			"punto %d en la cara de la pared" % index,
		)
	# Se refleja en el plano: sube lo mismo en cada tramo ancho y el angulo no cambia.
	var rise: float = first.points[1].y - first.points[0].y
	assert_almost_eq(rise, -580.0 * tan(deg_to_rad(20.0)), 2.0)
	assert_almost_eq(first.length, BulletPath.get_length(Vector2.ZERO, first.points), 0.01)
	var again: BulletPath.Trace = BulletPath.trace(space, Vector2.ZERO, direction, 4000.0, 4, none)
	assert_eq(again.points, first.points, "con lo mismo sale lo mismo")
	var short: BulletPath.Trace = BulletPath.trace(space, Vector2.ZERO, direction, 700.0, 4, none)
	assert_eq(short.bounces, 1, "el alcance limita los rebotes")
	assert_false(short.blocked, "acaba en el aire")
	assert_almost_eq(short.length, 700.0, 1.5)
	var straight: BulletPath.Trace = BulletPath.trace(
		space,
		Vector2.ZERO,
		direction,
		4000.0,
		0,
		none,
	)
	assert_eq(straight.bounces, 0, "sin rebotes se queda en la pared")
	assert_eq(straight.points.size(), 1)
	assert_true(straight.blocked)


func test_bullet_path_returns_along_the_same_line_from_a_perpendicular_wall() -> void:
	var wall: StaticBody2D = _add_wall(Vector2(400.0, 0.0), Vector2(20.0, 800.0))
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState2D = wall.get_world_2d().direct_space_state
	var none: Array[RID] = []
	var path: BulletPath.Trace = BulletPath.trace(
		space,
		Vector2(0.0, 10.0),
		Vector2.RIGHT,
		1500.0,
		1,
		none,
	)
	assert_eq(path.bounces, 1)
	assert_almost_eq(path.points[0].x, 390.0, 1.0)
	assert_almost_eq(path.points[1].x, 390.0 - (1500.0 - 390.0), 1.0, "vuelve hacia el tirador")
	assert_almost_eq(path.points[1].y, 10.0, 0.5, "por la misma linea")

# --- Rafaga en el host


func test_burst_follow_ups_only_count_in_order_and_in_time() -> void:
	var host: GunHost = GunHost.new()
	var weapon: WeaponData = _gun(ContentDB.WEAPON_PISTOL).duplicate() as WeaponData
	weapon.burst_count = 3
	weapon.burst_interval_ticks = 5
	weapon.fire_cooldown_ticks = 24
	assert_eq(weapon.validate().size(), 0, "%s" % weapon.validate())
	assert_false(host.is_follow_up_valid(1, weapon, 1, 1000), "sin rafaga abierta")
	host.begin_burst(1, weapon, 14, 1000)
	assert_true(host.has_open_burst(1))
	assert_false(
		host.is_follow_up_valid(1, weapon, 2, 1040),
		"la tercera no puede ir antes que la segunda",
	)
	assert_false(host.is_follow_up_valid(1, weapon, 0, 1040), "la primera no es de rafaga")
	assert_false(host.is_follow_up_valid(2, weapon, 1, 1040), "otra arma")
	assert_false(host.is_follow_up_valid(1, weapon, 1, 1000 + GunHost.BURST_STALE_MS + 1), "tarde")
	assert_true(host.is_follow_up_valid(1, weapon, 1, 1040))
	assert_eq(host.advance_burst(1, weapon, 1040), 13, "gasta una bala")
	assert_false(host.is_follow_up_valid(1, weapon, 1, 1080), "la segunda no se repite")
	assert_true(host.is_follow_up_valid(1, weapon, 2, 1080))
	assert_eq(host.advance_burst(1, weapon, 1080), 12)
	assert_false(host.has_open_burst(1), "con la tercera se cierra")
	assert_false(host.is_follow_up_valid(1, weapon, 3, 1120), "no hay cuarta bala")


func test_burst_stops_when_the_magazine_runs_dry() -> void:
	var host: GunHost = GunHost.new()
	var weapon: WeaponData = _gun(ContentDB.WEAPON_PISTOL).duplicate() as WeaponData
	weapon.burst_count = 3
	weapon.burst_interval_ticks = 5
	weapon.fire_cooldown_ticks = 24
	host.begin_burst(1, weapon, 0, 1000)
	assert_false(host.is_follow_up_valid(1, weapon, 1, 1040), "sin balas no hay segunda")
	weapon.infinite_ammo = true
	assert_true(host.is_follow_up_valid(1, weapon, 1, 1040), "la dorada no se queda sin balas")
	assert_eq(host.advance_burst(1, weapon, 1040), 0, "y no gasta")


func test_a_weapon_without_burst_never_opens_one() -> void:
	var host: GunHost = GunHost.new()
	host.begin_burst(1, _gun(ContentDB.WEAPON_UZI), 10, 0)
	assert_false(host.has_open_burst(1))
	assert_false(host.is_follow_up_valid(1, _gun(ContentDB.WEAPON_UZI), 1, 10))
	host.clear()

# --- Prediccion de la municion del tirador


func test_predicted_ammo_discounts_rounds_the_host_has_not_announced() -> void:
	var pending: Dictionary[int, int] = { }
	assert_eq(
		WeaponAuthority.predict_ammo(5, pending, 100),
		5,
		"sin balas en el aire es la del host",
	)
	pending[1] = 100
	pending[2] = 108
	assert_eq(WeaponAuthority.predict_ammo(5, pending, 110), 3, "dos balas en el aire")
	pending.erase(1)
	assert_eq(
		WeaponAuthority.predict_ammo(4, pending, 112),
		3,
		"el host anuncia la 1.a: 4 menos la que sigue en el aire",
	)
	pending.erase(2)
	assert_eq(
		WeaponAuthority.predict_ammo(3, pending, 115),
		3,
		"y cuando las anuncia todas, la suya",
	)


func test_predicted_ammo_never_goes_below_zero_nor_above_the_host() -> void:
	var pending: Dictionary[int, int] = { 1: 10, 2: 11, 3: 12 }
	assert_eq(
		WeaponAuthority.predict_ammo(1, pending, 20),
		0,
		"con mas balas en el aire que municion, 0",
	)
	assert_eq(WeaponAuthority.predict_ammo(0, pending, 20), 0)
	var none: Dictionary[int, int] = { }
	for host_ammo: int in [0, 1, 7, 90]:
		assert_lte(
			WeaponAuthority.predict_ammo(host_ammo, none, 5),
			host_ammo,
			"nunca mas que el host",
		)


func test_predicted_ammo_forgets_rounds_the_host_never_announced() -> void:
	var pending: Dictionary[int, int] = { 1: 0 }
	assert_eq(
		WeaponAuthority.predict_ammo(5, pending, WeaponAuthority.PENDING_ROUND_TICKS),
		4,
		"aun espera",
	)
	assert_eq(
		WeaponAuthority.predict_ammo(5, pending, WeaponAuthority.PENDING_ROUND_TICKS + 1),
		5,
		"rechazada: deja de contar",
	)
	assert_true(pending.is_empty(), "y se quita")


func test_host_ammo_wins_when_it_says_less() -> void:
	# El tirador cree 4 (host 5, una en el aire); el host anuncia la bala y dice 3 (otra bala suya se perdio).
	var pending: Dictionary[int, int] = { 7: 50 }
	assert_eq(WeaponAuthority.predict_ammo(5, pending, 55), 4)
	pending.erase(7)
	assert_eq(WeaponAuthority.predict_ammo(3, pending, 56), 3, "manda el host")
