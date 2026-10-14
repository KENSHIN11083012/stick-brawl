class_name Options
extends Control
## Pantalla de opciones (interfaz de depuracion, como el menu y el lobby: el acabado llega en la
## Fase 9). Una fila por ajuste de Settings, una fila "Controles" (abre encima la tabla de teclas y
## botones, ControlsScreen, que es hija de esta pantalla), una fila "Calibrar mando" (con los sticks
## sueltos, toma lo que marcan como su reposo: PadCalibration; a su derecha dice como fue) y una
## ultima fila "Volver". Todo con el foco de Godot:
##   arriba / abajo (flechas o cruceta)       cambiar de fila
##   izquierda / derecha                      bajar o subir un porcentaje; alternar un interruptor
##                                            (flechas o cruceta; el stick no cambia valores: uno
##                                            con desvio los cambiaria solo)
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
## Clave de la fila "Controles" (tampoco es un ajuste): abre la tabla de controles.
const CONTROLS: StringName = &"controls"
## Clave de la fila "Calibrar mando" (tampoco es un ajuste): aprende el reposo de los sticks.
const CALIBRATE: StringName = &"calibrate_pad"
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
	Settings.PAD_DEADZONE: "Zona muerta del mando",
	CALIBRATE: "Calibrar mando",
	CONTROLS: "Controles",
	BACK: "Volver",
}
## Cuanto cambia cada porcentaje con una pulsacion.
const STEPS: Dictionary[StringName, int] = {
	Settings.MASTER_VOLUME: 5,
	Settings.SFX_VOLUME: 5,
	Settings.MUSIC_VOLUME: 5,
	Settings.SCREEN_SHAKE: 10,
	Settings.PAD_DEADZONE: 5,
}
const TEXT_ON: String = "Si"
const TEXT_OFF: String = "No"
## Lo que dice la fila "Calibrar mando": antes de pulsarla y segun como haya ido.
const TEXT_CALIBRATE_HINT: String = "Suelta los sticks y acepta"
const TEXT_CALIBRATE_DONE: String = "Hecho: %d"
const TEXT_CALIBRATE_MOVING: String = "Suelta los sticks y repite"
const TEXT_CALIBRATE_NO_PADS: String = "No hay ningun mando"
## Alto: lo justo para el texto de una fila (63 px). Con 12 filas y 6 px entre ellas la columna mide
## 1024 px, y en una pantalla de 1080 caben 1032 (24 px de margen arriba y abajo).
const ROW_SIZE: Vector2 = Vector2(1040.0, 63.0)
const ROW_GAP: int = 6
const VALUE_MARGIN: float = 36.0
## Tamano y colores de las filas: los del tema (las filas ya no los fijan una a una).
const FONT_SIZE: int = UiTheme.SIZE_ROW
const COLOR_TEXT: Color = UiTheme.COLOR_TEXT
const COLOR_VALUE: Color = UiTheme.COLOR_ACCENT
## El nombre del jugador: un rotulo y un campo, uno sobre otro, en el hueco de la derecha de la lista.
const NAME_LABEL: String = "Nombre"
const NAME_PLACEHOLDER: String = "Jugador 1"
const NAME_BOX_SIZE: Vector2 = Vector2(388.0, 120.0)
## Tamano de la pantalla para la que estan pensados los tamanos (la base del proyecto).
const FRAME_SIZE: Vector2 = Vector2(1920.0, 1080.0)
const NAME_BOX_MARGIN: Vector2 = Vector2(32.0, 40.0)
## El selector del director de armas va debajo del nombre, en el mismo hueco.
const DIRECTOR_LABEL: String = "Director de armas (anfitrion)"
const DIRECTOR_BOX_SIZE: Vector2 = Vector2(388.0, 110.0)
const DIRECTOR_BOX_GAP: float = 24.0

var _rows: Array[RowView] = []
## Fila que tenia el foco la ultima vez: si el foco se pierde, vuelve a ella.
var _last_row: int = 0
## Hay cambios sin guardar.
var _dirty: bool = false
var _controls: ControlsScreen = null
## Campo del nombre del jugador (arriba a la derecha, fuera de la lista: se llega con el raton).
var _name_edit: LineEdit = null
## Selector del modo del director de armas (con el raton: clic izquierdo, el siguiente; derecho, el anterior).
var _director_button: Button = null


func _init() -> void:
	name = "OptionsScreen"
	add_pad_actions()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Sin fondo propio: se ve el de quien la abre (el del menu principal, o el juego desenfocado).
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", ROW_GAP)
	center.add_child(column)
	column.add_child(UiTheme.make_title(TITLE))
	var keys: Array[StringName] = Settings.KEYS.duplicate()
	keys.append(CALIBRATE)
	keys.append(CONTROLS)
	keys.append(BACK)
	for key: StringName in keys:
		var row: RowView = RowView.new(key)
		var index: int = _rows.size()
		_rows.append(row)
		column.add_child(row.button)
		row.button.pressed.connect(_on_row_pressed.bind(index))
		row.button.gui_input.connect(_on_row_input.bind(index))
		row.button.focus_entered.connect(_on_row_focused.bind(index))
	column.add_child(UiTheme.make_hint(HINT))
	_add_name_row()
	_add_director_row()
	# La tabla de controles tapa esta pantalla mientras esta abierta (trae su propio fondo).
	_controls = ControlsScreen.new()
	add_child(_controls)
	_controls.closed.connect(_on_controls_closed)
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
	if not is_visible_in_tree() or _controls.is_open():
		# Con la tabla de controles abierta, del foco se ocupa ella.
		return
	# El foco no se puede quedar fuera de la pantalla (un clic en otro sitio, una ventana que
	# vuelve): si no lo tiene ninguna fila, lo recupera la ultima que lo tuvo.
	if get_focused_key() == &"" and not _name_edit.has_focus():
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
	_set_calibrate_text(TEXT_CALIBRATE_HINT)
	visible = true
	_last_row = 0
	_rows[0].button.grab_focus()


## Guarda y oculta la pantalla sin avisar (la cierra quien la abrio; `closed` es para cuando la
## cierra el jugador).
func dismiss() -> void:
	if not visible:
		return
	_controls.dismiss()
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
	if not _name_edit.has_focus():
		_name_edit.text = Settings.get_player_name()
	_director_button.text = WeaponDirector.get_mode_name(Settings.get_weapon_director())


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


## Cuantas filas tienen el foco (para pruebas: con la pantalla abierta debe ser siempre 1). Con la
## tabla de controles abierta cuenta su boton "Volver".
func get_focused_row_count() -> int:
	if _controls.is_open():
		return 1 if _controls.has_focus_inside() else 0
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


## Tabla de controles (hija de esta pantalla; a la vista solo mientras esta abierta).
func get_controls() -> ControlsScreen:
	return _controls


## Falso para las filas que no son un ajuste de Settings ("Controles", "Calibrar mando" y "Volver").
static func is_setting(key: StringName) -> bool:
	return key != BACK and key != CONTROLS and key != CALIBRATE


## Verdadero para las filas con un texto a la derecha: los ajustes y "Calibrar mando".
static func has_value(key: StringName) -> bool:
	return is_setting(key) or key == CALIBRATE


## Lo que dice la fila "Calibrar mando" tras PadCalibration.calibrate_all().
static func format_calibration(result: Dictionary[StringName, int]) -> String:
	if result[&"pads"] == 0:
		return TEXT_CALIBRATE_NO_PADS
	if result[&"moving"] > 0:
		return TEXT_CALIBRATE_MOVING
	return TEXT_CALIBRATE_DONE % result[&"pads"]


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
	if not is_setting(key):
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
	elif key == CONTROLS:
		_controls.open()
	elif key == CALIBRATE:
		_set_calibrate_text(format_calibration(PadCalibration.calibrate_all()))
	elif Settings.is_toggle(key):
		_step(index, 1)


func _on_row_input(event: InputEvent, index: int) -> void:
	var key: StringName = _rows[index].key
	if not is_setting(key):
		# "Controles" y "Volver" son botones normales: no hay valor que cambiar, y aceptar aqui el
		# clic impediria pulsarlos con el raton.
		return
	if event is InputEventJoypadMotion:
		# Un stick con desvio manda eventos de "izquierda" sin parar: los valores, con la cruceta.
		return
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


func _set_calibrate_text(text: String) -> void:
	for row: RowView in _rows:
		if row.key == CALIBRATE:
			row.value.text = text


## Se cerro la tabla de controles: el foco vuelve a su fila.
func _on_controls_closed() -> void:
	if visible:
		_rows[_last_row].button.grab_focus()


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
		if not Options.has_value(key):
			return
		button.theme_type_variation = UiTheme.TYPE_ROW
		# Alineado a la izquierda, con el mismo margen que el valor tiene a la derecha.
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "   %s" % Options.LABELS[key]
		value.name = "Value"
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		value.mouse_filter = Control.MOUSE_FILTER_IGNORE
		value.theme_type_variation = UiTheme.TYPE_VALUE
		value.set_anchors_preset(Control.PRESET_FULL_RECT)
		value.offset_left = Options.VALUE_MARGIN
		value.offset_right = -Options.VALUE_MARGIN
		button.add_child(value)


	func show_value() -> void:
		if Options.is_setting(key):
			value.text = Options.format_value(key, Settings.get_value(key))

# --- Nombre del jugador (4g) ---


## Texto del campo del nombre tal como se ve (para pruebas).
func get_name_text() -> String:
	return _name_edit.text


## Escribe un nombre como lo haria el jugador (para pruebas): queda limpio y pendiente de guardar.
func type_name(text: String) -> void:
	_name_edit.text = text
	_on_name_changed(text)


## Rectangulo en pantalla de la fila del nombre (para comprobar que no pisa nada).
func get_name_rect() -> Rect2:
	return (_name_edit.get_parent() as Control).get_global_rect()


## El nombre: un rotulo y un campo de texto con el aspecto del tema, uno sobre otro, en el hueco que
## queda a la derecha de la lista, arriba. Va fuera de la lista de ajustes (que se recorre con arriba
## y abajo): se entra con un clic y se sale con Enter. El nombre se limpia al escribirlo y se guarda
## al salir de la pantalla.
func _add_name_row() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "NameRow"
	box.add_theme_constant_override("separation", 6)
	# Como el resto de la pantalla, se coloca respecto al centro (el marco de 1920x1080 centrado):
	# en la esquina de arriba a la derecha de ese marco.
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_anchor(side, 0.5)
	box.offset_right = FRAME_SIZE.x * 0.5 - NAME_BOX_MARGIN.x
	box.offset_left = box.offset_right - NAME_BOX_SIZE.x
	box.offset_top = -FRAME_SIZE.y * 0.5 + NAME_BOX_MARGIN.y
	box.offset_bottom = box.offset_top + NAME_BOX_SIZE.y
	box.add_child(UiTheme.make_hint(NAME_LABEL))
	_name_edit = LineEdit.new()
	_name_edit.name = "NameEdit"
	_name_edit.max_length = PlayerNames.MAX_LENGTH
	_name_edit.placeholder_text = NAME_PLACEHOLDER
	_name_edit.focus_neighbor_top = NodePath(".")
	_name_edit.focus_neighbor_bottom = NodePath(".")
	box.add_child(_name_edit)
	add_child(box)
	_name_edit.text_changed.connect(_on_name_changed)
	_name_edit.text_submitted.connect(_on_name_submitted)


## Texto del selector del director de armas (para pruebas).
func get_director_text() -> String:
	return _director_button.text


## Rectangulo en pantalla del selector del director (para comprobar que no pisa nada).
func get_director_rect() -> Rect2:
	return (_director_button.get_parent() as Control).get_global_rect()


## Pasa al modo siguiente (+1) o anterior (-1) del director de armas, dando la vuelta.
func step_director(direction: int) -> void:
	var count: int = Settings.MAX_WEAPON_DIRECTOR + 1
	Settings.set_weapon_director(posmod(Settings.get_weapon_director() + direction, count))
	_director_button.text = WeaponDirector.get_mode_name(Settings.get_weapon_director())
	_dirty = true
	value_changed.emit(Settings.WEAPON_DIRECTOR)


## El director de armas: un rotulo y un boton con el modo, debajo del nombre. Fuera de la lista (la
## lista ya llena la pantalla): se usa con el raton, sin foco. Se guarda al salir de la pantalla.
func _add_director_row() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "DirectorRow"
	box.add_theme_constant_override("separation", 6)
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		box.set_anchor(side, 0.5)
	box.offset_right = FRAME_SIZE.x * 0.5 - NAME_BOX_MARGIN.x
	box.offset_left = box.offset_right - DIRECTOR_BOX_SIZE.x
	box.offset_top = -FRAME_SIZE.y * 0.5 + NAME_BOX_MARGIN.y + NAME_BOX_SIZE.y + DIRECTOR_BOX_GAP
	box.offset_bottom = box.offset_top + DIRECTOR_BOX_SIZE.y
	box.add_child(UiTheme.make_hint(DIRECTOR_LABEL))
	_director_button = Button.new()
	_director_button.name = "DirectorMode"
	_director_button.focus_mode = Control.FOCUS_NONE
	_director_button.text = WeaponDirector.get_mode_name(Settings.get_weapon_director())
	box.add_child(_director_button)
	add_child(box)
	_director_button.gui_input.connect(_on_director_input)


func _on_director_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_LEFT:
		step_director(1)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		step_director(-1)


func _on_name_changed(text: String) -> void:
	if PlayerNames.sanitize(text) == Settings.get_player_name():
		return
	Settings.set_player_name(text)
	_dirty = true
	value_changed.emit(Settings.PLAYER_NAME)


## Enter en el campo: el foco vuelve a la lista.
func _on_name_submitted(_text: String) -> void:
	_name_edit.text = Settings.get_player_name()
	_rows[_last_row].button.grab_focus()
