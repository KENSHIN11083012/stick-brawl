class_name TrapSaw
extends Trap
## Sierra: un disco que corta (14 %) y lanza hacia fuera, y que va y viene por un tramo recto
## girando sobre si mismo. El disco tiene el radio que cabe en su HazardAnchor y, a la hora 0 de la
## ronda, esta en un extremo del tramo.
##
## Donde esta y cuanto ha girado es FUNCION PURA de la hora de la ronda (get_center_at,
## get_angle_at): no se envia nada y sale lo mismo en el host y en cada cliente. El vaiven es un
## coseno (frena en los extremos, sin tirones) de periodo TRAVEL_PERIOD_MS; el giro, uniforme, una
## vuelta cada SPIN_PERIOD_MS. Las horas negativas (la cuenta atras) valen igual: todo se repite.

## Extremos del tramo, medidos desde el centro del HazardAnchor: empieza en FROM, llega a TO a
## medio periodo y vuelve.
const TRAVEL_FROM: Vector2 = Vector2(0.0, -60.0)
const TRAVEL_TO: Vector2 = Vector2(0.0, 150.0)
const TRAVEL_PERIOD_MS: int = 4000
const SPIN_PERIOD_MS: int = 900
const TEETH: int = 14
const TOOTH_DEPTH: float = 0.16
const HUB_RADIUS: float = 0.3
const COLOR_BLADE: Color = Color(0.74, 0.76, 0.82)
const COLOR_HUB: Color = Color(0.3, 0.31, 0.38)
const COLOR_MARK: Color = Color(0.95, 0.9, 0.3)

## Radio del disco (px).
var radius: float = 0.0


func setup(p_trap_id: int, p_kind: int, p_zone: Rect2, p_attack: AttackData) -> void:
	super.setup(p_trap_id, p_kind, p_zone, p_attack)
	radius = minf(p_zone.size.x, p_zone.size.y) * 0.5


## Cuanto del tramo lleva recorrido a esa hora de la ronda: 0 en FROM, 1 en TO.
static func get_travel_at(elapsed_ms: int) -> float:
	var phase: float = float(posmod(elapsed_ms, TRAVEL_PERIOD_MS)) / TRAVEL_PERIOD_MS
	return 0.5 - 0.5 * cos(phase * TAU)


## Giro del disco (rad, de 0 a TAU) a esa hora de la ronda.
static func get_angle_at(elapsed_ms: int) -> float:
	return float(posmod(elapsed_ms, SPIN_PERIOD_MS)) / SPIN_PERIOD_MS * TAU


func is_clock_driven() -> bool:
	return true


func sync_to(elapsed_ms: int) -> void:
	global_position = get_center_at(elapsed_ms)
	rotation = get_angle_at(elapsed_ms)


func get_center_at(elapsed_ms: int) -> Vector2:
	return zone.get_center() + TRAVEL_FROM.lerp(TRAVEL_TO, get_travel_at(elapsed_ms))


func get_gap_at(point: Vector2, elapsed_ms: int) -> float:
	return maxf(point.distance_to(get_center_at(elapsed_ms)) - radius, 0.0)


## El disco en los dos extremos del tramo y todo lo de en medio.
func get_reach_rect() -> Rect2:
	var center: Vector2 = zone.get_center()
	var from: Vector2 = center + TRAVEL_FROM
	var to: Vector2 = center + TRAVEL_TO
	return Rect2(from, Vector2.ZERO).expand(to).grow(radius)


## El punto del filo mas cercano a la cadera.
func get_source_point(hip: Vector2, elapsed_ms: int) -> Vector2:
	var center: Vector2 = get_center_at(elapsed_ms)
	var away: Vector2 = hip - center
	if away.length_squared() < 0.000001:
		return center
	return center + away.normalized() * radius


## "x,y,giro" con dos decimales (px y grados).
func describe_at(elapsed_ms: int) -> String:
	var center: Vector2 = get_center_at(elapsed_ms)
	return "%.2f,%.2f,%.2f" % [center.x, center.y, rad_to_deg(get_angle_at(elapsed_ms))]


func get_show_error() -> float:
	var turn: float = absf(angle_difference(rotation, get_angle_at(shown_ms))) * radius
	return maxf(global_position.distance_to(get_center_at(shown_ms)), turn)


## Un disco dentado con el centro oscuro y una marca, para que se vea girar.
func draw_trap(_rect: Rect2) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = TEETH * 2
	for index: int in steps:
		var reach: float = radius if index % 2 == 0 else radius * (1.0 - TOOTH_DEPTH)
		points.append(Vector2.from_angle(TAU * index / steps) * reach)
	draw_colored_polygon(points, COLOR_BLADE)
	draw_circle(Vector2.ZERO, radius * HUB_RADIUS, COLOR_HUB)
	draw_circle(Vector2(radius * 0.55, 0.0), radius * 0.07, COLOR_MARK)
