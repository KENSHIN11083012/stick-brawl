class_name Hitscan
extends RefCounted
## Las balas: un rayo instantaneo, sin cuerpo (plan 5.2). Funciones sin estado que usan el tirador
## (para saber a que da su disparo) y el host (para comprobar lo que el tirador dice).
##
## Que para una bala: el mundo solido (capa world_solid) y los hurtbox de los jugadores. Las
## plataformas atravesables (world_oneway) NO la paran: son listones por los que se sube y se baja,
## y una bala los cruza igual que un jugador. Lo primero que toca el rayo es a lo que da.

## Mascara del rayo de un disparo (plan 5.2: mundo solido + hurtbox, con areas).
const SHOT_MASK: int = Layers.WORLD_SOLID | Layers.HURTBOX
const NO_PLAYER: int = -1


## Lanza un disparo desde `origin` hacia `direction` (unitaria), hasta `max_range` px. `exclude`:
## los hurtbox que no cuentan (los del propio tirador, o los de quien devuelve la bala).
static func cast(
	space: PhysicsDirectSpaceState2D,
	origin: Vector2,
	direction: Vector2,
	max_range: float,
	exclude: Array[RID],
) -> Result:
	var result: Result = Result.new()
	result.distance = max_range
	result.point = origin + direction * max_range
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		origin,
		result.point,
		SHOT_MASK,
		exclude,
	)
	query.collide_with_areas = true
	query.collide_with_bodies = true
	var found: Dictionary = space.intersect_ray(query)
	if found.is_empty():
		return result
	var point: Vector2 = found["position"]
	result.blocked = true
	result.point = point
	result.distance = origin.distance_to(point)
	var hurtbox: Hurtbox = found["collider"] as Hurtbox
	if hurtbox != null and hurtbox.is_targetable():
		result.victim_id = hurtbox.player_id
		result.victim_life = hurtbox.life_id
	return result


## Distancia (px) a la que el mundo solido corta el tramo de `from` a `to`, o INF si no lo corta.
static func get_wall_distance(
	space: PhysicsDirectSpaceState2D,
	from: Vector2,
	to: Vector2,
) -> float:
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from,
		to,
		Layers.WORLD_SOLID,
	)
	var found: Dictionary = space.intersect_ray(query)
	if found.is_empty():
		return INF
	var point: Vector2 = found["position"]
	return from.distance_to(point)


## Distancia (px) de `point` al tramo que sale de `origin` hacia `direction` (unitaria) y mide
## `length`: lo lejos que queda alguien de la linea de un disparo.
static func get_distance_to_ray(
	origin: Vector2,
	direction: Vector2,
	length: float,
	point: Vector2,
) -> float:
	var along: float = clampf((point - origin).dot(direction), 0.0, maxf(length, 0.0))
	return point.distance_to(origin + direction * along)


## Los RID de los hurtbox de un nodo de jugador (Stickman o StickmanPuppet): lo que un rayo debe
## saltarse para no dar a ese jugador.
static func get_hurtbox_rids(player_node: Node) -> Array[RID]:
	var rids: Array[RID] = []
	var boxes: Array[Hurtbox] = []
	if player_node is Stickman:
		boxes = (player_node as Stickman).get_hurtboxes()
	elif player_node is StickmanPuppet:
		boxes = (player_node as StickmanPuppet).get_hurtboxes()
	for hurtbox: Hurtbox in boxes:
		rids.append(hurtbox.get_rid())
	return rids


## A que da un disparo.
class Result:
	extends RefCounted

	## Donde acaba el rayo (lo que toco, o el final de su alcance) y a que distancia del origen.
	var point: Vector2 = Vector2.ZERO
	var distance: float = 0.0
	## Toco algo (mundo o jugador). Falso: se perdio en el aire.
	var blocked: bool = false
	## Jugador al que dio y su vida, o NO_PLAYER si dio en el mundo o en nada.
	var victim_id: int = NO_PLAYER
	var victim_life: int = 0
