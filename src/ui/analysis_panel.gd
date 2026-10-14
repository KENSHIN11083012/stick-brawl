class_name AnalysisPanel
extends Control
## Panel de analisis (F2): ensena, para explicarlo delante de alguien, lo que DecisionTracker
## calcula con la teoria de decisiones mientras se juega. Apagado por defecto. Solo lee: no cambia
## nada del juego, no recibe raton ni foco y no para la partida.
##
## Cinco paginas (ReportText): las cadenas de Markov de las acciones de cada jugador, la cadena de
## la partida con la probabilidad de victoria, el juego de suma cero atacar / cubrirse / esperar, la
## decision de cada finalista con los criterios de incertidumbre y la ultima decision del director de
## armas (DirectorText). La tecla la lee quien lo crea (Main, con DebugInput) y llama a advance():
## cerrado -> pagina 1 -> ... -> pagina 5 -> cerrado.
## Vale en cualquier pantalla: en plena partida va al dia, y al acabar (resultados, lobby) se queda
## con la ultima partida hasta que empiece otra.
##
## Cerrado no hace nada: ni _process ni textos. Abierto rehace el texto cada REFRESH_MS.

const CLOSED: int = -1
const REFRESH_MS: int = 250
## Fuentes de paso fijo del sistema, por orden de preferencia: las tablas van alineadas con espacios.
const MONO_FONT_NAMES: PackedStringArray = [
	"Consolas",
	"Cascadia Mono",
	"Lucida Console",
	"Courier New",
]
const TEXT_SIZE: int = 22
const TITLE_SIZE: int = 46
const NOTE_SIZE: int = 24
const MAX_BLOCKS: int = 4
const COLUMNS: int = 2
## Hueco hasta los bordes de la pantalla: a los lados, arriba y abajo (abajo queda libre el HUD).
const EDGE_SIDE: float = 44.0
const EDGE_TOP: float = 24.0
const EDGE_BOTTOM: float = 92.0
const PADDING: float = 28.0
const COLUMN_GAP: int = 44
const ROW_GAP: int = 22
## Opaco: detras esta la partida, y esto hay que poder leerlo. (Las mezclas se hacen en lineal: con
## un 3 % de transparencia, un texto blanco de detras aun se veia gris.)
const COLOR_BACK: Color = Color(0.02, 0.03, 0.07, 1.0)
## Texto de las tablas: algo por debajo del blanco de la interfaz, para que el glow no lo emborrone.
const COLOR_BODY: Color = Color(0.84, 0.85, 0.88)
const HINT: String = "F2  pagina siguiente (%d de %d); la ultima cierra el panel"

static var _mono_font: SystemFont = null

## Veces que se ha rehecho el texto (para comprobar que cerrado no trabaja).
var refresh_count: int = 0

var _tracker: DecisionTracker = null
var _page: int = CLOSED
var _next_refresh_ms: int = 0
var _box: PanelContainer = null
var _title: Label = null
var _note: Label = null
var _hint: Label = null
var _blocks: Array[Label] = []


## Crea el panel, cerrado. `tracker` es de donde salen los datos.
static func create(tracker: DecisionTracker) -> AnalysisPanel:
	var panel: AnalysisPanel = AnalysisPanel.new()
	panel._tracker = tracker
	return panel


## La fuente de paso fijo (SystemFont; si no hay ninguna de la lista, la que ponga el sistema).
static func get_mono_font() -> Font:
	if _mono_font == null:
		var font: SystemFont = SystemFont.new()
		font.font_names = MONO_FONT_NAMES
		font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		font.allow_system_fallback = true
		_mono_font = font
	return _mono_font


func _init() -> void:
	name = "AnalysisPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	_box = PanelContainer.new()
	_box.name = "Box"
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_box.offset_left = EDGE_SIDE
	_box.offset_top = EDGE_TOP
	_box.offset_right = -EDGE_SIDE
	_box.offset_bottom = -EDGE_BOTTOM
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = COLOR_BACK
	back.border_color = UiTheme.COLOR_PANEL_EDGE
	back.set_border_width_all(2)
	back.set_corner_radius_all(0)
	back.anti_aliasing = false
	back.set_content_margin_all(PADDING)
	_box.add_theme_stylebox_override("panel", back)
	add_child(_box)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 10)
	_box.add_child(column)
	_title = _make_label("Title", UiTheme.get_title_font(), TITLE_SIZE, UiTheme.COLOR_TEXT)
	column.add_child(_title)
	_note = _make_label("Note", get_mono_font(), NOTE_SIZE, UiTheme.COLOR_TEXT_DIM)
	column.add_child(_note)
	var grid: GridContainer = GridContainer.new()
	grid.name = "Blocks"
	grid.columns = COLUMNS
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", COLUMN_GAP)
	grid.add_theme_constant_override("v_separation", ROW_GAP)
	column.add_child(grid)
	for index: int in MAX_BLOCKS:
		var block: Label = _make_label("Block%d" % index, get_mono_font(), TEXT_SIZE, COLOR_BODY)
		block.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Arriba de su celda (una etiqueta, por defecto, se centra en vertical).
		block.size_flags_vertical = Control.SIZE_FILL
		block.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		grid.add_child(block)
		_blocks.append(block)
	_hint = _make_label("Hint", get_mono_font(), NOTE_SIZE, UiTheme.COLOR_TEXT_DIM)
	column.add_child(_hint)
	_set_open(CLOSED)


func _ready() -> void:
	# Al entrar en el arbol el motor enciende _process por su cuenta: cerrado, se vuelve a apagar.
	set_process(_page != CLOSED)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() >= _next_refresh_ms:
		refresh()


## Cerrado -> primera pagina -> ... -> ultima -> cerrado.
func advance() -> void:
	_set_open(_page + 1 if _page + 1 < ReportText.PAGE_COUNT else CLOSED)


## Abre una pagina concreta (0 a PAGE_COUNT - 1).
func open_page(page: int) -> void:
	_set_open(clampi(page, 0, ReportText.PAGE_COUNT - 1))


func close() -> void:
	_set_open(CLOSED)


func is_open() -> bool:
	return _page != CLOSED


## Pagina que se ve, o CLOSED.
func get_page() -> int:
	return _page


## Rehace el texto con los datos de este instante.
func refresh() -> void:
	if _page == CLOSED:
		return
	refresh_count += 1
	_next_refresh_ms = Time.get_ticks_msec() + REFRESH_MS
	_title.text = ReportText.PAGE_TITLES[_page]
	_note.text = ReportText.PAGE_NOTES[_page]
	_hint.text = HINT % [_page + 1, ReportText.PAGE_COUNT]
	var texts: PackedStringArray = ReportText.build_page(_tracker, _page)
	for index: int in _blocks.size():
		var shown: bool = index < texts.size()
		_blocks[index].visible = shown
		_blocks[index].text = texts[index] if shown else ""


## Todo lo que se lee, de arriba abajo ("" si esta cerrado).
func get_text() -> String:
	if _page == CLOSED:
		return ""
	var parts: PackedStringArray = PackedStringArray([_title.text, _note.text])
	for block: Label in _blocks:
		if block.visible:
			parts.append(block.text)
	return "\n".join(parts)


## Rectangulo en pantalla del recuadro y de cada texto que se ve (para comprobar que todo cabe).
func get_box_rect() -> Rect2:
	return _box.get_global_rect()


func get_text_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if _page == CLOSED:
		return rects
	for label: Label in [_title, _note, _hint]:
		rects.append(Rect2(label.global_position, label.get_minimum_size()))
	for block: Label in _blocks:
		if block.visible:
			rects.append(Rect2(block.global_position, block.get_minimum_size()))
	return rects


func _set_open(page: int) -> void:
	_page = page
	visible = page != CLOSED
	set_process(visible)
	if visible:
		refresh()


func _make_label(node_name: String, font: Font, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label
