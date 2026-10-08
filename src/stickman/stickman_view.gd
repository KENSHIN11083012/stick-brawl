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
##
## Pausa de golpe (hit-stop), solo dibujo: hold_for(segundos) deja la figura clavada en la pose que
## se ve en ese momento; set_pose sigue recibiendo la pose real (fisica o snapshots) y la guarda sin
## dibujarla. Al acabar, la figura alcanza la pose real en HOLD_BLEND_SECONDS, sin salto. Y
## flash_for(segundos) la aclara hacia el blanco un instante. Nada de esto toca la fisica, la
## entrada ni la red: quien lee poses las lee del Stickman o del titere, no de aqui.
## Brillo de carga (set_charge_glow): el brazo que golpea se aclara hacia GLOW_COLOR y engorda un
## poco; lo pide ChargeGlow en cada frame mientras el jugador carga un golpe.

const POSE_FLOATS: int = Segment.COUNT * 3
## Lo que tarda la figura en alcanzar la pose real al acabar una pausa (5 frames a 120 fps).
const HOLD_BLEND_SECONDS: float = 0.04
## Tope de una pausa, por si alguien pide de mas: la figura nunca se queda atras mas que esto.
const MAX_HOLD_SECONDS: float = 0.2
## Destello: hacia que color se aclara la figura y cuanto en su primer instante (0..1).
const FLASH_COLOR: Color = Color(1.0, 1.0, 1.0)
const FLASH_STRENGTH: float = 0.65
## Brillo de carga: hacia que color se aclara el brazo que golpea con el brillo a 1, cuanto como
## mucho (0..1) y cuanto engorda su trazo con el brillo a 1 (fraccion del grosor normal).
const GLOW_COLOR: Color = Color(1.0, 1.0, 0.9)
const GLOW_STRENGTH: float = 0.85
const GLOW_WIDTH_GAIN: float = 0.6
const GLOW_SEGMENTS: Array[int] = [Segment.Id.UPPER_ARM_NEAR, Segment.Id.FOREARM_NEAR]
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
## Color de cada pieza sin destello, en orden de Segment.Id.
var _part_colors: PackedColorArray = PackedColorArray()
## Ultima pose pedida con set_pose (la real) y la que esta dibujada ahora.
var _pose: PackedFloat32Array = PackedFloat32Array()
var _drawn: PackedFloat32Array = PackedFloat32Array()
## Pausa: la pose clavada, lo que le queda y lo que queda de la mezcla de despues.
var _held: PackedFloat32Array = PackedFloat32Array()
var _hold_left: float = 0.0
var _blend_left: float = 0.0
var _flash_left: float = 0.0
var _flash_span: float = 0.0
var _flash_amount: float = 0.0
var _charge_glow: float = 0.0
var _bone_width: float = 0.0


## Crea las piezas dibujables. La vista trabaja en coordenadas globales (top_level).
func setup(config: StickmanConfig, color: Color) -> void:
	top_level = true
	_parts.resize(Segment.COUNT)
	_part_colors.resize(Segment.COUNT)
	var bright: Color = boost(color)
	_bone_width = config.line_width * WIDTH_SCALE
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
		_part_colors[id] = part_color


func _ready() -> void:
	# Solo hay algo que hacer en cada frame durante una pausa o un destello.
	set_process(_is_animating())


func _process(delta: float) -> void:
	if _hold_left > 0.0:
		_hold_left -= delta
		if _hold_left <= 0.0:
			# Lo que sobra de este frame ya cuenta para la mezcla.
			_blend_left = maxf(HOLD_BLEND_SECONDS + _hold_left, 0.0)
			_hold_left = 0.0
	elif _blend_left > 0.0:
		_blend_left = maxf(_blend_left - delta, 0.0)
	_redraw()
	if _flash_span > 0.0:
		_flash_left = maxf(_flash_left - delta, 0.0)
		_apply_flash(FLASH_STRENGTH * _flash_left / _flash_span)
		if _flash_left <= 0.0:
			_flash_span = 0.0
	set_process(_is_animating())


func set_pose(pose: PackedFloat32Array) -> void:
	if pose.size() != POSE_FLOATS or _parts.size() != Segment.COUNT:
		return
	_pose = pose
	_redraw()


## Pausa de golpe: la figura se queda `seconds` en la pose que se ve ahora y despues alcanza la real
## en HOLD_BLEND_SECONDS. Con una pausa en curso no se suma: queda la mas larga de las dos, sobre la
## misma pose clavada. Nunca mas de MAX_HOLD_SECONDS.
func hold_for(seconds: float) -> void:
	if seconds <= 0.0 or _drawn.size() != POSE_FLOATS:
		return
	if _hold_left <= 0.0:
		_held = _drawn.duplicate()
	_blend_left = 0.0
	_hold_left = minf(maxf(_hold_left, seconds), MAX_HOLD_SECONDS)
	set_process(true)


## Verdadero mientras la figura esta clavada (no durante la mezcla de despues).
func is_holding() -> bool:
	return _hold_left > 0.0


## Segundos de pausa que quedan (0 = no esta clavada).
func get_hold_left() -> float:
	return _hold_left


## Verdadero si la figura aun no dibuja la pose real: clavada o alcanzandola.
func is_catching_up() -> bool:
	return _hold_left > 0.0 or _blend_left > 0.0


## La pose que esta dibujada ahora (durante una pausa, la clavada). Vacia antes del primer set_pose.
func get_drawn_pose() -> PackedFloat32Array:
	return _drawn


## Destello: la figura se aclara hacia FLASH_COLOR y vuelve a su color en `seconds`.
func flash_for(seconds: float) -> void:
	if seconds <= 0.0 or _parts.size() != Segment.COUNT:
		return
	_flash_span = seconds
	_flash_left = seconds
	_apply_flash(FLASH_STRENGTH)
	set_process(true)


func is_flashing() -> bool:
	return _flash_span > 0.0


## Brillo del brazo que golpea (0 = su color, 1 = carga completa). Solo dibujo.
func set_charge_glow(amount: float) -> void:
	var clamped: float = clampf(amount, 0.0, 1.0)
	if is_equal_approx(clamped, _charge_glow) or _parts.size() != Segment.COUNT:
		return
	_charge_glow = clamped
	_refresh_colors()


func get_charge_glow() -> float:
	return _charge_glow


func _is_animating() -> bool:
	return _hold_left > 0.0 or _blend_left > 0.0 or _flash_span > 0.0


## Dibuja lo que toca ahora: la pose clavada, la mezcla hacia la real o la real.
func _redraw() -> void:
	if _pose.size() != POSE_FLOATS:
		return
	if _hold_left > 0.0:
		_draw_pose(_held)
	elif _blend_left > 0.0:
		_draw_pose(_mix(_held, _pose, 1.0 - _blend_left / HOLD_BLEND_SECONDS))
	else:
		_draw_pose(_pose)


func _draw_pose(pose: PackedFloat32Array) -> void:
	_drawn = pose
	for id: int in Segment.COUNT:
		var part: Node2D = _parts[id]
		part.position = Vector2(pose[id * 3], pose[id * 3 + 1])
		part.rotation = pose[id * 3 + 2]


## Pose entre dos (0 = `from`, 1 = `to`); los giros, por el camino corto.
static func _mix(
	from: PackedFloat32Array,
	to: PackedFloat32Array,
	weight: float,
) -> PackedFloat32Array:
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(POSE_FLOATS)
	for id: int in Segment.COUNT:
		var at: int = id * 3
		pose[at] = lerpf(from[at], to[at], weight)
		pose[at + 1] = lerpf(from[at + 1], to[at + 1], weight)
		pose[at + 2] = lerp_angle(from[at + 2], to[at + 2], weight)
	return pose


## Aclara todas las piezas hacia FLASH_COLOR (`amount` 0 = su color, 1 = FLASH_COLOR).
func _apply_flash(amount: float) -> void:
	_flash_amount = clampf(amount, 0.0, 1.0)
	_refresh_colors()


## Color de cada pieza: el suyo, aclarado por el destello y, en el brazo que golpea, por el brillo
## de carga (que ademas engorda el trazo).
func _refresh_colors() -> void:
	for id: int in Segment.COUNT:
		var color: Color = _part_colors[id].lerp(FLASH_COLOR, _flash_amount)
		var bone: Line2D = _parts[id] as Line2D
		if GLOW_SEGMENTS.has(id) and bone != null:
			color = color.lerp(GLOW_COLOR, _charge_glow * GLOW_STRENGTH)
			bone.width = _bone_width * (1.0 + GLOW_WIDTH_GAIN * _charge_glow)
		if bone != null:
			bone.default_color = color
		else:
			(_parts[id] as Polygon2D).color = color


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
