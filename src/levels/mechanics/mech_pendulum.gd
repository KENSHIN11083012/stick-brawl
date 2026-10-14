class_name MechPendulum
extends Trap
## Bola de pinchos en pendulo: cuelga de una cadena y va y viene. A quien alcanza le da un golpe
## fuerte (20 %) que lo lanza hacia donde va la bola. No es solida: solo hace dano.
##
## Se coloca con un HazardAnchor de tipo PENDULUM: la cadena cuelga del centro del lado de arriba
## de su rectangulo y, en reposo, la bola toca el lado de abajo (la cadena mide el alto del
## rectangulo menos el radio de la bola). El rectangulo debe cubrir todo el vaiven: es lo que se
## mantiene lejos de las apariciones. Su `params` (un MechSwing) da la apertura, el ritmo y el radio.
##
## Donde esta la bola es FUNCION PURA de la hora de la ronda (get_angle_at): un coseno, como un
## pendulo de verdad con poca apertura (rapido abajo, parado en los extremos). No viaja nada.

const MAX_SWING_DEGREES: float = 85.0
const MIN_PERIOD_MS: int = 800
## Por debajo de esta velocidad horizontal de la bola (px/s) el empujon va hacia el lado de la bola
## en el que esta la victima.
const STILL_SPEED: float = 20.0
const SPIKES: int = 10
const SPIKE_LENGTH: float = 0.3
const LINK_STEP: float = 14.0
const COLOR_CHAIN: Color = Color(0.55, 0.57, 0.65)
const COLOR_BALL: Color = Color(0.3, 0.31, 0.38)
const COLOR_SPIKES: Color = Color(0.8, 0.82, 0.9)
const COLOR_MOUNT: Color = Color(0.34, 0.35, 0.42)
const MOUNT_SIZE: Vector2 = Vector2(40.0, 12.0)

var swing: MechSwing = MechSwing.new()

var _drawn_angle: float = 0.0


func configure(params: Resource) -> void:
	if params is MechSwing:
		swing = params as MechSwing

# --- La funcion del reloj ---


## De donde cuelga la cadena (global).
func get_pivot() -> Vector2:
	return Vector2(zone.get_center().x, zone.position.y)


## Largo de la cadena, hasta el centro de la bola (px).
func get_length() -> float:
	return maxf(zone.size.y - swing.ball_radius, swing.ball_radius)


## Angulo de la cadena (rad) a esa hora de la ronda: 0 = recta hacia abajo, positivo = hacia la
## derecha.
func get_angle_at(time_ms: float) -> float:
	var phase: float = fposmod(time_ms - swing.phase_ms, float(swing.period_ms)) / swing.period_ms
	return deg_to_rad(swing.swing_degrees) * cos(phase * TAU)


## Velocidad de giro (rad/s) a esa hora; positiva = la bola va hacia la derecha.
func get_spin_at(time_ms: float) -> float:
	var phase: float = fposmod(time_ms - swing.phase_ms, float(swing.period_ms)) / swing.period_ms
	var turn: float = TAU * 1000.0 / swing.period_ms
	return -deg_to_rad(swing.swing_degrees) * turn * sin(phase * TAU)


## Centro de la bola (global) a esa hora.
func get_ball_at(time_ms: float) -> Vector2:
	var angle: float = get_angle_at(time_ms)
	return get_pivot() + Vector2(sin(angle), cos(angle)) * get_length()


## Velocidad horizontal de la bola (px/s) a esa hora.
func get_ball_speed_x_at(time_ms: float) -> float:
	return get_spin_at(time_ms) * get_length() * cos(get_angle_at(time_ms))

# --- Lo que redefine de Trap ---


func is_clock_driven() -> bool:
	return true


func sync_to(elapsed_ms: int) -> void:
	var angle: float = get_angle_at(elapsed_ms)
	if not is_equal_approx(angle, _drawn_angle):
		_drawn_angle = angle
		queue_redraw()


func get_center_at(elapsed_ms: int) -> Vector2:
	return get_ball_at(elapsed_ms)


func get_gap_at(point: Vector2, elapsed_ms: int) -> float:
	return maxf(point.distance_to(get_ball_at(elapsed_ms)) - swing.ball_radius, 0.0)


## La bola en los dos extremos y abajo del todo.
func get_reach_rect() -> Rect2:
	var pivot: Vector2 = get_pivot()
	var length: float = get_length()
	var open: float = deg_to_rad(swing.swing_degrees)
	var half_width: float = length * sin(open) + swing.ball_radius
	var top: float = pivot.y + length * cos(open) - swing.ball_radius
	var bottom: float = pivot.y + length + swing.ball_radius
	return Rect2(pivot.x - half_width, top, 2.0 * half_width, bottom - top)


## El punto de la bola mas cercano a la cadera.
func get_source_point(hip: Vector2, elapsed_ms: int) -> Vector2:
	var ball: Vector2 = get_ball_at(elapsed_ms)
	var away: Vector2 = hip - ball
	if away.length_squared() < 0.000001:
		return ball
	return ball + away.normalized() * swing.ball_radius


## Lanza hacia donde va la bola; casi parada (en los extremos), hacia el lado de la bola en el que
## esta la victima.
func get_push_side(hip: Vector2, elapsed_ms: int) -> int:
	var speed_x: float = get_ball_speed_x_at(elapsed_ms)
	if absf(speed_x) >= STILL_SPEED:
		return 1 if speed_x > 0.0 else -1
	return -1 if hip.x < get_ball_at(elapsed_ms).x else 1


## "x,y" del centro de la bola, con dos decimales (px).
func describe_at(elapsed_ms: int) -> String:
	var ball: Vector2 = get_ball_at(elapsed_ms)
	return "%.2f,%.2f" % [ball.x, ball.y]


## Lo que se aparta la bola dibujada (px) de donde dice la funcion a la hora `shown_ms`.
func get_show_error() -> float:
	return absf(angle_difference(_drawn_angle, get_angle_at(shown_ms))) * get_length()


## El soporte, la cadena (eslabones) y la bola con sus pinchos.
func draw_trap(_rect: Rect2) -> void:
	var pivot: Vector2 = get_pivot() - zone.get_center()
	var length: float = get_length()
	var radius: float = swing.ball_radius
	# Girado -angulo, el eje Y local va a lo largo de la cadena.
	draw_set_transform(pivot, -_drawn_angle)
	var link: float = LINK_STEP
	while link < length - radius:
		draw_circle(Vector2(0.0, link), 3.0, COLOR_CHAIN)
		link += LINK_STEP
	var ball: Vector2 = Vector2(0.0, length)
	for index: int in SPIKES:
		var out: Vector2 = Vector2.from_angle(TAU * index / SPIKES)
		var side: Vector2 = out.orthogonal() * radius * 0.28
		draw_colored_polygon(
			PackedVector2Array(
				[
					ball + out * radius * (1.0 + SPIKE_LENGTH),
					ball + out * radius * 0.8 + side,
					ball + out * radius * 0.8 - side,
				]
			),
			COLOR_SPIKES,
		)
	draw_circle(ball, radius * 0.92, COLOR_BALL)
	draw_set_transform(pivot, 0.0)
	draw_rect(Rect2(-MOUNT_SIZE.x * 0.5, -MOUNT_SIZE.y, MOUNT_SIZE.x, MOUNT_SIZE.y), COLOR_MOUNT)
	draw_set_transform(Vector2.ZERO, 0.0)
