class_name UtilityFunction
extends RefCounted
## Funcion de utilidad del dinero (o de cualquier pago), equivalente cierto y curva de indiferencia.
## Funciones puras: sin nodos, estado ni azar.
##
## Utilidad exponencial, con un solo parametro R (tolerancia al riesgo, en las unidades del pago):
##   U(x) = R * (1 - e^(-x / R))        x = U^-1(u) = -R * ln(1 - u / R)
##   R > 0   aversion al riesgo (curva concava): cuanto menor es R, mas miedo
##   R < 0   propension al riesgo (curva convexa)
##   R = 0   neutral: U(x) = x (tambien con R infinito)
## U(0) = 0 y U'(0) = 1 con cualquier R: la utilidad se mide en las mismas unidades que el pago.
##
## Con una loteria (pagos y sus probabilidades):
##   expected_utility()        UE = suma de p * U(x)
##   certainty_equivalent()    EC = U^-1(UE): el pago seguro que vale lo mismo que la loteria
##   risk_premium()            prima de riesgo = valor esperado - EC (> 0 con aversion)
## Curva de indiferencia monetaria (metodo de la loteria equivalente): para un pago seguro x entre
## el peor y el mejor resultado, la probabilidad p con la que da lo mismo x que jugar a "el mejor
## con probabilidad p, el peor con 1 - p":
##   indifference_probability()   p = (U(x) - U(peor)) / (U(mejor) - U(peor))
##   indifference_curve()         los puntos (x, p) de esa curva, de (peor, 0) a (mejor, 1)
## El neutral da la recta; con aversion la curva va por encima (pide mas probabilidad de ganar).
## choose() elige en una matriz de pagos la alternativa de mayor utilidad esperada (regla de Bayes
## con utilidades) y devuelve el equivalente cierto de cada una.
##
## Errores controlados: las funciones que devuelven un numero dan NAN si los datos no valen (y
## lottery_error() dice por que); choose() devuelve `valid` = false con el motivo.

## Indiferente al riesgo.
const NEUTRAL: float = 0.0


## U(x) con tolerancia al riesgo `tolerance` (R).
static func utility(amount: float, tolerance: float = NEUTRAL) -> float:
	if _is_neutral(tolerance):
		return amount
	return tolerance * (1.0 - exp(-amount / tolerance))


## El pago cuya utilidad es `value`. NAN si ninguna cantidad tiene esa utilidad (con aversion, U
## nunca llega a R; con propension, nunca baja de R).
static func inverse(value: float, tolerance: float = NEUTRAL) -> float:
	if _is_neutral(tolerance):
		return value
	var inside: float = 1.0 - value / tolerance
	if is_nan(inside) or inside <= 0.0:
		return NAN
	return -tolerance * log(inside)


## Por que no vale la loteria ("" si vale).
static func lottery_error(
	outcomes: PackedFloat64Array,
	probabilities: PackedFloat64Array,
) -> String:
	if outcomes.is_empty():
		return "la loteria no tiene resultados"
	for outcome: float in outcomes:
		if is_nan(outcome) or is_inf(outcome):
			return "hay un resultado que no es un numero"
	return MatrixMath.distribution_error(probabilities, outcomes.size())


## Valor esperado de la loteria. NAN si no vale.
static func expected_value(
	outcomes: PackedFloat64Array,
	probabilities: PackedFloat64Array,
) -> float:
	if not lottery_error(outcomes, probabilities).is_empty():
		return NAN
	return MatrixMath.dot(outcomes, probabilities)


## Utilidad esperada de la loteria. NAN si no vale.
static func expected_utility(
	outcomes: PackedFloat64Array,
	probabilities: PackedFloat64Array,
	tolerance: float = NEUTRAL,
) -> float:
	if not lottery_error(outcomes, probabilities).is_empty():
		return NAN
	var total: float = 0.0
	for index: int in outcomes.size():
		total += probabilities[index] * utility(outcomes[index], tolerance)
	return total


## Equivalente cierto de la loteria. NAN si no vale.
static func certainty_equivalent(
	outcomes: PackedFloat64Array,
	probabilities: PackedFloat64Array,
	tolerance: float = NEUTRAL,
) -> float:
	var expected: float = expected_utility(outcomes, probabilities, tolerance)
	return NAN if is_nan(expected) else inverse(expected, tolerance)


## Prima de riesgo: lo que se esta dispuesto a perder de media por no jugar. NAN si no vale.
static func risk_premium(
	outcomes: PackedFloat64Array,
	probabilities: PackedFloat64Array,
	tolerance: float = NEUTRAL,
) -> float:
	return (
		expected_value(outcomes, probabilities)
		- certainty_equivalent(outcomes, probabilities, tolerance)
	)


## Probabilidad de indiferencia entre el pago seguro `sure` y la loteria "`best` con p, `worst`
## con 1 - p". NAN si `best` no es mayor que `worst` o `sure` no esta entre los dos.
static func indifference_probability(
	sure: float,
	worst: float,
	best: float,
	tolerance: float = NEUTRAL,
) -> float:
	if is_nan(sure) or is_nan(worst) or is_nan(best) or not best > worst:
		return NAN
	if sure < worst or sure > best:
		return NAN
	var low: float = utility(worst, tolerance)
	var high: float = utility(best, tolerance)
	if not high > low:
		return NAN
	return clampf((utility(sure, tolerance) - low) / (high - low), 0.0, 1.0)


## Curva de indiferencia monetaria: `steps` + 1 puntos (x = pago seguro, y = probabilidad de
## indiferencia) repartidos por igual entre `worst` y `best`. Vacia si los datos no valen.
static func indifference_curve(
	worst: float,
	best: float,
	steps: int,
	tolerance: float = NEUTRAL,
) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if steps < 1 or is_nan(indifference_probability(worst, worst, best, tolerance)):
		return points
	for index: int in steps + 1:
		var amount: float = lerpf(worst, best, float(index) / steps)
		points.append(Vector2(amount, indifference_probability(amount, worst, best, tolerance)))
	return points


## La alternativa de mayor utilidad esperada de una matriz de pagos (filas = alternativas, columnas
## = estados con probabilidades `probabilities`). `scores` lleva el equivalente cierto de cada
## alternativa (con R = 0 es su pago esperado: la regla de Bayes de siempre).
static func choose(
	payoffs: Array[PackedFloat64Array],
	probabilities: PackedFloat64Array,
	tolerance: float = NEUTRAL,
) -> PayoffMatrix.Choice:
	var choice: PayoffMatrix.Choice = PayoffMatrix.Choice.new()
	var problem: String = MatrixMath.shape_error(payoffs)
	if problem.is_empty():
		problem = MatrixMath.distribution_error(probabilities, payoffs[0].size())
	if not problem.is_empty():
		choice.error = problem
		return choice
	for row: PackedFloat64Array in payoffs:
		var equivalent: float = certainty_equivalent(row, probabilities, tolerance)
		if is_nan(equivalent) or is_inf(equivalent):
			# Pagos enormes frente a R: la exponencial se sale de lo que cabe en un numero.
			choice.scores = PackedFloat64Array()
			choice.error = "la utilidad se sale de rango con R = %s" % tolerance
			return choice
		choice.scores.append(equivalent)
	choice.valid = true
	choice.best = MatrixMath.argmax(choice.scores)
	choice.value = choice.scores[choice.best]
	choice.ties = MatrixMath.indices_equal_to(choice.scores, choice.value)
	return choice


static func _is_neutral(tolerance: float) -> bool:
	return tolerance == 0.0 or is_inf(tolerance) or is_nan(tolerance)
