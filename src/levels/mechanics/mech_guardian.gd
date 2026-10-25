class_name MechGuardian
extends Resource
## Numeros de un guardian del trono (piezas `boss_*` del tema Jefes, docs/LORE.md y docs/MAPAS.md): cuanto
## aguanta hasta quedar mareado, cuanto le dura el mareo y el ritmo de su ataque. Cual de los cuatro es lo dice
## el tipo de pieza (boss_doorkeeper, ...). Lo lee MechBoss.
##
##   toughness           aguante (1-255): lo que le quitan los golpes fuertes, las balas y las explosiones
##   stun_ms             lo que dura mareado al quedarse sin aguante; despues vuelve entero
##   min_strike_damage   golpes cuerpo a cuerpo de menos dano no le quitan nada (el jab no lo marea)
##   blast_factor        cuantas veces el dano de una explosion le quita
##   period_ms           cada cuanto repite su ataque (en la fase 1; las siguientes van mas rapido, MechBoss)
##   stage_ms            cada cuanto de la ronda pasa a la fase siguiente (sub-fase P8a): la 2 empieza con la
##                       primera vuelta que arranca a partir de stage_ms y la 3 a partir del doble

@export var toughness: int = 60
@export var stun_ms: int = 3000
@export var min_strike_damage: float = 8.0
@export var blast_factor: float = 2.0
@export var period_ms: int = 4000
@export var stage_ms: int = 40000


## Lista de problemas de los datos; vacia si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if toughness < 1 or toughness > MechProp.MAX_TOUGHNESS:
		problems.append("toughness %d fuera de 1-%d" % [toughness, MechProp.MAX_TOUGHNESS])
	if stun_ms < 500 or stun_ms > 10000:
		problems.append("stun_ms %d fuera de 500-10000" % stun_ms)
	if min_strike_damage < 0.0:
		problems.append("min_strike_damage negativo")
	if blast_factor < 0.0:
		problems.append("blast_factor negativo")
	if period_ms < 1500 or period_ms > 12000:
		problems.append("period_ms %d fuera de 1500-12000" % period_ms)
	if stage_ms < 10000 or stage_ms > 300000:
		problems.append("stage_ms %d fuera de 10000-300000" % stage_ms)
	return problems
