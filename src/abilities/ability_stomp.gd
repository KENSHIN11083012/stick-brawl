class_name AbilityStomp
extends Ability
## Pisoton (verde): solo en el aire. Una caida en picado, recta y muy rapida, que al aterrizar
## suelta una onda a ras de suelo: golpea a todos los demas jugadores que esten cerca del punto de
## impacto, lanzandolos hacia fuera y hacia arriba.
##
## Dos tiempos (Ability.Stage): START al pulsar (empieza la caida) e IMPACT al aterrizar (la onda).
## El host solo acepta un IMPACT, con el numero de su START y dentro de `max_dive_ticks`; los
## golpes de la onda solo valen despues de ese IMPACT aceptado.
##
## La caida: en cada tick los 11 cuerpos reciben el mismo cambio de velocidad, el justo para que el
## conjunto baje a `dive_speed` y apenas se mueva de lado (se queda con `horizontal_keep` de la
## velocidad horizontal que llevaba). Cuando ya nota suelo debajo (a menos de un cuerpo), baja lo
## justo para llegar de pie en el tick siguiente: no se estampa. Aterriza en lo primero que tenga
## debajo, tambien una plataforma atravesable (las reglas de siempre: es solida si se viene de
## arriba). Si en `max_dive_ticks` no ha tocado suelo (se cayo del nivel), la caida se acaba sin onda.
## En el suelo no sale (y el cooldown no empieza): hace falta estar en el aire y con el suelo a mas
## de `min_clearance` px de la cadera, para que un saltito no valga.
##
## A quien da la onda (is_in_shockwave, geometria pura con la cadera de cada jugador): a menos de
## `radius` px en horizontal del punto de impacto, y con la cadera entre `reach_below` px por debajo
## de la linea del suelo del impacto y `reach_above` px por encima (de pie en ese suelo la cadera
## esta a 56: alcanza a quien tenga los pies hasta unos 60 px por encima). Nunca al que pisa.

const MAX_RADIUS: float = 400.0
const MAX_DIVE_TICKS: int = 600
## Altura de la cadera de un stickman de pie sobre el suelo (StickmanConfig.stand_height).
const STAND_HEIGHT: float = 56.0

@export_group("Pisoton")
## Velocidad de la caida (px/s).
@export var dive_speed: float = 1500.0
## Velocidad minima de bajada en el ultimo tramo, ya con suelo debajo (px/s).
@export var landing_speed: float = 240.0
## Parte de la velocidad horizontal que conserva al empezar a caer.
@export var horizontal_keep: float = 0.15
## Distancia minima de la cadera al suelo para poder empezar (px). De pie son 56.
@export var min_clearance: float = 76.0
## Ticks que dura como mucho la caida.
@export var max_dive_ticks: int = 240
@export_group("Onda")
## Distancia horizontal maxima del punto de impacto a la cadera de un golpeado (px).
@export var radius: float = 150.0
## Hasta donde llega la onda por encima y por debajo de la linea del suelo, a la cadera (px).
@export var reach_above: float = 120.0
@export var reach_below: float = 40.0


func prepare(ctx: AbilityController) -> bool:
	var stickman: Stickman = ctx.stickman
	if stickman.is_grounded():
		return false
	if stickman.get_ground_distance() < min_clearance:
		return false
	ctx.use_vector = Vector2.DOWN
	return true


func start(ctx: AbilityController) -> void:
	ctx.use_speed = ctx.use_velocity.x * horizontal_keep


func tick(ctx: AbilityController) -> bool:
	var stickman: Stickman = ctx.stickman
	if ctx.elapsed_ticks > max_dive_ticks:
		return false
	if ctx.elapsed_ticks > 0 and stickman.is_grounded():
		_land(ctx)
		return false
	var speed: float = dive_speed
	var distance: float = stickman.get_ground_distance()
	if is_finite(distance):
		# Ya hay suelo a la vista: lo justo para llegar a la altura de estar de pie en un tick.
		var per_tick: float = (distance - STAND_HEIGHT) * Engine.physics_ticks_per_second
		speed = clampf(per_tick, landing_speed, dive_speed)
	ctx.set_vertical_speed(speed)
	ctx.set_horizontal_speed(ctx.use_speed)
	stickman.move_target_speed = 0.0
	stickman.set_target_pose(PoseLibrary.fall())
	return true


## Aterrizo: se para, anuncia el impacto y propone un golpe a cada jugador al alcance de la onda.
func _land(ctx: AbilityController) -> void:
	var stickman: Stickman = ctx.stickman
	ctx.set_vertical_speed(0.0)
	ctx.set_horizontal_speed(0.0)
	var center: Vector2 = stickman.get_center()
	var distance: float = stickman.get_ground_distance()
	if not is_finite(distance):
		distance = STAND_HEIGHT
	var impact: Vector2 = Vector2(center.x, center.y + distance)
	ctx.use_flag = true
	ctx.send_impact(impact)
	if attack == null:
		return
	var seq: int = ctx.next_attack_seq()
	for target: AbilityTarget in ctx.get_targets():
		if not is_in_shockwave(impact, target.center, radius, reach_above, reach_below):
			continue
		# Hacia fuera del punto de impacto; justo encima, hacia donde mira el que pisa.
		var away: int = stickman.facing
		if absf(target.center.x - impact.x) > 1.0:
			away = 1 if target.center.x > impact.x else -1
		ctx.propose_hit(target, attack, seq, target.center, away)


## Verdadero si la onda de un impacto en `impact` (un punto de la linea del suelo) alcanza a un
## jugador con la cadera en `hip`: a `p_radius` px o menos en horizontal, y no mas de `above` px por
## encima ni de `below` px por debajo de esa linea (en pantalla, Y crece hacia abajo).
static func is_in_shockwave(
	impact: Vector2,
	hip: Vector2,
	p_radius: float,
	above: float,
	below: float,
) -> bool:
	if absf(hip.x - impact.x) > p_radius:
		return false
	var height: float = impact.y - hip.y
	return height <= above and height >= -below


func host_allows_hit(entry: AbilityLedger.Entry, now_ms: int) -> bool:
	return entry.impact_done and now_ms - entry.impact_time_ms <= get_hit_window_ms()


func get_impact_window_ms() -> int:
	return roundi(max_dive_ticks * 1000.0 / Engine.physics_ticks_per_second) + AbilityLedger.MAX_AGE_MS


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super.validate()
	if not (dive_speed > 0.0 and dive_speed <= MAX_SPEED):
		problems.append("velocidad de caida %s fuera de (0, %s]" % [dive_speed, MAX_SPEED])
	if not (landing_speed > 0.0 and landing_speed <= dive_speed):
		problems.append("velocidad de llegada %s fuera de (0, velocidad de caida]" % landing_speed)
	if horizontal_keep < 0.0 or horizontal_keep > 1.0:
		problems.append("parte de la velocidad horizontal %s fuera de [0, 1]" % horizontal_keep)
	if min_clearance < STAND_HEIGHT:
		problems.append("altura minima %s por debajo de la de estar de pie" % min_clearance)
	if max_dive_ticks < 1 or max_dive_ticks > MAX_DIVE_TICKS:
		problems.append("caida de %d ticks fuera de 1-%d" % [max_dive_ticks, MAX_DIVE_TICKS])
	if not (radius > 0.0 and radius <= MAX_RADIUS):
		problems.append("radio %s fuera de (0, %s]" % [radius, MAX_RADIUS])
	if reach_above < STAND_HEIGHT or reach_below < 0.0:
		problems.append("la onda no llega a la cadera de quien esta de pie")
	if attack == null:
		problems.append("el pisoton no tiene ataque")
	elif attack.reach < radius:
		problems.append("el alcance de su ataque (%s) es menor que el radio" % attack.reach)
	return problems
