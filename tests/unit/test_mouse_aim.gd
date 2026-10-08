extends GutTest
## El raton por el camino real (Input -> InputRouter -> proveedor de KB1), con eventos sinteticos:
## los botones (clic izquierdo = atacar, clic derecho = bloquear), el apuntado desde el centro del
## jugador hacia el cursor en coordenadas del mundo, y que solo es de KB1.

const PAD: int = 6
const KB1_PLAYER: int = 0
const KB2_PLAYER: int = 1
const PAD_PLAYER: int = 2
const KEYS: Array[Key] = [KEY_F, KEY_Q, KEY_D, KEY_A, KEY_LEFT, KEY_RIGHT, KEY_C, KEY_V]
const SCREEN_POINT: Vector2 = Vector2(700.0, 300.0)

var _router: InputRouter = null
var _tick: int = 0
## Donde esta cada jugador (lo que diria Main), por player_id.
var _origins: Dictionary[int, Vector2] = { }


func before_each() -> void:
	PlayerRegistry.host_clear()
	_router = InputRouter.new()
	add_child_autofree(_router)
	_router.set_physics_process(false)
	_router.aim_origin_source = _get_origin
	_origins.clear()
	_tick = 0
	get_viewport().canvas_transform = Transform2D.IDENTITY


func after_each() -> void:
	DebugInput.release_mouse(get_viewport(), SCREEN_POINT)
	for key: Key in KEYS:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD)
	get_viewport().canvas_transform = Transform2D.IDENTITY
	PlayerRegistry.host_clear()

# --- Eventos sinteticos ---


func test_synthetic_mouse_events_arrive_in_viewport_coordinates() -> void:
	assert_false(_router.has_mouse(), "sin eventos de raton no se sabe donde esta el cursor")
	DebugInput.simulate_mouse_move(get_viewport(), SCREEN_POINT)
	assert_true(_router.has_mouse())
	assert_almost_eq(_router.get_mouse_screen_position().x, SCREEN_POINT.x, 0.01)
	assert_almost_eq(_router.get_mouse_screen_position().y, SCREEN_POINT.y, 0.01)
	var corner: Vector2 = get_viewport().get_visible_rect().size - Vector2(3.0, 5.0)
	DebugInput.simulate_mouse_button(get_viewport(), corner, MOUSE_BUTTON_LEFT, true)
	assert_almost_eq(
		_router.get_mouse_screen_position().x,
		corner.x,
		0.01,
		"un clic tambien lo mueve",
	)
	assert_almost_eq(_router.get_mouse_screen_position().y, corner.y, 0.01)
	assert_true(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT), "y cambia el estado de Input")
	DebugInput.simulate_mouse_button(get_viewport(), corner, MOUSE_BUTTON_LEFT, false)
	assert_false(Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))


func test_mouse_world_position_follows_the_canvas_transform() -> void:
	# Como una camara con zoom 0.5 centrada lejos del origen.
	var canvas: Transform2D = Transform2D(0.0, Vector2(0.5, 0.5), 0.0, Vector2(830.0, -140.0))
	get_viewport().canvas_transform = canvas
	DebugInput.simulate_mouse_move(get_viewport(), SCREEN_POINT)
	var world: Vector2 = _router.get_mouse_world_position()
	var expected: Vector2 = canvas.affine_inverse() * SCREEN_POINT
	assert_almost_eq(world.x, expected.x, 0.01)
	assert_almost_eq(world.y, expected.y, 0.01)
	var back: Vector2 = DebugInput.world_to_screen(get_viewport(), world)
	assert_almost_eq(back.x, SCREEN_POINT.x, 0.01, "world_to_screen deshace el camino")
	assert_almost_eq(back.y, SCREEN_POINT.y, 0.01)

# --- Botones ---


func test_left_click_attacks_and_right_click_blocks_on_kb1_only() -> void:
	_bind_three()
	_poll()
	DebugInput.simulate_mouse_button(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_LEFT, true)
	_poll()
	assert_true(_in(0).is_held(&"attack"))
	assert_false(_in(0).is_held(&"block"))
	assert_eq(_in(1).to_bits(), 0, "KB2 no ve el raton")
	assert_eq(_in(2).to_bits(), 0, "el mando tampoco")
	DebugInput.simulate_mouse_button(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_RIGHT, true)
	_poll()
	assert_true(_in(0).is_held(&"attack"))
	assert_true(_in(0).is_held(&"block"))
	DebugInput.simulate_mouse_button(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_LEFT, false)
	DebugInput.simulate_mouse_button(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_RIGHT, false)
	_poll()
	assert_eq(_in(0).to_bits(), 0)
	assert_true(_in(0).just_released(&"attack"))
	assert_eq(_in(1).to_bits(), 0)
	assert_eq(_in(2).to_bits(), 0)


func test_f_throws_and_q_is_the_ability() -> void:
	_bind_three()
	DebugInput.simulate_key(KEY_F, true)
	_poll()
	assert_true(_in(0).is_held(&"throw"))
	assert_false(_in(0).is_held(&"attack"), "F ya no ataca")
	DebugInput.simulate_key(KEY_F, false)
	DebugInput.simulate_key(KEY_Q, true)
	_poll()
	assert_false(_in(0).is_held(&"throw"))
	assert_true(_in(0).is_held(&"ability"))


func test_held_click_is_just_pressed_for_exactly_one_tick() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_poll()
	DebugInput.simulate_mouse_button(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_LEFT, true)
	var pressed_ticks: int = 0
	for tick: int in 6:
		_poll()
		pressed_ticks += int(_in(0).just_pressed(&"attack"))
		assert_true(_in(0).is_held(&"attack"))
	assert_eq(pressed_ticks, 1)


func test_click_shorter_than_a_tick_is_exactly_one_press() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_poll()
	for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var name: StringName = &"attack" if button == MOUSE_BUTTON_LEFT else &"block"
		DebugInput.simulate_mouse_click(get_viewport(), SCREEN_POINT, button)
		var pressed_ticks: int = 0
		var held_ticks: int = 0
		var released_ticks: int = 0
		for tick: int in 5:
			_poll()
			pressed_ticks += int(_in(0).just_pressed(name))
			held_ticks += int(_in(0).is_held(name))
			released_ticks += int(_in(0).just_released(name))
		assert_eq(pressed_ticks, 1, "%s: recien pulsado un tick" % name)
		assert_eq(held_ticks, 1, "%s: pulsado un tick" % name)
		assert_eq(released_ticks, 1, "%s: y soltado al siguiente" % name)


func test_a_click_made_while_suspended_never_counts() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_poll()
	_router.suspended = true
	DebugInput.simulate_mouse_click(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_LEFT)
	_poll()
	DebugInput.simulate_mouse_button(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_LEFT, true)
	_poll()
	assert_eq(_in(0).to_bits(), 0)
	# Se reanuda con el boton todavia pulsado: no cuenta hasta soltarlo.
	_router.suspended = false
	for tick: int in 5:
		_poll()
		assert_eq(_in(0).to_bits(), 0, "el clic era del menu")
		assert_false(_in(0).just_pressed(&"attack"))
		assert_false(_in(0).just_released(&"attack"))
	DebugInput.simulate_mouse_button(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_LEFT, false)
	_poll()
	assert_false(_in(0).just_released(&"attack"), "soltarlo tampoco dispara nada")
	DebugInput.simulate_mouse_button(get_viewport(), SCREEN_POINT, MOUSE_BUTTON_LEFT, true)
	_poll()
	assert_true(_in(0).just_pressed(&"attack"), "el siguiente clic ya es del juego")

# --- Apuntado ---


func test_kb1_aims_from_its_player_to_the_cursor() -> void:
	_bind_three()
	_origins[KB1_PLAYER] = Vector2(400.0, 300.0)
	DebugInput.simulate_mouse_move(get_viewport(), Vector2(700.0, 300.0))
	_poll()
	assert_almost_eq(_in(0).aim.x, 1.0, 0.0001)
	assert_almost_eq(_in(0).aim.y, 0.0, 0.0001)
	DebugInput.simulate_mouse_move(get_viewport(), Vector2(100.0, 0.0))
	_poll()
	assert_almost_eq(_in(0).aim.x, -0.70710678, 0.0001)
	assert_almost_eq(_in(0).aim.y, -0.70710678, 0.0001)
	# El jugador se mueve y el cursor no: el apuntado cambia.
	_origins[KB1_PLAYER] = Vector2(100.0, -200.0)
	_poll()
	assert_almost_eq(_in(0).aim.x, 0.0, 0.0001)
	assert_almost_eq(_in(0).aim.y, 1.0, 0.0001)


func test_aim_uses_world_coordinates_when_the_camera_moves_and_zooms() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	PlayerRegistry.request_add_player(0)
	var player: Vector2 = Vector2(-900.0, 250.0)
	_origins[KB1_PLAYER] = player
	for zoom: float in [0.5, 1.0, 1.7]:
		var canvas: Transform2D = Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2(830.0, -140.0))
		get_viewport().canvas_transform = canvas
		for step: int in 8:
			var wanted: Vector2 = Vector2.from_angle(step * PI / 4.0)
			var target: Vector2 = player + wanted * 60.0
			DebugInput.simulate_mouse_move(
				get_viewport(),
				DebugInput.world_to_screen(get_viewport(), target),
			)
			_poll()
			var error: float = rad_to_deg(absf(_in(0).aim.angle_to(wanted)))
			assert_lt(error, 0.5, "zoom %s, %d grados: error %.3f" % [zoom, step * 45, error])


func test_mouse_moves_and_clicks_do_not_touch_kb2_or_the_pad() -> void:
	_bind_three()
	for player_id: int in [KB1_PLAYER, KB2_PLAYER, PAD_PLAYER]:
		_origins[player_id] = Vector2(400.0, 300.0)
	DebugInput.simulate_key(KEY_LEFT, true)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_RIGHT_Y, -1.0)
	_poll()
	DebugInput.simulate_key(KEY_LEFT, false)
	_poll()
	assert_eq(_in(1).aim, Vector2.LEFT, "KB2 apunta hacia donde se movio por ultima vez")
	assert_eq(_in(2).aim, Vector2.UP, "el mando, con el stick derecho")
	for step: int in 8:
		var at: Vector2 = Vector2(400.0, 300.0) + Vector2.from_angle(step * PI / 4.0) * 200.0
		DebugInput.simulate_mouse_move(get_viewport(), at)
		DebugInput.simulate_mouse_click(get_viewport(), at, MOUSE_BUTTON_LEFT)
		DebugInput.simulate_mouse_click(get_viewport(), at, MOUSE_BUTTON_RIGHT)
		_poll()
		assert_eq(_in(1).aim, Vector2.LEFT)
		assert_eq(_in(2).aim, Vector2.UP)
		assert_eq(_in(1).to_bits(), 0)
		assert_eq(_in(2).to_bits(), 0)
		_poll()


func test_without_mouse_events_kb1_aims_with_its_movement() -> void:
	_bind_three()
	_origins[KB1_PLAYER] = Vector2(400.0, 300.0)
	DebugInput.simulate_key(KEY_A, true)
	_poll()
	assert_eq(_in(0).aim, Vector2.LEFT)
	DebugInput.simulate_key(KEY_A, false)
	_poll()
	assert_eq(_in(0).aim, Vector2.LEFT, "y lo recuerda")


func test_the_mouse_wins_over_the_movement_direction() -> void:
	_bind_three()
	_origins[KB1_PLAYER] = Vector2(400.0, 300.0)
	DebugInput.simulate_mouse_move(get_viewport(), Vector2(400.0, 0.0))
	DebugInput.simulate_key(KEY_D, true)
	_poll()
	assert_eq(_in(0).move.x, 1.0)
	assert_almost_eq(_in(0).aim.y, -1.0, 0.0001, "corre a la derecha y apunta hacia arriba")


func test_no_aim_from_the_mouse_while_the_player_is_not_in_play() -> void:
	_bind_three()
	DebugInput.simulate_mouse_move(get_viewport(), Vector2(700.0, 300.0))
	_poll()
	assert_eq(_in(0).aim, Vector2.ZERO, "no se sabe donde esta el jugador")
	_router.aim_origin_source = Callable()
	_origins[KB1_PLAYER] = Vector2(400.0, 300.0)
	_poll()
	assert_eq(_in(0).aim, Vector2.ZERO, "ni hay a quien preguntarselo")


func test_a_cursor_on_top_of_the_player_keeps_the_last_aim() -> void:
	_bind_three()
	_origins[KB1_PLAYER] = Vector2(400.0, 300.0)
	DebugInput.simulate_mouse_move(get_viewport(), Vector2(400.0, 100.0))
	_poll()
	assert_almost_eq(_in(0).aim.y, -1.0, 0.0001)
	DebugInput.simulate_mouse_move(get_viewport(), Vector2(401.0, 301.0))
	_poll()
	assert_almost_eq(_in(0).aim.y, -1.0, 0.0001, "a menos de 4 px no cambia")


## KB1, KB2 y un mando, con sus jugadores 0, 1 y 2 en el registro.
func _bind_three() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_router.bind_device(1, InputRouter.DeviceKind.KB2)
	_router.bind_device(2, InputRouter.DeviceKind.PAD, PAD)
	for local_index: int in 3:
		PlayerRegistry.request_add_player(local_index)


func _get_origin(player_id: int) -> Vector2:
	return _origins.get(player_id, InputRouter.NO_ORIGIN)


func _in(local_index: int) -> PlayerInput:
	return _router.get_input(local_index)


func _poll() -> void:
	_tick += 1
	_router.poll_tick(_tick)
