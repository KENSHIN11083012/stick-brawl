extends GutTest
## DecisionTracker: lo que observa de una partida (este proceso hace de host; los jugadores son
## titeres a los que se les ponen las marcas a mano) y lo que calcula con ello.
##
## Probabilidad de victoria de una partida a 3 vidas en la que el jugador 1 sufre los tres KO
## (peso = 2 + KO sufridos; ver test_match_chain.gd):
##   reparto      (3, 3) pesos (2, 2): 0.5 / 0.5
##   1er KO       (3, 2) pesos (2, 3): 0.8208 / 0.1792
##   2o KO        (3, 1) pesos (2, 4): el 0 solo pierde con tres KO suyos seguidos, cada uno con
##                probabilidad 2/6: 1 - (1/3)^3 = 26/27 = 0.962963 / 0.037037
##   3er KO       (3, 0): 1 / 0

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const TOLERANCE: float = 1.0e-9
const GROUND: int = RagdollCodec.Flag.GROUNDED
const ATTACKING: int = RagdollCodec.Flag.GROUNDED | RagdollCodec.Flag.ATTACKING
const BLOCKING: int = RagdollCodec.Flag.GROUNDED | RagdollCodec.Flag.BLOCKING
const STUNNED: int = RagdollCodec.Flag.HITSTUN
const HOLD: int = ActionPredictor.MIN_HOLD_TICKS

var _tracker: DecisionTracker = null
var _nodes: Dictionary[int, StickmanPuppet] = { }


func before_each() -> void:
	Settings.use_memory()
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()
	_nodes.clear()
	_tracker = DecisionTracker.create(null)
	_tracker.node_source = _node_of
	add_child_autofree(_tracker)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _node_of(player_id: int) -> Node2D:
	return _nodes.get(player_id)


## Da de alta `count` jugadores y pone a cada uno un titere en el nivel, separados `gap` px.
func _add_players(count: int, gap: float = 100.0) -> void:
	for index: int in count:
		var player_id: int = PlayerRegistry.host_add_player(
			NetManager.get_local_peer_id(),
			index,
			index,
		)
		assert_eq(player_id, index, "se dio de alta")
		_place(player_id, Vector2(gap * index, -56.0))


func _place(player_id: int, at: Vector2) -> void:
	var shown: StickmanPuppet = _nodes.get(player_id)
	if shown == null:
		shown = StickmanPuppet.create(CONFIG, player_id, at, Color.WHITE)
		add_child_autofree(shown)
		_nodes[player_id] = shown
	shown.set_pose(StickmanPuppet.make_standing_pose(CONFIG, at))
	shown.set_flags(GROUND)


## Empieza una partida con los jugadores `mask` y `stocks` vidas, hasta la fase PLAYING.
func _start_match(mask: int, stocks: int) -> void:
	MatchState.host_announce(MatchState.Phase.LOADING, 1, 0)
	_announce_stocks(mask, stocks, [stocks, stocks, stocks, stocks])
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, 0, NetManager.now_ms() + 60000)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, NetManager.now_ms())


func _announce_stocks(mask: int, per_player: int, stocks: Array[int]) -> void:
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.valid = true
	state.in_match_mask = mask
	state.stocks_per_player = per_player
	for player_id: int in Protocol.MAX_PLAYERS:
		state.stocks[player_id] = stocks[player_id] if mask & (1 << player_id) != 0 else 0
	state.time_limit_s = 300
	MatchState.host_announce_stocks(state)


func _ko(victim_id: int, stocks_left: int, attacker_id: int = -1) -> void:
	var ko: Protocol.KoEvent = Protocol.KoEvent.new()
	ko.valid = true
	ko.victim_id = victim_id
	ko.victim_life = 0
	ko.stocks_left = stocks_left
	ko.attacker_id = attacker_id
	MatchState.host_announce_ko(ko)


func _steps(ticks: int) -> void:
	for _tick: int in ticks:
		_tracker.step_tick()


func _hit(hit_id: int, attacker_id: int, victim_id: int, tenths: int, result: int) -> void:
	var hit: Protocol.HitEvent = Protocol.HitEvent.new()
	hit.valid = true
	hit.hit_id = hit_id
	hit.attacker_id = attacker_id
	hit.victim_id = victim_id
	hit.damage_tenths = tenths
	_tracker.on_hit(hit)
	var commit: Protocol.HitCommit = Protocol.HitCommit.new()
	commit.valid = true
	commit.hit_id = hit_id
	commit.result = result
	commit.attacker_id = attacker_id
	commit.victim_id = victim_id
	_tracker.on_commit(commit)

# --- Ciclo de la partida ---


func test_nothing_is_tracked_before_a_match() -> void:
	_add_players(2)
	assert_false(_tracker.has_match())
	assert_false(_tracker.is_observing())
	_steps(20)
	assert_null(_tracker.get_win_state())
	assert_null(_tracker.get_report())
	assert_eq(_tracker.get_results_line(), "")
	assert_eq(_tracker.describe_win_history(), "")
	assert_almost_eq(_tracker.get_accuracy(), -1.0, TOLERANCE)


func test_a_match_starts_with_even_odds() -> void:
	_add_players(2)
	_start_match(0b0011, 3)
	assert_true(_tracker.has_match())
	assert_true(_tracker.is_observing())
	assert_eq(_tracker.get_participants(), PackedInt32Array([0, 1]))
	var state: DecisionTracker.WinEntry = _tracker.get_win_state()
	assert_not_null(state)
	assert_almost_eq(state.probabilities[0], 0.5, TOLERANCE)
	assert_almost_eq(state.probabilities[1], 0.5, TOLERANCE)
	assert_almost_eq(state.expected_kos, 4.125, TOLERANCE)
	assert_eq(state.victim_id, DecisionTracker.NO_PLAYER)
	assert_eq(state.state_count, 15)
	assert_eq(state.method, MatchChain.METHOD_FUNDAMENTAL)
	assert_eq(_tracker.win_history.size(), 1)
	assert_almost_eq(_tracker.get_win_probability(0), 0.5, TOLERANCE)
	assert_almost_eq(_tracker.get_win_probability(7), -1.0, TOLERANCE)


func test_win_probability_follows_each_ko() -> void:
	_add_players(2)
	_start_match(0b0011, 3)
	_ko(1, 2, 0)
	assert_almost_eq(_tracker.get_win_probability(0), 0.8208, TOLERANCE)
	assert_almost_eq(_tracker.get_win_probability(1), 0.1792, TOLERANCE)
	assert_almost_eq(_tracker.get_win_state().next_ko[1], 0.6, TOLERANCE)
	_ko(1, 1, 0)
	assert_almost_eq(_tracker.get_win_probability(0), 26.0 / 27.0, TOLERANCE)
	_ko(1, 0, 0)
	assert_almost_eq(_tracker.get_win_probability(0), 1.0, TOLERANCE, "el KO final")
	assert_almost_eq(_tracker.get_win_probability(1), 0.0, TOLERANCE)
	assert_true(_tracker.get_win_state().is_decided())
	assert_eq(_tracker.win_history.size(), 4)
	assert_eq(
		_tracker.describe_win_history(),
		"k0:0.500000/0.500000 k1v1:0.820800/0.179200 k2v1:0.962963/0.037037 k3v1:1.000000/0.000000",
	)
	for entry: DecisionTracker.WinEntry in _tracker.win_history:
		assert_almost_eq(MatrixMath.sum(entry.probabilities), 1.0, TOLERANCE)


func test_results_line_shows_the_odds_before_the_last_ko() -> void:
	_add_players(2)
	_start_match(0b0011, 3)
	assert_eq(_tracker.get_results_line(), "", "sin KO no hay nada que decir")
	_ko(1, 2)
	assert_eq(_tracker.get_results_line(), "", "la ronda no esta decidida")
	_ko(1, 1)
	_ko(1, 0)
	var line: String = _tracker.get_results_line()
	assert_string_contains(line, "antes del ultimo KO")
	assert_string_contains(line, "%s 96 %%" % PlayerRegistry.get_player_name(0))
	assert_string_contains(line, "%s 4 %%" % PlayerRegistry.get_player_name(1))


func test_the_data_stays_in_the_lobby_until_the_next_match() -> void:
	_add_players(2)
	_start_match(0b0011, 1)
	_ko(0, 0, 1)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, 0, 1)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, 1)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_false(_tracker.is_observing())
	assert_true(_tracker.has_match())
	assert_eq(_tracker.win_history.size(), 2)
	assert_almost_eq(_tracker.get_win_probability(1), 1.0, TOLERANCE)
	assert_not_null(_tracker.get_report())
	_start_match(0b0011, 3)
	assert_eq(_tracker.win_history.size(), 1, "otra partida: historial nuevo")
	assert_almost_eq(_tracker.get_win_probability(1), 0.5, TOLERANCE)
	assert_eq(_tracker.get_predictor(0).transitions, 0)


func test_a_round_won_on_time_notes_the_observed_result() -> void:
	_add_players(2)
	_start_match(0b0011, 3)
	_ko(1, 2)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, 0, 0)
	assert_eq(_tracker.win_history.size(), 3)
	var last: DecisionTracker.WinEntry = _tracker.get_win_state()
	assert_true(last.observed)
	assert_eq(last.method, DecisionTracker.METHOD_OBSERVED)
	assert_almost_eq(last.probabilities[0], 1.0, TOLERANCE)
	assert_string_contains(_tracker.describe_win_history(), "k1fin:1.000000/0.000000")
	assert_eq(_tracker.get_results_line(), "", "no acabo con un KO")


func test_a_draw_or_a_closed_match_adds_nothing() -> void:
	_add_players(2)
	_start_match(0b0011, 3)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, MatchState.NO_WINNER)
	assert_eq(_tracker.win_history.size(), 1)
	assert_false(_tracker.is_observing())


func test_a_match_with_a_single_player_has_no_chain() -> void:
	_add_players(1)
	_start_match(0b0001, 3)
	assert_null(_tracker.get_win_state())
	assert_null(_tracker.get_report())
	assert_eq(_tracker.get_finalists(), Vector2i(-1, -1))
	_ko(0, 2)
	assert_null(_tracker.get_win_state())


func test_three_players_and_the_finalists() -> void:
	_add_players(3)
	_start_match(0b0111, 1)
	for player_id: int in 3:
		assert_almost_eq(_tracker.get_win_probability(player_id), 1.0 / 3.0, TOLERANCE)
	assert_eq(_tracker.get_finalists(), Vector2i(0, 1), "a igualdad, los de menor numero")
	_ko(0, 0, 2)
	assert_almost_eq(_tracker.get_win_probability(0), 0.0, TOLERANCE)
	assert_almost_eq(_tracker.get_win_probability(1), 0.5, TOLERANCE)
	assert_eq(_tracker.get_finalists(), Vector2i(1, 2), "los dos que quedan")
	_ko(1, 0, 2)
	assert_almost_eq(_tracker.get_win_probability(2), 1.0, TOLERANCE)
	assert_eq(_tracker.get_finalists(), Vector2i(1, 2), "el ganador y el ultimo eliminado")
	assert_not_null(_tracker.get_log(2, 1))
	assert_not_null(_tracker.get_log(0, 2))
	assert_eq(
		_tracker.describe_win_history(),
		"k0:0.333333/0.333333/0.333333 k1v0:0.000000/0.500000/0.500000 k2v1:0.000000/0.000000/1.000000",
	)


func test_a_player_who_leaves_drops_out_of_the_chain() -> void:
	_add_players(3)
	_start_match(0b0111, 2)
	# El jugador 2 deja la partida: el host anuncia las vidas sin el.
	_announce_stocks(0b0011, 2, [2, 2, 0, 0])
	var state: DecisionTracker.WinEntry = _tracker.get_win_state()
	assert_eq(state.players, PackedInt32Array([0, 1]))
	assert_almost_eq(state.probabilities[0], 0.5, TOLERANCE)
	assert_almost_eq(state.probabilities[2], 0.0, TOLERANCE)
	assert_eq(_tracker.win_history.size(), 2)

# --- Acciones ---


func test_actions_feed_the_predictor_of_each_player() -> void:
	_add_players(2, 600.0)
	_start_match(0b0011, 3)
	_steps(HOLD)
	assert_eq(_tracker.get_action(0), ActionStates.Action.IDLE)
	assert_eq(_tracker.get_predictor(0).current, ActionStates.Action.IDLE)
	_nodes[0].set_flags(ATTACKING)
	_steps(HOLD)
	_nodes[0].set_flags(GROUND)
	_steps(HOLD)
	_nodes[0].set_flags(BLOCKING)
	_steps(HOLD)
	var predictor: ActionPredictor = _tracker.get_predictor(0)
	assert_eq(predictor.transitions, 3)
	assert_almost_eq(
		predictor.counts[ActionStates.Action.IDLE][ActionStates.Action.ATTACK],
		1.0,
		TOLERANCE,
	)
	assert_almost_eq(
		predictor.counts[ActionStates.Action.ATTACK][ActionStates.Action.IDLE],
		1.0,
		TOLERANCE,
	)
	assert_almost_eq(
		predictor.counts[ActionStates.Action.IDLE][ActionStates.Action.SHIELD],
		1.0,
		TOLERANCE,
	)
	assert_eq(_tracker.get_predictor(1).transitions, 0, "el otro no ha hecho nada")
	assert_eq(MarkovChain.stochastic_error(predictor.get_matrix()), "")


func test_a_player_who_walks_is_seen_moving() -> void:
	_add_players(2, 600.0)
	_start_match(0b0011, 3)
	_steps(HOLD)
	# 3 px por tick = 360 px/s.
	for tick: int in 30:
		_nodes[0].set_pose(StickmanPuppet.make_standing_pose(CONFIG, Vector2(3.0 * tick, -56.0)))
		_tracker.step_tick()
	assert_eq(_tracker.get_action(0), ActionStates.Action.MOVE)
	assert_eq(_tracker.get_action(1), ActionStates.Action.IDLE)
	# Al pararse, la velocidad medida baja en cuanto la ventana se llena de posiciones iguales.
	_steps(DecisionTracker.SPEED_WINDOW_TICKS + HOLD)
	assert_eq(_tracker.get_action(0), ActionStates.Action.IDLE)
	assert_eq(_tracker.get_predictor(0).transitions, 2, "quieto -> mover -> quieto")


func test_a_ko_breaks_the_sequence_of_actions() -> void:
	_add_players(2, 600.0)
	_start_match(0b0011, 3)
	_steps(HOLD)
	_nodes[1].set_flags(STUNNED)
	_steps(HOLD)
	assert_eq(_tracker.get_predictor(1).transitions, 1)
	_ko(1, 2)
	assert_eq(_tracker.get_predictor(1).current, ActionStates.NO_ACTION)
	assert_eq(_tracker.get_action(1), ActionStates.NO_ACTION)
	# Reaparece quieto: no es un cambio "aturdido -> quieto".
	_nodes[1].set_flags(GROUND)
	_steps(HOLD)
	assert_eq(_tracker.get_predictor(1).transitions, 1)
	assert_eq(_tracker.get_predictor(1).current, ActionStates.Action.IDLE)


func test_a_player_without_a_node_is_not_observed() -> void:
	_add_players(2, 600.0)
	_start_match(0b0011, 3)
	_steps(HOLD)
	_nodes.erase(1)
	_steps(HOLD)
	assert_eq(_tracker.get_action(1), ActionStates.NO_ACTION)
	assert_eq(_tracker.get_predictor(1).current, ActionStates.NO_ACTION)


func test_nothing_is_observed_after_the_round_ends() -> void:
	_add_players(2, 600.0)
	_start_match(0b0011, 3)
	_steps(HOLD)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, 0, MatchState.NO_WINNER)
	assert_false(_tracker.is_observing())
	_nodes[0].set_flags(ATTACKING)
	await wait_physics_frames(HOLD + 2)
	assert_eq(_tracker.get_predictor(0).transitions, 0)


func test_the_node_observes_by_itself_while_the_round_is_on() -> void:
	_add_players(2, 600.0)
	_start_match(0b0011, 3)
	_tracker.profile_enabled = true
	await wait_physics_frames(HOLD + 2)
	assert_eq(_tracker.get_predictor(0).current, ActionStates.Action.IDLE)
	assert_gt(_tracker.profile_ticks, 0)
	assert_gte(_tracker.get_profile_usec_per_tick(), 0.0)

# --- Cruces e informe ---


func test_hits_between_two_players_build_the_report() -> void:
	_add_players(2, 80.0)
	_start_match(0b0011, 3)
	_steps(HOLD)
	# El 0 ataca y su jab entra: (atacar, esperar) +5.
	_nodes[0].set_flags(ATTACKING)
	_steps(10)
	_hit(1, 0, 1, 50, Protocol.HitResult.HIT)
	_nodes[0].set_flags(GROUND)
	_steps(EncounterLog.WINDOW_TICKS + 1)
	var pair_log: EncounterLog = _tracker.get_log(0, 1)
	assert_eq(pair_log.encounters.size(), 1)
	assert_eq(pair_log.encounters[0].first, ActionStates.Strategy.ATTACK)
	assert_eq(pair_log.encounters[0].second, ActionStates.Strategy.WAIT)
	assert_almost_eq(pair_log.encounters[0].net, 5.0, TOLERANCE)
	var report: GameReport.Report = _tracker.get_report()
	assert_true(report.valid, report.error)
	assert_eq(report.crossings, 1)
	assert_almost_eq(
		report.matrix[ActionStates.Strategy.ATTACK][ActionStates.Strategy.WAIT],
		5.0,
		TOLERANCE,
	)
	assert_almost_eq(report.mix_first[ActionStates.Strategy.ATTACK], 1.0, TOLERANCE)
	assert_same(_tracker.get_report(), report, "sin datos nuevos se devuelve el mismo")


func test_a_blocked_hit_and_a_hit_from_the_second_player() -> void:
	_add_players(2, 80.0)
	_start_match(0b0011, 3)
	_steps(HOLD)
	_nodes[1].set_flags(BLOCKING)
	_nodes[0].set_flags(ATTACKING)
	_steps(10)
	_hit(1, 0, 1, 50, Protocol.HitResult.PARRIED)
	_nodes[0].set_flags(GROUND)
	_nodes[1].set_flags(GROUND)
	_steps(30)
	# El castigo, dentro del mismo cruce: pega el 1.
	_hit(2, 1, 0, 130, Protocol.HitResult.HIT)
	_steps(EncounterLog.WINDOW_TICKS)
	var pair_log: EncounterLog = _tracker.get_log(1, 0)
	assert_eq(pair_log.encounters.size(), 1)
	assert_eq(pair_log.encounters[0].first, ActionStates.Strategy.ATTACK)
	assert_eq(pair_log.encounters[0].second, ActionStates.Strategy.SHIELD)
	assert_almost_eq(pair_log.encounters[0].net, -13.0, TOLERANCE)
	assert_eq(pair_log.encounters[0].blocks, 1)


func test_far_apart_players_do_not_cross() -> void:
	_add_players(2, 600.0)
	_start_match(0b0011, 3)
	_nodes[0].set_flags(ATTACKING)
	_steps(2 * EncounterLog.WINDOW_TICKS)
	assert_eq(_tracker.get_log(0, 1).encounters.size(), 0)


func test_hits_outside_a_round_are_ignored() -> void:
	_add_players(2, 80.0)
	_hit(1, 0, 1, 50, Protocol.HitResult.HIT)
	_start_match(0b0011, 3)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, 0, MatchState.NO_WINNER)
	_hit(2, 0, 1, 50, Protocol.HitResult.HIT)
	assert_eq(_tracker.get_log(0, 1).encounters.size(), 0)
	assert_false(_tracker.get_log(0, 1).has_open_encounter())


func test_nominal_matrix_comes_from_the_game_data() -> void:
	var jab: float = ContentDB.get_attack(ContentDB.ATTACK_JAB).damage
	var nominal: Array[PackedFloat64Array] = DecisionTracker.get_nominal_matrix()
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0.0, -jab, jab], [jab, 0.0, -jab], [-jab, jab, 0.0]]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(nominal, expected, TOLERANCE))
	assert_almost_eq(jab, 5.0, TOLERANCE)
