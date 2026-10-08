extends GutTest
## MatchState en partida local, donde este proceso hace de host: el estado solo cambia al aplicar el
## evento que anuncia el host, y de COUNTDOWN a PLAYING pasa solo cuando el reloj llega a la hora.

var _phases: Array = []
var _rounds: Array = []
var _levels: Array = []
var _winners: Array = []


func before_each() -> void:
	_back_to_lobby()
	_phases.clear()
	_rounds.clear()
	_levels.clear()
	_winners.clear()
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.round_changed.connect(_on_round_changed)
	MatchState.level_changed.connect(_on_level_changed)
	MatchState.winner_changed.connect(_on_winner_changed)


func after_each() -> void:
	MatchState.phase_changed.disconnect(_on_phase_changed)
	MatchState.round_changed.disconnect(_on_round_changed)
	MatchState.level_changed.disconnect(_on_level_changed)
	MatchState.winner_changed.disconnect(_on_winner_changed)
	NetManager.mode = NetManager.Mode.OFFLINE
	_back_to_lobby()


func test_phase_names_match_the_protocol() -> void:
	assert_eq(MatchState.Phase.size(), Protocol.MATCH_PHASE_COUNT)
	assert_eq(MatchState.PHASE_NAMES.size(), Protocol.MATCH_PHASE_COUNT)
	assert_eq(MatchState.PHASE_NAMES[MatchState.Phase.ROUND_END], "ROUND_END")


func test_starts_in_lobby_without_level() -> void:
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)
	assert_true(MatchState.is_in_lobby())
	assert_eq(MatchState.round_number, 0)
	assert_eq(MatchState.level_id, MatchState.NO_LEVEL)
	assert_eq(MatchState.winner_id, MatchState.NO_WINNER)
	assert_eq(MatchState.describe(), "LOBBY/r0/l-1")


func test_announce_applies_the_whole_state_and_signals_what_changed() -> void:
	MatchState.host_announce(MatchState.Phase.LOADING, 1, 0)
	assert_eq(MatchState.describe(), "LOADING/r1/l0")
	assert_eq(_phases, [MatchState.Phase.LOADING])
	assert_eq(_rounds, [1])
	assert_eq(_levels, [0])
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, 0, 2)
	assert_eq(MatchState.winner_id, 2)
	assert_eq(_winners, [2])
	assert_eq(_rounds, [1], "la ronda no cambio")
	assert_eq(_phases, [MatchState.Phase.LOADING, MatchState.Phase.ROUND_END])


func test_same_state_twice_signals_once() -> void:
	MatchState.host_announce(MatchState.Phase.LOADING, 1, 0)
	MatchState.host_announce(MatchState.Phase.LOADING, 1, 0)
	assert_eq(_phases.size(), 1)


func test_a_client_cannot_announce() -> void:
	NetManager.mode = NetManager.Mode.CLIENT
	MatchState.host_announce(MatchState.Phase.LOADING, 1, 0)
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)
	assert_eq(_phases, [])


func test_malformed_event_is_ignored() -> void:
	NetManager.broadcast_event(Protocol.Event.MATCH_PHASE, PackedByteArray([1, 2, 3]))
	NetManager.broadcast_event(
		Protocol.Event.MATCH_PHASE,
		Protocol.encode_match_phase(Protocol.MATCH_PHASE_COUNT, 1, 0, -1, 0),
	)
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)
	assert_eq(_phases, [])


func test_countdown_becomes_playing_when_the_clock_reaches_the_start() -> void:
	var start_ms: int = NetManager.now_ms() + 60000
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, 0, start_ms)
	await wait_physics_frames(3)
	assert_eq(MatchState.phase, MatchState.Phase.COUNTDOWN, "aun falta un minuto")
	assert_gt(MatchState.get_countdown_left_ms(), 50000)
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, 0, NetManager.now_ms())
	await wait_physics_frames(2)
	assert_eq(MatchState.phase, MatchState.Phase.PLAYING)
	assert_eq(_phases, [MatchState.Phase.COUNTDOWN, MatchState.Phase.PLAYING])
	assert_gte(MatchState.playing_since_ms, MatchState.start_time_ms)
	assert_eq(MatchState.get_countdown_left_ms(), 0)


func test_session_end_goes_back_to_lobby() -> void:
	MatchState.host_announce(MatchState.Phase.LOADING, 2, 0)
	NetManager.session_ended.emit(NetManager.REASON_HOST_CLOSED)
	assert_eq(MatchState.describe(), "LOBBY/r0/l-1")


func test_players_can_only_be_added_in_the_lobby() -> void:
	PlayerRegistry.host_clear()
	PlayerRegistry.request_add_player(0, 0)
	assert_eq(PlayerRegistry.get_player_count(), 1)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0)
	var denied: Array = []
	var on_denied: Callable = func(kind: int) -> void:
		denied.append(kind)
	PlayerRegistry.request_denied.connect(on_denied)
	PlayerRegistry.request_add_player(1, 0)
	assert_eq(PlayerRegistry.get_player_count(), 1, "con la partida en marcha no entra nadie")
	assert_eq(denied, [Protocol.Request.ADD_PLAYER])
	PlayerRegistry.request_set_color(0, 2)
	PlayerRegistry.request_set_ready(0, true)
	assert_eq(PlayerRegistry.get_color_id(0), 0, "ni se cambia de color")
	assert_false(PlayerRegistry.is_ready(0), "ni se marca listo")
	assert_eq(denied.size(), 3)
	PlayerRegistry.request_remove_player(0)
	assert_eq(PlayerRegistry.get_player_count(), 0, "salir se puede siempre")
	PlayerRegistry.request_denied.disconnect(on_denied)
	PlayerRegistry.host_clear()


func _back_to_lobby() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)


func _on_phase_changed(phase: int, _previous: int) -> void:
	_phases.append(phase)


func _on_round_changed(round_number: int) -> void:
	_rounds.append(round_number)


func _on_level_changed(level_id: int) -> void:
	_levels.append(level_id)


func _on_winner_changed(winner_id: int) -> void:
	_winners.append(winner_id)
