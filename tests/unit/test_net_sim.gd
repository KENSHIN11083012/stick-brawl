extends GutTest
## El simulador de mala red retrasa y pierde lo que llega de otros peers, sin romper lo que cada tipo
## de entrega promete: lo fiable llega todo y en orden, lo ordenado nunca se adelanta a lo anterior.

const NOW: int = 100000
const SENDER: int = 77
const OTHER_SENDER: int = 78
const MANY: int = 4000
const KIND: int = 210

var _sim: NetSim = null
var _requests: Array[int] = []
var _events: Array[int] = []


func before_each() -> void:
	_sim = NetSim.new()
	_requests.clear()
	_events.clear()


func after_each() -> void:
	NetManager.get_net_sim().disable()

# --- Apagado ---


func test_disabled_is_a_passthrough() -> void:
	assert_false(_sim.is_enabled())
	var kept: int = 0
	for index: int in 300:
		var delivery: NetSim.Delivery = (index % NetSim.DELIVERY_COUNT) as NetSim.Delivery
		if _sim.push(NOW, delivery, SENDER, index, index * 2, index * 3):
			kept += 1
	assert_eq(kept, 300, "nada se pierde")
	var due: Array[NetSim.Message] = _sim.pop_due(NOW)
	assert_eq(due.size(), 300, "todo sale en la misma hora en que llego")
	var untouched: bool = true
	for index: int in due.size():
		var message: NetSim.Message = due[index]
		untouched = untouched and message.route == index and message.release_ms == NOW
		untouched = untouched and message.value_a == index * 2 and message.value_b == index * 3
	assert_true(untouched, "en el orden de llegada y con su contenido")
	assert_eq(_sim.get_pending_count(), 0)
	assert_eq(_sim.get_dropped_count(NetSim.Delivery.ORDERED), 0)
	assert_eq(_sim.describe(), "apagado")

# --- Retraso ---


func test_exact_lag_without_jitter() -> void:
	_sim.configure(50, 0, 0.0)
	_sim.push(NOW, NetSim.Delivery.UNORDERED, SENDER, 1)
	_sim.push(NOW + 7, NetSim.Delivery.ORDERED, SENDER, 2)
	_sim.push(NOW + 9, NetSim.Delivery.RELIABLE, SENDER, 3)
	assert_eq(_sim.pop_due(NOW + 49).size(), 0, "1 ms antes aun no sale")
	var first: Array[NetSim.Message] = _sim.pop_due(NOW + 50)
	assert_eq(first.size(), 1)
	assert_eq(first[0].route, 1)
	assert_eq(first[0].release_ms, NOW + 50)
	assert_eq(_sim.pop_due(NOW + 56).size(), 0)
	assert_eq(_sim.pop_due(NOW + 57)[0].route, 2)
	assert_eq(_sim.pop_due(NOW + 58).size(), 0)
	assert_eq(_sim.pop_due(NOW + 59)[0].route, 3)
	assert_eq(_sim.get_pending_count(), 0)


func test_message_keeps_its_content() -> void:
	_sim.configure(20, 0, 0.0)
	var payload: PackedByteArray = PackedByteArray([1, 2, 3, 250])
	_sim.push(NOW, NetSim.Delivery.RELIABLE, SENDER, 4, -5, 123456789, payload)
	var message: NetSim.Message = _sim.pop_due(NOW + 20)[0]
	assert_eq(message.sender, SENDER)
	assert_eq(message.delivery, NetSim.Delivery.RELIABLE)
	assert_eq(message.route, 4)
	assert_eq(message.value_a, -5)
	assert_eq(message.value_b, 123456789)
	assert_eq(message.data, payload)


func test_jitter_stays_within_bounds_and_spreads() -> void:
	_sim.configure(50, 10, 0.0)
	var lowest: int = 1000
	var highest: int = 0
	var too_early: int = 0
	var too_late: int = 0
	for index: int in MANY:
		# Cada uno llega 1 s despues del anterior: lo que tarda es solo su retraso.
		var arrival: int = NOW + index * 1000
		_sim.push(arrival, NetSim.Delivery.UNORDERED, SENDER, index)
		too_early += _sim.pop_due(arrival + 39).size()
		var due: Array[NetSim.Message] = _sim.pop_due(arrival + 60)
		if due.size() != 1:
			too_late += 1
			continue
		var delay: int = due[0].release_ms - arrival
		lowest = mini(lowest, delay)
		highest = maxi(highest, delay)
	assert_eq(too_early, 0, "ninguno sale antes de 40 ms")
	assert_eq(too_late, 0, "ninguno sale despues de 60 ms")
	assert_eq(lowest, 40, "con tantos mensajes se toca el minimo")
	assert_eq(highest, 60, "y el maximo")


func test_delay_is_never_negative() -> void:
	_sim.configure(5, 30, 0.0)
	for index: int in 500:
		_sim.push(NOW, NetSim.Delivery.UNORDERED, SENDER, index)
	assert_eq(_sim.pop_due(NOW - 1).size(), 0, "nada sale antes de haber llegado")
	assert_eq(_sim.pop_due(NOW + 35).size(), 500)

# --- Perdida ---


func test_loss_ratio_matches_the_setting() -> void:
	_sim.configure(50, 10, 3.0, 12345)
	var delivered: int = 0
	for index: int in MANY:
		if _sim.push(NOW + index, NetSim.Delivery.ORDERED, SENDER, index):
			delivered += 1
	var lost: int = MANY - delivered
	# 3 % de 4000 = 120; desviacion tipica 10.8.
	assert_between(lost, 85, 155, "perdidos de %d" % MANY)
	assert_eq(_sim.get_dropped_count(NetSim.Delivery.ORDERED), lost)
	assert_eq(_sim.get_received_count(NetSim.Delivery.ORDERED), MANY)
	assert_eq(
		_sim.pop_due(NOW + MANY + 100).size(),
		delivered,
		"lo que no se perdio acaba saliendo",
	)


func test_unordered_messages_are_lost_too() -> void:
	_sim.configure(0, 0, 50.0, 3)
	var delivered: int = 0
	for index: int in MANY:
		if _sim.push(NOW, NetSim.Delivery.UNORDERED, SENDER, index):
			delivered += 1
	assert_between(delivered, 1850, 2150, "la mitad de %d" % MANY)


func test_same_seed_repeats_the_same_luck() -> void:
	var other: NetSim = NetSim.new()
	_sim.configure(50, 10, 20.0, 9)
	other.configure(50, 10, 20.0, 9)
	var different: NetSim = NetSim.new()
	different.configure(50, 10, 20.0, 10)
	var same: int = 0
	var same_as_different: int = 0
	for index: int in 500:
		var kept: bool = _sim.push(NOW + index, NetSim.Delivery.ORDERED, SENDER, index)
		if kept == other.push(NOW + index, NetSim.Delivery.ORDERED, SENDER, index):
			same += 1
		if kept == different.push(NOW + index, NetSim.Delivery.ORDERED, SENDER, index):
			same_as_different += 1
	assert_eq(same, 500, "misma semilla, mismos perdidos")
	assert_lt(same_as_different, 500, "otra semilla, otros perdidos")


func test_restart_empties_the_queue_and_the_counters() -> void:
	_sim.configure(50, 10, 50.0, 4)
	for index: int in 100:
		_sim.push(NOW, NetSim.Delivery.ORDERED, SENDER, index)
	_sim.restart(4)
	assert_eq(_sim.get_pending_count(), 0)
	assert_eq(_sim.get_dropped_count(NetSim.Delivery.ORDERED), 0)
	assert_true(_sim.is_enabled(), "sigue encendido con los mismos ajustes")
	assert_eq(_sim.get_lag_ms(), 50)

# --- Fiable ---


func test_reliable_is_never_lost_and_keeps_its_order() -> void:
	_sim.configure(50, 40, 100.0, 7)
	var kept: int = 0
	for index: int in 1000:
		if _sim.push(NOW + index, NetSim.Delivery.RELIABLE, SENDER, index):
			kept += 1
	assert_eq(kept, 1000)
	assert_eq(_sim.get_dropped_count(NetSim.Delivery.RELIABLE), 0)
	var due: Array[NetSim.Message] = _sim.pop_due(NOW + 2000)
	assert_eq(due.size(), 1000, "con perdida del 100 % lo fiable llega todo")
	var in_order: bool = true
	var on_time: bool = true
	for index: int in due.size():
		in_order = in_order and due[index].route == index
		# Nunca antes de su retraso minimo (50 - 40 ms).
		on_time = on_time and due[index].release_ms >= NOW + index + 10
	assert_true(in_order, "en el orden en que se envio, aunque el jitter sea enorme")
	assert_true(on_time, "ninguno sale antes de su retraso minimo")


func test_reliable_order_holds_when_popped_little_by_little() -> void:
	_sim.configure(30, 25, 0.0, 11)
	var seen: Array[int] = []
	for step: int in 400:
		var now: int = NOW + step * 3
		if step < 300:
			_sim.push(now, NetSim.Delivery.RELIABLE, SENDER, step)
		for message: NetSim.Message in _sim.pop_due(now):
			seen.append(message.route)
	assert_eq(seen.size(), 300)
	var sorted: Array[int] = seen.duplicate()
	sorted.sort()
	assert_eq(seen, sorted)

# --- No fiable ordenado ---


func test_ordered_never_arrives_out_of_order() -> void:
	# Jitter mucho mayor que el intervalo de envio: sin la regla, se cruzarian casi todos.
	_sim.configure(50, 40, 10.0, 5)
	var seen: Array[int] = []
	for step: int in 1200:
		var now: int = NOW + step * 2
		if step < 1000:
			_sim.push(now, NetSim.Delivery.ORDERED, SENDER, step)
		for message: NetSim.Message in _sim.pop_due(now):
			seen.append(message.route)
	assert_gt(seen.size(), 800, "llega la mayoria")
	assert_lt(seen.size(), 1000, "y alguno se pierde")
	var in_order: bool = true
	for index: int in range(1, seen.size()):
		in_order = in_order and seen[index] > seen[index - 1]
	assert_true(in_order, "cada uno es mas nuevo que el anterior")


func test_unordered_may_arrive_out_of_order() -> void:
	_sim.configure(50, 40, 0.0, 5)
	for index: int in 200:
		_sim.push(NOW + index * 2, NetSim.Delivery.UNORDERED, SENDER, index)
	var due: Array[NetSim.Message] = _sim.pop_due(NOW + 1000)
	assert_eq(due.size(), 200)
	var crossed: int = 0
	for index: int in range(1, due.size()):
		if due[index].route < due[index - 1].route:
			crossed += 1
	assert_gt(crossed, 0, "sin regla de orden, el jitter los cruza")


func test_order_is_kept_per_sender_not_between_senders() -> void:
	_sim.configure(50, 40, 0.0, 6)
	for index: int in 400:
		var sender: int = SENDER if index % 2 == 0 else OTHER_SENDER
		_sim.push(NOW + index * 2, NetSim.Delivery.ORDERED, sender, index)
	var due: Array[NetSim.Message] = _sim.pop_due(NOW + 2000)
	assert_eq(due.size(), 400)
	var last_by_sender: Dictionary[int, int] = { SENDER: -1, OTHER_SENDER: -1 }
	var in_order: bool = true
	var crossed: int = 0
	for index: int in due.size():
		var message: NetSim.Message = due[index]
		in_order = in_order and message.route > last_by_sender[message.sender]
		last_by_sender[message.sender] = message.route
		if index > 0 and message.route < due[index - 1].route:
			crossed += 1
	assert_true(in_order, "cada remitente conserva su orden")
	assert_gt(crossed, 0, "pero uno no espera al otro: cada cual tiene su flujo")


func test_discards_what_a_gone_sender_had_in_flight() -> void:
	_sim.configure(50, 0, 0.0)
	_sim.push(NOW, NetSim.Delivery.RELIABLE, SENDER, 1)
	_sim.push(NOW, NetSim.Delivery.ORDERED, SENDER, 2)
	_sim.push(NOW, NetSim.Delivery.RELIABLE, OTHER_SENDER, 3)
	assert_eq(_sim.discard_sender(SENDER), 2)
	var due: Array[NetSim.Message] = _sim.pop_due(NOW + 50)
	assert_eq(due.size(), 1)
	assert_eq(due[0].sender, OTHER_SENDER)

# --- Texto de --net-sim ---


func test_parses_the_command_line_text() -> void:
	assert_true(_sim.configure_from_text("50,10,3"))
	assert_true(_sim.is_enabled())
	assert_eq(_sim.get_lag_ms(), 50)
	assert_eq(_sim.get_jitter_ms(), 10)
	assert_almost_eq(_sim.get_loss_percent(), 3.0, 0.0001)
	assert_eq(_sim.describe(), "50 ms +/-10 ms, perdida 3 %")
	assert_true(_sim.configure_from_text(" 120 , 0 , 2.5 "))
	assert_almost_eq(_sim.get_loss_percent(), 2.5, 0.0001)


func test_rejects_bad_text_without_changing_anything() -> void:
	for text: String in ["", "50", "50,10", "50,10,3,1", "a,b,c", "-1,0,0", "50,-2,0", "50,10,101"]:
		assert_false(_sim.configure_from_text(text), "'%s'" % text)
	assert_false(_sim.is_enabled())

# --- NetManager: lo local nunca pasa por el simulador ---


func test_local_requests_and_events_are_not_delayed() -> void:
	NetManager.get_net_sim().configure(200, 50, 100.0)
	var on_request: Callable = func(_sender: int, kind: int, _data: PackedByteArray) -> void:
		_requests.append(kind)
	var on_event: Callable = func(_seq: int, kind: int, _data: PackedByteArray) -> void:
		_events.append(kind)
	NetManager.request_received.connect(on_request)
	NetManager.event_received.connect(on_event)
	NetManager.send_request(KIND)
	NetManager.broadcast_event(KIND + 1)
	NetManager.send_event_to(NetManager.HOST_PEER_ID, KIND + 2)
	NetManager.request_received.disconnect(on_request)
	NetManager.event_received.disconnect(on_event)
	assert_eq(_requests.size(), 1, "la peticion propia se ejecuta en el acto")
	assert_eq(_events.size(), 2, "y los eventos propios tambien")
	if _requests.size() == 1 and _events.size() == 2:
		assert_eq(_requests[0], KIND)
		assert_eq(_events[0], KIND + 1)
		assert_eq(_events[1], KIND + 2)
	assert_eq(NetManager.get_net_sim().get_pending_count(), 0, "nada quedo en cola")
