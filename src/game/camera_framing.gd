class_name CameraFraming
extends RefCounted
## Cuentas de la camara de grupo, sin nodos ni viewport (para poder probarlas solas).
## Unidades: pixeles del mundo. `screen` es el tamano visible del viewport (1920x1080 de base); con
## zoom z se ve un trozo de mundo de tamano screen / z. `limits` es la zona de la que la vista no
## debe salirse; un Rect2 sin area significa "sin limites".
##
## Como se encuadra un grupo: la caja que envuelve los centros de los jugadores, mas los margenes;
## el zoom mayor con el que esa caja cabe, dentro de [zoom_min, zoom_max]; y el centro de la caja,
## corrido lo justo para que la vista no se salga de los limites. Si con ese zoom la vista seria
## mas grande que los limites, el zoom sube hasta que quepa (sin pasar de zoom_max): en un nivel
## pequeno nunca se llega a zoom_min.

const MIN_SIZE: float = 1.0

## Margen alrededor de los jugadores. El centro de un jugador es su cadera: arriba hay que dejar
## sitio para la cabeza y abajo para las piernas, ademas del aire para ver venir las cosas.
var margin_side: float = 300.0
var margin_top: float = 260.0
var margin_bottom: float = 220.0
var zoom_min: float = 0.45
var zoom_max: float = 1.1


## Rectangulo que envuelve `points`. Sin puntos devuelve un Rect2 vacio.
static func bounds_of(points: PackedVector2Array) -> Rect2:
	if points.is_empty():
		return Rect2()
	var box: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		box = box.expand(point)
	return box


## Zoom con el que un area de tamano `size` cabe entera en pantalla.
static func fit_zoom(size: Vector2, screen: Vector2) -> float:
	return minf(screen.x / maxf(size.x, MIN_SIZE), screen.y / maxf(size.y, MIN_SIZE))


## Zoom minimo con el que la vista cabe dentro de un area de tamano `size`.
static func cover_zoom(size: Vector2, screen: Vector2) -> float:
	return maxf(screen.x / maxf(size.x, MIN_SIZE), screen.y / maxf(size.y, MIN_SIZE))


## Trozo de mundo que se ve con la camara en `center` y zoom `zoom`.
static func view_rect(center: Vector2, zoom: float, screen: Vector2) -> Rect2:
	var size: Vector2 = screen / zoom
	return Rect2(center - size * 0.5, size)


## Corre `center` lo justo para que la vista no se salga de `limits`. En el eje en el que la vista
## es mas grande que los limites, la deja centrada en ellos.
static func clamp_center(center: Vector2, zoom: float, screen: Vector2, limits: Rect2) -> Vector2:
	if not limits.has_area():
		return center
	var half: Vector2 = screen / zoom * 0.5
	return Vector2(
		_clamp_axis(center.x, half.x, limits.position.x, limits.end.x),
		_clamp_axis(center.y, half.y, limits.position.y, limits.end.y),
	)


## Muelle criticamente amortiguado hacia cero, con la solucion exacta: el resultado no depende de
## en cuantos pasos se reparta el tiempo. `offset` es valor - objetivo; devuelve el offset nuevo.
## Con `omega` (1/s) mas alto llega antes; partiendo de parado nunca se pasa del objetivo.
static func spring_offset(offset: float, velocity: float, omega: float, delta: float) -> float:
	return (offset + (velocity + omega * offset) * delta) * exp(-omega * delta)


## Velocidad del mismo muelle tras `delta` segundos.
static func spring_velocity(offset: float, velocity: float, omega: float, delta: float) -> float:
	return (velocity - omega * (velocity + omega * offset) * delta) * exp(-omega * delta)


## spring_offset para un punto.
static func spring_offset_2d(
	offset: Vector2,
	velocity: Vector2,
	omega: float,
	delta: float,
) -> Vector2:
	return (offset + (velocity + omega * offset) * delta) * exp(-omega * delta)


## spring_velocity para un punto.
static func spring_velocity_2d(
	offset: Vector2,
	velocity: Vector2,
	omega: float,
	delta: float,
) -> Vector2:
	return (velocity - omega * (velocity + omega * offset) * delta) * exp(-omega * delta)


## Caja que hay que ver para encuadrar `points`: la que los envuelve, mas los margenes.
func box_of(points: PackedVector2Array) -> Rect2:
	return bounds_of(points).grow_individual(margin_side, margin_top, margin_side, margin_bottom)


## Zoom para ver una caja de tamano `size`, dentro de [zoom_min, zoom_max] y sin que la vista sea
## mas grande que `limits` (mientras zoom_max lo permita).
func zoom_for(size: Vector2, screen: Vector2, limits: Rect2 = Rect2()) -> float:
	var wanted: float = fit_zoom(size, screen)
	if limits.has_area():
		wanted = maxf(wanted, cover_zoom(limits.size, screen))
	return clampf(wanted, zoom_min, zoom_max)


static func _clamp_axis(value: float, half: float, low: float, high: float) -> float:
	if 2.0 * half >= high - low:
		return (low + high) * 0.5
	return clampf(value, low + half, high - half)
