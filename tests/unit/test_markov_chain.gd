extends GutTest
## MarkovChain: estimacion, n pasos (Chapman-Kolmogorov), estacionaria, clasificacion y absorcion,
## con cadenas resueltas a mano.
##
## Clima (2 estados: sol, lluvia): P = [[0.9, 0.1], [0.5, 0.5]]
##   P^2 = [[0.86, 0.14], [0.70, 0.30]]   P^3 = [[0.844, 0.156], [0.780, 0.220]]
##   estacionaria: pi0 * 0.1 = pi1 * 0.5 -> pi = (5/6, 1/6)
## Paseo de 3 estados: P = [[0.5, 0.5, 0], [0.25, 0.5, 0.25], [0, 0.5, 0.5]] -> pi = (1/4, 1/2, 1/4)
## Ruina del jugador (estados 0..3 euros, apuesta 1 con probabilidad 0.5 de ganar; 0 y 3 absorben):
##   Q = [[0, 0.5], [0.5, 0]]   I - Q = [[1, -0.5], [-0.5, 1]] (det 0.75)
##   N = [[4/3, 2/3], [2/3, 4/3]]   B = N R = [[2/3, 1/3], [1/3, 2/3]]   pasos = (2, 2)
##   con probabilidad 0.6 de ganar: P(llegar a 3 | 1) = (1 - 2/3) / (1 - 8/27) = 9/19 ; | 2 = 15/19
## Clasificacion (Hillier y Lieberman): 5 estados
##   P = [[1/4, 3/4, 0, 0, 0], [1/2, 1/2, 0, 0, 0], [0, 0, 1, 0, 0], [0, 0, 1/3, 2/3, 0], [1, 0, 0, 0, 0]]
##   {0, 1} recurrente ; {2} absorbente ; {3} transitorio ; {4} transitorio

const TOLERANCE: float = 1.0e-9


func _weather() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[0.9, 0.1], [0.5, 0.5]])


func _walk() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[0.5, 0.5, 0], [0.25, 0.5, 0.25], [0, 0.5, 0.5]])


func _ruin(win: float) -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows(
		[[1, 0, 0, 0], [1.0 - win, 0, win, 0], [0, 1.0 - win, 0, win], [0, 0, 0, 1]]
	)


func _five_states() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows(
		[
			[0.25, 0.75, 0, 0, 0],
			[0.5, 0.5, 0, 0, 0],
			[0, 0, 1, 0, 0],
			[0, 0, 1.0 / 3.0, 2.0 / 3.0, 0],
			[1, 0, 0, 0, 0],
		]
	)


func _assert_rows_add_up_to_one(matrix: Array[PackedFloat64Array], what: String) -> void:
	for row: int in matrix.size():
		assert_almost_eq(MatrixMath.sum(matrix[row]), 1.0, TOLERANCE, "%s, fila %d" % [what, row])

# --- Estimacion ---


func test_estimate_divides_each_count_by_its_row_total() -> void:
	var counts: Array[PackedFloat64Array] = MatrixMath.from_rows([[2, 1, 1], [0, 6, 2], [3, 0, 1]])
	var estimate: MarkovChain.Estimate = MarkovChain.estimate(counts)
	assert_true(estimate.valid, estimate.error)
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0.5, 0.25, 0.25], [0, 0.75, 0.25], [0.75, 0, 0.25]]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(estimate.matrix, expected, TOLERANCE))
	assert_eq(estimate.row_totals, PackedFloat64Array([4.0, 8.0, 4.0]))
	assert_true(estimate.empty_rows.is_empty())
	assert_eq(MarkovChain.stochastic_error(estimate.matrix), "")


func test_estimate_fills_an_empty_row_with_the_uniform_and_marks_it() -> void:
	var counts: Array[PackedFloat64Array] = MatrixMath.from_rows([[2, 1, 1], [0, 0, 0], [3, 0, 1]])
	var estimate: MarkovChain.Estimate = MarkovChain.estimate(counts)
	assert_true(estimate.valid, estimate.error)
	assert_eq(estimate.empty_rows, PackedInt32Array([1]))
	for col: int in 3:
		assert_almost_eq(estimate.matrix[1][col], 1.0 / 3.0, TOLERANCE)
	_assert_rows_add_up_to_one(estimate.matrix, "con fila vacia")


func test_estimate_with_laplace_smoothing() -> void:
	# (conteo + 1) / (total + 3): fila 0 -> 3/7, 2/7, 2/7 ; fila vacia -> 1/3 ; fila 2 -> 4/7, 1/7, 2/7
	var counts: Array[PackedFloat64Array] = MatrixMath.from_rows([[2, 1, 1], [0, 0, 0], [3, 0, 1]])
	var estimate: MarkovChain.Estimate = MarkovChain.estimate(counts, 1.0)
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[
			[3.0 / 7.0, 2.0 / 7.0, 2.0 / 7.0],
			[1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0],
			[4.0 / 7.0, 1.0 / 7.0, 2.0 / 7.0],
		]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(estimate.matrix, expected, TOLERANCE))
	assert_true(estimate.empty_rows.is_empty(), "con suavizado ninguna fila queda sin estimar")
	_assert_rows_add_up_to_one(estimate.matrix, "Laplace")


func test_estimate_with_half_smoothing() -> void:
	# (conteo + 0.5) / (total + 1): [3, 1] -> 3.5/5 y 1.5/5 ; [0, 0] -> 0.5 y 0.5
	var estimate: MarkovChain.Estimate = MarkovChain.estimate(
		MatrixMath.from_rows([[3, 1], [0, 0]]),
		0.5,
	)
	assert_almost_eq(estimate.matrix[0][0], 0.7, TOLERANCE)
	assert_almost_eq(estimate.matrix[0][1], 0.3, TOLERANCE)
	assert_almost_eq(estimate.matrix[1][0], 0.5, TOLERANCE)


func test_estimate_of_a_single_state() -> void:
	assert_almost_eq(MarkovChain.estimate(MatrixMath.from_rows([[5]])).matrix[0][0], 1.0, TOLERANCE)
	assert_almost_eq(MarkovChain.estimate(MatrixMath.from_rows([[0]])).matrix[0][0], 1.0, TOLERANCE)


func test_estimate_with_bad_counts_is_a_controlled_error() -> void:
	var negative: MarkovChain.Estimate = MarkovChain.estimate(
		MatrixMath.from_rows([[1, -1], [0, 2]])
	)
	assert_false(negative.valid)
	assert_string_contains(negative.error, "negativo")
	assert_true(negative.matrix.is_empty())
	var not_square: MarkovChain.Estimate = MarkovChain.estimate(MatrixMath.from_rows([[1, 2, 3]]))
	assert_false(not_square.valid)
	assert_string_contains(not_square.error, "cuadrada")
	assert_false(MarkovChain.estimate([]).valid)
	assert_false(MarkovChain.estimate(MatrixMath.from_rows([[1, 1], [1, 1]]), -1.0).valid)

# --- n pasos ---


func test_two_and_three_step_probabilities() -> void:
	var two: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.86, 0.14], [0.70, 0.30]])
	var three: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.844, 0.156], [0.780, 0.220]])
	assert_true(
		MatrixMath.is_equal_approx_matrix(MarkovChain.n_step(_weather(), 2), two, TOLERANCE)
	)
	assert_true(
		MatrixMath.is_equal_approx_matrix(MarkovChain.n_step(_weather(), 3), three, TOLERANCE)
	)
	assert_true(
		MatrixMath.is_equal_approx_matrix(MarkovChain.n_step(_weather(), 1), _weather(), TOLERANCE),
	)
	assert_true(
		MatrixMath.is_equal_approx_matrix(
			MarkovChain.n_step(_weather(), 0),
			MatrixMath.identity(2),
			TOLERANCE,
		),
		"a 0 pasos se sigue donde se estaba",
	)


func test_chapman_kolmogorov_equations() -> void:
	# P(m + n) = P(m) x P(n), con las tres cadenas de ejemplo y varios m y n.
	for chain: Array[PackedFloat64Array] in [_weather(), _walk(), _five_states(), _ruin(0.6)]:
		for m: int in range(0, 5):
			for n: int in range(0, 5):
				var together: Array[PackedFloat64Array] = MarkovChain.n_step(chain, m + n)
				var split: Array[PackedFloat64Array] = MatrixMath.multiply(
					MarkovChain.n_step(chain, m),
					MarkovChain.n_step(chain, n),
				)
				assert_true(
					MatrixMath.is_equal_approx_matrix(together, split, TOLERANCE),
					"m %d, n %d" % [m, n],
				)
		_assert_rows_add_up_to_one(MarkovChain.n_step(chain, 7), "P^7")


func test_distribution_after_n_steps() -> void:
	var sunny: PackedFloat64Array = PackedFloat64Array([1.0, 0.0])
	var after: PackedFloat64Array = MarkovChain.distribution_after(sunny, _weather(), 2)
	assert_almost_eq(after[0], 0.86, TOLERANCE)
	assert_almost_eq(after[1], 0.14, TOLERANCE)
	# Mitad y mitad, un paso: 0.5*0.9 + 0.5*0.5 = 0.7
	var mixed: PackedFloat64Array = MarkovChain.distribution_after(
		PackedFloat64Array([0.5, 0.5]),
		_weather(),
		1,
	)
	assert_almost_eq(mixed[0], 0.7, TOLERANCE)
	assert_eq(MarkovChain.distribution_after(sunny, _weather(), 0), sunny)


func test_distribution_after_matches_the_matrix_power() -> void:
	var start: PackedFloat64Array = PackedFloat64Array([0.2, 0.3, 0.5])
	for steps: int in [1, 4, 9]:
		var by_vector: PackedFloat64Array = MarkovChain.distribution_after(start, _walk(), steps)
		var by_power: PackedFloat64Array = MatrixMath.vector_mul(
			start,
			MarkovChain.n_step(_walk(), steps),
		)
		for state: int in 3:
			assert_almost_eq(by_vector[state], by_power[state], TOLERANCE, "%d pasos" % steps)


func test_most_likely_next_state() -> void:
	assert_eq(MarkovChain.most_likely_next(_weather(), 0), 0)
	assert_eq(MarkovChain.most_likely_next(_weather(), 1), 0, "empate 0.5 / 0.5: el primero")
	assert_eq(MarkovChain.most_likely_next(_walk(), 2), 1)
	assert_eq(MarkovChain.most_likely_next(_weather(), 5), -1)
	assert_eq(MarkovChain.most_likely_next(_weather(), -1), -1)

# --- Estacionaria ---


func test_stationary_distribution_of_the_weather() -> void:
	var result: MarkovChain.Stationary = MarkovChain.stationary(_weather())
	assert_true(result.valid, result.error)
	assert_almost_eq(result.distribution[0], 5.0 / 6.0, TOLERANCE)
	assert_almost_eq(result.distribution[1], 1.0 / 6.0, TOLERANCE)


func test_stationary_distribution_of_the_walk() -> void:
	var result: MarkovChain.Stationary = MarkovChain.stationary(_walk())
	assert_true(result.valid, result.error)
	assert_almost_eq(result.distribution[0], 0.25, TOLERANCE)
	assert_almost_eq(result.distribution[1], 0.5, TOLERANCE)
	assert_almost_eq(result.distribution[2], 0.25, TOLERANCE)


func test_stationary_distribution_does_not_move() -> void:
	for chain: Array[PackedFloat64Array] in [_weather(), _walk()]:
		var pi: PackedFloat64Array = MarkovChain.stationary(chain).distribution
		var next: PackedFloat64Array = MatrixMath.vector_mul(pi, chain)
		for state: int in pi.size():
			assert_almost_eq(next[state], pi[state], TOLERANCE, "pi = pi P")
		assert_almost_eq(MatrixMath.sum(pi), 1.0, TOLERANCE)


func test_many_steps_converge_to_the_stationary_distribution() -> void:
	var far: Array[PackedFloat64Array] = MarkovChain.n_step(_weather(), 60)
	for row: int in 2:
		assert_almost_eq(far[row][0], 5.0 / 6.0, 1.0e-9, "las dos filas acaban iguales")
		assert_almost_eq(far[row][1], 1.0 / 6.0, 1.0e-9)


func test_stationary_of_a_periodic_chain_exists_even_if_it_does_not_converge() -> void:
	var flip: Array[PackedFloat64Array] = MatrixMath.from_rows([[0, 1], [1, 0]])
	var result: MarkovChain.Stationary = MarkovChain.stationary(flip)
	assert_true(result.valid, result.error)
	assert_almost_eq(result.distribution[0], 0.5, TOLERANCE)
	# P^n alterna entre la identidad y el intercambio: no converge.
	assert_true(
		MatrixMath.is_equal_approx_matrix(MarkovChain.n_step(flip, 10), MatrixMath.identity(2))
	)
	assert_true(MatrixMath.is_equal_approx_matrix(MarkovChain.n_step(flip, 11), flip))


func test_stationary_with_transient_states_puts_them_at_zero() -> void:
	# El estado 0 solo sirve para entrar: 0 -> 1 o 2, y 1 <-> 2 como el clima.
	var chain: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0, 0.5, 0.5], [0, 0.9, 0.1], [0, 0.5, 0.5]]
	)
	var result: MarkovChain.Stationary = MarkovChain.stationary(chain)
	assert_true(result.valid, result.error)
	assert_almost_eq(result.distribution[0], 0.0, TOLERANCE)
	assert_almost_eq(result.distribution[1], 5.0 / 6.0, TOLERANCE)
	assert_almost_eq(result.distribution[2], 1.0 / 6.0, TOLERANCE)


func test_stationary_is_not_unique_with_two_recurrent_classes() -> void:
	var result: MarkovChain.Stationary = MarkovChain.stationary(_five_states())
	assert_false(result.valid)
	assert_string_contains(result.error, "2 clases recurrentes")
	assert_false(MarkovChain.stationary(MatrixMath.identity(3)).valid)
	assert_true(MarkovChain.stationary(MatrixMath.identity(1)).valid, "un solo estado: pi = (1)")

# --- Clasificacion ---


func test_classification_of_the_five_state_chain() -> void:
	var result: MarkovChain.Classification = MarkovChain.classify(_five_states())
	assert_true(result.valid, result.error)
	assert_eq(result.classes.size(), 4)
	assert_eq(result.classes[0], PackedInt32Array([0, 1]))
	assert_eq(result.classes[1], PackedInt32Array([2]))
	assert_eq(result.classes[2], PackedInt32Array([3]))
	assert_eq(result.classes[3], PackedInt32Array([4]))
	assert_eq(result.class_of, PackedInt32Array([0, 0, 1, 2, 3]))
	var expected_kinds: PackedInt32Array = PackedInt32Array(
		[
			MarkovChain.StateKind.RECURRENT,
			MarkovChain.StateKind.RECURRENT,
			MarkovChain.StateKind.ABSORBING,
			MarkovChain.StateKind.TRANSIENT,
			MarkovChain.StateKind.TRANSIENT,
		]
	)
	assert_eq(result.kinds, expected_kinds)
	assert_eq(result.recurrent_class_count, 2)
	assert_eq(result.periods, PackedInt32Array([1, 1, 1, 1, 0]), "al estado 4 no se vuelve")
	assert_false(result.irreducible)
	assert_true(result.aperiodic)
	assert_false(result.ergodic)
	assert_false(result.absorbing_chain, "la clase {0, 1} es recurrente y no absorbente")


func test_an_irreducible_aperiodic_chain_is_ergodic() -> void:
	for chain: Array[PackedFloat64Array] in [_weather(), _walk()]:
		var result: MarkovChain.Classification = MarkovChain.classify(chain)
		assert_eq(result.classes.size(), 1)
		assert_true(result.irreducible)
		assert_true(result.aperiodic)
		assert_true(result.ergodic)
		assert_false(result.absorbing_chain)
		for state: int in chain.size():
			assert_eq(result.kinds[state], MarkovChain.StateKind.RECURRENT)
			assert_eq(result.periods[state], 1)


func test_periods() -> void:
	var flip: MarkovChain.Classification = MarkovChain.classify(
		MatrixMath.from_rows([[0, 1], [1, 0]])
	)
	assert_true(flip.irreducible)
	assert_eq(flip.periods, PackedInt32Array([2, 2]))
	assert_false(flip.aperiodic)
	assert_false(flip.ergodic)
	var cycle: MarkovChain.Classification = MarkovChain.classify(
		MatrixMath.from_rows([[0, 1, 0], [0, 0, 1], [1, 0, 0]]),
	)
	assert_eq(cycle.periods, PackedInt32Array([3, 3, 3]))
	# Un ciclo de 3 con un atajo de 2 pasos (0 -> 1 -> 0): mcd(3, 2) = 1.
	var shortcut: MarkovChain.Classification = MarkovChain.classify(
		MatrixMath.from_rows([[0, 1, 0], [0.5, 0, 0.5], [1, 0, 0]]),
	)
	assert_eq(shortcut.periods, PackedInt32Array([1, 1, 1]))
	# Paseo por 4 estados en fila que rebota en los extremos: solo se vuelve en un numero par.
	var bounce: MarkovChain.Classification = MarkovChain.classify(
		MatrixMath.from_rows([[0, 1, 0, 0], [0.5, 0, 0.5, 0], [0, 0.5, 0, 0.5], [0, 0, 1, 0]]),
	)
	assert_eq(bounce.periods, PackedInt32Array([2, 2, 2, 2]))


func test_classification_of_the_gambler_ruin() -> void:
	var result: MarkovChain.Classification = MarkovChain.classify(_ruin(0.5))
	assert_eq(result.classes.size(), 3)
	assert_eq(result.classes[1], PackedInt32Array([1, 2]))
	assert_eq(
		result.kinds,
		PackedInt32Array(
			[
				MarkovChain.StateKind.ABSORBING,
				MarkovChain.StateKind.TRANSIENT,
				MarkovChain.StateKind.TRANSIENT,
				MarkovChain.StateKind.ABSORBING,
			]
		),
	)
	assert_true(result.absorbing_chain)
	assert_eq(result.periods, PackedInt32Array([1, 2, 2, 1]))
	assert_eq(MarkovChain.KIND_NAMES[result.kinds[0]], "absorbente")

# --- Absorcion ---


func test_absorption_of_the_fair_gambler_ruin() -> void:
	var result: MarkovChain.Absorption = MarkovChain.absorption(_ruin(0.5))
	assert_true(result.valid, result.error)
	assert_eq(result.transient, PackedInt32Array([1, 2]))
	assert_eq(result.absorbing, PackedInt32Array([0, 3]))
	var fundamental: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[4.0 / 3.0, 2.0 / 3.0], [2.0 / 3.0, 4.0 / 3.0]]
	)
	var probabilities: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[2.0 / 3.0, 1.0 / 3.0], [1.0 / 3.0, 2.0 / 3.0]]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(result.fundamental, fundamental, TOLERANCE), "N")
	assert_true(
		MatrixMath.is_equal_approx_matrix(result.probabilities, probabilities, TOLERANCE),
		"B",
	)
	assert_almost_eq(result.expected_steps[0], 2.0, TOLERANCE)
	assert_almost_eq(result.expected_steps[1], 2.0, TOLERANCE)
	_assert_rows_add_up_to_one(result.probabilities, "B")


func test_absorption_of_the_unfair_gambler_ruin() -> void:
	var result: MarkovChain.Absorption = MarkovChain.absorption(_ruin(0.6))
	assert_almost_eq(result.get_probability(1, 3), 9.0 / 19.0, TOLERANCE)
	assert_almost_eq(result.get_probability(2, 3), 15.0 / 19.0, TOLERANCE)
	assert_almost_eq(result.get_probability(1, 0), 10.0 / 19.0, TOLERANCE)


func test_get_probability_from_any_state() -> void:
	var result: MarkovChain.Absorption = MarkovChain.absorption(_ruin(0.5))
	assert_almost_eq(result.get_probability(1, 0), 2.0 / 3.0, TOLERANCE)
	assert_almost_eq(
		result.get_probability(0, 0),
		1.0,
		TOLERANCE,
		"un absorbente acaba en si mismo",
	)
	assert_almost_eq(result.get_probability(3, 0), 0.0, TOLERANCE)
	assert_almost_eq(result.get_probability(1, 2), -1.0, TOLERANCE, "el 2 no es absorbente")


func test_absorption_matches_the_limit_of_many_steps() -> void:
	# B es lo que queda en las columnas absorbentes de P^n cuando n crece.
	var chain: Array[PackedFloat64Array] = _ruin(0.6)
	var far: Array[PackedFloat64Array] = MarkovChain.n_step(chain, 400)
	var result: MarkovChain.Absorption = MarkovChain.absorption(chain)
	for from: int in [1, 2]:
		for target: int in [0, 3]:
			assert_almost_eq(far[from][target], result.get_probability(from, target), 1.0e-9)


func test_absorption_when_every_state_is_absorbing() -> void:
	var result: MarkovChain.Absorption = MarkovChain.absorption(MatrixMath.identity(2))
	assert_true(result.valid, result.error)
	assert_true(result.transient.is_empty())
	assert_eq(result.absorbing, PackedInt32Array([0, 1]))
	assert_almost_eq(result.get_probability(1, 1), 1.0, TOLERANCE)


func test_absorption_of_a_chain_that_is_not_absorbing_is_a_controlled_error() -> void:
	for chain: Array[PackedFloat64Array] in [_weather(), _five_states()]:
		var result: MarkovChain.Absorption = MarkovChain.absorption(chain)
		assert_false(result.valid)
		assert_string_contains(result.error, "no es una cadena absorbente")
		assert_almost_eq(result.get_probability(0, 0), -1.0, TOLERANCE)

# --- Datos que no valen ---


func test_rows_that_do_not_add_up_to_one_are_a_controlled_error() -> void:
	var broken: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.9, 0.2], [0.5, 0.5]])
	assert_string_contains(MarkovChain.stochastic_error(broken), "fila 0")
	assert_string_contains(MarkovChain.stochastic_error(broken), "suman 1.1")
	assert_true(MarkovChain.n_step(broken, 2).is_empty())
	assert_true(MarkovChain.distribution_after(PackedFloat64Array([1.0, 0.0]), broken, 2).is_empty())
	assert_false(MarkovChain.stationary(broken).valid)
	assert_false(MarkovChain.classify(broken).valid)
	assert_false(MarkovChain.absorption(broken).valid)
	assert_string_contains(MarkovChain.absorption(broken).error, "suman")


func test_other_bad_inputs_are_controlled_errors() -> void:
	var not_square: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.5, 0.5]])
	assert_string_contains(MarkovChain.stochastic_error(not_square), "cuadrada")
	assert_string_contains(MarkovChain.stochastic_error([]), "vacia")
	assert_string_contains(
		MarkovChain.stochastic_error(MatrixMath.from_rows([[1.5, -0.5], [0.5, 0.5]])),
		"negativa",
	)
	assert_true(MarkovChain.n_step(_weather(), -1).is_empty())
	assert_true(
		MarkovChain.distribution_after(PackedFloat64Array([0.5, 0.6]), _weather(), 1).is_empty(),
		"la distribucion inicial no suma 1",
	)
	assert_true(
		MarkovChain.distribution_after(PackedFloat64Array([1.0]), _weather(), 1).is_empty(),
		"la distribucion inicial no casa",
	)
