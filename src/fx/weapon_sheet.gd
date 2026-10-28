class_name WeaponSheet
extends RefCounted
## Hoja de iconos de armas (sub-fase 10i): la silueta de cada arma del juego, sacada de los mismos
## poligonos con los que se dibuja en partida (WeaponView.build_polygons, que incluye GunLooks), en una
## rejilla de celdas cuadradas; las largas (lanza, francotirador...) van en diagonal. Cada silueta se escala para llenar su celda con margen y se rellena en
## un solo color con el borde suavizado (4 sublineas por pixel y cobertura exacta en horizontal). Sin
## azar ni dibujo del motor: la misma llamada da siempre los mismos pixeles, tambien sin ventana.
##
## La guarda como PNG el escenario `brand_art` (para la pagina del juego y la documentacion). El orden
## de las celdas es el de LOOKS.

const LOOKS: Array[WeaponData.Look] = [
	WeaponData.Look.PISTOL,
	WeaponData.Look.REVOLVER,
	WeaponData.Look.DEAGLE,
	WeaponData.Look.GOLD,
	WeaponData.Look.UZI,
	WeaponData.Look.AK47,
	WeaponData.Look.M16,
	WeaponData.Look.M1,
	WeaponData.Look.SHOTGUN,
	WeaponData.Look.MILITARY,
	WeaponData.Look.SNIPER,
	WeaponData.Look.MINIGUN,
	WeaponData.Look.LASER,
	WeaponData.Look.BOUNCER,
	WeaponData.Look.ROCKET_LAUNCHER,
	WeaponData.Look.GRENADE_LAUNCHER,
	WeaponData.Look.THRUSTER,
	WeaponData.Look.SWORD,
	WeaponData.Look.SPEAR,
]
const DEFAULT_CELL: int = 128
const DEFAULT_COLUMNS: int = 5
## Margen dentro de cada celda, en fraccion de la celda.
const MARGIN: float = 0.1
const INK: Color = UiTheme.COLOR_TITLE
## Sublineas por fila de pixeles.
const SUBROWS: int = 4
## Las armas mas largas que esto (ancho / alto) van en diagonal, apuntando arriba a la derecha: en
## horizontal una lanza seria una raya.
const LONG_ASPECT: float = 3.0
const DIAGONAL: float = -PI * 0.25


## La hoja: celdas de `cell` px en `columns` columnas, siluetas en INK sobre transparente.
static func make(cell: int = DEFAULT_CELL, columns: int = DEFAULT_COLUMNS) -> Image:
	var rows: int = ceili(float(LOOKS.size()) / float(columns))
	var image: Image = Image.create(cell * columns, cell * rows, false, Image.FORMAT_RGBA8)
	for index: int in LOOKS.size():
		var corner: Vector2i = Vector2i(index % columns, int(float(index) / float(columns))) * cell
		_paint(image, fit_polygons(LOOKS[index], cell), corner, cell)
	return image


## Los poligonos de un arma escalados y centrados en una celda de `cell` px (coordenadas de la celda).
static func fit_polygons(look: WeaponData.Look, cell: int) -> Array[PackedVector2Array]:
	var polygons: Array[PackedVector2Array] = WeaponView.build_polygons(look)
	var fitted: Array[PackedVector2Array] = []
	if polygons.is_empty():
		return fitted
	var bounds: Rect2 = _bounds(polygons)
	if bounds.size.x > LONG_ASPECT * bounds.size.y:
		var turned: Array[PackedVector2Array] = []
		for polygon: PackedVector2Array in polygons:
			turned.append(Transform2D(DIAGONAL, Vector2.ZERO) * polygon)
		polygons = turned
		bounds = _bounds(polygons)
	var room: float = cell * (1.0 - 2.0 * MARGIN)
	var scale: float = room / maxf(maxf(bounds.size.x, bounds.size.y), 0.001)
	var shift: Vector2 = Vector2.ONE * cell * 0.5 - bounds.get_center() * scale
	for polygon: PackedVector2Array in polygons:
		var moved: PackedVector2Array = PackedVector2Array()
		for point: Vector2 in polygon:
			moved.append(point * scale + shift)
		fitted.append(moved)
	return fitted


## Caja que encierra todos los poligonos.
static func _bounds(polygons: Array[PackedVector2Array]) -> Rect2:
	var bounds: Rect2 = Rect2(polygons[0][0], Vector2.ZERO)
	for polygon: PackedVector2Array in polygons:
		for point: Vector2 in polygon:
			bounds = bounds.expand(point)
	return bounds


## Huella de la hoja (para ver que no cambia sin querer).
static func checksum(image: Image) -> String:
	return image.get_data().hex_encode().sha256_text().substr(0, 16)


## Cuantos pixeles de una celda tienen algo de tinta.
static func count_inked(image: Image, index: int, cell: int, columns: int) -> int:
	var corner: Vector2i = Vector2i(index % columns, int(float(index) / float(columns))) * cell
	var inked: int = 0
	for y: int in cell:
		for x: int in cell:
			if image.get_pixel(corner.x + x, corner.y + y).a > 0.0:
				inked += 1
	return inked


## Rellena la union de los poligonos en la celda: por cada sublinea, los tramos dentro de cada
## poligono (par-impar) se juntan y cada tramo suma a cada pixel la parte que cubre.
static func _paint(
	image: Image,
	polygons: Array[PackedVector2Array],
	corner: Vector2i,
	cell: int,
) -> void:
	for y: int in cell:
		var coverage: PackedFloat32Array = PackedFloat32Array()
		coverage.resize(cell)
		for sub: int in SUBROWS:
			var line_y: float = float(y) + (float(sub) + 0.5) / float(SUBROWS)
			for span: Vector2 in _union(_spans(polygons, line_y)):
				_add_span(coverage, span, cell)
		for x: int in cell:
			var alpha: float = clampf(coverage[x] / float(SUBROWS), 0.0, 1.0)
			if alpha > 0.0:
				image.set_pixel(corner.x + x, corner.y + y, Color(INK, alpha))


## Tramos [desde, hasta] de la sublinea `line_y` que quedan dentro de cada poligono.
static func _spans(polygons: Array[PackedVector2Array], line_y: float) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	for polygon: PackedVector2Array in polygons:
		var crossings: PackedFloat32Array = PackedFloat32Array()
		var count: int = polygon.size()
		for index: int in count:
			var a: Vector2 = polygon[index]
			var b: Vector2 = polygon[(index + 1) % count]
			if (a.y <= line_y) == (b.y <= line_y):
				continue
			crossings.append(a.x + (line_y - a.y) / (b.y - a.y) * (b.x - a.x))
		crossings.sort()
		for index: int in range(0, crossings.size() - 1, 2):
			spans.append(Vector2(crossings[index], crossings[index + 1]))
	return spans


## Junta los tramos que se tocan.
static func _union(spans: Array[Vector2]) -> Array[Vector2]:
	spans.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.x < b.x,
	)
	var merged: Array[Vector2] = []
	for span: Vector2 in spans:
		if not merged.is_empty() and span.x <= merged[-1].y:
			merged[-1] = Vector2(merged[-1].x, maxf(merged[-1].y, span.y))
		else:
			merged.append(span)
	return merged


## Suma a cada pixel la parte del tramo que cae en el.
static func _add_span(coverage: PackedFloat32Array, span: Vector2, cell: int) -> void:
	var start: float = clampf(span.x, 0.0, float(cell))
	var end: float = clampf(span.y, 0.0, float(cell))
	if end <= start:
		return
	for x: int in range(floori(start), mini(ceili(end), cell)):
		coverage[x] += minf(end, float(x + 1)) - maxf(start, float(x))
