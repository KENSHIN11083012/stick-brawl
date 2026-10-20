class_name HazardAnchor
extends Marker2D
## Sitio reservado para una trampa del nivel: que tipo es y que rectangulo ocupa, centrado en el nodo.
## Aqui no hay comportamiento: la trampa de verdad (dano, movimiento, colision) la pone su sub-fase
## leyendo estos datos. Level.validate() comprueba que queda a la vista y lejos de las apariciones.

## Tipos de trampa del plan (seccion 5.7) y, desde PLATFORM, las mecanicas de mapa (piezas que se
## mueven, hagan dano o no). Los numeros se guardan en las escenas: no cambiar el orden, solo
## anadir al final.
enum Kind {
	NONE,
	SPIKES,
	LAVA,
	LASER,
	SAW,
	CRATES,
	PLATFORM,
	CONVEYOR,
	GHOST,
	CRUSHER,
	PILLAR,
	SWEEP_LASER,
	PENDULUM,
	BOXES,
	BARREL,
	ICE,
	CHAIN,
	CHAIN_PLATFORM,
	BOSS_DOORKEEPER,
	BOSS_ARMOUR,
	BOSS_JESTER,
	BOSS_THRONE,
}

const KIND_NAMES: Array[String] = [
	"ninguna",
	"pinchos",
	"lava",
	"laser",
	"sierra",
	"cajas",
	"plataforma",
	"cinta",
	"fantasma",
	"paredes",
	"pilar",
	"laser de barrido",
	"pendulo",
	"cajas fisicas",
	"barril",
	"hielo",
	"cadena",
	"plataforma colgada",
	"el Portero",
	"la Armadura Vacia",
	"el Bufon",
	"el Trono",
]
const COLORS: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(0.85, 0.85, 0.9),
	Color(1.0, 0.45, 0.1),
	Color(1.0, 0.15, 0.3),
	Color(0.95, 0.9, 0.3),
	Color(0.7, 0.5, 0.3),
	Color(0.6, 0.7, 0.95),
	Color(0.95, 0.9, 0.3),
	Color(0.9, 0.88, 0.75),
	Color(1.0, 0.3, 0.35),
	Color(0.75, 0.6, 0.5),
	Color(1.0, 0.15, 0.3),
	Color(0.8, 0.82, 0.9),
	Color(0.66, 0.5, 0.31),
	Color(0.7, 0.17, 0.12),
	Color(0.68, 0.86, 0.97),
	Color(0.62, 0.62, 0.68),
	Color(0.5, 0.66, 0.86),
	Color(0.55, 0.56, 0.62),
	Color(0.5, 0.54, 0.6),
	Color(0.5, 0.22, 0.56),
	Color(0.5, 0.36, 0.15),
]

@export var kind: Kind = Kind.NONE
## Ancho y alto (px) de la zona que ocupara la trampa.
@export var size: Vector2 = Vector2(48.0, 48.0)
## Parametros propios de este tipo (recorrido, periodo, fase...): un recurso de datos de
## src/levels/mechanics/ (MechPath para PLATFORM, MechBelt para CONVEYOR, MechBlink para GHOST, MechCrush para
## CRUSHER, MechSink para PILLAR, MechSweep para SWEEP_LASER, MechSwing para PENDULUM, MechStack para
## BOXES, MechKeg para BARREL, MechFrost para ICE, MechLink para
## CHAIN y CHAIN_PLATFORM).
## Sin el, los de por defecto del tipo.
@export var params: Resource = null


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
