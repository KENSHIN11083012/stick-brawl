extends ExplosiveScenario
## El marco de proyectiles, la explosion y el lanzacohetes, por el camino de verdad (ver
## ExplosiveScenario). El mismo guion corre en local, en red 1+1 y con mala red: todos los procesos
## deben acabar con el mismo %, la misma municion y los mismos registros de disparos, finales de
## proyectil y golpes.
##
## Pasos (todo por la hora de red desde el inicio de la ronda; antes de cada uno el host pone el %
## a cero):
##   A  la explosion, hecha estallar a proposito por el host donde el ve a la victima:
##      A1 en su cadera: 16.0 % exacto          A2 a 8 px del borde del radio: el dano del borde
##      A3 12 px mas alla del radio: nada       A4 con una pared en medio: nada; sin ella, si
##      A5 junto al tirador: tambien recibe (golpe sin atacante)
##      A6 escudo hacia la explosion: bloqueada; de espaldas: entra
##   B  el lanzacohetes: 3 de municion; B1 impacto directo (16.0 % exacto, la victima sale
##      lanzada); peticiones falsas; B2 al suelo junto a la victima (dano segun la distancia);
##      B3 salto con cohete (el tirador dispara al suelo, recibe y sube); B4 sin municion, clic
##   C  cohetes lanzados por el host: al cielo (se sale del nivel, sin explosion), contra una
##      pared, a traves de una plataforma atravesable por debajo y sobre ella por arriba

const ROCKET: int = ContentDB.WEAPON_ROCKET_LAUNCHER
## Lo que se espera, tras recolocar a los jugadores, a que esten de pie (ms), y lo que dura un paso
## desde que se actua hasta que se comprueba.
const PREP_MS: int = 1300
const CHECK_MS: int = 1100
const STEP_MS: int = 1500
## Lo cerca que la explosion queda de donde se pidio (px): el jugador respira y se mece.
const DISTANCE_SLACK: float = 6.0
const EDGE_INSET: float = 8.0
const OUTSIDE: float = 12.0
const WALL_DISTANCE: float = 100.0
const SELF_DISTANCE: float = 60.0
## B: el tirador fuera y la victima hacia el centro, para que salga lanzada hacia el centro.
const SHOOTER_X: float = 450.0
const VICTIM_X: float = 150.0
const GROUND_BEFORE: float = 70.0
## Lo que sube como poco la cadera del tirador con un salto con cohete (px).
const JUMP_MIN_RISE: float = 60.0
const JUMP_TICKS: int = 150

var _blasts: Array[Array] = []
var _wall: StaticBody2D = null
var _shot_ticks: PackedStringArray = PackedStringArray()
var _jump_rise: float = 0.0
var _fuse_free: bool = true


func max_ticks() -> int:
	return 9000


func setup() -> void:
	super()
	if projectiles != null:
		projectiles.explosion_reached.connect(_on_explosion_reached)


func run_plan() -> void:
	var at_ms: int = await _step_blast(1000)
	at_ms = await _step_launcher(at_ms)
	at_ms = await _step_world(at_ms)
	await until_ms(at_ms + 300)


func record_plan() -> void:
	var rocket: WeaponData = ContentDB.get_weapon(ROCKET)
	metrics["shot_ticks"] = " ".join(_shot_ticks)
	metrics["jump_rise_px"] = snappedf(_jump_rise, 0.1)
	metrics["dry_clicks"] = weapons.dry_clicks
	expect(
		" ".join(ammo_log) == "2 1 0",
		"municion tras cada cohete: '%s' (se esperaba '2 1 0')" % " ".join(ammo_log),
	)
	expect(
		projectiles.bounces_seen == 0,
		"un cohete no rebota y se vieron %d rebotes" % projectiles.bounces_seen,
	)
	for source: int in hit_sources:
		expect(source == Protocol.HitSource.EXPLOSION, "un golpe de origen %d" % source)
	if owns(shooter_id):
		expect(weapons.dry_clicks == 1, "%d clics en seco" % weapons.dry_clicks)
		expect(
			projectiles.launches_requested == rocket.ammo,
			"el tirador pidio %d disparos" % projectiles.launches_requested,
		)
	expect(_fuse_free, "algun cohete acabo por mecha")

# --- A: la explosion ---


func _step_blast(from_ms: int) -> int:
	var radius: float = ContentDB.get_weapon(ROCKET).projectile.blast_radius
	var away: Vector2 = Vector2(side, 0.0)
	# A1: en la cadera de la victima.
	var at_ms: int = await _prepare(from_ms, shooter_base(), victim_base())
	var commits: int = commit_log.size()
	await _host_explode("A1", victim_id, Vector2.ZERO, at_ms)
	await until_ms(at_ms + CHECK_MS)
	expect_percent("A1: en el centro", victim_id, 160)
	expect_percent("A1: el tirador, a 300 px", shooter_id, 0)
	expect(
		commit_log.size() == commits + 1,
		"A1: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	expect_last_commit("A1", shooter_id, victim_id, "HIT")
	_check_blast("A1", victim_id, 0.0, 1.0)
	if owns(victim_id):
		expect(hits_applied == 1, "A1: la victima reacciono a %d golpes" % hits_applied)
	# A2: a EDGE_INSET px del borde del radio, por el lado de fuera.
	at_ms = await _prepare(at_ms + STEP_MS, shooter_base(), victim_base())
	commits = commit_log.size()
	await _host_explode("A2", victim_id, away * (radius - EDGE_INSET), at_ms)
	await until_ms(at_ms + CHECK_MS)
	expect_percent_between(
		"A2: en el borde",
		victim_id,
		blast_tenths(ROCKET, radius),
		blast_tenths(ROCKET, radius - EDGE_INSET - DISTANCE_SLACK),
	)
	expect(
		commit_log.size() == commits + 1,
		"A2: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	_check_blast("A2", victim_id, radius - EDGE_INSET, DISTANCE_SLACK)
	metrics["edge_percent"] = "%.1f" % MatchState.get_percent(victim_id)
	# A3: OUTSIDE px mas alla del radio.
	at_ms = await _prepare(at_ms + STEP_MS, shooter_base(), victim_base())
	commits = commit_log.size()
	var seen: int = projectiles.explosions_seen
	await _host_explode("A3", victim_id, away * (radius + OUTSIDE), at_ms)
	await until_ms(at_ms + CHECK_MS)
	expect(projectiles.explosions_seen == seen + 1, "A3: la explosion no se vio")
	expect(commit_log.size() == commits, "A3: fuera del radio se cerro un golpe")
	expect_percent("A3: fuera del radio", victim_id, 0)
	expect_percent("A3: el tirador", shooter_id, 0)
	# A4: una pared entre la explosion y la victima la tapa; sin la pared, le da.
	at_ms = await _prepare(at_ms + STEP_MS, shooter_base(), victim_base())
	commits = commit_log.size()
	var wall_x: float = victim_base().x + side * WALL_DISTANCE * 0.55
	_wall = add_static_box(Rect2(wall_x - 10.0, -260.0, 20.0, 260.0))
	await _host_explode("A4 con pared", victim_id, away * WALL_DISTANCE, at_ms)
	await until_ms(at_ms + CHECK_MS)
	expect(commit_log.size() == commits, "A4: la explosion atraveso la pared")
	expect_percent("A4: tras la pared", victim_id, 0)
	if is_host_side():
		expect(
			projectiles.blast_victims_blocked == 1,
			"A4: el host tapo a %d jugadores" % projectiles.blast_victims_blocked,
		)
	_wall.queue_free()
	_wall = null
	at_ms = await _prepare(at_ms + STEP_MS, shooter_base(), victim_base())
	commits = commit_log.size()
	await _host_explode("A4 sin pared", victim_id, away * WALL_DISTANCE, at_ms)
	await until_ms(at_ms + CHECK_MS)
	expect(commit_log.size() == commits + 1, "A4: sin pared no le dio")
	expect_percent_between(
		"A4: sin pared, a %.0f px" % WALL_DISTANCE,
		victim_id,
		blast_tenths(ROCKET, WALL_DISTANCE + DISTANCE_SLACK),
		blast_tenths(ROCKET, WALL_DISTANCE - DISTANCE_SLACK),
	)
	_check_blast("A4", victim_id, WALL_DISTANCE, DISTANCE_SLACK)
	metrics["mid_percent"] = "%.1f" % MatchState.get_percent(victim_id)
	# A5: junto al tirador (por detras): el que dispara tambien recibe, sin atacante.
	at_ms = await _prepare(at_ms + STEP_MS, shooter_base(), victim_base())
	commits = commit_log.size()
	await _host_explode("A5", shooter_id, -away * SELF_DISTANCE, at_ms)
	await until_ms(at_ms + CHECK_MS)
	expect(
		commit_log.size() == commits + 1,
		"A5: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	expect_last_commit("A5", -1, shooter_id, "HIT")
	expect_percent_between(
		"A5: el tirador, a %.0f px de su explosion" % SELF_DISTANCE,
		shooter_id,
		blast_tenths(ROCKET, SELF_DISTANCE + DISTANCE_SLACK),
		blast_tenths(ROCKET, SELF_DISTANCE - DISTANCE_SLACK),
	)
	expect_percent("A5: la victima, lejos", victim_id, 0)
	metrics["self_percent"] = "%.1f" % MatchState.get_percent(shooter_id)
	# A6: el escudo hacia la explosion la bloquea; de espaldas, entra.
	at_ms = await _prepare(at_ms + STEP_MS, shooter_base(), victim_base())
	commits = commit_log.size()
	aim(victim_id, away)
	await until_ms(at_ms)
	press(victim_id, ShieldController.BUTTON, 100)
	await until_ms(at_ms + 200)
	if owns(victim_id):
		expect(spawner.get_stickman(victim_id).is_shield_up(), "A6: el escudo no esta levantado")
	await _host_explode("A6 de frente", victim_id, away * WALL_DISTANCE, at_ms + 200)
	await until_ms(at_ms + 200 + CHECK_MS)
	expect(
		commit_log.size() == commits + 1,
		"A6: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	expect_last_commit("A6: de frente", shooter_id, victim_id, "PARRIED")
	expect_percent("A6: con el escudo hacia la explosion", victim_id, 0)
	at_ms = await _prepare(at_ms + 200 + CHECK_MS + 1200, shooter_base(), victim_base())
	aim(victim_id, -away)
	await until_ms(at_ms)
	press(victim_id, ShieldController.BUTTON, 100)
	await until_ms(at_ms + 200)
	if owns(victim_id):
		expect(
			spawner.get_stickman(victim_id).is_shield_up(),
			"A6: el segundo escudo no esta levantado",
		)
	await _host_explode("A6 de espaldas", victim_id, away * WALL_DISTANCE, at_ms + 200)
	await until_ms(at_ms + 200 + CHECK_MS)
	expect(commit_log.size() == commits + 2, "A6: de espaldas no se cerro el golpe")
	expect_last_commit("A6: de espaldas", shooter_id, victim_id, "HIT")
	expect_percent_between(
		"A6: de espaldas al escudo",
		victim_id,
		blast_tenths(ROCKET, WALL_DISTANCE + DISTANCE_SLACK),
		blast_tenths(ROCKET, WALL_DISTANCE - DISTANCE_SLACK),
	)
	aim(victim_id, Vector2.ZERO)
	return at_ms + 200 + CHECK_MS + STEP_MS

# --- B: el lanzacohetes ---


func _step_launcher(from_ms: int) -> int:
	var rocket: WeaponData = ContentDB.get_weapon(ROCKET)
	var shooter_at: Vector2 = Vector2(-side * SHOOTER_X, FLOOR_HIP_Y)
	var victim_at: Vector2 = Vector2(-side * VICTIM_X, FLOOR_HIP_Y)
	await until_ms(from_ms)
	host_remove_all()
	place_pair()
	await give_weapon_to(shooter_id, from_ms + 300, ROCKET)
	var weapon_id: int = last_weapon_id
	expect(weapons.get_holder(weapon_id) == shooter_id, "B: el tirador no tiene el lanzacohetes")
	expect(weapons.get_ammo(weapon_id) == rocket.ammo, "B: no trae %d cohetes" % rocket.ammo)
	expect(rocket.ammo == 3, "B: el plan dice 3 cohetes")
	var held: HeldWeapon = weapons.get_held_view(shooter_id)
	expect(held != null, "B: no se dibuja el lanzacohetes en la mano")
	# B1: impacto directo.
	var at_ms: int = await _prepare(from_ms + 300 + GIVE_WINDOW_MS + 200, shooter_at, victim_at)
	var commits: int = commit_log.size()
	aim(shooter_id, Vector2(side, 0.0))
	if owns(shooter_id):
		await until_seen("B1", victim_id, victim_at, at_ms)
		_shot_ticks.append("directo:%d" % tick)
		shoot_at(spawner.get_player_center(victim_id) + CHEST_OFFSET)
	await until_ms(at_ms + SEEN_WAIT_MS + CHECK_MS)
	expect(projectiles.fired_seen == 1, "B1: se vieron %d disparos" % projectiles.fired_seen)
	expect(weapons.get_ammo(weapon_id) == 2, "B1: quedan %d cohetes" % weapons.get_ammo(weapon_id))
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.PLAYER,
		"B1: el cohete no acabo en un jugador (%s)" % _describe_end(),
	)
	expect(
		commit_log.size() == commits + 1,
		"B1: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	expect_last_commit("B1", shooter_id, victim_id, "HIT")
	expect_percent("B1: impacto directo", victim_id, 160)
	expect_percent("B1: el tirador", shooter_id, 0)
	# Peticiones falsas, con municion y pasada la cadencia: cada una falla por lo suyo.
	_forge_requests(weapon_id)
	# B2: al suelo, GROUND_BEFORE px antes de la victima.
	at_ms = await _prepare(at_ms + SEEN_WAIT_MS + CHECK_MS + STEP_MS, shooter_at, victim_at)
	commits = commit_log.size()
	aim(shooter_id, Vector2(side, 0.0))
	if owns(shooter_id):
		await until_seen("B2", victim_id, victim_at, at_ms)
		_shot_ticks.append("suelo:%d" % tick)
		shoot_at(Vector2(victim_at.x - side * GROUND_BEFORE, 0.0))
		# Otro disparo pegado al anterior: el host lo descarta por la cadencia.
		await wait(12)
		forge_launch(
			"antes de la cadencia",
			make_launch(shooter_id, weapon_id, 901),
			WeaponAuthority.Discard.FIRE_RATE,
		)
	else:
		expected_discards[WeaponAuthority.Discard.FIRE_RATE] = 1
	await until_ms(at_ms + SEEN_WAIT_MS + CHECK_MS)
	expect(weapons.get_ammo(weapon_id) == 1, "B2: quedan %d cohetes" % weapons.get_ammo(weapon_id))
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.WORLD
		and absf(last_end.position.y + rocket.projectile.radius) < 1.5,
		"B2: el cohete no exploto en el suelo (%s)" % _describe_end(),
	)
	expect(
		commit_log.size() == commits + 1,
		"B2: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	var ground_distance: float = Vector2(GROUND_BEFORE, FLOOR_HIP_Y + rocket.projectile.radius).length()
	expect_percent_between(
		"B2: explosion en el suelo a %.0f px" % ground_distance,
		victim_id,
		blast_tenths(ROCKET, ground_distance + 25.0),
		blast_tenths(ROCKET, ground_distance - 25.0),
	)
	expect_percent("B2: el tirador, lejos", shooter_id, 0)
	metrics["ground_percent"] = "%.1f" % MatchState.get_percent(victim_id)
	# B3: salto con cohete. El tirador, solo, dispara al suelo que pisa.
	at_ms = await _prepare(
		at_ms + SEEN_WAIT_MS + CHECK_MS + STEP_MS,
		shooter_base(),
		Vector2(side * FAR_X, FLOOR_HIP_Y),
	)
	commits = commit_log.size()
	aim(shooter_id, Vector2(0.0, 1.0))
	await until_seen("B3", shooter_id, shooter_base(), at_ms + 300)
	var start_y: float = spawner.get_player_center(shooter_id).y
	_shot_ticks.append("salto:%d" % tick)
	shoot(Vector2(0.0, 1.0))
	var top_y: float = start_y
	for index: int in JUMP_TICKS:
		await stepped
		top_y = minf(top_y, spawner.get_player_center(shooter_id).y)
	_jump_rise = start_y - top_y
	await until_ms(at_ms + 300 + SEEN_WAIT_MS + JUMP_TICKS * 9 + 300)
	expect(weapons.get_ammo(weapon_id) == 0, "B3: quedan %d cohetes" % weapons.get_ammo(weapon_id))
	expect(
		commit_log.size() == commits + 1,
		"B3: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	expect_last_commit("B3", -1, shooter_id, "HIT")
	expect(
		MatchState.get_percent_tenths(shooter_id) >= blast_tenths(ROCKET, 90.0),
		"B3: el tirador solo recibio %.1f %%" % MatchState.get_percent(shooter_id),
	)
	expect_percent("B3: la victima, lejos", victim_id, 0)
	expect(
		_jump_rise >= JUMP_MIN_RISE,
		"B3: el salto con cohete subio al tirador %.1f px (minimo %.0f)"
		% [_jump_rise, JUMP_MIN_RISE],
	)
	metrics["jump_percent"] = "%.1f" % MatchState.get_percent(shooter_id)
	# B4: sin cohetes, el gatillo hace clic y no sale nada; una peticion a mano se descarta.
	at_ms = await _prepare(
		at_ms + 300 + SEEN_WAIT_MS + JUMP_TICKS * 9 + 300 + STEP_MS,
		shooter_base(),
		Vector2(side * FAR_X, FLOOR_HIP_Y),
	)
	var fired: int = projectiles.fired_seen
	shoot(Vector2(-side * 0.3, -1.0).normalized())
	if owns(shooter_id):
		forge_launch(
			"sin municion",
			make_launch(shooter_id, weapon_id, 902),
			WeaponAuthority.Discard.NO_AMMO,
		)
	else:
		expected_discards[WeaponAuthority.Discard.NO_AMMO] = 1
	await until_ms(at_ms + 600)
	expect(projectiles.fired_seen == fired, "B4: salio un cohete sin municion")
	expect(weapons.get_ammo(weapon_id) == 0, "B4: la municion es %d" % weapons.get_ammo(weapon_id))
	return at_ms + 800


## Peticiones que el host debe descartar, cada una por su motivo. Las envia quien puede: las del
## tirador, su proceso; la de quien no lleva el arma, el proceso de la victima.
func _forge_requests(weapon_id: int) -> void:
	var discards: Array[int] = [
		WeaponAuthority.Discard.ORIGIN,
		WeaponAuthority.Discard.BAD_DIRECTION,
		WeaponAuthority.Discard.MALFORMED,
		WeaponAuthority.Discard.NOT_A_GUN,
		WeaponAuthority.Discard.NOT_HOLDER,
	]
	if role != "local":
		discards.append(WeaponAuthority.Discard.NOT_OWNER)
	for reason: int in discards:
		expected_discards[reason] = expected_discards.get(reason, 0) + 1
	if owns(shooter_id):
		var far: ProjectileMessages.Launch = make_launch(shooter_id, weapon_id, 801)
		far.origin += Vector2(400.0, 0.0)
		forge_launch("origen lejos", far, -1)
		var aimless: ProjectileMessages.Launch = make_launch(shooter_id, weapon_id, 802)
		aimless.direction = Vector2.ZERO
		forge_launch("sin direccion", aimless, -1)
		forged_sent.append("malformada")
		NetManager.send_request(Protocol.Request.WEAPON_LAUNCH, PackedByteArray([1, 2, 3]))
		# Un disparo de bala con un lanzador en la mano.
		var bullet: WeaponMessages.Fire = WeaponMessages.Fire.new()
		bullet.player_id = shooter_id
		bullet.life_id = spawner.get_life_id(shooter_id)
		bullet.weapon_id = weapon_id
		bullet.shot_seq = 803
		bullet.direction = Vector2(-side * 0.3, -1.0).normalized()
		bullet.origin = weapons.get_hand_position(shooter_id) + bullet.direction * 20.0
		bullet.distance = 500.0
		forged_sent.append("bala con lanzador")
		NetManager.send_request(
			Protocol.Request.WEAPON_FIRE,
			WeaponMessages.encode_fire_request(bullet),
		)
	if owns(victim_id):
		forge_launch("quien no la lleva", make_launch(victim_id, weapon_id, 804), -1)
		if not owns(shooter_id):
			forge_launch("jugador ajeno", make_launch(shooter_id, weapon_id, 805), -1)

# --- C: cohetes contra el mundo ---


func _step_world(from_ms: int) -> int:
	var rocket: WeaponData = ContentDB.get_weapon(ROCKET)
	var speed: float = rocket.projectile.speed
	var radius: float = rocket.projectile.radius
	var at_ms: int = await _prepare(from_ms, shooter_base(), Vector2(-side * 350.0, FLOOR_HIP_Y))
	var commits: int = commit_log.size()
	# C1: al cielo. Se sale de la zona de muerte y desaparece sin explotar.
	var explosions: int = projectiles.explosions_seen
	var ends: int = projectiles.ends_seen
	if is_host_side():
		projectiles.host_launch(ROCKET, shooter_id, Vector2(0.0, -300.0), Vector2(0.0, -speed))
	await until_ms(at_ms + 1200)
	expect(projectiles.ends_seen == ends + 1, "C1: el cohete al cielo no acabo")
	expect(projectiles.explosions_seen == explosions, "C1: el cohete al cielo exploto")
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.OUT_OF_BOUNDS,
		"C1: no acabo por salirse del nivel (%s)" % _describe_end(),
	)
	# C2: contra una pared, lejos de todos: explota en su cara.
	_wall = add_static_box(Rect2(-10.0, -700.0, 20.0, 300.0))
	await until_ms(at_ms + 1500)
	if is_host_side():
		projectiles.host_launch(
			ROCKET,
			shooter_id,
			Vector2(-side * 400.0, -550.0),
			Vector2(side * speed, 0.0),
		)
	await until_ms(at_ms + 2400)
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.WORLD
		and absf(last_end.position.x - (-side * (10.0 + radius))) < 1.5
		and absf(last_end.position.y + 550.0) < 1.5,
		"C2: el cohete no exploto en la cara de la pared (%s)" % _describe_end(),
	)
	_wall.queue_free()
	_wall = null
	# C3: por debajo de una plataforma atravesable la cruza (y se sale por arriba); desde arriba
	# explota sobre ella.
	explosions = projectiles.explosions_seen
	if is_host_side():
		projectiles.host_launch(
			ROCKET,
			shooter_id,
			Vector2(side * 330.0, -60.0),
			Vector2(0.0, -speed),
		)
	await until_ms(at_ms + 3400)
	expect(
		projectiles.explosions_seen == explosions and last_end != null
		and last_end.reason == ProjectileMessages.EndReason.OUT_OF_BOUNDS,
		"C3: el cohete no cruzo la plataforma por debajo (%s)" % _describe_end(),
	)
	if is_host_side():
		projectiles.host_launch(
			ROCKET,
			shooter_id,
			Vector2(side * 330.0, -500.0),
			Vector2(0.0, speed),
		)
	await until_ms(at_ms + 4300)
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.WORLD
		and absf(last_end.position.y - (-160.0 - radius)) < 1.5,
		"C3: el cohete no exploto sobre la plataforma (%s)" % _describe_end(),
	)
	expect(commit_log.size() == commits, "C: una explosion lejana le dio a alguien")
	return at_ms + 4500

# --- Ayudas ---


## Prepara un paso: % a cero y cada uno en su sitio. Devuelve la hora a la que ya se puede actuar
## (les da tiempo a ponerse de pie si venian de un golpe).
func _prepare(from_ms: int, shooter_at: Vector2, victim_at: Vector2) -> int:
	await until_ms(from_ms)
	host_reset_percents()
	park_others()
	place(shooter_id, shooter_at)
	place(victim_id, victim_at)
	aim(shooter_id, Vector2.ZERO)
	return from_ms + PREP_MS + settle_ms


## (Host) En cuanto ve a ese jugador de pie en su sitio, hace explotar un cohete del tirador a
## `offset` de su cadera tal como el host la ve en ese tick.
func _host_explode(moment: String, target_id: int, offset: Vector2, not_before_ms: int) -> void:
	if not is_host_side():
		return
	var base: Vector2 = shooter_base() if target_id == shooter_id else victim_base()
	await until_seen(moment, target_id, base, not_before_ms)
	projectiles.host_explode_at(ROCKET, shooter_id, spawner.get_player_center(target_id) + offset)


## (Host) La ultima explosion alcanzo a ese jugador a esa distancia (con ese margen) y le hizo
## justo el dano que toca a la distancia que midio el host.
func _check_blast(moment: String, player_id: int, distance: float, slack: float) -> void:
	if not is_host_side():
		return
	if _blasts.is_empty():
		expect(false, "%s: la explosion no alcanzo a nadie" % moment)
		return
	var last: Array = _blasts[-1]
	var reached_id: int = last[0]
	var measured: float = last[1]
	var tenths: int = last[2]
	expect(reached_id == player_id, "%s: la explosion alcanzo al jugador %d" % [moment, reached_id])
	expect(
		absf(measured - distance) <= slack,
		"%s: el host midio %.1f px (se esperaba %.1f +- %.1f)" % [moment, measured, distance, slack],
	)
	expect(
		tenths == blast_tenths(ROCKET, measured),
		"%s: %d decimas a %.1f px (la cuenta da %d)"
		% [moment, tenths, measured, blast_tenths(ROCKET, measured)],
	)


func _on_explosion_reached(
	_projectile_id: int,
	player_id: int,
	distance: float,
	damage_tenths: int,
	_hit_id: int,
) -> void:
	_blasts.append([player_id, distance, damage_tenths])


func _on_projectile_ended(end: ProjectileMessages.End) -> void:
	super(end)
	if end.reason == ProjectileMessages.EndReason.FUSE and fired_ticks.has(end.projectile_id):
		_fuse_free = false
	if end.reason == ProjectileMessages.EndReason.PLAYER:
		_shot_ticks.append("explota:%d" % tick)


func _describe_end() -> String:
	if last_end == null:
		return "ninguno"
	return "motivo %d en %s" % [last_end.reason, last_end.position]
