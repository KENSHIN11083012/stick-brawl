class_name TrapLava
extends Trap
## Lava: una franja ancha y fija bajo las plataformas. Quema (12 %) y lanza recto hacia arriba
## (angulo de 90 grados en su AttackData): quien cae en ella rebota y tiene otra oportunidad de
## volver a una plataforma, en vez de perder la vida sin mas. Como zona es la de Trap, sin cambios:
## el rectangulo de su HazardAnchor, siempre activo.
##
## Lo unico suyo es el dibujo: una banda naranja con el borde de arriba mas claro, que respira
## despacio (un vaiven de brillo que sale del reloj de la ronda, igual en todos los procesos). Sin
## particulas.

const COLOR_BODY: Color = Color(0.95, 0.36, 0.07)
const COLOR_SURFACE: Color = Color(1.25, 0.78, 0.28)
const COLOR_DEEP: Color = Color(0.5, 0.13, 0.04)
const SURFACE_HEIGHT: float = 6.0
## El fondo de la banda se oscurece en este tramo (fraccion de su alto).
const DEEP_FRACTION: float = 0.45
const PULSE_PERIOD_MS: int = 3200
const PULSE_DEPTH: float = 0.12


func is_clock_driven() -> bool:
	return true


func sync_to(elapsed_ms: int) -> void:
	var level: float = get_glow_at(elapsed_ms)
	self_modulate = Color(level, level, level)


## Brillo de la lava a esa hora de la ronda: de 1 - PULSE_DEPTH a 1, en un vaiven lento.
static func get_glow_at(elapsed_ms: int) -> float:
	var phase: float = float(posmod(elapsed_ms, PULSE_PERIOD_MS)) / PULSE_PERIOD_MS
	return 1.0 - PULSE_DEPTH * (0.5 - 0.5 * cos(phase * TAU))


func draw_trap(rect: Rect2) -> void:
	draw_rect(rect, COLOR_BODY)
	var deep_height: float = rect.size.y * DEEP_FRACTION
	draw_rect(
		Rect2(rect.position.x, rect.end.y - deep_height, rect.size.x, deep_height),
		COLOR_DEEP,
	)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, SURFACE_HEIGHT)), COLOR_SURFACE)
