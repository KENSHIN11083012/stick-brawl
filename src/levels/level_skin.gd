class_name LevelSkin
extends RefCounted
## Como se pinta la geometria de un nivel: el "aspecto", separado del trazado. Level le pide que
## dibuje cada pieza (un rectangulo solido o una plataforma atravesable) y no sabe nada mas.
##
## Esta clase es el aspecto de hoy, plano y sobrio: los solidos como bloques lisos con una linea
## algo mas clara arriba (donde se pisa) y las atravesables como un liston fino y mas claro. Los
## tres colores los pone quien pinta el fondo (FxRig, con los de BackdropDesign) para que casen.
##
## Para otro aspecto (texturas, bordes, adornos): heredar, redefinir draw_solid y draw_oneway, y
## devolverlo desde LevelTheme.make_skin para el tema que toque. Ni los mapas ni Level cambian.
## Lo que se dibuja no choca: la colision es siempre el rectangulo de la pieza.

## Linea de arriba de un solido y liston de una atravesable (px), y lo poco que se ve del resto del
## rectangulo de una atravesable (lo que choca cuando se esta encima).
const EDGE_HEIGHT: float = 4.0
const ONEWAY_SLAB_HEIGHT: float = 14.0
const ONEWAY_BODY_ALPHA: float = 0.07

var fill_color: Color = Color(0.62, 0.62, 0.68)
var edge_color: Color = Color(0.62, 0.62, 0.68).lightened(0.3)
var oneway_color: Color = Color(0.42, 0.55, 0.72)


## Colores base: relleno y borde de los solidos y color de las atravesables.
func set_colors(fill: Color, edge: Color, oneway: Color) -> void:
	fill_color = fill
	edge_color = edge
	oneway_color = oneway


## Dibuja un solido en `rect` (coordenadas de `canvas`).
func draw_solid(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, fill_color)
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, EDGE_HEIGHT)), edge_color)


## Dibuja una plataforma atravesable en `rect`: lo que se ve es el liston de arriba; el resto del
## rectangulo casi no se ve, para que quede claro que se cruza.
func draw_oneway(canvas: CanvasItem, rect: Rect2) -> void:
	canvas.draw_rect(rect, Color(oneway_color, ONEWAY_BODY_ALPHA))
	canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, ONEWAY_SLAB_HEIGHT)), oneway_color)


## Numero propio de cada pieza, sacado de su posicion: el mismo mapa da siempre las mismas juntas.
static func key_of(rect: Rect2) -> int:
	return roundi(rect.position.x) * 92821 + roundi(rect.position.y) * 68917


## Valor entre 0 y 1 que depende solo de `a` y `b` (un hash entero): sin estado y sin azar. Lo usan
## los aspectos de cada tema para repartir juntas, vetas y remaches.
static func noise(a: int, b: int) -> float:
	var value: int = (a * 73856093) ^ (b * 19349663)
	value = (value ^ (value >> 13)) * 1274126177
	value = value ^ (value >> 16)
	return float(value & 0xFFFF) / 65535.0
