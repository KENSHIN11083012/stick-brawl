class_name BossDoorkeeper
extends MechBoss
## El Portero (guardian 0, docs/LORE.md): un stickman de piedra enorme plantado en el centro de la zona, de pie
## sobre su lado de abajo. En cada vuelta de su patron (MechGuardian.period_ms):
##   reposo      respira
##   aviso       levanta los brazos (WINDUP_MS antes del golpe) y el suelo que van a recorrer las ondas se
##               marca en rojo: se ve venir
##   golpe       pega al suelo: dos ondas salen a ras de suelo, una a cada lado, a WAVE_SPEED px/s, hasta los
##               bordes de la zona. Quien este de pie donde pasa una onda sale lanzado; saltando se esquiva.
## Ataque nuevo (P8b, las vueltas impares desde la fase 2): lluvia de rocas. Levanta los brazos al cielo y
## ROCKS rocas caen del techo en sitios fijos de la zona (get_rock_x), marcados en rojo en el suelo
## ROCK_WINDUP_MS antes de caer; dan a quien este debajo al tocar el suelo. Apartandose se esquivan.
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
## La lluvia de rocas: cuando tocan el suelo (fraccion del periodo), cuanto antes se marcan, lo que tardan
## en caer desde arriba de la zona (solo se ven), lo que dan al tocar el suelo, su lado y donde caen (parte
## de media zona desde el centro; las vueltas pares de cada dos van al reves).
const ROCKS: int = 3
const ROCK_IMPACT_AT: float = 0.55
const ROCK_WINDUP_MS: int = 900
const ROCK_FALL_MS: int = 450
const ROCK_HIT_MS: int = 220
const ROCK_SIZE: float = 70.0
const ROCK_SPOTS: Array[float] = [-0.78, -0.4, 0.58]
const STONE: Color = Color(0.36, 0.37, 0.41)
const STONE_DARK: Color = Color(0.22, 0.22, 0.26)
const EYES: Color = Color(1.0, 0.55, 0.2)
const WAVE: Color = Color(0.85, 0.82, 0.7, 0.85)


## Hora (fase, ms) del golpe en la vuelta que corre a esa hora de la ronda (la fase del jefe la acelera).
func get_slam_phase(elapsed_ms: int = 0) -> int:
	return roundi(get_period_at(elapsed_ms) * SLAM_AT)


## Lo que han avanzado las ondas a esa hora (px desde el gigante), o -1 si no hay ondas.
func get_wave_reach_at(elapsed_ms: int) -> float:
	if is_new_attack_at(elapsed_ms):
		return -1.0
	var since: int = get_phase_at(elapsed_ms) - get_slam_phase(elapsed_ms)
	if since < 0:
		return -1.0
	var reach: float = since * WAVE_SPEED / 1000.0
	return reach if reach <= zone.size.x * 0.5 + WAVE_WIDTH else -1.0

# --- Lluvia de rocas (P8b) ---


## Hora (fase, ms) a la que las rocas tocan el suelo en la vuelta que corre a esa hora.
func get_rock_impact_phase(elapsed_ms: int) -> int:
	return roundi(get_period_at(elapsed_ms) * ROCK_IMPACT_AT)


## Donde cae la roca `index` en la vuelta `turn` (x del mundo).
func get_rock_x(turn: int, index: int) -> float:
	var mirror: float = -1.0 if posmod(floori(turn / 2.0), 2) == 1 else 1.0
	return zone.get_center().x + ROCK_SPOTS[index] * mirror * zone.size.x * 0.5


## Lo que pegan las rocas a esa hora (rectangulos del mundo en el suelo); vacio si no tocan el suelo.
func get_rock_rects_at(elapsed_ms: int) -> Array[Rect2]:
	if not is_new_attack_at(elapsed_ms):
		return []
	var since: int = get_phase_at(elapsed_ms) - get_rock_impact_phase(elapsed_ms)
	if since < 0 or since >= ROCK_HIT_MS:
		return []
	var turn: int = get_turn_at(elapsed_ms)
	var rects: Array[Rect2] = []
	for index: int in ROCKS:
		var x: float = get_rock_x(turn, index)
		rects.append(Rect2(x - ROCK_SIZE * 0.5, zone.end.y - ROCK_SIZE, ROCK_SIZE, ROCK_SIZE))
	return rects

# --- Lo que pega (los dos ataques) ---


func is_attacking_at(elapsed_ms: int) -> bool:
	return get_wave_reach_at(elapsed_ms) >= 0.0 or not get_rock_rects_at(elapsed_ms).is_empty()


## Avisa los WINDUP_MS de antes del golpe, o los ROCK_WINDUP_MS de antes de que caigan las rocas.
func get_warning_at(elapsed_ms: int) -> float:
	var windup: int = WINDUP_MS
	var strike: int = get_slam_phase(elapsed_ms)
	if is_new_attack_at(elapsed_ms):
		windup = ROCK_WINDUP_MS
		strike = get_rock_impact_phase(elapsed_ms)
	var to_strike: int = strike - get_phase_at(elapsed_ms)
	if to_strike <= 0 or to_strike > windup:
		return -1.0
	return 1.0 - float(to_strike) / windup


## El suelo que van a recorrer las ondas, en rojo, a cada lado del gigante; o donde van a caer las rocas.
func draw_warning(elapsed_ms: int, progress: float) -> void:
	var floor_y: float = zone.size.y * 0.5
	var color: Color = get_warn_color(progress, elapsed_ms)
	if is_new_attack_at(elapsed_ms):
		var turn: int = get_turn_at(elapsed_ms)
		for index: int in ROCKS:
			var x: float = get_rock_x(turn, index) - zone.get_center().x
			draw_rect(Rect2(x - ROCK_SIZE * 0.5, floor_y - ROCK_SIZE, ROCK_SIZE, ROCK_SIZE), color)
		return
	var half: float = zone.size.x * 0.5
	var inner: float = BODY_SIZE.x * 0.5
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


## Lo que pega a esa hora: las ondas o las rocas.
func get_strike_rects_at(elapsed_ms: int) -> Array[Rect2]:
	var rects: Array[Rect2] = get_wave_rects_at(elapsed_ms)
	rects.append_array(get_rock_rects_at(elapsed_ms))
	return rects


func get_attack_gap(point: Vector2, elapsed_ms: int) -> float:
	var gap: float = INF
	for rect: Rect2 in get_strike_rects_at(elapsed_ms):
		gap = minf(gap, Level.get_point_gap(point, rect))
	return gap


## El golpe viene del frente de onda (o de la roca) mas cercano.
func get_attack_center_at(elapsed_ms: int) -> Vector2:
	var rects: Array[Rect2] = get_strike_rects_at(elapsed_ms)
	return rects[0].get_center() if not rects.is_empty() else zone.get_center()


func get_source_point(hip: Vector2, elapsed_ms: int) -> Vector2:
	var best: Vector2 = zone.get_center()
	var best_gap: float = INF
	for rect: Rect2 in get_strike_rects_at(elapsed_ms):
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
	var raised: float = 0.0
	var warning: float = get_warning_at(elapsed_ms)
	if not stunned and warning >= 0.0:
		raised = warning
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
	# Brazos: caidos, o levantados al avisar (abiertos para pegar al suelo, rectos al cielo para las rocas).
	var to_sky: bool = is_new_attack_at(elapsed_ms)
	for side: float in [-1.0, 1.0]:
		var shoulder: Vector2 = Vector2(side * BODY_SIZE.x * 0.5, body.position.y + 30.0)
		var up: Vector2 = Vector2(side * (10.0 if to_sky else 30.0), -170.0 if to_sky else -150.0)
		var hand: Vector2 = shoulder + Vector2(side * 40.0, 150.0).lerp(up, raised)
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
	_draw_rocks(elapsed_ms)


## Las rocas: cayendo desde arriba de la zona los ROCK_FALL_MS de antes de tocar el suelo, y en el suelo
## mientras pegan.
func _draw_rocks(elapsed_ms: int) -> void:
	if not is_new_attack_at(elapsed_ms):
		return
	var since: int = get_phase_at(elapsed_ms) - get_rock_impact_phase(elapsed_ms)
	if since < -ROCK_FALL_MS or since >= ROCK_HIT_MS:
		return
	var fall: float = clampf(1.0 + float(since) / ROCK_FALL_MS, 0.0, 1.0)
	var floor_y: float = zone.size.y * 0.5
	var top: float = -zone.size.y * 0.5 - ROCK_SIZE
	var y: float = lerpf(top, floor_y - ROCK_SIZE, fall * fall)
	var turn: int = get_turn_at(elapsed_ms)
	for index: int in ROCKS:
		var x: float = get_rock_x(turn, index) - zone.get_center().x
		draw_rect(Rect2(x - ROCK_SIZE * 0.5, y, ROCK_SIZE, ROCK_SIZE), STONE_DARK)
