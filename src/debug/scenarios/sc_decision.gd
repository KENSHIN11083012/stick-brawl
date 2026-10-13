extends Scenario
## La teoria de decisiones aplicada a una partida de verdad (Main, lobby, RoundFlow, nivel de prueba,
## CombatAuthority, MatchReferee y DecisionTracker), con dos jugadores movidos por guion: A (jugador
## 0) y B (jugador 1). Ver docs/DECISIONES.md.
##
##   sin argumentos de red   partida local: KB1 y KB2
##   --host / --join=...     lo mismo en red 1 + 1 (cada proceso aporta un jugador; A es del host)
##
## La partida, a 3 vidas:
##   1. Primera vida. Cara a cara a 57 px, siete cruces seguidos (A en filas, B en columnas):
##        a. A da un jab y B espera                                  (atacar, esperar)    +5
##        b. B levanta el escudo, A le da un jab (bloqueado) y B,
##           al bajarlo, le devuelve otro                            (atacar, cubrirse)   -5
##        c. A carga un golpe fuerte y B espera                      (atacar, esperar)   +13
##        d. los dos dan un jab a la vez                             (atacar, atacar)      0
##        e. B da un jab y A espera                                  (esperar, atacar)    -5
##        f. A levanta el escudo en vano y, al bajarlo, B le pega    (cubrirse, esperar)  -5
##        g. un segundo quietos                                      (esperar, esperar)    0
##      Despues los dos andan y saltan. B acaba al 23 % y A al 20 %.
##   2. Cuatro KO (saliendo de la zona de muerte): B, A, B y B. Entre uno y otro, los dos andan y
##      saltan. Gana A.
##   3. Resultados y vuelta al lobby; alli se abre el panel de analisis con F2 y se pasan sus paginas.
## Lo que se comprueba:
##   - cada fila de la matriz de transicion de cada jugador suma 1, y el predictor ha puntuado
##     predicciones (se anota su acierto);
##   - la probabilidad de victoria esta siempre en [0, 1], suma 1 y vale, KO a KO, lo calculado a
##     mano (peso = 2 + KO sufridos):
##       reparto (3, 3) 0.5 ; KO de B (3, 2) 0.8208 ; KO de A (2, 2) 0.5 ; KO de B (2, 1) 40/49 ;
##       KO de B (2, 0) 1 para A: el KO final;
##   - el informe sale con una matriz de 3 x 3 bien formada, mezclas que suman 1 y los golpes de la
##     partida repartidos en cruces (uno de ellos bloqueado). En local, donde nadie ve a nadie con
##     retraso, la matriz entera (las casillas sin cruces llevan el valor nominal, *):
##         A = [[0, -5, 9], [5*, 0*, -5], [-5, 5*, 0]]    7 cruces, 6 casillas con datos
##     y su solucion, hecha a mano (x A = v y A y = v con las tres estrategias en la mezcla):
##         valor 20/57 = 0.3509 ; A juega (15, 23, 19) / 57 ; B juega (19, 23, 15) / 57
##   - con el panel cerrado no se rehace ningun texto ni corre su _process, y observar la partida
##     cuesta menos de MAX_TRACKER_USEC por tick;
##   - la linea de los resultados dice lo que se estimaba antes del ultimo KO (82 % y 18 %);
##   - el panel se abre con F2, pasa sus cuatro paginas con todo dentro del recuadro y se cierra;
##   - en red: mismo historial de probabilidades, mismo ganador y mismos golpes en los dos procesos,
##     y ninguna peticion rechazada ni golpe o aviso de KO descartado.
## Semillas 101 a 105: capturas. 101 y 102, el panel en plena partida (paginas 1 y 2); 103 y 104, el
## panel sobre los resultados (paginas 3 y 4); 105, la pantalla de resultados con su linea.

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 2400
const LINGER_TICKS: int = 240
const SHORT_PAUSE_MS: int = 1000
const STOCKS: int = 3
const MATCH_LIMIT_S: int = 120
const PLAYER_A: int = 0
const PLAYER_B: int = 1
const NAMES: PackedStringArray = ["Ana", "Luis"]
## Quien sufre cada KO, en orden.
const VICTIMS: Array[int] = [PLAYER_B, PLAYER_A, PLAYER_B, PLAYER_B]
## Probabilidad de victoria de A tras el reparto y tras cada KO, calculada a mano.
const EXPECTED_ODDS: Array[float] = [0.5, 0.8208, 0.5, 40.0 / 49.0, 1.0]
const EXPECTED_LOG: String = "k0:0.500000/0.500000 k1v1:0.820800/0.179200 k2v0:0.500000/0.500000 k3v1:0.816327/0.183673 k4v1:1.000000/0.000000"
## El guion de la primera vida, en ms de red desde el inicio de la ronda.
const PLACE_MS: int = 600
const JAB_MS: int = 1000
const REPLACE_MS: int = 2200
const SHIELD_MS: int = 2450
const RELEASE_MS: int = 2950
const PUNISH_MS: int = 3050
const STRONG_PLACE_MS: int = 3600
const STRONG_MS: int = 3800
const TRADE_PLACE_MS: int = 5500
const TRADE_MS: int = 5700
const COUNTER_PLACE_MS: int = 6900
const COUNTER_MS: int = 7100
const WASTE_PLACE_MS: int = 8300
const WASTE_SHIELD_MS: int = 8500
const WASTE_RELEASE_MS: int = 8800
const WASTE_PUNISH_MS: int = 9150
const IDLE_PLACE_MS: int = 9700
const MOVE_MS: int = 11000
## Ticks que se mantiene el boton para que salga el golpe fuerte (carga 36).
const STRONG_HOLD_TICKS: int = 45
## Lo que deja el guion en local: % de cada uno al primer KO, golpes y la matriz con su solucion.
const EXPECTED_PERCENTS: String = "0:20.0 1:23.0"
const EXPECTED_HITS: int = 7
const EXPECTED_MATRIX: Array[Array] = [[0.0, -5.0, 9.0], [5.0, 0.0, -5.0], [-5.0, 5.0, 0.0]]
const EXPECTED_COUNTS: Array[Array] = [[1, 1, 2], [0, 0, 1], [1, 0, 1]]
const EXPECTED_VALUE: float = 20.0 / 57.0
const EXPECTED_MIX_A: Array[float] = [15.0 / 57.0, 23.0 / 57.0, 19.0 / 57.0]
const EXPECTED_MIX_B: Array[float] = [19.0 / 57.0, 23.0 / 57.0, 15.0 / 57.0]
const SOLVE_TOLERANCE: float = 0.000001
const HIT_DISTANCE: float = 57.0
const FAR_DISTANCE: float = 240.0
const BELOW_BLAST: float = 60.0
const TAP_TICKS: int = 2
const JUMP_BUTTON: StringName = &"jump"
const SETTLE_TICKS: int = 60
const KEY_TICKS: int = 3
const SHOT_TICKS: int = 30
## Umbrales.
const ODDS_TOLERANCE: float = 0.000001
const MIN_TRANSITIONS: int = 6
const MIN_PREDICTIONS: int = 4
const MIN_CROSSINGS: int = 4
## Lo mas que puede costar observar un tick (microsegundos de reloj; un tick son 8333).
const MAX_TRACKER_USEC: float = 250.0
## Lo mas que puede tardar en rehacerse el texto de una pagina del panel (ms).
const MAX_PAGE_MS: float = 40.0
const SHOT_FIRST_SEED: int = 101
const SHOT_RESULTS_SEED: int = 105

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _combat: CombatAuthority = null
var _referee: MatchReferee = null
var _tracker: DecisionTracker = null
var _panel: AnalysisPanel = null
var _role: String = "local"
var _local_players: int = 1
var _tick: int = 0
var _start_ms: int = 0
var _match_index: int = 0
var _leaving: bool = false
var _lobby_returns: int = 0
var _kos_seen: int = 0
var _commits_seen: int = 0
var _winner_seen: int = MatchState.NO_WINNER
var _percents_at_first_ko: String = ""
var _odds_bad: int = 0
var _closed_refreshes: int = 0
var _inputs: Dictionary[int, PlayerInput] = { }
var _problems: PackedStringArray = PackedStringArray()
var _phase_log: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 9000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_referee = _main.get_referee()
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_tracker = _main.get_decision()
	process_priority = 100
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
	_panel = _main.get_analysis()
	if _tracker == null or _panel == null:
		finish(false, "Main no tiene DecisionTracker o AnalysisPanel")
		return
	_tracker.profile_enabled = true
	metrics["role"] = _role
	NetManager.session_ended.connect(_on_session_ended)
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.player_ko.connect(_on_player_ko)
	_combat.hit_committed.connect(_on_hit_committed)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	for player_id: int in _inputs:
		_inputs[player_id].end_tick()
	_watch_odds()
	stepped.emit()

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	if _role != "client" and not _is_shot_over_results():
		_flow.round_end_ms = SHORT_PAUSE_MS
		_flow.match_end_ms = SHORT_PAUSE_MS
	await _begin_match()
	_check_start()
	await _fight_first_life()
	for index: int in VICTIMS.size():
		await _play_ko(index)
		if _is_shot(index):
			await _shoot_panel(seed_value - SHOT_FIRST_SEED)
			return
	_check_before_the_end()
	await _wait_until(
		_is_phase.bind(MatchState.Phase.MATCH_END),
		WAIT_TICKS,
		"el fin de la partida",
	)
	_check_results()
	if _is_shot_over_results():
		if seed_value == SHOT_RESULTS_SEED:
			await _wait(SHOT_TICKS)
			_finish_for_shot()
		else:
			await _shoot_panel(seed_value - SHOT_FIRST_SEED)
		return
	var seen: int = _lobby_returns
	await _wait_until(_lobby_returns_are.bind(seen + 1), WAIT_TICKS, "volver al lobby")
	_record_compare()
	await _check_panel()
	if _role == "host":
		# El cliente va unos ticks por detras: el host no cierra hasta que haya llegado.
		await _wait(LINGER_TICKS)
	_close()


func _begin_match() -> void:
	if _role != "client":
		var wanted: int = _local_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_referee.stocks_per_player = STOCKS
		_referee.time_limit_s = MATCH_LIMIT_S
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _wait_until(_match_is.bind(1), WAIT_TICKS, "que empiece la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms


## La primera vida: los siete cruces del guion (ver la cabecera) y un rato de andar y saltar.
func _fight_first_life() -> void:
	# a. Un jab de A que entra.
	await _until_ms(PLACE_MS)
	_place_face_to_face()
	await _until_ms(JAB_MS)
	await _tap(PLAYER_A, AttackController.BUTTON)
	await _wait_until(_percent_is.bind(PLAYER_B, 50), WAIT_TICKS, "el jab de A")
	# b. Un jab de A contra el escudo de B, y el castigo.
	await _until_ms(REPLACE_MS)
	_place_face_to_face()
	await _until_ms(SHIELD_MS)
	_hold(PLAYER_B, ShieldController.BUTTON, true)
	await _tap(PLAYER_A, AttackController.BUTTON)
	await _wait_until(_commits_are.bind(2), WAIT_TICKS, "el golpe bloqueado")
	_expect(
		MatchState.get_percent_tenths(PLAYER_B) == 50,
		"el golpe bloqueado cambio el %% de B: %.1f" % MatchState.get_percent(PLAYER_B),
	)
	await _until_ms(RELEASE_MS)
	_hold(PLAYER_B, ShieldController.BUTTON, false)
	await _until_ms(PUNISH_MS)
	await _tap(PLAYER_B, AttackController.BUTTON)
	await _wait_until(_percent_is.bind(PLAYER_A, 50), WAIT_TICKS, "el jab de vuelta de B")
	# c. Un golpe fuerte de A.
	await _until_ms(STRONG_PLACE_MS)
	_place_face_to_face()
	await _until_ms(STRONG_MS)
	_hold(PLAYER_A, AttackController.BUTTON, true)
	await _wait(STRONG_HOLD_TICKS)
	_hold(PLAYER_A, AttackController.BUTTON, false)
	# d. Los dos a la vez.
	await _until_ms(TRADE_PLACE_MS)
	_place_face_to_face()
	await _until_ms(TRADE_MS)
	_hold(PLAYER_A, AttackController.BUTTON, true)
	_hold(PLAYER_B, AttackController.BUTTON, true)
	await _wait(TAP_TICKS)
	_hold(PLAYER_A, AttackController.BUTTON, false)
	_hold(PLAYER_B, AttackController.BUTTON, false)
	# e. Un jab de B.
	await _until_ms(COUNTER_PLACE_MS)
	_place_face_to_face()
	await _until_ms(COUNTER_MS)
	await _tap(PLAYER_B, AttackController.BUTTON)
	# f. A gasta el escudo y B le pega mientras no puede volver a levantarlo.
	await _until_ms(WASTE_PLACE_MS)
	_place_face_to_face()
	await _until_ms(WASTE_SHIELD_MS)
	_hold(PLAYER_A, ShieldController.BUTTON, true)
	await _until_ms(WASTE_RELEASE_MS)
	_hold(PLAYER_A, ShieldController.BUTTON, false)
	await _until_ms(WASTE_PUNISH_MS)
	await _tap(PLAYER_B, AttackController.BUTTON)
	# g. Quietos, cara a cara.
	await _until_ms(IDLE_PLACE_MS)
	_place_face_to_face()
	await _until_ms(MOVE_MS)
	_place_apart()
	await _move_around()


## Un KO: los dos a la plataforma, un rato de andar y saltar, y la victima sale de la zona.
func _play_ko(index: int) -> void:
	var victim: int = VICTIMS[index]
	await _wait_until(_all_spawned, WAIT_TICKS, "que esten los dos en el nivel")
	await _wait(SETTLE_TICKS)
	_place_apart()
	await _move_around()
	if _owns(victim):
		_throw_out(victim)
	# Por numero de KO, no "uno mas que ahora": con mala red, el proceso que no maneja a la victima
	# puede llegar aqui cuando el KO ya ha pasado.
	await _wait_until(_kos_are.bind(index + 1), WAIT_TICKS, "el KO numero %d" % (index + 1))
	_check_odds_after_ko(index + 1)
	# El KO y la desaparicion son dos eventos seguidos: hasta que no llega el segundo, la victima
	# sigue "en el nivel" y el paso siguiente no debe darla por reaparecida.
	await _wait_until(_is_despawned.bind(victim), WAIT_TICKS, "que desaparezca la victima")


## Andar a la derecha, parar, saltar, andar a la izquierda y parar (cada proceso, sus jugadores).
func _move_around() -> void:
	_set_move(1.0)
	await _wait(40)
	_set_move(0.0)
	await _wait(24)
	for player_id: int in _inputs:
		_inputs[player_id].set_held(JUMP_BUTTON, true)
	await _wait(4)
	for player_id: int in _inputs:
		_inputs[player_id].set_held(JUMP_BUTTON, false)
	await _wait(70)
	_set_move(-1.0)
	await _wait(40)
	_set_move(0.0)
	await _wait(24)

# --- Comprobaciones ---


## Al repartirse las vidas: igualados, y el panel cerrado sin hacer nada.
func _check_start() -> void:
	_expect(_tracker.has_match() and _tracker.is_observing(), "el tracker no sigue la partida")
	_expect(
		_tracker.get_participants() == PackedInt32Array([PLAYER_A, PLAYER_B]),
		"participantes: %s" % _tracker.get_participants(),
	)
	_expect(
		_tracker.win_history.size() == 1,
		"al empezar el historial tiene %d entradas" % _tracker.win_history.size(),
	)
	_check_odds_value(0)
	_check_panel_is_idle("al empezar")


func _check_odds_after_ko(kos: int) -> void:
	_expect(
		_tracker.win_history.size() == kos + 1,
		"tras %d KO el historial tiene %d entradas" % [kos, _tracker.win_history.size()],
	)
	_check_odds_value(kos)
	_check_panel_is_idle("tras el KO %d" % kos)


## La probabilidad de victoria de A frente a la calculada a mano, y que con la de B suma 1.
func _check_odds_value(kos: int) -> void:
	var odds_a: float = _tracker.get_win_probability(PLAYER_A)
	var odds_b: float = _tracker.get_win_probability(PLAYER_B)
	metrics["odds_a_after_%d_kos" % kos] = snappedf(odds_a, 0.000001)
	_expect(
		absf(odds_a - EXPECTED_ODDS[kos]) <= ODDS_TOLERANCE,
		"tras %d KO, P(gana A) = %.6f (se esperaba %.6f)" % [kos, odds_a, EXPECTED_ODDS[kos]],
	)
	_expect(
		absf(odds_a + odds_b - 1.0) <= ODDS_TOLERANCE,
		"tras %d KO las probabilidades suman %.6f" % [kos, odds_a + odds_b],
	)


## Cada tick: las probabilidades en [0, 1] y sumando 1.
func _watch_odds() -> void:
	var state: DecisionTracker.WinEntry = _tracker.get_win_state()
	if state == null:
		return
	var total: float = 0.0
	for value: float in state.probabilities:
		total += value
		if value < 0.0 or value > 1.0:
			_odds_bad += 1
	if absf(total - 1.0) > ODDS_TOLERANCE:
		_odds_bad += 1


func _check_panel_is_idle(moment: String) -> void:
	_expect(
		not _panel.is_open() and not _panel.visible and not _panel.is_processing(),
		"%s el panel cerrado esta trabajando" % moment,
	)
	_expect(
		_panel.refresh_count == _closed_refreshes,
		"%s el panel cerrado rehizo su texto %d veces"
		% [moment, _panel.refresh_count - _closed_refreshes],
	)


## Con la partida decidida: el KO final, las cadenas de acciones, el informe y lo que costo.
func _check_before_the_end() -> void:
	var last: DecisionTracker.WinEntry = _tracker.get_win_state()
	_expect(last != null and last.is_decided(), "tras el KO final la cadena no esta absorbida")
	_expect(
		_tracker.describe_win_history() == EXPECTED_LOG,
		"historial '%s' (se esperaba '%s')" % [_tracker.describe_win_history(), EXPECTED_LOG],
	)
	_expect(
		_odds_bad == 0,
		"%d ticks con probabilidades fuera de [0, 1] o que no suman 1" % _odds_bad,
	)
	_check_predictors()
	_check_report()
	var usec: float = _tracker.get_profile_usec_per_tick()
	metrics["tracker_usec_per_tick"] = snappedf(usec, 0.01)
	metrics["tracker_ticks"] = _tracker.profile_ticks
	_expect(
		_tracker.profile_ticks > 0 and usec <= MAX_TRACKER_USEC,
		"observar cuesta %.1f us por tick (max %.0f)" % [usec, MAX_TRACKER_USEC],
	)
	_check_panel_is_idle("con la partida decidida")


func _check_predictors() -> void:
	var accuracies: PackedStringArray = PackedStringArray()
	var transitions: PackedStringArray = PackedStringArray()
	for player_id: int in [PLAYER_A, PLAYER_B]:
		var predictor: ActionPredictor = _tracker.get_predictor(player_id)
		var matrix: Array[PackedFloat64Array] = predictor.get_matrix()
		var problem: String = MarkovChain.stochastic_error(matrix)
		_expect(
			problem.is_empty() and matrix.size() == ActionStates.COUNT,
			"la matriz de transicion del jugador %d no vale: %s" % [player_id, problem],
		)
		var worst: float = 0.0
		for row: PackedFloat64Array in matrix:
			worst = maxf(worst, absf(MatrixMath.sum(row) - 1.0))
		_expect(
			worst <= ODDS_TOLERANCE,
			"una fila del jugador %d suma 1 +- %.9f" % [player_id, worst],
		)
		_expect(
			predictor.transitions >= MIN_TRANSITIONS,
			"el jugador %d solo tiene %d cambios de accion" % [player_id, predictor.transitions],
		)
		_expect(
			predictor.predictions_made >= MIN_PREDICTIONS,
			"del jugador %d solo se puntuaron %d predicciones"
			% [player_id, predictor.predictions_made],
		)
		var accuracy: float = predictor.get_accuracy()
		_expect(
			accuracy >= 0.0 and accuracy <= 1.0,
			"acierto del jugador %d: %f" % [player_id, accuracy],
		)
		var stationary: PackedFloat64Array = predictor.get_stationary()
		_expect(
			stationary.size() == ActionStates.COUNT
			and absf(MatrixMath.sum(stationary) - 1.0) <= ODDS_TOLERANCE,
			"la distribucion estacionaria del jugador %d no vale" % player_id,
		)
		accuracies.append(
			"p%d:%d/%d" % [player_id, predictor.predictions_right, predictor.predictions_made],
		)
		transitions.append("p%d:%d" % [player_id, predictor.transitions])
	metrics["accuracy"] = " ".join(accuracies)
	metrics["transitions"] = " ".join(transitions)
	metrics["accuracy_all"] = snappedf(_tracker.get_accuracy(), 0.001)


func _check_report() -> void:
	var report: GameReport.Report = _tracker.get_report()
	if report == null or not report.valid:
		_problems.append("no hay informe valido: %s" % (report.error if report != null else "null"))
		return
	_expect(
		MatrixMath.shape_error(report.matrix).is_empty()
		and report.matrix.size() == GameReport.STRATEGIES
		and report.matrix[0].size() == GameReport.STRATEGIES,
		"la matriz de pagos no es de 3 x 3",
	)
	for mix: PackedFloat64Array in [
		report.mix_first,
		report.mix_second,
		report.solution.row_strategy,
		report.solution.col_strategy,
	]:
		_expect(
			MatrixMath.distribution_error(mix, GameReport.STRATEGIES).is_empty(),
			"una mezcla del informe no es una distribucion: %s" % mix,
		)
	_expect(report.crossings >= MIN_CROSSINGS, "el informe solo tiene %d cruces" % report.crossings)
	# El valor del juego queda entre lo que asegura cada mezcla real.
	_expect(
		report.guarantee_first <= report.solution.value + ODDS_TOLERANCE
		and report.guarantee_second >= report.solution.value - ODDS_TOLERANCE,
		"valor %f fuera de [%f, %f]"
		% [report.solution.value, report.guarantee_first, report.guarantee_second],
	)
	var hits: int = 0
	var blocks: int = 0
	for encounter: EncounterLog.Encounter in _tracker.get_log(PLAYER_A, PLAYER_B).encounters:
		hits += encounter.hits
		blocks += encounter.blocks
	metrics["hit_totals"] = "hits:%d blocks:%d" % [hits, blocks]
	_expect(
		hits >= MIN_CROSSINGS and blocks == 1,
		"golpes en los cruces: %d confirmados y %d bloqueados" % [hits, blocks],
	)
	metrics["crossings"] = report.crossings
	metrics["observed_cells"] = report.observed_cells
	metrics["payoff_matrix"] = _matrix_text(report.matrix)
	metrics["cell_counts"] = _matrix_text(report.cell_counts)
	metrics["game_value"] = snappedf(report.solution.value, 0.0001)
	metrics["optimal_first"] = _mix_text(report.solution.row_strategy)
	metrics["optimal_second"] = _mix_text(report.solution.col_strategy)
	metrics["real_first"] = _mix_text(report.mix_first)
	metrics["real_second"] = _mix_text(report.mix_second)
	metrics["solution_method"] = report.solution.method
	metrics["dominated"] = ", ".join(report.reduction.steps)
	if _role != "local":
		return
	# En local nadie ve a nadie con retraso: el guion entero, exacto.
	_expect(
		hits == EXPECTED_HITS,
		"golpes confirmados en los cruces: %d (%d)" % [hits, EXPECTED_HITS],
	)
	_expect(
		_percents_at_first_ko == EXPECTED_PERCENTS,
		"al primer KO los %% eran '%s' (se esperaba '%s')"
		% [_percents_at_first_ko, EXPECTED_PERCENTS],
	)
	for row: int in GameReport.STRATEGIES:
		for col: int in GameReport.STRATEGIES:
			var payoff: float = EXPECTED_MATRIX[row][col]
			var seen: int = EXPECTED_COUNTS[row][col]
			_expect(
				is_equal_approx(report.matrix[row][col], payoff)
				and roundi(report.cell_counts[row][col]) == seen,
				"casilla (%s, %s): %.2f con %d cruces (se esperaba %.2f con %d)"
				% [
					ActionStates.STRATEGY_NAMES[row],
					ActionStates.STRATEGY_NAMES[col],
					report.matrix[row][col],
					roundi(report.cell_counts[row][col]),
					payoff,
					seen,
				],
			)
	_expect(
		absf(report.solution.value - EXPECTED_VALUE) <= SOLVE_TOLERANCE,
		"valor del juego %.6f (se esperaba %.6f)" % [report.solution.value, EXPECTED_VALUE],
	)
	for strategy: int in GameReport.STRATEGIES:
		_expect(
			absf(report.solution.row_strategy[strategy] - EXPECTED_MIX_A[strategy])
			<= SOLVE_TOLERANCE
			and absf(report.solution.col_strategy[strategy] - EXPECTED_MIX_B[strategy])
			<= SOLVE_TOLERANCE,
			"mezcla optima de %s: %.6f y %.6f (se esperaban %.6f y %.6f)"
			% [
				ActionStates.STRATEGY_NAMES[strategy],
				report.solution.row_strategy[strategy],
				report.solution.col_strategy[strategy],
				EXPECTED_MIX_A[strategy],
				EXPECTED_MIX_B[strategy],
			],
		)
	_expect(
		report.reduction.steps.is_empty(),
		"hay dominadas: %s" % ", ".join(report.reduction.steps),
	)
	_expect(not report.saddle.exists, "hay punto de silla")


## La pantalla de resultados: el ganador y la linea con lo que se estimaba antes del ultimo KO.
func _check_results() -> void:
	var results: ResultsOverlay = _main.get_results()
	_winner_seen = MatchState.winner_id
	_expect(MatchState.winner_id == PLAYER_A, "gana %d (se esperaba A)" % MatchState.winner_id)
	var line: String = results.get_odds_text()
	metrics["results_line"] = line
	_expect(
		results.visible and line == _tracker.get_results_line() and not line.is_empty(),
		"la linea de los resultados es '%s'" % line,
	)
	_expect(
		line.contains("%s 82 %%" % NAMES[PLAYER_A]) and line.contains("%s 18 %%" % NAMES[PLAYER_B]),
		"la linea no dice 82 %% y 18 %%: '%s'" % line,
	)
	var screen: Rect2 = Rect2(Vector2.ZERO, results.get_viewport_rect().size)
	for rect: Rect2 in results.get_text_rects():
		_expect(
			screen.encloses(rect),
			"un texto de los resultados se sale de la pantalla: %s" % rect,
		)


## El panel con F2: abre, pasa sus paginas con todo dentro del recuadro y se cierra.
func _check_panel() -> void:
	_check_panel_is_idle("antes de abrirlo")
	_expect(
		_tracker.has_match() and not _tracker.is_observing(),
		"en el lobby el tracker no conserva la partida",
	)
	_expect(
		_tracker.describe_win_history() == EXPECTED_LOG,
		"en el lobby el historial cambio: '%s'" % _tracker.describe_win_history(),
	)
	var screen: Rect2 = Rect2(Vector2.ZERO, _panel.get_viewport_rect().size)
	var slowest_ms: float = 0.0
	for page: int in ReportText.PAGE_COUNT:
		await _tap_key(DebugInput.KEY_ANALYSIS)
		_expect(
			_panel.is_open() and _panel.get_page() == page,
			"tras pulsar F2 %d veces el panel esta en la pagina %d" % [page + 1, _panel.get_page()],
		)
		_expect(
			_panel.get_text().contains(ReportText.PAGE_TITLES[page]),
			"la pagina %d no lleva su titulo" % page,
		)
		_expect(
			not _panel.get_text().contains(ReportText.NO_DATA),
			"la pagina %d dice que no hay datos" % page,
		)
		var before: int = Time.get_ticks_usec()
		_panel.refresh()
		slowest_ms = maxf(slowest_ms, (Time.get_ticks_usec() - before) / 1000.0)
		# Un frame para que los contenedores coloquen los textos.
		await get_tree().process_frame
		var box: Rect2 = _panel.get_box_rect()
		_expect(screen.encloses(box), "el recuadro del panel se sale de la pantalla: %s" % box)
		for rect: Rect2 in _panel.get_text_rects():
			_expect(
				box.grow(1.0).encloses(rect),
				"pagina %d: un texto se sale del recuadro: %s (recuadro %s)" % [page, rect, box],
			)
	metrics["panel_page_ms_max"] = snappedf(slowest_ms, 0.01)
	_expect(
		slowest_ms <= MAX_PAGE_MS,
		"rehacer una pagina tarda %.1f ms (max %.0f)" % [slowest_ms, MAX_PAGE_MS],
	)
	await _tap_key(DebugInput.KEY_ANALYSIS)
	_expect(not _panel.is_open(), "tras la ultima pagina, F2 no cierra el panel")
	_closed_refreshes = _panel.refresh_count
	await _wait(30)
	_check_panel_is_idle("cerrado otra vez")


## Lo que se compara entre procesos.
func _record_compare() -> void:
	metrics["win_log"] = _tracker.describe_win_history()
	metrics["winners"] = "w%d" % _winner_seen
	metrics["percents_at_first_ko"] = _percents_at_first_ko
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["names"] = PlayerRegistry.describe_names()
	var rejected_requests: int = NetManager.get_rejected_request_count()
	metrics["rejected_requests"] = rejected_requests
	metrics["rejected_snapshots_bad"] = _relay.rejected_malformed + _relay.rejected_owner
	_expect(rejected_requests == 0, "peticiones rechazadas: %d" % rejected_requests)
	_expect(
		_relay.rejected_malformed + _relay.rejected_owner == 0,
		"snapshots mal formados o de otro dueno: %d"
		% (_relay.rejected_malformed + _relay.rejected_owner),
	)
	if NetManager.is_host():
		metrics["hit_discards"] = _combat.describe_discards()
		metrics["ko_discards"] = _referee.describe_discards()
		_expect(
			_combat.get_total_discards() == 0,
			"golpes descartados: %s" % _combat.describe_discards(),
		)
		_expect(
			_referee.get_total_discards() == 0,
			"avisos de KO descartados: %s" % _referee.describe_discards(),
		)

# --- Capturas ---


## Semillas 101 y 102: la captura se toma en plena partida, tras el KO de ese numero.
func _is_shot(ko_index: int) -> bool:
	return (seed_value == SHOT_FIRST_SEED or seed_value == SHOT_FIRST_SEED + 1) and ko_index == 2


## Semillas 103 a 105: la captura se toma sobre la pantalla de resultados.
func _is_shot_over_results() -> bool:
	return seed_value >= SHOT_FIRST_SEED + 2 and seed_value <= SHOT_RESULTS_SEED


func _shoot_panel(page: int) -> void:
	_panel.open_page(page)
	await _wait(SHOT_TICKS)
	_expect(
		_panel.is_open() and _panel.get_page() == page,
		"el panel no esta en la pagina %d" % page,
	)
	_finish_for_shot()


## Termina sin salir de la sesion: la captura del harness coge lo que hay en pantalla.
func _finish_for_shot() -> void:
	_leaving = true
	finish(_problems.is_empty(), "; ".join(_problems))

# --- Jugadores ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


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
		if player_id < NAMES.size():
			PlayerRegistry.request_set_name(player_id, NAMES[player_id])
		PlayerRegistry.request_set_ready(player_id, true)


func _ground_y() -> float:
	return _main.get_level().get_spawn_points()[1].global_position.y


## A y B cara a cara, a distancia de golpe, apuntandose.
func _place_face_to_face() -> void:
	_place(PLAYER_A, -HIT_DISTANCE, 1)
	_place(PLAYER_B, 0.0, -1)


## A y B separados (mas que la distancia de pelea), para andar y saltar sin cruzarse.
func _place_apart() -> void:
	_place(PLAYER_A, -FAR_DISTANCE, 1)
	_place(PLAYER_B, 0.0, -1)


func _place(player_id: int, x: float, facing: int) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null or not _owns(player_id):
		return
	stickman.teleport(Vector2(x, _ground_y()) - stickman.get_center())
	stickman.set_facing(facing)
	_inputs[player_id].aim = Vector2(facing, 0.0)


func _throw_out(player_id: int) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		_problems.append("no hay stickman del jugador %d que sacar del nivel" % player_id)
		return
	var bottom: float = _main.get_level().blast_rect.end.y
	stickman.teleport(Vector2(0.0, bottom + BELOW_BLAST - stickman.get_center().y))


## Pulsa y suelta un boton de un jugador (si es de este proceso).
func _tap(player_id: int, button: StringName) -> void:
	_hold(player_id, button, true)
	await _wait(TAP_TICKS)
	_hold(player_id, button, false)


func _hold(player_id: int, button: StringName, held: bool) -> void:
	if _inputs.has(player_id):
		_inputs[player_id].set_held(button, held)


func _set_move(direction: float) -> void:
	for player_id: int in _inputs:
		_inputs[player_id].move = Vector2(direction, 0.0)


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(KEY_TICKS)


func _matrix_text(matrix: Array[PackedFloat64Array]) -> String:
	var rows: PackedStringArray = PackedStringArray()
	for row: PackedFloat64Array in matrix:
		var cells: PackedStringArray = PackedStringArray()
		for value: float in row:
			cells.append("%.2f" % value)
		rows.append(" ".join(cells))
	return " | ".join(rows)


func _mix_text(mix: PackedFloat64Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: float in mix:
		parts.append("%.3f" % value)
	return "/".join(parts)

# --- Eventos ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	_phase_log.append("%s/w%d" % [MatchState.describe(), MatchState.winner_id])
	if phase == MatchState.Phase.LOADING and MatchState.round_number == 1:
		_match_index += 1
	elif phase == MatchState.Phase.LOBBY:
		_lobby_returns += 1


func _on_player_ko(_ko: Protocol.KoEvent) -> void:
	_kos_seen += 1
	if _kos_seen == 1:
		# El % de cada uno tras los siete cruces: en este evento es igual en todos los procesos.
		_percents_at_first_ko = MatchState.describe_percents()


func _on_hit_committed(_commit: Protocol.HitCommit) -> void:
	_commits_seen += 1


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()

# --- Condiciones ---


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _all_ready(count: int) -> bool:
	return (
		MatchState.phase == MatchState.Phase.LOBBY
		and PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()
	)


func _all_spawned() -> bool:
	return (
		_spawner.get_player_node(PLAYER_A) != null and _spawner.get_player_node(PLAYER_B) != null
	)


func _is_despawned(player_id: int) -> bool:
	return _spawner.get_player_node(player_id) == null


func _match_is(index: int) -> bool:
	return _match_index >= index


func _lobby_returns_are(count: int) -> bool:
	return _lobby_returns >= count


func _kos_are(count: int) -> bool:
	return _kos_seen >= count


func _commits_are(count: int) -> bool:
	return _commits_seen >= count


func _percent_is(player_id: int, tenths: int) -> bool:
	return MatchState.get_percent_tenths(player_id) == tenths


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
	while NetManager.now_ms() < _start_ms + offset_ms:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		if condition.call():
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, vidas '%s', historial '%s'"
				% [
					what,
					MatchState.describe(),
					MatchState.describe_stocks(),
					_tracker.describe_win_history(),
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
	metrics["final_win_log"] = _tracker.describe_win_history()
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
