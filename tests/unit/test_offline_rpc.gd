extends GutTest
## En partida local (sin red) el juego usa el mismo camino de mensajes que el host: una peticion se
## ejecuta en el acto, una sola vez y con remitente 1; un evento se recibe una vez y numerado.

const KIND: int = 200

var _request_senders: Array[int] = []
var _request_kinds: Array[int] = []
var _request_data: Array[PackedByteArray] = []
var _event_seqs: Array[int] = []
var _event_kinds: Array[int] = []


func before_each() -> void:
	_request_senders.clear()
	_request_kinds.clear()
	_request_data.clear()
	_event_seqs.clear()
	_event_kinds.clear()
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)


func after_each() -> void:
	NetManager.request_received.disconnect(_on_request)
	NetManager.event_received.disconnect(_on_event)


func test_starts_offline_and_acts_as_host() -> void:
	assert_eq(NetManager.mode, NetManager.Mode.OFFLINE)
	assert_true(NetManager.is_host(), "en local este proceso decide las reglas")
	assert_false(NetManager.is_online())
	assert_true(NetManager.is_offline_peer())
	assert_eq(NetManager.get_local_peer_id(), NetManager.HOST_PEER_ID)
	assert_eq(NetManager.get_peers().size(), 0)


func test_request_runs_once_with_sender_one() -> void:
	var payload: PackedByteArray = PackedByteArray([1, 2, 3])
	NetManager.send_request(KIND, payload)
	assert_eq(_request_senders.size(), 1, "exactamente una vez")
	assert_eq(_request_senders[0], NetManager.HOST_PEER_ID)
	assert_eq(_request_kinds[0], KIND)
	assert_eq(_request_data[0], payload)


func test_event_is_received_once_and_numbered() -> void:
	NetManager.broadcast_event(KIND, PackedByteArray([9]))
	NetManager.broadcast_event(KIND + 1)
	assert_eq(_event_seqs.size(), 2)
	assert_eq(_event_kinds[0], KIND)
	assert_eq(_event_kinds[1], KIND + 1)
	assert_gt(_event_seqs[0], Protocol.SEQ_DIRECT, "los eventos difundidos van numerados")
	assert_eq(_event_seqs[1], _event_seqs[0] + 1, "sin huecos")


func test_direct_event_to_self_is_unsequenced() -> void:
	NetManager.send_event_to(NetManager.HOST_PEER_ID, KIND)
	assert_eq(_event_seqs.size(), 1)
	assert_eq(_event_seqs[0], Protocol.SEQ_DIRECT)


func test_state_is_not_sent_to_oneself() -> void:
	var received: Array[int] = []
	var listener: Callable = func(sender: int, _data: PackedByteArray) -> void:
		received.append(sender)
	NetManager.state_received.connect(listener)
	NetManager.send_state_to_host(PackedByteArray([1]))
	NetManager.send_state_to_peer(NetManager.HOST_PEER_ID, PackedByteArray([1]))
	NetManager.state_received.disconnect(listener)
	assert_eq(received.size(), 0)


func test_leave_while_offline_does_nothing() -> void:
	var ended: Array[StringName] = []
	var listener: Callable = func(reason: StringName) -> void:
		ended.append(reason)
	NetManager.session_ended.connect(listener)
	NetManager.leave()
	NetManager.session_ended.disconnect(listener)
	assert_eq(ended.size(), 0)
	assert_true(NetManager.is_offline_peer())


func test_host_then_leave_returns_to_offline_peer() -> void:
	var ended: Array[StringName] = []
	var listener: Callable = func(reason: StringName) -> void:
		ended.append(reason)
	NetManager.session_ended.connect(listener)
	# Puerto alto y solo en esta maquina: no pide permiso al Firewall.
	var error: Error = NetManager.host(28765, "127.0.0.1")
	assert_eq(error, OK, "hostear en 127.0.0.1")
	assert_eq(NetManager.mode, NetManager.Mode.HOSTING)
	assert_false(NetManager.is_offline_peer())
	assert_eq(
		NetManager.host(28766, "127.0.0.1"),
		ERR_ALREADY_IN_USE,
		"no se puede hostear dos veces",
	)
	NetManager.broadcast_event(KIND)
	assert_eq(_event_seqs.size(), 1, "el host recibe sus propios eventos")
	NetManager.leave()
	NetManager.session_ended.disconnect(listener)
	assert_eq(NetManager.mode, NetManager.Mode.OFFLINE)
	assert_true(NetManager.is_offline_peer(), "nunca queda un peer nulo")
	assert_eq(ended.size(), 1)
	assert_eq(ended[0], NetManager.REASON_LEFT)
	assert_eq(NetManager.now_ms() < 1000, true, "el reloj vuelve a empezar como referencia")


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	_request_senders.append(sender)
	_request_kinds.append(kind)
	_request_data.append(data)


func _on_event(seq: int, kind: int, _data: PackedByteArray) -> void:
	_event_seqs.append(seq)
	_event_kinds.append(kind)
