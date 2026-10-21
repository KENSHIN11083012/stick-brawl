class_name DebugInput
extends RefCounted
## Teclas de prueba de la escena jugable (no son parte del juego): golpe de prueba, reaparecer,
## mostrar los datos de red y abrir el panel de analisis. Vive en src/input/ porque es el unico sitio
## donde se puede consultar el teclado.
##
## Tambien fabrica eventos de teclado, de mando y de raton para las pruebas: entran por
## Input.parse_input_event, asi que recorren el mismo camino que los de un dispositivo de verdad
## (estado de Input y _input de los nodos), con ventana o sin ella. Un mando simulado no hace falta
## que exista ni que este conectado. Cada evento simulado lleva una marca y, si es de mando, queda
## apuntado en PadState: con --scenario los proveedores leen solo eso y el router descarta los eventos
## de mando sin marca, asi que un mando de verdad enchufado no cambia el resultado de una prueba.
##
## Raton: las posiciones se dan en coordenadas de pantalla del viewport (las de
## Viewport.get_visible_rect()) o del mundo. El evento se fabrica en coordenadas de ventana, que es
## como llegan los de verdad, y Godot lo devuelve a las del viewport antes de repartirlo: asi vale
## igual sin ventana (viewport de 1920x1920) que con ventana de 1280x720 estirada. Con ventana, el
## raton de verdad tambien manda eventos si pasa por encima; sin ventana no hay cursor y solo
## existen los simulados.

const KEY_KNOCKBACK: Key = KEY_K
const KEY_RESPAWN: Key = KEY_R
const KEY_NET_OVERLAY: Key = KEY_F3
## Panel de analisis (teoria de decisiones): abre y pasa de pagina; tras la ultima, cierra.
const KEY_ANALYSIS: Key = KEY_F2
## (Anfitrion) Cerrar la ronda y cerrar la partida. Empezarla es un boton del lobby (DeviceJoin).
const KEY_END_ROUND: Key = KEY_F6
const KEY_END_MATCH: Key = KEY_F7

## Herramientas de prueba: las teclas que cambian la partida (K golpe, R reaparecer y, en el anfitrion, F6 / F7) y
## los datos de prueba de la ayuda en pantalla (DebugOverlay). Solo en builds de depuracion (el editor, las pruebas,
## export -Debug); en el juego exportado no estan, para que nadie se lance con la K ni cierre la ronda. F3 (datos de
## red) y F2 (panel de analisis) solo miran y van siempre. Los escenarios pueden apagarlas para jugar como el
## juego exportado.
static var test_tools_enabled: bool = OS.is_debug_build()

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


## Escribe un texto como lo haria un teclado: por cada caracter, una tecla que baja (con su
## caracter) y sube. Para los campos de texto: quien tenga el foco lo recibe.
static func simulate_text(text: String) -> void:
	for index: int in text.length():
		var code: int = text.unicode_at(index)
		for pressed: bool in [true, false]:
			var event: InputEventKey = InputEventKey.new()
			event.keycode = code as Key
			event.unicode = code if pressed else 0
			event.pressed = pressed
			_send(event)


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


## Mueve el raton a un punto de la pantalla del viewport.
static func simulate_mouse_move(viewport: Viewport, screen_position: Vector2) -> void:
	var event: InputEventMouseMotion = InputEventMouseMotion.new()
	_place_mouse_event(event, viewport, screen_position)
	_send(event)


## Pulsa o suelta un boton del raton con el cursor en ese punto de la pantalla del viewport.
static func simulate_mouse_button(
	viewport: Viewport,
	screen_position: Vector2,
	button: MouseButton,
	pressed: bool,
) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	_place_mouse_event(event, viewport, screen_position)
	event.button_index = button
	event.pressed = pressed
	_send(event)


## Clic que baja y sube de golpe: mas corto que un tick de fisica.
static func simulate_mouse_click(
	viewport: Viewport,
	screen_position: Vector2,
	button: MouseButton,
) -> void:
	simulate_mouse_button(viewport, screen_position, button, true)
	simulate_mouse_button(viewport, screen_position, button, false)


## Punto de la pantalla del viewport donde se ve ahora mismo ese punto del mundo (con la camara
## donde este): para apuntar el raton simulado a algo del juego.
static func world_to_screen(viewport: Viewport, world_position: Vector2) -> Vector2:
	return viewport.get_canvas_transform() * world_position


## Suelta los botones del raton que esten pulsados (con el cursor donde se le diga).
static func release_mouse(viewport: Viewport, screen_position: Vector2) -> void:
	for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if Input.is_mouse_button_pressed(button):
			simulate_mouse_button(viewport, screen_position, button, false)


## Suelta todo lo que un mando simulado tenga pulsado y centra sus sticks.
static func release_joy(device: int) -> void:
	for button: JoyButton in PadState.get_pressed_buttons(device):
		simulate_joy_button(device, button, false)
	for axis: JoyAxis in PadState.get_moved_axes(device):
		simulate_joy_axis(device, axis, 0.0)


## Simula que el mando `device` se conecta o se desconecta: emite la senal de Input, que es lo que
## escucha el juego. Como hace Godot con un mando de verdad, al desconectarlo suelta antes sus
## botones y centra sus sticks. Un mando simulado que se desconecta se olvida (tambien su identidad).
static func simulate_joy_connection(device: int, connected: bool) -> void:
	if not connected:
		release_joy(device)
		PadState.forget(device)
	Input.joy_connection_changed.emit(device, connected)


static func _place_mouse_event(
	event: InputEventMouse,
	viewport: Viewport,
	screen_position: Vector2,
) -> void:
	# De la pantalla del viewport a la ventana: Godot deshace este mismo cambio al repartir el evento.
	var window_position: Vector2 = viewport.get_final_transform() * screen_position
	event.position = window_position
	event.global_position = window_position


static func _send(event: InputEvent) -> void:
	PadState.tag(event)
	PadState.note_synthetic(event)
	Input.parse_input_event(event)
	# Sin esto el evento espera en la cola hasta el siguiente frame (y sin ventana, igual).
	Input.flush_buffered_events()
