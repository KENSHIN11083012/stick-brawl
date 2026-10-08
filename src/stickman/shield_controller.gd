class_name ShieldController
extends RefCounted
## Decide, tick a tick, que pasa con el escudo segun el boton de bloquear. Solo decide: lo que
## protege, lo que se dibuja y lo que viaja por red lo ponen Stickman, ShieldView y RagdollCodec con
## lo que esta clase les dice (como AttackController con los ataques).
##
##   DOWN      bajado. Se levanta al PULSAR el boton (no por tenerlo pulsado de antes) si no hay
##             cooldown y no esta bloqueado
##   RAISING   levantandose: ya se ve, aun no protege (`raise_ticks`)
##   UP        protege
## Se baja al soltar el boton, al cumplirse `max_hold_ticks` desde que se pulso, o si su dueno queda
## bloqueado (aturdido). Al bajarse empieza el cooldown (`cooldown_ticks`): hasta que pasa, pulsar
## no hace nada, y la pulsacion no se guarda para despues: hay que volver a pulsar.
## `blocked`: aturdido o atacando. Bloqueado no se levanta; aturdido, ademas, se baja (Stickman no
## deja empezar un ataque con el escudo arriba, asi que "atacando" y "levantado" no coinciden).

enum State {
	DOWN,
	RAISING,
	UP,
}

const BUTTON: StringName = &"block"

var state: State = State.DOWN
## Veces que se ha levantado y veces que se ha bajado (para las pruebas y los avisos).
var raise_count: int = 0
var drop_count: int = 0

var _data: ShieldData = null
## Ticks desde que se pulso el boton que lo levanto.
var _held_ticks: int = 0
var _cooldown_left: int = 0
var _was_held: bool = false


func setup(data: ShieldData) -> void:
	_data = data


## Un tick. `input` puede ser null (nadie controla al stickman).
func update(input: PlayerInput, blocked: bool) -> void:
	var held: bool = input != null and input.is_held(BUTTON)
	var pressed: bool = held and not _was_held
	_was_held = held
	if _cooldown_left > 0:
		_cooldown_left -= 1
	if _data == null:
		return
	if state == State.DOWN:
		if pressed and not blocked and _cooldown_left == 0:
			state = State.RAISING if _data.raise_ticks > 0 else State.UP
			_held_ticks = 0
			raise_count += 1
		return
	_held_ticks += 1
	if blocked or not held or _held_ticks >= _data.max_hold_ticks:
		drop()
	elif state == State.RAISING and _held_ticks >= _data.raise_ticks:
		state = State.UP


## Baja el escudo ya (si estaba levantado) y empieza el cooldown.
func drop() -> void:
	if state == State.DOWN:
		return
	state = State.DOWN
	_held_ticks = 0
	_cooldown_left = _data.cooldown_ticks if _data != null else 0
	drop_count += 1


## Verdadero mientras el escudo se ve: levantandose o levantado.
func is_active() -> bool:
	return state != State.DOWN


## Verdadero mientras el escudo protege.
func is_up() -> bool:
	return state == State.UP


## Ticks que faltan para poder levantarlo otra vez (0 = ya se puede).
func get_cooldown_left() -> int:
	return _cooldown_left


## Ticks desde que se pulso el boton que lo levanto (0 si esta bajado).
func get_held_ticks() -> int:
	return _held_ticks


## Lo que le queda antes de agotarse: 1 recien levantado, 0 al agotarse (o bajado).
func get_time_left_ratio() -> float:
	if state == State.DOWN or _data == null or _data.max_hold_ticks <= 0:
		return 0.0
	return clampf(1.0 - float(_held_ticks) / _data.max_hold_ticks, 0.0, 1.0)
