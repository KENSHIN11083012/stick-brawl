extends ExplosiveScenario
## El propulsor, por el camino de verdad (ver ExplosiveScenario). El mismo guion corre en local, en
## red 1+1 y con mala red: todos los procesos deben acabar con el mismo %, las mismas vidas, la
## misma municion y los mismos registros de disparos, pegados, explosiones y golpes.
##
## Pasos (todo por la hora de red desde el inicio de la ronda; antes de cada uno el host pone el %
## a cero):
##   T1 un propulsor a la victima: se le pega (sin dano), la arrastra hacia donde iba (100 px o
##      mas, sin sacarla del nivel) y explota a su hora: 2 %
##   T2 al suelo: se queda pegado al mundo y explota ahi a su hora, sin dar a nadie
##   T3 dos desde debajo de una plataforma atravesable, hacia arriba: la cruzan, se pegan a la
##      victima que esta encima y entre los dos la levantan (150 px o mas)
##   T4 cuatro seguidos a la victima, hacia fuera: se suman y la sacan del nivel; pierde una vida y
##      los propulsores desaparecen con ella, sin explotar. Su proceso la sujeta en su sitio hasta que
##      ve los cuatro pegados (con plazo): suelta, con tres empujando, se va tan deprisa como vuela el
##      cuarto, y que la alcance o no depende de unos pocos ms de red (1 tick tarde la alcanza ya
##      fuera del suelo; 2 ticks tarde, nunca)
##
## Argumentos:
##   --late=<ticks>   (prueba de regresion, en red) en T4 el proceso del tirador saca el ultimo propulsor
##                    ese numero de ticks despues de cuando lo dejaria la cadencia (como si su peticion
##                    llegara tarde al host)

const THRUSTER: int = ContentDB.WEAPON_THRUSTER
const PREP_MS: int = 1300
const STEP_MS: int = 1500
## Lo que sube como poco la victima con un propulsor clavado por debajo (px).
const LIFT_MIN_RISE: float = 150.0
## Lo que arrastra como poco un solo propulsor a una victima que no se resiste (px).
const PUSH_MIN: float = 100.0
## T1: el tirador fuera y la victima hacia el centro, para que la arrastre hacia el centro.
const ONE_SHOOTER_X: float = 450.0
const ONE_VICTIM_X: float = 150.0
const LIFT_EXTRA: float = 30.0
const LIFT_THRUSTERS: int = 2
## T4: la victima cerca del borde (a 150 px) y el tirador a 300 px de ella, hacia el centro.
const STACK_VICTIM_X: float = 450.0
const STACK_SHOOTER_X: float = 150.0
const STACK: int = 4
## T4: lo mas que su proceso sujeta a la victima esperando a ver los cuatro pegados (ms desde que se
## puede disparar): el cuarto sale ~350 ms despues del primero y vuela ~230 ms, mas la red.
const STACK_HOLD_MS: int = SEEN_WAIT_MS + 1000
const PLATFORM_AT: Vector2 = Vector2(330.0, -216.0)
## Donde acaba el suelo del nivel de prueba (x, a cada lado).
const FLOOR_EDGE_X: float = 600.0

var _shot_ticks: PackedStringArray = PackedStringArray()
var _push_one: float = 0.0
var _lift_rise: float = 0.0
var _stack_push: float = 0.0
## T4: si se esta midiendo la tanda; hora de red del primer disparo; de cada disparo, ms desde el
## primero; de cada pegado, "ms desde el primero@x de donde se pego"; y ms desde el primero hasta
## que la victima paso el borde del suelo y hasta que perdio la vida (-1 = no paso).
var _stacking: bool = false
var _stack_first_ms: int = -1
var _stack_fired: PackedStringArray = PackedStringArray()
var _stack_stuck: PackedStringArray = PackedStringArray()
var _stack_edge_ms: int = -1
var _stack_ko_ms: int = -1


func max_ticks() -> int:
	return 7200


func run_plan() -> void:
	var at_ms: int = await _step_one(1000)
	at_ms = await _step_floor(at_ms)
	at_ms = await _step_lift(at_ms)
	at_ms = await _step_stack(at_ms)
	await until_ms(at_ms + 300)


func record_plan() -> void:
	var thruster: WeaponData = ContentDB.get_weapon(THRUSTER)
	metrics["shot_ticks"] = " ".join(_shot_ticks)
	metrics["push_one_px"] = snappedf(_push_one, 0.1)
	metrics["lift_rise_px"] = snappedf(_lift_rise, 0.1)
	metrics["stack_push_px"] = snappedf(_stack_push, 0.1)
	metrics["stack_fired_ms"] = " ".join(_stack_fired)
	metrics["stack_stuck"] = " ".join(_stack_stuck)
	metrics["stack_edge_ms"] = _stack_edge_ms
	metrics["stack_ko_ms"] = _stack_ko_ms
	metrics["stocks"] = MatchState.describe_stocks()
	metrics["stuck_seen"] = projectiles.stuck_seen
	var shots: int = 2 + STACK
	expect(
		ammo_log.size() == shots,
		"se vieron %d disparos del arma (se esperaban %d)" % [ammo_log.size(), shots],
	)
	expect(
		not ammo_log.is_empty() and int(ammo_log[-1]) == thruster.ammo - shots,
		"municion al acabar: %s" % " ".join(ammo_log),
	)
	expect(
		projectiles.bounces_seen == 0,
		"un propulsor no rebota y se vieron %d rebotes" % projectiles.bounces_seen,
	)
	for source: int in hit_sources:
		expect(source == Protocol.HitSource.EXPLOSION, "un golpe de origen %d" % source)
	if owns(shooter_id):
		expect(
			projectiles.launches_requested == shots,
			"el tirador pidio %d disparos" % projectiles.launches_requested,
		)

# --- T1: uno a la victima ---


func _step_one(from_ms: int) -> int:
	var thruster: WeaponData = ContentDB.get_weapon(THRUSTER)
	var push_ms: int = thruster.projectile.get_push_ms()
	await until_ms(from_ms)
	host_remove_all()
	place_pair()
	await give_weapon_to(shooter_id, from_ms + 300, THRUSTER)
	var weapon_id: int = last_weapon_id
	expect(weapons.get_holder(weapon_id) == shooter_id, "T1: el tirador no tiene el propulsor")
	expect(weapons.get_ammo(weapon_id) == thruster.ammo, "T1: no trae %d" % thruster.ammo)
	expect(thruster.ammo == 20, "T1: el original trae 20")
	expect(weapons.get_held_view(shooter_id) != null, "T1: no se dibuja el propulsor en la mano")
	var shooter_at: Vector2 = Vector2(-side * ONE_SHOOTER_X, FLOOR_HIP_Y)
	var victim_at: Vector2 = Vector2(-side * ONE_VICTIM_X, FLOOR_HIP_Y)
	var at_ms: int = await _prepare(from_ms + 300 + GIVE_WINDOW_MS + 200, shooter_at, victim_at)
	var commits: int = commit_log.size()
	aim(shooter_id, Vector2(side, 0.0))
	if owns(shooter_id):
		await until_seen("T1", victim_id, victim_at, at_ms)
		_shot_ticks.append("uno:%d" % tick)
		shoot_at(spawner.get_player_center(victim_id) + CHEST_OFFSET)
	# Pegado: aun no ha hecho dano y empuja a la victima hacia donde iba.
	await until_ms(at_ms + SEEN_WAIT_MS + 500)
	expect(projectiles.stuck_seen == 1, "T1: se pegaron %d propulsores" % projectiles.stuck_seen)
	expect(
		projectiles.get_stuck_count(victim_id) == 1,
		"T1: la victima lleva %d propulsores" % projectiles.get_stuck_count(victim_id),
	)
	expect(commit_log.size() == commits, "T1: el propulsor hizo dano al pegarse")
	expect_percent("T1: con el propulsor pegado", victim_id, 0)
	expect(
		not projectiles.stuck_log.is_empty()
		and projectiles.stuck_log[-1].contains(":P%d:" % victim_id)
		and projectiles.stuck_log[-1].ends_with(":%d" % push_ms),
		"T1: no se pego a la victima durante %d ms: %s" % [push_ms, " ".join(projectiles.stuck_log)],
	)
	var start_x: float = spawner.get_player_center(victim_id).x
	var far_x: float = start_x
	while now_offset_ms() < at_ms + SEEN_WAIT_MS + 500 + push_ms + 600:
		await stepped
		var x: float = spawner.get_player_center(victim_id).x
		if (x - far_x) * side > 0.0:
			far_x = x
	_push_one = (far_x - start_x) * side
	expect(
		_push_one >= PUSH_MIN,
		"T1: un propulsor arrastro a la victima %.1f px (minimo %.0f)" % [_push_one, PUSH_MIN],
	)
	# Exploto a su hora, con poco dano.
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.STUCK_TIMEOUT,
		"T1: el propulsor no exploto al acabar su tiempo (%s)" % _describe_end(),
	)
	expect(projectiles.get_stuck_count(victim_id) == 0, "T1: la victima aun lleva un propulsor")
	expect(
		commit_log.size() == commits + 1,
		"T1: se cerraron %d golpes" % (commit_log.size() - commits),
	)
	expect_last_commit("T1", shooter_id, victim_id, "HIT")
	expect_percent_between(
		"T1: la explosion del propulsor",
		victim_id,
		blast_tenths(THRUSTER, 40.0),
		blast_tenths(THRUSTER, 0.0),
	)
	expect(thruster.damage == 2.0, "T1: el propulsor hace 2 %%, no %.1f" % thruster.damage)
	expect(
		MatchState.get_stocks(victim_id) == MatchRules.DEFAULT_STOCKS,
		"T1: la victima perdio una vida",
	)
	metrics["one_percent"] = "%.1f" % MatchState.get_percent(victim_id)
	return at_ms + SEEN_WAIT_MS + 500 + push_ms + 600 + STEP_MS

# --- T2: al suelo ---


func _step_floor(from_ms: int) -> int:
	var thruster: WeaponData = ContentDB.get_weapon(THRUSTER)
	var push_ms: int = thruster.projectile.get_push_ms()
	var at_ms: int = await _prepare(from_ms, shooter_base(), Vector2(side * FAR_X, FLOOR_HIP_Y))
	var commits: int = commit_log.size()
	var stuck: int = projectiles.stuck_seen
	var down: Vector2 = Vector2(side, 0.5).normalized()
	aim(shooter_id, down)
	await until_ms(at_ms)
	_shot_ticks.append("suelo:%d" % tick)
	shoot(down)
	await until_ms(at_ms + 500)
	expect(projectiles.stuck_seen == stuck + 1, "T2: el propulsor no se pego al suelo")
	expect(
		not projectiles.stuck_log.is_empty() and projectiles.stuck_log[-1].contains(":P-1:"),
		"T2: no se pego al mundo: %s" % " ".join(projectiles.stuck_log),
	)
	await until_ms(at_ms + 500 + push_ms + 500)
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.STUCK_TIMEOUT
		and absf(last_end.position.y + thruster.projectile.radius) < 4.0,
		"T2: no exploto pegado al suelo (%s)" % _describe_end(),
	)
	expect(commit_log.size() == commits, "T2: el propulsor del suelo le dio a alguien")
	return at_ms + 500 + push_ms + 500 + 300

# --- T3: por debajo de una plataforma: levanta a la victima ---


func _step_lift(from_ms: int) -> int:
	var thruster: WeaponData = ContentDB.get_weapon(THRUSTER)
	var push_ms: int = thruster.projectile.get_push_ms()
	var on_platform: Vector2 = Vector2(side * PLATFORM_AT.x, PLATFORM_AT.y)
	var at_ms: int = await _prepare(from_ms, shooter_base(), on_platform)
	var commits: int = commit_log.size()
	var stuck: int = projectiles.stuck_seen
	if is_host_side():
		await until_seen("T3", victim_id, on_platform, at_ms)
		for index: int in LIFT_THRUSTERS:
			projectiles.host_launch(
				THRUSTER,
				shooter_id,
				Vector2(spawner.get_player_center(victim_id).x, FLOOR_HIP_Y),
				Vector2(0.0, -thruster.projectile.speed),
			)
			await wait(6)
	var start_y: float = on_platform.y
	var top_y: float = start_y
	var removed: bool = false
	while now_offset_ms() < at_ms + SEEN_WAIT_MS + push_ms + 700:
		await stepped
		top_y = minf(top_y, spawner.get_player_center(victim_id).y)
		# Enteros la subirian unos 800 px (se saldria por arriba): el host los quita en cuanto se
		# ve que la levantan de sobra.
		if is_host_side() and not removed and start_y - top_y >= LIFT_MIN_RISE + LIFT_EXTRA:
			removed = true
			projectiles.host_remove_all()
	_lift_rise = start_y - top_y
	expect(
		projectiles.stuck_seen == stuck + LIFT_THRUSTERS,
		"T3: se pegaron %d propulsores a la victima" % (projectiles.stuck_seen - stuck),
	)
	expect(
		not projectiles.stuck_log.is_empty()
		and projectiles.stuck_log[-1].contains(":P%d:" % victim_id),
		"T3: no cruzo la plataforma hasta la victima: %s" % " ".join(projectiles.stuck_log),
	)
	expect(
		_lift_rise >= LIFT_MIN_RISE,
		"T3: el propulsor levanto a la victima %.1f px (minimo %.0f)" % [_lift_rise, LIFT_MIN_RISE],
	)
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.REMOVED,
		"T3: el host no quito el propulsor a tiempo (%s)" % _describe_end(),
	)
	expect(commit_log.size() == commits, "T3: se cerro algun golpe")
	expect(
		MatchState.get_stocks(victim_id) == MatchRules.DEFAULT_STOCKS,
		"T3: la victima perdio una vida",
	)
	# Que caiga y se quede quieta antes del paso siguiente.
	return at_ms + SEEN_WAIT_MS + push_ms + 700 + 2500

# --- T4: cuatro seguidos la sacan del nivel ---


func _step_stack(from_ms: int) -> int:
	var thruster: WeaponData = ContentDB.get_weapon(THRUSTER)
	var shooter_at: Vector2 = Vector2(side * STACK_SHOOTER_X, FLOOR_HIP_Y)
	var victim_at: Vector2 = Vector2(side * STACK_VICTIM_X, FLOOR_HIP_Y)
	var at_ms: int = await _prepare(from_ms, shooter_at, victim_at)
	var commits: int = commit_log.size()
	var stuck: int = projectiles.stuck_seen
	var explosions: int = projectiles.explosions_seen
	aim(shooter_id, Vector2(side, 0.0))
	_stacking = true
	projectiles.projectile_stuck.connect(_on_stack_stuck)
	var late: int = CmdArgs.get_int("late", 0)
	var first_tick: int = 0
	if owns(shooter_id):
		await until_seen("T4", victim_id, victim_at, at_ms)
		_shot_ticks.append("cuatro:%d" % tick)
		first_tick = tick
		shoot_at(spawner.get_player_center(victim_id) + CHEST_OFFSET)
		# Automatica: con el boton mantenido salen STACK, uno cada `fire_cooldown_ticks`. Con --late,
		# el ultimo sale aparte, esos ticks mas tarde.
		press(
			shooter_id,
			WeaponAuthority.BUTTON_FIRE,
			(STACK - (2 if late > 0 else 1)) * thruster.fire_cooldown_ticks + 4,
		)
	var start_x: float = victim_at.x
	var far_x: float = start_x
	var most: int = 0
	var last_pressed: bool = late <= 0 or not owns(shooter_id)
	var holding: bool = owns(victim_id)
	while now_offset_ms() < at_ms + SEEN_WAIT_MS + 2600:
		await stepped
		if holding:
			holding = (
				projectiles.get_stuck_count(victim_id) < STACK
				and now_offset_ms() < at_ms + STACK_HOLD_MS
			)
			if holding:
				_hold(victim_id, victim_at)
		if (
			not last_pressed
			and tick >= first_tick + (STACK - 1) * thruster.fire_cooldown_ticks + late
		):
			last_pressed = true
			press(shooter_id, WeaponAuthority.BUTTON_FIRE, 2)
		most = maxi(most, projectiles.get_stuck_count(victim_id))
		if MatchState.get_stocks(victim_id) == MatchRules.DEFAULT_STOCKS:
			var x: float = spawner.get_player_center(victim_id).x
			if (x - far_x) * side > 0.0:
				far_x = x
			if _stack_edge_ms < 0 and _stack_first_ms >= 0 and x * side > FLOOR_EDGE_X:
				_stack_edge_ms = NetManager.now_ms() - _stack_first_ms
		elif _stack_ko_ms < 0 and _stack_first_ms >= 0:
			_stack_ko_ms = NetManager.now_ms() - _stack_first_ms
	_stacking = false
	projectiles.projectile_stuck.disconnect(_on_stack_stuck)
	_stack_push = (far_x - start_x) * side
	metrics["stack_most_stuck"] = most
	expect(
		projectiles.stuck_seen == stuck + STACK,
		"T4: se pegaron %d propulsores (se esperaban %d)" % [projectiles.stuck_seen - stuck, STACK],
	)
	expect(most == STACK, "T4: la victima llego a llevar %d propulsores a la vez" % most)
	expect(
		MatchState.get_stocks(victim_id) == MatchRules.DEFAULT_STOCKS - 1,
		"T4: la victima tiene %d vidas (se esperaba que perdiera una)"
		% MatchState.get_stocks(victim_id),
	)
	expect(
		projectiles.explosions_seen == explosions,
		"T4: algun propulsor exploto (deben desaparecer con la victima)",
	)
	expect(
		last_end != null and last_end.reason == ProjectileMessages.EndReason.CARRIER_GONE,
		"T4: los propulsores no desaparecieron con la victima (%s)" % _describe_end(),
	)
	expect(commit_log.size() == commits, "T4: se cerro algun golpe")
	expect(projectiles.get_stuck_count(victim_id) == 0, "T4: quedan propulsores pegados")
	# Que reaparezca y se le pase la invencibilidad antes de acabar.
	return at_ms + SEEN_WAIT_MS + 2600 + MatchRules.RESPAWN_DELAY_MS + MatchRules.INVINCIBLE_MS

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


## Mantiene quieto en ese sitio (su cadera) a un jugador de este proceso, aunque lo empujen.
func _hold(player_id: int, at: Vector2) -> void:
	var stickman: Stickman = spawner.get_stickman(player_id)
	if stickman == null:
		return
	var offset: Vector2 = at - stickman.get_center()
	if offset.length() > 0.5:
		stickman.teleport(offset)
	stickman.set_uniform_velocity(Vector2.ZERO)


func _on_projectile_fired(fired: ProjectileMessages.Fired) -> void:
	if _stacking:
		if _stack_first_ms < 0:
			_stack_first_ms = fired.time_ms
		_stack_fired.append(str(fired.time_ms - _stack_first_ms))
	super(fired)


func _on_stack_stuck(stuck: ProjectileMessages.Stuck) -> void:
	_stack_stuck.append("%d@%.1f" % [stuck.time_ms - _stack_first_ms, stuck.position.x])


func _on_projectile_ended(end: ProjectileMessages.End) -> void:
	if ProjectileMessages.is_explosion(end.reason):
		_shot_ticks.append("explota:%d" % tick)
	super(end)


func _describe_end() -> String:
	if last_end == null:
		return "ninguno"
	return "motivo %d en %s" % [last_end.reason, last_end.position]
