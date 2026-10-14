extends Scenario
## Fases de partida y carga de nivel sincronizada, por el camino de Main, RoundFlow, LevelLoader y
## MatchState. Cada proceso entra con su teclado (en local, KB1 y KB2), el host empieza la partida y
## cierra las rondas, y todos anotan las fases por las que pasan: tools\run_net_pair.ps1 comprueba
## que la lista es la misma en todos y que la ronda empezo a la vez (reloj de la maquina).
## En cada ronda, cada proceso pulsa "correr" a mitad de la cuenta atras: su stickman no debe moverse
## hasta que empieza la ronda, y entonces si. Al volver al lobby el mundo debe quedar vacio.
##
##   sin argumentos de red   partida local con dos jugadores (KB1 y KB2)
##   --host / --join=...     lo mismo en red
##   --plan=basic            partida de 2 rondas, lobby, partida de 1 ronda, lobby
##   --plan=late             partida de 2 rondas y lobby; un tercer proceso (--late) intenta entrar
##                           durante LOADING, COUNTDOWN y PLAYING (rechazado las tres veces) y entra
##                           cuando el host vuelve al lobby. Sabe en que fase esta el host por un
##                           archivo que este escribe (--shared-file), no por la red.
##   --plan=timeout          partida de 1 ronda; un cliente (--never-report) nunca avisa de que cargo
##                           el nivel: el host lo echa a los 10 s y la ronda sigue sin el
##   --report-delay=<ms>     (cliente) avisa tarde de que cargo el nivel: alarga LOADING
##   --start-players=<n>     (host) jugadores que espera en el lobby antes de empezar
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
## El host tarda 10 s (1200 ticks) en dejar de esperar a quien no avisa.
const LOAD_TIMEOUT_WAIT_TICKS: int = 1800
const REFUSAL_WAIT_TICKS: int = 480
## Desde que empieza la cuenta atras hasta que se pulsa correr: el stickman ya esta de pie.
const SETTLE_TICKS: int = 150
const RUN_TICKS: int = 120
const AFTER_RUN_TICKS: int = 90
const HOLD_TICKS: int = 120
const LOBBY_TICKS: int = 60
## Lo que un cliente se queda despues de anotar su estado final: asi todos lo anotan antes de que
## nadie se vaya.
const LINGER_TICKS: int = 240
const MAX_FROZEN_MOVE: float = 15.0
const MIN_RUN_MOVE: float = 150.0
const MAX_START_ERROR_MS: int = 25
const MAX_START_ERROR_LAG_MS: int = 40
const MAX_REFUSAL_MS: int = 3000
const MAX_LOAD_MS: float = 500.0
const MIN_LOAD_TIMEOUT_MS: int = 9000
const MAX_LOAD_TIMEOUT_MS: int = 11000
## ROUND_END y MATCH_END duran esto en la prueba (en el juego, 3 s): solo es espera.
const SHORT_PAUSE_MS: int = 1000
const UNIX_WRAP_MS: int = 100000000
## La segunda ronda juega el nivel siguiente de la tabla (RoundFlow los va rotando).
const LOG_TWO_ROUNDS: String = "LOADING/r1/l0 > COUNTDOWN/r1/l0 > PLAYING/r1/l0 > ROUND_END/r1/l0/w0 > LOADING/r2/l1 > COUNTDOWN/r2/l1 > PLAYING/r2/l1 > ROUND_END/r2/l1/w1 > MATCH_END/r2/l1/w1 > LOBBY/r0/l-1"
const LOG_ONE_ROUND: String = "LOADING/r1/l0 > COUNTDOWN/r1/l0 > PLAYING/r1/l0 > ROUND_END/r1/l0/w0 > MATCH_END/r1/l0/w0 > LOBBY/r0/l-1"

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _loader: LevelLoader = null
var _world: Node = null
var _role: String = "local"
var _plan: String = "basic"
var _shared_path: String = ""
var _tick: int = 0
var _leaving: bool = false
var _ended: bool = false
var _end_reason: String = ""
var _world_nodes_at_start: int = 0
var _world_nodes_in_lobby: Array[int] = []
var _phase_log: PackedStringArray = PackedStringArray()
var _round_nodes: PackedStringArray = PackedStringArray()
var _frozen_moves: Array[float] = []
var _run_moves: Array[float] = []
var _start_errors: Array[int] = []
var _playing_unix: Array[int] = []
var _start_unix: Array[int] = []
var _loading_ms: Array[int] = []
var _loading_since_ms: int = 0
var _load_ms_max: float = 0.0
var _refusal_ms: Array[int] = []
## Registro que habia al empezar la cuenta atras: no debe cambiar hasta volver al lobby.
var _registry_in_round: String = ""
## Desde la ultima ronda se vio, al menos una vez, el registro sin nadie listo. Se anota en el mismo
## instante en que llega el cambio (como en sc_lobby_flow): sondearlo despues puede perderlo.
var _saw_nobody_ready: bool = false
var _peers_joined_in_match: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 7200


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_loader = _main.get_level_loader()
	_world = _main.get_node("World")
	_world_nodes_at_start = _count_nodes(_world)
	_plan = CmdArgs.get_string("plan", "basic")
	_shared_path = CmdArgs.get_string("shared-file")
	MatchState.phase_changed.connect(_on_phase_changed)
	PlayerRegistry.changed.connect(_on_registry_changed)
	NetManager.session_ended.connect(_on_session_ended)
	NetManager.peer_joined.connect(_on_peer_joined)
	if CmdArgs.has_flag("late"):
		_role = "late"
		metrics["role"] = _role
		_run_late()
		return
	# El mismo arranque que host.cmd y join.cmd (Main decide con --host / --join). Sin red, la
	# sesion local que abre "Jugar en este PC" (el menu lo prueba lobby_flow).
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
	else:
		_main.start_local_game()
	if CmdArgs.has_flag("host"):
		_role = "host"
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif CmdArgs.has_flag("join"):
		_role = "client"
		if NetManager.mode != NetManager.Mode.CONNECTING:
			finish(false, "Main no empezo a conectarse")
			return
	if CmdArgs.has_flag("never-report"):
		_role = "mute"
		_loader.debug_report_delay_ms = LevelLoader.NEVER_REPORT
	elif CmdArgs.has_flag("report-delay"):
		_loader.debug_report_delay_ms = CmdArgs.get_int("report-delay", 0)
	metrics["role"] = _role
	metrics["plan"] = _plan
	if _role == "client":
		_run_client()
	elif _role == "mute":
		_run_mute()
	else:
		_run_host()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	_watch_registry()
	stepped.emit()

# --- Guiones ---


## Host y partida local: espera a los jugadores, empieza las partidas y cierra las rondas.
func _run_host() -> void:
	_flow.round_end_ms = SHORT_PAUSE_MS
	_flow.match_end_ms = SHORT_PAUSE_MS
	await _join_own_players()
	var default_players: int = 2 if _role == "local" else CmdArgs.get_int("expect-peers", 1) + 1
	var wanted: int = CmdArgs.get_int("start-players", default_players)
	await _wait_until(_players_are.bind(wanted), WAIT_TICKS, "los jugadores en el lobby")
	_expect(not _flow.host_end_round(), "se pudo cerrar una ronda desde el lobby")
	_expect(not _flow.host_end_match(), "se pudo cerrar una partida desde el lobby")
	_flow.rounds_per_match = 1 if _plan == "timeout" else 2
	await _play_match(_flow.rounds_per_match)
	if _plan == "basic":
		_flow.rounds_per_match = 1
		await _play_match(1)
	elif _plan == "late":
		metrics["refused_joins"] = NetManager.get_refused_join_count()
		_expect(
			NetManager.get_refused_join_count() == 3,
			"el host rechazo %d conexiones (3 esperadas)" % NetManager.get_refused_join_count(),
		)
		_expect(
			_peers_joined_in_match == 0,
			"entraron %d peers con la partida en marcha" % _peers_joined_in_match,
		)
		await _wait_until(_players_are.bind(wanted + 1), WAIT_TICKS, "el que llega tarde")
	elif _plan == "timeout":
		metrics["load_timeouts"] = _flow.get_load_timeout_count()
		_expect(
			_flow.get_load_timeout_count() == 1,
			"el host echo a %d peers por no cargar (1 esperado)" % _flow.get_load_timeout_count(),
		)
		_expect(
			_loading_ms.size() == 1 and _loading_ms[0] >= MIN_LOAD_TIMEOUT_MS
			and _loading_ms[0] <= MAX_LOAD_TIMEOUT_MS,
			"la carga duro %s ms (se esperaban 10000 +- 1000)" % str(_loading_ms),
		)
	await _wait(HOLD_TICKS)
	_record_final()
	if _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
		_expect(NetManager.mode == NetManager.Mode.HOSTING, "el host dejo de hostear")
	_close()


## (Host) Una partida entera: empezarla cuando todos estan listos, cerrar cada ronda cuando todos
## han corrido, y al lobby.
func _play_match(rounds: int) -> void:
	_ready_own_players()
	await _wait_until(PlayerRegistry.are_all_ready, WAIT_TICKS, "que todos esten listos")
	_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	_expect(not _flow.host_start_match(), "se pudo empezar otra partida con una en marcha")
	for round_index: int in rounds:
		await _play_round()
		await _wait(AFTER_RUN_TICKS)
		_expect(_flow.host_end_round(round_index), "el host no pudo cerrar la ronda")
		_expect(not _flow.host_end_round(), "la ronda se pudo cerrar dos veces")
	await _back_to_lobby()
	# Un rato en el lobby antes de lo siguiente: que todos lleguen a estar en el.
	await _wait(LOBBY_TICKS)


## (Cliente) Sigue lo que anuncia el host: tantas rondas y tantas vueltas al lobby como diga el plan.
func _run_client() -> void:
	await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	var matches: Array[int] = [2]
	if _plan == "basic":
		matches = [2, 1]
	elif _plan == "timeout":
		matches = [1]
	for rounds: int in matches:
		for round_index: int in rounds:
			await _play_round()
		await _back_to_lobby()
		# (Prueba de regresion, --lobby-late=<ticks>) El cliente tarda esos ticks en mirar el lobby.
		await _wait(CmdArgs.get_int("lobby-late", 0))
		# Al volver al lobby nadie queda listo: para otra partida hay que pedirlo otra vez. Se mira
		# lo anotado al llegar el cambio (_on_registry_changed), no el registro de ahora: el host
		# vuelve a marcarse listo medio segundo despues y un tiron de este proceso se lo saltaria.
		await _wait_until(_nobody_was_ready, WAIT_TICKS, "que nadie quede listo en el lobby")
		_ready_own_players()
	if _plan == "late":
		await _wait_until(_players_are.bind(3), WAIT_TICKS, "el que llega tarde")
	await _wait(HOLD_TICKS)
	_record_final()
	await _wait(LINGER_TICKS)
	_close()


## (Cliente que nunca avisa de que cargo el nivel) El host debe echarlo a los 10 s con su motivo.
func _run_mute() -> void:
	await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	await _wait_until(_is_phase.bind(MatchState.Phase.LOADING), WAIT_TICKS, "que empiece la carga")
	var started_ms: int = Time.get_ticks_msec()
	await _wait_until(_session_has_ended, LOAD_TIMEOUT_WAIT_TICKS, "que el host lo eche")
	var waited_ms: int = Time.get_ticks_msec() - started_ms
	metrics["kicked_after_ms"] = waited_ms
	metrics["end_reason"] = _end_reason
	metrics["notice"] = _main.get_notice()
	metrics["reports_sent"] = _loader.get_reports_sent()
	_expect(
		_end_reason == String(NetManager.REASON_LOAD_TIMEOUT),
		"la sesion termino con '%s' (se esperaba load_timeout)" % _end_reason,
	)
	_expect(
		waited_ms >= MIN_LOAD_TIMEOUT_MS and waited_ms <= MAX_LOAD_TIMEOUT_MS + 500,
		"el host tardo %d ms en echarlo (se esperaban 10000 +- 1000)" % waited_ms,
	)
	_expect(_main.get_notice().contains("tardo demasiado"), "el aviso no dice por que lo echaron")
	_expect(_loader.get_reports_sent() == 0, "el cliente mudo aviso de que cargo el nivel")
	await _wait(HOLD_TICKS)
	_expect_offline_and_empty("tras ser echado")
	_close()


## (Proceso que llega tarde) Intenta entrar en cada fase de la partida y solo lo consigue en el lobby.
func _run_late() -> void:
	var first: bool = true
	for wanted: String in ["LOADING", "COUNTDOWN", "PLAYING"]:
		await _wait_until(
			_shared_phase_is.bind(wanted),
			WAIT_TICKS,
			"que el host este en %s" % wanted,
		)
		await _try_refused_join(wanted, first)
		first = false
	metrics["refusal_ms"] = _refusal_ms
	await _wait_until(_shared_phase_is.bind("LOBBY"), WAIT_TICKS * 2, "que el host vuelva al lobby")
	_ended = false
	var error: Error = NetManager.join(_join_address(), _join_port())
	_expect(error == OK, "no se pudo empezar a conectar (error %d)" % error)
	await _wait_until(_is_client, WAIT_TICKS, "que el host lo acepte en el lobby")
	await _join_own_players()
	await _wait_until(_players_are.bind(3), WAIT_TICKS, "tener jugador en el lobby del host")
	_expect(_main.get_local_player_id() == 2, "el que llega tarde no es el jugador 2")
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "el que llega tarde no esta en el lobby")
	await _wait(HOLD_TICKS)
	_record_final()
	await _wait(LINGER_TICKS)
	_close()


## Un intento de entrar con la partida en marcha: debe terminar solo, con el motivo y a tiempo.
func _try_refused_join(moment: String, through_main: bool) -> void:
	_ended = false
	_end_reason = ""
	var started_ms: int = Time.get_ticks_msec()
	var error: Error = OK
	if through_main:
		error = _main.start_join_game(_join_address(), _join_port())
	else:
		error = NetManager.join(_join_address(), _join_port())
	_expect(error == OK, "no se pudo empezar a conectar en %s (error %d)" % [moment, error])
	await _wait_until(_session_has_ended, REFUSAL_WAIT_TICKS, "el rechazo en %s" % moment)
	var waited_ms: int = Time.get_ticks_msec() - started_ms
	_refusal_ms.append(waited_ms)
	_expect(
		_end_reason == String(NetManager.REASON_MATCH_IN_PROGRESS),
		"en %s la sesion termino con '%s'" % [moment, _end_reason],
	)
	_expect(
		waited_ms <= MAX_REFUSAL_MS,
		"en %s el rechazo tardo %d ms (max %d)" % [moment, waited_ms, MAX_REFUSAL_MS],
	)
	if through_main:
		metrics["notice"] = _main.get_notice()
		_expect(
			_main.get_notice().contains("ya ha empezado"),
			"el aviso no dice que la partida ya empezo: '%s'" % _main.get_notice(),
		)
	_expect_offline_and_empty("tras el rechazo en %s" % moment)

# --- Una ronda, igual en todos los procesos ---


## Cuenta atras con "correr" pulsado (no debe moverse), inicio de ronda (debe correr).
func _play_round() -> void:
	var wait_ticks: int = LOAD_TIMEOUT_WAIT_TICKS if _plan == "timeout" else WAIT_TICKS
	await _wait_until(_is_phase.bind(MatchState.Phase.COUNTDOWN), wait_ticks, "la cuenta atras")
	_registry_in_round = PlayerRegistry.describe()
	await _wait(SETTLE_TICKS)
	if MatchState.phase != MatchState.Phase.COUNTDOWN:
		await _abort("la cuenta atras duro menos de %d ticks" % SETTLE_TICKS)
	var runners: Array[Runner] = []
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if _spawner.get_stickman(player_id) == null:
			_problems.append("el jugador %d no tiene stickman en la cuenta atras" % player_id)
			continue
		var runner: Runner = Runner.new()
		runner.player_id = player_id
		runner.reference = _spawner.get_player_center(player_id)
		runner.direction = -1 if runner.reference.x > 0.0 else 1
		runners.append(runner)
		_hold_run(player_id, runner.direction)
	var frozen_move: float = 0.0
	var waited: int = 0
	while MatchState.phase == MatchState.Phase.COUNTDOWN:
		await stepped
		for runner: Runner in runners:
			var moved: float = _spawner.get_player_center(runner.player_id).distance_to(
				runner.reference,
			)
			frozen_move = maxf(frozen_move, moved)
		waited += 1
		if waited > WAIT_TICKS:
			await _abort("la cuenta atras no termina")
	_frozen_moves.append(snappedf(frozen_move, 0.1))
	_expect(
		frozen_move <= MAX_FROZEN_MOVE,
		"con correr pulsado en la cuenta atras se mueve %.1f px (max %.0f)"
		% [frozen_move, MAX_FROZEN_MOVE],
	)
	_expect(
		MatchState.phase == MatchState.Phase.PLAYING,
		"tras la cuenta atras la fase es %s" % MatchState.get_phase_name(),
	)
	_round_nodes.append(_spawner.describe())
	for runner: Runner in runners:
		runner.reference = _spawner.get_player_center(runner.player_id)
	await _wait(RUN_TICKS)
	var run_move: float = INF
	for runner: Runner in runners:
		var advance: float = (
			(_spawner.get_player_center(runner.player_id).x - runner.reference.x) * runner.direction
		)
		run_move = minf(run_move, advance)
		_hold_run(runner.player_id, 0)
	_run_moves.append(snappedf(run_move, 0.1))
	_expect(
		not runners.is_empty() and run_move >= MIN_RUN_MOVE,
		"al empezar la ronda avanza %.0f px en %d ticks (min %.0f)"
		% [run_move, RUN_TICKS, MIN_RUN_MOVE],
	)


## Espera la vuelta al lobby (que se comprueba en el mismo momento en que llega: _check_empty_lobby).
func _back_to_lobby() -> void:
	var seen: int = _world_nodes_in_lobby.size()
	await _wait_until(_lobby_returns_are.bind(seen + 1), WAIT_TICKS, "volver al lobby")


func _lobby_returns_are(count: int) -> bool:
	return _world_nodes_in_lobby.size() >= count


## Recien llegado al lobby, el mundo debe estar como antes de la primera partida: sin jugadores, sin
## nivel y con los mismos nodos.
func _check_empty_lobby() -> void:
	var nodes: int = _count_nodes(_world)
	_world_nodes_in_lobby.append(nodes)
	var players: int = _world.get_node("Players").get_child_count()
	var entities: int = _world.get_node("Entities").get_child_count()
	var levels: int = _world.get_node("LevelSlot").get_child_count()
	_expect(
		players == 0 and entities == 0 and levels == 0,
		"en el lobby quedan %d jugadores, %d entidades y %d niveles" % [players, entities, levels],
	)
	_expect(
		nodes == _world_nodes_at_start,
		"bajo World hay %d nodos (al arrancar, %d)" % [nodes, _world_nodes_at_start],
	)
	_expect(_loader.get_level() == null and _main.get_level() == null, "sigue habiendo nivel")
	_expect(_spawner.get_spawned_ids().is_empty(), "SpawnManager aun tiene jugadores")
	_expect(_join.join_enabled, "en el lobby no se puede unir nadie")

# --- Medidas ---


func _on_phase_changed(phase: int, previous: int) -> void:
	var entry: String = MatchState.describe()
	if phase == MatchState.Phase.ROUND_END or phase == MatchState.Phase.MATCH_END:
		entry += "/w%d" % MatchState.winner_id
	_phase_log.append(entry)
	if phase == MatchState.Phase.LOADING:
		_loading_since_ms = NetManager.now_ms()
		_load_ms_max = maxf(_load_ms_max, _loader.get_last_load_ms())
		_expect(_loader.get_level() != null, "en LOADING no hay nivel cargado")
	elif phase == MatchState.Phase.COUNTDOWN:
		if previous == MatchState.Phase.LOADING:
			_loading_ms.append(NetManager.now_ms() - _loading_since_ms)
		if NetManager.is_host():
			# Hora de la maquina a la que empieza la ronda: el reloj del host es el de la partida.
			_start_unix.append(_wrap(_unix_ms() + MatchState.start_time_ms - NetManager.now_ms()))
	elif phase == MatchState.Phase.PLAYING:
		_saw_nobody_ready = false
		_playing_unix.append(_unix_ms())
		_start_errors.append(MatchState.playing_since_ms - MatchState.start_time_ms)
	if phase == MatchState.Phase.LOBBY:
		_registry_in_round = ""
		_check_empty_lobby()
	_write_shared(MatchState.get_phase_name())


## Con la partida en marcha el registro no cambia (nadie entra a mitad).
func _watch_registry() -> void:
	if _registry_in_round.is_empty() or MatchState.phase == MatchState.Phase.LOBBY:
		return
	if PlayerRegistry.describe() != _registry_in_round:
		_problems.append(
			"el registro cambio a mitad de partida: '%s' -> '%s'"
			% [_registry_in_round, PlayerRegistry.describe()],
		)
		_registry_in_round = PlayerRegistry.describe()


func _record_final() -> void:
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["round_nodes"] = "|".join(_round_nodes)
	metrics["frozen_move_px"] = _frozen_moves
	metrics["run_move_px"] = _run_moves
	metrics["start_error_ms"] = _start_errors
	metrics["playing_unix_ms"] = _playing_unix
	metrics["loading_ms"] = _loading_ms
	metrics["load_ms_max"] = snappedf(_load_ms_max, 0.01)
	metrics["world_nodes_at_start"] = _world_nodes_at_start
	metrics["world_nodes_in_lobby"] = _world_nodes_in_lobby
	if NetManager.is_host():
		metrics["start_unix_ms"] = _start_unix
	if _role == "late":
		return
	var expected_log: String = LOG_TWO_ROUNDS
	if _plan == "basic":
		expected_log = "%s > %s" % [LOG_TWO_ROUNDS, LOG_ONE_ROUND]
	elif _plan == "timeout":
		expected_log = LOG_ONE_ROUND
	_expect(
		" > ".join(_phase_log) == expected_log,
		"fases inesperadas: %s" % " > ".join(_phase_log),
	)
	var limit: int = MAX_START_ERROR_MS
	if NetManager.get_net_sim().is_enabled():
		limit = MAX_START_ERROR_LAG_MS
	for error_ms: int in _start_errors:
		_expect(
			error_ms >= 0 and error_ms <= limit,
			"la ronda empezo a %d ms de su hora (max %d)" % [error_ms, limit],
		)
	_expect(
		_load_ms_max <= MAX_LOAD_MS,
		"cargar el nivel tardo %.1f ms (max %.0f)" % [_load_ms_max, MAX_LOAD_MS],
	)
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "al final no se esta en el lobby")


func _expect_offline_and_empty(moment: String) -> void:
	_expect(
		NetManager.mode == NetManager.Mode.OFFLINE and NetManager.is_offline_peer(),
		"%s no se volvio al modo local" % moment,
	)
	_expect(
		PlayerRegistry.get_player_count() == 0 and _spawner.get_spawned_ids().is_empty(),
		"%s queda el registro '%s' y los nodos '%s'"
		% [moment, PlayerRegistry.describe(), _spawner.describe()],
	)
	_expect(
		MatchState.phase == MatchState.Phase.LOBBY and _loader.get_level() == null,
		"%s la fase es %s" % [moment, MatchState.get_phase_name()],
	)


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


## Hora de la maquina en ms, recortada: la misma en todos los procesos de este PC.
func _unix_ms() -> int:
	return _wrap(int(Time.get_unix_time_from_system() * 1000.0))


func _wrap(value_ms: int) -> int:
	return posmod(value_ms, UNIX_WRAP_MS)

# --- Jugadores y teclas ---


## Mete a los jugadores de este proceso (su teclado KB1 y, en la partida local, tambien KB2) y,
## cuando ya estan en el registro, los marca listos.
func _join_own_players() -> void:
	var wanted: int = 1
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if _role == "local":
		wanted = 2
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	await _wait_until(_own_players_are.bind(wanted), WAIT_TICKS, "tener jugador en el registro")
	_ready_own_players()


func _nobody_is_ready() -> bool:
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.is_ready(player_id):
			return false
	return true


func _nobody_was_ready() -> bool:
	return _saw_nobody_ready


## Cambio el registro: si no queda nadie listo, se anota en este mismo instante (ver _run_client).
func _on_registry_changed() -> void:
	if _nobody_is_ready():
		_saw_nobody_ready = true


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


## Marca "listo" a los jugadores de este proceso (pedirlo dos veces no cambia nada).
func _ready_own_players() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)


## Tecla de correr del dispositivo de ese jugador: el indice local 0 es KB1 y el 1 es KB2.
func _hold_run(player_id: int, direction: int) -> void:
	if PlayerRegistry.get_local_index(player_id) == 0:
		DebugInput.simulate_key(KEY_A, direction < 0)
		DebugInput.simulate_key(KEY_D, direction > 0)
	else:
		DebugInput.simulate_key(KEY_LEFT, direction < 0)
		DebugInput.simulate_key(KEY_RIGHT, direction > 0)

# --- Archivo compartido (el host dice su fase a quien aun no esta en la sesion) ---


func _write_shared(text: String) -> void:
	if _shared_path.is_empty() or _role != "host":
		return
	var file: FileAccess = FileAccess.open(_shared_path, FileAccess.WRITE)
	if file == null:
		_problems.append("no se pudo escribir %s" % _shared_path)
		return
	file.store_string("%s;" % text)
	file.close()


func _shared_phase_is(wanted: String) -> bool:
	if _shared_path.is_empty() or not FileAccess.file_exists(_shared_path):
		return false
	return FileAccess.get_file_as_string(_shared_path) == "%s;" % wanted


func _join_address() -> String:
	return CmdArgs.get_string("join", "127.0.0.1")


func _join_port() -> int:
	return CmdArgs.get_int("port", Protocol.DEFAULT_PORT)

# --- Condiciones ---


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _session_has_ended() -> bool:
	return _ended


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Senales ---


func _on_peer_joined(_peer_id: int) -> void:
	if MatchState.phase != MatchState.Phase.LOBBY:
		_peers_joined_in_match += 1


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_ended = true
	_end_reason = String(reason)
	if _role != "late" and _role != "mute":
		_problems.append("la sesion termino cuando no tocaba: %s" % reason)
		_close()

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


## Espera a que se cumpla una condicion; si no llega en `timeout_ticks`, cierra el escenario.
func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s', nodos '%s', fases '%s'"
				% [
					what,
					MatchState.describe(),
					PlayerRegistry.describe(),
					_spawner.describe(),
					" > ".join(_phase_log),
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
	for key: Key in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]:
		DebugInput.simulate_key(key, false)
	metrics["final_phase_log"] = " > ".join(_phase_log)
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))


class Runner:
	var player_id: int = 0
	var direction: int = 1
	var reference: Vector2 = Vector2.ZERO
