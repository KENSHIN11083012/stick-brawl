class_name LabSkin
extends LevelSkin
## Aspecto de los mapas del Laser (sub-fase 10d, docs/ESTILO.md "Arte definitivo"): los solidos son
## bloques de laboratorio en paneles con las esquinas achaflanadas, alguna luz de estado y una franja
## clara arriba (donde se pisa) con una linea de neon debajo; las atravesables, una plataforma de luz
## solida (translucida, con un emisor en cada punta). Todo por codigo y sin azar: los paneles y las
## luces salen de la posicion de cada pieza (LevelSkin.noise), asi que el mismo mapa se ve siempre
## igual. Solo cambia el dibujo: la colision sigue siendo el rectangulo de la pieza.
##
## Los colores son propios: los de set_colors se guardan pero no se usan. El relleno tiene la
## luminancia del gris de siempre (~0.08), asi que un jugador se ve igual de bien encima. El neon es
## fino y va debajo de la franja de arriba, no donde se pisa.

const PANEL: Color = Color(0.30, 0.29, 0.36)
const PANEL_EDGE: Color = Color(0.38, 0.37, 0.45)
const SEAM: Color = Color(0.14, 0.13, 0.18)
const TOP: Color = Color(0.52, 0.51, 0.60)
const NEON: Color = Color(0.40, 0.80, 0.88)
const LIGHTS: Array[Color] = [
	Color(0.40, 0.80, 0.88),
	Color(0.85, 0.40, 0.75),
	Color(0.55, 0.85, 0.45),
]
const LIGHT_OFF: Color = Color(0.20, 0.19, 0.25)
const HARD_LIGHT: Color = Color(0.55, 0.80, 0.90, 0.55)
const HARD_LIGHT_EDGE: Color = Color(0.75, 0.92, 0.98)
const EMITTER: Color = Color(0.32, 0.31, 0.38)
## Paneles: alto de cada fila, ancho (entre que valores), chaflan y margen.
const PANEL_HEIGHT: float = 56.0
const PANEL_MIN: float = 90.0
const PANEL_MAX: float = 170.0
const CHAMFER: float = 7.0
const INSET: float = 3.0
## Luces de estado: tamano y que parte de los paneles lleva una (encendida o no).
const LIGHT_SIZE: Vector2 = Vector2(8.0, 4.0)
const LIGHT_SHARE: float = 0.4
const LIGHT_ON_SHARE: float = 0.6
## Franja de arriba y neon.
const TOP_HEIGHT: float = 7.0
const NEON_WIDTH: float = 2.0
const SEAM_WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 2.0
## Plataforma de luz: ancho de cada emisor.
const EMITTER_WIDTH: float = 10.0


func draw_solid(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, SEAM)
	var key: int = key_of(rect)
	var row: int = 0
	var y: float = rect.position.y + TOP_HEIGHT + NEON_WIDTH
	while y < rect.end.y - 1.0:
		var bottom: float = minf(y + PANEL_HEIGHT, rect.end.y)
		var x: float = rect.position.x
		var width: float = lerpf(PANEL_MIN, PANEL_MAX, noise(key, row * 11 + 1))
		if row % 2 == 1:
			width *= 0.6
		var turn: int = 0
		while x < rect.end.x - 0.5:
			var right: float = minf(x + width, rect.end.x)
			if rect.end.x - right < PANEL_MIN * 0.4:
				right = rect.end.x
			_draw_panel(canvas, Rect2(x, y, right - x, bottom - y), key + turn, row)
			turn += 1
			x = right
			width = lerpf(PANEL_MIN, PANEL_MAX, noise(key + turn, row * 11 + 2))
		y = bottom
		row += 1
	var band: Rect2 = Rect2(rect.position, Vector2(rect.size.x, minf(TOP_HEIGHT, rect.size.y)))
	canvas.draw_rect(band, TOP)
	if rect.size.y > TOP_HEIGHT + NEON_WIDTH:
		var neon_y: float = rect.position.y + TOP_HEIGHT + NEON_WIDTH * 0.5
		canvas.draw_line(
			Vector2(rect.position.x, neon_y),
			Vector2(rect.end.x, neon_y),
			NEON,
			NEON_WIDTH,
		)
	canvas.draw_rect(rect, SEAM, false, OUTLINE_WIDTH)


func draw_oneway(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(HARD_LIGHT, ONEWAY_BODY_ALPHA))
	var slab: Rect2 = Rect2(rect.position, Vector2(rect.size.x, ONEWAY_SLAB_HEIGHT))
	var light: Rect2 = slab.grow_individual(-EMITTER_WIDTH, -3.0, -EMITTER_WIDTH, -3.0)
	if light.size.x > 0.0:
		canvas.draw_rect(light, HARD_LIGHT)
		canvas.draw_line(
			light.position,
			Vector2(light.end.x, light.position.y),
			HARD_LIGHT_EDGE,
			NEON_WIDTH,
		)
	for left: float in [slab.position.x, slab.end.x - EMITTER_WIDTH]:
		var emitter: Rect2 = Rect2(left, slab.position.y, EMITTER_WIDTH, slab.size.y)
		canvas.draw_rect(emitter, EMITTER)
		canvas.draw_rect(emitter, SEAM, false, OUTLINE_WIDTH)


## Un panel achaflanado, con un borde claro arriba y, a veces, una luz de estado.
func _draw_panel(canvas: CanvasItem, panel: Rect2, key: int, row: int) -> void:
	var inner: Rect2 = panel.grow(-INSET * 0.5)
	if inner.size.x < CHAMFER * 2.0 + 2.0 or inner.size.y < CHAMFER * 2.0 + 2.0:
		if inner.size.x > 0.0 and inner.size.y > 0.0:
			canvas.draw_rect(inner, PANEL)
		return
	var a: Vector2 = inner.position
	var b: Vector2 = inner.end
	var outline: PackedVector2Array = PackedVector2Array(
		[
			Vector2(a.x + CHAMFER, a.y),
			Vector2(b.x - CHAMFER, a.y),
			Vector2(b.x, a.y + CHAMFER),
			Vector2(b.x, b.y - CHAMFER),
			Vector2(b.x - CHAMFER, b.y),
			Vector2(a.x + CHAMFER, b.y),
			Vector2(a.x, b.y - CHAMFER),
			Vector2(a.x, a.y + CHAMFER),
		]
	)
	canvas.draw_colored_polygon(outline, PANEL)
	canvas.draw_line(outline[0], outline[1], PANEL_EDGE, SEAM_WIDTH)
	if noise(key, row * 11 + 3) >= LIGHT_SHARE:
		return
	var color: Color = LIGHT_OFF
	if noise(key, row * 11 + 4) < LIGHT_ON_SHARE:
		color = LIGHTS[int(noise(key, row * 11 + 5) * LIGHTS.size()) % LIGHTS.size()]
	var spot: Vector2 = Vector2(b.x - CHAMFER - LIGHT_SIZE.x - 4.0, a.y + CHAMFER)
	canvas.draw_rect(Rect2(spot, LIGHT_SIZE), color)
