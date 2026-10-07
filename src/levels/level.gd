class_name Level
extends Node2D
## Raiz de un nivel. La geometria son StaticBody2D con CollisionShape2D rectangulares sin rotar;
## el nivel se dibuja a si mismo a partir de esas formas (arte de caja gris).
## Un nivel nunca se mueve ni se escala despues de entrar al arbol.

const MIN_SOLID_THICKNESS: float = 48.0
## El snapshot de red cuantiza posiciones en +-8191 px: todo debe caber con margen.
const MAX_COORDINATE: float = 8000.0
const MIN_SPAWN_POINTS: int = 4
const MIN_BLAST_MARGIN: float = 250.0
const CAMERA_MARGIN_SIDE: float = 200.0
const CAMERA_MARGIN_TOP: float = 400.0
const CAMERA_MARGIN_BOTTOM: float = 150.0
const COLOR_SOLID: Color = Color(0.62, 0.62, 0.68)
const COLOR_ONEWAY: Color = Color(0.42, 0.55, 0.72)

## Zona de muerte: un jugador cuya cadera sale de este rectangulo pierde una vida.
@export var blast_rect: Rect2 = Rect2(-1260.0, -1000.0, 2520.0, 1680.0)


func _draw() -> void:
	for body: StaticBody2D in _get_bodies():
		var color: Color = COLOR_ONEWAY if (body.collision_layer & Layers.WORLD_ONEWAY) != 0 else COLOR_SOLID
		for rect: Rect2 in _get_body_rects(body):
			draw_rect(Rect2(to_local(rect.position), rect.size), color)


func get_spawn_points() -> Array[SpawnPoint]:
	var points: Array[SpawnPoint] = []
	for node: Node in find_children("*", "Marker2D", true, false):
		var point: SpawnPoint = node as SpawnPoint
		if point != null:
			points.append(point)
	points.sort_custom(
		func(a: SpawnPoint, b: SpawnPoint) -> bool:
			return a.index < b.index,
	)
	return points


## Rectangulos globales de toda la geometria (solida y atravesable).
func get_world_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for body: StaticBody2D in _get_bodies():
		rects.append_array(_get_body_rects(body))
	return rects


## Rectangulo que envuelve toda la geometria.
func get_bounds() -> Rect2:
	var rects: Array[Rect2] = get_world_rects()
	if rects.is_empty():
		return Rect2()
	var bounds: Rect2 = rects[0]
	for rect: Rect2 in rects:
		bounds = bounds.merge(rect)
	return bounds


## Zona que debe verse en pantalla: la geometria mas un margen para saltar y volar.
func get_camera_rect() -> Rect2:
	return get_bounds().grow_individual(
		CAMERA_MARGIN_SIDE,
		CAMERA_MARGIN_TOP,
		CAMERA_MARGIN_SIDE,
		CAMERA_MARGIN_BOTTOM,
	)


## Lista de problemas del nivel; vacia si es valido.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var rects: Array[Rect2] = get_world_rects()
	if rects.is_empty():
		problems.append("el nivel no tiene geometria")
	for rect: Rect2 in rects:
		if minf(rect.size.x, rect.size.y) < MIN_SOLID_THICKNESS:
			problems.append(
				"geometria de menos de %d px de grosor en %s" % [MIN_SOLID_THICKNESS, rect]
			)
	var limit: Rect2 = Rect2(
		-MAX_COORDINATE,
		-MAX_COORDINATE,
		2.0 * MAX_COORDINATE,
		2.0 * MAX_COORDINATE,
	)
	if not limit.encloses(blast_rect):
		problems.append("la zona de muerte sale de +-%d px" % MAX_COORDINATE)
	if not blast_rect.grow(-MIN_BLAST_MARGIN).encloses(get_bounds()):
		problems.append(
			"la geometria esta a menos de %d px de la zona de muerte" % MIN_BLAST_MARGIN
		)

	var points: Array[SpawnPoint] = get_spawn_points()
	if points.size() < MIN_SPAWN_POINTS:
		problems.append(
			"hay %d puntos de aparicion; hacen falta %d" % [points.size(), MIN_SPAWN_POINTS]
		)
	for i: int in points.size():
		var point: SpawnPoint = points[i]
		if point.index != i:
			problems.append(
				"los indices de aparicion no son 0..%d consecutivos" % (points.size() - 1)
			)
			break
	for point: SpawnPoint in points:
		if not blast_rect.has_point(point.global_position):
			problems.append(
				"el punto de aparicion %d esta fuera de la zona de muerte" % point.index
			)
		for rect: Rect2 in rects:
			if rect.has_point(point.global_position):
				problems.append(
					"el punto de aparicion %d esta dentro de la geometria" % point.index
				)
	return problems


func _get_bodies() -> Array[StaticBody2D]:
	var bodies: Array[StaticBody2D] = []
	for node: Node in find_children("*", "StaticBody2D", true, false):
		bodies.append(node as StaticBody2D)
	return bodies


func _get_body_rects(body: StaticBody2D) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for child: Node in body.get_children():
		var shape_node: CollisionShape2D = child as CollisionShape2D
		if shape_node == null:
			continue
		var rectangle: RectangleShape2D = shape_node.shape as RectangleShape2D
		if rectangle == null:
			push_error("Level: %s no es un RectangleShape2D" % shape_node.get_path())
			continue
		rects.append(Rect2(shape_node.global_position - rectangle.size * 0.5, rectangle.size))
	return rects
