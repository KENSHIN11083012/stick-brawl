class_name WoodSkin
extends LevelSkin
## Aspecto de los mapas del Bosque (sub-fase 10a, docs/ESTILO.md "Arte definitivo"): los solidos son
## bloques de tablones de madera con musgo arriba (donde se pisa) y las atravesables, una tabla
## clavada. Todo por codigo y sin azar: las juntas y las vetas salen de la posicion de cada pieza
## (_noise), asi que el mismo mapa se ve siempre igual. Solo cambia el dibujo: la colision sigue
## siendo el rectangulo de la pieza.
##
## Los colores son propios (madera y musgo): los de set_colors (los que pone FxRig a partir de
## BackdropDesign) se guardan pero no se usan. El relleno tiene la luminancia del gris de siempre
## (~0.08), asi que un jugador se ve igual de bien encima.

const WOOD: Color = Color(0.40, 0.29, 0.20)
const GRAIN: Color = Color(0.31, 0.22, 0.15)
const SEAM: Color = Color(0.17, 0.115, 0.08)
const MOSS: Color = Color(0.36, 0.50, 0.28)
const MOSS_SHADE: Color = Color(0.25, 0.37, 0.20)
const PLANK: Color = Color(0.50, 0.37, 0.25)
const PLANK_LIGHT: Color = Color(0.60, 0.46, 0.32)
const PLANK_SEAM: Color = Color(0.27, 0.19, 0.13)
## Solidos: alto de cada fila de tablones y largo de un tablon (entre que valores), en px.
const BOARD_HEIGHT: float = 34.0
const BOARD_MIN: float = 120.0
const BOARD_MAX: float = 240.0
## Vetas: trozos de linea a media tabla, de este largo y con estos huecos.
const GRAIN_MIN: float = 30.0
const GRAIN_MAX: float = 100.0
const GRAIN_GAP_MIN: float = 18.0
const GRAIN_GAP_MAX: float = 58.0
const GRAIN_WIDTH: float = 2.0
const GRAIN_MARGIN: float = 8.0
const SEAM_WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 2.0
## Musgo: alto de la franja de arriba y gotas que cuelgan de ella (cada cuanto, ancho y largo).
const MOSS_HEIGHT: float = 6.0
const DRIP_EVERY_MIN: float = 40.0
const DRIP_EVERY_MAX: float = 110.0
const DRIP_WIDTH_MIN: float = 6.0
const DRIP_WIDTH_MAX: float = 16.0
const DRIP_LENGTH_MIN: float = 3.0
const DRIP_LENGTH_MAX: float = 9.0
## Atravesables: largo de cada tabla y tamano de los clavos.
const PLANK_MIN: float = 70.0
const PLANK_MAX: float = 140.0
const NAIL_SIZE: float = 3.0
const NAIL_INSET: float = 6.0
const PLANK_EDGE_WIDTH: float = 2.0


func draw_solid(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, WOOD)
	var key: int = _key_of(rect)
	var top: float = rect.position.y + MOSS_HEIGHT
	var row: int = 0
	var y: float = top
	while y < rect.end.y:
		var bottom: float = minf(y + BOARD_HEIGHT, rect.end.y)
		_draw_grain(canvas, rect, key, row, y, bottom)
		# Juntas entre tablones de esta fila, a tresbolillo con la de arriba.
		var seam_x: float = rect.position.x + lerpf(BOARD_MIN, BOARD_MAX, _noise(key, row * 7 + 1))
		if row % 2 == 1:
			seam_x -= BOARD_MIN * 0.5
		var turn: int = 0
		while seam_x < rect.end.x - BOARD_MIN * 0.25:
			canvas.draw_line(Vector2(seam_x, y), Vector2(seam_x, bottom), SEAM, SEAM_WIDTH)
			turn += 1
			seam_x += lerpf(BOARD_MIN, BOARD_MAX, _noise(key + turn, row * 7 + 2))
		if bottom < rect.end.y:
			canvas.draw_line(
				Vector2(rect.position.x, bottom),
				Vector2(rect.end.x, bottom),
				SEAM,
				SEAM_WIDTH,
			)
		y = bottom
		row += 1
	canvas.draw_rect(rect, SEAM, false, OUTLINE_WIDTH)
	_draw_moss(canvas, rect, key)


func draw_oneway(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(PLANK, ONEWAY_BODY_ALPHA))
	var slab: Rect2 = Rect2(rect.position, Vector2(rect.size.x, ONEWAY_SLAB_HEIGHT))
	canvas.draw_rect(slab, PLANK)
	canvas.draw_line(
		slab.position + Vector2(0.0, 1.0),
		Vector2(slab.end.x, slab.position.y + 1.0),
		PLANK_LIGHT,
		PLANK_EDGE_WIDTH,
	)
	var key: int = _key_of(rect)
	var x: float = rect.position.x + lerpf(PLANK_MIN, PLANK_MAX, _noise(key, 3))
	var turn: int = 0
	while x < rect.end.x - PLANK_MIN * 0.4:
		canvas.draw_line(
			Vector2(x, slab.position.y),
			Vector2(x, slab.end.y),
			PLANK_SEAM,
			SEAM_WIDTH,
		)
		for side: float in [-1.0, 1.0]:
			var nail: Vector2 = Vector2(x + side * NAIL_INSET, slab.position.y + slab.size.y * 0.5)
			canvas.draw_rect(
				Rect2(nail - Vector2.ONE * NAIL_SIZE * 0.5, Vector2.ONE * NAIL_SIZE),
				PLANK_SEAM,
			)
		turn += 1
		x += lerpf(PLANK_MIN, PLANK_MAX, _noise(key + turn, 5))
	canvas.draw_rect(slab, PLANK_SEAM, false, PLANK_EDGE_WIDTH)


## Una veta por fila: trozos de linea a una altura que cambia de una fila a otra.
func _draw_grain(
	canvas: CanvasItem,
	rect: Rect2,
	key: int,
	row: int,
	top: float,
	bottom: float,
) -> void:
	var grain_y: float = top + (bottom - top) * lerpf(0.35, 0.65, _noise(key, row * 7 + 3))
	if bottom - top < BOARD_HEIGHT * 0.5:
		return
	var right: float = rect.end.x - GRAIN_MARGIN
	var x: float = rect.position.x + GRAIN_MARGIN + GRAIN_GAP_MAX * _noise(key, row * 7 + 4)
	var piece: int = 0
	while x < right:
		var x_end: float = minf(
			x + lerpf(GRAIN_MIN, GRAIN_MAX, _noise(key + piece, row * 7 + 5)),
			right,
		)
		canvas.draw_line(Vector2(x, grain_y), Vector2(x_end, grain_y), GRAIN, GRAIN_WIDTH)
		piece += 1
		x = x_end + lerpf(GRAIN_GAP_MIN, GRAIN_GAP_MAX, _noise(key + piece, row * 7 + 6))


## Franja de musgo arriba (donde se pisa) y gotas cortas que cuelgan de ella.
func _draw_moss(canvas: CanvasItem, rect: Rect2, key: int) -> void:
	var height: float = minf(MOSS_HEIGHT, rect.size.y)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, height)), MOSS)
	if rect.size.y <= MOSS_HEIGHT + DRIP_LENGTH_MAX:
		return
	var turn: int = 0
	var x: float = rect.position.x + lerpf(DRIP_EVERY_MIN, DRIP_EVERY_MAX, _noise(key, 11))
	while x < rect.end.x - DRIP_WIDTH_MAX:
		var width: float = lerpf(DRIP_WIDTH_MIN, DRIP_WIDTH_MAX, _noise(key + turn, 12))
		var length: float = lerpf(DRIP_LENGTH_MIN, DRIP_LENGTH_MAX, _noise(key + turn, 13))
		canvas.draw_rect(
			Rect2(Vector2(x, rect.position.y + height), Vector2(width, length)),
			MOSS_SHADE,
		)
		turn += 1
		x += lerpf(DRIP_EVERY_MIN, DRIP_EVERY_MAX, _noise(key + turn, 14))


## Numero propio de cada pieza, sacado de su posicion: el mismo mapa da siempre las mismas juntas.
static func _key_of(rect: Rect2) -> int:
	return roundi(rect.position.x) * 92821 + roundi(rect.position.y) * 68917


## Valor entre 0 y 1 que depende solo de `a` y `b` (un hash entero): sin estado y sin azar.
static func _noise(a: int, b: int) -> float:
	var value: int = (a * 73856093) ^ (b * 19349663)
	value = (value ^ (value >> 13)) * 1274126177
	value = value ^ (value >> 16)
	return float(value & 0xFFFF) / 65535.0
