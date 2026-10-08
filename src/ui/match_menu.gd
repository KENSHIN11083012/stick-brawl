class_name MatchMenu
extends Control
## Menu de la partida en marcha (interfaz de depuracion, como las demas pantallas). Es de este
## proceso y de nadie mas: se abre encima del juego con Esc o con Start de cualquier mando mientras
## `available` esta activo (lo activa Main durante la cuenta atras, la ronda y el fin de ronda), y la
## partida sigue: no hay pausa, ni en red ni en este PC. Quien lo abre (Main) deja sin entrada a los
## jugadores de este proceso mientras esta abierto.
##   Seguir                cierra el menu
##   Opciones              la pantalla de opciones, encima; al cerrarla se vuelve aqui
##   Salir al lobby        (anfitrion o partida en este PC) termina la partida para todos
##   Salir de la partida   (cliente, en vez de la anterior) deja la sesion y vuelve al menu principal
## Las dos salidas piden confirmar una vez ("No, seguir jugando" lleva el foco). Este nodo solo
## avisa (leave_confirmed): lo que pasa despues lo hace Main.
## Con el foco de Godot: flechas o cruceta para moverse, Enter, Espacio o A para elegir. Esc, B o
## Start cierran el menu; en la confirmacion, Esc y B vuelven a la lista. Mientras esta abierto,
## siempre hay una entrada con el foco.

## El menu se abrio.
signal opened
## El menu se cerro (lo cerro el jugador, o dejo de estar disponible).
signal closed
## El jugador confirmo la salida. El menu ya esta cerrado.
signal leave_confirmed

enum View {
	LIST,
	CONFIRM,
	OPTIONS,
}

const TITLE: String = "MENU"
const NOTE: String = "La partida sigue: aqui no hay pausa"
const TEXT_RESUME: String = "Seguir"
const TEXT_OPTIONS: String = "Opciones"
const TEXT_LEAVE_HOST: String = "Salir al lobby"
const TEXT_LEAVE_CLIENT: String = "Salir de la partida"
const CONFIRM_TITLE: String = "SALIR"
const CONFIRM_HOST: String = "La partida termina para todos\ny se vuelve al lobby."
const CONFIRM_CLIENT: String = "Dejas la partida y vuelves\nal menu principal."
const TEXT_CONFIRM_NO: String = "No, seguir jugando"
const TEXT_CONFIRM_YES: String = "Si, salir"
const HINT: String = "Flechas o cruceta: moverse     Enter o A: elegir\nEsc, B o Start: cerrar"
const HINT_CONFIRM: String = "Flechas o cruceta: moverse     Enter o A: elegir\nEsc o B: volver     Start: cerrar"
const VIEW_NAMES: PackedStringArray = ["LIST", "CONFIRM", "OPTIONS"]
const TITLE_SIZE: int = 64
const FONT_SIZE: int = 40
const NOTE_SIZE: int = 30
const HINT_SIZE: int = 26
const BUTTON_SIZE: Vector2 = Vector2(560.0, 84.0)
const PANEL_MARGIN: int = 48
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const COLOR_NOTE: Color = Color(1.0, 0.72, 0.3)
const COLOR_DIM: Color = Color(0.0, 0.0, 0.0, 0.6)
const COLOR_PANEL: Color = Color(0.09, 0.1, 0.14, 0.97)
const COLOR_PANEL_BORDER: Color = Color(0.4, 0.42, 0.48)

## Se puede abrir (hay partida en marcha). Al apagarlo con el menu abierto, se cierra.
var available: bool = false:
	set = set_available

var _view: View = View.LIST
var _panel: PanelContainer = null
var _list_box: VBoxContainer = null
var _confirm_box: VBoxContainer = null
var _confirm_text: Label = null
var _resume_button: Button = null
var _options_button: Button = null
var _leave_button: Button = null
var _no_button: Button = null
var _yes_button: Button = null
var _options: Options = null
## Entrada que tenia el foco la ultima vez: si el foco se pierde, vuelve a ella.
var _last_focus: Button = null


func _init() -> void:
	name = "MatchMenu"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Con el menu abierto, los clics no llegan a lo que haya debajo.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.name = "Dim"
	dim.color = COLOR_DIM
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = COLOR_PANEL
	style.border_color = COLOR_PANEL_BORDER
	style.set_border_width_all(2)
	style.set_content_margin_all(PANEL_MARGIN)
	_panel.add_theme_stylebox_override("panel", style)
	center.add_child(_panel)
	var stack: VBoxContainer = VBoxContainer.new()
	_panel.add_child(stack)

	_list_box = _make_box("List")
	stack.add_child(_list_box)
	_list_box.add_child(_make_label(TITLE, TITLE_SIZE, COLOR_TEXT))
	_list_box.add_child(_make_label(NOTE, NOTE_SIZE, COLOR_NOTE))
	_resume_button = _make_button(TEXT_RESUME, "Resume")
	_options_button = _make_button(TEXT_OPTIONS, "Options")
	_leave_button = _make_button(TEXT_LEAVE_HOST, "Leave")
	for button: Button in [_resume_button, _options_button, _leave_button]:
		_list_box.add_child(button)
	_list_box.add_child(_make_label(HINT, HINT_SIZE, COLOR_TEXT.darkened(0.3)))

	_confirm_box = _make_box("Confirm")
	stack.add_child(_confirm_box)
	_confirm_box.add_child(_make_label(CONFIRM_TITLE, TITLE_SIZE, COLOR_TEXT))
	_confirm_text = _make_label(CONFIRM_HOST, NOTE_SIZE, COLOR_NOTE)
	_confirm_box.add_child(_confirm_text)
	_no_button = _make_button(TEXT_CONFIRM_NO, "No")
	_yes_button = _make_button(TEXT_CONFIRM_YES, "Yes")
	_confirm_box.add_child(_no_button)
	_confirm_box.add_child(_yes_button)
	_confirm_box.add_child(_make_label(HINT_CONFIRM, HINT_SIZE, COLOR_TEXT.darkened(0.3)))

	_resume_button.pressed.connect(close)
	_options_button.pressed.connect(_on_options)
	_leave_button.pressed.connect(_on_leave)
	_no_button.pressed.connect(_on_confirm_no)
	_yes_button.pressed.connect(_on_confirm_yes)
	for button: Button in _get_all_buttons():
		button.focus_entered.connect(_on_button_focused.bind(button))
	# Las opciones tapan la pantalla entera mientras estan abiertas (traen su propio fondo).
	_options = Options.new()
	_options.visible = false
	add_child(_options)
	_options.closed.connect(_on_options_closed)
	_last_focus = _resume_button
	_show_view(View.LIST)


func _ready() -> void:
	_link_focus([_resume_button, _options_button, _leave_button])
	_link_focus([_no_button, _yes_button])


func _process(_delta: float) -> void:
	if not visible or _view == View.OPTIONS:
		# Con las opciones abiertas, del foco se ocupan ellas.
		return
	_leave_button.text = get_leave_text()
	# El foco no se puede quedar fuera del menu (un clic en otro sitio, una ventana que vuelve).
	if get_focused_text().is_empty():
		_grab(_last_focus)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if not visible:
		if available and (_is_escape_key(event) or _is_start_button(event)):
			get_viewport().set_input_as_handled()
			open()
		return
	# Abierto. Con las opciones a la vista, Esc y B los atiende antes la pantalla de opciones (vuelve
	# a la lista); Start cierra el menu entero desde cualquier parte.
	if _is_start_button(event):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _view == View.CONFIRM:
			_show_view(View.LIST)
			_grab(_leave_button)
		else:
			close()


## Abre el menu con el foco en "Seguir". No hace nada si no esta disponible o ya esta abierto.
func open() -> void:
	if visible or not available:
		return
	_leave_button.text = get_leave_text()
	visible = true
	_show_view(View.LIST)
	_grab(_resume_button)
	opened.emit()


## Cierra el menu (y las opciones, guardandolas, si estaban abiertas). Cerrado, no hace nada.
func close() -> void:
	if not visible:
		return
	_options.dismiss()
	visible = false
	_show_view(View.LIST)
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()
	closed.emit()


func is_open() -> bool:
	return visible


func set_available(value: bool) -> void:
	available = value
	if not available:
		close()


## Que se ve ahora: "LIST", "CONFIRM" u "OPTIONS" (para pruebas).
func get_view_name() -> String:
	return VIEW_NAMES[int(_view)]


## Texto de la salida que toca en este proceso: al lobby si decide el (anfitrion o partida en este
## PC), de la partida si es un cliente.
func get_leave_text() -> String:
	return TEXT_LEAVE_HOST if NetManager.is_host() else TEXT_LEAVE_CLIENT


## Textos de las entradas que se ven ahora, en orden (para pruebas). Con las opciones abiertas, vacio.
func get_entry_texts() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for button: Button in _get_view_buttons():
		texts.append(button.text)
	return texts


## Texto de la entrada que tiene el foco, o "" si no lo tiene ninguna de las que se ven.
func get_focused_text() -> String:
	for button: Button in _get_view_buttons():
		if button.has_focus():
			return button.text
	return ""


## Cuantas entradas tienen el foco: las del menu o, con las opciones abiertas, sus filas. Con el
## menu abierto debe ser siempre 1 (para pruebas).
func get_focused_count() -> int:
	if _view == View.OPTIONS:
		return _options.get_focused_row_count()
	var count: int = 0
	for button: Button in _get_view_buttons():
		if button.has_focus():
			count += 1
	return count


## Pantalla de opciones (hija del menu; a la vista solo mientras esta abierta).
func get_options() -> Options:
	return _options


## Rectangulo en pantalla del recuadro del menu (para comprobar que cabe).
func get_panel_rect() -> Rect2:
	return _panel.get_global_rect()


func _show_view(view: View) -> void:
	_view = view
	_list_box.visible = view == View.LIST
	_confirm_box.visible = view == View.CONFIRM
	_panel.visible = view != View.OPTIONS


func _get_view_buttons() -> Array[Button]:
	match _view:
		View.LIST:
			return [_resume_button, _options_button, _leave_button]
		View.CONFIRM:
			return [_no_button, _yes_button]
	return []


func _get_all_buttons() -> Array[Button]:
	return [_resume_button, _options_button, _leave_button, _no_button, _yes_button]


func _grab(button: Button) -> void:
	_last_focus = button
	if is_inside_tree() and button.is_visible_in_tree():
		button.grab_focus()


## Arriba y abajo recorren esas entradas dando la vuelta; izquierda y derecha no mueven el foco.
func _link_focus(buttons: Array[Button]) -> void:
	for index: int in buttons.size():
		var button: Button = buttons[index]
		var above: Button = buttons[(index + buttons.size() - 1) % buttons.size()]
		var below: Button = buttons[(index + 1) % buttons.size()]
		button.focus_neighbor_top = button.get_path_to(above)
		button.focus_neighbor_bottom = button.get_path_to(below)
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)
		button.focus_previous = button.get_path_to(above)
		button.focus_next = button.get_path_to(below)


func _make_box(node_name: String) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = node_name
	box.add_theme_constant_override("separation", 18)
	return box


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
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	return button


func _is_escape_key(event: InputEvent) -> bool:
	var key_event: InputEventKey = event as InputEventKey
	return key_event != null and key_event.physical_keycode == KEY_ESCAPE


func _is_start_button(event: InputEvent) -> bool:
	var button_event: InputEventJoypadButton = event as InputEventJoypadButton
	return button_event != null and button_event.button_index == JOY_BUTTON_START


## Las opciones tapan el menu: mientras estan abiertas, sus entradas no reciben el foco.
func _on_options() -> void:
	_show_view(View.OPTIONS)
	_options.open()


func _on_options_closed() -> void:
	if not visible:
		return
	_show_view(View.LIST)
	_grab(_options_button)


func _on_leave() -> void:
	_confirm_text.text = CONFIRM_HOST if NetManager.is_host() else CONFIRM_CLIENT
	_show_view(View.CONFIRM)
	_grab(_no_button)


func _on_confirm_no() -> void:
	_show_view(View.LIST)
	_grab(_leave_button)


func _on_confirm_yes() -> void:
	close()
	leave_confirmed.emit()


func _on_button_focused(button: Button) -> void:
	_last_focus = button
