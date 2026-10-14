class_name StickmanView
extends Node2D
## Dibuja un stickman a partir de una pose: 33 numeros (x, y, rotacion global de cada segmento, en orden
## de Segment.Id). El ragdoll propio y el titere remoto usan este mismo metodo, por eso la vista no
## cuelga de los cuerpos fisicos.
##
## Como se ve (docs/ESTILO.md): una figura de palo fina y plana, de un solo color en todo el cuerpo,
## sin contorno ni cara. Cada brazo y cada pierna es UNA linea de grosor constante que se dobla en el
## codo o la rodilla (ver LimbPath), el torso es otra del cuello a la cadera y la cabeza, un circulo
## pequeno. Los extremos son redondos y todo va suavizado. El color se lleva a su tono mas vivo pero
## sin pasarse (StickmanConfig.draw_peak): el glow global solo recoge un halo suave. Todas las medidas
## (grosor, cabeza, suavizado, halo, oscurecer el lado lejano) estan en StickmanConfig.
##
## Las lineas se rehacen en _process, una vez por frame, no en cada tick de fisica: set_pose solo
## apunta la pose. Cada miembro tiene su propio nodo y su propio color base: dar mas brillo a UNO (el
## brazo que carga un golpe) es escribir _limb_glow y llamar a _apply_colors.
##
## Pausa de golpe (hit-stop), solo dibujo: hold_for(segundos) deja la figura clavada en la pose que
## se ve en ese momento; set_pose sigue recibiendo la pose real (fisica o snapshots) y la guarda sin
## dibujarla. Al acabar, la figura alcanza la pose real en HOLD_BLEND_SECONDS, sin salto. Y
## flash_for(segundos) la aclara hacia el blanco un instante. Nada de esto toca la fisica, la
## entrada ni la red: quien lee poses las lee del Stickman o del titere, no de aqui.

const POSE_FLOATS: int = Segment.COUNT * 3
## Lo que tarda la figura en alcanzar la pose real al acabar una pausa (5 frames a 120 fps).
const HOLD_BLEND_SECONDS: float = 0.04
## Tope de una pausa, por si alguien pide de mas: la figura nunca se queda atras mas que esto.
const MAX_HOLD_SECONDS: float = 0.2
## Destello: hacia que color se aclara la figura y cuanto en su primer instante (0..1).
const FLASH_COLOR: Color = Color(1.0, 1.0, 1.0)
const FLASH_STRENGTH: float = 0.65
## Brillo de carga (set_charge_glow): con el brillo a 1 el brazo que golpea se aclara esta parte hacia
## GLOW_COLOR (para que se note tambien sobre el amarillo, que ya es claro de por si), sube su luz
## GLOW_GAIN veces (por encima de 1 entra en el glow global) y engorda esta fraccion del grosor.
const GLOW_COLOR: Color = Color(1.0, 1.0, 1.0)
const GLOW_WHITEN: float = 0.5
const GLOW_GAIN: float = 0.9
const GLOW_WIDTH_GAIN: float = 0.6
const HEAD_POINTS: int = 28
## Valor al que se sube el canal mas fuerte del color de un jugador en la interfaz (HUD, resultados,
## habilidades). La figura usa StickmanConfig.draw_peak, algo menos.
const COLOR_PEAK: float = 1.0

var _config: StickmanConfig = null
## Una linea por miembro, en orden de LimbPath.Limb, y la cabeza.
var _lines: Array[Line2D] = []
var _head: Polygon2D = null
## Color de cada miembro sin destello ni brillo propio, en orden de LimbPath.Limb.
var _base_colors: PackedColorArray = PackedColorArray()
## Brillo extra de cada miembro (0 = ninguno): sube su color por encima del base. Es el enganche del
## brillo del brazo que carga un golpe; se aplica con _apply_colors.
var _limb_glow: PackedFloat32Array = PackedFloat32Array()
## Ultima pose pedida con set_pose (la real) y la que esta dibujada ahora.
var _pose: PackedFloat32Array = PackedFloat32Array()
var _drawn: PackedFloat32Array = PackedFloat32Array()
## Hay una pose dibujada cuyas lineas aun no se han rehecho.
var _dirty: bool = false
## Pausa: la pose clavada, lo que le queda y lo que queda de la mezcla de despues.
var _held: PackedFloat32Array = PackedFloat32Array()
var _hold_left: float = 0.0
var _blend_left: float = 0.0
var _flash_left: float = 0.0
## Cuanto se aclara ahora la figura hacia FLASH_COLOR (0..1).
var _flash_amount: float = 0.0
var _flash_span: float = 0.0
## Brillo de carga (0..1) y el brazo que lo lleva (un LimbPath.Limb).
var _charge_glow: float = 0.0
var _glow_limb: int = LimbPath.Limb.ARM_NEAR


## Crea las piezas dibujables. La vista trabaja en coordenadas globales (top_level).
func setup(config: StickmanConfig, color: Color) -> void:
	top_level = true
	_config = config
	var body: Color = body_color(color, config.draw_peak)
	_base_colors.resize(LimbPath.COUNT)
	_limb_glow.resize(LimbPath.COUNT)
	_lines.resize(LimbPath.COUNT)
	for limb: int in LimbPath.COUNT:
		var limb_color: Color = body
		if LimbPath.FAR_LIMBS.has(limb):
			limb_color = body.darkened(config.far_side_darken)
		_base_colors[limb] = limb_color
		_lines[limb] = _make_limb(config, limb, limb_color)
		add_child(_lines[limb])
	_head = _make_head(config, body)
	add_child(_head)


func _ready() -> void:
	# Solo hay algo que hacer en cada frame con una pose por dibujar, una pausa o un destello.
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
	_rebuild_lines()
	set_process(_is_animating())


func set_pose(pose: PackedFloat32Array) -> void:
	if pose.size() != POSE_FLOATS or _lines.size() != LimbPath.COUNT:
		return
	_pose = pose
	_redraw()
	# Las lineas se rehacen en el siguiente _process.
	set_process(true)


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
	if seconds <= 0.0 or _lines.size() != LimbPath.COUNT:
		return
	_flash_span = seconds
	_flash_left = seconds
	_apply_flash(FLASH_STRENGTH)
	set_process(true)


func is_flashing() -> bool:
	return _flash_span > 0.0


## Brillo del brazo que golpea (0 = su color, 1 = carga completa). `limb` es LimbPath.Limb.ARM_NEAR o
## ARM_FAR: el brazo que se apaga al cambiar de uno a otro. Solo dibujo.
func set_charge_glow(amount: float, limb: int = LimbPath.Limb.ARM_NEAR) -> void:
	if _lines.size() != LimbPath.COUNT:
		return
	var clamped: float = clampf(amount, 0.0, 1.0)
	if limb == _glow_limb and is_equal_approx(clamped, _charge_glow):
		return
	_limb_glow[_glow_limb] = 0.0
	_lines[_glow_limb].width = _config.line_width
	_glow_limb = limb
	_charge_glow = clamped
	_limb_glow[limb] = GLOW_GAIN * clamped
	_lines[limb].width = _config.line_width * (1.0 + GLOW_WIDTH_GAIN * clamped)
	_apply_colors()


func get_charge_glow() -> float:
	return _charge_glow


func _is_animating() -> bool:
	return _hold_left > 0.0 or _blend_left > 0.0 or _flash_span > 0.0 or _dirty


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
	_dirty = true


## Rehace las lineas de los miembros y coloca la cabeza segun la pose dibujada.
func _rebuild_lines() -> void:
	if not _dirty or _drawn.size() != POSE_FLOATS:
		return
	_dirty = false
	for limb: int in LimbPath.COUNT:
		_lines[limb].points = LimbPath.get_line(_drawn, _config, limb)
	var head_at: int = Segment.Id.HEAD * 3
	_head.position = Vector2(_drawn[head_at], _drawn[head_at + 1])
	_head.rotation = _drawn[head_at + 2]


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


## Aclara todo el cuerpo hacia FLASH_COLOR (`amount` 0 = su color, 1 = FLASH_COLOR).
func _apply_flash(amount: float) -> void:
	_flash_amount = clampf(amount, 0.0, 1.0)
	_apply_colors()


## Pone a cada miembro (y a la cabeza, con el color del torso) su color base, aclarado por el destello
## y con el brillo propio de ese miembro (_limb_glow) por encima.
func _apply_colors() -> void:
	for limb: int in LimbPath.COUNT:
		var color: Color = _base_colors[limb].lerp(FLASH_COLOR, _flash_amount)
		if limb == _glow_limb and _charge_glow > 0.0:
			color = color.lerp(GLOW_COLOR, GLOW_WHITEN * _charge_glow)
		var glow: float = 1.0 + _limb_glow[limb]
		color = Color(color.r * glow, color.g * glow, color.b * glow, color.a)
		_lines[limb].default_color = color
		if limb == LimbPath.Limb.TORSO:
			_head.color = color


## Color de un jugador tal como se dibuja: el mismo tono, llevado a que su canal mas fuerte valga
## COLOR_PEAK. Asi los cuatro colores quedan igual de vivos y resplandecen parecido (el verde, que
## de por si no llega a 1.0, no se queda sin halo), y ninguno se recorta ni cambia de tono.
static func boost(color: Color) -> Color:
	return body_color(color, COLOR_PEAK)


## El mismo tono llevado a que su canal mas fuerte valga `peak`: el color con que se dibuja el cuerpo.
static func body_color(color: Color, peak: float) -> Color:
	var strongest: float = maxf(maxf(color.r, color.g), maxf(color.b, 0.05))
	var factor: float = peak / strongest
	return Color(color.r * factor, color.g * factor, color.b * factor, color.a)


func _make_limb(config: StickmanConfig, limb: int, color: Color) -> Line2D:
	var line: Line2D = Line2D.new()
	line.name = LimbPath.NAMES[limb]
	line.width = config.line_width
	line.default_color = color
	line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	line.end_cap_mode = Line2D.LINE_CAP_ROUND
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.antialiased = true
	return line


func _make_head(config: StickmanConfig, color: Color) -> Polygon2D:
	var radius: float = config.head_draw_radius
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in HEAD_POINTS:
		points.append(Vector2.from_angle(TAU * index / HEAD_POINTS) * radius)
	var head: Polygon2D = Polygon2D.new()
	head.name = "Head"
	head.polygon = points
	head.color = color
	head.antialiased = true
	return head
