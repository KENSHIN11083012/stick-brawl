class_name UiButtonBox
extends StyleBox
## Caja con la que el tema (UiTheme) pinta botones y filas: un rectangulo liso, sin esquinas
## redondeadas, con borde opcional y, si se quiere, una flecha a su izquierda que senala la entrada
## elegida. `grow` hace que el dibujo salga por fuera del control: la entrada elegida se ve mas
## grande sin que cambie su tamano ni se muevan sus vecinas.
##
## Solo dibuja: el tamano minimo sale de los margenes de contenido (content_margin_*), como en
## cualquier StyleBox.

## Ancho de la flecha, en veces su altura.
const MARKER_ASPECT: float = 0.8

## Relleno (alpha 0 = sin relleno).
var fill: Color = Color.WHITE
## Borde por dentro del rectangulo dibujado (ancho 0 = sin borde).
var border: Color = Color(0.0, 0.0, 0.0, 0.0)
var border_width: float = 0.0
## Cuanto sale el dibujo por fuera del control, a cada lado (x) y arriba y abajo (y).
var grow: Vector2 = Vector2.ZERO
## Flecha a la izquierda, apuntando a la caja (alpha 0 = sin flecha): su color, su altura y lo que
## la separa de la caja.
var marker: Color = Color(0.0, 0.0, 0.0, 0.0)
var marker_size: float = 30.0
var marker_gap: float = 12.0


## Rectangulo que se pinta para un control que ocupa `rect` (sin la flecha).
func get_box(rect: Rect2) -> Rect2:
	return rect.grow_individual(grow.x, grow.y, grow.x, grow.y)


## Los tres vertices de la flecha para un control que ocupa `rect`; vacio si no hay flecha.
func get_marker_points(rect: Rect2) -> PackedVector2Array:
	if marker.a <= 0.0 or marker_size <= 0.0:
		return PackedVector2Array()
	var box: Rect2 = get_box(rect)
	var tip: Vector2 = Vector2(box.position.x - marker_gap, box.get_center().y)
	var back: float = tip.x - marker_size * MARKER_ASPECT
	return PackedVector2Array(
		[Vector2(back, tip.y - marker_size * 0.5), tip, Vector2(back, tip.y + marker_size * 0.5)]
	)


## Todo lo que se pinta para un control que ocupa `rect`: la caja y la flecha.
func get_painted_rect(rect: Rect2) -> Rect2:
	var box: Rect2 = get_box(rect)
	var points: PackedVector2Array = get_marker_points(rect)
	if not points.is_empty():
		box = box.expand(points[0]).expand(points[2])
	return box


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var box: Rect2 = get_box(rect)
	if fill.a > 0.0:
		RenderingServer.canvas_item_add_rect(to_canvas_item, box, fill)
	if border.a > 0.0 and border_width > 0.0:
		var width: float = minf(border_width, minf(box.size.x, box.size.y) * 0.5)
		var inner_height: float = box.size.y - 2.0 * width
		var sides: Array[Rect2] = [
			Rect2(box.position, Vector2(box.size.x, width)),
			Rect2(Vector2(box.position.x, box.end.y - width), Vector2(box.size.x, width)),
			Rect2(box.position + Vector2(0.0, width), Vector2(width, inner_height)),
			Rect2(Vector2(box.end.x - width, box.position.y + width), Vector2(width, inner_height)),
		]
		for side: Rect2 in sides:
			RenderingServer.canvas_item_add_rect(to_canvas_item, side, border)
	var points: PackedVector2Array = get_marker_points(rect)
	if not points.is_empty():
		RenderingServer.canvas_item_add_polygon(to_canvas_item, points, PackedColorArray([marker]))


func _get_draw_rect(rect: Rect2) -> Rect2:
	return get_painted_rect(rect)
