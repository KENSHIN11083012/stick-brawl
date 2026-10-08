extends GutTest
## Piezas sueltas del vestibulo jugable: la geometria con la que una caja sabe si un golpe la toca, y
## las reglas de DeviceJoin en la sala (`arena_mode`): unirse moviendose o pulsando, un stick con
## deriva que no mete a nadie, y salir manteniendo. El flujo entero lo prueba el escenario
## `arena_lobby`.

const PAD_A: int = 6
const PAD_B: int = 7
const KEYS: Array[Key] = [KEY_D, KEY_SPACE, KEY_ENTER, KEY_LEFT, KEY_TAB, KEY_BACKSPACE, KEY_ESCAPE]

var _router: InputRouter = null
var _join: DeviceJoin = null
var _refused: int = 0


func before_each() -> void:
	PlayerRegistry.host_clear()
	_router = InputRouter.new()
	add_child_autofree(_router)
	_router.set_physics_process(false)
	_join = DeviceJoin.new()
	_join.router = _router
	add_child_autofree(_join)
	_join.set_physics_process(false)
	_join.join_enabled = true
	_join.arena_mode = true
	_join.join_refused.connect(_on_refused)
	_refused = 0


func after_each() -> void:
	for key: Key in KEYS:
		DebugInput.simulate_key(key, false)
	for pad: int in [PAD_A, PAD_B]:
		DebugInput.release_joy(pad)
		# El siguiente test empieza sin saber nada de este mando.
		DebugInput.simulate_joy_connection(pad, false)
	PlayerRegistry.host_clear()

# --- La caja y el golpe ---


func test_segment_rect_distance() -> void:
	var rect: Rect2 = Rect2(0.0, 0.0, 100.0, 50.0)
	assert_eq(
		LobbyCrate.segment_rect_distance(Vector2(10, 10), Vector2(20, 20), rect),
		0.0,
		"dentro",
	)
	assert_eq(
		LobbyCrate.segment_rect_distance(Vector2(-50, 25), Vector2(150, 25), rect),
		0.0,
		"cruza",
	)
	assert_almost_eq(
		LobbyCrate.segment_rect_distance(Vector2(-30, 10), Vector2(-30, 40), rect),
		30.0,
		0.001,
		"paralelo a un lado",
	)
	assert_almost_eq(
		LobbyCrate.segment_rect_distance(Vector2(103, -4), Vector2(140, -4), rect),
		5.0,
		0.001,
		"junto a una esquina",
	)
	assert_almost_eq(
		LobbyCrate.segment_rect_distance(Vector2(-10, -30), Vector2(110, -30), rect),
		30.0,
		0.001,
		"por encima, mas largo que la caja",
	)


func test_crate_is_touched_only_by_a_capsule_that_reaches_it() -> void:
	var crate: LobbyCrate = LobbyCrate.create(&"test", "CAJA")
	add_child_autofree(crate)
	crate.global_position = Vector2(500.0, 0.0)
	var half: float = LobbyCrate.SIZE.x * 0.5
	# Un jab (60 px de largo, 14 de medio grosor) a la altura del pecho, hacia la derecha.
	var chest_y: float = -90.0
	assert_true(crate.touches_capsule(Vector2(500.0, chest_y), Vector2.RIGHT, 60.0, 14.0), "dentro")
	var edge: float = 500.0 - half
	assert_true(
		crate.touches_capsule(Vector2(edge - 30.0, chest_y), Vector2.RIGHT, 60.0, 14.0),
		"la punta llega a la caja",
	)
	assert_false(
		crate.touches_capsule(Vector2(edge - 32.0, chest_y), Vector2.RIGHT, 60.0, 14.0),
		"la punta se queda a 2 px",
	)
	assert_false(
		crate.touches_capsule(Vector2(500.0, -LobbyCrate.SIZE.y - 20.0), Vector2.RIGHT, 60.0, 14.0),
		"por encima de la caja",
	)


func test_fit_font_size_shrinks_only_when_needed() -> void:
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size("HOLA MUNDO", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 40).x
	assert_eq(LobbyCrate.fit_font_size(font, "HOLA MUNDO", 40, width + 1.0), 40)
	var smaller: int = LobbyCrate.fit_font_size(font, "HOLA MUNDO", 40, width * 0.5)
	assert_between(smaller, 16, 20, "a la mitad de ancho, la mitad de letra")

# --- Unirse y salir en la sala ---


func test_any_game_key_joins_its_half_of_the_keyboard() -> void:
	_tap_key(KEY_D)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:- 2:- 3:-")
	_tap_key(KEY_LEFT)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:- 3:-")
	# Esc no es de nadie: abre el menu.
	_tap_key(KEY_ESCAPE)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 2)


func test_pressing_again_does_not_join_twice_nor_toggle_ready() -> void:
	_tap_key(KEY_SPACE)
	_join.process_tick()
	_tap_key(KEY_SPACE)
	_tap_key(KEY_D)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 1)
	assert_false(PlayerRegistry.is_ready(0), "en la sala no hay 'listo'")


func test_drifting_stick_never_joins() -> void:
	# El mando de Erick: el stick llega marcando -0.88 sin que nadie lo toque.
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, -0.88)
	_join.process_tick()
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_Y, 0.08)
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, -0.9)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 0, "un stick con deriva no mete a nadie")
	# Con un boton si entra.
	DebugInput.simulate_joy_button_tap(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(_router.describe(), "0:PAD6 1:- 2:- 3:-")


func test_stick_joins_after_being_seen_at_rest() -> void:
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, 0.1)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 0, "en reposo no entra")
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, 0.4)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 0, "a medio camino no entra")
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, 0.9)
	_join.process_tick()
	assert_eq(_router.describe(), "0:PAD6 1:- 2:- 3:-")


func test_a_reconnected_pad_must_rest_again() -> void:
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, 0.0)
	DebugInput.simulate_joy_connection(PAD_A, false)
	DebugInput.simulate_joy_connection(PAD_A, true)
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, 0.9)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 0)


func test_fifth_device_is_refused_once_per_push() -> void:
	for local_index: int in InputRouter.MAX_LOCAL_PLAYERS:
		PlayerRegistry.host_add_player(1, local_index, 0)
	DebugInput.simulate_joy_axis(PAD_B, JOY_AXIS_LEFT_X, 0.0)
	DebugInput.simulate_joy_axis(PAD_B, JOY_AXIS_LEFT_X, 0.7)
	DebugInput.simulate_joy_axis(PAD_B, JOY_AXIS_LEFT_X, 0.8)
	_join.process_tick()
	DebugInput.simulate_joy_axis(PAD_B, JOY_AXIS_LEFT_X, 0.9)
	_join.process_tick()
	assert_eq(_refused, 1, "un empujon, un rechazo")


func test_leaving_needs_the_button_held() -> void:
	_tap_key(KEY_LEFT)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 1)
	DebugInput.simulate_key(KEY_BACKSPACE, true)
	for tick: int in DeviceJoin.ARENA_LEAVE_HOLD_TICKS - 1:
		_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 1, "un tick antes sigue dentro")
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 0, "a los 0.7 s sale")
	assert_eq(_router.describe(), "0:- 1:- 2:- 3:-")


func test_a_short_tap_of_the_leave_button_does_nothing() -> void:
	_tap_key(KEY_D)
	_join.process_tick()
	DebugInput.simulate_key(KEY_TAB, true)
	for tick: int in 20:
		_join.process_tick()
	DebugInput.simulate_key(KEY_TAB, false)
	for tick: int in DeviceJoin.ARENA_LEAVE_HOLD_TICKS:
		_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 1)


func test_nobody_joins_while_joining_is_off() -> void:
	_join.join_enabled = false
	_tap_key(KEY_D)
	DebugInput.simulate_joy_button_tap(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	_join.join_enabled = true
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 0, "lo pulsado con la puerta cerrada no se guarda")


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	DebugInput.simulate_key(key, false)


func _on_refused(_kind: InputRouter.DeviceKind, _device_id: int) -> void:
	_refused += 1
