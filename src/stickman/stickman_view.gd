class_name StickmanView
extends Node2D
## Dibuja un stickman a partir de una pose: 33 numeros (x, y, rotacion global de cada segmento, en orden
## de Segment.Id). El ragdoll propio y el titere remoto usan este mismo metodo, por eso la vista no
## cuelga de los cuerpos fisicos.
##
## Como se ve: una figura fina y plana en el color del jugador, sin contorno ni cara: los 11 huesos
## con el mismo grosor y los extremos redondos, y una cabeza redonda y pequena. Las extremidades del
## lado lejano van por detras y apenas mas oscuras. El color se lleva a su tono mas vivo (su canal
## mas fuerte, a 1.0), que es lo que el glow recoge para darle un resplandor suave.

const POSE_FLOATS: int = Segment.COUNT * 3
const HEAD_POINTS: int = 24
## Cuanto se oscurecen las extremidades del lado lejano (casi nada: la figura es plana).
const FAR_SIDE_DARKEN: float = 0.08
## Valor al que se sube el canal mas fuerte del color del jugador.
const COLOR_PEAK: float = 1.0
## Grosor de los huesos y radio de la cabeza al dibujar, respecto a los del cuerpo fisico: la
## figura dibujada es mas fina que lo que choca.
const WIDTH_SCALE: float = 0.72
const HEAD_SCALE: float = 0.92
## De atras hacia delante: las extremidades del lado lejano quedan detras del torso.
const DRAW_ORDER: Array[int] = [
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
	Segment.Id.HIP,
	Segment.Id.CHEST,
	Segment.Id.HEAD,
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
]
const FAR_SEGMENTS: Array[int] = [
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]

var _parts: Array[Node2D] = []


## Crea las piezas dibujables. La vista trabaja en coordenadas globales (top_level).
func setup(config: StickmanConfig, color: Color) -> void:
	top_level = true
	_parts.resize(Segment.COUNT)
	var bright: Color = boost(color)
	for id: int in DRAW_ORDER:
		var part_color: Color = bright.darkened(FAR_SIDE_DARKEN) if FAR_SEGMENTS.has(id) else bright
		var part: Node2D = null
		if id == Segment.Id.HEAD:
			part = _make_head(config, part_color)
		else:
			part = _make_bone(config, id, part_color)
		part.name = Segment.NAMES[id]
		add_child(part)
		_parts[id] = part


func set_pose(pose: PackedFloat32Array) -> void:
	if pose.size() != POSE_FLOATS or _parts.size() != Segment.COUNT:
		return
	for id: int in Segment.COUNT:
		var part: Node2D = _parts[id]
		part.position = Vector2(pose[id * 3], pose[id * 3 + 1])
		part.rotation = pose[id * 3 + 2]


## Color de un jugador tal como se dibuja: el mismo tono, llevado a que su canal mas fuerte valga
## COLOR_PEAK. Asi los cuatro colores quedan igual de vivos y resplandecen parecido (el verde, que
## de por si no llega a 1.0, no se queda sin halo), y ninguno se recorta ni cambia de tono.
static func boost(color: Color) -> Color:
	var strongest: float = maxf(maxf(color.r, color.g), maxf(color.b, 0.05))
	var factor: float = COLOR_PEAK / strongest
	return Color(color.r * factor, color.g * factor, color.b * factor, color.a)


func _make_bone(config: StickmanConfig, id: int, color: Color) -> Line2D:
	var half: float = config.bone_lengths[id] * 0.5
	var line: Line2D = Line2D.new()
	line.points = PackedVector2Array([Vector2(0.0, -half), Vector2(0.0, half)])
	line.width = config.line_width * WIDTH_SCALE
	line.default_color = color
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.antialiased = true
	return line


func _make_head(config: StickmanConfig, color: Color) -> Polygon2D:
	var radius: float = config.radii[Segment.Id.HEAD] * HEAD_SCALE
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in HEAD_POINTS:
		points.append(Vector2.from_angle(TAU * index / HEAD_POINTS) * radius)
	var head: Polygon2D = Polygon2D.new()
	head.polygon = points
	head.color = color
	head.antialiased = true
	return head
