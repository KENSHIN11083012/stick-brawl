extends GutTest
## El registro de jugadores en partida local, donde este proceso hace de host (peer 1). Los peers
## remotos se simulan llamando a las funciones del host con otro peer_id.

const HOST: int = 1
const REMOTE_A: int = 77
const REMOTE_B: int = 88

var _added: Array = []
var _removed: Array = []
var _denied: Array = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	_added.clear()
	_removed.clear()
	_denied.clear()
	PlayerRegistry.player_added.connect(_on_added)
	PlayerRegistry.player_removed.connect(_on_removed)
	PlayerRegistry.request_denied.connect(_on_denied)


func after_each() -> void:
	PlayerRegistry.player_added.disconnect(_on_added)
	PlayerRegistry.player_removed.disconnect(_on_removed)
	PlayerRegistry.request_denied.disconnect(_on_denied)
	PlayerRegistry.host_clear()


func test_four_players_get_slots_in_order() -> void:
	for local_index: int in Protocol.MAX_PLAYERS:
		assert_eq(PlayerRegistry.host_add_player(HOST, local_index, 0), local_index)
	assert_eq(_ids(), [0, 1, 2, 3])
	assert_eq(_added, [0, 1, 2, 3])


func test_fifth_player_is_rejected() -> void:
	for local_index: int in Protocol.MAX_PLAYERS:
		PlayerRegistry.host_add_player(HOST, local_index, 0)
	assert_eq(PlayerRegistry.host_add_player(REMOTE_A, 0, 0), PlayerRegistry.NO_PLAYER)
	assert_eq(PlayerRegistry.get_player_count(), Protocol.MAX_PLAYERS)
	assert_eq(_added.size(), Protocol.MAX_PLAYERS)


func test_same_local_index_twice_is_rejected() -> void:
	assert_eq(PlayerRegistry.host_add_player(REMOTE_A, 1, 0), 0)
	assert_eq(PlayerRegistry.host_add_player(REMOTE_A, 1, 2), PlayerRegistry.NO_PLAYER)
	# El mismo indice local en otro peer es otro jugador.
	assert_eq(PlayerRegistry.host_add_player(REMOTE_B, 1, 0), 1)


func test_colors_are_unique_starting_at_the_preferred_one() -> void:
	for local_index: int in Protocol.MAX_PLAYERS:
		PlayerRegistry.host_add_player(HOST, local_index, 2)
	var colors: Array = []
	for player_id: int in Protocol.MAX_PLAYERS:
		colors.append(PlayerRegistry.get_color_id(player_id))
	assert_eq(colors, [2, 3, 0, 1])


func test_removing_a_player_frees_its_slot() -> void:
	for local_index: int in 3:
		PlayerRegistry.host_add_player(HOST, local_index, 0)
	PlayerRegistry.host_remove_player(1)
	assert_eq(_removed, [1])
	assert_false(PlayerRegistry.is_joined(1))
	assert_eq(_ids(), [0, 2])
	assert_eq(PlayerRegistry.host_add_player(REMOTE_A, 0, 0), 1, "el hueco libre mas bajo")
	assert_eq(PlayerRegistry.get_color_id(1), 1, "y su color tambien quedo libre")


func test_leaving_peer_frees_all_its_slots() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE_A, 0, 0)
	PlayerRegistry.host_add_player(REMOTE_A, 1, 0)
	PlayerRegistry.host_add_player(REMOTE_B, 0, 0)
	PlayerRegistry.host_remove_peer(REMOTE_A)
	assert_eq(_ids(), [0, 3])
	assert_eq(_removed, [1, 2])
	assert_eq(PlayerRegistry.get_owner_peer(3), REMOTE_B)


func test_only_players_of_this_peer_are_local() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE_A, 0, 0)
	assert_true(PlayerRegistry.is_local(0))
	assert_false(PlayerRegistry.is_local(1))
	assert_false(PlayerRegistry.is_local(2), "un hueco vacio no es de nadie")
	assert_eq(Array(PlayerRegistry.get_local_player_ids()), [0])
	assert_eq(PlayerRegistry.get_owner_peer(1), REMOTE_A)
	assert_eq(PlayerRegistry.get_owner_peer(2), 0)


func test_request_adds_a_local_player() -> void:
	PlayerRegistry.request_add_player(2, 1)
	assert_eq(_added, [0], "en local la peticion se resuelve en el acto")
	assert_eq(PlayerRegistry.find_player(HOST, 2), 0)
	assert_eq(PlayerRegistry.get_local_index(0), 2)
	assert_eq(PlayerRegistry.get_color_id(0), 1)
	assert_eq(_denied, [])


func test_repeated_request_is_denied() -> void:
	PlayerRegistry.request_add_player(0, 0)
	PlayerRegistry.request_add_player(0, 3)
	assert_eq(PlayerRegistry.get_player_count(), 1)
	assert_eq(_denied, [Protocol.Request.ADD_PLAYER])


func test_request_removes_only_own_players() -> void:
	PlayerRegistry.request_add_player(0, 0)
	PlayerRegistry.host_add_player(REMOTE_A, 0, 0)
	PlayerRegistry.request_remove_player(1)
	assert_eq(_ids(), [0, 1], "el jugador de otro peer sigue")
	assert_eq(_denied, [Protocol.Request.REMOVE_PLAYER])
	PlayerRegistry.request_remove_player(0)
	assert_eq(_ids(), [1])


func test_clear_removes_everyone() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE_A, 0, 0)
	PlayerRegistry.host_clear()
	assert_eq(PlayerRegistry.get_player_count(), 0)
	assert_eq(_removed, [0, 1])


func _ids() -> Array:
	return Array(PlayerRegistry.get_player_ids())


func _on_added(player_id: int) -> void:
	_added.append(player_id)


func _on_removed(player_id: int) -> void:
	_removed.append(player_id)


func _on_denied(request_kind: int) -> void:
	_denied.append(request_kind)
