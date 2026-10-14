extends GutTest
## Las armas de fuego de 6c (uzi, escopeta, sniper): sus numeros del plan 5.7, el abanico fijo de
## la escopeta y el formato de los perdigones en los mensajes. Lo que depende de la fisica (el
## empujon de la escopeta, a que da cada perdigon) lo prueba el escenario guns.


func test_gun_ids_are_stable() -> void:
	assert_eq(ContentDB.WEAPON_UZI, 4)
	assert_eq(ContentDB.WEAPON_SHOTGUN, 5)
	assert_eq(ContentDB.WEAPON_SNIPER, 6)
	assert_eq(ContentDB.get_weapon(ContentDB.WEAPON_UZI).display_name, "Uzi")
	assert_eq(ContentDB.get_weapon(ContentDB.WEAPON_SHOTGUN).display_name, "Escopeta")
	assert_eq(ContentDB.get_weapon(ContentDB.WEAPON_SNIPER).display_name, "Sniper")


func test_uzi_has_the_plan_numbers() -> void:
	var uzi: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_UZI)
	assert_eq(uzi.kind, WeaponData.Kind.HITSCAN)
	assert_eq(uzi.ammo, 40)
	assert_eq(uzi.damage, 2.5)
	assert_true(uzi.auto_fire, "automatica")
	assert_lte(uzi.fire_cooldown_ticks, 12, "al menos 10 disparos por segundo")
	assert_eq(uzi.pellets, 1)
	assert_eq(uzi.throw_damage, 9.0, "lanzar cualquier arma: 9 %")
	assert_eq(uzi.validate().size(), 0, "%s" % uzi.validate())


func test_shotgun_has_the_plan_numbers() -> void:
	var shotgun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SHOTGUN)
	assert_eq(shotgun.kind, WeaponData.Kind.HITSCAN)
	assert_eq(shotgun.ammo, 6, "6 cartuchos")
	assert_eq(shotgun.pellets, 6, "6 perdigones")
	assert_eq(shotgun.damage, 3.0, "3 % cada perdigon")
	assert_false(shotgun.auto_fire)
	assert_gt(shotgun.spread_degrees, 0.0)
	assert_gt(shotgun.recoil_push, 0.0, "el retroceso empuja al tirador")
	assert_lt(
		shotgun.max_range,
		ContentDB.get_weapon(ContentDB.WEAPON_PISTOL).max_range,
		"alcance corto",
	)
	assert_eq(shotgun.validate().size(), 0, "%s" % shotgun.validate())


func test_sniper_has_the_plan_numbers() -> void:
	var sniper: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SNIPER)
	var pistol: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)
	assert_eq(sniper.kind, WeaponData.Kind.HITSCAN)
	assert_eq(sniper.ammo, 5)
	assert_eq(sniper.damage, 18.0)
	assert_false(sniper.auto_fire)
	assert_gt(sniper.base_knockback, pistol.base_knockback * 2.0, "bkb alto")
	assert_gte(sniper.get_fire_cooldown_seconds(), 1.0, "cadencia lenta")
	assert_gt(sniper.max_range, pistol.max_range, "alcance largo")
	assert_true(sniper.laser_sight, "linea de mira")
	assert_eq(sniper.pellets, 1)
	assert_eq(sniper.validate().size(), 0, "%s" % sniper.validate())


func test_pellet_fan_is_symmetric_and_fixed() -> void:
	var shotgun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SHOTGUN)
	var aim: Vector2 = Vector2.RIGHT
	var half: float = deg_to_rad(shotgun.spread_degrees) * 0.5
	var first: Vector2 = shotgun.get_pellet_direction(aim, 0)
	var last: Vector2 = shotgun.get_pellet_direction(aim, shotgun.pellets - 1)
	assert_almost_eq(first.angle(), -half, 0.0001, "el primero abre a -spread/2")
	assert_almost_eq(last.angle(), half, 0.0001, "el ultimo abre a +spread/2")
	var previous: float = -INF
	for index: int in range(shotgun.pellets):
		var direction: Vector2 = shotgun.get_pellet_direction(aim, index)
		assert_almost_eq(direction.length(), 1.0, 0.0001, "unitaria")
		assert_gt(direction.angle(), previous, "en orden, sin repetir")
		assert_eq(direction, shotgun.get_pellet_direction(aim, index), "siempre la misma")
		previous = direction.angle()
	var up: Vector2 = Vector2.UP
	var sum: Vector2 = Vector2.ZERO
	for index: int in range(shotgun.pellets):
		sum += shotgun.get_pellet_direction(up, index)
	assert_almost_eq(sum.normalized().x, up.x, 0.0001, "el abanico esta centrado en la mira")
	assert_almost_eq(sum.normalized().y, up.y, 0.0001, "el abanico esta centrado en la mira")


func test_single_bullet_guns_do_not_spread() -> void:
	for id: int in [ContentDB.WEAPON_PISTOL, ContentDB.WEAPON_UZI, ContentDB.WEAPON_SNIPER]:
		var gun: WeaponData = ContentDB.get_weapon(id)
		var aim: Vector2 = Vector2(0.6, -0.8)
		assert_eq(gun.get_pellet_direction(aim, 0), aim, gun.display_name)


func test_weapon_data_rejects_bad_pellets() -> void:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL).duplicate()
	gun.pellets = 0
	assert_gt(gun.validate().size(), 0, "0 perdigones")
	gun.pellets = 1
	gun.spread_degrees = 10.0
	assert_gt(gun.validate().size(), 0, "una bala no abre abanico")
	gun.pellets = 4
	assert_eq(gun.validate().size(), 0, "%s" % gun.validate())
	gun.recoil_push = -1.0
	assert_gt(gun.validate().size(), 0, "empujon negativo")


func test_fire_and_shot_carry_the_pellet() -> void:
	var fire: WeaponMessages.Fire = WeaponMessages.Fire.new()
	fire.player_id = 2
	fire.life_id = 1
	fire.weapon_id = 9
	fire.shot_seq = 77
	fire.pellet = 5
	fire.origin = Vector2(10.0, -20.0)
	fire.direction = Vector2.RIGHT
	fire.distance = 300.0
	var decoded: WeaponMessages.Fire = WeaponMessages.decode_fire_request(
		WeaponMessages.encode_fire_request(fire),
	)
	assert_true(decoded.valid)
	assert_eq([decoded.shot_seq, decoded.pellet], [77, 5])
	var shot: WeaponMessages.Shot = WeaponMessages.Shot.new()
	shot.weapon_id = 9
	shot.player_id = 2
	shot.shot_seq = 77
	shot.ammo = 3
	shot.follow_up = true
	shot.impact = true
	var shot_back: WeaponMessages.Shot = WeaponMessages.decode_shot(
		WeaponMessages.encode_shot(shot),
	)
	assert_true(shot_back.valid)
	assert_true(shot_back.follow_up, "perdigon que sigue al primero")
	assert_true(shot_back.impact)
	assert_false(shot_back.reflected)
	shot.follow_up = false
	assert_false(WeaponMessages.decode_shot(WeaponMessages.encode_shot(shot)).follow_up)


func test_only_the_sniper_has_a_laser_sight() -> void:
	for id: int in [ContentDB.WEAPON_PISTOL, ContentDB.WEAPON_UZI, ContentDB.WEAPON_SHOTGUN]:
		assert_false(ContentDB.get_weapon(id).laser_sight, ContentDB.get_weapon(id).display_name)
	assert_true(ContentDB.get_weapon(ContentDB.WEAPON_SNIPER).laser_sight)


func test_sight_line_is_drawn_only_for_a_weapon_with_laser_sight() -> void:
	var sniper: WeaponView = WeaponView.create(ContentDB.get_weapon(ContentDB.WEAPON_SNIPER))
	add_child_autofree(sniper)
	assert_false(sniper.is_sight_visible(), "sin largo no hay linea")
	sniper.set_sight_length(400.0)
	assert_true(sniper.is_sight_visible())
	assert_eq(sniper.get_sight_length(), 400.0)
	sniper.set_sight_length(-5.0)
	assert_false(sniper.is_sight_visible(), "un largo negativo la apaga")
	sniper.set_sight_length(INF)
	assert_false(sniper.is_sight_visible(), "un largo que no es un numero la apaga")
	sniper.set_sight_length(NAN)
	assert_eq(sniper.get_sight_length(), 0.0)
	var pistol: WeaponView = WeaponView.create(ContentDB.get_weapon(ContentDB.WEAPON_PISTOL))
	add_child_autofree(pistol)
	pistol.set_sight_length(400.0)
	assert_false(pistol.is_sight_visible(), "la pistola no tiene linea de mira")


func test_sight_line_is_subtle() -> void:
	assert_lte(WeaponView.SIGHT_WIDTH, 1.5, "fina")
	assert_lte(WeaponView.SIGHT_COLOR.a, 0.5, "tenue")


func test_sight_length_stops_at_the_wall_and_is_capped() -> void:
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = Layers.WORLD_SOLID
	wall.collision_mask = 0
	wall.position = Vector2(500.0, 0.0)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(20.0, 400.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	wall.add_child(shape_node)
	add_child_autofree(wall)
	await wait_physics_frames(3)
	var sniper: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SNIPER)
	var space: PhysicsDirectSpaceState2D = wall.get_world_2d().direct_space_state
	var empty: Array[RID] = []
	var to_wall: float = HeldWeapon.get_sight_length(
		space,
		Vector2(100.0, 0.0),
		Vector2.RIGHT,
		sniper,
		empty,
	)
	assert_almost_eq(to_wall, 390.0, 1.0, "hasta la cara de la pared (x = 490)")
	var open_air: float = HeldWeapon.get_sight_length(
		space,
		Vector2(100.0, 0.0),
		Vector2.LEFT,
		sniper,
		empty,
	)
	assert_eq(open_air, HeldWeapon.SIGHT_MAX_LENGTH, "al aire libre llega al tope")
	assert_lt(HeldWeapon.SIGHT_MAX_LENGTH, sniper.max_range)
