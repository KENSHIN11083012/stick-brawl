class_name MechLink
extends Resource
## Datos de las cadenas (Castillo y Lava): de una plataforma colgada (MechHang) y de una cadena suelta
## (MechChain). Es el recurso `params` de su HazardAnchor. Cada cadena aguanta `toughness` puntos de
## dano; las balas la atraviesan pero le quitan aguante, y las explosiones y los golpes fuertes
## tambien. Todos los numeros son a ojo, por afinar jugando (docs/TUNING.md, "Cadenas").

const MAX_CHAIN_LENGTH: float = 1200.0

## (Plataforma) Cuantas cadenas la sostienen: 1 (en el centro) o 2 (cerca de cada punta). Cae
## cuando se rompen todas.
@export var chains: int = 2
## (Plataforma) Largo de las cadenas, de la parte de arriba de la plataforma a donde cuelgan (px).
@export var chain_length: float = 260.0
## (Plataforma) Atravesable desde abajo (como casi todas las plataformas del juego) o solida.
@export var oneway: bool = true
## Aguante de cada cadena (con los de por defecto: dos balas de pistola, un golpe fuerte o un cohete
## cerca).
@export var toughness: int = 12
## Un golpe cuerpo a cuerpo solo cuenta si su ataque hace al menos este dano (el jab no).
@export var min_strike_damage: float = 8.0
## Lo que quita una explosion por cada punto de su dano en el centro, segun lo cerca que este.
@export var blast_factor: float = 2.0
## (Plataforma) Cuanto se balancea de lado (px) cuando alguien cae encima, y lo que tarda en pararse
## (ms). 0 = no se balancea.
@export var sway_px: float = 8.0
@export var sway_ms: int = 1800


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if chains < 1 or chains > 2:
		problems.append("chains debe ser 1 o 2")
	if chain_length < 0.0 or chain_length > MAX_CHAIN_LENGTH:
		problems.append("chain_length fuera de [0, %d]" % MAX_CHAIN_LENGTH)
	if toughness < 1 or toughness > MechProp.MAX_TOUGHNESS:
		problems.append("toughness fuera de [1, %d]" % MechProp.MAX_TOUGHNESS)
	if min_strike_damage < 0.0 or blast_factor < 0.0 or blast_factor > 20.0:
		problems.append("min_strike_damage o blast_factor fuera de rango")
	if sway_px < 0.0 or sway_px > 40.0 or sway_ms < 0 or sway_ms > 10000:
		problems.append("sway_px (0-40) o sway_ms (0-10000) fuera de rango")
	return problems
