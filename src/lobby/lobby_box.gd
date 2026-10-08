class_name LobbyBox
extends Node2D
## Caja grande de la sala online del vestibulo jugable: una caja abierta en la que el jugador SE
## METE. No es solida: se entra andando. Cuando un jugador lleva un momento quieto dentro, la caja
## se cierra con el dentro y empieza lo que haga la caja (crear una partida, buscar una); pulsar
## atacar o saltar la vuelve a abrir. Este nodo solo es la caja (donde esta, que pone, abierta o
## cerrada); cuando se cierra, con quien y que hace lo decide ArenaLobby.
##
## Se dibuja en dos trozos: el fondo de la caja (por detras de los jugadores) y, en un hijo con
## z_index alto, el frente y la tapa (por delante): quien esta dentro asoma la cabeza con la caja
## abierta y no se ve con la caja cerrada. Su origen es el centro de su base, apoyada en el suelo.

## Tamano de la caja cerrada, y altura del frente con la caja abierta.
const SIZE: Vector2 = Vector2(240.0, 156.0)
const FRONT_HEIGHT: float = 100.0
## Lo que se quita por cada lado para decidir si un centro esta "dentro".
const INNER_MARGIN: float = 30.0
const LID_SECONDS: float = 0.2
const FLASH_SECONDS: float = 2.2
const SHAKE_SECONDS: float = 0.32
const SHAKE_PX: float = 8.0
const SHAKE_HZ: float = 22.0
const TITLE_SIZE: int = 44
const TEXT_MARGIN: float = 16.0
const FRONT_Z: int = 3
const COLOR_BACK: Color = Color(0.17, 0.14, 0.11)
const COLOR_BODY: Color = Color(0.3, 0.245, 0.19)
const COLOR_LID: Color = Color(0.39, 0.32, 0.25)
const COLOR_TEXT: Color = Color(0.78, 0.72, 0.56)
const COLOR_FLASH: Color = Color(0.95, 0.6, 0.32)

var box_id: StringName = &""
## Rotulo del frente (lineas separadas por saltos de linea).
var title: String = "":
	set(value):
		title = value
		_redraw()
## Veces que se cerro, y veces que se nego a cerrarse (pruebas).
var closes: int = 0
var refusals: int = 0

var _front: Front = null
var _closed: bool = false
## Cuanto esta cerrada la tapa: 0 abierta, 1 cerrada.
var _lid: float = 0.0
var _flash_text: String = ""
var _flash_left: float = 0.0
var _shake_left: float = 0.0


## El frente y la tapa: se dibujan por delante de los jugadores.
class Front:
	extends Node2D

	var box: LobbyBox = null


	func _draw() -> void:
		if box != null:
			box.draw_front(self)


static func create(p_box_id: StringName, p_title: String) -> LobbyBox:
	var result: LobbyBox = LobbyBox.new()
	result.name = "Box_%s" % p_box_id
	result.box_id = p_box_id
	result._front = Front.new()
	result._front.name = "Front"
	result._front.box = result
	result._front.z_index = FRONT_Z
	result.add_child(result._front)
	result.title = p_title
	return result


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_lid = move_toward(_lid, 1.0 if _closed else 0.0, delta / LID_SECONDS)
	_flash_left = maxf(_flash_left - delta, 0.0)
	_shake_left = maxf(_shake_left - delta, 0.0)
	_redraw()
	var lid_done: bool = is_equal_approx(_lid, 1.0 if _closed else 0.0)
	if lid_done and _flash_left <= 0.0 and _shake_left <= 0.0:
		set_process(false)


func _draw() -> void:
	# El fondo: el interior oscuro de la caja y las dos solapas de atras, abiertas.
	var open: float = 1.0 - _lid
	var half: float = SIZE.x * 0.5
	draw_rect(Rect2(-half, -FRONT_HEIGHT - 12.0, SIZE.x, FRONT_HEIGHT + 12.0), COLOR_BACK)
	if open > 0.02:
		var flap: float = 54.0 * open
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(-half, -FRONT_HEIGHT - 12.0),
					Vector2(-half - flap * 0.5, -FRONT_HEIGHT - 12.0 - flap),
					Vector2(-half + 26.0, -FRONT_HEIGHT - 12.0),
				]
			),
			COLOR_LID.darkened(0.2),
		)
		draw_colored_polygon(
			PackedVector2Array(
				[
					Vector2(half, -FRONT_HEIGHT - 12.0),
					Vector2(half + flap * 0.5, -FRONT_HEIGHT - 12.0 - flap),
					Vector2(half - 26.0, -FRONT_HEIGHT - 12.0),
				]
			),
			COLOR_LID.darkened(0.2),
		)


## Dibuja el frente y la tapa sobre `canvas` (el hijo que va por delante de los jugadores).
func draw_front(canvas: Node2D) -> void:
	var offset: Vector2 = Vector2.ZERO
	if _shake_left > 0.0:
		var fade: float = _shake_left / SHAKE_SECONDS
		offset.x = sin((SHAKE_SECONDS - _shake_left) * TAU * SHAKE_HZ) * SHAKE_PX * fade
	canvas.draw_set_transform(offset, 0.0, Vector2.ONE)
	var half: float = SIZE.x * 0.5
	# Al cerrarse, el frente crece hasta la altura de la caja cerrada y la tapa queda encima.
	var height: float = lerpf(FRONT_HEIGHT, SIZE.y, _lid)
	var front: Rect2 = Rect2(-half, -height, SIZE.x, height)
	canvas.draw_rect(front, COLOR_BODY)
	canvas.draw_rect(Rect2(-half, -height, SIZE.x, 12.0), COLOR_LID)
	var lines: PackedStringArray = title.split("\n")
	var color: Color = COLOR_TEXT
	if _flash_left > 0.0:
		lines = _flash_text.split("\n")
		color = COLOR_FLASH
	var font: Font = UiTheme.get_title_font()
	var text_top: float = -FRONT_HEIGHT + 12.0
	var text_height: float = FRONT_HEIGHT - 12.0
	for index: int in lines.size():
		var shown: String = lines[index].to_upper()
		var size: int = LobbyCrate.fit_font_size(
			font,
			shown,
			TITLE_SIZE if lines.size() < 3 else TITLE_SIZE - 10,
			SIZE.x - 2.0 * TEXT_MARGIN,
		)
		var width: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		var center_y: float = text_top + text_height * (float(index) + 0.5) / lines.size()
		var baseline: float = center_y + (font.get_ascent(size) - font.get_descent(size)) * 0.5
		canvas.draw_string(
			font,
			Vector2(-width * 0.5, baseline),
			shown,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1.0,
			size,
			color,
		)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Zona del mundo en la que un centro cuenta como "dentro de la caja".
func get_inner_rect() -> Rect2:
	return Rect2(
		global_position + Vector2(-SIZE.x * 0.5 + INNER_MARGIN, -SIZE.y),
		Vector2(SIZE.x - 2.0 * INNER_MARGIN, SIZE.y),
	)


func contains(point: Vector2) -> bool:
	return get_inner_rect().has_point(point)


## Cierra o abre la caja (la tapa se mueve sola).
func set_closed(value: bool) -> void:
	if _closed == value:
		return
	_closed = value
	if value:
		closes += 1
	set_process(true)


func is_closed() -> bool:
	return _closed


## Ensena `text` un momento en vez del rotulo.
func flash(text: String) -> void:
	_flash_text = text
	_flash_left = FLASH_SECONDS
	set_process(true)
	_redraw()


## No se cierra: tiembla y dice por que.
func refuse(text: String) -> void:
	refusals += 1
	_shake_left = SHAKE_SECONDS
	flash(text)


## Lo que dice ahora el frente, en una linea (pruebas).
func get_shown_text() -> String:
	return (_flash_text if _flash_left > 0.0 else title).replace("\n", " ")


func _redraw() -> void:
	queue_redraw()
	if _front != null:
		_front.queue_redraw()
