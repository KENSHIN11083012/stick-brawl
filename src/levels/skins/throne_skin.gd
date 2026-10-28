class_name ThroneSkin
extends LevelSkin
## Aspecto de los mapas de los Jefes (sub-fase 10g, docs/ESTILO.md "Arte definitivo"): los solidos son
## losas grandes de piedra pulida con un reflejo en diagonal, rematadas arriba (donde se pisa) por una
## alfombra granate con un ribete dorado debajo; las atravesables, una losa con los cantos dorados y
## rombos de adorno. Todo por codigo y sin azar: las losas salen de la posicion de cada pieza
## (LevelSkin.noise), asi que el mismo mapa se ve siempre igual. Solo cambia el dibujo: la colision
## sigue siendo el rectangulo de la pieza.
##
## Los colores son propios: los de set_colors se guardan pero no se usan. El relleno tiene la
## luminancia del gris de siempre (~0.08), asi que un jugador se ve igual de bien encima. El dorado es
## una linea fina y va debajo de la alfombra, no donde se pisa.

const MARBLE: Color = Color(0.31, 0.27, 0.31)
const MARBLE_DARK: Color = Color(0.25, 0.215, 0.25)
const SHEEN: Color = Color(0.39, 0.35, 0.39)
const JOINT: Color = Color(0.13, 0.11, 0.13)
const CARPET: Color = Color(0.42, 0.11, 0.14)
const CARPET_LIGHT: Color = Color(0.52, 0.17, 0.20)
const GOLD: Color = Color(0.74, 0.57, 0.24)
const SLAB: Color = Color(0.34, 0.30, 0.34)
## Losas: alto de cada fila y ancho (entre que valores), en px.
const TILE_HEIGHT: float = 60.0
const TILE_MIN: float = 120.0
const TILE_MAX: float = 210.0
const TONE_SPREAD: float = 0.55
## Reflejo: que parte de las losas lo tiene y su ancho.
const SHEEN_SHARE: float = 0.5
const SHEEN_WIDTH: float = 3.0
const JOINT_WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 2.0
## Alfombra de arriba y ribete dorado.
const CARPET_HEIGHT: float = 7.0
const GOLD_WIDTH: float = 2.0
## Atravesables: cada cuanto un rombo y su tamano.
const DIAMOND_EVERY: float = 64.0
const DIAMOND_SIZE: float = 4.0


func draw_solid(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, JOINT)
	var key: int = key_of(rect)
	var row: int = 0
	var y: float = rect.position.y + CARPET_HEIGHT + GOLD_WIDTH
	while y < rect.end.y - 1.0:
		var bottom: float = minf(y + TILE_HEIGHT, rect.end.y)
		var x: float = rect.position.x
		var width: float = lerpf(TILE_MIN, TILE_MAX, noise(key, row * 17 + 1))
		if row % 2 == 1:
			width *= 0.5
		var turn: int = 0
		while x < rect.end.x - 0.5:
			var right: float = minf(x + width, rect.end.x)
			if rect.end.x - right < TILE_MIN * 0.4:
				right = rect.end.x
			_draw_tile(canvas, Rect2(x, y, right - x, bottom - y), key + turn, row)
			turn += 1
			x = right
			width = lerpf(TILE_MIN, TILE_MAX, noise(key + turn, row * 17 + 2))
		y = bottom
		row += 1
	var band: Rect2 = Rect2(rect.position, Vector2(rect.size.x, minf(CARPET_HEIGHT, rect.size.y)))
	canvas.draw_rect(band, CARPET)
	canvas.draw_line(
		band.position + Vector2(0.0, 1.0),
		Vector2(band.end.x, band.position.y + 1.0),
		CARPET_LIGHT,
		JOINT_WIDTH,
	)
	if rect.size.y > CARPET_HEIGHT + GOLD_WIDTH:
		var gold_y: float = rect.position.y + CARPET_HEIGHT + GOLD_WIDTH * 0.5
		canvas.draw_line(
			Vector2(rect.position.x, gold_y),
			Vector2(rect.end.x, gold_y),
			GOLD,
			GOLD_WIDTH,
		)
	canvas.draw_rect(rect, JOINT, false, OUTLINE_WIDTH)


func draw_oneway(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(SLAB, ONEWAY_BODY_ALPHA))
	var slab: Rect2 = Rect2(rect.position, Vector2(rect.size.x, ONEWAY_SLAB_HEIGHT))
	canvas.draw_rect(slab, SLAB)
	canvas.draw_line(
		slab.position + Vector2(0.0, 1.0),
		Vector2(slab.end.x, slab.position.y + 1.0),
		GOLD,
		GOLD_WIDTH,
	)
	canvas.draw_line(
		Vector2(slab.position.x, slab.end.y - 1.0),
		Vector2(slab.end.x, slab.end.y - 1.0),
		GOLD,
		GOLD_WIDTH,
	)
	var center_y: float = slab.position.y + slab.size.y * 0.5
	var x: float = slab.position.x + DIAMOND_EVERY * 0.5
	while x < slab.end.x - DIAMOND_SIZE:
		canvas.draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(x, center_y - DIAMOND_SIZE),
					Vector2(x + DIAMOND_SIZE, center_y),
					Vector2(x, center_y + DIAMOND_SIZE),
					Vector2(x - DIAMOND_SIZE, center_y),
				]
			),
			GOLD,
		)
		x += DIAMOND_EVERY
	canvas.draw_rect(slab, JOINT, false, OUTLINE_WIDTH)


## Una losa: su tono y, a veces, un reflejo en diagonal.
func _draw_tile(canvas: CanvasItem, tile: Rect2, key: int, row: int) -> void:
	var inner: Rect2 = tile.grow(-JOINT_WIDTH * 0.5)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	canvas.draw_rect(inner, MARBLE.lerp(MARBLE_DARK, noise(key, row * 17 + 3) * TONE_SPREAD))
	if noise(key, row * 17 + 4) >= SHEEN_SHARE or inner.size.x < 40.0 or inner.size.y < 24.0:
		return
	var start: float = inner.position.x + inner.size.x * (0.15 + noise(key, row * 17 + 5) * 0.4)
	var rise: float = inner.size.y - 8.0
	var run: float = minf(rise * 0.8, inner.end.x - 4.0 - start)
	if run <= 4.0:
		return
	canvas.draw_line(
		Vector2(start, inner.end.y - 4.0),
		Vector2(start + run, inner.end.y - 4.0 - rise * run / (rise * 0.8)),
		SHEEN,
		SHEEN_WIDTH,
	)
