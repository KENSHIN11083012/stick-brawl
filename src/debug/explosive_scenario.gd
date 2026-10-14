class_name ExplosiveScenario
extends Scenario
## Base de los escenarios de las armas explosivas (sc_rocket, sc_grenade, sc_thruster): lo comun
## para probar un lanzador por el camino de verdad (Main, lobby, RoundFlow, nivel de prueba,
## WeaponAuthority, ProjectileAuthority, CombatAuthority), igual en local y en red:
##
##   sin argumentos de red   partida local con tres jugadores (KB1, KB2 y un mando)
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto, 2 para "2 + 1"
##   --shooter=<id> --victim=<id>   quien dispara y quien recibe (por defecto 0 y 1)
##   --settle-ms=<n>         lo que se espera tras recolocar a alguien antes de usarlo (300 por
##                           defecto; con mala red hace falta mas: al rival se le ve mas tarde)
## En local, las semillas pares ponen al tirador a la derecha (todo espejado, `side` = -1).
##
## Cada proceso maneja solo a sus jugadores, con entradas de guion, y todo va por la hora de red
## desde el inicio de la ronda (la misma en todos): el guion de cada escenario (run_plan) corre
## igual en todos los procesos y cada uno hace solo lo que le toca (lo de sus jugadores; el host,
## ademas, repartir armas, poner el % a cero y hacer explotar cosas a proposito).
## Lo que depende de como ve un proceso a los jugadores de otro no se hace "a los n ms": se espera a
## verlo (until_seen), porque al otro se le ve entre 128 y 149 ms tarde (mas con mala red).
##
## El nivel de prueba: suelo de x = -600 a 600 con la parte de arriba en y = 0 (la cadera de quien
## esta de pie queda en y = -56) y dos plataformas atravesables de x = +-190 a +-470 con la parte de
## arriba en y = -160.

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const LINGER_TICKS: int = 240
const PAD_DEVICE: int = 0
const RESULT_NAMES: PackedStringArray = ["?", "HIT", "PARRIED", "REFLECTED", "VOID"]
const DROP_Y: float = -170.0
const GIVE_WINDOW_MS: int = 1100
## Cadera de un jugador de pie en el suelo del nivel de prueba, y separacion entre los dos.
const FLOOR_HIP_Y: float = -56.0
const TARGET_DISTANCE: float = 300.0
const FAR_X: float = 560.0
## Del centro de la cadera al centro del pecho: a donde se apunta.
const CHEST_OFFSET: Vector2 = Vector2(0.0, -27.0)
const DEFAULT_SETTLE_MS: int = 300
## A que distancia (px) de donde lo pusieron hay que ver a un jugador para darlo por colocado,
## cuantos ticks despues se puede contar con el (los hurtbox de un titere llegan al motor de
## fisicas un tick despues que su pose) y lo mas que se espera a verlo (ms).
const SEEN_RADIUS: float = 12.0
const SEEN_TICKS: int = 3
const SEEN_WAIT_MS: int = 400

var main_node: Main = null
var spawner: SpawnManager = null
var device_join: DeviceJoin = null
var flow: RoundFlow = null
var combat: CombatAuthority = null
var weapons: WeaponAuthority = null
var projectiles: ProjectileAuthority = null
var sfx: SfxPlayer = null
## "local", "host" o "client".
var role: String = "local"
var shooter_id: int = 0
var victim_id: int = 1
var local_players: int = 1
## +1 o -1: las semillas pares espejan el guion.
var side: int = 1
var settle_ms: int = DEFAULT_SETTLE_MS
var tick: int = 0
## Hora de red a la que empezo la ronda.
var start_ms: int = 0
var inputs: Dictionary[int, PlayerInput] = { }
var problems: PackedStringArray = PackedStringArray()
var last_weapon_id: int = 0
## Golpes confirmados, en todos los procesos: "numero:atacante>victima:RESULTADO:decimas".
var commit_log: PackedStringArray = PackedStringArray()
## Golpes que este proceso aplico a sus jugadores, y origen de cada golpe difundido.
var hits_applied: int = 0
var hit_sources: PackedInt32Array = PackedInt32Array()
## Municion que queda tras cada disparo de lanzador, en orden.
var ammo_log: PackedStringArray = PackedStringArray()
## Tick de este proceso en el que llego cada disparo y cada final de proyectil (por su numero).
var fired_ticks: Dictionary[int, int] = { }
var end_ticks: Dictionary[int, int] = { }
var last_end: ProjectileMessages.End = null
## Sonidos de armas que debe haber pedido SfxPlayer, por nombre: el de salida de cada proyectil y la
## explosion de cada final que explota (los pegados del propulsor se cuentan aparte).
var expected_sounds: Dictionary[StringName, int] = { }
## Peticiones falsas enviadas y descartes que se esperan en el host.
var forged_sent: PackedStringArray = PackedStringArray()
var expected_discards: Dictionary[int, int] = { }

var _held_until: Dictionary[int, Dictionary] = { }
var _leaving: bool = false


func setup() -> void:
	main_node = get_tree().current_scene as Main
	spawner = main_node.get_node("SpawnManager") as SpawnManager
	combat = main_node.get_node("CombatAuthority") as CombatAuthority
	weapons = main_node.get_node("WeaponAuthority") as WeaponAuthority
	projectiles = weapons.get_projectiles()
	sfx = main_node.get_node("SfxPlayer") as SfxPlayer
	device_join = main_node.get_device_join()
	flow = main_node.get_round_flow()
	process_priority = 100
	shooter_id = CmdArgs.get_int("shooter", 0)
	victim_id = CmdArgs.get_int("victim", 1)
	settle_ms = CmdArgs.get_int("settle-ms", DEFAULT_SETTLE_MS)
	side = -1 if seed_value % 2 == 0 else 1
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		main_node.start_from_args()
		role = "host" if CmdArgs.has_flag("host") else "client"
		local_players = CmdArgs.get_int("local-players", 1) if role == "host" else 1
	else:
		main_node.start_local_game()
		local_players = 3
	if role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	metrics["role"] = role
	metrics["side"] = side
	weapons.auto_pickup_enabled = false
	projectiles.trace_enabled = true
	NetManager.session_ended.connect(_on_session_ended)
	combat.hit_applied.connect(_on_hit_applied)
	combat.hit_confirmed.connect(_on_hit_confirmed)
	combat.hit_committed.connect(_on_hit_committed)
	weapons.weapon_announced.connect(_on_weapon_announced)
	projectiles.projectile_fired.connect(_on_projectile_fired)
	projectiles.projectile_ended.connect(_on_projectile_ended)
	_run()


func step(p_tick: int) -> void:
	tick = p_tick
	if is_done():
		return
	for player_id: int in inputs:
		var input: PlayerInput = inputs[player_id]
		input.end_tick()
		var held: Dictionary = _held_until.get(player_id, { })
		for button: StringName in held:
			var until: int = held[button]
			input.set_held(button, tick < until)
	stepped.emit()

# --- Guion ---


## Nivel en el que se juega la ronda (LevelLoader.LEVEL_*). Por defecto, el de prueba.
func get_level_id() -> int:
	return LevelLoader.LEVEL_TEST


## El guion del escenario: lo escribe cada uno. Corre en todos los procesos, con la ronda ya en
## marcha, y devuelve cuando ha terminado.
func run_plan() -> void:
	pass


## Lo que el escenario anade a las medidas y comprobaciones del final.
func record_plan() -> void:
	pass


func _run() -> void:
	if role == "client":
		await wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	if role != "client":
		flow.round_end_ms = 1500
		flow.match_end_ms = 1500
		var wanted: int = local_players + CmdArgs.get_int("expect-peers", 0)
		await wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		expect(flow.host_start_match(get_level_id()), "el host no pudo empezar la partida")
	await wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	start_ms = MatchState.start_time_ms
	if not (PlayerRegistry.is_joined(shooter_id) and PlayerRegistry.is_joined(victim_id)):
		await abort("no existen el tirador (%d) y la victima (%d)" % [shooter_id, victim_id])
	for player_id: int in PlayerRegistry.get_local_player_ids():
		inputs[player_id] = PlayerInput.new()
		spawner.set_player_input(player_id, inputs[player_id])
	await run_plan()
	_record_final()
	if role == "client":
		await wait(LINGER_TICKS)
	elif role == "host":
		await wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	close()

# --- Lo que hace cada proceso con sus jugadores ---


func owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func is_host_side() -> bool:
	return role != "client"


func shooter_base() -> Vector2:
	return Vector2(-side * TARGET_DISTANCE * 0.5, FLOOR_HIP_Y)


func victim_base() -> Vector2:
	return Vector2(side * TARGET_DISTANCE * 0.5, FLOOR_HIP_Y)


## Los dos en el suelo, a 300 px, cada uno en su lado; los demas, aparcados.
func place_pair() -> void:
	park_others()
	place(shooter_id, shooter_base())
	place(victim_id, victim_base())


## Los jugadores que no son ni el tirador ni la victima, al suelo en un extremo, detras del
## tirador (nacen sobre una plataforma). Solo mueve a quien se aparto.
func park_others() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if player_id != shooter_id and player_id != victim_id:
			place(player_id, Vector2(-side * FAR_X, FLOOR_HIP_Y))


## Lleva a un jugador de este proceso a ese sitio (su cadera), parado.
func place(player_id: int, at: Vector2) -> void:
	var stickman: Stickman = spawner.get_stickman(player_id)
	if stickman == null:
		return
	var offset: Vector2 = at - stickman.get_center()
	if offset.length() > 0.5:
		stickman.teleport(offset)
		stickman.set_uniform_velocity(Vector2.ZERO)


func aim(player_id: int, direction: Vector2) -> void:
	if inputs.has(player_id):
		inputs[player_id].aim = direction


func press(player_id: int, button: StringName, ticks: int) -> void:
	if not inputs.has(player_id):
		return
	var held: Dictionary = _held_until.get_or_add(player_id, { })
	held[button] = tick + 1 + ticks
	inputs[player_id].set_held(button, true)


## (Proceso del tirador) Apunta hacia `direction` y aprieta el gatillo.
func shoot(direction: Vector2) -> void:
	if not owns(shooter_id):
		return
	inputs[shooter_id].aim = direction
	press(shooter_id, WeaponAuthority.BUTTON_FIRE, 2)


## (Proceso del tirador) Apunta a `target` (un punto del mundo) y aprieta el gatillo. El proyectil
## sale de la boca del canon, no del centro del tirador: unas vueltas bastan para afinar.
func shoot_at(target: Vector2) -> Vector2:
	if not owns(shooter_id):
		return Vector2.ZERO
	var direction: Vector2 = (target - spawner.get_player_center(shooter_id)).normalized()
	var shooter: Stickman = spawner.get_stickman(shooter_id)
	if absf(direction.x) <= Stickman.AIM_SIDE_DEADZONE * 3.0:
		shooter.set_facing(1 if target.x >= shooter.get_fist_position().x else -1)
	for pass_index: int in 12:
		var origin: Vector2 = weapons.get_shot_origin(shooter_id, direction)
		if origin.is_finite():
			direction = (direction + (target - origin).normalized()).normalized()
	shoot(direction)
	return direction


## (Host) Pone a cero el % de los dos, para que cada paso del guion empiece igual.
func host_reset_percents() -> void:
	if not is_host_side():
		return
	for player_id: int in PlayerRegistry.get_player_ids():
		if MatchState.get_percent_tenths(player_id) != 0:
			MatchState.host_set_percent(player_id, 0.0)


func host_remove_all() -> void:
	if not is_host_side():
		return
	for weapon_id: int in weapons.get_weapon_ids():
		weapons.host_remove_weapon(weapon_id)
	projectiles.host_remove_all()


## El host suelta un arma de ese tipo sobre el sitio de ese jugador y se abre la recogida un rato.
func give_weapon_to(player_id: int, from_ms: int, kind: int) -> void:
	await until_ms(from_ms)
	if is_host_side():
		var x: float = shooter_base().x if player_id == shooter_id else victim_base().x
		weapons.host_spawn_weapon(kind, Vector2(x, DROP_Y))
	await until_ms(from_ms + 100)
	weapons.auto_pickup_enabled = true
	await until_ms(from_ms + GIVE_WINDOW_MS)
	weapons.auto_pickup_enabled = false


## Una peticion de disparo de lanzador que el host aceptaria: hacia arriba, desde su mano.
func make_launch(player_id: int, weapon_id: int, shot_seq: int) -> ProjectileMessages.Launch:
	var launch: ProjectileMessages.Launch = ProjectileMessages.Launch.new()
	launch.player_id = player_id
	launch.life_id = spawner.get_life_id(player_id)
	launch.weapon_id = weapon_id
	launch.shot_seq = shot_seq
	launch.direction = Vector2(-side * 0.3, -1.0).normalized()
	launch.origin = weapons.get_hand_position(player_id) + launch.direction * 20.0
	return launch


## Envia al host una peticion de disparo hecha a mano. `discard`: el motivo por el que el host
## debe descartarla (WeaponAuthority.Discard), o -1 si vale.
func forge_launch(label: String, launch: ProjectileMessages.Launch, discard: int) -> void:
	forged_sent.append(label)
	if discard >= 0:
		expected_discards[discard] = expected_discards.get(discard, 0) + 1
	NetManager.send_request(
		Protocol.Request.WEAPON_LAUNCH,
		ProjectileMessages.encode_launch_request(launch),
	)


func describe_expected_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in WeaponAuthority.Discard.size():
		if expected_discards.get(reason, 0) > 0:
			parts.append(
				"%s:%d" % [WeaponAuthority.DISCARD_NAMES[reason], expected_discards[reason]]
			)
	return " ".join(parts)

# --- Comprobaciones ---


func expect(condition: bool, problem: String) -> void:
	if not condition:
		problems.append(problem)


func expect_percent(moment: String, player_id: int, tenths: int) -> void:
	expect(
		MatchState.get_percent_tenths(player_id) == tenths,
		"%s: el jugador %d esta al %.1f %% (se esperaba %.1f)"
		% [moment, player_id, MatchState.get_percent(player_id), tenths / 10.0],
	)


## El % de ese jugador esta entre `low` y `high` decimas (los dos incluidos).
func expect_percent_between(moment: String, player_id: int, low: int, high: int) -> void:
	var tenths: int = MatchState.get_percent_tenths(player_id)
	expect(
		tenths >= low and tenths <= high,
		"%s: el jugador %d esta al %.1f %% (se esperaba entre %.1f y %.1f)"
		% [moment, player_id, tenths / 10.0, low / 10.0, high / 10.0],
	)


## El ultimo golpe cerrado es de ese atacante (-1 = nadie) a esa victima con ese resultado.
func expect_last_commit(moment: String, attacker_id: int, target_id: int, result: String) -> void:
	var wanted: String = ":%d>%d:%s:" % [attacker_id, target_id, result]
	expect(
		not commit_log.is_empty() and commit_log[-1].contains(wanted),
		"%s: se esperaba un golpe '%s' y el ultimo es '%s'"
		% [moment, wanted, commit_log[-1] if not commit_log.is_empty() else "ninguno"],
	)


## Decimas de % que hace la explosion de esa arma a `distance` px (0 si no llega).
func blast_tenths(kind: int, distance: float) -> int:
	return maxi(Explosion.get_damage_tenths(ContentDB.get_weapon(kind), distance), 0)

# --- Medidas ---


func _on_weapon_announced(weapon_id: int) -> void:
	last_weapon_id = weapon_id


func _on_projectile_fired(fired: ProjectileMessages.Fired) -> void:
	var weapon: WeaponData = ContentDB.get_weapon(fired.kind)
	if weapon != null and weapon.projectile != null:
		_expect_sound(SfxGuns.get_launch_sound(weapon.projectile))
	fired_ticks[fired.projectile_id] = tick
	if fired.weapon_id != WeaponMessages.NO_WEAPON:
		ammo_log.append(str(fired.ammo))


func _on_projectile_ended(end: ProjectileMessages.End) -> void:
	var weapon: WeaponData = ContentDB.get_weapon(end.kind)
	if weapon != null and weapon.projectile != null and ProjectileMessages.is_explosion(end.reason):
		_expect_sound(SfxGuns.get_explosion_sound(weapon.projectile.blast_radius))
	end_ticks[end.projectile_id] = tick
	last_end = end


func _on_hit_applied(_hit: Protocol.HitEvent) -> void:
	hits_applied += 1


func _on_hit_confirmed(hit: Protocol.HitEvent) -> void:
	hit_sources.append(hit.source)


func _on_hit_committed(commit: Protocol.HitCommit) -> void:
	commit_log.append(
		"%d:%d>%d:%s:%d"
		% [
			commit.hit_id,
			commit.attacker_id,
			commit.victim_id,
			RESULT_NAMES[commit.result],
			commit.percent_tenths,
		],
	)


func _expect_sound(sound: StringName) -> void:
	expected_sounds[sound] = expected_sounds.get(sound, 0) + 1


## Cada proyectil sono al salir, cada pegado del propulsor sono y cada explosion sono, con el sonido
## de su arma. La explosion pequena tambien la da la bala dorada, asi que puede haber mas.
func _check_sounds() -> void:
	var launch_sounds: Array[StringName] = [
		SfxGuns.ROCKET_LAUNCH,
		SfxGuns.GRENADE_LAUNCH,
		SfxGuns.THRUSTER_LAUNCH,
	]
	for sound: StringName in launch_sounds:
		var wanted: int = expected_sounds.get(sound, 0)
		expect(
			sfx.get_request_count(sound) == wanted,
			"%s sono %d veces (se esperaban %d)" % [sound, sfx.get_request_count(sound), wanted],
		)
	var big: int = expected_sounds.get(SfxGuns.EXPLOSION_BIG, 0)
	var small: int = expected_sounds.get(SfxGuns.EXPLOSION_SMALL, 0)
	expect(
		sfx.get_request_count(SfxGuns.EXPLOSION_BIG) == big,
		"explosion grande: %d sonidos para %d" % [sfx.get_request_count(SfxGuns.EXPLOSION_BIG), big],
	)
	expect(
		sfx.get_request_count(SfxGuns.EXPLOSION_SMALL) >= small,
		"explosion pequena: %d sonidos para %d"
		% [sfx.get_request_count(SfxGuns.EXPLOSION_SMALL), small],
	)
	expect(
		sfx.get_request_count(SfxGuns.THRUSTER_STICK) == projectiles.stuck_seen,
		"el propulsor sono al pegarse %d veces para %d pegados"
		% [sfx.get_request_count(SfxGuns.THRUSTER_STICK), projectiles.stuck_seen],
	)
	expect(
		sfx.get_request_count(SfxGuns.GRENADE_BOUNCE) <= projectiles.bounces_seen,
		"la granada sono al rebotar %d veces para %d rebotes"
		% [sfx.get_request_count(SfxGuns.GRENADE_BOUNCE), projectiles.bounces_seen],
	)
	metrics["weapon_sounds"] = "launch %d/%d/%d big %d small %d stick %d bounce %d" % [
		sfx.get_request_count(SfxGuns.ROCKET_LAUNCH),
		sfx.get_request_count(SfxGuns.GRENADE_LAUNCH),
		sfx.get_request_count(SfxGuns.THRUSTER_LAUNCH),
		sfx.get_request_count(SfxGuns.EXPLOSION_BIG),
		sfx.get_request_count(SfxGuns.EXPLOSION_SMALL),
		sfx.get_request_count(SfxGuns.THRUSTER_STICK),
		sfx.get_request_count(SfxGuns.GRENADE_BOUNCE),
	]


func _record_final() -> void:
	var sim_on: bool = NetManager.is_online() and NetManager.get_net_sim().is_enabled()
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(commit_log)
	metrics["ammo_log"] = " ".join(ammo_log)
	metrics["fired_log"] = " ".join(projectiles.fired_log)
	metrics["bounce_log"] = " ".join(projectiles.bounce_log)
	metrics["stuck_log"] = " ".join(projectiles.stuck_log)
	metrics["end_log"] = " ".join(projectiles.end_log)
	metrics["weapons"] = "'%s'" % weapons.describe()
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["net_sim"] = NetManager.get_net_sim().describe() if sim_on else "apagado"
	metrics["forged_sent"] = ", ".join(forged_sent)
	metrics["launches_requested"] = projectiles.launches_requested
	metrics["fired_seen"] = projectiles.fired_seen
	metrics["bounces_seen"] = projectiles.bounces_seen
	metrics["explosions_seen"] = projectiles.explosions_seen
	metrics["flashes_shown"] = projectiles.get_fx().flashes_shown
	metrics["path_error_px"] = projectiles.describe_path_error()
	metrics["path_error_max_px"] = snappedf(projectiles.get_path_error_max(), 0.01)
	metrics["end_overshoot_max_px"] = snappedf(projectiles.end_overshoot_max_px, 0.01)
	metrics["predicted_legs"] = projectiles.predicted_legs
	metrics["predictions_confirmed"] = projectiles.predictions_confirmed
	metrics["predictions_corrected"] = projectiles.predictions_corrected
	metrics["prediction_error_max_px"] = snappedf(projectiles.prediction_error_max_px, 0.001)
	metrics["prediction_error_max_ms"] = projectiles.prediction_error_max_ms
	metrics["ignored_events"] = projectiles.ignored_events + weapons.ignored_events
	expect(
		projectiles.ignored_events + weapons.ignored_events == 0,
		"%d eventos de armas o proyectiles no valian"
		% (projectiles.ignored_events + weapons.ignored_events),
	)
	expect(
		projectiles.get_fx().flashes_shown == projectiles.explosions_seen,
		"%d destellos para %d explosiones"
		% [projectiles.get_fx().flashes_shown, projectiles.explosions_seen],
	)
	expect(
		projectiles.get_projectile_count() == 0,
		"quedan %d proyectiles al acabar" % projectiles.get_projectile_count(),
	)
	_check_sounds()
	if is_host_side():
		metrics["blast_log"] = " ".join(projectiles.blast_log)
		metrics["blast_hits_opened"] = projectiles.blast_hits_opened
		metrics["discards"] = weapons.describe_discards()
		metrics["discards_expected"] = describe_expected_discards()
		expect(
			weapons.describe_discards() == describe_expected_discards(),
			"descartes del host '%s' (se esperaba '%s')"
			% [weapons.describe_discards(), describe_expected_discards()],
		)
		expect(combat.get_total_discards() == 0, "CombatAuthority descarto algo")
	record_plan()

# --- Jugadores ---


func _join_own_players() -> void:
	expect(device_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if local_players >= 2:
		expect(device_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	if local_players >= 3:
		expect(
			device_join.join_device(InputRouter.DeviceKind.PAD, PAD_DEVICE),
			"el mando no pudo pedir su jugador",
		)
	await wait_until(
		_own_players_are.bind(local_players),
		WAIT_TICKS,
		"tener jugador en el registro",
	)
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _all_ready(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	problems.append("la sesion termino cuando no tocaba: %s" % reason)
	close()

# --- Avance y cierre ---


func wait(ticks: int) -> void:
	for index: int in ticks:
		await stepped


## Espera a la hora de red `offset_ms`, contada desde el inicio de la ronda.
func until_ms(offset_ms: int) -> void:
	while NetManager.now_ms() - start_ms < offset_ms:
		await stepped


## Ms de red desde el inicio de la ronda.
func now_offset_ms() -> int:
	return NetManager.now_ms() - start_ms


## Espera a que ESTE proceso vea a ese jugador a `radius` px o menos de `at` (su cadera), y
## SEEN_TICKS ticks mas. No antes de la hora `not_before_ms`. Si en SEEN_WAIT_MS mas no lo ve, lo
## apunta como fallo y sigue.
func until_seen(
	moment: String,
	player_id: int,
	at: Vector2,
	not_before_ms: int,
	radius: float = SEEN_RADIUS,
) -> void:
	await until_ms(not_before_ms)
	while spawner.get_player_center(player_id).distance_to(at) > radius:
		if now_offset_ms() >= not_before_ms + SEEN_WAIT_MS:
			problems.append(
				"%s: este proceso no llego a ver al jugador %d en %s (lo ve en %s)"
				% [moment, player_id, at, spawner.get_player_center(player_id)],
			)
			return
		await stepped
	await wait(SEEN_TICKS)


func wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await abort(
				"tiempo agotado esperando %s: fase %s, registro '%s', armas '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe(), weapons.describe()],
			)
		await stepped
		waited += 1


func abort(problem: String) -> void:
	problems.append(problem)
	close()
	await parked


func close() -> void:
	if is_done():
		return
	_leaving = true
	if main_node.get_match_menu() != null and main_node.get_match_menu().is_open():
		main_node.get_match_menu().close()
	NetManager.leave()
	finish(problems.is_empty(), "; ".join(problems))
