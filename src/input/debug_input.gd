class_name DebugInput
extends RefCounted
## Teclas de prueba de la escena jugable (no son parte del juego): golpe de prueba, reaparecer y
## mostrar los datos de red. Vive en src/input/ porque es el unico sitio donde se puede consultar el teclado.
##
## Tambien fabrica eventos de teclado y de mando para las pruebas: entran por Input.parse_input_event,
## asi que recorren el mismo camino que los de un dispositivo de verdad (estado de Input y _input de
## los nodos), con ventana o sin ella. Un mando simulado no hace falta que exista ni que este conectado.

const KEY_KNOCKBACK: Key = KEY_K
const KEY_RESPAWN: Key = KEY_R
const KEY_NET_OVERLAY: Key = KEY_F3
## (Anfitrion) Empezar la partida desde el lobby, cerrar la ronda y cerrar la partida.
const KEY_START_MATCH: Key = KEY_F5
const KEY_END_ROUND: Key = KEY_F6
const KEY_END_MATCH: Key = KEY_F7
const STICK_AXES: Array[JoyAxis] = [
	JOY_AXIS_LEFT_X,
	JOY_AXIS_LEFT_Y,
	JOY_AXIS_RIGHT_X,
	JOY_AXIS_RIGHT_Y,
]

var _was_pressed: Dictionary[Key, bool] = { }


## Verdadero solo en el tick en que la tecla pasa de suelta a pulsada. Llamar una vez por tick y tecla.
func just_pressed(key: Key) -> bool:
	var pressed: bool = Input.is_physical_key_pressed(key)
	var before: bool = _was_pressed.get(key, false)
	_was_pressed[key] = pressed
	return pressed and not before


## Simula una tecla fisica, para probar el camino completo del teclado sin una persona delante.
static func simulate_key(key: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	_send(event)


## Pulsa y suelta una tecla de golpe: un toque mas corto que un tick de fisica.
static func simulate_key_tap(key: Key) -> void:
	simulate_key(key, true)
	simulate_key(key, false)


## Simula un boton del mando `device`.
static func simulate_joy_button(device: int, button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = pressed
	event.pressure = 1.0 if pressed else 0.0
	_send(event)


static func simulate_joy_button_tap(device: int, button: JoyButton) -> void:
	simulate_joy_button(device, button, true)
	simulate_joy_button(device, button, false)


## Simula un eje del mando `device` (sticks: -1 a 1; Y positiva = abajo).
static func simulate_joy_axis(device: int, axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = device
	event.axis = axis
	event.axis_value = value
	_send(event)


## Suelta todo lo que un mando simulado tenga pulsado y centra sus sticks.
static func release_joy(device: int) -> void:
	for button: int in JOY_BUTTON_MAX:
		if Input.is_joy_button_pressed(device, button as JoyButton):
			simulate_joy_button(device, button as JoyButton, false)
	for axis: JoyAxis in STICK_AXES:
		if Input.get_joy_axis(device, axis) != 0.0:
			simulate_joy_axis(device, axis, 0.0)


## Simula que el mando `device` se conecta o se desconecta: emite la senal de Input, que es lo que
## escucha el juego. Como hace Godot con un mando de verdad, al desconectarlo suelta antes sus
## botones y centra sus sticks.
static func simulate_joy_connection(device: int, connected: bool) -> void:
	if not connected:
		release_joy(device)
	Input.joy_connection_changed.emit(device, connected)


static func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	# Sin esto el evento espera en la cola hasta el siguiente frame (y sin ventana, igual).
	Input.flush_buffered_events()
