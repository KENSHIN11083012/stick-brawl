class_name BossArmour
extends MechBoss
## La Armadura Vacia (guardian 1, docs/LORE.md): una armadura que se mueve sola, sin nadie dentro, de pie en el
## centro de la zona sobre su lado de abajo. En cada vuelta de su patron (MechGuardian.period_ms) levanta la
## espada (aviso) y la lanza a la altura del pecho: una vuelta hacia la derecha y la siguiente hacia la
## izquierda. La espada llega al borde de la zona y vuelve a su mano como un bumeran (frena en el extremo), y da
## a quien cruce. Mareada se le cae el casco al suelo: no hay nadie dentro.
## Mientras avisa, la franja que va a recorrer la espada se marca en rojo.
## Ataque nuevo (P8b, las vueltas impares desde la fase 2): tajo bajo. La lanza igual pero a ras de suelo,
## a la altura de los tobillos (LOW_SWORD_HEIGHT): se esquiva saltando.
## Todo es funcion pura de la hora de la ronda (MechBoss).

const BODY_SIZE: Vector2 = Vector2(110.0, 250.0)
const HELMET_SIZE: Vector2 = Vector2(76.0, 70.0)
## La espada: altura sobre el suelo a la que vuela, su tamano y lo que dura el viaje de ida y vuelta.
const SWORD_HEIGHT: float = 90.0
const LOW_SWORD_HEIGHT: float = 22.0
const SWORD_SIZE: Vector2 = Vector2(120.0, 26.0)
const THROW_AT: float = 0.35
const WINDUP_MS: int = 700
const FLIGHT_MS: int = 1800
const SPIN_SPEED: float = 14.0
const STEEL: Color = Color(0.5, 0.54, 0.6)
const STEEL_DARK: Color = Color(0.3, 0.32, 0.37)
const VISOR: Color = Color(0.05, 0.05, 0.07)
const GLOW: Color = Color(0.6, 0.8, 1.0)


## Hacia donde lanza en la vuelta de esa hora: +1 derecha las pares, -1 izquierda las impares.
func get_throw_side_at(elapsed_ms: int) -> int:
	return 1 if posmod(get_turn_at(elapsed_ms), 2) == 0 else -1


## A que altura del suelo vuela la espada en la vuelta que corre a esa hora: al pecho, o a los tobillos
## en el tajo bajo (P8b).
func get_sword_height_at(elapsed_ms: int) -> float:
	return LOW_SWORD_HEIGHT if is_new_attack_at(elapsed_ms) else SWORD_HEIGHT


func get_throw_phase(elapsed_ms: int = 0) -> int:
	return roundi(get_period_at(elapsed_ms) * THROW_AT)


## Cuanto del viaje lleva la espada a esa hora (0 en la mano, 1 en el extremo), o -1 si esta en la mano.
func get_flight_at(elapsed_ms: int) -> float:
	var since: int = get_phase_at(elapsed_ms) - get_throw_phase(elapsed_ms)
	if since < 0 or since >= FLIGHT_MS:
		return -1.0
	return 0.5 - 0.5 * cos(float(since) / FLIGHT_MS * TAU)


func is_attacking_at(elapsed_ms: int) -> bool:
	return get_flight_at(elapsed_ms) >= 0.0


## Avisa los WINDUP_MS de antes de lanzar.
func get_warning_at(elapsed_ms: int) -> float:
	var to_throw: int = get_throw_phase(elapsed_ms) - get_phase_at(elapsed_ms)
	if to_throw <= 0 or to_throw > WINDUP_MS:
		return -1.0
	return 1.0 - float(to_throw) / WINDUP_MS


## La franja que va a recorrer la espada, en rojo, del lado al que la va a lanzar.
func draw_warning(elapsed_ms: int, progress: float) -> void:
	var y: float = zone.size.y * 0.5 - get_sword_height_at(elapsed_ms) - SWORD_SIZE.y * 0.5
	var inner: float = BODY_SIZE.x * 0.5
	var length: float = zone.size.x * 0.5 - inner
	var left: float = inner if get_throw_side_at(elapsed_ms) > 0 else -inner - length
	draw_rect(Rect2(left, y, length, SWORD_SIZE.y), get_warn_color(progress, elapsed_ms))


## Donde esta la espada a esa hora (centro, coordenadas del mundo).
func get_sword_center_at(elapsed_ms: int) -> Vector2:
	var height: float = get_sword_height_at(elapsed_ms)
	var hand: Vector2 = Vector2(zone.get_center().x, zone.end.y - height)
	var flight: float = maxf(get_flight_at(elapsed_ms), 0.0)
	var reach: float = zone.size.x * 0.5 - SWORD_SIZE.x * 0.5
	return hand + Vector2(get_throw_side_at(elapsed_ms) * reach * flight, 0.0)


func get_attack_gap(point: Vector2, elapsed_ms: int) -> float:
	if not is_attacking_at(elapsed_ms):
		return INF
	var center: Vector2 = get_sword_center_at(elapsed_ms)
	return Level.get_point_gap(point, Rect2(center - SWORD_SIZE * 0.5, SWORD_SIZE))


func get_attack_center_at(elapsed_ms: int) -> Vector2:
	return get_sword_center_at(elapsed_ms)


func get_body_rect_at(_elapsed_ms: int) -> Rect2:
	var feet: Vector2 = Vector2(zone.get_center().x, zone.end.y)
	var height: float = BODY_SIZE.y + HELMET_SIZE.y
	return Rect2(feet.x - BODY_SIZE.x * 0.5, feet.y - height, BODY_SIZE.x, height)


func get_head_point(_elapsed_ms: int) -> Vector2:
	return Vector2(0.0, zone.size.y * 0.5 - BODY_SIZE.y - HELMET_SIZE.y - 20.0)


func draw_guardian(elapsed_ms: int, stunned: bool) -> void:
	var feet: Vector2 = Vector2(0.0, zone.size.y * 0.5)
	var body: Rect2 = Rect2(
		feet.x - BODY_SIZE.x * 0.5,
		feet.y - BODY_SIZE.y,
		BODY_SIZE.x,
		BODY_SIZE.y,
	)
	draw_rect(Rect2(body.position.x + 10.0, body.end.y - 90.0, 34.0, 90.0), STEEL_DARK)
	draw_rect(Rect2(body.end.x - 44.0, body.end.y - 90.0, 34.0, 90.0), STEEL_DARK)
	draw_rect(Rect2(body.position, Vector2(body.size.x, body.size.y - 90.0)), STEEL)
	# El casco: en su sitio, o en el suelo si esta mareada (no hay nadie dentro).
	var helmet: Rect2 = Rect2(
		-HELMET_SIZE.x * 0.5,
		body.position.y - HELMET_SIZE.y,
		HELMET_SIZE.x,
		HELMET_SIZE.y,
	)
	if stunned:
		helmet = Rect2(body.end.x + 20.0, feet.y - HELMET_SIZE.y, HELMET_SIZE.x, HELMET_SIZE.y)
	draw_rect(helmet, STEEL)
	draw_line(
		helmet.position + Vector2(10.0, 26.0),
		helmet.position + Vector2(HELMET_SIZE.x - 10.0, 26.0),
		VISOR,
		8.0,
	)
	var phase: int = get_phase_at(elapsed_ms)
	var to_throw: int = get_throw_phase(elapsed_ms) - phase
	var warning: bool = not stunned and to_throw > 0 and to_throw <= WINDUP_MS
	if not stunned and (warning or get_stage_at(elapsed_ms) > 0):
		draw_line(
			helmet.position + Vector2(14.0, 26.0),
			helmet.position + Vector2(HELMET_SIZE.x - 14.0, 26.0),
			get_eye_color(elapsed_ms, GLOW),
			4.0,
		)
	# La espada: en la mano (levantada al avisar) o volando.
	var hand: Vector2 = Vector2(body.end.x + 10.0, body.position.y + 60.0)
	if is_attacking_at(elapsed_ms) and not stunned:
		var sword: Vector2 = get_sword_center_at(elapsed_ms) - zone.get_center()
		draw_set_transform(sword, elapsed_ms * 0.001 * SPIN_SPEED, Vector2.ONE)
		draw_rect(Rect2(-SWORD_SIZE * 0.5, SWORD_SIZE), STEEL)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var tip: Vector2 = hand + (
			Vector2(0.0, -SWORD_SIZE.x) if warning else Vector2(0.0, SWORD_SIZE.x)
		)
		draw_line(hand, tip, STEEL, 12.0)
