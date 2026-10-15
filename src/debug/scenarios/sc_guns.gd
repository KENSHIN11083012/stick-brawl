extends Scenario
## La uzi, la escopeta y el sniper, por el camino de verdad (Main, lobby, RoundFlow, WeaponAuthority,
## CombatAuthority). El mismo guion corre en local, en red 1+1, en red 2+1 y con mala red: un jugador (el
## tirador) dispara a otro (la victima) y todos los procesos deben acabar con la misma municion, el mismo %
## y los mismos registros de disparos y golpes.
##
##   sin argumentos de red   partida local con tres jugadores (KB1, KB2 y un mando)
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto, 2 para "2 + 1"
##   --shooter=<id> --victim=<id>   quien dispara y quien recibe (por defecto 0 y 1)
##   --settle-ms=<n>         lo que se espera tras recolocar a alguien antes de dispararle (150 por
##                           defecto; con mala red hace falta mas: al rival se le ve mas tarde)
##   --min-push-px=<n>       empujon minimo de la escopeta al tirador (80 por defecto; solo para medir)
##   --recoil-push=<n>       solo para medir: empujon de la escopeta en px/s, en memoria (no toca el archivo)
##   --late=<ticks>          (prueba de regresion, en red) un proceso que NO es el tirador llega esos ticks
##                           tarde a la hora en que empieza la racha de la uzi (A).
##   --stall-ms=<ms>         (prueba de regresion, en red) un proceso que NO es el tirador se queda parado
##                           esos ms a mitad de la racha de la uzi (A).
##   --give-late=<ticks>     (prueba de regresion, en red) el proceso que NO es el host abre la recogida
##                           esos ticks tarde al dar un arma (casi al final de la ventana).
##   --rate-slack-ms=<n>     margen extra de la ventana con la que un proceso AJENO al tirador cuenta los
##                           disparos de la uzi (0 por defecto; con mala red los avisos llegan a rachas)
## En local, las semillas pares ponen al tirador a la derecha (todo espejado).
##
## Todo va por la hora de red desde el inicio de la ronda. Pasos:
##   A  uzi: 4 disparos que dan (2.5 % exacto cada uno) y una racha de 36 con el boton mantenido: al
##      menos 10 disparos por segundo (en el tirador, por ticks; en los demas, 30 avisos en 3 s)
##   B  escopeta: pegado al rival, un cartucho son 6 perdigones y 18.0 % exacto (dos cartuchos);
##      pasado su alcance (520 px desde la boca) no da y el disparo acaba donde acaba; un perdigon
##      suelto que no sigue a un cartucho se descarta; la escopeta no dibuja linea de mira
##   C  empujon de la escopeta al tirador (hacia atras, desde el suelo y desde una plataforma a cinco
##      distancias del borde, solo se mide)
##   D  sniper: 18.0 % exacto a 960 px, la linea de mira se ve y se corta en una pared
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const LINGER_TICKS: int = 240
const PAD_DEVICE: int = 0
const RESULT_NAMES: PackedStringArray = ["?", "HIT", "PARRIED", "REFLECTED", "VOID"]
const DROP_Y: float = -170.0
const GIVE_WINDOW_MS: int = 1100
## Lo que se espera, tras cerrar la ventana de recogida, a ver quien se quedo el arma (1 s).
const GIVE_CONFIRM_TICKS: int = 120
## Cadera de un jugador de pie en el suelo del nivel de prueba, y separacion entre los dos.
const FLOOR_HIP_Y: float = -56.0
const TARGET_DISTANCE: float = 300.0
const FAR_X: float = 600.0
## Del centro de la cadera al centro del pecho: a donde se apunta.
const CHEST_OFFSET: Vector2 = Vector2(0.0, -27.0)
const DEFAULT_SETTLE_MS: int = 150
const CORNER: Vector2 = Vector2(60.0, 60.0)
## Cartuchos de todo el guion: uzi 40, escopeta 2 + 1 (fuera de alcance) + 1 (suelo) + 5 (plataforma), sniper 1.
const EXPECTED_CARTRIDGES: int = 50
# --- Uzi
const UZI_TENTHS: int = 25
const UZI_HIT_SHOTS: int = 4
const UZI_BURST: int = 36
## Una racha de 36 disparos a 10 por segundo dura 3.5 s: en 3 s caben al menos 30.
const UZI_WINDOW_MS: int = 3000
const UZI_WINDOW_SHOTS: int = 30
const MIN_SHOTS_PER_SECOND: float = 10.0
## (--stall-ms) Disparo de la racha tras el que un proceso ajeno al tirador se queda parado.
const STALL_AT_SHOT: int = 26
# --- Escopeta
const SHOTGUN_TENTHS: int = 180
const SHOTGUN_CARTRIDGES: int = 2
const SHOTGUN_DISTANCE: float = 130.0
## Cada uno a esta distancia del centro: la boca del canon queda a mas de 520 px del rival.
const OUT_OF_RANGE_X: float = 370.0
## Empujon minimo al tirador (--min-push-px lo cambia solo para medir; el gate usa este).
const SHOTGUN_MIN_PUSH_PX: float = 80.0
const PUSH_TICKS: int = 150
## Plataforma del nivel de prueba (la de la derecha): ancho, cara de arriba y distancias al borde de
## las que se empuja al tirador.
const PLATFORM_CENTER_X: float = 320.0
const PLATFORM_HALF_WIDTH: float = 140.0
const PLATFORM_HIP_Y: float = -216.0
const PLATFORM_EDGE_DISTANCES: Array[float] = [25.0, 55.0, 80.0, 105.0, 130.0]
## Por debajo de esta altura del centro, el tirador se cayo de la plataforma (ahi esta el suelo).
const FELL_BELOW_Y: float = -120.0
## Mientras el centro esta por encima de esta altura, el tirador sigue al nivel de la plataforma.
const ON_PLATFORM_ABOVE_Y: float = -200.0
# --- Sniper
const SNIPER_TENTHS: int = 180
## Entre los dos, fuera de las plataformas del nivel (el arma que cae se quedaria encima).
const SNIPER_DISTANCE: float = 960.0
const SIGHT_TOLERANCE: float = 30.0
const WALL: Rect2 = Rect2(-20.0, -220.0, 40.0, 220.0)

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _sfx: SfxPlayer = null
var _role: String = "local"
var _shooter_id: int = 0
var _victim_id: int = 1
var _local_players: int = 1
var _side: int = 1
var _settle_ms: int = DEFAULT_SETTLE_MS
var _rate_slack_ms: int = 0
var _min_push_px: float = SHOTGUN_MIN_PUSH_PX
var _recoil_push: float = 0.0
var _tick: int = 0
var _start_ms: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _held_until: Dictionary[int, Dictionary] = { }
var _last_weapon_id: int = 0
var _commit_log: PackedStringArray = PackedStringArray()
var _ammo_log: PackedStringArray = PackedStringArray()
var _shot_log: PackedStringArray = PackedStringArray()
var _hits_applied: int = 0
## Balas anunciadas (cada perdigon cuenta) y cartuchos (el primer perdigon de cada disparo).
var _shots: int = 0
var _cartridges: int = 0
var _last_shot: WeaponMessages.Shot = null
var _burst_active: bool = false
var _burst_ticks: Array[int] = []
var _burst_arrivals_ms: Array[int] = []
var _push_results: PackedStringArray = PackedStringArray()
var _platform_results: PackedStringArray = PackedStringArray()
var _forged_sent: PackedStringArray = PackedStringArray()
var _expected_discards: Dictionary[int, int] = { }
var _wall: StaticBody2D = null
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 10800


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_weapons = _main.get_node("WeaponAuthority") as WeaponAuthority
	_sfx = _main.get_node("SfxPlayer") as SfxPlayer
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	process_priority = 100
	_shooter_id = CmdArgs.get_int("shooter", 0)
	_victim_id = CmdArgs.get_int("victim", 1)
	_settle_ms = CmdArgs.get_int("settle-ms", DEFAULT_SETTLE_MS)
	_rate_slack_ms = CmdArgs.get_int("rate-slack-ms", 0)
	_min_push_px = float(CmdArgs.get_int("min-push-px", roundi(SHOTGUN_MIN_PUSH_PX)))
	# Solo para medir: cambia en este proceso (en memoria, no en el archivo) el empujon de la escopeta.
	var recoil_override: int = CmdArgs.get_int("recoil-push", 0)
	if recoil_override > 0:
		ContentDB.get_weapon(ContentDB.WEAPON_SHOTGUN).recoil_push = float(recoil_override)
	_recoil_push = ContentDB.get_weapon(ContentDB.WEAPON_SHOTGUN).recoil_push
	_side = -1 if seed_value % 2 == 0 else 1
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
		_local_players = CmdArgs.get_int("local-players", 1) if _role == "host" else 1
	else:
		_main.start_local_game()
		_local_players = 3
	if _role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif _role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	metrics["role"] = _role
	metrics["recoil_push_used"] = _recoil_push
	metrics["side"] = _side
	_weapons.auto_pickup_enabled = false
	NetManager.session_ended.connect(_on_session_ended)
	_combat.hit_applied.connect(_on_hit_applied)
	_combat.hit_committed.connect(_on_hit_committed)
	_weapons.weapon_announced.connect(_on_weapon_announced)
	_weapons.shot_fired.connect(_on_shot_fired)
	_weapons.shot_triggered.connect(_on_shot_triggered)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	for player_id: int in _inputs:
		var input: PlayerInput = _inputs[player_id]
		input.end_tick()
		var held: Dictionary = _held_until.get(player_id, { })
		for button: StringName in held:
			var until: int = held[button]
			input.set_held(button, tick < until)
	stepped.emit()

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	if _role != "client":
		_flow.round_end_ms = 1500
		_flow.match_end_ms = 1500
		var wanted: int = _local_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	if not (PlayerRegistry.is_joined(_shooter_id) and PlayerRegistry.is_joined(_victim_id)):
		await _abort("no existen el tirador (%d) y la victima (%d)" % [_shooter_id, _victim_id])
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	var at_ms: int = await _step_uzi(1000)
	at_ms = await _step_shotgun(at_ms)
	at_ms = await _step_push(at_ms)
	at_ms = await _step_sniper(at_ms)
	await _until_ms(at_ms + 500)
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


## A: cuatro disparos que dan y una racha con el boton mantenido.
func _step_uzi(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place_pair()
	await _give_weapon_to(_shooter_id, from_ms, ContentDB.WEAPON_UZI)
	var weapon_id: int = _last_weapon_id
	var uzi: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_UZI)
	_expect(_weapons.get_holder(weapon_id) == _shooter_id, "A: el tirador no tiene la uzi")
	_expect(_weapons.get_ammo(weapon_id) == uzi.ammo, "A: la uzi no trae %d balas" % uzi.ammo)
	_aim(_shooter_id, Vector2(_side, 0.0))
	for index: int in UZI_HIT_SHOTS:
		var shot_ms: int = from_ms + 1500 + index * 700
		await _until_ms(shot_ms - 300)
		_place(_victim_id, _victim_base())
		await _until_ms(shot_ms)
		_shoot_at_victim(0.0)
		await _until_ms(shot_ms + 450)
		_expect_percent("A: tras %d disparos" % (index + 1), _victim_id, (index + 1) * UZI_TENTHS)
	_expect(_commit_log.size() == UZI_HIT_SHOTS, "A: se cerraron %d golpes" % _commit_log.size())
	_expect_percent("A: el tirador", _shooter_id, 0)
	if _owns(_victim_id):
		_expect(
			_hits_applied == UZI_HIT_SHOTS,
			"A: la victima reacciono a %d disparos" % _hits_applied,
		)
	var after_hits_ms: int = from_ms + 1500 + UZI_HIT_SHOTS * 700
	# La racha: boton mantenido al aire. 36 disparos a una cada 12 ticks caben en 36 * 12 - 6 ticks.
	_aim(_shooter_id, Vector2(-_side * 0.3, -1.0).normalized())
	# La racha se marca desde antes de que dispare nadie (entre el ultimo golpe y la racha no sale ningun
	# aviso): marcarla a la hora justa de la pulsacion hacia perder el primer aviso a quien llegaba tarde.
	_burst_active = true
	await _until_ms(after_hits_ms + 300)
	await _lag_observer()
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, UZI_BURST * uzi.fire_cooldown_ticks - 6)
	await _until_ms(after_hits_ms + 300 + UZI_BURST * 100 + 1500)
	_burst_active = false
	_check_burst()
	_expect(
		_shots == uzi.ammo,
		"A: se anunciaron %d disparos (se esperaban %d)" % [_shots, uzi.ammo],
	)
	_expect(_weapons.get_ammo(weapon_id) == 0, "A: quedan %d balas" % _weapons.get_ammo(weapon_id))
	_expect(
		" ".join(_ammo_log) == _expected_countdown(uzi.ammo),
		"A: municion %s" % " ".join(_ammo_log),
	)
	_expect_percent("A: tras la racha al aire", _victim_id, UZI_HIT_SHOTS * UZI_TENTHS)
	var held: HeldWeapon = _weapons.get_held_view(_shooter_id)
	_expect(
		held != null and not held.get_view().is_sight_visible(),
		"A: la uzi dibuja linea de mira",
	)
	return after_hits_ms + 300 + UZI_BURST * 100 + 1700


## B: un cartucho de la escopeta son 6 perdigones y un gasto de municion.
func _step_shotgun(from_ms: int) -> int:
	await _until_ms(from_ms)
	_host_remove_all()
	_place_pair()
	await _give_weapon_to(_shooter_id, from_ms + 300, ContentDB.WEAPON_SHOTGUN)
	var weapon_id: int = _last_weapon_id
	var shotgun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SHOTGUN)
	_expect(_weapons.get_holder(weapon_id) == _shooter_id, "B: el tirador no tiene la escopeta")
	_expect(
		_weapons.get_ammo(weapon_id) == shotgun.ammo,
		"B: la escopeta no trae %d" % shotgun.ammo,
	)
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	var commits_before: int = _commit_log.size()
	var shots_before: int = _shots
	var cartridges_before: int = _cartridges
	var base_ms: int = from_ms + 300 + GIVE_WINDOW_MS + 400
	for index: int in SHOTGUN_CARTRIDGES:
		var shot_ms: int = base_ms + index * 1800
		await _until_ms(shot_ms - 700)
		_place(_shooter_id, _shooter_base())
		_place(_victim_id, _close_victim_base())
		_aim(_shooter_id, Vector2(_side, 0.0))
		await _until_ms(shot_ms)
		_shoot_at_victim(0.0)
		await _until_ms(shot_ms + 900)
		var done: int = index + 1
		_expect(
			_shots == shots_before + done * shotgun.pellets,
			"B: tras %d cartuchos se anunciaron %d perdigones" % [done, _shots - shots_before],
		)
		_expect(
			_cartridges == cartridges_before + done,
			"B: tras %d cartuchos se contaron %d" % [done, _cartridges - cartridges_before],
		)
		_expect(
			_commit_log.size() == commits_before + done * shotgun.pellets,
			"B: tras %d cartuchos se cerraron %d golpes"
			% [done, _commit_log.size() - commits_before],
		)
		_expect_percent(
			"B: tras %d cartuchos" % done,
			_victim_id,
			percent_before + done * SHOTGUN_TENTHS,
		)
		_expect(
			_weapons.get_ammo(weapon_id) == shotgun.ammo - done,
			"B: la municion es %d tras %d cartuchos" % [_weapons.get_ammo(weapon_id), done],
		)
	_check_all_hits_landed(commits_before)
	_check_effects("B")
	var held: HeldWeapon = _weapons.get_held_view(_shooter_id)
	_expect(
		held != null and not held.get_view().is_sight_visible(),
		"B: la escopeta dibuja linea de mira",
	)
	# Pasado su alcance no da y el disparo acaba donde acaba el alcance.
	var far_ms: int = base_ms + SHOTGUN_CARTRIDGES * 1800 + 200
	await _until_ms(far_ms)
	_place(_shooter_id, Vector2(-_side * OUT_OF_RANGE_X, FLOOR_HIP_Y))
	_place(_victim_id, Vector2(_side * OUT_OF_RANGE_X, FLOOR_HIP_Y))
	_aim(_shooter_id, Vector2(_side, 0.0))
	percent_before = MatchState.get_percent_tenths(_victim_id)
	commits_before = _commit_log.size()
	await _until_ms(far_ms + _settle_ms + 500)
	_shoot_at_victim(0.0)
	await _until_ms(far_ms + _settle_ms + 1500)
	_expect(_commit_log.size() == commits_before, "B: un perdigon dio fuera de alcance")
	_expect_percent("B: fuera de alcance", _victim_id, percent_before)
	_expect(
		_last_shot != null and _last_shot.victim_id == WeaponMessages.NO_PLAYER
		and not _last_shot.impact and absf(_last_shot.distance - shotgun.max_range) < 1.5,
		"B: el ultimo perdigon no acaba en su alcance (%s)" % _describe_shot(_last_shot),
	)
	# Un perdigon que no sigue a ningun cartucho: el host lo descarta y no pasa nada.
	var ammo_before: int = _weapons.get_ammo(weapon_id)
	var shots_now: int = _shots
	if _owns(_shooter_id):
		var forged: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 900)
		forged.pellet = 1
		_forge_fire("perdigon suelto", forged)
	_expected_discards[WeaponAuthority.Discard.PELLET] = 1
	await _until_ms(far_ms + _settle_ms + 2100)
	_expect(_shots == shots_now, "B: un perdigon suelto salio como disparo")
	_expect(_weapons.get_ammo(weapon_id) == ammo_before, "B: un perdigon suelto gasto municion")
	if _role != "client":
		var expected: String = _describe_expected_discards()
		metrics["discards"] = _weapons.describe_discards()
		metrics["discards_expected"] = expected
		_expect(
			_weapons.describe_discards() == expected,
			"B: descartes del host '%s' (se esperaba '%s')"
			% [_weapons.describe_discards(), expected],
		)
	return far_ms + _settle_ms + 2300


## C: el cartucho empuja al tirador hacia atras. Desde el suelo y desde una plataforma a cinco
## distancias de su borde: solo se mide (el umbral es que el empujon sea de al menos 80 px).
func _step_push(from_ms: int) -> int:
	await _until_ms(from_ms)
	_host_remove_all()
	_place_pair()
	await _give_weapon_to(_shooter_id, from_ms + 300, ContentDB.WEAPON_SHOTGUN)
	var weapon_id: int = _last_weapon_id
	_expect(_weapons.get_holder(weapon_id) == _shooter_id, "C: el tirador no tiene la escopeta")
	var at_ms: int = from_ms + 300 + GIVE_WINDOW_MS + 400
	# Desde el suelo: a la izquierda (visto con el tirador a la derecha) de todos, mirando hacia fuera.
	await _until_ms(at_ms)
	_place(_shooter_id, Vector2(-_side * 200.0, FLOOR_HIP_Y))
	_place(_victim_id, Vector2(_side * (FAR_X - 120.0), FLOOR_HIP_Y))
	var away: Vector2 = Vector2(-_side, 0.0)
	_aim(_shooter_id, away)
	await _until_ms(at_ms + _settle_ms + 600)
	var push: float = await _fire_and_measure(away)
	_push_results.append("suelo:%.0f" % push)
	metrics["push_floor_px"] = snappedf(push, 0.1)
	if _owns(_shooter_id):
		_expect(
			push >= _min_push_px,
			(
				"UMBRAL DE EMPUJON (unica comprobacion roja conocida): el cartucho empujo al tirador "
				+ "%.1f px (minimo %.0f)" % [push, _min_push_px]
			),
		)
	at_ms += _settle_ms + 600 + 2000
	# Desde la plataforma: cerca de su borde de dentro, apuntando hacia fuera. El empujon lo lleva hacia
	# el centro del nivel: si se cae, cae al suelo (hacia fuera se iria al vacio y perderia una vida).
	var outward: Vector2 = Vector2(_side, 0.0)
	for distance: float in PLATFORM_EDGE_DISTANCES:
		await _until_ms(at_ms)
		_place(
			_shooter_id,
			Vector2(_side * (PLATFORM_CENTER_X - PLATFORM_HALF_WIDTH + distance), PLATFORM_HIP_Y),
		)
		_park_others()
		_place(_victim_id, Vector2(-_side * FAR_X, FLOOR_HIP_Y))
		_aim(_shooter_id, outward)
		await _until_ms(at_ms + _settle_ms + 900)
		var start_y: float = _spawner.get_player_center(_shooter_id).y
		var moved: float = await _fire_and_measure(outward, ON_PLATFORM_ABOVE_Y)
		var fell: bool = _spawner.get_player_center(_shooter_id).y > FELL_BELOW_Y
		_platform_results.append("%.0f:%.0f%s" % [distance, moved, "CAE" if fell else "-"])
		_expect(
			start_y < FELL_BELOW_Y,
			"C: el tirador no estaba sobre la plataforma (y=%.0f)" % start_y,
		)
		at_ms += _settle_ms + 900 + 3200
	metrics["push_platform"] = " ".join(_platform_results)
	_place_pair()
	return at_ms + 300


## C: dispara un cartucho y mide cuanto se aleja el tirador hacia atras (px) en PUSH_TICKS ticks. Cada
## proceso lo mide como ve al tirador (el suyo, o un titere). Solo cuenta mientras el centro sigue por
## encima de `until_y` (en la plataforma: lo que se empuja antes de caer, no lo que vuela cayendo).
func _fire_and_measure(aim_direction: Vector2, until_y: float = INF) -> float:
	var start: Vector2 = _spawner.get_player_center(_shooter_id)
	var back: Vector2 = -aim_direction.normalized()
	var best: float = 0.0
	_shoot_into_air(aim_direction)
	for tick: int in PUSH_TICKS:
		await stepped
		var center: Vector2 = _spawner.get_player_center(_shooter_id)
		if center.y < until_y:
			best = maxf(best, (center - start).dot(back))
	return best


## D: la linea de mira del sniper se ve y se corta en una pared; un disparo a 960 px es 18.0 % exacto.
## Va el ultimo: un disparo del sniper saca a la victima del nivel (la baja y reaparece), asi que se
## espera a que reaparezca y deje de ser invencible antes de acabar.
func _step_sniper(from_ms: int) -> int:
	await _until_ms(from_ms)
	_host_remove_all()
	_place_pair()
	await _give_weapon_to(_shooter_id, from_ms + 300, ContentDB.WEAPON_SNIPER)
	var weapon_id: int = _last_weapon_id
	var sniper: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SNIPER)
	_expect(_weapons.get_holder(weapon_id) == _shooter_id, "D: el tirador no tiene el sniper")
	_expect(_weapons.get_ammo(weapon_id) == sniper.ammo, "D: el sniper no trae %d" % sniper.ammo)
	# La linea de mira se corta en una pared: se espera a que el brazo (y el titere) se asienten.
	var wall_ms: int = from_ms + 300 + GIVE_WINDOW_MS + 300
	await _until_ms(wall_ms)
	_place(_shooter_id, Vector2(-_side * TARGET_DISTANCE, FLOOR_HIP_Y))
	_place(_victim_id, Vector2(-_side * FAR_X, FLOOR_HIP_Y))
	_aim(_shooter_id, Vector2(_side, 0.0))
	_wall = add_static_box(WALL)
	await _until_ms(wall_ms + _settle_ms + 1200)
	_check_sight_at_wall()
	_wall.queue_free()
	_wall = null
	await _until_ms(wall_ms + _settle_ms + 1700)
	var held: HeldWeapon = _weapons.get_held_view(_shooter_id)
	if held != null:
		var open: float = held.get_view().get_sight_length()
		metrics["sight_open_px"] = snappedf(open, 0.1)
		_expect(open > TARGET_DISTANCE, "D: sin pared la linea de mira mide solo %.0f px" % open)
	# El disparo: a 960 px, 18.0 % exacto.
	var shot_ms: int = wall_ms + _settle_ms + 2800
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	var commits_before: int = _commit_log.size()
	var shots_before: int = _shots
	await _until_ms(shot_ms - 700)
	_place_far_pair()
	_aim(_shooter_id, Vector2(_side, 0.0))
	await _until_ms(shot_ms - 200)
	_check_sight_visible("D: con el sniper apuntando a la victima")
	await _until_ms(shot_ms)
	_shoot_at_victim(0.0)
	await _until_ms(shot_ms + 900)
	_expect_percent("D: tras el disparo", _victim_id, percent_before + SNIPER_TENTHS)
	_expect(_shots == shots_before + 1, "D: se anunciaron %d disparos" % (_shots - shots_before))
	_expect(
		_commit_log.size() == commits_before + 1,
		"D: se cerraron %d golpes" % (_commit_log.size() - commits_before),
	)
	_expect(
		_weapons.get_ammo(weapon_id) == sniper.ammo - 1,
		"D: la municion es %d" % _weapons.get_ammo(weapon_id),
	)
	metrics["sniper_percent"] = "%.1f" % MatchState.get_percent(_victim_id)
	# Que la victima salga volando, reaparezca y se acabe su invencibilidad antes de cerrar.
	var settled_ms: int = (
		shot_ms + 900 + MatchRules.RESPAWN_DELAY_MS + MatchRules.INVINCIBLE_MS + 2500
	)
	await _until_ms(settled_ms)
	_place_pair()
	return settled_ms + 300

# --- Lo que hace cada proceso con sus jugadores ---


func _shooter_base() -> Vector2:
	return Vector2(-_side * TARGET_DISTANCE * 0.5, FLOOR_HIP_Y)


func _victim_base() -> Vector2:
	return Vector2(_side * TARGET_DISTANCE * 0.5, FLOOR_HIP_Y)


## La victima pegada al tirador (a SHOTGUN_DISTANCE de su base), para que entren los 6 perdigones.
func _close_victim_base() -> Vector2:
	return Vector2(_shooter_base().x + _side * SHOTGUN_DISTANCE, FLOOR_HIP_Y)


## Los dos en el suelo, a 300 px, cada uno en su lado.
func _place_pair() -> void:
	_park_others()
	_place(_shooter_id, _shooter_base())
	_place(_victim_id, _victim_base())


## Los dos en el suelo, a SNIPER_DISTANCE.
func _place_far_pair() -> void:
	_park_others()
	_place(_shooter_id, Vector2(-_side * SNIPER_DISTANCE * 0.5, FLOOR_HIP_Y))
	_place(_victim_id, Vector2(_side * SNIPER_DISTANCE * 0.5, FLOOR_HIP_Y))


## Los jugadores que no son ni el tirador ni la victima, al suelo en un extremo (nacen sobre una
## plataforma, a tiro de la escopeta). Se repite en cada recolocacion: solo mueve a quien se aparto.
func _park_others() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if player_id != _shooter_id and player_id != _victim_id:
			_place(player_id, Vector2(_side * FAR_X, FLOOR_HIP_Y))


## Lleva a un jugador de este proceso a ese sitio (su cadera), parado.
func _place(player_id: int, at: Vector2) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		return
	var offset: Vector2 = at - stickman.get_center()
	if offset.length() > 0.5:
		stickman.teleport(offset)
		stickman.set_uniform_velocity(Vector2.ZERO)


func _aim(player_id: int, direction: Vector2) -> void:
	if _inputs.has(player_id):
		_inputs[player_id].aim = direction


## (Proceso del tirador) Apunta al pecho de la victima tal como la ve ahora y aprieta el gatillo.
func _shoot_at_victim(off_degrees: float) -> Vector2:
	if not _owns(_shooter_id):
		return Vector2.ZERO
	var target: Vector2 = _spawner.get_player_center(_victim_id) + CHEST_OFFSET
	var aim: Vector2 = (target - _spawner.get_player_center(_shooter_id)).normalized()
	# Apuntando casi en vertical, el canon queda del lado al que mira el tirador: que mire hacia el
	# lado del blanco, o la boca del canon y la linea de tiro no casan.
	var shooter: Stickman = _spawner.get_stickman(_shooter_id)
	if absf(aim.x) <= Stickman.AIM_SIDE_DEADZONE * 3.0:
		shooter.set_facing(1 if target.x >= shooter.get_fist_position().x else -1)
	# La bala sale de la boca del canon, no del centro del tirador: unas vueltas bastan para afinar.
	# De cerca el canon se mueve tanto con el angulo que la iteracion sola oscila: se amortigua.
	for pass_index: int in 12:
		var origin: Vector2 = _weapons.get_shot_origin(_shooter_id, aim)
		if origin.is_finite():
			aim = (aim + (target - origin).normalized()).normalized()
	aim = aim.rotated(deg_to_rad(off_degrees) * _side)
	_inputs[_shooter_id].aim = aim
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 2)
	return aim


## (Proceso del tirador) Dispara hacia `direction` sin apuntar a nadie.
func _shoot_into_air(direction: Vector2) -> void:
	if not _owns(_shooter_id):
		return
	_inputs[_shooter_id].aim = direction
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 2)


func _press(player_id: int, button: StringName, ticks: int) -> void:
	if not _inputs.has(player_id):
		return
	var held: Dictionary = _held_until.get_or_add(player_id, { })
	held[button] = _tick + 1 + ticks
	_inputs[player_id].set_held(button, true)


func _host_remove_all() -> void:
	if _role == "client":
		return
	for weapon_id: int in _weapons.get_weapon_ids():
		_weapons.host_remove_weapon(weapon_id)


## El host suelta un arma de ese tipo sobre el sitio de ese jugador y se abre la recogida un rato.
func _give_weapon_to(player_id: int, from_ms: int, kind: int) -> void:
	await _until_ms(from_ms)
	if _role != "client":
		var x: float = _shooter_base().x if player_id == _shooter_id else _victim_base().x
		_weapons.host_spawn_weapon(kind, Vector2(x, DROP_Y))
	await _until_ms(from_ms + 100)
	await _lag_give()
	_weapons.auto_pickup_enabled = true
	await _until_ms(from_ms + GIVE_WINDOW_MS)
	_weapons.auto_pickup_enabled = false
	# La confirmacion del host (WEAPON_PICKED) llega despues de pedirla: se espera a verla (con plazo) en
	# lugar de mirar a la hora justa en que se cierra la ventana (con mala red llegaba despues).
	await _wait_until(_last_weapon_has_holder, GIVE_CONFIRM_TICKS, "que alguien recoja el arma")


## Verdadero cuando el ultimo arma anunciada ya tiene dueno en este proceso.
func _last_weapon_has_holder() -> bool:
	return _weapons.get_holder(_last_weapon_id) != WeaponAuthority.NO_PLAYER


## (Corrutina) Con --give-late=<ticks> (prueba de regresion), el proceso que NO es el host abre la
## recogida esos ticks mas tarde: pide el arma casi al final de la ventana y su confirmacion llega
## despues de la hora en que acaba.
func _lag_give() -> void:
	if not NetManager.is_host():
		await _wait(CmdArgs.get_int("give-late", 0))


## (Corrutina) Con --late=<ticks> (prueba de regresion), un proceso que NO es el tirador llega esos ticks
## tarde a la hora en que empieza la racha: el primer disparo ya le ha llegado.
func _lag_observer() -> void:
	if not _owns(_shooter_id):
		await _wait(CmdArgs.get_int("late", 0))


## Con --stall-ms=<ms> (prueba de regresion), un proceso que NO es el tirador se queda parado esos ms al
## ver el disparo 26 de la racha: los siguientes se le acumulan y le llegan juntos al terminar.
func _stall_in_burst() -> void:
	var stall_ms: int = CmdArgs.get_int("stall-ms", 0)
	if stall_ms > 0 and not _owns(_shooter_id) and _burst_arrivals_ms.size() == STALL_AT_SHOT:
		OS.delay_msec(stall_ms)


## Una peticion de disparo que el host aceptaria: el jugador dispara al aire desde su mano.
func _make_fire(player_id: int, weapon_id: int, shot_seq: int) -> WeaponMessages.Fire:
	var fire: WeaponMessages.Fire = WeaponMessages.Fire.new()
	fire.player_id = player_id
	fire.life_id = _spawner.get_life_id(player_id)
	fire.weapon_id = weapon_id
	fire.shot_seq = shot_seq
	fire.direction = Vector2(-_side * 0.3, -1.0).normalized()
	fire.origin = _weapons.get_hand_position(player_id) + fire.direction * 20.0
	fire.distance = _weapons.get_weapon_data(weapon_id).max_range
	return fire


func _forge_fire(label: String, fire: WeaponMessages.Fire) -> void:
	_forged_sent.append(label)
	NetManager.send_request(Protocol.Request.WEAPON_FIRE, WeaponMessages.encode_fire_request(fire))


func _describe_expected_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in WeaponAuthority.Discard.size():
		if _expected_discards.get(reason, 0) > 0:
			parts.append(
				"%s:%d" % [WeaponAuthority.DISCARD_NAMES[reason], _expected_discards[reason]]
			)
	return " ".join(parts)

# --- Medidas ---


func _on_weapon_announced(weapon_id: int) -> void:
	_last_weapon_id = weapon_id


func _on_shot_triggered(_player_id: int, _shot_seq: int) -> void:
	if _burst_active:
		_burst_ticks.append(_tick)


func _on_shot_fired(shot: WeaponMessages.Shot) -> void:
	_last_shot = shot
	_shot_log.append(
		"%d:P%d%s%s>%s:%d"
		% [
			shot.weapon_id,
			shot.player_id,
			"r" if shot.reflected else "",
			"+" if shot.follow_up else "",
			"-" if shot.victim_id == WeaponMessages.NO_PLAYER else str(shot.victim_id),
			shot.ammo,
		],
	)
	if shot.reflected:
		return
	_shots += 1
	if not shot.follow_up:
		_cartridges += 1
		_ammo_log.append(str(shot.ammo))
	if _burst_active:
		_burst_arrivals_ms.append(NetManager.now_ms())
		_stall_in_burst()


func _on_hit_applied(_hit: Protocol.HitEvent) -> void:
	_hits_applied += 1


func _on_hit_committed(commit: Protocol.HitCommit) -> void:
	_commit_log.append(
		"%d:%d>%d:%s:%d"
		% [
			commit.hit_id,
			commit.attacker_id,
			commit.victim_id,
			RESULT_NAMES[commit.result],
			commit.percent_tenths,
		],
	)


func _describe_shot(shot: WeaponMessages.Shot) -> String:
	if shot == null:
		return "ninguno"
	return "distancia %.1f, impacto %s, victima %d" % [shot.distance, shot.impact, shot.victim_id]


func _expected_countdown(ammo: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for left: int in range(ammo - 1, -1, -1):
		parts.append(str(left))
	return " ".join(parts)


## Los golpes de los cartuchos de la escopeta desde `first` fueron todos HIT.
func _check_all_hits_landed(first: int) -> void:
	for index: int in range(first, _commit_log.size()):
		_expect(
			_commit_log[index].contains(":HIT:"),
			"B: un perdigon no dio: %s" % _commit_log[index],
		)


## La racha de la uzi: en el tirador, por ticks (el intervalo no baja de la cadencia y salen al menos
## 10 por segundo); en todos, 30 avisos en 3 s (mas el margen de --rate-slack-ms).
func _check_burst() -> void:
	var cooldown: int = ContentDB.get_weapon(ContentDB.WEAPON_UZI).fire_cooldown_ticks
	if _owns(_shooter_id):
		_expect(
			_burst_ticks.size() == UZI_BURST,
			"A: el tirador apreto el gatillo %d veces en la racha" % _burst_ticks.size(),
		)
		if _burst_ticks.size() > 1:
			var shortest: int = 1 << 30
			for index: int in range(1, _burst_ticks.size()):
				shortest = mini(shortest, _burst_ticks[index] - _burst_ticks[index - 1])
			var span: int = _burst_ticks[-1] - _burst_ticks[0]
			var per_second: float = (_burst_ticks.size() - 1) * 120.0 / maxf(span, 1.0)
			metrics["burst_shortest_interval_ticks"] = shortest
			metrics["burst_shots_per_second"] = snappedf(per_second, 0.01)
			_expect(
				shortest >= cooldown,
				"A: dos disparos a %d ticks (cadencia %d)" % [shortest, cooldown],
			)
			_expect(
				per_second >= MIN_SHOTS_PER_SECOND - 0.01,
				"A: %.2f disparos por segundo (minimo %.0f)" % [per_second, MIN_SHOTS_PER_SECOND],
			)
	_expect(
		_burst_arrivals_ms.size() == UZI_BURST,
		"A: se vieron %d disparos en la racha (se esperaban %d)"
		% [_burst_arrivals_ms.size(), UZI_BURST],
	)
	if _burst_arrivals_ms.is_empty():
		return
	var first_ms: int = _burst_arrivals_ms[0]
	# Los mas avisos que caben en UN tramo de esa duracion de la racha, empezando en cualquiera de ellos: un
	# tiron de este proceso a mitad de la racha amontona los avisos y no cuenta contra los demas.
	var in_window: int = 0
	for start: int in _burst_arrivals_ms.size():
		var count: int = 0
		for index: int in range(start, _burst_arrivals_ms.size()):
			if _burst_arrivals_ms[index] - _burst_arrivals_ms[start] < UZI_WINDOW_MS + _rate_slack_ms:
				count += 1
		in_window = maxi(in_window, count)
	var seen_span: float = maxf(_burst_arrivals_ms[-1] - first_ms, 1.0) / 1000.0
	metrics["burst_seen_in_window"] = in_window
	metrics["burst_seen_per_second"] = snappedf((_burst_arrivals_ms.size() - 1) / seen_span, 0.01)
	_expect(
		in_window >= UZI_WINDOW_SHOTS,
		"A: en %d ms se vieron %d disparos (minimo %d)"
		% [UZI_WINDOW_MS + _rate_slack_ms, in_window, UZI_WINDOW_SHOTS],
	)


## Cada bala anunciada se dibujo una vez en este proceso; el fogonazo y el sonido, una por cartucho.
func _check_effects(moment: String) -> void:
	var fx: ShotFx = _weapons.get_shot_fx()
	_expect(
		fx.tracers_shown == _shots and fx.flashes_shown == _cartridges,
		"%s: %d trazos y %d fogonazos (se esperaban %d y %d)"
		% [moment, fx.tracers_shown, fx.flashes_shown, _shots, _cartridges],
	)
	# Cada arma tiene su disparo (SfxGuns): se suman los de todas las armas de fuego.
	var sounds: int = _sfx.count_requests(SfxGuns.SHOT_NAMES)
	_expect(
		sounds == _cartridges,
		"%s: el disparo sono %d veces (se esperaban %d)" % [moment, sounds, _cartridges],
	)


func _check_sight_visible(moment: String) -> void:
	var held: HeldWeapon = _weapons.get_held_view(_shooter_id)
	_expect(
		held != null and held.get_view().is_sight_visible(),
		"%s: no se ve la linea de mira" % moment,
	)


## Con una pared delante, la linea de mira acaba en su cara (cada proceso la dibuja con lo que ve).
func _check_sight_at_wall() -> void:
	var held: HeldWeapon = _weapons.get_held_view(_shooter_id)
	if held == null or not held.get_view().is_sight_visible():
		_expect(false, "D: no se ve la linea de mira ante la pared")
		return
	var muzzle: Vector2 = held.get_muzzle_position()
	var direction: Vector2 = held.get_direction()
	var face_x: float = -_side * WALL.size.x * 0.5
	var expected: float = (face_x - muzzle.x) / direction.x if absf(direction.x) > 0.1 else -1.0
	var drawn: float = held.get_view().get_sight_length()
	metrics["sight_wall_px"] = snappedf(drawn, 0.1)
	metrics["sight_wall_expected_px"] = snappedf(expected, 0.1)
	_expect(
		expected > 0.0 and absf(drawn - expected) <= SIGHT_TOLERANCE,
		"D: la linea de mira mide %.1f px y la pared esta a %.1f" % [drawn, expected],
	)


func _expect_percent(moment: String, player_id: int, tenths: int) -> void:
	_expect(
		MatchState.get_percent_tenths(player_id) == tenths,
		"%s: el jugador %d esta al %.1f %% (se esperaba %.1f)"
		% [moment, player_id, MatchState.get_percent(player_id), tenths / 10.0],
	)


func _record_final() -> void:
	var sim_on: bool = NetManager.is_online() and NetManager.get_net_sim().is_enabled()
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(_commit_log)
	metrics["ammo_log"] = " ".join(_ammo_log)
	metrics["shot_log"] = " ".join(_shot_log)
	metrics["weapons"] = "'%s'" % _weapons.describe()
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["net_sim"] = NetManager.get_net_sim().describe() if sim_on else "apagado"
	metrics["pushes"] = " ".join(_push_results)
	metrics["forged_sent"] = ", ".join(_forged_sent)
	metrics["shots_triggered"] = _weapons.shots_triggered
	metrics["shots_seen"] = _weapons.shots_seen
	metrics["cartridges"] = _cartridges
	metrics["bullets"] = _shots
	metrics["tracers_shown"] = _weapons.get_shot_fx().tracers_shown
	metrics["flashes_shown"] = _weapons.get_shot_fx().flashes_shown
	metrics["ignored_events"] = _weapons.ignored_events
	_expect(_weapons.ignored_events == 0, "%d eventos de armas no valian" % _weapons.ignored_events)
	_check_effects("final")
	_expect(
		_cartridges == EXPECTED_CARTRIDGES,
		"%d cartuchos en total (se esperaban %d)" % [_cartridges, EXPECTED_CARTRIDGES],
	)
	if _role != "client":
		metrics["shot_hits_opened"] = _weapons.shot_hits_opened
		var opened: int = UZI_HIT_SHOTS + 6 * SHOTGUN_CARTRIDGES + 1
		_expect(
			_weapons.shot_hits_opened == opened,
			"el host abrio %d golpes de bala (se esperaban %d)"
			% [_weapons.shot_hits_opened, opened],
		)
		_expect(_combat.get_total_discards() == 0, "CombatAuthority descarto algo")

# --- Jugadores ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if _local_players >= 2:
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	if _local_players >= 3:
		_expect(
			_join.join_device(InputRouter.DeviceKind.PAD, PAD_DEVICE),
			"el mando no pudo pedir su jugador",
		)
	await _wait_until(
		_own_players_are.bind(_local_players),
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


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _until_ms(offset_ms: int) -> void:
	while NetManager.now_ms() - _start_ms < offset_ms:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s', armas '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe(), _weapons.describe()],
			)
		await stepped
		waited += 1


func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	if _main.get_match_menu() != null and _main.get_match_menu().is_open():
		_main.get_match_menu().close()
	NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
