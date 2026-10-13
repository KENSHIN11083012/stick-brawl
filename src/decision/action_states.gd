class_name ActionStates
extends RefCounted
## Lo que hace un jugador en un tick, reducido a un estado de la cadena de Markov de sus acciones.
## Solo usa lo que CUALQUIER proceso ve de CUALQUIER jugador, sea suyo (Stickman) o de otro PC
## (StickmanPuppet, con las marcas del snapshot): en el suelo, aturdido, atacando, escudo, y lo que
## se desplaza su centro. Nada de esto viaja de mas: ya iba en los snapshots.
##
## Estados (Action), por orden de prioridad cuando coinciden varios:
##   STUNNED   aturdido o lanzado por un golpe (marca HITSTUN): no decide el
##   SHIELD    con el escudo a la vista (marca BLOCKING)
##   ATTACK    en un ataque, de la preparacion a la recuperacion (marca ATTACKING)
##   AIR       en el aire (sin la marca GROUNDED): saltando o cayendo
##   MOVE      en el suelo y desplazandose a mas de MOVE_SPEED
##   IDLE      en el suelo y quieto
## Para el juego de suma cero (GameReport) los seis se agrupan en tres estrategias (Strategy):
## ATTACK, SHIELD y WAIT (todo lo demas).

enum Action {
	IDLE,
	MOVE,
	AIR,
	ATTACK,
	SHIELD,
	STUNNED,
}

enum Strategy {
	ATTACK,
	SHIELD,
	WAIT,
}

const COUNT: int = 6
const NAMES: PackedStringArray = ["quieto", "mover", "aire", "atacar", "cubrir", "aturdido"]
## Para las cabeceras de las tablas.
const SHORT_NAMES: PackedStringArray = ["QUI", "MOV", "AIR", "ATA", "CUB", "ATU"]
const STRATEGY_COUNT: int = 3
const STRATEGY_NAMES: PackedStringArray = ["atacar", "cubrirse", "esperar"]
const STRATEGY_SHORT_NAMES: PackedStringArray = ["ATA", "CUB", "ESP"]
## Velocidad horizontal (px/s) a partir de la que un jugador en el suelo "se mueve". Correr son
## unos 420 px/s; por debajo de esto es el vaiven de estar de pie.
const MOVE_SPEED: float = 60.0
const NO_ACTION: int = -1


## El estado que corresponde a esas observaciones.
static func classify(
	grounded: bool,
	attacking: bool,
	shielding: bool,
	stunned: bool,
	speed_x: float,
) -> Action:
	if stunned:
		return Action.STUNNED
	if shielding:
		return Action.SHIELD
	if attacking:
		return Action.ATTACK
	if not grounded:
		return Action.AIR
	if absf(speed_x) > MOVE_SPEED:
		return Action.MOVE
	return Action.IDLE


## El estado de un jugador que esta en el nivel (su Stickman o su titere), con `speed_x` medida por
## quien llama (px/s, del desplazamiento de su centro). NO_ACTION si el nodo no es un jugador.
static func observe(node: Node2D, speed_x: float) -> int:
	var stickman: Stickman = node as Stickman
	if stickman != null:
		return classify(
			stickman.is_grounded(),
			stickman.is_attacking(),
			stickman.is_shielding(),
			stickman.is_stunned(),
			speed_x,
		)
	var copy: StickmanPuppet = node as StickmanPuppet
	if copy != null:
		return classify(
			copy.has_flag(RagdollCodec.Flag.GROUNDED),
			copy.has_flag(RagdollCodec.Flag.ATTACKING),
			copy.is_shielding(),
			copy.is_stunned(),
			speed_x,
		)
	return NO_ACTION


## La estrategia del juego de suma cero a la que pertenece una accion.
static func to_strategy(action: int) -> Strategy:
	if action == Action.ATTACK:
		return Strategy.ATTACK
	if action == Action.SHIELD:
		return Strategy.SHIELD
	return Strategy.WAIT
