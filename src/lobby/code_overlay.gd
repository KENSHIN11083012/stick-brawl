class_name CodeOverlay
extends Control
## Recuadro para jugar por internet (Epic Online Services, sub-fase 11c), con el aspecto de los menus. Se abre
## desde la sala online (la caja "INTERNET") y es de este proceso: mientras esta abierto, los jugadores de
## este PC no reciben entrada (lo reparte ArenaLobby).
##   "Crear partida"                  crea una partida por internet: senal `host_requested`
##   codigo + Enter o "Unirse"        se une a la partida de ese codigo: senal `join_requested`
##   Esc o "Cancelar"                 cierra sin hacer nada: senal `cancelled`
## Un codigo que no es valido (EosRoom.normalize_code) no se acepta: se dice por que y el recuadro sigue
## abierto. Con mando no se puede escribir el codigo (hace falta teclado); crear si.

## Se pidio crear una partida por internet. El recuadro ya esta cerrado.
signal host_requested
## Se pidio unirse a la partida de ese codigo (ya limpio). El recuadro ya esta cerrado.
signal join_requested(code: String)
## Se cerro sin hacer nada.
signal cancelled

const TITLE: String = "JUGAR POR INTERNET"
const TEXT_CODE: String = "Codigo"
const TEXT_HOST: String = "Crear partida"
const TEXT_JOIN: String = "Unirse"
const TEXT_CANCEL: String = "Cancelar"
const TEXT_BAD_CODE: String = "El codigo son 6 letras y numeros (lo ve quien crea la partida)."
const HINT: String = "Crea una partida o escribe el codigo de un amigo     Enter: unirse     Esc: cancelar"
const FIELD_SIZE: Vector2 = Vector2(420.0, 72.0)
const BUTTON_SIZE: Vector2 = Vector2(330.0, 84.0)

var _code_edit: LineEdit = null
var _host_button: Button = null
var _join_button: Button = null
var _cancel_button: Button = null
var _note: Label = null


func _init() -> void:
	name = "CodeOverlay"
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
	column.add_child(fields)
	_code_edit = LineEdit.new()
	_code_edit.name = "Code"
	_code_edit.placeholder_text = TEXT_CODE
	_code_edit.custom_minimum_size = FIELD_SIZE
	_code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_edit.select_all_on_focus = true
	_code_edit.context_menu_enabled = false
	_code_edit.max_length = 12
	fields.add_child(_code_edit)
	_note = UiTheme.make_label("", UiTheme.TYPE_NOTE)
	column.add_child(_note)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	column.add_child(buttons)
	_host_button = _make_button(TEXT_HOST, "Host")
	_join_button = _make_button(TEXT_JOIN, "Join")
	_cancel_button = _make_button(TEXT_CANCEL, "Cancel")
	buttons.add_child(_host_button)
	buttons.add_child(_join_button)
	buttons.add_child(_cancel_button)
	column.add_child(UiTheme.make_hint(HINT))
	_code_edit.text_submitted.connect(_on_submitted)
	_host_button.pressed.connect(_request_host)
	_join_button.pressed.connect(_confirm_join)
	_cancel_button.pressed.connect(cancel)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()


## Abre el recuadro con el campo del codigo vacio y el foco en "Crear partida" (con mando se puede crear; para
## unirse hace falta escribir, y al hacer clic en el campo el foco pasa a el).
func open() -> void:
	_code_edit.text = ""
	_note.text = ""
	visible = true
	_host_button.grab_focus()


func is_open() -> bool:
	return visible


## Cierra sin hacer nada. Cerrado, no hace nada.
func cancel() -> void:
	if not visible:
		return
	_close()
	cancelled.emit()


func get_code_text() -> String:
	return _code_edit.text


## Escribe ese texto en el campo del codigo (pruebas).
func set_code_text(text: String) -> void:
	_code_edit.text = text


## Lo que dice el aviso del recuadro ("" si no hay).
func get_note() -> String:
	return _note.text


## Pide unirse con lo escrito, como Enter o el boton (pruebas).
func confirm_join() -> void:
	_confirm_join()


## Pide crear, como el boton (pruebas).
func request_host() -> void:
	_request_host()


func _request_host() -> void:
	_close()
	host_requested.emit()


func _confirm_join() -> void:
	var code: String = EosRoom.normalize_code(_code_edit.text)
	if code.is_empty():
		_note.text = TEXT_BAD_CODE
		_code_edit.grab_focus()
		return
	_close()
	join_requested.emit(code)


func _close() -> void:
	visible = false
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()


func _make_button(text: String, node_name: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	return button


func _on_submitted(_text: String) -> void:
	_confirm_join()
