class_name BasaltSkin
extends LevelSkin
## Aspecto de los mapas de la Lava (sub-fase 10e, docs/ESTILO.md "Arte definitivo"): los solidos son
## roca de basalto en columnas verticales, con alguna grieta horizontal y unas pocas grietas que
## brillan de lava, y una costra chamuscada arriba (donde se pisa) con brasas; las atravesables, una
## losa de costra enfriada con un hilo de lava por debajo. Todo por codigo y sin azar: las columnas y
## las grietas salen de la posicion de cada pieza (LevelSkin.noise), asi que el mismo mapa se ve siempre
## igual. Solo cambia el dibujo: la colision sigue siendo el rectangulo de la pieza.
##
## Los colores son propios: los de set_colors se guardan pero no se usan. El relleno tiene la
## luminancia del gris de siempre (~0.08), asi que un jugador se ve igual de bien encima. Lo que brilla
## es fino y no va donde se pisa.

const ROCK: Color = Color(0.35, 0.29, 0.27)
const ROCK_DARK: Color = Color(0.27, 0.22, 0.21)
const ROCK_LIGHT: Color = Color(0.42, 0.35, 0.32)
const SEAM: Color = Color(0.13, 0.10, 0.10)
const CRUST: Color = Color(0.23, 0.19, 0.18)
const EMBER: Color = Color(0.95, 0.45, 0.14)
const GLOW: Color = Color(0.98, 0.50, 0.12)
const SLAB: Color = Color(0.26, 0.21, 0.20)
## Columnas: ancho (entre que valores) y cuanto puede oscurecerse cada una.
const COLUMN_MIN: float = 38.0
const COLUMN_MAX: float = 78.0
const TONE_SPREAD: float = 0.7
## Grietas horizontales: cada cuanto (alto) y que parte de las columnas tiene una en cada tramo.
const CRACK_EVERY: float = 70.0
const CRACK_SHARE: float = 0.45
## Grietas de lava: cuantas por cada 1000 px de ancho, cuantos quiebros y su ancho.
const GLOW_PER_1000: float = 3.0
const GLOW_STEPS: int = 5
const GLOW_WIDTH: float = 2.0
## Costra de arriba y brasas (cada cuanto, en px de media).
const CRUST_HEIGHT: float = 7.0
const EMBER_EVERY: float = 46.0
const EMBER_SIZE: float = 2.0
const SEAM_WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 2.0


func draw_solid(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, SEAM)
	var key: int = key_of(rect)
	var top: float = rect.position.y + CRUST_HEIGHT
	var x: float = rect.position.x
	var turn: int = 0
	while x < rect.end.x - 0.5:
		var right: float = minf(x + lerpf(COLUMN_MIN, COLUMN_MAX, noise(key + turn, 1)), rect.end.x)
		if rect.end.x - right < COLUMN_MIN * 0.5:
			right = rect.end.x
		_draw_column(canvas, Rect2(x, top, right - x, rect.end.y - top), key + turn)
		turn += 1
		x = right
	_draw_glow(canvas, rect, key)
	_draw_crust(canvas, rect, key)
	canvas.draw_rect(rect, SEAM, false, OUTLINE_WIDTH)


func draw_oneway(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(SLAB, ONEWAY_BODY_ALPHA))
	var slab: Rect2 = Rect2(rect.position, Vector2(rect.size.x, ONEWAY_SLAB_HEIGHT))
	canvas.draw_rect(slab, SLAB)
	canvas.draw_line(
		slab.position + Vector2(0.0, 1.0),
		Vector2(slab.end.x, slab.position.y + 1.0),
		ROCK_LIGHT,
		SEAM_WIDTH,
	)
	canvas.draw_line(
		Vector2(slab.position.x + 3.0, slab.end.y - 1.0),
		Vector2(slab.end.x - 3.0, slab.end.y - 1.0),
		GLOW,
		GLOW_WIDTH,
	)
	var key: int = key_of(rect)
	var x: float = slab.position.x + lerpf(COLUMN_MIN, COLUMN_MAX, noise(key, 3))
	var turn: int = 0
	while x < slab.end.x - COLUMN_MIN * 0.5:
		var lean: float = (noise(key + turn, 4) - 0.5) * 8.0
		canvas.draw_line(
			Vector2(x, slab.position.y + 2.0),
			Vector2(x + lean, slab.end.y - 2.0),
			SEAM,
			SEAM_WIDTH,
		)
		turn += 1
		x += lerpf(COLUMN_MIN, COLUMN_MAX, noise(key + turn, 5)) * 1.5
	canvas.draw_rect(slab, SEAM, false, OUTLINE_WIDTH)


## Una columna: su tono, un brillo a la izquierda y alguna grieta horizontal.
func _draw_column(canvas: CanvasItem, column: Rect2, key: int) -> void:
	var inner: Rect2 = column.grow_individual(-1.0, 0.0, -1.0, 0.0)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	canvas.draw_rect(inner, ROCK.lerp(ROCK_DARK, noise(key, 2) * TONE_SPREAD))
	canvas.draw_line(
		inner.position + Vector2(1.0, 0.0),
		Vector2(inner.position.x + 1.0, inner.end.y),
		ROCK_LIGHT,
		SEAM_WIDTH,
	)
	var y: float = inner.position.y + CRACK_EVERY * (0.5 + noise(key, 6))
	var step: int = 0
	while y < inner.end.y - 6.0:
		if noise(key + step, 7) < CRACK_SHARE:
			var tilt: float = (noise(key + step, 8) - 0.5) * 10.0
			canvas.draw_line(
				Vector2(inner.position.x, y - tilt * 0.5),
				Vector2(inner.end.x, y + tilt * 0.5),
				SEAM,
				SEAM_WIDTH,
			)
		step += 1
		y += CRACK_EVERY * (0.7 + noise(key + step, 9) * 0.6)


## Unas pocas grietas de lava en zigzag, por debajo de la costra.
func _draw_glow(canvas: CanvasItem, rect: Rect2, key: int) -> void:
	var room: float = rect.size.y - CRUST_HEIGHT - 12.0
	if room < 24.0:
		return
	var count: int = maxi(1, roundi(rect.size.x / 1000.0 * GLOW_PER_1000))
	for crack: int in count:
		var start: Vector2 = Vector2(
			rect.position.x + rect.size.x * (crack + 0.2 + noise(key + crack, 20) * 0.6) / count,
			rect.position.y + CRUST_HEIGHT + 8.0 + room * noise(key + crack, 21) * 0.5,
		)
		var points: PackedVector2Array = PackedVector2Array([start])
		var length: float = minf(room * 0.5, 80.0)
		for bend: int in GLOW_STEPS:
			var previous: Vector2 = points[points.size() - 1]
			var sway: float = (noise(key + crack, 22 + bend) - 0.5) * 18.0
			var next: Vector2 = previous + Vector2(sway, length / GLOW_STEPS)
			next.x = clampf(next.x, rect.position.x + 4.0, rect.end.x - 4.0)
			points.append(next)
		canvas.draw_polyline(points, GLOW, GLOW_WIDTH)


## Costra chamuscada arriba (donde se pisa), con brasas sueltas.
func _draw_crust(canvas: CanvasItem, rect: Rect2, key: int) -> void:
	var band: Rect2 = Rect2(rect.position, Vector2(rect.size.x, minf(CRUST_HEIGHT, rect.size.y)))
	canvas.draw_rect(band, CRUST)
	canvas.draw_line(
		band.position + Vector2(0.0, 1.0),
		Vector2(band.end.x, band.position.y + 1.0),
		ROCK_LIGHT,
		SEAM_WIDTH,
	)
	if band.size.y < CRUST_HEIGHT:
		return
	var x: float = band.position.x + EMBER_EVERY * noise(key, 30)
	var turn: int = 0
	while x < band.end.x - EMBER_SIZE:
		var y: float = band.position.y + 3.0 + noise(key + turn, 31) * (
			band.size.y - 3.0 - EMBER_SIZE
		)
		canvas.draw_rect(Rect2(Vector2(x, y), Vector2.ONE * EMBER_SIZE), EMBER)
		turn += 1
		x += EMBER_EVERY * (0.5 + noise(key + turn, 32))
