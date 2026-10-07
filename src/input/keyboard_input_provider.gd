class_name KeyboardInputProvider
extends InputProvider
## Teclado del jugador 1, leido por tecla fisica (no depende de la distribucion del teclado ni del InputMap).
## El enrutado por dispositivo y el segundo teclado llegan con InputRouter (sub-fase 3a).

const KEY_LEFT_MOVE: Key = KEY_A
const KEY_RIGHT_MOVE: Key = KEY_D
const KEY_UP_MOVE: Key = KEY_W
const KEY_DOWN_MOVE: Key = KEY_S
## Boton -> teclas que lo activan. Saltar tambien con W, como en Stick Fight.
const BUTTON_KEYS: Dictionary[StringName, Array] = {
	&"jump": [KEY_W, KEY_SPACE],
	&"attack": [KEY_F],
	&"block": [KEY_G],
	&"ability": [KEY_H],
	&"throw": [KEY_T],
}


func poll(into: PlayerInput, _tick: int) -> void:
	var direction: Vector2 = Vector2(
		_axis(KEY_LEFT_MOVE, KEY_RIGHT_MOVE),
		_axis(KEY_UP_MOVE, KEY_DOWN_MOVE),
	)
	into.move = direction
	# Sin stick derecho, se apunta hacia la ultima direccion de movimiento.
	if direction != Vector2.ZERO:
		into.aim = direction.normalized()
	for button: StringName in BUTTON_KEYS:
		var held: bool = false
		for key: Key in BUTTON_KEYS[button]:
			held = held or Input.is_physical_key_pressed(key)
		into.set_held(button, held)


func _axis(negative: Key, positive: Key) -> float:
	var value: float = 0.0
	if Input.is_physical_key_pressed(negative):
		value -= 1.0
	if Input.is_physical_key_pressed(positive):
		value += 1.0
	return value
