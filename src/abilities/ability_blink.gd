class_name AbilityBlink
extends Ability
## Blink (amarillo): un salto instantaneo de `distance` px hacia donde se apunta (angulo libre). Los
## 11 cuerpos se mueven a la vez en un solo tick (Stickman.teleport), asi que las articulaciones no
## notan nada; los demas procesos lo ven desaparecer en un sitio y aparecer en el otro, sin pasar
## por el medio (el contador de teletransportes del snapshot).
##
## Nunca se entra en geometria solida. El camino se recorre a pasos de `search_step` px con la caja
## del cuerpo: mientras el paso entero cabe, se avanza; si no cabe, se intenta solo su parte
## horizontal o solo la vertical (se resbala a lo largo de la pared o del suelo) y, si tampoco, el
## salto acaba ahi. Asi no se cruza una pared, y apuntando un poco hacia abajo con los pies en el
## suelo el blink sale a ras de suelo en vez de no salir. Las plataformas atravesables no cuentan:
## se cruzan.
## Tampoco se sale de la zona de muerte a proposito: una posicion a menos de `blast_margin` px de su
## borde cuenta como ocupada (salvo que ya se este ahi fuera al pulsar).
## Si al final quedan menos de `min_distance` px, no hay blink y el cooldown no empieza.
##
## Velocidad: tras el salto el conjunto se queda con `velocity_keep` de la que llevaba (el mismo
## recorte para los 11 cuerpos). No se conserva entera para que un blink en plena caida o en pleno
## lanzamiento sirva de algo, y no se pone a cero para que no se quede "clavado" en el aire.

const MAX_DISTANCE: float = 600.0
## Los pasos de busqueda no pueden pasar de esto: el solido mas fino de un nivel mide 48 px.
const MAX_SEARCH_STEP: float = 16.0

@export_group("Blink")
## Lo que salta en campo abierto (px).
@export var distance: float = 200.0
## Con menos sitio libre que esto (px), no sale.
@export var min_distance: float = 40.0
## Paso de la busqueda de sitio (px).
@export var search_step: float = 4.0
## Lo que se encoge la caja del cuerpo al mirar si cabe (px): estar apoyado en el suelo no es
## estar dentro de el.
@export var skin: float = 3.0
## Medio ancho y alto que se da a cada hueso alrededor de su centro al hacer la caja del cuerpo (px).
@export var body_margin: float = 16.0
## Distancia minima al borde de la zona de muerte tras el salto (px).
@export var blast_margin: float = 60.0
## Parte de la velocidad que conserva tras el salto (0 = parado, 1 = toda).
@export var velocity_keep: float = 0.3


func prepare(ctx: AbilityController) -> bool:
	var box: Rect2 = get_body_box(ctx.stickman, body_margin, skin)
	var safe: Rect2 = ctx.get_blast_rect()
	if safe.has_area():
		safe = safe.grow(-blast_margin)
	# Solo se exige seguir dentro si ya se esta dentro: desde fuera se puede volver.
	var keep_inside: bool = safe.has_area() and safe.has_point(box.get_center())
	var fits: Callable = func(candidate: Rect2) -> bool:
		if keep_inside and not safe.has_point(candidate.get_center()):
			return false
		return ctx.is_space_free(candidate)
	var offset: Vector2 = find_offset(box, ctx.get_aim(), distance, search_step, fits)
	if offset.length() < min_distance:
		return false
	ctx.use_vector = offset
	return true


func start(ctx: AbilityController) -> void:
	ctx.stickman.teleport(ctx.use_vector)
	ctx.shift_velocity(ctx.use_velocity * (velocity_keep - 1.0))


func blocks_actions() -> bool:
	return false


## Caja (sin girar) que envuelve el cuerpo de un stickman: los centros de sus huesos con
## `margin` px alrededor, y por abajo justo hasta donde llega (Stickman.get_bottom_y), encogida
## `shrink` px por cada lado.
static func get_body_box(stickman: Stickman, margin: float, shrink: float) -> Rect2:
	var low: Vector2 = Vector2(INF, INF)
	var high: Vector2 = Vector2(-INF, -INF)
	for segment: Segment in stickman.segments:
		low = low.min(segment.global_position)
		high = high.max(segment.global_position)
	low -= Vector2(margin, margin)
	high.x += margin
	high.y = maxf(stickman.get_bottom_y(), high.y)
	return Rect2(low, high - low).grow(-shrink)


## Desplazamiento (px) que puede hacer una caja `box` hacia `direction` sin pasar por sitio ocupado,
## como mucho `distance` de recorrido, a pasos de `step`. `fits(Rect2) -> bool` dice si la caja cabe
## en un sitio. Cuando el paso entero no cabe se prueba solo su parte mas larga (horizontal o
## vertical) y despues la otra: resbala a lo largo de lo que estorba. Cero si no puede moverse.
static func find_offset(
	box: Rect2,
	direction: Vector2,
	distance: float,
	step: float,
	fits: Callable,
) -> Vector2:
	if not direction.is_finite() or direction.length_squared() < 0.000001 or step <= 0.0:
		return Vector2.ZERO
	var along: Vector2 = direction.normalized()
	var moved: Vector2 = Vector2.ZERO
	var left: float = distance
	while left > 0.001:
		var length: float = minf(step, left)
		left -= length
		var whole: Vector2 = along * length
		var parts: Array[Vector2] = [whole, Vector2(whole.x, 0.0), Vector2(0.0, whole.y)]
		if absf(whole.y) > absf(whole.x):
			parts = [whole, Vector2(0.0, whole.y), Vector2(whole.x, 0.0)]
		var advanced: bool = false
		for part: Vector2 in parts:
			if part.length_squared() < 0.0001:
				continue
			var free: bool = fits.call(Rect2(box.position + moved + part, box.size))
			if free:
				moved += part
				advanced = true
				break
		if not advanced:
			break
	return moved


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super.validate()
	if not (distance > 0.0 and distance <= MAX_DISTANCE):
		problems.append("distancia %s fuera de (0, %s]" % [distance, MAX_DISTANCE])
	if not (min_distance > 0.0 and min_distance <= distance):
		problems.append("distancia minima %s fuera de (0, distancia]" % min_distance)
	if not (search_step > 0.0 and search_step <= MAX_SEARCH_STEP):
		problems.append("paso de busqueda %s fuera de (0, %s]" % [search_step, MAX_SEARCH_STEP])
	if skin < 0.0 or skin >= body_margin:
		problems.append("piel %s fuera de [0, margen del cuerpo)" % skin)
	if blast_margin < 0.0:
		problems.append("margen con la zona de muerte negativo")
	if velocity_keep < 0.0 or velocity_keep > 1.0:
		problems.append("parte de la velocidad %s fuera de [0, 1]" % velocity_keep)
	if attack != null:
		problems.append("el blink no golpea: no lleva ataque")
	return problems
