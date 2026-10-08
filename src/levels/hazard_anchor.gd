class_name HazardAnchor
extends Marker2D
## Sitio reservado para una trampa del nivel: que tipo es y que rectangulo ocupa, centrado en el nodo.
## Aqui no hay comportamiento: la trampa de verdad (dano, movimiento, colision) la pone su sub-fase
## leyendo estos datos. Level.validate() comprueba que queda a la vista y lejos de las apariciones.

## Tipos de trampa del plan (seccion 5.7). Los numeros se guardan en las escenas: no cambiar el orden.
enum Kind {
	NONE,
	SPIKES,
	LAVA,
	LASER,
	SAW,
	CRATES,
}

const KIND_NAMES: Array[String] = ["ninguna", "pinchos", "lava", "laser", "sierra", "cajas"]
const COLORS: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.85, 0.85, 0.9),
	Color(1.0, 0.45, 0.1),
	Color(1.0, 0.15, 0.3),
	Color(0.95, 0.9, 0.3),
	Color(0.7, 0.5, 0.3),
]

@export var kind: Kind = Kind.NONE
## Ancho y alto (px) de la zona que ocupara la trampa.
@export var size: Vector2 = Vector2(48.0, 48.0)


## Rectangulo global que ocupara la trampa.
func get_rect() -> Rect2:
	return Rect2(global_position - size * 0.5, size)


func get_kind_name() -> String:
	return get_name_of(kind)


static func get_name_of(hazard_kind: int) -> String:
	if hazard_kind < 0 or hazard_kind >= KIND_NAMES.size():
		return "desconocida"
	return KIND_NAMES[hazard_kind]


static func get_color_of(hazard_kind: int) -> Color:
	if hazard_kind < 0 or hazard_kind >= COLORS.size():
		return COLORS[Kind.NONE]
	return COLORS[hazard_kind]
