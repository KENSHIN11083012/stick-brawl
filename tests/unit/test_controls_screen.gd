extends GutTest
## La pantalla "Controles": su tabla sale de lo que leen los proveedores de entrada (no puede decir
## otra cosa), lo poco escrito a mano coincide con lo que hace un mando de verdad, se abre desde la
## fila "Controles" de las opciones tapando lo de debajo y se cierra con "Volver", Esc o B.

const PAD: int = 5
const ROW_LABELS: PackedStringArray = [
	"Mover",
	"Apuntar",
	"Saltar",
	"Atacar",
	"Bloquear",
	"Lanzar",
	"Habilidad",
	"Menu",
]
## Los controles por defecto de docs/ESTILO.md, tal como deben leerse en la tabla: por fila, teclado
## 1, teclado 2 y mando. Si se cambia una tecla en un proveedor, la tabla cambia sola y este test
## avisa de que la documentacion ya no dice lo mismo.
const DEFAULTS: PackedStringArray = [
	"W A S D",
	"Flechas",
	"Stick izq. / Cruceta",
	"Raton",
	"Ultima direccion",
	"Stick derecho",
	"W / Espacio",
	"Flecha arriba / Ctrl",
	"A",
	"Clic izquierdo",
	"C",
	"X",
	"Clic derecho",
	"V",
	"B",
	"F",
	"B",
	"RB",
	"Q",
	"N",
	"Y",
	"Esc",
	"Esc",
	"Start",
]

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
	for key: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ESCAPE]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD)
	Settings.use_memory()

# --- La tabla ---


func test_table_has_one_row_per_action_and_four_columns() -> void:
	var rows: Array[PackedStringArray] = ControlsScreen.build_rows()
	assert_eq(ControlsScreen.HEADERS.size(), 4)
	assert_eq(ControlsScreen.COLUMNS, 4)
	assert_eq(rows.size(), ROW_LABELS.size(), "una fila por accion")
	assert_eq(ControlsScreen.get_row_count(), rows.size())
	for index: int in rows.size():
		assert_eq(rows[index].size(), ControlsScreen.COLUMNS, "fila %d completa" % index)
		assert_eq(rows[index][0], ROW_LABELS[index])
		for cell: String in rows[index]:
			assert_false(cell.is_empty(), "sin huecos en la fila %s" % rows[index][0])
	for button: StringName in PlayerInput.BUTTONS:
		assert_true(ControlsScreen.ACTIONS.has(button), "el boton %s tiene fila" % button)


func test_table_reads_like_the_documented_defaults() -> void:
	var rows: Array[PackedStringArray] = ControlsScreen.build_rows()
	assert_eq(DEFAULTS.size(), rows.size() * 3)
	for index: int in rows.size():
		for column: int in range(1, ControlsScreen.COLUMNS):
			assert_eq(
				rows[index][column],
				DEFAULTS[index * 3 + column - 1],
				"%s, %s" % [rows[index][0], ControlsScreen.HEADERS[column]],
			)


func test_button_cells_name_exactly_the_keys_the_providers_read() -> void:
	for button: StringName in PlayerInput.BUTTONS:
		var label: String = ControlsScreen.ACTION_LABELS[button]
		var kb1: PackedStringArray = PackedStringArray()
		var kb1_keys: Array = KeyboardInputProvider.KB1_BUTTON_KEYS[button]
		for key: Key in kb1_keys:
			kb1.append(ControlsScreen.get_key_name(key))
		if KeyboardInputProvider.KB1_BUTTON_MOUSE.has(button):
			kb1.append(
				ControlsScreen.get_mouse_name(KeyboardInputProvider.KB1_BUTTON_MOUSE[button])
			)
		assert_eq(ControlsScreen.find_binding(label, 1), ControlsScreen.TEXT_OR.join(kb1))
		var kb2: PackedStringArray = PackedStringArray()
		var kb2_keys: Array = KeyboardInputProvider.KB2_BUTTON_KEYS[button]
		for key: Key in kb2_keys:
			kb2.append(ControlsScreen.get_key_name(key))
		assert_eq(ControlsScreen.find_binding(label, 2), ControlsScreen.TEXT_OR.join(kb2))
		assert_eq(
			ControlsScreen.find_binding(label, 3),
			ControlsScreen.get_pad_name(GamepadInputProvider.BUTTONS[button]),
		)


func test_every_key_and_button_has_a_readable_name() -> void:
	for keys: Dictionary in [
		KeyboardInputProvider.KB1_BUTTON_KEYS,
		KeyboardInputProvider.KB2_BUTTON_KEYS,
	]:
		for button: StringName in keys:
			var list: Array = keys[button]
			for key: Key in list:
				var key_name: String = ControlsScreen.get_key_name(key)
				assert_false(key_name.is_empty(), "la tecla %d tiene nombre" % key)
				assert_lte(key_name.length(), 14, "y es corto: '%s'" % key_name)
	for button: StringName in GamepadInputProvider.BUTTONS:
		var pad_button: JoyButton = GamepadInputProvider.BUTTONS[button]
		assert_true(
			ControlsScreen.PAD_NAMES.has(pad_button),
			"el boton de %s tiene nombre" % button,
		)
	for button: StringName in KeyboardInputProvider.KB1_BUTTON_MOUSE:
		var mouse_button: MouseButton = KeyboardInputProvider.KB1_BUTTON_MOUSE[button]
		assert_true(ControlsScreen.MOUSE_NAMES.has(mouse_button))


func test_move_cells_come_from_the_move_keys() -> void:
	assert_eq(
		ControlsScreen.find_binding("Mover", 1),
		"%s %s %s %s"
		% [
			ControlsScreen.get_key_name(KeyboardInputProvider.KB1_MOVE_KEYS[2]),
			ControlsScreen.get_key_name(KeyboardInputProvider.KB1_MOVE_KEYS[0]),
			ControlsScreen.get_key_name(KeyboardInputProvider.KB1_MOVE_KEYS[3]),
			ControlsScreen.get_key_name(KeyboardInputProvider.KB1_MOVE_KEYS[1]),
		],
		"arriba, izquierda, abajo, derecha",
	)
	for key: Key in KeyboardInputProvider.KB2_MOVE_KEYS:
		assert_true(ControlsScreen.ARROW_KEYS.has(key), "el teclado 2 se mueve con las flechas")
	assert_eq(ControlsScreen.find_binding("Mover", 2), ControlsScreen.TEXT_ARROWS)

# --- Lo escrito a mano, contra los proveedores de verdad ---


func test_pad_cells_say_what_a_real_pad_does() -> void:
	var provider: GamepadInputProvider = GamepadInputProvider.new(PAD)
	var input: PlayerInput = PlayerInput.new()
	assert_eq(ControlsScreen.find_binding("Mover", 3), "Stick izq. / Cruceta")
	assert_eq(ControlsScreen.find_binding("Apuntar", 3), "Stick derecho")
	# Stick izquierdo: mueve.
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 1.0)
	provider.poll(input, 0)
	assert_gt(input.move.x, 0.9, "el stick izquierdo mueve")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.0)
	provider.poll(input, 1)
	assert_eq(input.move, Vector2.ZERO)
	# Cruceta: mueve.
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_DPAD_LEFT, true)
	provider.poll(input, 2)
	assert_lt(input.move.x, -0.9, "la cruceta mueve")
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_DPAD_LEFT, false)
	# Stick derecho: apunta y no mueve.
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_RIGHT_Y, -1.0)
	provider.poll(input, 3)
	assert_eq(input.move, Vector2.ZERO, "el stick derecho no mueve")
	assert_almost_eq(input.aim, Vector2.UP, Vector2(0.01, 0.01), "el stick derecho apunta")


func test_aim_cells_say_how_each_keyboard_aims() -> void:
	var kb1: KeyboardInputProvider = KeyboardInputProvider.new(KeyboardInputProvider.Layout.KB1)
	var kb2: KeyboardInputProvider = KeyboardInputProvider.new(KeyboardInputProvider.Layout.KB2)
	assert_true(kb1.uses_mouse())
	assert_eq(ControlsScreen.find_binding("Apuntar", 1), "Raton")
	assert_false(kb2.uses_mouse())
	assert_eq(ControlsScreen.find_binding("Apuntar", 2), "Ultima direccion")
	# Teclado 2: apunta hacia donde se movio por ultima vez, y se queda ahi al soltar.
	var input: PlayerInput = PlayerInput.new()
	DebugInput.simulate_key(KEY_LEFT, true)
	kb2.poll(input, 0)
	DebugInput.simulate_key(KEY_LEFT, false)
	kb2.poll(input, 1)
	assert_eq(input.move, Vector2.ZERO)
	assert_almost_eq(input.aim, Vector2.LEFT, Vector2(0.01, 0.01))


func test_menu_cells_say_what_opens_the_match_menu() -> void:
	assert_eq(
		ControlsScreen.find_binding("Menu", 1),
		ControlsScreen.get_key_name(MatchMenu.OPEN_KEY),
	)
	assert_eq(
		ControlsScreen.find_binding("Menu", 2),
		ControlsScreen.get_key_name(MatchMenu.OPEN_KEY),
	)
	assert_eq(
		ControlsScreen.find_binding("Menu", 3),
		ControlsScreen.get_pad_name(MatchMenu.OPEN_PAD_BUTTON),
	)
	# Y esa tecla y ese boton abren de verdad el menu de la partida.
	_options.dismiss()
	var menu: MatchMenu = MatchMenu.new()
	add_child_autofree(menu)
	menu.available = true
	DebugInput.simulate_key_tap(MatchMenu.OPEN_KEY)
	assert_true(menu.is_open(), "la tecla de la tabla abre el menu")
	menu.close()
	DebugInput.simulate_joy_button_tap(PAD, MatchMenu.OPEN_PAD_BUTTON)
	assert_true(menu.is_open(), "el boton de la tabla abre el menu")
	menu.close()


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

# --- Abrir y cerrar ---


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


func test_open_table_hides_what_is_below_and_closing_shows_it_again() -> void:
	# La tabla no trae fondo propio: lo que tapa se oculta, no se transparenta.
	var row: Button = _options.find_child("Row_%s" % Options.CONTROLS, true, false) as Button
	assert_not_null(row)
	assert_true(row.is_visible_in_tree())
	for child: Node in _controls.get_children():
		assert_false(child is ColorRect, "la tabla no tiene un fondo opaco propio")
	_focus(Options.CONTROLS)
	_tap(&"ui_accept")
	assert_true(_controls.is_visible_in_tree())
	assert_false(row.is_visible_in_tree(), "con la tabla abierta no se ven las filas de opciones")
	_tap(&"ui_cancel")
	assert_true(row.is_visible_in_tree(), "al cerrarla vuelven")
	# Tambien cuando la cierra quien la abrio.
	_tap(&"ui_accept")
	assert_false(row.is_visible_in_tree())
	_options.dismiss()
	_options.open()
	assert_true(row.is_visible_in_tree(), "al volver a abrir las opciones se ven sus filas")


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
	assert_eq(
		rects.size(),
		ControlsScreen.get_row_count() * ControlsScreen.COLUMNS + 3 + 1,
		"celdas, cabeceras y Volver",
	)
	for index: int in rects.size():
		assert_true(rects[index].has_area(), "el texto %d ocupa sitio" % index)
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
