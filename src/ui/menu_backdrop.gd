class_name MenuBackdrop
extends Control
## Fondo de las pantallas que no tienen juego detras (menu principal, lobby): la misma vineta azul
## marino de los niveles (BackdropDesign), estirada a la pantalla. Sin desenfoque ni nada que se
## mueva. No recibe el raton.

## Fondo que se usa: el del primer nivel, el gris azulado.
const DESIGN_ID: int = 0

static var _design: BackdropDesign = null


func _init() -> void:
	name = "Background"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var layer: BackdropDesign.Layer = get_design().vignette
	# La vineta va en coordenadas normalizadas: de -1 a 1 son los bordes.
	draw_set_transform(size * 0.5, 0.0, size * 0.5)
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		layer.indices,
		layer.points,
		layer.colors,
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## El fondo de los menus (siempre el mismo).
static func get_design() -> BackdropDesign:
	if _design == null:
		_design = BackdropDesign.build(DESIGN_ID)
	return _design


## El color mas claro del fondo (el del centro de la vineta): el peor caso para leer un texto claro.
static func get_lightest_color() -> Color:
	return get_design().center_color
