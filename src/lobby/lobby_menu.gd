class_name LobbyMenu
extends Control
## Menu del vestibulo jugable: el mismo aspecto que el menu de la partida (MatchMenu), encima de la
## sala oscurecida. Es de este proceso y no para nada. Se abre con Esc o con Start de un mando que
## ya maneja a un jugador (Start en un mando libre es unirse) mientras `available` esta activo.
##   Seguir                 cierra el menu
##   Opciones               la pantalla de opciones (y de ahi, Controles); al cerrarla se vuelve aqui
##   Creditos               la pantalla de creditos (CreditsScreen); al cerrarla se vuelve aqui
##   Salir de la sala       saca de la sala al jugador de quien abrio el menu (con Esc, el del
##                          teclado 1 o, si no esta, el del teclado 2). Solo si tiene jugador
##   Cerrar la partida      (anfitrion de una partida en red) la cierra para todos
##   Salir de la partida    (cliente) deja la partida y vuelve a su sala
##   Salir del juego        cierra el juego
## Las tres ultimas piden confirmar una vez ("No" lleva el foco). Este nodo solo avisa con senales:
## lo que pasa despues lo hace ArenaLobby.
## Con el foco de Godot: flechas o cruceta para moverse, Enter, Espacio o A para elegir. Esc, B o
## Start cierran el menu; en la confirmacion, Esc y B vuelven a la lista. Mientras esta abierto,
## siempre hay exactamente una entrada con el foco.

## El menu se abrio o se cerro.
signal opened
signal closed
## "Salir de la sala": que dispositivo abrio el menu.
signal leave_room_pressed(kind: InputRouter.DeviceKind, device_id: int)
## Se confirmo cerrar la partida (anfitrion) o salir de ella (cliente). El menu ya esta cerrado.
signal leave_session_confirmed
## Se confirmo salir del juego. El menu ya esta cerrado.
signal quit_confirmed

enum View {
	LIST,
	CONFIRM,
	OPTIONS,
	CREDITS,
}

const TITLE: String = "MENU"
const TEXT_RESUME: String = "Seguir"
const TEXT_OPTIONS: String = "Opciones"
const TEXT_CREDITS: String = "Creditos"
const TEXT_LEAVE_ROOM: String = "Salir de la sala"
const TEXT_CLOSE_SESSION: String = "Cerrar la partida"
const TEXT_LEAVE_SESSION: String = "Salir de la partida"
const TEXT_QUIT: String = "Salir del juego"
const CONFIRM_CLOSE: String = "La partida se cierra para todos\ny cada uno vuelve a su sala."
const CONFIRM_LEAVE: String = "Dejas la partida y vuelves\na tu sala."
const CONFIRM_QUIT: String = "Se cierra el juego."
const TEXT_CONFIRM_NO: String = "No, seguir aqui"
const TEXT_CONFIRM_YES: String = "Si, salir"
const HINT: String = "Flechas o cruceta: moverse     Enter o A: elegir\nEsc, B o Start: cerrar"
const HINT_CONFIRM: String = "Flechas o cruceta: moverse     Enter o A: elegir\nEsc o B: volver     Start: cerrar"
const VIEW_NAMES: PackedStringArray = ["LIST", "CONFIRM", "OPTIONS", "CREDITS"]
const NOTE_SIZE: int = 30
const BUTTON_SIZE: Vector2 = Vector2(560.0, 84.0)
const ACTION_SESSION: StringName = &"session"
const ACTION_QUIT: StringName = &"quit"

## Se puede abrir (se esta en la sala). Al apagarlo con el menu abierto, se cierra.
var available: bool = false:
	set = set_available
## De donde sale que dispositivo maneja a alguien. Lo pone ArenaLobby.
var router: InputRouter = null

var _view: View = View.LIST
var _panel: PanelContainer = null
var _list_box: VBoxContainer = null
var _confirm_box: VBoxContainer = null
var _confirm_text: Label = null
var _resume_button: Button = null
var _options_button: Button = null
var _credits_button: Button = null
var _leave_room_button: Button = null
var _session_button: Button = null
var _quit_button: Button = null
var _no_button: Button = null
var _yes_button: Button = null
var _options: Options = null
var _credits: CreditsScreen = null
var _last_focus: Button = null
var _confirm_action: StringName = &""
var _opener_kind: InputRouter.DeviceKind = InputRouter.DeviceKind.NONE
var _opener_device: int = 0


func _init() -> void:
	name = "LobbyMenu"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Con el menu abierto, los clics no llegan a lo que haya debajo.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = MenuBlur.new()
	dim.name = "Dim"
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.theme_type_variation = UiTheme.TYPE_PANEL_CLEAR
	center.add_child(_panel)
	var stack: VBoxContainer = VBoxContainer.new()
	_panel.add_child(stack)

	_list_box = _make_box("List")
	stack.add_child(_list_box)
	_list_box.add_child(UiTheme.make_heading(TITLE))
	_resume_button = _make_button(TEXT_RESUME, "Resume")
	_options_button = _make_button(TEXT_OPTIONS, "Options")
	_credits_button = _make_button(TEXT_CREDITS, "Credits")
	_leave_room_button = _make_button(TEXT_LEAVE_ROOM, "LeaveRoom")
	_session_button = _make_button(TEXT_CLOSE_SESSION, "Session")
	_quit_button = _make_button(TEXT_QUIT, "Quit")
	for button: Button in _get_list_buttons():
		_list_box.add_child(button)
	_list_box.add_child(UiTheme.make_hint(HINT))

	_confirm_box = _make_box("Confirm")
	stack.add_child(_confirm_box)
	_confirm_box.add_child(UiTheme.make_heading(TEXT_QUIT.to_upper()))
	_confirm_text = UiTheme.make_label(CONFIRM_QUIT, UiTheme.TYPE_NOTE)
	_confirm_text.add_theme_font_size_override("font_size", NOTE_SIZE)
	_confirm_box.add_child(_confirm_text)
	_no_button = _make_button(TEXT_CONFIRM_NO, "No")
	_yes_button = _make_button(TEXT_CONFIRM_YES, "Yes")
	_confirm_box.add_child(_no_button)
	_confirm_box.add_child(_yes_button)
	_confirm_box.add_child(UiTheme.make_hint(HINT_CONFIRM))

	_resume_button.pressed.connect(close)
	_options_button.pressed.connect(_on_options)
	_credits_button.pressed.connect(_on_credits)
	_leave_room_button.pressed.connect(_on_leave_room)
	_session_button.pressed.connect(_ask.bind(ACTION_SESSION))
	_quit_button.pressed.connect(_ask.bind(ACTION_QUIT))
	_no_button.pressed.connect(_on_confirm_no)
	_yes_button.pressed.connect(_on_confirm_yes)
	var all_buttons: Array[Button] = _get_list_buttons()
	all_buttons.append(_no_button)
	all_buttons.append(_yes_button)
	for button: Button in all_buttons:
		button.focus_entered.connect(_on_button_focused.bind(button))
	# Las opciones ocupan la pantalla entera mientras estan abiertas, sobre el mismo fondo.
	_options = Options.new()
	_options.visible = false
	add_child(_options)
	_options.closed.connect(_on_options_closed)
	# Los creditos tambien ocupan la pantalla entera, sobre el mismo fondo.
	_credits = CreditsScreen.new()
	add_child(_credits)
	_credits.closed.connect(_on_credits_closed)
	_last_focus = _resume_button
	_show_view(View.LIST)


func _process(_delta: float) -> void:
	if not visible or _view == View.OPTIONS or _view == View.CREDITS:
		# Con las opciones o los creditos abiertos, del foco se ocupan ellos.
		return
	# El foco no se puede quedar fuera del menu (un clic en otro sitio, una ventana que vuelve).
	if get_focused_text().is_empty():
		_grab(_last_focus if _last_focus.is_visible_in_tree() else _get_view_buttons()[0])


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if not visible:
		if not available:
			return
		if _is_escape_key(event):
			get_viewport().set_input_as_handled()
			open(_get_keyboard_opener(), 0)
		elif _is_start_button(event) and _is_bound_pad(event.device):
			get_viewport().set_input_as_handled()
			open(InputRouter.DeviceKind.PAD, event.device)
		return
	# Abierto. Con las opciones a la vista, Esc y B los atiende antes la pantalla de opciones (vuelve
	# a la lista); Start cierra el menu entero desde cualquier parte.
	if _is_start_button(event):
		get_viewport().set_input_as_handled()
		close()
	elif event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if _view == View.CONFIRM:
			_on_confirm_no()
		else:
			close()


## Abre el menu con el foco en "Seguir". `kind` y `device_id`: quien lo abre (su jugador es el de
## "Salir de la sala"). No hace nada si no esta disponible o ya esta abierto.
func open(kind: InputRouter.DeviceKind = InputRouter.DeviceKind.NONE, device_id: int = 0) -> void:
	if visible or not available:
		return
	_opener_kind = kind
	_opener_device = device_id
	_refresh_entries()
	visible = true
	_show_view(View.LIST)
	_grab(_resume_button)
	opened.emit()


## Cierra el menu (y las opciones, guardandolas, si estaban abiertas). Cerrado, no hace nada.
func close() -> void:
	if not visible:
		return
	_options.dismiss()
	_credits.dismiss()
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
	if _view == View.CREDITS:
		return 1 if _credits.has_focus_inside() else 0
	var count: int = 0
	for button: Button in _get_view_buttons():
		if button.has_focus():
			count += 1
	return count


## Pantalla de opciones (hija del menu; a la vista solo mientras esta abierta).
func get_options() -> Options:
	return _options


## Pantalla de creditos (hija del menu; a la vista solo mientras esta abierta).
func get_credits() -> CreditsScreen:
	return _credits


## Rectangulo en pantalla del recuadro del menu (para comprobar que cabe).
func get_panel_rect() -> Rect2:
	return _panel.get_global_rect()


## Que entradas tocan ahora: "Salir de la sala" solo si quien abre tiene jugador, y la de la partida
## solo con una sesion de red (con su texto segun quien sea este proceso).
func _refresh_entries() -> void:
	_leave_room_button.visible = _opener_has_player()
	_session_button.visible = NetManager.mode != NetManager.Mode.OFFLINE
	_session_button.text = (
		TEXT_CLOSE_SESSION if NetManager.mode == NetManager.Mode.HOSTING else TEXT_LEAVE_SESSION
	)
	_link_focus(_get_view_buttons())
	_link_focus([_no_button, _yes_button])


func _opener_has_player() -> bool:
	if router == null or _opener_kind == InputRouter.DeviceKind.NONE:
		return false
	var local_index: int = router.find_device(_opener_kind, _opener_device)
	if local_index == InputRouter.NO_INDEX:
		return false
	var player_id: int = PlayerRegistry.find_player(NetManager.get_local_peer_id(), local_index)
	return player_id != PlayerRegistry.NO_PLAYER


## Esc es de todo el teclado: cuenta como del teclado 1 si tiene jugador y, si no, del 2.
func _get_keyboard_opener() -> InputRouter.DeviceKind:
	if router == null:
		return InputRouter.DeviceKind.NONE
	if router.find_device(InputRouter.DeviceKind.KB1) != InputRouter.NO_INDEX:
		return InputRouter.DeviceKind.KB1
	if router.find_device(InputRouter.DeviceKind.KB2) != InputRouter.NO_INDEX:
		return InputRouter.DeviceKind.KB2
	return InputRouter.DeviceKind.NONE


func _is_bound_pad(device: int) -> bool:
	return (
		router != null
		and router.find_device(InputRouter.DeviceKind.PAD, device) != InputRouter.NO_INDEX
	)


func _show_view(view: View) -> void:
	_view = view
	_list_box.visible = view == View.LIST
	_confirm_box.visible = view == View.CONFIRM
	_panel.visible = view != View.OPTIONS and view != View.CREDITS


func _get_list_buttons() -> Array[Button]:
	return [
		_resume_button,
		_options_button,
		_credits_button,
		_leave_room_button,
		_session_button,
		_quit_button,
	]


## Las entradas que se ven ahora, en orden.
func _get_view_buttons() -> Array[Button]:
	var buttons: Array[Button] = []
	match _view:
		View.LIST:
			for button: Button in _get_list_buttons():
				if button.visible:
					buttons.append(button)
		View.CONFIRM:
			buttons = [_no_button, _yes_button]
	return buttons


func _grab(button: Button) -> void:
	_last_focus = button
	if is_inside_tree() and button.is_visible_in_tree():
		button.grab_focus()


## Arriba y abajo recorren esas entradas dando la vuelta; izquierda y derecha no mueven el foco.
func _link_focus(buttons: Array[Button]) -> void:
	if not is_inside_tree():
		return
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


func _make_button(text: String, node_name: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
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


## Los creditos tapan el menu, como las opciones.
func _on_credits() -> void:
	_show_view(View.CREDITS)
	_credits.open()


func _on_credits_closed() -> void:
	if not visible:
		return
	_show_view(View.LIST)
	_grab(_credits_button)


func _on_leave_room() -> void:
	var kind: InputRouter.DeviceKind = _opener_kind
	var device_id: int = _opener_device
	close()
	leave_room_pressed.emit(kind, device_id)


## Pide confirmar una salida (ACTION_*).
func _ask(action: StringName) -> void:
	_confirm_action = action
	if action == ACTION_QUIT:
		_confirm_text.text = CONFIRM_QUIT
	elif NetManager.mode == NetManager.Mode.HOSTING:
		_confirm_text.text = CONFIRM_CLOSE
	else:
		_confirm_text.text = CONFIRM_LEAVE
	_show_view(View.CONFIRM)
	_grab(_no_button)


func _on_confirm_no() -> void:
	var back_to: Button = _quit_button if _confirm_action == ACTION_QUIT else _session_button
	_show_view(View.LIST)
	_grab(back_to)


func _on_confirm_yes() -> void:
	var action: StringName = _confirm_action
	close()
	if action == ACTION_QUIT:
		quit_confirmed.emit()
	else:
		leave_session_confirmed.emit()


func _on_button_focused(button: Button) -> void:
	_last_focus = button
