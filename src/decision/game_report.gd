class_name GameReport
extends RefCounted
## Informe de teoria de juegos de un enfrentamiento entre DOS jugadores: el "atacar / cubrirse /
## esperar" como juego de suma cero, con la matriz de pagos sacada de la partida. Funciones puras.
##
## Estrategias de cada jugador (ActionStates.Strategy), ajustadas a lo que el juego permite:
##   atacar     soltar un golpe (jab, golpe fuerte o el golpe de una habilidad)
##   cubrirse   levantar el escudo: para los golpes que llegan de frente durante 1 s como mucho, y
##              al bajarlo queda 1 s sin poder levantarlo
##   esperar    ni lo uno ni lo otro (moverse, saltar, quedarse quieto)
## Pago de cada casilla = dano neto medio (en puntos de %) del PRIMER jugador en los cruces en que se
## dio esa combinacion: lo que hizo menos lo que recibio (ver EncounterLog). Lo que gana uno lo
## pierde el otro: suma cero.
##
## Casillas sin datos. Una combinacion que no ocurrio en la partida lleva su valor NOMINAL, sacado de
## los datos del juego (nominal_matrix), y queda marcada (`cell_counts` = 0):
##                    rival ataca   rival se cubre   rival espera
##   atacar                0             -d              +d
##   cubrirse             +d              0              -d
##   esperar              -d             +d               0
##   d = dano del jab. atacar contra esperar: el golpe entra. atacar contra cubrirse: bloqueado, y
##   el atacante queda 0.5 s sin poder atacar: el otro le pega gratis. cubrirse contra esperar: el
##   escudo se gasto en vano y queda 1 s sin el: el otro le pega sin que pueda cubrirse. Nominal, el
##   juego es un piedra-papel-tijera: sin punto de silla, mezcla optima 1/3 de cada una y valor 0.
##
## Con la matriz (build): estrategias dominadas (ZeroSumGame.eliminate_dominated), punto de silla,
## mezcla optima de cada jugador y valor del juego (ZeroSumGame.solve), y la comparacion con lo que
## jugaron de verdad:
##   mix_first / mix_second   la mezcla real: que parte de sus cruces jugo cada estrategia
##   value_real               pago esperado con las dos mezclas reales (x A y)
##   guarantee_first          lo que la mezcla real del primero le aseguraba contra la mejor
##                            respuesta (su valor de seguridad): nunca mas que el valor del juego
##   guarantee_second         lo mas que la mezcla real del segundo dejaba ganar al primero
##   best_reply_first / _second   la mejor respuesta pura de cada uno a la mezcla real del otro
## Y la decision de cada jugador como problema de teoria de la decision (DecisionAdvice).
##
## Con mas de dos jugadores el informe se hace para los dos FINALISTAS (el ganador y el ultimo
## eliminado); DecisionTracker lleva los cruces de todas las parejas.

const STRATEGIES: int = ActionStates.STRATEGY_COUNT


## La matriz nominal (ver la cabecera). `punish_on_block`: el castigo al atacante bloqueado da
## tiempo a pegarle; `exposed_after_shield`: la espera del escudo da tiempo a pegar a quien lo gasto.
static func nominal_matrix(
	attack_damage: float,
	punish_on_block: bool = true,
	exposed_after_shield: bool = true,
) -> Array[PackedFloat64Array]:
	var hit: float = maxf(attack_damage, 0.0)
	var punish: float = hit if punish_on_block else 0.0
	var exposed: float = hit if exposed_after_shield else 0.0
	return MatrixMath.from_rows(
		[[0.0, -punish, hit], [punish, 0.0, -exposed], [-hit, exposed, 0.0]]
	)


## Monta el informe. `counts` y `sums`: los de EncounterLog (cruces y dano neto por casilla, visto
## por el primero). `nominal`: lo que vale una casilla sin cruces. `follows_first` y
## `follows_second`: EncounterLog.get_follows de cada uno.
static func build(
	counts: Array[PackedFloat64Array],
	sums: Array[PackedFloat64Array],
	nominal: Array[PackedFloat64Array],
	follows_first: Array[PackedFloat64Array],
	follows_second: Array[PackedFloat64Array],
) -> Report:
	var report: Report = Report.new()
	for table: Array[PackedFloat64Array] in [counts, sums, nominal, follows_first, follows_second]:
		if report.error.is_empty():
			report.error = MatrixMath.shape_error(table)
		if report.error.is_empty() and (table.size() != STRATEGIES or table[0].size() != STRATEGIES):
			report.error = "las tablas deben ser de %d x %d" % [STRATEGIES, STRATEGIES]
	if not report.error.is_empty():
		return report
	report.matrix = MatrixMath.make(STRATEGIES, STRATEGIES)
	report.cell_counts = MatrixMath.copy(counts)
	var total_net: float = 0.0
	var first_plays: PackedFloat64Array = _zeros()
	var second_plays: PackedFloat64Array = _zeros()
	for row: int in STRATEGIES:
		for col: int in STRATEGIES:
			var seen: float = counts[row][col]
			if seen > 0.0:
				report.matrix[row][col] = sums[row][col] / seen
				report.observed_cells += 1
			else:
				report.matrix[row][col] = nominal[row][col]
			report.crossings += roundi(seen)
			total_net += sums[row][col]
			first_plays[row] += seen
			second_plays[col] += seen
	report.has_data = report.crossings > 0
	report.mix_first = _to_mix(first_plays)
	report.mix_second = _to_mix(second_plays)
	report.average_real = total_net / report.crossings if report.has_data else 0.0
	report.reduction = ZeroSumGame.eliminate_dominated(report.matrix, true)
	report.reduction_weak = ZeroSumGame.eliminate_dominated(report.matrix, false)
	report.saddle = ZeroSumGame.find_saddle(report.matrix)
	report.solution = ZeroSumGame.solve(report.matrix)
	if not report.solution.valid:
		report.error = report.solution.error
		return report
	report.value_real = ZeroSumGame.expected_payoff(
		report.matrix,
		report.mix_first,
		report.mix_second,
	)
	report.guarantee_first = ZeroSumGame.row_guarantee(report.matrix, report.mix_first)
	report.guarantee_second = ZeroSumGame.col_guarantee(report.matrix, report.mix_second)
	report.best_reply_first = MatrixMath.argmax(
		MatrixMath.mul_vector(report.matrix, report.mix_second),
	)
	report.best_reply_second = MatrixMath.argmin(
		MatrixMath.vector_mul(report.mix_first, report.matrix),
	)
	report.advice_first = DecisionAdvice.analyze(
		report.matrix,
		report.mix_second,
		follows_second,
		ActionStates.STRATEGY_NAMES,
	)
	report.advice_second = DecisionAdvice.analyze(
		flip(report.matrix),
		report.mix_first,
		follows_first,
		ActionStates.STRATEGY_NAMES,
	)
	report.valid = report.advice_first.valid and report.advice_second.valid
	if not report.valid:
		report.error = "%s %s" % [report.advice_first.error, report.advice_second.error]
	return report


## El mismo juego visto por el segundo jugador: -A traspuesta (sus estrategias en las filas).
static func flip(matrix: Array[PackedFloat64Array]) -> Array[PackedFloat64Array]:
	var result: Array[PackedFloat64Array] = MatrixMath.transpose(matrix)
	for row: int in result.size():
		for col: int in result[row].size():
			# Sin "-0": 0 se queda en 0.
			result[row][col] = 0.0 - result[row][col]
	return result


## Reparto de los cruces entre las estrategias; sin cruces, a partes iguales.
static func _to_mix(plays: PackedFloat64Array) -> PackedFloat64Array:
	var total: float = MatrixMath.sum(plays)
	var mix: PackedFloat64Array = PackedFloat64Array()
	for value: float in plays:
		mix.append(value / total if total > 0.0 else 1.0 / plays.size())
	return mix


static func _zeros() -> PackedFloat64Array:
	var values: PackedFloat64Array = PackedFloat64Array()
	values.resize(STRATEGIES)
	values.fill(0.0)
	return values


class Report:
	var valid: bool = false
	var error: String = ""
	## Hubo algun cruce (si no, toda la matriz es nominal y las mezclas reales no significan nada).
	var has_data: bool = false
	var crossings: int = 0
	## matrix[estrategia del primero][estrategia del segundo] = pago del primero.
	var matrix: Array[PackedFloat64Array] = []
	## Cruces observados en cada casilla (0 = su pago es el nominal) y cuantas casillas tienen datos.
	var cell_counts: Array[PackedFloat64Array] = []
	var observed_cells: int = 0
	## Estrategias dominadas (estricta y debil), punto de silla y solucion del juego.
	var reduction: ZeroSumGame.Reduction = null
	var reduction_weak: ZeroSumGame.Reduction = null
	var saddle: ZeroSumGame.Saddle = null
	var solution: ZeroSumGame.Solution = null
	## Mezclas reales y lo que dieron (ver la cabecera).
	var mix_first: PackedFloat64Array = PackedFloat64Array()
	var mix_second: PackedFloat64Array = PackedFloat64Array()
	var value_real: float = 0.0
	## Dano neto medio por cruce que de verdad saco el primero.
	var average_real: float = 0.0
	var guarantee_first: float = 0.0
	var guarantee_second: float = 0.0
	var best_reply_first: int = -1
	var best_reply_second: int = -1
	## La decision de cada uno frente al otro (unidades 1 y 2).
	var advice_first: DecisionAdvice.Advice = null
	var advice_second: DecisionAdvice.Advice = null
