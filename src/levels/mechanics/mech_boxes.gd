class_name MechBoxes
extends Trap
## Cajas fisicas (Desierto): cajas que se apilan, se empujan a golpes, vuelcan, caen y sirven de
## plataforma. Se colocan con un HazardAnchor de tipo BOXES: su rectangulo se llena de cajas (ver
## MechStack) y su `params` dice el tamano de cada una y como responden. No hacen dano.
##
## Este nodo solo tiene lo que se ve y lo que se pisa: por cada caja un cuerpo cinematico
## (AnimatableBody2D con sync_to_physics, capa world_solid, mascara 0) con su superficie (MechSurface:
## quien esta encima viaja con ella y cae con ella). Donde esta cada caja lo dice BoxAuthority: en el
## host, una simulacion aparte (las cajas solo chocan entre ellas y con el nivel; los jugadores no las
## mueven con el cuerpo, solo con golpes, balas y explosiones); en los demas procesos, lo que el host
## envia. Asi todos los procesos tratan igual a las cajas: para cualquier jugador son un suelo que se
## mueve, nunca un cuerpo al que empujar.
##
## Una caja quieta es solida (capa world_solid: pared, suelo, tapa balas y explosiones). Mientras se
## mueve es atravesable (capa world_oneway, como una plataforma: se pisa por arriba y se atraviesa por
## lo demas): asi una caja que cae sobre un jugador o que sale volando contra el no lo aplasta (un
## cuerpo cinematico que empuja un ragdoll contra el suelo lo rompe: medido, 7.9 px de separacion).
## Al quedarse quieta vuelve a ser solida en cuanto ningun stickman de este proceso esta dentro.
##
## Al cargar el nivel todas las cajas estan quietas donde dice el mapa, en todos los procesos y sin
## mensajes. Cada caja tiene un numero dentro del nivel (box_id, de 0 en adelante, en el orden de las
## piezas y, dentro de cada pieza, en el de MechStack.split): es el que viaja.

## Lo que se agranda una caja para decidir si un golpe la toca (px), como las cajas rompibles.
const STRIKE_MARGIN: float = 16.0
## Lo que se agranda una caja para decidir si un stickman esta dentro (px): el grosor de sus cuerpos.
const BODY_MARGIN: float = 14.0
## Poses que se recuerdan de cada caja (una por tick en que se mueve: 0.4 s), para los titeres que
## van subidos a una caja que se mueve (MechSurface.find_carry).
const HISTORY: int = 48
const HISTORY_STRIDE: int = 4
const COLOR_BODY: Color = Color(0.66, 0.5, 0.31)
const COLOR_EDGE: Color = Color(0.8, 0.64, 0.42)
const COLOR_PLANK: Color = Color(0.48, 0.35, 0.2)
const EDGE_WIDTH: float = 4.0
const PLANK_WIDTH: float = 4.0

var stack: MechStack = MechStack.new()
## Numero de la primera caja de esta pieza dentro del nivel (lo pone BoxAuthority al cargarlo).
var first_box_id: int = 0

var _boxes: Array[Box] = []
var _by_surface: Dictionary[MechSurface, Box] = { }


func configure(params: Resource) -> void:
	if params is MechStack:
		stack = params as MechStack


func _ready() -> void:
	super._ready()
	for rect: Rect2 in stack.split(zone):
		var box: Box = Box.new()
		box.index = _boxes.size()
		box.home = rect
		box.size = rect.size
		box.mass = BoxAuthority.get_mass_of(rect.size, stack.density)
		box.last_xf = Transform2D(0.0, rect.get_center())
		var body: AnimatableBody2D = AnimatableBody2D.new()
		body.name = "Box%d" % box.index
		body.sync_to_physics = true
		body.collision_layer = Layers.WORLD_SOLID
		body.collision_mask = 0
		body.add_to_group(Level.GROUP_NOT_GEOMETRY)
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = rect.size
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		shape_node.name = "Shape"
		shape_node.shape = shape
		body.add_child(shape_node)
		var surface: BoxSurface = BoxSurface.new()
		surface.name = "Surface"
		surface.size = rect.size
		surface.keeper = self
		body.add_child(surface)
		# Antes de entrar en el arbol: con sync_to_physics, despues solo vale lo que diga el motor.
		body.position = rect.get_center() - zone.get_center()
		add_child(body)
		box.body = body
		box.surface = surface
		_boxes.append(box)
		_by_surface[surface as MechSurface] = box


## Las cajas de esta pieza, en orden.
func get_boxes() -> Array[Box]:
	return _boxes


func get_box_count() -> int:
	return _boxes.size()


## Pone la caja en ese sitio (centro y giro, en el mundo) en este tick de fisica. `pose_ms`: a que
## hora de la ronda corresponde esa pose (en el host, la de ahora; en los demas, la de lo que se
## ensena). La superficie toma la velocidad que sale de lo que se ha movido desde el tick anterior.
func move_box(box: Box, xf: Transform2D, pose_ms: float, delta: float) -> void:
	if box.gone or box.body == null:
		return
	var moved: bool = not xf.is_equal_approx(box.last_xf)
	if moved or box.moving:
		box.surface.linear_velocity = (xf.origin - box.last_xf.origin) / delta
		box.surface.angular_velocity = angle_difference(
			box.last_xf.get_rotation(),
			xf.get_rotation(),
		) \
				/ delta
	box.moving = moved
	if moved:
		box.body.global_transform = xf
		box.last_xf = xf
		_remember(box, pose_ms, xf)


## Hace la caja solida (quieta) o atravesable (se mueve), si no lo era ya, y se lo dice a los
## stickmen de este proceso (para que no sigan tratandola como lo que era).
func set_box_solid(box: Box, solid: bool) -> void:
	if box.gone or box.body == null or box.solid == solid:
		return
	box.solid = solid
	box.body.collision_layer = Layers.WORLD_SOLID if solid else Layers.WORLD_ONEWAY
	for node: Node in get_tree().get_nodes_in_group(Stickman.GROUP):
		var stickman: Stickman = node as Stickman
		if stickman == null:
			continue
		if solid:
			stickman.forget_oneway(box.body)
		else:
			stickman.notice_oneway(box.body)


## Verdadero si algun cuerpo de un stickman de este proceso esta dentro de la caja (agrandada
## BODY_MARGIN).
func has_stickman_inside(box: Box) -> bool:
	var inverse: Transform2D = box.last_xf.affine_inverse()
	var limit: Vector2 = box.size * 0.5 + Vector2.ONE * BODY_MARGIN
	for node: Node in get_tree().get_nodes_in_group(Stickman.GROUP):
		var stickman: Stickman = node as Stickman
		if stickman == null:
			continue
		var pose: PackedFloat32Array = stickman.get_pose()
		var index: int = 0
		while index + 1 < pose.size():
			var local: Vector2 = inverse * Vector2(pose[index], pose[index + 1])
			if absf(local.x) <= limit.x and absf(local.y) <= limit.y:
				return true
			index += Trap.POSE_STRIDE
	return false


## La caja se queda quieta: su superficie deja de arrastrar.
func stop_box(box: Box) -> void:
	box.moving = false
	if box.surface != null:
		box.surface.linear_velocity = Vector2.ZERO
		box.surface.angular_velocity = 0.0


## La caja deja de existir (se salio del nivel): fuera su cuerpo.
func remove_box(box: Box) -> void:
	if box.gone:
		return
	box.gone = true
	box.moving = false
	_by_surface.erase(box.surface as MechSurface)
	if box.body != null:
		var body: AnimatableBody2D = box.body
		box.body = null
		box.surface = null
		body.get_parent().remove_child(body)
		body.queue_free()


## Donde esta la caja ahora (centro y giro en el mundo): lo ultimo que se le puso.
func get_box_transform(box: Box) -> Transform2D:
	return box.last_xf


## Verdadero si una capsula (la de un hitbox: centro, direccion de su eje, largo total y medio
## grosor) toca la caja, agrandada STRIKE_MARGIN.
func touches_capsule(
	box: Box,
	center: Vector2,
	direction: Vector2,
	reach: float,
	radius: float,
) -> bool:
	if box.gone:
		return false
	var half_core: float = maxf(reach * 0.5 - radius, 0.0)
	var inverse: Transform2D = box.last_xf.affine_inverse()
	var from: Vector2 = inverse * (center - direction * half_core)
	var to: Vector2 = inverse * (center + direction * half_core)
	var target: Rect2 = Rect2(-box.size * 0.5, box.size).grow(STRIKE_MARGIN)
	return LobbyCrate.segment_rect_distance(from, to, target) <= radius


## Distancia (px) de un punto del mundo a la caja (0 si esta dentro), con su giro.
func get_box_gap(box: Box, point: Vector2) -> float:
	var local: Vector2 = box.last_xf.affine_inverse() * point
	return Level.get_point_gap(local, Rect2(-box.size * 0.5, box.size))


## Las poses de todas las cajas, "x,y,giro" con un decimal (giro en grados), separadas por ";" y
## una "-" por caja que ya no existe. Lo que debe salir igual en todos los procesos con todo quieto.
func describe_at(_elapsed_ms: int) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for box: Box in _boxes:
		if box.gone:
			parts.append("-")
			continue
		parts.append(
			"%.1f,%.1f,%.1f"
			% [box.last_xf.origin.x, box.last_xf.origin.y, rad_to_deg(box.last_xf.get_rotation())],
		)
	return ";".join(parts)


## Las cajas no se dibujan con el nodo de la pieza: cada una se dibuja con su cuerpo (BoxSurface).
func draw_trap(_rect: Rect2) -> void:
	pass


## Donde estaba la caja de esa superficie a la hora `time_ms` de la ronda (para los titeres que van
## subidos): de lo que se recuerda, mezclando las dos poses que la rodean. Fuera de lo recordado,
## la mas cercana.
func get_surface_transform_at(surface: MechSurface, time_ms: float) -> Transform2D:
	var box: Box = _by_surface.get(surface)
	if box == null:
		return surface.get_body().global_transform
	@warning_ignore("integer_division")
	var count: int = box.history.size() / HISTORY_STRIDE
	if count == 0 or time_ms >= box.history[(count - 1) * HISTORY_STRIDE]:
		return box.last_xf
	var at: int = count - 1
	while at > 0 and box.history[at * HISTORY_STRIDE] > time_ms:
		at -= 1
	if at == 0 and box.history[0] >= time_ms:
		return _pose_at(box, 0)
	var t0: float = box.history[at * HISTORY_STRIDE]
	var t1: float = box.history[(at + 1) * HISTORY_STRIDE]
	var weight: float = clampf((time_ms - t0) / maxf(t1 - t0, 0.001), 0.0, 1.0)
	return _pose_at(box, at).interpolate_with(_pose_at(box, at + 1), weight)


func _pose_at(box: Box, at: int) -> Transform2D:
	var base: int = at * HISTORY_STRIDE
	return Transform2D(box.history[base + 3], Vector2(box.history[base + 1], box.history[base + 2]))


func _remember(box: Box, pose_ms: float, xf: Transform2D) -> void:
	if box.history.size() >= HISTORY * HISTORY_STRIDE:
		box.history = box.history.slice(HISTORY_STRIDE)
	box.history.append(pose_ms)
	box.history.append(xf.origin.x)
	box.history.append(xf.origin.y)
	box.history.append(xf.get_rotation())


## Una caja de la pieza. Los campos de red y de simulacion los lleva BoxAuthority.
class Box:
	extends RefCounted

	## Posicion dentro de su pieza y numero dentro del nivel (el que viaja).
	var index: int = 0
	var box_id: int = 0
	## Donde empieza (rectangulo global) y su tamano.
	var home: Rect2 = Rect2()
	var size: Vector2 = Vector2.ZERO
	var mass: float = 1.0
	var body: AnimatableBody2D = null
	var surface: BoxSurface = null
	## Se salio del nivel: ya no existe.
	var gone: bool = false
	## Se movio en el ultimo tick.
	var moving: bool = false
	## Es solida (quieta) o atravesable (moviendose), y si quiere volver a ser solida en cuanto no
	## haya nadie dentro.
	var solid: bool = true
	var want_solid: bool = false
	## Lo ultimo que se le puso al cuerpo.
	var last_xf: Transform2D = Transform2D.IDENTITY
	## Poses recordadas: hora de la ronda (ms), x, y, giro.
	var history: PackedFloat32Array = PackedFloat32Array()
	## (Host) Cuerpo de la simulacion, ticks seguidos casi quieta y si esta congelada (quieta).
	var sim: RID = RID()
	var still_ticks: int = 0
	## (Host) Velocidad del tick anterior y si choco desde el ultimo paquete de estado.
	var last_velocity: Vector2 = Vector2.ZERO
	var kinked: bool = false
	## Quieta: en el host, congelada; en los demas, ya llego (y se ensena) su pose definitiva.
	var resting: bool = true
	## (No host) Poses recibidas y hora de red de la ultima pose definitiva (-1 = ninguna).
	var track: LooseWeapon.Track = null
	var rest_ms: int = -1


## El dibujo de una caja: madera clara con un aspa de tablas. Va con el cuerpo de la caja.
class BoxSurface:
	extends MechSurface

	func _draw() -> void:
		var rect: Rect2 = Rect2(-size * 0.5, size)
		draw_rect(rect, MechBoxes.COLOR_BODY)
		var inner: Rect2 = rect.grow(-MechBoxes.EDGE_WIDTH * 2.0)
		draw_line(inner.position, inner.end, MechBoxes.COLOR_PLANK, MechBoxes.PLANK_WIDTH)
		draw_line(
			Vector2(inner.end.x, inner.position.y),
			Vector2(inner.position.x, inner.end.y),
			MechBoxes.COLOR_PLANK,
			MechBoxes.PLANK_WIDTH,
		)
		draw_rect(
			rect.grow(-MechBoxes.EDGE_WIDTH * 0.5),
			MechBoxes.COLOR_EDGE,
			false,
			MechBoxes.EDGE_WIDTH,
		)
