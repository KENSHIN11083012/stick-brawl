class_name BossThrone
extends MechBoss
## El Trono (guardian 3, docs/LORE.md): el propio trono ha cobrado vida y no quiere a nadie sentado. Esta en el
## centro de la zona, sobre su lado de abajo. En cada vuelta de su patron (MechGuardian.period_ms) abre los ojos
## tallados en el respaldo (aviso) y aplasta su asiento: quien este encima o cerca sale lanzado hacia fuera
## (lejos del centro). Es lo unico del castillo que no quiere la corona (el final del lore). Mientras avisa, lo
## que va a aplastar se marca en rojo.
## Todo es funcion pura de la hora de la ronda (MechBoss).

const THRONE_SIZE: Vector2 = Vector2(200.0, 300.0)
## Lo que aplasta: el hueco del asiento y un poco a cada lado, a ras del asiento.
const CRUSH_SIZE: Vector2 = Vector2(340.0, 190.0)
const SEAT_HEIGHT: float = 110.0
const SLAM_AT: float = 0.55
const WINDUP_MS: int = 900
const CRUSH_MS: int = 260
const WOOD: Color = Color(0.5, 0.36, 0.15)
const WOOD_DARK: Color = Color(0.3, 0.2, 0.08)
const EYES: Color = Color(1.0, 0.85, 0.35)
const DUST: Color = Color(0.85, 0.8, 0.7, 0.6)


## Hora (fase, ms) del aplastamiento en la vuelta que corre a esa hora de la ronda.
func get_slam_phase(elapsed_ms: int = 0) -> int:
	return roundi(get_period_at(elapsed_ms) * SLAM_AT)


func is_attacking_at(elapsed_ms: int) -> bool:
	var since: int = get_phase_at(elapsed_ms) - get_slam_phase(elapsed_ms)
	return since >= 0 and since < CRUSH_MS


## Avisa los WINDUP_MS de antes de aplastar.
func get_warning_at(elapsed_ms: int) -> float:
	var to_slam: int = get_slam_phase(elapsed_ms) - get_phase_at(elapsed_ms)
	if to_slam <= 0 or to_slam > WINDUP_MS:
		return -1.0
	return 1.0 - float(to_slam) / WINDUP_MS


## Lo que va a aplastar, en rojo.
func draw_warning(elapsed_ms: int, progress: float) -> void:
	var crush: Rect2 = get_crush_rect()
	draw_rect(
		Rect2(crush.position - zone.get_center(), crush.size),
		get_warn_color(progress, elapsed_ms),
	)


## Lo que aplasta (mundo): el asiento y un poco a los lados, a ras del asiento.
func get_crush_rect() -> Rect2:
	var seat_y: float = zone.end.y - SEAT_HEIGHT
	return Rect2(
		zone.get_center().x - CRUSH_SIZE.x * 0.5,
		seat_y - CRUSH_SIZE.y * 0.5,
		CRUSH_SIZE.x,
		CRUSH_SIZE.y,
	)


func get_attack_gap(point: Vector2, elapsed_ms: int) -> float:
	if not is_attacking_at(elapsed_ms):
		return INF
	return Level.get_point_gap(point, get_crush_rect())


func get_attack_center_at(_elapsed_ms: int) -> Vector2:
	return get_crush_rect().get_center()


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
	var to_slam: int = get_slam_phase(elapsed_ms) - get_phase_at(elapsed_ms)
	var warning: bool = not stunned and to_slam > 0 and to_slam <= WINDUP_MS
	var crushing: bool = not stunned and is_attacking_at(elapsed_ms)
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
		if warning or crushing:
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
