extends GutTest
## Las cuentas de los proyectiles y de las explosiones (6d): la trayectoria como formula (misma
## entrada, misma posicion a cualquier hora), los pasos fijos, el rebote, la caida del dano con la
## distancia, la mecha y el formato de los mensajes. Lo que depende de una partida (municion,
## golpes, red) lo prueban los escenarios rocket, grenade y thruster.

const GRAVITY: float = 980.0
const START_MS: int = 5000


func _make_shell(contact: ProjectileData.Contact) -> ProjectileData:
	var shell: ProjectileData = ProjectileData.new()
	shell.speed = 700.0
	shell.gravity_scale = 1.0
	shell.radius = 6.0
	shell.fuse_ticks = 180
	shell.contact = contact
	shell.hits_players = contact != ProjectileData.Contact.BOUNCE
	shell.restitution = 0.5
	shell.friction_keep = 0.75
	shell.blast_radius = 170.0
	shell.blast_inner_radius = 30.0
	shell.edge_damage = 6.0
	shell.edge_knockback_scale = 0.4
	shell.lift = 0.0
	shell.crate_damage = 20.0
	if contact == ProjectileData.Contact.STICK:
		shell.push_acceleration = 1500.0
		shell.push_ticks = 180
	return shell


func _make_launcher(contact: ProjectileData.Contact = ProjectileData.Contact.BOUNCE) -> WeaponData:
	var weapon: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL).duplicate() as WeaponData
	weapon.kind = WeaponData.Kind.LAUNCHER
	weapon.ammo = 5
	weapon.damage = 16.0
	weapon.base_knockback = 80.0
	weapon.knockback_growth = 100.0
	weapon.projectile = _make_shell(contact)
	return weapon


func _add_box(rect: Rect2, layer: int) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	body.add_child(shape_node)
	add_child_autofree(body)
	return body


func _get_space() -> PhysicsDirectSpaceState2D:
	return get_viewport().find_world_2d().direct_space_state

# --- La trayectoria como formula ---


func test_message_ids_are_stable() -> void:
	assert_eq(Protocol.Request.WEAPON_LAUNCH, 87)
	assert_eq(Protocol.Event.PROJECTILE_FIRED, 87)
	assert_eq(Protocol.Event.PROJECTILE_BOUNCE, 88)
	assert_eq(Protocol.Event.PROJECTILE_END, 89)
	assert_eq(Protocol.Event.PROJECTILE_STUCK, 92)
	assert_eq(Protocol.HitSource.EXPLOSION, 4)
	assert_ne(
		Protocol.Event.PROJECTILE_STUCK,
		Protocol.Event.ABILITY,
		"el 90 es de las habilidades",
	)
	assert_ne(Protocol.Event.PROJECTILE_STUCK, Protocol.Event.ABILITY_DENIED)


func test_a_leg_follows_the_parabola() -> void:
	var leg: ProjectilePath.Leg = ProjectilePath.make_leg(
		Vector2(100.0, -200.0),
		Vector2(300.0, -400.0),
		GRAVITY,
		START_MS,
	)
	assert_eq(ProjectilePath.get_position(leg, 0.0), Vector2(100.0, -200.0))
	var at: Vector2 = ProjectilePath.get_position(leg, 0.5)
	assert_almost_eq(at.x, 100.0 + 150.0, 0.001)
	assert_almost_eq(at.y, -200.0 - 200.0 + 0.5 * GRAVITY * 0.25, 0.001)
	var speed: Vector2 = ProjectilePath.get_velocity(leg, 0.5)
	assert_almost_eq(speed.x, 300.0, 0.001)
	assert_almost_eq(speed.y, -400.0 + GRAVITY * 0.5, 0.001)
	assert_eq(
		ProjectilePath.get_position_at_ms(leg, START_MS + 500.0),
		at,
		"por hora de red o por segundos, lo mismo",
	)
	assert_eq(ProjectilePath.get_position(leg, -1.0), leg.origin, "antes de salir, en el origen")


func test_without_gravity_it_flies_straight() -> void:
	var leg: ProjectilePath.Leg = ProjectilePath.make_leg(
		Vector2.ZERO,
		Vector2(1300.0, 0.0),
		0.0,
		START_MS,
	)
	for tenth: int in 20:
		var at: Vector2 = ProjectilePath.get_position(leg, tenth * 0.1)
		assert_almost_eq(at.y, 0.0, 0.0001)
		assert_almost_eq(at.x, 130.0 * tenth, 0.01)


func test_same_input_gives_the_same_position_at_any_time() -> void:
	# Dos cadenas hechas por separado con los mismos numeros (como en dos procesos), consultadas en
	# otro orden: cada hora da exactamente la misma posicion, bit a bit.
	var chains: Array[Array] = []
	for copy: int in 2:
		var chain: Array[ProjectilePath.Leg] = [
			ProjectilePath.make_leg(
				Vector2(-50.5, -120.25),
				Vector2(410.0, -333.0),
				GRAVITY,
				START_MS,
			),
			ProjectilePath.make_leg(
				Vector2(180.0, -6.0),
				Vector2(300.0, -210.0),
				GRAVITY,
				START_MS + 612,
			),
			ProjectilePath.make_leg(
				Vector2(330.0, -6.0),
				Vector2(120.0, 0.0),
				GRAVITY,
				START_MS + 1090,
				true,
			),
		]
		chains.append(chain)
	var first: Array[ProjectilePath.Leg] = []
	first.assign(chains[0])
	var second: Array[ProjectilePath.Leg] = []
	second.assign(chains[1])
	var times: Array[int] = []
	for step: int in 200:
		times.append(START_MS + step * 9)
	var forward: PackedVector2Array = PackedVector2Array()
	for time_ms: int in times:
		forward.append(ProjectilePath.get_chain_position(first, time_ms))
	times.reverse()
	var backward: PackedVector2Array = PackedVector2Array()
	for time_ms: int in times:
		backward.append(ProjectilePath.get_chain_position(second, time_ms))
	backward.reverse()
	assert_eq(forward.size(), 200)
	var same: int = 0
	for index: int in forward.size():
		if forward[index] == backward[index]:
			same += 1
	assert_eq(same, forward.size(), "las 200 horas dan la misma posicion exacta")


func test_the_chain_uses_the_last_leg_that_already_started() -> void:
	var chain: Array[ProjectilePath.Leg] = [
		ProjectilePath.make_leg(Vector2.ZERO, Vector2(100.0, 0.0), 0.0, START_MS),
		ProjectilePath.make_leg(Vector2(50.0, 0.0), Vector2(-100.0, 0.0), 0.0, START_MS + 500),
	]
	assert_eq(ProjectilePath.find_leg(chain, START_MS - 10.0), 0)
	assert_eq(ProjectilePath.find_leg(chain, START_MS + 499.0), 0)
	assert_eq(ProjectilePath.find_leg(chain, START_MS + 500.0), 1)
	assert_almost_eq(ProjectilePath.get_chain_position(chain, START_MS + 400.0).x, 40.0, 0.001)
	assert_almost_eq(ProjectilePath.get_chain_position(chain, START_MS + 700.0).x, 30.0, 0.001)
	var empty: Array[ProjectilePath.Leg] = []
	assert_false(ProjectilePath.get_chain_position(empty, START_MS).is_finite())


func test_steps_are_counted_from_the_start_of_the_leg() -> void:
	var leg: ProjectilePath.Leg = ProjectilePath.make_leg(
		Vector2.ZERO,
		Vector2.RIGHT,
		0.0,
		START_MS,
	)
	assert_eq(ProjectilePath.get_steps_due(leg, START_MS - 100), 0)
	assert_eq(ProjectilePath.get_steps_due(leg, START_MS), 0)
	assert_eq(ProjectilePath.get_steps_due(leg, START_MS + 8), 0, "8 ms: aun no vence el primero")
	assert_eq(ProjectilePath.get_steps_due(leg, START_MS + 9), 1)
	assert_eq(ProjectilePath.get_steps_due(leg, START_MS + 1000), 120)
	assert_eq(ProjectilePath.get_steps_due(leg, START_MS + 1500), 180)
	assert_almost_eq(ProjectilePath.get_step_seconds(180), 1.5, 0.000001)
	# No dependen de cuando se pregunte: da igual llegar a una hora de golpe o poco a poco.
	var slow: int = 0
	for time_ms: int in range(START_MS, START_MS + 777):
		slow = maxi(slow, ProjectilePath.get_steps_due(leg, time_ms))
	assert_eq(slow, ProjectilePath.get_steps_due(leg, START_MS + 776))


func test_the_fuse_of_the_plan_is_180_ticks() -> void:
	var shell: ProjectileData = _make_shell(ProjectileData.Contact.BOUNCE)
	assert_eq(shell.fuse_ticks, 180)
	assert_eq(shell.get_fuse_ms(), 1500, "1.5 s")
	var leg: ProjectilePath.Leg = ProjectilePath.make_leg(
		Vector2.ZERO,
		Vector2.RIGHT,
		0.0,
		START_MS,
	)
	var steps: int = ProjectilePath.get_steps_due(leg, START_MS + shell.get_fuse_ms())
	assert_between(steps, 178, 182, "180 +- 2 ticks")
	assert_eq(ProjectileData.ticks_to_ms(120), 1000)

# --- Rebotes ---


func test_reflect_turns_the_normal_part_and_keeps_part_of_the_rest() -> void:
	var out: Vector2 = ProjectilePath.reflect(Vector2(300.0, 400.0), Vector2.UP, 0.5, 0.75)
	assert_almost_eq(out.x, 225.0, 0.001, "a lo largo del suelo conserva 0.75")
	assert_almost_eq(out.y, -200.0, 0.001, "contra el suelo se da la vuelta y conserva 0.5")
	var wall: Vector2 = ProjectilePath.reflect(Vector2(300.0, 400.0), Vector2.LEFT, 0.5, 0.75)
	assert_almost_eq(wall.x, -150.0, 0.001)
	assert_almost_eq(wall.y, 300.0, 0.001)
	var leaving: Vector2 = Vector2(100.0, -50.0)
	assert_eq(
		ProjectilePath.reflect(leaving, Vector2.UP, 0.5, 0.75),
		leaving,
		"si ya se aleja, nada",
	)


func test_a_bounce_opens_a_leg_at_the_contact() -> void:
	var shell: ProjectileData = _make_shell(ProjectileData.Contact.BOUNCE)
	var leg: ProjectilePath.Leg = ProjectilePath.make_leg(
		Vector2(0.0, -100.0),
		Vector2(200.0, 600.0),
		GRAVITY,
		START_MS,
	)
	var contact: ProjectilePath.Contact = ProjectilePath.Contact.new()
	contact.point = Vector2(30.0, 0.0)
	contact.normal = Vector2.UP
	var next: ProjectilePath.Leg = ProjectilePath.make_bounce(leg, 0.15, contact, shell, GRAVITY)
	assert_eq(next.start_ms, START_MS + 150)
	assert_eq(next.origin, Vector2(30.0, -6.0), "a un radio de la superficie")
	assert_false(next.resting, "con esa velocidad bota")
	assert_almost_eq(next.velocity.x, 150.0, 0.01)
	assert_almost_eq(next.velocity.y, -(600.0 + GRAVITY * 0.15) * 0.5, 0.01)
	assert_eq(next.gravity, GRAVITY)


func test_a_slow_bounce_on_the_floor_starts_rolling() -> void:
	var shell: ProjectileData = _make_shell(ProjectileData.Contact.BOUNCE)
	var leg: ProjectilePath.Leg = ProjectilePath.make_leg(
		Vector2.ZERO,
		Vector2(200.0, 120.0),
		0.0,
		START_MS,
	)
	var contact: ProjectilePath.Contact = ProjectilePath.Contact.new()
	contact.normal = Vector2.UP
	var next: ProjectilePath.Leg = ProjectilePath.make_bounce(leg, 0.0, contact, shell, GRAVITY)
	assert_true(next.resting, "120 px/s x 0.5 = 60 < %s" % ProjectilePath.REST_SPEED)
	assert_eq(next.gravity, 0.0)
	assert_eq(next.velocity.y, 0.0)
	assert_almost_eq(next.velocity.x, 150.0, 0.01)
	# Rodando se frena solo y se para: recorre velocidad / freno.
	var far: Vector2 = ProjectilePath.get_position(next, 10.0)
	assert_almost_eq(far.x - next.origin.x, 150.0 / ProjectilePath.REST_DRAG, 0.01)
	assert_lt(ProjectilePath.get_velocity(next, 2.0).length(), 1.0, "a los 2 s ya esta parado")
	# Contra una pared rodando: sigue rodando, hacia el otro lado.
	contact.normal = Vector2.LEFT
	var back: ProjectilePath.Leg = ProjectilePath.make_bounce(next, 0.0, contact, shell, GRAVITY)
	assert_true(back.resting)
	assert_lt(back.velocity.x, 0.0)
	assert_eq(back.velocity.y, 0.0)


func test_a_step_stops_at_solid_world_from_any_side() -> void:
	_add_box(Rect2(-200.0, 0.0, 400.0, 40.0), Layers.WORLD_SOLID)
	_add_box(Rect2(300.0, -300.0, 40.0, 300.0), Layers.WORLD_SOLID)
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState2D = _get_space()
	var down: ProjectilePath.Contact = ProjectilePath.cast_world(
		space,
		Vector2(0.0, -50.0),
		Vector2(0.0, 50.0),
		6.0,
	)
	assert_not_null(down)
	assert_almost_eq(down.point.y, 0.0, 0.5)
	assert_almost_eq(down.normal.y, -1.0, 0.01)
	assert_almost_eq(down.center.y, -6.0, 0.5, "el centro queda a un radio del suelo")
	assert_almost_eq(down.fraction, 0.44, 0.01)
	var side: ProjectilePath.Contact = ProjectilePath.cast_world(
		space,
		Vector2(250.0, -100.0),
		Vector2(350.0, -100.0),
		6.0,
	)
	assert_not_null(side)
	assert_almost_eq(side.point.x, 300.0, 0.5)
	assert_almost_eq(side.normal.x, -1.0, 0.01)
	var air: ProjectilePath.Contact = ProjectilePath.cast_world(
		space,
		Vector2(0.0, -200.0),
		Vector2(100.0, -150.0),
		6.0,
	)
	assert_null(air, "al aire no toca nada")
	assert_true(ProjectilePath.has_support(space, Vector2(0.0, -6.0), 6.0), "apoyado en el suelo")
	assert_false(
		ProjectilePath.has_support(space, Vector2(250.0, -6.0), 6.0),
		"pasado el borde, no",
	)


func test_a_oneway_platform_only_stops_what_falls_on_it() -> void:
	_add_box(Rect2(-100.0, -200.0, 200.0, 48.0), Layers.WORLD_ONEWAY)
	_add_box(Rect2(-400.0, 0.0, 800.0, 40.0), Layers.WORLD_SOLID)
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState2D = _get_space()
	var falling: ProjectilePath.Contact = ProjectilePath.cast_world(
		space,
		Vector2(0.0, -260.0),
		Vector2(0.0, -180.0),
		6.0,
	)
	assert_not_null(falling, "cayendo sobre ella, la toca")
	assert_almost_eq(falling.point.y, -200.0, 0.5)
	var rising: ProjectilePath.Contact = ProjectilePath.cast_world(
		space,
		Vector2(0.0, -100.0),
		Vector2(0.0, -260.0),
		6.0,
	)
	assert_null(rising, "subiendo la cruza")
	var sideways: ProjectilePath.Contact = ProjectilePath.cast_world(
		space,
		Vector2(-200.0, -176.0),
		Vector2(200.0, -176.0),
		6.0,
	)
	assert_null(sideways, "de lado la cruza")
	var through: ProjectilePath.Contact = ProjectilePath.cast_world(
		space,
		Vector2(0.0, -176.0),
		Vector2(0.0, 60.0),
		6.0,
	)
	assert_not_null(through, "desde dentro de ella no la toca, y el suelo de debajo si")
	assert_almost_eq(through.point.y, 0.0, 0.5)


func test_stepping_a_grenade_bounces_the_same_however_the_steps_are_taken() -> void:
	_add_box(Rect2(-600.0, 0.0, 1200.0, 48.0), Layers.WORLD_SOLID)
	_add_box(Rect2(400.0, -300.0, 40.0, 300.0), Layers.WORLD_SOLID)
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState2D = _get_space()
	var shell: ProjectileData = _make_shell(ProjectileData.Contact.BOUNCE)
	# El mismo disparo seguido dos veces, como en dos procesos cuyos ticks no coinciden: uno mira
	# la hora cada 7 ms y el otro cada 13.
	var chains: Array[Array] = []
	for period_ms: int in [7, 13]:
		var chain: Array[ProjectilePath.Leg] = [
			ProjectilePath.make_leg(
				Vector2(-300.0, -80.0),
				Vector2(560.0, -420.0),
				GRAVITY,
				START_MS,
			),
		]
		var done: int = 0
		var time_ms: int = START_MS
		while time_ms <= START_MS + shell.get_fuse_ms():
			while done < ProjectilePath.get_steps_due(chain[-1], time_ms):
				var step: ProjectilePath.Step = ProjectilePath.advance_step(
					space,
					chain[-1],
					done,
					shell,
					GRAVITY,
				)
				if step.next != null and chain.size() < ProjectilePath.MAX_LEGS:
					chain.append(step.next)
					done = 0
				else:
					done += 1
			time_ms += period_ms
		chains.append(chain)
	var first: Array[ProjectilePath.Leg] = []
	first.assign(chains[0])
	var second: Array[ProjectilePath.Leg] = []
	second.assign(chains[1])
	assert_gt(first.size(), 2, "ha rebotado al menos dos veces: %d tramos" % first.size())
	assert_eq(first.size(), second.size(), "los mismos rebotes")
	for index: int in mini(first.size(), second.size()):
		assert_eq(first[index].start_ms, second[index].start_ms, "tramo %d: misma hora" % index)
		assert_eq(first[index].origin, second[index].origin, "tramo %d: mismo punto" % index)
		assert_eq(
			first[index].velocity,
			second[index].velocity,
			"tramo %d: misma velocidad" % index,
		)
		assert_eq(first[index].resting, second[index].resting)
	assert_true(
		first.any(
			func(leg: ProjectilePath.Leg) -> bool:
				return leg.velocity.x < 0.0,
		),
		"algun tramo vuelve de la pared",
	)
	for leg: ProjectilePath.Leg in first:
		assert_lte(leg.origin.y, -5.5, "nunca queda hundida en el suelo")
		assert_lte(leg.origin.x, 394.5, "ni dentro de la pared")


func test_a_rolling_grenade_falls_when_the_floor_ends() -> void:
	_add_box(Rect2(-100.0, 0.0, 200.0, 40.0), Layers.WORLD_SOLID)
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState2D = _get_space()
	var shell: ProjectileData = _make_shell(ProjectileData.Contact.BOUNCE)
	var rolling: ProjectilePath.Leg = ProjectilePath.make_leg(
		Vector2(60.0, -6.0),
		Vector2(400.0, 0.0),
		GRAVITY,
		START_MS,
		true,
	)
	var falls_at: int = -1
	var falling: ProjectilePath.Leg = null
	for index: int in 120:
		var step: ProjectilePath.Step = ProjectilePath.advance_step(
			space,
			rolling,
			index,
			shell,
			GRAVITY,
		)
		if step.next != null:
			falls_at = index
			falling = step.next
			break
	assert_gt(falls_at, 0, "rueda un rato antes de quedarse sin suelo")
	assert_not_null(falling)
	if falling != null:
		assert_false(falling.resting)
		assert_eq(falling.gravity, GRAVITY)
		assert_gt(falling.origin.x, 100.0, "ya pasado el borde")
		assert_gt(falling.velocity.x, 0.0, "con la velocidad que llevaba")

# --- La explosion ---


func test_damage_falls_with_distance() -> void:
	var weapon: WeaponData = _make_launcher()
	assert_eq(Explosion.get_damage_tenths(weapon, 0.0), 160, "en el centro, el dano entero")
	assert_eq(Explosion.get_damage_tenths(weapon, 30.0), 160, "hasta el radio interior, igual")
	assert_eq(
		Explosion.get_damage_tenths(weapon, 100.0),
		110,
		"a medio camino, la mitad de la bajada",
	)
	assert_eq(Explosion.get_damage_tenths(weapon, 170.0), 60, "en el borde, el dano del borde")
	assert_eq(Explosion.get_damage_tenths(weapon, 170.5), -1, "fuera del radio no llega")
	assert_eq(Explosion.get_damage_tenths(weapon, 2000.0), -1)
	var last: int = 1000
	for distance: int in range(0, 171, 5):
		var tenths: int = Explosion.get_damage_tenths(weapon, distance)
		assert_lte(tenths, last, "a %d px no hace mas dano que mas cerca" % distance)
		last = tenths
	assert_eq(Explosion.get_factor(NAN, 30.0, 170.0), -1.0)
	assert_eq(Explosion.get_factor(10.0, 30.0, 170.0), 1.0)
	assert_almost_eq(Explosion.get_factor(100.0, 30.0, 170.0), 0.5, 0.0001)
	assert_eq(Explosion.get_factor(170.0, 30.0, 170.0), 0.0)


func test_knockback_falls_with_distance_too() -> void:
	var weapon: WeaponData = _make_launcher()
	var near: Explosion.Blast = Explosion.resolve(weapon, Vector2.ZERO, Vector2(20.0, 0.0))
	var edge: Explosion.Blast = Explosion.resolve(weapon, Vector2.ZERO, Vector2(170.0, 0.0))
	var out: Explosion.Blast = Explosion.resolve(weapon, Vector2.ZERO, Vector2(171.0, 0.0))
	assert_true(near.reaches)
	assert_eq(near.damage, 16.0)
	assert_eq(near.base_knockback, 80.0)
	assert_eq(near.knockback_growth, 100.0)
	assert_true(edge.reaches)
	assert_eq(edge.damage, 6.0)
	assert_almost_eq(edge.base_knockback, 32.0, 0.001, "en el borde, el 40 %")
	assert_almost_eq(edge.knockback_growth, 40.0, 0.001)
	assert_false(out.reaches)
	assert_eq(out.damage_tenths, 0)


func test_a_victim_is_pushed_away_from_the_centre() -> void:
	var weapon: WeaponData = _make_launcher()
	var right: Explosion.Blast = Explosion.resolve(weapon, Vector2.ZERO, Vector2(50.0, 0.0))
	assert_eq(right.facing, 1)
	assert_almost_eq(right.angle_degrees, 0.0, 0.001)
	var left: Explosion.Blast = Explosion.resolve(weapon, Vector2.ZERO, Vector2(-50.0, 0.0))
	assert_eq(left.facing, -1)
	var above: Explosion.Blast = Explosion.resolve(weapon, Vector2.ZERO, Vector2(0.0, -50.0))
	assert_almost_eq(above.angle_degrees, 90.0, 0.001, "quien esta encima sale recto hacia arriba")
	var below: Explosion.Blast = Explosion.resolve(weapon, Vector2.ZERO, Vector2(30.0, 40.0))
	assert_lt(below.angle_degrees, 0.0, "quien esta debajo sale hacia abajo")
	# El angulo y el lado, pasados por la cuenta del knockback, devuelven la misma direccion.
	for blast: Explosion.Blast in [right, left, above, below]:
		var launched: Vector2 = Knockback.get_launch_direction(blast.angle_degrees, blast.facing)
		assert_almost_eq(launched.x, blast.direction.x, 0.0001)
		assert_almost_eq(launched.y, blast.direction.y, 0.0001)


func test_lift_and_direct_hits() -> void:
	var flat: Vector2 = Explosion.get_direction(Vector2.ZERO, Vector2(100.0, 0.0), 0.0)
	assert_eq(flat, Vector2.RIGHT)
	var lifted: Vector2 = Explosion.get_direction(Vector2.ZERO, Vector2(100.0, 0.0), 0.35)
	assert_lt(lifted.y, 0.0, "la explosion levanta")
	assert_gt(lifted.x, 0.0)
	assert_almost_eq(lifted.length(), 1.0, 0.0001)
	# Con el centro encima del cuerpo, sale hacia donde iba el proyectil (o hacia arriba).
	var direct: Vector2 = Explosion.get_direction(
		Vector2.ZERO,
		Vector2(2.0, 0.0),
		0.0,
		Vector2(-900.0, 0.0),
	)
	assert_eq(direct, Vector2.LEFT)
	assert_eq(Explosion.get_direction(Vector2.ZERO, Vector2.ZERO, 0.0), Vector2.UP)
	assert_eq(
		Explosion.get_direction(Vector2.ZERO, Vector2(0.0, 50.0), 1.0),
		Vector2.UP,
		"nunca nula",
	)


func test_the_nearest_body_point_counts_and_walls_block() -> void:
	var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(
		SpawnManager.CONFIG,
		Vector2(0.0, -56.0),
	)
	var points: PackedVector2Array = Explosion.get_body_points(pose)
	assert_eq(points.size(), 3, "cabeza, pecho y cadera")
	assert_almost_eq(points[2].y, -56.0, 0.01, "la cadera")
	assert_lt(points[0].y, points[1].y, "la cabeza por encima del pecho")
	assert_eq(Explosion.get_body_points(PackedFloat32Array()).size(), 0)
	var at_feet: Vector2 = Explosion.find_nearest_visible(null, Vector2(0.0, 0.0), points)
	assert_eq(at_feet, points[2], "desde los pies, lo mas cercano es la cadera")
	var overhead: Vector2 = Explosion.find_nearest_visible(null, Vector2(0.0, -300.0), points)
	assert_eq(overhead, points[0], "desde arriba, la cabeza")
	# Una pared entre la explosion y el jugador lo tapa entero.
	_add_box(Rect2(60.0, -400.0, 40.0, 400.0), Layers.WORLD_SOLID)
	# Un liston atravesable no tapa.
	_add_box(Rect2(-160.0, -400.0, 40.0, 400.0), Layers.WORLD_ONEWAY)
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState2D = _get_space()
	assert_true(Explosion.is_blocked(space, Vector2(200.0, -56.0), points[2]))
	assert_false(Explosion.find_nearest_visible(space, Vector2(200.0, -56.0), points).is_finite())
	assert_false(Explosion.is_blocked(space, Vector2(-300.0, -56.0), points[2]))
	assert_eq(Explosion.find_nearest_visible(space, Vector2(-300.0, -56.0), points), points[2])
	assert_false(
		Explosion.is_blocked(space, points[2], points[2]),
		"en el mismo punto no hay pared",
	)

# --- Datos ---


func test_projectile_data_reports_broken_numbers() -> void:
	assert_gt(ProjectileData.new().validate().size(), 2, "un proyectil vacio no vale")
	var shell: ProjectileData = _make_shell(ProjectileData.Contact.BOUNCE)
	assert_eq(shell.validate().size(), 0, "%s" % shell.validate())
	shell.fuse_ticks = 0
	assert_eq(shell.validate().size(), 1, "sin mecha")
	shell.fuse_ticks = 180
	shell.blast_inner_radius = 170.0
	assert_eq(shell.validate().size(), 1, "radio interior que no cabe en el radio")
	shell.blast_inner_radius = 30.0
	shell.hits_players = true
	assert_eq(shell.validate().size(), 1, "una granada no toca a los jugadores")
	shell.hits_players = false
	shell.speed = 0.0
	assert_eq(shell.validate().size(), 1, "sin velocidad")
	var sticky: ProjectileData = _make_shell(ProjectileData.Contact.STICK)
	assert_eq(sticky.validate().size(), 0, "%s" % sticky.validate())
	sticky.push_ticks = 0
	assert_eq(sticky.validate().size(), 1, "un propulsor sin empuje")


func test_a_launcher_needs_its_projectile() -> void:
	var weapon: WeaponData = _make_launcher()
	assert_eq(weapon.validate().size(), 0, "%s" % weapon.validate())
	weapon.projectile.edge_damage = 20.0
	assert_eq(weapon.validate().size(), 1, "el borde no puede hacer mas dano que el centro")
	weapon.projectile.edge_damage = 6.0
	weapon.projectile.radius = 0.0
	assert_eq(weapon.validate().size(), 1, "los fallos del proyectil salen con el arma")
	weapon.projectile = null
	assert_eq(weapon.validate().size(), 1, "un lanzador sin proyectil")
	weapon.projectile = _make_shell(ProjectileData.Contact.EXPLODE)
	weapon.ammo = 0
	assert_eq(weapon.validate().size(), 1, "un lanzador sin municion")
	var pistol: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL).duplicate() as WeaponData
	pistol.projectile = _make_shell(ProjectileData.Contact.EXPLODE)
	assert_eq(pistol.validate().size(), 1, "una pistola no lleva proyectil")

# --- Mensajes ---


func test_launch_request_round_trip() -> void:
	var launch: ProjectileMessages.Launch = ProjectileMessages.Launch.new()
	launch.player_id = 2
	launch.life_id = 7
	launch.weapon_id = 513
	launch.shot_seq = 40000
	launch.origin = Vector2(-123.5, 45.25)
	launch.direction = Vector2(0.6, -0.8)
	var data: PackedByteArray = ProjectileMessages.encode_launch_request(launch)
	assert_eq(data.size(), ProjectileMessages.LAUNCH_REQUEST_BYTES)
	assert_eq(data.size(), 22)
	var decoded: ProjectileMessages.Launch = ProjectileMessages.decode_launch_request(data)
	assert_true(decoded.valid)
	assert_eq(decoded.player_id, 2)
	assert_eq(decoded.life_id, 7)
	assert_eq(decoded.weapon_id, 513)
	assert_eq(decoded.shot_seq, 40000)
	assert_eq(decoded.origin, Vector2(-123.5, 45.25))
	assert_almost_eq(decoded.direction.x, 0.6, 0.0001)
	assert_false(ProjectileMessages.decode_launch_request(data.slice(1)).valid, "tamano")
	launch.player_id = 9
	assert_false(
		ProjectileMessages.decode_launch_request(ProjectileMessages.encode_launch_request(launch)).valid,
		"jugador imposible",
	)
	launch.player_id = 2
	launch.shot_seq = 0
	assert_false(
		ProjectileMessages.decode_launch_request(ProjectileMessages.encode_launch_request(launch)).valid,
		"numero de disparo 0",
	)
	launch.shot_seq = 1
	launch.origin = Vector2(NAN, 0.0)
	assert_false(
		ProjectileMessages.decode_launch_request(ProjectileMessages.encode_launch_request(launch)).valid,
		"origen no finito",
	)


func test_fired_round_trip() -> void:
	var fired: ProjectileMessages.Fired = ProjectileMessages.Fired.new()
	fired.projectile_id = 300
	fired.weapon_id = 12
	fired.kind = 20
	fired.player_id = 3
	fired.shot_seq = 9
	fired.ammo = 2
	fired.origin = Vector2(10.5, -20.25)
	fired.velocity = Vector2(1300.0, -4.5)
	fired.time_ms = 3000000000
	var data: PackedByteArray = ProjectileMessages.encode_fired(fired)
	assert_eq(data.size(), 30)
	var decoded: ProjectileMessages.Fired = ProjectileMessages.decode_fired(data)
	assert_true(decoded.valid)
	assert_eq(decoded.projectile_id, 300)
	assert_eq(decoded.weapon_id, 12)
	assert_eq(decoded.kind, 20)
	assert_eq(decoded.player_id, 3)
	assert_eq(decoded.shot_seq, 9)
	assert_eq(decoded.ammo, 2)
	assert_eq(decoded.origin, Vector2(10.5, -20.25))
	assert_eq(decoded.velocity, Vector2(1300.0, -4.5))
	assert_eq(decoded.time_ms, 3000000000)
	fired.player_id = ProjectileMessages.NO_PLAYER
	decoded = ProjectileMessages.decode_fired(ProjectileMessages.encode_fired(fired))
	assert_true(decoded.valid)
	assert_eq(decoded.player_id, ProjectileMessages.NO_PLAYER, "lanzado por nadie")
	fired.projectile_id = 0
	assert_false(ProjectileMessages.decode_fired(ProjectileMessages.encode_fired(fired)).valid)
	fired.projectile_id = 1
	fired.kind = 0
	assert_false(ProjectileMessages.decode_fired(ProjectileMessages.encode_fired(fired)).valid)
	assert_false(ProjectileMessages.decode_fired(PackedByteArray([1, 2, 3])).valid)


func test_bounce_round_trip() -> void:
	var bounce: ProjectileMessages.Bounce = ProjectileMessages.Bounce.new()
	bounce.projectile_id = 7
	bounce.index = 3
	bounce.resting = true
	bounce.origin = Vector2(330.25, -6.0)
	bounce.velocity = Vector2(-120.5, 0.0)
	bounce.time_ms = 123456
	var data: PackedByteArray = ProjectileMessages.encode_bounce(bounce)
	assert_eq(data.size(), 24)
	var decoded: ProjectileMessages.Bounce = ProjectileMessages.decode_bounce(data)
	assert_true(decoded.valid)
	assert_eq(decoded.projectile_id, 7)
	assert_eq(decoded.index, 3)
	assert_true(decoded.resting)
	assert_eq(decoded.origin, Vector2(330.25, -6.0))
	assert_eq(decoded.velocity, Vector2(-120.5, 0.0))
	assert_eq(decoded.time_ms, 123456)
	bounce.index = 0
	assert_false(
		ProjectileMessages.decode_bounce(ProjectileMessages.encode_bounce(bounce)).valid,
		"el tramo 0 es el disparo, no un rebote",
	)
	bounce.index = ProjectilePath.MAX_LEGS
	assert_false(ProjectileMessages.decode_bounce(ProjectileMessages.encode_bounce(bounce)).valid)
	bounce.index = 1
	bounce.velocity = Vector2(INF, 0.0)
	assert_false(ProjectileMessages.decode_bounce(ProjectileMessages.encode_bounce(bounce)).valid)


func test_end_round_trip() -> void:
	var end: ProjectileMessages.End = ProjectileMessages.End.new()
	end.projectile_id = 65535
	end.kind = 21
	end.reason = ProjectileMessages.EndReason.FUSE
	end.position = Vector2(-40.5, -6.0)
	end.time_ms = 99000
	var data: PackedByteArray = ProjectileMessages.encode_end(end)
	assert_eq(data.size(), 16)
	var decoded: ProjectileMessages.End = ProjectileMessages.decode_end(data)
	assert_true(decoded.valid)
	assert_eq(decoded.projectile_id, 65535)
	assert_eq(decoded.kind, 21)
	assert_eq(decoded.reason, ProjectileMessages.EndReason.FUSE)
	assert_eq(decoded.position, Vector2(-40.5, -6.0))
	assert_eq(decoded.time_ms, 99000)
	end.reason = 0
	assert_false(ProjectileMessages.decode_end(ProjectileMessages.encode_end(end)).valid)
	end.reason = 99
	assert_false(ProjectileMessages.decode_end(ProjectileMessages.encode_end(end)).valid)
	for reason: int in ProjectileMessages.EndReason.values():
		assert_eq(
			ProjectileMessages.is_explosion(reason),
			reason <= ProjectileMessages.EndReason.STUCK_TIMEOUT,
			"motivo %d" % reason,
		)


func test_stuck_round_trip() -> void:
	var stuck: ProjectileMessages.Stuck = ProjectileMessages.Stuck.new()
	stuck.projectile_id = 44
	stuck.player_id = 1
	stuck.life_id = 5
	stuck.position = Vector2(12.5, -80.0)
	stuck.direction = Vector2(0.0, -1.0)
	stuck.time_ms = 7000
	stuck.until_ms = 8500
	var data: PackedByteArray = ProjectileMessages.encode_stuck(stuck)
	assert_eq(data.size(), 28)
	var decoded: ProjectileMessages.Stuck = ProjectileMessages.decode_stuck(data)
	assert_true(decoded.valid)
	assert_eq(decoded.projectile_id, 44)
	assert_eq(decoded.player_id, 1)
	assert_eq(decoded.life_id, 5)
	assert_eq(decoded.position, Vector2(12.5, -80.0))
	assert_eq(decoded.direction, Vector2(0.0, -1.0))
	assert_eq(decoded.time_ms, 7000)
	assert_eq(decoded.until_ms, 8500)
	stuck.player_id = ProjectileMessages.NO_PLAYER
	decoded = ProjectileMessages.decode_stuck(ProjectileMessages.encode_stuck(stuck))
	assert_true(decoded.valid)
	assert_eq(decoded.player_id, ProjectileMessages.NO_PLAYER, "pegado al mundo")
	stuck.direction = Vector2.ZERO
	assert_false(ProjectileMessages.decode_stuck(ProjectileMessages.encode_stuck(stuck)).valid)


func test_an_explosion_hit_travels_with_its_source() -> void:
	var hit: Protocol.HitEvent = Protocol.HitEvent.new()
	hit.hit_id = 5
	hit.attacker_id = -1
	hit.victim_id = 2
	hit.victim_life = 1
	hit.attack_id = 20
	hit.attack_seq = 321
	hit.source = Protocol.HitSource.EXPLOSION
	hit.damage_tenths = 160
	hit.velocity = Vector2(0.0, -400.0)
	hit.hit_position = Vector2(10.0, 0.0)
	var decoded: Protocol.HitEvent = Protocol.decode_hit_event(Protocol.encode_hit_event(hit))
	assert_true(decoded.valid)
	assert_eq(decoded.source, Protocol.HitSource.EXPLOSION)
	assert_eq(decoded.attacker_id, -1, "a uno mismo: sin atacante")
	assert_eq(decoded.attack_seq, 321)
	assert_lte(Protocol.HitSource.EXPLOSION, Protocol.HIT_FLAG_SOURCE_MASK, "cabe en sus 3 bits")
