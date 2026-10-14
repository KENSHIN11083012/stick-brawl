class_name BulletPath
extends RefCounted
## El recorrido de una bala que rebota (bouncer): un rayo desde la boca del canon que, al dar en el
## mundo solido, sale reflejado, hasta `bounces` veces o hasta gastar su alcance. Funciones sin estado
## y sin azar: con el mismo origen, la misma direccion y el mismo mundo salen siempre los mismos
## puntos. Lo calcula el tirador (con los jugadores, para saber a quien da) y lo recalcula el host (solo
## con el mundo, para no fiarse del tirador); el aviso del host lleva los puntos, asi que los demas
## procesos dibujan lo que el host decidio, no lo que ellos calcularian.
##
## Que para una bala: el mundo solido y, si `players` es verdadero, los hurtbox. Las plataformas
## atravesables no la paran ni la hacen rebotar. El primer tramo salta los hurtbox propios (`own`); los
## siguientes no: una bala que rebota puede dar a quien la disparo.

## Lo que se separa del muro el origen de cada tramo tras un rebote (px), para no volver a darle.
const NUDGE: float = 0.5
## Por debajo de este alcance sobrante (px) no merece otro tramo.
const MIN_LEFT: float = 1.0


## El recorrido de una bala. `max_length`: alcance de todo el recorrido, rebotes incluidos.
static func trace(
	space: PhysicsDirectSpaceState2D,
	origin: Vector2,
	direction: Vector2,
	max_length: float,
	bounces: int,
	own: Array[RID],
	players: bool = true,
) -> Trace:
	var result: Trace = Trace.new()
	var mask: int = Layers.WORLD_SOLID | (Layers.HURTBOX if players else 0)
	var from: Vector2 = origin
	var heading: Vector2 = direction.normalized()
	var left: float = max_length
	var none: Array[RID] = []
	# Como mucho un tramo por rebote y el ultimo.
	for _leg: int in range(bounces + 1):
		var to: Vector2 = from + heading * left
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			from,
			to,
			mask,
			own if result.points.is_empty() else none,
		)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var found: Dictionary = space.intersect_ray(query)
		if found.is_empty():
			result.points.append(to)
			result.length = get_length(origin, result.points)
			return result
		var point: Vector2 = found["position"]
		left -= from.distance_to(point)
		result.points.append(point)
		result.length = get_length(origin, result.points)
		var hurtbox: Hurtbox = found["collider"] as Hurtbox
		if hurtbox != null:
			result.blocked = true
			if hurtbox.is_targetable():
				result.victim_id = hurtbox.player_id
				result.victim_life = hurtbox.life_id
			return result
		var normal: Vector2 = found["normal"]
		if result.bounces >= bounces or left < MIN_LEFT or normal.length_squared() < 0.25:
			result.blocked = true
			return result
		result.bounces += 1
		heading = heading.bounce(normal.normalized()).normalized()
		from = point + normal.normalized() * NUDGE
	return result


## Donde esta una bala que salio de `origin` y paso por `points` cuando lleva recorridos `distance` px
## (recortado a lo que mide el recorrido).
static func get_point_at(origin: Vector2, points: PackedVector2Array, distance: float) -> Vector2:
	var from: Vector2 = origin
	var left: float = maxf(distance, 0.0)
	for point: Vector2 in points:
		var length: float = from.distance_to(point)
		if left <= length:
			return from.lerp(point, left / length) if length > 0.0 else point
		left -= length
		from = point
	return from


## Los puntos del recorrido recortados a `distance` px: los rebotes que quedan antes y, el ultimo, el
## punto donde esta la bala a esa distancia.
static func cut(origin: Vector2, points: PackedVector2Array, distance: float) -> PackedVector2Array:
	var cut_points: PackedVector2Array = PackedVector2Array()
	var from: Vector2 = origin
	var left: float = maxf(distance, 0.0)
	for point: Vector2 in points:
		var length: float = from.distance_to(point)
		if left <= length:
			cut_points.append(from.lerp(point, left / length) if length > 0.0 else point)
			return cut_points
		cut_points.append(point)
		left -= length
		from = point
	return cut_points


## Hacia donde iba la bala en su ultimo tramo (unitaria); `fallback` si el recorrido no tiene largo.
static func get_last_direction(
	origin: Vector2,
	points: PackedVector2Array,
	fallback: Vector2,
) -> Vector2:
	var count: int = points.size()
	if count == 0:
		return fallback
	var from: Vector2 = origin if count == 1 else points[count - 2]
	var delta: Vector2 = points[count - 1] - from
	return delta.normalized() if delta.length_squared() > 0.0001 else fallback


## Cuanto mide el recorrido que pasa por `points` desde `origin`.
static func get_length(origin: Vector2, points: PackedVector2Array) -> float:
	var total: float = 0.0
	var from: Vector2 = origin
	for point: Vector2 in points:
		total += from.distance_to(point)
		from = point
	return total


## Lo que ha hecho una bala.
class Trace:
	extends RefCounted

	## Cada rebote y, el ultimo, donde acabo.
	var points: PackedVector2Array = PackedVector2Array()
	## Lo que mide el recorrido entero (px).
	var length: float = 0.0
	## Rebotes que ha hecho (los puntos menos el ultimo).
	var bounces: int = 0
	## Acabo en algo (mundo o jugador) y no por gastar su alcance.
	var blocked: bool = false
	var victim_id: int = Hitscan.NO_PLAYER
	var victim_life: int = 0


	## Lo mismo en la forma de un disparo normal: hasta donde llego y a quien dio.
	func to_result() -> Hitscan.Result:
		var result: Hitscan.Result = Hitscan.Result.new()
		result.point = points[points.size() - 1] if not points.is_empty() else Vector2.ZERO
		result.distance = length
		result.blocked = blocked
		result.victim_id = victim_id
		result.victim_life = victim_life
		return result
