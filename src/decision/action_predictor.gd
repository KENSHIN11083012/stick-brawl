class_name ActionPredictor
extends RefCounted
## Predictor de las acciones de UN jugador con una cadena de Markov que se estima mientras juega.
##
## Estados: los de ActionStates.Action. La cadena es la de los CAMBIOS de accion (cadena
## incrustada): solo se anota una transicion cuando el jugador pasa a hacer otra cosa, asi que la
## diagonal vale 0 y predecir "seguira igual" no cuenta como acierto. Cada tick se le pasa lo que
## se observa (observe); una accion nueva tiene que durar MIN_HOLD_TICKS para darse por buena (filtra
## los parpadeos de "en el suelo" al correr o al aterrizar).
##
## Con cada cambio a -> b:
##   1. se puntua la prediccion que se hizo al entrar en a (si la habia): acierto si era b;
##   2. se suma 1 a counts[a][b];
##   3. se predice lo siguiente desde b con lo aprendido hasta ese instante.
## La prediccion es la accion mas frecuente tras la actual (argmax de su fila; si empatan, la de
## menor indice). Si esa fila aun no tiene datos se usa la accion a la que mas veces ha pasado desde
## cualquier otra; sin ningun dato no se predice (y no puntua).
##
## Matriz de transicion (get_matrix): MarkovChain.estimate() sobre los conteos mas PRIOR_COUNT
## observaciones ficticias en cada casilla de fuera de la diagonal (suavizado: no da probabilidad 0
## a lo que aun no se ha visto, y deja la diagonal en 0 porque en esta cadena no se repite accion).
## Con ella salen la prediccion a n pasos (Chapman-Kolmogorov, get_distribution_after) y la
## distribucion estacionaria (get_stationary: a la larga, que parte de sus acciones es cada una).
##
## No lee nodos ni la hora: es determinista con lo que se le pasa. Quien lo alimenta es
## DecisionTracker.

## Ticks de fisica seguidos que tiene que verse una accion para darla por buena (1/30 s).
const MIN_HOLD_TICKS: int = 4
## Observaciones ficticias por casilla de fuera de la diagonal.
const PRIOR_COUNT: float = 0.5
const NO_ACTION: int = ActionStates.NO_ACTION

## counts[a][b] = veces que se paso de la accion a a la b.
var counts: Array[PackedFloat64Array] = MatrixMath.make(ActionStates.COUNT, ActionStates.COUNT)
## Accion en curso (ya confirmada), o NO_ACTION.
var current: int = NO_ACTION
## Lo que se predijo, al entrar en la accion en curso, que haria despues (o NO_ACTION).
var prediction: int = NO_ACTION
## Cambios de accion anotados, predicciones puntuadas y cuantas acertaron.
var transitions: int = 0
var predictions_made: int = 0
var predictions_right: int = 0

var _candidate: int = NO_ACTION
var _candidate_ticks: int = 0


## Olvida todo: otra partida.
func reset() -> void:
	counts = MatrixMath.make(ActionStates.COUNT, ActionStates.COUNT)
	transitions = 0
	predictions_made = 0
	predictions_right = 0
	break_sequence()


## El jugador desaparece (KO, fin de ronda): lo siguiente que haga no es continuacion de lo ultimo.
## Lo aprendido se conserva.
func break_sequence() -> void:
	current = NO_ACTION
	prediction = NO_ACTION
	_candidate = NO_ACTION
	_candidate_ticks = 0


## Lo observado en este tick (ActionStates.Action). Devuelve true si con ello se anoto un cambio.
func observe(action: int) -> bool:
	if action < 0 or action >= ActionStates.COUNT:
		return false
	if action == current:
		_candidate = NO_ACTION
		_candidate_ticks = 0
		return false
	if action != _candidate:
		_candidate = action
		_candidate_ticks = 0
	_candidate_ticks += 1
	if _candidate_ticks < MIN_HOLD_TICKS:
		return false
	_candidate = NO_ACTION
	_candidate_ticks = 0
	return _commit(action)


## Accion mas probable despues de `from` con lo aprendido hasta ahora, o NO_ACTION si no hay datos.
func predict_after(from: int) -> int:
	if from < 0 or from >= ActionStates.COUNT:
		return NO_ACTION
	var best: int = _argmax_except(counts[from], from)
	if best != NO_ACTION:
		return best
	# Sin datos de esa accion: a lo que mas pasa desde cualquier otra.
	var arrivals: PackedFloat64Array = PackedFloat64Array()
	arrivals.resize(ActionStates.COUNT)
	arrivals.fill(0.0)
	for row: PackedFloat64Array in counts:
		for col: int in ActionStates.COUNT:
			arrivals[col] += row[col]
	return _argmax_except(arrivals, from)


## Parte de las predicciones puntuadas que acertaron (0 a 1), o -1 si aun no se ha puntuado ninguna.
func get_accuracy() -> float:
	if predictions_made <= 0:
		return -1.0
	return float(predictions_right) / predictions_made


## Matriz de transicion estimada (ver la cabecera). Cada fila suma 1.
func get_matrix() -> Array[PackedFloat64Array]:
	var smoothed: Array[PackedFloat64Array] = MatrixMath.copy(counts)
	for row: int in ActionStates.COUNT:
		for col: int in ActionStates.COUNT:
			if row != col:
				smoothed[row][col] += PRIOR_COUNT
	return MarkovChain.estimate(smoothed).matrix


## Observaciones de cada fila (cambios de accion que salieron de ella).
func get_row_totals() -> PackedFloat64Array:
	var totals: PackedFloat64Array = PackedFloat64Array()
	for row: PackedFloat64Array in counts:
		totals.append(MatrixMath.sum(row))
	return totals


## Probabilidad de cada accion dentro de `steps` cambios, saliendo de la accion en curso (o de
## `from`, si se pasa). Es la fila de P^steps (Chapman-Kolmogorov). Vacia si no hay accion en curso.
func get_distribution_after(steps: int, from: int = NO_ACTION) -> PackedFloat64Array:
	var start: int = current if from == NO_ACTION else from
	if start < 0 or start >= ActionStates.COUNT or steps < 0:
		return PackedFloat64Array()
	var initial: PackedFloat64Array = PackedFloat64Array()
	initial.resize(ActionStates.COUNT)
	initial.fill(0.0)
	initial[start] = 1.0
	return MarkovChain.distribution_after(initial, get_matrix(), steps)


## Distribucion estacionaria de la cadena estimada: a la larga, que parte de los cambios de accion
## acaban en cada una. Vacia si no se puede calcular.
func get_stationary() -> PackedFloat64Array:
	var result: MarkovChain.Stationary = MarkovChain.stationary(get_matrix())
	return result.distribution if result.valid else PackedFloat64Array()


## Anota el cambio a `action`: puntua la prediccion pendiente, cuenta la transicion y predice.
func _commit(action: int) -> bool:
	var changed: bool = current != NO_ACTION
	if changed:
		if prediction != NO_ACTION:
			predictions_made += 1
			if prediction == action:
				predictions_right += 1
		counts[current][action] += 1.0
		transitions += 1
	current = action
	prediction = predict_after(action)
	return changed


## Indice del mayor valor positivo sin contar `skip` (el primero si empatan), o NO_ACTION.
func _argmax_except(values: PackedFloat64Array, skip: int) -> int:
	var best: int = NO_ACTION
	for index: int in values.size():
		if index == skip or values[index] <= 0.0:
			continue
		if best == NO_ACTION or values[index] > values[best]:
			best = index
	return best
