class_name MechSurface
extends Node2D
## Superficie de una pieza del nivel que se mueve o que arrastra: una plataforma movil o giratoria,
## un ascensor, una cinta, un pilar. Es un nodo hijo del cuerpo (un rectangulo centrado en el) que:
##
##   - lo dibuja (asi el dibujo va siempre donde esta el cuerpo);
##   - dice a que velocidad se mueve el suelo en cada punto (get_velocity_at): la del cuerpo, la de
##     su giro y, en una cinta, la de la cinta. Balance sostiene al stickman en el sistema de
##     referencia del suelo que pisa: sin esto frenaria contra el mundo y la plataforma se iria
##     debajo de el;
##   - sabe donde estaba a una hora pasada de la ronda (lo pregunta a su trampa): con eso los
##     titeres, que se dibujan con retraso, se ven encima de la plataforma y no donde estaba antes.
##
## Los cuerpos: lo que se mueve es un AnimatableBody2D con sync_to_physics, al que su trampa le pone
## la posicion en cada tick de fisica (el motor deduce la velocidad y arrastra lo que lleva encima:
## medido en el escenario mech_probe, una caja suelta se aparta 0.03 px); lo que no se mueve (la
## cinta) es un StaticBody2D con constant_linear_velocity. Capa world_solid o world_oneway, mascara
## 0, y el grupo Level.GROUP_NOT_GEOMETRY: no son piezas fijas del nivel.
##
## Todas las superficies vivas estan en una lista (get_live): se consultan con cuentas, sin pasar por
## el motor de fisicas.

## Lo que se agranda el rectangulo al mirar si un punto del suelo es de esta superficie (px).
const TOUCH_TOLERANCE: float = 10.0
## Un titere "va subido" si bajo su cadera, entre estas dos distancias (px), hay una superficie.
const RIDE_MIN_DROP: float = 30.0
const RIDE_MAX_DROP: float = 84.0
const COLOR_FILL: Color = Color(0.5, 0.53, 0.62)
const COLOR_EDGE: Color = Color(0.82, 0.86, 0.95)
const COLOR_ONEWAY: Color = Color(0.5, 0.66, 0.86)
const EDGE_HEIGHT: float = 4.0
const NO_HIT: float = INF

static var _live: Array[MechSurface] = []

## Ancho y alto del rectangulo (px), centrado en el cuerpo.
var size: Vector2 = Vector2.ZERO
## Plataforma atravesable (capa world_oneway).
var oneway: bool = false
## Color del liston de una atravesable.
var slab_color: Color = COLOR_ONEWAY
## Velocidad del centro del cuerpo (px/s) y de su giro (rad/s) en el tick de fisica en curso. Las
## pone su trampa al moverlo.
var linear_velocity: Vector2 = Vector2.ZERO
var angular_velocity: float = 0.0
## (Cinta) Velocidad a la que arrastra lo que tiene encima, a lo largo de su eje X (px/s).
var belt_speed: float = 0.0
## Se dibuja apagada (0-1): la plataforma fantasma antes de irse.
var fade: float = 1.0:
	set(value):
		if not is_equal_approx(fade, value):
			fade = value
			queue_redraw()
## La linea clara del borde va tambien por debajo (una plataforma que da vueltas pisa por las dos
## caras).
var two_sided: bool = false
## Por debajo de esta y (en coordenadas del cuerpo) no se dibuja: lo que un pilar tiene hundido en
## el suelo. INF = se dibuja entero.
var clip_bottom: float = INF:
	set(value):
		if not is_equal_approx(clip_bottom, value):
			clip_bottom = value
			queue_redraw()
## Quien sabe donde estaba el cuerpo a otra hora (get_surface_transform_at), o null.
var keeper: Trap = null

var _shape_node: CollisionShape2D = null


## Crea un cuerpo rectangular con su superficie y devuelve la superficie (el cuerpo es su padre:
## get_body). `kinematic`: se va a mover (AnimatableBody2D); si no, StaticBody2D.
static func create(p_size: Vector2, p_oneway: bool, kinematic: bool) -> MechSurface:
	var body: StaticBody2D = null
	if kinematic:
		var animatable: AnimatableBody2D = AnimatableBody2D.new()
		animatable.sync_to_physics = true
		body = animatable
	else:
		body = StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = Layers.WORLD_ONEWAY if p_oneway else Layers.WORLD_SOLID
	body.collision_mask = 0
	body.add_to_group(Level.GROUP_NOT_GEOMETRY)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = p_size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "Shape"
	shape_node.shape = shape
	body.add_child(shape_node)
	var surface: MechSurface = MechSurface.new()
	surface.name = "Surface"
	surface.size = p_size
	surface.oneway = p_oneway
	body.add_child(surface)
	return surface


## Las superficies que hay ahora en el arbol.
static func get_live() -> Array[MechSurface]:
	return _live


static func has_any() -> bool:
	return not _live.is_empty()


## Superficie a la que pertenece ese punto del suelo (el que tiene un stickman bajo la cadera), o
## null. `point` en coordenadas globales.
static func find_at(point: Vector2) -> MechSurface:
	for surface: MechSurface in _live:
		if surface.is_solid() and surface.has_point(point, TOUCH_TOLERANCE):
			return surface
	return null


## Lo que hay que desplazar a un titere que se dibuja con la pose de la hora `then_ms` de la ronda
## para que siga encima de la superficie que pisaba: de donde estaba ella entonces a donde esta
## ahora. `hip`: su cadera en esa pose. Vector2.ZERO si no iba subido a ninguna.
static func find_carry(hip: Vector2, then_ms: float) -> Vector2:
	for surface: MechSurface in _live:
		if surface.keeper == null:
			continue
		var then: Transform2D = surface.keeper.get_surface_transform_at(surface, then_ms)
		var drop: float = ray_drop(then, surface.size, hip, RIDE_MAX_DROP)
		if drop < RIDE_MIN_DROP or drop > RIDE_MAX_DROP:
			continue
		var foot: Vector2 = hip + Vector2(0.0, drop)
		return surface.get_body().global_transform * (then.affine_inverse() * foot) - foot
	return Vector2.ZERO


## Distancia (px) a la que un rayo hacia abajo desde `from` toca un rectangulo de tamano `p_size`
## centrado en `xf`, o NO_HIT si no lo toca a menos de `max_drop` (o si `from` esta dentro).
static func ray_drop(xf: Transform2D, p_size: Vector2, from: Vector2, max_drop: float) -> float:
	var inverse: Transform2D = xf.affine_inverse()
	var origin: Vector2 = inverse * from
	var direction: Vector2 = inverse.basis_xform(Vector2.DOWN)
	var half: Vector2 = p_size * 0.5
	var enter: float = 0.0
	var leave: float = max_drop
	for axis: int in 2:
		if absf(direction[axis]) < 0.000001:
			if absf(origin[axis]) > half[axis]:
				return NO_HIT
			continue
		var first: float = (-half[axis] - origin[axis]) / direction[axis]
		var second: float = (half[axis] - origin[axis]) / direction[axis]
		enter = maxf(enter, minf(first, second))
		leave = minf(leave, maxf(first, second))
	if enter > leave or enter <= 0.0:
		return NO_HIT
	return enter


func _enter_tree() -> void:
	_live.append(self)


func _exit_tree() -> void:
	_live.erase(self)


func _draw() -> void:
	var rect: Rect2 = Rect2(-size * 0.5, size)
	if clip_bottom < rect.end.y:
		rect.size.y = maxf(clip_bottom - rect.position.y, 0.0)
	if oneway:
		draw_rect(rect, Color(slab_color, Level.ONEWAY_BODY_ALPHA * fade))
		draw_rect(
			Rect2(rect.position, Vector2(size.x, minf(Level.ONEWAY_SLAB_HEIGHT, size.y))),
			Color(slab_color, fade),
		)
		return
	draw_rect(rect, Color(COLOR_FILL, fade))
	draw_rect(Rect2(rect.position, Vector2(size.x, EDGE_HEIGHT)), Color(COLOR_EDGE, fade))
	if two_sided:
		draw_rect(
			Rect2(rect.position.x, rect.end.y - EDGE_HEIGHT, size.x, EDGE_HEIGHT),
			Color(COLOR_EDGE, fade),
		)


## El cuerpo de la superficie (su nodo padre).
func get_body() -> StaticBody2D:
	return get_parent() as StaticBody2D


## Verdadero si ahora mismo choca (una plataforma fantasma apagada, no).
func is_solid() -> bool:
	return not _get_shape_node().disabled


## Enciende o apaga el choque. Solo cuando cambia, y fuera del paso de fisica.
func set_solid(solid: bool) -> void:
	var shape_node: CollisionShape2D = _get_shape_node()
	if shape_node.disabled == solid:
		shape_node.set_deferred(&"disabled", not solid)


func _get_shape_node() -> CollisionShape2D:
	if _shape_node == null:
		_shape_node = get_body().get_node("Shape") as CollisionShape2D
	return _shape_node


## Verdadero si un punto global queda dentro del rectangulo agrandado `margin` px.
func has_point(point: Vector2, margin: float = 0.0) -> bool:
	var local: Vector2 = get_body().global_transform.affine_inverse() * point
	return absf(local.x) <= size.x * 0.5 + margin and absf(local.y) <= size.y * 0.5 + margin


## Verdadero si un cuerpo con la cadera en `hip` (global) puede estar de pie sobre esta superficie
## tal como esta ahora: la tiene debajo, a la distancia de quien esta de pie.
func is_under(hip: Vector2) -> bool:
	var drop: float = ray_drop(get_body().global_transform, size, hip, RIDE_MAX_DROP)
	return is_solid() and drop >= RIDE_MIN_DROP and drop <= RIDE_MAX_DROP


## Velocidad (px/s) del suelo en un punto global de la superficie: la del cuerpo, la de su giro
## alrededor del centro y la de la cinta.
func get_velocity_at(point: Vector2) -> Vector2:
	var xf: Transform2D = get_body().global_transform
	var arm: Vector2 = point - xf.origin
	return linear_velocity + Vector2(-arm.y, arm.x) * angular_velocity + xf.x * belt_speed


## Hacia donde mira la cara del rectangulo mas cercana a un punto global (unitaria).
func get_normal_at(point: Vector2) -> Vector2:
	var xf: Transform2D = get_body().global_transform
	var local: Vector2 = xf.affine_inverse() * point
	var gap_x: float = size.x * 0.5 - absf(local.x)
	var gap_y: float = size.y * 0.5 - absf(local.y)
	if gap_y <= gap_x:
		return xf.y * (1.0 if local.y >= 0.0 else -1.0)
	return xf.x * (1.0 if local.x >= 0.0 else -1.0)


## Reloj de las piezas que se mueven. La posicion de una pieza es funcion pura de la hora de la
## ronda, pero el cuerpo no puede seguir el reloj de red tal cual: en una partida en red la hora de
## dos ticks de fisica seguidos puede ser la misma (dos ticks en un frame) o saltar 20 ms, y el
## cuerpo iria a tirones (el motor deduce su velocidad de lo que avanza en cada tick, y con ella
## arrastra a quien lleva encima). Este reloj avanza un tick exacto en cada tick de fisica y se
## acerca poco a poco a la hora de la ronda; si se aparta demasiado (el reloj de red salto), se pone
## en hora de golpe.
class Clock:
	extends RefCounted

	## Por encima de esta diferencia (ms) se pone en hora de golpe.
	const SNAP_MS: float = 250.0
	## Parte de la diferencia que se corrige en cada tick, y lo mas que puede cambiar el paso.
	const GAIN: float = 0.02
	const MAX_SLEW: float = 0.25

	## Hora de la ronda (ms) a la que corresponde el cuerpo.
	var time_ms: float = NAN
	## El ultimo avance fue una puesta en hora de golpe: el cuerpo se recoloca, no "viaja".
	var snapped: bool = false


	## Avanza un tick de `delta` segundos hacia la hora de la ronda `elapsed_ms` y devuelve la hora
	## del cuerpo.
	func advance(elapsed_ms: int, delta: float) -> float:
		var step: float = delta * 1000.0
		if is_nan(time_ms) or absf(elapsed_ms - time_ms - step) > SNAP_MS:
			time_ms = elapsed_ms
			snapped = true
			return time_ms
		snapped = false
		var error: float = elapsed_ms - (time_ms + step)
		time_ms += step + clampf(error * GAIN, -step * MAX_SLEW, step * MAX_SLEW)
		return time_ms
