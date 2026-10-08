class_name MainMenu
extends Control
## Menu principal (interfaz de depuracion: el acabado llega en la Fase 9). Cinco opciones, con el
## foco de Godot: flechas o cruceta para moverse y Enter, Espacio o A para elegir. Solo avisa de lo
## que se elige; quien abre la sesion es Main. Si la sesion anterior termino sin que el jugador lo
## pidiera, muestra el motivo. "Opciones" abre la pantalla de opciones encima del menu (es hija
## suya) y, al cerrarla, el foco vuelve a esa opcion.

signal play_local_pressed
signal host_pressed(port: int)
signal join_pressed(address: String, port: int)
signal quit_pressed

const TITLE: String = "STICK BRAWL"
const HINT: String = "Flechas o cruceta: moverse     Enter, Espacio o A: elegir     Tab: pasar a la IP y al puerto"
const TITLE_SIZE: int = 96
const FONT_SIZE: int = 40
const HINT_SIZE: int = 26
const BUTTON_SIZE: Vector2 = Vector2(520.0, 84.0)
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const COLOR_REASON: Color = Color(1.0, 0.72, 0.3)
const COLOR_BACKGROUND: Color = Color(0.07, 0.08, 0.11)

var _reason_label: Label = null
var _play_button: Button = null
var _host_button: Button = null
var _join_button: Button = null
var _options_button: Button = null
var _quit_button: Button = null
var _address_edit: LineEdit = null
var _port_edit: LineEdit = null
var _content: CenterContainer = null
var _options: Options = null


func _init() -> void:
	name = "MainMenu"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.color = COLOR_BACKGROUND
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_content = center
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)

	column.add_child(_make_label(TITLE, TITLE_SIZE, COLOR_TEXT))
	_reason_label = _make_label("", FONT_SIZE - 8, COLOR_REASON)
	_reason_label.name = "Reason"
	_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason_label.custom_minimum_size = Vector2(1500.0, 60.0)
	column.add_child(_reason_label)

	_play_button = _make_button("Jugar en este PC", "Play")
	_host_button = _make_button("Crear partida", "Host")
	_join_button = _make_button("Unirse por IP", "Join")
	_options_button = _make_button("Opciones", "Options")
	_quit_button = _make_button("Salir", "Quit")
	_address_edit = _make_edit("Address", "127.0.0.1", 330.0)
	_port_edit = _make_edit("Port", str(Protocol.DEFAULT_PORT), 190.0)
	column.add_child(_centered(_play_button))
	column.add_child(_centered(_host_button))
	var join_row: HBoxContainer = HBoxContainer.new()
	join_row.alignment = BoxContainer.ALIGNMENT_CENTER
	join_row.add_theme_constant_override("separation", 18)
	join_row.add_child(_join_button)
	join_row.add_child(_make_label("IP", FONT_SIZE, COLOR_TEXT))
	join_row.add_child(_address_edit)
	join_row.add_child(_make_label("Puerto", FONT_SIZE, COLOR_TEXT))
	join_row.add_child(_port_edit)
	column.add_child(join_row)
	column.add_child(_centered(_options_button))
	column.add_child(_centered(_quit_button))
	column.add_child(_make_label(HINT, HINT_SIZE, COLOR_TEXT.darkened(0.3)))

	_play_button.pressed.connect(_on_play)
	_host_button.pressed.connect(_on_host)
	_join_button.pressed.connect(_on_join)
	_options_button.pressed.connect(_on_options)
	_quit_button.pressed.connect(_on_quit)
	_address_edit.text_submitted.connect(_on_text_submitted)
	_port_edit.text_submitted.connect(_on_text_submitted)
	_options = Options.new()
	_options.visible = false
	add_child(_options)
	_options.closed.connect(_on_options_closed)


func _ready() -> void:
	# Arriba y abajo recorren solo los cinco botones; a los campos se llega con derecha o con Tab.
	var buttons: Array[Button] = _get_buttons()
	for index: int in buttons.size():
		var above: Button = buttons[(index + buttons.size() - 1) % buttons.size()]
		var below: Button = buttons[(index + 1) % buttons.size()]
		buttons[index].focus_neighbor_top = buttons[index].get_path_to(above)
		buttons[index].focus_neighbor_bottom = buttons[index].get_path_to(below)
		buttons[index].focus_neighbor_left = buttons[index].get_path_to(buttons[index])
		buttons[index].focus_neighbor_right = buttons[index].get_path_to(buttons[index])
	_join_button.focus_neighbor_right = _join_button.get_path_to(_address_edit)
	for edit: LineEdit in [_address_edit, _port_edit]:
		edit.focus_neighbor_top = edit.get_path_to(_host_button)
		edit.focus_neighbor_bottom = edit.get_path_to(_options_button)
	_address_edit.focus_neighbor_left = _address_edit.get_path_to(_join_button)
	_address_edit.focus_neighbor_right = _address_edit.get_path_to(_port_edit)
	_port_edit.focus_neighbor_left = _port_edit.get_path_to(_address_edit)
	_port_edit.focus_neighbor_right = _port_edit.get_path_to(_port_edit)


## Muestra el menu con el foco en la primera opcion. `reason`: por que termino la sesion anterior
## ("" si no hay nada que contar).
func open(reason: String = "") -> void:
	_reason_label.text = reason
	_options.dismiss()
	_content.visible = true
	visible = true
	_play_button.grab_focus()


func close() -> void:
	_options.dismiss()
	_content.visible = true
	visible = false
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()


## Direccion y puerto que apareceran en los campos (los de la linea de comandos, si los hay).
func set_target(address: String, port: int) -> void:
	_address_edit.text = address
	_port_edit.text = str(port)


func get_reason() -> String:
	return _reason_label.text


func get_address() -> String:
	var text: String = _address_edit.text.strip_edges()
	return text if not text.is_empty() else "127.0.0.1"


## Puerto escrito en el campo; si no es un puerto valido, el de por defecto.
func get_port() -> int:
	var text: String = _port_edit.text.strip_edges()
	if text.is_valid_int() and text.to_int() > 0 and text.to_int() < 65536:
		return text.to_int()
	return Protocol.DEFAULT_PORT


## Texto de la opcion que tiene el foco, o "" si no lo tiene ninguna (para pruebas).
func get_focused_text() -> String:
	for button: Button in _get_buttons():
		if button.has_focus():
			return button.text
	return ""


## Pantalla de opciones (hija del menu; a la vista solo mientras esta abierta).
func get_options() -> Options:
	return _options


func _get_buttons() -> Array[Button]:
	return [_play_button, _host_button, _join_button, _options_button, _quit_button]


func _make_label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String, node_name: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	return button


func _make_edit(node_name: String, text: String, width: float) -> LineEdit:
	var edit: LineEdit = LineEdit.new()
	edit.name = node_name
	edit.text = text
	edit.custom_minimum_size = Vector2(width, BUTTON_SIZE.y)
	edit.add_theme_font_size_override("font_size", FONT_SIZE)
	edit.select_all_on_focus = true
	return edit


func _centered(control: Control) -> Control:
	control.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return control


func _on_play() -> void:
	play_local_pressed.emit()


func _on_host() -> void:
	host_pressed.emit(get_port())


func _on_join() -> void:
	join_pressed.emit(get_address(), get_port())


## Las opciones tapan el menu: mientras estan abiertas, las opciones del menu no reciben el foco.
func _on_options() -> void:
	_content.visible = false
	_options.open()


func _on_options_closed() -> void:
	_content.visible = true
	_options_button.grab_focus()


func _on_quit() -> void:
	quit_pressed.emit()


## Enter en la IP o en el puerto = unirse.
func _on_text_submitted(_text: String) -> void:
	_on_join()
