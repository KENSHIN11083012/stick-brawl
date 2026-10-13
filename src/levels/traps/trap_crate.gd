class_name TrapCrate
extends Trap
## Caja rompible: un bloque solido (se pisa y para a quien va lanzado contra el) que no hace dano y
## que se rompe a golpes. Cada golpe cuerpo a cuerpo le quita tanto aguante como dano hace el ataque
## (el del jab, 5; el del golpe fuerte, 13) y con el aguante a 0 se rompe: deja de ser solida y
## desaparece hasta la ronda siguiente.
##
## Es la unica trampa con estado, y el estado es del host: el PC del que pega avisa (peticion
## TRAP_STRIKE), el host valida y difunde el aguante ABSOLUTO que le queda (evento TRAP_STATE), y
## cada proceso lo aplica con set_toughness. Ver TrapAuthority.
##
## Su cuerpo es un StaticBody2D en la capa world_solid con mascara 0, hijo de este nodo. Lleva el
## grupo Level.GROUP_NOT_GEOMETRY: el nivel no lo cuenta entre sus piezas (ni lo dibuja ni lo valida).

signal changed(toughness: int)

## Aguante de una caja entera, en puntos de dano: cuatro jabs o dos golpes fuertes.
const MAX_TOUGHNESS: int = 20
## Lo que se agranda la caja para decidir si un golpe la toca (px): un punetazo de pie, a la altura
## del pecho, pasa justo por encima de una caja de 64 px.
const STRIKE_MARGIN: float = 16.0
const COLOR_BODY: Color = Color(0.36, 0.27, 0.18)
const COLOR_EDGE: Color = Color(0.5, 0.39, 0.26)
const COLOR_PLANK: Color = Color(0.27, 0.2, 0.13)
const COLOR_CRACK: Color = Color(0.1, 0.07, 0.05)
const EDGE_WIDTH: float = 5.0
const PLANK_WIDTH: float = 4.0
const CRACK_WIDTH: float = 2.0
const RUBBLE_HEIGHT: float = 6.0
const SHAKE_SECONDS: float = 0.18
const SHAKE_PX: float = 4.0
const SHAKE_HZ: float = 28.0

## Aguante que le queda (0 = rota).
var toughness: int = MAX_TOUGHNESS

var _body: StaticBody2D = null
var _shape_node: CollisionShape2D = null
var _shake_left: float = 0.0


func _ready() -> void:
	super._ready()
	_body = StaticBody2D.new()
	_body.name = "Body"
	_body.collision_layer = Layers.WORLD_SOLID
	_body.collision_mask = 0
	_body.add_to_group(Level.GROUP_NOT_GEOMETRY)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = zone.size
	_shape_node = CollisionShape2D.new()
	_shape_node.name = "Shape"
	_shape_node.shape = shape
	_body.add_child(_shape_node)
	add_child(_body)
	set_process(false)


func _process(delta: float) -> void:
	_shake_left = maxf(_shake_left - delta, 0.0)
	if _shake_left <= 0.0:
		set_process(false)
	queue_redraw()


func is_broken() -> bool:
	return toughness <= 0


func is_solid() -> bool:
	return _shape_node != null and not _shape_node.disabled


## Pone el aguante que dice el host. A 0 la caja se rompe: deja de ser solida. Devuelve verdadero
## si cambio algo.
func set_toughness(value: int) -> bool:
	var clamped: int = clampi(value, 0, MAX_TOUGHNESS)
	if clamped == toughness:
		return false
	toughness = clamped
	if _shape_node != null and _shape_node.disabled != is_broken():
		# Puede llegar en mitad de un tick de fisica: el cambio de forma se deja para despues.
		_shape_node.set_deferred(&"disabled", is_broken())
	_shake_left = 0.0 if is_broken() else SHAKE_SECONDS
	set_process(not is_broken())
	queue_redraw()
	changed.emit(toughness)
	return true


## Aguante que le quedaria tras un golpe de `damage` puntos de %.
func get_toughness_after(damage: float) -> int:
	return maxi(toughness - maxi(roundi(damage), 1), 0)


## Verdadero si una capsula (la de un hitbox: centro, direccion de su eje, largo total y medio
## grosor) toca la caja, agrandada STRIKE_MARGIN. Una caja rota no se toca.
func touches_capsule(center: Vector2, direction: Vector2, reach: float, radius: float) -> bool:
	if is_broken():
		return false
	var half_core: float = maxf(reach * 0.5 - radius, 0.0)
	var from: Vector2 = center - direction * half_core
	var to: Vector2 = center + direction * half_core
	var target: Rect2 = zone.grow(STRIKE_MARGIN)
	return LobbyCrate.segment_rect_distance(from, to, target) <= radius


## "aguante" de la caja: lo que debe salir igual en todos los procesos.
func describe_at(_elapsed_ms: int) -> String:
	return str(toughness)


## Una caja de madera con sus tablas; se agrieta segun pierde aguante, tiembla un momento al
## recibir un golpe y, rota, deja unos restos en el suelo.
func draw_trap(rect: Rect2) -> void:
	if is_broken():
		var third: float = rect.size.x / 3.0
		draw_rect(
			Rect2(rect.position.x, rect.end.y - RUBBLE_HEIGHT, third, RUBBLE_HEIGHT),
			COLOR_PLANK,
		)
		draw_rect(
			Rect2(
				rect.end.x - third * 1.2,
				rect.end.y - RUBBLE_HEIGHT * 0.6,
				third,
				RUBBLE_HEIGHT * 0.6,
			),
			COLOR_PLANK,
		)
		return
	var box: Rect2 = rect
	if _shake_left > 0.0:
		var swing: float = sin((SHAKE_SECONDS - _shake_left) * SHAKE_HZ * TAU)
		box.position.x += swing * SHAKE_PX * (_shake_left / SHAKE_SECONDS)
	draw_rect(box, COLOR_BODY)
	draw_line(box.position, box.end, COLOR_PLANK, PLANK_WIDTH)
	draw_line(
		Vector2(box.end.x, box.position.y),
		Vector2(box.position.x, box.end.y),
		COLOR_PLANK,
		PLANK_WIDTH,
	)
	draw_rect(box.grow(-EDGE_WIDTH * 0.5), COLOR_EDGE, false, EDGE_WIDTH)
	# Una grieta mas por cada cuarto de aguante perdido.
	var lost: int = MAX_TOUGHNESS - toughness
	var cracks: int = clampi(ceili(lost * 4.0 / MAX_TOUGHNESS), 0, 3)
	for index: int in cracks:
		var x: float = box.position.x + box.size.x * (0.3 + 0.2 * index)
		var top: Vector2 = Vector2(x, box.position.y + box.size.y * 0.12)
		var middle: Vector2 = top + Vector2(box.size.x * 0.08, box.size.y * 0.3)
		var bottom: Vector2 = middle + Vector2(-box.size.x * 0.1, box.size.y * 0.3)
		draw_polyline(PackedVector2Array([top, middle, bottom]), COLOR_CRACK, CRACK_WIDTH)
