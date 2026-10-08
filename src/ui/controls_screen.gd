class_name ControlsScreen
extends Control
## Pantalla "Controles": la tabla de lo que hace cada tecla y cada boton, solo para leer (no se
## pueden cambiar). Una fila por accion y una columna por dispositivo: teclado 1 con raton, teclado
## 2 y mando. Se abre desde la pantalla de opciones (la del menu principal y la del menu de la
## partida, que es la misma) y tapa lo que haya debajo. "Volver", Esc o B la cierran.
## Mismo estilo llano que las demas pantallas de depuracion; el acabado es de la Fase 9.
##
## La tabla esta escrita aqui a mano: tiene que decir lo mismo que KeyboardInputProvider,
## GamepadInputProvider y DeviceJoin (lo comprueba tests/unit/test_controls_screen.gd).

## Se cerro la pantalla.
signal closed

const TITLE: String = "CONTROLES"
const HEADERS: PackedStringArray = ["", "Teclado 1 + raton", "Teclado 2", "Mando"]
## La tabla, fila a fila: accion, teclado 1, teclado 2 y mando (COLUMNS textos por fila).
const COLUMNS: int = 4
const CELLS: PackedStringArray = [
	"Mover",
	"A / D",
	"Flechas izq. / der.",
	"Stick izq. o cruceta",
	"Apuntar",
	"Raton",
	"Ultima direccion",
	"Stick derecho",
	"Saltar",
	"W o Espacio",
	"Flecha arriba o Ctrl",
	"A",
	"Bajar de plataforma",
	"S + saltar",
	"Flecha abajo + Ctrl",
	"Abajo + A",
	"Atacar",
	"Clic izquierdo",
	"C",
	"X",
	"Bloquear (escudo)",
	"Clic derecho",
	"V",
	"B",
	"Lanzar",
	"F",
	"B",
	"RB",
	"Habilidad",
	"Q",
	"N",
	"Y",
	"Menu de la partida",
	"Esc",
	"Esc",
	"Start",
	"Lobby: unirse / listo",
	"Espacio",
	"Enter",
	"A o Start",
	"Lobby: salir",
	"Esc",
	"Retroceso",
	"Back",
]
const NOTE: String = "Atacar: un toque es un jab; mantener 0.3 s y soltar, un golpe fuerte. El golpe va hacia donde se apunta."
const HINT: String = "Enter, Esc, A o B: volver"
const TEXT_BACK: String = "Volver"
const TITLE_SIZE: int = 80
const HEADER_SIZE: int = 34
const FONT_SIZE: int = 34
const NOTE_SIZE: int = 28
const HINT_SIZE: int = 26
const COLUMN_WIDTHS: Array[float] = [400.0, 360.0, 400.0, 400.0]
const ROW_HEIGHT: float = 50.0
const BACK_SIZE: Vector2 = Vector2(520.0, 76.0)
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const COLOR_HEADER: Color = Color(1.0, 0.85, 0.2)
const COLOR_KEY: Color = Color(1.0, 1.0, 1.0)
const COLOR_BACKGROUND: Color = Color(0.07, 0.08, 0.11)

var _back_button: Button = null
var _cells: Array[Label] = []


func _init() -> void:
	name = "ControlsScreen"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Tapa lo de debajo: los clics no pasan.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background: ColorRect = ColorRect.new()
	background.color = COLOR_BACKGROUND
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	column.add_child(_make_label(TITLE, TITLE_SIZE, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	var grid: GridContainer = GridContainer.new()
	grid.name = "Table"
	grid.columns = HEADERS.size()
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	for index: int in HEADERS.size():
		grid.add_child(_make_cell(HEADERS[index], HEADER_SIZE, COLOR_HEADER, index))
	for index: int in CELLS.size():
		var cell_column: int = index % COLUMNS
		var color: Color = COLOR_TEXT if cell_column == 0 else COLOR_KEY
		grid.add_child(_make_cell(CELLS[index], FONT_SIZE, color, cell_column))
	column.add_child(_make_label(NOTE, NOTE_SIZE, COLOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	_back_button = Button.new()
	_back_button.name = "Back"
	_back_button.text = TEXT_BACK
	_back_button.custom_minimum_size = BACK_SIZE
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.add_theme_font_size_override("font_size", FONT_SIZE)
	column.add_child(_back_button)
	_back_button.pressed.connect(_leave)
	column.add_child(
		_make_label(HINT, HINT_SIZE, COLOR_TEXT.darkened(0.3), HORIZONTAL_ALIGNMENT_CENTER)
	)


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


## Muestra la pantalla con el foco en "Volver".
func open() -> void:
	visible = true
	if is_inside_tree():
		_back_button.grab_focus()


## Oculta la pantalla sin avisar (la cierra quien la abrio; `closed` es para cuando la cierra el
## jugador).
func dismiss() -> void:
	if not visible:
		return
	visible = false
	if _back_button.has_focus():
		_back_button.release_focus()


func is_open() -> bool:
	return visible


## Verdadero si "Volver" tiene el foco (con la pantalla abierta debe tenerlo siempre).
func has_focus_inside() -> bool:
	return _back_button.has_focus()


## Filas de la tabla (una por accion).
static func get_row_count() -> int:
	return CELLS.size() / COLUMNS


## Texto de una celda de la tabla: fila (0 = la primera accion) y columna (0 = la accion, 1 =
## teclado 1, 2 = teclado 2, 3 = mando).
static func get_cell_text(row: int, column: int) -> String:
	return CELLS[row * COLUMNS + column]


## Lo que hace ese dispositivo (columna 1, 2 o 3) para una accion, buscada por su nombre; "" si no
## existe.
static func find_binding(action: String, column: int) -> String:
	for row: int in get_row_count():
		if get_cell_text(row, 0) == action:
			return get_cell_text(row, column)
	return ""


## Rectangulos en pantalla de todos los textos (para comprobar que nada se sale ni se pisa).
func get_text_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for cell: Label in _cells:
		# Lo que ocupa el texto, no la celda (que es mas ancha).
		var text_size: Vector2 = cell.get_minimum_size()
		rects.append(Rect2(cell.global_position, Vector2(text_size.x, cell.size.y)))
	rects.append(_back_button.get_global_rect())
	return rects


func _leave() -> void:
	if not visible:
		return
	dismiss()
	closed.emit()


func _make_cell(text: String, size: int, color: Color, column: int) -> Label:
	var label: Label = _make_label(text, size, color, HORIZONTAL_ALIGNMENT_LEFT)
	label.custom_minimum_size = Vector2(COLUMN_WIDTHS[column], ROW_HEIGHT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = false
	if not text.is_empty():
		_cells.append(label)
	return label


func _make_label(text: String, size: int, color: Color, alignment: HorizontalAlignment) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
