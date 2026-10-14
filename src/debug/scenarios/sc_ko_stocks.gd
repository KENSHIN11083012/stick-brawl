extends Scenario
## Zonas de muerte, vidas, reaparicion y fin de partida, por el camino de verdad (Main, lobby,
## RoundFlow, nivel de prueba, MatchReferee). El mismo guion corre en local con 2 y con 3 jugadores,
## en red 1+1 (con la victima en el host o en el cliente) y en red 2+1: todos los procesos deben ver
## las mismas vidas, los mismos KO y el mismo ganador.
##
##   sin argumentos de red   partida local: semillas impares, 2 jugadores (KB1 y KB2); pares, 3
##                           (y un mando). Las pares ponen ademas al atacante a la derecha.
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto, 2 para "2 + 1"
##   --victim=<id> --attacker=<id>   quien pierde las vidas en la primera partida y quien le pega
##                           (por defecto 1 y 0). Actua el proceso que simula a cada uno.
##
## Cinco partidas seguidas, con vuelta al lobby entre ellas:
##   1. Vidas. La victima V sale de la zona de muerte (se la teletransporta por debajo) tres veces:
##      la primera avisa su dueno; al reaparecer es invencible 2 s (un jab dentro se descarta, uno
##      0.2 s despues cuenta); la segunda vez su dueno NO avisa y el host tiene que decidir el KO a
##      1.0-1.3 s; la tercera la deja sin vidas. Con 2 jugadores gana el otro. Con 3, V se queda
##      fuera y otro jugador (W) pierde sus tres vidas: gana el que queda. Por medio, avisos de KO
##      falsos (repetido, otra vida, jugador ajeno, fuera de PLAYING, bytes sueltos): el host los
##      descarta y los cuenta.
##   2. Tiempo, mas vidas. Un jugador X pierde una vida; al agotarse el tiempo gana quien tiene mas
##      vidas (con 3 jugadores, los otros dos empatan a vidas y gana el de menor %). En red, X es de
##      un cliente y pierde la vida porque su proceso deja de enviar snapshots: el host la decide a
##      los 3 s de silencio.
##   3. Tiempo, mismo numero de vidas: gana el de menor %.
##   4. Tiempo, todo igual: empate (ganador -1).
##   5. Solo en red: el cliente se va a mitad. Con 2 jugadores la ronda termina con el que queda
##      como ganador en <= 2 s; con 3, la partida sigue.
## Todo va por la hora de red desde el inicio de la ronda (la misma en todos los procesos). El guion
## es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1800
const LOBBY_TICKS: int = 120
const DESPAWN_WAIT_TICKS: int = 120
const SHORT_PAUSE_MS: int = 1000
const HIT_DISTANCE: float = 57.0
const ATTACKER_PARK: float = 200.0
const BYSTANDER_PARK: float = 260.0
const BELOW_BLAST: float = 60.0
const TAP_TICKS: int = 2
const STOCKS: int = 3
const MATCH_ONE_LIMIT_S: int = 120
const TIME_LIMIT_SHORT_S: int = 3
const TIME_LIMIT_KO_S: int = 5
const TIME_LIMIT_MUTE_S: int = 9
const LEAVE_LIMIT_S: int = 60
## Partida 1, en ms desde el inicio de la ronda.
const PLACE_MS: int = 1000
const PERCENT_MS: int = 1400
const FIRST_KO_MS: int = 2000
## Partida 1, en ms respecto a las horas que fija el host (reaparicion, fin de la invencibilidad).
const VICTIM_PLACE_AFTER_SPAWN_MS: int = 300
const ATTACKER_PLACE_BEFORE_END_MS: int = 1150
const JAB_INSIDE_BEFORE_END_MS: int = 900
const CHECK_INSIDE_BEFORE_END_MS: int = 250
const JAB_AFTER_END_MS: int = 130
const SILENT_KO_AFTER_END_MS: int = 1300
const LAST_KO_AFTER_SPAWN_MS: int = 2500
const SECOND_VICTIM_WAIT_MS: int = 800
## Partidas por tiempo, en ms desde el inicio de la ronda.
const TIMED_ACTION_MS: int = 500
const TIMED_PERCENT_MS: int = 1000
const LEAVE_AFTER_MS: int = 1500
const STAY_AFTER_LEAVE_MS: int = 2500
## Umbrales.
const RESPAWN_TOLERANCE_MS: int = 60
const RESPAWN_TOLERANCE_LAG_MS: int = 120
const INVINCIBLE_SET_TOLERANCE_MS: int = 10
const FLAG_EXTRA_TOLERANCE_MS: int = 100
const FLAG_SETTLE_MS: int = 700
const FORCED_MIN_MS: int = 1000
const FORCED_MAX_MS: int = 1300
const FORCED_LAG_EXTRA_MS: int = 300
const SILENCE_TOLERANCE_MS: int = 300
const LEAVE_END_MAX_MS: int = 2000
const SPAWN_POINT_TOLERANCE: float = 1.0
const SPAWN_MIN_MARGIN: float = 50.0
const CAUSE_NAMES: PackedStringArray = ["aviso", "fuera", "silencio"]

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _combat: CombatAuthority = null
var _referee: MatchReferee = null
var _sfx: SfxPlayer = null
var _world: Node = null
var _role: String = "local"
var _victim_id: int = 1
var _attacker_id: int = 0
var _local_players: int = 1
var _side: int = 1
var _lag: bool = false
var _tick: int = 0
var _start_ms: int = 0
var _match_index: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _release_tick: Dictionary[int, int] = { }
var _world_nodes_at_start: int = 0
var _lobby_returns: int = 0
var _seq_in_lobby: int = 0
var _phase_log: PackedStringArray = PackedStringArray()
var _stocks_log: PackedStringArray = PackedStringArray()
var _ko_log: PackedStringArray = PackedStringArray()
var _winners: PackedStringArray = PackedStringArray()
var _known_stocks: Dictionary[int, int] = { }
var _stock_drops: int = 0
var _kos_seen: int = 0
## Ultimo KO visto de cada jugador (hora de red de este proceso) y ultima aparicion en PLAYING.
var _ko_seen_ms: Dictionary[int, int] = { }
var _spawn_seen_ms: Dictionary[int, int] = { }
var _respawn_delays: Array[int] = []
var _spawn_margins: Array[float] = []
var _percent_at_spawn: Array[int] = []
var _victim_percent_changes: int = 0
## Marca INVINCIBLE del titere de V en este proceso: primera y ultima vez que se vio.
var _flag_watch: bool = false
var _flag_first_ms: int = -1
var _flag_last_ms: int = -1
var _flag_min_alpha: float = 1.0
## (Host) Hora de red a la que este proceso vio a cada jugador salir de la zona.
var _outside_seen_ms: Dictionary[int, int] = { }
var _host_ko_ms: Dictionary[int, int] = { }
var _peer_left_msec: int = -1
var _leave_end_ms: int = -1
var _forged_sent: PackedStringArray = PackedStringArray()
var _problems: PackedStringArray = PackedStringArray()
## Vida que perdio cada jugador en su ultimo KO (la del evento KO).
var _ko_life: Dictionary[int, int] = { }
## El KO y la desaparicion de la victima son dos eventos seguidos del host, y a un cliente le pueden
## llegar en frames distintos. Reloj de la maquina (usec) y tick de este proceso en que llego el
## ultimo KO de cada jugador, y lo que tardo en llegar despues su desaparicion, KO a KO. Solo se
## anota (ko_to_despawn_*): con mas de 0 ticks, el guion corrio entre los dos eventos.
var _ko_usec: Dictionary[int, int] = { }
var _ko_tick: Dictionary[int, int] = { }
var _ko_to_despawn_usec: PackedInt64Array = PackedInt64Array()
var _ko_to_despawn_ticks: PackedInt32Array = PackedInt32Array()


func max_ticks() -> int:
	return 12000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_sfx = _main.get_node("SfxPlayer") as SfxPlayer
	_referee = _main.get_referee()
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_world = _main.get_node("World")
	_world_nodes_at_start = _count_nodes(_world)
	# Despues de los conductores de los titeres: se mira la pose de este mismo frame.
	process_priority = 100
	_victim_id = CmdArgs.get_int("victim", 1)
	_attacker_id = CmdArgs.get_int("attacker", 0)
	_side = -1 if seed_value % 2 == 0 else 1
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
		_local_players = CmdArgs.get_int("local-players", 1) if _role == "host" else 1
	else:
		_main.start_local_game()
		_local_players = 3 if seed_value % 2 == 0 else 2
	if _role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif _role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	_lag = NetManager.get_net_sim().is_enabled()
	metrics["role"] = _role
	metrics["side"] = _side
	metrics["lag"] = _lag
	NetManager.session_ended.connect(_on_session_ended)
	NetManager.peer_left.connect(_on_peer_left)
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.stocks_changed.connect(_on_stocks_changed)
	MatchState.player_ko.connect(_on_player_ko)
	MatchState.percent_changed.connect(_on_percent_changed)
	_spawner.player_spawned.connect(_on_player_spawned)
	_spawner.player_despawned.connect(_on_player_despawned)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	for player_id: int in _inputs:
		var input: PlayerInput = _inputs[player_id]
		var release_tick: int = _release_tick.get(player_id, 0)
		input.end_tick()
		input.set_held(AttackController.BUTTON, tick < release_tick)
	_watch_outside()
	stepped.emit()


func _process(_delta: float) -> void:
	if not _flag_watch:
		return
	var node: StickmanPuppet = _spawner.get_player_node(_victim_id) as StickmanPuppet
	if node == null:
		return
	var blink: InvincibleBlink = InvincibleBlink.find(node)
	if blink != null:
		_flag_min_alpha = minf(_flag_min_alpha, blink.get_view_alpha())
	if node.has_flag(RagdollCodec.Flag.INVINCIBLE):
		var now_ms: int = NetManager.now_ms()
		if _flag_first_ms < 0:
			_flag_first_ms = now_ms
		_flag_last_ms = now_ms

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	if _role != "client":
		_flow.round_end_ms = SHORT_PAUSE_MS
		_flow.match_end_ms = SHORT_PAUSE_MS
	await _begin_match(STOCKS, MATCH_ONE_LIMIT_S)
	if not (PlayerRegistry.is_joined(_victim_id) and PlayerRegistry.is_joined(_attacker_id)):
		await _abort("no existen la victima %d y el atacante %d" % [_victim_id, _attacker_id])
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	await _play_stock_match()
	await _end_match(_expected_stock_winner())
	var loser: int = _timed_loser()
	await _begin_match(STOCKS, TIME_LIMIT_MUTE_S if _is_remote_owned(loser) else TIME_LIMIT_KO_S)
	await _play_time_match_with_ko(loser)
	await _end_match(_expected_after_ko(loser))
	await _begin_match(STOCKS, TIME_LIMIT_SHORT_S)
	await _play_time_match_with_percents()
	await _end_match(PlayerRegistry.get_player_ids()[1])
	await _begin_match(STOCKS, TIME_LIMIT_SHORT_S)
	await _play_time_match_draw()
	await _end_match(MatchState.NO_WINNER)
	_record_compare()
	if _role == "local":
		_close()
		return
	await _begin_match(STOCKS, LEAVE_LIMIT_S)
	await _play_leave_match()
	_close()


## Empieza la partida siguiente. El host espera a que todos esten listos, fija las reglas y la
## arranca; todos esperan a que empiece la ronda.
func _begin_match(stocks: int, time_limit_s: int) -> void:
	var wanted_index: int = _match_index + 1
	if _role != "client":
		var wanted: int = _local_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_referee.stocks_per_player = stocks
		_referee.time_limit_s = time_limit_s
		_expect(
			_flow.host_start_match(),
			"el host no pudo empezar la partida %d" % (_match_index + 1),
		)
	await _wait_until(_match_is.bind(wanted_index), WAIT_TICKS, "que empiece la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.COUNTDOWN), WAIT_TICKS, "la cuenta atras")
	_expect(
		MatchState.describe_stocks() == _full_stocks_text(stocks),
		"en la cuenta atras las vidas son '%s'" % MatchState.describe_stocks(),
	)
	_expect(
		MatchState.time_limit_ms == time_limit_s * 1000 and MatchState.stocks_per_player == stocks,
		"reglas anunciadas: %d ms y %d vidas"
		% [MatchState.time_limit_ms, MatchState.stocks_per_player],
	)
	_expect(
		MatchState.get_time_left_ms() == time_limit_s * 1000,
		"en la cuenta atras al reloj le quedan %d ms" % MatchState.get_time_left_ms(),
	)
	if _match_index == 1 and _owns(_victim_id):
		# Un aviso de KO, por lo demas valido, antes de que empiece la ronda.
		_send_forged(
			"phase",
			Protocol.encode_ko_report(
				_victim_id,
				_spawner.get_life_id(_victim_id),
				Vector2(0.0, 5000.0),
			),
		)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms


## Espera el fin de la ronda y de la partida, comprueba el ganador en los dos y vuelve al lobby.
func _end_match(expected_winner: int) -> void:
	await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el fin de la ronda")
	_expect(
		MatchState.winner_id == expected_winner,
		"partida %d: la ronda la gana %d (se esperaba %d)"
		% [_match_index, MatchState.winner_id, expected_winner],
	)
	_expect(MatchState.clock_stop_ms > 0, "al acabar la ronda el reloj sigue corriendo")
	var frozen_ms: int = MatchState.get_time_left_ms()
	await _wait_until(
		_is_phase.bind(MatchState.Phase.MATCH_END),
		WAIT_TICKS,
		"el fin de la partida",
	)
	_expect(
		MatchState.winner_id == expected_winner,
		"partida %d: la gana %d (se esperaba %d)"
		% [_match_index, MatchState.winner_id, expected_winner],
	)
	_expect(
		MatchState.get_time_left_ms() == frozen_ms,
		"el reloj siguio andando tras la ronda: %d -> %d ms"
		% [frozen_ms, MatchState.get_time_left_ms()],
	)
	_winners.append("m%d:w%d" % [_match_index, MatchState.winner_id])
	var seen: int = _lobby_returns
	await _wait_until(_lobby_returns_are.bind(seen + 1), WAIT_TICKS, "volver al lobby")
	await _wait_until(_own_not_ready, WAIT_TICKS, "que mis jugadores dejen de estar listos")
	# El ultimo evento hasta aqui es el "nadie listo" del host: igual en todos los procesos.
	_seq_in_lobby = NetManager.get_last_event_seq()
	# Un rato en el lobby: que todos lleguen a estar en el antes de pedir la siguiente.
	await _wait(LOBBY_TICKS)
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)

# --- Partida 1: vidas ---


func _play_stock_match() -> void:
	var owner_of_victim: bool = _owns(_victim_id)
	await _until_ms(PLACE_MS)
	_place_all()
	await _until_ms(PERCENT_MS)
	if _role != "client":
		MatchState.host_set_percent(_victim_id, 40.0)
	# Primer KO: sale de la zona y avisa su dueno.
	await _until_ms(FIRST_KO_MS)
	_expect(
		MatchState.get_percent_tenths(_victim_id) == 400,
		"antes del primer KO la victima esta al %.1f %%" % MatchState.get_percent(_victim_id),
	)
	var life_before: int = _spawner.get_life_id(_victim_id)
	var kos_before: int = _kos_seen
	if owner_of_victim:
		_throw_out(_victim_id)
	await _wait_until(_kos_are.bind(kos_before + 1), WAIT_TICKS, "el primer KO")
	_expect_last_ko(_victim_id, STOCKS - 1, MatchRules.NO_ATTACKER, Protocol.KoCause.REPORTED)
	if owner_of_victim:
		_send_forged("repetido", Protocol.encode_ko_report(_victim_id, life_before, Vector2.ZERO))
		_send_forged("bytes", PackedByteArray([1, 2, 3]))
		var foreign: int = _find_foreign_player()
		if foreign != PlayerRegistry.NO_PLAYER:
			_send_forged(
				"ajeno",
				Protocol.encode_ko_report(foreign, _spawner.get_life_id(foreign), Vector2.ZERO),
			)
	# El KO y la desaparicion son dos eventos seguidos: con mala red el segundo puede llegar algo
	# despues. Tiene que llegar enseguida (1 s de margen), no en un numero fijo de ticks.
	await _wait_until(
		_is_despawned.bind(_victim_id),
		DESPAWN_WAIT_TICKS,
		"que la victima desaparezca tras el KO",
	)
	# Reaparece 1.5 s despues, lejos de los demas, con 0 % e invencible 2 s.
	await _wait_until(_is_spawned.bind(_victim_id), WAIT_TICKS, "que reaparezca la victima")
	await _wait_until(_has_invincibility.bind(_victim_id), WAIT_TICKS, "el aviso de invencibilidad")
	var until_ms: int = MatchState.get_invincible_until_ms(_victim_id)
	var spawn_ms: int = _spawn_seen_ms.get(_victim_id, 0)
	metrics["invincible_ms_from_spawn"] = until_ms - spawn_ms
	if _role != "client":
		_expect(
			absi(until_ms - spawn_ms - MatchRules.INVINCIBLE_MS) <= INVINCIBLE_SET_TOLERANCE_MS,
			"la invencibilidad dura %d ms desde la reaparicion (2000)" % (until_ms - spawn_ms),
		)
	_flag_watch = true
	if owner_of_victim:
		var life_now: int = _spawner.get_life_id(_victim_id)
		_send_forged(
			"otra_vida",
			Protocol.encode_ko_report(_victim_id, (life_now + 7) % 256, Vector2.ZERO),
		)
	await _until_net(spawn_ms + VICTIM_PLACE_AFTER_SPAWN_MS)
	_expect(
		_spawner.get_life_id(_victim_id) == (life_before + 1) % 256,
		"la victima esta en la vida %d (se esperaba %d)"
		% [_spawner.get_life_id(_victim_id), life_before + 1],
	)
	if owner_of_victim:
		_place_on_ground(_victim_id, 0.0)
	await _until_net(until_ms - ATTACKER_PLACE_BEFORE_END_MS)
	_place_attacker()
	_expect_blink(_victim_id, true, "con la victima invencible")
	_victim_percent_changes = 0
	# Un jab con la victima invencible: el host lo descarta y el % no se mueve de 0.0.
	await _until_net(until_ms - JAB_INSIDE_BEFORE_END_MS)
	_tap_attack()
	await _until_net(until_ms - CHECK_INSIDE_BEFORE_END_MS)
	_expect(
		MatchState.get_percent_tenths(_victim_id) == 0 and _victim_percent_changes == 0,
		"un golpe a la victima invencible le deja el %% en %.1f"
		% MatchState.get_percent(_victim_id),
	)
	if _role != "client":
		var discarded: int = _combat.get_discard_count(CombatAuthority.Discard.INVINCIBLE)
		metrics["invincible_discards"] = discarded
		_expect(discarded == 1, "el host descarto %d golpes por invencibilidad (1)" % discarded)
		_expect(_combat.hits_accepted == 0, "el host acepto un golpe a una victima invencible")
	if owner_of_victim:
		_place_x(_victim_id, 0.0)
	_place_attacker()
	# Otro jab 0.2 s despues de acabar la invencibilidad: cuenta.
	await _until_net(until_ms + JAB_AFTER_END_MS)
	_expect_blink(_victim_id, false, "acabada la invencibilidad")
	_tap_attack()
	await _wait_until(_victim_percent_is.bind(50), WAIT_TICKS, "el golpe de despues")
	# Los titeres van con retraso: se espera a que el suyo deje de verse invencible.
	await _until_net(until_ms + FLAG_SETTLE_MS)
	_check_flag_window()
	# Segundo KO: el dueno no avisa y lo decide el host.
	var silent_ms: int = until_ms + SILENT_KO_AFTER_END_MS
	await _until_net(silent_ms)
	kos_before = _kos_seen
	if owner_of_victim:
		_referee.debug_never_report = true
		_throw_out(_victim_id)
	await _wait_until(_kos_are.bind(kos_before + 1), WAIT_TICKS, "el KO que decide el host")
	# El KO y la desaparicion son dos eventos seguidos: a un cliente le pueden llegar en frames
	# distintos. Hasta que no llega la segunda, este proceso aun tiene el nodo de la vida que acaba
	# de perder: no es "la reaparicion" (su hora seria la de la anterior) y, si es su dueno, no debe
	# volver a avisar (seria un aviso de una vida que el host ya dio por perdida).
	await _wait_until(
		_has_left_life.bind(_victim_id, _ko_life.get(_victim_id, SpawnManager.NO_LIFE)),
		DESPAWN_WAIT_TICKS,
		"que la victima desaparezca tras el KO que decide el host",
	)
	_referee.debug_never_report = false
	_expect_last_ko(_victim_id, STOCKS - 2, _attacker_id, Protocol.KoCause.HOST_OUTSIDE)
	_check_forced_ko(silent_ms)
	# Tercer KO: se queda sin vidas y ya no reaparece.
	await _wait_until(
		_is_in_new_life.bind(_victim_id, _ko_life.get(_victim_id, SpawnManager.NO_LIFE)),
		WAIT_TICKS,
		"la segunda reaparicion",
	)
	var second_spawn_ms: int = _spawn_seen_ms.get(_victim_id, 0)
	await _until_net(second_spawn_ms + LAST_KO_AFTER_SPAWN_MS)
	kos_before = _kos_seen
	if owner_of_victim:
		_throw_out(_victim_id)
	await _wait_until(_kos_are.bind(kos_before + 1), WAIT_TICKS, "el ultimo KO de la victima")
	_expect_last_ko(_victim_id, 0, MatchRules.NO_ATTACKER, Protocol.KoCause.REPORTED)
	_expect(MatchState.is_eliminated(_victim_id), "sin vidas, la victima no consta como eliminada")
	var second: int = _second_victim()
	if second == PlayerRegistry.NO_PLAYER:
		return
	# Con 3 jugadores la partida sigue: V mira desde fuera mientras W pierde sus tres vidas.
	for index: int in STOCKS:
		# En una vida que no sea la que acaba de perder (ver el KO que decide el host, mas arriba).
		await _wait_until(
			_is_in_new_life.bind(second, _ko_life.get(second, SpawnManager.NO_LIFE)),
			WAIT_TICKS,
			"que este en juego el segundo",
		)
		await _wait(roundi(SECOND_VICTIM_WAIT_MS * 0.12))
		_expect_eliminated_stays_out()
		kos_before = _kos_seen
		if _owns(second):
			_throw_out(second)
		await _wait_until(_kos_are.bind(kos_before + 1), WAIT_TICKS, "un KO del segundo")
		_expect_last_ko(
			second,
			STOCKS - 1 - index,
			MatchRules.NO_ATTACKER,
			Protocol.KoCause.REPORTED,
		)


## El eliminado no tiene nodo en ningun proceso, y lo que pulse su dueno no cambia nada.
func _expect_eliminated_stays_out() -> void:
	_expect(
		_spawner.get_player_node(_victim_id) == null and MatchState.is_eliminated(_victim_id),
		"la victima eliminada vuelve a estar en el nivel",
	)
	_expect(
		MatchState.phase == MatchState.Phase.PLAYING,
		"con dos jugadores con vidas la fase es %s" % MatchState.get_phase_name(),
	)
	if _owns(_victim_id):
		var registry_before: String = PlayerRegistry.describe()
		_inputs[_victim_id].set_held(AttackController.BUTTON, true)
		_release_tick[_victim_id] = _tick + TAP_TICKS + 1
		DebugInput.simulate_key_tap(KEY_SPACE)
		DebugInput.simulate_key_tap(KEY_ENTER)
		_expect(PlayerRegistry.describe() == registry_before, "pulsar unirse cambio el registro")


func _check_flag_window() -> void:
	_flag_watch = false
	var driver: PuppetDriver = _relay.get_driver(_victim_id)
	if driver == null:
		return
	var shown_ms: int = _flag_last_ms - _flag_first_ms
	var tolerance: int = driver.get_delay_ms() + FLAG_EXTRA_TOLERANCE_MS
	metrics["invincible_flag_ms"] = shown_ms
	metrics["invincible_flag_tolerance_ms"] = tolerance
	metrics["invincible_min_alpha"] = snappedf(_flag_min_alpha, 0.01)
	_expect(
		_flag_first_ms >= 0 and absi(shown_ms - MatchRules.INVINCIBLE_MS) <= tolerance,
		"la marca INVINCIBLE del titere se vio %d ms (2000 +- %d)" % [shown_ms, tolerance],
	)
	_expect(
		_flag_min_alpha <= InvincibleBlink.DIM_ALPHA + 0.01,
		"el titere invencible no llego a parpadear (alfa minima %.2f)" % _flag_min_alpha,
	)


## (Host) El KO sin aviso: entre 1.0 y 1.3 s despues de que el host viera salir a la victima.
func _check_forced_ko(thrown_ms: int) -> void:
	if _role == "client":
		return
	var decided_ms: int = _host_ko_ms.get(_victim_id, -1)
	var seen_ms: int = _outside_seen_ms.get(_victim_id, -1)
	metrics["forced_ko_after_seen_ms"] = decided_ms - seen_ms
	metrics["forced_ko_after_throw_ms"] = decided_ms - thrown_ms
	_expect(
		_referee.forced_outside == 1,
		"KOs forzados por estar fuera: %d (1)" % _referee.forced_outside,
	)
	_expect(
		seen_ms >= 0 and decided_ms - seen_ms >= FORCED_MIN_MS
		and decided_ms - seen_ms <= FORCED_MAX_MS,
		"el host decidio el KO a los %d ms de ver fuera a la victima (1000-1300)"
		% (decided_ms - seen_ms),
	)
	var max_from_throw: int = FORCED_MAX_MS + (FORCED_LAG_EXTRA_MS if _lag else 0)
	_expect(
		decided_ms - thrown_ms >= FORCED_MIN_MS and decided_ms - thrown_ms <= max_from_throw,
		"el host decidio el KO a los %d ms de salir la victima (1000-%d)"
		% [decided_ms - thrown_ms, max_from_throw],
	)

# --- Partidas 2 a 4: tiempo ---


## Un jugador pierde una vida y el tiempo se agota: gana quien mas vidas tiene.
func _play_time_match_with_ko(loser: int) -> void:
	await _until_ms(PLACE_MS - 500)
	_place_all()
	await _until_ms(TIMED_ACTION_MS + 500)
	var kos_before: int = _kos_seen
	var muted_ms: int = NetManager.now_ms()
	var by_silence: bool = _is_remote_owned(loser)
	if _owns(loser):
		if by_silence:
			_relay.debug_mute_send = true
		else:
			_throw_out(loser)
	if _role != "client":
		var others: PackedInt32Array = _others_than(loser)
		if others.size() >= 2:
			# Los otros dos empatan a vidas: decide el %.
			MatchState.host_set_percent(others[0], 20.0)
			MatchState.host_set_percent(others[1], 10.0)
	await _wait_until(_kos_are.bind(kos_before + 1), WAIT_TICKS, "el KO de la partida por tiempo")
	# Como en la partida 1: primero tiene que llegar la desaparicion que sigue al KO.
	await _wait_until(
		_has_left_life.bind(loser, _ko_life.get(loser, SpawnManager.NO_LIFE)),
		DESPAWN_WAIT_TICKS,
		"que desaparezca quien perdio la vida en la partida por tiempo",
	)
	_relay.debug_mute_send = false
	var cause: int = Protocol.KoCause.HOST_SILENCE if by_silence else Protocol.KoCause.REPORTED
	_expect_last_ko(loser, STOCKS - 1, MatchRules.NO_ATTACKER, cause)
	if by_silence and _role == "host":
		var forced_ms: int = _host_ko_ms.get(loser, -1)
		var waited_ms: int = forced_ms - muted_ms
		metrics["silence_ko_ms"] = waited_ms
		_expect(_referee.forced_silence == 1, "KOs por silencio: %d (1)" % _referee.forced_silence)
		_expect(
			absi(waited_ms - MatchRules.SILENCE_FALLBACK_MS) <= SILENCE_TOLERANCE_MS,
			"el host decidio el KO a los %d ms de silencio (3000 +- 300)" % waited_ms,
		)
	await _wait_until(
		_is_in_new_life.bind(loser, _ko_life.get(loser, SpawnManager.NO_LIFE)),
		WAIT_TICKS,
		"que reaparezca quien perdio la vida",
	)


## Mismas vidas y distinto %: gana el de menor %.
func _play_time_match_with_percents() -> void:
	await _until_ms(TIMED_PERCENT_MS)
	if _role == "client":
		return
	var percents: Array[float] = [30.0, 12.5, 40.0, 35.0]
	var ids: PackedInt32Array = PlayerRegistry.get_player_ids()
	for index: int in ids.size():
		MatchState.host_set_percent(ids[index], percents[index])


## Nadie hace nada: empate.
func _play_time_match_draw() -> void:
	await _until_ms(TIMED_PERCENT_MS)
	_expect(
		MatchState.describe_stocks() == _full_stocks_text(STOCKS),
		"en la partida del empate las vidas son '%s'" % MatchState.describe_stocks(),
	)

# --- Partida 5: el cliente se va ---


func _play_leave_match() -> void:
	# Antes de la hora de irse: los relojes de los dos procesos no son identicos.
	var players_before: int = PlayerRegistry.get_player_count()
	await _until_ms(LEAVE_AFTER_MS)
	if _role == "client":
		# Se va sin mas: el host debe seguir (o cerrar la ronda si solo queda uno).
		return
	await _wait_until(_no_peers, WAIT_TICKS, "que se vaya el cliente")
	var left: int = PlayerRegistry.get_player_count()
	_expect(left == players_before - 1, "tras irse el cliente quedan %d jugadores" % left)
	if left >= 2:
		await _until_net(NetManager.now_ms() + STAY_AFTER_LEAVE_MS)
		_expect(
			MatchState.phase == MatchState.Phase.PLAYING,
			"con %d jugadores la partida no siguio: %s" % [left, MatchState.get_phase_name()],
		)
		_expect(
			MatchState.describe_stocks() == _full_stocks_text(STOCKS),
			"tras irse el cliente las vidas son '%s'" % MatchState.describe_stocks(),
		)
		metrics["stocks_after_leave"] = MatchState.describe_stocks()
		_expect(_flow.host_end_match(), "el host no pudo cerrar la partida")
	else:
		await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el fin de ronda")
		var remaining: int = PlayerRegistry.get_player_ids()[0]
		metrics["leave_end_ms"] = _leave_end_ms
		_expect(
			MatchState.winner_id == remaining,
			"al irse el cliente gana %d (se esperaba %d)" % [MatchState.winner_id, remaining],
		)
		_expect(
			_leave_end_ms >= 0 and _leave_end_ms <= LEAVE_END_MAX_MS,
			"la ronda tardo %d ms en cerrarse al irse el cliente (max %d)"
			% [_leave_end_ms, LEAVE_END_MAX_MS],
		)
		await _wait_until(
			_is_phase.bind(MatchState.Phase.MATCH_END),
			WAIT_TICKS,
			"el fin de partida",
		)
		_expect(MatchState.winner_id == remaining, "la partida no la gana el que queda")
	var seen: int = _lobby_returns
	await _wait_until(_lobby_returns_are.bind(seen + 1), WAIT_TICKS, "volver al lobby")
	metrics["world_nodes_at_end"] = _count_nodes(_world)

# --- Quien es quien ---


## Ganador esperado de la partida 1: con 2 jugadores, el que no es V; con 3, el que no es V ni W.
func _expected_stock_winner() -> int:
	var second: int = _second_victim()
	for player_id: int in PlayerRegistry.get_player_ids():
		if player_id != _victim_id and player_id != second:
			return player_id
	return MatchState.NO_WINNER


## Con 3 jugadores, el segundo que pierde todas sus vidas: el de menor id que no es V ni el atacante.
func _second_victim() -> int:
	if PlayerRegistry.get_player_count() < 3:
		return PlayerRegistry.NO_PLAYER
	for player_id: int in PlayerRegistry.get_player_ids():
		if player_id != _victim_id and player_id != _attacker_id:
			return player_id
	return PlayerRegistry.NO_PLAYER


## Quien pierde una vida en la partida 2: el primer jugador de un cliente si lo hay; si no, V.
func _timed_loser() -> int:
	for player_id: int in PlayerRegistry.get_player_ids():
		if _is_remote_owned(player_id):
			return player_id
	return _victim_id


func _expected_after_ko(loser: int) -> int:
	var others: PackedInt32Array = _others_than(loser)
	return others[0] if others.size() == 1 else others[1]


func _others_than(player_id: int) -> PackedInt32Array:
	var others: PackedInt32Array = PackedInt32Array()
	for other_id: int in PlayerRegistry.get_player_ids():
		if other_id != player_id:
			others.append(other_id)
	return others


## Verdadero si el jugador es de un cliente (no del host ni de la partida local).
func _is_remote_owned(player_id: int) -> bool:
	return PlayerRegistry.get_owner_peer(player_id) != NetManager.HOST_PEER_ID


## Un jugador que no es de este proceso (para el aviso falso de "jugador ajeno"), o NO_PLAYER.
func _find_foreign_player() -> int:
	for player_id: int in _spawner.get_spawned_ids():
		if not _owns(player_id):
			return player_id
	return PlayerRegistry.NO_PLAYER


func _full_stocks_text(stocks: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in PlayerRegistry.get_player_ids():
		parts.append("%d:%d" % [player_id, stocks])
	return " ".join(parts)

# --- Colocacion y golpes ---


## Altura a la que aparece la cadera sobre la plataforma principal (la de sus puntos de aparicion).
func _ground_spawn_y() -> float:
	return _main.get_level().get_spawn_points()[1].global_position.y


func _slot_x(player_id: int) -> float:
	if player_id == _victim_id:
		return 0.0
	if player_id == _attacker_id:
		return -_side * ATTACKER_PARK
	return -_side * (BYSTANDER_PARK + 60.0 * player_id)


## Todos a la plataforma principal: la victima en el centro y los demas a un lado.
func _place_all() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_place_on_ground(player_id, _slot_x(player_id))


func _place_on_ground(player_id: int, x: float) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman != null:
		stickman.teleport(Vector2(x, _ground_spawn_y()) - stickman.get_center())


func _place_x(player_id: int, x: float) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		return
	var offset: float = x - stickman.get_center().x
	if absf(offset) > 0.5:
		stickman.teleport(Vector2(offset, 0.0))


## El atacante, a 57 px de la victima y mirandola.
func _place_attacker() -> void:
	if not _owns(_attacker_id):
		return
	_place_x(_attacker_id, -_side * HIT_DISTANCE)
	var stickman: Stickman = _spawner.get_stickman(_attacker_id)
	if stickman != null:
		stickman.set_facing(_side)


func _tap_attack() -> void:
	if _owns(_attacker_id):
		_inputs[_attacker_id].set_held(AttackController.BUTTON, true)
		_release_tick[_attacker_id] = _tick + TAP_TICKS + 1


## Deja a un jugador de este proceso por debajo de la zona de muerte.
func _throw_out(player_id: int) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		_problems.append("no hay stickman del jugador %d que sacar del nivel" % player_id)
		return
	var bottom: float = _main.get_level().blast_rect.end.y
	stickman.teleport(Vector2(0.0, bottom + BELOW_BLAST - stickman.get_center().y))


func _send_forged(label: String, data: PackedByteArray) -> void:
	_forged_sent.append(label)
	NetManager.send_request(Protocol.Request.KO, data)


func _expect_blink(player_id: int, active: bool, moment: String) -> void:
	# El titere va con retraso: su parpadeo se mide con la ventana de la marca (_check_flag_window).
	var node: Stickman = _spawner.get_stickman(player_id)
	if node == null:
		return
	var blink: InvincibleBlink = InvincibleBlink.find(node)
	_expect(
		blink != null and blink.is_active() == active,
		"%s el parpadeo del stickman no es %s" % [moment, active],
	)

# --- Medidas ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	var entry: String = MatchState.describe()
	if phase == MatchState.Phase.ROUND_END or phase == MatchState.Phase.MATCH_END:
		entry += "/w%d" % MatchState.winner_id
	_phase_log.append(entry)
	if phase == MatchState.Phase.LOADING and MatchState.round_number == 1:
		_match_index += 1
	elif phase == MatchState.Phase.ROUND_END and _peer_left_msec >= 0 and _leave_end_ms < 0:
		_leave_end_ms = Time.get_ticks_msec() - _peer_left_msec
	elif phase == MatchState.Phase.LOBBY:
		_lobby_returns += 1
		_check_empty_lobby()


func _check_empty_lobby() -> void:
	var nodes: int = _count_nodes(_world)
	var players: int = _world.get_node("Players").get_child_count()
	_expect(
		players == 0 and nodes == _world_nodes_at_start,
		"en el lobby quedan %d jugadores y %d nodos bajo World (al arrancar, %d)"
		% [players, nodes, _world_nodes_at_start],
	)
	_expect(_spawner.get_spawned_ids().is_empty(), "SpawnManager aun tiene jugadores")
	_expect(
		MatchState.describe_stocks().is_empty() and MatchState.get_time_left_ms() == -1,
		"en el lobby quedan vidas ('%s') o reloj" % MatchState.describe_stocks(),
	)


func _on_stocks_changed(player_id: int, stocks: int) -> void:
	var before: int = _known_stocks.get(player_id, 0)
	_known_stocks[player_id] = stocks
	_stocks_log.append("m%d:%d=%d" % [_match_index, player_id, stocks])
	if MatchState.phase != MatchState.Phase.PLAYING or _leaving:
		return
	if PlayerRegistry.is_joined(player_id) and stocks != before - 1:
		_problems.append(
			"las vidas del jugador %d pasan de %d a %d en plena ronda" % [player_id, before, stocks],
		)
	_stock_drops += 1


func _on_player_ko(ko: Protocol.KoEvent) -> void:
	_kos_seen += 1
	_ko_seen_ms[ko.victim_id] = NetManager.now_ms()
	_ko_life[ko.victim_id] = ko.victim_life
	_ko_usec[ko.victim_id] = Time.get_ticks_usec()
	_ko_tick[ko.victim_id] = _tick
	if NetManager.is_host():
		_host_ko_ms[ko.victim_id] = NetManager.now_ms()
	_ko_log.append(
		"m%d:%d/L%d/s%d/a%d/%s"
		% [
			_match_index,
			ko.victim_id,
			ko.victim_life,
			ko.stocks_left,
			ko.attacker_id,
			CAUSE_NAMES[ko.cause],
		]
	)
	_expect(
		MatchState.get_stocks(ko.victim_id) == ko.stocks_left,
		"tras el KO, MatchState da %d vidas y el evento %d"
		% [MatchState.get_stocks(ko.victim_id), ko.stocks_left],
	)


## La desaparicion que sigue a un KO: cuanto despues del KO llego a este proceso.
func _on_player_despawned(player_id: int) -> void:
	if not _ko_usec.has(player_id):
		return
	_ko_to_despawn_usec.append(Time.get_ticks_usec() - _ko_usec[player_id])
	_ko_to_despawn_ticks.append(_tick - _ko_tick[player_id])
	_ko_usec.erase(player_id)
	_ko_tick.erase(player_id)


## Una aparicion en plena ronda es una reaparicion: cuando, donde y con que %.
func _on_player_spawned(player_id: int, _node: Node2D) -> void:
	if MatchState.phase != MatchState.Phase.PLAYING:
		return
	var now_ms: int = NetManager.now_ms()
	_spawn_seen_ms[player_id] = now_ms
	_outside_seen_ms.erase(player_id)
	_percent_at_spawn.append(MatchState.get_percent_tenths(player_id))
	_expect(
		MatchState.get_percent_tenths(player_id) == 0,
		"el jugador %d reaparece al %.1f %%" % [player_id, MatchState.get_percent(player_id)],
	)
	if not _ko_seen_ms.has(player_id):
		_problems.append("el jugador %d reaparece sin un KO antes" % player_id)
		return
	var delay_ms: int = now_ms - _ko_seen_ms[player_id]
	_respawn_delays.append(delay_ms)
	var tolerance: int = RESPAWN_TOLERANCE_LAG_MS if _lag and _role == "client" else RESPAWN_TOLERANCE_MS
	_expect(
		absi(delay_ms - MatchRules.RESPAWN_DELAY_MS) <= tolerance,
		"el jugador %d reaparece %d ms despues del KO (1500 +- %d)"
		% [player_id, delay_ms, tolerance],
	)
	_check_spawn_point(player_id)


## Reaparece en el punto de aparicion mas alejado de los demas, tal como los ve este proceso.
func _check_spawn_point(player_id: int) -> void:
	var at: Vector2 = _spawner.get_player_center(player_id)
	var best: float = -1.0
	var second: float = -1.0
	var best_point: Vector2 = Vector2.ZERO
	for point: SpawnPoint in _main.get_level().get_spawn_points():
		var nearest: float = INF
		for other_id: int in _spawner.get_spawned_ids():
			if other_id != player_id:
				var center: Vector2 = _spawner.get_player_center(other_id)
				nearest = minf(nearest, point.global_position.distance_to(center))
		if nearest > best:
			second = best
			best = nearest
			best_point = point.global_position
		elif nearest > second:
			second = nearest
	_spawn_margins.append(snappedf(best - second, 0.1))
	if best - second < SPAWN_MIN_MARGIN:
		# Dos puntos casi igual de lejos: lo que ve un titere con retraso no decide.
		return
	_expect(
		at.distance_to(best_point) <= SPAWN_POINT_TOLERANCE,
		"el jugador %d reaparece en %s y el punto mas alejado es %s" % [player_id, at, best_point],
	)


func _on_percent_changed(player_id: int, _percent: float) -> void:
	if player_id == _victim_id:
		_victim_percent_changes += 1


## (Host) Cuando ve este proceso salir de la zona a cada jugador.
func _watch_outside() -> void:
	if not NetManager.is_host() or MatchState.phase != MatchState.Phase.PLAYING:
		return
	var level: Level = _main.get_level()
	if level == null:
		return
	for player_id: int in _spawner.get_spawned_ids():
		var inside: bool = level.blast_rect.has_point(_spawner.get_player_center(player_id))
		if inside:
			_outside_seen_ms.erase(player_id)
		elif not _outside_seen_ms.has(player_id):
			_outside_seen_ms[player_id] = NetManager.now_ms()


func _expect_last_ko(victim_id: int, stocks_left: int, attacker_id: int, cause: int) -> void:
	var ko: Protocol.KoEvent = MatchState.last_ko
	if ko == null:
		_problems.append("no hay ultimo KO en MatchState")
		return
	var same: bool = (
		ko.victim_id == victim_id and ko.stocks_left == stocks_left
		and ko.attacker_id == attacker_id and ko.cause == cause
	)
	_expect(
		same,
		"KO de %d: quedan %d, acreditado a %d, causa %s (se esperaba %d, %d, %d, %s)"
		% [
			ko.victim_id,
			ko.stocks_left,
			ko.attacker_id,
			CAUSE_NAMES[ko.cause],
			victim_id,
			stocks_left,
			attacker_id,
			CAUSE_NAMES[cause],
		],
	)
	_expect(
		MatchState.get_stocks(victim_id) == stocks_left,
		"al jugador %d le quedan %d vidas (se esperaban %d)"
		% [victim_id, MatchState.get_stocks(victim_id), stocks_left],
	)


## Lo que se compara entre procesos, anotado en el lobby tras la cuarta partida.
func _record_compare() -> void:
	var players: int = PlayerRegistry.get_player_count()
	var expected_kos: int = (2 * STOCKS if players >= 3 else STOCKS) + 1
	metrics["stocks_log"] = " ".join(_stocks_log)
	metrics["ko_log"] = " ".join(_ko_log)
	metrics["winners"] = " ".join(_winners)
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["last_event_seq"] = _seq_in_lobby
	metrics["kos_seen"] = _kos_seen
	metrics["stock_drops"] = _stock_drops
	metrics["respawn_delays_ms"] = _respawn_delays
	metrics["spawn_margins_px"] = _spawn_margins
	metrics["reports_sent"] = _referee.reports_sent
	metrics["ko_sounds"] = _sfx.get_request_count(SfxLibrary.KO)
	metrics["ko_bursts"] = _referee.ko_bursts
	metrics["forged_sent"] = " ".join(_forged_sent)
	metrics["ko_credits_attacker"] = MatchState.get_ko_credits(_attacker_id)
	_expect(
		_kos_seen == expected_kos,
		"se vieron %d KO (se esperaban %d)" % [_kos_seen, expected_kos],
	)
	_expect(
		_stock_drops == expected_kos,
		"las vidas bajaron %d veces (se esperaban %d: una por KO)" % [_stock_drops, expected_kos],
	)
	_expect(
		_sfx.get_request_count(SfxLibrary.KO) == expected_kos,
		"el sonido de KO se pidio %d veces (%d KO)"
		% [_sfx.get_request_count(SfxLibrary.KO), expected_kos],
	)
	_expect(
		_referee.ko_bursts == expected_kos,
		"se pidieron %d estallidos de KO (%d KO)" % [_referee.ko_bursts, expected_kos],
	)
	# Reapariciones: todas menos las que dejan a alguien sin vidas.
	var expected_respawns: int = expected_kos - (2 if players >= 3 else 1)
	_expect(
		_respawn_delays.size() == expected_respawns,
		"se vieron %d reapariciones (se esperaban %d)" % [_respawn_delays.size(), expected_respawns],
	)
	if NetManager.is_host():
		_check_host_counts(expected_kos, expected_respawns)


func _check_host_counts(expected_kos: int, expected_respawns: int) -> void:
	metrics["discards"] = _referee.describe_discards()
	metrics["forced_outside"] = _referee.forced_outside
	metrics["forced_silence"] = _referee.forced_silence
	var expected_discards: String = "MALFORMED:1 PHASE:1 GONE:1 LIFE:1"
	if _role == "host":
		expected_discards = "MALFORMED:1 PHASE:1 NOT_OWNER:1 GONE:1 LIFE:1"
	_expect(
		_referee.describe_discards() == expected_discards,
		"descartes del host '%s' (se esperaba '%s')"
		% [_referee.describe_discards(), expected_discards],
	)
	_expect(
		_referee.kos_decided == expected_kos and _referee.respawns == expected_respawns,
		"el host decidio %d KO e hizo %d reapariciones (se esperaban %d y %d)"
		% [_referee.kos_decided, _referee.respawns, expected_kos, expected_respawns],
	)
	_expect(
		_referee.forced_outside == 1,
		"KOs forzados por estar fuera: %d" % _referee.forced_outside,
	)
	var expected_silence: int = 1 if _role == "host" else 0
	_expect(
		_referee.forced_silence == expected_silence,
		"KOs por silencio: %d (se esperaban %d)" % [_referee.forced_silence, expected_silence],
	)


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total

# --- Jugadores y condiciones ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


## Mete a los jugadores de este proceso (KB1, KB2 y un mando, segun cuantos) y los marca listos.
func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if _local_players >= 2:
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	if _local_players >= 3:
		_expect(
			_join.join_device(InputRouter.DeviceKind.PAD, 0),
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


func _own_not_ready() -> bool:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if PlayerRegistry.is_ready(player_id):
			return false
	return true


func _all_ready(count: int) -> bool:
	return (
		MatchState.phase == MatchState.Phase.LOBBY
		and PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()
	)


func _match_is(index: int) -> bool:
	return _match_index >= index


func _lobby_returns_are(count: int) -> bool:
	return _lobby_returns >= count


func _kos_are(count: int) -> bool:
	return _kos_seen >= count


func _is_spawned(player_id: int) -> bool:
	return _spawner.get_player_node(player_id) != null


func _is_despawned(player_id: int) -> bool:
	return _spawner.get_player_node(player_id) == null


## Verdadero cuando este proceso ya no tiene al jugador en esa vida: desaparecio o esta en otra.
func _has_left_life(player_id: int, life_id: int) -> bool:
	return _spawner.get_life_id(player_id) != life_id


## Verdadero cuando el jugador esta en juego y en una vida que no es `life_id` (con NO_LIFE: en
## cualquiera). Tras el KO de la vida `life_id`: ya reaparecio.
func _is_in_new_life(player_id: int, life_id: int) -> bool:
	var current: int = _spawner.get_life_id(player_id)
	return current != SpawnManager.NO_LIFE and current != life_id


func _has_invincibility(player_id: int) -> bool:
	return MatchState.get_invincible_until_ms(player_id) > 0


func _victim_percent_is(tenths: int) -> bool:
	return MatchState.get_percent_tenths(_victim_id) == tenths


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_peer_left(_peer_id: int) -> void:
	_peer_left_msec = Time.get_ticks_msec()


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


## Espera a que la hora de red llegue a `offset_ms` desde el inicio de la ronda.
func _until_ms(offset_ms: int) -> void:
	await _until_net(_start_ms + offset_ms)


## Espera a una hora de red.
func _until_net(time_ms: int) -> void:
	while NetManager.now_ms() < time_ms:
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
				"tiempo agotado esperando %s: partida %d, fase %s, vidas '%s', nodos '%s', KO '%s'"
				% [
					what,
					_match_index,
					MatchState.describe(),
					MatchState.describe_stocks(),
					_spawner.describe(),
					" ".join(_ko_log),
				],
			)
		await stepped
		waited += 1


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	metrics["final_ko_log"] = " ".join(_ko_log)
	metrics["final_phase_log"] = " > ".join(_phase_log)
	metrics["ko_to_despawn_usec"] = _ko_to_despawn_usec
	metrics["ko_to_despawn_ticks"] = _ko_to_despawn_ticks
	metrics["closed_unix_ms"] = roundi(Time.get_unix_time_from_system() * 1000.0)
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
