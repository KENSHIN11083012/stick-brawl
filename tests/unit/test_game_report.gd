extends GutTest
## GameReport (el enfrentamiento como juego de suma cero) y DecisionAdvice (la decision de cada
## jugador con los criterios de las unidades 1 y 2), sobre una partida de ejemplo resuelta a mano.
##
## Cruces de la partida (primero en filas, segundo en columnas; cruces / dano neto sumado):
##                 ataca        se cubre      espera
##   atacar       4 / +4       2 / -10       6 / +36
##   cubrirse     2 / +8       0 (nominal)   2 / -6
##   esperar      2 / -14      0 (nominal)   2 / 0
## Matriz de pagos (medias; nominal con jab de 5: cubrirse-cubrirse 0, esperar-cubrirse +5):
##   A = [[1, -5, 6], [4, 0, -3], [-7, 5, 0]]        20 cruces, 7 casillas con datos
## Mezclas reales: primero (12, 4, 4) / 20 = (0.6, 0.2, 0.2) ; segundo (8, 2, 10) / 20 = (0.4, 0.1, 0.5)
## Media real: (4 - 10 + 36 + 8 - 6 - 14 + 0) / 20 = 0.9
## A y = (2.9, 0.1, -2.3) ; x A = (0, -2, 3) ; x A y = 1.74 + 0.02 - 0.46 = 1.3
## Sin dominadas ; minimos de fila -5, -3, -7 y maximos de columna 4, 5, 6: sin punto de silla.
## Solucion (las tres estrategias en la mezcla; sistemas x A = v y A y = v):
##   x = (28, 51, 31) / 110 ; y = (6, 9, 7) / 22 ; valor 3/22 = 0.136364
##
## Decision del primero (pagos A, a priori = mezcla del segundo (0.4, 0.1, 0.5)):
##   Wald: cubrirse (-3) ; Maximax: atacar (6) ; Hurwicz 0.5: 0.5, 0.5, -1 -> atacar (empata con
##   cubrirse) ; Laplace: 2/3, 1/3, -2/3 -> atacar ; Savage: arrepentimientos maximos 10, 9, 11 ->
##   cubrirse ; maxima posibilidad (espera): atacar ; Bayes: 2.9, 0.1, -2.3 -> atacar
##   Con informacion perfecta: 0.4*4 + 0.1*5 + 0.5*6 = 5.1 ; VEIP = 2.2
##   Experimento (mirar la jugada anterior del rival) con follows[atacar][esperar] = 6 y
##   follows[esperar][atacar] = 6:
##     verosimilitudes: ataca (1/9, 1/9, 7/9) ; se cubre (1/3, 1/3, 1/3) ; espera (7/9, 1/9, 1/9)
##     P(venia de atacar) = 7/15, de cubrirse 2/15, de esperar 2/5
##     tras "venia de atacar": (2/21, 1/14, 5/6) -> atacar, 199/42
##     tras "venia de cubrirse": (1/3, 1/4, 5/12) -> atacar, 19/12
##     tras "venia de esperar": (7/9, 1/12, 5/36) -> cubrirse, 97/36
##     pago esperado 199/90 + 19/90 + 97/90 = 3.5 ; vale 3.5 - 2.9 = 0.6
##   Utilidad con R = 10: equivalentes ciertos 2.2163, -0.4216, -3.1200 -> atacar

const TOLERANCE: float = 1.0e-9
const SOLVE_TOLERANCE: float = 1.0e-7
const ATTACK: int = ActionStates.Strategy.ATTACK
const SHIELD: int = ActionStates.Strategy.SHIELD
const WAIT: int = ActionStates.Strategy.WAIT


func _counts() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[4, 2, 6], [2, 0, 2], [2, 0, 2]])


func _sums() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[4, -10, 36], [8, 0, -6], [-14, 0, 0]])


func _matrix() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[1, -5, 6], [4, 0, -3], [-7, 5, 0]])


func _no_follows() -> Array[PackedFloat64Array]:
	return MatrixMath.make(3, 3)


func _rival_follows() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[0, 0, 6], [0, 0, 0], [6, 0, 0]])


func _report() -> GameReport.Report:
	return GameReport.build(
		_counts(),
		_sums(),
		GameReport.nominal_matrix(5.0),
		_no_follows(),
		_rival_follows(),
	)

# --- Matriz nominal ---


func test_nominal_matrix_is_rock_paper_scissors() -> void:
	var nominal: Array[PackedFloat64Array] = GameReport.nominal_matrix(5.0)
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0, -5, 5], [5, 0, -5], [-5, 5, 0]]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(nominal, expected, TOLERANCE))
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(nominal)
	assert_almost_eq(solution.value, 0.0, SOLVE_TOLERANCE)
	for strategy: int in 3:
		assert_almost_eq(solution.row_strategy[strategy], 1.0 / 3.0, SOLVE_TOLERANCE)
	assert_false(ZeroSumGame.find_saddle(nominal).exists)


func test_nominal_matrix_without_punishments_has_a_saddle_at_attack() -> void:
	# Si bloquear no castigara y gastar el escudo no expusiera: atacar siempre.
	var nominal: Array[PackedFloat64Array] = GameReport.nominal_matrix(5.0, false, false)
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0, 0, 5], [0, 0, 0], [-5, 0, 0]]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(nominal, expected, TOLERANCE))
	var saddle: ZeroSumGame.Saddle = ZeroSumGame.find_saddle(nominal)
	assert_true(saddle.exists)
	assert_almost_eq(saddle.value, 0.0, TOLERANCE)
	assert_eq(saddle.maximin_row, ATTACK)


func test_flip_is_the_game_seen_by_the_second_player() -> void:
	var flipped: Array[PackedFloat64Array] = GameReport.flip(_matrix())
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[-1, -4, 7], [5, 0, -5], [-6, 3, 0]]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(flipped, expected, TOLERANCE))
	assert_almost_eq(
		ZeroSumGame.solve(flipped).value,
		-ZeroSumGame.solve(_matrix()).value,
		SOLVE_TOLERANCE,
	)

# --- Informe ---


func test_matrix_takes_the_means_and_the_nominal_where_there_is_no_data() -> void:
	var report: GameReport.Report = _report()
	assert_true(report.valid, report.error)
	assert_true(MatrixMath.is_equal_approx_matrix(report.matrix, _matrix(), TOLERANCE))
	assert_eq(report.crossings, 20)
	assert_eq(report.observed_cells, 7)
	assert_true(report.has_data)
	assert_almost_eq(report.cell_counts[SHIELD][SHIELD], 0.0, TOLERANCE, "nominal")
	assert_almost_eq(report.cell_counts[WAIT][SHIELD], 0.0, TOLERANCE, "nominal")
	assert_almost_eq(report.cell_counts[ATTACK][WAIT], 6.0, TOLERANCE)


func test_real_mixes_and_what_they_gave() -> void:
	var report: GameReport.Report = _report()
	assert_almost_eq(report.mix_first[ATTACK], 0.6, TOLERANCE)
	assert_almost_eq(report.mix_first[SHIELD], 0.2, TOLERANCE)
	assert_almost_eq(report.mix_first[WAIT], 0.2, TOLERANCE)
	assert_almost_eq(report.mix_second[ATTACK], 0.4, TOLERANCE)
	assert_almost_eq(report.mix_second[SHIELD], 0.1, TOLERANCE)
	assert_almost_eq(report.mix_second[WAIT], 0.5, TOLERANCE)
	assert_almost_eq(report.average_real, 0.9, TOLERANCE)
	assert_almost_eq(report.value_real, 1.3, TOLERANCE)
	assert_almost_eq(report.guarantee_first, -2.0, TOLERANCE)
	assert_almost_eq(report.guarantee_second, 2.9, TOLERANCE)
	assert_eq(report.best_reply_first, ATTACK)
	assert_eq(report.best_reply_second, SHIELD)


func test_dominated_strategies_and_saddle_point() -> void:
	var report: GameReport.Report = _report()
	assert_true(report.reduction.steps.is_empty(), "ninguna dominada")
	assert_true(report.reduction_weak.steps.is_empty())
	assert_false(report.saddle.exists)
	assert_almost_eq(report.saddle.maximin, -3.0, TOLERANCE)
	assert_almost_eq(report.saddle.minimax, 4.0, TOLERANCE)


func test_optimal_mixes_and_value_of_the_game() -> void:
	var solution: ZeroSumGame.Solution = _report().solution
	assert_true(solution.valid, solution.error)
	assert_false(solution.pure)
	assert_almost_eq(solution.value, 3.0 / 22.0, SOLVE_TOLERANCE)
	assert_almost_eq(solution.row_strategy[ATTACK], 28.0 / 110.0, SOLVE_TOLERANCE)
	assert_almost_eq(solution.row_strategy[SHIELD], 51.0 / 110.0, SOLVE_TOLERANCE)
	assert_almost_eq(solution.row_strategy[WAIT], 31.0 / 110.0, SOLVE_TOLERANCE)
	assert_almost_eq(solution.col_strategy[ATTACK], 6.0 / 22.0, SOLVE_TOLERANCE)
	assert_almost_eq(solution.col_strategy[SHIELD], 9.0 / 22.0, SOLVE_TOLERANCE)
	assert_almost_eq(solution.col_strategy[WAIT], 7.0 / 22.0, SOLVE_TOLERANCE)


func test_a_real_mix_never_guarantees_more_than_the_value() -> void:
	var report: GameReport.Report = _report()
	assert_lte(report.guarantee_first, report.solution.value + SOLVE_TOLERANCE)
	assert_gte(report.guarantee_second, report.solution.value - SOLVE_TOLERANCE)
	# Y la mezcla optima si lo asegura.
	assert_almost_eq(
		ZeroSumGame.row_guarantee(report.matrix, report.solution.row_strategy),
		report.solution.value,
		SOLVE_TOLERANCE,
	)


func test_a_match_without_crossings_is_all_nominal() -> void:
	var report: GameReport.Report = GameReport.build(
		_no_follows(),
		_no_follows(),
		GameReport.nominal_matrix(5.0),
		_no_follows(),
		_no_follows(),
	)
	assert_true(report.valid, report.error)
	assert_false(report.has_data)
	assert_eq(report.crossings, 0)
	assert_eq(report.observed_cells, 0)
	assert_almost_eq(report.solution.value, 0.0, SOLVE_TOLERANCE)
	for strategy: int in 3:
		assert_almost_eq(
			report.mix_first[strategy],
			1.0 / 3.0,
			TOLERANCE,
			"sin datos, a partes iguales",
		)
		assert_almost_eq(report.solution.col_strategy[strategy], 1.0 / 3.0, SOLVE_TOLERANCE)
	assert_almost_eq(report.average_real, 0.0, TOLERANCE)


func test_a_matrix_with_a_dominated_strategy() -> void:
	# El segundo nunca se cubrio y esperar le sale siempre peor que atacar: columna dominada.
	var counts: Array[PackedFloat64Array] = MatrixMath.from_rows([[2, 0, 2], [2, 0, 2], [2, 0, 2]])
	var sums: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0, 0, 12], [-4, 0, 6], [-10, 0, 2]]
	)
	var report: GameReport.Report = GameReport.build(
		counts,
		sums,
		GameReport.nominal_matrix(5.0),
		_no_follows(),
		_no_follows(),
	)
	# A = [[0, -5, 6], [-2, 0, 3], [-5, 5, 1]]: la columna "espera" (6, 3, 1) paga mas que
	# "ataca" (0, -2, -5) en todas las filas.
	assert_true(report.valid, report.error)
	assert_eq(report.reduction.removed_cols, PackedInt32Array([WAIT]))
	assert_string_contains(report.reduction.steps[0], "columna 2 dominada por columna 0")
	assert_almost_eq(report.solution.col_strategy[WAIT], 0.0, SOLVE_TOLERANCE)


func test_tables_of_the_wrong_size_are_a_controlled_error() -> void:
	var report: GameReport.Report = GameReport.build(
		MatrixMath.make(2, 2),
		_sums(),
		GameReport.nominal_matrix(5.0),
		_no_follows(),
		_no_follows(),
	)
	assert_false(report.valid)
	assert_string_contains(report.error, "3 x 3")
	assert_false(
		GameReport
		.build([], _sums(), GameReport.nominal_matrix(5.0), _no_follows(), _no_follows())
		.valid,
	)

# --- Decision de cada jugador ---


func test_criteria_without_probabilities_for_the_first_player() -> void:
	var advice: DecisionAdvice.Advice = _report().advice_first
	assert_true(advice.valid, advice.error)
	assert_eq(advice.choices.size(), PayoffMatrix.Criterion.size())
	var wald: PayoffMatrix.Choice = advice.choices[PayoffMatrix.Criterion.WALD]
	assert_eq(wald.best, SHIELD)
	assert_almost_eq(wald.value, -3.0, TOLERANCE)
	var maximax: PayoffMatrix.Choice = advice.choices[PayoffMatrix.Criterion.MAXIMAX]
	assert_eq(maximax.best, ATTACK)
	assert_almost_eq(maximax.value, 6.0, TOLERANCE)
	var hurwicz: PayoffMatrix.Choice = advice.choices[PayoffMatrix.Criterion.HURWICZ]
	assert_eq(hurwicz.best, ATTACK)
	assert_eq(hurwicz.ties, PackedInt32Array([ATTACK, SHIELD]), "0.5 y 0.5")
	var laplace: PayoffMatrix.Choice = advice.choices[PayoffMatrix.Criterion.LAPLACE]
	assert_eq(laplace.best, ATTACK)
	assert_almost_eq(laplace.value, 2.0 / 3.0, TOLERANCE)
	var savage: PayoffMatrix.Choice = advice.choices[PayoffMatrix.Criterion.SAVAGE]
	assert_eq(savage.best, SHIELD)
	assert_almost_eq(savage.value, 9.0, TOLERANCE)
	assert_eq(savage.scores, PackedFloat64Array([10.0, 9.0, 11.0]))


func test_criteria_with_the_rival_mix_as_prior() -> void:
	var advice: DecisionAdvice.Advice = _report().advice_first
	var likely: PayoffMatrix.Choice = advice.choices[PayoffMatrix.Criterion.MAXIMUM_LIKELIHOOD]
	assert_eq(likely.state, WAIT, "lo que mas hace el rival es esperar")
	assert_eq(likely.best, ATTACK)
	var bayes: PayoffMatrix.Choice = advice.choices[PayoffMatrix.Criterion.BAYES]
	assert_eq(bayes.best, ATTACK)
	assert_almost_eq(bayes.scores[ATTACK], 2.9, TOLERANCE)
	assert_almost_eq(bayes.scores[SHIELD], 0.1, TOLERANCE)
	assert_almost_eq(bayes.scores[WAIT], -2.3, TOLERANCE)
	assert_almost_eq(advice.perfect.with_information, 5.1, TOLERANCE)
	assert_almost_eq(advice.perfect.value, 2.2, TOLERANCE)


func test_bayes_choice_is_the_best_reply_to_the_real_mix() -> void:
	var report: GameReport.Report = _report()
	assert_eq(
		report.advice_first.choices[PayoffMatrix.Criterion.BAYES].best,
		report.best_reply_first,
	)
	var second: PayoffMatrix.Choice = report.advice_second.choices[PayoffMatrix.Criterion.BAYES]
	assert_eq(second.best, report.best_reply_second)
	# El segundo, contra (0.6, 0.2, 0.2): 0, 2, -3 -> cubrirse.
	assert_almost_eq(second.scores[ATTACK], 0.0, TOLERANCE)
	assert_almost_eq(second.scores[SHIELD], 2.0, TOLERANCE)
	assert_almost_eq(second.scores[WAIT], -3.0, TOLERANCE)


func test_likelihoods_estimated_from_consecutive_crossings() -> void:
	var likelihood: Array[PackedFloat64Array] = DecisionAdvice.estimate_likelihood(_rival_follows())
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[
			[1.0 / 9.0, 1.0 / 9.0, 7.0 / 9.0],
			[1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0],
			[7.0 / 9.0, 1.0 / 9.0, 1.0 / 9.0],
		]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(likelihood, expected, TOLERANCE))


func test_posterior_after_watching_the_previous_play() -> void:
	var advice: DecisionAdvice.Advice = _report().advice_first
	var posterior: BayesPosterior.Result = advice.posterior
	assert_true(posterior.valid, posterior.error)
	assert_almost_eq(posterior.marginal[ATTACK], 7.0 / 15.0, TOLERANCE)
	assert_almost_eq(posterior.marginal[SHIELD], 2.0 / 15.0, TOLERANCE)
	assert_almost_eq(posterior.marginal[WAIT], 2.0 / 5.0, TOLERANCE)
	assert_almost_eq(
		posterior.posterior[ATTACK][WAIT],
		5.0 / 6.0,
		TOLERANCE,
		"venia de atacar: espera",
	)
	assert_almost_eq(posterior.posterior[ATTACK][ATTACK], 2.0 / 21.0, TOLERANCE)
	assert_almost_eq(
		posterior.posterior[WAIT][ATTACK],
		7.0 / 9.0,
		TOLERANCE,
		"venia de esperar: ataca",
	)
	assert_almost_eq(posterior.posterior[SHIELD][SHIELD], 0.25, TOLERANCE)


func test_value_of_watching_the_previous_play() -> void:
	var advice: DecisionAdvice.Advice = _report().advice_first
	assert_almost_eq(advice.experiment.without_information, 2.9, TOLERANCE)
	assert_almost_eq(advice.experiment.with_information, 3.5, TOLERANCE)
	assert_almost_eq(advice.experiment.value, 0.6, TOLERANCE)
	assert_eq(advice.experiment.choices, PackedInt32Array([ATTACK, ATTACK, SHIELD]))
	assert_lte(advice.experiment.value, advice.perfect.value + TOLERANCE, "nunca mas que el VEIP")


func test_decision_tree_agrees_and_gives_the_optimal_path() -> void:
	var advice: DecisionAdvice.Advice = _report().advice_first
	assert_almost_eq(advice.tree_value, 3.5, TOLERANCE)
	assert_eq(
		advice.tree_path,
		PackedStringArray(
			[
				"informacion -> mirar su jugada anterior",
				"venia de atacar -> atacar",
				"venia de cubrirse -> atacar",
				"venia de esperar -> cubrirse",
			]
		),
	)
	assert_almost_eq(advice.tree.children[0].value, 2.9, TOLERANCE, "sin mirar: la regla de Bayes")


func test_without_consecutive_crossings_watching_is_worth_nothing() -> void:
	# El segundo jugador: no hay datos de las jugadas seguidas del primero.
	var advice: DecisionAdvice.Advice = _report().advice_second
	assert_true(advice.valid, advice.error)
	assert_almost_eq(advice.experiment.value, 0.0, TOLERANCE)
	assert_almost_eq(advice.tree_value, 2.0, TOLERANCE)
	assert_eq(advice.tree_path[0], "informacion -> sin mirar", "a igualdad, la primera rama")
	assert_eq(advice.tree_path[1], "sin mirar -> cubrirse")


func test_utility_of_a_risk_averse_and_a_risk_seeking_player() -> void:
	var advice: DecisionAdvice.Advice = _report().advice_first
	assert_eq(advice.averse.best, ATTACK)
	assert_almost_eq(advice.averse.scores[ATTACK], 2.2163, 0.0001)
	assert_almost_eq(advice.averse.scores[SHIELD], -0.4216, 0.0001)
	assert_almost_eq(advice.averse.scores[WAIT], -3.1200, 0.0001)
	assert_lt(advice.averse.scores[ATTACK], 2.9, "con miedo, atacar vale menos que su media")
	assert_eq(advice.seeking.best, ATTACK)
	assert_gt(advice.seeking.scores[ATTACK], 2.9, "con propension, mas que su media")


func test_indifference_curve_between_the_worst_and_the_best_payoff() -> void:
	var advice: DecisionAdvice.Advice = _report().advice_first
	assert_almost_eq(advice.worst, -7.0, TOLERANCE)
	assert_almost_eq(advice.best, 6.0, TOLERANCE)
	assert_eq(advice.indifference.size(), DecisionAdvice.CURVE_STEPS + 1)
	assert_almost_eq(advice.indifference[0].y, 0.0, 0.0001)
	assert_almost_eq(advice.indifference[DecisionAdvice.CURVE_STEPS].y, 1.0, 0.0001)
	# El punto medio (-0.5), a mano: (U(-0.5) - U(-7)) / (U(6) - U(-7)) = 0.6570
	assert_almost_eq(advice.indifference[4].x, -0.5, 0.0001)
	assert_almost_eq(advice.indifference[4].y, 0.6570, 0.0001)


func test_advice_with_bad_data_is_a_controlled_error() -> void:
	var names: PackedStringArray = ActionStates.STRATEGY_NAMES
	var wrong_prior: DecisionAdvice.Advice = DecisionAdvice.analyze(
		_matrix(),
		PackedFloat64Array([0.5, 0.2, 0.2]),
		_no_follows(),
		names,
	)
	assert_false(wrong_prior.valid)
	assert_string_contains(wrong_prior.error, "suman 0.9")
	assert_false(
		DecisionAdvice.analyze(_matrix(), PackedFloat64Array([0.4, 0.1, 0.5]), MatrixMath.make(2, 2), names).valid,
	)
	assert_false(
		DecisionAdvice
		.analyze(_matrix(), PackedFloat64Array([0.4, 0.1, 0.5]), _no_follows(), PackedStringArray(
			["a", "b"]
		))
		.valid,
	)
	assert_false(DecisionAdvice.analyze([], PackedFloat64Array([1.0]), _no_follows(), names).valid)
