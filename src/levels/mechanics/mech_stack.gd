class_name MechStack
extends Resource
## Datos de una pieza de cajas fisicas (MechBoxes): de que tamano es cada caja y como responde a los
## golpes. Es el recurso `params` de su HazardAnchor. El rectangulo de la pieza se llena de cajas de
## `box_size`, en filas desde abajo (una columna de 64 x 384 con cajas de 64 x 64 es una pila de 6);
## sin `box_size` (cero), el rectangulo entero es una sola caja (una caja larga, una grande).
## Todos los numeros son a ojo, por afinar jugando (docs/TUNING.md, "Cajas fisicas").

## Lo mas pequena y lo mas grande que puede ser una caja (px por lado).
const MIN_SIDE: float = 32.0
const MAX_SIDE: float = 640.0
## Lo mas que puede empujar un golpe o una explosion (px/s): por encima, una caja atraviesa el mundo.
const MAX_PUSH_SPEED: float = 2000.0
## Lo mas que puede dar cada punto de dano de un golpe o una bala (px/s).
const MAX_SPEED_PER_DAMAGE: float = 100.0

## Ancho y alto de cada caja (px). Cero = una sola caja del tamano del rectangulo.
@export var box_size: Vector2 = Vector2.ZERO
## Peso relativo por area: una caja de 64 x 64 con densidad 1 pesa BoxAuthority.BASE_MASS. Solo
## cuenta entre cajas (una pesada aplasta a una ligera); los golpes dan velocidad, no fuerza.
@export var density: float = 1.0
## Rozamiento y rebote entre cajas y con el suelo. Con mas rozamiento, una caja golpeada en medio
## de una torre arrastra a las de encima en vez de salirse.
@export var friction: float = 0.5
@export var bounce: float = 0.0
## Velocidad (px/s) que da cada punto de dano de un golpe cuerpo a cuerpo a la caja que toca (el
## golpe fuerte, 13 puntos: 910 px/s; el jab, 5: 350), en la direccion del golpe.
@export var hit_speed: float = 70.0
## Velocidad (px/s) que da cada punto de dano de una bala a la caja en la que acaba.
@export var bullet_speed: float = 12.0
## Velocidad (px/s) que da una explosion a una caja con el centro encima; baja en linea recta hasta
## cero en el borde de su radio. Sale alejandose del centro y algo hacia arriba.
@export var blast_speed: float = 900.0


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if box_size != Vector2.ZERO:
		if box_size.x < MIN_SIDE or box_size.y < MIN_SIDE:
			problems.append("box_size por debajo de %d px" % MIN_SIDE)
		if box_size.x > MAX_SIDE or box_size.y > MAX_SIDE:
			problems.append("box_size por encima de %d px" % MAX_SIDE)
	if density <= 0.0 or density > 20.0:
		problems.append("density fuera de (0, 20]")
	if friction < 0.0 or friction > 2.0:
		problems.append("friction fuera de [0, 2]")
	if bounce < 0.0 or bounce > 1.0:
		problems.append("bounce fuera de [0, 1]")
	for value: float in [hit_speed, bullet_speed]:
		if value < 0.0 or value > MAX_SPEED_PER_DAMAGE:
			problems.append(
				"hit_speed y bullet_speed: de 0 a %d px/s por punto" % MAX_SPEED_PER_DAMAGE
			)
			break
	if blast_speed < 0.0 or blast_speed > MAX_PUSH_SPEED:
		problems.append("blast_speed fuera de [0, %d]" % MAX_PUSH_SPEED)
	return problems


## Las cajas (rectangulos globales) que llenan `zone`: en filas desde abajo y, en cada fila, de
## izquierda a derecha. Lo que no cabe entero se queda fuera.
func split(zone: Rect2) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	var size: Vector2 = zone.size if box_size == Vector2.ZERO else box_size
	var columns: int = maxi(floori(zone.size.x / size.x + 0.001), 1)
	var rows: int = maxi(floori(zone.size.y / size.y + 0.001), 1)
	for row: int in rows:
		for column: int in columns:
			var corner: Vector2 = Vector2(
				zone.position.x + column * size.x,
				zone.end.y - (row + 1) * size.y,
			)
			boxes.append(Rect2(corner, size))
	return boxes
