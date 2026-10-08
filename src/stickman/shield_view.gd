class_name ShieldView
extends Node2D
## Dibuja el escudo de un jugador: un arco delante de el, hacia donde apunta, blanco con el borde
## del color del jugador y un relleno translucido. Se apaga y se estrecha a medida que se le acaba
## el tiempo, y da un pequeno salto al levantarse.
## Es un nodo aparte de StickmanView: lo cuelgan igual el stickman simulado (que le dice su estado
## de verdad) y el titere (que lo saca del snapshot). Trabaja en coordenadas globales, como la
## vista, porque el nodo del stickman no esta donde esta el personaje.

## Radio del arco, desde el centro del torso (px): por fuera del brazo estirado (40 px).
const RADIUS: float = 46.0
## Medio arco con el escudo recien levantado y cuando esta a punto de agotarse (grados).
const HALF_ARC_FULL: float = 64.0
const HALF_ARC_EMPTY: float = 30.0
const THICKNESS_FULL: float = 7.0
const THICKNESS_EMPTY: float = 3.5
const ALPHA_FULL: float = 0.95
const ALPHA_EMPTY: float = 0.35
## Grosor del relleno translucido hacia dentro del arco (px) y su opacidad respecto a la del arco.
const GLOW_DEPTH: float = 12.0
const GLOW_ALPHA: float = 0.28
const ARC_POINTS: int = 24
## Lo que dura el salto al levantarse (s) y cuanto mas grande empieza.
const POP_SECONDS: float = 0.08
const POP_SCALE: float = 1.25
## Por encima de la vista del stickman.
const Z_INDEX: int = 5

var _color: Color = Color.WHITE
var _time_left: float = 1.0
var _pop_left: float = 0.0


## Crea el dibujo del escudo de un jugador de ese color, apagado. Hay que colgarlo despues.
static func create(color: Color) -> ShieldView:
	var view: ShieldView = ShieldView.new()
	view.name = "ShieldView"
	view._color = color
	view.top_level = true
	view.z_index = Z_INDEX
	view.visible = false
	return view


func _process(delta: float) -> void:
	if _pop_left > 0.0:
		_pop_left = maxf(_pop_left - delta, 0.0)
		queue_redraw()


## Pone el escudo como esta ahora. `active`: se ve. `center`: centro del torso de su dueno (mundo).
## `direction`: hacia donde mira el escudo. `time_left`: de 1 (recien levantado) a 0 (agotado).
func show_state(active: bool, center: Vector2, direction: Vector2, time_left: float) -> void:
	if active != visible:
		visible = active
		_pop_left = POP_SECONDS if active else 0.0
		queue_redraw()
	if not active:
		return
	position = center
	if direction.length_squared() > 0.000001:
		rotation = direction.angle()
	var left: float = clampf(time_left, 0.0, 1.0)
	if absf(left - _time_left) > 0.004:
		_time_left = left
		queue_redraw()


## Lo que se ve ahora mismo: medio arco (grados), grosor (px) y opacidad. Para las pruebas.
func get_half_arc_degrees() -> float:
	return lerpf(HALF_ARC_EMPTY, HALF_ARC_FULL, _time_left)


func get_thickness() -> float:
	return lerpf(THICKNESS_EMPTY, THICKNESS_FULL, _time_left)


func get_alpha() -> float:
	return lerpf(ALPHA_EMPTY, ALPHA_FULL, _time_left)


func _draw() -> void:
	var half: float = deg_to_rad(get_half_arc_degrees())
	var alpha: float = get_alpha()
	var radius: float = RADIUS
	if _pop_left > 0.0:
		radius *= lerpf(1.0, POP_SCALE, _pop_left / POP_SECONDS)
	# Relleno translucido, del color del jugador, entre el arco y un poco mas adentro.
	var band: PackedVector2Array = PackedVector2Array()
	for index: int in ARC_POINTS + 1:
		var angle: float = lerpf(-half, half, float(index) / ARC_POINTS)
		band.append(Vector2.from_angle(angle) * radius)
	for index: int in ARC_POINTS + 1:
		var angle: float = lerpf(half, -half, float(index) / ARC_POINTS)
		band.append(Vector2.from_angle(angle) * (radius - GLOW_DEPTH))
	var glow: Color = _color.lerp(Color.WHITE, 0.35)
	glow.a = alpha * GLOW_ALPHA
	draw_colored_polygon(band, glow)
	# Borde del color del jugador y, encima, el arco blanco.
	var edge: Color = _color
	edge.a = alpha
	draw_arc(Vector2.ZERO, radius, -half, half, ARC_POINTS, edge, get_thickness() + 3.0, true)
	draw_arc(
		Vector2.ZERO,
		radius,
		-half,
		half,
		ARC_POINTS,
		Color(1.0, 1.0, 1.0, alpha),
		get_thickness(),
		true,
	)
