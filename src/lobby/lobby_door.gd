class_name LobbyDoor
extends Node2D
## La puerta entre las dos salas del vestibulo jugable: una losa del grosor de la pared que tapa el
## hueco. Cerrada es un cuerpo solido (capa world_solid) al ras de la pared; abierta deja de chocar
## en el acto y su dibujo sube hacia el dintel. No es un cuerpo que el ragdoll arrastre (no hay nada
## que se pueda encajar ni aplastar): se abre "empujandola" y se cierra sola.
##
##   abrir    un stickman de este PC que no esta aturdido lleva PUSH_TICKS seguidos pegado a una de
##            sus caras y con su mando hacia ella (is_pushing). Un cuerpo lanzado contra la puerta,
##            o tumbado junto a ella, no la abre: nadie esta empujando.
##   cerrar   CLOSE_TICKS seguidos sin nadie empujando y sin ningun cuerpo en el hueco ni asomado a
##            el (is_near, con margen para brazos y piernas): nunca se cierra encima de alguien.
## La puerta es de cada proceso: los demas jugadores (titeres) no chocan con nada aqui, y la puerta
## se ve abierta mientras alguno esta en el hueco. Quien decide con que se llama a step() es
## ArenaLobby, que es quien conoce a los jugadores.

signal opened
signal closed

## Ticks seguidos empujando para que se abra (0.15 s) y sin nadie cerca para que se cierre (0.5 s).
const PUSH_TICKS: int = 18
const CLOSE_TICKS: int = 60
## Hasta donde llega "pegado a la cara de la puerta": distancia del centro del stickman a la cara.
const PUSH_REACH: float = 44.0
## Cuanto hay que inclinar el mando hacia la puerta.
const PUSH_INPUT: float = 0.3
## Margen del hueco (a los lados y por arriba) dentro del cual un cuerpo impide cerrar.
const CLEAR_MARGIN: Vector2 = Vector2(46.0, 12.0)
const SLIDE_SECONDS: float = 0.16
const COLOR_PANEL: Color = Color(0.2, 0.215, 0.26)
const COLOR_EDGE: Color = Color(0.32, 0.34, 0.4)
const HANDLE_SIZE: Vector2 = Vector2(10.0, 44.0)

## Veces que se abrio y se cerro (pruebas).
var opens: int = 0
var closes: int = 0

var _size: Vector2 = Vector2.ZERO
var _body: StaticBody2D = null
var _is_open: bool = false
## Cuanto ha subido el dibujo: 0 cerrada, 1 abierta del todo.
var _slide: float = 0.0
var _push_ticks: Dictionary[int, int] = { }
var _clear_ticks: int = 0


## Crea la puerta que tapa `rect` (del mundo). Hay que colgarla de la sala despues.
static func create(rect: Rect2) -> LobbyDoor:
	var door: LobbyDoor = LobbyDoor.new()
	door.name = "Door"
	door.position = rect.position
	door._size = rect.size
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "Body"
	body.position = rect.size * 0.5
	body.collision_layer = Layers.WORLD_SOLID
	body.collision_mask = 0
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "Shape"
	shape_node.shape = shape
	body.add_child(shape_node)
	door.add_child(body)
	door._body = body
	return door


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	var target: float = 1.0 if _is_open else 0.0
	_slide = move_toward(_slide, target, delta / SLIDE_SECONDS)
	queue_redraw()
	if is_equal_approx(_slide, target):
		_slide = target
		set_process(false)


func _draw() -> void:
	# Abierta, la losa sube hacia el dintel: se ve lo que queda por debajo de el.
	var visible_height: float = _size.y * (1.0 - _slide)
	if visible_height <= 0.5:
		return
	var panel: Rect2 = Rect2(0.0, 0.0, _size.x, visible_height)
	draw_rect(panel, COLOR_PANEL)
	draw_rect(panel, COLOR_EDGE, false, 3.0)
	var handle_y: float = visible_height - _size.y * 0.5 - HANDLE_SIZE.y * 0.5
	if handle_y > 4.0:
		for x: float in [10.0, _size.x - 10.0 - HANDLE_SIZE.x]:
			draw_rect(Rect2(Vector2(x, handle_y), HANDLE_SIZE), COLOR_EDGE)


## El hueco que tapa, en el mundo.
func get_rect() -> Rect2:
	return Rect2(global_position, _size)


func is_open() -> bool:
	return _is_open


## Verdadero si un stickman con el centro en `center` y el mando en `move_x` (-1..1) esta
## empujando la puerta: pegado a una de sus caras, a su altura, y con el mando hacia ella.
func is_pushing(center: Vector2, move_x: float) -> bool:
	var rect: Rect2 = get_rect()
	if center.y < rect.position.y or center.y > rect.end.y:
		return false
	var from_left: float = rect.position.x - center.x
	if from_left >= 0.0 and from_left <= PUSH_REACH and move_x >= PUSH_INPUT:
		return true
	var from_right: float = center.x - rect.end.x
	return from_right >= 0.0 and from_right <= PUSH_REACH and move_x <= -PUSH_INPUT


## Verdadero si `point` esta en el hueco o asomado a el (con CLEAR_MARGIN).
func is_near(point: Vector2) -> bool:
	return get_rect() \
			.grow_individual(CLEAR_MARGIN.x, CLEAR_MARGIN.y, CLEAR_MARGIN.x, 0.0) \
			.has_point(point)


## Un tick de la puerta. `pushing`: jugadores (player_id) que la empujan ahora; `occupied`: hay algun
## cuerpo en el hueco o asomado a el; `crossing`: alguien que no choca con ella (el titere de un
## jugador de otro PC) esta ya dentro del hueco, asi que se abre sin esperar.
func step(pushing: PackedInt32Array, occupied: bool, crossing: bool = false) -> void:
	var longest: int = 0
	for player_id: int in _push_ticks.keys():
		if not pushing.has(player_id):
			_push_ticks.erase(player_id)
	for player_id: int in pushing:
		var ticks: int = _push_ticks.get(player_id, 0) + 1
		_push_ticks[player_id] = ticks
		longest = maxi(longest, ticks)
	if not _is_open:
		if longest >= PUSH_TICKS or crossing:
			_set_open(true)
		return
	if occupied or not pushing.is_empty():
		_clear_ticks = 0
		return
	_clear_ticks += 1
	if _clear_ticks >= CLOSE_TICKS:
		_set_open(false)


## Deja la puerta cerrada y sin nada a medias (la sala vuelve a ponerse).
func reset() -> void:
	_push_ticks.clear()
	_clear_ticks = 0
	if _is_open:
		_is_open = false
		_body.collision_layer = Layers.WORLD_SOLID
	_slide = 0.0
	queue_redraw()


func _set_open(value: bool) -> void:
	_is_open = value
	_clear_ticks = 0
	_push_ticks.clear()
	# Solo al cambiar: abierta no choca con nadie; cerrada vuelve a ser pared.
	_body.collision_layer = 0 if value else Layers.WORLD_SOLID
	set_process(true)
	if value:
		opens += 1
		opened.emit()
	else:
		closes += 1
		closed.emit()
