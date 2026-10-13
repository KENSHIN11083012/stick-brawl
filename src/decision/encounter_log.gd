class_name EncounterLog
extends RefCounted
## Los "cruces" entre DOS jugadores a lo largo de una partida: en cada uno, que estrategia jugo cada
## cual (ActionStates.Strategy: atacar, cubrirse o esperar) y cuanto dano neto saco el primero. De
## ahi sale la matriz de pagos del juego de suma cero (GameReport). No lee nodos ni la hora: quien lo
## alimenta, tick a tick, es DecisionTracker.
##
## Que es un cruce. Con los dos jugadores a distancia de pelea (`engaged`) y los dos libres (sin
## aturdir), un cruce se ABRE en el tick en que alguno empieza a atacar o levanta el escudo, o en
## el que llega un golpe entre los dos sin cruce abierto. Dura WINDOW_TICKS (1 s):
##   - estrategia de cada jugador = lo primero que hace en los DECISION_TICKS iniciales (0.25 s):
##     atacar o cubrirse; si en ese rato no hace ninguna de las dos, "esperar";
##   - pago = dano que el primero hace al segundo menos el que recibe, sumando todos los golpes
##     confirmados (HIT) que el host acepto durante el cruce. Un golpe bloqueado no suma, pero el
##     segundo que dura el cruce da tiempo a que cuente el castigo: el bloqueado se queda 0.5 s sin
##     poder atacar, y quien gasto el escudo en vano, 1 s sin el.
## Si pasan WINDOW_TICKS seguidos con los dos a distancia de pelea, libres y sin hacer nada, eso
## cuenta como un cruce (esperar, esperar) de pago 0.
##
## El dano de un golpe se apunta al cruce que estaba abierto cuando el host lo acepto (evento HIT),
## aunque su confirmacion (HIT_COMMIT) llegue con el cruce ya cerrado.

## Estrategia aun sin decidir dentro de un cruce abierto.
const UNDECIDED: int = -1
const DECISION_TICKS: int = 30
const WINDOW_TICKS: int = 120
## Distancia entre centros (px) hasta la que dos jugadores estan "a distancia de pelea": el alcance
## de un golpe (60-70 px) mas un paso de carrera.
const ENGAGE_DISTANCE: float = 220.0
const ATTACK: int = ActionStates.Strategy.ATTACK
const WAIT: int = ActionStates.Strategy.WAIT

## Los dos jugadores (player_id), en orden: los pagos son los del primero.
var first_id: int = -1
var second_id: int = -1
## Los cruces cerrados, en orden.
var encounters: Array[Encounter] = []

var _open: Encounter = null
var _idle_ticks: int = 0
var _previous_first: int = WAIT
var _previous_second: int = WAIT
## Golpes aceptados que esperan su confirmacion: numero de golpe -> a que cruce van y con que signo.
var _pending: Dictionary[int, PendingHit] = { }


func _init(p_first_id: int = -1, p_second_id: int = -1) -> void:
	first_id = p_first_id
	second_id = p_second_id


## Un tick. `engaged`: los dos estan en el nivel y a distancia de pelea. `first_free` y
## `second_free`: no estan aturdidos. `first_now` y `second_now`: lo que hace cada uno en este tick
## (ActionStates.Strategy).
func step(
	tick: int,
	engaged: bool,
	first_free: bool,
	second_free: bool,
	first_now: int,
	second_now: int,
) -> void:
	if _open != null:
		if tick - _open.start_tick < DECISION_TICKS:
			if _open.first == UNDECIDED and first_now != WAIT:
				_open.first = first_now
			if _open.second == UNDECIDED and second_now != WAIT:
				_open.second = second_now
		if tick - _open.start_tick >= WINDOW_TICKS:
			_close()
	elif engaged and first_free and second_free:
		var first_starts: bool = first_now != WAIT and first_now != _previous_first
		var second_starts: bool = second_now != WAIT and second_now != _previous_second
		if first_starts or second_starts:
			_begin(
				tick,
				first_now if first_now != WAIT else UNDECIDED,
				second_now if second_now != WAIT else UNDECIDED,
			)
		elif first_now == WAIT and second_now == WAIT:
			_idle_ticks += 1
			if _idle_ticks >= WINDOW_TICKS:
				_begin(tick - WINDOW_TICKS, WAIT, WAIT)
				_close()
		else:
			# Alguno mantiene algo de antes (el escudo): ni cruce nuevo ni espera.
			_idle_ticks = 0
	else:
		_idle_ticks = 0
	_previous_first = first_now
	_previous_second = second_now


## El host acepto un golpe entre los dos (evento HIT): `hit_id` es su numero, `by_first` dice si
## pega el primero y `damage` el dano (en puntos de %) que sumara si se confirma.
func add_hit(tick: int, hit_id: int, by_first: bool, damage: float) -> void:
	if _open == null:
		_begin(tick, ATTACK if by_first else UNDECIDED, UNDECIDED if by_first else ATTACK)
	elif tick - _open.start_tick < DECISION_TICKS:
		# Un golpe es un ataque aunque no se le viera la marca (una habilidad que golpea).
		if by_first and _open.first == UNDECIDED:
			_open.first = ATTACK
		elif not by_first and _open.second == UNDECIDED:
			_open.second = ATTACK
	var pending: PendingHit = PendingHit.new()
	pending.encounter = _open
	pending.amount = damage if by_first else -damage
	_pending[hit_id] = pending


## Llego el resultado de un golpe (HIT_COMMIT). `landed`: se confirmo como HIT (hizo dano);
## `blocked`: lo paro el escudo. Un golpe del que no se vio el evento HIT no cuenta.
func add_commit(hit_id: int, landed: bool, blocked: bool = false) -> void:
	var pending: PendingHit = _pending.get(hit_id)
	if pending == null:
		return
	_pending.erase(hit_id)
	if landed:
		pending.encounter.net += pending.amount
		pending.encounter.hits += 1
	elif blocked:
		pending.encounter.blocks += 1


## Cierra el cruce que este abierto (fin de la ronda, o alguno de los dos desaparece para rato).
func finish() -> void:
	if _open != null:
		_close()
	_idle_ticks = 0
	_previous_first = WAIT
	_previous_second = WAIT


## Olvida todo: otra partida.
func reset() -> void:
	encounters.clear()
	_pending.clear()
	_open = null
	finish()


func has_open_encounter() -> bool:
	return _open != null


## counts[e1][e2] = cruces en los que el primero jugo e1 y el segundo e2 (los cerrados).
func get_counts() -> Array[PackedFloat64Array]:
	var counts: Array[PackedFloat64Array] = _empty()
	for encounter: Encounter in encounters:
		counts[encounter.first][encounter.second] += 1.0
	return counts


## sums[e1][e2] = dano neto a favor del primero sumado en esos cruces.
func get_sums() -> Array[PackedFloat64Array]:
	var sums: Array[PackedFloat64Array] = _empty()
	for encounter: Encounter in encounters:
		sums[encounter.first][encounter.second] += encounter.net
	return sums


## Cuantos cruces jugo cada estrategia el primero (`of_first`) o el segundo.
func get_plays(of_first: bool) -> PackedFloat64Array:
	var plays: PackedFloat64Array = PackedFloat64Array()
	plays.resize(ActionStates.STRATEGY_COUNT)
	plays.fill(0.0)
	for encounter: Encounter in encounters:
		plays[encounter.first if of_first else encounter.second] += 1.0
	return plays


## follows[antes][despues] = veces que el jugador (el primero si `of_first`) jugo `despues` en un
## cruce habiendo jugado `antes` en el cruce anterior.
func get_follows(of_first: bool) -> Array[PackedFloat64Array]:
	var follows: Array[PackedFloat64Array] = _empty()
	for index: int in range(1, encounters.size()):
		var before: Encounter = encounters[index - 1]
		var after: Encounter = encounters[index]
		if of_first:
			follows[before.first][after.first] += 1.0
		else:
			follows[before.second][after.second] += 1.0
	return follows


func _begin(tick: int, first: int, second: int) -> void:
	_open = Encounter.new()
	_open.start_tick = tick
	_open.first = first
	_open.second = second
	_idle_ticks = 0


func _close() -> void:
	if _open.first == UNDECIDED:
		_open.first = WAIT
	if _open.second == UNDECIDED:
		_open.second = WAIT
	encounters.append(_open)
	_open = null
	_idle_ticks = 0


func _empty() -> Array[PackedFloat64Array]:
	return MatrixMath.make(ActionStates.STRATEGY_COUNT, ActionStates.STRATEGY_COUNT)


class Encounter:
	var start_tick: int = 0
	## Estrategia del primero y del segundo (ActionStates.Strategy; UNDECIDED mientras esta abierto).
	var first: int = -1
	var second: int = -1
	## Dano neto a favor del primero, en puntos de %.
	var net: float = 0.0
	## Golpes confirmados y golpes bloqueados dentro del cruce.
	var hits: int = 0
	var blocks: int = 0


class PendingHit:
	var encounter: EncounterLog.Encounter = null
	## Dano con signo: positivo si pega el primero.
	var amount: float = 0.0
