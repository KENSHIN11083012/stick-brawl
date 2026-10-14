extends ExplosiveScenario
## El lanzagranadas, por el camino de verdad (ver ExplosiveScenario). El mismo guion corre en local,
## en red 1+1 y con mala red: todos los procesos deben acabar con el mismo %, la misma municion y
## los mismos registros de disparos, rebotes, explosiones y golpes.
##
## Pasos (todo por la hora de red desde el inicio de la ronda; antes de cada uno el host pone el %
## a cero):
##   G1 una granada a ras de suelo: rebota (al menos dos veces, la primera en el suelo) y explota al
##      acabar la mecha, 1500 ms despues de salir: 180 +- 2 ticks en el host
##   G2 una granada contra la victima: la atraviesa (pasa a menos de 30 px de su cadera), sigue
##      rebotando y explota por la mecha, lejos: no le hace nada
##   G3 una granada soltada por el host junto a la victima: bota en el sitio y le hace el dano que
##      toca a esa distancia
##   G4 rebote en una pared (vuelve); cae sobre una plataforma atravesable y se queda en ella;
##      desde abajo la cruza y, al volver a caer, se posa encima
##   G5 hacia arriba: le explota encima al tirador (golpe sin atacante)
##   G6 las dos que quedan, al aire; despues, clic en seco y una peticion sin municion

const GRENADE: int = ContentDB.WEAPON_GRENADE_LAUNCHER
const PREP_MS: int = 1300
const FUSE_MS: int = 1500
const FUSE_TICKS: int = 180
const FUSE_TOLERANCE_TICKS: int = 2
## Lo que se espera a una granada: lo que tarda en verse al rival, la mecha y el golpe.
const FLIGHT_MS: int = SEEN_WAIT_MS + FUSE_MS + 700
const STEP_MS: int = 1500
const DISTANCE_SLACK: float = 6.0
const DROP_OFFSET: Vector2 = Vector2(60.0, -150.0)
const THROUGH_MAX_PX: float = 30.0
## Lo mas que puede apartarse lo dibujado de la trayectoria anunciada, a la misma hora de red (px):
## lo que recorre una granada en un tick y un poco mas.
const PATH_MAX_PX: float = 16.0
const WALL_X: float = 150.0

var _blasts: Array[Array] = []
var _wall: StaticBody2D = null
var _fuse_ticks: PackedInt32Array = PackedInt32Array()
var _shot_ticks: PackedStringArray = PackedStringArray()
var _closest: float = INF
var _tracking: int = 0
## Granadas disparadas con el arma (las demas las suelta el host a proposito).
var _weapon_shots: Dictionary[int, bool] = { }


func max_ticks() -> int:
	return 9000


func setup() -> void:
	super()
	if projectiles != null:
		projectiles.explosion_reached.connect(_on_explosion_reached)


func step(p_tick: int) -> void:
	if _tracking != 0 and projectiles.has_projectile(_tracking):
		_closest = minf(
			_closest,
			projectiles
			.get_drawn_position(_tracking)
			.distance_to(spawner.get_player_center(victim_id)),
		)
	super(p_tick)


func run_plan() -> void:
	var at_ms: int = await _step_fuse(1000)
	at_ms = await _step_through(at_ms)
	at_ms = await _step_drop(at_ms)
	at_ms = await _step_world(at_ms)
	at_ms = await _step_self(at_ms)
	at_ms = await _step_empty(at_ms)
	await until_ms(at_ms + 300)


func record_plan() -> void:
	var grenade: WeaponData = ContentDB.get_weapon(GRENADE)
	metrics["shot_ticks"] = " ".join(_shot_ticks)
	metrics["fuse_ticks_seen"] = " ".join(_to_strings(_fuse_ticks))
	metrics["dry_clicks"] = weapons.dry_clicks
	expect(
		" ".join(ammo_log) == "4 3 2 1 0",
		"municion tras cada granada: '%s' (se esperaba '4 3 2 1 0')" % " ".join(ammo_log),
	)
	expect(_fuse_ticks.size() == grenade.ammo, "se midieron %d mechas" % _fuse_ticks.size())
	if is_host_side():
		for ticks: int in _fuse_ticks:
			expect(
				absi(ticks - FUSE_TICKS) <= FUSE_TOLERANCE_TICKS,
				"una granada exploto a los %d ticks (se esperaba %d +- %d)"
				% [ticks, FUSE_TICKS, FUSE_TOLERANCE_TICKS],
			)
	# Todas acaban por la mecha, justo 1500 ms despues de salir (lo dice el host en el evento).
	for entry: String in projectiles.end_log:
		var fields: PackedStringArray = entry.split(":")
		expect(
			fields.size() == 5 and int(fields[1]) == ProjectileMessages.EndReason.FUSE
			and int(fields[4]) == FUSE_MS,
			"un final que no es la mecha a los %d ms: %s" % [FUSE_MS, entry],
		)
	for source: int in hit_sources:
		expect(source == Protocol.HitSource.EXPLOSION, "un golpe de origen %d" % source)
	expect(
		projectiles.predictions_corrected == 0,
		"%d rebotes calculados aqui no coincidian con los del host (hasta %.2f px, %d ms)"
		% [
			projectiles.predictions_corrected,
			projectiles.prediction_error_max_px,
			projectiles.prediction_error_max_ms,
		],
	)
	expect(
		projectiles.get_path_error_max() <= PATH_MAX_PX,
		"una granada se dibujo a %.1f px de su trayectoria (maximo %.0f): %s"
		% [projectiles.get_path_error_max(), PATH_MAX_PX, projectiles.describe_path_error()],
	)
	if owns(shooter_id):
		expect(weapons.dry_clicks == 1, "%d clics en seco" % weapons.dry_clicks)
		expect(
			projectiles.launches_requested == grenade.ammo,
			"el tirador pidio %d disparos" % projectiles.launches_requested,
		)

# --- G1: rebota y explota al acabar la mecha ---


func _step_fuse(from_ms: int) -> int:
	var grenade: WeaponData = ContentDB.get_weapon(GRENADE)
	await until_ms(from_ms)
	host_remove_all()
	place_pair()
	await give_weapon_to(shooter_id, from_ms + 300, GRENADE)
	var weapon_id: int = last_weapon_id
	expect(weapons.get_holder(weapon_id) == shooter_id, "G1: el tirador no tiene el lanzagranadas")
	expect(weapons.get_ammo(weapon_id) == grenade.ammo, "G1: no trae %d granadas" % grenade.ammo)
	expect(grenade.ammo == 5, "G1: el plan dice 5 granadas")
	expect(grenade.projectile.fuse_ticks == FUSE_TICKS, "G1: el plan dice una mecha de 180 ticks")
	expect(
		weapons.get_held_view(shooter_id) != null,
		"G1: no se dibuja el lanzagranadas en la mano",
	)
	# La victima, detras del tirador y lejos: la granada va hacia el otro lado.
	var at_ms: int = await _prepare(
		from_ms + 300 + GIVE_WINDOW_MS + 200,
		shooter_base(),
		Vector2(-side * 400.0, FLOOR_HIP_Y),
	)
	var commits: int = commit_log.size()
	var bounces: int = projectiles.bounces_seen
	aim(shooter_id, Vector2(side, 0.15).normalized())
	await until_ms(at_ms)
	_shot_ticks.append("suelo:%d" % tick)
	shoot(Vector2(side, 0.15).normalized())
	await until_ms(at_ms + FLIGHT_MS)
	expect(projectiles.fired_seen == 1, "G1: se vieron %d disparos" % projectiles.fired_seen)
	expect(weapons.get_ammo(weapon_id) == 4, "G1: quedan %d granadas" % weapons.get_ammo(weapon_id))
	expect(
		projectiles.bounces_seen >= bounces + 2,
		"G1: la granada reboto %d veces (minimo 2)" % (projectiles.bounces_seen - bounces),
	)
	var first: PackedStringArray = _get_bounce(bounces)
	expect(
		first.size() == 5 and absf(float(first[3]) + grenade.projectile.radius) < 1.0,
		"G1: el primer rebote no fue en el suelo: %s" % ":".join(first),
	)
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.FUSE,
		"G1: la granada no exploto por la mecha (%s)" % _describe_end(),
	)
	expect(commit_log.size() == commits, "G1: la granada, lejos de todos, le dio a alguien")
	metrics["first_shot_bounces"] = projectiles.bounces_seen - bounces
	return at_ms + FLIGHT_MS + 200

# --- G2: atraviesa a la victima ---


func _step_through(from_ms: int) -> int:
	var shooter_at: Vector2 = Vector2(-side * 450.0, FLOOR_HIP_Y)
	var victim_at: Vector2 = Vector2(-side * 150.0, FLOOR_HIP_Y)
	var at_ms: int = await _prepare(from_ms, shooter_at, victim_at)
	var commits: int = commit_log.size()
	var ends: int = projectiles.ends_seen
	aim(shooter_id, Vector2(side, 0.0))
	_closest = INF
	if owns(shooter_id):
		await until_seen("G2", victim_id, victim_at, at_ms)
		_shot_ticks.append("atraviesa:%d" % tick)
		# Algo por encima del pecho: en lo que tarda en llegar, cae hasta su cintura.
		shoot_at(spawner.get_player_center(victim_id) + CHEST_OFFSET + Vector2(0.0, -40.0))
	await until_ms(at_ms + FLIGHT_MS)
	_tracking = 0
	expect(projectiles.ends_seen == ends + 1, "G2: la granada no acabo")
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.FUSE,
		"G2: la granada no exploto por la mecha (%s)" % _describe_end(),
	)
	expect(
		_closest <= THROUGH_MAX_PX,
		"G2: la granada paso a %.1f px de la cadera de la victima (maximo %.0f)"
		% [_closest, THROUGH_MAX_PX],
	)
	expect(commit_log.size() == commits, "G2: la granada le dio a alguien al pasar")
	expect_percent("G2: la victima, atravesada", victim_id, 0)
	metrics["through_closest_px"] = snappedf(_closest, 0.1)
	return at_ms + FLIGHT_MS + 200

# --- G3: el dano segun la distancia ---


func _step_drop(from_ms: int) -> int:
	var grenade: WeaponData = ContentDB.get_weapon(GRENADE)
	var radius: float = grenade.projectile.radius
	var at_ms: int = await _prepare(from_ms, shooter_base(), victim_base())
	var commits: int = commit_log.size()
	var bounces: int = projectiles.bounces_seen
	if is_host_side():
		await until_seen("G3", victim_id, victim_base(), at_ms)
		projectiles.host_launch(
			GRENADE,
			shooter_id,
			spawner.get_player_center(victim_id) + Vector2(-side * DROP_OFFSET.x, DROP_OFFSET.y),
			Vector2.ZERO,
		)
	await until_ms(at_ms + FLIGHT_MS)
	# Queda en el suelo, a DROP_OFFSET.x px en horizontal de la cadera de la victima (hacia el
	# tirador: al otro lado tiene encima una plataforma).
	var expected: float = Vector2(DROP_OFFSET.x, FLOOR_HIP_Y + radius).length()
	expect(
		commit_log.size() == commits + 1,
		"G3: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	expect_last_commit("G3", shooter_id, victim_id, "HIT")
	expect_percent_between(
		"G3: granada a %.0f px" % expected,
		victim_id,
		blast_tenths(GRENADE, expected + DISTANCE_SLACK),
		blast_tenths(GRENADE, expected - DISTANCE_SLACK),
	)
	expect_percent("G3: el tirador, a 300 px", shooter_id, 0)
	_check_blast("G3", victim_id, expected, DISTANCE_SLACK)
	expect(
		projectiles.bounces_seen >= bounces + 2,
		"G3: la granada soltada boto %d veces" % (projectiles.bounces_seen - bounces),
	)
	expect(
		last_end != null and absf(last_end.position.y + radius) < 1.0,
		"G3: la granada no exploto posada en el suelo (%s)" % _describe_end(),
	)
	metrics["drop_percent"] = "%.1f" % MatchState.get_percent(victim_id)
	return at_ms + FLIGHT_MS + STEP_MS

# --- G4: paredes y plataformas atravesables ---


func _step_world(from_ms: int) -> int:
	var grenade: WeaponData = ContentDB.get_weapon(GRENADE)
	var radius: float = grenade.projectile.radius
	var at_ms: int = await _prepare(
		from_ms,
		Vector2(-side * 450.0, FLOOR_HIP_Y),
		Vector2(-side * 300.0, FLOOR_HIP_Y),
	)
	var commits: int = commit_log.size()
	# Contra una pared: vuelve.
	_wall = add_static_box(Rect2(side * WALL_X - 10.0, -300.0, 20.0, 300.0))
	var bounces: int = projectiles.bounces_seen
	await until_ms(at_ms)
	if is_host_side():
		projectiles.host_launch(
			GRENADE,
			shooter_id,
			Vector2(side * 30.0, -150.0),
			Vector2(side * 500.0, 0.0),
		)
	await until_ms(at_ms + FUSE_MS + 500)
	var face: float = side * (WALL_X - 10.0 - radius)
	var first: PackedStringArray = _get_bounce(bounces)
	expect(
		first.size() == 5 and absf(float(first[2]) - face) < 1.5,
		"G4: el primer rebote no fue en la cara de la pared (x = %.0f): %s"
		% [face, ":".join(first)],
	)
	expect(
		last_end != null and last_end.position.x * side < face * side - 20.0,
		"G4: la granada no volvio de la pared (%s)" % _describe_end(),
	)
	_wall.queue_free()
	_wall = null
	# Soltada sobre una plataforma atravesable: se posa en ella.
	bounces = projectiles.bounces_seen
	var top: float = -160.0 - radius
	if is_host_side():
		projectiles.host_launch(GRENADE, shooter_id, Vector2(side * 330.0, -400.0), Vector2.ZERO)
	await until_ms(at_ms + 2 * FUSE_MS + 1000)
	first = _get_bounce(bounces)
	expect(
		first.size() == 5 and absf(float(first[3]) - top) < 1.0,
		"G4: no cayo sobre la plataforma (y = %.0f): %s" % [top, ":".join(first)],
	)
	expect(
		last_end != null and last_end.position.y <= top + 1.0
		and absf(last_end.position.x - side * 330.0) < 1.0,
		"G4: no exploto sobre la plataforma (%s)" % _describe_end(),
	)
	# Desde debajo de la plataforma, hacia arriba: la cruza y, al caer, se posa encima.
	bounces = projectiles.bounces_seen
	if is_host_side():
		projectiles.host_launch(
			GRENADE,
			shooter_id,
			Vector2(side * 330.0, -60.0),
			Vector2(0.0, -700.0),
		)
	await until_ms(at_ms + 3 * FUSE_MS + 1500)
	first = _get_bounce(bounces)
	expect(
		first.size() == 5 and absf(float(first[3]) - top) < 1.0,
		"G4: lanzada desde abajo, su primer rebote no fue encima de la plataforma: %s"
		% ":".join(first),
	)
	expect(commit_log.size() == commits, "G4: una granada lejana le dio a alguien")
	return at_ms + 3 * FUSE_MS + 1700

# --- G5: el que dispara tambien recibe ---


func _step_self(from_ms: int) -> int:
	var at_ms: int = await _prepare(from_ms, shooter_base(), Vector2(-side * 450.0, FLOOR_HIP_Y))
	var commits: int = commit_log.size()
	aim(shooter_id, Vector2.UP)
	await until_ms(at_ms)
	_shot_ticks.append("arriba:%d" % tick)
	shoot(Vector2.UP)
	await until_ms(at_ms + FLIGHT_MS)
	expect(
		commit_log.size() == commits + 1,
		"G5: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	expect_last_commit("G5", -1, shooter_id, "HIT")
	expect(
		MatchState.get_percent_tenths(shooter_id) >= blast_tenths(GRENADE, 150.0),
		"G5: el tirador solo recibio %.1f %% de su granada" % MatchState.get_percent(shooter_id),
	)
	expect_percent("G5: la victima, lejos", victim_id, 0)
	metrics["self_percent"] = "%.1f" % MatchState.get_percent(shooter_id)
	return at_ms + FLIGHT_MS + STEP_MS

# --- G6: las que quedan, y sin municion ---


func _step_empty(from_ms: int) -> int:
	var grenade: WeaponData = ContentDB.get_weapon(GRENADE)
	var at_ms: int = await _prepare(from_ms, shooter_base(), Vector2(-side * 450.0, FLOOR_HIP_Y))
	var weapon_id: int = weapons.get_held_weapon_id(shooter_id)
	var commits: int = commit_log.size()
	var up: Vector2 = Vector2(side * 0.3, -0.95).normalized()
	aim(shooter_id, up)
	await until_ms(at_ms)
	shoot(up)
	await until_ms(at_ms + 800)
	shoot(up)
	await until_ms(at_ms + 800 + FLIGHT_MS)
	expect(ammo_log.size() == grenade.ammo, "G6: se vieron %d disparos del arma" % ammo_log.size())
	expect(weapons.get_ammo(weapon_id) == 0, "G6: quedan %d granadas" % weapons.get_ammo(weapon_id))
	expect(commit_log.size() == commits, "G6: una granada al aire le dio a alguien")
	var fired: int = projectiles.fired_seen
	shoot(up)
	if owns(shooter_id):
		forge_launch(
			"sin municion",
			make_launch(shooter_id, weapon_id, 902),
			WeaponAuthority.Discard.NO_AMMO,
		)
	else:
		expected_discards[WeaponAuthority.Discard.NO_AMMO] = 1
	await until_ms(at_ms + 800 + FLIGHT_MS + 600)
	expect(projectiles.fired_seen == fired, "G6: salio una granada sin municion")
	return at_ms + 800 + FLIGHT_MS + 800

# --- Ayudas ---


## Prepara un paso: % a cero y cada uno en su sitio. Devuelve la hora a la que ya se puede actuar.
func _prepare(from_ms: int, shooter_at: Vector2, victim_at: Vector2) -> int:
	await until_ms(from_ms)
	host_reset_percents()
	park_others()
	place(shooter_id, shooter_at)
	place(victim_id, victim_at)
	aim(shooter_id, Vector2.ZERO)
	return from_ms + PREP_MS + settle_ms


## El rebote numero `index` (desde 0) de los anunciados, troceado: proyectil, indice, x, y, ms.
func _get_bounce(index: int) -> PackedStringArray:
	if index >= projectiles.bounce_log.size():
		return PackedStringArray()
	return projectiles.bounce_log[index].split(":")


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
		tenths == blast_tenths(GRENADE, measured),
		"%s: %d decimas a %.1f px (la cuenta da %d)"
		% [moment, tenths, measured, blast_tenths(GRENADE, measured)],
	)


func _to_strings(values: PackedInt32Array) -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for value: int in values:
		texts.append(str(value))
	return texts


func _on_explosion_reached(
	_projectile_id: int,
	player_id: int,
	distance: float,
	damage_tenths: int,
	_hit_id: int,
) -> void:
	_blasts.append([player_id, distance, damage_tenths])


func _on_projectile_fired(fired: ProjectileMessages.Fired) -> void:
	super(fired)
	if fired.weapon_id != WeaponMessages.NO_WEAPON:
		_tracking = fired.projectile_id
		_weapon_shots[fired.projectile_id] = true


func _on_projectile_ended(end: ProjectileMessages.End) -> void:
	# Solo las disparadas con el arma: ticks de este proceso entre que la vio salir y explotar.
	if fired_ticks.has(end.projectile_id) and _weapon_shots.has(end.projectile_id):
		_fuse_ticks.append(tick - fired_ticks[end.projectile_id])
	if end.projectile_id == _tracking:
		_shot_ticks.append("explota:%d" % tick)
	super(end)


func _describe_end() -> String:
	if last_end == null:
		return "ninguno"
	return "motivo %d en %s" % [last_end.reason, last_end.position]
