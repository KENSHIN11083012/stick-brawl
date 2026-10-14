extends ExplosiveScenario
## Lo que se cruza entre los tres tramos de armas (explosivas, armas de fuego de la segunda tanda y
## director), que nadie habia probado junto. No se espera ninguna interaccion nueva: solo que cada
## cosa siga a lo suyo sin errores ni estados rotos. Partida local con tres jugadores (KB1, KB2 y un
## mando), en el nivel de prueba. Semilla par: todo espejado.
##
##   X1 el laser (empuja armas sueltas: WEAPON_DROPPED sin dueno) dispara a una pistola suelta y a una granada
##      posada: la pistola sale despedida y se vuelve a posar; la granada no se entera y explota a su
##      hora donde estaba
##   X2 el Bouncer (bala que rebota) dispara a traves de un cohete lento en vuelo: el cohete sigue y
##      explota por su mecha donde le toca
##   X3 un cohete explota junto a una pistola posada: la pistola no se mueve (las explosiones no
##      empujan armas sueltas)
##   X4 un dardo del propulsor pasa por una pistola posada (hacia el centro del nivel): no se le pega;
##      sigue y se pega al suelo

const ROCKET: int = ContentDB.WEAPON_ROCKET_LAUNCHER
const GRENADE: int = ContentDB.WEAPON_GRENADE_LAUNCHER
const THRUSTER: int = ContentDB.WEAPON_THRUSTER
const LASER: int = ContentDB.WEAPON_LASER
const BOUNCER: int = ContentDB.WEAPON_BOUNCER
const PISTOL_X: float = 100.0
const GRENADE_X: float = 170.0
const SLOW_ROCKET_SPEED: float = 200.0
## La victima, lejos de todo lo que explota.
const VICTIM_AWAY_X: float = 420.0
const NO_HOLDER: int = WeaponAuthority.NO_PLAYER

var _pistol_id: int = 0
var _grenade_id: int = 0
var _rocket_id: int = 0
var _ends: Dictionary[int, ProjectileMessages.End] = { }
var _observed: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6000


func run_plan() -> void:
	var at_ms: int = await _step_laser(1000)
	at_ms = await _step_bouncer(at_ms)
	at_ms = await _step_blast_near_weapon(at_ms)
	at_ms = await _step_dart_through_weapon(at_ms)
	await until_ms(at_ms + 300)


func record_plan() -> void:
	metrics["observed"] = " | ".join(_observed)
	metrics["objects_pushed"] = weapons.objects_pushed
	expect(weapons.ignored_events == 0, "%d eventos de armas no valian" % weapons.ignored_events)

# --- X1: laser contra una pistola suelta y una granada posada ---


func _step_laser(from_ms: int) -> int:
	var grenade: WeaponData = ContentDB.get_weapon(GRENADE)
	await until_ms(from_ms)
	host_remove_all()
	_park()
	if is_host_side():
		_pistol_id = weapons.host_spawn_weapon(
			ContentDB.WEAPON_PISTOL,
			Vector2(side * PISTOL_X, DROP_Y),
		)
	await give_weapon_to(shooter_id, from_ms + 300, LASER)
	expect(weapons.get_holder(last_weapon_id) == shooter_id, "X1: el tirador no tiene el laser")
	if not is_host_side():
		_pistol_id = _find_loose(ContentDB.WEAPON_PISTOL)
	var at_ms: int = from_ms + 300 + GIVE_WINDOW_MS + 600
	await until_ms(at_ms)
	var rest_before: WeaponMessages.Rest = weapons.get_rest(_pistol_id)
	expect(rest_before != null, "X1: la pistola no llego a posarse")
	if is_host_side():
		_grenade_id = projectiles.host_launch(
			GRENADE,
			victim_id,
			Vector2(side * GRENADE_X, -40.0),
			Vector2.ZERO,
		)
	await until_ms(at_ms + 700)
	var resting: Vector2 = projectiles.get_drawn_position(_find_projectile(GRENADE))
	# Un disparo a la granada posada y otro a la pistola.
	if owns(shooter_id):
		shoot_at(resting)
	await until_ms(at_ms + 900)
	if owns(shooter_id) and rest_before != null:
		shoot_at(rest_before.position)
	await until_ms(at_ms + 700 + grenade.projectile.get_fuse_ms() + 500)
	if is_host_side():
		expect(weapons.objects_pushed >= 1, "X1: el laser no empujo la pistola")
	var end: ProjectileMessages.End = _end_of_kind(GRENADE)
	expect(
		end != null and end.reason == ProjectileMessages.EndReason.FUSE
		and resting.is_finite() and end.position.distance_to(resting) < 2.0,
		"X1: la granada posada no exploto en su sitio: posada en %s, explosion %s"
		% [resting, end.position if end != null else Vector2.INF],
	)
	var rest_after: WeaponMessages.Rest = weapons.get_rest(_pistol_id)
	var moved: float = (
		rest_after.position.distance_to(rest_before.position)
		if rest_after != null and rest_before != null
		else -1.0
	)
	expect(
		weapons.get_weapon_state(_pistol_id) == WeaponAuthority.WeaponState.LOOSE,
		"X1: la pistola empujada no sigue suelta",
	)
	_observed.append(
		"laser: la granada posada no se mueve y explota a 1500 ms; la pistola se va %.0f px y %s"
		% [moved, "se vuelve a posar" if rest_after != null else "aun no se ha posado"]
	)
	metrics["pistol_pushed_px"] = snappedf(moved, 0.1)
	return at_ms + 700 + grenade.projectile.get_fuse_ms() + 700

# --- X2: el Bouncer contra un cohete en vuelo ---


func _step_bouncer(from_ms: int) -> int:
	await until_ms(from_ms)
	if is_host_side():
		weapons.host_remove_weapon(weapons.get_held_weapon_id(shooter_id))
	_park()
	await give_weapon_to(shooter_id, from_ms + 300, BOUNCER)
	expect(weapons.get_holder(last_weapon_id) == shooter_id, "X2: el tirador no tiene el Bouncer")
	var at_ms: int = from_ms + 300 + GIVE_WINDOW_MS + 400
	await until_ms(at_ms)
	aim(shooter_id, Vector2(side, 0.0))
	await until_ms(at_ms + 400)
	var shots: int = weapons.shots_seen
	if is_host_side():
		var muzzle: Vector2 = weapons.get_shot_origin(shooter_id, Vector2(side, 0.0))
		_rocket_id = projectiles.host_launch(
			ROCKET,
			victim_id,
			Vector2(muzzle.x + side * 120.0, muzzle.y),
			Vector2(side * SLOW_ROCKET_SPEED, 0.0),
		)
	await until_ms(at_ms + 600)
	shoot(Vector2(side, 0.0))
	await until_ms(at_ms + 900)
	shoot(Vector2(side, 0.0))
	await until_ms(at_ms + 1200)
	expect(weapons.shots_seen == shots + 2, "X2: salieron %d balas" % (weapons.shots_seen - shots))
	expect(
		projectiles.get_projectile_count() == 1,
		"X2: el cohete no sigue volando tras las balas (%d proyectiles)"
		% projectiles.get_projectile_count(),
	)
	var fuse_ms: int = ContentDB.get_weapon(ROCKET).projectile.get_fuse_ms()
	await until_ms(at_ms + 400 + fuse_ms + 600)
	var end: ProjectileMessages.End = _end_of_kind(ROCKET)
	expect(
		end != null and end.reason == ProjectileMessages.EndReason.FUSE,
		"X2: el cohete no acabo por su mecha (%s)" % _describe(end),
	)
	_observed.append(
		"bouncer: las balas atraviesan el cohete en vuelo, que sigue y explota por su mecha"
	)
	return at_ms + 400 + fuse_ms + 800

# --- X3: una explosion junto a una pistola posada ---


func _step_blast_near_weapon(from_ms: int) -> int:
	await until_ms(from_ms)
	_park()
	var rest_before: WeaponMessages.Rest = weapons.get_rest(_pistol_id)
	expect(rest_before != null, "X3: la pistola no esta posada")
	var commits: int = commit_log.size()
	if is_host_side() and rest_before != null:
		projectiles.host_explode_at(ROCKET, victim_id, rest_before.position + Vector2(0.0, -10.0))
	await until_ms(from_ms + 900)
	var rest_after: WeaponMessages.Rest = weapons.get_rest(_pistol_id)
	expect(
		rest_after != null and rest_before != null
		and rest_after.position.is_equal_approx(rest_before.position),
		"X3: la pistola se movio con la explosion",
	)
	expect(commit_log.size() == commits, "X3: la explosion le dio a alguien")
	_observed.append("explosion: la pistola posada al lado no se mueve")
	return from_ms + 1100

# --- X4: un dardo del propulsor a traves de una pistola posada ---


func _step_dart_through_weapon(from_ms: int) -> int:
	var thruster: WeaponData = ContentDB.get_weapon(THRUSTER)
	await until_ms(from_ms)
	_park()
	var rest: WeaponMessages.Rest = weapons.get_rest(_pistol_id)
	var stuck_before: int = projectiles.stuck_seen
	if is_host_side() and rest != null:
		projectiles.host_launch(
			THRUSTER,
			victim_id,
			rest.position + Vector2(side * 80.0, -2.0),
			Vector2(-side * thruster.projectile.speed, 0.0),
		)
	await until_ms(from_ms + 600)
	expect(projectiles.stuck_seen == stuck_before + 1, "X4: el dardo no se pego a nada")
	var entry: String = projectiles.stuck_log[-1] if not projectiles.stuck_log.is_empty() else ""
	expect(entry.contains(":P-1:"), "X4: el dardo no se pego al mundo: %s" % entry)
	await until_ms(from_ms + 600 + thruster.projectile.get_push_ms() + 400)
	var end: ProjectileMessages.End = _end_of_kind(THRUSTER)
	expect(
		end != null and rest != null and (end.position.x - rest.position.x) * side < -20.0,
		"X4: el dardo no paso de largo la pistola (%s)" % _describe(end),
	)
	var after: WeaponMessages.Rest = weapons.get_rest(_pistol_id)
	expect(
		after != null and rest != null and after.position.is_equal_approx(rest.position),
		"X4: la pistola se movio con el dardo",
	)
	_observed.append("propulsor: el dardo atraviesa la pistola posada y se pega al suelo de detras")
	return from_ms + 600 + thruster.projectile.get_push_ms() + 600

# --- Ayudas ---


## El tirador en su sitio y los demas lejos de todo lo que explota.
func _park() -> void:
	park_others()
	place(shooter_id, shooter_base())
	place(victim_id, Vector2(-side * VICTIM_AWAY_X, FLOOR_HIP_Y))


func _find_loose(kind: int) -> int:
	for weapon_id: int in weapons.get_weapon_ids():
		var data: WeaponData = weapons.get_weapon_data(weapon_id)
		if data != null and data.id == kind and weapons.get_holder(weapon_id) == NO_HOLDER:
			return weapon_id
	return 0


func _find_projectile(kind: int) -> int:
	for projectile_id: int in projectiles.get_projectile_ids():
		for entry: String in projectiles.fired_log:
			if entry.begins_with("%d:%d:" % [projectile_id, kind]):
				return projectile_id
	return 0


func _end_of_kind(kind: int) -> ProjectileMessages.End:
	var found: ProjectileMessages.End = null
	for projectile_id: int in _ends:
		if _ends[projectile_id].kind == kind:
			found = _ends[projectile_id]
	return found


func _on_projectile_ended(end: ProjectileMessages.End) -> void:
	_ends[end.projectile_id] = end
	super(end)


func _describe(end: ProjectileMessages.End) -> String:
	if end == null:
		return "ninguno"
	return "motivo %d en %s" % [end.reason, end.position]
