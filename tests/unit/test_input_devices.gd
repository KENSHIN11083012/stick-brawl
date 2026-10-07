extends GutTest
## Teclado y mando con eventos sinteticos, por el camino real (Input -> InputRouter -> proveedor), y
## las piezas sueltas: ButtonLatch, la zona muerta del stick y el proveedor de guion.

## Mandos que no existen: un evento sintetico no necesita un mando conectado.
const PAD: int = 6
const OTHER_PAD: int = 7
const KEYS: Array[Key] = [
	KEY_A,
	KEY_D,
	KEY_W,
	KEY_S,
	KEY_SPACE,
	KEY_F,
	KEY_G,
	KEY_H,
	KEY_T,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_UP,
	KEY_DOWN,
	KEY_CTRL,
	KEY_KP_0,
	KEY_KP_1,
	KEY_KP_2,
	KEY_KP_3,
]

var _router: InputRouter = null
var _tick: int = 0


func before_each() -> void:
	_router = InputRouter.new()
	add_child_autofree(_router)
	# Los ticks los marca cada test.
	_router.set_physics_process(false)
	_tick = 0


func after_each() -> void:
	for key: Key in KEYS:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD)
	DebugInput.release_joy(OTHER_PAD)

# --- ButtonLatch ---


func test_latch_follows_the_button_when_nothing_happens_between_ticks() -> void:
	var latch: ButtonLatch = ButtonLatch.new()
	assert_false(latch.sample(false))
	assert_true(latch.sample(true))
	assert_true(latch.sample(true))
	assert_false(latch.sample(false))


func test_latch_reports_a_tap_shorter_than_a_tick_for_one_tick() -> void:
	var latch: ButtonLatch = ButtonLatch.new()
	latch.note(true)
	latch.note(false)
	assert_true(latch.sample(false), "el toque se ve aunque ya este suelto")
	assert_false(latch.sample(false), "y dura un solo tick")


func test_latch_reports_release_and_repress_as_one_released_tick() -> void:
	var latch: ButtonLatch = ButtonLatch.new()
	latch.note(true)
	assert_true(latch.sample(true))
	latch.note(false)
	latch.note(true)
	assert_false(latch.sample(true), "se ve suelto un tick")
	assert_true(latch.sample(true), "y pulsado otra vez al siguiente")


func test_latch_reset_ignores_a_held_button_until_it_is_released() -> void:
	var latch: ButtonLatch = ButtonLatch.new()
	latch.reset(true)
	assert_false(latch.sample(true))
	assert_false(latch.sample(true))
	assert_false(latch.sample(false))
	assert_true(latch.sample(true), "tras soltarlo vuelve a contar")


func test_latch_reset_does_not_swallow_the_next_press_of_a_free_button() -> void:
	var latch: ButtonLatch = ButtonLatch.new()
	latch.reset(false)
	latch.note(true)
	assert_true(latch.sample(true))

# --- Zona muerta ---


func test_deadzone_is_zero_below_the_limit_and_reaches_one_at_full_tilt() -> void:
	assert_eq(GamepadInputProvider.apply_deadzone(Vector2(0.2, 0.0)), Vector2.ZERO)
	assert_eq(GamepadInputProvider.apply_deadzone(Vector2(0.0, -0.24)), Vector2.ZERO)
	assert_almost_eq(GamepadInputProvider.apply_deadzone(Vector2(0.9, 0.0)).x, 0.8667, 0.001)
	assert_almost_eq(GamepadInputProvider.apply_deadzone(Vector2(-1.0, 0.0)).x, -1.0, 0.0001)
	var diagonal: Vector2 = GamepadInputProvider.apply_deadzone(Vector2(1.0, 1.0))
	assert_almost_eq(diagonal.length(), 1.0, 0.0001, "la diagonal no pasa de 1")
	assert_almost_eq(diagonal.x, diagonal.y, 0.0001, "y conserva la direccion")

# --- Guion ---


func test_script_press_and_release_in_the_same_tick_is_one_press() -> void:
	var provider: ScriptInputProvider = ScriptInputProvider.new()
	provider.press(3, &"jump").release(3, &"jump")
	var input: PlayerInput = PlayerInput.new()
	var pressed_ticks: Array[int] = []
	for tick: int in range(1, 8):
		input.end_tick()
		provider.poll(input, tick)
		if input.just_pressed(&"jump"):
			pressed_ticks.append(tick)
	assert_eq(pressed_ticks.size(), 1, "una sola pulsacion")
	assert_eq(pressed_ticks[0], 3)
	assert_false(input.is_held(&"jump"))

# --- Teclado ---


func test_kb1_keys_reach_only_the_kb1_player() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_router.bind_device(1, InputRouter.DeviceKind.KB2)
	var checks: Dictionary[Key, StringName] = {
		KEY_SPACE: &"jump",
		KEY_F: &"attack",
		KEY_G: &"block",
		KEY_H: &"ability",
		KEY_T: &"throw",
	}
	for key: Key in checks:
		DebugInput.simulate_key(key, true)
		_poll()
		assert_true(_router.get_input(0).is_held(checks[key]), "KB1 %s" % checks[key])
		assert_eq(_router.get_input(1).to_bits(), 0, "KB2 no ve la tecla de %s" % checks[key])
		DebugInput.simulate_key(key, false)
		_poll()
		assert_eq(_router.get_input(0).to_bits(), 0)


func test_kb2_keys_reach_only_the_kb2_player() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_router.bind_device(1, InputRouter.DeviceKind.KB2)
	var checks: Dictionary[Key, StringName] = {
		KEY_CTRL: &"jump",
		KEY_KP_1: &"attack",
		KEY_KP_2: &"block",
		KEY_KP_3: &"ability",
		KEY_KP_0: &"throw",
	}
	for key: Key in checks:
		DebugInput.simulate_key(key, true)
		_poll()
		assert_true(_router.get_input(1).is_held(checks[key]), "KB2 %s" % checks[key])
		assert_eq(_router.get_input(0).to_bits(), 0, "KB1 no ve la tecla de %s" % checks[key])
		DebugInput.simulate_key(key, false)
		_poll()
		assert_eq(_router.get_input(1).to_bits(), 0)


func test_both_keyboards_move_at_the_same_time_without_mixing() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_router.bind_device(1, InputRouter.DeviceKind.KB2)
	DebugInput.simulate_key(KEY_D, true)
	DebugInput.simulate_key(KEY_S, true)
	DebugInput.simulate_key(KEY_LEFT, true)
	DebugInput.simulate_key(KEY_UP, true)
	_poll()
	assert_eq(_router.get_input(0).move, Vector2(1.0, 1.0))
	assert_eq(_router.get_input(1).move, Vector2(-1.0, -1.0))
	assert_false(_router.get_input(0).is_held(&"jump"), "la flecha arriba no salta en KB1")
	assert_true(_router.get_input(1).is_held(&"jump"), "la flecha arriba salta en KB2")
	assert_almost_eq(_router.get_input(0).aim.x, 0.7071, 0.001, "apunta hacia donde se mueve")
	DebugInput.simulate_key(KEY_D, false)
	DebugInput.simulate_key(KEY_S, false)
	_poll()
	assert_eq(_router.get_input(0).move, Vector2.ZERO)
	assert_almost_eq(_router.get_input(0).aim.x, 0.7071, 0.001, "y lo recuerda al soltar")


func test_key_tap_shorter_than_a_tick_is_exactly_one_press() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_poll()
	DebugInput.simulate_key_tap(KEY_SPACE)
	var pressed_ticks: int = 0
	var held_ticks: int = 0
	for tick: int in 5:
		_poll()
		pressed_ticks += int(_router.get_input(0).just_pressed(&"jump"))
		held_ticks += int(_router.get_input(0).is_held(&"jump"))
	assert_eq(pressed_ticks, 1)
	assert_eq(held_ticks, 1)


func test_held_key_is_just_pressed_for_exactly_one_tick() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	DebugInput.simulate_key(KEY_F, true)
	var pressed_ticks: int = 0
	for tick: int in 6:
		_poll()
		pressed_ticks += int(_router.get_input(0).just_pressed(&"attack"))
	assert_eq(pressed_ticks, 1)
	assert_true(_router.get_input(0).is_held(&"attack"))


func test_second_key_of_a_held_button_does_not_press_or_release_it() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	DebugInput.simulate_key(KEY_W, true)
	_poll()
	assert_true(_router.get_input(0).just_pressed(&"jump"))
	DebugInput.simulate_key_tap(KEY_SPACE)
	_poll()
	assert_true(_router.get_input(0).is_held(&"jump"), "W sigue pulsada")
	assert_false(_router.get_input(0).just_pressed(&"jump"))
	assert_false(_router.get_input(0).just_released(&"jump"))


func test_release_and_repress_between_ticks_is_a_new_press() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	DebugInput.simulate_key(KEY_SPACE, true)
	_poll()
	DebugInput.simulate_key(KEY_SPACE, false)
	DebugInput.simulate_key(KEY_SPACE, true)
	_poll()
	assert_false(_router.get_input(0).is_held(&"jump"), "un tick suelto")
	_poll()
	assert_true(_router.get_input(0).just_pressed(&"jump"), "y pulsado de nuevo")

# --- Mando ---


func test_pad_buttons_reach_only_their_own_player() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD)
	_router.bind_device(1, InputRouter.DeviceKind.PAD, OTHER_PAD)
	var checks: Dictionary[JoyButton, StringName] = {
		JOY_BUTTON_A: &"jump",
		JOY_BUTTON_X: &"attack",
		JOY_BUTTON_B: &"block",
		JOY_BUTTON_Y: &"ability",
		JOY_BUTTON_RIGHT_SHOULDER: &"throw",
	}
	for button: JoyButton in checks:
		DebugInput.simulate_joy_button(PAD, button, true)
		_poll()
		assert_true(_router.get_input(0).just_pressed(checks[button]), "%s" % checks[button])
		assert_eq(_router.get_input(1).to_bits(), 0, "el otro mando no lo ve")
		DebugInput.simulate_joy_button(PAD, button, false)
		_poll()
		assert_eq(_router.get_input(0).to_bits(), 0)


func test_pad_tap_shorter_than_a_tick_is_exactly_one_press() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD)
	_poll()
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	var pressed_ticks: int = 0
	for tick: int in 5:
		_poll()
		pressed_ticks += int(_router.get_input(0).just_pressed(&"jump"))
	assert_eq(pressed_ticks, 1)


func test_pad_stick_has_a_deadzone() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.2)
	_poll()
	assert_eq(_router.get_input(0).move, Vector2.ZERO, "0.2 no mueve")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -0.9)
	_poll()
	assert_almost_eq(_router.get_input(0).move.x, -0.8667, 0.001, "0.9 corre")


func test_pad_dpad_moves_and_other_pad_stays_still() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD)
	_router.bind_device(1, InputRouter.DeviceKind.PAD, OTHER_PAD)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_DPAD_RIGHT, true)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_DPAD_DOWN, true)
	DebugInput.simulate_joy_axis(OTHER_PAD, JOY_AXIS_LEFT_X, -1.0)
	_poll()
	assert_eq(_router.get_input(0).move, Vector2(1.0, 1.0))
	assert_eq(_router.get_input(1).move, Vector2(-1.0, 0.0))


func test_pad_aims_with_the_right_stick_or_the_last_move_direction() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD)
	_poll()
	assert_eq(_router.get_input(0).aim, Vector2.ZERO, "sin tocar nada no hay direccion")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -1.0)
	_poll()
	assert_eq(_router.get_input(0).aim, Vector2.LEFT, "ultima direccion de movimiento")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_RIGHT_Y, -0.8)
	_poll()
	assert_eq(_router.get_input(0).aim, Vector2.UP, "manda el stick derecho")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_RIGHT_Y, 0.1)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.0)
	_poll()
	assert_eq(
		_router.get_input(0).aim,
		Vector2.LEFT,
		"stick derecho suelto: vuelve la de movimiento",
	)


func test_binding_while_a_button_is_held_ignores_it_until_released() -> void:
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_A, true)
	_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD)
	_poll()
	_poll()
	assert_false(_router.get_input(0).is_held(&"jump"), "el boton con el que se unio no salta")
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_A, false)
	_poll()
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_A, true)
	_poll()
	assert_true(_router.get_input(0).just_pressed(&"jump"), "al volver a pulsar si")


func test_reset_input_clears_and_ignores_held_buttons() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	DebugInput.simulate_key(KEY_W, true)
	DebugInput.simulate_key(KEY_D, true)
	_poll()
	assert_true(_router.get_input(0).is_held(&"jump"))
	_router.reset_input(0)
	assert_eq(_router.get_input(0).to_bits(), 0)
	assert_eq(_router.get_input(0).move, Vector2.ZERO)
	_poll()
	assert_false(_router.get_input(0).is_held(&"jump"), "W sigue pulsada pero ya no cuenta")
	assert_eq(_router.get_input(0).move.x, 1.0, "moverse no se pierde")


func _poll() -> void:
	_tick += 1
	_router.poll_tick(_tick)
