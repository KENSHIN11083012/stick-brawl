class_name MechKeg
extends Resource
## Datos de un barril explosivo (MechBarrel): cuanto tarda en explotar y como es su explosion. Es el
## recurso `params` de su HazardAnchor. La explosion se cuenta igual que la de un cohete (Explosion):
## dano y knockback enteros hasta `blast_inner_radius` y bajando en linea recta hasta el borde.
## Todos los numeros son a ojo, por afinar jugando (docs/TUNING.md, "Barriles explosivos").

const MAX_FUSE_MS: int = 10000
const MAX_RADIUS: float = 600.0

## Lo que tarda en explotar desde que recibe un golpe, una bala o una explosion lejana (ms).
@export var fuse_ms: int = 1200
## Lo que tarda si lo enciende la explosion de otro barril (ms): las cadenas van deprisa.
@export var chain_fuse_ms: int = 250
## Radio de la explosion y hasta donde hace el dano entero (px, desde el centro del barril).
@export var blast_radius: float = 170.0
@export var blast_inner_radius: float = 56.0
## Dano (puntos de %) en el centro y en el borde.
@export var center_damage: float = 25.0
@export var edge_damage: float = 8.0
## Knockback en el centro (como el de un ataque: base y crecimiento) y la parte que queda en el borde.
@export var base_knockback: float = 80.0
@export var knockback_growth: float = 115.0
@export var edge_knockback_scale: float = 0.45
## Lo que levanta: se suma hacia arriba a la direccion de salida.
@export var lift: float = 0.45


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if fuse_ms < 0 or fuse_ms > MAX_FUSE_MS or chain_fuse_ms < 0 or chain_fuse_ms > MAX_FUSE_MS:
		problems.append("fuse_ms y chain_fuse_ms: de 0 a %d" % MAX_FUSE_MS)
	if blast_radius <= 0.0 or blast_radius > MAX_RADIUS:
		problems.append("blast_radius fuera de (0, %d]" % MAX_RADIUS)
	if blast_inner_radius < 0.0 or blast_inner_radius > blast_radius:
		problems.append("blast_inner_radius fuera de [0, blast_radius]")
	if center_damage <= 0.0 or edge_damage < 0.0 or edge_damage > center_damage:
		problems.append("danos: center_damage > 0 y 0 <= edge_damage <= center_damage")
	if center_damage > 99.0:
		problems.append("center_damage por encima de 99")
	if base_knockback < 0.0 or knockback_growth < 0.0:
		problems.append("knockback negativo")
	if edge_knockback_scale < 0.0 or edge_knockback_scale > 1.0:
		problems.append("edge_knockback_scale fuera de [0, 1]")
	if lift < 0.0 or lift > 2.0:
		problems.append("lift fuera de [0, 2]")
	return problems


## Los numeros de su explosion, como los usa Explosion.
func make_shape() -> Explosion.Shape:
	var shape: Explosion.Shape = Explosion.Shape.new()
	shape.radius = blast_radius
	shape.inner_radius = blast_inner_radius
	shape.center_damage = center_damage
	shape.edge_damage = edge_damage
	shape.base_knockback = base_knockback
	shape.knockback_growth = knockback_growth
	shape.edge_knockback_scale = edge_knockback_scale
	shape.lift = lift
	return shape
