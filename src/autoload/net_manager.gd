extends Node
## Sesion de red y unico punto de paso de todos los mensajes (unico script del proyecto con @rpc).
## No sabe nada de jugadores ni de reglas: transporta peticiones, eventos y estado, y avisa con senales.
##
## - Peticion: de cualquier peer al host. En partida local (o en el propio host) se ejecuta en el acto.
## - Evento: del host a todos, numerado sin huecos; o a un solo peer, sin numerar (seq = 0).
## - Estado: snapshots no fiables; los clientes envian al host y el host reenvia.
## En modo local Godot usa OfflineMultiplayerPeer (id 1, es "servidor"): el juego local ejecuta
## exactamente el mismo codigo que el host.

enum Mode {
	OFFLINE,
	HOSTING,
	CONNECTING,
	CLIENT,
}

## La sesion empezo: HOSTING al hostear, CLIENT cuando el host acepto el saludo.
signal session_started(mode: Mode)
## La sesion termino y se volvio al modo local. Motivos: left, connect_failed, host_closed, version_mismatch.
signal session_ended(reason: StringName)
## (Host) Un peer conecto y su saludo de version es valido.
signal peer_joined(peer_id: int)
## (Host) Se fue un peer que habia sido aceptado.
signal peer_left(peer_id: int)
## (Host o local) Llego una peticion. `sender` es el peer que la envia (1 si es local).
signal request_received(sender: int, kind: int, data: PackedByteArray)
## Llego un evento del host. `seq` es 0 si se envio solo a este peer.
signal event_received(seq: int, kind: int, data: PackedByteArray)
## Llego un paquete de estado. `sender` es el peer que lo envia.
signal state_received(sender: int, data: PackedByteArray)

const HOST_PEER_ID: int = 1
## Tiempo que tiene un peer recien conectado para enviar un saludo valido antes de ser expulsado.
const HELLO_TIMEOUT_MS: int = 3000
const REASON_LEFT: StringName = &"left"
const REASON_CONNECT_FAILED: StringName = &"connect_failed"
const REASON_HOST_CLOSED: StringName = &"host_closed"
const REASON_VERSION_MISMATCH: StringName = &"version_mismatch"

var mode: Mode = Mode.OFFLINE
var clock: NetClock = NetClock.new()
## Version de protocolo que anuncia este proceso. Solo se cambia en pruebas.
var protocol_version: int = Protocol.VERSION

var _transport: Transport = EnetTransport.new()
var _last_event_seq: int = 0
var _accepted_peers: PackedInt32Array = PackedInt32Array()
## Peers conectados que aun no han saludado: peer_id -> hora limite (reloj local, ms).
var _pending_peers: Dictionary[int, int] = { }
var _rejected_requests: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	clock.start_as_reference(Time.get_ticks_msec())
	# Estrella pura: los clientes solo conocen al host y todo reenvio lo hace el juego. Con el reenvio
	# automatico de Godot, el host avisa a cada cliente de las entradas y salidas de los demas, y si
	# dos se van a la vez intenta avisar al que ya no esta (queda como error en el registro).
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _process(_delta: float) -> void:
	var local_ms: int = Time.get_ticks_msec()
	clock.update()
	if mode == Mode.CLIENT and clock.should_ping(local_ms):
		_rx_ping.rpc_id(HOST_PEER_ID, local_ms)
	if mode == Mode.HOSTING:
		_expel_silent_peers(local_ms)


func _notification(what: int) -> void:
	# Al cerrar la ventana, avisar a los demas en vez de dejar que esperen a un tiempo de espera.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and mode != Mode.OFFLINE:
		leave()


## Empieza a hostear. `bind_ip`: "*" para todas las interfaces, "127.0.0.1" para solo esta maquina.
func host(port: int = Protocol.DEFAULT_PORT, bind_ip: String = "*") -> Error:
	if mode != Mode.OFFLINE:
		return ERR_ALREADY_IN_USE
	var peer: MultiplayerPeer = _transport.create_host(port, bind_ip, Protocol.MAX_REMOTE_PEERS)
	if peer == null:
		return ERR_CANT_CREATE
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOSTING
	_last_event_seq = 0
	clock.start_as_reference(Time.get_ticks_msec())
	session_started.emit(mode)
	return OK


## Empieza a conectarse a un host. La sesion no esta lista hasta la senal session_started(CLIENT).
func join(address: String, port: int = Protocol.DEFAULT_PORT) -> Error:
	if mode != Mode.OFFLINE:
		return ERR_ALREADY_IN_USE
	var peer: MultiplayerPeer = _transport.create_client(address, port)
	if peer == null:
		return ERR_CANT_CREATE
	multiplayer.multiplayer_peer = peer
	mode = Mode.CONNECTING
	clock.start_as_follower()
	return OK


## Cierra la sesion y vuelve al modo local. Siempre deja un OfflineMultiplayerPeer, nunca null.
func leave(reason: StringName = REASON_LEFT) -> void:
	if mode == Mode.OFFLINE:
		return
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.OFFLINE
	_accepted_peers.clear()
	_pending_peers.clear()
	_last_event_seq = 0
	clock.start_as_reference(Time.get_ticks_msec())
	session_ended.emit(reason)


## Verdadero si este proceso decide las reglas: hosteando o en partida local.
func is_host() -> bool:
	return mode == Mode.OFFLINE or mode == Mode.HOSTING


func is_online() -> bool:
	return mode == Mode.HOSTING or mode == Mode.CLIENT


func get_local_peer_id() -> int:
	return multiplayer.get_unique_id()


## (Host) Peers remotos aceptados.
func get_peers() -> PackedInt32Array:
	return _accepted_peers.duplicate()


## Hora comun de la partida (ms). Ver NetClock.
func now_ms() -> int:
	return clock.get_time_ms(Time.get_ticks_msec())


func get_transport_name() -> String:
	return _transport.get_display_name()


## Bytes enviados desde la ultima llamada (con cabeceras del transporte), o -1 si no se sabe.
func pop_sent_bytes() -> int:
	return _transport.pop_sent_bytes(multiplayer.multiplayer_peer) if is_online() else -1


func is_offline_peer() -> bool:
	return multiplayer.multiplayer_peer is OfflineMultiplayerPeer


func get_rejected_request_count() -> int:
	return _rejected_requests


## Envia una peticion al host. En partida local o en el propio host se ejecuta en el acto.
func send_request(kind: int, data: PackedByteArray = PackedByteArray()) -> void:
	if mode == Mode.CONNECTING and kind != Protocol.Request.HELLO:
		return
	_rx_request.rpc_id(HOST_PEER_ID, kind, data)


## (Host) Difunde un evento numerado a todos, incluido el propio host.
func broadcast_event(kind: int, data: PackedByteArray = PackedByteArray()) -> void:
	if not is_host():
		push_error("NetManager: solo el host difunde eventos")
		return
	_last_event_seq += 1
	for peer_id: int in _accepted_peers:
		if _can_send_to(peer_id):
			_rx_event.rpc_id(peer_id, _last_event_seq, kind, data)
	_rx_event(_last_event_seq, kind, data)


## (Host) Envia un evento sin numerar a un solo peer (respuestas directas: bienvenida, denegaciones).
func send_event_to(peer_id: int, kind: int, data: PackedByteArray = PackedByteArray()) -> void:
	if not is_host():
		push_error("NetManager: solo el host envia eventos")
		return
	if peer_id == get_local_peer_id():
		_rx_event(Protocol.SEQ_DIRECT, kind, data)
	elif _can_send_to(peer_id):
		_rx_event.rpc_id(peer_id, Protocol.SEQ_DIRECT, kind, data)


## (Cliente) Envia estado no fiable al host. En el host o en local no hace nada: no se envia a si mismo.
func send_state_to_host(data: PackedByteArray) -> void:
	if mode != Mode.CLIENT:
		return
	if data.size() > Protocol.MAX_UNRELIABLE_BYTES:
		push_error("NetManager: paquete de estado de %d bytes" % data.size())
		return
	_rx_state_up.rpc_id(HOST_PEER_ID, data)


## (Host) Envia estado no fiable a un peer.
func send_state_to_peer(peer_id: int, data: PackedByteArray) -> void:
	if mode != Mode.HOSTING or not _accepted_peers.has(peer_id) or not _can_send_to(peer_id):
		return
	if data.size() > Protocol.MAX_UNRELIABLE_BYTES:
		push_error("NetManager: paquete de estado de %d bytes" % data.size())
		return
	_rx_state_down.rpc_id(peer_id, data)


## Falso si la conexion con ese peer ya se cerro aunque Godot aun no haya avisado. Pasa cuando dos
## peers se van en el mismo instante: al atender la salida del primero, el segundo sigue en la lista.
## Enviarle algo no hace dano, pero Godot lo registra como error.
func _can_send_to(peer_id: int) -> bool:
	return _transport.is_peer_connected(multiplayer.multiplayer_peer, peer_id)

# --- Los 6 RPC. Firmas congeladas: no cambiarlas nunca; los canales van como literal. ---


@rpc("any_peer", "call_local", "reliable", 0)
func _rx_request(kind: int, data: PackedByteArray) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if not is_host():
		return
	if kind == Protocol.Request.HELLO:
		_handle_hello(sender, data)
		return
	# El propio host (o la partida local) no necesita saludar; los remotos, si.
	if sender != HOST_PEER_ID and not _accepted_peers.has(sender):
		_rejected_requests += 1
		return
	request_received.emit(sender, kind, data)


@rpc("authority", "call_local", "reliable", 0)
func _rx_event(seq: int, kind: int, data: PackedByteArray) -> void:
	if seq == Protocol.SEQ_DIRECT:
		if kind == Protocol.Event.WELCOME:
			_handle_welcome(data)
		else:
			event_received.emit(seq, kind, data)
		return
	if mode == Mode.CONNECTING:
		# Eventos anteriores a la bienvenida: no son para este cliente.
		return
	if mode == Mode.CLIENT:
		if seq != _last_event_seq + 1:
			push_error("NetManager: hueco en los eventos (%d tras %d)" % [seq, _last_event_seq])
		_last_event_seq = seq
	event_received.emit(seq, kind, data)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _rx_state_up(data: PackedByteArray) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if mode != Mode.HOSTING or not _accepted_peers.has(sender):
		return
	state_received.emit(sender, data)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _rx_state_down(data: PackedByteArray) -> void:
	if mode != Mode.CLIENT:
		return
	state_received.emit(HOST_PEER_ID, data)


@rpc("any_peer", "call_remote", "unreliable", 2)
func _rx_ping(sent_local_ms: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if mode != Mode.HOSTING or not _accepted_peers.has(sender):
		return
	_rx_pong.rpc_id(sender, sent_local_ms, now_ms())


@rpc("authority", "call_remote", "unreliable", 2)
func _rx_pong(sent_local_ms: int, host_ms: int) -> void:
	if mode != Mode.CLIENT:
		return
	clock.on_pong(sent_local_ms, host_ms, Time.get_ticks_msec())

# --- Saludo de version ---


func _handle_hello(sender: int, data: PackedByteArray) -> void:
	if sender == HOST_PEER_ID:
		return
	var hello: Protocol.Hello = Protocol.decode_hello(data)
	# Se responde siempre, tambien si no coincide: asi el cliente puede decir que version tiene el host.
	var game_version: String = ProjectSettings.get_setting("application/config/version", "")
	send_event_to(
		sender,
		Protocol.Event.WELCOME,
		Protocol.encode_welcome(protocol_version, game_version, _last_event_seq),
	)
	if not hello.valid or hello.protocol != protocol_version or _accepted_peers.has(sender):
		# No aceptado: se queda en pendientes y sera expulsado si no se va por su cuenta.
		return
	_pending_peers.erase(sender)
	_accepted_peers.append(sender)
	_transport.tune_peer(multiplayer.multiplayer_peer, sender)
	peer_joined.emit(sender)


func _handle_welcome(data: PackedByteArray) -> void:
	if mode != Mode.CONNECTING:
		return
	var welcome: Protocol.Welcome = Protocol.decode_welcome(data)
	if not welcome.valid or welcome.protocol != protocol_version:
		# Se va el cliente (no espera a que lo expulsen) para poder mostrar el motivo.
		leave(REASON_VERSION_MISMATCH)
		return
	_last_event_seq = welcome.last_event_seq
	mode = Mode.CLIENT
	_transport.tune_peer(multiplayer.multiplayer_peer, HOST_PEER_ID)
	session_started.emit(mode)


func _expel_silent_peers(local_ms: int) -> void:
	for peer_id: int in _pending_peers.keys():
		if local_ms >= _pending_peers[peer_id]:
			_pending_peers.erase(peer_id)
			multiplayer.multiplayer_peer.disconnect_peer(peer_id)

# --- Senales del sistema de red de Godot ---


func _on_peer_connected(peer_id: int) -> void:
	if mode == Mode.HOSTING:
		_pending_peers[peer_id] = Time.get_ticks_msec() + HELLO_TIMEOUT_MS


func _on_peer_disconnected(peer_id: int) -> void:
	if mode != Mode.HOSTING:
		return
	_pending_peers.erase(peer_id)
	var index: int = _accepted_peers.find(peer_id)
	if index >= 0:
		_accepted_peers.remove_at(index)
		peer_left.emit(peer_id)


func _on_connected_to_server() -> void:
	if mode != Mode.CONNECTING:
		return
	var game_version: String = ProjectSettings.get_setting("application/config/version", "")
	send_request(Protocol.Request.HELLO, Protocol.encode_hello(protocol_version, game_version))


func _on_connection_failed() -> void:
	leave(REASON_CONNECT_FAILED)


func _on_server_disconnected() -> void:
	leave(REASON_HOST_CLOSED)
