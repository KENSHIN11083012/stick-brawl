extends Node
## Sesion de red y unico punto de paso de todos los mensajes (unico script del proyecto con @rpc).
## No sabe nada de jugadores ni de reglas: transporta peticiones, eventos y estado, y avisa con senales.
##
## - Peticion: de cualquier peer al host. En partida local (o en el propio host) se ejecuta en el acto.
## - Evento: del host a todos, numerado sin huecos; o a un solo peer, sin numerar (seq = 0).
## - Estado: snapshots no fiables; los clientes envian al host y el host reenvia.
## Con --net-sim=<lag_ms>,<jitter_ms>,<perdida_%> lo que llega de OTROS peers pasa antes por NetSim
## (retraso y perdida simulados) y se entrega desde _process. Lo local nunca se retrasa.
## En modo local Godot usa OfflineMultiplayerPeer (id 1, es "servidor"): el juego local ejecuta
## exactamente el mismo codigo que el host.
##
## Admision: mientras quien lleva las reglas lo pida (set_join_refusal: la partida ya salio del lobby),
## el host responde al saludo de un peer nuevo con una despedida (GOODBYE) en vez de aceptarlo, y ese
## peer cierra su sesion con el motivo. Igual con un peer ya aceptado al que el host echa
## (host_kick_peer). Se despide en vez de cortar la conexion para que el otro pueda mostrar el motivo.
##
## Caidas bruscas (un proceso muere sin despedirse): ademas del aviso del transporte, que con ENet
## tarda entre 3 y mas de 6 s, SilenceWatch da por caido a quien lleva 4 s sin enviar nada. El host
## expulsa a ese cliente (peer_left); el cliente cierra la sesion con el motivo host_closed.

enum Mode {
	OFFLINE,
	HOSTING,
	CONNECTING,
	CLIENT,
}

## A cual de los 6 RPC pertenece un mensaje que espera en el simulador de red.
enum Route {
	REQUEST,
	EVENT,
	STATE_UP,
	STATE_DOWN,
	PING,
	PONG,
}

## La sesion empezo: HOSTING al hostear, CLIENT cuando el host acepto el saludo.
signal session_started(mode: Mode)
## La sesion termino y se volvio al modo local. Motivos: left, connect_failed, host_closed,
## version_mismatch, match_in_progress, load_timeout, kicked.
## host_closed vale tanto si el host cerro la partida como si dejo de responder (no se distinguen).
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
## (Cliente) Tiempo maximo desde join() hasta que el host acepta el saludo. Pasado ese tiempo la
## sesion termina con connect_failed. El transporte tambien se rinde, pero mucho mas tarde: con ENet,
## conectar a una direccion donde nadie escucha tarda mas de 10 s en fallar.
const CONNECT_TIMEOUT_MS: int = 8000
const REASON_LEFT: StringName = &"left"
const REASON_CONNECT_FAILED: StringName = &"connect_failed"
const REASON_HOST_CLOSED: StringName = &"host_closed"
const REASON_VERSION_MISMATCH: StringName = &"version_mismatch"
## El host no admite a nadie nuevo: la partida ya salio del lobby.
const REASON_MATCH_IN_PROGRESS: StringName = &"match_in_progress"
## El host echo a este peer porque no aviso a tiempo de que tenia el nivel cargado.
const REASON_LOAD_TIMEOUT: StringName = &"load_timeout"
## El host echo a este peer por un motivo que esta version no conoce.
const REASON_KICKED: StringName = &"kicked"
## Lo que tiene un peer despedido para irse por su cuenta antes de que el host corte su conexion.
const KICK_GRACE_MS: int = 1000
const NO_REFUSAL: int = 0
const TICKS_PER_SECOND: int = 120
const NOT_PAUSED: int = -1

var mode: Mode = Mode.OFFLINE
var clock: NetClock = NetClock.new()
## Version de protocolo que anuncia este proceso. Solo se cambia en pruebas.
var protocol_version: int = Protocol.VERSION

## El transporte de la sesion: ENet salvo que se pida otro para la siguiente (use_transport, p. ej. EOS en
## la sala por internet); al cerrar la sesion vuelve a ENet.
var _transport: Transport = EnetTransport.new()
var _last_event_seq: int = 0
var _accepted_peers: PackedInt32Array = PackedInt32Array()
## Peers conectados que aun no han saludado: peer_id -> hora limite (reloj local, ms).
var _pending_peers: Dictionary[int, int] = { }
var _rejected_requests: int = 0
var _net_sim: NetSim = NetSim.new()
var _net_sim_seed: int = NetSim.DEFAULT_SEED
## Cambia cada vez que empieza o termina una sesion: lo que quedaba por entregar de la anterior se tira.
var _session_serial: int = 0
var _sent_bytes_total: int = 0
var _sent_bytes_mark: int = 0
## Cuanto lleva callado cada peer del que se espera trafico: los clientes aceptados (host) o el host (cliente).
var _silence: SilenceWatch = SilenceWatch.new()
var _last_process_ms: int = 0
var _connect_started_ms: int = 0
## (Host) Motivo (Protocol.Goodbye) con el que se despide a quien salude ahora, o NO_REFUSAL.
var _join_refusal: int = NO_REFUSAL
var _refused_joins: int = 0
## Con --tick-clock el reloj de referencia cuenta ticks de fisica en vez de tiempo real: en las
## corridas de un proceso con --fixed-fps el juego va mas deprisa que el reloj de la maquina, y asi
## 3 s de partida son siempre 360 ticks.
var _tick_clock: bool = false
## Pausa de la partida en este PC (solo en local, ver set_clock_frozen): ms del reloj local que se
## llevan acumulados en pausas, y hora local en que empezo la pausa en curso (NOT_PAUSED = sin pausa).
var _paused_total_ms: int = 0
var _pause_started_ms: int = NOT_PAUSED


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tick_clock = CmdArgs.has_flag("tick-clock")
	clock.start_as_reference(_reference_local_ms())
	_configure_net_sim_from_args()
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
	var elapsed_ms: int = local_ms - _last_process_ms
	_last_process_ms = local_ms
	_deliver_due(local_ms)
	clock.update()
	if mode == Mode.CLIENT and clock.should_ping(local_ms):
		_rx_ping.rpc_id(HOST_PEER_ID, local_ms)
	if mode == Mode.HOSTING:
		_expel_silent_peers(local_ms)
	if is_online():
		_drop_silent_peers(elapsed_ms)
	elif mode == Mode.CONNECTING and local_ms - _connect_started_ms > CONNECT_TIMEOUT_MS:
		leave(REASON_CONNECT_FAILED)


func _notification(what: int) -> void:
	# Al cerrar la ventana, avisar a los demas en vez de dejar que esperen a un tiempo de espera.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and mode != Mode.OFFLINE:
		leave()


## Empieza a hostear. `bind_ip`: "*" para todas las interfaces, "127.0.0.1" para solo esta maquina.
func host(port: int = Protocol.DEFAULT_PORT, bind_ip: String = "*") -> Error:
	if mode != Mode.OFFLINE:
		return ERR_ALREADY_IN_USE
	set_clock_frozen(false)
	var peer: MultiplayerPeer = _transport.create_host(port, bind_ip, Protocol.MAX_REMOTE_PEERS)
	if peer == null:
		_transport = EnetTransport.new()
		return ERR_CANT_CREATE
	multiplayer.multiplayer_peer = peer
	mode = Mode.HOSTING
	_begin_session()
	_last_event_seq = 0
	clock.start_as_reference(_reference_local_ms())
	session_started.emit(mode)
	return OK


## Empieza a conectarse a un host. La sesion no esta lista hasta la senal session_started(CLIENT).
func join(address: String, port: int = Protocol.DEFAULT_PORT) -> Error:
	if mode != Mode.OFFLINE:
		return ERR_ALREADY_IN_USE
	set_clock_frozen(false)
	var peer: MultiplayerPeer = _transport.create_client(address, port)
	if peer == null:
		_transport = EnetTransport.new()
		return ERR_CANT_CREATE
	multiplayer.multiplayer_peer = peer
	mode = Mode.CONNECTING
	_connect_started_ms = Time.get_ticks_msec()
	_begin_session()
	clock.start_as_follower()
	return OK


## Usa ese transporte para la siguiente sesion (host o join) en vez de ENet. Solo sin sesion abierta: con
## una, ERR_ALREADY_IN_USE. Al cerrar esa sesion se vuelve a ENet.
func use_transport(transport: Transport) -> Error:
	if mode != Mode.OFFLINE:
		return ERR_ALREADY_IN_USE
	_transport = transport if transport != null else EnetTransport.new()
	return OK


## Cierra la sesion y vuelve al modo local. Siempre deja un OfflineMultiplayerPeer, nunca null.
func leave(reason: StringName = REASON_LEFT) -> void:
	if mode == Mode.OFFLINE:
		return
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.OFFLINE
	_transport = EnetTransport.new()
	_begin_session()
	_accepted_peers.clear()
	_pending_peers.clear()
	_last_event_seq = 0
	clock.start_as_reference(_reference_local_ms())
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


## Ms que lleva sin enviar nada un peer del que se espera trafico (los clientes aceptados, si este proceso
## es el host; el host, si es un cliente), o -1 si no se le vigila. Solo lectura: lo usa ConnectionMarks.
func get_peer_silence_ms(peer_id: int) -> int:
	return _silence.get_silence_ms(peer_id)


## Hora comun de la partida (ms). Ver NetClock.
func now_ms() -> int:
	if clock.is_reference():
		return clock.get_time_ms(_reference_local_ms())
	return clock.get_time_ms(Time.get_ticks_msec())


## Congela (o suelta) la hora de la partida de este proceso: es la pausa de la partida en este PC.
## Solo en partida local (sin sesion de red); con sesion no hay pausa y pedirla no hace nada.
## Mientras esta congelada, now_ms() no avanza (ni el reloj de la ronda, ni las reapariciones, ni los
## cooldowns, ni las trampas, que se calculan con ella); al soltarla sigue desde ahi, sin salto.
func set_clock_frozen(frozen: bool) -> void:
	if frozen == is_clock_frozen():
		return
	if frozen and mode != Mode.OFFLINE:
		return
	var raw_ms: int = _raw_reference_ms()
	if frozen:
		_pause_started_ms = raw_ms
	else:
		_paused_total_ms += raw_ms - _pause_started_ms
		_pause_started_ms = NOT_PAUSED


func is_clock_frozen() -> bool:
	return _pause_started_ms != NOT_PAUSED


## (Host) Mientras `reason` (Protocol.Goodbye) no sea NO_REFUSAL, quien se conecte y salude recibe
## una despedida con ese motivo en vez de ser aceptado. Lo pone quien lleva las fases de partida.
## Al empezar o cerrar una sesion vuelve a NO_REFUSAL.
func set_join_refusal(reason: int) -> void:
	_join_refusal = reason


func get_join_refusal() -> int:
	return _join_refusal


## (Host) Saludos respondidos con una despedida en esta sesion.
func get_refused_join_count() -> int:
	return _refused_joins


## (Host) Echa de la sesion a un peer aceptado: le envia una despedida con el motivo
## (Protocol.Goodbye), deja de contarlo desde ya (peer_left) y, si pasado KICK_GRACE_MS no se ha ido
## por su cuenta, corta su conexion.
func host_kick_peer(peer_id: int, reason: int) -> void:
	var index: int = _accepted_peers.find(peer_id)
	if mode != Mode.HOSTING or index < 0:
		return
	send_event_to(peer_id, Protocol.Event.GOODBYE, Protocol.encode_goodbye(reason))
	_accepted_peers.remove_at(index)
	_silence.forget(peer_id)
	_net_sim.discard_sender(peer_id)
	_pending_peers[peer_id] = Time.get_ticks_msec() + KICK_GRACE_MS
	peer_left.emit(peer_id)


func get_transport_name() -> String:
	return _transport.get_display_name()


## Bytes enviados en esta sesion (con cabeceras del transporte). No pone nada a cero: lo pueden
## consultar varios a la vez (pantalla de depuracion, escenarios).
func get_sent_bytes_total() -> int:
	if is_online():
		var fresh: int = _transport.pop_sent_bytes(multiplayer.multiplayer_peer)
		if fresh > 0:
			_sent_bytes_total += fresh
	return _sent_bytes_total


## Bytes enviados desde la ultima llamada (con cabeceras del transporte), o -1 sin sesion de red.
func pop_sent_bytes() -> int:
	if not is_online():
		return -1
	var total: int = get_sent_bytes_total()
	var sent: int = total - _sent_bytes_mark
	_sent_bytes_mark = total
	return sent


func is_offline_peer() -> bool:
	return multiplayer.multiplayer_peer is OfflineMultiplayerPeer


func get_rejected_request_count() -> int:
	return _rejected_requests


## Ultimo evento numerado emitido (host) o recibido (cliente). Sin huecos, coincide en todos.
func get_last_event_seq() -> int:
	return _last_event_seq


## Simulador de mala red de este proceso (apagado si no se pidio con --net-sim).
func get_net_sim() -> NetSim:
	return _net_sim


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
	_handle_event(_last_event_seq, kind, data)


## (Host) Envia un evento sin numerar a un solo peer (respuestas directas: bienvenida, denegaciones).
func send_event_to(peer_id: int, kind: int, data: PackedByteArray = PackedByteArray()) -> void:
	if not is_host():
		push_error("NetManager: solo el host envia eventos")
		return
	if peer_id == get_local_peer_id():
		_handle_event(Protocol.SEQ_DIRECT, kind, data)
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
# Cada uno solo decide si el mensaje pasa antes por el simulador de red; el trabajo lo hace su
# _handle_*. Los eventos del propio host no pasan por _rx_event: van directos a _handle_event.


@rpc("any_peer", "call_local", "reliable", 0)
func _rx_request(kind: int, data: PackedByteArray) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	# Una peticion propia (host o partida local) no viene de la red: se ejecuta en el acto.
	var from_network: bool = sender != get_local_peer_id()
	if from_network:
		_silence.heard(sender)
	if from_network and _hold(NetSim.Delivery.RELIABLE, Route.REQUEST, sender, kind, 0, data):
		return
	_handle_request(sender, kind, data)


@rpc("authority", "call_local", "reliable", 0)
func _rx_event(seq: int, kind: int, data: PackedByteArray) -> void:
	_silence.heard(HOST_PEER_ID)
	if _hold(NetSim.Delivery.RELIABLE, Route.EVENT, HOST_PEER_ID, seq, kind, data):
		return
	_handle_event(seq, kind, data)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _rx_state_up(data: PackedByteArray) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	_silence.heard(sender)
	if _hold(NetSim.Delivery.ORDERED, Route.STATE_UP, sender, 0, 0, data):
		return
	_handle_state_up(sender, data)


@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _rx_state_down(data: PackedByteArray) -> void:
	_silence.heard(HOST_PEER_ID)
	if _hold(NetSim.Delivery.ORDERED, Route.STATE_DOWN, HOST_PEER_ID, 0, 0, data):
		return
	_handle_state_down(data)


@rpc("any_peer", "call_remote", "unreliable", 2)
func _rx_ping(sent_local_ms: int) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	_silence.heard(sender)
	if _hold(NetSim.Delivery.UNORDERED, Route.PING, sender, sent_local_ms):
		return
	_handle_ping(sender, sent_local_ms)


@rpc("authority", "call_remote", "unreliable", 2)
func _rx_pong(sent_local_ms: int, host_ms: int) -> void:
	_silence.heard(HOST_PEER_ID)
	if _hold(NetSim.Delivery.UNORDERED, Route.PONG, HOST_PEER_ID, sent_local_ms, host_ms):
		return
	_handle_pong(sent_local_ms, host_ms)

# --- Lo que hace cada mensaje al entregarse: en el acto, o mas tarde si paso por el simulador ---


func _handle_request(sender: int, kind: int, data: PackedByteArray) -> void:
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


func _handle_event(seq: int, kind: int, data: PackedByteArray) -> void:
	if seq == Protocol.SEQ_DIRECT:
		if kind == Protocol.Event.WELCOME:
			_handle_welcome(data)
		elif kind == Protocol.Event.GOODBYE:
			_handle_goodbye(data)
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


func _handle_state_up(sender: int, data: PackedByteArray) -> void:
	if mode != Mode.HOSTING or not _accepted_peers.has(sender):
		return
	state_received.emit(sender, data)


func _handle_state_down(data: PackedByteArray) -> void:
	if mode != Mode.CLIENT:
		return
	state_received.emit(HOST_PEER_ID, data)


func _handle_ping(sender: int, sent_local_ms: int) -> void:
	if mode != Mode.HOSTING or not _accepted_peers.has(sender) or not _can_send_to(sender):
		return
	_rx_pong.rpc_id(sender, sent_local_ms, now_ms())


func _handle_pong(sent_local_ms: int, host_ms: int) -> void:
	if mode != Mode.CLIENT:
		return
	clock.on_pong(sent_local_ms, host_ms, Time.get_ticks_msec())

# --- Simulador de mala red ---


func _configure_net_sim_from_args() -> void:
	_net_sim_seed = CmdArgs.get_int("net-sim-seed", NetSim.DEFAULT_SEED)
	if not CmdArgs.has_flag("net-sim"):
		return
	var text: String = CmdArgs.get_string("net-sim")
	if _net_sim.configure_from_text(text, _net_sim_seed):
		print("NetManager: net-sim %s (semilla %d)" % [_net_sim.describe(), _net_sim_seed])
	else:
		push_error("NetManager: --net-sim=%s no vale (<lag_ms>,<jitter_ms>,<perdida>)" % text)


## Empieza o termina una sesion: se tira lo que quedaba en el simulador y se reinicia su azar. Host y
## cliente usan semillas distintas para no perder los mismos mensajes a la vez.
func _begin_session() -> void:
	_session_serial += 1
	_net_sim.restart(_net_sim_seed + int(mode))
	_sent_bytes_total = 0
	_sent_bytes_mark = 0
	_silence.clear()
	_join_refusal = NO_REFUSAL
	_refused_joins = 0


## Reloj local con el que se marca la hora cuando este proceso es la referencia (host o local),
## sin el tiempo que la partida paso en pausa.
func _reference_local_ms() -> int:
	var raw_ms: int = _pause_started_ms if is_clock_frozen() else _raw_reference_ms()
	return raw_ms - _paused_total_ms


func _raw_reference_ms() -> int:
	if _tick_clock:
		@warning_ignore("integer_division")
		return Engine.get_physics_frames() * 1000 / TICKS_PER_SECOND
	return Time.get_ticks_msec()


## Deja en el simulador un mensaje recien llegado de otro peer. Devuelve false si el simulador esta
## apagado: entonces quien llama lo procesa en el acto, igual que si el simulador no existiera.
func _hold(
	delivery: NetSim.Delivery,
	route: Route,
	sender: int,
	value_a: int = 0,
	value_b: int = 0,
	data: PackedByteArray = PackedByteArray(),
) -> bool:
	if not _net_sim.is_enabled():
		return false
	_net_sim.push(Time.get_ticks_msec(), delivery, sender, route, value_a, value_b, data)
	return true


## Entrega los mensajes del simulador cuya hora ya llego.
func _deliver_due(local_ms: int) -> void:
	if _net_sim.get_pending_count() == 0:
		return
	var serial: int = _session_serial
	for message: NetSim.Message in _net_sim.pop_due(local_ms):
		# Un mensaje anterior pudo cerrar la sesion (version distinta): el resto ya no vale.
		if serial != _session_serial:
			return
		match message.route:
			Route.REQUEST:
				_handle_request(message.sender, message.value_a, message.data)
			Route.EVENT:
				_handle_event(message.value_a, message.value_b, message.data)
			Route.STATE_UP:
				_handle_state_up(message.sender, message.data)
			Route.STATE_DOWN:
				_handle_state_down(message.data)
			Route.PING:
				_handle_ping(message.sender, message.value_a)
			Route.PONG:
				_handle_pong(message.value_a, message.value_b)

# --- Saludo de version ---


func _handle_hello(sender: int, data: PackedByteArray) -> void:
	if sender == HOST_PEER_ID:
		return
	var hello: Protocol.Hello = Protocol.decode_hello(data)
	var compatible: bool = hello.valid and hello.protocol == protocol_version
	if compatible and _join_refusal != NO_REFUSAL and not _accepted_peers.has(sender):
		# No se admite a nadie ahora: se le dice por que. Se queda en pendientes y sera expulsado
		# si no se va por su cuenta.
		_refused_joins += 1
		send_event_to(sender, Protocol.Event.GOODBYE, Protocol.encode_goodbye(_join_refusal))
		return
	# Con otra version se responde igual: asi el cliente puede decir que version tiene el host.
	var game_version: String = ProjectSettings.get_setting("application/config/version", "")
	send_event_to(
		sender,
		Protocol.Event.WELCOME,
		Protocol.encode_welcome(protocol_version, game_version, _last_event_seq),
	)
	if not compatible or _accepted_peers.has(sender):
		# No aceptado: se queda en pendientes y sera expulsado si no se va por su cuenta.
		return
	_pending_peers.erase(sender)
	_accepted_peers.append(sender)
	_silence.track(sender)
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
	_silence.track(HOST_PEER_ID)
	_transport.tune_peer(multiplayer.multiplayer_peer, HOST_PEER_ID)
	session_started.emit(mode)


## (Cliente) El host no admite a este proceso, o lo echa: se va el por su cuenta, con el motivo.
func _handle_goodbye(data: PackedByteArray) -> void:
	if mode != Mode.CONNECTING and mode != Mode.CLIENT:
		return
	match Protocol.decode_goodbye(data):
		Protocol.Goodbye.MATCH_IN_PROGRESS:
			leave(REASON_MATCH_IN_PROGRESS)
		Protocol.Goodbye.LOAD_TIMEOUT:
			leave(REASON_LOAD_TIMEOUT)
		_:
			leave(REASON_KICKED)


func _expel_silent_peers(local_ms: int) -> void:
	for peer_id: int in _pending_peers.keys():
		if local_ms >= _pending_peers[peer_id]:
			_pending_peers.erase(peer_id)
			multiplayer.multiplayer_peer.disconnect_peer(peer_id)


## Da por caido a quien lleva demasiado sin enviar nada (ver SilenceWatch). El host expulsa a ese
## cliente y avisa en el acto con peer_left; el transporte confirmara la desconexion mas tarde y ya
## no hara nada. El cliente que deja de oir al host cierra la sesion igual que si el host se fuera.
func _drop_silent_peers(elapsed_ms: int) -> void:
	for peer_id: int in _silence.advance(elapsed_ms):
		if mode == Mode.CLIENT:
			leave(REASON_HOST_CLOSED)
			return
		if mode == Mode.HOSTING and _accepted_peers.has(peer_id):
			multiplayer.multiplayer_peer.disconnect_peer(peer_id)
			_on_peer_disconnected(peer_id)

# --- Senales del sistema de red de Godot ---


func _on_peer_connected(peer_id: int) -> void:
	if mode == Mode.HOSTING:
		_pending_peers[peer_id] = Time.get_ticks_msec() + HELLO_TIMEOUT_MS


func _on_peer_disconnected(peer_id: int) -> void:
	if mode != Mode.HOSTING:
		return
	# Lo que ese peer tenia en camino se pierde con su conexion.
	_net_sim.discard_sender(peer_id)
	_pending_peers.erase(peer_id)
	_silence.forget(peer_id)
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
