class_name Level
extends Node2D
## Raiz de un nivel. La geometria son StaticBody2D con CollisionShape2D rectangulares sin rotar;
## el nivel se dibuja a si mismo a partir de esas formas, plano y sobrio: los solidos como bloques
## lisos con una linea algo mas clara arriba y las atravesables como un liston fino y mas claro
## (set_look pone los colores; por defecto, grises).
## Un nivel nunca se mueve ni se escala despues de entrar al arbol.
##
## Piezas: solidos (capa world_solid) y plataformas atravesables (capa world_oneway, sin
## one_way_collision), todos con mascara 0; 4 SpawnPoint; HazardAnchor donde iran las trampas.
## validate() comprueba las reglas de diseno que se pueden mirar sin simular; las que dependen de
## la fisica (quedar de pie, llegar a cada plataforma, caer fuera) las prueba el escenario levels_all.

const MIN_SOLID_THICKNESS: float = 48.0
## El snapshot de red cuantiza posiciones en +-8191 px: todo debe caber con margen.
const MAX_COORDINATE: float = 8000.0
const SPAWN_POINT_COUNT: int = 4
const MIN_SPAWN_SEPARATION: float = 150.0
## Un punto de aparicion es la cadera: el suelo queda entre la altura de estar de pie y una caida corta.
const MIN_SPAWN_GROUND: float = 60.0
const MAX_SPAWN_GROUND: float = 120.0
const SPAWN_HEADROOM: float = 130.0
const SPAWN_HALF_WIDTH: float = 16.0
## Margen entre el borde de la geometria y la zona de muerte, a los lados y por abajo.
const MIN_BLAST_MARGIN: float = 300.0
const MAX_BLAST_MARGIN: float = 700.0
## Por arriba el minimo es mayor: un doble salto desde la plataforma mas alta sube la cadera ~420 px.
## El maximo tambien: el nivel de referencia (plan 5.4) deja 840 px.
const MIN_BLAST_MARGIN_TOP: float = 500.0
const MAX_BLAST_MARGIN_TOP: float = 1000.0
## Un hueco entre dos piezas de este ancho atrapa un brazo o una pierna del ragdoll.
const MIN_WEDGE_GAP: float = 8.0
const MAX_WEDGE_GAP: float = 60.0
## Dos plataformas atravesables, una encima de otra, necesitan este hueco libre entre la parte de
## abajo de la de arriba y la parte de arriba de la de abajo: lo que mide un stickman de pie (112 px
## de los pies a la coronilla) y 20 px de holgura. El stickman decide cada plataforma por separado
## (ya no hay una distancia minima por como choca: el escenario oneway_stack lo prueba con 150 px
## entre partes de arriba), pero con menos hueco, de pie en la de abajo, la cabeza queda metida en
## la de arriba. Con plataformas de 48 px de grosor son 180 px entre partes de arriba.
const MIN_ONEWAY_HEADROOM: float = 132.0
const ONEWAY_STACK_MARGIN: float = 12.0
const MIN_HAZARD_SIZE: float = 48.0
const MIN_HAZARD_SPAWN_DISTANCE: float = 200.0
const CAMERA_MARGIN_SIDE: float = 200.0
const CAMERA_MARGIN_TOP: float = 400.0
const CAMERA_MARGIN_BOTTOM: float = 150.0
## Lo que cabe en 1280x720 con el zoom minimo de la camara de grupo (0.45, plan 5a).
const MAX_CAMERA_SIZE: Vector2 = Vector2(2844.0, 1600.0)
const COLOR_SOLID: Color = Color(0.62, 0.62, 0.68)
const COLOR_ONEWAY: Color = Color(0.42, 0.55, 0.72)
## Dibujo: linea de arriba de un solido y liston de una atravesable (px), y lo poco que se ve del
## resto del rectangulo de una atravesable (lo que choca cuando se esta encima).
const EDGE_HEIGHT: float = 4.0
const ONEWAY_SLAB_HEIGHT: float = 14.0
const ONEWAY_BODY_ALPHA: float = 0.07
const MARKER_FONT_SIZE: int = 22
## Un StaticBody2D con este grupo cuelga del nivel pero no es parte de su geometria (las cajas
## rompibles, que aparecen y desaparecen): no se dibuja con el nivel ni entra en validate().
const GROUP_NOT_GEOMETRY: StringName = &"not_level_geometry"

## Nombre que se ensena al jugador.
@export var display_name: String = ""
## Zona de muerte: un jugador cuya cadera sale de este rectangulo pierde una vida.
@export var blast_rect: Rect2 = Rect2(-1260.0, -1000.0, 2520.0, 1680.0)

## Solo para pruebas y capturas: dibuja el contorno de las trampas previstas y las apariciones.
var debug_draw_markers: bool = false:
	set(value):
		debug_draw_markers = value
		queue_redraw()

## Colores del dibujo (ver set_look). Sin tema, la caja gris de siempre.
var _fill_color: Color = COLOR_SOLID
var _edge_color: Color = COLOR_SOLID.lightened(0.3)
var _oneway_color: Color = COLOR_ONEWAY


## Un rectangulo de la geometria con lo que hace falta saber de el.
class Piece:
	extends RefCounted

	## Rectangulo en coordenadas globales.
	var rect: Rect2 = Rect2()
	## Plataforma atravesable (capa world_oneway); si no, solido.
	var oneway: bool = false
	## Nombre del cuerpo en la escena.
	var label: String = ""


func _draw() -> void:
	for piece: Piece in get_pieces():
		var rect: Rect2 = Rect2(to_local(piece.rect.position), piece.rect.size)
		if piece.oneway:
			_draw_oneway(rect)
		else:
			_draw_solid(rect)
	if not debug_draw_markers:
		return
	# Solo en pruebas y capturas: donde iran las trampas (aun sin comportamiento) y las apariciones.
	var font: Font = ThemeDB.fallback_font
	for anchor: HazardAnchor in get_hazard_anchors():
		var rect: Rect2 = anchor.get_rect()
		var local: Rect2 = Rect2(to_local(rect.position), rect.size)
		var color: Color = HazardAnchor.get_color_of(anchor.kind)
		draw_rect(local, Color(color, 0.12))
		draw_rect(local, Color(color, 0.7), false, 3.0)
		draw_string(
			font,
			local.position + Vector2(6.0, -8.0),
			anchor.get_kind_name(),
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			MARKER_FONT_SIZE,
			Color(color, 0.8),
		)
	for point: SpawnPoint in get_spawn_points():
		draw_circle(to_local(point.global_position), 10.0, Color(0.3, 1.0, 0.4, 0.8), false, 3.0)


## Colores con que se dibuja el nivel: relleno y borde de los solidos y color de las plataformas
## atravesables. Solo cambia el dibujo. Los pone quien pinta el fondo, para que casen con el.
func set_look(fill: Color, edge: Color, oneway: Color) -> void:
	_fill_color = fill
	_edge_color = edge
	_oneway_color = oneway
	queue_redraw()


## Solido: bloque liso, con una linea fina algo mas clara arriba (es donde se pisa).
func _draw_solid(rect: Rect2) -> void:
	draw_rect(rect, _fill_color)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, EDGE_HEIGHT)), _edge_color)


## Atravesable: lo que se ve es un liston fino y mas claro arriba; el resto del rectangulo (que es
## lo que choca cuando se esta encima) casi no se ve, para que quede claro que se cruza.
func _draw_oneway(rect: Rect2) -> void:
	draw_rect(rect, Color(_oneway_color, ONEWAY_BODY_ALPHA))
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, ONEWAY_SLAB_HEIGHT)), _oneway_color)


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


## Sitios reservados para las trampas del nivel, en el orden de la escena.
func get_hazard_anchors() -> Array[HazardAnchor]:
	var anchors: Array[HazardAnchor] = []
	for node: Node in find_children("*", "Marker2D", true, false):
		var anchor: HazardAnchor = node as HazardAnchor
		if anchor != null:
			anchors.append(anchor)
	return anchors


## Toda la geometria (solida y atravesable), pieza a pieza.
func get_pieces() -> Array[Piece]:
	var pieces: Array[Piece] = []
	for body: StaticBody2D in _get_bodies():
		for rect: Rect2 in _get_body_rects(body):
			var piece: Piece = Piece.new()
			piece.rect = rect
			piece.oneway = (body.collision_layer & Layers.WORLD_ONEWAY) != 0
			piece.label = String(body.name)
			pieces.append(piece)
	return pieces


## Pieza del cuerpo que se llama `body_name`, o null si no hay.
func get_piece(body_name: String) -> Piece:
	for piece: Piece in get_pieces():
		if piece.label == body_name:
			return piece
	return null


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


## Distancia (px) entre dos rectangulos; 0 si se tocan o se pisan.
static func get_rect_gap(a: Rect2, b: Rect2) -> float:
	var gap_x: float = maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0)
	var gap_y: float = maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)
	return Vector2(gap_x, gap_y).length()


## Hueco libre (px) entre dos plataformas puestas una sobre otra: de la parte de abajo de la que
## esta mas arriba a la parte de arriba de la otra. Negativo si se pisan en vertical.
static func get_oneway_headroom(a: Rect2, b: Rect2) -> float:
	var upper: Rect2 = a if a.position.y <= b.position.y else b
	var lower: Rect2 = b if a.position.y <= b.position.y else a
	return lower.position.y - upper.end.y


## Distancia (px) de un punto a un rectangulo; 0 si esta dentro.
static func get_point_gap(point: Vector2, rect: Rect2) -> float:
	return get_rect_gap(Rect2(point, Vector2.ZERO), rect)


## Lista de problemas del nivel; vacia si es valido.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var pieces: Array[Piece] = get_pieces()
	var points: Array[SpawnPoint] = get_spawn_points()
	if display_name.strip_edges().is_empty():
		problems.append("el nivel no tiene nombre")
	problems.append_array(_validate_bodies())
	problems.append_array(_validate_geometry(pieces))
	problems.append_array(_validate_blast(pieces))
	problems.append_array(_validate_camera(pieces))
	problems.append_array(_validate_spawns(points, pieces))
	problems.append_array(_validate_hazards(points))
	return problems


## Capas, mascaras y formas de cada cuerpo (plan 5.2).
func _validate_bodies() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for body: StaticBody2D in _get_bodies():
		var layer: int = body.collision_layer
		if layer != Layers.WORLD_SOLID and layer != Layers.WORLD_ONEWAY:
			problems.append("'%s' no esta en la capa world_solid ni en world_oneway" % body.name)
		if body.collision_mask != 0:
			problems.append("'%s' tiene mascara de colision (debe ser 0)" % body.name)
		var transform_2d: Transform2D = body.global_transform
		if not transform_2d.x.is_equal_approx(Vector2.RIGHT) \
				or not transform_2d.y.is_equal_approx(Vector2.DOWN):
			problems.append("'%s' esta girado o escalado" % body.name)
		var shapes: int = 0
		for child: Node in body.get_children():
			var shape_node: CollisionShape2D = child as CollisionShape2D
			if shape_node == null:
				continue
			shapes += 1
			if shape_node.one_way_collision:
				problems.append("'%s' usa one_way_collision (se atraviesa por mascara)" % body.name)
			if not (shape_node.shape is RectangleShape2D):
				problems.append("'%s' tiene una forma que no es un rectangulo" % body.name)
		if shapes != 1:
			problems.append("'%s' tiene %d formas (debe ser una sola)" % [body.name, shapes])
	return problems


## Grosor de cada pieza y huecos entre piezas.
func _validate_geometry(pieces: Array[Piece]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if pieces.is_empty():
		problems.append("el nivel no tiene geometria")
	for piece: Piece in pieces:
		var thickness: float = minf(piece.rect.size.x, piece.rect.size.y)
		if thickness < MIN_SOLID_THICKNESS:
			problems.append(
				"'%s' mide %d px de grosor (minimo %d)"
				% [piece.label, thickness, MIN_SOLID_THICKNESS]
			)
	for i: int in pieces.size():
		for j: int in range(i + 1, pieces.size()):
			var a: Piece = pieces[i]
			var b: Piece = pieces[j]
			var gap: float = get_rect_gap(a.rect, b.rect)
			if gap >= MIN_WEDGE_GAP and gap <= MAX_WEDGE_GAP:
				problems.append(
					"entre '%s' y '%s' queda un hueco de %d px (o menos de %d o mas de %d)"
					% [a.label, b.label, gap, MIN_WEDGE_GAP, MAX_WEDGE_GAP]
				)
			# Dos piezas pegadas con la parte de arriba a la misma altura son un suelo con costura.
			var step: float = absf(a.rect.position.y - b.rect.position.y)
			if gap < MIN_WEDGE_GAP and step < MIN_WEDGE_GAP:
				problems.append(
					"'%s' y '%s' forman un mismo suelo con dos piezas (debe ser una sola forma)"
					% [a.label, b.label]
				)
			# Dos atravesables una sobre otra (comparten columna) sin sitio entre las dos para un
			# stickman de pie.
			var headroom: float = get_oneway_headroom(a.rect, b.rect)
			var same_column: bool = (
				a.rect.position.x < b.rect.end.x + ONEWAY_STACK_MARGIN
				and b.rect.position.x < a.rect.end.x + ONEWAY_STACK_MARGIN
			)
			if a.oneway and b.oneway and same_column and step >= MIN_WEDGE_GAP \
					and headroom < MIN_ONEWAY_HEADROOM:
				problems.append(
					"entre las plataformas atravesables '%s' y '%s', una sobre otra, quedan %d px libres (minimo %d)"
					% [a.label, b.label, headroom, MIN_ONEWAY_HEADROOM]
				)
	return problems


## La zona de muerte cabe en lo que la red sabe enviar y deja el margen justo por cada lado.
func _validate_blast(pieces: Array[Piece]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var limit: Rect2 = Rect2(
		-MAX_COORDINATE,
		-MAX_COORDINATE,
		2.0 * MAX_COORDINATE,
		2.0 * MAX_COORDINATE,
	)
	if not limit.encloses(blast_rect):
		problems.append("la zona de muerte sale de +-%d px" % MAX_COORDINATE)
	if pieces.is_empty():
		return problems
	var bounds: Rect2 = get_bounds()
	var sides: Array[String] = ["la izquierda", "la derecha", "abajo", "arriba"]
	var margins: Array[float] = [
		bounds.position.x - blast_rect.position.x,
		blast_rect.end.x - bounds.end.x,
		blast_rect.end.y - bounds.end.y,
		bounds.position.y - blast_rect.position.y,
	]
	for i: int in sides.size():
		var is_top: bool = i == 3
		var smallest: float = MIN_BLAST_MARGIN_TOP if is_top else MIN_BLAST_MARGIN
		var largest: float = MAX_BLAST_MARGIN_TOP if is_top else MAX_BLAST_MARGIN
		if margins[i] < 0.0:
			problems.append("la geometria se sale de la zona de muerte por %s" % sides[i])
		elif margins[i] < smallest or margins[i] > largest:
			problems.append(
				"por %s hay %d px entre la geometria y la zona de muerte (entre %d y %d)"
				% [sides[i], margins[i], smallest, largest]
			)
	return problems


## El encuadre (geometria mas margenes) debe caber en pantalla con el zoom minimo.
func _validate_camera(pieces: Array[Piece]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if pieces.is_empty():
		return problems
	var view: Vector2 = get_camera_rect().size
	if view.x > MAX_CAMERA_SIZE.x or view.y > MAX_CAMERA_SIZE.y:
		problems.append(
			"el encuadre mide %d x %d px y no cabe en pantalla (maximo %d x %d)"
			% [view.x, view.y, MAX_CAMERA_SIZE.x, MAX_CAMERA_SIZE.y]
		)
	return problems


## Cuantos puntos hay, donde estan y que tienen debajo y encima.
func _validate_spawns(points: Array[SpawnPoint], pieces: Array[Piece]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if points.size() != SPAWN_POINT_COUNT:
		problems.append(
			"hay %d puntos de aparicion; deben ser %d" % [points.size(), SPAWN_POINT_COUNT]
		)
	for i: int in points.size():
		if points[i].index != i:
			problems.append(
				"los indices de aparicion no son 0..%d consecutivos" % (points.size() - 1)
			)
			break
	var view: Rect2 = get_camera_rect()
	for point: SpawnPoint in points:
		var hip: Vector2 = point.global_position
		if not blast_rect.has_point(hip):
			problems.append(
				"el punto de aparicion %d esta fuera de la zona de muerte" % point.index
			)
		if not view.has_point(hip):
			problems.append("el punto de aparicion %d queda fuera del encuadre" % point.index)
		problems.append_array(_validate_spawn_surroundings(point, pieces))
	for i: int in points.size():
		for j: int in range(i + 1, points.size()):
			var distance: float = points[i].global_position.distance_to(points[j].global_position)
			if distance < MIN_SPAWN_SEPARATION:
				problems.append(
					"los puntos de aparicion %d y %d estan a %d px (minimo %d)"
					% [points[i].index, points[j].index, distance, MIN_SPAWN_SEPARATION]
				)
	return problems


## Un punto de aparicion: fuera de la geometria, con suelo cerca debajo y sitio libre encima.
func _validate_spawn_surroundings(point: SpawnPoint, pieces: Array[Piece]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var hip: Vector2 = point.global_position
	var left: float = hip.x - SPAWN_HALF_WIDTH
	var right: float = hip.x + SPAWN_HALF_WIDTH
	var headroom: Rect2 = Rect2(
		left,
		hip.y - SPAWN_HEADROOM,
		2.0 * SPAWN_HALF_WIDTH,
		SPAWN_HEADROOM,
	)
	var inside: bool = false
	var blocked: bool = false
	var ground: float = INF
	for piece: Piece in pieces:
		var rect: Rect2 = piece.rect
		inside = inside or rect.has_point(hip)
		blocked = blocked or rect.intersects(headroom)
		# Suelo: la pieza cubre todo el ancho del cuerpo y su parte de arriba queda por debajo.
		if rect.position.x <= left and rect.end.x >= right and rect.position.y >= hip.y:
			ground = minf(ground, rect.position.y - hip.y)
	if inside:
		problems.append("el punto de aparicion %d esta dentro de la geometria" % point.index)
		return problems
	if blocked:
		problems.append(
			"el punto de aparicion %d tiene geometria a menos de %d px por encima"
			% [point.index, SPAWN_HEADROOM]
		)
	if ground > MAX_SPAWN_GROUND:
		problems.append(
			"el punto de aparicion %d no tiene suelo debajo a menos de %d px"
			% [point.index, MAX_SPAWN_GROUND]
		)
	elif ground < MIN_SPAWN_GROUND:
		problems.append(
			"el punto de aparicion %d esta a %d px del suelo (minimo %d)"
			% [point.index, ground, MIN_SPAWN_GROUND]
		)
	return problems


## Trampas previstas: con tipo, de tamano suficiente, a la vista y lejos de las apariciones.
func _validate_hazards(points: Array[SpawnPoint]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var view: Rect2 = get_camera_rect()
	for anchor: HazardAnchor in get_hazard_anchors():
		var rect: Rect2 = anchor.get_rect()
		if anchor.kind == HazardAnchor.Kind.NONE:
			problems.append("la trampa '%s' no tiene tipo" % anchor.name)
		if minf(rect.size.x, rect.size.y) < MIN_HAZARD_SIZE:
			problems.append("la trampa '%s' mide menos de %d px" % [anchor.name, MIN_HAZARD_SIZE])
		if not view.encloses(rect):
			problems.append("la trampa '%s' queda fuera del encuadre" % anchor.name)
		for point: SpawnPoint in points:
			var distance: float = get_point_gap(point.global_position, rect)
			if distance < MIN_HAZARD_SPAWN_DISTANCE:
				problems.append(
					"la trampa '%s' esta a %d px del punto de aparicion %d (minimo %d)"
					% [anchor.name, distance, point.index, MIN_HAZARD_SPAWN_DISTANCE]
				)
	return problems


func _get_bodies() -> Array[StaticBody2D]:
	var bodies: Array[StaticBody2D] = []
	for node: Node in find_children("*", "StaticBody2D", true, false):
		if not node.is_in_group(GROUP_NOT_GEOMETRY):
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
