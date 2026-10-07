class_name PlayerInput
extends RefCounted
## Entrada de un jugador en el tick de fisica actual. Es lo UNICO que lee el Stickman:
## nadie fuera de src/input/ consulta el teclado o el mando directamente.
##
## Ciclo por tick: un InputProvider escribe (poll) -> el juego lee -> end_tick().
## Los titeres remotos no tienen PlayerInput: se mueven por snapshots.

const BUTTONS: Array[StringName] = [&"jump", &"attack", &"block", &"ability", &"throw"]

## Jugador al que pertenece (0-3), o -1 si aun no esta asignado.
var player_id: int = -1
## Direccion de movimiento, cada componente en [-1, 1]. Y positiva = abajo.
var move: Vector2 = Vector2.ZERO
## Direccion de apuntado. ZERO = usar hacia donde mira el personaje.
var aim: Vector2 = Vector2.ZERO

var _held: int = 0
var _previous: int = 0


func set_held(button: StringName, held: bool) -> void:
	var bit: int = _bit(button)
	if held:
		_held |= bit
	else:
		_held &= ~bit


func is_held(button: StringName) -> bool:
	return (_held & _bit(button)) != 0


## Verdadero solo en el tick en que el boton pasa de suelto a pulsado.
func just_pressed(button: StringName) -> bool:
	var bit: int = _bit(button)
	return (_held & bit) != 0 and (_previous & bit) == 0


## Verdadero solo en el tick en que el boton pasa de pulsado a suelto.
func just_released(button: StringName) -> bool:
	var bit: int = _bit(button)
	return (_held & bit) == 0 and (_previous & bit) != 0


## Cierra el tick: lo que estaba pulsado deja de ser "recien pulsado".
func end_tick() -> void:
	_previous = _held


## Anula toda la entrada sin generar eventos de "recien soltado" (hitstun, fin de partida).
func clear() -> void:
	move = Vector2.ZERO
	aim = Vector2.ZERO
	_held = 0
	_previous = 0


## Los botones pulsados en un byte, en el orden de BUTTONS (volcados y guiones de test).
func to_bits() -> int:
	return _held


func set_bits(bits: int) -> void:
	_held = bits & ((1 << BUTTONS.size()) - 1)


func _bit(button: StringName) -> int:
	var index: int = BUTTONS.find(button)
	if index < 0:
		push_error("PlayerInput: boton desconocido '%s'" % button)
		return 0
	return 1 << index
