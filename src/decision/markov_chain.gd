class_name MarkovChain
extends RefCounted
## Cadenas de Markov de tiempo discreto con un numero finito de estados. `p[i][j]` es la
## probabilidad de pasar del estado `i` al `j` en un paso: cada fila suma 1. Funciones puras: sin
## nodos, estado ni azar.
##
##   estimate()            matriz de transicion a partir de conteos, con suavizado
##   n_step()              probabilidades a n pasos: P(n) = P^n (ecuaciones de Chapman-Kolmogorov:
##                         P(m+n) = P(m) x P(n))
##   distribution_after()  distribucion tras n pasos desde una distribucion inicial: pi0 x P^n
##   stationary()          distribucion estacionaria: pi = pi x P, suma 1
##   classify()            clases comunicantes, estados recurrentes / transitorios / absorbentes y
##                         periodo; si la cadena es irreducible, ergodica o absorbente
##   absorption()          cadena absorbente: matriz fundamental N = (I - Q)^-1, probabilidades de
##                         absorcion B = N x R y pasos esperados hasta la absorcion t = N x 1
##
## Estimacion. Con `counts[i][j]` = veces que se observo el paso de i a j, y un suavizado aditivo
## `s` >= 0 (s = 1 es la regla de Laplace):
##   p[i][j] = (counts[i][j] + s) / (total de la fila i + n * s)
## Una fila sin ninguna observacion (y s = 0) no tiene estimacion: se rellena uniforme (1 / n) y su
## indice queda en `empty_rows`. Con s > 0 esa misma fila sale uniforme sola.
##
## Clasificacion. Dos estados se comunican si desde cada uno se puede llegar al otro; eso parte los
## estados en clases. En una cadena finita una clase es recurrente si es cerrada (no se puede salir
## de ella) y transitoria si no. Un estado absorbente es una clase recurrente de un solo estado con
## p[i][i] = 1. El periodo de una clase es el maximo comun divisor de las longitudes de los caminos
## que vuelven a un mismo estado (1 = aperiodica; 0 = no se puede volver: un estado transitorio
## sin camino de vuelta).
##
## Errores controlados: `valid` = false y `error` con el motivo (filas que no suman 1, matriz no
## cuadrada, conteos negativos); n_step() y distribution_after() devuelven vacio. Nada escribe en
## el log.

enum StateKind {
	TRANSIENT,
	RECURRENT,
	## Recurrente y ademas p[i][i] = 1.
	ABSORBING,
}

const KIND_NAMES: PackedStringArray = ["transitorio", "recurrente", "absorbente"]
## Por debajo de esto una probabilidad de transicion cuenta como "no hay paso".
const EDGE_EPSILON: float = 1.0e-12


## Matriz de transicion estimada con los conteos (ver la cabecera).
static func estimate(counts: Array[PackedFloat64Array], smoothing: float = 0.0) -> Estimate:
	var result: Estimate = Estimate.new()
	result.error = MatrixMath.shape_error(counts)
	if result.error.is_empty() and counts.size() != counts[0].size():
		result.error = "la matriz de conteos es de %d x %d y debe ser cuadrada" % [
			counts.size(),
			counts[0].size(),
		]
	if result.error.is_empty() and (is_nan(smoothing) or smoothing < 0.0):
		result.error = "el suavizado %s es negativo" % smoothing
	if not result.error.is_empty():
		return result
	var size: int = counts.size()
	result.matrix = MatrixMath.make(size, size)
	for row: int in size:
		var total: float = 0.0
		for value: float in counts[row]:
			if value < 0.0:
				result.matrix = []
				result.error = "hay un conteo negativo en la fila %d" % row
				return result
			total += value
		result.row_totals.append(total)
		var denominator: float = total + size * smoothing
		if denominator <= 0.0:
			result.empty_rows.append(row)
			result.matrix[row].fill(1.0 / size)
			continue
		for col: int in size:
			result.matrix[row][col] = (counts[row][col] + smoothing) / denominator
	result.valid = true
	return result


## Por que `p` no es una matriz de transicion ("" si lo es): no cuadrada, o una fila que no es una
## distribucion de probabilidad.
static func stochastic_error(p: Array[PackedFloat64Array]) -> String:
	var problem: String = MatrixMath.shape_error(p)
	if not problem.is_empty():
		return problem
	if p.size() != p[0].size():
		return "la matriz es de %d x %d y debe ser cuadrada" % [p.size(), p[0].size()]
	for row: int in p.size():
		problem = MatrixMath.distribution_error(p[row])
		if not problem.is_empty():
			return "fila %d: %s" % [row, problem]
	return ""


## Probabilidades de transicion a `steps` pasos: P^steps (Chapman-Kolmogorov). Vacia si `p` no es
## una matriz de transicion o `steps` es negativo.
static func n_step(p: Array[PackedFloat64Array], steps: int) -> Array[PackedFloat64Array]:
	if not stochastic_error(p).is_empty() or steps < 0:
		return []
	return MatrixMath.power(p, steps)


## Distribucion sobre los estados tras `steps` pasos empezando en la distribucion `initial`. Se
## avanza paso a paso (vector x matriz): no hace falta la potencia entera. Vacia si los datos no
## valen.
static func distribution_after(
	initial: PackedFloat64Array,
	p: Array[PackedFloat64Array],
	steps: int,
) -> PackedFloat64Array:
	if not stochastic_error(p).is_empty() or steps < 0:
		return PackedFloat64Array()
	if not MatrixMath.distribution_error(initial, p.size()).is_empty():
		return PackedFloat64Array()
	var current: PackedFloat64Array = initial.duplicate()
	for _step: int in steps:
		current = MatrixMath.vector_mul(current, p)
	return current


## El estado mas probable tras un paso desde `state` (el primero si empatan), o -1 si no vale.
static func most_likely_next(p: Array[PackedFloat64Array], state: int) -> int:
	if state < 0 or state >= p.size():
		return -1
	return MatrixMath.argmax(p[state])


## Distribucion estacionaria: la unica pi con pi = pi x P y suma 1. Existe y es unica cuando la
## cadena tiene una sola clase recurrente (los estados transitorios quedan a 0); con varias no es
## unica y se devuelve el error. Se resuelve el sistema lineal (P' - I) pi = 0 cambiando una de
## sus ecuaciones (sobra una: suman cero) por "suma de pi = 1".
static func stationary(p: Array[PackedFloat64Array]) -> Stationary:
	var result: Stationary = Stationary.new()
	var classes: Classification = classify(p)
	if not classes.valid:
		result.error = classes.error
		return result
	if classes.recurrent_class_count != 1:
		result.error = (
			"la cadena tiene %d clases recurrentes: la distribucion estacionaria no es unica"
			% classes.recurrent_class_count
		)
		return result
	var size: int = p.size()
	var system: Array[PackedFloat64Array] = MatrixMath.transpose(p)
	for index: int in size:
		system[index][index] -= 1.0
	var right: PackedFloat64Array = PackedFloat64Array()
	right.resize(size)
	right.fill(0.0)
	system[size - 1].fill(1.0)
	right[size - 1] = 1.0
	var solution: PackedFloat64Array = MatrixMath.solve(system, right)
	if solution.is_empty():
		result.error = "el sistema de la distribucion estacionaria es singular"
		return result
	# El redondeo puede dejar un -1e-17 en un estado transitorio.
	var total: float = 0.0
	for index: int in size:
		solution[index] = maxf(solution[index], 0.0)
		total += solution[index]
	for index: int in size:
		solution[index] /= total
	result.valid = true
	result.distribution = solution
	return result


## Clases comunicantes, tipo de cada estado y periodos (ver la cabecera).
static func classify(p: Array[PackedFloat64Array]) -> Classification:
	var result: Classification = Classification.new()
	result.error = stochastic_error(p)
	if not result.error.is_empty():
		return result
	var size: int = p.size()
	# Alcanzabilidad (Warshall): reach[i][j] = desde i se puede llegar a j en 0 o mas pasos.
	var reach: Array[PackedByteArray] = []
	for row: int in size:
		var line: PackedByteArray = PackedByteArray()
		line.resize(size)
		for col: int in size:
			line[col] = 1 if (row == col or p[row][col] > EDGE_EPSILON) else 0
		reach.append(line)
	for middle: int in size:
		for row: int in size:
			if reach[row][middle] == 0:
				continue
			for col: int in size:
				if reach[middle][col] == 1:
					reach[row][col] = 1
	result.class_of.resize(size)
	result.class_of.fill(-1)
	for state: int in size:
		if result.class_of[state] >= 0:
			continue
		var members: PackedInt32Array = PackedInt32Array()
		for other: int in range(state, size):
			if reach[state][other] == 1 and reach[other][state] == 1:
				result.class_of[other] = result.classes.size()
				members.append(other)
		result.classes.append(members)
	result.kinds.resize(size)
	result.periods.resize(size)
	for index: int in result.classes.size():
		var members: PackedInt32Array = result.classes[index]
		var closed: bool = true
		for state: int in members:
			for col: int in size:
				if p[state][col] > EDGE_EPSILON and result.class_of[col] != index:
					closed = false
		var period: int = _class_period(p, members)
		result.class_recurrent.append(closed)
		result.class_periods.append(period)
		if closed:
			result.recurrent_class_count += 1
		for state: int in members:
			result.periods[state] = period
			if not closed:
				result.kinds[state] = StateKind.TRANSIENT
			elif members.size() == 1 and p[state][state] >= 1.0 - MatrixMath.PROBABILITY_TOLERANCE:
				result.kinds[state] = StateKind.ABSORBING
			else:
				result.kinds[state] = StateKind.RECURRENT
	result.valid = true
	result.irreducible = result.classes.size() == 1
	result.aperiodic = true
	result.absorbing_chain = true
	for index: int in result.classes.size():
		if not result.class_recurrent[index]:
			continue
		if result.class_periods[index] != 1:
			result.aperiodic = false
		if result.kinds[result.classes[index][0]] != StateKind.ABSORBING:
			result.absorbing_chain = false
	result.ergodic = result.irreducible and result.aperiodic
	return result


## Analisis de una cadena absorbente. Con los estados transitorios T y los absorbentes A, la matriz
## se parte en Q = p[T][T] y R = p[T][A]:
##   N = (I - Q)^-1   fundamental: N[i][j] = veces que se espera pasar por el transitorio j saliendo de i
##   B = N x R        B[i][k] = probabilidad de acabar absorbido en k saliendo de i
##   t = N x 1        pasos esperados hasta la absorcion saliendo de i
## Error si hay alguna clase recurrente que no sea un estado absorbente (no es una cadena absorbente).
static func absorption(p: Array[PackedFloat64Array]) -> Absorption:
	var result: Absorption = Absorption.new()
	var classes: Classification = classify(p)
	if not classes.valid:
		result.error = classes.error
		return result
	if not classes.absorbing_chain:
		result.error = (
			"no es una cadena absorbente: hay una clase recurrente que no es un estado absorbente"
		)
		return result
	for state: int in p.size():
		if classes.kinds[state] == StateKind.ABSORBING:
			result.absorbing.append(state)
		else:
			result.transient.append(state)
	result.valid = true
	var count: int = result.transient.size()
	if count == 0:
		return result
	var system: Array[PackedFloat64Array] = MatrixMath.identity(count)
	var exits: Array[PackedFloat64Array] = MatrixMath.make(count, result.absorbing.size())
	for row: int in count:
		for col: int in count:
			system[row][col] -= p[result.transient[row]][result.transient[col]]
		for col: int in result.absorbing.size():
			exits[row][col] = p[result.transient[row]][result.absorbing[col]]
	result.fundamental = MatrixMath.inverse(system)
	if result.fundamental.is_empty():
		result.valid = false
		result.error = "la matriz I - Q es singular"
		return result
	result.probabilities = MatrixMath.multiply(result.fundamental, exits)
	for row: int in count:
		result.expected_steps.append(MatrixMath.sum(result.fundamental[row]))
	return result


## Periodo de una clase: mcd de (nivel[u] + 1 - nivel[v]) sobre los pasos u -> v de dentro de la
## clase, con los niveles de un recorrido en anchura desde uno de sus estados. 0 si dentro de la
## clase no hay ningun paso.
static func _class_period(p: Array[PackedFloat64Array], members: PackedInt32Array) -> int:
	var level: Dictionary[int, int] = { members[0]: 0 }
	var queue: PackedInt32Array = PackedInt32Array([members[0]])
	var head: int = 0
	var period: int = 0
	while head < queue.size():
		var state: int = queue[head]
		head += 1
		for other: int in members:
			if p[state][other] <= EDGE_EPSILON:
				continue
			if not level.has(other):
				level[other] = level[state] + 1
				queue.append(other)
			else:
				period = _gcd(period, absi(level[state] + 1 - level[other]))
	return period


static func _gcd(a: int, b: int) -> int:
	while b != 0:
		var rest: int = a % b
		a = b
		b = rest
	return a


class Estimate:
	var valid: bool = false
	var error: String = ""
	var matrix: Array[PackedFloat64Array] = []
	## Observaciones de cada fila (sin el suavizado).
	var row_totals: PackedFloat64Array = PackedFloat64Array()
	## Filas sin observaciones y sin suavizado: rellenas con la uniforme.
	var empty_rows: PackedInt32Array = PackedInt32Array()


class Stationary:
	var valid: bool = false
	var error: String = ""
	var distribution: PackedFloat64Array = PackedFloat64Array()


class Classification:
	var valid: bool = false
	var error: String = ""
	## Las clases comunicantes: los estados de cada una, en orden.
	var classes: Array[PackedInt32Array] = []
	## Clase de cada estado (indice en `classes`).
	var class_of: PackedInt32Array = PackedInt32Array()
	## Por clase: es recurrente (cerrada) y su periodo.
	var class_recurrent: Array[bool] = []
	var class_periods: PackedInt32Array = PackedInt32Array()
	var recurrent_class_count: int = 0
	## Por estado: StateKind y periodo.
	var kinds: PackedInt32Array = PackedInt32Array()
	var periods: PackedInt32Array = PackedInt32Array()
	## Una sola clase: desde cualquier estado se llega a cualquier otro.
	var irreducible: bool = false
	## Todas las clases recurrentes tienen periodo 1.
	var aperiodic: bool = false
	## Irreducible y aperiodica: P^n converge a la distribucion estacionaria.
	var ergodic: bool = false
	## Todas las clases recurrentes son estados absorbentes: tarde o temprano se acaba en uno.
	var absorbing_chain: bool = false


class Absorption:
	var valid: bool = false
	var error: String = ""
	## Estados transitorios y absorbentes (indices de la matriz original, en orden).
	var transient: PackedInt32Array = PackedInt32Array()
	var absorbing: PackedInt32Array = PackedInt32Array()
	## N, B y t, con una fila por estado transitorio (en el orden de `transient`); las columnas de
	## B van en el orden de `absorbing`.
	var fundamental: Array[PackedFloat64Array] = []
	var probabilities: Array[PackedFloat64Array] = []
	var expected_steps: PackedFloat64Array = PackedFloat64Array()


	## Probabilidad de acabar en el absorbente `target` saliendo del estado `from` (indices de la
	## matriz original). Un absorbente acaba en si mismo. -1 si `target` no es absorbente.
	func get_probability(from: int, target: int) -> float:
		var col: int = absorbing.find(target)
		if not valid or col < 0:
			return -1.0
		var row: int = transient.find(from)
		if row < 0:
			return 1.0 if from == target else 0.0
		return probabilities[row][col]
