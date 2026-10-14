class_name MechBelt
extends Resource
## Datos de una cinta transportadora (MechConveyor): a que velocidad arrastra y si es atravesable.
## Es el recurso `params` de su HazardAnchor.

## Velocidad (px/s) a la que arrastra lo que tiene encima; positiva = hacia la derecha.
@export var speed: float = 140.0
## Atravesable (se sube saltando a traves) o solida.
@export var oneway: bool = true


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if is_zero_approx(speed):
		problems.append("una cinta con velocidad 0 no arrastra")
	if absf(speed) > MechConveyor.MAX_SPEED:
		problems.append("velocidad por encima de %d px/s" % MechConveyor.MAX_SPEED)
	return problems
