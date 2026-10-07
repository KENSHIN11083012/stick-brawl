class_name DebugInput
extends RefCounted
## Teclas de prueba de la escena jugable (no son parte del juego): golpe de prueba, reaparecer y
## mostrar los datos de red. Vive en src/input/ porque es el unico sitio donde se puede consultar el teclado.

const KEY_KNOCKBACK: Key = KEY_K
const KEY_RESPAWN: Key = KEY_R
const KEY_NET_OVERLAY: Key = KEY_F3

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
	Input.parse_input_event(event)
	Input.flush_buffered_events()
