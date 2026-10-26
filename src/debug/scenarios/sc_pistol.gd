extends Scenario
## La pistola, por el camino de verdad (Main, lobby, RoundFlow, WeaponAuthority, CombatAuthority).
## El mismo guion corre en local, en red 1+1, en red 2+1 y con mala red: un jugador (el tirador)
## dispara a otro (la victima) y todos los procesos deben acabar con la misma municion, el mismo %
## y los mismos registros.
##
##   sin argumentos de red   partida local con tres jugadores (KB1, KB2 y un mando)
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto, 2 para "2 + 1"
##   --shooter=<id> --victim=<id>   quien dispara y quien recibe (por defecto 0 y 1)
##   --settle-ms=<n>         lo que se espera tras recolocar a alguien antes de dispararle (150 por
##                           defecto; con mala red hace falta mas: al rival se le ve mas tarde)
## En local, las semillas pares ponen al tirador a la derecha (todo espejado).
##
## Todo va por la hora de red desde el inicio de la ronda. Pasos:
##   A  cargador: 5 disparos que dan (30.0 % exacto), 10 al aire machacando el boton (cadencia),
##      el disparo 16 no sale (clic en seco), una peticion falsa sin balas y se lanza la pistola vacia
##   B  punteria: a 300 px en 8 direcciones, el disparo da; desviado 25 grados, no. El tirador no
##      dispara hasta VER a la victima donde la acaban de poner (ver _until_shot)
##   C  una pared entre los dos para la bala (y una peticion falsa que dice atravesarla); una
##      plataforma atravesable, no
##   D  peticiones falsas: quien no la lleva, origen lejos, victima lejos de la linea, mas deprisa
##      que la cadencia, sin direccion, malformada, jugador ajeno
##   E  escudo hacia el tirador: la bala vuelve y le da a el; escudo de espaldas: entra normal
##   F  aturdido no dispara; con el menu de la partida abierto, tampoco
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
const FAR_X: float = 560.0
## Del centro de la cadera al centro del pecho: a donde se apunta.
const CHEST_OFFSET: Vector2 = Vector2(0.0, -27.0)
const SHOT_TENTHS: int = 60
const MAGAZINE: int = 15
const HIT_SHOTS: int = 5
const DIRECTIONS: int = 8
## Desvio del disparo que debe fallar. Todo el cuerpo recibe balas (P4): a 300 px, 15 grados son unos 80 px
## por debajo del pecho, que es una pierna; 25 grados (unos 140 px) quedan fuera del cuerpo.
const MISS_DEGREES: float = 25.0
const DEFAULT_SETTLE_MS: int = 150
## Paso B. A que distancia (px) de donde la acaban de poner hay que haber visto a la victima para dar
## por visto su teletransporte, cuantos ticks despues de verla ahi se le puede disparar (los hurtbox
## de un titere llegan al motor de fisicas un tick despues que su pose) y lo mas que se retrasa un
## disparo esperando a verla (ms): si no llega a verse, es un fallo.
const SEEN_RADIUS: float = 40.0
const SEEN_TICKS: int = 3
const SEEN_WAIT_MS: int = 150
## Pared del paso C: entre los dos, del suelo hacia arriba.
const WALL: Rect2 = Rect2(-20.0, -220.0, 40.0, 220.0)
const PLATFORM_HIP: Vector2 = Vector2(330.0, -216.0)
const CORNER: Vector2 = Vector2(60.0, 60.0)
const STUN_SECONDS: float = 0.6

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
var _shots: int = 0
var _reflected: int = 0
var _last_shot: WeaponMessages.Shot = null
## Ticks en los que el tirador de este proceso apreto el gatillo, y los de los clics en seco.
var _trigger_ticks: Array[int] = []
var _dry_ticks: Array[int] = []
## Hora de red prevista del disparo que se espera (para medir lo que tarda en verse en otro PC).
var _scripted_shot_ms: int = -1
var _tracer_delays: Array[int] = []
var _direction_results: PackedStringArray = PackedStringArray()
var _aim_off_degrees: Array[float] = []
var _forged_sent: PackedStringArray = PackedStringArray()
var _expected_discards: Dictionary[int, int] = { }
var _wall: StaticBody2D = null
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 9000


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
	_weapons.dry_fired.connect(_on_dry_fired)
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
		if player_id != _shooter_id and player_id != _victim_id:
			_place(player_id, Vector2(_side * FAR_X, FLOOR_HIP_Y))
	var at_ms: int = await _step_magazine(1000)
	at_ms = await _step_directions(at_ms)
	at_ms = await _step_wall(at_ms)
	at_ms = await _step_forgeries(at_ms)
	at_ms = await _step_shield(at_ms)
	at_ms = await _step_blocked_trigger(at_ms)
	await _until_ms(at_ms + 500)
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


## A: un cargador entero.
func _step_magazine(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place_pair()
	await _give_weapon_to(_shooter_id, from_ms)
	var weapon_id: int = _last_weapon_id
	_expect(_weapons.get_holder(weapon_id) == _shooter_id, "A: el tirador no tiene la pistola")
	_expect(_weapons.get_ammo(weapon_id) == MAGAZINE, "A: la pistola no trae %d balas" % MAGAZINE)
	_aim(_shooter_id, Vector2(_side, 0.0))
	# Cinco disparos a la victima: 6.0 % exacto cada uno.
	for index: int in HIT_SHOTS:
		var shot_ms: int = from_ms + 1500 + index * 700
		await _until_ms(shot_ms - 300)
		_place(_victim_id, _victim_base())
		await _until_ms(shot_ms)
		_scripted_shot_ms = shot_ms
		_shoot_at_victim(0.0)
		await _until_ms(shot_ms + 450)
		_expect_percent("A: tras %d disparos" % (index + 1), _victim_id, (index + 1) * SHOT_TENTHS)
	_scripted_shot_ms = -1
	var after_hits_ms: int = from_ms + 1500 + HIT_SHOTS * 700
	_expect(_commit_log.size() == HIT_SHOTS, "A: se cerraron %d golpes" % _commit_log.size())
	_expect_percent("A: el tirador", _shooter_id, 0)
	if _owns(_victim_id):
		_expect(_hits_applied == HIT_SHOTS, "A: la victima reacciono a %d disparos" % _hits_applied)
	metrics["percent_after_hits"] = "%.1f" % MatchState.get_percent(_victim_id)
	# El resto del cargador, al aire y machacando el boton: no sale mas deprisa que la cadencia.
	_aim(_shooter_id, Vector2(-_side * 0.3, -1.0).normalized())
	await _until_ms(after_hits_ms + 300)
	var mash_from_tick: int = _tick
	if _owns(_shooter_id):
		while _weapons.shots_triggered < MAGAZINE and _tick - mash_from_tick < 600:
			if (_tick - mash_from_tick) % 8 == 0:
				_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 2)
			await stepped
		# Que el ultimo toque quede soltado antes de seguir.
		await _wait(6)
		_check_fire_rate()
	await _until_ms(after_hits_ms + 4300)
	_expect(
		_shots == MAGAZINE,
		"A: se anunciaron %d disparos (se esperaban %d)" % [_shots, MAGAZINE],
	)
	_expect(_weapons.get_ammo(weapon_id) == 0, "A: quedan %d balas" % _weapons.get_ammo(weapon_id))
	_expect(" ".join(_ammo_log) == _expected_ammo_log(), "A: municion %s" % " ".join(_ammo_log))
	_expect_percent("A: tras los disparos al aire", _victim_id, HIT_SHOTS * SHOT_TENTHS)
	_check_shot_effects("A", MAGAZINE)
	# El disparo 16: no sale nada en ningun sitio; un clic en seco en el PC del tirador.
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 2)
	await _until_ms(after_hits_ms + 4800)
	_expect(_shots == MAGAZINE, "A: sin balas salio otro disparo")
	_check_shot_effects("A (sin balas)", MAGAZINE)
	var clicks: int = 1 if _owns(_shooter_id) else 0
	_expect(
		_weapons.dry_clicks == clicks,
		"A: %d clics en seco (se esperaban %d)" % [_weapons.dry_clicks, clicks],
	)
	_expect(
		_sfx.get_request_count(SfxLibrary.PISTOL_CLICK) == clicks,
		"A: el clic en seco se pidio %d veces" % _sfx.get_request_count(SfxLibrary.PISTOL_CLICK),
	)
	# Una peticion de disparo sin balas, saltandose al gatillo: el host la descarta.
	if _owns(_shooter_id):
		_forge_fire("sin balas", _make_fire(_shooter_id, weapon_id, 900))
	_expected_discards[WeaponAuthority.Discard.NO_AMMO] = 1
	# Sin balas solo queda lanzarla.
	await _until_ms(after_hits_ms + 5100)
	_press(_shooter_id, WeaponAuthority.BUTTON_THROW, 2)
	await _until_ms(after_hits_ms + 5600)
	_expect(_shots == MAGAZINE, "A: la peticion sin balas saco un disparo")
	_expect(
		_weapons.get_weapon_state(weapon_id) == WeaponAuthority.WeaponState.LOOSE
		and _weapons.get_ammo(weapon_id) == 0,
		"A: la pistola vacia no se pudo lanzar: '%s'" % _weapons.describe(),
	)
	return after_hits_ms + 5800


## B: a 300 px en cada direccion, el disparo da; desviado 25 grados, no.
func _step_directions(from_ms: int) -> int:
	var spacing: int = 2 * _settle_ms + 1100
	var at_ms: int = from_ms
	for index: int in DIRECTIONS:
		if index % 4 == 0:
			# Pistola nueva cada 4 direcciones (2 disparos por direccion).
			await _until_ms(at_ms)
			_host_remove_all()
			_place_pair()
			await _give_weapon_to(_shooter_id, at_ms + 100)
			at_ms += 1400
		var angle: float = -index * TAU / DIRECTIONS
		var direction: Vector2 = Vector2(_side * cos(angle), sin(angle))
		# Hacia abajo no hay sitio en el suelo: se sube al tirador y la victima se queda en el suelo.
		var lift: float = TARGET_DISTANCE * maxf(direction.y, 0.0)
		var shooter_at: Vector2 = Vector2(-_side * 150.0, FLOOR_HIP_Y - lift)
		var victim_at: Vector2 = shooter_at + direction * TARGET_DISTANCE
		var shots_before: int = _shots
		var commits_before: int = _commit_log.size()
		var percent_before: int = MatchState.get_percent_tenths(_victim_id)
		var moment: String = "B: a %d grados" % (index * 45)
		await _until_ms(at_ms)
		_place(_shooter_id, shooter_at)
		_place(_victim_id, victim_at)
		_aim(_shooter_id, direction)
		await _until_shot(moment + " (desviado)", victim_at, at_ms + _settle_ms)
		_shoot_at_victim(MISS_DEGREES)
		await _until_ms(at_ms + _settle_ms + 300)
		var missed: bool = _commit_log.size() == commits_before and _shots == shots_before + 1
		_place(_shooter_id, shooter_at)
		_place(_victim_id, victim_at)
		_aim(_shooter_id, direction)
		await _until_shot(moment, victim_at, at_ms + 2 * _settle_ms + 300)
		var off: float = _shoot_at_victim(0.0).angle_to(direction)
		if _owns(_shooter_id):
			_aim_off_degrees.append(snappedf(rad_to_deg(absf(off)), 0.1))
		await _until_ms(at_ms + 2 * _settle_ms + 900)
		var hit: bool = (
			_commit_log.size() == commits_before + 1 and _shots == shots_before + 2
			and MatchState.get_percent_tenths(_victim_id) == percent_before + SHOT_TENTHS
		)
		_direction_results.append(
			"%d:%s%s" % [index * 45, "D" if hit else "-", "F" if missed else "-"]
		)
		_expect(
			missed,
			"B: a %d grados, el disparo desviado %.0f grados no fallo" % [index * 45, MISS_DEGREES],
		)
		_expect(
			hit,
			"B: a %d grados, el disparo a la victima no dio (golpes %d -> %d, %.1f %%)"
			% [index * 45, commits_before, _commit_log.size(), MatchState.get_percent(_victim_id)],
		)
		at_ms += spacing
	await _until_ms(at_ms)
	_place_pair()
	return at_ms + 600


## C: el mundo solido para las balas; las plataformas atravesables, no.
func _step_wall(from_ms: int) -> int:
	await _until_ms(from_ms)
	_host_remove_all()
	_place_pair()
	_aim(_shooter_id, Vector2(_side, 0.0))
	await _give_weapon_to(_shooter_id, from_ms + 100)
	var weapon_id: int = _last_weapon_id
	_wall = add_static_box(WALL)
	var commits_before: int = _commit_log.size()
	var percents_before: String = MatchState.describe_percents()
	await _until_ms(from_ms + 1600)
	_shoot_at_victim(0.0)
	await _until_ms(from_ms + 2100)
	_expect(_commit_log.size() == commits_before, "C: la bala atraveso la pared")
	_expect(
		MatchState.describe_percents() == percents_before,
		"C: el %% cambio con la pared en medio",
	)
	_expect(
		_last_shot != null and _last_shot.victim_id == WeaponMessages.NO_PLAYER
		and _last_shot.impact and _last_shot.distance < TARGET_DISTANCE * 0.5,
		"C: el disparo contra la pared no acaba en la pared",
	)
	# Una peticion que dice haber dado a la victima a traves de la pared.
	if _owns(_shooter_id):
		var forged: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 901)
		forged.direction = Vector2(_side, 0.0)
		forged.origin = _weapons.get_shot_origin(_shooter_id, forged.direction)
		forged.distance = absf(_spawner.get_player_center(_victim_id).x - forged.origin.x)
		forged.victim_id = _victim_id
		forged.victim_life = _spawner.get_life_id(_victim_id)
		_forge_fire("a traves de la pared", forged)
	_expected_discards[WeaponAuthority.Discard.BLOCKED] = 1
	await _until_ms(from_ms + 2600)
	_expect(_commit_log.size() == commits_before, "C: la peticion a traves de la pared conto")
	_wall.queue_free()
	_wall = null
	# La victima sobre una plataforma atravesable y el tirador debajo: la bala la cruza.
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	_place(_victim_id, Vector2(_side * PLATFORM_HIP.x, PLATFORM_HIP.y))
	_place(_shooter_id, Vector2(_side * PLATFORM_HIP.x, FLOOR_HIP_Y))
	_aim(_shooter_id, Vector2.UP)
	await _until_ms(from_ms + 2600 + _settle_ms + 300)
	_shoot_at_victim(0.0)
	await _until_ms(from_ms + 3600 + _settle_ms)
	_expect_percent(
		"C: a traves de la plataforma atravesable",
		_victim_id,
		percent_before + SHOT_TENTHS,
	)
	_place_pair()
	return from_ms + 4000 + _settle_ms


## D: peticiones de disparo falsas, una por motivo de descarte.
func _step_forgeries(from_ms: int) -> int:
	await _until_ms(from_ms + 500)
	var weapon_id: int = _last_weapon_id
	var ammo_before: int = _weapons.get_ammo(weapon_id)
	var shots_before: int = _shots
	var commits_before: int = _commit_log.size()
	if _owns(_victim_id):
		_forge_fire("quien no la lleva", _make_fire(_victim_id, weapon_id, 1))
		_forged_sent.append("malformada")
		NetManager.send_request(Protocol.Request.WEAPON_FIRE, PackedByteArray([1, 2, 3]))
		for player_id: int in PlayerRegistry.get_player_ids():
			if not PlayerRegistry.is_local(player_id):
				_forge_fire("jugador ajeno", _make_fire(player_id, weapon_id, 1))
				break
	_expected_discards[WeaponAuthority.Discard.NOT_HOLDER] = 1
	_expected_discards[WeaponAuthority.Discard.MALFORMED] = 1
	var victim_peer: int = PlayerRegistry.get_owner_peer(_victim_id)
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.get_owner_peer(player_id) != victim_peer:
			_expected_discards[WeaponAuthority.Discard.NOT_OWNER] = 1
	await _until_ms(from_ms + 900)
	if _owns(_shooter_id):
		var far_origin: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 902)
		far_origin.origin += Vector2(0.0, -300.0)
		_forge_fire("origen a 300 px", far_origin)
		var far_victim: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 903)
		far_victim.victim_id = _victim_id
		far_victim.victim_life = _spawner.get_life_id(_victim_id)
		far_victim.distance = TARGET_DISTANCE
		_forge_fire("victima lejos de la linea", far_victim)
		var no_direction: WeaponMessages.Fire = _make_fire(_shooter_id, weapon_id, 904)
		no_direction.direction = Vector2.ZERO
		_forge_fire("sin direccion", no_direction)
		# Tres disparos validos pegados: el primero cuenta y los otros dos van demasiado deprisa.
		for index: int in 3:
			_forge_fire(
				"mas deprisa que la cadencia",
				_make_fire(_shooter_id, weapon_id, 905 + index),
			)
	_expected_discards[WeaponAuthority.Discard.ORIGIN] = 1
	_expected_discards[WeaponAuthority.Discard.VICTIM_FAR] = 1
	_expected_discards[WeaponAuthority.Discard.BAD_DIRECTION] = 1
	_expected_discards[WeaponAuthority.Discard.FIRE_RATE] = 2
	await _until_ms(from_ms + 1700)
	_expect(
		_shots == shots_before + 1,
		"D: de las peticiones falsas salieron %d disparos" % (_shots - shots_before),
	)
	_expect(
		_weapons.get_ammo(weapon_id) == ammo_before - 1,
		"D: la municion paso de %d a %d" % [ammo_before, _weapons.get_ammo(weapon_id)],
	)
	_expect(_commit_log.size() == commits_before, "D: una peticion falsa abrio un golpe")
	if _role != "client":
		var expected: String = _describe_expected_discards()
		metrics["discards"] = _weapons.describe_discards()
		metrics["discards_expected"] = expected
		_expect(
			_weapons.describe_discards() == expected,
			"D: descartes del host '%s' (se esperaba '%s')"
			% [_weapons.describe_discards(), expected],
		)
	return from_ms + 1800


## E: un disparo contra un escudo que mira al tirador vuelve y le da a el; por la espalda, entra.
func _step_shield(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place_pair()
	_aim(_shooter_id, Vector2(_side, 0.0))
	_aim(_victim_id, Vector2(-_side, 0.0))
	var commits_before: int = _commit_log.size()
	var victim_before: int = MatchState.get_percent_tenths(_victim_id)
	var shooter_before: int = MatchState.get_percent_tenths(_shooter_id)
	await _until_ms(from_ms + 400)
	_press(_victim_id, ShieldController.BUTTON, 100)
	await _until_ms(from_ms + 600)
	if _owns(_victim_id):
		_expect(_spawner.get_stickman(_victim_id).is_shield_up(), "E: el escudo no esta levantado")
	_shoot_at_victim(0.0)
	await _until_ms(from_ms + 1600)
	_expect(
		_commit_log.size() == commits_before + 2
		and _commit_log[-2].contains("%d>%d:REFLECTED:" % [_shooter_id, _victim_id])
		and _commit_log[-1].contains("%d>%d:HIT:" % [_victim_id, _shooter_id]),
		"E: se esperaba REFLECTED y la bala de vuelta dando al tirador: %s" % " ".join(_commit_log),
	)
	_expect_percent("E: el del escudo", _victim_id, victim_before)
	_expect_percent(
		"E: el tirador, con su bala devuelta",
		_shooter_id,
		shooter_before + SHOT_TENTHS,
	)
	_expect(_reflected == 1, "E: se vieron %d balas devueltas" % _reflected)
	_expect(
		_last_shot != null and _last_shot.reflected
		and _last_shot.player_id == _victim_id and _last_shot.victim_id == _shooter_id,
		"E: la bala devuelta no sale del escudo hacia el tirador",
	)
	# De espaldas: el escudo mira al otro lado y el disparo entra.
	_aim(_victim_id, Vector2(_side, 0.0))
	await _until_ms(from_ms + 3000)
	_place_pair()
	_press(_victim_id, ShieldController.BUTTON, 100)
	await _until_ms(from_ms + 3200)
	if _owns(_victim_id):
		_expect(
			_spawner.get_stickman(_victim_id).is_shield_up(),
			"E: el segundo escudo no esta levantado",
		)
	_shoot_at_victim(0.0)
	await _until_ms(from_ms + 4200)
	_expect(
		_commit_log.size() == commits_before + 3
		and _commit_log[-1].contains("%d>%d:HIT:" % [_shooter_id, _victim_id]),
		"E: por la espalda del escudo el disparo no entro: %s" % " ".join(_commit_log),
	)
	_expect_percent("E: por la espalda", _victim_id, victim_before + SHOT_TENTHS)
	_aim(_victim_id, Vector2.ZERO)
	return from_ms + 4400


## F: aturdido no dispara; con el menu de la partida abierto, tampoco. Solo actua el proceso del tirador.
func _step_blocked_trigger(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place_pair()
	_aim(_shooter_id, Vector2(-_side * 0.3, -1.0).normalized())
	if not _owns(_shooter_id):
		return from_ms + 5200
	var shooter: Stickman = _spawner.get_stickman(_shooter_id)
	await _until_ms(from_ms + 300)
	var triggers: int = _weapons.shots_triggered
	shooter.apply_flinch(_side, STUN_SECONDS)
	await _wait(6)
	_expect(shooter.is_stunned(), "F: el tirador no esta aturdido")
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 3)
	await _wait(30)
	_expect(shooter.is_stunned(), "F: el aturdimiento se acabo antes de comprobar")
	_expect(_weapons.shots_triggered == triggers, "F: aturdido, disparo")
	await _until_ms(from_ms + 1600)
	_expect(not shooter.is_stunned(), "F: sigue aturdido")
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 3)
	await _wait(12)
	_expect(_weapons.shots_triggered == triggers + 1, "F: ya sin aturdir, no disparo")
	# El menu de la partida: el boton de atacar del dispositivo de verdad no dispara mientras esta abierto.
	await _until_ms(from_ms + 2400)
	_spawner.set_player_input(_shooter_id, _main.get_router().get_player_input(_shooter_id))
	_main.get_match_menu().open()
	await _wait(6)
	_expect(_main.get_match_menu().is_open(), "F: el menu de la partida no se abrio")
	triggers = _weapons.shots_triggered
	_device_attack(true)
	await _wait(6)
	_device_attack(false)
	await _wait(24)
	_expect(_weapons.shots_triggered == triggers, "F: con el menu abierto, disparo")
	_main.get_match_menu().close()
	await _wait(24)
	# Y cerrado, el mismo boton si dispara: la prueba de arriba no pasa por casualidad.
	_device_attack(true)
	await _wait(6)
	_device_attack(false)
	await _wait(24)
	_expect(
		_weapons.shots_triggered == triggers + 1,
		"F: con el menu cerrado, el boton de verdad no disparo",
	)
	_spawner.set_player_input(_shooter_id, _inputs[_shooter_id])
	return from_ms + 5200

# --- Lo que hace cada proceso con sus jugadores ---


## El boton de atacar del dispositivo que maneja al tirador en este proceso: clic izquierdo si es
## el teclado 1, la C si es el teclado 2.
func _device_attack(pressed: bool) -> void:
	if PlayerRegistry.get_local_index(_shooter_id) == 1:
		DebugInput.simulate_key(KEY_C, pressed)
	else:
		DebugInput.simulate_mouse_button(get_viewport(), CORNER, MOUSE_BUTTON_LEFT, pressed)


func _shooter_base() -> Vector2:
	return Vector2(-_side * TARGET_DISTANCE * 0.5, FLOOR_HIP_Y)


func _victim_base() -> Vector2:
	return Vector2(_side * TARGET_DISTANCE * 0.5, FLOOR_HIP_Y)


## Los dos en el suelo, a 300 px, cada uno en su lado.
func _place_pair() -> void:
	_place(_shooter_id, _shooter_base())
	_place(_victim_id, _victim_base())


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


## (Proceso del tirador) Apunta al pecho de la victima tal como la ve ahora, desviado
## `off_degrees`, y aprieta el gatillo. Devuelve hacia donde apunto (cero en los demas procesos).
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
	for pass_index: int in 4:
		var origin: Vector2 = _weapons.get_shot_origin(_shooter_id, aim)
		if origin.is_finite():
			aim = (target - origin).normalized()
	aim = aim.rotated(deg_to_rad(off_degrees) * _side)
	_inputs[_shooter_id].aim = aim
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 2)
	return aim


## Paso B: espera a la hora del disparo (`shot_ms`) y, en el proceso del tirador, a haber visto a
## la victima donde la acaban de poner (`place`). Si la victima es de otro PC, aqui es un titere que
## se ve con retraso (0.1 s de interpolacion, mas hasta 33 ms entre snapshots, mas lo que tarde la
## red) y que salta de golpe al sitio nuevo: medido, entre 128 y 149 ms despues del teletransporte,
## casi lo mismo que los 150 ms que se esperaba antes a ciegas. Un disparo en el mismo tick del salto
## apunta a la pose nueva pero el rayo aun encuentra los hurtbox en el sitio viejo (llegan al motor de
## fisicas un tick despues) y no da a nadie. Por eso se dispara SEEN_TICKS ticks despues de verla
## llegar, nunca antes de `shot_ms`; si pasados SEEN_WAIT_MS no se la ha visto, es un fallo.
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


## El host suelta una pistola sobre el sitio de ese jugador y se abre la recogida un rato.
func _give_weapon_to(player_id: int, from_ms: int) -> void:
	await _until_ms(from_ms)
	if _role != "client":
		var x: float = _shooter_base().x if player_id == _shooter_id else _victim_base().x
		_weapons.host_spawn_weapon(ContentDB.WEAPON_PISTOL, Vector2(x, DROP_Y))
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
	_trigger_ticks.append(_tick)


func _on_dry_fired(_player_id: int) -> void:
	_dry_ticks.append(_tick)


func _on_shot_fired(shot: WeaponMessages.Shot) -> void:
	_last_shot = shot
	_shot_log.append(
		"%d:P%d%s>%s:%d"
		% [
			shot.weapon_id,
			shot.player_id,
			"r" if shot.reflected else "",
			"-" if shot.victim_id == WeaponMessages.NO_PLAYER else str(shot.victim_id),
			shot.ammo,
		],
	)
	if shot.reflected:
		_reflected += 1
		return
	_shots += 1
	if _shots <= MAGAZINE:
		_ammo_log.append(str(shot.ammo))
	# Lo que tarda en verse en este PC un disparo de otro, desde la hora a la que estaba previsto.
	if _scripted_shot_ms >= 0 and not _owns(shot.player_id):
		_tracer_delays.append(NetManager.now_ms() - _start_ms - _scripted_shot_ms)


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


func _expected_ammo_log() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for left: int in range(MAGAZINE - 1, -1, -1):
		parts.append(str(left))
	return " ".join(parts)


## (Proceso del tirador) Machacando el boton, entre dos disparos pasan al menos los ticks de la
## cadencia: disparos por segundo <= 1 / cadencia.
func _check_fire_rate() -> void:
	var cooldown: int = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL).fire_cooldown_ticks
	var shortest: int = 1 << 30
	for index: int in range(HIT_SHOTS + 1, _trigger_ticks.size()):
		shortest = mini(shortest, _trigger_ticks[index] - _trigger_ticks[index - 1])
	metrics["mash_shots"] = _trigger_ticks.size() - HIT_SHOTS
	metrics["mash_shortest_interval_ticks"] = shortest
	_expect(
		_trigger_ticks.size() == MAGAZINE,
		"A: se apreto el gatillo %d veces" % _trigger_ticks.size(),
	)
	_expect(
		shortest >= cooldown and shortest <= cooldown + 8,
		"A: machacando, el intervalo mas corto fue de %d ticks (cadencia %d)" % [shortest, cooldown],
	)
	if _trigger_ticks.size() == MAGAZINE:
		var ticks: int = _trigger_ticks[-1] - _trigger_ticks[HIT_SHOTS]
		var per_second: float = (MAGAZINE - HIT_SHOTS - 1) * 120.0 / maxf(ticks, 1.0)
		metrics["mash_shots_per_second"] = snappedf(per_second, 0.01)
		_expect(
			per_second <= 120.0 / cooldown + 0.01,
			"A: %.2f disparos por segundo (max %.2f)" % [per_second, 120.0 / cooldown],
		)


## Cada disparo anunciado se vio y se oyo una vez en este proceso, lo disparara quien lo disparara.
func _check_shot_effects(moment: String, shots: int) -> void:
	var fx: ShotFx = _weapons.get_shot_fx()
	_expect(
		fx.tracers_shown == shots and fx.flashes_shown == shots,
		"%s: %d trazos y %d fogonazos (se esperaban %d)"
		% [moment, fx.tracers_shown, fx.flashes_shown, shots],
	)
	_expect(
		_sfx.get_request_count(SfxLibrary.PISTOL_SHOT) == shots,
		"%s: el disparo sono %d veces (se esperaban %d)"
		% [moment, _sfx.get_request_count(SfxLibrary.PISTOL_SHOT), shots],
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
	metrics["directions"] = " ".join(_direction_results)
	metrics["aim_off_nominal_deg"] = _aim_off_degrees
	metrics["tracer_delay_ms"] = _tracer_delays
	metrics["forged_sent"] = ", ".join(_forged_sent)
	metrics["shots_triggered"] = _weapons.shots_triggered
	metrics["dry_clicks"] = _weapons.dry_clicks
	metrics["shots_seen"] = _weapons.shots_seen
	metrics["reflected_seen"] = _weapons.reflected_seen
	metrics["tracers_shown"] = _weapons.get_shot_fx().tracers_shown
	metrics["ignored_events"] = _weapons.ignored_events
	_expect(_weapons.ignored_events == 0, "%d eventos de armas no valian" % _weapons.ignored_events)
	_expect(
		_direction_results.size() == DIRECTIONS,
		"se midieron %d direcciones" % _direction_results.size(),
	)
	# Cada disparo y cada bala devuelta se dibujo una vez aqui, lo disparara quien lo disparara.
	_expect(
		_weapons.get_shot_fx().tracers_shown == _shots + _reflected,
		"%d trazos para %d disparos y %d balas devueltas"
		% [_weapons.get_shot_fx().tracers_shown, _shots, _reflected],
	)
	if _role != "client":
		metrics["shot_hits_opened"] = _weapons.shot_hits_opened
		metrics["reflected_hits_opened"] = _weapons.reflected_hits_opened
		_expect(
			_weapons.reflected_hits_opened == 1,
			"el host abrio %d golpes de bala devuelta" % _weapons.reflected_hits_opened,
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
