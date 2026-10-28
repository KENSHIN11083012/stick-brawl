class_name StoneSkin
extends LevelSkin
## Aspecto de los mapas del Castillo (sub-fase 10c, docs/ESTILO.md "Arte definitivo"): los solidos son
## sillares de piedra en hiladas a tresbolillo, cada uno con su tono, un brillo arriba y alguna esquina
## desconchada, rematados por una hilada de losas mas clara donde se pisa; las atravesables, una viga
## de madera con flejes de hierro. Todo por codigo y sin azar: las juntas salen de la posicion de cada
## pieza (LevelSkin.noise), asi que el mismo mapa se ve siempre igual. Solo cambia el dibujo: la
## colision sigue siendo el rectangulo de la pieza.
##
## Los colores son propios: los de set_colors se guardan pero no se usan. El relleno tiene la
## luminancia del gris de siempre (~0.08), asi que un jugador se ve igual de bien encima.

const STONE: Color = Color(0.33, 0.31, 0.36)
const STONE_DARK: Color = Color(0.25, 0.235, 0.28)
const STONE_LIGHT: Color = Color(0.41, 0.39, 0.44)
const MORTAR: Color = Color(0.15, 0.14, 0.17)
const CAP: Color = Color(0.43, 0.41, 0.46)
const CAP_LIGHT: Color = Color(0.52, 0.50, 0.55)
const BEAM: Color = Color(0.42, 0.31, 0.22)
const BEAM_LIGHT: Color = Color(0.52, 0.40, 0.29)
const IRON: Color = Color(0.19, 0.19, 0.21)
const IRON_LIGHT: Color = Color(0.36, 0.36, 0.39)
## Sillares: alto de cada hilada y largo de un sillar (entre que valores), en px.
const COURSE_HEIGHT: float = 30.0
const STONE_MIN: float = 52.0
const STONE_MAX: float = 112.0
## Cuanto puede oscurecerse un sillar (0: todos iguales) y que parte tiene una esquina desconchada.
const TONE_SPREAD: float = 0.6
const CHIP_SHARE: float = 0.25
const CHIP_SIZE: float = 7.0
const JOINT_WIDTH: float = 2.0
const HIGHLIGHT_WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 2.0
## Losas de arriba: alto y largo de cada losa.
const CAP_HEIGHT: float = 9.0
const CAP_LENGTH: float = 64.0
## Atravesables: cada cuanto va un fleje y su ancho.
const STRAP_EVERY: float = 96.0
const STRAP_WIDTH: float = 7.0
const STRAP_RIVET: float = 2.0


func draw_solid(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, MORTAR)
	var key: int = key_of(rect)
	var row: int = 0
	var y: float = rect.position.y + CAP_HEIGHT
	while y < rect.end.y - 1.0:
		var bottom: float = minf(y + COURSE_HEIGHT, rect.end.y)
		var x: float = rect.position.x
		var length: float = lerpf(STONE_MIN, STONE_MAX, noise(key, row * 9 + 1))
		if row % 2 == 1:
			length *= 0.5
		var turn: int = 0
		while x < rect.end.x - 0.5:
			var right: float = minf(x + length, rect.end.x)
			if rect.end.x - right < STONE_MIN * 0.4:
				right = rect.end.x
			_draw_stone(canvas, Rect2(x, y, right - x, bottom - y), key + turn, row)
			turn += 1
			x = right
			length = lerpf(STONE_MIN, STONE_MAX, noise(key + turn, row * 9 + 2))
		y = bottom
		row += 1
	_draw_cap(canvas, rect, key)
	canvas.draw_rect(rect, MORTAR, false, OUTLINE_WIDTH)


func draw_oneway(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(BEAM, ONEWAY_BODY_ALPHA))
	var slab: Rect2 = Rect2(rect.position, Vector2(rect.size.x, ONEWAY_SLAB_HEIGHT))
	canvas.draw_rect(slab, BEAM)
	canvas.draw_line(
		slab.position + Vector2(0.0, 1.0),
		Vector2(slab.end.x, slab.position.y + 1.0),
		BEAM_LIGHT,
		HIGHLIGHT_WIDTH,
	)
	var x: float = slab.position.x + STRAP_EVERY * 0.5
	while x < slab.end.x - STRAP_WIDTH:
		var strap: Rect2 = Rect2(x - STRAP_WIDTH * 0.5, slab.position.y, STRAP_WIDTH, slab.size.y)
		canvas.draw_rect(strap, IRON)
		var rivet: Vector2 = Vector2.ONE * STRAP_RIVET
		var center: float = x - STRAP_RIVET * 0.5
		canvas.draw_rect(Rect2(Vector2(center, slab.position.y + 3.0), rivet), IRON_LIGHT)
		canvas.draw_rect(Rect2(Vector2(center, slab.end.y - 3.0 - STRAP_RIVET), rivet), IRON_LIGHT)
		x += STRAP_EVERY
	canvas.draw_rect(slab, IRON, false, OUTLINE_WIDTH)


## Un sillar: su tono, brillo arriba e izquierda y, a veces, una esquina desconchada.
func _draw_stone(canvas: CanvasItem, stone: Rect2, key: int, row: int) -> void:
	var inner: Rect2 = stone.grow(-JOINT_WIDTH * 0.5)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	canvas.draw_rect(inner, STONE.lerp(STONE_DARK, noise(key, row * 9 + 3) * TONE_SPREAD))
	canvas.draw_line(
		inner.position + Vector2(0.0, 1.0),
		Vector2(inner.end.x, inner.position.y + 1.0),
		STONE_LIGHT,
		HIGHLIGHT_WIDTH,
	)
	if noise(key, row * 9 + 4) >= CHIP_SHARE or inner.size.y < CHIP_SIZE * 2.0:
		return
	var right: bool = noise(key, row * 9 + 5) < 0.5
	var corner: Vector2 = Vector2(inner.end.x if right else inner.position.x, inner.end.y)
	var side: float = -1.0 if right else 1.0
	canvas.draw_colored_polygon(
		PackedVector2Array(
			[corner, corner + Vector2(side * CHIP_SIZE, 0.0), corner + Vector2(0.0, -CHIP_SIZE)]
		),
		MORTAR,
	)


## Hilada de losas de arriba (donde se pisa).
func _draw_cap(canvas: CanvasItem, rect: Rect2, key: int) -> void:
	var band: Rect2 = Rect2(rect.position, Vector2(rect.size.x, minf(CAP_HEIGHT, rect.size.y)))
	canvas.draw_rect(band, CAP)
	canvas.draw_line(
		band.position + Vector2(0.0, 1.0),
		Vector2(band.end.x, band.position.y + 1.0),
		CAP_LIGHT,
		HIGHLIGHT_WIDTH,
	)
	var x: float = band.position.x + CAP_LENGTH * (0.5 + noise(key, 7) * 0.5)
	while x < band.end.x - CAP_LENGTH * 0.3:
		canvas.draw_line(Vector2(x, band.position.y), Vector2(x, band.end.y), MORTAR, JOINT_WIDTH)
		x += CAP_LENGTH
	canvas.draw_line(Vector2(band.position.x, band.end.y), band.end, MORTAR, JOINT_WIDTH)
