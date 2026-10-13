extends GutTest
## UtilityFunction: utilidad exponencial, equivalente cierto y curva de indiferencia, con cuentas
## hechas a mano.
##
## Loteria L: 100 con probabilidad 0.5, 0 con 0.5. Valor esperado 50.
##   Aversion, R = 100:  U(100) = 100*(1 - e^-1) = 63.2121 ; UE = 31.6060
##                       EC = -100*ln(1 - 0.316060) = -100*ln(0.683940) = 37.9885 ; prima 12.0115
##   Propension, R = -100: U(100) = 100*(e - 1) = 171.8282 ; UE = 85.9141
##                       EC = 100*ln(1 + 0.859141) = 62.0115 ; prima -12.0115
##   Neutral: EC = 50.
## Probabilidad de indiferencia entre 50 seguros y "100 con p, 0 con 1 - p":
##   R = 100: (1 - e^-0.5) / (1 - e^-1) = 0.393469 / 0.632121 = 0.622459
##   R = -100: (e^0.5 - 1) / (e - 1) = 0.648721 / 1.718282 = 0.377541 ; neutral: 0.5
## Goferbroke con R = 500: perforar (700 con 0.25, -100 con 0.75)
##   U(700) = 500*(1 - e^-1.4) = 376.7015 ; U(-100) = 500*(1 - e^0.2) = -110.7014
##   UE = 94.1754 - 83.0260 = 11.1493 ; EC = -500*ln(1 - 0.0222987) = 11.2755 < 90 -> vender

const TOLERANCE: float = 1.0e-9
const HAND: float = 0.0001


func _lottery() -> PackedFloat64Array:
	return PackedFloat64Array([100.0, 0.0])


func _half() -> PackedFloat64Array:
	return PackedFloat64Array([0.5, 0.5])


func test_utility_of_zero_is_zero_and_neutral_is_the_amount() -> void:
	for tolerance: float in [100.0, -100.0, 7.5, UtilityFunction.NEUTRAL]:
		assert_almost_eq(UtilityFunction.utility(0.0, tolerance), 0.0, TOLERANCE)
	assert_almost_eq(UtilityFunction.utility(42.0), 42.0, TOLERANCE)
	assert_almost_eq(UtilityFunction.utility(-17.5, UtilityFunction.NEUTRAL), -17.5, TOLERANCE)
	assert_almost_eq(UtilityFunction.utility(42.0, INF), 42.0, TOLERANCE, "R infinito es neutral")


func test_utility_values_by_hand() -> void:
	assert_almost_eq(UtilityFunction.utility(100.0, 100.0), 63.2121, HAND)
	assert_almost_eq(UtilityFunction.utility(100.0, -100.0), 171.8282, HAND)
	assert_almost_eq(UtilityFunction.utility(700.0, 500.0), 376.7015, HAND)
	assert_almost_eq(UtilityFunction.utility(-100.0, 500.0), -110.7014, HAND)


func test_risk_aversion_is_concave_and_risk_seeking_is_convex() -> void:
	# La utilidad del punto medio frente a la media de las utilidades de los extremos.
	var averse_mid: float = UtilityFunction.utility(50.0, 100.0)
	var averse_mean: float = 0.5 * UtilityFunction.utility(100.0, 100.0)
	assert_gt(averse_mid, averse_mean, "concava")
	var seeking_mid: float = UtilityFunction.utility(50.0, -100.0)
	var seeking_mean: float = 0.5 * UtilityFunction.utility(100.0, -100.0)
	assert_lt(seeking_mid, seeking_mean, "convexa")


func test_utility_always_grows_with_the_amount() -> void:
	for tolerance: float in [100.0, -100.0, 20.0, -20.0, 0.0]:
		var previous: float = UtilityFunction.utility(-200.0, tolerance)
		for amount: int in range(-190, 201, 10):
			var value: float = UtilityFunction.utility(float(amount), tolerance)
			assert_gt(value, previous, "R %s en %d" % [tolerance, amount])
			previous = value


func test_inverse_undoes_utility() -> void:
	for tolerance: float in [100.0, -100.0, 30.0, 0.0]:
		for amount: float in [-50.0, 0.0, 12.5, 90.0]:
			var back: float = UtilityFunction.inverse(
				UtilityFunction.utility(amount, tolerance),
				tolerance,
			)
			assert_almost_eq(back, amount, 1.0e-7, "R %s, x %s" % [tolerance, amount])


func test_inverse_outside_the_range_of_utility_is_nan() -> void:
	assert_true(is_nan(UtilityFunction.inverse(100.0, 100.0)), "con aversion U nunca llega a R")
	assert_true(is_nan(UtilityFunction.inverse(150.0, 100.0)))
	assert_true(is_nan(UtilityFunction.inverse(-100.0, -100.0)), "con propension U nunca baja de R")


func test_certainty_equivalent_of_a_risk_averse_player() -> void:
	assert_almost_eq(UtilityFunction.expected_utility(_lottery(), _half(), 100.0), 31.6060, HAND)
	assert_almost_eq(
		UtilityFunction.certainty_equivalent(_lottery(), _half(), 100.0),
		37.9885,
		HAND,
	)
	assert_almost_eq(UtilityFunction.risk_premium(_lottery(), _half(), 100.0), 12.0115, HAND)


func test_certainty_equivalent_of_a_risk_seeking_player() -> void:
	assert_almost_eq(UtilityFunction.expected_utility(_lottery(), _half(), -100.0), 85.9141, HAND)
	assert_almost_eq(
		UtilityFunction.certainty_equivalent(_lottery(), _half(), -100.0),
		62.0115,
		HAND,
	)
	assert_almost_eq(UtilityFunction.risk_premium(_lottery(), _half(), -100.0), -12.0115, HAND)


func test_certainty_equivalent_of_a_neutral_player_is_the_expected_value() -> void:
	assert_almost_eq(UtilityFunction.expected_value(_lottery(), _half()), 50.0, TOLERANCE)
	assert_almost_eq(UtilityFunction.certainty_equivalent(_lottery(), _half()), 50.0, TOLERANCE)
	assert_almost_eq(UtilityFunction.risk_premium(_lottery(), _half()), 0.0, TOLERANCE)


func test_more_fear_means_a_lower_certainty_equivalent() -> void:
	var previous: float = 50.0
	for tolerance: float in [1000.0, 300.0, 100.0, 50.0, 20.0]:
		var equivalent: float = UtilityFunction.certainty_equivalent(_lottery(), _half(), tolerance)
		assert_lt(equivalent, previous, "R %s" % tolerance)
		assert_gt(equivalent, 0.0, "nunca por debajo del peor resultado")
		previous = equivalent


func test_a_sure_thing_is_its_own_certainty_equivalent() -> void:
	var sure: PackedFloat64Array = PackedFloat64Array([90.0, 90.0])
	for tolerance: float in [100.0, -100.0, 0.0]:
		assert_almost_eq(
			UtilityFunction.certainty_equivalent(sure, _half(), tolerance),
			90.0,
			1.0e-7,
			"R %s" % tolerance,
		)
	assert_almost_eq(
		UtilityFunction.certainty_equivalent(
			PackedFloat64Array([7.0]),
			PackedFloat64Array([1.0]),
			10.0,
		),
		7.0,
		1.0e-7,
		"un solo resultado",
	)


func test_indifference_probability_by_hand() -> void:
	assert_almost_eq(
		UtilityFunction.indifference_probability(50.0, 0.0, 100.0, 100.0),
		0.622459,
		0.000001,
	)
	assert_almost_eq(
		UtilityFunction.indifference_probability(50.0, 0.0, 100.0, -100.0),
		0.377541,
		0.000001,
	)
	assert_almost_eq(UtilityFunction.indifference_probability(50.0, 0.0, 100.0), 0.5, TOLERANCE)
	assert_almost_eq(
		UtilityFunction.indifference_probability(0.0, 0.0, 100.0, 100.0),
		0.0,
		TOLERANCE,
	)
	assert_almost_eq(
		UtilityFunction.indifference_probability(100.0, 0.0, 100.0, 100.0),
		1.0,
		TOLERANCE,
	)


func test_indifference_probability_matches_the_certainty_equivalent() -> void:
	# Si 37.9885 es el EC de "100 con 0.5", la probabilidad de indiferencia de 37.9885 es 0.5.
	var equivalent: float = UtilityFunction.certainty_equivalent(_lottery(), _half(), 100.0)
	assert_almost_eq(
		UtilityFunction.indifference_probability(equivalent, 0.0, 100.0, 100.0),
		0.5,
		1.0e-7,
	)


func test_indifference_probability_with_bad_data_is_nan() -> void:
	assert_true(is_nan(UtilityFunction.indifference_probability(50.0, 100.0, 0.0)), "mejor < peor")
	assert_true(is_nan(UtilityFunction.indifference_probability(50.0, 10.0, 10.0)), "mejor = peor")
	assert_true(is_nan(UtilityFunction.indifference_probability(150.0, 0.0, 100.0)), "fuera")
	assert_true(is_nan(UtilityFunction.indifference_probability(-1.0, 0.0, 100.0)), "fuera")
	assert_true(is_nan(UtilityFunction.indifference_probability(NAN, 0.0, 100.0)))


func test_indifference_curve_goes_from_zero_to_one_and_never_goes_down() -> void:
	for tolerance: float in [100.0, -100.0, 0.0]:
		var curve: PackedVector2Array = UtilityFunction.indifference_curve(
			0.0,
			100.0,
			10,
			tolerance,
		)
		assert_eq(curve.size(), 11)
		assert_almost_eq(curve[0].x, 0.0, 0.0001)
		assert_almost_eq(curve[0].y, 0.0, 0.0001)
		assert_almost_eq(curve[10].x, 100.0, 0.0001)
		assert_almost_eq(curve[10].y, 1.0, 0.0001)
		for index: int in range(1, curve.size()):
			assert_gt(curve[index].y, curve[index - 1].y, "R %s, punto %d" % [tolerance, index])


func test_indifference_curve_is_above_the_line_with_aversion_and_below_with_propension() -> void:
	var averse: PackedVector2Array = UtilityFunction.indifference_curve(0.0, 100.0, 10, 100.0)
	var seeking: PackedVector2Array = UtilityFunction.indifference_curve(0.0, 100.0, 10, -100.0)
	var neutral: PackedVector2Array = UtilityFunction.indifference_curve(0.0, 100.0, 10)
	for index: int in range(1, 10):
		var line: float = index / 10.0
		assert_almost_eq(neutral[index].y, line, 0.0001, "el neutral es la recta")
		assert_gt(averse[index].y, line, "aversion, punto %d" % index)
		assert_lt(seeking[index].y, line, "propension, punto %d" % index)
	assert_almost_eq(averse[5].y, 0.622459, 0.0001, "el punto medio, hecho a mano")


func test_indifference_curve_with_bad_data_is_empty() -> void:
	assert_true(UtilityFunction.indifference_curve(0.0, 100.0, 0).is_empty())
	assert_true(UtilityFunction.indifference_curve(100.0, 0.0, 10).is_empty())


func test_choose_with_risk_aversion_sells_goferbroke() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[700, -100], [90, 90]])
	var prior: PackedFloat64Array = PackedFloat64Array([0.25, 0.75])
	var neutral: PayoffMatrix.Choice = UtilityFunction.choose(payoffs, prior)
	assert_true(neutral.valid, neutral.error)
	assert_eq(neutral.best, 0, "sin miedo: perforar (100 frente a 90)")
	assert_almost_eq(neutral.scores[0], 100.0, 1.0e-7)
	var averse: PayoffMatrix.Choice = UtilityFunction.choose(payoffs, prior, 500.0)
	assert_true(averse.valid, averse.error)
	assert_eq(averse.best, 1, "con R = 500: vender")
	assert_almost_eq(averse.scores[0], 11.2755, HAND, "equivalente cierto de perforar")
	assert_almost_eq(averse.scores[1], 90.0, 1.0e-7)
	var seeking: PayoffMatrix.Choice = UtilityFunction.choose(payoffs, prior, -500.0)
	assert_eq(seeking.best, 0, "con propension: perforar")
	assert_gt(seeking.scores[0], 100.0, "y lo valora por encima de su valor esperado")


func test_choose_with_neutral_utility_is_the_bayes_rule() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[40, 45, 5], [70, 30, -13], [53, 45, -5]]
	)
	var prior: PackedFloat64Array = PackedFloat64Array([0.5, 0.3, 0.2])
	var by_utility: PayoffMatrix.Choice = UtilityFunction.choose(payoffs, prior)
	var by_bayes: PayoffMatrix.Choice = PayoffMatrix.bayes(payoffs, prior)
	assert_eq(by_utility.best, by_bayes.best)
	for index: int in 3:
		assert_almost_eq(by_utility.scores[index], by_bayes.scores[index], 1.0e-7)


func test_lottery_with_probabilities_that_do_not_add_up_to_one_is_a_controlled_error() -> void:
	var wrong: PackedFloat64Array = PackedFloat64Array([0.5, 0.4])
	assert_string_contains(UtilityFunction.lottery_error(_lottery(), wrong), "suman 0.9")
	assert_true(is_nan(UtilityFunction.expected_value(_lottery(), wrong)))
	assert_true(is_nan(UtilityFunction.expected_utility(_lottery(), wrong, 100.0)))
	assert_true(is_nan(UtilityFunction.certainty_equivalent(_lottery(), wrong, 100.0)))
	assert_true(is_nan(UtilityFunction.risk_premium(_lottery(), wrong, 100.0)))
	var choice: PayoffMatrix.Choice = UtilityFunction.choose(
		MatrixMath.from_rows([[1, 2], [3, 4]]),
		wrong,
		100.0,
	)
	assert_false(choice.valid)
	assert_string_contains(choice.error, "suman")


func test_other_bad_lotteries_are_controlled_errors() -> void:
	assert_string_contains(
		UtilityFunction.lottery_error(PackedFloat64Array(), PackedFloat64Array()),
		"no tiene resultados",
	)
	assert_string_contains(
		UtilityFunction.lottery_error(_lottery(), PackedFloat64Array([1.0])),
		"hacen falta 2",
	)
	assert_string_contains(
		UtilityFunction.lottery_error(PackedFloat64Array([INF, 0.0]), _half()),
		"no es un numero",
	)
	assert_eq(UtilityFunction.lottery_error(_lottery(), _half()), "")
	assert_false(UtilityFunction.choose([], _half()).valid)


func test_choose_reports_payoffs_too_large_for_the_tolerance() -> void:
	# e^(100000 / 1) no cabe en un numero: error controlado, no un NAN suelto.
	var choice: PayoffMatrix.Choice = UtilityFunction.choose(
		MatrixMath.from_rows([[-100000, 5], [1, 2]]),
		_half(),
		1.0,
	)
	assert_false(choice.valid)
	assert_string_contains(choice.error, "rango")
