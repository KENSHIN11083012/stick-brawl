class_name Jump
extends RefCounted
## Decide que hacer con el boton de salto en cada tick: saltar desde el suelo, saltar en el aire,
## dejarse caer de una plataforma atravesable o nada. Solo decide; quien aplica la velocidad es Stickman.
##
## - Coyote: se puede saltar "desde el suelo" hasta `coyote_ticks` despues de dejar un borde.
## - Buffer: una pulsacion sigue valiendo `jump_buffer_ticks`; si se aterriza dentro de ese margen, salta.
## - Salto aereo: `air_jumps` por vuelo, solo en el tick de la pulsacion; se recargan al tocar suelo.
## - Bajar: abajo + salto sobre una plataforma atravesable la suelta en vez de saltar.

enum Action {
	NONE,
	GROUND_JUMP,
	AIR_JUMP,
	DROP,
}

## Ticks tras un salto en los que se ignora el suelo: la cadera tarda 2-3 ticks en separarse lo bastante
## para que la deteccion de suelo se apague, y sin esto el salto se podria repetir al instante.
const LIFTOFF_LOCKOUT_TICKS: int = 8
const DROP_STICK_THRESHOLD: float = 0.5
const FAR_FROM_GROUND: int = 1 << 20

var _ticks_since_grounded: int = FAR_FROM_GROUND
var _buffer_ticks: int = 0
var _air_jumps_left: int = 0
var _lockout_ticks: int = 0


func update(config: StickmanConfig, input: PlayerInput, grounded: bool, on_oneway: bool) -> Action:
	if _lockout_ticks > 0:
		_lockout_ticks -= 1
		grounded = false
	if grounded:
		_ticks_since_grounded = 0
		_air_jumps_left = config.air_jumps
	elif _ticks_since_grounded < FAR_FROM_GROUND:
		_ticks_since_grounded += 1

	var pressed_now: bool = input.just_pressed(&"jump")
	if pressed_now:
		_buffer_ticks = config.jump_buffer_ticks
	elif _buffer_ticks > 0:
		_buffer_ticks -= 1
	if not pressed_now and _buffer_ticks <= 0:
		return Action.NONE

	if _ticks_since_grounded <= config.coyote_ticks:
		_buffer_ticks = 0
		# Lo que venga despues ya no cuenta como "desde el suelo".
		_ticks_since_grounded = FAR_FROM_GROUND
		_lockout_ticks = LIFTOFF_LOCKOUT_TICKS
		if grounded and on_oneway and input.move.y > DROP_STICK_THRESHOLD:
			return Action.DROP
		return Action.GROUND_JUMP

	if pressed_now and _air_jumps_left > 0:
		_air_jumps_left -= 1
		_buffer_ticks = 0
		return Action.AIR_JUMP
	return Action.NONE


func get_air_jumps_left() -> int:
	return _air_jumps_left
