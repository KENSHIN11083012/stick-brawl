class_name JoinOverlay
extends Control
## Recuadro para unirse a una partida por IP, con el aspecto de los menus (encima de la sala
## oscurecida). Se abre desde la sala online (la caja "UNIRSE POR IP") y es de este proceso: mientras
## esta abierto, los jugadores de este PC no reciben entrada (lo reparte ArenaLobby).
## Dos campos, direccion y puerto, que se escriben con el teclado:
##   Enter (en cualquiera de los dos campos) o "Unirse"   confirma: senal `confirmed`
##   Esc o "Cancelar"                                      cierra sin hacer nada: senal `cancelled`
##   Tab, arriba y abajo                                   pasan de un campo a otro y a los botones
## Una direccion vacia o un puerto que no es un numero de puerto no se aceptan: se dice por que y el
## recuadro sigue abierto. Con mando no se puede escribir (hace falta teclado).

## Se confirmo: a donde unirse. El recuadro ya esta cerrado.
signal confirmed(address: String, port: int)
## Se cerro sin unirse.
signal cancelled

const TITLE: String = "UNIRSE POR IP"
const TEXT_ADDRESS: String = "Direccion"
const TEXT_PORT: String = "Puerto"
const TEXT_JOIN: String = "Unirse"
const TEXT_CANCEL: String = "Cancelar"
const TEXT_BAD_ADDRESS: String = "Escribe la direccion del anfitrion."
const TEXT_BAD_PORT: String = "El puerto es un numero entre 1 y 65535."
const HINT: String = "Escribe la IP del anfitrion     Enter: unirse     Esc: cancelar"
const FIELD_SIZE: Vector2 = Vector2(520.0, 72.0)
const PORT_SIZE: Vector2 = Vector2(240.0, 72.0)
const BUTTON_SIZE: Vector2 = Vector2(380.0, 84.0)
const MAX_PORT: int = 65535

var _address_edit: LineEdit = null
var _port_edit: LineEdit = null
var _join_button: Button = null
var _cancel_button: Button = null
var _note: Label = null


func _init() -> void:
	name = "JoinOverlay"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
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
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "Panel"
	panel.theme_type_variation = UiTheme.TYPE_PANEL_CLEAR
	center.add_child(panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	column.add_child(UiTheme.make_heading(TITLE))
	var fields: HBoxContainer = HBoxContainer.new()
	fields.alignment = BoxContainer.ALIGNMENT_CENTER
	fields.add_theme_constant_override("separation", 24)
	column.add_child(fields)
	_address_edit = _make_edit("Address", TEXT_ADDRESS, FIELD_SIZE)
	_port_edit = _make_edit("Port", TEXT_PORT, PORT_SIZE)
	_port_edit.max_length = 5
	fields.add_child(_address_edit)
	fields.add_child(_port_edit)
	_note = UiTheme.make_label("", UiTheme.TYPE_NOTE)
	column.add_child(_note)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	column.add_child(buttons)
	_join_button = _make_button(TEXT_JOIN, "Join")
	_cancel_button = _make_button(TEXT_CANCEL, "Cancel")
	buttons.add_child(_join_button)
	buttons.add_child(_cancel_button)
	column.add_child(UiTheme.make_hint(HINT))
	_address_edit.text_submitted.connect(_on_submitted)
	_port_edit.text_submitted.connect(_on_submitted)
	_join_button.pressed.connect(_confirm)
	_cancel_button.pressed.connect(cancel)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()


## Abre el recuadro con esa direccion y ese puerto ya escritos y el cursor en la direccion (con
## todo su texto elegido: escribir lo sustituye).
func open(address: String, port: int) -> void:
	_address_edit.text = address
	_port_edit.text = str(port)
	_note.text = ""
	visible = true
	_address_edit.grab_focus()
	_address_edit.select_all()
	_address_edit.caret_column = address.length()


func is_open() -> bool:
	return visible


## Cierra sin unirse. Cerrado, no hace nada.
func cancel() -> void:
	if not visible:
		return
	_close()
	cancelled.emit()


func get_address() -> String:
	return _address_edit.text.strip_edges()


## Puerto escrito, o 0 si no es un numero de puerto.
func get_port() -> int:
	var text: String = _port_edit.text.strip_edges()
	if not text.is_valid_int():
		return 0
	var port: int = text.to_int()
	return port if port >= 1 and port <= MAX_PORT else 0


## Lo que dice el aviso del recuadro ("" si no hay).
func get_note() -> String:
	return _note.text


## Nombre del control que tiene el foco ("Address", "Port", "Join", "Cancel"), o "" (pruebas).
func get_focused_name() -> String:
	for control: Control in [_address_edit, _port_edit, _join_button, _cancel_button]:
		if control.has_focus():
			return String(control.name)
	return ""


## Pasa el foco al campo del puerto, con todo su texto elegido.
func focus_port() -> void:
	_port_edit.grab_focus()
	_port_edit.select_all()


func _confirm() -> void:
	var address: String = get_address()
	var port: int = get_port()
	if address.is_empty():
		_note.text = TEXT_BAD_ADDRESS
		_address_edit.grab_focus()
		return
	if port == 0:
		_note.text = TEXT_BAD_PORT
		focus_port()
		return
	_close()
	confirmed.emit(address, port)


func _close() -> void:
	visible = false
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()


func _make_edit(node_name: String, placeholder: String, field_size: Vector2) -> LineEdit:
	var edit: LineEdit = LineEdit.new()
	edit.name = node_name
	edit.placeholder_text = placeholder
	edit.custom_minimum_size = field_size
	edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	edit.select_all_on_focus = true
	edit.context_menu_enabled = false
	return edit


func _make_button(text: String, node_name: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	return button


func _on_submitted(_text: String) -> void:
	_confirm()
