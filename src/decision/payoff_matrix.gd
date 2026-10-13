class_name PayoffMatrix
extends RefCounted
## Decision con una matriz de pagos: alternativas (filas) x estados de la naturaleza (columnas).
## `payoffs[a][s]` es lo que se GANA al elegir la alternativa `a` si ocurre el estado `s` (para
## costes, pasar los pagos con el signo cambiado). Funciones puras: sin nodos, estado ni azar.
##
## Criterios sin probabilidades (decision bajo incertidumbre, unidad 2):
##   wald()      pesimista o maximin: de cada alternativa su peor pago; se elige el mayor de esos
##   maximax()   optimista: de cada alternativa su mejor pago; se elige el mayor
##   hurwicz()   alfa * mejor + (1 - alfa) * peor, con alfa = coeficiente de optimismo en [0, 1]
##   savage()    arrepentimiento: r[a][s] = (mejor pago del estado s) - pago[a][s]; de cada
##               alternativa su mayor arrepentimiento; se elige el MENOR (minimax)
##   laplace()   razon insuficiente: todos los estados igual de probables; mayor media
## Criterios con probabilidades a priori (teoria de la decision, unidad 1):
##   maximin_payoff()       "criterio del pago maximo" (maximin) del programa: es el de Wald
##   maximum_likelihood()   maxima posibilidad: se mira solo el estado mas probable y se elige la
##                          alternativa que mas paga en el
##   bayes()                regla de decision de Bayes: mayor pago esperado
##   perfect_information()  pago esperado con informacion perfecta y su valor (VEIP)
##   with_experiment()      pago esperado con un experimento (a posteriori) y su valor (VEE)
## decide() llama al criterio que se le pida: es por donde entra quien elige el criterio con un
## modo (el director de armas, ver docs/DECISIONES.md).
##
## Empates: `best` es la primera alternativa empatada y `ties` las lleva todas.
## Errores controlados: `valid` = false y `error` con el motivo. Nada escribe en el log.

enum Criterion {
	WALD,
	MAXIMAX,
	HURWICZ,
	SAVAGE,
	LAPLACE,
	MAXIMUM_LIKELIHOOD,
	BAYES,
}

const CRITERION_NAMES: PackedStringArray = [
	"Wald (maximin)",
	"Maximax",
	"Hurwicz",
	"Savage (minimax arrepentimiento)",
	"Laplace",
	"Maxima posibilidad",
	"Bayes (pago esperado)",
]
const DEFAULT_ALPHA: float = 0.5


## El criterio que se pida. `probabilities` solo cuenta en MAXIMUM_LIKELIHOOD y BAYES; `alpha`, en
## HURWICZ.
static func decide(
	criterion: Criterion,
	payoffs: Array[PackedFloat64Array],
	probabilities: PackedFloat64Array = PackedFloat64Array(),
	alpha: float = DEFAULT_ALPHA,
) -> Choice:
	match criterion:
		Criterion.WALD:
			return wald(payoffs)
		Criterion.MAXIMAX:
			return maximax(payoffs)
		Criterion.HURWICZ:
			return hurwicz(payoffs, alpha)
		Criterion.SAVAGE:
			return savage(payoffs)
		Criterion.LAPLACE:
			return laplace(payoffs)
		Criterion.MAXIMUM_LIKELIHOOD:
			return maximum_likelihood(payoffs, probabilities)
		Criterion.BAYES:
			return bayes(payoffs, probabilities)
	return _fail("criterio desconocido")


static func wald(payoffs: Array[PackedFloat64Array]) -> Choice:
	var problem: String = MatrixMath.shape_error(payoffs)
	if not problem.is_empty():
		return _fail(problem)
	var scores: PackedFloat64Array = PackedFloat64Array()
	for row: PackedFloat64Array in payoffs:
		scores.append(_min(row))
	return _pick_highest(scores)


## El "criterio del pago maximo" del programa: el pago maximin (el de Wald).
static func maximin_payoff(payoffs: Array[PackedFloat64Array]) -> Choice:
	return wald(payoffs)


static func maximax(payoffs: Array[PackedFloat64Array]) -> Choice:
	var problem: String = MatrixMath.shape_error(payoffs)
	if not problem.is_empty():
		return _fail(problem)
	var scores: PackedFloat64Array = PackedFloat64Array()
	for row: PackedFloat64Array in payoffs:
		scores.append(_max(row))
	return _pick_highest(scores)


## `alpha` = coeficiente de optimismo: 1 es Maximax y 0 es Wald.
static func hurwicz(payoffs: Array[PackedFloat64Array], alpha: float = DEFAULT_ALPHA) -> Choice:
	var problem: String = MatrixMath.shape_error(payoffs)
	if not problem.is_empty():
		return _fail(problem)
	if is_nan(alpha) or alpha < 0.0 or alpha > 1.0:
		return _fail("alfa %s fuera de [0, 1]" % alpha)
	var scores: PackedFloat64Array = PackedFloat64Array()
	for row: PackedFloat64Array in payoffs:
		scores.append(alpha * _max(row) + (1.0 - alpha) * _min(row))
	return _pick_highest(scores)


static func laplace(payoffs: Array[PackedFloat64Array]) -> Choice:
	var problem: String = MatrixMath.shape_error(payoffs)
	if not problem.is_empty():
		return _fail(problem)
	var scores: PackedFloat64Array = PackedFloat64Array()
	for row: PackedFloat64Array in payoffs:
		scores.append(MatrixMath.sum(row) / row.size())
	return _pick_highest(scores)


## Matriz de arrepentimiento (coste de oportunidad): lo que se deja de ganar en cada estado por no
## haber elegido la mejor alternativa para ese estado. Vacia si los pagos no valen.
static func regret_matrix(payoffs: Array[PackedFloat64Array]) -> Array[PackedFloat64Array]:
	if not MatrixMath.shape_error(payoffs).is_empty():
		return []
	var best: PackedFloat64Array = _column_maxima(payoffs)
	var regrets: Array[PackedFloat64Array] = MatrixMath.make(payoffs.size(), best.size())
	for row: int in payoffs.size():
		for col: int in best.size():
			regrets[row][col] = best[col] - payoffs[row][col]
	return regrets


## `scores` lleva el mayor arrepentimiento de cada alternativa; gana el menor.
static func savage(payoffs: Array[PackedFloat64Array]) -> Choice:
	var problem: String = MatrixMath.shape_error(payoffs)
	if not problem.is_empty():
		return _fail(problem)
	var scores: PackedFloat64Array = PackedFloat64Array()
	for row: PackedFloat64Array in regret_matrix(payoffs):
		scores.append(_max(row))
	var choice: Choice = Choice.new()
	choice.valid = true
	choice.scores = scores
	choice.best = MatrixMath.argmin(scores)
	choice.value = scores[choice.best]
	choice.ties = MatrixMath.indices_equal_to(scores, choice.value)
	return choice


## Maxima posibilidad. `state` lleva el estado mas probable (el primero si empatan varios) y
## `scores` los pagos de cada alternativa en ese estado.
static func maximum_likelihood(
	payoffs: Array[PackedFloat64Array],
	probabilities: PackedFloat64Array,
) -> Choice:
	var problem: String = _data_error(payoffs, probabilities)
	if not problem.is_empty():
		return _fail(problem)
	var state: int = MatrixMath.argmax(probabilities)
	var scores: PackedFloat64Array = PackedFloat64Array()
	for row: PackedFloat64Array in payoffs:
		scores.append(row[state])
	var choice: Choice = _pick_highest(scores)
	choice.state = state
	return choice


## Regla de decision de Bayes: `scores` lleva el pago esperado de cada alternativa.
static func bayes(payoffs: Array[PackedFloat64Array], probabilities: PackedFloat64Array) -> Choice:
	var problem: String = _data_error(payoffs, probabilities)
	if not problem.is_empty():
		return _fail(problem)
	return _pick_highest(MatrixMath.mul_vector(payoffs, probabilities))


## Pago esperado con informacion perfecta (PEIP = suma de P(s) * mejor pago del estado s) y su
## valor: VEIP = PEIP - pago esperado de la regla de Bayes (sin informacion). Nunca es negativo.
static func perfect_information(
	payoffs: Array[PackedFloat64Array],
	probabilities: PackedFloat64Array,
) -> Information:
	var result: Information = Information.new()
	var choice: Choice = bayes(payoffs, probabilities)
	if not choice.valid:
		result.error = choice.error
		return result
	result.valid = true
	result.without_information = choice.value
	result.with_information = MatrixMath.dot(_column_maxima(payoffs), probabilities)
	result.value = result.with_information - result.without_information
	return result


## Pago esperado con un experimento que da un hallazgo antes de decidir. `likelihood[s][f]` =
## P(hallazgo f | estado s). Con cada hallazgo se decide por Bayes con las probabilidades a
## posteriori; el pago esperado es la suma, en los hallazgos, de P(f) * mejor pago esperado tras f.
## `value` = valor esperado de la experimentacion (VEE), sin contar lo que cueste el experimento:
## nunca negativo y nunca mayor que el VEIP. `choices[f]` = alternativa que se elige tras f.
static func with_experiment(
	payoffs: Array[PackedFloat64Array],
	probabilities: PackedFloat64Array,
	likelihood: Array[PackedFloat64Array],
) -> Information:
	var result: Information = Information.new()
	var choice: Choice = bayes(payoffs, probabilities)
	if not choice.valid:
		result.error = choice.error
		return result
	var tree: BayesPosterior.Result = BayesPosterior.compute(probabilities, likelihood)
	if not tree.valid:
		result.error = tree.error
		return result
	var total: float = 0.0
	for finding: int in tree.marginal.size():
		var after: Choice = bayes(payoffs, tree.posterior[finding])
		result.choices.append(after.best)
		total += tree.marginal[finding] * after.value
	result.valid = true
	result.without_information = choice.value
	result.with_information = total
	result.value = total - choice.value
	return result


static func _data_error(
	payoffs: Array[PackedFloat64Array],
	probabilities: PackedFloat64Array,
) -> String:
	var problem: String = MatrixMath.shape_error(payoffs)
	if not problem.is_empty():
		return problem
	return MatrixMath.distribution_error(probabilities, payoffs[0].size())


static func _pick_highest(scores: PackedFloat64Array) -> Choice:
	var choice: Choice = Choice.new()
	choice.valid = true
	choice.scores = scores
	choice.best = MatrixMath.argmax(scores)
	choice.value = scores[choice.best]
	choice.ties = MatrixMath.indices_equal_to(scores, choice.value)
	return choice


static func _fail(problem: String) -> Choice:
	var choice: Choice = Choice.new()
	choice.error = problem
	return choice


static func _column_maxima(payoffs: Array[PackedFloat64Array]) -> PackedFloat64Array:
	var best: PackedFloat64Array = payoffs[0].duplicate()
	for row: PackedFloat64Array in payoffs:
		for col: int in row.size():
			best[col] = maxf(best[col], row[col])
	return best


static func _min(values: PackedFloat64Array) -> float:
	var result: float = values[0]
	for value: float in values:
		result = minf(result, value)
	return result


static func _max(values: PackedFloat64Array) -> float:
	var result: float = values[0]
	for value: float in values:
		result = maxf(result, value)
	return result


## Lo que elige un criterio.
class Choice:
	var valid: bool = false
	var error: String = ""
	## Alternativa elegida (la primera si hay empate), o -1.
	var best: int = -1
	## Puntuacion de la alternativa elegida segun el criterio.
	var value: float = 0.0
	## Puntuacion de cada alternativa segun el criterio.
	var scores: PackedFloat64Array = PackedFloat64Array()
	## Todas las alternativas empatadas con la elegida (ella incluida).
	var ties: PackedInt32Array = PackedInt32Array()
	## Solo en maxima posibilidad: el estado que se dio por seguro.
	var state: int = -1


## Lo que vale una informacion (perfecta o de un experimento).
class Information:
	var valid: bool = false
	var error: String = ""
	## Pago esperado decidiendo sin informacion (regla de Bayes con el a priori).
	var without_information: float = 0.0
	## Pago esperado decidiendo con la informacion.
	var with_information: float = 0.0
	## Diferencia: lo mas que compensa pagar por esa informacion.
	var value: float = 0.0
	## Solo con un experimento: alternativa que se elige tras cada hallazgo.
	var choices: PackedInt32Array = PackedInt32Array()
