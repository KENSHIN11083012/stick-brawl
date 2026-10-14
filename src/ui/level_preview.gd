class_name LevelPreview
extends Control
## Dibujo esquematico de un nivel para el lobby: sus piezas (solidas y atravesables) a escala dentro
## de un recuadro. Con "al azar" (o un nivel que no existe) dibuja un simbolo: un interrogante o el
## que se le ponga (set_symbol). Puede llevar un rotulo pequeno arriba (set_caption: la lista de
## mapas elegida) y una linea de ayuda abajo (set_hint).
## La forma de cada nivel se lee una vez de su escena (se instancia sin meterla en el arbol, se
## apuntan sus rectangulos y se libera) y se guarda para las siguientes.

const BOX_SIZE: Vector2 = Vector2(256.0, 144.0)
## Parte del recuadro que ocupa el nivel (el resto es margen).
const FILL: float = 0.86
const QUESTION_SIZE: int = 96
## Un simbolo de mas de un caracter va mas pequeno, y el rotulo y la ayuda, mas aun.
const LONG_SYMBOL_SIZE: int = 60
const CAPTION_SIZE: int = 26
const HINT_SIZE: int = 22
const TEXT_MARGIN: float = 8.0
const SYMBOL_RANDOM: String = "?"
const SYMBOL_ORDER: String = "1 2 3"
const SYMBOL_EXCLUDED: String = "X"
const COLOR_BOX: Color = Color(0.12, 0.13, 0.17)
const COLOR_BORDER: Color = Color(0.4, 0.42, 0.48)
const COLOR_QUESTION: Color = Color(0.55, 0.57, 0.62)
## Las piezas que hacen de suelo sin ser geometria fija (plataformas fantasma y moviles, cintas y
## pilares) se dibujan tambien, en crema y algo apagadas: sin ellas un mapa de fantasmas se veria
## medio vacio.
const COLOR_MOVING: Color = Color(0.94, 0.9, 0.74, 0.6)
const MOVING_KINDS: Array[int] = [
	HazardAnchor.Kind.PLATFORM,
	HazardAnchor.Kind.CONVEYOR,
	HazardAnchor.Kind.GHOST,
	HazardAnchor.Kind.PILLAR,
]

static var _layouts: Dictionary[int, Layout] = { }

var _choice: int = LevelPicker.RANDOM
var _symbol: String = SYMBOL_RANDOM
var _caption: String = ""
var _hint: String = ""


func _init() -> void:
	name = "LevelPreview"
	custom_minimum_size = BOX_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Que se dibuja: un numero de nivel, o LevelPicker.RANDOM.
func set_choice(choice: int) -> void:
	if choice == _choice:
		return
	_choice = choice
	queue_redraw()


func get_choice() -> int:
	return _choice


## Simbolo que se dibuja cuando no hay un nivel concreto (SYMBOL_*).
func set_symbol(symbol: String) -> void:
	if symbol == _symbol:
		return
	_symbol = symbol
	queue_redraw()


func get_symbol() -> String:
	return _symbol


## Rotulo pequeno de arriba ("" = ninguno).
func set_caption(caption: String) -> void:
	if caption == _caption:
		return
	_caption = caption
	queue_redraw()


func get_caption() -> String:
	return _caption


## Linea de ayuda de abajo ("" = ninguna).
func set_hint(hint: String) -> void:
	if hint == _hint:
		return
	_hint = hint
	queue_redraw()


func _draw() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(box, COLOR_BOX)
	var layout: Layout = get_layout(_choice)
	if layout == null:
		var symbol_size: int = QUESTION_SIZE if _symbol.length() <= 1 else LONG_SYMBOL_SIZE
		_draw_centered(_symbol, size.y * 0.5, symbol_size, COLOR_QUESTION)
	else:
		for index: int in layout.rects.size():
			var color: Color = Level.COLOR_ONEWAY if layout.oneway[index] else Level.COLOR_SOLID
			draw_rect(map_rect(layout.rects[index], layout.bounds, box), color)
		for rect: Rect2 in layout.moving:
			draw_rect(map_rect(rect, layout.bounds, box), COLOR_MOVING)
	if not _caption.is_empty():
		_draw_centered(_caption, TEXT_MARGIN + CAPTION_SIZE * 0.5, CAPTION_SIZE, COLOR_QUESTION)
	if not _hint.is_empty():
		_draw_centered(_hint, size.y - TEXT_MARGIN - HINT_SIZE * 0.5, HINT_SIZE, COLOR_BORDER)
	draw_rect(box, COLOR_BORDER, false, 2.0)


## Escribe `text` centrado en horizontal, con su centro a la altura `center_y`.
func _draw_centered(text: String, center_y: float, font_size: int, color: Color) -> void:
	var font: Font = get_theme_default_font()
	var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size)
	var baseline: Vector2 = Vector2(
		(size.x - text_size.x) * 0.5,
		center_y - text_size.y * 0.5 + font.get_ascent(font_size),
	)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


## Forma del nivel `level_id`, o null si no existe (o es LevelPicker.RANDOM).
static func get_layout(level_id: int) -> Layout:
	if not LevelLoader.has_level(level_id):
		return null
	if not _layouts.has(level_id):
		var level: Level = LevelLoader.make_level(level_id)
		var layout: Layout = Layout.new()
		for piece: Level.Piece in level.get_pieces():
			layout.rects.append(piece.rect)
			layout.oneway.append(piece.oneway)
		layout.bounds = level.get_bounds()
		for anchor: HazardAnchor in level.get_hazard_anchors():
			if MOVING_KINDS.has(anchor.kind):
				layout.moving.append(anchor.get_rect())
		level.free()
		_layouts[level_id] = layout
	return _layouts[level_id]


## Lleva un rectangulo del nivel al recuadro `box`: `bounds` (todo el nivel) queda centrado y ocupa
## como mucho FILL del recuadro, sin deformarse.
static func map_rect(rect: Rect2, bounds: Rect2, box: Rect2) -> Rect2:
	if bounds.size.x <= 0.0 or bounds.size.y <= 0.0:
		return Rect2(box.get_center(), Vector2.ZERO)
	var zoom: float = minf(box.size.x / bounds.size.x, box.size.y / bounds.size.y) * FILL
	var origin: Vector2 = box.get_center() - bounds.get_center() * zoom
	return Rect2(origin + rect.position * zoom, rect.size * zoom)


## Rectangulos de un nivel, en sus coordenadas, y el que los envuelve a todos.
class Layout:
	extends RefCounted

	var rects: Array[Rect2] = []
	var oneway: Array[bool] = []
	## Lo que ocupan en reposo las piezas que hacen de suelo (MOVING_KINDS).
	var moving: Array[Rect2] = []
	var bounds: Rect2 = Rect2()
