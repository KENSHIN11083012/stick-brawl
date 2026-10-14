class_name Explosion
extends RefCounted
## Las cuentas de una explosion. Funciones sin estado: a quien alcanza, con cuanto dano y hacia
## donde lo lanza. Quien las usa es el host (ProjectileAuthority), que abre un golpe por jugador
## alcanzado con CombatAuthority.host_open_hit: el dano, el lanzamiento, el escudo, la
## invencibilidad y las vidas son los de cualquier golpe.
##
## Alcance: la distancia que cuenta es la del centro de la explosion al punto mas cercano del
## cuerpo del jugador (los centros de su cabeza, su pecho y su cadera: lo que tiene hurtbox).
## Hasta `blast_inner_radius` el dano y el knockback son los del centro (WeaponData.damage,
## base_knockback, knockback_growth); de ahi al borde (`blast_radius`) bajan en linea recta hasta
## `edge_damage` y `edge_knockback_scale`; mas alla no llega.
## Hacia donde sale la victima: alejandose del centro, con un poco de subida (`lift`). Si el centro
## cae encima de ese punto del cuerpo (un impacto directo), hacia donde iba el proyectil.
## Que la tapa: el mundo solido. Si entre el centro y los tres puntos del cuerpo hay pared o suelo,
## ese jugador no recibe nada (las plataformas atravesables no tapan, como con las balas).

## Con el centro mas cerca que esto del cuerpo (px), "alejandose del centro" no dice nada.
const MIN_DIRECTION_DISTANCE: float = 6.0
## Segmentos del cuerpo que cuentan para el alcance (los que tienen hurtbox).
const BODY_SEGMENTS: Array[int] = [Segment.Id.HEAD, Segment.Id.CHEST, Segment.Id.HIP]
const POSE_STRIDE: int = 3


## Cuanto llega de la explosion a `distance` px del centro: 1.0 hasta `inner`, bajando en linea
## recta hasta 0.0 en `radius`; -1.0 si no llega (mas alla del radio).
static func get_factor(distance: float, inner: float, radius: float) -> float:
	if not is_finite(distance) or distance > radius:
		return -1.0
	if distance <= inner or radius <= inner:
		return 1.0
	return clampf((radius - distance) / (radius - inner), 0.0, 1.0)


## Dano, en decimas de %, a `distance` px del centro; -1 si no llega.
static func get_damage_tenths(weapon: WeaponData, distance: float) -> int:
	var shell: ProjectileData = weapon.projectile
	var factor: float = get_factor(distance, shell.blast_inner_radius, shell.blast_radius)
	if factor < 0.0:
		return -1
	return roundi(lerpf(shell.edge_damage, weapon.damage, factor) * Protocol.PERCENT_SCALE)


## Lo que le hace a un jugador la explosion de esa arma con el centro en `center`. `body_point`:
## el punto de su cuerpo mas cercano al centro. `travel`: hacia donde iba el proyectil (o cero).
static func resolve(
	weapon: WeaponData,
	center: Vector2,
	body_point: Vector2,
	travel: Vector2 = Vector2.ZERO,
) -> Blast:
	var blast: Blast = Blast.new()
	var shell: ProjectileData = weapon.projectile
	blast.distance = center.distance_to(body_point)
	blast.factor = get_factor(blast.distance, shell.blast_inner_radius, shell.blast_radius)
	if blast.factor < 0.0:
		return blast
	blast.reaches = true
	blast.damage_tenths = get_damage_tenths(weapon, blast.distance)
	blast.damage = float(blast.damage_tenths) / Protocol.PERCENT_SCALE
	var kept: float = lerpf(shell.edge_knockback_scale, 1.0, blast.factor)
	blast.base_knockback = weapon.base_knockback * kept
	blast.knockback_growth = weapon.knockback_growth * kept
	blast.direction = get_direction(center, body_point, shell.lift, travel)
	blast.facing = -1 if blast.direction.x < 0.0 else 1
	blast.angle_degrees = get_angle_degrees(blast.direction)
	return blast


## Hacia donde sale un jugador (unitaria): alejandose del centro y un poco hacia arriba.
static func get_direction(
	center: Vector2,
	body_point: Vector2,
	lift: float,
	travel: Vector2 = Vector2.ZERO,
) -> Vector2:
	var away: Vector2 = body_point - center
	if away.length() < MIN_DIRECTION_DISTANCE:
		away = travel if travel.length_squared() > 0.0001 else Vector2.UP
	var lifted: Vector2 = away.normalized() + Vector2(0.0, -lift)
	if lifted.length_squared() < 0.0001:
		return Vector2.UP
	return lifted.normalized()


## El angulo sobre la horizontal (grados, de -90 a 90) con el que Knockback.get_launch_direction
## da esa direccion, mirando hacia el lado de su x.
static func get_angle_degrees(direction: Vector2) -> float:
	return rad_to_deg(atan2(-direction.y, absf(direction.x)))


## Los puntos del cuerpo que cuentan para el alcance, sacados de una pose (33 numeros).
static func get_body_points(pose: PackedFloat32Array) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if pose.size() != StickmanView.POSE_FLOATS:
		return points
	for id: int in BODY_SEGMENTS:
		points.append(Vector2(pose[id * POSE_STRIDE], pose[id * POSE_STRIDE + 1]))
	return points


## El punto de `points` mas cercano a `center` de los que la explosion ve (sin mundo solido de por
## medio); Vector2.INF si no ve ninguno. `space` nulo: no se mira el mundo.
static func find_nearest_visible(
	space: PhysicsDirectSpaceState2D,
	center: Vector2,
	points: PackedVector2Array,
) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_distance: float = INF
	for point: Vector2 in points:
		var distance: float = center.distance_squared_to(point)
		if distance >= best_distance:
			continue
		if space != null and is_blocked(space, center, point):
			continue
		best = point
		best_distance = distance
	return best


## Verdadero si entre el centro de la explosion y ese punto hay mundo solido.
static func is_blocked(space: PhysicsDirectSpaceState2D, center: Vector2, point: Vector2) -> bool:
	if center.is_equal_approx(point):
		return false
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		center,
		point,
		Layers.WORLD_SOLID,
	)
	return not space.intersect_ray(query).is_empty()


## Lo que una explosion le hace a un jugador.
class Blast:
	extends RefCounted

	## Le llega (esta dentro del radio).
	var reaches: bool = false
	var distance: float = 0.0
	## 1.0 = como en el centro; 0.0 = justo en el borde.
	var factor: float = -1.0
	var damage_tenths: int = 0
	var damage: float = 0.0
	var base_knockback: float = 0.0
	var knockback_growth: float = 0.0
	## Hacia donde sale (unitaria), y lo mismo como lo pide un golpe: angulo sobre la horizontal y lado.
	var direction: Vector2 = Vector2.UP
	var angle_degrees: float = 90.0
	var facing: int = 1
