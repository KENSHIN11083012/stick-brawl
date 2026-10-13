extends GutTest
## ConnectionMarks: la marca de "sin senal" sobre un jugador remoto al que llevan 2 s sin llegar datos.
## Aqui se prueba quien se marca, donde y cuando se quita; el caso en red de verdad (un proceso que
## muere) lo mira el escenario net_drop.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const REMOTE_PEER: int = 5
const OTHER_PEER: int = 6

var _marks: ConnectionMarks = null
var _nodes: Dictionary[int, Node2D] = { }
## peer_id -> ms de silencio que "mide" este proceso.
var _silence: Dictionary[int, int] = { }


func before_each() -> void:
	Settings.use_memory()
	PlayerRegistry.host_clear()
	_nodes.clear()
	_silence.clear()
	_marks = ConnectionMarks.create(null)
	_marks.node_source = _node_of
	_marks.silence_source = _silence_of
	add_child_autofree(_marks)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	PlayerRegistry.host_clear()


func _node_of(player_id: int) -> Node2D:
	return _nodes.get(player_id)


func _silence_of(peer_id: int) -> int:
	return _silence.get(peer_id, -1)


## Un titere en el arbol, para un jugador de `peer_id` dado de alta en el registro.
func _add_player(peer_id: int, at: Vector2) -> int:
	var player_id: int = PlayerRegistry.host_add_player(peer_id, 0, 0)
	assert_ne(player_id, PlayerRegistry.NO_PLAYER, "se dio de alta")
	var puppet: StickmanPuppet = StickmanPuppet.create(CONFIG, player_id, at, Color.RED)
	add_child_autofree(puppet)
	_nodes[player_id] = puppet
	return player_id


func _silences(ids: Array[int], values: Array[int]) -> Dictionary[int, int]:
	var result: Dictionary[int, int] = { }
	for index: int in ids.size():
		result[ids[index]] = values[index]
	return result


func test_only_players_at_or_over_the_limit_are_marked() -> void:
	var quiet: int = _add_player(REMOTE_PEER, Vector2(0.0, 0.0))
	var lost: int = _add_player(OTHER_PEER, Vector2(200.0, 0.0))
	var edge: int = _add_player(7, Vector2(400.0, 0.0))
	var below: int = _add_player(8, Vector2(600.0, 0.0))
	_marks.refresh(
		_silences(
			[quiet, lost, edge, below],
			[0, 3500, SilenceWatch.WARN_MS, SilenceWatch.WARN_MS - 1],
		),
	)
	assert_false(_marks.is_marked(quiet), "habla")
	assert_true(_marks.is_marked(lost), "3.5 s callado")
	assert_true(_marks.is_marked(edge), "justo en el plazo")
	assert_false(_marks.is_marked(below), "un ms antes del plazo")
	assert_eq(_marks.get_marked_ids().size(), 2)


func test_not_measured_players_are_never_marked() -> void:
	var player: int = _add_player(REMOTE_PEER, Vector2.ZERO)
	_marks.refresh(_silences([player], [-1]))
	assert_false(_marks.is_marked(player), "-1 = no se mide (local o sin red)")
	# Un jugador al que le toca marca pero no tiene nodo en el mundo tampoco la lleva.
	_nodes.erase(player)
	_marks.refresh(_silences([player], [9000]))
	assert_false(_marks.is_marked(player))


func test_mark_sits_above_the_head_and_follows_the_player() -> void:
	var player: int = _add_player(REMOTE_PEER, Vector2(100.0, 50.0))
	_marks.refresh(_silences([player], [2500]))
	var node: Node2D = _nodes[player]
	var head: Vector2 = AbilityFx.get_body_point(node, Segment.Id.HEAD)
	assert_eq(_marks.get_mark_position(player), head + ConnectionMarks.OFFSET)
	assert_lt(_marks.get_mark_position(player).y, head.y, "por encima de la cabeza")
	(
		node as StickmanPuppet
	).set_pose(StickmanPuppet.make_standing_pose(CONFIG, Vector2(-300.0, 80.0)))
	_marks.refresh(_silences([player], [2600]))
	var moved: Vector2 = AbilityFx.get_body_point(node, Segment.Id.HEAD)
	assert_ne(moved, head)
	assert_eq(_marks.get_mark_position(player), moved + ConnectionMarks.OFFSET, "sigue al jugador")


func test_mark_goes_away_when_data_arrives_again_or_the_player_leaves() -> void:
	var player: int = _add_player(REMOTE_PEER, Vector2.ZERO)
	var other: int = _add_player(OTHER_PEER, Vector2(300.0, 0.0))
	_marks.refresh(_silences([player, other], [4000, 2100]))
	assert_eq(_marks.get_marked_ids().size(), 2)
	_marks.refresh(_silences([player, other], [0, 2200]))
	assert_false(_marks.is_marked(player), "vuelve a llegar algo: fuera")
	assert_true(_marks.is_marked(other))
	assert_eq(_marks.get_mark_position(player), Vector2.INF)
	# El host lo da por caido: su jugador ya no esta en la lista.
	_marks.refresh(_silences([player], [0]))
	assert_true(_marks.get_marked_ids().is_empty(), "sin jugador no hay marca")


func test_offline_game_never_measures_silence() -> void:
	var player: int = _add_player(REMOTE_PEER, Vector2.ZERO)
	_silence[REMOTE_PEER] = 9000
	assert_eq(NetManager.mode, NetManager.Mode.OFFLINE)
	assert_eq(ConnectionMarks.get_player_silence_ms(player, _silence_of), -1)
	assert_eq(ConnectionMarks.get_player_silence_ms(3, _silence_of), -1, "un hueco vacio tampoco")


func test_host_measures_the_owner_peer_of_each_remote_player() -> void:
	var first: int = _add_player(REMOTE_PEER, Vector2.ZERO)
	var second: int = _add_player(OTHER_PEER, Vector2(200.0, 0.0))
	NetManager.mode = NetManager.Mode.HOSTING
	_silence[REMOTE_PEER] = 2500
	_silence[OTHER_PEER] = 300
	assert_eq(ConnectionMarks.get_player_silence_ms(first, _silence_of), 2500)
	assert_eq(ConnectionMarks.get_player_silence_ms(second, _silence_of), 300)
	# Lo mismo, de principio a fin, por _process: solo el primero se marca.
	_marks._process(0.016)
	assert_eq(_marks.get_marked_ids(), PackedInt32Array([first]))
	_silence[REMOTE_PEER] = 0
	_marks._process(0.016)
	assert_true(_marks.get_marked_ids().is_empty())


func test_client_measures_the_host_for_every_remote_player() -> void:
	var first: int = _add_player(REMOTE_PEER, Vector2.ZERO)
	var second: int = _add_player(OTHER_PEER, Vector2(200.0, 0.0))
	NetManager.mode = NetManager.Mode.CLIENT
	_silence[NetManager.HOST_PEER_ID] = 2300
	_silence[REMOTE_PEER] = 0
	assert_eq(ConnectionMarks.get_player_silence_ms(first, _silence_of), 2300)
	assert_eq(ConnectionMarks.get_player_silence_ms(second, _silence_of), 2300)
	_marks._process(0.016)
	assert_eq(_marks.get_marked_ids().size(), 2, "si calla el host, todos los remotos")
	_silence[NetManager.HOST_PEER_ID] = 100
	_marks._process(0.016)
	assert_true(_marks.get_marked_ids().is_empty())


func test_players_of_this_pc_are_never_marked() -> void:
	var mine: int = _add_player(NetManager.get_local_peer_id(), Vector2.ZERO)
	NetManager.mode = NetManager.Mode.HOSTING
	_silence[NetManager.get_local_peer_id()] = 9000
	assert_true(PlayerRegistry.is_local(mine))
	assert_eq(ConnectionMarks.get_player_silence_ms(mine, _silence_of), -1)
	_marks._process(0.016)
	assert_true(_marks.get_marked_ids().is_empty())


func test_marks_draw_in_real_frames_and_stay_discreet() -> void:
	var player: int = _add_player(REMOTE_PEER, Vector2.ZERO)
	_silence[REMOTE_PEER] = 3000
	NetManager.mode = NetManager.Mode.HOSTING
	await wait_process_frames(3)
	assert_true(_marks.is_marked(player), "_process la marca y _draw la dibuja sin errores")
	NetManager.mode = NetManager.Mode.OFFLINE
	await wait_process_frames(2)
	assert_false(_marks.is_marked(player), "sin sesion no hay marca")
	assert_lte(ConnectionMarks.ALPHA_MAX, 0.9, "nunca opaca del todo")
	assert_lte(ConnectionMarks.ARC_RADII[ConnectionMarks.ARC_RADII.size() - 1], 12.0, "pequena")
	assert_eq(_marks.z_index, ConnectionMarks.Z_INDEX)
