class_name LobbyCrate
extends Node2D
## Caja de la sala del vestibulo jugable: una caja con un rotulo de dos lineas (que es y que vale
## ahora) que se activa a punetazos. No es solida: los jugadores pasan por delante. Este nodo solo
## es la caja (donde esta, que pone y como reacciona); quien mira si un golpe la toca y que hace es
## ArenaLobby. Su origen es el centro de su base, apoyada en el suelo.
##
## Como reacciona:
##   bump()          da un bote corto (el golpe valio)
##   refuse(texto)   tiembla y ensena `texto` un momento en vez de su rotulo (el golpe no valio)
##   flash(texto)    ensena `texto` un momento, sin temblar
## Los contadores `hits` y `refusals` son para las pruebas.

const SIZE: Vector2 = Vector2(200.0, 132.0)
const LID_HEIGHT: float = 14.0
const COLOR_BODY: Color = Color(0.3, 0.245, 0.19)
const COLOR_LID: Color = Color(0.39, 0.32, 0.25)
const COLOR_TEXT: Color = Color(0.78, 0.72, 0.56)
const COLOR_VALUE: Color = Color(0.9, 0.82, 0.6)
const COLOR_REFUSE: Color = Color(0.95, 0.6, 0.32)
const TITLE_SIZE: int = 40
const VALUE_SIZE: int = 36
const TEXT_MARGIN: float = 14.0
const BUMP_SECONDS: float = 0.22
const BUMP_HEIGHT: float = 18.0
const SHAKE_SECONDS: float = 0.32
const SHAKE_PX: float = 9.0
const SHAKE_HZ: float = 22.0
const FLASH_SECONDS: float = 1.6
const SWATCH_SIZE: float = 26.0
const SWATCH_GAP: float = 12.0

## Nombre de la caja para quien la busca (&"level", &"color"...).
var crate_id: StringName = &""
## Primera linea del rotulo: que es.
var title: String = "":
	set(value):
		title = value
		queue_redraw()
## Segunda linea: que vale ahora ("" = sin segunda linea).
var value: String = "":
	set(new_value):
		value = new_value
		queue_redraw()
## Golpes que valieron y golpes que no (pruebas).
var hits: int = 0
var refusals: int = 0

## Muestras de color en vez de la segunda linea (la caja de color): el color y si esta cogido.
var _swatches: PackedColorArray = PackedColorArray()
var _swatch_taken: Array[bool] = []
var _bump_left: float = 0.0
var _shake_left: float = 0.0
var _flash_left: float = 0.0
var _flash_text: String = ""


static func create(p_crate_id: StringName, p_title: String, p_value: String = "") -> LobbyCrate:
	var crate: LobbyCrate = LobbyCrate.new()
	crate.name = "Crate_%s" % p_crate_id
	crate.crate_id = p_crate_id
	crate.title = p_title
	crate.value = p_value
	return crate


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	_bump_left = maxf(_bump_left - delta, 0.0)
	_shake_left = maxf(_shake_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	queue_redraw()
	if not is_animating():
		set_process(false)


func _draw() -> void:
	var offset: Vector2 = Vector2.ZERO
	var squash: Vector2 = Vector2.ONE
	if _bump_left > 0.0:
		var phase: float = sin(PI * (1.0 - _bump_left / BUMP_SECONDS))
		offset.y = -BUMP_HEIGHT * phase
		squash = Vector2(1.0 - 0.06 * phase, 1.0 + 0.08 * phase)
	if _shake_left > 0.0:
		var fade: float = _shake_left / SHAKE_SECONDS
		offset.x = sin((SHAKE_SECONDS - _shake_left) * TAU * SHAKE_HZ) * SHAKE_PX * fade
	draw_set_transform(offset, 0.0, squash)
	var box: Rect2 = Rect2(-SIZE.x * 0.5, -SIZE.y, SIZE.x, SIZE.y)
	draw_rect(box, COLOR_BODY)
	draw_rect(Rect2(box.position, Vector2(SIZE.x, LID_HEIGHT)), COLOR_LID)
	var text_top: float = box.position.y + LID_HEIGHT
	var text_height: float = SIZE.y - LID_HEIGHT
	if _flash_left > 0.0:
		_draw_lines(_flash_text.split("\n"), text_top, text_height, COLOR_REFUSE)
	elif not _swatches.is_empty():
		_draw_line(title, text_top + text_height * 0.3, TITLE_SIZE, COLOR_TEXT)
		_draw_swatches(text_top + text_height * 0.7)
	elif value.is_empty():
		_draw_lines(title.split("\n"), text_top, text_height, COLOR_TEXT)
	else:
		_draw_line(title, text_top + text_height * 0.3, TITLE_SIZE, COLOR_TEXT)
		_draw_line(value, text_top + text_height * 0.7, VALUE_SIZE, COLOR_VALUE)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Rectangulo de la caja en el mundo.
func get_rect() -> Rect2:
	return Rect2(global_position + Vector2(-SIZE.x * 0.5, -SIZE.y), SIZE)


## Verdadero si una capsula (la de un hitbox: centro, direccion de su eje, largo total y medio
## grosor) toca la caja.
func touches_capsule(center: Vector2, direction: Vector2, reach: float, radius: float) -> bool:
	var half_core: float = maxf(reach * 0.5 - radius, 0.0)
	var from: Vector2 = center - direction * half_core
	var to: Vector2 = center + direction * half_core
	return segment_rect_distance(from, to, get_rect()) <= radius


## Distancia (px) de un segmento a un rectangulo; 0 si se tocan.
static func segment_rect_distance(from: Vector2, to: Vector2, rect: Rect2) -> float:
	if rect.has_point(from) or rect.has_point(to):
		return 0.0
	var corners: PackedVector2Array = PackedVector2Array(
		[
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
		]
	)
	var nearest: float = minf(Level.get_point_gap(from, rect), Level.get_point_gap(to, rect))
	for index: int in corners.size():
		var corner: Vector2 = corners[index]
		var next: Vector2 = corners[(index + 1) % corners.size()]
		if Geometry2D.segment_intersects_segment(from, to, corner, next) != null:
			return 0.0
		var on_segment: Vector2 = Geometry2D.get_closest_point_to_segment(corner, from, to)
		nearest = minf(nearest, on_segment.distance_to(corner))
	return nearest


## El golpe valio: un bote corto.
func bump() -> void:
	hits += 1
	_bump_left = BUMP_SECONDS
	_wake()


## El golpe no valio: tiembla y dice por que durante un momento.
func refuse(text: String) -> void:
	refusals += 1
	_shake_left = SHAKE_SECONDS
	flash(text)


## Ensena `text` un momento en vez del rotulo (lineas separadas por saltos de linea).
func flash(text: String) -> void:
	_flash_text = text
	_flash_left = FLASH_SECONDS
	_wake()


## Muestras de color que se ven en vez de la segunda linea: cada color y si lo tiene alguien.
func set_swatches(colors: PackedColorArray, taken: Array[bool]) -> void:
	_swatches = colors
	_swatch_taken = taken
	queue_redraw()


## Lo que dice ahora la caja, en una linea (pruebas): el aviso si lo hay, o su rotulo.
func get_shown_text() -> String:
	if _flash_left > 0.0:
		return _flash_text.replace("\n", " ")
	return title.replace("\n", " ") if value.is_empty() else "%s %s" % [title, value]


func is_animating() -> bool:
	return _bump_left > 0.0 or _shake_left > 0.0 or _flash_left > 0.0


func is_bumping() -> bool:
	return _bump_left > 0.0


func is_shaking() -> bool:
	return _shake_left > 0.0


func _wake() -> void:
	set_process(true)
	queue_redraw()


## Varias lineas repartidas en una franja de alto `height` que empieza en `top`.
func _draw_lines(lines: PackedStringArray, top: float, height: float, color: Color) -> void:
	var count: int = maxi(lines.size(), 1)
	for index: int in lines.size():
		var center_y: float = top + height * (float(index) + 0.5) / count
		_draw_line(lines[index], center_y, TITLE_SIZE if count < 3 else VALUE_SIZE, color)


## Una linea centrada en la caja, a la altura `center_y`, encogida si no cabe a lo ancho.
func _draw_line(text: String, center_y: float, font_size: int, color: Color) -> void:
	var font: Font = UiTheme.get_title_font()
	var shown: String = text.to_upper()
	var room: float = SIZE.x - 2.0 * TEXT_MARGIN
	var size: int = fit_font_size(font, shown, font_size, room)
	var width: float = font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	var baseline: float = center_y + (font.get_ascent(size) - font.get_descent(size)) * 0.5
	draw_string(
		font,
		Vector2(-width * 0.5, baseline),
		shown,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		size,
		color,
	)


func _draw_swatches(center_y: float) -> void:
	var count: int = _swatches.size()
	var total: float = count * SWATCH_SIZE + (count - 1) * SWATCH_GAP
	for index: int in count:
		var left: float = -total * 0.5 + index * (SWATCH_SIZE + SWATCH_GAP)
		var box: Rect2 = Rect2(left, center_y - SWATCH_SIZE * 0.5, SWATCH_SIZE, SWATCH_SIZE)
		var taken: bool = index < _swatch_taken.size() and _swatch_taken[index]
		if taken:
			# Cogido: solo el contorno, apagado.
			draw_rect(box, Color(_swatches[index], 0.5), false, 3.0)
		else:
			draw_rect(box, _swatches[index].darkened(0.25))


## Mayor tamano de letra, hasta `wanted`, con el que `text` cabe en `max_width` px.
static func fit_font_size(font: Font, text: String, wanted: int, max_width: float) -> int:
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, wanted).x
	if width <= max_width or width <= 0.0:
		return wanted
	return maxi(floori(wanted * max_width / width), 8)
