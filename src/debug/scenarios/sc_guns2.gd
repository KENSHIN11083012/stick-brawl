extends Scenario
## Las armas de fuego de la segunda tanda (ids 10 a 19), por el camino de verdad (Main, lobby,
## RoundFlow, WeaponAuthority, CombatAuthority). El mismo guion corre en local, en red 1+1 y con mala red:
## un jugador (el tirador) dispara a otro (la victima) y todos los procesos deben acabar con la misma
## municion, el mismo % y los mismos registros de disparos y golpes.
##
##   sin argumentos de red   partida local con tres jugadores (KB1, KB2 y un mando)
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto
##   --shooter=<id> --victim=<id>   quien dispara y quien recibe (por defecto 0 y 1)
##   --settle-ms=<n>         lo que se espera tras recolocar a alguien antes de dispararle (150 por
##                           defecto; con mala red hace falta mas: al rival se le ve mas tarde)
##   --rate-slack-ms=<n>     margen extra de las ventanas con las que un proceso AJENO al tirador cuenta
##                           los disparos de una racha (0 por defecto; con mala red llegan a rachas)
##   --give-late=<ticks>     (prueba de regresion, en red) el proceso que NO es el host abre la recogida
##                           esos ticks tarde al dar un arma (casi al final de la ventana).
## En local, las semillas pares ponen al tirador a la derecha (todo espejado).
##
## Todo va por la hora de red desde el inicio de la ronda. Pasos (cada uno con su arma):
##   A  revolver, Desert Eagle, AK-47, M1 y escopeta militar: el % exacto de cada bala (el dano del .tres),
##      la municion que baja de una en una, la cadencia (al ritmo del clic en revolver y M1; la racha del
##      AK-47) y cuanto retrocede el tirador (se mide)
##   B  M16: cada pulsacion son 3 balas seguidas (3.5 % cada una, 90 de municion, 4 ticks entre balas,
##      30 entre rafagas); pulsando de mas no sale mas deprisa; peticiones falsas de bala de rafaga
##      sin rafaga o fuera de orden, y una primera bala antes de la cadencia, descartadas
##   C  pistola dorada: no gasta (22 disparos con 1 bala de cargador), 8.5 % por bala, y su bala explota
##      al dar en el suelo: 3.0 % a quien queda a menos de 70 px (la victima, y el propio tirador sin
##      atacante), no a quien ya recibio la bala; el HUD escribe INF
##   D  minigun: 3.0 % por bala, 30 balas por segundo, imprecisa (hasta 7 grados, patron fijo) y cada bala
##      empuja al tirador hacia atras: apuntando abajo se vuela (se mide cuanto sube)
##   E  laser: 2.5 % por bala, pero la bala lanza lejos a la victima (se mide) y empuja el arma suelta
##      que cruza (despierta y se mueve; todos los procesos ven el mismo reposo final)
##   F  bouncer: entre dos paredes a 20 grados rebota 6 veces (7 puntos, los mismos en el tirador, en el
##      host y en los demas); de frente a una pared vuelve por la misma linea y da al propio tirador
##      (8.5 %, golpe sin atacante); rebotando en el suelo da a la victima (8.5 %); peticiones falsas
##
## Semillas 100 o mas: capturas para mirar con -Visual (no van al gate).
##   101   las diez armas en fila sobre el nivel de prueba, con su nombre
##   102 a 111   el jugador 0 con el arma de id 10 a 19 en la mano, apuntando arriba a la derecha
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
## Lo que se espera a ver el anuncio de un arma suelta (1 s).
const ANNOUNCE_TICKS: int = 120
## Cadera de un jugador de pie en el suelo del nivel de prueba, y separacion entre los dos.
const FLOOR_HIP_Y: float = -56.0
const TARGET_DISTANCE: float = 220.0
const CLOSE_DISTANCE: float = 130.0
const FAR_X: float = 600.0
## Del centro de la cadera al centro del pecho: a donde se apunta.
const CHEST_OFFSET: Vector2 = Vector2(0.0, -27.0)
const DEFAULT_SETTLE_MS: int = 150
## A que distancia (px) de donde la acaban de poner hay que haber visto a la victima para dar por visto
## su teletransporte, cuantos ticks despues de verla ahi se le puede disparar (los hurtbox de un titere
## llegan al motor de fisicas un tick despues que su pose) y lo mas que se retrasa un disparo esperando
## a verla (ms): si no llega a verse, es un fallo. Igual que en sc_pistol.gd.
const SEEN_RADIUS: float = 40.0
const SEEN_TICKS: int = 3
const SEEN_WAIT_MS: int = 150
const CORNER: Vector2 = Vector2(60.0, 60.0)
const MIN_RECOIL_PX: float = 3.0
## Semillas de captura: la fila de armas y, de ahi en adelante, una arma en la mano (SHOT_SEED + 1 = id 10).
const SHOT_SEED: int = 101
const ROW_SPACING: float = 96.0
const ROW_Y: float = -330.0
const HOLD_AIM: Vector2 = Vector2(0.72, -0.69)
const VIEW_HOLD: Rect2 = Rect2(-10.0, -300.0, 480.0, 270.0)
## Minigun apuntando abajo: lo que sube el tirador en LIFT_TICKS ticks (se fija tras medirlo).
const LIFT_TICKS: int = 150
const MIN_LIFT_PX: float = 100.0
## Laser: lo que se aleja la victima en LAUNCH_TICKS ticks tras UNA bala, y lo que se mueve un arma suelta.
const LAUNCH_TICKS: int = 150
const MIN_LAUNCH_PX: float = 150.0
const MIN_OBJECT_PUSH_PX: float = 80.0
## Bouncer: pasillo de dos paredes (caras en x = +-170) y diferencia maxima (px) entre el recorrido que
## calcula el tirador y el que anuncia el host.
const CORRIDOR_HALF: float = 170.0
const WALL_THICKNESS: float = 20.0
const WALL_HEIGHT: float = 1500.0
const PATH_TOLERANCE: float = 1.0
const BOUNCE_DEGREES: float = 20.0
const RECOIL_TICKS: int = 90
## Racha del AK-47: 28 balas a una cada 14 ticks (8.57 por segundo).
const AK_MIN_SHOTS_PER_SECOND: float = 8.0
const AK_WINDOW_MS: int = 3000
const AK_WINDOW_SHOTS: int = 24

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _sfx: SfxPlayer = null
## Sonidos de disparo que se esperan, por nombre (cada cartucho suena una vez, con el sonido de su
## arma), y "pings" de rebote.
var _sounds_expected: Dictionary[StringName, int] = { }
var _pings_expected: int = 0
var _blasts_expected: int = 0
var _role: String = "local"
var _shooter_id: int = 0
var _victim_id: int = 1
var _local_players: int = 1
var _side: int = 1
var _settle_ms: int = DEFAULT_SETTLE_MS
var _rate_slack_ms: int = 0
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
## Balas anunciadas (cada perdigon cuenta) y disparos (el primer perdigon de cada bala).
var _shots: int = 0
var _cartridges: int = 0
var _expected_cartridges: int = 0
var _expected_bullets: int = 0
var _expected_hits: int = 0
var _last_shot: WeaponMessages.Shot = null
var _trigger_ticks: Array[int] = []
var _arrivals_ms: Array[int] = []
var _recording: bool = false
var _record_dirs: bool = false
var _shot_angles: Array[float] = []
var _recoil_results: PackedStringArray = PackedStringArray()
var _forged_sent: PackedStringArray = PackedStringArray()
var _walls: Array[StaticBody2D] = []
var _path_log: PackedStringArray = PackedStringArray()
var _path_deviation: float = -1.0
var _expected_discards: Dictionary[int, int] = { }
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 20400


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
	if seed_value >= SHOT_SEED:
		await _run_shots()
		return
	var at_ms: int = 1000
	at_ms = await _step_revolver(at_ms)
	at_ms = await _step_eagle(at_ms)
	at_ms = await _step_ak47(at_ms)
	at_ms = await _step_m1(at_ms)
	at_ms = await _step_military(at_ms)
	at_ms = await _step_m16(at_ms)
	at_ms = await _step_gold(at_ms)
	at_ms = await _step_minigun(at_ms)
	at_ms = await _step_laser(at_ms)
	at_ms = await _step_bouncer(at_ms)
	await _until_ms(at_ms + 500)
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()

# --- Capturas


func _run_shots() -> void:
	_weapons.auto_pickup_enabled = false
	_park_others()
	if seed_value == SHOT_SEED:
		var entities: Node = _main.get_node("World/Entities")
		var ids: Array[int] = [10, 11, 12, 13, 14, 15, 16, 17, 18, 19]
		var first_x: float = -ROW_SPACING * (ids.size() - 1) * 0.5
		for index: int in ids.size():
			var gun: WeaponData = ContentDB.get_weapon(ids[index])
			var view: WeaponView = WeaponView.create(gun)
			entities.add_child(view)
			var at: Vector2 = Vector2(first_x + index * ROW_SPACING, ROW_Y)
			# La empunadura en `at`, centrada en la caja: se resta el centro del arma.
			view.place(at - Vector2(gun.body_center.x, 0.0), 0.0)
			var label: Label = Label.new()
			label.text = gun.display_name
			label.add_theme_font_size_override("font_size", 13)
			label.position = at + Vector2(-ROW_SPACING * 0.45, 34.0 + (index % 2) * 18.0)
			entities.add_child(label)
		frame_camera(Rect2(-ROW_SPACING * 5.2, ROW_Y - 200.0, ROW_SPACING * 10.4, 560.0))
		await _wait(320)
		_close()
		return
	var kind: int = 10 + seed_value - SHOT_SEED - 1
	var gun: WeaponData = ContentDB.get_weapon(kind)
	if gun == null:
		_problems.append("la semilla %d no tiene arma" % seed_value)
		_close()
		return
	_place(_shooter_id, Vector2(120.0, FLOOR_HIP_Y))
	_place(_victim_id, Vector2(-450.0, FLOOR_HIP_Y))
	frame_camera(VIEW_HOLD)
	await _wait(30)
	_weapons.host_spawn_weapon(kind, Vector2(120.0, DROP_Y))
	_aim(_shooter_id, HOLD_AIM)
	await _wait(70)
	_weapons.auto_pickup_enabled = true
	await _wait(120)
	_weapons.auto_pickup_enabled = false
	await _wait(120)
	_expect(_weapons.get_held_view(_shooter_id) != null, "el jugador no lleva el arma %d" % kind)
	_close()

# --- A: armas de datos


## Revolver: 6 balas. Dos que dan (8.5 % exacto cada una) y cuatro al aire pulsadas cada 10 ticks, tan
## deprisa como la cadencia deja (8): salen las cuatro y se acaba el cargador.
func _step_revolver(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_REVOLVER)
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_REVOLVER, "A revolver")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	at_ms = await _hit_series("A revolver", weapon_id, gun, 2, at_ms)
	# Al aire, al ritmo del clic: una pulsacion cada 10 ticks (83 ms).
	_aim(_shooter_id, Vector2(-_side * 0.3, -1.0).normalized())
	_trigger_ticks.clear()
	_recording = true
	var shots_before: int = _shots
	for index: int in 4:
		await _until_ms(at_ms + index * 83)
		_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 1)
	await _until_ms(at_ms + 4 * 83 + 600)
	_recording = false
	_expect(
		_shots - shots_before == 4,
		"A revolver: al ritmo del clic salieron %d de 4 disparos" % (_shots - shots_before),
	)
	_expected_cartridges += 4
	_expect(
		_weapons.get_ammo(weapon_id) == 0,
		"A revolver: quedan %d balas" % _weapons.get_ammo(weapon_id),
	)
	_check_trigger_gap("A revolver", gun)
	# Vacio: el siguiente clic es en seco.
	var dry_before: int = _weapons.dry_clicks
	await _until_ms(at_ms + 4 * 83 + 700)
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 1)
	await _until_ms(at_ms + 4 * 83 + 1000)
	if _owns(_shooter_id):
		_expect(_weapons.dry_clicks == dry_before + 1, "A revolver: sin balas no hizo clic en seco")
	return at_ms + 4 * 83 + 1200


## Desert Eagle: 15 balas. Dos que dan (17.0 % exacto cada una); cuanto retrocede el tirador se mide.
func _step_eagle(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_DESERT_EAGLE)
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_DESERT_EAGLE, "A eagle")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	at_ms = await _hit_series("A eagle", weapon_id, gun, 2, at_ms)
	at_ms = await _measure_recoil("A eagle", gun, at_ms)
	return at_ms


## AK-47: 30 balas. Dos que dan (5.5 % exacto) y una racha con el boton mantenido hasta vaciar el
## cargador, a mas de 8 disparos por segundo.
func _step_ak47(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_AK47)
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_AK47, "A ak47")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	at_ms = await _hit_series("A ak47", weapon_id, gun, 2, at_ms)
	at_ms = await _measure_recoil("A ak47", gun, at_ms)
	var left: int = _weapons.get_ammo(weapon_id)
	_expect(
		left == gun.ammo - 3,
		"A ak47: quedan %d balas (se esperaban %d)" % [left, gun.ammo - 3],
	)
	# La racha: boton mantenido al aire hasta vaciar el cargador.
	_aim(_shooter_id, Vector2(-_side * 0.3, -1.0).normalized())
	await _until_ms(at_ms)
	_trigger_ticks.clear()
	_arrivals_ms.clear()
	_recording = true
	var shots_before: int = _shots
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, (left + 3) * gun.fire_cooldown_ticks)
	await _until_ms(at_ms + (left + 3) * 117 + 1500)
	_recording = false
	_expect(
		_shots - shots_before == left,
		"A ak47: la racha dio %d disparos (%d)" % [_shots - shots_before, left],
	)
	_expected_cartridges += left
	_expect(
		_weapons.get_ammo(weapon_id) == 0,
		"A ak47: quedan %d balas" % _weapons.get_ammo(weapon_id),
	)
	_check_burst_rate("A ak47", gun, left, AK_MIN_SHOTS_PER_SECOND)
	return at_ms + (left + 3) * 117 + 1700


## M1: 8 balas. Dos que dan (9.5 % exacto) y seis pulsadas cada 8 ticks, tan deprisa como la cadencia
## (6 ticks) deja.
func _step_m1(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_M1)
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_M1, "A m1")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	at_ms = await _hit_series("A m1", weapon_id, gun, 2, at_ms)
	_aim(_shooter_id, Vector2(-_side * 0.3, -1.0).normalized())
	_trigger_ticks.clear()
	_recording = true
	var shots_before: int = _shots
	for index: int in 6:
		await _until_ms(at_ms + index * 67)
		_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 1)
	await _until_ms(at_ms + 6 * 67 + 600)
	_recording = false
	_expect(
		_shots - shots_before == 6,
		"A m1: al ritmo del clic salieron %d de 6 disparos" % (_shots - shots_before),
	)
	_expected_cartridges += 6
	_expect(
		_weapons.get_ammo(weapon_id) == 0,
		"A m1: quedan %d balas" % _weapons.get_ammo(weapon_id),
	)
	_check_trigger_gap("A m1", gun)
	return at_ms + 6 * 67 + 800


## Escopeta militar: 10 cartuchos de 5 perdigones. Dos pegados al rival: 5 golpes y 7.5 % exacto por
## cartucho; un cartucho a 400 px tambien da (el abanico es estrecho); pasado su alcance no da.
func _step_military(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_MILITARY_SHOTGUN)
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_MILITARY_SHOTGUN, "A military")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	var commits_before: int = _commit_log.size()
	var shots_before: int = _shots
	for index: int in 2:
		var shot_ms: int = at_ms + index * 1800
		await _until_ms(shot_ms - 700)
		_place(_shooter_id, _shooter_base())
		_place(_victim_id, _close_victim_base())
		_aim(_shooter_id, Vector2(_side, 0.0))
		await _until_shot("A military", _close_victim_base(), shot_ms)
		_shoot_at_victim(0.0)
		await _until_ms(shot_ms + 900)
		var done: int = index + 1
		_expect(
			_shots == shots_before + done * gun.pellets,
			"A military: tras %d cartuchos se anunciaron %d perdigones"
			% [done, _shots - shots_before],
		)
		_expect(
			_commit_log.size() == commits_before + done * gun.pellets,
			"A military: tras %d cartuchos se cerraron %d golpes"
			% [done, _commit_log.size() - commits_before],
		)
		_expect_percent(
			"A military: tras %d cartuchos" % done,
			_victim_id,
			percent_before + done * roundi(gun.damage * gun.pellets * 10.0),
		)
		_expect(
			_weapons.get_ammo(weapon_id) == gun.ammo - done,
			"A military: la municion es %d tras %d" % [_weapons.get_ammo(weapon_id), done],
		)
	_expected_cartridges += 2
	_expected_bullets += 2 * gun.pellets
	_expected_hits += 2 * gun.pellets
	for index: int in range(commits_before, _commit_log.size()):
		_expect(
			_commit_log[index].contains(":HIT:"),
			"A military: un perdigon no dio: %s" % _commit_log[index],
		)
	at_ms += 2 * 1800 + 200
	# A 400 px el abanico estrecho sigue dando a un cuerpo: 5 perdigones, todos al pecho.
	await _until_ms(at_ms)
	percent_before = MatchState.get_percent_tenths(_victim_id)
	commits_before = _commit_log.size()
	shots_before = _shots
	var mid_victim: Vector2 = Vector2(_shooter_base().x + _side * 400.0, FLOOR_HIP_Y)
	_place(_shooter_id, _shooter_base())
	_place(_victim_id, mid_victim)
	_aim(_shooter_id, Vector2(_side, 0.0))
	await _until_shot("A military (400 px)", mid_victim, at_ms + _settle_ms + 300)
	_shoot_at_victim(0.0)
	await _until_ms(at_ms + _settle_ms + 1300)
	var landed: int = _commit_log.size() - commits_before
	metrics["military_pellets_at_400"] = landed
	_expect(
		_shots - shots_before == gun.pellets,
		"A military (400 px): %d perdigones" % (_shots - shots_before),
	)
	_expect(landed >= 3, "A military (400 px): solo %d perdigones dieron" % landed)
	_expected_cartridges += 1
	_expected_bullets += gun.pellets
	_expected_hits += landed
	# Pasado su alcance no da y el disparo acaba donde acaba el alcance.
	at_ms += _settle_ms + 1500
	await _until_ms(at_ms)
	# Cada uno a esta distancia del centro: la boca del canon queda a mas del alcance del rival.
	var out_x: float = gun.max_range * 0.5 + 120.0
	_place(_shooter_id, Vector2(-_side * out_x, FLOOR_HIP_Y))
	_place(_victim_id, Vector2(_side * out_x, FLOOR_HIP_Y))
	_aim(_shooter_id, Vector2(_side, 0.0))
	percent_before = MatchState.get_percent_tenths(_victim_id)
	commits_before = _commit_log.size()
	await _until_ms(at_ms + _settle_ms + 500)
	_shoot_at_victim(0.0)
	await _until_ms(at_ms + _settle_ms + 1500)
	_expect(_commit_log.size() == commits_before, "A military: un perdigon dio fuera de alcance")
	_expect_percent("A military: fuera de alcance", _victim_id, percent_before)
	_expect(
		_last_shot != null and _last_shot.victim_id == WeaponMessages.NO_PLAYER
		and absf(_last_shot.distance - gun.max_range) < 1.5,
		"A military: el ultimo perdigon no acaba en su alcance (%s)" % _describe_shot(_last_shot),
	)
	_expected_cartridges += 1
	_expected_bullets += gun.pellets
	return at_ms + _settle_ms + 1700

# --- B: rafaga


## M16: cada pulsacion saca 3 balas seguidas. Una rafaga que da (10.5 % exacto y 3 de municion), tres
## rafagas pulsando de mas (9 balas: la cadencia entre rafagas la marca el arma) y peticiones falsas.
func _step_m16(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_M16)
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_M16, "B m16")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	# Una rafaga al rival.
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	var commits_before: int = _commit_log.size()
	var shots_before: int = _shots
	var ammo_before: int = _weapons.get_ammo(weapon_id)
	await _until_ms(at_ms - 700)
	_place(_shooter_id, _shooter_base())
	_place(_victim_id, _victim_base())
	_aim(_shooter_id, Vector2(_side, 0.0))
	await _until_shot("B m16", _victim_base(), at_ms)
	_trigger_ticks.clear()
	_recording = true
	_shoot_at_victim(0.0)
	await _until_ms(at_ms + 900)
	_recording = false
	_expect(
		_shots - shots_before == 3,
		"B m16: una pulsacion saco %d balas" % (_shots - shots_before),
	)
	_expect(
		_commit_log.size() - commits_before == 3,
		"B m16: se cerraron %d golpes" % (_commit_log.size() - commits_before),
	)
	_expect_percent(
		"B m16: tras una rafaga",
		_victim_id,
		percent_before + 3 * roundi(gun.damage * 10.0),
	)
	_expect(
		_weapons.get_ammo(weapon_id) == ammo_before - 3,
		"B m16: la municion es %d" % _weapons.get_ammo(weapon_id),
	)
	_check_burst_shape("B m16", gun, 3)
	_expected_cartridges += 3
	_expected_bullets += 3
	_expected_hits += 3
	at_ms += 1200
	# Pulsando de mas: una pulsacion cada 16 ticks durante 5 pulsaciones. Entran la 1.a, la 3.a (a los
	# 32 ticks, pasada la cadencia de 30) y la 5.a (a los 64): tres rafagas, nueve balas.
	await _until_ms(at_ms)
	_place_pair()
	_aim(_shooter_id, Vector2(-_side * 0.3, -1.0).normalized())
	await _until_ms(at_ms + _settle_ms)
	shots_before = _shots
	_trigger_ticks.clear()
	_recording = true
	for index: int in 5:
		_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 1)
		await _wait(16)
	await _until_ms(at_ms + _settle_ms + 1800)
	_recording = false
	_expect(
		_shots - shots_before == 9,
		"B m16: pulsando de mas salieron %d balas (9)" % (_shots - shots_before),
	)
	_expect(
		_weapons.get_ammo(weapon_id) == ammo_before - 12,
		"B m16: la municion es %d" % _weapons.get_ammo(weapon_id),
	)
	_check_burst_shape("B m16 pulsando de mas", gun, 9)
	_expected_cartridges += 9
	_expected_bullets += 9
	at_ms += _settle_ms + 2000
	# Peticiones falsas (las manda el proceso del tirador).
	await _until_ms(at_ms)
	if _owns(_shooter_id):
		for index: int in [1, 2, 7]:
			var forged: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 900 + index)
			forged.burst = index
			_forge_fire("bala %d de rafaga sin rafaga" % index, forged)
	_expected_discards[WeaponAuthority.Discard.BURST] = 3
	await _until_ms(at_ms + 500)
	# Una primera bala falsa justo despues de una rafaga de verdad: antes de la cadencia.
	shots_before = _shots
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 1)
	await _wait(2)
	# Con mala red las dos peticiones pueden llegar al host con otro hueco entre ellas: no se prueba.
	if _rate_slack_ms == 0:
		if _owns(_shooter_id):
			_forge_fire(
				"primera bala antes de la cadencia",
				_make_fire(_shooter_id, weapon_id, 950),
			)
		_expected_discards[WeaponAuthority.Discard.FIRE_RATE] = 1
	await _until_ms(at_ms + 1800)
	_expect(
		_shots - shots_before == 3,
		"B m16: tras la peticion falsa hay %d balas nuevas (3)" % (_shots - shots_before),
	)
	_expected_cartridges += 3
	_expected_bullets += 3
	_expect(
		_weapons.get_ammo(weapon_id) == ammo_before - 15,
		"B m16: la municion final es %d" % _weapons.get_ammo(weapon_id),
	)
	if _role != "client":
		var expected: String = _describe_expected_discards()
		metrics["discards"] = _weapons.describe_discards()
		metrics["discards_expected"] = expected
		_expect(
			_host_discards() == expected,
			"B m16: descartes del host '%s' (se esperaba '%s')" % [_host_discards(), expected],
		)
	return at_ms + 2000

# --- C: municion infinita y bala explosiva


## Pistola dorada. El cargador se deja en 1 bala (en memoria, en todos los procesos): sigue disparando.
func _step_gold(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_GOLD_PISTOL)
	gun.ammo = 1
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_GOLD_PISTOL, "C gold")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	_expect(gun.infinite_ammo and not gun.uses_ammo(), "C gold: la pistola dorada gasta municion")
	_expect(
		AmmoHud.get_ammo_text(_weapons, _shooter_id) == AmmoHud.INFINITE_TEXT,
		"C gold: el HUD no escribe INF",
	)
	# Dos balas que dan: 8.5 % exacto, la municion no baja y la explosion no alcanza a nadie.
	var blasts_before: int = _weapons.blast_hits_opened
	var commits_before: int = _commit_log.size()
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	for index: int in 2:
		var shot_ms: int = at_ms + index * 1800
		await _until_ms(shot_ms - 700)
		_place_pair()
		_aim(_shooter_id, Vector2(_side, 0.0))
		await _until_shot("C gold", _victim_base(), shot_ms)
		_shoot_at_victim(0.0)
		await _until_ms(shot_ms + 900)
		_expect_percent(
			"C gold: tras %d balas" % (index + 1),
			_victim_id,
			percent_before + (index + 1) * roundi(gun.damage * 10.0),
		)
		_expect(
			_weapons.get_ammo(weapon_id) == 1,
			"C gold: la municion es %d" % _weapons.get_ammo(weapon_id),
		)
	_expect(
		_commit_log.size() == commits_before + 2,
		"C gold: se cerraron %d golpes" % (_commit_log.size() - commits_before),
	)
	_expect(
		_weapons.blast_hits_opened == blasts_before,
		"C gold: la explosion alcanzo a alguien al dar en un cuerpo",
	)
	_expected_cartridges += 2
	_expected_bullets += 2
	_expected_hits += 2
	at_ms += 2 * 1800 + 200
	# La bala da en el suelo a 25 px de la victima: la explosion le da 3.0 % y la empuja.
	await _until_ms(at_ms - 700)
	_place_pair()
	_aim(_shooter_id, Vector2(_side, 0.0))
	percent_before = MatchState.get_percent_tenths(_victim_id)
	commits_before = _commit_log.size()
	var applied_before: int = _hits_applied
	var shots_before: int = _shots
	var target: Vector2 = Vector2(_victim_base().x - _side * 25.0, 0.0)
	await _until_shot("C gold (explosion)", _victim_base(), at_ms)
	_shoot_at_point(target)
	await _until_ms(at_ms + 900)
	_expect(
		_shots - shots_before == 1,
		"C gold: la bala al suelo salio %d veces" % (_shots - shots_before),
	)
	_expect(
		_last_shot != null and _last_shot.victim_id == WeaponMessages.NO_PLAYER
		and _last_shot.impact,
		"C gold: la bala al suelo no acaba en el mundo (%s)" % _describe_shot(_last_shot),
	)
	_expect_percent(
		"C gold: tras la explosion junto a la victima",
		_victim_id,
		percent_before + roundi(gun.blast_damage * 10.0),
	)
	_expect(
		_commit_log.size() == commits_before + 1,
		"C gold: la explosion cerro %d golpes" % (_commit_log.size() - commits_before),
	)
	_expect(
		_commit_log[-1].contains(":%d>%d:HIT:" % [_shooter_id, _victim_id]),
		"C gold: el golpe de la explosion no es del tirador: %s" % _commit_log[-1],
	)
	_expect(
		_weapons.blast_hits_opened == blasts_before + 1 or _role == "client",
		"C gold: el host abrio %d golpes de explosion"
		% (_weapons.blast_hits_opened - blasts_before),
	)
	if _owns(_victim_id):
		_expect(
			_hits_applied > applied_before,
			"C gold: la victima no recibio el empujon de la explosion",
		)
	_expected_cartridges += 1
	_expected_bullets += 1
	at_ms += 1900
	# La bala da en el suelo a 30 px de los pies del propio tirador: se hace dano a si mismo, sin atacante.
	await _until_ms(at_ms - 700)
	_place_pair()
	percent_before = MatchState.get_percent_tenths(_shooter_id)
	commits_before = _commit_log.size()
	shots_before = _shots
	target = Vector2(_shooter_base().x + _side * 30.0, 0.0)
	await _until_ms(at_ms)
	_shoot_at_point(target)
	await _until_ms(at_ms + 900)
	_expect(
		_shots - shots_before == 1,
		"C gold: la bala a los pies salio %d veces" % (_shots - shots_before),
	)
	_expect_percent(
		"C gold: el tirador tras su propia explosion",
		_shooter_id,
		percent_before + roundi(gun.blast_damage * 10.0),
	)
	_expect(
		_commit_log.size() == commits_before + 1,
		"C gold: la explosion propia cerro %d golpes" % (_commit_log.size() - commits_before),
	)
	_expect(
		_commit_log[-1].contains(":-1>%d:HIT:" % _shooter_id),
		"C gold: el golpe propio tiene atacante: %s" % _commit_log[-1],
	)
	_expected_cartridges += 1
	_expected_bullets += 1
	at_ms += 1900
	# Sin limite: 22 balas al aire con 1 de cargador, pulsando cada 10 ticks.
	await _until_ms(at_ms - 400)
	_place_pair()
	_aim(_shooter_id, Vector2(-_side * 0.3, -1.0).normalized())
	await _until_ms(at_ms)
	shots_before = _shots
	_trigger_ticks.clear()
	_recording = true
	for index: int in 22:
		_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 1)
		await _wait(10)
	await _until_ms(at_ms + 22 * 84 + 1200)
	_recording = false
	_expect(
		_shots - shots_before == 22,
		"C gold: salieron %d de 22 balas" % (_shots - shots_before),
	)
	_expect(
		_weapons.get_ammo(weapon_id) == 1,
		"C gold: tras 22 balas la municion es %d" % _weapons.get_ammo(weapon_id),
	)
	_check_trigger_gap("C gold", gun)
	_expected_cartridges += 22
	_expected_bullets += 22
	if _role != "client":
		metrics["blast_hits_opened"] = _weapons.blast_hits_opened
		_expect(
			_weapons.blast_hits_opened == blasts_before + 2,
			"C gold: el host abrio %d golpes de explosion (2)"
			% (_weapons.blast_hits_opened - blasts_before),
		)
	return at_ms + 22 * 84 + 1400

# --- D: retroceso que hace volar


## Minigun. Primero sin imprecision (en memoria): dos balas dan 3.0 % exacto cada una. Despues, con
## ella: 60 ticks con el boton mantenido apuntando abajo desde el suelo.
func _step_minigun(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_MINIGUN)
	var inaccuracy: float = gun.inaccuracy_degrees
	gun.inaccuracy_degrees = 0.0
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_MINIGUN, "D minigun")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	at_ms = await _hit_series("D minigun", weapon_id, gun, 2, at_ms)
	gun.inaccuracy_degrees = inaccuracy
	await _until_ms(at_ms)
	_place_pair()
	_aim(_shooter_id, Vector2.DOWN)
	await _until_ms(at_ms + _settle_ms + 600)
	var start: Vector2 = _spawner.get_player_center(_shooter_id)
	var shots_before: int = _shots
	var ammo_before: int = _weapons.get_ammo(weapon_id)
	_trigger_ticks.clear()
	_shot_angles.clear()
	_recording = true
	_record_dirs = true
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 60)
	var best: float = 0.0
	for tick: int in LIFT_TICKS:
		await stepped
		best = maxf(best, start.y - _spawner.get_player_center(_shooter_id).y)
	await _until_ms(at_ms + _settle_ms + 600 + 2500)
	_recording = false
	_record_dirs = false
	var bullets: int = _shots - shots_before
	metrics["minigun_lift_px"] = snappedf(best, 0.1)
	metrics["minigun_bullets"] = bullets
	_expect(
		bullets >= 14 and bullets <= 17,
		"D minigun: 60 ticks con el boton mantenido sacaron %d balas (15)" % bullets,
	)
	_expect(
		_weapons.get_ammo(weapon_id) == ammo_before - bullets,
		"D minigun: la municion es %d" % _weapons.get_ammo(weapon_id),
	)
	if _owns(_shooter_id):
		_expect(
			best >= MIN_LIFT_PX,
			"D minigun: apuntando abajo el tirador solo subio %.1f px (minimo %.0f)"
			% [best, MIN_LIFT_PX],
		)
	_check_trigger_gap("D minigun", gun)
	# Imprecisa: ninguna bala se aparta mas del maximo, pero se apartan.
	var widest: float = 0.0
	for angle: float in _shot_angles:
		widest = maxf(widest, angle)
	metrics["minigun_widest_deg"] = snappedf(widest, 0.01)
	_expect(
		widest <= gun.inaccuracy_degrees + 0.05,
		"D minigun: una bala se aparto %.2f grados (maximo %.1f)" % [widest, gun.inaccuracy_degrees],
	)
	_expect(
		widest >= gun.inaccuracy_degrees * 0.4,
		"D minigun: ninguna bala se aparto de verdad (%.2f grados)" % widest,
	)
	_expected_cartridges += bullets
	_expected_bullets += bullets
	return at_ms + _settle_ms + 600 + 2700


## Laser. Una bala que da: 2.5 % exacto y la victima sale lanzada lejos (se mide). Despues, una bala
## sobre un arma suelta que esta en el suelo: se mueve (el host la despierta) y todos ven el mismo reposo.
func _step_laser(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_LASER)
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_LASER, "E laser")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	var commits_before: int = _commit_log.size()
	await _until_ms(at_ms - 700)
	_place_pair()
	_aim(_shooter_id, Vector2(_side, 0.0))
	await _until_shot("E laser", _victim_base(), at_ms)
	var start: Vector2 = _spawner.get_player_center(_victim_id)
	_shoot_at_victim(0.0)
	var far: float = 0.0
	for tick: int in LAUNCH_TICKS:
		await stepped
		far = maxf(far, (_spawner.get_player_center(_victim_id) - start).dot(Vector2(_side, 0.0)))
	await _until_ms(at_ms + 1500)
	metrics["laser_launch_px"] = snappedf(far, 0.1)
	_expect_percent(
		"E laser: tras una bala",
		_victim_id,
		percent_before + roundi(gun.damage * 10.0),
	)
	_expect(
		_commit_log.size() == commits_before + 1,
		"E laser: se cerraron %d golpes" % (_commit_log.size() - commits_before),
	)
	_expect(
		far >= MIN_LAUNCH_PX,
		"E laser: la victima solo salio lanzada %.1f px (minimo %.0f)" % [far, MIN_LAUNCH_PX],
	)
	_expect(
		_weapons.get_ammo(weapon_id) == gun.ammo - 1,
		"E laser: la municion es %d" % _weapons.get_ammo(weapon_id),
	)
	_expected_cartridges += 1
	_expected_bullets += 1
	_expected_hits += 1
	at_ms += 1700
	# Un arma suelta en el suelo, en la linea de tiro.
	await _until_ms(at_ms)
	_place(_victim_id, Vector2(_side * FAR_X, FLOOR_HIP_Y))
	_place(_shooter_id, _shooter_base())
	if _role != "client":
		_weapons.host_spawn_weapon(ContentDB.WEAPON_PISTOL, Vector2(_victim_base().x, DROP_Y))
	await _until_ms(at_ms + 100)
	# El anuncio del arma nueva llega por red: se espera a verlo (con plazo) en lugar de leer el ultimo
	# a la hora justa (con mala red aun seria el del laser). Se compara con el laser y no con el ultimo
	# anunciado al llegar aqui: un proceso que llega tarde ya lo habria visto y esperaria para siempre.
	await _wait_until(
		func() -> bool:
			return _last_weapon_id != weapon_id,
		ANNOUNCE_TICKS,
		"que se anuncie el arma del suelo",
	)
	var object_id: int = _last_weapon_id
	await _until_ms(at_ms + 2500)
	var rest: WeaponMessages.Rest = _weapons.get_rest(object_id)
	_expect(rest != null, "E laser: el arma del suelo no se quedo quieta")
	var before: Vector2 = rest.position if rest != null else Vector2.ZERO
	var pushed_before: int = _weapons.objects_pushed
	_aim(_shooter_id, Vector2(_side, 0.0))
	await _wait(30)
	_shoot_at_point(before)
	await _until_ms(at_ms + 2500 + 3200)
	rest = _weapons.get_rest(object_id)
	_expect(rest != null, "E laser: el arma empujada no volvio a quedarse quieta")
	var moved: float = 0.0
	if rest != null:
		moved = (rest.position - before).dot(Vector2(_side, 0.0))
		metrics["laser_object_rest"] = "%.1f,%.1f" % [rest.position.x, rest.position.y]
	metrics["laser_object_push_px"] = snappedf(moved, 0.1)
	_expect(
		moved >= MIN_OBJECT_PUSH_PX,
		"E laser: el arma del suelo solo se movio %.1f px (minimo %.0f)"
		% [moved, MIN_OBJECT_PUSH_PX],
	)
	if _role != "client":
		_expect(
			_weapons.objects_pushed == pushed_before + 1,
			"E laser: el host empujo %d armas (1)" % (_weapons.objects_pushed - pushed_before),
		)
	_expected_cartridges += 1
	_expected_bullets += 1
	return at_ms + 2500 + 3400

# --- F: bala que rebota


## Bouncer: 30 balas de 8.5 %. Las paredes se ponen en todos los procesos (la bala se calcula contra el
## mundo de cada uno) y el host recalcula el recorrido del tirador.
func _step_bouncer(from_ms: int) -> int:
	var gun: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_BOUNCER)
	var weapon_id: int = await _arm(from_ms, ContentDB.WEAPON_BOUNCER, "F bouncer")
	var at_ms: int = from_ms + GIVE_WINDOW_MS + 400
	_walls.append(
		add_static_box(
			Rect2(-CORRIDOR_HALF - WALL_THICKNESS, -WALL_HEIGHT, WALL_THICKNESS, WALL_HEIGHT)
		)
	)
	_walls.append(add_static_box(Rect2(CORRIDOR_HALF, -WALL_HEIGHT, WALL_THICKNESS, WALL_HEIGHT)))
	# Entre las paredes, el tirador; el rival, fuera.
	await _until_ms(at_ms - 800)
	_park_others()
	_place(_shooter_id, _shooter_base())
	_place(_victim_id, Vector2(_side * FAR_X, FLOOR_HIP_Y))
	var ammo_before: int = _weapons.get_ammo(weapon_id)
	var shots_before: int = _shots
	# 6 rebotes: a 20 grados hacia arriba, entre las dos paredes.
	_aim(
		_shooter_id,
		Vector2(_side * cos(deg_to_rad(BOUNCE_DEGREES)), -sin(deg_to_rad(BOUNCE_DEGREES))),
	)
	await _until_ms(at_ms)
	_path_deviation = -1.0
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 2)
	await _until_ms(at_ms + 1000)
	_expect(
		_shots - shots_before == 1,
		"F bouncer: salieron %d balas (1)" % (_shots - shots_before),
	)
	var path_shot: WeaponMessages.Shot = _last_shot
	_expect(
		path_shot != null and path_shot.points.size() == gun.bounces + 1,
		"F bouncer: el recorrido tiene %d puntos (%d)"
		% [path_shot.points.size() if path_shot != null else -1, gun.bounces + 1],
	)
	if path_shot != null and path_shot.points.size() == gun.bounces + 1:
		for index: int in path_shot.points.size():
			var wall_x: float = (
				CORRIDOR_HALF if (index % 2 == 0) == (_side > 0) else -CORRIDOR_HALF
			)
			_expect(
				absf(path_shot.points[index].x - wall_x) <= 1.5,
				"F bouncer: el punto %d esta en x = %.1f (la pared en %.0f)"
				% [index, path_shot.points[index].x, wall_x],
			)
		_expect(
			path_shot.impact and path_shot.victim_id == WeaponMessages.NO_PLAYER,
			"F bouncer: el recorrido no acaba en la septima pared",
		)
		metrics["bounces_seen"] = path_shot.points.size() - 1
		metrics["path_length_px"] = snappedf(path_shot.distance, 0.1)
	if _owns(_shooter_id):
		metrics["path_deviation_px"] = snappedf(_path_deviation, 0.01)
		_expect(
			_path_deviation >= 0.0 and _path_deviation <= PATH_TOLERANCE,
			"F bouncer: el recorrido del tirador y el del host difieren %.2f px" % _path_deviation,
		)
	_expect_percent(
		"F bouncer: tras rebotar en el aire",
		_shooter_id,
		MatchState.get_percent_tenths(_shooter_id),
	)
	_expected_cartridges += 1
	_expected_bullets += 1
	at_ms += 1400
	# De frente a una pared: vuelve por la misma linea y da al propio tirador.
	await _until_ms(at_ms - 600)
	_place(_shooter_id, _shooter_base())
	_aim(_shooter_id, Vector2(_side, 0.0))
	var percent_before: int = MatchState.get_percent_tenths(_shooter_id)
	var commits_before: int = _commit_log.size()
	shots_before = _shots
	await _until_ms(at_ms)
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 2)
	await _until_ms(at_ms + 1100)
	_expect(
		_shots - shots_before == 1,
		"F bouncer: de frente salieron %d balas (1)" % (_shots - shots_before),
	)
	_expect(
		_last_shot != null and _last_shot.victim_id == _shooter_id,
		"F bouncer: la bala de frente no dio al tirador (%s)" % _describe_shot(_last_shot),
	)
	_expect(
		_last_shot != null and _last_shot.points.size() == 2,
		"F bouncer: la bala de frente tiene %d puntos (2)"
		% (_last_shot.points.size() if _last_shot != null else -1),
	)
	_expect_percent(
		"F bouncer: el tirador tras darse",
		_shooter_id,
		percent_before + roundi(gun.damage * 10.0),
	)
	_expect(
		_commit_log.size() == commits_before + 1,
		"F bouncer: se cerraron %d golpes" % (_commit_log.size() - commits_before),
	)
	_expect(
		_commit_log[-1].contains(":-1>%d:HIT:" % _shooter_id),
		"F bouncer: el golpe a si mismo tiene atacante: %s" % _commit_log[-1],
	)
	_expected_cartridges += 1
	_expected_bullets += 1
	_expected_hits += 1
	at_ms += 1500
	# Rebotando en el suelo da a la victima: se apunta al reflejo de su pecho respecto al suelo.
	await _until_ms(at_ms - 700)
	_place_pair()
	_aim(_shooter_id, Vector2(_side, 0.0))
	percent_before = MatchState.get_percent_tenths(_victim_id)
	commits_before = _commit_log.size()
	shots_before = _shots
	await _until_shot("F bouncer (suelo)", _victim_base(), at_ms)
	var chest: Vector2 = _spawner.get_player_center(_victim_id) + CHEST_OFFSET
	_shoot_at_point(Vector2(chest.x, -chest.y))
	await _until_ms(at_ms + 1000)
	_expect(
		_shots - shots_before == 1,
		"F bouncer: la bala al suelo salio %d veces (1)" % (_shots - shots_before),
	)
	_expect(
		_last_shot != null and _last_shot.victim_id == _victim_id,
		"F bouncer: la bala del suelo no dio a la victima (%s)" % _describe_shot(_last_shot),
	)
	_expect(
		_last_shot != null and _last_shot.points.size() == 2,
		"F bouncer: la bala del suelo tiene %d puntos (2)"
		% (_last_shot.points.size() if _last_shot != null else -1),
	)
	if _last_shot != null and _last_shot.points.size() == 2:
		_expect(
			absf(_last_shot.points[0].y) <= 1.5,
			"F bouncer: rebota a y = %.1f (el suelo esta en 0)" % _last_shot.points[0].y,
		)
	_expect_percent(
		"F bouncer: la victima tras el rebote",
		_victim_id,
		percent_before + roundi(gun.damage * 10.0),
	)
	_expect(
		_commit_log.size() == commits_before + 1,
		"F bouncer: se cerraron %d golpes" % (_commit_log.size() - commits_before),
	)
	_expect(
		_commit_log[-1].contains(":%d>%d:HIT:" % [_shooter_id, _victim_id]),
		"F bouncer: el golpe no es del tirador: %s" % _commit_log[-1],
	)
	_expect(
		_weapons.get_ammo(weapon_id) == ammo_before - 3,
		"F bouncer: la municion es %d (%d)" % [_weapons.get_ammo(weapon_id), ammo_before - 3],
	)
	_expected_cartridges += 1
	_expected_bullets += 1
	_expected_hits += 1
	at_ms += 1500
	# Peticiones falsas: darse a si mismo sin rebote, pedir mas recorrido del que hay y una victima lejos
	# del recorrido (las manda el proceso del tirador).
	await _until_ms(at_ms - 400)
	_place(_shooter_id, _shooter_base())
	_place(_victim_id, Vector2(_side * FAR_X, FLOOR_HIP_Y))
	await _until_ms(at_ms)
	if _owns(_shooter_id):
		var own_hit: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 900)
		own_hit.direction = Vector2(_side, 0.0)
		own_hit.distance = 100.0
		own_hit.victim_id = _shooter_id
		own_hit.victim_life = _spawner.get_life_id(_shooter_id)
		_forge_fire("darse a si mismo sin rebotar", own_hit)
		var too_far: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 901)
		too_far.direction = Vector2(
			_side * cos(deg_to_rad(BOUNCE_DEGREES)),
			-sin(deg_to_rad(BOUNCE_DEGREES)),
		)
		too_far.origin = _weapons.get_shot_origin(_shooter_id, too_far.direction)
		too_far.distance = gun.max_range
		_forge_fire("mas recorrido del que hay", too_far)
		var wrong_victim: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 902)
		wrong_victim.direction = too_far.direction
		wrong_victim.origin = too_far.origin
		wrong_victim.distance = 300.0
		wrong_victim.victim_id = _victim_id
		wrong_victim.victim_life = _spawner.get_life_id(_victim_id)
		_forge_fire("victima lejos del recorrido", wrong_victim)
	_expected_discards[WeaponAuthority.Discard.VICTIM_FAR] = 2
	_expected_discards[WeaponAuthority.Discard.BLOCKED] = 1
	await _until_ms(at_ms + 800)
	if _role != "client":
		var expected: String = _describe_expected_discards()
		metrics["discards_bouncer"] = _weapons.describe_discards()
		_expect(
			_host_discards() == expected,
			"F bouncer: descartes del host '%s' (se esperaba '%s')" % [_host_discards(), expected],
		)
	for wall: StaticBody2D in _walls:
		wall.queue_free()
	_walls.clear()
	return at_ms + 1000

# --- Piezas de los pasos


## El host suelta el arma `kind` sobre el tirador, se espera a que la recoja y se comprueba que la
## lleva con toda su municion. Devuelve el numero de arma.
func _arm(from_ms: int, kind: int, moment: String) -> int:
	await _until_ms(from_ms)
	_host_remove_all()
	_place_pair()
	await _give_weapon_to(_shooter_id, from_ms + 300, kind)
	var weapon_id: int = _last_weapon_id
	var gun: WeaponData = ContentDB.get_weapon(kind)
	_expect(
		_weapons.get_holder(weapon_id) == _shooter_id,
		"%s: el tirador no tiene el arma" % moment,
	)
	_expect(
		_weapons.get_ammo(weapon_id) == gun.ammo,
		"%s: no trae %d balas (%d)" % [moment, gun.ammo, _weapons.get_ammo(weapon_id)],
	)
	_expect(_weapons.get_weapon_data(weapon_id) == gun, "%s: el arma no es de ese tipo" % moment)
	await _until_ms(from_ms + GIVE_WINDOW_MS + 300)
	return weapon_id


## `count` disparos que dan a la victima, uno cada 1800 ms: tras cada uno, el % exacto del dano del arma,
## un golpe cerrado, una bala menos y el trazo contado. Devuelve la hora de despues del ultimo.
func _hit_series(moment: String, weapon_id: int, gun: WeaponData, count: int, from_ms: int) -> int:
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	var commits_before: int = _commit_log.size()
	var ammo_before: int = _weapons.get_ammo(weapon_id)
	var tenths: int = roundi(gun.damage * 10.0)
	for index: int in count:
		var shot_ms: int = from_ms + index * 1800
		await _until_ms(shot_ms - 700)
		_place(_shooter_id, _shooter_base())
		_place(_victim_id, _victim_base())
		_aim(_shooter_id, Vector2(_side, 0.0))
		await _until_shot(moment, _victim_base(), shot_ms)
		_shoot_at_victim(0.0)
		await _until_ms(shot_ms + 900)
		var done: int = index + 1
		_expect_percent(
			"%s: tras %d disparos" % [moment, done],
			_victim_id,
			percent_before + done * tenths,
		)
		_expect(
			_commit_log.size() == commits_before + done,
			"%s: tras %d disparos se cerraron %d golpes"
			% [moment, done, _commit_log.size() - commits_before],
		)
		_expect(
			_weapons.get_ammo(weapon_id) == ammo_before - done,
			"%s: la municion es %d tras %d disparos" % [moment, _weapons.get_ammo(weapon_id), done],
		)
	_expect(
		_commit_log[-1].contains(":HIT:"),
		"%s: el ultimo golpe no fue HIT: %s" % [moment, _commit_log[-1]],
	)
	_expected_cartridges += count
	_expected_bullets += count
	_expected_hits += count
	_expect_percent(
		"%s: el tirador" % moment,
		_shooter_id,
		MatchState.get_percent_tenths(_shooter_id),
	)
	return from_ms + count * 1800 + 200


## Dispara un tiro al aire y mide cuanto se aleja el tirador hacia atras (px) en RECOIL_TICKS ticks.
## Solo se mide (cada proceso lo ve como puede) y se exige que se mueva algo.
func _measure_recoil(moment: String, gun: WeaponData, from_ms: int) -> int:
	await _until_ms(from_ms)
	_place_pair()
	var away: Vector2 = Vector2(-_side, 0.0)
	_aim(_shooter_id, away)
	await _until_ms(from_ms + _settle_ms + 500)
	var start: Vector2 = _spawner.get_player_center(_shooter_id)
	var back: Vector2 = -away
	var best: float = 0.0
	_shoot_into_air(away)
	_expected_cartridges += 1
	for tick: int in RECOIL_TICKS:
		await stepped
		best = maxf(best, (_spawner.get_player_center(_shooter_id) - start).dot(back))
	_recoil_results.append("%s:%.0f" % [gun.display_name, best])
	metrics["recoil_" + gun.display_name.to_lower().replace(" ", "_").replace("-", "")] = snappedf(
		best,
		0.1,
	)
	if _owns(_shooter_id) and gun.recoil_thrust > 0.0:
		_expect(best >= MIN_RECOIL_PX, "%s: el tirador solo retrocedio %.1f px" % [moment, best])
	return from_ms + _settle_ms + 500 + RECOIL_TICKS * 9 + 300

# --- Lo que hace cada proceso con sus jugadores


func _shooter_base() -> Vector2:
	return Vector2(-_side * TARGET_DISTANCE * 0.5, FLOOR_HIP_Y)


func _victim_base() -> Vector2:
	return Vector2(_side * TARGET_DISTANCE * 0.5, FLOOR_HIP_Y)


## La victima pegada al tirador, para que entren todos los perdigones.
func _close_victim_base() -> Vector2:
	return Vector2(_shooter_base().x + _side * CLOSE_DISTANCE, FLOOR_HIP_Y)


## Los dos en el suelo, a TARGET_DISTANCE, cada uno en su lado.
func _place_pair() -> void:
	_park_others()
	_place(_shooter_id, _shooter_base())
	_place(_victim_id, _victim_base())


## Los jugadores que no son ni el tirador ni la victima, al suelo en un extremo.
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
	return _shoot_at_point(_spawner.get_player_center(_victim_id) + CHEST_OFFSET, off_degrees)


## (Proceso del tirador) Apunta a ese punto del mundo y aprieta el gatillo.
func _shoot_at_point(target: Vector2, off_degrees: float = 0.0) -> Vector2:
	if not _owns(_shooter_id):
		return Vector2.ZERO
	var aim: Vector2 = (target - _spawner.get_player_center(_shooter_id)).normalized()
	# Apuntando casi en vertical, el canon queda del lado al que mira el tirador: que mire hacia el
	# lado del blanco, o la boca del canon y la linea de tiro no casan.
	var shooter: Stickman = _spawner.get_stickman(_shooter_id)
	if absf(aim.x) <= Stickman.AIM_SIDE_DEADZONE * 3.0:
		shooter.set_facing(1 if target.x >= shooter.get_fist_position().x else -1)
	# La bala sale de la boca del canon, no del centro del tirador: unas vueltas bastan para afinar.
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


## Espera a la hora del disparo (`shot_ms`) y, en el proceso del tirador, a haber visto a la victima
## donde la acaban de poner (`place`): ver sc_pistol.gd. Si pasados SEEN_WAIT_MS no se la ha visto, es un
## fallo.
func _until_shot(moment: String, place: Vector2, shot_ms: int) -> void:
	var ticks_seen: int = 0
	while true:
		var now_ms: int = NetManager.now_ms() - _start_ms
		if _owns(_shooter_id):
			var arrived: bool = _spawner.get_player_center(_victim_id).distance_to(place) <= SEEN_RADIUS
			if ticks_seen > 0 or arrived:
				ticks_seen += 1
			if now_ms >= shot_ms and ticks_seen > SEEN_TICKS:
				return
			if now_ms >= shot_ms + SEEN_WAIT_MS:
				_problems.append(
					"%s, no se vio a la victima donde la pusieron (%s): se la ve en %s"
					% [moment, place, _spawner.get_player_center(_victim_id)],
				)
				return
		elif now_ms >= shot_ms:
			return
		await stepped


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


## Con mala red el tirador ve su municion con el retraso del aviso del host: al vaciar el cargador con el
## boton mantenido puede mandar una o dos balas de mas, que el host descarta con NO_AMMO (no pasa nada:
## ni gasta ni da). Sin mala red no hay ninguna.
func _stale_extra() -> int:
	return 2 if _rate_slack_ms > 0 else 0


## Los descartes del host; con mala red sin contar los NO_AMMO de la municion con retraso (se anotan aparte).
func _host_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for part: String in _weapons.describe_discards().split(" ", false):
		if _rate_slack_ms > 0 and part.begins_with("NO_AMMO:"):
			metrics["stale_ammo_discards"] = part
			continue
		parts.append(part)
	return " ".join(parts)


func _describe_expected_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in WeaponAuthority.Discard.size():
		if _expected_discards.get(reason, 0) > 0:
			parts.append(
				"%s:%d" % [WeaponAuthority.DISCARD_NAMES[reason], _expected_discards[reason]]
			)
	return " ".join(parts)

# --- Medidas


func _on_weapon_announced(weapon_id: int) -> void:
	_last_weapon_id = weapon_id


func _on_shot_triggered(_player_id: int, _shot_seq: int) -> void:
	if _recording:
		_trigger_ticks.append(_tick)


func _on_shot_fired(shot: WeaponMessages.Shot) -> void:
	_last_shot = shot
	if not shot.points.is_empty() and not shot.reflected:
		_path_log.append(_describe_path(shot))
		if _owns(shot.player_id) and _weapons.last_fire_path.size() == shot.points.size():
			_path_deviation = 0.0
			for index: int in shot.points.size():
				_path_deviation = maxf(
					_path_deviation,
					shot.points[index].distance_to(_weapons.last_fire_path[index]),
				)
		elif _owns(shot.player_id):
			_path_deviation = 1.0e6
	if _record_dirs and not shot.reflected:
		_shot_angles.append(rad_to_deg(absf(shot.direction.angle_to(Vector2.DOWN))))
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
		var data: WeaponData = _weapons.get_weapon_data(shot.weapon_id)
		var sound: StringName = SfxGuns.get_shot_sound(data)
		_sounds_expected[sound] = _sounds_expected.get(sound, 0) + 1
		# La bala dorada explota donde da: una explosion pequena por cada impacto.
		if shot.impact and data != null and data.has_blast():
			_blasts_expected += 1
		# Un "ping" por cada rebote de una bala del bouncer (los puntos menos donde acaba).
		_pings_expected += maxi(shot.points.size() - 1, 0)
	if _recording:
		_arrivals_ms.append(NetManager.now_ms())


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


func _describe_path(shot: WeaponMessages.Shot) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for point: Vector2 in shot.points:
		parts.append("%.1f,%.1f" % [point.x, point.y])
	return ";".join(parts)


func _describe_shot(shot: WeaponMessages.Shot) -> String:
	if shot == null:
		return "ninguno"
	return "distancia %.1f, impacto %s, victima %d" % [shot.distance, shot.impact, shot.victim_id]


## Entre dos pulsaciones del tirador no pasa menos de la cadencia del arma, y salieron todas las del
## guion (en el proceso del tirador, por ticks).
func _check_trigger_gap(moment: String, gun: WeaponData) -> void:
	if not _owns(_shooter_id) or _trigger_ticks.size() < 2:
		return
	var shortest: int = 1 << 30
	for index: int in range(1, _trigger_ticks.size()):
		shortest = mini(shortest, _trigger_ticks[index] - _trigger_ticks[index - 1])
	metrics["gap_" + gun.display_name.to_lower().replace(" ", "_")] = shortest
	_expect(
		shortest >= gun.fire_cooldown_ticks,
		"%s: dos disparos a %d ticks (cadencia %d)" % [moment, shortest, gun.fire_cooldown_ticks],
	)


## Las balas del tirador salen de tres en tres: entre dos balas de una rafaga pasa el intervalo del arma
## y entre dos rafagas, al menos la cadencia. Solo se mira en el proceso del tirador (por ticks).
func _check_burst_shape(moment: String, gun: WeaponData, bullets: int) -> void:
	if not _owns(_shooter_id):
		return
	_expect(
		_trigger_ticks.size() == bullets,
		"%s: %d balas disparadas (%d)" % [moment, _trigger_ticks.size(), bullets],
	)
	for index: int in range(1, _trigger_ticks.size()):
		var gap: int = _trigger_ticks[index] - _trigger_ticks[index - 1]
		if index % gun.burst_count != 0:
			_expect(
				gap >= gun.burst_interval_ticks and gap <= gun.burst_interval_ticks + 1,
				"%s: la bala %d sale %d ticks despues de la anterior (%d)"
				% [moment, index, gap, gun.burst_interval_ticks],
			)
		else:
			_expect(
				gap >= gun.fire_cooldown_ticks - (gun.burst_count - 1) * gun.burst_interval_ticks,
				"%s: la rafaga %d empieza %d ticks despues de acabar la anterior"
				% [moment, index / gun.burst_count, gap],
			)
	if _trigger_ticks.size() > gun.burst_count:
		var starts: int = gun.burst_count
		var shortest: int = 1 << 30
		while starts < _trigger_ticks.size():
			shortest = mini(
				shortest,
				_trigger_ticks[starts] - _trigger_ticks[starts - gun.burst_count],
			)
			starts += gun.burst_count
		metrics["m16_shortest_between_bursts_ticks"] = shortest
		_expect(
			shortest >= gun.fire_cooldown_ticks,
			"%s: dos rafagas a %d ticks (cadencia %d)" % [moment, shortest, gun.fire_cooldown_ticks],
		)


## La racha del AK-47 con el boton mantenido: en el tirador, por ticks (el intervalo no baja de la
## cadencia y salen al menos `min_per_second` por segundo); en todos, al menos AK_WINDOW_SHOTS avisos en
## AK_WINDOW_MS (mas el margen de --rate-slack-ms).
func _check_burst_rate(
	moment: String,
	gun: WeaponData,
	expected: int,
	min_per_second: float,
) -> void:
	if _owns(_shooter_id):
		_expect(
			_trigger_ticks.size() >= expected and _trigger_ticks.size() <= expected + _stale_extra(),
			"%s: el tirador apreto el gatillo %d veces en la racha (%d)"
			% [moment, _trigger_ticks.size(), expected],
		)
		_check_trigger_gap(moment, gun)
		if _trigger_ticks.size() > 1:
			var span: int = _trigger_ticks[-1] - _trigger_ticks[0]
			var per_second: float = (_trigger_ticks.size() - 1) * 120.0 / maxf(span, 1.0)
			metrics["rate_" + gun.display_name.to_lower().replace("-", "")] = snappedf(
				per_second,
				0.01,
			)
			_expect(
				per_second >= min_per_second - 0.01,
				"%s: %.2f disparos por segundo (minimo %.1f)" % [moment, per_second, min_per_second],
			)
	_expect(
		_arrivals_ms.size() == expected,
		"%s: se vieron %d disparos en la racha (%d)" % [moment, _arrivals_ms.size(), expected],
	)
	if _arrivals_ms.is_empty():
		return
	var first_ms: int = _arrivals_ms[0]
	var in_window: int = 0
	for at: int in _arrivals_ms:
		if at - first_ms < AK_WINDOW_MS + _rate_slack_ms:
			in_window += 1
	_expect(
		in_window >= AK_WINDOW_SHOTS,
		"%s: en %d ms se vieron %d disparos (minimo %d)"
		% [moment, AK_WINDOW_MS + _rate_slack_ms, in_window, AK_WINDOW_SHOTS],
	)


## Cada disparo sono una vez en este proceso con el sonido de su arma, y cada rebote del bouncer
## con su "ping" (los dos cuentan igual si el disparo lo hizo este proceso o lo vio llegar).
func _check_shot_sounds() -> void:
	var parts: PackedStringArray = PackedStringArray()
	for sound: StringName in SfxGuns.SHOT_NAMES:
		var wanted: int = _sounds_expected.get(sound, 0)
		var got: int = _sfx.get_request_count(sound)
		if wanted > 0 or got > 0:
			parts.append("%s=%d" % [sound, got])
		_expect(
			got == wanted,
			"el disparo %s sono %d veces (se esperaban %d)" % [sound, got, wanted],
		)
	var pings: int = _sfx.get_request_count(SfxGuns.BOUNCER_PING)
	parts.append("pings=%d" % pings)
	_expect(
		pings == _pings_expected,
		"los rebotes sonaron %d veces (se esperaban %d)" % [pings, _pings_expected],
	)
	var blasts: int = _sfx.get_request_count(SfxGuns.EXPLOSION_SMALL)
	parts.append("explosiones=%d" % blasts)
	_expect(
		blasts == _blasts_expected,
		"las balas doradas hicieron %d explosiones (se esperaban %d)" % [blasts, _blasts_expected],
	)
	metrics["shot_sounds"] = " ".join(parts)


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
	metrics["recoils"] = " ".join(_recoil_results)
	metrics["paths"] = " | ".join(_path_log)
	metrics["forged_sent"] = ", ".join(_forged_sent)
	metrics["shots_triggered"] = _weapons.shots_triggered
	metrics["shots_seen"] = _weapons.shots_seen
	metrics["cartridges"] = _cartridges
	metrics["bullets"] = _shots
	metrics["tracers_shown"] = _weapons.get_shot_fx().tracers_shown
	metrics["flashes_shown"] = _weapons.get_shot_fx().flashes_shown
	metrics["ignored_events"] = _weapons.ignored_events
	_expect(_weapons.ignored_events == 0, "%d eventos de armas no valian" % _weapons.ignored_events)
	_check_shot_sounds()
	_expect(
		_cartridges == _expected_cartridges,
		"%d disparos en total (se esperaban %d)" % [_cartridges, _expected_cartridges],
	)
	if _role != "client":
		metrics["shot_hits_opened"] = _weapons.shot_hits_opened
		_expect(
			_weapons.shot_hits_opened == _expected_hits,
			"el host abrio %d golpes de bala (se esperaban %d)"
			% [_weapons.shot_hits_opened, _expected_hits],
		)
		_expect(_combat.get_total_discards() == 0, "CombatAuthority descarto algo")
		metrics["discards"] = _weapons.describe_discards()

# --- Jugadores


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

# --- Avance y cierre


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
