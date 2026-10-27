class_name BossThrone
extends MechBoss
## El Trono (guardian 3, docs/LORE.md): el propio trono ha cobrado vida y no quiere a nadie sentado. Esta en el
## centro de la zona, sobre su lado de abajo. En cada vuelta de su patron (MechGuardian.period_ms) abre los ojos
## tallados en el respaldo (aviso) y aplasta su asiento: quien este encima o cerca sale lanzado hacia fuera
## (lejos del centro). Es lo unico del castillo que no quiere la corona (el final del lore). Mientras avisa, lo
## que va a aplastar se marca en rojo.
## Ataque nuevo (P8b, las vueltas impares desde la fase 2): rayo de los ojos. Los ojos brillan, una linea roja
## cruza la zona a la altura del pecho (BEAM_HEIGHT) a cada lado del trono y BEAM_WINDUP_MS despues sale el
## rayo por ella. Se esquiva saltando o desde una plataforma.
## Todo es funcion pura de la hora de la ronda (MechBoss).

const THRONE_SIZE: Vector2 = Vector2(200.0, 300.0)
## Lo que aplasta: el hueco del asiento y un poco a cada lado, a ras del asiento.
const CRUSH_SIZE: Vector2 = Vector2(340.0, 190.0)
const SEAT_HEIGHT: float = 110.0
const SLAM_AT: float = 0.55
const WINDUP_MS: int = 900
const CRUSH_MS: int = 260
## El rayo: cuando sale (fraccion del periodo), cuanto antes avisa, lo que dura, a que altura del suelo va
## y su grosor.
const BEAM_AT: float = 0.5
const BEAM_WINDUP_MS: int = 900
const BEAM_MS: int = 300
const BEAM_HEIGHT: float = 80.0
const BEAM_THICKNESS: float = 34.0
const WOOD: Color = Color(0.5, 0.36, 0.15)
const WOOD_DARK: Color = Color(0.3, 0.2, 0.08)
const EYES: Color = Color(1.0, 0.85, 0.35)
const DUST: Color = Color(0.85, 0.8, 0.7, 0.6)
const BEAM: Color = Color(1.0, 0.35, 0.2, 0.9)


## Hora (fase, ms) del aplastamiento en la vuelta que corre a esa hora de la ronda.
func get_slam_phase(elapsed_ms: int = 0) -> int:
	return roundi(get_period_at(elapsed_ms) * SLAM_AT)


## Hora (fase, ms) a la que sale el rayo en la vuelta que corre a esa hora.
func get_beam_phase(elapsed_ms: int) -> int:
	return roundi(get_period_at(elapsed_ms) * BEAM_AT)


## Verdadero si a esa hora aplasta su asiento (vueltas del ataque de siempre).
func is_crushing_at(elapsed_ms: int) -> bool:
	if is_new_attack_at(elapsed_ms):
		return false
	var since: int = get_phase_at(elapsed_ms) - get_slam_phase(elapsed_ms)
	return since >= 0 and since < CRUSH_MS


## Verdadero si a esa hora sale el rayo de los ojos (vueltas del ataque nuevo).
func is_beaming_at(elapsed_ms: int) -> bool:
	if not is_new_attack_at(elapsed_ms):
		return false
	var since: int = get_phase_at(elapsed_ms) - get_beam_phase(elapsed_ms)
	return since >= 0 and since < BEAM_MS


func is_attacking_at(elapsed_ms: int) -> bool:
	return is_crushing_at(elapsed_ms) or is_beaming_at(elapsed_ms)


## Avisa los WINDUP_MS de antes de aplastar, o los BEAM_WINDUP_MS de antes del rayo.
func get_warning_at(elapsed_ms: int) -> float:
	var windup: int = WINDUP_MS
	var strike: int = get_slam_phase(elapsed_ms)
	if is_new_attack_at(elapsed_ms):
		windup = BEAM_WINDUP_MS
		strike = get_beam_phase(elapsed_ms)
	var to_strike: int = strike - get_phase_at(elapsed_ms)
	if to_strike <= 0 or to_strike > windup:
		return -1.0
	return 1.0 - float(to_strike) / windup


## Lo que va a aplastar, en rojo; o la linea por la que va a salir el rayo.
func draw_warning(elapsed_ms: int, progress: float) -> void:
	var color: Color = get_warn_color(progress, elapsed_ms)
	if is_new_attack_at(elapsed_ms):
		for rect: Rect2 in get_beam_rects():
			draw_rect(Rect2(rect.position - zone.get_center(), rect.size), color)
		return
	var crush: Rect2 = get_crush_rect()
	draw_rect(Rect2(crush.position - zone.get_center(), crush.size), color)


## Lo que aplasta (mundo): el asiento y un poco a los lados, a ras del asiento.
func get_crush_rect() -> Rect2:
	var seat_y: float = zone.end.y - SEAT_HEIGHT
	return Rect2(
		zone.get_center().x - CRUSH_SIZE.x * 0.5,
		seat_y - CRUSH_SIZE.y * 0.5,
		CRUSH_SIZE.x,
		CRUSH_SIZE.y,
	)


## Por donde sale el rayo (mundo): a cada lado del trono, de su borde al de la zona, a BEAM_HEIGHT del suelo.
func get_beam_rects() -> Array[Rect2]:
	var center: float = zone.get_center().x
	var y: float = zone.end.y - BEAM_HEIGHT - BEAM_THICKNESS * 0.5
	var inner: float = THRONE_SIZE.x * 0.5
	var length: float = zone.size.x * 0.5 - inner
	return [
		Rect2(center - inner - length, y, length, BEAM_THICKNESS),
		Rect2(center + inner, y, length, BEAM_THICKNESS),
	]


func get_attack_gap(point: Vector2, elapsed_ms: int) -> float:
	if is_crushing_at(elapsed_ms):
		return Level.get_point_gap(point, get_crush_rect())
	if not is_beaming_at(elapsed_ms):
		return INF
	var gap: float = INF
	for rect: Rect2 in get_beam_rects():
		gap = minf(gap, Level.get_point_gap(point, rect))
	return gap


func get_attack_center_at(elapsed_ms: int) -> Vector2:
	if is_new_attack_at(elapsed_ms):
		return Vector2(zone.get_center().x, zone.end.y - BEAM_HEIGHT)
	return get_crush_rect().get_center()


## El rayo empuja hacia fuera desde la altura del rayo, en la vertical de la victima.
func get_source_point(hip: Vector2, elapsed_ms: int) -> Vector2:
	if is_new_attack_at(elapsed_ms):
		var center: float = zone.get_center().x
		var x: float = center + signf(hip.x - center) * THRONE_SIZE.x * 0.5
		return Vector2(x, zone.end.y - BEAM_HEIGHT)
	return super.get_source_point(hip, elapsed_ms)


func get_body_rect_at(_elapsed_ms: int) -> Rect2:
	var feet: Vector2 = Vector2(zone.get_center().x, zone.end.y)
	return Rect2(feet.x - THRONE_SIZE.x * 0.5, feet.y - THRONE_SIZE.y, THRONE_SIZE.x, THRONE_SIZE.y)


func get_head_point(_elapsed_ms: int) -> Vector2:
	return Vector2(0.0, zone.size.y * 0.5 - THRONE_SIZE.y - 30.0)


func draw_guardian(elapsed_ms: int, stunned: bool) -> void:
	var feet: Vector2 = Vector2(0.0, zone.size.y * 0.5)
	var back: Rect2 = Rect2(
		-THRONE_SIZE.x * 0.4,
		feet.y - THRONE_SIZE.y,
		THRONE_SIZE.x * 0.8,
		THRONE_SIZE.y - SEAT_HEIGHT,
	)
	var warning: bool = not stunned and get_warning_at(elapsed_ms) >= 0.0
	var crushing: bool = not stunned and is_crushing_at(elapsed_ms)
	var beaming: bool = not stunned and is_beaming_at(elapsed_ms)
	var drop: float = 18.0 if crushing else 0.0
	draw_rect(Rect2(back.position + Vector2(0.0, drop), back.size), WOOD)
	draw_rect(
		Rect2(-THRONE_SIZE.x * 0.5, feet.y - SEAT_HEIGHT + drop, THRONE_SIZE.x, 40.0),
		WOOD_DARK,
	)
	for leg: float in [-1.0, 1.0]:
		draw_rect(
			Rect2(
				leg * THRONE_SIZE.x * 0.4 - 12.0,
				feet.y - SEAT_HEIGHT + 40.0,
				24.0,
				SEAT_HEIGHT - 40.0,
			),
			WOOD_DARK,
		)
	# Los ojos tallados: cerrados, abiertos al avisar, en espiral mareado.
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = Vector2(side * 34.0, back.position.y + 70.0 + drop)
		if warning or crushing or beaming:
			draw_circle(eye, 14.0, get_eye_color(elapsed_ms, EYES))
		elif stunned:
			draw_arc(eye, 12.0, 0.0, TAU * 0.8, 10, WOOD_DARK, 4.0)
		else:
			draw_arc(eye, 14.0, 0.2, PI - 0.2, 8, WOOD_DARK, 5.0)
	if crushing:
		var crush: Rect2 = get_crush_rect()
		var local: Rect2 = Rect2(crush.position - zone.get_center(), crush.size)
		for puff: int in 3:
			draw_circle(
				Vector2(local.position.x + local.size.x * (0.15 + puff * 0.35), local.end.y - 10.0),
				24.0,
				DUST,
			)
	if beaming:
		for rect: Rect2 in get_beam_rects():
			draw_rect(Rect2(rect.position - zone.get_center(), rect.size), BEAM)
