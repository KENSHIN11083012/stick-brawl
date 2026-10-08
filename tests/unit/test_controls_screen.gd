extends GutTest
## La pantalla "Controles": dice lo mismo que los proveedores de entrada, se abre desde la fila
## "Controles" de las opciones y se cierra con "Volver", Esc o B.

const KEY_NAMES: Dictionary[Key, String] = {
	KEY_W: "W",
	KEY_SPACE: "Espacio",
	KEY_F: "F",
	KEY_Q: "Q",
	KEY_UP: "Flecha arriba",
	KEY_CTRL: "Ctrl",
	KEY_C: "C",
	KEY_V: "V",
	KEY_B: "B",
	KEY_N: "N",
	KEY_ENTER: "Enter",
	KEY_ESCAPE: "Esc",
	KEY_BACKSPACE: "Retroceso",
}
const MOUSE_NAMES: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "Clic izquierdo",
	MOUSE_BUTTON_RIGHT: "Clic derecho",
}
const PAD_NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_BACK: "Back",
}
## Fila de la tabla de cada boton de PlayerInput.
const ACTION_ROWS: Dictionary[StringName, String] = {
	&"jump": "Saltar",
	&"attack": "Atacar",
	&"block": "Bloquear (escudo)",
	&"throw": "Lanzar",
	&"ability": "Habilidad",
}

var _options: Options = null
var _controls: ControlsScreen = null
var _closed: int = 0


func before_each() -> void:
	Settings.use_memory()
	Settings.boot()
	_options = Options.new()
	add_child_autofree(_options)
	_controls = _options.get_controls()
	_closed = 0
	_controls.closed.connect(
		func() -> void:
			_closed += 1,
	)
	_options.open()


func after_each() -> void:
	Settings.use_memory()


func test_table_has_a_row_for_every_button_and_four_columns() -> void:
	assert_eq(ControlsScreen.HEADERS.size(), 4)
	assert_eq(ControlsScreen.COLUMNS, 4)
	assert_eq(ControlsScreen.CELLS.size() % ControlsScreen.COLUMNS, 0, "filas completas")
	for cell: String in ControlsScreen.CELLS:
		assert_false(cell.is_empty(), "sin huecos en la tabla")
	for button: StringName in PlayerInput.BUTTONS:
		assert_true(ACTION_ROWS.has(button), "el boton %s tiene fila" % button)
		assert_ne(ControlsScreen.find_binding(ACTION_ROWS[button], 1), "")


func test_keyboard_columns_say_what_the_keyboard_provider_reads() -> void:
	for button: StringName in PlayerInput.BUTTONS:
		var action: String = ACTION_ROWS[button]
		var kb1: String = ControlsScreen.find_binding(action, 1)
		for key: Key in KeyboardInputProvider.KB1_BUTTON_KEYS[button]:
			assert_string_contains(kb1, KEY_NAMES[key])
		if KeyboardInputProvider.KB1_BUTTON_MOUSE.has(button):
			assert_eq(kb1, MOUSE_NAMES[KeyboardInputProvider.KB1_BUTTON_MOUSE[button]])
		var kb2: String = ControlsScreen.find_binding(action, 2)
		for key: Key in KeyboardInputProvider.KB2_BUTTON_KEYS[button]:
			assert_string_contains(kb2, KEY_NAMES[key])


func test_pad_column_says_what_the_gamepad_provider_reads() -> void:
	for button: StringName in PlayerInput.BUTTONS:
		var pad: String = ControlsScreen.find_binding(ACTION_ROWS[button], 3)
		assert_eq(pad, PAD_NAMES[GamepadInputProvider.BUTTONS[button]], "boton %s" % button)


func test_lobby_rows_say_what_device_join_reads() -> void:
	var join_row: String = "Lobby: unirse / listo"
	for key: Key in DeviceJoin.KB1_JOIN_KEYS:
		assert_string_contains(ControlsScreen.find_binding(join_row, 1), KEY_NAMES[key])
	assert_string_contains(ControlsScreen.find_binding(join_row, 2), KEY_NAMES[KEY_ENTER])
	for button: JoyButton in DeviceJoin.PAD_JOIN_BUTTONS:
		assert_string_contains(ControlsScreen.find_binding(join_row, 3), PAD_NAMES[button])
	var leave_row: String = "Lobby: salir"
	assert_eq(ControlsScreen.find_binding(leave_row, 1), KEY_NAMES[DeviceJoin.KB1_LEAVE_KEYS[0]])
	assert_eq(ControlsScreen.find_binding(leave_row, 2), KEY_NAMES[DeviceJoin.KB2_LEAVE_KEYS[0]])
	assert_eq(ControlsScreen.find_binding(leave_row, 3), PAD_NAMES[DeviceJoin.PAD_LEAVE_BUTTON])


func test_no_two_actions_of_a_device_share_a_key() -> void:
	for keys: Dictionary in [
		KeyboardInputProvider.KB1_BUTTON_KEYS,
		KeyboardInputProvider.KB2_BUTTON_KEYS,
	]:
		var seen: Dictionary[Key, StringName] = { }
		for button: StringName in keys:
			var list: Array = keys[button]
			for key: Key in list:
				assert_false(seen.has(key), "%s repite una tecla" % button)
				seen[key] = button
	# Y las teclas de una mitad del teclado no estan en la otra.
	for button: StringName in KeyboardInputProvider.KB1_BUTTON_KEYS:
		var list: Array = KeyboardInputProvider.KB1_BUTTON_KEYS[button]
		for key: Key in list:
			for other: StringName in KeyboardInputProvider.KB2_BUTTON_KEYS:
				var other_list: Array = KeyboardInputProvider.KB2_BUTTON_KEYS[other]
				assert_false(other_list.has(key), "KB1 y KB2 comparten una tecla")
			assert_false(KeyboardInputProvider.KB2_MOVE_KEYS.has(key))


func test_controls_row_opens_the_table_and_back_returns_to_it() -> void:
	assert_false(_controls.is_open())
	_focus(Options.CONTROLS)
	_tap(&"ui_accept")
	assert_true(_controls.is_open(), "Enter sobre 'Controles' abre la tabla")
	assert_true(_options.is_open(), "las opciones siguen debajo")
	assert_true(_controls.has_focus_inside(), "el foco esta en Volver")
	assert_eq(_options.get_focused_key(), &"", "ninguna fila de opciones tiene el foco")
	assert_eq(_options.get_focused_row_count(), 1, "pero sigue habiendo un foco, y solo uno")
	_tap(&"ui_down")
	_tap(&"ui_left")
	assert_true(_controls.has_focus_inside(), "el foco no sale de Volver")
	_tap(&"ui_accept")
	assert_false(_controls.is_open())
	assert_eq(_closed, 1)
	assert_true(_options.is_open())
	assert_eq(_options.get_focused_key(), Options.CONTROLS, "el foco vuelve a su fila")


func test_cancel_closes_only_the_table() -> void:
	_focus(Options.CONTROLS)
	_tap(&"ui_accept")
	_tap(&"ui_cancel")
	assert_false(_controls.is_open())
	assert_true(_options.is_open(), "Esc cierra la tabla, no las opciones")
	assert_eq(_options.get_focused_key(), Options.CONTROLS)
	_tap(&"ui_cancel")
	assert_false(_options.is_open(), "el siguiente Esc si las cierra")


func test_dismissing_the_options_also_hides_the_table() -> void:
	_focus(Options.CONTROLS)
	_tap(&"ui_accept")
	_options.dismiss()
	assert_false(_controls.is_open())
	assert_eq(_closed, 0, "no la cerro el jugador")
	_options.open()
	assert_false(_controls.is_open(), "al volver a abrir las opciones se ven las opciones")


func test_left_and_right_do_nothing_on_the_controls_row() -> void:
	var before: String = Settings.describe()
	_focus(Options.CONTROLS)
	_tap(&"ui_left")
	_tap(&"ui_right")
	assert_false(_controls.is_open())
	assert_eq(Settings.describe(), before)


func test_table_fits_the_screen_without_overlaps() -> void:
	_focus(Options.CONTROLS)
	_tap(&"ui_accept")
	await wait_process_frames(2)
	var view: Rect2 = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var rects: Array[Rect2] = _controls.get_text_rects()
	assert_eq(rects.size(), ControlsScreen.CELLS.size() + 3 + 1, "celdas, cabeceras y Volver")
	for index: int in rects.size():
		assert_true(view.encloses(rects[index]), "el texto %d cabe en pantalla" % index)
		for other: int in range(index + 1, rects.size()):
			assert_false(rects[index].intersects(rects[other]), "%d y %d se pisan" % [index, other])


## Lleva el foco a una fila de las opciones bajando con ui_down.
func _focus(key: StringName) -> void:
	for index: int in _options.get_row_keys().size():
		if _options.get_focused_key() == key:
			return
		_tap(&"ui_down")
	assert_eq(_options.get_focused_key(), key, "se llega a la fila %s" % key)


func _tap(action: StringName) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	var release: InputEventAction = InputEventAction.new()
	release.action = action
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
