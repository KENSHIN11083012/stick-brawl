extends GutTest
## RoundFlow y LevelLoader en partida local (este proceso es su propio host), con un arbol minimo
## como el de Main: World/LevelSlot, World/Players, SpawnManager, LevelLoader y RoundFlow.
## La cuenta atras de verdad (3 s de reloj) no se espera aqui: PLAYING se anuncia a mano.

const HOST: int = 1
const REMOTE: int = 77

var _root: Node = null
var _spawner: SpawnManager = null
var _loader: LevelLoader = null
var _flow: RoundFlow = null
var _refusals: Array = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	_root = Node.new()
	_root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	_root.add_child(world)
	for slot: String in ["LevelSlot", "Players"]:
		var node: Node2D = Node2D.new()
		node.name = slot
		world.add_child(node)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_loader = LevelLoader.new()
	_loader.name = "LevelLoader"
	_root.add_child(_loader)
	_flow = RoundFlow.new()
	_flow.name = "RoundFlow"
	_root.add_child(_flow)
	add_child_autofree(_root)
	_flow.round_end_ms = 0
	_flow.match_end_ms = 0
	_flow.start_refused.connect(_on_refused)
	_refusals.clear()


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	NetManager.set_join_refusal(NetManager.NO_REFUSAL)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func test_level_table_has_stable_ids() -> void:
	assert_true(LevelLoader.has_level(LevelLoader.LEVEL_TEST))
	assert_false(LevelLoader.has_level(LevelLoader.get_level_count()))
	assert_false(LevelLoader.has_level(LevelLoader.NO_LEVEL))
	assert_eq(LevelLoader.LEVEL_TEST, 0, "el numero de un nivel viaja en los mensajes: no cambia")


func test_loader_keeps_one_level_named_level() -> void:
	assert_null(_loader.get_level())
	assert_true(_loader.load_level(LevelLoader.LEVEL_TEST))
	var first: Level = _loader.get_level()
	assert_eq(String(first.name), "Level")
	assert_eq(_loader.get_level_id(), LevelLoader.LEVEL_TEST)
	assert_true(_loader.load_level(LevelLoader.LEVEL_TEST))
	assert_ne(_loader.get_level(), first, "cargar otra vez sustituye al anterior")
	assert_eq(_level_slot().get_child_count(), 1)
	assert_eq(String(_loader.get_level().name), "Level")
	_loader.unload_level()
	assert_null(_loader.get_level())
	assert_eq(_loader.get_level_id(), LevelLoader.NO_LEVEL)
	assert_eq(_level_slot().get_child_count(), 0)


func test_start_needs_two_players() -> void:
	assert_false(_flow.host_start_match())
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_set_ready(0, true)
	assert_false(_flow.can_start_match())
	assert_false(_flow.host_start_match())
	assert_eq(_refusals, [RoundFlow.REFUSED_FEW_PLAYERS, RoundFlow.REFUSED_FEW_PLAYERS])
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)
	PlayerRegistry.host_add_player(HOST, 1, 0)
	PlayerRegistry.host_set_ready(1, true)
	assert_true(_flow.can_start_match())
	assert_true(_flow.host_start_match())
	assert_eq(MatchState.describe(), "LOADING/r1/l0")


func test_start_needs_everyone_ready() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE, 0, 0)
	assert_false(_flow.host_start_match(), "nadie listo")
	PlayerRegistry.host_set_ready(0, true)
	assert_false(_flow.host_start_match(), "falta uno")
	assert_eq(_refusals, [RoundFlow.REFUSED_NOT_READY, RoundFlow.REFUSED_NOT_READY])
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)
	PlayerRegistry.host_set_ready(1, true)
	assert_true(_flow.host_start_match())


func test_returning_to_the_lobby_clears_ready_and_keeps_players_and_colors() -> void:
	_add_two_players()
	PlayerRegistry.host_set_color(1, 3)
	_flow.host_start_match()
	await wait_physics_frames(2)
	assert_true(PlayerRegistry.are_all_ready(), "durante la partida siguen marcados")
	_flow.host_end_match()
	await wait_physics_frames(3)
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)
	assert_eq(PlayerRegistry.describe(), "0:p1/0/c0 1:p1/1/c3 2:- 3:-")
	assert_eq(PlayerRegistry.describe_ready(), "0:no 1:no")
	assert_false(_flow.host_start_match(), "la siguiente partida hay que pedirla otra vez")


func test_one_player_can_start_only_with_the_debug_minimum() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_set_ready(0, true)
	_flow.min_players = 1
	assert_true(_flow.host_start_match())


func test_start_is_refused_for_an_unknown_level_and_outside_the_lobby() -> void:
	_add_two_players()
	assert_false(_flow.host_start_match(LevelLoader.get_level_count()))
	assert_eq(_refusals, [RoundFlow.REFUSED_NO_LEVEL])
	assert_true(_flow.host_start_match())
	assert_false(_flow.host_start_match())
	assert_eq(_refusals, [RoundFlow.REFUSED_NO_LEVEL, RoundFlow.REFUSED_NOT_IN_LOBBY])


func test_a_client_cannot_start() -> void:
	_add_two_players()
	NetManager.mode = NetManager.Mode.CLIENT
	assert_false(_flow.host_start_match())
	assert_eq(_refusals, [RoundFlow.REFUSED_NOT_HOST])
	assert_false(_flow.host_end_round())
	assert_false(_flow.host_end_match())


func test_loading_loads_the_level_and_then_counts_down_with_everyone_spawned() -> void:
	_add_two_players()
	_flow.host_start_match()
	assert_not_null(_loader.get_level(), "el nivel se carga al anunciar LOADING")
	assert_eq(_loader.get_reports_sent(), 1, "el propio host tambien avisa")
	assert_eq(_spawner.describe(), "", "en LOADING aun no hay jugadores")
	var before_ms: int = NetManager.now_ms()
	await wait_physics_frames(2)
	assert_eq(MatchState.describe(), "COUNTDOWN/r1/l0")
	assert_eq(_spawner.describe(), "P0_L0 P1_L0")
	assert_between(
		MatchState.start_time_ms - before_ms,
		RoundFlow.COUNTDOWN_MS,
		RoundFlow.COUNTDOWN_MS + 1000,
		"la ronda empieza 3 s despues de que todos cargaran",
	)
	var gap: float = _spawner.get_player_center(0).distance_to(_spawner.get_player_center(1))
	assert_gt(gap, 150.0, "cada jugador en un punto de aparicion distinto")


func test_a_report_about_another_round_does_not_count() -> void:
	NetManager.send_request(Protocol.Request.LEVEL_LOADED, Protocol.encode_level_loaded(1, 0))
	assert_eq(_flow.get_ignored_report_count(), 1, "en el lobby no se espera a nadie")
	_add_two_players()
	_flow.host_start_match()
	NetManager.send_request(Protocol.Request.LEVEL_LOADED, Protocol.encode_level_loaded(2, 0))
	NetManager.send_request(Protocol.Request.LEVEL_LOADED, PackedByteArray([1]))
	assert_eq(_flow.get_ignored_report_count(), 3)


func test_round_can_only_end_while_playing() -> void:
	_add_two_players()
	assert_false(_flow.host_end_round(), "en el lobby")
	_flow.host_start_match()
	assert_false(_flow.host_end_round(), "cargando")
	await wait_physics_frames(2)
	assert_false(_flow.host_end_round(), "en la cuenta atras")
	_force_playing()
	assert_true(_flow.host_end_round(1))
	assert_eq(MatchState.phase, MatchState.Phase.ROUND_END)
	assert_eq(MatchState.winner_id, 1)
	assert_false(_flow.host_end_round(0), "ya esta cerrada")


func test_last_round_ends_the_match() -> void:
	_add_two_players()
	_flow.match_end_ms = 600000
	_flow.host_start_match()
	await wait_physics_frames(2)
	_force_playing()
	_flow.host_end_round(1)
	await wait_physics_frames(3)
	assert_eq(MatchState.phase, MatchState.Phase.MATCH_END)
	assert_eq(MatchState.winner_id, 1, "gana la partida quien gano la ultima ronda")
	assert_eq(_spawner.describe(), "P0_L0 P1_L0", "los jugadores siguen hasta volver al lobby")
	assert_not_null(_loader.get_level())


func test_match_end_returns_to_an_empty_lobby() -> void:
	_add_two_players()
	_flow.host_start_match()
	await wait_physics_frames(2)
	_force_playing()
	_flow.host_end_round(1)
	await wait_physics_frames(4)
	assert_eq(MatchState.describe(), "LOBBY/r0/l-1")
	assert_null(_loader.get_level())
	assert_eq(_level_slot().get_child_count(), 0)
	assert_eq(_players_root().get_child_count(), 0)
	assert_eq(_spawner.describe(), "")
	assert_eq(PlayerRegistry.get_player_count(), 2, "los jugadores siguen en el lobby")


func test_more_rounds_reload_the_level_and_keep_counting_lives() -> void:
	_add_two_players()
	_flow.rounds_per_match = 2
	_flow.host_start_match()
	await wait_physics_frames(2)
	var first_level: Level = _loader.get_level()
	_force_playing()
	_flow.host_end_round(0)
	await wait_physics_frames(3)
	# Con mas de un nivel en la tabla, cada ronda juega el siguiente.
	assert_eq(MatchState.describe(), "COUNTDOWN/r2/l1")
	assert_ne(_loader.get_level(), first_level, "cada ronda carga su nivel de nuevo")
	assert_eq(_level_slot().get_child_count(), 1)
	assert_eq(_spawner.describe(), "P0_L1 P1_L1", "otra ronda, otra vida")
	_force_playing()
	_flow.match_end_ms = 600000
	_flow.host_end_round(1)
	await wait_physics_frames(3)
	assert_eq(MatchState.phase, MatchState.Phase.MATCH_END)


func test_match_can_be_ended_at_any_point() -> void:
	_add_two_players()
	assert_false(_flow.host_end_match(), "en el lobby no hay partida")
	_flow.rounds_per_match = 5
	_flow.host_start_match()
	await wait_physics_frames(2)
	assert_true(_flow.host_end_match(0))
	assert_eq(MatchState.phase, MatchState.Phase.MATCH_END)
	assert_eq(MatchState.winner_id, 0)
	assert_false(_flow.host_end_match(), "ya esta cerrada")
	await wait_physics_frames(2)
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)


func test_match_without_players_returns_to_lobby() -> void:
	_add_two_players()
	_flow.host_start_match()
	await wait_physics_frames(2)
	PlayerRegistry.host_clear()
	await wait_physics_frames(2)
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)
	assert_null(_loader.get_level())


func test_a_leaving_peer_does_not_stop_the_match() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE, 0, 0)
	PlayerRegistry.host_set_ready(0, true)
	PlayerRegistry.host_set_ready(1, true)
	_flow.host_start_match()
	await wait_physics_frames(2)
	_force_playing()
	PlayerRegistry.host_remove_peer(REMOTE)
	await wait_physics_frames(2)
	assert_eq(MatchState.phase, MatchState.Phase.PLAYING)
	assert_eq(_spawner.describe(), "P0_L0")


func test_respawn_is_only_granted_while_playing() -> void:
	_add_two_players()
	_flow.host_start_match()
	await wait_physics_frames(2)
	_spawner.request_respawn(0)
	assert_eq(_spawner.describe(), "P0_L0 P1_L0", "en la cuenta atras no se reaparece")
	_force_playing()
	_spawner.request_respawn(1)
	assert_eq(_spawner.describe(), "P0_L0 P1_L1")


func test_host_refuses_new_peers_outside_the_lobby() -> void:
	NetManager.mode = NetManager.Mode.HOSTING
	_add_two_players()
	assert_eq(NetManager.get_join_refusal(), NetManager.NO_REFUSAL)
	_flow.host_start_match()
	assert_eq(NetManager.get_join_refusal(), Protocol.Goodbye.MATCH_IN_PROGRESS)
	_flow.host_end_match()
	await wait_physics_frames(2)
	assert_eq(MatchState.phase, MatchState.Phase.LOBBY)
	assert_eq(NetManager.get_join_refusal(), NetManager.NO_REFUSAL)


## Dos jugadores de este proceso, los dos listos.
func _add_two_players() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 0)
	PlayerRegistry.host_set_ready(0, true)
	PlayerRegistry.host_set_ready(1, true)


## Salta la cuenta atras: anuncia PLAYING como si el reloj ya hubiera llegado a la hora.
func _force_playing() -> void:
	MatchState.host_announce(
		MatchState.Phase.PLAYING,
		MatchState.round_number,
		MatchState.level_id,
		MatchState.start_time_ms,
	)


func _level_slot() -> Node:
	return _root.get_node("World/LevelSlot")


func _players_root() -> Node:
	return _root.get_node("World/Players")


func _on_refused(reason: StringName) -> void:
	_refusals.append(reason)
