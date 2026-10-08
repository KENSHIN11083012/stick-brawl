class_name InputRouter
extends Node
## Reparte los dispositivos de este PC entre sus jugadores locales. Guarda, por cada indice local
## (0-3), que dispositivo lo maneja y el PlayerInput que ese dispositivo rellena, y lee todos los
## dispositivos enlazados una vez por tick de fisica, antes de que procese ningun stickman.
##
## Va en Main como primer hijo: asi procesa despues del escenario de prueba y de Main, y antes que
## los stickmen (que cuelgan de World). Los enlaces son de este PC y nunca viajan por red; que
## player_id le toca a cada indice local lo dice PlayerRegistry.
##
## Dispositivos: KB1 y KB2 (las dos mitades del teclado, ver KeyboardInputProvider), PAD (un mando,
## por su `device`) y SCRIPT (un guion de test). Cada dispositivo maneja como mucho a un jugador:
## maximo 2 jugadores de teclado y 4 en total.
##
## El raton es de KB1 y de nadie mas: sus botones (atacar y bloquear) y el apuntado. El jugador de
## KB1 apunta desde su centro hacia el cursor, las dos cosas en coordenadas del mundo: el cursor se
## pasa de la pantalla al mundo con la transformacion del lienzo (la camara se mueve y hace zoom),
## en cada tick. Donde esta el jugador no lo sabe este nodo: se lo pregunta a `aim_origin_source`,
## que pone Main. Mientras el raton no se haya movido nunca (o el jugador no este en juego), KB1
## apunta como KB2: hacia la ultima direccion de movimiento.
##
## Mandos: en cada tick, antes de leer a nadie, PadCalibration ve una lectura de todos los mandos
## (asi aprende el reposo de un stick con desvio); el primer boton de un mando y su enlace con un
## jugador son los momentos en que lo aprende. Con --scenario y sin --real-pads los mandos de verdad
## se silencian y sus eventos se descartan: solo cuentan los simulados (ver PadState).

enum DeviceKind {
	NONE,
	KB1,
	KB2,
	PAD,
	SCRIPT,
}

const MAX_LOCAL_PLAYERS: int = Protocol.MAX_PLAYERS
const NO_INDEX: int = -1
const NO_DEVICE: int = -1
## Con el cursor a menos de esto (px del mundo) del centro del jugador, el apuntado no cambia: tan
## cerca, un pixel de raton le daria la vuelta.
const MOUSE_AIM_DEADZONE: float = 4.0
## Lo que devuelve `aim_origin_source` cuando ese jugador no esta en juego.
const NO_ORIGIN: Vector2 = Vector2.INF

## Entrada bloqueada (cuenta atras de la ronda): mientras dura, ningun dispositivo se lee y todas
## las entradas quedan vacias. Al desbloquear, lo que siga pulsado no cuenta hasta soltarlo (los
## botones; la direccion de movimiento se lee tal cual esta).
var frozen: bool = false:
	set = set_frozen
## Entrada en suspenso (el menu de la partida esta abierto en este PC): mientras dura, igual que con
## `frozen`, ningun dispositivo se lee y todas las entradas quedan vacias. Al reanudar, nada de lo
## que siga pulsado cuenta hasta soltarlo: ni los botones ni la direccion de movimiento (aqui lo
## pulsado era para el menu, no para el juego; cada dispositivo vuelve a mover cuando pasa por
## "sin direccion").
var suspended: bool = false:
	set = set_suspended
## De donde sale el apuntado con raton: una funcion `(player_id: int) -> Vector2` que devuelve el
## punto del mundo desde el que apunta ese jugador, o NO_ORIGIN si no esta en juego. La pone quien
## conoce a los jugadores (Main); sin ella, el raton no apunta.
var aim_origin_source: Callable = Callable()

## Un enlace por indice local; null = libre.
var _bindings: Array[Binding] = []
## `device` del ultimo evento de teclado recibido (16 en Godot 4.7), o NO_DEVICE. Solo informa.
var _keyboard_device: int = NO_DEVICE
## Donde esta el cursor, en coordenadas de pantalla (las del viewport), segun el ultimo evento de
## raton; y si ha llegado alguno.
var _mouse_position: Vector2 = Vector2.ZERO
var _mouse_seen: bool = false


func _init() -> void:
	_bindings.resize(MAX_LOCAL_PLAYERS)


func _ready() -> void:
	PlayerRegistry.changed.connect(_sync_player_ids)
	PadState.mute_real_pads()
	# Con un metodo, no con una lambda: una lambda conectada a una senal de Input cuelga Godot al salir.
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_connection_changed):
		Input.joy_connection_changed.disconnect(_on_joy_connection_changed)


func _physics_process(_delta: float) -> void:
	poll_tick(Engine.get_physics_frames())


func _input(event: InputEvent) -> void:
	if not PadState.accepts(event):
		return
	if event is InputEventJoypadButton and event.is_pressed():
		PadCalibration.note_button(event.device)
	if event is InputEventKey:
		_keyboard_device = event.device
	var mouse_event: InputEventMouse = event as InputEventMouse
	if mouse_event != null:
		_mouse_position = mouse_event.position
		_mouse_seen = true
	for binding: Binding in _bindings:
		if binding != null:
			binding.provider.handle_event(event)


## Enlaza un teclado o un mando con un indice local. Devuelve false si el indice no existe o esta
## ocupado, o si ese dispositivo ya maneja a otro jugador. `device_id` solo cuenta para PAD.
func bind_device(local_index: int, kind: DeviceKind, device_id: int = 0) -> bool:
	var provider: InputProvider = null
	match kind:
		DeviceKind.KB1:
			provider = KeyboardInputProvider.new(KeyboardInputProvider.Layout.KB1)
		DeviceKind.KB2:
			provider = KeyboardInputProvider.new(KeyboardInputProvider.Layout.KB2)
		DeviceKind.PAD:
			provider = GamepadInputProvider.new(device_id)
		_:
			return false
	var id: int = device_id if kind == DeviceKind.PAD else 0
	if find_device(kind, id) != NO_INDEX:
		return false
	if not _bind(local_index, kind, id, provider):
		return false
	if kind == DeviceKind.PAD:
		PadCalibration.note_join(id)
	return true


## Enlaza un guion de test (o cualquier otro proveedor) con un indice local.
func bind_script(local_index: int, provider: InputProvider) -> bool:
	return provider != null and _bind(local_index, DeviceKind.SCRIPT, local_index, provider)


func unbind(local_index: int) -> void:
	if _is_index(local_index):
		_bindings[local_index] = null


func unbind_all() -> void:
	_bindings.fill(null)


func is_bound(local_index: int) -> bool:
	return _is_index(local_index) and _bindings[local_index] != null


## Indice local que maneja ese dispositivo, o NO_INDEX si no maneja a nadie.
func find_device(kind: DeviceKind, device_id: int = 0) -> int:
	for local_index: int in MAX_LOCAL_PLAYERS:
		var binding: Binding = _bindings[local_index]
		if binding != null and binding.kind == kind and binding.device_id == device_id:
			return local_index
	return NO_INDEX


## Indice local libre mas bajo, o NO_INDEX si ya hay 4 jugadores locales.
func get_free_index() -> int:
	return _bindings.find(null)


func get_bound_indexes() -> PackedInt32Array:
	var indexes: PackedInt32Array = PackedInt32Array()
	for local_index: int in MAX_LOCAL_PLAYERS:
		if _bindings[local_index] != null:
			indexes.append(local_index)
	return indexes


func get_device_kind(local_index: int) -> DeviceKind:
	return _bindings[local_index].kind if is_bound(local_index) else DeviceKind.NONE


func get_device_id(local_index: int) -> int:
	return _bindings[local_index].device_id if is_bound(local_index) else NO_DEVICE


## Entrada del jugador local con ese indice, o null si no tiene dispositivo.
func get_input(local_index: int) -> PlayerInput:
	return _bindings[local_index].input if is_bound(local_index) else null


## Entrada del jugador `player_id` si es de este PC y tiene dispositivo; si no, null.
func get_player_input(player_id: int) -> PlayerInput:
	if not PlayerRegistry.is_local(player_id):
		return null
	var input: PlayerInput = get_input(PlayerRegistry.get_local_index(player_id))
	if input != null:
		input.player_id = player_id
	return input


## Deja la entrada de un jugador local como recien creada: sin direccion, sin botones, y los que
## tenga pulsados ahora no cuentan hasta que los suelte. Para cuando aparece o reaparece.
func reset_input(local_index: int) -> void:
	if is_bound(local_index):
		_bindings[local_index].input.clear()
		_bindings[local_index].provider.reset()


func reset_player(player_id: int) -> void:
	if PlayerRegistry.is_local(player_id):
		reset_input(PlayerRegistry.get_local_index(player_id))


## Lee todos los dispositivos enlazados para el tick `tick`. Lo llama _physics_process; los tests
## pueden llamarlo a mano.
func poll_tick(tick: int) -> void:
	PadCalibration.observe_all()
	for binding: Binding in _bindings:
		if binding == null:
			continue
		if frozen or suspended:
			binding.input.clear()
		else:
			binding.input.end_tick()
			binding.provider.poll(binding.input, tick)
			if binding.move_muted:
				# La direccion que venia pulsada del menu no cuenta hasta soltarla.
				if binding.input.move == Vector2.ZERO:
					binding.move_muted = false
				else:
					binding.input.move = Vector2.ZERO
					binding.input.aim = Vector2.ZERO
			if binding.kind == DeviceKind.KB1:
				_aim_with_mouse(binding.input)


func set_frozen(value: bool) -> void:
	if frozen == value:
		return
	frozen = value
	for binding: Binding in _bindings:
		if binding != null:
			binding.input.clear()
			binding.provider.reset()


func set_suspended(value: bool) -> void:
	if suspended == value:
		return
	suspended = value
	for binding: Binding in _bindings:
		if binding != null:
			binding.input.clear()
			binding.provider.reset()
			binding.move_muted = not suspended


## Verdadero si ya llego algun evento de raton (hasta entonces KB1 apunta con el movimiento).
func has_mouse() -> bool:
	return _mouse_seen


## Donde esta el cursor en la pantalla (coordenadas del viewport), segun el ultimo evento de raton.
func get_mouse_screen_position() -> Vector2:
	return _mouse_position


## Donde esta el cursor en el mundo ahora mismo, con la camara donde este.
func get_mouse_world_position() -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * _mouse_position


## Punto del mundo desde el que apunta ese jugador, o NO_ORIGIN si no esta en juego o nadie lo dice.
func get_aim_origin(player_id: int) -> Vector2:
	if not aim_origin_source.is_valid():
		return NO_ORIGIN
	var origin: Variant = aim_origin_source.call(player_id)
	return origin if origin is Vector2 else NO_ORIGIN


## `device` del ultimo evento de teclado visto, o NO_DEVICE si aun no hubo ninguno.
func get_keyboard_device() -> int:
	return _keyboard_device


## Los enlaces en texto: "0:KB1 1:PAD0 2:- 3:-".
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for local_index: int in MAX_LOCAL_PLAYERS:
		var binding: Binding = _bindings[local_index]
		var device: String = "-"
		if binding != null:
			device = device_name(binding.kind, binding.device_id)
		parts.append("%d:%s" % [local_index, device])
	return " ".join(parts)


## Reposo aprendido de los sticks de un mando (0 donde no hay): izquierdo X e Y, derecho X e Y.
func get_rest_bias(device_id: int) -> PackedFloat32Array:
	return PadCalibration.get_rest_bias(device_id)


## Los mandos con desvio, en texto: "PAD0 reposo -0.81 0.00 0.00 0.00" ("?" = eje que aun no es de
## fiar y vale 0). "" si no hay ninguno.
func describe_pads() -> String:
	return PadCalibration.describe_all()


static func device_name(kind: DeviceKind, device_id: int = 0) -> String:
	match kind:
		DeviceKind.KB1:
			return "KB1"
		DeviceKind.KB2:
			return "KB2"
		DeviceKind.PAD:
			return "PAD%d" % device_id
		DeviceKind.SCRIPT:
			return "SCRIPT"
	return "-"


func _bind(local_index: int, kind: DeviceKind, device_id: int, provider: InputProvider) -> bool:
	if not _is_index(local_index) or _bindings[local_index] != null:
		return false
	var binding: Binding = Binding.new()
	binding.kind = kind
	binding.device_id = device_id
	binding.provider = provider
	binding.input.player_id = PlayerRegistry.find_player(
		NetManager.get_local_peer_id(),
		local_index,
	)
	# Lo que este pulsado al enlazar (el boton de unirse) no cuenta hasta que se suelte.
	provider.reset()
	_bindings[local_index] = binding
	return true


## Apuntado del jugador de KB1: desde su centro hacia el cursor. Si no se sabe donde esta el cursor
## o donde esta el jugador, se queda el que puso el teclado.
func _aim_with_mouse(input: PlayerInput) -> void:
	if not _mouse_seen or not is_inside_tree():
		return
	var origin: Vector2 = get_aim_origin(input.player_id)
	if not origin.is_finite():
		return
	var offset: Vector2 = get_mouse_world_position() - origin
	if offset.length() >= MOUSE_AIM_DEADZONE:
		input.aim = offset.normalized()


## Se conecto un mando: en las pruebas sin mandos de verdad, se silencia como los demas.
func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if connected:
		PadState.mute_real_pads()


## El registro cambio: cada entrada apunta al player_id que tiene ahora su indice local.
func _sync_player_ids() -> void:
	var peer_id: int = NetManager.get_local_peer_id()
	for local_index: int in MAX_LOCAL_PLAYERS:
		if _bindings[local_index] != null:
			_bindings[local_index].input.player_id = PlayerRegistry.find_player(
				peer_id,
				local_index,
			)


func _is_index(local_index: int) -> bool:
	return local_index >= 0 and local_index < MAX_LOCAL_PLAYERS


class Binding:
	var kind: DeviceKind = DeviceKind.NONE
	var device_id: int = 0
	var provider: InputProvider = null
	var input: PlayerInput = PlayerInput.new()
	## La direccion de movimiento no cuenta hasta que el dispositivo la suelte (ver `suspended`).
	var move_muted: bool = false
