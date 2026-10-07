class_name KeyboardInputProvider
extends InputProvider
## Un jugador de teclado, leido por tecla fisica (no depende de la distribucion del teclado ni del
## InputMap). Hay dos disposiciones, para dos jugadores en el mismo teclado:
##   KB1  A/D/W/S mover, W o Espacio saltar, F atacar, G bloquear, H habilidad, T lanzar
##   KB2  flechas mover, flecha arriba o Ctrl saltar, numerico 1 atacar, 2 bloquear, 3 habilidad,
##        numerico 0 lanzar
## Las teclas no se reconocen por el `device` del evento (en Godot 4.7 todo el teclado es el
## dispositivo 16): cada disposicion se queda con las suyas.

enum Layout {
	KB1,
	KB2,
}

## Mover: izquierda, derecha, arriba, abajo.
const KB1_MOVE_KEYS: Array[Key] = [KEY_A, KEY_D, KEY_W, KEY_S]
const KB2_MOVE_KEYS: Array[Key] = [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]
## Boton -> teclas que lo activan. Saltar tambien con "arriba", como en Stick Fight.
const KB1_BUTTON_KEYS: Dictionary[StringName, Array] = {
	&"jump": [KEY_W, KEY_SPACE],
	&"attack": [KEY_F],
	&"block": [KEY_G],
	&"ability": [KEY_H],
	&"throw": [KEY_T],
}
## KEY_CTRL vale para los dos Ctrl: el estado del teclado no distingue izquierdo de derecho, y KB1
## no usa ninguno.
const KB2_BUTTON_KEYS: Dictionary[StringName, Array] = {
	&"jump": [KEY_UP, KEY_CTRL],
	&"attack": [KEY_KP_1],
	&"block": [KEY_KP_2],
	&"ability": [KEY_KP_3],
	&"throw": [KEY_KP_0],
}

var layout: Layout = Layout.KB1

var _move_keys: Array[Key] = KB1_MOVE_KEYS
var _button_keys: Dictionary[StringName, Array] = KB1_BUTTON_KEYS
var _latches: Dictionary[StringName, ButtonLatch] = { }


func _init(p_layout: Layout = Layout.KB1) -> void:
	layout = p_layout
	if layout == Layout.KB2:
		_move_keys = KB2_MOVE_KEYS
		_button_keys = KB2_BUTTON_KEYS
	for button: StringName in _button_keys:
		_latches[button] = ButtonLatch.new()


func poll(into: PlayerInput, _tick: int) -> void:
	var direction: Vector2 = Vector2(
		_axis(_move_keys[0], _move_keys[1]),
		_axis(_move_keys[2], _move_keys[3]),
	)
	into.move = direction
	# Sin stick derecho, se apunta hacia la ultima direccion de movimiento.
	if direction != Vector2.ZERO:
		into.aim = direction.normalized()
	for button: StringName in _button_keys:
		into.set_held(button, _latches[button].sample(_is_down(button)))


func handle_event(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or key_event.echo:
		return
	for button: StringName in _button_keys:
		if not _button_keys[button].has(key_event.physical_keycode):
			continue
		if key_event.pressed:
			_latches[button].note(true)
		elif not _is_down(button):
			# Soltar una tecla no suelta el boton si otra de sus teclas sigue pulsada.
			_latches[button].note(false)


func reset() -> void:
	for button: StringName in _button_keys:
		_latches[button].reset(_is_down(button))


func _is_down(button: StringName) -> bool:
	for key: Key in _button_keys[button]:
		if Input.is_physical_key_pressed(key):
			return true
	return false


func _axis(negative: Key, positive: Key) -> float:
	var value: float = 0.0
	if Input.is_physical_key_pressed(negative):
		value -= 1.0
	if Input.is_physical_key_pressed(positive):
		value += 1.0
	return value
