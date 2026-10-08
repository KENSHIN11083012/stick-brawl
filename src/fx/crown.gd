class_name Crown
extends Node2D
## La corona del ganador de la partida anterior (docs/ESTILO.md): la lleva el, y nadie mas, sobre
## la cabeza de su stickman en la partida siguiente, y marca su hueco en el lobby. Quien la lleva
## lo dice MatchState.crown_player_id (lo fija el host); este nodo solo la dibuja, por codigo, sin
## ninguna imagen.
##
## Dos usos:
##   Crown.apply_to(nodo de jugador, llevarla o no)   sobre un Stickman o un StickmanPuppet: un nodo
##       pequeno aparte (no forma parte de la vista del stickman) que en cada frame se coloca
##       encima de la cabeza de la pose que se esta dibujando, y gira con ella;
##   Crown.make_icon(ancho)                       un Control con la corona dibujada dentro, para la
##       interfaz (resultados, lobby).

const NODE_NAME: String = "Crown"
const COLOR: Color = Color(1.0, 0.8, 0.2)
const COLOR_BAND: Color = Color(0.86, 0.6, 0.1)
## Tamano sobre un stickman (px del mundo) y hueco entre la cabeza y la base de la corona.
const WORLD_SIZE: Vector2 = Vector2(24.0, 15.0)
const HEAD_GAP: float = 2.0
## Alto de la corona respecto a su ancho, y de la banda de la base respecto al alto.
const ICON_ASPECT: float = 0.62
const BAND_FRACTION: float = 0.24

var _size: Vector2 = WORLD_SIZE
## Jugador al que sigue (Stickman o StickmanPuppet), o null si es un icono de la interfaz.
var _wearer: Node2D = null
## Del centro de la cabeza a la base de la corona.
var _lift: float = 0.0


## Contorno de una corona de tres puntas, con el origen en el centro de su base y hacia arriba
## (y negativa). Funcion pura.
static func make_points(size: Vector2) -> PackedVector2Array:
	var half: float = size.x * 0.5
	var valley: float = -size.y * 0.42
	return PackedVector2Array(
		[
			Vector2(-half, 0.0),
			Vector2(-half, -size.y),
			Vector2(-half * 0.5, valley),
			Vector2(0.0, -size.y),
			Vector2(half * 0.5, valley),
			Vector2(half, -size.y),
			Vector2(half, 0.0),
		]
	)


## Donde va la base de la corona para una pose (33 numeros, ver StickmanView): `lift` px por encima
## del centro de la cabeza, en la direccion en la que apunta la cabeza. Funcion pura.
static func get_anchor(pose: PackedFloat32Array, lift: float) -> Vector2:
	var at: int = Segment.Id.HEAD * 3
	if pose.size() < at + 3:
		return Vector2.ZERO
	return Vector2(pose[at], pose[at + 1]) + Vector2(0.0, -lift).rotated(pose[at + 2])


## Del centro de la cabeza a la base de la corona, con las medidas de un stickman.
static func get_lift(config: StickmanConfig) -> float:
	return config.radii[Segment.Id.HEAD] * StickmanView.HEAD_SCALE + HEAD_GAP


## Pone o quita la corona de un nodo de jugador (Stickman o StickmanPuppet). Devuelve la corona
## que queda puesta, o null.
static func apply_to(node: Node2D, wanted: bool, config: StickmanConfig) -> Crown:
	var current: Crown = find(node)
	if wanted == (current != null):
		return current
	if current != null:
		node.remove_child(current)
		current.queue_free()
		return null
	var crown: Crown = Crown.new()
	crown.name = NODE_NAME
	# Como la vista del stickman: en coordenadas globales, sin heredar nada del nodo del jugador.
	crown.top_level = true
	crown._wearer = node
	crown._lift = get_lift(config)
	node.add_child(crown)
	crown.follow()
	return crown


## La corona que lleva un nodo de jugador, o null.
static func find(node: Node) -> Crown:
	if node == null:
		return null
	return node.get_node_or_null(NODE_NAME) as Crown


## Un Control de `width` px de ancho con la corona dibujada dentro (para la interfaz).
static func make_icon(width: float) -> Control:
	var size: Vector2 = Vector2(width, width * ICON_ASPECT)
	var holder: Control = Control.new()
	holder.name = "CrownIcon"
	holder.custom_minimum_size = size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var crown: Crown = Crown.new()
	crown.name = NODE_NAME
	crown._size = size
	crown.position = Vector2(size.x * 0.5, size.y)
	holder.add_child(crown)
	return holder


func _process(_delta: float) -> void:
	follow()


func _draw() -> void:
	draw_colored_polygon(make_points(_size), COLOR)
	var band: float = _size.y * BAND_FRACTION
	draw_rect(Rect2(-_size.x * 0.5, -band, _size.x, band), COLOR_BAND)


## Se coloca sobre la cabeza de la pose que muestra ahora su jugador (un icono no hace nada).
func follow() -> void:
	if _wearer == null:
		return
	var pose: PackedFloat32Array = get_wearer_pose()
	if pose.size() != StickmanView.POSE_FLOATS:
		return
	position = get_anchor(pose, _lift)
	rotation = pose[Segment.Id.HEAD * 3 + 2]


## La pose con la que se esta dibujando ahora el jugador que la lleva (vacia si es un icono): la de
## su vista, que durante una pausa de golpe (HitFeel) es la pose clavada y no la real. Asi la corona
## no se despega de la cabeza que se ve.
func get_wearer_pose() -> PackedFloat32Array:
	if _wearer == null:
		return PackedFloat32Array()
	var view: StickmanView = _wearer.get_node_or_null(^"View") as StickmanView
	if view != null and view.get_drawn_pose().size() == StickmanView.POSE_FLOATS:
		return view.get_drawn_pose()
	if _wearer is Stickman:
		return (_wearer as Stickman).get_pose()
	if _wearer is StickmanPuppet:
		return (_wearer as StickmanPuppet).get_pose()
	return PackedFloat32Array()


func get_lift_px() -> float:
	return _lift


func get_size() -> Vector2:
	return _size
