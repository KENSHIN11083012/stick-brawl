class_name KeyboardInputProvider
extends InputProvider
## Un jugador de teclado, leido por tecla fisica (no depende de la distribucion del teclado ni del
## InputMap). Hay dos disposiciones, para dos jugadores en el mismo teclado:
##   KB1  A/D/W/S mover, W o Espacio saltar, clic izquierdo atacar, clic derecho bloquear, F lanzar,
##        Q habilidad. Apunta con el raton (lo resuelve InputRouter, que sabe donde esta el jugador).
##   KB2  flechas mover, flecha arriba o Ctrl saltar, C atacar, V bloquear, B lanzar, N habilidad
## Sin raton (KB2, o KB1 hasta que el raton se mueve por primera vez) se apunta hacia la ultima
## direccion de movimiento.
## Las teclas no se reconocen por el `device` del evento (en Godot 4.7 todo el teclado es el
## dispositivo 16): cada disposicion se queda con las suyas. Los botones del raton son solo de KB1.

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
	&"attack": [],
	&"block": [],
	&"ability": [KEY_Q],
	&"throw": [KEY_F],
}
## Boton -> boton del raton que lo activa (solo KB1).
const KB1_BUTTON_MOUSE: Dictionary[StringName, MouseButton] = {
	&"attack": MOUSE_BUTTON_LEFT,
	&"block": MOUSE_BUTTON_RIGHT,
}
## KEY_CTRL vale para los dos Ctrl: el estado del teclado no distingue izquierdo de derecho, y KB1
## no usa ninguno. Hace falta una segunda tecla de salto: flecha abajo + flecha arriba se anulan, y
## bajar de una plataforma es abajo + saltar.
const KB2_BUTTON_KEYS: Dictionary[StringName, Array] = {
	&"jump": [KEY_UP, KEY_CTRL],
	&"attack": [KEY_C],
	&"block": [KEY_V],
	&"ability": [KEY_N],
	&"throw": [KEY_B],
}
const NO_MOUSE_BUTTONS: Dictionary[StringName, MouseButton] = { }

var layout: Layout = Layout.KB1

var _move_keys: Array[Key] = KB1_MOVE_KEYS
var _button_keys: Dictionary[StringName, Array] = KB1_BUTTON_KEYS
var _button_mouse: Dictionary[StringName, MouseButton] = KB1_BUTTON_MOUSE
var _latches: Dictionary[StringName, ButtonLatch] = { }


func _init(p_layout: Layout = Layout.KB1) -> void:
	layout = p_layout
	if layout == Layout.KB2:
		_move_keys = KB2_MOVE_KEYS
		_button_keys = KB2_BUTTON_KEYS
		_button_mouse = NO_MOUSE_BUTTONS
	for button: StringName in _button_keys:
		_latches[button] = ButtonLatch.new()


## Verdadero si esta disposicion usa el raton (botones y apuntado).
func uses_mouse() -> bool:
	return not _button_mouse.is_empty()


func poll(into: PlayerInput, _tick: int) -> void:
	var direction: Vector2 = Vector2(
		_axis(_move_keys[0], _move_keys[1]),
		_axis(_move_keys[2], _move_keys[3]),
	)
	into.move = direction
	# Sin stick derecho ni raton, se apunta hacia la ultima direccion de movimiento.
	if direction != Vector2.ZERO:
		into.aim = direction.normalized()
	for button: StringName in _button_keys:
		into.set_held(button, _latches[button].sample(_is_down(button)))


func handle_event(event: InputEvent) -> void:
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event != null:
		for button: StringName in _button_mouse:
			if _button_mouse[button] == mouse_event.button_index:
				_latches[button].note(mouse_event.pressed)
		return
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
	if _button_mouse.has(button):
		return Input.is_mouse_button_pressed(_button_mouse[button])
	return false


func _axis(negative: Key, positive: Key) -> float:
	var value: float = 0.0
	if Input.is_physical_key_pressed(negative):
		value -= 1.0
	if Input.is_physical_key_pressed(positive):
		value += 1.0
	return value
