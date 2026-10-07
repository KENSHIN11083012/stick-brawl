class_name DeviceJoin
extends Node
## Unirse y salir pulsando un boton. Mientras `join_enabled` esta activo (sera el lobby; hoy lo activa
## la partida de prueba de Main), un dispositivo que no maneja a nadie y pulsa su boton de unirse
## reserva el indice local libre mas bajo, queda enlazado en InputRouter y pide un hueco al host con
## PlayerRegistry.request_add_player. Si el host lo rechaza (no hay hueco), el dispositivo vuelve a
## quedar libre y puede intentarlo mas tarde. Un dispositivo que ya maneja a alguien y pulsa su
## boton de salir pide la baja de su jugador.
##
##   unirse   KB1: Espacio o F      KB2: Enter o numerico 1     mando: A o Start
##   salir    KB1: Esc              KB2: Retroceso              mando: Back, o B mantenido 0.5 s
##
## El enlace de un dispositivo dura lo que dure su jugador en el registro: cuando el jugador sale
## (lo pidio, lo quito el host, se acabo la sesion), el dispositivo queda libre. Si un mando se
## desconecta, su jugador se da de baja, con `join_enabled` o sin el; los demas no se enteran.
##
## Todo esto es de este PC: por la red solo viajan las peticiones de alta y baja de siempre.
## Los botones se apuntan al llegar (_input) y se atienden en el tick de fisica siguiente, en orden.

## Ese dispositivo quiso unirse y no pudo: ya hay 4 jugadores en este PC, o el host no tiene hueco.
signal join_refused(kind: InputRouter.DeviceKind, device_id: int)

const KB1_JOIN_KEYS: Array[Key] = [KEY_SPACE, KEY_F]
const KB2_JOIN_KEYS: Array[Key] = [KEY_ENTER, KEY_KP_ENTER, KEY_KP_1]
const KB1_LEAVE_KEYS: Array[Key] = [KEY_ESCAPE]
const KB2_LEAVE_KEYS: Array[Key] = [KEY_BACKSPACE]
const PAD_JOIN_BUTTONS: Array[JoyButton] = [JOY_BUTTON_A, JOY_BUTTON_START]
const PAD_LEAVE_BUTTON: JoyButton = JOY_BUTTON_BACK
## Mantener este boton LEAVE_HOLD_TICKS seguidos tambien es salir (0.5 s a 120 ticks por segundo).
const PAD_LEAVE_HOLD_BUTTON: JoyButton = JOY_BUTTON_B
const LEAVE_HOLD_TICKS: int = 60

## Se atienden los botones de unirse y de salir. Apagado, no hacen nada.
var join_enabled: bool = false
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
	if not join_enabled or not event.is_pressed() or event.is_echo():
		return
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null:
		var key: Key = key_event.physical_keycode
		if KB1_JOIN_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB1, 0, false))
		elif KB2_JOIN_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB2, 0, false))
		elif KB1_LEAVE_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB1, 0, true))
		elif KB2_LEAVE_KEYS.has(key):
			_presses.append(Press.new(InputRouter.DeviceKind.KB2, 0, true))
		return
	var button_event: InputEventJoypadButton = event as InputEventJoypadButton
	if button_event != null:
		if PAD_JOIN_BUTTONS.has(button_event.button_index):
			_presses.append(Press.new(InputRouter.DeviceKind.PAD, button_event.device, false))
		elif button_event.button_index == PAD_LEAVE_BUTTON:
			_presses.append(Press.new(InputRouter.DeviceKind.PAD, button_event.device, true))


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
		return
	for press: Press in presses:
		var local_index: int = router.find_device(press.kind, press.device_id)
		if press.leave:
			if local_index != InputRouter.NO_INDEX:
				_request_leave(local_index)
		elif local_index == InputRouter.NO_INDEX:
			# Si ya maneja a alguien (o espera respuesta), pulsar otra vez no crea otro jugador.
			join_device(press.kind, press.device_id)
	_count_leave_holds()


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


## Deja libre un indice local: su dispositivo ya no maneja a nadie.
func _release(local_index: int) -> void:
	_hold_ticks.erase(router.get_device_id(local_index))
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
	if not connected and not _lost_pads.has(device):
		_lost_pads.append(device)


class Press:
	var kind: InputRouter.DeviceKind
	var device_id: int
	var leave: bool


	func _init(p_kind: InputRouter.DeviceKind, p_device_id: int, p_leave: bool) -> void:
		kind = p_kind
		device_id = p_device_id
		leave = p_leave
