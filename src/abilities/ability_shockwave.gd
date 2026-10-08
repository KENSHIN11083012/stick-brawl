class_name AbilityShockwave
extends Ability
## Onda de choque (azul): un empujon corto en cono hacia donde se apunta. A todos los demas
## jugadores que esten dentro del cono les hace poco dano y los empuja lejos, a lo largo del
## apuntado: sirve para sacar a alguien de una plataforma, no para matar desde el centro.
## (Sustituye a la "burbuja reflectora" del plan 5.7, que el escudo de todos dejo sin sentido.)
##
## Es instantanea: en el tick de la pulsacion se mira quien esta dentro del cono (is_in_cone,
## geometria pura: del centro de la cadera del que la usa al centro de la cadera de cada rival) y a
## cada uno se le propone un golpe con `attack`, por la cadena de siempre (el escudo de frente lo
## bloquea). El host lanza a cada golpeado hacia donde se apunto, levantado un poco (`lift`) para
## que despegue del suelo: como el empuje casi no crece con el %, la distancia es parecida siempre.
##
## Proyectiles: mientras la onda esta "viva" (`active_ticks` desde el uso), un punto del cono es de
## la onda (AbilityAuthority.find_shockwave_at): es el gancho para que las armas la usen para
## desviar o destruir proyectiles. Hoy nadie lo llama.

const MAX_RANGE: float = 400.0
## Por debajo de esta componente horizontal del apuntado, el lado del golpe lo da donde esta el
## golpeado respecto al que empuja.
const AIM_SIDE_DEADZONE: float = 0.05

@export_group("Onda")
## Largo del cono (px), del centro del que la usa al centro del golpeado.
@export var cone_range: float = 170.0
## Medio angulo del cono (grados) a cada lado del apuntado.
@export var half_angle_degrees: float = 35.0
## Cuanto se levanta el lanzamiento sobre el apuntado: se suma (0, -lift) a la direccion unitaria.
@export var lift: float = 0.35
## Ticks, desde el uso, durante los que la onda sigue desviando proyectiles.
@export var active_ticks: int = 18


func start(ctx: AbilityController) -> void:
	if attack == null:
		return
	var origin: Vector2 = ctx.use_origin
	var aim: Vector2 = ctx.use_vector
	var seq: int = ctx.next_attack_seq()
	for target: AbilityTarget in ctx.get_targets():
		if not is_in_cone(origin, aim, target.center, cone_range, half_angle_degrees):
			continue
		var push_side: int = ctx.stickman.facing
		if absf(aim.x) > AIM_SIDE_DEADZONE:
			push_side = 1 if aim.x > 0.0 else -1
		elif absf(target.center.x - origin.x) > 1.0:
			push_side = 1 if target.center.x > origin.x else -1
		ctx.propose_hit(target, attack, seq, target.center, push_side)


func blocks_actions() -> bool:
	return false


## Verdadero si `point` esta dentro del cono que sale de `origin` hacia `direction`: a `p_range` px
## o menos y a `half_degrees` grados o menos de la direccion. El propio origen cuenta como dentro.
static func is_in_cone(
	origin: Vector2,
	direction: Vector2,
	point: Vector2,
	p_range: float,
	half_degrees: float,
) -> bool:
	var to_point: Vector2 = point - origin
	var distance: float = to_point.length()
	if distance > p_range:
		return false
	if distance < 0.001:
		return true
	if not direction.is_finite() or direction.length_squared() < 0.000001:
		return false
	return absf(direction.angle_to(to_point)) <= deg_to_rad(half_degrees)


## Direccion (unitaria) hacia la que sale lanzado un golpeado: la del apuntado, levantada `p_lift`.
static func get_launch_direction(aim: Vector2, p_lift: float) -> Vector2:
	var raised: Vector2 = aim.normalized() + Vector2(0.0, -p_lift)
	if raised.length_squared() < 0.000001:
		return Vector2.UP
	return raised.normalized()


## (Host) Verdadero si un punto del mundo esta dentro de la onda de ese uso aceptado.
func covers_point(entry: AbilityLedger.Entry, point: Vector2) -> bool:
	return is_in_cone(entry.origin, entry.vector, point, cone_range, half_angle_degrees)


func get_active_ms() -> int:
	return roundi(active_ticks * 1000.0 / Engine.physics_ticks_per_second)


func host_get_launch(
	entry: AbilityLedger.Entry,
	_request: Protocol.HitRequest,
	velocity: Vector2,
) -> Vector2:
	return get_launch_direction(entry.vector, lift) * velocity.length()


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super.validate()
	if not (cone_range > 0.0 and cone_range <= MAX_RANGE):
		problems.append("largo del cono %s fuera de (0, %s]" % [cone_range, MAX_RANGE])
	if not (half_angle_degrees > 0.0 and half_angle_degrees <= 90.0):
		problems.append("medio angulo %s fuera de (0, 90]" % half_angle_degrees)
	if lift < 0.0 or lift > 1.0:
		problems.append("elevacion %s fuera de [0, 1]" % lift)
	if active_ticks < 0 or active_ticks > MAX_HIT_WINDOW_TICKS:
		problems.append("ticks activos %d fuera de 0-%d" % [active_ticks, MAX_HIT_WINDOW_TICKS])
	if attack == null:
		problems.append("la onda no tiene ataque")
	elif attack.reach < cone_range:
		problems.append("el alcance de su ataque (%s) es menor que el cono" % attack.reach)
	return problems
