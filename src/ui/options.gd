class_name Options
extends Control
## Pantalla de opciones (interfaz de depuracion, como el menu y el lobby: el acabado llega en la
## Fase 9). Una fila por ajuste de Settings y una ultima fila "Volver". Todo con el foco de Godot:
##   arriba / abajo (flechas o cruceta)       cambiar de fila
##   izquierda / derecha                      bajar o subir un porcentaje; alternar un interruptor
##   Enter, Espacio o A                       alternar un interruptor; en "Volver", salir
##   Esc o B                                  salir
##   raton                                    clic izquierdo sube o alterna, clic derecho baja
## Cada cambio se aplica en el acto (Settings.set_value) y se guarda al salir de la pantalla.
## Mientras esta abierta, siempre hay una fila con el foco.

## Se cerro la pantalla (los ajustes ya estan guardados).
signal closed
## El jugador cambio un ajuste desde esta pantalla.
signal value_changed(key: StringName)

## Clave de la fila "Volver" (no es un ajuste).
const BACK: StringName = &"back"
const TITLE: String = "OPCIONES"
const HINT: String = "Arriba / abajo: moverse     Izquierda / derecha: cambiar     Enter o A: alternar     Esc o B: volver"
const LABELS: Dictionary[StringName, String] = {
	Settings.MASTER_VOLUME: "Volumen general",
	Settings.SFX_VOLUME: "Volumen de efectos",
	Settings.MUSIC_VOLUME: "Volumen de musica",
	Settings.FULLSCREEN: "Pantalla completa",
	Settings.VSYNC: "Sincronizacion vertical",
	Settings.SCREEN_SHAKE: "Sacudida de pantalla",
	Settings.SHOW_HELP: "Ayuda en pantalla",
	Settings.GLOW: "Brillo (glow)",
	BACK: "Volver",
}
## Cuanto cambia cada porcentaje con una pulsacion.
const STEPS: Dictionary[StringName, int] = {
	Settings.MASTER_VOLUME: 5,
	Settings.SFX_VOLUME: 5,
	Settings.MUSIC_VOLUME: 5,
	Settings.SCREEN_SHAKE: 10,
}
const TEXT_ON: String = "Si"
const TEXT_OFF: String = "No"
const TITLE_SIZE: int = 80
const FONT_SIZE: int = 38
const HINT_SIZE: int = 26
const ROW_SIZE: Vector2 = Vector2(1040.0, 76.0)
const VALUE_MARGIN: float = 36.0
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const COLOR_VALUE: Color = Color(1.0, 0.85, 0.2)
const COLOR_BACKGROUND: Color = Color(0.07, 0.08, 0.11)

var _rows: Array[RowView] = []
## Fila que tenia el foco la ultima vez: si el foco se pierde, vuelve a ella.
var _last_row: int = 0
## Hay cambios sin guardar.
var _dirty: bool = false


func _init() -> void:
	name = "OptionsScreen"
	add_pad_actions()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.color = COLOR_BACKGROUND
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)
	column.add_child(_make_label(TITLE, TITLE_SIZE, COLOR_TEXT))
	var keys: Array[StringName] = Settings.KEYS.duplicate()
	keys.append(BACK)
	for key: StringName in keys:
		var row: RowView = RowView.new(key)
		var index: int = _rows.size()
		_rows.append(row)
		column.add_child(row.button)
		row.button.pressed.connect(_on_row_pressed.bind(index))
		row.button.gui_input.connect(_on_row_input.bind(index))
		row.button.focus_entered.connect(_on_row_focused.bind(index))
	column.add_child(_make_label(HINT, HINT_SIZE, COLOR_TEXT.darkened(0.3)))
	refresh()


func _ready() -> void:
	# Arriba y abajo dan la vuelta; izquierda y derecha no mueven el foco (cambian el valor); Tab
	# recorre las mismas filas.
	for index: int in _rows.size():
		var button: Button = _rows[index].button
		var above: Button = _rows[(index + _rows.size() - 1) % _rows.size()].button
		var below: Button = _rows[(index + 1) % _rows.size()].button
		button.focus_neighbor_top = button.get_path_to(above)
		button.focus_neighbor_bottom = button.get_path_to(below)
		button.focus_neighbor_left = button.get_path_to(button)
		button.focus_neighbor_right = button.get_path_to(button)
		button.focus_previous = button.get_path_to(above)
		button.focus_next = button.get_path_to(below)
	Settings.events.changed.connect(_on_settings_changed)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	# El foco no se puede quedar fuera de la pantalla (un clic en otro sitio, una ventana que
	# vuelve): si no lo tiene ninguna fila, lo recupera la ultima que lo tuvo.
	if get_focused_key() == &"":
		_rows[_last_row].button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


func _notification(what: int) -> void:
	# Cerrar la ventana con la pantalla abierta tambien guarda.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and visible:
		_save_if_dirty()


## Muestra la pantalla con el foco en la primera fila.
func open() -> void:
	refresh()
	visible = true
	_last_row = 0
	_rows[0].button.grab_focus()


## Guarda y oculta la pantalla sin avisar (la cierra quien la abrio; `closed` es para cuando la
## cierra el jugador).
func dismiss() -> void:
	if not visible:
		return
	_save_if_dirty()
	visible = false
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()


func is_open() -> bool:
	return visible


## Pone al dia el texto de todas las filas con los ajustes de este instante.
func refresh() -> void:
	for row: RowView in _rows:
		row.show_value()


## Claves de las filas, en orden (la ultima es BACK).
func get_row_keys() -> Array[StringName]:
	var keys: Array[StringName] = []
	for row: RowView in _rows:
		keys.append(row.key)
	return keys


## Clave de la fila que tiene el foco, o &"" si no lo tiene ninguna.
func get_focused_key() -> StringName:
	for row: RowView in _rows:
		if row.button.has_focus():
			return row.key
	return &""


## Cuantas filas tienen el foco (para pruebas: con la pantalla abierta debe ser siempre 1).
func get_focused_row_count() -> int:
	var count: int = 0
	for row: RowView in _rows:
		if row.button.has_focus():
			count += 1
	return count


## Una fila tal como se ve: "Volumen general | <  80  >" (para pruebas).
func describe_row(key: StringName) -> String:
	for row: RowView in _rows:
		if row.key == key:
			return "%s | %s" % [LABELS[key], row.value.text]
	return ""


## Rectangulos en pantalla de las filas (para comprobar que nada se sale ni se pisa).
func get_row_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for row: RowView in _rows:
		rects.append(row.button.get_global_rect())
	return rects


## Godot 4.7 trae ui_accept y ui_cancel solo con teclas (Enter, Espacio, Esc): un mando mueve el
## foco con la cruceta, pero no puede elegir ni volver. Esto anade A a ui_accept y B a ui_cancel
## para todos los mandos, una sola vez; vale para todo lo que use el foco (tambien el menu).
static func add_pad_actions() -> void:
	_add_pad_button(&"ui_accept", JOY_BUTTON_A)
	_add_pad_button(&"ui_cancel", JOY_BUTTON_B)


static func _add_pad_button(action: StringName, button: JoyButton) -> void:
	for event: InputEvent in InputMap.action_get_events(action):
		var existing: InputEventJoypadButton = event as InputEventJoypadButton
		if existing != null and existing.button_index == button:
			return
	var added: InputEventJoypadButton = InputEventJoypadButton.new()
	added.button_index = button
	# -1 = cualquier mando.
	added.device = -1
	InputMap.action_add_event(action, added)


## Texto de un valor tal como se muestra.
static func format_value(key: StringName, value: int) -> String:
	if Settings.is_toggle(key):
		return TEXT_ON if value != 0 else TEXT_OFF
	return "<  %d  >" % value


## Baja (-1) o sube (+1) un paso el ajuste de una fila; un interruptor se alterna.
func _step(index: int, direction: int) -> void:
	var key: StringName = _rows[index].key
	if key == BACK:
		return
	var before: int = Settings.get_value(key)
	if Settings.is_toggle(key):
		Settings.set_value(key, 0 if before != 0 else 1)
	else:
		var step: int = STEPS.get(key, 5)
		Settings.set_value(key, before + direction * step)
	if Settings.get_value(key) == before:
		return
	_dirty = true
	_rows[index].show_value()
	value_changed.emit(key)


func _leave() -> void:
	if not visible:
		return
	dismiss()
	closed.emit()


func _save_if_dirty() -> void:
	if _dirty:
		Settings.save()
	_dirty = false


func _make_label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


## Enter, Espacio, A o clic izquierdo sobre una fila.
func _on_row_pressed(index: int) -> void:
	var key: StringName = _rows[index].key
	if key == BACK:
		_leave()
	elif Settings.is_toggle(key):
		_step(index, 1)


func _on_row_input(event: InputEvent, index: int) -> void:
	var key: StringName = _rows[index].key
	var direction: int = 0
	if event.is_action_pressed(&"ui_left", true):
		direction = -1
	elif event.is_action_pressed(&"ui_right", true):
		direction = 1
	elif event is InputEventMouseButton and not Settings.is_toggle(key):
		# Un porcentaje con el raton: clic izquierdo sube, clic derecho baja.
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			direction = 1
		elif click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
			direction = -1
	if direction == 0:
		return
	_rows[index].button.accept_event()
	_step(index, direction)


func _on_row_focused(index: int) -> void:
	_last_row = index


## Un ajuste cambio fuera de esta pantalla (o se releyeron todos): el texto se pone al dia.
func _on_settings_changed(_key: StringName) -> void:
	refresh()


## Una fila: el boton (con el nombre del ajuste) y, encima, a la derecha, su valor.
class RowView:
	var key: StringName = &""
	var button: Button = Button.new()
	var value: Label = Label.new()


	func _init(p_key: StringName) -> void:
		key = p_key
		button.name = "Row_%s" % key
		button.text = Options.LABELS[key]
		button.custom_minimum_size = Options.ROW_SIZE
		button.add_theme_font_size_override("font_size", Options.FONT_SIZE)
		if key == Options.BACK:
			return
		# Alineado a la izquierda, con el mismo margen que el valor tiene a la derecha.
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "   %s" % Options.LABELS[key]
		value.name = "Value"
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		value.add_theme_font_size_override("font_size", Options.FONT_SIZE)
		value.add_theme_color_override("font_color", Options.COLOR_VALUE)
		value.set_anchors_preset(Control.PRESET_FULL_RECT)
		value.offset_left = Options.VALUE_MARGIN
		value.offset_right = -Options.VALUE_MARGIN
		button.add_child(value)


	func show_value() -> void:
		if key != Options.BACK:
			value.text = Options.format_value(key, Settings.get_value(key))
