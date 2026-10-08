class_name DeviceJoin
extends Node
## Los botones del lobby: unirse, listo, color, salir, empezar y volver. Mientras `join_enabled` esta
## activo (lo activa Main en el lobby y lo apaga con la partida en marcha), un dispositivo que no
## maneja a nadie y pulsa su boton de unirse reserva el indice local libre mas bajo, queda enlazado
## en InputRouter y pide un hueco al host con PlayerRegistry.request_add_player. Si el host lo
## rechaza (no hay hueco), el dispositivo vuelve a quedar libre y puede intentarlo mas tarde.
## Un dispositivo que ya maneja a alguien:
##   - con su boton de unirse marca o desmarca "listo" a su jugador;
##   - con izquierda o derecha pide el siguiente color libre en ese sentido;
##   - con arriba o abajo avisa de que quiere el nivel anterior o el siguiente (level_step_pressed:
##     Main lo pide si este proceso es el anfitrion);
##   - con su boton de salir pide la baja de su jugador.
## El boton de salir de un dispositivo que no maneja a nadie es "volver" (back_pressed: Main sale
## del lobby), y F5 o la Y de un mando es "empezar" (start_pressed: Main se lo pide a RoundFlow).
## H, o el LB de un mando, cambia entre jugar con habilidades y sin ellas (abilities_toggle_pressed:
## Main lo pide si este proceso es el anfitrion).
##
##   unirse / listo   KB1: Espacio          KB2: Enter (el del numerico tambien)   mando: A o Start
##   color            KB1: A / D            KB2: flechas                mando: stick o cruceta
##   nivel            KB1: W / S            KB2: flechas arriba / abajo mando: stick o cruceta
##   salir / volver   KB1: Esc              KB2: Retroceso              mando: Back, o B mantenido 0.5 s
##   empezar          F5                                                mando: Y
##   habilidades      H (con o sin ellas; solo el anfitrion)            mando: LB
##
## El enlace de un dispositivo dura lo que dure su jugador en el registro: cuando el jugador sale
## (lo pidio, lo quito el host, se acabo la sesion), el dispositivo queda libre. Si un mando se
## desconecta, su jugador se da de baja, con `join_enabled` o sin el; los demas no se enteran.
##
## Todo esto es de este PC: por la red solo viajan las peticiones de alta y baja de siempre.
## Los botones se apuntan al llegar (_input) y se atienden en el tick de fisica siguiente, en orden.
##
## Vestibulo jugable (`arena_mode`, lo enciende ArenaLobby). Ahi los jugadores ya estan en la sala y
## su dispositivo los mueve, asi que cambia que hace cada cosa:
##   unirse   teclado: cualquier tecla de juego de su mitad (KB1 tambien con un clic del raton)
##            mando: A, Start o la cruceta; o el stick izquierdo, pero solo si antes se le ha visto
##            en reposo desde que aparecio. El stick se lee ya sin su desvio (PadCalibration): uno
##            con deriva del que aun no se sabe el reposo vale 0, y uno que marque "empujado" desde
##            el principio no cuenta hasta soltarse. Ninguno de los dos mete a nadie solo
##   salir    mantener ARENA_LEAVE_HOLD_TICKS (0.7 s) Tab (KB1), Retroceso (KB2) o Back (mando)
## Un dispositivo que ya maneja a alguien no marca "listo" ni cambia color o nivel (eso son cajas
## de la sala), y no hay "volver" ni "empezar".

## Ese dispositivo quiso unirse y no pudo: ya hay 4 jugadores en este PC, o el host no tiene hueco.
signal join_refused(kind: InputRouter.DeviceKind, device_id: int)
## Alguien pulso "empezar la partida" (F5 o la Y de un mando) en el lobby.
signal start_pressed
## Un dispositivo que no maneja a nadie pulso su boton de salir en el lobby: volver al menu.
signal back_pressed(kind: InputRouter.DeviceKind, device_id: int)
## Un dispositivo que maneja a alguien empujo arriba (-1: el nivel anterior) o abajo (1: el
## siguiente) en el lobby.
signal level_step_pressed(direction: int)
## Alguien pulso "con / sin habilidades" (H o el LB de un mando) en el lobby.
signal abilities_toggle_pressed

enum Action {
	JOIN,
	LEAVE,
	START,
	ABILITIES,
}

## Unirse es la tecla de "aceptar" de cada mitad del teclado. No es la de atacar: en KB1 atacar es
## el clic izquierdo, que en el lobby es de los botones de pantalla. F (lanzar) ya no une.
const KB1_JOIN_KEYS: Array[Key] = [KEY_SPACE]
const KB2_JOIN_KEYS: Array[Key] = [KEY_ENTER, KEY_KP_ENTER]
const KB1_LEAVE_KEYS: Array[Key] = [KEY_ESCAPE]
const KB2_LEAVE_KEYS: Array[Key] = [KEY_BACKSPACE]
const PAD_JOIN_BUTTONS: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_START]
const PAD_LEAVE_BUTTON: JoyButton = JOY_BUTTON_BACK
## Mantener este boton LEAVE_HOLD_TICKS seguidos tambien es salir (0.5 s a 120 ticks por segundo).
const PAD_LEAVE_HOLD_BUTTON: JoyButton = JOY_BUTTON_B
const LEAVE_HOLD_TICKS: int = 60
const START_KEYS: Array[Key] = [KEY_F5]
const PAD_START_BUTTON: JoyButton = JOY_BUTTON_Y
## Con o sin habilidades. H no es de ningun jugador y el LB del mando no es de ninguna accion.
const ABILITIES_KEYS: Array[Key] = [KEY_H]
const PAD_ABILITIES_BUTTON: JoyButton = JOY_BUTTON_LEFT_SHOULDER
## Cuanto hay que inclinar hacia un lado para que cuente como "cambiar de color".
const COLOR_PUSH: float = 0.5
## Aun no se sabe hacia donde empujaba un dispositivo recien enlazado.
const PUSH_UNKNOWN: int = 2

## (Vestibulo jugable) Teclas con las que se une cada mitad del teclado: todas las de jugar.
const ARENA_KB1_KEYS: Array[Key] = [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE, KEY_F, KEY_Q]
const ARENA_KB2_KEYS: Array[Key] = [
	KEY_UP,
	KEY_DOWN,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_ENTER,
	KEY_KP_ENTER,
	KEY_CTRL,
	KEY_C,
	KEY_V,
	KEY_B,
	KEY_N,
]
const ARENA_PAD_JOIN_BUTTONS: Array[JoyButton] = [
	JOY_BUTTON_A,
	JOY_BUTTON_START,
	JOY_BUTTON_DPAD_UP,
	JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_DPAD_LEFT,
	JOY_BUTTON_DPAD_RIGHT,
]
## (Vestibulo jugable) El stick izquierdo de un mando, ya sin desvio y pasada la zona muerta, esta
## "en reposo" por debajo de esto, y "se ha movido" (une) por encima de ARENA_STICK_PUSH (medio
## recorrido).
const ARENA_STICK_REST: float = 0.05
const ARENA_STICK_PUSH: float = 0.5
## (Vestibulo jugable) Salir de la sala: mantener esto 0.7 s. No son botones de jugar.
const ARENA_KB1_LEAVE_KEY: Key = KEY_TAB
const ARENA_KB2_LEAVE_KEY: Key = KEY_BACKSPACE
const ARENA_PAD_LEAVE_BUTTON: JoyButton = JOY_BUTTON_BACK
const ARENA_LEAVE_HOLD_TICKS: int = 84

## Se atienden los botones de unirse y de salir. Apagado, no hacen nada.
var join_enabled: bool = false
## Vestibulo jugable: unirse es moverse o pulsar, y salir es mantener (ver la cabecera).
var arena_mode: bool = false
## Donde se enlazan los dispositivos. Si nadie lo pone, el nodo hermano "InputRouter".
var router: InputRouter = null

## Botones de unirse y salir llegados desde el ultimo tick, en orden.
var _presses: Array[Press] = []
## Mandos desconectados desde el ultimo tick.
var _lost_pads: PackedInt32Array = PackedInt32Array()
## Indices locales con la peticion de alta enviada y sin respuesta, en el orden en que se pidieron.
var _pending: Array[int] = []
## Indices locales cuyo jugador ya se vio en el registro.
var _joined: Dictionary[int, bool] = { }
## Indices locales con la baja pedida y sin respuesta.
var _leaving: Dictionary[int, bool] = { }
## Indices locales que deben darse de baja en cuanto el host los acepte (su mando se desconecto
## con la peticion de alta en camino).
var _drop_on_join: Dictionary[int, bool] = { }
## Ticks seguidos con el boton de "salir manteniendo" pulsado, por `device` de mando.
var _hold_ticks: Dictionary[int, int] = { }
## Hacia donde empujaba cada indice local en el tick anterior (-1, 0, 1): el color cambia al empujar,
## no mientras se mantiene.
var _color_push: Dictionary[int, int] = { }
## Lo mismo en vertical (-1 arriba, 0, 1 abajo): el nivel cambia al empujar.
var _level_push: Dictionary[int, int] = { }
## (Vestibulo jugable) Mandos cuyo stick izquierdo se ha visto en reposo, por `device`.
var _pad_rested: Dictionary[int, bool] = { }
## (Vestibulo jugable) Ticks seguidos con el boton de salir mantenido, por indice local.
var _arena_holds: Dictionary[int, int] = { }


func _ready() -> void:
	if router == null:
		router = get_node_or_null("../InputRouter") as InputRouter
	PlayerRegistry.changed.connect(_on_registry_changed)
	PlayerRegistry.request_denied.connect(_on_request_denied)
	NetManager.session_ended.connect(_on_session_ended)
	# Con un metodo, no con una lambda: una lambda conectada a una senal de Input cuelga Godot al salir.
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.disconnect(_on_joy_connection_changed)


func _physics_process(_delta: float) -> void:
	process_tick()


func _input(event: InputEvent) -> void:
	if arena_mode:
		_input_arena(event)
		return
	if not join_enabled or not event.is_pressed() or event.is_echo():
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null:
		var key: Key = key_event.physical_keycode
		if KB1_JOIN_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB1, 0, Action.JOIN))
		elif KB2_JOIN_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB2, 0, Action.JOIN))
		elif KB1_LEAVE_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB1, 0, Action.LEAVE))
		elif KB2_LEAVE_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB2, 0, Action.LEAVE))
		elif START_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB1, 0, Action.START))
		elif ABILITIES_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB1, 0, Action.ABILITIES))
		return
	var button_event: InputEventJoypadButton = event as InputEventJoypadButton
	if button_event != null:
		var device: int = button_event.device
		if PAD_JOIN_BUTTONS.has(button_event.button_index):
			_presses.append(Press.new(InputRouter.DeviceKind.PAD, device, Action.JOIN))
		elif button_event.button_index == PAD_LEAVE_BUTTON:
			_presses.append(Press.new(InputRouter.DeviceKind.PAD, device, Action.LEAVE))
		elif button_event.button_index == PAD_START_BUTTON:
			_presses.append(Press.new(InputRouter.DeviceKind.PAD, device, Action.START))
		elif button_event.button_index == PAD_ABILITIES_BUTTON:
			_presses.append(Press.new(InputRouter.DeviceKind.PAD, device, Action.ABILITIES))


## Atiende lo llegado desde el tick anterior. Lo llama _physics_process; los tests, a mano.
func process_tick() -> void:
	if router == null:
		return
	for device: int in _lost_pads:
		var lost_index: int = router.find_device(InputRouter.DeviceKind.PAD, device)
		if lost_index != InputRouter.NO_INDEX:
			_request_leave(lost_index)
	_lost_pads.clear()
	var presses: Array[Press] = _presses
	_presses = []
	if not join_enabled:
		_hold_ticks.clear()
		_color_push.clear()
		_level_push.clear()
		_arena_holds.clear()
		return
	if arena_mode:
		_process_arena(presses)
		return
	for press: Press in presses:
		if press.action == Action.START:
			start_pressed.emit()
			continue
		if press.action == Action.ABILITIES:
			abilities_toggle_pressed.emit()
			continue
		var local_index: int = router.find_device(press.kind, press.device_id)
		if press.action == Action.LEAVE:
			if local_index != InputRouter.NO_INDEX:
				_request_leave(local_index)
			else:
				back_pressed.emit(press.kind, press.device_id)
		elif local_index == InputRouter.NO_INDEX:
			join_device(press.kind, press.device_id)
		else:
			# Ya maneja a alguien: pulsar otra vez no crea otro jugador, lo marca listo (o no listo).
			_toggle_ready(local_index)
	_count_leave_holds()
	_poll_colors()
	_poll_level()


## Mete en la partida a un dispositivo que no maneja a nadie, como si hubiera pulsado unirse (vale
## tambien con `join_enabled` apagado: asi entra el jugador de teclado al arrancar). Devuelve true
## si la peticion salio; la respuesta llega despues por el registro. False si el dispositivo ya esta
## en uso, si no queda indice local, o si aun no hay a quien pedirselo (conectando).
func join_device(
	kind: InputRouter.DeviceKind,
	device_id: int = 0,
	color_preference: int = 0,
) -> bool:
	if router == null or NetManager.mode == NetManager.Mode.CONNECTING:
		return false
	if (
		kind == InputRouter.DeviceKind.SCRIPT
		or router.find_device(kind, device_id) != InputRouter.NO_INDEX
	):
		return false
	var local_index: int = _find_free_index()
	if local_index == InputRouter.NO_INDEX:
		join_refused.emit(kind, device_id)
		return false
	if not router.bind_device(local_index, kind, device_id):
		return false
	# Apuntado antes de pedir: en local la respuesta llega dentro de la propia llamada.
	_pending.append(local_index)
	PlayerRegistry.request_add_player(local_index, color_preference)
	return true


## Pide la baja del jugador que maneja ese dispositivo. No hace nada si no maneja a nadie.
func leave_device(kind: InputRouter.DeviceKind, device_id: int = 0) -> void:
	if router == null:
		return
	var local_index: int = router.find_device(kind, device_id)
	if local_index != InputRouter.NO_INDEX:
		_request_leave(local_index)


## Verdadero si ese indice local tiene la peticion de alta enviada y aun sin respuesta.
func is_pending(local_index: int) -> bool:
	return _pending.has(local_index)


## Indice local libre mas bajo: sin dispositivo y sin jugador de este PC en el registro.
func _find_free_index() -> int:
	var peer_id: int = NetManager.get_local_peer_id()
	for local_index: int in InputRouter.MAX_LOCAL_PLAYERS:
		if router.is_bound(local_index):
			continue
		if PlayerRegistry.find_player(peer_id, local_index) == PlayerRegistry.NO_PLAYER:
			return local_index
	return InputRouter.NO_INDEX


func _request_leave(local_index: int) -> void:
	var player_id: int = PlayerRegistry.find_player(NetManager.get_local_peer_id(), local_index)
	if player_id == PlayerRegistry.NO_PLAYER:
		if _pending.has(local_index):
			_drop_on_join[local_index] = true
		return
	if _leaving.has(local_index):
		return
	_leaving[local_index] = true
	PlayerRegistry.request_remove_player(player_id)


## Marca o desmarca "listo" al jugador de ese indice local. Sin jugador todavia (el alta va de
## camino) o con la baja pedida, no hace nada.
func _toggle_ready(local_index: int) -> void:
	var player_id: int = PlayerRegistry.find_player(NetManager.get_local_peer_id(), local_index)
	if player_id == PlayerRegistry.NO_PLAYER or _leaving.has(local_index):
		return
	PlayerRegistry.request_set_ready(player_id, not PlayerRegistry.is_ready(player_id))


## Izquierda o derecha en un dispositivo que maneja a alguien: pide el siguiente color libre en ese
## sentido. Cuenta el empujon, no el mantenerlo; y lo que ya estuviera empujado al enlazarse, tampoco.
func _poll_colors() -> void:
	var peer_id: int = NetManager.get_local_peer_id()
	for local_index: int in router.get_bound_indexes():
		var move_x: float = router.get_input(local_index).move.x
		var push: int = 0
		if move_x > COLOR_PUSH:
			push = 1
		elif move_x < -COLOR_PUSH:
			push = -1
		# El primer tick con el dispositivo ya leido solo se apunta hacia donde empuja.
		var before: int = _color_push.get(local_index, PUSH_UNKNOWN)
		if not _color_push.has(local_index):
			_color_push[local_index] = PUSH_UNKNOWN
			continue
		_color_push[local_index] = push
		if before == PUSH_UNKNOWN or push == 0 or push == before:
			continue
		var player_id: int = PlayerRegistry.find_player(peer_id, local_index)
		if player_id == PlayerRegistry.NO_PLAYER or _leaving.has(local_index):
			continue
		var wanted: int = PlayerRegistry.get_next_free_color(player_id, push)
		if wanted != PlayerRegistry.get_color_id(player_id):
			PlayerRegistry.request_set_color(player_id, wanted)


## Arriba o abajo en un dispositivo que maneja a alguien: avisa de que quiere el nivel anterior o el
## siguiente. Como con el color, cuenta el empujon y no el mantenerlo; en diagonal solo cuenta si
## empuja mas en vertical que hacia los lados.
func _poll_level() -> void:
	var peer_id: int = NetManager.get_local_peer_id()
	for local_index: int in router.get_bound_indexes():
		var move: Vector2 = router.get_input(local_index).move
		var push: int = 0
		if absf(move.y) > COLOR_PUSH and absf(move.y) >= absf(move.x):
			push = 1 if move.y > 0.0 else -1
		if not _level_push.has(local_index):
			_level_push[local_index] = PUSH_UNKNOWN
			continue
		var before: int = _level_push[local_index]
		_level_push[local_index] = push
		if before == PUSH_UNKNOWN or push == 0 or push == before:
			continue
		var player_id: int = PlayerRegistry.find_player(peer_id, local_index)
		if player_id == PlayerRegistry.NO_PLAYER or _leaving.has(local_index):
			continue
		level_step_pressed.emit(push)


## B mantenido en un mando que maneja a alguien: al llegar a LEAVE_HOLD_TICKS seguidos, sale.
func _count_leave_holds() -> void:
	for local_index: int in router.get_bound_indexes():
		if router.get_device_kind(local_index) != InputRouter.DeviceKind.PAD:
			continue
		var device: int = router.get_device_id(local_index)
		if not Input.is_joy_button_pressed(device, PAD_LEAVE_HOLD_BUTTON):
			_hold_ticks.erase(device)
			continue
		var held: int = _hold_ticks.get(device, 0)
		held += 1
		_hold_ticks[device] = held
		if held == LEAVE_HOLD_TICKS:
			_request_leave(local_index)


## (Vestibulo jugable) Lo que llega de un dispositivo que no maneja a nadie y vale para unirse.
func _input_arena(event: InputEvent) -> void:
	# En las pruebas, los mandos de verdad no existen: solo cuentan los simulados.
	if not PadState.accepts(event):
		return
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null:
		# El reposo del stick se apunta siempre, tambien cuando ahora no se puede entrar.
		_note_stick(motion.device)
		return
	if not join_enabled or not event.is_pressed() or event.is_echo():
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null:
		if ARENA_KB1_KEYS.has(key_event.physical_keycode):
			_queue_join(InputRouter.DeviceKind.KB1, 0)
		elif ARENA_KB2_KEYS.has(key_event.physical_keycode):
			_queue_join(InputRouter.DeviceKind.KB2, 0)
		return
	var mouse_event: InputEventMouseButton = event as InputEventMouseButton
	if mouse_event != null:
		var button: MouseButton = mouse_event.button_index
		if button == MOUSE_BUTTON_LEFT or button == MOUSE_BUTTON_RIGHT:
			_queue_join(InputRouter.DeviceKind.KB1, 0)
		return
	var button_event: InputEventJoypadButton = event as InputEventJoypadButton
	if button_event != null and ARENA_PAD_JOIN_BUTTONS.has(button_event.button_index):
		_queue_join(InputRouter.DeviceKind.PAD, button_event.device)


## (Vestibulo jugable) El stick izquierdo de un mando se movio. En reposo, queda apuntado; empujado
## despues de haberse visto en reposo, une (una vez: para volver a intentarlo tiene que soltarse).
## Un stick que desde el principio marca "empujado" (deriva) no hace nada.
func _note_stick(device: int) -> void:
	var stick: Vector2 = _read_join_stick(device)
	if stick.length() < ARENA_STICK_REST:
		_pad_rested[device] = true
	elif stick.length() >= ARENA_STICK_PUSH and _pad_rested.get(device, false) and join_enabled:
		_pad_rested[device] = false
		_queue_join(InputRouter.DeviceKind.PAD, device)


## (Vestibulo jugable) Lo que marca ahora el stick izquierdo de un mando, para la regla de unirse:
## la misma lectura con la que despues se movera su jugador (sin su desvio en reposo y pasada la
## zona muerta). Un eje del que aun no se sabe el reposo da 0.
func _read_join_stick(device: int) -> Vector2:
	return GamepadInputProvider.read_stick(device, PadCalibration.LEFT_STICK)


## (Vestibulo jugable) Apunta que ese dispositivo quiere entrar, si no maneja ya a alguien y no
## estaba apuntado.
func _queue_join(kind: InputRouter.DeviceKind, device_id: int) -> void:
	if router == null or router.find_device(kind, device_id) != InputRouter.NO_INDEX:
		return
	for press: Press in _presses:
		if press.kind == kind and press.device_id == device_id:
			return
	_presses.append(Press.new(kind, device_id, Action.JOIN))


## (Vestibulo jugable) Lo llegado desde el tick anterior: entran los dispositivos que lo pidieron y
## salen los que llevan su boton de salir mantenido.
func _process_arena(presses: Array[Press]) -> void:
	for press: Press in presses:
		if router.find_device(press.kind, press.device_id) == InputRouter.NO_INDEX:
			join_device(press.kind, press.device_id)
	for local_index: int in router.get_bound_indexes():
		if not _is_arena_leave_held(local_index):
			_arena_holds.erase(local_index)
			continue
		var held: int = _arena_holds.get(local_index, 0) + 1
		_arena_holds[local_index] = held
		if held == ARENA_LEAVE_HOLD_TICKS:
			_request_leave(local_index)


func _is_arena_leave_held(local_index: int) -> bool:
	match router.get_device_kind(local_index):
		InputRouter.DeviceKind.KB1:
			return Input.is_physical_key_pressed(ARENA_KB1_LEAVE_KEY)
		InputRouter.DeviceKind.KB2:
			return Input.is_physical_key_pressed(ARENA_KB2_LEAVE_KEY)
		InputRouter.DeviceKind.PAD:
			return PadState.is_button_pressed(
				router.get_device_id(local_index),
				ARENA_PAD_LEAVE_BUTTON,
			)
	return false


## Deja libre un indice local: su dispositivo ya no maneja a nadie.
func _release(local_index: int) -> void:
	_arena_holds.erase(local_index)
	_hold_ticks.erase(router.get_device_id(local_index))
	_color_push.erase(local_index)
	_level_push.erase(local_index)
	router.unbind(local_index)
	_pending.erase(local_index)
	_joined.erase(local_index)
	_leaving.erase(local_index)
	_drop_on_join.erase(local_index)


## El registro cambio: los que esperaban respuesta y ya estan dentro quedan confirmados; los que
## estaban dentro y ya no estan sueltan su dispositivo.
func _on_registry_changed() -> void:
	if router == null:
		return
	var peer_id: int = NetManager.get_local_peer_id()
	for local_index: int in router.get_bound_indexes():
		if router.get_device_kind(local_index) == InputRouter.DeviceKind.SCRIPT:
			continue
		var player_id: int = PlayerRegistry.find_player(peer_id, local_index)
		if player_id == PlayerRegistry.NO_PLAYER:
			if _joined.has(local_index):
				_release(local_index)
			continue
		_joined[local_index] = true
		_pending.erase(local_index)
		if _drop_on_join.has(local_index):
			_drop_on_join.erase(local_index)
			_request_leave(local_index)


## El host rechazo una peticion de este PC. Las respuestas llegan en el orden de las peticiones, asi
## que un alta rechazada es la mas antigua que seguia esperando.
func _on_request_denied(request_kind: int) -> void:
	if router == null:
		return
	if request_kind == Protocol.Request.ADD_PLAYER and not _pending.is_empty():
		var local_index: int = _pending[0]
		var kind: InputRouter.DeviceKind = router.get_device_kind(local_index)
		var device_id: int = router.get_device_id(local_index)
		_release(local_index)
		join_refused.emit(kind, device_id)
	elif request_kind == Protocol.Request.REMOVE_PLAYER:
		# La baja no se hizo: se podra volver a pedir.
		_leaving.clear()


## Se acabo la sesion: el registro queda vacio y las peticiones en camino ya no tendran respuesta.
func _on_session_ended(_reason: StringName) -> void:
	if router == null:
		return
	for local_index: int in router.get_bound_indexes():
		if _pending.has(local_index) or _joined.has(local_index):
			_release(local_index)
	_pending.clear()


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	# Un mando que aparece (o vuelve) tiene que ensenar otra vez su stick en reposo.
	_pad_rested.erase(device)
	if not connected and not _lost_pads.has(device):
		_lost_pads.append(device)


class Press:
	var kind: InputRouter.DeviceKind
	var device_id: int
	var action: DeviceJoin.Action


	func _init(
		p_kind: InputRouter.DeviceKind,
		p_device_id: int,
		p_action: DeviceJoin.Action,
	) -> void:
		kind = p_kind
		device_id = p_device_id
		action = p_action
