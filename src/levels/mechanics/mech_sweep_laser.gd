class_name MechSweepLaser
extends Trap
## Laser de barrido: un rayo siempre encendido que sale de un emisor fijo y va y viene como un
## limpiaparabrisas (o da vueltas enteras). Quema (10 % cada 0.25 s a quien siga dentro) y empuja
## hacia donde barre. No avisa aparte: el propio rayo se ve venir.
##
## Se coloca con un HazardAnchor de tipo SWEEP_LASER: el emisor va en el centro del lado de arriba
## de su rectangulo y el rayo mide lo que el rectangulo de alto (el rectangulo debe cubrir todo el
## barrido: es lo que se mantiene lejos de las apariciones). Con `spin`, el emisor va en el centro
## y el rayo mide la mitad del lado menor. Su `params` (un MechSweep) da el angulo y el ritmo.
##
## Hacia donde apunta es FUNCION PURA de la hora de la ronda (get_angle_at): no viaja nada. El rayo
## no choca con nada (atraviesa plataformas): su largo es fijo.

const COLOR_EMITTER: Color = Color(0.34, 0.35, 0.42)
const COLOR_LENS: Color = Color(1.0, 0.25, 0.35)
const COLOR_HALO: Color = Color(1.0, 0.15, 0.3, 0.14)
## Por encima de 1: con el brillo (HDR 2D) el nucleo del rayo deslumbra un poco, como el del laser
## fijo.
const COLOR_CORE: Color = Color(1.5, 0.4, 0.5)
const EMITTER_SIZE: Vector2 = Vector2(36.0, 16.0)
const HALO_GROW: float = 3.0
## Por debajo de esta velocidad horizontal del rayo (px/s) el empujon va hacia el lado del rayo en
## el que esta la victima.
const STILL_SPEED: float = 20.0
const REACH_SAMPLES: int = 32

var sweep: MechSweep = MechSweep.new()

var _drawn_angle: float = 0.0


func configure(params: Resource) -> void:
	if params is MechSweep:
		sweep = params as MechSweep

# --- La funcion del reloj ---


## Donde esta el emisor (global).
func get_pivot() -> Vector2:
	if sweep.spin:
		return zone.get_center()
	return Vector2(zone.get_center().x, zone.position.y)


## Largo del rayo (px).
func get_length() -> float:
	if sweep.spin:
		return minf(zone.size.x, zone.size.y) * 0.5
	return zone.size.y


## Hacia donde apunta el rayo (rad) a esa hora de la ronda: 0 = recto hacia abajo, positivo = hacia
## la derecha.
func get_angle_at(time_ms: float) -> float:
	var period: float = absf(sweep.period_ms)
	var phase: float = fposmod(time_ms - sweep.phase_ms, period) / period * TAU
	var center: float = deg_to_rad(sweep.center_degrees)
	if sweep.spin:
		return center + phase * signf(sweep.period_ms)
	return center + deg_to_rad(sweep.half_angle_degrees) * sin(phase)


## Velocidad de giro (rad/s) a esa hora; positiva = la punta va hacia la derecha por abajo.
func get_spin_at(time_ms: float) -> float:
	var period: float = absf(sweep.period_ms)
	var turn: float = TAU * 1000.0 / period
	if sweep.spin:
		return turn * signf(sweep.period_ms)
	var phase: float = fposmod(time_ms - sweep.phase_ms, period) / period * TAU
	return deg_to_rad(sweep.half_angle_degrees) * turn * cos(phase)


## Direccion del rayo (unitaria) a esa hora.
func get_direction_at(time_ms: float) -> Vector2:
	var angle: float = get_angle_at(time_ms)
	return Vector2(sin(angle), cos(angle))


## La punta del rayo (global) a esa hora.
func get_tip_at(time_ms: float) -> Vector2:
	return get_pivot() + get_direction_at(time_ms) * get_length()

# --- Lo que redefine de Trap ---


func is_clock_driven() -> bool:
	return true


func sync_to(elapsed_ms: int) -> void:
	var angle: float = get_angle_at(elapsed_ms)
	if not is_equal_approx(angle, _drawn_angle):
		_drawn_angle = angle
		queue_redraw()


func get_center_at(elapsed_ms: int) -> Vector2:
	return get_pivot() + get_direction_at(elapsed_ms) * get_length() * 0.5


func get_gap_at(point: Vector2, elapsed_ms: int) -> float:
	var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
		point,
		get_pivot(),
		get_tip_at(elapsed_ms),
	)
	return maxf(point.distance_to(nearest) - sweep.beam_width * 0.5, 0.0)


## Todo lo que barre el rayo.
func get_reach_rect() -> Rect2:
	var pivot: Vector2 = get_pivot()
	var reach: Rect2 = Rect2(pivot, Vector2.ZERO)
	var period: float = absf(sweep.period_ms)
	for index: int in REACH_SAMPLES + 1:
		reach = reach.expand(get_tip_at(sweep.phase_ms + period * index / REACH_SAMPLES))
	return reach.grow(sweep.beam_width * 0.5)


## El punto del rayo mas cercano a la cadera.
func get_source_point(hip: Vector2, elapsed_ms: int) -> Vector2:
	return Geometry2D.get_closest_point_to_segment(hip, get_pivot(), get_tip_at(elapsed_ms))


## Empuja hacia donde barre el rayo a la altura de la victima; casi parado (en los extremos), hacia
## el lado del rayo en el que esta.
func get_push_side(hip: Vector2, elapsed_ms: int) -> int:
	var arm: Vector2 = get_source_point(hip, elapsed_ms) - get_pivot()
	# Velocidad horizontal de ese punto del rayo: giro x brazo.
	var speed_x: float = get_spin_at(elapsed_ms) * arm.y
	if absf(speed_x) >= STILL_SPEED:
		return 1 if speed_x > 0.0 else -1
	return -1 if hip.x < get_source_point(hip, elapsed_ms).x else 1


## "angulo" en grados, con dos decimales.
func describe_at(elapsed_ms: int) -> String:
	return "%.2f" % rad_to_deg(get_angle_at(elapsed_ms))


## Lo que se aparta la punta dibujada (px) de donde dice la funcion a la hora `shown_ms`.
func get_show_error() -> float:
	return absf(angle_difference(_drawn_angle, get_angle_at(shown_ms))) * get_length()


## El emisor y, desde el, el rayo girado.
func draw_trap(_rect: Rect2) -> void:
	var pivot: Vector2 = get_pivot() - zone.get_center()
	var length: float = get_length()
	var half_width: float = sweep.beam_width * 0.5
	# Girado -angulo, el eje Y local apunta hacia donde apunta el rayo.
	draw_set_transform(pivot, -_drawn_angle)
	draw_rect(Rect2(-half_width * HALO_GROW, 0.0, 2.0 * half_width * HALO_GROW, length), COLOR_HALO)
	draw_rect(Rect2(-half_width, 0.0, 2.0 * half_width, length), COLOR_CORE)
	draw_set_transform(pivot, 0.0)
	draw_rect(Rect2(-EMITTER_SIZE * 0.5, EMITTER_SIZE), COLOR_EMITTER)
	draw_circle(Vector2.ZERO, 5.0, COLOR_LENS)
	draw_set_transform(Vector2.ZERO, 0.0)
