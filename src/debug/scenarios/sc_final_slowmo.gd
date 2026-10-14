extends Scenario
## Camara lenta del KO final (5d), por el camino de verdad (Main, lobby, RoundFlow, nivel de prueba,
## MatchReferee, GameFeel). Tres partidas seguidas con vuelta al lobby entre ellas:
##   1. A vida y muerte con 2 vidas. La victima V sale de la zona dos veces: el primer KO no es el
##      ultimo y NO hay camara lenta; el segundo decide la partida y la hay, una sola vez. Se miden
##      la escala, los ticks de fisica, el reloj de red, los snapshots y la separacion de las
##      articulaciones del superviviente mientras dura.
##   2. Por tiempo, con un KO normal por medio: el tiempo se agota y no hay camara lenta (ni KO final).
##   3. Cerrada a mano a media ronda (host_end_match): tampoco.
## En todo momento fuera de la ventana de la camara lenta GameFeel.get_engine_scale() vale 1.0, y al volver al
## lobby tambien. En red, cada proceso la ve exactamente una vez y las cuentas son iguales.
##
##   sin argumentos de red   partida local: KB1 y KB2
##   --host / --join=...     lo mismo en red 1+1 (cada proceso aporta un jugador)
##   --victim=<id>           quien pierde las vidas (por defecto 1: el cliente en red)
##   --late=<ticks>          (prueba de regresion, en red) el proceso que NO es el host llega ese
##                           numero de ticks tarde a cada KO del guion: si la victima es del host,
##                           el KO le llega antes de ponerse a esperarlo.
## Se enciende `GameFeel.slowmo_enabled` (bajo --scenario esta apagado por defecto).

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 2400
const LOBBY_TICKS: int = 120
const LINGER_TICKS: int = 240
const SHORT_PAUSE_MS: int = 1000
const PLACE_MS: int = 800
const FIRST_KO_MS: int = 1600
const RESPAWN_SETTLE_TICKS: int = 120
const BELOW_BLAST: float = 60.0
const STOCKS: int = 2
const MATCH_LIMIT_S: int = 120
const TIME_LIMIT_S: int = 5
const CLOSE_LIMIT_S: int = 60
const CLOSE_AFTER_MS: int = 1500
## Umbrales de la ventana de camara lenta.
const WINDOW_SKIP_SECONDS: float = 0.25
const MAX_JOINT_SEPARATION: float = 6.0
const MAX_CLOCK_STEP_MS: int = 60
const MAX_CLOCK_DRIFT_MS: int = 40
const TICK_RATE_TOLERANCE: float = 0.12
const MIN_SNAPSHOT_SHARE: float = 0.5
const SNAPSHOTS_PER_SECOND: float = 30.0
## La escala no puede quedarse a medias fuera de la ventana de 1.0.
const SCALE_EPSILON: float = 0.0001

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _referee: MatchReferee = null
var _role: String = "local"
var _victim_id: int = 1
var _local_players: int = 1
var _tick: int = 0
var _start_ms: int = 0
var _match_index: int = 0
var _leaving: bool = false
var _lobby_returns: int = 0
var _kos_seen: int = 0
## KO que el guion ha pedido hasta ahora (la misma cuenta en todos los procesos: no se lee de nada
## que llegue por la red) y vida que perdio cada jugador en su ultimo KO.
var _kos_expected: int = 0
var _ko_life: Dictionary[int, int] = { }
var _problems: PackedStringArray = PackedStringArray()
var _phase_log: PackedStringArray = PackedStringArray()
var _slowmo_log: PackedStringArray = PackedStringArray()
var _winners: PackedStringArray = PackedStringArray()
## Camara lenta: lo que se anota mientras dura.
var _window_open: bool = false
var _window_tick: int = 0
var _scale_min: float = 1.0
var _scale_outside_bad: int = 0
var _clock_step_max: int = 0
var _clock_step_min: int = 1000000
var _last_now_ms: int = -1
var _separation_max: float = 0.0
var _ko_tick: int = -1
var _base_taken: bool = false
var _base_wall_ms: int = 0
var _base_now_ms: int = 0
var _base_rejected: int = 0
var _base_requests: int = 0
var _base_applied: Dictionary[int, int] = { }
var _base_frame: int = 0
var _activations_at_ko: int = 0
var _inputs: Dictionary[int, PlayerInput] = { }


func max_ticks() -> int:
	return 14000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_referee = _main.get_referee()
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	process_priority = 100
	_victim_id = CmdArgs.get_int("victim", 1)
	GameFeel.slowmo_enabled = true
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
	else:
		_main.start_local_game()
		_local_players = 2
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
	NetManager.session_ended.connect(_on_session_ended)
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.player_ko.connect(_on_player_ko)
	GameFeel.slow_motion_started.connect(_on_slowmo_started)
	GameFeel.slow_motion_finished.connect(_on_slowmo_finished)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	for player_id: int in _inputs:
		_inputs[player_id].end_tick()
	_watch_scale()
	if _window_open:
		_watch_window()
	stepped.emit()

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	# Partida 1 con los tiempos de siempre (3 s de fin de ronda y de partida): el resto, cortos.
	await _play_final_ko_match()
	if _role != "client":
		_flow.round_end_ms = SHORT_PAUSE_MS
		_flow.match_end_ms = SHORT_PAUSE_MS
	await _play_timed_match()
	await _play_closed_match()
	_record_compare()
	if _role == "host":
		# El cliente va unos ticks por detras (mala red): el host no cierra hasta que haya llegado.
		await _wait(LINGER_TICKS)
	_close()


## Partida 1: un KO normal y despues el que decide.
func _play_final_ko_match() -> void:
	await _begin_match(STOCKS, MATCH_LIMIT_S)
	await _until_ms(PLACE_MS)
	_place_all()
	await _until_ms(FIRST_KO_MS)
	await _lag_behind()
	if _owns(_victim_id):
		_throw_out(_victim_id)
	await _wait_next_ko("el primer KO")
	# Tiempo de sobra para ver que no hace nada.
	await _wait(60)
	_expect(
		GameFeel.activations == 0,
		"el KO normal activo la camara lenta (%d)" % GameFeel.activations,
	)
	_expect(
		not GameFeel.is_active() and is_equal_approx(GameFeel.get_engine_scale(), 1.0),
		"tras un KO normal el motor va a %f" % GameFeel.get_engine_scale(),
	)
	_slowmo_log.append("m%d:ko1:%d" % [_match_index, GameFeel.activations])
	# Las activaciones de antes del KO que decide se apuntan aqui, con la victima aun sin reaparecer:
	# ningun KO puede estar en camino. Apuntadas justo antes de sacarla (cada proceso con sus
	# ticks), el KO del otro proceso podia adelantarse a la lectura por un tick.
	_activations_at_ko = GameFeel.activations
	# En la vida siguiente a la que perdio: el nodo de la anterior puede seguir aqui si la
	# desaparicion (otro evento) aun no ha llegado.
	await _wait_until(
		_is_in_new_life.bind(_victim_id, _ko_life.get(_victim_id, SpawnManager.NO_LIFE)),
		WAIT_TICKS,
		"que reaparezca la victima",
	)
	await _wait(RESPAWN_SETTLE_TICKS)
	_place_all()
	await _lag_behind()
	# El KO que decide: empieza la camara lenta en este proceso.
	if _owns(_victim_id):
		_throw_out(_victim_id)
	await _wait_next_ko("el ultimo KO")
	await _wait_until(_slowmo_started, WAIT_TICKS, "la camara lenta")
	_expect(GameFeel.activations == _activations_at_ko + 1, "la camara lenta no empezo")
	await _wait_until(_slowmo_done, WAIT_TICKS, "que termine la camara lenta")
	_expect(
		is_equal_approx(GameFeel.get_engine_scale(), 1.0),
		"tras la camara lenta el motor va a %f" % GameFeel.get_engine_scale(),
	)
	_slowmo_log.append(
		"m%d:final:%d/%d" % [_match_index, GameFeel.activations, GameFeel.completions]
	)
	# Hasta el lobby, a velocidad normal.
	await _end_match(_survivor())
	_expect(
		GameFeel.activations == 1 and GameFeel.completions == 1,
		"tras la partida 1: %s" % GameFeel.describe(),
	)


## (Corrutina) Con --late, el proceso que no es el host se queda atras esos ticks.
func _lag_behind() -> void:
	if not NetManager.is_host():
		await _wait(CmdArgs.get_int("late", 0))


## Partida 2: un KO normal y gana el tiempo.
func _play_timed_match() -> void:
	await _begin_match(STOCKS + 1, TIME_LIMIT_S)
	await _until_ms(PLACE_MS)
	_place_all()
	await _until_ms(FIRST_KO_MS)
	await _lag_behind()
	if _owns(_victim_id):
		_throw_out(_victim_id)
	await _wait_next_ko("el KO de la partida por tiempo")
	await _end_match(_survivor())
	_slowmo_log.append(
		"m%d:time:%d/%d" % [_match_index, GameFeel.activations, GameFeel.completions]
	)
	_expect(
		GameFeel.activations == 1,
		"la partida por tiempo activo la camara lenta: %s" % GameFeel.describe(),
	)


## Partida 3: el host la cierra a media ronda.
func _play_closed_match() -> void:
	await _begin_match(STOCKS, CLOSE_LIMIT_S)
	await _until_ms(CLOSE_AFTER_MS)
	if _role != "client":
		_expect(_flow.host_end_match(), "el host no pudo cerrar la partida")
	await _end_match(MatchState.NO_WINNER)
	_slowmo_log.append(
		"m%d:closed:%d/%d" % [_match_index, GameFeel.activations, GameFeel.completions]
	)
	_expect(
		GameFeel.activations == 1,
		"cerrar la partida activo la camara lenta: %s" % GameFeel.describe(),
	)


func _begin_match(stocks: int, time_limit_s: int) -> void:
	var wanted_index: int = _match_index + 1
	if _role != "client":
		var wanted: int = _local_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_referee.stocks_per_player = stocks
		_referee.time_limit_s = time_limit_s
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida %d" % wanted_index)
	await _wait_until(_match_is.bind(wanted_index), WAIT_TICKS, "que empiece la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms


## Espera hasta el lobby y comprueba el ganador y que el motor vuelve a velocidad normal.
func _end_match(expected_winner: int, last: bool = false) -> void:
	await _wait_until(
		_is_phase.bind(MatchState.Phase.MATCH_END),
		WAIT_TICKS,
		"el fin de la partida",
	)
	_expect(
		MatchState.winner_id == expected_winner,
		"partida %d: gana %d (se esperaba %d)"
		% [_match_index, MatchState.winner_id, expected_winner],
	)
	_winners.append("m%d:w%d" % [_match_index, MatchState.winner_id])
	var seen: int = _lobby_returns
	await _wait_until(_lobby_returns_are.bind(seen + 1), WAIT_TICKS, "volver al lobby")
	_expect(
		is_equal_approx(GameFeel.get_engine_scale(), 1.0) and not GameFeel.is_active(),
		"en el lobby el motor va a %f" % GameFeel.get_engine_scale(),
	)
	if last:
		return
	await _wait_until(_own_not_ready, WAIT_TICKS, "que mis jugadores dejen de estar listos")
	await _wait(LOBBY_TICKS)
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)

# --- Ventana de la camara lenta ---


func _on_slowmo_started() -> void:
	_window_open = true
	_window_tick = _tick
	_scale_min = 1.0
	_clock_step_max = 0
	_clock_step_min = 1000000
	_last_now_ms = NetManager.now_ms()
	_separation_max = 0.0
	_base_taken = false
	metrics["window_start_tick"] = _tick
	metrics["window_start_phase"] = MatchState.get_phase_name()
	_expect(
		MatchState.phase == MatchState.Phase.PLAYING,
		"la camara lenta empezo en la fase %s" % MatchState.get_phase_name(),
	)


func _on_slowmo_finished() -> void:
	if not _window_open:
		return
	_window_open = false
	var seconds: float = GameFeel.last_real_seconds
	metrics["window_ticks"] = _tick - _window_tick
	metrics["window_real_seconds"] = snappedf(seconds, 0.001)
	metrics["window_scale_min"] = snappedf(_scale_min, 0.001)
	metrics["window_clock_step_max_ms"] = _clock_step_max
	metrics["window_clock_step_min_ms"] = _clock_step_min
	metrics["window_separation_max_px"] = snappedf(_separation_max, 0.01)
	metrics["window_physics_ticks"] = GameFeel.last_physics_ticks
	metrics["window_wall_ms"] = GameFeel.last_wall_ms
	var expected_ticks: float = seconds * Engine.physics_ticks_per_second
	var ratio: float = float(GameFeel.last_physics_ticks) / maxf(expected_ticks, 1.0)
	metrics["window_tick_ratio"] = snappedf(ratio, 0.001)
	_expect(
		absf(ratio - 1.0) <= TICK_RATE_TOLERANCE,
		"los ticks de fisica en la camara lenta: %d de %.0f esperados (%.3f)"
		% [GameFeel.last_physics_ticks, expected_ticks, ratio],
	)
	_expect(
		_scale_min <= GameFeel.DATA.min_scale + 0.02
		and _scale_min >= SlowMotionData.MIN_ALLOWED_SCALE,
		"la escala mas baja fue %f (la de los datos, %f)" % [_scale_min, GameFeel.DATA.min_scale],
	)
	_expect(
		absf(seconds - GameFeel.DATA.get_duration()) <= 0.05,
		"duro %.3f s reales (datos: %.3f)" % [seconds, GameFeel.DATA.get_duration()],
	)
	# Guardar la captura (--shot-tick) para el proceso unos 150 ms: no es un salto del reloj.
	var shot_stall: bool = CmdArgs.has_flag("shot-tick")
	_expect(
		_clock_step_min >= 0 and (shot_stall or _clock_step_max <= MAX_CLOCK_STEP_MS),
		"el reloj de red dio saltos: %d a %d ms por tick" % [_clock_step_min, _clock_step_max],
	)
	_expect(
		_separation_max <= MAX_JOINT_SEPARATION,
		"articulaciones separadas %.2f px en la camara lenta" % _separation_max,
	)
	if _base_taken:
		_check_window_net(seconds)


## Cada tick: fuera de la ventana el motor va a 1.0 exacto.
func _watch_scale() -> void:
	if GameFeel.is_active():
		_scale_min = minf(_scale_min, GameFeel.get_engine_scale())
	elif not is_equal_approx(GameFeel.get_engine_scale(), 1.0):
		_scale_outside_bad += 1


func _watch_window() -> void:
	var now_ms: int = NetManager.now_ms()
	var step_ms: int = now_ms - _last_now_ms
	_last_now_ms = now_ms
	_clock_step_max = maxi(_clock_step_max, step_ms)
	_clock_step_min = mini(_clock_step_min, step_ms)
	for player_id: int in _spawner.get_spawned_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman != null:
			_separation_max = maxf(_separation_max, stickman.get_max_joint_separation())
	if not _base_taken and GameFeel.get_elapsed_seconds() >= WINDOW_SKIP_SECONDS:
		_take_base()


## Lo que ya habia al cabo de WINDOW_SKIP_SECONDS (los snapshots en vuelo del KO ya se asentaron).
func _take_base() -> void:
	_base_taken = true
	_base_wall_ms = Time.get_ticks_msec()
	_base_now_ms = NetManager.now_ms()
	_base_rejected = _rejected_total()
	_base_requests = NetManager.get_rejected_request_count()
	_base_frame = Engine.get_physics_frames()
	_base_applied.clear()
	for player_id: int in _spawner.get_spawned_ids():
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver != null:
			_base_applied[player_id] = driver.snapshots_applied


## Lo medido en red entre _take_base y el final: sin rechazos, los snapshots siguen llegando y el
## reloj de red sigue al de la maquina.
func _check_window_net(seconds: float) -> void:
	var rejected: int = _rejected_total() - _base_rejected
	var requests: int = NetManager.get_rejected_request_count() - _base_requests
	metrics["window_rejected_snapshots"] = rejected
	metrics["window_rejected_requests"] = requests
	_expect(rejected == 0, "snapshots rechazados en la camara lenta: %d" % rejected)
	_expect(requests == 0, "peticiones rechazadas en la camara lenta: %d" % requests)
	var wall_ms: int = Time.get_ticks_msec() - _base_wall_ms
	var net_ms: int = NetManager.now_ms() - _base_now_ms
	metrics["window_wall_vs_net_ms"] = net_ms - wall_ms
	if not CmdArgs.has_flag("tick-clock"):
		_expect(
			absi(net_ms - wall_ms) <= MAX_CLOCK_DRIFT_MS,
			"el reloj de red avanzo %d ms y el de la maquina %d" % [net_ms, wall_ms],
		)
	var real_seconds: float = seconds - WINDOW_SKIP_SECONDS
	var shares: PackedStringArray = PackedStringArray()
	for player_id: int in _base_applied:
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver == null:
			continue
		var applied: int = driver.snapshots_applied - int(_base_applied[player_id])
		var expected: float = SNAPSHOTS_PER_SECOND * real_seconds
		shares.append("p%d:%d/%.0f" % [player_id, applied, expected])
		_expect(
			float(applied) >= expected * MIN_SNAPSHOT_SHARE,
			"el titere del jugador %d recibio %d snapshots en la camara lenta (se esperaban ~%.0f)"
			% [player_id, applied, expected],
		)
	metrics["window_snapshots"] = " ".join(shares)


func _rejected_total() -> int:
	return (
		_relay.rejected_malformed + _relay.rejected_owner + _relay.rejected_life
		+ _relay.rejected_unspawned + _relay.rejected_unsynced
	)

# --- Quien es quien ---


## El ganador esperado de una partida de dos: el que no es la victima.
func _survivor() -> int:
	for player_id: int in PlayerRegistry.get_player_ids():
		if player_id != _victim_id:
			return player_id
	return MatchState.NO_WINNER


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func _place_all() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var x: float = 0.0 if player_id == _victim_id else -240.0
		var y: float = _main.get_level().get_spawn_points()[1].global_position.y
		stickman.teleport(Vector2(x, y) - stickman.get_center())


func _throw_out(player_id: int) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		_problems.append("no hay stickman del jugador %d que sacar del nivel" % player_id)
		return
	var bottom: float = _main.get_level().blast_rect.end.y
	stickman.teleport(Vector2(0.0, bottom + BELOW_BLAST - stickman.get_center().y))


func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if _local_players >= 2:
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	await _wait_until(
		_own_players_are.bind(_local_players),
		WAIT_TICKS,
		"tener jugador en el registro",
	)
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)

# --- Eventos ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	_phase_log.append("%s/w%d" % [MatchState.describe(), MatchState.winner_id])
	if phase == MatchState.Phase.LOADING and MatchState.round_number == 1:
		_match_index += 1
	elif phase == MatchState.Phase.LOBBY:
		_lobby_returns += 1


func _on_player_ko(ko: Protocol.KoEvent) -> void:
	_kos_seen += 1
	_ko_life[ko.victim_id] = ko.victim_life
	_ko_tick = _tick
	metrics["final_ko_tick"] = _tick


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()


func _record_compare() -> void:
	metrics["slowmo_counts"] = "%d/%d" % [GameFeel.activations, GameFeel.completions]
	metrics["slowmo_log"] = " ".join(_slowmo_log)
	metrics["winners"] = " ".join(_winners)
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["scale_outside_bad_ticks"] = _scale_outside_bad
	metrics["lowest_scale"] = snappedf(GameFeel.lowest_scale, 0.001)
	_expect(
		GameFeel.activations == 1 and GameFeel.completions == 1,
		"al final: %s (se esperaba 1/1)" % GameFeel.describe(),
	)
	_expect(
		_scale_outside_bad == 0,
		"%d ticks con el motor a otra velocidad fuera de la camara lenta" % _scale_outside_bad,
	)
	_expect(
		is_equal_approx(GameFeel.get_engine_scale(), 1.0),
		"al terminar el motor va a %f" % GameFeel.get_engine_scale(),
	)

# --- Condiciones ---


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


## (Corrutina) Espera el siguiente KO del guion. Cuantos van lo cuenta el guion, no lo que este
## proceso llevaba visto al llegar aqui: el dueno de la victima la saca en ese mismo instante y su
## KO puede llegar antes de que este proceso mire (entonces esperaria uno de mas, para siempre).
func _wait_next_ko(what: String) -> void:
	_kos_expected += 1
	await _wait_until(_kos_are.bind(_kos_expected), WAIT_TICKS, what)


## Verdadero cuando el jugador esta en juego y en una vida que no es `life_id` (tras el KO de esa
## vida: ya reaparecio).
func _is_in_new_life(player_id: int, life_id: int) -> bool:
	var current: int = _spawner.get_life_id(player_id)
	return current != SpawnManager.NO_LIFE and current != life_id


func _slowmo_started() -> bool:
	return GameFeel.activations > _activations_at_ko


func _slowmo_done() -> bool:
	return (
		GameFeel.completions >= GameFeel.activations and GameFeel.activations > _activations_at_ko
	)


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _until_ms(offset_ms: int) -> void:
	await _until_net(_start_ms + offset_ms)


func _until_net(time_ms: int) -> void:
	while NetManager.now_ms() < time_ms:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		if condition.call():
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: partida %d, fase %s, vidas '%s', %s"
				% [
					what,
					_match_index,
					MatchState.describe(),
					MatchState.describe_stocks(),
					GameFeel.describe(),
				],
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
	metrics["final_phase_log"] = " > ".join(_phase_log)
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
