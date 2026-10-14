class_name MechFrost
extends Resource
## Datos de un bloque de hielo rompible (MechIce): cuanto aguanta y que le quita cada cosa. Es el
## recurso `params` de su HazardAnchor. Todos los numeros son a ojo, por afinar jugando
## (docs/TUNING.md, "Hielo rompible").

## Aguante del bloque entero, en puntos de dano (con los de por defecto: dos golpes fuertes, cinco
## balas de pistola o una explosion de cohete cerca).
@export var toughness: int = 26
## Un golpe cuerpo a cuerpo solo cuenta si su ataque hace al menos este dano: el jab (5) no rompe el
## hielo; el golpe fuerte (13), la espada (12) y la lanza (8) si.
@export var min_strike_damage: float = 8.0
## Lo que quita cada punto de dano de un golpe y de una bala.
@export var strike_factor: float = 1.0
@export var bullet_factor: float = 1.0
## Lo que quita una explosion por cada punto de su dano en el centro, segun lo cerca que este (una
## explosion de cohete, 16 de dano, con el centro encima: 48).
@export var blast_factor: float = 3.0


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if toughness < 1 or toughness > MechProp.MAX_TOUGHNESS:
		problems.append("toughness fuera de [1, %d]" % MechProp.MAX_TOUGHNESS)
	if min_strike_damage < 0.0:
		problems.append("min_strike_damage negativo")
	for factor: float in [strike_factor, bullet_factor, blast_factor]:
		if factor < 0.0 or factor > 20.0:
			problems.append("strike_factor, bullet_factor y blast_factor: de 0 a 20")
			break
	return problems
