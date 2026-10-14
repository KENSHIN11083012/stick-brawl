class_name LevelPreview
extends Control
## Dibujo esquematico de un nivel para el lobby: sus piezas (solidas y atravesables) a escala dentro
## de un recuadro. Con "al azar" (o un nivel que no existe) dibuja un interrogante.
## La forma de cada nivel se lee una vez de su escena (se instancia sin meterla en el arbol, se
## apuntan sus rectangulos y se libera) y se guarda para las siguientes.

const BOX_SIZE: Vector2 = Vector2(256.0, 144.0)
## Parte del recuadro que ocupa el nivel (el resto es margen).
const FILL: float = 0.86
const QUESTION_SIZE: int = 96
const COLOR_BOX: Color = Color(0.12, 0.13, 0.17)
const COLOR_BORDER: Color = Color(0.4, 0.42, 0.48)
const COLOR_QUESTION: Color = Color(0.55, 0.57, 0.62)

static var _layouts: Dictionary[int, Layout] = { }

var _choice: int = LevelPicker.RANDOM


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


func _draw() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, size)
	draw_rect(box, COLOR_BOX)
	var layout: Layout = get_layout(_choice)
	if layout == null:
		var font: Font = get_theme_default_font()
		var text_size: Vector2 = font.get_string_size(
			"?",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			QUESTION_SIZE,
		)
		var baseline: Vector2 = Vector2(
			(size.x - text_size.x) * 0.5,
			(size.y - text_size.y) * 0.5 + font.get_ascent(QUESTION_SIZE),
		)
		draw_string(
			font,
			baseline,
			"?",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			QUESTION_SIZE,
			COLOR_QUESTION,
		)
	else:
		for index: int in layout.rects.size():
			var color: Color = Level.COLOR_ONEWAY if layout.oneway[index] else Level.COLOR_SOLID
			draw_rect(map_rect(layout.rects[index], layout.bounds, box), color)
	draw_rect(box, COLOR_BORDER, false, 2.0)


## Forma del nivel `level_id`, o null si no existe (o es LevelPicker.RANDOM).
static func get_layout(level_id: int) -> Layout:
	if not LevelLoader.has_level(level_id):
		return null
	if not _layouts.has(level_id):
		var level: Level = LevelLoader.get_scene(level_id).instantiate() as Level
		var layout: Layout = Layout.new()
		for piece: Level.Piece in level.get_pieces():
			layout.rects.append(piece.rect)
			layout.oneway.append(piece.oneway)
		layout.bounds = level.get_bounds()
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
	var bounds: Rect2 = Rect2()
