extends GutTest
## Piezas sueltas de la sala online del vestibulo jugable: la geometria de las dos salas, las reglas
## de la puerta (cuando se abre y cuando se cierra), la caja de meterse dentro, el recuadro de
## unirse por IP y la direccion de red local. El flujo entero lo prueban los escenarios
## `arena_rooms` y `arena_online`.

const DOOR_RECT: Rect2 = Rect2(880.0, -220.0, 96.0, 220.0)

var _door: LobbyDoor = null


func before_each() -> void:
	_door = LobbyDoor.create(DOOR_RECT)
	add_child_autofree(_door)

# --- Las salas ---


func test_rooms_do_not_overlap_and_the_door_joins_them() -> void:
	var room: ArenaRoom = ArenaRoom.new()
	add_child_autofree(room)
	var local_room: Rect2 = room.get_room_rect(ArenaRoom.ROOM_LOCAL)
	var online_room: Rect2 = room.get_room_rect(ArenaRoom.ROOM_ONLINE)
	var door: Rect2 = room.get_door_rect()
	assert_false(local_room.intersects(online_room), "las salas se pisan")
	assert_eq(door.position.x, local_room.end.x, "la puerta empieza donde acaba la sala local")
	assert_eq(door.end.x, online_room.position.x, "y acaba donde empieza la online")
	assert_eq(door.end.y, local_room.end.y, "la puerta llega al suelo")
	assert_gte(door.size.x, Level.MIN_SOLID_THICKNESS, "la pared entre salas es gruesa")
	assert_eq(room.get_room_at(local_room.get_center()), ArenaRoom.ROOM_LOCAL)
	assert_eq(room.get_room_at(online_room.get_center()), ArenaRoom.ROOM_ONLINE)
	assert_true(room.get_bounds().encloses(local_room) and room.get_bounds().encloses(online_room))


func test_every_solid_is_thick_and_drop_points_are_inside() -> void:
	var room: ArenaRoom = ArenaRoom.new()
	add_child_autofree(room)
	for rect: Rect2 in room.get_solid_rects():
		assert_gte(
			minf(rect.size.x, rect.size.y),
			Level.MIN_SOLID_THICKNESS,
			"solido fino: %s" % rect,
		)
	var local_room: Rect2 = room.get_room_rect(ArenaRoom.ROOM_LOCAL)
	for player_id: int in Protocol.MAX_PLAYERS:
		var drop: Vector2 = room.get_drop_point(player_id)
		assert_true(local_room.has_point(drop), "el jugador %d cae fuera: %s" % [player_id, drop])
		# Lejos de la fila de cajas (las dos primeras) y de la puerta.
		var crates_end: float = local_room.position.x + ArenaRoom.CRATE_FIRST_X + ArenaRoom.CRATE_STEP
		assert_gt(drop.x - crates_end, 250.0, "el jugador %d cae junto a las cajas" % player_id)
		assert_gt(
			local_room.end.x - drop.x,
			250.0,
			"el jugador %d cae junto a la puerta" % player_id,
		)

# --- La puerta ---


func test_pushing_needs_to_be_at_the_door_and_towards_it() -> void:
	var at_left: Vector2 = Vector2(DOOR_RECT.position.x - 20.0, -56.0)
	var at_right: Vector2 = Vector2(DOOR_RECT.end.x + 20.0, -56.0)
	assert_true(_door.is_pushing(at_left, 1.0), "pegado por la izquierda y hacia la derecha")
	assert_false(_door.is_pushing(at_left, -1.0), "hacia el otro lado no empuja")
	assert_false(_door.is_pushing(at_left, 0.0), "sin mando no empuja")
	assert_false(_door.is_pushing(at_left, 0.2), "un mando apenas inclinado no empuja")
	assert_true(_door.is_pushing(at_right, -1.0), "pegado por la derecha y hacia la izquierda")
	assert_false(_door.is_pushing(at_right, 1.0))
	var far: Vector2 = Vector2(DOOR_RECT.position.x - LobbyDoor.PUSH_REACH - 5.0, -56.0)
	assert_false(_door.is_pushing(far, 1.0), "lejos no empuja")
	var above: Vector2 = Vector2(DOOR_RECT.position.x - 20.0, DOOR_RECT.position.y - 30.0)
	assert_false(_door.is_pushing(above, 1.0), "por encima del hueco no empuja")


func test_door_opens_after_a_steady_push() -> void:
	var pusher: PackedInt32Array = PackedInt32Array([2])
	for tick: int in LobbyDoor.PUSH_TICKS - 1:
		_door.step(pusher, false)
	assert_false(_door.is_open(), "un tick antes sigue cerrada")
	assert_eq(_body_layer(), Layers.WORLD_SOLID, "cerrada, choca")
	_door.step(pusher, false)
	assert_true(_door.is_open(), "a los PUSH_TICKS se abre")
	assert_eq(_body_layer(), 0, "abierta, no choca con nadie")
	assert_eq(_door.opens, 1)


func test_an_interrupted_push_starts_over() -> void:
	var pusher: PackedInt32Array = PackedInt32Array([0])
	var nobody: PackedInt32Array = PackedInt32Array()
	for tick: int in LobbyDoor.PUSH_TICKS - 2:
		_door.step(pusher, false)
	_door.step(nobody, false)
	for tick: int in LobbyDoor.PUSH_TICKS - 1:
		_door.step(pusher, false)
	assert_false(_door.is_open(), "soltar el mando un tick vuelve a empezar la cuenta")
	_door.step(pusher, false)
	assert_true(_door.is_open())


func test_nobody_pushing_never_opens_it() -> void:
	for tick: int in 10 * LobbyDoor.PUSH_TICKS:
		_door.step(PackedInt32Array(), true)
	assert_false(_door.is_open(), "un cuerpo junto a la puerta, sin empujar, no la abre")
	assert_eq(_door.opens, 0)


func test_someone_already_crossing_opens_it_at_once() -> void:
	_door.step(PackedInt32Array(), true, true)
	assert_true(_door.is_open(), "el titere de alguien que ya esta cruzando la abre en el acto")


func test_door_closes_only_when_clear() -> void:
	_open_door()
	for tick: int in 5 * LobbyDoor.CLOSE_TICKS:
		_door.step(PackedInt32Array(), true)
	assert_true(_door.is_open(), "con alguien en el hueco no se cierra nunca")
	for tick: int in LobbyDoor.CLOSE_TICKS - 1:
		_door.step(PackedInt32Array(), false)
	assert_true(_door.is_open(), "un tick antes sigue abierta")
	_door.step(PackedInt32Array(), false)
	assert_false(_door.is_open(), "despejada CLOSE_TICKS, se cierra")
	assert_eq(_body_layer(), Layers.WORLD_SOLID)
	assert_eq(_door.closes, 1)


func test_someone_pushing_keeps_it_open() -> void:
	_open_door()
	for tick: int in 3 * LobbyDoor.CLOSE_TICKS:
		_door.step(PackedInt32Array([1]), false)
	assert_true(_door.is_open())


func test_near_covers_the_gap_with_a_margin() -> void:
	assert_true(_door.is_near(DOOR_RECT.get_center()))
	assert_true(
		_door.is_near(Vector2(DOOR_RECT.position.x - LobbyDoor.CLEAR_MARGIN.x + 1.0, -10.0))
	)
	assert_false(
		_door.is_near(Vector2(DOOR_RECT.position.x - LobbyDoor.CLEAR_MARGIN.x - 1.0, -10.0))
	)
	assert_false(_door.is_near(Vector2(DOOR_RECT.get_center().x, DOOR_RECT.position.y - 40.0)))


func test_reset_closes_it() -> void:
	_open_door()
	_door.reset()
	assert_false(_door.is_open())
	assert_eq(_body_layer(), Layers.WORLD_SOLID)

# --- La caja de meterse dentro ---


func test_box_inside_is_narrower_than_the_box() -> void:
	var box: LobbyBox = LobbyBox.create(&"test", "CAJA")
	add_child_autofree(box)
	box.global_position = Vector2(1000.0, 0.0)
	assert_true(box.contains(Vector2(1000.0, -56.0)), "de pie en el centro")
	var edge: float = LobbyBox.SIZE.x * 0.5
	assert_false(box.contains(Vector2(1000.0 + edge - 5.0, -56.0)), "pegado a la pared de la caja")
	assert_false(box.contains(Vector2(1000.0, -LobbyBox.SIZE.y - 5.0)), "por encima de la caja")
	assert_false(box.contains(Vector2(1000.0 + edge + 20.0, -56.0)), "fuera")


func test_box_counts_closes_and_refusals() -> void:
	var box: LobbyBox = LobbyBox.create(&"test", "CREAR\nPARTIDA")
	add_child_autofree(box)
	assert_eq(box.get_shown_text(), "CREAR PARTIDA")
	box.set_closed(true)
	box.set_closed(true)
	assert_true(box.is_closed())
	assert_eq(box.closes, 1, "cerrarla dos veces seguidas cuenta una")
	box.set_closed(false)
	box.refuse("AHORA\nNO")
	assert_eq(box.refusals, 1)
	assert_eq(box.get_shown_text(), "AHORA NO", "mientras dura el aviso, se lee el aviso")
	assert_false(box.is_closed())

# --- Unirse por IP ---


func test_join_overlay_validates_address_and_port() -> void:
	var overlay: JoinOverlay = JoinOverlay.new()
	add_child_autofree(overlay)
	watch_signals(overlay)
	overlay.open("192.168.1.20", 24565)
	assert_true(overlay.is_open())
	assert_eq(overlay.get_address(), "192.168.1.20")
	assert_eq(overlay.get_port(), 24565)
	for bad: String in ["", "abc", "0", "70000", "12.5", "-4"]:
		overlay.open("192.168.1.20", 24565)
		(overlay.get_node(_find_path(overlay, "Port")) as LineEdit).text = bad
		assert_eq(overlay.get_port(), 0, "el puerto '%s' no vale" % bad)
	overlay.cancel()
	assert_false(overlay.is_open())
	assert_signal_emitted(overlay, "cancelled")
	assert_signal_not_emitted(overlay, "confirmed")


func test_lan_addresses_are_private_ipv4_only() -> void:
	for address: String in ["192.168.1.20", "10.0.0.7", "172.16.0.1", "172.31.255.1"]:
		assert_true(ArenaLobby.is_lan_address(address), address)
	for address: String in [
		"127.0.0.1",
		"8.8.8.8",
		"172.32.0.1",
		"169.254.10.1",
		"fe80::1",
		"192.168.1",
		"a.b.c.d",
		"",
	]:
		assert_false(ArenaLobby.is_lan_address(address), address)


func _open_door() -> void:
	for tick: int in LobbyDoor.PUSH_TICKS:
		_door.step(PackedInt32Array([0]), false)
	assert_true(_door.is_open(), "la puerta de la prueba no se abrio")


func _body_layer() -> int:
	return (_door.get_node("Body") as StaticBody2D).collision_layer


## Ruta, desde `root`, del primer descendiente que se llama `node_name`.
func _find_path(root: Node, node_name: String) -> NodePath:
	var found: Node = root.find_child(node_name, true, false)
	return root.get_path_to(found)
