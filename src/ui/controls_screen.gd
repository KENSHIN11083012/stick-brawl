class_name ControlsScreen
extends Control
## Pantalla "Controles": la tabla de lo que hace cada tecla y cada boton, solo para leer (no se
## pueden cambiar). Una fila por accion (ACTIONS) y una columna por dispositivo: teclado 1 con
## raton, teclado 2 y mando. Con el aspecto comun de los menus (UiTheme, docs/ESTILO.md): titulo
## grande que resplandece, cada tecla con su icono (InputPrompts, de Kenney) y un boton ancho
## "Volver". Lo que no tiene icono (o una celda en la que falta alguno) sale en texto, en su caja
## blanca (UiTheme.TYPE_KEY).
##
## Se abre desde la pantalla de opciones (la del menu principal y la del menu de la partida, que es
## la misma) y es hija suya. No trae fondo propio: se ve el de quien la abrio (la vineta del menu
## principal, o el juego desenfocado). Para que lo de debajo no se transparente, mientras esta
## abierta oculta a sus hermanas (el contenido de las opciones) y al cerrarse las vuelve a mostrar.
## "Volver", Enter, Esc o B la cierran; el foco no sale de "Volver".
##
## De donde salen los textos: de lo que leen de verdad los proveedores de entrada, no de una tabla
## escrita a mano. Los botones (saltar, atacar, bloquear, lanzar, habilidad) y las teclas de mover
## salen de las constantes de KeyboardInputProvider y GamepadInputProvider; el menu, de
## MatchMenu.OPEN_KEY y OPEN_PAD_BUTTON. Solo lo que esos proveedores no tienen en una constante
## (los sticks, la cruceta y el apuntado) esta escrito aqui, y tests/unit/test_controls_screen.gd
## lo comprueba moviendo un mando simulado. Cambiar una tecla en un proveedor cambia esta tabla.
## Los iconos siguen a los textos: get_cell_icons sale de las mismas teclas y botones.

## Se cerro la pantalla.
signal closed

const TITLE: String = "CONTROLES"
## Columnas de la tabla: la accion y los tres dispositivos.
const COLUMNS: int = 4
const HEADERS: PackedStringArray = ["", "Teclado 1 + raton", "Teclado 2", "Mando"]
## Filas de la tabla, en orden. Las que son un boton de PlayerInput llevan su mismo nombre.
const ACTION_MOVE: StringName = &"move"
const ACTION_AIM: StringName = &"aim"
const ACTION_MENU: StringName = &"menu"
const ACTIONS: Array[StringName] = [
	ACTION_MOVE,
	ACTION_AIM,
	&"jump",
	&"attack",
	&"block",
	&"throw",
	&"ability",
	ACTION_MENU,
]
const ACTION_LABELS: Dictionary[StringName, String] = {
	ACTION_MOVE: "Mover",
	ACTION_AIM: "Apuntar",
	&"jump": "Saltar",
	&"attack": "Atacar",
	&"block": "Bloquear",
	&"throw": "Lanzar",
	&"ability": "Habilidad",
	ACTION_MENU: "Menu",
}
## Como se llama cada tecla en la tabla. Las que no estan aqui salen con el nombre que les da el
## motor (las letras y los numeros: "W", "C"...).
const KEY_NAMES: Dictionary[Key, String] = {
	KEY_SPACE: "Espacio",
	KEY_CTRL: "Ctrl",
	KEY_SHIFT: "Mayus",
	KEY_ALT: "Alt",
	KEY_TAB: "Tab",
	KEY_ESCAPE: "Esc",
	KEY_ENTER: "Enter",
	KEY_BACKSPACE: "Retroceso",
	KEY_UP: "Flecha arriba",
	KEY_DOWN: "Flecha abajo",
	KEY_LEFT: "Flecha izq.",
	KEY_RIGHT: "Flecha der.",
}
const MOUSE_NAMES: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "Clic izquierdo",
	MOUSE_BUTTON_RIGHT: "Clic derecho",
	MOUSE_BUTTON_MIDDLE: "Clic central",
}
## Nombres de los botones del mando de Xbox (SDL traduce los demas a esa disposicion).
const PAD_NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start",
}
## Las cuatro flechas juntas se dicen con una palabra.
const ARROW_KEYS: Array[Key] = [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
const TEXT_ARROWS: String = "Flechas"
## Lo que los proveedores no tienen en una constante (lo comprueba el test con un mando simulado).
const TEXT_PAD_MOVE: String = "Stick izq. / Cruceta"
const TEXT_PAD_AIM: String = "Stick derecho"
const TEXT_MOUSE_AIM: String = "Raton"
const TEXT_MOVE_AIM: String = "Ultima direccion"
## Separador entre dos teclas que hacen lo mismo.
const TEXT_OR: String = " / "
const NOTE: String = "Agacharse: abajo     Bajar de una plataforma: abajo + saltar     Golpe fuerte: mantener atacar y soltar"
const HINT: String = "Enter, Esc, A o B: volver"
const TEXT_BACK: String = "Volver"
## Ancho de la columna de acciones y de cada columna de teclas, y alto de una fila.
const ACTION_WIDTH: float = 220.0
const KEY_WIDTH: float = 360.0
const ROW_HEIGHT: float = 60.0
## Lado de cada icono y hueco entre los de una celda.
const ICON_SIZE: float = 60.0
const ICON_GAP: int = 6
const BACK_SIZE: Vector2 = Vector2(640.0, 84.0)

var _back_button: Button = null
## Las cabeceras y celdas de la tabla (textos o filas de iconos), para comprobar que ninguna se sale
## ni pisa a otra.
var _cells: Array[Control] = []
## Celdas que se pintan con iconos.
var _icon_cells: int = 0
## Hermanas que esta pantalla oculto al abrirse.
var _covered: Array[Control] = []


func _init() -> void:
	name = "ControlsScreen"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Tapa lo de debajo: los clics no pasan.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	center.add_child(column)
	column.add_child(UiTheme.make_title(TITLE))
	var grid: GridContainer = GridContainer.new()
	grid.name = "Table"
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for index: int in HEADERS.size():
		var header: Label = UiTheme.make_hint(HEADERS[index])
		header.uppercase = true
		header.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		grid.add_child(header)
		if not HEADERS[index].is_empty():
			_cells.append(header)
	var rows: Array[PackedStringArray] = build_rows()
	for row_index: int in rows.size():
		var row: PackedStringArray = rows[row_index]
		for cell_column: int in COLUMNS:
			var icons: PackedStringArray = PackedStringArray()
			if cell_column > 0:
				icons = get_cell_icons(ACTIONS[row_index], cell_column)
			if not icons.is_empty():
				var icon_cell: Control = _make_icon_cell(icons, row[cell_column])
				grid.add_child(icon_cell)
				_cells.append(icon_cell)
				_icon_cells += 1
				continue
			var variation: StringName = &"" if cell_column == 0 else UiTheme.TYPE_KEY
			var cell: Label = UiTheme.make_label(row[cell_column], variation)
			cell.uppercase = true
			cell.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			var width: float = ACTION_WIDTH if cell_column == 0 else KEY_WIDTH
			cell.custom_minimum_size = Vector2(width, ROW_HEIGHT)
			if cell_column == 0:
				cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			grid.add_child(cell)
			_cells.append(cell)
	column.add_child(UiTheme.make_hint(NOTE))
	_back_button = Button.new()
	_back_button.name = "Back"
	_back_button.text = TEXT_BACK
	_back_button.custom_minimum_size = BACK_SIZE
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_back_button)
	_back_button.pressed.connect(_leave)
	column.add_child(UiTheme.make_hint(HINT))


func _ready() -> void:
	# El foco no sale del unico boton.
	for side: StringName in [
		&"focus_neighbor_top",
		&"focus_neighbor_bottom",
		&"focus_neighbor_left",
		&"focus_neighbor_right",
		&"focus_next",
		&"focus_previous",
	]:
		_back_button.set(side, _back_button.get_path_to(_back_button))


func _process(_delta: float) -> void:
	# El foco no se puede quedar fuera de la pantalla (un clic en otro sitio, una ventana que vuelve).
	if is_visible_in_tree() and not _back_button.has_focus():
		_back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


## Muestra la pantalla con el foco en "Volver" y oculta lo que tiene debajo (sus hermanas).
func open() -> void:
	_cover_siblings()
	visible = true
	if is_inside_tree():
		_back_button.grab_focus()


## Oculta la pantalla sin avisar (la cierra quien la abrio; `closed` es para cuando la cierra el
## jugador) y vuelve a mostrar lo que oculto.
func dismiss() -> void:
	if not visible:
		return
	visible = false
	if _back_button.has_focus():
		_back_button.release_focus()
	_uncover_siblings()


func is_open() -> bool:
	return visible


## Verdadero si "Volver" tiene el foco (con la pantalla abierta debe tenerlo siempre).
func has_focus_inside() -> bool:
	return _back_button.has_focus()


## Celdas de la tabla que se pintan con iconos (las demas van en texto).
func get_icon_cell_count() -> int:
	return _icon_cells


## La tabla, fila a fila: el nombre de la accion y lo que hace cada dispositivo para ella (COLUMNS
## textos por fila, en el orden de HEADERS). Sale de los proveedores de entrada (ver la cabecera).
static func build_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	for action: StringName in ACTIONS:
		rows.append(
			PackedStringArray(
				[
					ACTION_LABELS[action],
					get_keyboard_text(action, KeyboardInputProvider.Layout.KB1),
					get_keyboard_text(action, KeyboardInputProvider.Layout.KB2),
					get_pad_text(action),
				]
			)
		)
	return rows


## Lo que hace un teclado para una accion (ACTIONS). Las teclas salen del Input Map, las mismas que
## lee KeyboardInputProvider.
static func get_keyboard_text(action: StringName, layout: KeyboardInputProvider.Layout) -> String:
	if action == ACTION_MOVE:
		var move_keys: Array[Key] = []
		for direction: StringName in KeyboardInputProvider.MOVE_ACTIONS:
			var direction_keys: Array[Key] = KeyboardInputProvider.get_action_keys(
				layout,
				direction,
			)
			if direction_keys.is_empty():
				return ""
			move_keys.append(direction_keys[0])
		return _describe_move_keys(move_keys)
	if action == ACTION_AIM:
		# Con raton se apunta con el; sin el, hacia donde se movio por ultima vez.
		var uses_mouse: bool = KeyboardInputProvider.new(layout).uses_mouse()
		return TEXT_MOUSE_AIM if uses_mouse else TEXT_MOVE_AIM
	if action == ACTION_MENU:
		return get_key_name(MatchMenu.OPEN_KEY)
	var names: PackedStringArray = PackedStringArray()
	if not PlayerInput.BUTTONS.has(action):
		return ""
	for key: Key in KeyboardInputProvider.get_action_keys(layout, action):
		names.append(get_key_name(key))
	for mouse: MouseButton in KeyboardInputProvider.get_action_mouse_buttons(layout, action):
		names.append(get_mouse_name(mouse))
	return TEXT_OR.join(names)


## Lo que hace el mando para una accion (ACTIONS).
static func get_pad_text(action: StringName) -> String:
	if action == ACTION_MOVE:
		return TEXT_PAD_MOVE
	if action == ACTION_AIM:
		return TEXT_PAD_AIM
	if action == ACTION_MENU:
		return get_pad_name(MatchMenu.OPEN_PAD_BUTTON)
	if GamepadInputProvider.BUTTONS.has(action):
		return get_pad_name(GamepadInputProvider.BUTTONS[action])
	return ""


## Los iconos de una celda (columna 1, 2 o 3) en orden, con InputPrompts.SEPARATOR entre dos que
## hacen lo mismo; vacio si alguno no tiene icono (la celda va entonces en texto).
static func get_cell_icons(action: StringName, column: int) -> PackedStringArray:
	var icons: PackedStringArray = PackedStringArray()
	if column == 3:
		if action == ACTION_MOVE:
			icons = [InputPrompts.ICON_STICK_LEFT, InputPrompts.SEPARATOR, InputPrompts.ICON_DPAD]
		elif action == ACTION_AIM:
			icons = [InputPrompts.ICON_STICK_RIGHT]
		elif action == ACTION_MENU:
			icons = [InputPrompts.for_pad(MatchMenu.OPEN_PAD_BUTTON)]
		elif GamepadInputProvider.BUTTONS.has(action):
			icons = [InputPrompts.for_pad(GamepadInputProvider.BUTTONS[action])]
		return icons if _all_drawn(icons) else PackedStringArray()
	if column != 1 and column != 2:
		return icons
	var layout: KeyboardInputProvider.Layout = (
		KeyboardInputProvider.Layout.KB1 if column == 1 else KeyboardInputProvider.Layout.KB2
	)
	if action == ACTION_MOVE:
		var move_keys: Array[Key] = []
		for direction: StringName in KeyboardInputProvider.MOVE_ACTIONS:
			var direction_keys: Array[Key] = KeyboardInputProvider.get_action_keys(
				layout,
				direction,
			)
			if direction_keys.is_empty():
				return PackedStringArray()
			move_keys.append(direction_keys[0])
		if get_keyboard_text(action, layout) == TEXT_ARROWS:
			icons = [InputPrompts.ICON_ARROWS]
		else:
			# Como el texto: arriba, izquierda, abajo, derecha.
			for index: int in [2, 0, 3, 1]:
				icons.append(InputPrompts.for_key(move_keys[index]))
	elif action == ACTION_AIM:
		if KeyboardInputProvider.new(layout).uses_mouse():
			icons = [InputPrompts.ICON_MOUSE_MOVE]
	elif action == ACTION_MENU:
		icons = [InputPrompts.for_key(MatchMenu.OPEN_KEY)]
	elif PlayerInput.BUTTONS.has(action):
		for key: Key in KeyboardInputProvider.get_action_keys(layout, action):
			_append_choice(icons, InputPrompts.for_key(key))
		for mouse: MouseButton in KeyboardInputProvider.get_action_mouse_buttons(layout, action):
			_append_choice(icons, InputPrompts.for_mouse(mouse))
	return icons if _all_drawn(icons) else PackedStringArray()


## Nombre de una tecla tal como sale en la tabla.
static func get_key_name(key: Key) -> String:
	if KEY_NAMES.has(key):
		return KEY_NAMES[key]
	return OS.get_keycode_string(key)


static func get_mouse_name(button: MouseButton) -> String:
	if MOUSE_NAMES.has(button):
		return MOUSE_NAMES[button]
	return "Raton %d" % button


static func get_pad_name(button: JoyButton) -> String:
	if PAD_NAMES.has(button):
		return PAD_NAMES[button]
	return "Boton %d" % button


## Filas de la tabla (una por accion).
static func get_row_count() -> int:
	return ACTIONS.size()


## Texto de una celda de la tabla: fila (0 = la primera accion) y columna (0 = la accion, 1 =
## teclado 1, 2 = teclado 2, 3 = mando).
static func get_cell_text(row: int, column: int) -> String:
	return build_rows()[row][column]


## Lo que hace ese dispositivo (columna 1, 2 o 3) para una accion, buscada por su nombre en la
## tabla ("Atacar"); "" si no existe.
static func find_binding(action_label: String, column: int) -> String:
	for row: PackedStringArray in build_rows():
		if row[0] == action_label:
			return row[column]
	return ""


## Rectangulos en pantalla de todas las celdas de la tabla (cabeceras, textos e iconos) y de "Volver",
## para comprobar que nada se sale ni se pisa.
func get_text_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for cell: Control in _cells:
		rects.append(cell.get_global_rect())
	rects.append(_back_button.get_global_rect())
	return rects


## Una fila de iconos centrada en una celda; `text` (lo que dice la celda) sale al pasar el raton.
func _make_icon_cell(icons: PackedStringArray, text: String) -> Control:
	var cell: HBoxContainer = HBoxContainer.new()
	cell.name = "Keys"
	cell.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.custom_minimum_size = Vector2(KEY_WIDTH, ROW_HEIGHT)
	cell.tooltip_text = text
	cell.add_theme_constant_override("separation", ICON_GAP)
	for icon: String in icons:
		if icon == InputPrompts.SEPARATOR:
			var separator: Label = UiTheme.make_label(InputPrompts.SEPARATOR)
			separator.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			cell.add_child(separator)
			continue
		var picture: TextureRect = TextureRect.new()
		picture.name = "Icon"
		picture.texture = InputPrompts.get_texture(icon)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2.ONE * ICON_SIZE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(picture)
	return cell


## Anade un icono a la lista, con el separador delante si no es el primero.
static func _append_choice(icons: PackedStringArray, icon: String) -> void:
	if not icons.is_empty():
		icons.append(InputPrompts.SEPARATOR)
	icons.append(icon)


## Verdadero si la lista tiene algo y todo se puede pintar (iconos que existen y separadores).
static func _all_drawn(icons: PackedStringArray) -> bool:
	if icons.is_empty():
		return false
	for icon: String in icons:
		if icon != InputPrompts.SEPARATOR and not InputPrompts.has_icon(icon):
			return false
	return true


## Las cuatro teclas de mover (izquierda, derecha, arriba, abajo), como se dicen: "W A S D" (arriba,
## izquierda, abajo, derecha: como estan en el teclado) o "Flechas".
static func _describe_move_keys(keys: Array[Key]) -> String:
	if keys.size() != 4:
		return ""
	var arrows: bool = true
	for key: Key in keys:
		arrows = arrows and ARROW_KEYS.has(key)
	if arrows:
		return TEXT_ARROWS
	return " ".join(
		PackedStringArray(
			[
				get_key_name(keys[2]),
				get_key_name(keys[0]),
				get_key_name(keys[3]),
				get_key_name(keys[1]),
			]
		)
	)


## Oculta a las hermanas que esten a la vista (lo que esta pantalla tapa) y las recuerda.
func _cover_siblings() -> void:
	var parent: Node = get_parent()
	if parent == null or not _covered.is_empty():
		return
	for child: Node in parent.get_children():
		var sibling: Control = child as Control
		if sibling != null and sibling != self and sibling.visible:
			sibling.visible = false
			_covered.append(sibling)


func _uncover_siblings() -> void:
	for sibling: Control in _covered:
		if is_instance_valid(sibling):
			sibling.visible = true
	_covered.clear()


func _leave() -> void:
	if not visible:
		return
	dismiss()
	closed.emit()
