class_name MetalSkin
extends LevelSkin
## Aspecto de los mapas de la Fabrica (sub-fase 10b, docs/ESTILO.md "Arte definitivo"): los solidos
## son bloques de chapa de acero en paneles remachados, con chapa estriada arriba (donde se pisa) y,
## en los bloques altos, una franja de aviso abajo; las atravesables, una pasarela de rejilla. Todo por
## codigo y sin azar: las juntas salen de la posicion de cada pieza (LevelSkin.noise), asi que el mismo
## mapa se ve siempre igual. Solo cambia el dibujo: la colision sigue siendo el rectangulo de la pieza.
##
## Los colores son propios: los de set_colors se guardan pero no se usan. El relleno tiene la
## luminancia del gris de siempre (~0.08), asi que un jugador se ve igual de bien encima. El amarillo
## del aviso es apagado y va abajo, lejos de los pies.

const STEEL: Color = Color(0.30, 0.32, 0.35)
const STEEL_LIGHT: Color = Color(0.38, 0.40, 0.44)
const SEAM: Color = Color(0.15, 0.16, 0.18)
const RIVET: Color = Color(0.48, 0.50, 0.54)
const TREAD: Color = Color(0.42, 0.44, 0.48)
const TREAD_MARK: Color = Color(0.28, 0.29, 0.32)
const HAZARD: Color = Color(0.58, 0.45, 0.12)
const HAZARD_DARK: Color = Color(0.11, 0.10, 0.09)
const GRATE: Color = Color(0.38, 0.40, 0.44)
const GRATE_HOLE: Color = Color(0.09, 0.10, 0.11)
## Paneles: alto de cada fila y ancho de un panel (entre que valores), en px.
const PANEL_HEIGHT: float = 64.0
const PANEL_MIN: float = 96.0
const PANEL_MAX: float = 176.0
const RIVET_SIZE: float = 4.0
const RIVET_INSET: float = 7.0
const HIGHLIGHT_WIDTH: float = 2.0
const SEAM_WIDTH: float = 2.0
const OUTLINE_WIDTH: float = 2.0
## Chapa estriada de arriba: alto y cada cuanto una estria.
const TREAD_HEIGHT: float = 8.0
const TREAD_EVERY: float = 14.0
const TREAD_MARK_SIZE: Vector2 = Vector2(5.0, 4.0)
## Franja de aviso: alto, ancho de cada raya y desde que alto de bloque se pone.
const HAZARD_HEIGHT: float = 12.0
const HAZARD_STRIPE: float = 12.0
const HAZARD_MIN_HEIGHT: float = 90.0
## Rejilla de las atravesables: tamano de cada hueco y cada cuanto va uno.
const GRATE_SLOT: Vector2 = Vector2(5.0, 6.0)
const GRATE_EVERY: float = 11.0
const GRATE_MARGIN: float = 6.0


func draw_solid(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, STEEL)
	var key: int = key_of(rect)
	var hazard: bool = rect.size.y >= HAZARD_MIN_HEIGHT
	var floor_y: float = rect.end.y - (HAZARD_HEIGHT if hazard else 0.0)
	var row: int = 0
	var y: float = rect.position.y + TREAD_HEIGHT
	while y < floor_y - 1.0:
		var bottom: float = minf(y + PANEL_HEIGHT, floor_y)
		var edges: PackedFloat32Array = _panel_edges(rect, key, row)
		for index: int in edges.size() - 1:
			_draw_panel(canvas, Rect2(edges[index], y, edges[index + 1] - edges[index], bottom - y))
		if bottom < floor_y:
			canvas.draw_line(
				Vector2(rect.position.x, bottom),
				Vector2(rect.end.x, bottom),
				SEAM,
				SEAM_WIDTH,
			)
		y = bottom
		row += 1
	if hazard:
		_draw_hazard(canvas, Rect2(rect.position.x, floor_y, rect.size.x, HAZARD_HEIGHT))
	_draw_tread(canvas, Rect2(rect.position, Vector2(rect.size.x, minf(TREAD_HEIGHT, rect.size.y))))
	canvas.draw_rect(rect, SEAM, false, OUTLINE_WIDTH)


func draw_oneway(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(GRATE, ONEWAY_BODY_ALPHA))
	var slab: Rect2 = Rect2(rect.position, Vector2(rect.size.x, ONEWAY_SLAB_HEIGHT))
	canvas.draw_rect(slab, GRATE)
	canvas.draw_line(
		slab.position + Vector2(0.0, 1.0),
		Vector2(slab.end.x, slab.position.y + 1.0),
		TREAD,
		HIGHLIGHT_WIDTH,
	)
	var slot_y: float = slab.position.y + (slab.size.y - GRATE_SLOT.y) * 0.5 + 1.0
	var x: float = slab.position.x + GRATE_MARGIN
	while x + GRATE_SLOT.x <= slab.end.x - GRATE_MARGIN:
		canvas.draw_rect(Rect2(Vector2(x, slot_y), GRATE_SLOT), GRATE_HOLE)
		x += GRATE_EVERY
	canvas.draw_rect(slab, SEAM, false, OUTLINE_WIDTH)


## Bordes de los paneles de una fila (incluidos los dos lados del bloque), a tresbolillo con la de arriba.
func _panel_edges(rect: Rect2, key: int, row: int) -> PackedFloat32Array:
	var edges: PackedFloat32Array = PackedFloat32Array([rect.position.x])
	var x: float = rect.position.x + lerpf(PANEL_MIN, PANEL_MAX, noise(key, row * 5 + 1))
	if row % 2 == 1:
		x -= PANEL_MIN * 0.5
	var turn: int = 0
	while x < rect.end.x - PANEL_MIN * 0.3:
		edges.append(x)
		turn += 1
		x += lerpf(PANEL_MIN, PANEL_MAX, noise(key + turn, row * 5 + 2))
	edges.append(rect.end.x)
	return edges


## Un panel: brillo arriba, junta a la izquierda y un remache en cada esquina si cabe.
func _draw_panel(canvas: CanvasItem, panel: Rect2) -> void:
	canvas.draw_line(
		panel.position + Vector2(0.0, 1.0),
		Vector2(panel.end.x, panel.position.y + 1.0),
		STEEL_LIGHT,
		HIGHLIGHT_WIDTH,
	)
	canvas.draw_line(panel.position, Vector2(panel.position.x, panel.end.y), SEAM, SEAM_WIDTH)
	var room: float = (RIVET_INSET + RIVET_SIZE) * 2.0
	if panel.size.x < room or panel.size.y < room:
		return
	var size: Vector2 = Vector2.ONE * RIVET_SIZE
	var near: Vector2 = panel.position + Vector2.ONE * RIVET_INSET
	var far: Vector2 = panel.end - Vector2.ONE * RIVET_INSET - size
	for corner: Vector2 in [near, Vector2(far.x, near.y), Vector2(near.x, far.y), far]:
		canvas.draw_rect(Rect2(corner, size), RIVET)


## Chapa estriada: estrias cortas en diagonal, alternando el sentido.
func _draw_tread(canvas: CanvasItem, band: Rect2) -> void:
	canvas.draw_rect(band, TREAD)
	if band.size.y < TREAD_MARK_SIZE.y + 2.0:
		return
	var y: float = band.position.y + (band.size.y - TREAD_MARK_SIZE.y) * 0.5
	var x: float = band.position.x + TREAD_EVERY * 0.5
	var flip: bool = false
	while x + TREAD_MARK_SIZE.x < band.end.x:
		var low: float = y + (0.0 if flip else TREAD_MARK_SIZE.y)
		var high: float = y + (TREAD_MARK_SIZE.y if flip else 0.0)
		canvas.draw_line(
			Vector2(x, low),
			Vector2(x + TREAD_MARK_SIZE.x, high),
			TREAD_MARK,
			SEAM_WIDTH,
		)
		flip = not flip
		x += TREAD_EVERY


## Franja de aviso: rayas inclinadas amarillas y negras recortadas a la franja.
func _draw_hazard(canvas: CanvasItem, band: Rect2) -> void:
	canvas.draw_rect(band, HAZARD_DARK)
	var outline: PackedVector2Array = PackedVector2Array(
		[
			band.position,
			Vector2(band.end.x, band.position.y),
			band.end,
			Vector2(band.position.x, band.end.y),
		]
	)
	var x: float = band.position.x - band.size.y
	while x < band.end.x:
		var stripe: PackedVector2Array = PackedVector2Array(
			[
				Vector2(x, band.end.y),
				Vector2(x + HAZARD_STRIPE, band.end.y),
				Vector2(x + HAZARD_STRIPE + band.size.y, band.position.y),
				Vector2(x + band.size.y, band.position.y),
			]
		)
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(stripe, outline):
			canvas.draw_colored_polygon(piece, HAZARD)
		x += HAZARD_STRIPE * 2.0
