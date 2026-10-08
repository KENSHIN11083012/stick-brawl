class_name ArenaRoom
extends Node2D
## Las salas del vestibulo jugable: lo que se ve y lo que choca. Dos habitaciones cerradas (suelo,
## paredes y techo: nadie se puede salir), una al lado de otra y unidas por una puerta (LobbyDoor) en
## la pared que las separa: la LOCAL, donde se cae al entrar, y la ONLINE, a su derecha. Cada una
## tiene rotulos enormes y apagados que forman parte del fondo; en el suelo van las cajas que se
## golpean (LobbyCrate) y las cajas en las que uno se mete (LobbyBox), y sobre cada jugador, su marca
## de dano. Aqui no hay reglas: que dicen los rotulos, que hace cada caja, cuando se abre la puerta
## y cuando aparece la sala lo decide ArenaLobby.
##
## Se construye por codigo y no se mueve nunca. Cuelga de World/LevelSlot mientras la partida esta
## en la fase LOBBY (ArenaLobby la mete y la saca); los jugadores, que cuelgan de World/Players, se
## dibujan por delante.
##
## Geometria (px del mundo; el suelo esta en y = 0): cuerpos estaticos rectangulares en la capa
## world_solid, con mascara 0 y WALL de grosor (muy por encima de lo que recorre en un tick el
## cuerpo mas rapido: 27 px a 3250 px/s).

const ROOM_LOCAL: int = 0
const ROOM_ONLINE: int = 1
const ROOM_COUNT: int = 2
## Interior de una sala: casi una pantalla (1920x1080) a zoom 1, como en la referencia.
const ROOM_SIZE: Vector2 = Vector2(1760.0, 940.0)
const WALL: float = 240.0
## Pared entre las dos salas (el doble del grosor minimo de un solido) y alto del hueco de la puerta
## (un stickman de pie mide unos 120 px).
const DIVIDER: float = 96.0
const DOOR_HEIGHT: float = 220.0
## Lo que se ve de pared alrededor del interior al encuadrar una sala.
const VIEW_MARGIN: float = 40.0
## Los jugadores caen desde aqui (cadera): a esta distancia por debajo del techo.
const DROP_HEADROOM: float = 140.0
## Donde cae cada jugador (x respecto al centro de la sala local), por player_id: el centro y la
## derecha de la sala, lejos de las cajas.
const DROP_XS: Array[float] = [-100.0, 100.0, 300.0, 500.0]
## Las cajas van en fila desde la pared izquierda.
const CRATE_FIRST_X: float = 150.0
const CRATE_STEP: float = 250.0
const TITLE_SIZE: int = 190
const SUBTITLE_SIZE: int = 66
const NOTICE_SIZE: int = 44
const SIGN_SIZE: int = 56
const LABEL_SIZE: int = 54
const MARK_SIZE: int = 26
## Cuanto del ancho de la sala puede ocupar un rotulo.
const TEXT_FILL: float = 0.9
## Las lineas de debajo del rotulo grande son mas estrechas: a su altura, junto a la puerta, van el
## contador y el rotulo de a donde lleva.
const SUBTEXT_FILL: float = 0.54
## A que altura de la sala (0 = el techo, 1 = el suelo) va el centro de cada linea, y cuanto mide su
## franja. Las franjas no se pisan: lo comprueba el escenario arena_lobby.
const TITLE_CENTER_Y: float = 0.45
const TITLE_HEIGHT: float = 240.0
const SUBTITLE_CENTER_Y: float = 0.633
const SUBTITLE_HEIGHT: float = 90.0
const NOTICE_CENTER_Y: float = 0.725
const NOTICE_HEIGHT: float = 64.0
const SIGN_HEIGHT: float = 75.0
const COLOR_WALL: Color = Color(0.0, 0.012, 0.055)
const COLOR_WALL_EDGE: Color = Color(0.085, 0.1, 0.135)
const COLOR_NOTICE: Color = Color(0.6, 0.44, 0.2)
const EDGE_WIDTH: float = 3.0
const TEXT_TITLE: StringName = &"title"
const TEXT_SUBTITLE: StringName = &"subtitle"
const TEXT_NOTICE: StringName = &"notice"
const TEXT_COUNT: StringName = &"count"
const TEXT_LABEL: StringName = &"label"
## El rotulo que hay junto a la puerta: a donde lleva.
const TEXT_SIGN: StringName = &"sign"

var _solids: Array[Rect2] = []
var _crates: Array[LobbyCrate] = []
var _boxes: Array[LobbyBox] = []
var _door: LobbyDoor = null
## Rotulos de cada sala: uno por tipo (TEXT_*).
var _texts: Array[Dictionary] = []
var _marks: Marks = null
var _wall_color: Color = COLOR_WALL
var _edge_color: Color = COLOR_WALL_EDGE


## Las marcas de dano: un numero pequeno sobre la cabeza de cada jugador. Un solo nodo para todas.
class Marks:
	extends Node2D

	var points: PackedVector2Array = PackedVector2Array()
	var texts: PackedStringArray = PackedStringArray()
	var colors: PackedColorArray = PackedColorArray()


	func _draw() -> void:
		var font: Font = UiTheme.get_title_font()
		for index: int in points.size():
			var width: float = font \
					.get_string_size(texts[index], HORIZONTAL_ALIGNMENT_LEFT, -1.0, ArenaRoom.MARK_SIZE) \
					.x
			draw_string(
				font,
				points[index] - Vector2(width * 0.5, 0.0),
				texts[index],
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				ArenaRoom.MARK_SIZE,
				colors[index],
			)


func _init() -> void:
	name = "Arena"
	_build_solids()
	_door = LobbyDoor.create(get_door_rect())
	add_child(_door)
	_build_texts()
	_marks = Marks.new()
	_marks.name = "Marks"
	# Por delante de los jugadores: es lo unico de la sala que no es fondo.
	_marks.z_index = 2
	add_child(_marks)


func _draw() -> void:
	for rect: Rect2 in _solids:
		draw_rect(rect, _wall_color)
	# El contorno del interior, apenas mas claro: se ve donde se pisa y donde estan las paredes. En
	# la pared de la puerta, solo por encima del hueco.
	var door: Rect2 = get_door_rect()
	for room: int in ROOM_COUNT:
		var rect: Rect2 = get_room_rect(room)
		var door_x: float = rect.end.x if room == ROOM_LOCAL else rect.position.x
		var other_x: float = rect.position.x if room == ROOM_LOCAL else rect.end.x
		var top: float = rect.position.y
		draw_line(Vector2(rect.position.x, top), Vector2(rect.end.x, top), _edge_color, EDGE_WIDTH)
		draw_line(Vector2(other_x, top), Vector2(other_x, rect.end.y), _edge_color, EDGE_WIDTH)
		draw_line(Vector2(door_x, top), Vector2(door_x, door.position.y), _edge_color, EDGE_WIDTH)
	var floor_y: float = door.end.y
	var bounds: Rect2 = get_bounds()
	draw_line(
		Vector2(bounds.position.x, floor_y),
		Vector2(bounds.end.x, floor_y),
		_edge_color,
		EDGE_WIDTH,
	)
	draw_line(door.position, Vector2(door.end.x, door.position.y), _edge_color, EDGE_WIDTH)


## Interior de una sala (ROOM_*), en el mundo.
func get_room_rect(room: int) -> Rect2:
	var left: float = -ROOM_SIZE.x * 0.5 + room * (ROOM_SIZE.x + DIVIDER)
	return Rect2(left, -ROOM_SIZE.y, ROOM_SIZE.x, ROOM_SIZE.y)


## El hueco de la puerta, en la pared entre las dos salas.
func get_door_rect() -> Rect2:
	return Rect2(get_room_rect(ROOM_LOCAL).end.x, -DOOR_HEIGHT, DIVIDER, DOOR_HEIGHT)


func get_door() -> LobbyDoor:
	return _door


## Lo que hay que encuadrar para ver esa sala entera.
func get_view_rect(room: int) -> Rect2:
	return get_room_rect(room).grow(VIEW_MARGIN)


## Rectangulo que envuelve el interior de todas las salas: fuera de el no puede haber nadie.
func get_bounds() -> Rect2:
	var bounds: Rect2 = get_room_rect(0)
	for room: int in range(1, ROOM_COUNT):
		bounds = bounds.merge(get_room_rect(room))
	return bounds


## Sala en la que esta un punto: la local hasta la mitad de la puerta, y de ahi en adelante la online.
func get_room_at(point: Vector2) -> int:
	return ROOM_LOCAL if point.x < get_door_rect().get_center().x else ROOM_ONLINE


## Donde aparece (la cadera) el jugador `player_id` al entrar en la sala: arriba, para caer dentro.
func get_drop_point(player_id: int) -> Vector2:
	var room: Rect2 = get_room_rect(ROOM_LOCAL)
	var x: float = room.get_center().x + DROP_XS[posmod(player_id, DROP_XS.size())]
	return Vector2(x, room.position.y + DROP_HEADROOM)


## Rectangulos (globales) de todo lo que choca.
func get_solid_rects() -> Array[Rect2]:
	return _solids


## Anade una caja de golpear en el siguiente hueco libre de la fila de la sala local.
func add_crate(crate: LobbyCrate) -> void:
	var taken: int = 0
	for other: LobbyCrate in _crates:
		if get_room_at(other.position) == ROOM_LOCAL:
			taken += 1
	var rect: Rect2 = get_room_rect(ROOM_LOCAL)
	add_crate_at(crate, rect.position.x + CRATE_FIRST_X + taken * CRATE_STEP)


## Anade una caja de golpear con el centro de su base en `x` (del mundo), sobre el suelo.
func add_crate_at(crate: LobbyCrate, x: float) -> void:
	crate.position = Vector2(x, 0.0)
	_crates.append(crate)
	add_child(crate)
	# Las marcas, siempre lo ultimo.
	move_child(_marks, -1)


## Anade una caja de meterse dentro con el centro de su base en `x` (del mundo), sobre el suelo.
func add_box(box: LobbyBox, x: float) -> void:
	box.position = Vector2(x, 0.0)
	_boxes.append(box)
	add_child(box)
	move_child(_marks, -1)


func get_boxes() -> Array[LobbyBox]:
	return _boxes


## Caja de meterse con ese nombre, o null.
func get_box(box_id: StringName) -> LobbyBox:
	for box: LobbyBox in _boxes:
		if box.box_id == box_id:
			return box
	return null


## Anade algo que se dibuja con la sala (el dibujo de un nivel junto a su caja...).
func add_prop(prop: CanvasItem) -> void:
	add_child(prop)
	move_child(_marks, -1)


func get_crates() -> Array[LobbyCrate]:
	return _crates


## Caja con ese nombre, o null.
func get_crate(crate_id: StringName) -> LobbyCrate:
	for crate: LobbyCrate in _crates:
		if crate.crate_id == crate_id:
			return crate
	return null


## Cambia un rotulo de una sala (TEXT_*). El tamano de la letra se encoge si no cabe a lo ancho.
func set_text(room: int, kind: StringName, text: String) -> void:
	var label: Label = _texts[room][kind]
	if label.text == text:
		return
	label.text = text
	var wanted: int = label.get_meta(&"wanted_size")
	var width: float = label.get_meta(&"fit_width")
	var size: int = LobbyCrate.fit_font_size(
		UiTheme.get_title_font(),
		text.to_upper(),
		wanted,
		width,
	)
	label.add_theme_font_size_override(&"font_size", size)


## Lo que dice ahora un rotulo de una sala (pruebas).
func get_text(room: int, kind: StringName) -> String:
	var label: Label = _texts[room][kind]
	return label.text


## Rectangulo (del mundo) que ocupa un rotulo de una sala.
func get_text_rect(room: int, kind: StringName) -> Rect2:
	var label: Label = _texts[room][kind]
	return Rect2(label.position, label.size)


## Marcas de dano de este frame: donde, que numero y de que color.
func set_marks(
	points: PackedVector2Array,
	texts: PackedStringArray,
	colors: PackedColorArray,
) -> void:
	if points.is_empty() and _marks.points.is_empty():
		return
	_marks.points = points
	_marks.texts = texts
	_marks.colors = colors
	_marks.queue_redraw()


func get_mark_texts() -> PackedStringArray:
	return _marks.texts


## Colores de las paredes: casi negras, del tono del borde del fondo.
func set_look(design: BackdropDesign) -> void:
	_wall_color = design.edge_color.darkened(0.45)
	_edge_color = design.center_color.lerp(design.edge_color, 0.55)
	queue_redraw()


func _build_solids() -> void:
	var inner: Rect2 = get_bounds()
	var outer: Rect2 = inner.grow(WALL)
	_add_solid("Floor", Rect2(outer.position.x, inner.end.y, outer.size.x, WALL))
	_add_solid("Ceiling", Rect2(outer.position.x, outer.position.y, outer.size.x, WALL))
	_add_solid("WallLeft", Rect2(outer.position.x, inner.position.y, WALL, inner.size.y))
	_add_solid("WallRight", Rect2(inner.end.x, inner.position.y, WALL, inner.size.y))
	# La pared entre las salas, por encima del hueco de la puerta (lo de abajo es la puerta).
	var door: Rect2 = get_door_rect()
	_add_solid(
		"Divider",
		Rect2(door.position.x, inner.position.y, DIVIDER, inner.size.y - DOOR_HEIGHT),
	)


func _add_solid(body_name: String, rect: Rect2) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = body_name
	body.position = rect.get_center()
	body.collision_layer = Layers.WORLD_SOLID
	body.collision_mask = 0
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "Shape"
	shape_node.shape = shape
	body.add_child(shape_node)
	add_child(body)
	_solids.append(rect)


func _build_texts() -> void:
	for room: int in ROOM_COUNT:
		var rect: Rect2 = get_room_rect(room)
		var wide: float = rect.size.x * TEXT_FILL
		var left: float = rect.get_center().x - wide * 0.5
		var narrow: float = rect.size.x * SUBTEXT_FILL
		var narrow_left: float = rect.get_center().x - narrow * 0.5
		var texts: Dictionary = { }
		texts[TEXT_TITLE] = _add_text(
			"Title%d" % room,
			Rect2(
				left,
				rect.position.y + rect.size.y * TITLE_CENTER_Y - TITLE_HEIGHT * 0.5,
				wide,
				TITLE_HEIGHT,
			),
			TITLE_SIZE,
			HORIZONTAL_ALIGNMENT_CENTER,
		)
		texts[TEXT_SUBTITLE] = _add_text(
			"Subtitle%d" % room,
			Rect2(
				narrow_left,
				rect.position.y + rect.size.y * SUBTITLE_CENTER_Y - SUBTITLE_HEIGHT * 0.5,
				narrow,
				SUBTITLE_HEIGHT,
			),
			SUBTITLE_SIZE,
			HORIZONTAL_ALIGNMENT_CENTER,
		)
		var notice: Label = _add_text(
			"Notice%d" % room,
			Rect2(
				narrow_left,
				rect.position.y + rect.size.y * NOTICE_CENTER_Y - NOTICE_HEIGHT * 0.5,
				narrow,
				NOTICE_HEIGHT,
			),
			NOTICE_SIZE,
			HORIZONTAL_ALIGNMENT_CENTER,
		)
		notice.add_theme_color_override(&"font_color", COLOR_NOTICE)
		texts[TEXT_NOTICE] = notice
		# Junto a la puerta y por encima de ella: cuantos hay y a donde lleva.
		var by_door: bool = room == ROOM_LOCAL
		var sign_x: float = rect.end.x - 400.0 if by_door else rect.position.x + 40.0
		var sign_side: HorizontalAlignment = (
			HORIZONTAL_ALIGNMENT_RIGHT if by_door else HORIZONTAL_ALIGNMENT_LEFT
		)
		texts[TEXT_COUNT] = _add_text(
			"Count%d" % room,
			Rect2(sign_x, rect.end.y - DOOR_HEIGHT - 160.0, 360.0, SIGN_HEIGHT),
			SIGN_SIZE,
			sign_side,
		)
		texts[TEXT_SIGN] = _add_text(
			"Sign%d" % room,
			Rect2(sign_x, rect.end.y - DOOR_HEIGHT - 80.0, 360.0, SIGN_HEIGHT),
			SIGN_SIZE,
			sign_side,
		)
		texts[TEXT_LABEL] = _add_text(
			"Label%d" % room,
			Rect2(rect.position.x + 40.0, rect.position.y + 24.0, 900.0, 80.0),
			LABEL_SIZE,
			HORIZONTAL_ALIGNMENT_LEFT,
		)
		_texts.append(texts)


## Un rotulo del fondo: apagado, en mayusculas, dentro de `box` (del mundo).
func _add_text(
	node_name: String,
	box: Rect2,
	font_size: int,
	alignment: HorizontalAlignment,
) -> Label:
	var label: Label = UiTheme.make_backdrop_text("")
	label.name = node_name
	UiTheme.apply(label)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	label.set_meta(&"wanted_size", font_size)
	label.set_meta(&"fit_width", box.size.x)
	label.position = box.position
	label.size = box.size
	label.custom_minimum_size = box.size
	add_child(label)
	return label
