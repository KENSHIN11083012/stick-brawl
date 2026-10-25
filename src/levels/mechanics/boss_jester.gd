class_name BossJester
extends MechBoss
## El Bufon (guardian 2, docs/LORE.md): el unico que se rie de todo. Sentado en el centro de la zona, sobre su
## lado de abajo, en cada vuelta de su patron (MechGuardian.period_ms) tira THROWS cosas en arco a puntos del
## suelo de la zona: unas son tartas (caen y no hacen nada) y otras bombas de broma que explotan al caer y lanzan
## a quien pillen. Donde cae cada una cambia de una vuelta a otra pero sale de una cuenta fija (get_target_x), sin
## azar: todos los procesos ven lo mismo. Se ve donde va a caer (una sombra en el suelo) mientras vuela, y una
## bomba marca ademas en rojo lo que alcanza su explosion.
## Todo es funcion pura de la hora de la ronda (MechBoss).

const THROWS: int = 3
## Cuando sale cada lanzamiento en la vuelta (fraccion del periodo) y lo que tarda en caer.
const THROW_AT: Array[float] = [0.2, 0.4, 0.6]
const FLIGHT_MS: int = 900
## Lo que dura la explosion de una bomba al caer y su radio.
const BLAST_MS: int = 220
const BLAST_RADIUS: float = 95.0
const ARC_HEIGHT: float = 260.0
const BODY_SIZE: Vector2 = Vector2(120.0, 130.0)
const HEAD_RADIUS: float = 40.0
const COAT: Color = Color(0.5, 0.22, 0.56)
const BELLS: Color = Color(0.92, 0.76, 0.18)
const FACE: Color = Color(0.95, 0.88, 0.8)
const PIE: Color = Color(0.95, 0.85, 0.6)
const BOMB: Color = Color(0.15, 0.15, 0.18)
const BLAST: Color = Color(1.0, 0.6, 0.25, 0.75)
const SHADOW: Color = Color(0.0, 0.0, 0.0, 0.35)


## Verdadero si el lanzamiento `index` de la vuelta `turn` es una bomba (si no, una tarta).
func is_bomb(turn: int, index: int) -> bool:
	return posmod(turn + index, 2) == 0


## Donde cae el lanzamiento `index` de la vuelta `turn` (x del mundo): un punto del suelo de la zona, lejos
## del propio Bufon, que sale de una cuenta fija.
func get_target_x(turn: int, index: int) -> float:
	var mix: int = posmod(turn * 7919 + index * 104729 + trap_id * 31, 1000)
	var side: float = -1.0 if posmod(turn + index * 3, 2) == 0 else 1.0
	var margin: float = BLAST_RADIUS
	var span: float = zone.size.x * 0.5 - BODY_SIZE.x - margin
	return zone.get_center().x + side * (BODY_SIZE.x + span * float(mix) / 999.0)


## Ms desde que salio el lanzamiento `index` en la vuelta de esa hora (negativo si aun no ha salido).
func get_since_throw(elapsed_ms: int, index: int) -> int:
	return get_phase_at(elapsed_ms) - roundi(get_period_at(elapsed_ms) * THROW_AT[index])


## Donde esta en el aire el lanzamiento `index` a esa hora (mundo), o Vector2.INF si no esta volando.
func get_flying_point(elapsed_ms: int, index: int) -> Vector2:
	var since: int = get_since_throw(elapsed_ms, index)
	if since < 0 or since >= FLIGHT_MS:
		return Vector2.INF
	var t: float = float(since) / FLIGHT_MS
	var hand: Vector2 = Vector2(zone.get_center().x, zone.end.y - BODY_SIZE.y)
	var land: Vector2 = Vector2(get_target_x(get_turn_at(elapsed_ms), index), zone.end.y)
	return hand.lerp(land, t) - Vector2(0.0, ARC_HEIGHT * 4.0 * t * (1.0 - t))


## Centro de la explosion de la bomba `index` a esa hora, o Vector2.INF si no esta explotando.
func get_blast_point(elapsed_ms: int, index: int) -> Vector2:
	var turn: int = get_turn_at(elapsed_ms)
	var since: int = get_since_throw(elapsed_ms, index) - FLIGHT_MS
	if not is_bomb(turn, index) or since < 0 or since >= BLAST_MS:
		return Vector2.INF
	return Vector2(get_target_x(turn, index), zone.end.y - BLAST_RADIUS * 0.3)


func is_attacking_at(elapsed_ms: int) -> bool:
	for index: int in THROWS:
		if get_blast_point(elapsed_ms, index) != Vector2.INF:
			return true
	return false


## Avisa mientras vuela una bomba (lo que lleva del vuelo la que va mas adelantada).
func get_warning_at(elapsed_ms: int) -> float:
	var turn: int = get_turn_at(elapsed_ms)
	var progress: float = -1.0
	for index: int in THROWS:
		var since: int = get_since_throw(elapsed_ms, index)
		if is_bomb(turn, index) and since >= 0 and since < FLIGHT_MS:
			progress = maxf(progress, float(since) / FLIGHT_MS)
	return progress


## Donde va a explotar cada bomba que vuela: lo que alcanza, en rojo, mas fuerte cuanto antes va a caer.
func draw_warning(elapsed_ms: int, _progress: float) -> void:
	var turn: int = get_turn_at(elapsed_ms)
	for index: int in THROWS:
		var since: int = get_since_throw(elapsed_ms, index)
		if not is_bomb(turn, index) or since < 0 or since >= FLIGHT_MS:
			continue
		var land: Vector2 = Vector2(get_target_x(turn, index), zone.end.y - BLAST_RADIUS * 0.3)
		draw_circle(
			land - zone.get_center(),
			BLAST_RADIUS,
			get_warn_color(float(since) / FLIGHT_MS, elapsed_ms),
		)


func get_attack_gap(point: Vector2, elapsed_ms: int) -> float:
	var gap: float = INF
	for index: int in THROWS:
		var blast: Vector2 = get_blast_point(elapsed_ms, index)
		if blast != Vector2.INF:
			gap = minf(gap, maxf(point.distance_to(blast) - BLAST_RADIUS, 0.0))
	return gap


func get_attack_center_at(elapsed_ms: int) -> Vector2:
	for index: int in THROWS:
		var blast: Vector2 = get_blast_point(elapsed_ms, index)
		if blast != Vector2.INF:
			return blast
	return zone.get_center()


func get_source_point(hip: Vector2, elapsed_ms: int) -> Vector2:
	var best: Vector2 = zone.get_center()
	var best_gap: float = INF
	for index: int in THROWS:
		var blast: Vector2 = get_blast_point(elapsed_ms, index)
		if blast != Vector2.INF and hip.distance_to(blast) < best_gap:
			best_gap = hip.distance_to(blast)
			best = blast
	return best


func get_body_rect_at(_elapsed_ms: int) -> Rect2:
	var feet: Vector2 = Vector2(zone.get_center().x, zone.end.y)
	var height: float = BODY_SIZE.y + HEAD_RADIUS * 2.0
	return Rect2(feet.x - BODY_SIZE.x * 0.5, feet.y - height, BODY_SIZE.x, height)


func get_head_point(_elapsed_ms: int) -> Vector2:
	return Vector2(0.0, zone.size.y * 0.5 - BODY_SIZE.y - HEAD_RADIUS * 2.4)


func draw_guardian(elapsed_ms: int, stunned: bool) -> void:
	var feet: Vector2 = Vector2(0.0, zone.size.y * 0.5)
	var offset: Vector2 = -zone.get_center()
	var bob: float = 0.0 if stunned else absf(sin(elapsed_ms * 0.008)) * 6.0
	draw_rect(
		Rect2(
			feet.x - BODY_SIZE.x * 0.5,
			feet.y - BODY_SIZE.y - bob,
			BODY_SIZE.x,
			BODY_SIZE.y + bob,
		),
		COAT,
	)
	var head: Vector2 = Vector2(0.0, feet.y - BODY_SIZE.y - HEAD_RADIUS - bob)
	draw_circle(head, HEAD_RADIUS, FACE)
	for side: float in [-1.0, 1.0]:
		var tip: Vector2 = head + Vector2(side * 62.0, -40.0 + (30.0 if stunned else 0.0))
		draw_colored_polygon(
			PackedVector2Array(
				[head + Vector2(side * 10.0, -30.0), head + Vector2(side * 40.0, -34.0), tip]
			),
			COAT,
		)
		draw_circle(tip, 9.0, BELLS)
	# La sonrisa (y, mareado, la boca abierta).
	if stunned:
		draw_circle(head + Vector2(0.0, 14.0), 8.0, COAT)
	else:
		draw_arc(head + Vector2(0.0, 6.0), 18.0, 0.3, PI - 0.3, 10, COAT, 4.0)
		# Desde la fase 2, los ojos del color de la fase.
		if get_stage_at(elapsed_ms) > 0:
			for side: float in [-1.0, 1.0]:
				draw_circle(head + Vector2(side * 14.0, -8.0), 6.0, get_eye_color(elapsed_ms, COAT))
	if stunned:
		return
	var turn: int = get_turn_at(elapsed_ms)
	for index: int in THROWS:
		var flying: Vector2 = get_flying_point(elapsed_ms, index)
		if flying != Vector2.INF:
			var land: Vector2 = Vector2(get_target_x(turn, index), zone.end.y) + offset
			draw_circle(land, 20.0, SHADOW)
			draw_circle(flying + offset, 16.0, BOMB if is_bomb(turn, index) else PIE)
		var blast: Vector2 = get_blast_point(elapsed_ms, index)
		if blast != Vector2.INF:
			draw_circle(blast + offset, BLAST_RADIUS, BLAST)
