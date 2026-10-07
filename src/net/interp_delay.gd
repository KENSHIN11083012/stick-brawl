class_name InterpDelay
extends RefCounted
## Retraso de interpolacion de UN titere, ajustado a lo tarde que llegan sus snapshots. Un retraso
## fijo de 100 ms no alcanza cuando el snapshot cruza dos tramos con latencia (cliente -> host ->
## cliente): el titere nunca tiene el snapshot siguiente y va a saltos.
##
## Edad de un snapshot = hora de red de este proceso al llegar - hora de red del snapshot.
## Retraso pedido = edad alta reciente + MARGIN_MS, entre MIN_DELAY_MS y MAX_DELAY_MS.
## - Edad alta: la segunda mayor de los ultimos WINDOW_MS (la mayor se descarta: un snapshot aislado
##   que llega tardisimo no cuenta). Con menos de BOOT_SAMPLES en la ventana se usa la mayor.
## - El retraso sigue al pedido poco a poco: sube como mucho RISE_MS_PER_SECOND y baja como mucho
##   FALL_MS_PER_SECOND (el titere se ve un 4 % mas lento o un 1 % mas rapido mientras cambia, nunca
##   a saltos). Sube rapido porque quedarse corto se nota (el titere se para); baja despacio.
## - Excepcion: con las primeras BOOT_SAMPLES de su vida el retraso salta directo hacia arriba. El
##   titere acaba de aparecer y aun no hay movimiento que estropear.
##
## Logica pura: no lee la hora. Quien lo usa (PuppetDriver) le da el reloj local en cada llamada.

const MIN_DELAY_MS: float = 100.0
const MAX_DELAY_MS: float = 300.0
## Un intervalo de envio (33 ms: el snapshot actual tiene que durar hasta que llegue el siguiente)
## mas unos ms de holgura. Un snapshot perdido deja un hueco de 33 ms menos lo que sobre de margen.
const MARGIN_MS: float = 40.0
const WINDOW_MS: int = 2000
const BOOT_SAMPLES: int = 10
const RISE_MS_PER_SECOND: float = 40.0
const FALL_MS_PER_SECOND: float = 10.0
## Tope de muestras guardadas (a 30 por segundo la ventana tiene 60).
const MAX_SAMPLES: int = 128
## Si entre dos avances pasa mas que esto (proceso parado), solo cuenta esto.
const MAX_STEP_MS: int = 100

var _ages: Array[int] = []
var _stamps: Array[int] = []
var _samples_total: int = 0
var _delay_ms: float = MIN_DELAY_MS
var _target_ms: float = MIN_DELAY_MS
var _last_advance_ms: int = -1


## Llego un snapshot con esa edad (ms) cuando el reloj local marcaba `local_ms`.
func add_sample(age_ms: int, local_ms: int) -> void:
	_ages.append(age_ms)
	_stamps.append(local_ms)
	_samples_total += 1
	_expire(local_ms)
	_target_ms = _compute_target()
	if _samples_total <= BOOT_SAMPLES and _target_ms > _delay_ms:
		_delay_ms = _target_ms


## Acerca el retraso al pedido segun el tiempo pasado desde la llamada anterior y lo devuelve (ms).
## Llamar una vez por frame dibujado.
func advance(local_ms: int) -> float:
	if _last_advance_ms < 0:
		_last_advance_ms = local_ms
		return _delay_ms
	var step_ms: int = clampi(local_ms - _last_advance_ms, 0, MAX_STEP_MS)
	_last_advance_ms = local_ms
	if _expire(local_ms):
		_target_ms = _compute_target()
	var seconds: float = step_ms / 1000.0
	if _target_ms > _delay_ms:
		_delay_ms = minf(_target_ms, _delay_ms + RISE_MS_PER_SECOND * seconds)
	else:
		_delay_ms = maxf(_target_ms, _delay_ms - FALL_MS_PER_SECOND * seconds)
	return _delay_ms


## Retraso que se esta aplicando (ms).
func get_delay_ms() -> float:
	return _delay_ms


## Retraso al que se dirige (ms).
func get_target_ms() -> float:
	return _target_ms


func get_sample_count() -> int:
	return _samples_total


## Tira las muestras que ya salieron de la ventana. Devuelve true si tiro alguna.
func _expire(local_ms: int) -> bool:
	var drop: int = maxi(0, _stamps.size() - MAX_SAMPLES)
	while drop < _stamps.size() and local_ms - _stamps[drop] > WINDOW_MS:
		drop += 1
	if drop == 0:
		return false
	_ages = _ages.slice(drop)
	_stamps = _stamps.slice(drop)
	return true


## Sin muestras recientes (el dueno dejo de enviar) se conserva el ultimo retraso pedido.
func _compute_target() -> float:
	if _ages.is_empty():
		return _target_ms
	var highest: int = _ages[0]
	var second: int = _ages[0]
	for index: int in range(1, _ages.size()):
		var age: int = _ages[index]
		if age > highest:
			second = highest
			highest = age
		elif age > second or index == 1:
			second = age
	var high_age: int = second if _ages.size() >= BOOT_SAMPLES else highest
	return clampf(high_age + MARGIN_MS, MIN_DELAY_MS, MAX_DELAY_MS)
