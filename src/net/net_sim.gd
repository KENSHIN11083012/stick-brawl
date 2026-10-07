class_name NetSim
extends RefCounted
## Simulador de mala red para probar sin herramientas externas: retrasa y pierde los mensajes que
## LLEGAN de otros peers (--net-sim=<lag_ms>,<jitter_ms>,<perdida_%>). Como cada proceso retrasa lo
## que recibe, entre dos procesos con el mismo ajuste la ida y vuelta mide unas 2 veces el lag.
##
## Logica pura: no lee la hora ni usa el azar global. Quien lo usa (NetManager) le da la hora local
## en cada llamada, y el azar sale de generadores con semilla, uno por tipo de entrega: el enesimo
## mensaje de cada tipo corre siempre la misma suerte, y una prueba con la misma semilla se repite.
##
## Reglas por tipo de entrega:
## - RELIABLE: nunca se pierde. Se entrega en el orden de llegada de cada remitente: si a uno le toca
##   menos retraso que al anterior, espera a que salga el anterior (como un flujo fiable real).
## - ORDERED (no fiable ordenado): se puede perder. Nunca se entrega antes que el anterior del mismo
##   remitente: si le toca menos retraso, sale a la vez que el anterior, detras de el. ENet tiraria el
##   atrasado; aqui se conserva para que la perdida sea exactamente el porcentaje pedido. Con un jitter
##   menor que el intervalo de envio (10 ms frente a 33 ms) no hay diferencia.
## - UNORDERED (no fiable): se puede perder y puede llegar desordenado.
## Apagado es transparente: nada se pierde y todo sale en la misma llamada, en el orden de llegada.
##
## Limites: trabaja por mensaje, no por datagrama (dos mensajes enviados en el mismo instante corren
## suertes distintas); quien entrega lo hace una vez por frame, asi que el retraso real es el pedido
## mas hasta un frame; y al cerrarse una conexion se tira lo que tuviera en camino.

enum Delivery {
	RELIABLE,
	ORDERED,
	UNORDERED,
}

const DELIVERY_COUNT: int = 3
## Tope de lag y de jitter (cada uno). Juntos quedan por debajo de los 3 s que tiene un peer para saludar.
const MAX_LAG_MS: int = 1000
const DEFAULT_SEED: int = 1

var _enabled: bool = false
var _lag_ms: int = 0
var _jitter_ms: int = 0
var _loss_percent: float = 0.0
var _rngs: Array[RandomNumberGenerator] = []
## Mensajes en espera, ordenados por hora de entrega (a igual hora, por orden de llegada).
var _queue: Array[Message] = []
## Hora de entrega del ultimo mensaje de cada flujo con orden: clave = remitente y tipo de entrega.
var _last_release: Dictionary[int, int] = { }
var _received: PackedInt32Array = PackedInt32Array()
var _dropped: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	restart(DEFAULT_SEED)


## Enciende el simulador. Los valores fuera de rango se recortan; vacia la cola y los contadores.
func configure(
	lag_ms: int,
	jitter_ms: int,
	loss_percent: float,
	rng_seed: int = DEFAULT_SEED,
) -> void:
	_lag_ms = clampi(lag_ms, 0, MAX_LAG_MS)
	_jitter_ms = clampi(jitter_ms, 0, MAX_LAG_MS)
	_loss_percent = clampf(loss_percent, 0.0, 100.0)
	_enabled = true
	restart(rng_seed)


## Enciende el simulador con el texto de --net-sim ("50,10,3"). Devuelve false, sin cambiar nada, si
## no son tres numeros validos: lag y jitter enteros >= 0 y perdida entre 0 y 100.
func configure_from_text(text: String, rng_seed: int = DEFAULT_SEED) -> bool:
	var parts: PackedStringArray = text.split(",")
	if parts.size() != 3:
		return false
	var lag_text: String = parts[0].strip_edges()
	var jitter_text: String = parts[1].strip_edges()
	var loss_text: String = parts[2].strip_edges()
	if (
		not lag_text.is_valid_int() or not jitter_text.is_valid_int()
		or not loss_text.is_valid_float()
	):
		return false
	var lag: int = lag_text.to_int()
	var jitter: int = jitter_text.to_int()
	var loss: float = loss_text.to_float()
	if (
		lag < 0 or lag > MAX_LAG_MS or jitter < 0
		or jitter > MAX_LAG_MS or loss < 0.0 or loss > 100.0
	):
		return false
	configure(lag, jitter, loss, rng_seed)
	return true


## Apaga el simulador y tira lo que hubiera en cola.
func disable() -> void:
	_enabled = false
	_lag_ms = 0
	_jitter_ms = 0
	_loss_percent = 0.0
	restart(DEFAULT_SEED)


## Vacia la cola y los contadores y reinicia el azar con esa semilla (al empezar o cerrar una sesion).
func restart(rng_seed: int) -> void:
	_queue.clear()
	_last_release.clear()
	_rngs.clear()
	_received.resize(DELIVERY_COUNT)
	_dropped.resize(DELIVERY_COUNT)
	_received.fill(0)
	_dropped.fill(0)
	for delivery: int in DELIVERY_COUNT:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = rng_seed * 7919 + delivery * 104729 + 1
		_rngs.append(rng)


func is_enabled() -> bool:
	return _enabled


func get_lag_ms() -> int:
	return _lag_ms


func get_jitter_ms() -> int:
	return _jitter_ms


func get_loss_percent() -> float:
	return _loss_percent


## Mensajes que esperan su hora.
func get_pending_count() -> int:
	return _queue.size()


## Mensajes de ese tipo de entrega que han llegado (perdidos incluidos).
func get_received_count(delivery: Delivery) -> int:
	return _received[delivery]


## Mensajes de ese tipo de entrega que se han perdido a proposito.
func get_dropped_count(delivery: Delivery) -> int:
	return _dropped[delivery]


## Texto corto para pantalla y registros: "50 ms +/-10 ms, perdida 3 %" o "apagado".
func describe() -> String:
	if not _enabled:
		return "apagado"
	var loss_text: String = "%.1f" % _loss_percent
	return "%d ms +/-%d ms, perdida %s %%" % [_lag_ms, _jitter_ms, loss_text.trim_suffix(".0")]


## Llega un mensaje de `sender` a la hora local `now_ms`. Devuelve false si se pierde; si no, queda en
## cola hasta su hora. `route`, `value_a`, `value_b` y `data` no se interpretan: son de quien llama.
func push(
	now_ms: int,
	delivery: Delivery,
	sender: int,
	route: int,
	value_a: int = 0,
	value_b: int = 0,
	data: PackedByteArray = PackedByteArray(),
) -> bool:
	_received[delivery] += 1
	var delay_ms: int = 0
	if _enabled:
		var rng: RandomNumberGenerator = _rngs[delivery]
		# Siempre las mismas tiradas por mensaje, se pierda o no: asi la suerte del enesimo no cambia.
		var lost: bool = delivery != Delivery.RELIABLE and rng.randf() * 100.0 < _loss_percent
		delay_ms = maxi(0, _lag_ms + rng.randi_range(-_jitter_ms, _jitter_ms))
		if lost:
			_dropped[delivery] += 1
			return false
	var release_ms: int = now_ms + delay_ms
	if delivery != Delivery.UNORDERED:
		var stream: int = sender * DELIVERY_COUNT + delivery
		if _last_release.has(stream):
			release_ms = maxi(release_ms, _last_release[stream])
		_last_release[stream] = release_ms
	var message: Message = Message.new()
	message.release_ms = release_ms
	message.delivery = delivery
	message.sender = sender
	message.route = route
	message.value_a = value_a
	message.value_b = value_b
	message.data = data
	# Detras de todos los que salen a la misma hora o antes: a igual hora manda el orden de llegada.
	var at: int = _queue.size()
	while at > 0 and _queue[at - 1].release_ms > release_ms:
		at -= 1
	_queue.insert(at, message)
	return true


## Saca de la cola, en orden de entrega, los mensajes cuya hora ya llego.
func pop_due(now_ms: int) -> Array[Message]:
	var due: Array[Message] = []
	var count: int = 0
	while count < _queue.size() and _queue[count].release_ms <= now_ms:
		due.append(_queue[count])
		count += 1
	if count > 0:
		_queue = _queue.slice(count)
	return due


## Tira lo que haya en cola de un remitente que ya no esta (su conexion se cerro). Devuelve cuantos.
func discard_sender(sender: int) -> int:
	var kept: Array[Message] = []
	for message: Message in _queue:
		if message.sender != sender:
			kept.append(message)
	var discarded: int = _queue.size() - kept.size()
	_queue = kept
	for delivery: int in DELIVERY_COUNT:
		_last_release.erase(sender * DELIVERY_COUNT + delivery)
	return discarded


class Message:
	var release_ms: int = 0
	var delivery: Delivery = Delivery.RELIABLE
	var sender: int = 0
	var route: int = 0
	var value_a: int = 0
	var value_b: int = 0
	var data: PackedByteArray = PackedByteArray()
