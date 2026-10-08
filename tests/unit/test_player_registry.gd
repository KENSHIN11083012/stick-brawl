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


func test_color_changes_only_to_a_free_one() -> void:
	for local_index: int in 3:
		PlayerRegistry.host_add_player(HOST, local_index, 0)
	assert_eq(PlayerRegistry.describe_colors(), "0:c0 1:c1 2:c2")
	assert_false(PlayerRegistry.host_set_color(0, 1), "el 1 lo tiene otro")
	assert_eq(PlayerRegistry.describe_colors(), "0:c0 1:c1 2:c2", "nada cambia")
	assert_true(PlayerRegistry.host_set_color(0, 3))
	assert_eq(PlayerRegistry.describe_colors(), "0:c3 1:c1 2:c2")
	assert_true(PlayerRegistry.host_set_color(0, 3), "pedir el que ya tiene vale")
	assert_false(PlayerRegistry.host_set_color(0, 4), "no existe")
	assert_false(PlayerRegistry.host_set_color(3, 0), "ese jugador no existe")
	assert_true(PlayerRegistry.is_color_free(0))
	assert_false(PlayerRegistry.is_color_free(1))
	assert_true(PlayerRegistry.is_color_free(1, 1), "sin contar al que lo tiene")


func test_next_free_color_skips_taken_ones_in_both_directions() -> void:
	for local_index: int in 3:
		PlayerRegistry.host_add_player(HOST, local_index, 0)
	assert_eq(PlayerRegistry.get_next_free_color(0, 1), 3, "1 y 2 estan cogidos")
	assert_eq(PlayerRegistry.get_next_free_color(0, -1), 3)
	assert_eq(PlayerRegistry.get_next_free_color(2, 1), 3)
	PlayerRegistry.host_add_player(REMOTE_A, 0, 0)
	assert_eq(
		PlayerRegistry.get_next_free_color(0, 1),
		0,
		"sin colores libres se queda con el suyo",
	)


func test_set_color_request_is_denied_for_taken_colors_and_other_players() -> void:
	PlayerRegistry.request_add_player(0, 0)
	PlayerRegistry.host_add_player(REMOTE_A, 0, 0)
	PlayerRegistry.request_set_color(0, 2)
	assert_eq(PlayerRegistry.describe_colors(), "0:c2 1:c1")
	assert_eq(_denied, [])
	PlayerRegistry.request_set_color(0, 1)
	assert_eq(PlayerRegistry.describe_colors(), "0:c2 1:c1", "el 1 es de otro: no cambia")
	PlayerRegistry.request_set_color(1, 3)
	assert_eq(PlayerRegistry.describe_colors(), "0:c2 1:c1", "no es su jugador")
	PlayerRegistry.request_set_color(3, 0)
	assert_eq(
		_denied,
		[Protocol.Request.SET_COLOR, Protocol.Request.SET_COLOR, Protocol.Request.SET_COLOR],
	)


func test_ready_is_per_player_and_only_its_owner_sets_it() -> void:
	PlayerRegistry.request_add_player(0, 0)
	PlayerRegistry.host_add_player(REMOTE_A, 0, 0)
	assert_false(PlayerRegistry.is_ready(0), "al entrar nadie esta listo")
	assert_false(PlayerRegistry.are_all_ready())
	PlayerRegistry.request_set_ready(0, true)
	assert_true(PlayerRegistry.is_ready(0))
	assert_false(PlayerRegistry.are_all_ready(), "falta el otro")
	PlayerRegistry.request_set_ready(1, true)
	assert_false(PlayerRegistry.is_ready(1), "no es su jugador")
	assert_eq(_denied, [Protocol.Request.SET_READY])
	PlayerRegistry.host_set_ready(1, true)
	assert_true(PlayerRegistry.are_all_ready())
	assert_eq(PlayerRegistry.describe_ready(), "0:si 1:si")
	PlayerRegistry.request_set_ready(0, false)
	assert_eq(PlayerRegistry.describe_ready(), "0:no 1:si")
	PlayerRegistry.host_clear_ready()
	assert_eq(PlayerRegistry.describe_ready(), "0:no 1:no")
	assert_eq(PlayerRegistry.describe(), "0:p1/0/c0 1:p77/0/c1 2:- 3:-", "los jugadores siguen")


func test_nobody_ready_in_an_empty_table_and_a_new_player_is_not_ready() -> void:
	assert_false(PlayerRegistry.are_all_ready(), "sin jugadores nadie esta listo")
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_set_ready(0, true)
	PlayerRegistry.host_remove_player(0)
	PlayerRegistry.host_add_player(REMOTE_A, 0, 0)
	assert_false(PlayerRegistry.is_ready(0), "el hueco se reutiliza sin heredar el listo")


func _ids() -> Array:
	return Array(PlayerRegistry.get_player_ids())


func _on_added(player_id: int) -> void:
	_added.append(player_id)


func _on_removed(player_id: int) -> void:
	_removed.append(player_id)


func _on_denied(request_kind: int) -> void:
	_denied.append(request_kind)
