class_name GraveSkin
extends LevelSkin
## Aspecto de los mapas de Halloween (sub-fase 10f, docs/ESTILO.md "Arte definitivo"): los solidos son
## piedra vieja de cementerio en losas grandes, con grietas, tierra oscura arriba (donde se pisa) y
## telaranas en las esquinas de arriba de los bloques altos; las atravesables, tablones podridos con
## huecos entre ellos y alguna punta rota. Todo por codigo y sin azar: las losas, las grietas y los
## tablones salen de la posicion de cada pieza (LevelSkin.noise), asi que el mismo mapa se ve siempre
## igual. Solo cambia el dibujo: la colision sigue siendo el rectangulo de la pieza.
##
## Los colores son propios: los de set_colors se guardan pero no se usan. El relleno tiene la
## luminancia del gris de siempre (~0.08), asi que un jugador se ve igual de bien encima.

const STONE: Color = Color(0.33, 0.30, 0.36)
const STONE_DARK: Color = Color(0.26, 0.235, 0.29)
const STONE_LIGHT: Color = Color(0.40, 0.37, 0.43)
const JOINT: Color = Color(0.14, 0.12, 0.16)
const CRACK: Color = Color(0.17, 0.15, 0.19)
const EARTH: Color = Color(0.21, 0.18, 0.19)
const EARTH_SPECK: Color = Color(0.30, 0.26, 0.27)
const WEB: Color = Color(0.70, 0.68, 0.74, 0.55)
const PLANK: Color = Color(0.40, 0.34, 0.30)
const PLANK_LIGHT: Color = Color(0.48, 0.42, 0.37)
const PLANK_DARK: Color = Color(0.20, 0.17, 0.16)
## Losas: alto de cada fila y ancho (entre que valores), en px.
const SLAB_HEIGHT: float = 52.0
const SLAB_MIN: float = 90.0
const SLAB_MAX: float = 180.0
const TONE_SPREAD: float = 0.6
## Grietas: que parte de las losas tiene una y cuantos quiebros.
const CRACK_SHARE: float = 0.4
const CRACK_STEPS: int = 4
const JOINT_WIDTH: float = 2.0
const HIGHLIGHT_WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 2.0
## Tierra de arriba: alto y cada cuanto una mota.
const EARTH_HEIGHT: float = 8.0
const SPECK_EVERY: float = 22.0
## Telaranas: tamano y desde que alto de bloque salen.
const WEB_SIZE: float = 30.0
const WEB_MIN_HEIGHT: float = 80.0
const WEB_SPOKES: int = 4
const WEB_RINGS: int = 3
## Tablones: largo (entre que valores), hueco entre dos y que parte acaba en punta rota.
const PLANK_MIN: float = 46.0
const PLANK_MAX: float = 96.0
const PLANK_GAP: Vector2 = Vector2(2.0, 7.0)
const BROKEN_SHARE: float = 0.3


func draw_solid(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, JOINT)
	var key: int = key_of(rect)
	var row: int = 0
	var y: float = rect.position.y + EARTH_HEIGHT
	while y < rect.end.y - 1.0:
		var bottom: float = minf(y + SLAB_HEIGHT, rect.end.y)
		var x: float = rect.position.x
		var width: float = lerpf(SLAB_MIN, SLAB_MAX, noise(key, row * 13 + 1))
		if row % 2 == 1:
			width *= 0.55
		var turn: int = 0
		while x < rect.end.x - 0.5:
			var right: float = minf(x + width, rect.end.x)
			if rect.end.x - right < SLAB_MIN * 0.4:
				right = rect.end.x
			_draw_slab(canvas, Rect2(x, y, right - x, bottom - y), key + turn, row)
			turn += 1
			x = right
			width = lerpf(SLAB_MIN, SLAB_MAX, noise(key + turn, row * 13 + 2))
		y = bottom
		row += 1
	_draw_earth(canvas, rect, key)
	if rect.size.y >= WEB_MIN_HEIGHT and rect.size.x >= WEB_SIZE * 3.0:
		var top: float = rect.position.y + EARTH_HEIGHT
		_draw_web(canvas, Vector2(rect.position.x, top), 1.0)
		_draw_web(canvas, Vector2(rect.end.x, top), -1.0)
	canvas.draw_rect(rect, JOINT, false, OUTLINE_WIDTH)


func draw_oneway(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(PLANK, ONEWAY_BODY_ALPHA))
	var key: int = key_of(rect)
	var top: float = rect.position.y
	var bottom: float = rect.position.y + ONEWAY_SLAB_HEIGHT
	var x: float = rect.position.x
	var turn: int = 0
	while x < rect.end.x - 1.0:
		var right: float = minf(x + lerpf(PLANK_MIN, PLANK_MAX, noise(key + turn, 1)), rect.end.x)
		if rect.end.x - right < PLANK_MIN * 0.5:
			right = rect.end.x
		var broken: bool = right < rect.end.x and noise(key + turn, 2) < BROKEN_SHARE
		_draw_plank(canvas, x, right, top, bottom, broken)
		turn += 1
		x = right + (
			lerpf(PLANK_GAP.x, PLANK_GAP.y, noise(key + turn, 3)) if right < rect.end.x else 0.0
		)


## Una losa: su tono, brillo arriba y, a veces, una grieta en zigzag.
func _draw_slab(canvas: CanvasItem, slab: Rect2, key: int, row: int) -> void:
	var inner: Rect2 = slab.grow(-JOINT_WIDTH * 0.5)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	canvas.draw_rect(inner, STONE.lerp(STONE_DARK, noise(key, row * 13 + 3) * TONE_SPREAD))
	canvas.draw_line(
		inner.position + Vector2(0.0, 1.0),
		Vector2(inner.end.x, inner.position.y + 1.0),
		STONE_LIGHT,
		HIGHLIGHT_WIDTH,
	)
	if noise(key, row * 13 + 4) >= CRACK_SHARE or inner.size.y < 20.0 or inner.size.x < 30.0:
		return
	var points: PackedVector2Array = PackedVector2Array()
	var start_x: float = inner.position.x + inner.size.x * (0.2 + noise(key, row * 13 + 5) * 0.6)
	for bend: int in CRACK_STEPS + 1:
		var t: float = float(bend) / CRACK_STEPS
		var sway: float = (noise(key + bend, row * 13 + 6) - 0.5) * 16.0
		var px: float = clampf(start_x + sway, inner.position.x + 2.0, inner.end.x - 2.0)
		points.append(Vector2(px, inner.position.y + 3.0 + (inner.size.y - 6.0) * t * 0.8))
	canvas.draw_polyline(points, CRACK, JOINT_WIDTH)


## Tierra oscura arriba (donde se pisa), con motas.
func _draw_earth(canvas: CanvasItem, rect: Rect2, key: int) -> void:
	var band: Rect2 = Rect2(rect.position, Vector2(rect.size.x, minf(EARTH_HEIGHT, rect.size.y)))
	canvas.draw_rect(band, EARTH)
	if band.size.y < EARTH_HEIGHT:
		return
	var x: float = band.position.x + SPECK_EVERY * noise(key, 40)
	var turn: int = 0
	while x < band.end.x - 3.0:
		var y: float = band.position.y + 2.0 + noise(key + turn, 41) * (band.size.y - 4.0)
		canvas.draw_rect(Rect2(Vector2(x, y), Vector2(3.0, 2.0)), EARTH_SPECK)
		turn += 1
		x += SPECK_EVERY * (0.5 + noise(key + turn, 42))


## Telarana en una esquina de arriba: radios desde la esquina y hilos entre ellos. `side` es 1 en la
## esquina izquierda (se abre a la derecha) y -1 en la derecha.
func _draw_web(canvas: CanvasItem, corner: Vector2, side: float) -> void:
	var spokes: PackedVector2Array = PackedVector2Array()
	for spoke: int in WEB_SPOKES:
		var angle: float = PI * 0.5 * spoke / (WEB_SPOKES - 1)
		var direction: Vector2 = Vector2(cos(angle) * side, sin(angle))
		spokes.append(direction)
		canvas.draw_line(corner, corner + direction * WEB_SIZE, WEB, 1.0)
	for ring: int in WEB_RINGS:
		var reach: float = WEB_SIZE * (ring + 1) / (WEB_RINGS + 0.5)
		var points: PackedVector2Array = PackedVector2Array()
		for direction: Vector2 in spokes:
			points.append(corner + direction * reach)
		canvas.draw_polyline(points, WEB, 1.0)


## Un tablon de `left` a `right`; si esta roto, acaba en punta.
func _draw_plank(
	canvas: CanvasItem,
	left: float,
	right: float,
	top: float,
	bottom: float,
	broken: bool,
) -> void:
	var outline: PackedVector2Array = PackedVector2Array([Vector2(left, top), Vector2(right, top)])
	if broken:
		outline.append(Vector2(right - 6.0, (top + bottom) * 0.5))
		outline.append(Vector2(right - 2.0, bottom))
	else:
		outline.append(Vector2(right, bottom))
	outline.append(Vector2(left, bottom))
	canvas.draw_colored_polygon(outline, PLANK)
	canvas.draw_line(
		Vector2(left, top + 1.0),
		Vector2(right, top + 1.0),
		PLANK_LIGHT,
		HIGHLIGHT_WIDTH,
	)
	var closed: PackedVector2Array = outline.duplicate()
	closed.append(outline[0])
	canvas.draw_polyline(closed, PLANK_DARK, OUTLINE_WIDTH)
	var nail: Vector2 = Vector2(left + 5.0, (top + bottom) * 0.5 - 1.0)
	canvas.draw_rect(Rect2(nail, Vector2(2.0, 2.0)), PLANK_DARK)
