class_name NetClock
extends RefCounted
## Reloj comun de la partida, en milisegundos. El host (y el modo local) marca la hora; cada cliente
## calcula su desfase con ping/pong. Todo tiempo de juego que deba coincidir entre maquinas
## (inicio de ronda, cooldowns, invencibilidad, trampas moviles) se mide con este reloj, nunca con Timer.
##
## No lee la hora del sistema: recibe el reloj local como parametro, y asi se puede probar.

## Al conectar se envian `BURST_PINGS` pings cada `BURST_INTERVAL_MS`; despues, uno cada `STEADY_INTERVAL_MS`.
const BURST_PINGS: int = 5
const BURST_INTERVAL_MS: int = 100
const STEADY_INTERVAL_MS: int = 500
## Muestras recientes que se guardan; se usa la de menor ida y vuelta (la menos distorsionada).
const MAX_SAMPLES: int = 8
## Si el desfase calculado difiere mas que esto del actual, se salta de golpe; si no, se corrige poco a poco.
const JUMP_THRESHOLD_MS: int = 100
const MAX_SLEW_MS_PER_UPDATE: int = 1
## Muestras necesarias para dar el reloj por sincronizado.
const MIN_SAMPLES_TO_SYNC: int = 5
## "Hace muchisimo": valor inicial del ultimo ping, para que el primero salga en el acto.
const NEVER_MS: int = -1000000000

var _is_reference: bool = true
var _start_local_ms: int = 0
var _offset_ms: int = 0
var _target_offset_ms: int = 0
var _sample_rtt: PackedInt32Array = PackedInt32Array()
var _sample_offset: PackedInt32Array = PackedInt32Array()
var _samples_total: int = 0
var _pings_sent: int = 0
var _last_ping_local_ms: int = NEVER_MS
var _rtt_ms: int = -1


## Este reloj es la referencia (host o partida local): la hora es el tiempo desde ahora.
func start_as_reference(local_ms: int) -> void:
	_is_reference = true
	_start_local_ms = local_ms
	_reset_samples()


## Este reloj sigue al del host: empieza sin sincronizar hasta recibir respuestas.
func start_as_follower() -> void:
	_is_reference = false
	_offset_ms = 0
	_target_offset_ms = 0
	_reset_samples()


func is_reference() -> bool:
	return _is_reference


## Hora comun de la partida para un instante del reloj local.
func get_time_ms(local_ms: int) -> int:
	if _is_reference:
		return local_ms - _start_local_ms
	return local_ms + _offset_ms


## Verdadero si toca enviar un ping (solo los seguidores). Al devolver true lo da por enviado.
func should_ping(local_ms: int) -> bool:
	if _is_reference:
		return false
	var interval: int = BURST_INTERVAL_MS if _pings_sent < BURST_PINGS else STEADY_INTERVAL_MS
	if local_ms - _last_ping_local_ms < interval:
		return false
	_last_ping_local_ms = local_ms
	_pings_sent += 1
	return true


## Respuesta del host a un ping: `sent_local_ms` es el reloj local cuando se envio el ping,
## `host_ms` la hora comun que marco el host al responder y `local_ms` el reloj local ahora.
func on_pong(sent_local_ms: int, host_ms: int, local_ms: int) -> void:
	if _is_reference:
		return
	var rtt: int = local_ms - sent_local_ms
	if rtt < 0:
		return
	# El host marco su hora a mitad del viaje de ida y vuelta (suponiendo un camino simetrico).
	@warning_ignore("integer_division")
	var offset: int = host_ms + rtt / 2 - local_ms
	_sample_rtt.append(rtt)
	_sample_offset.append(offset)
	if _sample_rtt.size() > MAX_SAMPLES:
		_sample_rtt.remove_at(0)
		_sample_offset.remove_at(0)
	_samples_total += 1

	var best: int = 0
	for index: int in _sample_rtt.size():
		if _sample_rtt[index] < _sample_rtt[best]:
			best = index
	_rtt_ms = _sample_rtt[best]
	_target_offset_ms = _sample_offset[best]
	if _samples_total == 1 or absi(_target_offset_ms - _offset_ms) > JUMP_THRESHOLD_MS:
		_offset_ms = _target_offset_ms


## Acerca el desfase al objetivo poco a poco, para que la hora no pegue saltos. Llamar una vez por frame.
func update() -> void:
	if _is_reference:
		return
	_offset_ms += clampi(
		_target_offset_ms - _offset_ms,
		-MAX_SLEW_MS_PER_UPDATE,
		MAX_SLEW_MS_PER_UPDATE,
	)


## Ida y vuelta mas corta medida recientemente (ms), o -1 si aun no hay muestras. 0 para la referencia.
func get_rtt_ms() -> int:
	return 0 if _is_reference else _rtt_ms


func get_sample_count() -> int:
	return _samples_total


func is_synced() -> bool:
	return _is_reference or _samples_total >= MIN_SAMPLES_TO_SYNC


func _reset_samples() -> void:
	_sample_rtt.clear()
	_sample_offset.clear()
	_samples_total = 0
	_pings_sent = 0
	_last_ping_local_ms = NEVER_MS
	_rtt_ms = -1
