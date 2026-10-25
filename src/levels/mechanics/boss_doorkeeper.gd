class_name BossDoorkeeper
extends MechBoss
## El Portero (guardian 0, docs/LORE.md): un stickman de piedra enorme plantado en el centro de la zona, de pie
## sobre su lado de abajo. En cada vuelta de su patron (MechGuardian.period_ms):
##   reposo      respira
##   aviso       levanta los brazos (WINDUP_MS antes del golpe) y el suelo que van a recorrer las ondas se
##               marca en rojo: se ve venir
##   golpe       pega al suelo: dos ondas salen a ras de suelo, una a cada lado, a WAVE_SPEED px/s, hasta los
##               bordes de la zona. Quien este de pie donde pasa una onda sale lanzado; saltando se esquiva.
## Todo es funcion pura de la hora de la ronda (MechBoss). La zona es el tramo de suelo que recorren las ondas
## (su lado de abajo es el suelo) y la altura del gigante.

## Medidas del gigante (px), de pie sobre el lado de abajo de la zona.
const BODY_SIZE: Vector2 = Vector2(150.0, 230.0)
const HEAD_RADIUS: float = 52.0
## Cuando pega en cada vuelta (fraccion del periodo), y cuanto antes avisa.
const SLAM_AT: float = 0.6
const WINDUP_MS: int = 800
## Las ondas: velocidad, alto (a ras de suelo) y ancho de lo que hace dano en cada frente.
const WAVE_SPEED: float = 700.0
const WAVE_HEIGHT: float = 46.0
const WAVE_WIDTH: float = 70.0
const STONE: Color = Color(0.36, 0.37, 0.41)
const STONE_DARK: Color = Color(0.22, 0.22, 0.26)
const EYES: Color = Color(1.0, 0.55, 0.2)
const WAVE: Color = Color(0.85, 0.82, 0.7, 0.85)


## Hora (fase, ms) del golpe en la vuelta que corre a esa hora de la ronda (la fase del jefe la acelera).
func get_slam_phase(elapsed_ms: int = 0) -> int:
	return roundi(get_period_at(elapsed_ms) * SLAM_AT)


## Lo que han avanzado las ondas a esa hora (px desde el gigante), o -1 si no hay ondas.
func get_wave_reach_at(elapsed_ms: int) -> float:
	var since: int = get_phase_at(elapsed_ms) - get_slam_phase(elapsed_ms)
	if since < 0:
		return -1.0
	var reach: float = since * WAVE_SPEED / 1000.0
	return reach if reach <= zone.size.x * 0.5 + WAVE_WIDTH else -1.0


func is_attacking_at(elapsed_ms: int) -> bool:
	return get_wave_reach_at(elapsed_ms) >= 0.0


## Avisa los WINDUP_MS de antes del golpe.
func get_warning_at(elapsed_ms: int) -> float:
	var to_slam: int = get_slam_phase(elapsed_ms) - get_phase_at(elapsed_ms)
	if to_slam <= 0 or to_slam > WINDUP_MS:
		return -1.0
	return 1.0 - float(to_slam) / WINDUP_MS


## El suelo que van a recorrer las ondas, en rojo, a cada lado del gigante.
func draw_warning(elapsed_ms: int, progress: float) -> void:
	var floor_y: float = zone.size.y * 0.5
	var half: float = zone.size.x * 0.5
	var inner: float = BODY_SIZE.x * 0.5
	var color: Color = get_warn_color(progress, elapsed_ms)
	for side: float in [-1.0, 1.0]:
		var near: float = side * inner
		var far: float = side * half
		draw_rect(Rect2(minf(near, far), floor_y - WAVE_HEIGHT, half - inner, WAVE_HEIGHT), color)


## Los dos frentes de onda a esa hora (rectangulos del mundo a ras de suelo); vacio si no hay ondas.
func get_wave_rects_at(elapsed_ms: int) -> Array[Rect2]:
	var reach: float = get_wave_reach_at(elapsed_ms)
	if reach < 0.0:
		return []
	var center: float = zone.get_center().x
	var floor_y: float = zone.end.y
	var rects: Array[Rect2] = []
	for side: float in [-1.0, 1.0]:
		var front: float = center + side * reach
		rects.append(
			Rect2(front - WAVE_WIDTH * 0.5, floor_y - WAVE_HEIGHT, WAVE_WIDTH, WAVE_HEIGHT)
		)
	return rects


func get_attack_gap(point: Vector2, elapsed_ms: int) -> float:
	var gap: float = INF
	for rect: Rect2 in get_wave_rects_at(elapsed_ms):
		gap = minf(gap, Level.get_point_gap(point, rect))
	return gap


## El golpe viene del frente de onda mas cercano.
func get_attack_center_at(elapsed_ms: int) -> Vector2:
	var rects: Array[Rect2] = get_wave_rects_at(elapsed_ms)
	return rects[0].get_center() if not rects.is_empty() else zone.get_center()


func get_source_point(hip: Vector2, elapsed_ms: int) -> Vector2:
	var best: Vector2 = zone.get_center()
	var best_gap: float = INF
	for rect: Rect2 in get_wave_rects_at(elapsed_ms):
		var gap: float = hip.distance_to(rect.get_center())
		if gap < best_gap:
			best_gap = gap
			best = rect.get_center()
	return best


func get_body_rect_at(_elapsed_ms: int) -> Rect2:
	var feet: Vector2 = Vector2(zone.get_center().x, zone.end.y)
	return Rect2(
		feet.x - BODY_SIZE.x * 0.5,
		feet.y - BODY_SIZE.y - HEAD_RADIUS * 2.0,
		BODY_SIZE.x,
		BODY_SIZE.y + HEAD_RADIUS * 2.0,
	)


func get_head_point(_elapsed_ms: int) -> Vector2:
	return Vector2(0.0, zone.size.y * 0.5 - BODY_SIZE.y - HEAD_RADIUS * 2.2)


func draw_guardian(elapsed_ms: int, stunned: bool) -> void:
	var feet: Vector2 = Vector2(0.0, zone.size.y * 0.5)
	var phase: int = get_phase_at(elapsed_ms)
	var to_slam: int = get_slam_phase(elapsed_ms) - phase
	var raised: float = 0.0
	if not stunned and to_slam > 0 and to_slam <= WINDUP_MS:
		raised = 1.0 - float(to_slam) / WINDUP_MS
	var breathe: float = sin(elapsed_ms * 0.003) * 4.0
	var body: Rect2 = Rect2(
		feet.x - BODY_SIZE.x * 0.5,
		feet.y - BODY_SIZE.y - breathe,
		BODY_SIZE.x,
		BODY_SIZE.y + breathe,
	)
	draw_rect(body, STONE)
	var head: Vector2 = Vector2(0.0, body.position.y - HEAD_RADIUS)
	draw_circle(head, HEAD_RADIUS, STONE)
	# Brazos: caidos, o levantados al avisar el golpe.
	for side: float in [-1.0, 1.0]:
		var shoulder: Vector2 = Vector2(side * BODY_SIZE.x * 0.5, body.position.y + 30.0)
		var hand: Vector2 = shoulder + Vector2(side * 40.0, 150.0).lerp(
			Vector2(side * 30.0, -150.0),
			raised,
		)
		draw_line(shoulder, hand, STONE_DARK, 34.0)
	# Ojos: cerrados al marearse, encendidos cuando va a pegar.
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = head + Vector2(side * 20.0, -6.0)
		if stunned:
			draw_line(eye - Vector2(8.0, 0.0), eye + Vector2(8.0, 0.0), STONE_DARK, 4.0)
		else:
			var lit: bool = raised > 0.0 or is_attacking_at(elapsed_ms)
			lit = lit or get_stage_at(elapsed_ms) > 0
			draw_circle(eye, 7.0, get_eye_color(elapsed_ms, EYES) if lit else STONE_DARK)
	if stunned:
		return
	for rect: Rect2 in get_wave_rects_at(elapsed_ms):
		var local: Rect2 = Rect2(rect.position - zone.get_center(), rect.size)
		draw_arc(
			Vector2(local.get_center().x, local.end.y),
			local.size.x * 0.5,
			PI,
			TAU,
			10,
			WAVE,
			8.0,
		)
