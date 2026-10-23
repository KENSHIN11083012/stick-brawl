class_name KeyboardInputProvider
extends InputProvider
## Un jugador de teclado. Las teclas de cada accion salen del Input Map (Project > Project
## Settings > Input Map, acciones `kb1_*` y `kb2_*`), y se leen por tecla fisica (no dependen de la
## distribucion del teclado). Hay dos disposiciones, para dos jugadores en el mismo teclado:
##   KB1  A/D/W/S mover, W o Espacio saltar, clic izquierdo atacar, clic derecho bloquear, F lanzar,
##        Q habilidad. Apunta con el raton (lo resuelve InputRouter, que sabe donde esta el jugador).
##   KB2  flechas mover, flecha arriba o Ctrl saltar, C atacar, V bloquear, B lanzar, N habilidad
## Sin raton (KB2, o KB1 hasta que el raton se mueve por primera vez) se apunta hacia la ultima
## direccion de movimiento.
## Las teclas no se reconocen por el `device` del evento (en Godot 4.7 todo el teclado es el
## dispositivo 16): cada disposicion se queda con las teclas de sus acciones. Por eso no se usa
## Input.is_action_pressed(): cada tecla de una accion se mira por separado. Los botones del raton
## son solo de KB1.

enum Layout {
	KB1,
	KB2,
}

## Nombres de las direcciones de movimiento, en el orden de *_MOVE_KEYS. La accion del Input Map es
## el prefijo de la disposicion mas el nombre: `kb1_move_left`, `kb2_jump`...
const MOVE_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]
const ACTION_PREFIXES: Dictionary[Layout, String] = { Layout.KB1: "kb1_", Layout.KB2: "kb2_" }

## Teclas por defecto, las que declara `project.godot`. El juego lee las del Input Map;
## test_input_map_actions comprueba que coinciden con estas.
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

var layout: Layout = Layout.KB1

## Teclas de cada direccion de movimiento, en el orden de MOVE_ACTIONS.
var _move_keys: Array[Array] = []
var _button_keys: Dictionary[StringName, Array] = { }
var _button_mouse: Dictionary[StringName, MouseButton] = { }
var _latches: Dictionary[StringName, ButtonLatch] = { }


func _init(p_layout: Layout = Layout.KB1) -> void:
	layout = p_layout
	for direction: StringName in MOVE_ACTIONS:
		_move_keys.append(get_action_keys(layout, direction))
	for button: StringName in PlayerInput.BUTTONS:
		_button_keys[button] = get_action_keys(layout, button)
		var mouse: Array[MouseButton] = get_action_mouse_buttons(layout, button)
		if not mouse.is_empty():
			_button_mouse[button] = mouse[0]
		_latches[button] = ButtonLatch.new()


## Nombre de la accion del Input Map de un boton o una direccion: `kb1_jump`, `kb2_move_left`...
static func get_action_name(p_layout: Layout, name: StringName) -> StringName:
	return StringName(ACTION_PREFIXES[p_layout] + String(name))


## Teclas fisicas de una accion del Input Map, en su orden. Vacio si la accion no tiene teclas.
static func get_action_keys(p_layout: Layout, name: StringName) -> Array[Key]:
	var keys: Array[Key] = []
	for event: InputEvent in _get_action_events(p_layout, name):
		var key_event: InputEventKey = event as InputEventKey
		if key_event != null and key_event.physical_keycode != KEY_NONE:
			keys.append(key_event.physical_keycode)
	return keys


## Botones del raton de una accion del Input Map, en su orden.
static func get_action_mouse_buttons(p_layout: Layout, name: StringName) -> Array[MouseButton]:
	var buttons: Array[MouseButton] = []
	for event: InputEvent in _get_action_events(p_layout, name):
		var mouse_event: InputEventMouseButton = event as InputEventMouseButton
		if mouse_event != null:
			buttons.append(mouse_event.button_index)
	return buttons


static func _get_action_events(p_layout: Layout, name: StringName) -> Array[InputEvent]:
	var action: StringName = get_action_name(p_layout, name)
	if not InputMap.has_action(action):
		push_error("Input Map: falta la accion %s (project.godot, seccion [input])" % action)
		return []
	return InputMap.action_get_events(action)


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


func _axis(negative: Array, positive: Array) -> float:
	var value: float = 0.0
	if _any_down(negative):
		value -= 1.0
	if _any_down(positive):
		value += 1.0
	return value


func _any_down(keys: Array) -> bool:
	for key: Key in keys:
		if Input.is_physical_key_pressed(key):
			return true
	return false
