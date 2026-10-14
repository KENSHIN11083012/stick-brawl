class_name Explosion
extends RefCounted
## Las cuentas de una explosion. Funciones sin estado: a quien alcanza, con cuanto dano y hacia
## donde lo lanza. Quien las usa es el host (host_open_hits), que abre un golpe por jugador
## alcanzado con CombatAuthority.host_open_hit: el dano, el lanzamiento, el escudo, la
## invencibilidad y las vidas son los de cualquier golpe. Vale para las dos explosiones del juego:
## la del proyectil de un lanzador (ProjectileAuthority; sus numeros salen de WeaponData.projectile)
## y la diminuta de una bala (pistola dorada; sus numeros son los `blast_*` del arma: dano igual en
## todo el radio y angulo de salida fijo). Los numeros de cada una van en un Shape (shape_of).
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


## Los numeros de la explosion de esa arma: la de su proyectil si es un lanzador, la de su bala si
## la tiene (WeaponData.has_blast), o null si esa arma no explota.
static func shape_of(weapon: WeaponData) -> Shape:
	if weapon == null:
		return null
	var shape: Shape = Shape.new()
	var shell: ProjectileData = weapon.projectile
	if shell != null:
		shape.radius = shell.blast_radius
		shape.inner_radius = shell.blast_inner_radius
		shape.center_damage = weapon.damage
		shape.edge_damage = shell.edge_damage
		shape.base_knockback = weapon.base_knockback
		shape.knockback_growth = weapon.knockback_growth
		shape.edge_knockback_scale = shell.edge_knockback_scale
		shape.lift = shell.lift
		return shape
	if not weapon.has_blast():
		return null
	# La de una bala: lo mismo en todo su radio, y la victima sale con un angulo fijo.
	shape.radius = weapon.blast_radius
	shape.inner_radius = weapon.blast_radius
	shape.center_damage = weapon.blast_damage
	shape.edge_damage = weapon.blast_damage
	shape.base_knockback = weapon.blast_base_knockback
	shape.knockback_growth = weapon.blast_knockback_growth
	shape.fixed_angle_degrees = weapon.blast_angle_degrees
	return shape


## Dano, en decimas de %, a `distance` px del centro; -1 si no llega.
static func get_damage_tenths(weapon: WeaponData, distance: float) -> int:
	return get_shape_damage_tenths(shape_of(weapon), distance)


static func get_shape_damage_tenths(shape: Shape, distance: float) -> int:
	if shape == null:
		return -1
	var factor: float = get_factor(distance, shape.inner_radius, shape.radius)
	if factor < 0.0:
		return -1
	return roundi(lerpf(shape.edge_damage, shape.center_damage, factor) * Protocol.PERCENT_SCALE)


## Lo que le hace a un jugador la explosion de esa arma con el centro en `center`. `body_point`:
## el punto de su cuerpo mas cercano al centro. `travel`: hacia donde iba el proyectil (o cero).
static func resolve(
	weapon: WeaponData,
	center: Vector2,
	body_point: Vector2,
	travel: Vector2 = Vector2.ZERO,
) -> Blast:
	return resolve_shape(shape_of(weapon), center, body_point, travel)


## Lo mismo con los numeros de la explosion ya sacados (shape_of).
static func resolve_shape(
	shape: Shape,
	center: Vector2,
	body_point: Vector2,
	travel: Vector2 = Vector2.ZERO,
) -> Blast:
	var blast: Blast = Blast.new()
	if shape == null:
		return blast
	blast.distance = center.distance_to(body_point)
	blast.factor = get_factor(blast.distance, shape.inner_radius, shape.radius)
	if blast.factor < 0.0:
		return blast
	blast.reaches = true
	blast.damage_tenths = get_shape_damage_tenths(shape, blast.distance)
	blast.damage = float(blast.damage_tenths) / Protocol.PERCENT_SCALE
	var kept: float = lerpf(shape.edge_knockback_scale, 1.0, blast.factor)
	blast.base_knockback = shape.base_knockback * kept
	blast.knockback_growth = shape.knockback_growth * kept
	if is_finite(shape.fixed_angle_degrees):
		# Angulo fijo, hacia el lado contrario al centro.
		blast.facing = 1 if body_point.x >= center.x else -1
		blast.angle_degrees = shape.fixed_angle_degrees
		blast.direction = Knockback.get_launch_direction(blast.angle_degrees, blast.facing)
		return blast
	blast.direction = get_direction(center, body_point, shape.lift, travel)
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


## (Host) La explosion: abre un golpe (origen EXPLOSION) por cada jugador dentro del radio y a la
## vista del centro, en orden de jugador, tambien a quien la causo (a ese, sin atacante: el host no
## abre golpes de un jugador a si mismo). Devuelve lo que paso con cada jugador al que llegaba.
## `weapon_id`: el tipo de arma; `seq`: lo que viaja como numero del golpe (el proyectil o el
## disparo); `skip_id`: un jugador que no la recibe (a quien ya dio la bala), o -1.
static func host_open_hits(
	combat: CombatAuthority,
	players: SpawnManager,
	space: PhysicsDirectSpaceState2D,
	shape: Shape,
	weapon_id: int,
	owner_id: int,
	seq: int,
	center: Vector2,
	travel: Vector2 = Vector2.ZERO,
	skip_id: int = -1,
) -> Array[Reach]:
	var reached: Array[Reach] = []
	if shape == null:
		return reached
	var spawned: PackedInt32Array = players.get_spawned_ids()
	spawned.sort()
	for player_id: int in spawned:
		if player_id == skip_id:
			continue
		var points: PackedVector2Array = get_body_points(
			HeldWeapon.get_pose_of(players.get_player_node(player_id)),
		)
		if points.is_empty():
			continue
		var reach: Reach = Reach.new()
		reach.player_id = player_id
		var point: Vector2 = find_nearest_visible(space, center, points)
		if not point.is_finite():
			# Tapado por el mundo: solo se apunta si, sin la pared, le habria llegado.
			var hidden: Vector2 = find_nearest_visible(null, center, points)
			if resolve_shape(shape, center, hidden, travel).reaches:
				reach.blocked = true
				reach.distance = center.distance_to(hidden)
				reached.append(reach)
			continue
		var blast: Blast = resolve_shape(shape, center, point, travel)
		if not blast.reaches:
			continue
		var spec: CombatAuthority.HitSpec = CombatAuthority.HitSpec.new()
		spec.attacker_id = -1 if player_id == owner_id else owner_id
		spec.victim_id = player_id
		spec.victim_life = players.get_life_id(player_id)
		spec.source = Protocol.HitSource.EXPLOSION
		spec.source_id = weapon_id
		spec.seq = seq
		spec.facing = blast.facing
		spec.hit_position = center
		spec.damage = blast.damage
		spec.base_knockback = blast.base_knockback
		spec.knockback_growth = blast.knockback_growth
		spec.angle_degrees = blast.angle_degrees
		reach.distance = blast.distance
		reach.damage_tenths = blast.damage_tenths
		reach.hit_id = combat.host_open_hit(spec)
		reached.append(reach)
	return reached


## Los numeros de una explosion (ver shape_of).
class Shape:
	extends RefCounted

	## Hasta donde llega y hasta donde hace el dano entero (px).
	var radius: float = 0.0
	var inner_radius: float = 0.0
	## Dano en el centro y en el borde, en puntos de %.
	var center_damage: float = 0.0
	var edge_damage: float = 0.0
	## Knockback en el centro, y la parte que queda en el borde (0 a 1).
	var base_knockback: float = 0.0
	var knockback_growth: float = 0.0
	var edge_knockback_scale: float = 1.0
	## Cuanto "levanta" (se suma hacia arriba a la direccion de salida).
	var lift: float = 0.0
	## Angulo fijo con el que sale la victima, en grados sobre la horizontal y hacia el lado
	## contrario al centro; NAN = alejandose del centro (con `lift`).
	var fixed_angle_degrees: float = NAN


## (Host) Lo que paso con un jugador al que llegaba una explosion.
class Reach:
	extends RefCounted

	var player_id: int = -1
	var distance: float = 0.0
	var damage_tenths: int = 0
	## El golpe abierto, o 0 si no se abrio (invencible, fuera de PLAYING, o tapado).
	var hit_id: int = 0
	## Estaba dentro del radio pero el mundo solido lo tapaba: no recibe nada.
	var blocked: bool = false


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
