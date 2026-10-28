class_name LogoView
extends Control
## El logo del juego (sub-fase 10i), dibujado por codigo: "SUPER STICK" arriba y "BRAWL" debajo, en la
## fuente de titulos (Anton) y con las dos lineas del mismo ancho (BRAWL sale mas grande), una sombra
## oscura desplazada y la corona del ganador ladeada sobre la S de SUPER, como si la llevara puesta.
## Sustituye al rotulo "SUPER STICK BRAWL" del menu principal y del final de la intro. Se dibuja en
## cada frame con draw_string, asi que se ve nitido a cualquier resolucion; el escenario `brand_art`
## lo guarda ademas como PNG (con ventana) para la pagina del juego.
##
## Mide lo que pide `top_size` (el tamano de letra de la linea de arriba) y se centra en su rectangulo.

const TOP_TEXT: String = "SUPER STICK"
const BOTTOM_TEXT: String = "BRAWL"
## Todo el texto del logo (para pruebas y para quien lo lea en voz alta).
const TEXT: String = "SUPER STICK BRAWL"
const DEFAULT_TOP_SIZE: int = 110
## Alto de las mayusculas de Anton en em (1760 / 2048): las lineas se colocan por sus mayusculas y no
## por la caja de la linea, para que queden juntas.
const CAP_HEIGHT: float = 0.859
## Hueco entre las dos lineas, en fraccion del tamano de la de arriba.
const LINE_GAP: float = 0.16
## Corona: ancho en fraccion del tamano de arriba, giro (radianes, hacia la izquierda) y hueco con la S.
const CROWN_WIDTH: float = 0.62
const CROWN_TILT: float = -0.3
const CROWN_GAP: float = 0.03
## Sombra: desplazamiento en fraccion del tamano de arriba.
const SHADOW_OFFSET: float = 0.05
const SHADOW_COLOR: Color = Color(0.0, 0.02, 0.08, 0.75)
const COLOR_TEXT: Color = UiTheme.COLOR_TITLE

var _top_size: int = DEFAULT_TOP_SIZE


func _init(top_size: int = DEFAULT_TOP_SIZE) -> void:
	name = "Logo"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_size = top_size


## Cambia el tamano del logo (el de la letra de la linea de arriba).
func set_top_size(top_size: int) -> void:
	_top_size = maxi(top_size, 1)
	update_minimum_size()
	queue_redraw()


func get_top_size() -> int:
	return _top_size


## Tamano de letra de BRAWL: el que hace que mida lo mismo de ancho que SUPER STICK.
func get_bottom_size() -> int:
	var font: Font = UiTheme.get_title_font()
	var top: float = font.get_string_size(TOP_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _top_size).x
	var bottom: float = font \
			.get_string_size(BOTTOM_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _top_size) \
			.x
	if bottom <= 0.0:
		return _top_size
	return floori(_top_size * top / bottom)


## Ancho de cada linea a su tamano: [arriba, abajo].
func get_line_widths() -> PackedFloat32Array:
	var font: Font = UiTheme.get_title_font()
	return PackedFloat32Array(
		[
			font.get_string_size(TOP_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _top_size).x,
			font.get_string_size(BOTTOM_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1.0, get_bottom_size()).x,
		]
	)


## Medidas de la corona (ancho y alto).
func get_crown_size() -> Vector2:
	var width: float = _top_size * CROWN_WIDTH
	return Vector2(width, width * Crown.ICON_ASPECT)


func _get_minimum_size() -> Vector2:
	var widths: PackedFloat32Array = get_line_widths()
	var shadow: float = _top_size * SHADOW_OFFSET
	return Vector2(
		maxf(widths[0], widths[1]) + _crown_overhang() + shadow,
		_crown_room() + (_top_size + get_bottom_size()) * CAP_HEIGHT + _top_size * LINE_GAP + shadow,
	)


func _draw() -> void:
	var font: Font = UiTheme.get_title_font()
	var bottom_size: int = get_bottom_size()
	var widths: PackedFloat32Array = get_line_widths()
	var content: Vector2 = get_combined_minimum_size()
	var origin: Vector2 = ((size - content) * 0.5).floor()
	var left: float = origin.x + _crown_overhang()
	var top_base: float = origin.y + _crown_room() + _top_size * CAP_HEIGHT
	var bottom_base: float = top_base + _top_size * LINE_GAP + bottom_size * CAP_HEIGHT
	var top_at: Vector2 = Vector2(left + (maxf(widths[0], widths[1]) - widths[0]) * 0.5, top_base)
	var bottom_at: Vector2 = Vector2(
		left + (maxf(widths[0], widths[1]) - widths[1]) * 0.5,
		bottom_base,
	)
	var s_width: float = font.get_string_size("S", HORIZONTAL_ALIGNMENT_LEFT, -1.0, _top_size).x
	var crown_base: Vector2 = Vector2(
		top_at.x + s_width * 0.5,
		top_base - _top_size * (CAP_HEIGHT + CROWN_GAP),
	)
	var shadow: Vector2 = Vector2.ONE * _top_size * SHADOW_OFFSET
	for pass_index: int in 2:
		var offset: Vector2 = shadow if pass_index == 0 else Vector2.ZERO
		var text_color: Color = SHADOW_COLOR if pass_index == 0 else COLOR_TEXT
		draw_string(
			font,
			top_at + offset,
			TOP_TEXT,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			_top_size,
			text_color,
		)
		draw_string(
			font,
			bottom_at + offset,
			BOTTOM_TEXT,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			bottom_size,
			text_color,
		)
		_draw_crown(crown_base + offset, pass_index == 0)
	draw_set_transform(Vector2.ZERO)


## La corona con la base centrada en `base` y ladeada; en la pasada de la sombra, de un solo color.
func _draw_crown(base: Vector2, is_shadow: bool) -> void:
	var crown: Vector2 = get_crown_size()
	draw_set_transform(base, CROWN_TILT)
	draw_colored_polygon(Crown.make_points(crown), SHADOW_COLOR if is_shadow else Crown.COLOR)
	var band: float = crown.y * Crown.BAND_FRACTION
	draw_rect(
		Rect2(-crown.x * 0.5, -band, crown.x, band),
		SHADOW_COLOR if is_shadow else Crown.COLOR_BAND,
	)
	draw_set_transform(Vector2.ZERO)


## Sitio que deja arriba la corona (sale por encima de la linea de arriba).
func _crown_room() -> float:
	return get_crown_size().y + _top_size * CROWN_GAP + get_crown_size().x * absf(sin(CROWN_TILT))


## Lo que la corona ladeada asoma por la izquierda de la S.
func _crown_overhang() -> float:
	return get_crown_size().x * 0.5
