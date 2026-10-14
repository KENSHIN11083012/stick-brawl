class_name ProjectilePath
extends RefCounted
## La trayectoria de un proyectil, como cuenta. Funciones sin estado.
##
## Un proyectil no tiene cuerpo ni viaja por la red tick a tick: su camino es una cadena de TRAMOS.
## Un tramo es un punto de salida, una velocidad, una gravedad y la hora de red a la que empieza;
## donde esta el proyectil a cualquier hora posterior sale de una formula (get_position). El primer
## tramo es el disparo; cada rebote (o cada vez que echa a rodar, o se cae de donde rodaba) abre un
## tramo nuevo que empieza en el punto y la hora del choque.
##
## Para que el camino sea el mismo en todos los procesos, los choques con el mundo no se buscan
## "cuando toca el tick" de cada uno, sino en PASOS fijos contados desde el inicio del tramo: el
## paso k va del instante k/120 s al (k+1)/120 s del tramo, y en cada paso se lanza un rayo de donde
## estaba a donde estaria (advance_step). Cada proceso da los pasos que ya han vencido a su hora de
## red; como los pasos no dependen de cuando los da, el mismo tramo contra la misma geometria da
## el mismo rebote, en el mismo punto y a la misma hora, en el host y en los clientes. El host
## ademas anuncia cada tramo nuevo (ProjectileAuthority): si un cliente calculo otra cosa (una caja
## que alli aun no se habia roto), se queda con lo que dice el host.
##
## Que para a un proyectil: el mundo solido, por cualquier lado, y las plataformas atravesables
## solo si viene de arriba y cae sobre ellas (como un jugador). Los jugadores los mira solo el host
## (cast_players): cada proceso los ve en un sitio un poco distinto.
##
## Rodar: un rebote contra el suelo que ya casi no levanta deja el proyectil rodando (tramo
## `resting`): sin gravedad y frenandose solo (REST_DRAG). Si se le acaba el suelo, cae.

const STEPS_PER_SECOND: int = 120
## Por debajo de esta velocidad de rebote contra el suelo (px/s) ya no bota: rueda.
const REST_SPEED: float = 90.0
## Freno de un proyectil que rueda (1/s): recorre velocidad / REST_DRAG px hasta pararse.
const REST_DRAG: float = 4.0
## Una superficie es suelo si su normal mira asi de arriba.
const FLOOR_NORMAL_Y: float = -0.7
## Lo que se mira por debajo de un proyectil que rueda para saber si sigue apoyado (px).
const SUPPORT_REACH: float = 4.0
## Tramos como mucho en una cadena (el indice viaja en un byte; en el ultimo se queda quieto).
const MAX_LEGS: int = 32
const MAX_ONEWAY_PASSES: int = 4


static func make_leg(
	origin: Vector2,
	velocity: Vector2,
	gravity: float,
	start_ms: int,
	resting: bool = false,
) -> Leg:
	var leg: Leg = Leg.new()
	leg.origin = origin
	leg.velocity = velocity
	leg.gravity = 0.0 if resting else gravity
	leg.start_ms = start_ms
	leg.resting = resting
	return leg


## Donde esta el proyectil `seconds` despues del inicio del tramo.
static func get_position(leg: Leg, seconds: float) -> Vector2:
	var time: float = maxf(seconds, 0.0)
	if leg.resting:
		return leg.origin + leg.velocity * ((1.0 - exp(-REST_DRAG * time)) / REST_DRAG)
	return (leg.origin + leg.velocity * time + Vector2(0.0, 0.5 * leg.gravity * time * time))


## Su velocidad (px/s) en ese instante del tramo.
static func get_velocity(leg: Leg, seconds: float) -> Vector2:
	var time: float = maxf(seconds, 0.0)
	if leg.resting:
		return leg.velocity * exp(-REST_DRAG * time)
	return leg.velocity + Vector2(0.0, leg.gravity * time)


## Donde esta a la hora de red `time_ms` (puede llevar decimales).
static func get_position_at_ms(leg: Leg, time_ms: float) -> Vector2:
	return get_position(leg, (time_ms - leg.start_ms) / 1000.0)


## Pasos del tramo que ya han vencido a la hora de red `time_ms` (0 antes de que empiece).
static func get_steps_due(leg: Leg, time_ms: int) -> int:
	var elapsed_ms: int = time_ms - leg.start_ms
	if elapsed_ms <= 0:
		return 0
	@warning_ignore("integer_division")
	return elapsed_ms * STEPS_PER_SECOND / 1000


## Instante del tramo (s) en el que empieza el paso `step` (y acaba el anterior).
static func get_step_seconds(step: int) -> float:
	return float(step) / STEPS_PER_SECOND


## Tramo de la cadena que manda a la hora `time_ms`: el ultimo que ya ha empezado (0 si ninguno).
static func find_leg(chain: Array[Leg], time_ms: float) -> int:
	var index: int = chain.size() - 1
	while index > 0 and chain[index].start_ms > time_ms:
		index -= 1
	return maxi(index, 0)


## Donde esta, a la hora de red `time_ms`, un proyectil que sigue esa cadena de tramos.
static func get_chain_position(chain: Array[Leg], time_ms: float) -> Vector2:
	if chain.is_empty():
		return Vector2.INF
	return get_position_at_ms(chain[find_leg(chain, time_ms)], time_ms)


## La velocidad con la que sale de un choque: lo que llevaba contra la superficie se da la vuelta y
## se queda en `restitution`; lo que llevaba a lo largo de ella, en `friction_keep`.
static func reflect(
	velocity: Vector2,
	normal: Vector2,
	restitution: float,
	friction_keep: float,
) -> Vector2:
	var into: float = velocity.dot(normal)
	if into >= 0.0:
		return velocity
	var along: Vector2 = velocity - normal * into
	return along * friction_keep - normal * (into * restitution)


## El tramo que sigue a un choque del tramo `leg` en el instante `seconds`: rebota o, si da en
## el suelo y ya casi no levanta, echa a rodar.
static func make_bounce(
	leg: Leg,
	seconds: float,
	contact: Contact,
	shell: ProjectileData,
	world_gravity: float,
) -> Leg:
	var incoming: Vector2 = get_velocity(leg, seconds)
	var outgoing: Vector2 = reflect(
		incoming,
		contact.normal,
		shell.restitution,
		shell.friction_keep,
	)
	var is_floor: bool = contact.normal.y <= FLOOR_NORMAL_Y
	var rests: bool = leg.resting
	if is_floor:
		rests = outgoing.dot(contact.normal) < REST_SPEED
	if rests:
		# Rodando solo queda lo que lleva a lo largo del suelo.
		outgoing = Vector2(outgoing.x, 0.0)
	return make_leg(
		contact.point + contact.normal * shell.radius,
		outgoing,
		shell.get_gravity(world_gravity),
		leg.start_ms + floori(seconds * 1000.0),
		rests,
	)


## Da el paso `step_index` del tramo contra el mundo. Lo que devuelve dice de donde a donde fue el
## centro del proyectil en ese paso y, si toco el mundo, donde (`contact`) y con que tramo sigue si
## es de los que rebotan (`next`). Un proyectil que rodaba y se queda sin suelo: `next` es su caida.
static func advance_step(
	space: PhysicsDirectSpaceState2D,
	leg: Leg,
	step_index: int,
	shell: ProjectileData,
	world_gravity: float,
) -> Step:
	var step: Step = Step.new()
	var seconds: float = get_step_seconds(step_index)
	step.from = get_position(leg, seconds)
	step.to = get_position(leg, get_step_seconds(step_index + 1))
	if leg.resting and not has_support(space, step.from, shell.radius):
		step.to = step.from
		step.next = make_leg(
			step.from,
			get_velocity(leg, seconds),
			shell.get_gravity(world_gravity),
			leg.start_ms + floori(seconds * 1000.0),
		)
		return step
	var contact: Contact = cast_world(space, step.from, step.to, shell.radius)
	if contact == null:
		return step
	var hit_seconds: float = (float(step_index) + contact.fraction) / STEPS_PER_SECOND
	step.contact = contact
	step.contact_ms = leg.start_ms + floori(hit_seconds * 1000.0)
	step.to = contact.center
	if shell.contact == ProjectileData.Contact.BOUNCE:
		step.next = make_bounce(leg, hit_seconds, contact, shell, world_gravity)
	return step


## Lo primero del mundo que toca un proyectil de ese radio al ir de `from` a `to`, o null.
static func cast_world(
	space: PhysicsDirectSpaceState2D,
	from: Vector2,
	to: Vector2,
	radius: float,
) -> Contact:
	var travel: Vector2 = to - from
	var length: float = travel.length()
	if length < 0.001:
		return null
	var direction: Vector2 = travel / length
	var exclude: Array[RID] = []
	for attempt: int in MAX_ONEWAY_PASSES:
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			from,
			to + direction * radius,
			Layers.WORLD,
			exclude,
		)
		var found: Dictionary = space.intersect_ray(query)
		if found.is_empty():
			return null
		var normal: Vector2 = found["normal"]
		var body: CollisionObject2D = found["collider"] as CollisionObject2D
		var oneway: bool = body != null and (body.collision_layer & Layers.WORLD_SOLID) == 0
		if oneway and not (direction.y > 0.0 and normal.y <= FLOOR_NORMAL_Y):
			# Una plataforma atravesable solo para lo que le cae encima.
			var rid: RID = found["rid"]
			exclude.append(rid)
			continue
		var contact: Contact = Contact.new()
		var point: Vector2 = found["position"]
		contact.point = point
		contact.normal = normal
		contact.fraction = clampf((from.distance_to(point) - radius) / length, 0.0, 1.0)
		contact.center = from + travel * contact.fraction
		return contact
	return null


## Verdadero si un proyectil de ese radio con el centro en `center` tiene suelo justo debajo.
static func has_support(space: PhysicsDirectSpaceState2D, center: Vector2, radius: float) -> bool:
	return cast_world(space, center, center + Vector2(0.0, SUPPORT_REACH), radius) != null


## (Host) El primer jugador al que toca un proyectil al ir de `from` a `to`, o null. `exclude`: los
## hurtbox que no cuentan (los de quien lo disparo).
static func cast_players(
	space: PhysicsDirectSpaceState2D,
	from: Vector2,
	to: Vector2,
	exclude: Array[RID],
) -> PlayerContact:
	if from.is_equal_approx(to):
		return null
	var skip: Array[RID] = exclude.duplicate()
	for attempt: int in Protocol.MAX_PLAYERS * Hurtbox.SEGMENTS.size():
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			from,
			to,
			Layers.HURTBOX,
			skip,
		)
		query.collide_with_areas = true
		query.collide_with_bodies = false
		var found: Dictionary = space.intersect_ray(query)
		if found.is_empty():
			return null
		var hurtbox: Hurtbox = found["collider"] as Hurtbox
		if hurtbox == null or not hurtbox.is_targetable():
			var rid: RID = found["rid"]
			skip.append(rid)
			continue
		var contact: PlayerContact = PlayerContact.new()
		var point: Vector2 = found["position"]
		contact.hurtbox = hurtbox
		contact.point = point
		contact.fraction = clampf(from.distance_to(point) / from.distance_to(to), 0.0, 1.0)
		return contact
	return null


## Un tramo de la trayectoria.
class Leg:
	extends RefCounted

	## De donde sale y con que velocidad (px, px/s).
	var origin: Vector2 = Vector2.ZERO
	var velocity: Vector2 = Vector2.ZERO
	## Gravedad que nota (px/s^2, hacia abajo). 0 = recto, o rodando.
	var gravity: float = 0.0
	## Hora de red a la que empieza.
	var start_ms: int = 0
	## Rueda apoyado en el suelo: sin gravedad y frenandose solo.
	var resting: bool = false


## Un choque con el mundo.
class Contact:
	extends RefCounted

	## Punto de la superficie que toco y hacia donde mira esa superficie.
	var point: Vector2 = Vector2.ZERO
	var normal: Vector2 = Vector2.UP
	## Donde quedo el centro del proyectil, y que parte del paso llevaba recorrida (0 a 1).
	var center: Vector2 = Vector2.ZERO
	var fraction: float = 0.0


## Un paso de un tramo (ver advance_step).
class Step:
	extends RefCounted

	var from: Vector2 = Vector2.ZERO
	## Hasta donde llego el centro: el final del paso, o donde choco.
	var to: Vector2 = Vector2.ZERO
	var contact: Contact = null
	## Hora de red del choque.
	var contact_ms: int = 0
	## El tramo con el que sigue (rebote, rodar, caida), o null si sigue en el mismo o se acaba.
	var next: Leg = null


## (Host) Un jugador tocado por el proyectil.
class PlayerContact:
	extends RefCounted

	var hurtbox: Hurtbox = null
	var point: Vector2 = Vector2.ZERO
	var fraction: float = 0.0
