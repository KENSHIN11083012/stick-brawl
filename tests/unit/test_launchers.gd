extends GutTest
## Los lanzadores en partida local (este proceso es su propio host), con un arbol minimo como el de
## Main. Tres jugadores: el 0 (tirador) y el 1 son de este proceso y el 2 es de otro peer (un
## titere). Las peticiones se inyectan por la senal de NetManager. Lo que depende de la fisica (el
## vuelo, los rebotes, el salto con cohete) lo prueban los escenarios rocket, grenade y thruster.

const HOST: int = 1
const REMOTE: int = 77
const SHOOTER: int = 0
const OTHER: int = 1
const REMOTE_PLAYER: int = 2
const ROCKET: int = ContentDB.WEAPON_ROCKET_LAUNCHER
const GRENADE: int = ContentDB.WEAPON_GRENADE_LAUNCHER
const THRUSTER: int = ContentDB.WEAPON_THRUSTER

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _sfx: SfxPlayer = null
var _projectiles: ProjectileAuthority = null
var _weapon_id: int = 0
var _seq: int = 0
var _hits: Array[Protocol.HitEvent] = []
var _fired: Array[ProjectileMessages.Fired] = []
var _ends: Array[ProjectileMessages.End] = []
var _discarded: Array[int] = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_root = Node.new()
	_root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	_root.add_child(world)
	for slot: String in ["LevelSlot", "Players", "Entities"]:
		var node: Node2D = Node2D.new()
		node.name = slot
		world.add_child(node)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_sfx = SfxPlayer.create(_spawner)
	_root.add_child(_sfx)
	var loader: LevelLoader = LevelLoader.new()
	loader.name = "LevelLoader"
	_root.add_child(loader)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	var relay: RagdollRelay = RagdollRelay.new()
	relay.name = "RagdollRelay"
	_root.add_child(relay)
	_weapons = WeaponAuthority.new()
	_weapons.name = "WeaponAuthority"
	_root.add_child(_weapons)
	add_child_autofree(_root)
	_projectiles = _weapons.get_projectiles()
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	PlayerRegistry.host_add_player(REMOTE, 0, 2)
	_spawner.host_spawn_player(SHOOTER, Vector2(0.0, -56.0))
	_spawner.host_spawn_player(OTHER, Vector2(200.0, -56.0))
	_spawner.host_spawn_player(REMOTE_PLAYER, Vector2(-200.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_weapons.auto_pickup_enabled = false
	_hits.clear()
	_fired.clear()
	_ends.clear()
	_discarded.clear()
	_seq = 0
	_combat.hit_confirmed.connect(_on_hit)
	_projectiles.projectile_fired.connect(_on_fired)
	_projectiles.projectile_ended.connect(_on_ended)
	_weapons.request_discarded.connect(_on_discarded)
	_weapon_id = _give(SHOOTER, ROCKET, Vector2(10.0, -30.0))


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()

# --- Datos ---


func test_rocket_launcher_has_the_plan_numbers() -> void:
	var rocket: WeaponData = ContentDB.get_weapon(ROCKET)
	assert_eq(ROCKET, 20, "los ids de las explosivas van del 20 al 29")
	assert_eq(rocket.display_name, "Lanzacohetes")
	assert_eq(rocket.kind, WeaponData.Kind.LAUNCHER)
	assert_eq(rocket.ammo, 3, "plan 5.7: 3 de municion")
	assert_eq(rocket.damage, 16.0, "plan 5.7: 16 % radial")
	assert_false(rocket.auto_fire)
	var shell: ProjectileData = rocket.projectile
	assert_not_null(shell)
	assert_eq(shell.contact, ProjectileData.Contact.EXPLODE)
	assert_true(shell.hits_players, "explota al tocar a un jugador")
	assert_eq(shell.gravity_scale, 0.0, "vuela recto")
	assert_gt(shell.speed, 900.0, "rapido")
	assert_lt(shell.edge_damage, rocket.damage, "en el borde hace menos dano")
	assert_gt(shell.blast_radius, shell.blast_inner_radius)
	assert_eq(rocket.validate().size(), 0, "%s" % rocket.validate())
	assert_eq(ContentDB.validate().size(), 0, "%s" % ContentDB.validate())


func test_grenade_launcher_has_the_plan_numbers() -> void:
	var grenade: WeaponData = ContentDB.get_weapon(GRENADE)
	assert_eq(GRENADE, 21)
	assert_eq(grenade.display_name, "Lanzagranadas")
	assert_eq(grenade.kind, WeaponData.Kind.LAUNCHER)
	assert_eq(grenade.ammo, 5, "plan 5.7: 5 de municion")
	assert_eq(grenade.damage, 16.0, "plan 5.7: 16 % radial")
	var shell: ProjectileData = grenade.projectile
	assert_not_null(shell)
	assert_eq(shell.contact, ProjectileData.Contact.BOUNCE, "plan 5.7: rebote")
	assert_false(shell.hits_players, "no explota al tocar a alguien")
	assert_eq(shell.fuse_ticks, 180, "plan 5.7: mecha de 1.5 s")
	assert_eq(shell.get_fuse_ms(), 1500)
	assert_eq(shell.gravity_scale, 1.0, "cae en arco")
	assert_gt(shell.restitution, 0.2, "bota")
	assert_gte(
		shell.blast_radius,
		ContentDB.get_weapon(ROCKET).projectile.blast_radius,
		"area grande: no menor que la del cohete",
	)
	assert_eq(grenade.validate().size(), 0, "%s" % grenade.validate())


func test_a_grenade_explodes_when_its_fuse_ends() -> void:
	# El host la lanza al aire, lejos de todo. Aqui el reloj de red es el de la maquina (los tests
	# corren mas deprisa que el reloj): se dan ticks de fisica hasta que explota. Los 180 +- 2
	# ticks de un proceso a 120 por segundo los mide el escenario grenade.
	var projectile_id: int = _projectiles.host_launch(
		GRENADE,
		SHOOTER,
		Vector2(0.0, -2000.0),
		Vector2(40.0, -100.0),
	)
	assert_gt(projectile_id, 0)
	assert_eq(_fired.size(), 1)
	var started_ms: int = NetManager.now_ms()
	while _ends.is_empty() and NetManager.now_ms() - started_ms < 3000:
		await wait_physics_frames(1)
		if _ends.is_empty():
			assert_lt(
				NetManager.now_ms() - _fired[0].time_ms,
				1500 + 100,
				"sigue sin explotar pasada su hora",
			)
	assert_eq(_ends.size(), 1, "exploto")
	if _ends.is_empty():
		return
	var end: ProjectileMessages.End = _ends[0]
	assert_eq(end.reason, ProjectileMessages.EndReason.FUSE)
	assert_eq(
		end.time_ms - _fired[0].time_ms,
		1500,
		"la hora de la explosion: la del disparo + 1500 ms",
	)
	assert_eq(
		ProjectilePath.get_steps_due(
			ProjectilePath.make_leg(Vector2.ZERO, Vector2.ZERO, 0.0, 0),
			1500,
		),
		180,
		"que son 180 pasos de 1/120 s",
	)
	assert_gte(NetManager.now_ms() - _fired[0].time_ms, 1500, "nunca antes de su hora")
	assert_eq(_projectiles.get_projectile_count(), 0)
	assert_eq(_projectiles.explosions_seen, 1)
	assert_eq(_sfx.get_request_count(SfxGuns.GRENADE_LAUNCH), 1, "la granada sale con su sonido")
	assert_eq(_sfx.get_request_count(SfxGuns.EXPLOSION_BIG), 1, "explota con la explosion grande")
	assert_eq(_sfx.get_request_count(SfxGuns.EXPLOSION_SMALL), 0)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 0, "y ya no con el golpe fuerte")
	assert_eq(_hits.size(), 0, "a 2000 px de todos")
	# Explota donde dice la formula: en el arco, 1.5 s despues de salir.
	var expected: Vector2 = Vector2(0.0, -2000.0) + Vector2(40.0, -100.0) * 1.5
	expected.y += 0.5 * 980.0 * 1.5 * 1.5
	assert_almost_eq(end.position.x, expected.x, 0.5)
	assert_almost_eq(end.position.y, expected.y, 0.5)


func test_thruster_has_the_numbers_of_the_original() -> void:
	var thruster: WeaponData = ContentDB.get_weapon(THRUSTER)
	assert_eq(THRUSTER, 22)
	assert_eq(thruster.display_name, "Propulsor")
	assert_eq(thruster.kind, WeaponData.Kind.LAUNCHER)
	assert_eq(thruster.ammo, 20, "el original: 20 de municion")
	assert_lte(thruster.damage, 3.0, "dano bajo")
	assert_true(thruster.auto_fire)
	var shell: ProjectileData = thruster.projectile
	assert_not_null(shell)
	assert_eq(shell.contact, ProjectileData.Contact.STICK, "se pega")
	assert_true(shell.hits_players, "tambien a los jugadores")
	assert_lt(shell.push_acceleration, 980.0, "uno solo, clavado por debajo, no levanta a nadie")
	assert_gt(shell.push_acceleration * 2.0, 980.0, "dos si: se suman")
	assert_gt(shell.push_ticks, 60, "empuja un rato antes de explotar")
	assert_lt(
		shell.blast_radius,
		ContentDB.get_weapon(ROCKET).projectile.blast_radius,
		"su explosion es pequena",
	)
	assert_lt(
		Knockback.compute(
			thruster.damage,
			thruster.damage,
			Knockback.DEFAULT_WEIGHT,
			thruster.knockback_growth,
			thruster.base_knockback,
		),
		Knockback.FLINCH_KB,
		"y a 0 % no lanza: lo que mueve es el empuje",
	)
	assert_eq(thruster.validate().size(), 0, "%s" % thruster.validate())


func test_a_stuck_thruster_pushes_its_carrier_and_dies_with_it() -> void:
	# Un propulsor del tirador clavado en el otro jugador (de este proceso), hacia la derecha.
	var projectile_id: int = _projectiles.host_launch(
		THRUSTER,
		SHOOTER,
		Vector2(0.0, -900.0),
		Vector2.UP,
	)
	var stuck: ProjectileMessages.Stuck = ProjectileMessages.Stuck.new()
	stuck.projectile_id = projectile_id
	stuck.player_id = OTHER
	stuck.life_id = _spawner.get_life_id(OTHER)
	stuck.position = _spawner.get_player_center(OTHER) + Vector2(-8.0, -20.0)
	stuck.direction = Vector2.RIGHT
	stuck.time_ms = NetManager.now_ms()
	stuck.until_ms = stuck.time_ms + 60000
	NetManager.event_received.emit(
		9,
		Protocol.Event.PROJECTILE_STUCK,
		ProjectileMessages.encode_stuck(stuck),
	)
	assert_eq(_projectiles.stuck_seen, 1)
	assert_eq(
		_sfx.get_request_count(SfxGuns.THRUSTER_LAUNCH),
		1,
		"sale con el sonido del propulsor",
	)
	assert_eq(_sfx.get_request_count(SfxGuns.THRUSTER_STICK), 1, "al pegarse suena el clac")
	assert_eq(_sfx.get_request_count(SfxGuns.THRUSTER_PUSH), 1, "y, pegado a un jugador, el siseo")
	assert_eq(_projectiles.get_carrier(projectile_id), OTHER)
	assert_eq(_projectiles.get_stuck_count(OTHER), 1)
	assert_eq(_projectiles.get_stuck_count(SHOOTER), 0)
	assert_eq(_hits.size(), 0, "pegarse no hace dano")
	# Un tick: todos los cuerpos del que lo lleva ganan la misma velocidad, hacia donde se clavo.
	var carrier: Stickman = _spawner.get_stickman(OTHER)
	var shooter: Stickman = _spawner.get_stickman(SHOOTER)
	var before: Vector2 = carrier.segments[Segment.Id.CHEST].linear_velocity
	var shooter_before: Vector2 = shooter.segments[Segment.Id.CHEST].linear_velocity
	_projectiles._physics_process(1.0 / 120.0)
	var gained: Vector2 = carrier.segments[Segment.Id.CHEST].linear_velocity - before
	var expected: float = ContentDB.get_weapon(THRUSTER).projectile.push_acceleration / 120.0
	assert_almost_eq(gained.x, expected, 0.01, "empuja a su portador")
	assert_almost_eq(gained.y, 0.0, 0.01)
	assert_eq(shooter.segments[Segment.Id.CHEST].linear_velocity, shooter_before, "y a nadie mas")
	# Otro mas: se suman.
	var second_id: int = _projectiles.host_launch(
		THRUSTER,
		SHOOTER,
		Vector2(0.0, -900.0),
		Vector2.UP,
	)
	stuck.projectile_id = second_id
	NetManager.event_received.emit(
		10,
		Protocol.Event.PROJECTILE_STUCK,
		ProjectileMessages.encode_stuck(stuck),
	)
	before = carrier.segments[Segment.Id.CHEST].linear_velocity
	_projectiles._physics_process(1.0 / 120.0)
	gained = carrier.segments[Segment.Id.CHEST].linear_velocity - before
	assert_almost_eq(gained.x, expected * 2.0, 0.01, "dos empujan el doble")
	# El que los lleva desaparece: los propulsores se van con el, sin explotar.
	_spawner.host_despawn_player(OTHER)
	_projectiles._physics_process(1.0 / 120.0)
	assert_eq(_projectiles.get_projectile_count(), 0)
	assert_eq(_ends.size(), 2)
	for end: ProjectileMessages.End in _ends:
		assert_eq(end.reason, ProjectileMessages.EndReason.CARRIER_GONE)
	assert_eq(_projectiles.explosions_seen, 0)
	assert_eq(_hits.size(), 0)


func test_a_direct_rocket_launches_hard_and_an_edge_one_only_shoves() -> void:
	var rocket: WeaponData = ContentDB.get_weapon(ROCKET)
	var shell: ProjectileData = rocket.projectile
	var direct: Explosion.Blast = Explosion.resolve(rocket, Vector2.ZERO, Vector2(10.0, 0.0))
	var edge: Explosion.Blast = Explosion.resolve(
		rocket,
		Vector2.ZERO,
		Vector2(shell.blast_radius - 1.0, 0.0),
	)
	var direct_kb: float = Knockback.compute(
		direct.damage,
		direct.damage,
		Knockback.DEFAULT_WEIGHT,
		direct.knockback_growth,
		direct.base_knockback,
	)
	var edge_kb: float = Knockback.compute(
		edge.damage,
		edge.damage,
		Knockback.DEFAULT_WEIGHT,
		edge.knockback_growth,
		edge.base_knockback,
	)
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var punch_kb: float = Knockback.compute(
		strong.damage,
		strong.damage,
		Knockback.DEFAULT_WEIGHT,
		strong.knockback_growth,
		strong.base_knockback,
	)
	assert_gt(direct_kb, punch_kb * 1.5, "un impacto directo lanza mucho mas que el golpe fuerte")
	assert_gt(edge_kb, Knockback.FLINCH_KB, "en el borde todavia empuja")
	assert_lt(edge_kb, direct_kb * 0.5, "pero menos de la mitad")
	assert_lt(
		Explosion.get_damage_tenths(rocket, shell.blast_radius + 1.0),
		0,
		"fuera del radio, nada",
	)


func test_launcher_drawings_fit_their_collision_boxes() -> void:
	for weapon: WeaponData in ContentDB.get_weapons():
		if weapon.kind != WeaponData.Kind.LAUNCHER:
			continue
		var box: Rect2 = Rect2(weapon.body_center - weapon.body_size * 0.5, weapon.body_size).grow(
			0.01
		)
		var polygons: Array[PackedVector2Array] = WeaponView.build_polygons(weapon.look)
		assert_gt(polygons.size(), 2, "%s son varias formas" % weapon.display_name)
		for polygon: PackedVector2Array in polygons:
			for point: Vector2 in polygon:
				assert_true(
					box.has_point(point),
					"%s: %s queda dentro de la caja %s" % [weapon.display_name, point, box],
				)
		assert_true(box.has_point(weapon.muzzle_offset), "la boca del canon esta en el arma")
		assert_gt(weapon.muzzle_offset.x, weapon.body_size.x * 0.4, "y en su extremo delantero")

# --- Disparar ---


func test_a_launch_spends_one_rocket_and_creates_the_projectile() -> void:
	assert_eq(_weapons.get_holder(_weapon_id), SHOOTER, "el tirador lleva el lanzacohetes")
	assert_eq(_weapons.get_ammo(_weapon_id), 3)
	_send(HOST, _launch_up())
	assert_eq(_fired.size(), 1, "el host lo anuncia")
	assert_eq(_discarded.size(), 0, "%s" % _weapons.describe_discards())
	assert_eq(_weapons.get_ammo(_weapon_id), 2, "la municion es la del evento")
	assert_eq(_weapons.get_held_view(SHOOTER).ammo, 2, "y la del arma dibujada tambien")
	assert_eq(_projectiles.get_projectile_count(), 1)
	var fired: ProjectileMessages.Fired = _fired[0]
	assert_eq(fired.kind, ROCKET)
	assert_eq(fired.player_id, SHOOTER)
	assert_eq(fired.ammo, 2)
	assert_eq(fired.weapon_id, _weapon_id)
	assert_almost_eq(
		fired.velocity.length(),
		ContentDB.get_weapon(ROCKET).projectile.speed,
		0.01,
		"sale a la velocidad del arma, la pida como la pida",
	)
	assert_eq(_projectiles.get_leg_count(fired.projectile_id), 1, "un tramo: el disparo")
	assert_eq(_projectiles.fired_log[0], "%d:20:P0:2" % fired.projectile_id)
	assert_eq(_hits.size(), 0, "un cohete al aire no golpea a nadie")
	assert_eq(_sfx.get_request_count(SfxGuns.ROCKET_LAUNCH), 1, "sale con el sonido del cohete")
	assert_eq(_sfx.get_request_count(SfxGuns.GRENADE_LAUNCH), 0)
	assert_eq(_sfx.get_request_count(SfxLibrary.PISTOL_SHOT), 0, "y ya no con el de la pistola")


func test_a_long_direction_does_not_make_a_faster_rocket() -> void:
	var launch: ProjectileMessages.Launch = _launch_up()
	launch.direction = Vector2(0.0, -50.0)
	_send(HOST, launch)
	assert_eq(_fired.size(), 1)
	assert_almost_eq(
		_fired[0].velocity.length(),
		ContentDB.get_weapon(ROCKET).projectile.speed,
		0.01,
	)


func test_bad_launches_are_discarded() -> void:
	var other: ProjectileMessages.Launch = _launch_up()
	other.player_id = OTHER
	other.life_id = _spawner.get_life_id(OTHER)
	_send(HOST, other)
	var aimless: ProjectileMessages.Launch = _launch_up()
	aimless.direction = Vector2.ZERO
	_send(HOST, aimless)
	var far: ProjectileMessages.Launch = _launch_up()
	far.origin += Vector2(400.0, 0.0)
	_send(HOST, far)
	var stranger: ProjectileMessages.Launch = _launch_up()
	_send(REMOTE, stranger)
	var old_life: ProjectileMessages.Launch = _launch_up()
	old_life.life_id = _spawner.get_life_id(SHOOTER) + 1
	_send(HOST, old_life)
	NetManager.request_received.emit(HOST, Protocol.Request.WEAPON_LAUNCH, PackedByteArray([1, 2]))
	assert_eq(
		_describe_discarded(),
		"NOT_HOLDER BAD_DIRECTION ORIGIN NOT_OWNER PLAYER_LIFE MALFORMED",
	)
	assert_eq(_fired.size(), 0, "ninguna sale")
	assert_eq(_weapons.get_ammo(_weapon_id), 3, "ni gasta municion")
	assert_eq(_projectiles.get_projectile_count(), 0)


func test_the_fire_rate_and_the_ammo_are_the_hosts() -> void:
	_send(HOST, _launch_up())
	_send(HOST, _launch_up())
	assert_eq(_fired.size(), 1, "el segundo llega antes de la cadencia")
	assert_eq(_describe_discarded(), "FIRE_RATE")
	assert_eq(_weapons.get_ammo(_weapon_id), 2)
	# Sin esperar a la cadencia no se puede vaciar; se le pone a mano la hora permitida.
	var record: WeaponAuthority.Record = _weapons.get_record_for_tests(_weapon_id)
	record.fire_allowed_ms = 0
	_send(HOST, _launch_up())
	record.fire_allowed_ms = 0
	_send(HOST, _launch_up())
	assert_eq(_fired.size(), 3)
	assert_eq(_weapons.get_ammo(_weapon_id), 0)
	record.fire_allowed_ms = 0
	_send(HOST, _launch_up())
	assert_eq(_fired.size(), 3, "sin municion no sale")
	assert_eq(_discarded[-1], WeaponAuthority.Discard.NO_AMMO)
	assert_eq(" ".join(_projectiles.fired_log).count(":P0:"), 3)


func test_a_gun_does_not_launch_and_a_launcher_does_not_shoot_bullets() -> void:
	var pistol_id: int = _give(OTHER, ContentDB.WEAPON_PISTOL, Vector2(210.0, -30.0))
	assert_eq(_weapons.get_holder(pistol_id), OTHER)
	var launch: ProjectileMessages.Launch = _launch_up()
	launch.player_id = OTHER
	launch.life_id = _spawner.get_life_id(OTHER)
	launch.weapon_id = pistol_id
	launch.origin = _weapons.get_shot_origin(OTHER, launch.direction)
	_send(HOST, launch)
	var bullet: WeaponMessages.Fire = WeaponMessages.Fire.new()
	bullet.player_id = SHOOTER
	bullet.life_id = _spawner.get_life_id(SHOOTER)
	bullet.weapon_id = _weapon_id
	bullet.shot_seq = 9
	bullet.direction = Vector2.UP
	bullet.origin = _weapons.get_shot_origin(SHOOTER, bullet.direction)
	bullet.distance = 300.0
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.WEAPON_FIRE,
		WeaponMessages.encode_fire_request(bullet),
	)
	assert_eq(_describe_discarded(), "NOT_A_GUN NOT_A_GUN")
	assert_eq(_fired.size(), 0)
	assert_eq(_weapons.get_ammo(_weapon_id), 3)
	assert_eq(_weapons.get_ammo(pistol_id), 15)

# --- La explosion ---


func test_an_explosion_hits_everyone_in_range_and_the_shooter_too() -> void:
	var rocket: WeaponData = ContentDB.get_weapon(ROCKET)
	var center: Vector2 = Vector2(40.0, -56.0)
	var projectile_id: int = _projectiles.host_explode_at(ROCKET, SHOOTER, center)
	assert_gt(projectile_id, 0)
	assert_eq(_ends.size(), 1, "la explosion se anuncia")
	assert_eq(_ends[0].position, center)
	assert_true(ProjectileMessages.is_explosion(_ends[0].reason))
	assert_eq(_projectiles.explosions_seen, 1)
	assert_eq(_projectiles.get_fx().flashes_shown, 1, "un destello")
	assert_eq(_hits.size(), 2, "el tirador (a 40 px) y el otro (a 160); el titere, a 240, no")
	var own: Protocol.HitEvent = _hits[0]
	var other: Protocol.HitEvent = _hits[1]
	assert_eq(own.victim_id, SHOOTER)
	assert_eq(own.attacker_id, -1, "a quien disparo se le abre sin atacante")
	assert_eq(other.victim_id, OTHER)
	assert_eq(other.attacker_id, SHOOTER)
	for hit: Protocol.HitEvent in _hits:
		assert_eq(hit.source, Protocol.HitSource.EXPLOSION)
		assert_eq(hit.attack_id, ROCKET, "el tipo de arma")
		assert_eq(hit.attack_seq, projectile_id, "el numero del proyectil")
		assert_eq(hit.hit_position, center, "el golpe viene del centro de la explosion")
		var distance: float = _nearest_distance(hit.victim_id, center)
		assert_eq(
			hit.damage_tenths,
			Explosion.get_damage_tenths(rocket, distance),
			"el dano de la distancia %.1f" % distance,
		)
	assert_gt(own.damage_tenths, other.damage_tenths, "mas cerca, mas dano")
	assert_lt(own.velocity.x, 0.0, "el tirador, a la izquierda del centro, sale hacia la izquierda")
	assert_gt(other.velocity.x, 0.0, "el otro, hacia la derecha")
	assert_lt(other.velocity.y, 0.0, "y hacia arriba: la explosion levanta")
	assert_eq(_projectiles.blast_hits_opened, 2)
	assert_eq(_projectiles.blast_log.size(), 2)


func test_out_of_range_and_invincible_players_take_nothing() -> void:
	_combat.host_set_invincible_until(OTHER, NetManager.now_ms() + 60000)
	_projectiles.host_explode_at(ROCKET, SHOOTER, _spawner.get_player_center(OTHER))
	assert_eq(_hits.size(), 0, "invencible: ningun golpe (y el tirador esta a 200 px)")
	assert_eq(_projectiles.blast_hits_refused, 1)
	assert_true(_projectiles.blast_log[0].ends_with(":x"))
	_projectiles.host_explode_at(ROCKET, SHOOTER, Vector2(0.0, -900.0))
	assert_eq(_hits.size(), 0, "lejos de todos")
	assert_eq(_projectiles.explosions_seen, 2, "las dos se ven igual")


func test_an_explosion_outside_a_round_hurts_nobody() -> void:
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, MatchState.NO_LEVEL)
	_projectiles.host_explode_at(ROCKET, SHOOTER, _spawner.get_player_center(SHOOTER))
	assert_eq(_hits.size(), 0)
	assert_eq(_projectiles.explosions_seen, 1)


func test_the_shield_sees_an_explosion_coming_from_its_centre() -> void:
	var hit: Protocol.HitEvent = Protocol.HitEvent.new()
	hit.attacker_id = SHOOTER
	hit.victim_id = OTHER
	hit.source = Protocol.HitSource.EXPLOSION
	hit.hit_position = Vector2(300.0, -56.0)
	assert_eq(
		_combat._get_attacker_point(hit),
		Vector2(300.0, -56.0),
		"de la explosion, no de quien disparo (que esta al otro lado)",
	)
	hit.source = Protocol.HitSource.SHOT
	assert_eq(_combat._get_attacker_point(hit), _spawner.get_player_center(SHOOTER))

# --- Eventos y limpieza ---


func test_broken_or_unknown_events_are_ignored() -> void:
	var fired: ProjectileMessages.Fired = ProjectileMessages.Fired.new()
	fired.projectile_id = 9
	fired.kind = ContentDB.WEAPON_PISTOL
	fired.origin = Vector2.ZERO
	fired.velocity = Vector2.RIGHT
	NetManager.event_received.emit(
		1,
		Protocol.Event.PROJECTILE_FIRED,
		ProjectileMessages.encode_fired(fired),
	)
	fired.kind = 199
	NetManager.event_received.emit(
		2,
		Protocol.Event.PROJECTILE_FIRED,
		ProjectileMessages.encode_fired(fired),
	)
	NetManager.event_received.emit(3, Protocol.Event.PROJECTILE_BOUNCE, PackedByteArray([1]))
	NetManager.event_received.emit(4, Protocol.Event.PROJECTILE_END, PackedByteArray())
	var bounce: ProjectileMessages.Bounce = ProjectileMessages.Bounce.new()
	bounce.projectile_id = 500
	bounce.index = 1
	NetManager.event_received.emit(
		5,
		Protocol.Event.PROJECTILE_BOUNCE,
		ProjectileMessages.encode_bounce(bounce),
	)
	assert_eq(
		_projectiles.ignored_events,
		5,
		"una pistola no lanza, tipo 199, bytes rotos, sin proyectil",
	)
	assert_eq(_projectiles.get_projectile_count(), 0)
	assert_eq(_fired.size(), 0)


func test_projectiles_vanish_when_the_round_is_unloaded() -> void:
	_send(HOST, _launch_up())
	assert_eq(_projectiles.get_projectile_count(), 1)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_eq(_projectiles.get_projectile_count(), 0)
	assert_eq(_ends.size(), 0, "sin eventos: cada proceso vacia lo suyo")


func test_host_remove_all_ends_them_without_an_explosion() -> void:
	_send(HOST, _launch_up())
	_projectiles.host_remove_all()
	assert_eq(_projectiles.get_projectile_count(), 0)
	assert_eq(_ends.size(), 1)
	assert_eq(_ends[0].reason, ProjectileMessages.EndReason.REMOVED)
	assert_eq(_projectiles.explosions_seen, 0)
	assert_eq(_hits.size(), 0)

# --- Ayudas ---


## El host suelta un arma de ese tipo junto a ese jugador y se la da. Devuelve su numero.
func _give(player_id: int, kind: int, at: Vector2) -> int:
	var weapon_id: int = _weapons.host_spawn_weapon(kind, at, NetManager.now_ms())
	_weapons._physics_process(0.0)
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.WEAPON_PICKUP,
		WeaponMessages.encode_pickup_request(player_id, _spawner.get_life_id(player_id), weapon_id),
	)
	return weapon_id


func _send(sender: int, launch: ProjectileMessages.Launch) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.WEAPON_LAUNCH,
		ProjectileMessages.encode_launch_request(launch),
	)


## Un disparo valido del tirador, hacia arriba.
func _launch_up() -> ProjectileMessages.Launch:
	_seq += 1
	var launch: ProjectileMessages.Launch = ProjectileMessages.Launch.new()
	launch.player_id = SHOOTER
	launch.life_id = _spawner.get_life_id(SHOOTER)
	launch.weapon_id = _weapon_id
	launch.shot_seq = _seq
	launch.direction = Vector2.UP
	launch.origin = _weapons.get_shot_origin(SHOOTER, launch.direction)
	return launch


## Distancia del centro de una explosion al punto mas cercano del cuerpo de ese jugador.
func _nearest_distance(player_id: int, center: Vector2) -> float:
	var points: PackedVector2Array = Explosion.get_body_points(
		HeldWeapon.get_pose_of(_spawner.get_player_node(player_id)),
	)
	return center.distance_to(Explosion.find_nearest_visible(null, center, points))


## Los descartes del host, en orden y por su nombre.
func _describe_discarded() -> String:
	var names: PackedStringArray = PackedStringArray()
	for reason: int in _discarded:
		names.append(WeaponAuthority.DISCARD_NAMES[reason])
	return " ".join(names)


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _on_fired(fired: ProjectileMessages.Fired) -> void:
	_fired.append(fired)


func _on_ended(end: ProjectileMessages.End) -> void:
	_ends.append(end)


func _on_discarded(reason: int) -> void:
	_discarded.append(reason)

# --- La explosion de una bala (pistola dorada) es la misma cuenta ---


func test_a_bullet_blast_is_flat_and_uses_the_same_explosion() -> void:
	var gold: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_GOLD_PISTOL)
	var shape: Explosion.Shape = Explosion.shape_of(gold)
	assert_not_null(shape, "la pistola dorada tiene explosion")
	assert_null(Explosion.shape_of(ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)), "la pistola, no")
	assert_eq(shape.radius, gold.blast_radius)
	assert_eq(Explosion.get_damage_tenths(gold, 0.0), 30, "3.0 % en el centro")
	assert_eq(Explosion.get_damage_tenths(gold, gold.blast_radius), 30, "y lo mismo en el borde")
	assert_eq(Explosion.get_damage_tenths(gold, gold.blast_radius + 1.0), -1, "fuera, nada")
	var right: Explosion.Blast = Explosion.resolve(gold, Vector2.ZERO, Vector2(50.0, -30.0))
	assert_eq(right.facing, 1)
	assert_eq(right.angle_degrees, gold.blast_angle_degrees, "sale con el angulo fijo del arma")
	assert_eq(right.base_knockback, gold.blast_base_knockback)
	var left: Explosion.Blast = Explosion.resolve(gold, Vector2.ZERO, Vector2(-50.0, 30.0))
	assert_eq(left.facing, -1)
	assert_eq(left.angle_degrees, gold.blast_angle_degrees)
	# Un lanzador sigue saliendo alejandose del centro, no con un angulo fijo.
	var rocket: Explosion.Shape = Explosion.shape_of(ContentDB.get_weapon(ROCKET))
	assert_false(is_finite(rocket.fixed_angle_degrees))
	assert_lt(rocket.edge_damage, rocket.center_damage)


func test_a_bullet_blast_hits_the_shooter_too_and_skips_who_the_bullet_hit() -> void:
	var gold: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_GOLD_PISTOL)
	var point: Vector2 = Vector2(40.0, -56.0)
	var opened: int = GunHost.host_blast(
		_combat,
		_spawner,
		null,
		gold,
		SHOOTER,
		7,
		point,
		Vector2.RIGHT,
		WeaponMessages.NO_PLAYER,
	)
	assert_eq(opened, 1, "solo el tirador esta a menos de 70 px")
	assert_eq(_hits.size(), 1)
	var hit: Protocol.HitEvent = _hits[0]
	assert_eq(hit.victim_id, SHOOTER)
	assert_eq(hit.attacker_id, -1, "a si mismo, sin atacante")
	assert_eq(hit.source, Protocol.HitSource.EXPLOSION, "el mismo origen que cualquier explosion")
	assert_eq(hit.attack_id, ContentDB.WEAPON_GOLD_PISTOL)
	assert_eq(hit.attack_seq, 7, "el numero del disparo")
	assert_eq(hit.damage_tenths, 30)
	assert_lt(hit.velocity.x, 0.0, "sale hacia el lado contrario al punto")
	assert_lt(hit.velocity.y, 0.0)
	# A quien ya dio la bala no le cae ademas la explosion.
	var again: int = GunHost.host_blast(
		_combat,
		_spawner,
		null,
		gold,
		OTHER,
		8,
		point,
		Vector2.RIGHT,
		SHOOTER,
	)
	assert_eq(again, 0)
	assert_eq(_hits.size(), 1)
