extends GutTest
## PayoffMatrix: los criterios de decision con matriz de pagos, sobre dos ejemplos resueltos a mano.
##
## Ejemplo 1 (inversion). Alternativas: bonos, acciones, deposito. Estados: crecimiento, estable,
## recesion. Probabilidades a priori 0.5, 0.3, 0.2.
##              crec.  estable  recesion | peor  mejor  media  Hurwicz(0.5)  esperado
##   bonos        40      45        5    |   5     45     30       25          34.5
##   acciones     70      30      -13    | -13     70     29       28.5        41.4
##   deposito     53      45       -5    |  -5     53     31       24          39.0
##   mejor de cada estado: 70, 45, 5
##   arrepentimiento: bonos 30, 0, 0 (max 30); acciones 0, 15, 18 (max 18); deposito 17, 0, 10 (max 17)
##   con informacion perfecta: 0.5*70 + 0.3*45 + 0.2*5 = 49.5 ; VEIP = 49.5 - 41.4 = 8.1
##
## Ejemplo 2 (Goferbroke, Hillier y Lieberman). Alternativas: perforar, vender. Estados: petroleo,
## seco. A priori 0.25 y 0.75. Pagos: perforar 700 / -100; vender 90 / 90.
##   maximin: vender (90). Maxima posibilidad (seco): vender. Bayes: perforar (100 frente a 90).
##   con informacion perfecta: 0.25*700 + 0.75*90 = 242.5 ; VEIP = 142.5
##   sondeo sismico: P(desfavorable | petroleo) = 0.4, P(favorable | petroleo) = 0.6,
##                   P(desfavorable | seco) = 0.8, P(favorable | seco) = 0.2
##   P(desfavorable) = 0.7, P(favorable) = 0.3 ; tras desfavorable se vende (90) y tras favorable
##   se perfora (0.5*700 - 0.5*100 = 300) ; pago esperado 0.7*90 + 0.3*300 = 153 ; VEE = 53

const TOLERANCE: float = 1.0e-9
const BONDS: int = 0
const STOCKS: int = 1
const DEPOSIT: int = 2
const DRILL: int = 0
const SELL: int = 1


func _investment() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[40, 45, 5], [70, 30, -13], [53, 45, -5]])


func _investment_prior() -> PackedFloat64Array:
	return PackedFloat64Array([0.5, 0.3, 0.2])


func _goferbroke() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[700, -100], [90, 90]])


func _goferbroke_prior() -> PackedFloat64Array:
	return PackedFloat64Array([0.25, 0.75])


func _assert_scores(choice: PayoffMatrix.Choice, expected: Array[float], what: String) -> void:
	assert_true(choice.valid, "%s: %s" % [what, choice.error])
	assert_eq(choice.scores.size(), expected.size(), what)
	for index: int in mini(choice.scores.size(), expected.size()):
		assert_almost_eq(
			choice.scores[index],
			expected[index],
			TOLERANCE,
			"%s [%d]" % [what, index],
		)


func test_wald_takes_the_best_of_the_worst() -> void:
	var choice: PayoffMatrix.Choice = PayoffMatrix.wald(_investment())
	_assert_scores(choice, [5.0, -13.0, -5.0], "Wald")
	assert_eq(choice.best, BONDS)
	assert_almost_eq(choice.value, 5.0, TOLERANCE)
	assert_eq(choice.ties, PackedInt32Array([BONDS]))


func test_maximax_takes_the_best_of_the_best() -> void:
	var choice: PayoffMatrix.Choice = PayoffMatrix.maximax(_investment())
	_assert_scores(choice, [45.0, 70.0, 53.0], "Maximax")
	assert_eq(choice.best, STOCKS)
	assert_almost_eq(choice.value, 70.0, TOLERANCE)


func test_hurwicz_weighs_best_and_worst_with_alpha() -> void:
	var half: PayoffMatrix.Choice = PayoffMatrix.hurwicz(_investment(), 0.5)
	_assert_scores(half, [25.0, 28.5, 24.0], "Hurwicz 0.5")
	assert_eq(half.best, STOCKS)
	# alfa 0.2: bonos 0.2*45 + 0.8*5 = 13 ; acciones 14 - 10.4 = 3.6 ; deposito 10.6 - 4 = 6.6
	var cautious: PayoffMatrix.Choice = PayoffMatrix.hurwicz(_investment(), 0.2)
	_assert_scores(cautious, [13.0, 3.6, 6.6], "Hurwicz 0.2")
	assert_eq(cautious.best, BONDS)


func test_hurwicz_with_alpha_one_is_maximax_and_with_zero_is_wald() -> void:
	var optimist: PayoffMatrix.Choice = PayoffMatrix.hurwicz(_investment(), 1.0)
	var pessimist: PayoffMatrix.Choice = PayoffMatrix.hurwicz(_investment(), 0.0)
	assert_eq(optimist.scores, PayoffMatrix.maximax(_investment()).scores)
	assert_eq(pessimist.scores, PayoffMatrix.wald(_investment()).scores)


func test_hurwicz_rejects_an_alpha_outside_zero_one() -> void:
	assert_false(PayoffMatrix.hurwicz(_investment(), 1.2).valid)
	assert_false(PayoffMatrix.hurwicz(_investment(), -0.1).valid)
	assert_string_contains(PayoffMatrix.hurwicz(_investment(), 1.2).error, "alfa")
	assert_false(PayoffMatrix.hurwicz(_investment(), NAN).valid)


func test_laplace_takes_the_best_average() -> void:
	var choice: PayoffMatrix.Choice = PayoffMatrix.laplace(_investment())
	_assert_scores(choice, [30.0, 29.0, 31.0], "Laplace")
	assert_eq(choice.best, DEPOSIT)


func test_regret_matrix() -> void:
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[30, 0, 0], [0, 15, 18], [17, 0, 10]]
	)
	assert_true(
		MatrixMath.is_equal_approx_matrix(PayoffMatrix.regret_matrix(_investment()), expected),
	)


func test_savage_takes_the_smallest_of_the_largest_regrets() -> void:
	var choice: PayoffMatrix.Choice = PayoffMatrix.savage(_investment())
	_assert_scores(choice, [30.0, 18.0, 17.0], "Savage")
	assert_eq(choice.best, DEPOSIT)
	assert_almost_eq(choice.value, 17.0, TOLERANCE)


func test_maximum_likelihood_looks_only_at_the_most_likely_state() -> void:
	var choice: PayoffMatrix.Choice = PayoffMatrix.maximum_likelihood(
		_investment(),
		_investment_prior(),
	)
	assert_eq(choice.state, 0, "el estado mas probable es crecimiento")
	_assert_scores(choice, [40.0, 70.0, 53.0], "maxima posibilidad")
	assert_eq(choice.best, STOCKS)


func test_maximum_likelihood_with_tied_states_takes_the_first() -> void:
	var choice: PayoffMatrix.Choice = PayoffMatrix.maximum_likelihood(
		_investment(),
		PackedFloat64Array([0.2, 0.4, 0.4]),
	)
	assert_eq(choice.state, 1)
	assert_eq(choice.best, BONDS, "en 'estable' empatan bonos y deposito: el primero")
	assert_eq(choice.ties, PackedInt32Array([BONDS, DEPOSIT]))


func test_bayes_takes_the_best_expected_payoff() -> void:
	var choice: PayoffMatrix.Choice = PayoffMatrix.bayes(_investment(), _investment_prior())
	_assert_scores(choice, [34.5, 41.4, 39.0], "Bayes")
	assert_eq(choice.best, STOCKS)
	assert_almost_eq(choice.value, 41.4, TOLERANCE)


func test_expected_value_of_perfect_information() -> void:
	var info: PayoffMatrix.Information = PayoffMatrix.perfect_information(
		_investment(),
		_investment_prior(),
	)
	assert_true(info.valid, info.error)
	assert_almost_eq(info.without_information, 41.4, TOLERANCE)
	assert_almost_eq(info.with_information, 49.5, TOLERANCE)
	assert_almost_eq(info.value, 8.1, TOLERANCE)


func test_goferbroke_criteria() -> void:
	var maximin: PayoffMatrix.Choice = PayoffMatrix.maximin_payoff(_goferbroke())
	assert_eq(maximin.best, SELL)
	assert_almost_eq(maximin.value, 90.0, TOLERANCE)
	var likely: PayoffMatrix.Choice = PayoffMatrix.maximum_likelihood(
		_goferbroke(),
		_goferbroke_prior(),
	)
	assert_eq(likely.state, 1, "lo mas probable es que este seco")
	assert_eq(likely.best, SELL)
	var bayes: PayoffMatrix.Choice = PayoffMatrix.bayes(_goferbroke(), _goferbroke_prior())
	_assert_scores(bayes, [100.0, 90.0], "Bayes")
	assert_eq(bayes.best, DRILL)


func test_goferbroke_perfect_information() -> void:
	var info: PayoffMatrix.Information = PayoffMatrix.perfect_information(
		_goferbroke(),
		_goferbroke_prior(),
	)
	assert_almost_eq(info.with_information, 242.5, TOLERANCE)
	assert_almost_eq(info.value, 142.5, TOLERANCE)


func test_goferbroke_seismic_survey() -> void:
	var likelihood: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.4, 0.6], [0.8, 0.2]])
	var info: PayoffMatrix.Information = PayoffMatrix.with_experiment(
		_goferbroke(),
		_goferbroke_prior(),
		likelihood,
	)
	assert_true(info.valid, info.error)
	assert_almost_eq(info.without_information, 100.0, TOLERANCE)
	assert_almost_eq(info.with_information, 153.0, TOLERANCE)
	assert_almost_eq(info.value, 53.0, TOLERANCE)
	assert_eq(
		info.choices,
		PackedInt32Array([SELL, DRILL]),
		"desfavorable: vender; favorable: perforar",
	)


func test_an_experiment_that_says_nothing_is_worth_nothing() -> void:
	# El hallazgo sale igual con petroleo que sin el: no cambia las probabilidades.
	var likelihood: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.5, 0.5], [0.5, 0.5]])
	var info: PayoffMatrix.Information = PayoffMatrix.with_experiment(
		_goferbroke(),
		_goferbroke_prior(),
		likelihood,
	)
	assert_almost_eq(info.value, 0.0, TOLERANCE)


func test_a_perfect_experiment_is_worth_the_perfect_information() -> void:
	var likelihood: Array[PackedFloat64Array] = MatrixMath.identity(2)
	var info: PayoffMatrix.Information = PayoffMatrix.with_experiment(
		_goferbroke(),
		_goferbroke_prior(),
		likelihood,
	)
	assert_almost_eq(info.value, 142.5, TOLERANCE)


func test_perfect_information_is_worthless_when_one_alternative_is_always_best() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[10, 20], [5, 8]])
	var info: PayoffMatrix.Information = PayoffMatrix.perfect_information(
		payoffs,
		PackedFloat64Array([0.3, 0.7]),
	)
	assert_almost_eq(info.value, 0.0, TOLERANCE)


func test_ties_keep_the_first_and_list_them_all() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[4, 8], [4, 8], [1, 9]])
	var wald: PayoffMatrix.Choice = PayoffMatrix.wald(payoffs)
	assert_eq(wald.best, 0)
	assert_eq(wald.ties, PackedInt32Array([0, 1]))
	var laplace: PayoffMatrix.Choice = PayoffMatrix.laplace(payoffs)
	assert_eq(laplace.best, 0)
	assert_eq(laplace.ties, PackedInt32Array([0, 1]), "6, 6 y 5")
	var savage: PayoffMatrix.Choice = PayoffMatrix.savage(payoffs)
	# Arrepentimiento: [0, 1], [0, 1], [3, 0] -> maximos 1, 1, 3.
	assert_eq(savage.best, 0)
	assert_eq(savage.ties, PackedInt32Array([0, 1]))


func test_a_single_alternative_is_always_chosen() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[3, -2, 7]])
	var prior: PackedFloat64Array = PackedFloat64Array([0.2, 0.3, 0.5])
	for criterion: int in PayoffMatrix.Criterion.size():
		var choice: PayoffMatrix.Choice = PayoffMatrix.decide(
			criterion as PayoffMatrix.Criterion,
			payoffs,
			prior,
		)
		assert_true(choice.valid, PayoffMatrix.CRITERION_NAMES[criterion])
		assert_eq(choice.best, 0, PayoffMatrix.CRITERION_NAMES[criterion])
	assert_almost_eq(PayoffMatrix.wald(payoffs).value, -2.0, TOLERANCE)
	assert_almost_eq(PayoffMatrix.maximax(payoffs).value, 7.0, TOLERANCE)
	assert_almost_eq(
		PayoffMatrix.savage(payoffs).value,
		0.0,
		TOLERANCE,
		"sin alternativa no hay pesar",
	)
	# 0.2*3 - 0.3*2 + 0.5*7 = 3.5
	assert_almost_eq(PayoffMatrix.bayes(payoffs, prior).value, 3.5, TOLERANCE)
	assert_almost_eq(PayoffMatrix.perfect_information(payoffs, prior).value, 0.0, TOLERANCE)


func test_a_single_state_makes_every_criterion_agree() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[3], [9], [-1]])
	var prior: PackedFloat64Array = PackedFloat64Array([1.0])
	for criterion: int in PayoffMatrix.Criterion.size():
		var choice: PayoffMatrix.Choice = PayoffMatrix.decide(
			criterion as PayoffMatrix.Criterion,
			payoffs,
			prior,
		)
		assert_eq(choice.best, 1, PayoffMatrix.CRITERION_NAMES[criterion])


func test_decide_dispatches_to_each_criterion() -> void:
	var payoffs: Array[PackedFloat64Array] = _investment()
	var prior: PackedFloat64Array = _investment_prior()
	var expected: Dictionary[int, int] = {
		PayoffMatrix.Criterion.WALD: BONDS,
		PayoffMatrix.Criterion.MAXIMAX: STOCKS,
		PayoffMatrix.Criterion.HURWICZ: STOCKS,
		PayoffMatrix.Criterion.SAVAGE: DEPOSIT,
		PayoffMatrix.Criterion.LAPLACE: DEPOSIT,
		PayoffMatrix.Criterion.MAXIMUM_LIKELIHOOD: STOCKS,
		PayoffMatrix.Criterion.BAYES: STOCKS,
	}
	for criterion: int in expected:
		var choice: PayoffMatrix.Choice = PayoffMatrix.decide(
			criterion as PayoffMatrix.Criterion,
			payoffs,
			prior,
		)
		assert_eq(choice.best, expected[criterion], PayoffMatrix.CRITERION_NAMES[criterion])
	assert_eq(PayoffMatrix.CRITERION_NAMES.size(), PayoffMatrix.Criterion.size())
	assert_eq(
		PayoffMatrix.decide(PayoffMatrix.Criterion.HURWICZ, payoffs, prior, 0.2).best,
		BONDS,
		"decide pasa el alfa",
	)


func test_probabilities_that_do_not_add_up_to_one_are_a_controlled_error() -> void:
	var wrong: PackedFloat64Array = PackedFloat64Array([0.5, 0.3, 0.3])
	var bayes: PayoffMatrix.Choice = PayoffMatrix.bayes(_investment(), wrong)
	assert_false(bayes.valid)
	assert_eq(bayes.best, -1)
	assert_string_contains(bayes.error, "suman")
	assert_false(PayoffMatrix.maximum_likelihood(_investment(), wrong).valid)
	var info: PayoffMatrix.Information = PayoffMatrix.perfect_information(_investment(), wrong)
	assert_false(info.valid)
	assert_string_contains(info.error, "suman")


func test_other_bad_probabilities_are_controlled_errors() -> void:
	assert_string_contains(
		PayoffMatrix.bayes(_investment(), PackedFloat64Array([0.5, 0.5])).error,
		"hacen falta 3",
	)
	assert_string_contains(PayoffMatrix.bayes(_investment(), PackedFloat64Array([1.5, -0.25, -0.25])).error, "negativa")
	assert_false(PayoffMatrix.bayes(_investment(), PackedFloat64Array()).valid)


func test_a_bad_matrix_is_a_controlled_error() -> void:
	var ragged: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2], [3]])
	var empty: Array[PackedFloat64Array] = []
	for payoffs: Array[PackedFloat64Array] in [ragged, empty]:
		assert_false(PayoffMatrix.wald(payoffs).valid)
		assert_false(PayoffMatrix.maximax(payoffs).valid)
		assert_false(PayoffMatrix.hurwicz(payoffs).valid)
		assert_false(PayoffMatrix.laplace(payoffs).valid)
		assert_false(PayoffMatrix.savage(payoffs).valid)
		assert_false(PayoffMatrix.bayes(payoffs, PackedFloat64Array([0.5, 0.5])).valid)
		assert_true(PayoffMatrix.regret_matrix(payoffs).is_empty())


func test_experiment_with_bad_likelihoods_is_a_controlled_error() -> void:
	var not_one: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.4, 0.4], [0.8, 0.2]])
	var info: PayoffMatrix.Information = PayoffMatrix.with_experiment(
		_goferbroke(),
		_goferbroke_prior(),
		not_one,
	)
	assert_false(info.valid)
	assert_string_contains(info.error, "estado 0")


func test_information_never_has_negative_value() -> void:
	# Barrido de a prioris sobre el ejemplo de inversion: VEIP >= VEE >= 0.
	var likelihood: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0.7, 0.3], [0.5, 0.5], [0.1, 0.9]]
	)
	for first: int in range(0, 11):
		for second: int in range(0, 11 - first):
			var prior: PackedFloat64Array = PackedFloat64Array(
				[first / 10.0, second / 10.0, (10 - first - second) / 10.0]
			)
			var perfect: PayoffMatrix.Information = PayoffMatrix.perfect_information(
				_investment(),
				prior,
			)
			var sample: PayoffMatrix.Information = PayoffMatrix.with_experiment(
				_investment(),
				prior,
				likelihood,
			)
			assert_true(perfect.valid and sample.valid, str(prior))
			assert_gte(sample.value, -TOLERANCE, "VEE con %s" % prior)
			assert_gte(perfect.value + TOLERANCE, sample.value, "VEIP >= VEE con %s" % prior)
