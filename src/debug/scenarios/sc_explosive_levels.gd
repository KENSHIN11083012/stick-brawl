extends ExplosiveScenario
## Las armas explosivas en los niveles de verdad, con sus trampas vivas y sus cajas rompibles.
## La semilla dice el nivel: 1 a 5 = niveles 1 a 5. Los jugadores se quedan donde aparecen; todo
## lo lanza el host (ProjectileAuthority.host_launch).
##
##   Nivel 1 (cajas): un cohete contra una caja la rompe; una granada posada sobre otra caja cae
##   al suelo cuando un cohete rompe esa caja (y explota abajo, no en el aire); un propulsor
##   clavado en la tercera le quita un poco de aguante. Mismas cajas en todos los procesos.
##   Niveles 2 a 5 (sierra, laser, pinchos, lava): una tanda de cohetes, granadas y propulsores
##   por todo el nivel. Lo que se comprueba es que todos acaban y que no hay ningun error: los
##   proyectiles no tocan las trampas, y las trampas siguen a lo suyo.

const ROCKET: int = ContentDB.WEAPON_ROCKET_LAUNCHER
const GRENADE: int = ContentDB.WEAPON_GRENADE_LAUNCHER
const THRUSTER: int = ContentDB.WEAPON_THRUSTER
## Las cajas del nivel 1 (numero de trampa): encima de la plataforma alta, a la izquierda del
## suelo y a la derecha.
const CRATE_TOP: int = 1
const CRATE_LEFT: int = 2
const CRATE_RIGHT: int = 3
const CRATE_LEFT_AT: Vector2 = Vector2(-568.0, -32.0)
const CRATE_RIGHT_AT: Vector2 = Vector2(568.0, -32.0)
const CRATE_TOP_AT: Vector2 = Vector2(0.0, -352.0)
const CRATE_HALF: float = 32.0
const VOLLEY: int = 9

var _crates: CrateAuthority = null
var _grenade_id: int = 0
var _grenade_end: ProjectileMessages.End = null


func max_ticks() -> int:
	return 3000


func get_level_id() -> int:
	return clampi(seed_value, LevelLoader.LEVEL_01, LevelLoader.LEVEL_05)


func run_plan() -> void:
	_crates = main_node.get_traps().get_crates()
	metrics["level"] = MatchState.level_id
	expect(MatchState.level_id == get_level_id(), "se cargo el nivel %d" % MatchState.level_id)
	if get_level_id() == LevelLoader.LEVEL_01:
		await _plan_crates()
	else:
		await _plan_volley()


func record_plan() -> void:
	metrics["crates"] = "'%s'" % (_crates.describe() if _crates != null else "")
	metrics["crate_log"] = "'%s'" % (" ".join(_crates.state_log) if _crates != null else "")
	metrics["ends_seen"] = projectiles.ends_seen
	if is_host_side():
		metrics["crates_damaged"] = projectiles.crates_damaged

# --- Nivel 1: las cajas ---


func _plan_crates() -> void:
	var rocket: WeaponData = ContentDB.get_weapon(ROCKET)
	var grenade: WeaponData = ContentDB.get_weapon(GRENADE)
	var thruster: WeaponData = ContentDB.get_weapon(THRUSTER)
	var speed: float = rocket.projectile.speed
	await until_ms(1000)
	expect(
		_crates.get_crates().size() == 3,
		"el nivel 1 tiene %d cajas" % _crates.get_crates().size(),
	)
	expect(_crates.describe() == "1:20 2:20 3:20", "cajas al empezar: %s" % _crates.describe())
	# Un cohete contra la caja de la izquierda: explota en su cara y la rompe.
	if is_host_side():
		projectiles.host_launch(ROCKET, shooter_id, Vector2(-300.0, -32.0), Vector2(-speed, 0.0))
	await until_ms(1700)
	var face: float = CRATE_LEFT_AT.x + CRATE_HALF + rocket.projectile.radius
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.WORLD
		and absf(last_end.position.x - face) < 1.5,
		"el cohete no exploto en la cara de la caja (x = %.0f): %s" % [face, _describe_end()],
	)
	expect(_crates.get_crate(CRATE_LEFT).is_broken(), "el cohete no rompio la caja de la izquierda")
	expect(not _crates.get_crate(CRATE_LEFT).is_solid(), "la caja rota sigue siendo solida")
	expect(not _crates.get_crate(CRATE_RIGHT).is_broken(), "se rompio una caja que estaba lejos")
	# Una granada posada sobre la caja de la derecha; un cohete rompe la caja y la granada cae.
	if is_host_side():
		_grenade_id = projectiles.host_launch(
			GRENADE,
			shooter_id,
			CRATE_RIGHT_AT + Vector2(0.0, -90.0),
			Vector2.ZERO,
		)
	await until_ms(1700 + 750)
	var on_crate: float = CRATE_RIGHT_AT.y - CRATE_HALF - grenade.projectile.radius
	var resting: Vector2 = _find_grenade()
	expect(
		resting.is_finite() and absf(resting.y - on_crate) < 3.0,
		"la granada no esta posada sobre la caja (y = %.0f): %s" % [on_crate, resting],
	)
	if is_host_side():
		projectiles.host_launch(ROCKET, shooter_id, Vector2(300.0, -32.0), Vector2(speed, 0.0))
	await until_ms(1700 + 1500 + 600)
	expect(_crates.get_crate(CRATE_RIGHT).is_broken(), "el cohete no rompio la caja de la derecha")
	expect(
		_grenade_end != null and _grenade_end.reason == ProjectileMessages.EndReason.FUSE
		and _grenade_end.position.y > on_crate + 30.0,
		"la granada no cayo al romperse su caja: exploto en %s"
		% (_grenade_end.position if _grenade_end != null else Vector2.INF),
	)
	metrics["grenade_end_y"] = snappedf(_grenade_end.position.y, 0.1) if _grenade_end != null else 0.0
	# Un propulsor clavado en la caja de arriba: al explotar le quita un poco de aguante.
	if is_host_side():
		projectiles.host_launch(
			THRUSTER,
			shooter_id,
			CRATE_TOP_AT + Vector2(-200.0, 0.0),
			Vector2(thruster.projectile.speed, 0.0),
		)
	await until_ms(1700 + 2100 + 400 + thruster.projectile.get_push_ms() + 500)
	var left: int = TrapCrate.MAX_TOUGHNESS - roundi(thruster.projectile.crate_damage)
	expect(
		_crates.get_crate(CRATE_TOP).toughness == left,
		"la caja de arriba tiene %d de aguante (se esperaba %d)"
		% [_crates.get_crate(CRATE_TOP).toughness, left],
	)
	expect(_crates.describe() == "1:%d 2:0 3:0" % left, "cajas al acabar: %s" % _crates.describe())
	expect(_crates.state_log.size() == 3, "cambios de caja: %s" % " ".join(_crates.state_log))
	expect(commit_log.is_empty(), "alguna explosion le dio a un jugador: %s" % " ".join(commit_log))
	await until_ms(1700 + 2100 + 400 + thruster.projectile.get_push_ms() + 800)

# --- Niveles 2 a 5: una tanda por todo el nivel ---


func _plan_volley() -> void:
	var rocket_speed: float = ContentDB.get_weapon(ROCKET).projectile.speed
	var dart_speed: float = ContentDB.get_weapon(THRUSTER).projectile.speed
	await until_ms(1000)
	var level: Level = main_node.get_level()
	var bounds: Rect2 = level.get_bounds()
	var ends: int = projectiles.ends_seen
	if is_host_side():
		for index: int in 3:
			var part: float = (float(index) + 0.5) / 3.0
			# Cohetes en horizontal, a tres alturas, de un lado a otro.
			projectiles.host_launch(
				ROCKET,
				shooter_id,
				Vector2(bounds.position.x - 100.0, bounds.position.y + bounds.size.y * part - 20.0),
				Vector2(rocket_speed, 0.0),
			)
			# Granadas soltadas desde arriba en tres sitios.
			projectiles.host_launch(
				GRENADE,
				shooter_id,
				Vector2(bounds.position.x + bounds.size.x * part, bounds.position.y - 200.0),
				Vector2(60.0 * (index - 1), 0.0),
			)
			# Propulsores en diagonal hacia abajo.
			projectiles.host_launch(
				THRUSTER,
				shooter_id,
				Vector2(bounds.position.x + bounds.size.x * part, bounds.position.y - 150.0),
				Vector2(side * 0.5, 1.0).normalized() * dart_speed,
			)
	await until_ms(1000 + 3600)
	expect(
		projectiles.ends_seen == ends + VOLLEY,
		"acabaron %d proyectiles de %d" % [projectiles.ends_seen - ends, VOLLEY],
	)
	expect(projectiles.fired_seen == VOLLEY, "salieron %d proyectiles" % projectiles.fired_seen)
	metrics["volley_explosions"] = projectiles.explosions_seen
	metrics["trap_count"] = main_node.get_traps().get_traps().size()
	expect(main_node.get_traps().get_traps().size() > 0, "el nivel no tiene trampas")

# --- Ayudas ---


## Donde se dibuja la granada posada (Vector2.INF si ya no existe).
func _find_grenade() -> Vector2:
	for projectile_id: int in projectiles.get_projectile_ids():
		if _is_grenade(projectile_id):
			return projectiles.get_drawn_position(projectile_id)
	return Vector2.INF


func _is_grenade(projectile_id: int) -> bool:
	for entry: String in projectiles.fired_log:
		if entry.begins_with("%d:%d:" % [projectile_id, GRENADE]):
			return true
	return false


func _on_projectile_ended(end: ProjectileMessages.End) -> void:
	if end.kind == GRENADE:
		_grenade_end = end
	super(end)


func _describe_end() -> String:
	if last_end == null:
		return "ninguno"
	return "motivo %d en %s" % [last_end.reason, last_end.position]
