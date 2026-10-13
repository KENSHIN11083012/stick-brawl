extends GutTest
## MatchChain: la partida por vidas como cadena de Markov absorbente, con casos hechos a mano.
##
## 1 contra 1, pesos iguales (cada KO es de uno u otro con probabilidad 1/2):
##   vidas (1, 1): 1/2 y 1/2 ; faltan 1 KO
##   vidas (2, 1): el jugador 0 solo pierde si sufre dos KO seguidos: 1 - 1/4 = 3/4 ; faltan 1.5 KO
##   vidas (3, 3): 1/2 y 1/2 ; la partida dura 3, 4 o 5 KO con probabilidades 1/4, 3/8 y 3/8:
##                 faltan 0.75 + 1.5 + 1.875 = 4.125 KO
## 1 contra 1 con lo aprendido (peso = 2 + KO sufridos):
##   (3, 3) y el jugador 1 sufre un KO -> vidas (3, 2), pesos (2, 3): el siguiente KO es del
##     jugador 1 con probabilidad 3/5. El 0 gana si de los 4 KO siguientes al menos 2 son del 1:
##     1 - (0.4^4 + 4 * 0.6 * 0.4^3) = 1 - 0.1792 = 0.8208
##   vidas (2, 1), pesos (3, 4): el 0 pierde con dos KO seguidos suyos: 1 - (3/7)^2 = 40/49
##   vidas (1, 1), pesos (1, 3): el 0 gana si el KO es del 1: 3/4
## 3 jugadores, pesos iguales:
##   (1, 1, 1): 1/3 cada uno ; faltan 2 KO
##   (2, 1, 1): KO del 0 (1/3) -> (1, 1, 1): gana con 1/3 ; KO del 1 o del 2 (2/3) -> queda un
##     (2, 1) contra el otro: 3/4.  Total 1/9 + 1/2 = 11/18 ; los otros dos, 7/36 cada uno.

const TOLERANCE: float = 1.0e-9


func _equal(count: int) -> PackedFloat64Array:
	var weights: PackedFloat64Array = PackedFloat64Array()
	weights.resize(count)
	weights.fill(1.0)
	return weights


func _solve(lives: Array[int], weights: PackedFloat64Array) -> MatchChain.Result:
	return MatchChain.win_probabilities(PackedInt32Array(lives), weights)


## La lista de enteros que hay en `case[index]` (los casos son listas de listas).
func _packed(case: Array, index: int) -> PackedInt32Array:
	var values: Array = case[index]
	var result: PackedInt32Array = PackedInt32Array()
	for value: int in values:
		result.append(value)
	return result


func _assert_same(first: MatchChain.Result, second: MatchChain.Result, what: String) -> void:
	assert_true(first.valid and second.valid, "%s: %s %s" % [what, first.error, second.error])
	assert_eq(first.probabilities.size(), second.probabilities.size(), what)
	for player: int in mini(first.probabilities.size(), second.probabilities.size()):
		assert_almost_eq(
			first.probabilities[player],
			second.probabilities[player],
			TOLERANCE,
			"%s, jugador %d" % [what, player],
		)
	assert_almost_eq(first.expected_kos, second.expected_kos, TOLERANCE, "%s, KO esperados" % what)
	assert_eq(first.state_count, second.state_count, "%s, estados" % what)
	assert_eq(first.absorbing_count, second.absorbing_count, "%s, absorbentes" % what)


func test_weights_are_the_prior_plus_the_kos_suffered() -> void:
	assert_eq(
		MatchChain.make_weights(PackedInt32Array([0, 1, 2])),
		PackedFloat64Array([2.0, 3.0, 4.0]),
	)
	assert_eq(
		MatchChain.make_weights(PackedInt32Array([0, 3]), 0.5),
		PackedFloat64Array([0.5, 3.5]),
	)
	assert_almost_eq(MatchChain.PRIOR_KOS, 2.0, TOLERANCE)


func test_next_ko_distribution() -> void:
	var even: PackedFloat64Array = MatchChain.next_ko_distribution(
		PackedInt32Array([3, 3]),
		PackedFloat64Array([2.0, 2.0]),
	)
	assert_eq(even, PackedFloat64Array([0.5, 0.5]))
	var learned: PackedFloat64Array = MatchChain.next_ko_distribution(
		PackedInt32Array([3, 2]),
		PackedFloat64Array([2.0, 3.0]),
	)
	assert_almost_eq(learned[0], 0.4, TOLERANCE)
	assert_almost_eq(learned[1], 0.6, TOLERANCE)
	# Quien ya no tiene vidas no puede sufrir el siguiente KO: se reparte entre los otros.
	var three: PackedFloat64Array = MatchChain.next_ko_distribution(
		PackedInt32Array([2, 0, 1]),
		PackedFloat64Array([2.0, 5.0, 6.0]),
	)
	assert_almost_eq(three[0], 0.25, TOLERANCE)
	assert_almost_eq(three[1], 0.0, TOLERANCE)
	assert_almost_eq(three[2], 0.75, TOLERANCE)


func test_one_life_each_is_a_coin_toss() -> void:
	var result: MatchChain.Result = _solve([1, 1], _equal(2))
	assert_true(result.valid, result.error)
	assert_almost_eq(result.probabilities[0], 0.5, TOLERANCE)
	assert_almost_eq(result.probabilities[1], 0.5, TOLERANCE)
	assert_almost_eq(result.expected_kos, 1.0, TOLERANCE)
	assert_eq(result.state_count, 3, "(1,1), (0,1) y (1,0)")
	assert_eq(result.absorbing_count, 2)
	assert_eq(result.method, MatchChain.METHOD_FUNDAMENTAL)


func test_two_lives_against_one() -> void:
	var result: MatchChain.Result = _solve([2, 1], _equal(2))
	assert_almost_eq(result.probabilities[0], 0.75, TOLERANCE)
	assert_almost_eq(result.probabilities[1], 0.25, TOLERANCE)
	assert_almost_eq(result.expected_kos, 1.5, TOLERANCE)


func test_three_lives_each_at_the_start() -> void:
	var result: MatchChain.Result = _solve(
		[3, 3],
		MatchChain.make_weights(PackedInt32Array([0, 0])),
	)
	assert_almost_eq(result.probabilities[0], 0.5, TOLERANCE)
	assert_almost_eq(result.probabilities[1], 0.5, TOLERANCE)
	assert_almost_eq(result.expected_kos, 4.125, TOLERANCE)
	assert_eq(result.state_count, 15, "16 combinaciones menos (0, 0)")
	assert_eq(result.absorbing_count, 6, "(1..3, 0) y (0, 1..3)")


func test_after_the_first_ko_the_estimate_moves() -> void:
	var result: MatchChain.Result = _solve(
		[3, 2],
		MatchChain.make_weights(PackedInt32Array([0, 1])),
	)
	assert_almost_eq(result.probabilities[0], 0.8208, TOLERANCE)
	assert_almost_eq(result.probabilities[1], 0.1792, TOLERANCE)
	assert_almost_eq(result.next_ko[1], 0.6, TOLERANCE)


func test_two_lives_against_one_with_learned_weights() -> void:
	var result: MatchChain.Result = _solve(
		[2, 1],
		MatchChain.make_weights(PackedInt32Array([1, 2])),
	)
	assert_almost_eq(result.probabilities[0], 40.0 / 49.0, TOLERANCE)


func test_unequal_weights_with_one_life_each() -> void:
	var result: MatchChain.Result = _solve([1, 1], PackedFloat64Array([1.0, 3.0]))
	assert_almost_eq(result.probabilities[0], 0.75, TOLERANCE)
	assert_almost_eq(result.probabilities[1], 0.25, TOLERANCE)


func test_three_players_with_one_life_each() -> void:
	var result: MatchChain.Result = _solve([1, 1, 1], _equal(3))
	for player: int in 3:
		assert_almost_eq(result.probabilities[player], 1.0 / 3.0, TOLERANCE)
	assert_almost_eq(result.expected_kos, 2.0, TOLERANCE)
	assert_eq(result.state_count, 7, "8 combinaciones menos (0, 0, 0)")
	assert_eq(result.absorbing_count, 3)


func test_three_players_two_one_one() -> void:
	var result: MatchChain.Result = _solve([2, 1, 1], _equal(3))
	assert_almost_eq(result.probabilities[0], 11.0 / 18.0, TOLERANCE)
	assert_almost_eq(result.probabilities[1], 7.0 / 36.0, TOLERANCE)
	assert_almost_eq(result.probabilities[2], 7.0 / 36.0, TOLERANCE)


func test_the_final_ko_gives_the_winner_probability_one() -> void:
	var result: MatchChain.Result = _solve(
		[2, 0],
		MatchChain.make_weights(PackedInt32Array([1, 3])),
	)
	assert_true(result.valid, result.error)
	assert_eq(result.probabilities, PackedFloat64Array([1.0, 0.0]))
	assert_almost_eq(result.expected_kos, 0.0, TOLERANCE)
	assert_eq(result.method, MatchChain.METHOD_ABSORBED)
	var three: MatchChain.Result = _solve([0, 0, 1], _equal(3))
	assert_eq(three.probabilities, PackedFloat64Array([0.0, 0.0, 1.0]))


func test_a_player_out_of_the_match_never_wins() -> void:
	# Cuatro huecos, juegan el 0 y el 2: los otros tienen 0 vidas desde el principio.
	var result: MatchChain.Result = _solve(
		[3, 0, 2, 0],
		MatchChain.make_weights(PackedInt32Array([0, 0, 1, 0])),
	)
	assert_almost_eq(result.probabilities[0], 0.8208, TOLERANCE)
	assert_almost_eq(result.probabilities[1], 0.0, TOLERANCE)
	assert_almost_eq(result.probabilities[2], 0.1792, TOLERANCE)
	assert_almost_eq(result.probabilities[3], 0.0, TOLERANCE)


func test_probabilities_always_add_up_to_one() -> void:
	var cases: Array[Array] = [
		[[3, 3], [0, 0]],
		[[3, 1], [0, 2]],
		[[2, 2, 2], [1, 1, 1]],
		[[3, 1, 2], [0, 2, 1]],
		[[3, 3, 3, 3], [0, 0, 0, 0]],
		[[1, 2, 3, 1], [2, 1, 0, 2]],
		[[5, 4], [0, 1]],
	]
	for case: Array in cases:
		var lives: PackedInt32Array = _packed(case, 0)
		var result: MatchChain.Result = MatchChain.win_probabilities(
			lives,
			MatchChain.make_weights(_packed(case, 1)),
		)
		assert_true(result.valid, "%s: %s" % [lives, result.error])
		assert_almost_eq(MatrixMath.sum(result.probabilities), 1.0, TOLERANCE, str(lives))
		for value: float in result.probabilities:
			assert_between(value, 0.0, 1.0, str(lives))


func test_both_methods_give_the_same() -> void:
	# La matriz fundamental (MarkovChain.absorption) y el analisis del primer paso.
	var cases: Array[Array] = [
		[[1, 1], [0, 0]],
		[[3, 3], [0, 0]],
		[[3, 2], [0, 1]],
		[[2, 3], [4, 0]],
		[[2, 2, 2], [0, 0, 0]],
		[[3, 1, 2], [0, 2, 1]],
		[[2, 2, 1, 1], [1, 1, 2, 2]],
		[[3, 0, 2, 0], [0, 3, 1, 3]],
	]
	for case: Array in cases:
		var lives: PackedInt32Array = _packed(case, 0)
		var weights: PackedFloat64Array = MatchChain.make_weights(_packed(case, 1))
		var dense: MatchChain.Result = MatchChain.win_probabilities(
			lives,
			weights,
			MatchChain.MAX_STATES,
		)
		var first_step: MatchChain.Result = MatchChain.win_probabilities(lives, weights, 0)
		assert_eq(dense.method, MatchChain.METHOD_FUNDAMENTAL, str(lives))
		assert_eq(first_step.method, MatchChain.METHOD_FIRST_STEP, str(lives))
		_assert_same(dense, first_step, str(lives))


func test_four_players_with_three_lives_use_the_first_step_analysis() -> void:
	var result: MatchChain.Result = _solve([3, 3, 3, 3], _equal(4))
	assert_true(result.valid, result.error)
	assert_eq(result.method, MatchChain.METHOD_FIRST_STEP, "256 estados: demasiados para la matriz")
	assert_eq(result.state_count, 255)
	for player: int in 4:
		assert_almost_eq(result.probabilities[player], 0.25, TOLERANCE)


func test_more_lives_or_less_weight_is_never_worse() -> void:
	var previous: float = 0.0
	for lives: int in range(1, 6):
		var value: float = _solve([lives, 3], _equal(2)).probabilities[0]
		assert_gt(value, previous, "%d vidas" % lives)
		previous = value
	previous = 0.0
	for weight: int in range(1, 6):
		# Cuanto mas pesa el rival (mas KO lleva sufridos), mejor para el jugador 0.
		var value: float = _solve([3, 3], PackedFloat64Array([2.0, float(weight)])).probabilities[0]
		assert_gt(value, previous, "peso %d" % weight)
		previous = value


func test_the_built_chain_is_an_absorbing_markov_chain() -> void:
	var chain: MatchChain.Chain = MatchChain.build(
		PackedInt32Array([1, 1]),
		PackedFloat64Array([1.0, 3.0]),
	)
	assert_eq(chain.states.size(), 3)
	assert_eq(chain.states[0], PackedInt32Array([1, 1]))
	assert_eq(chain.states[1], PackedInt32Array([0, 1]))
	assert_eq(chain.states[2], PackedInt32Array([1, 0]))
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0, 0.25, 0.75], [0, 1, 0], [0, 0, 1]]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(chain.matrix, expected, TOLERANCE))
	var bigger: MatchChain.Chain = MatchChain.build(
		PackedInt32Array([3, 3]),
		MatchChain.make_weights(PackedInt32Array([0, 0])),
	)
	assert_eq(MarkovChain.stochastic_error(bigger.matrix), "", "cada fila suma 1")
	var classes: MarkovChain.Classification = MarkovChain.classify(bigger.matrix)
	assert_true(classes.absorbing_chain)
	assert_false(classes.irreducible)
	var absorbing: int = 0
	for state: int in bigger.states.size():
		var alive: int = 0
		for value: int in bigger.states[state]:
			if value > 0:
				alive += 1
		if classes.kinds[state] == MarkovChain.StateKind.ABSORBING:
			absorbing += 1
			assert_eq(alive, 1, "absorbente = queda uno")
		else:
			assert_eq(classes.kinds[state], MarkovChain.StateKind.TRANSIENT)
			assert_eq(alive, 2)
	assert_eq(absorbing, 6)


func test_the_lives_after_n_kos_follow_chapman_kolmogorov() -> void:
	# Desde (3, 3) con pesos iguales, tras 3 KO: P(ya acabo) = 2 * (1/2)^3 = 1/4.
	var chain: MatchChain.Chain = MatchChain.build(
		PackedInt32Array([3, 3]),
		MatchChain.make_weights(PackedInt32Array([0, 0])),
	)
	var start: PackedFloat64Array = PackedFloat64Array()
	start.resize(chain.states.size())
	start.fill(0.0)
	start[0] = 1.0
	var after: PackedFloat64Array = MarkovChain.distribution_after(start, chain.matrix, 3)
	var finished: float = 0.0
	for state: int in chain.states.size():
		if chain.states[state][0] == 0 or chain.states[state][1] == 0:
			finished += after[state]
	assert_almost_eq(finished, 0.25, TOLERANCE)
	# Y tras 5 KO ha acabado seguro.
	after = MarkovChain.distribution_after(start, chain.matrix, 5)
	finished = 0.0
	for state: int in chain.states.size():
		if chain.states[state][0] == 0 or chain.states[state][1] == 0:
			finished += after[state]
	assert_almost_eq(finished, 1.0, TOLERANCE)


func test_bad_data_is_a_controlled_error() -> void:
	assert_false(MatchChain.win_probabilities(PackedInt32Array(), PackedFloat64Array()).valid)
	var sizes: MatchChain.Result = _solve([3, 3], _equal(3))
	assert_false(sizes.valid)
	assert_string_contains(sizes.error, "pesos")
	assert_false(_solve([3, -1], _equal(2)).valid)
	assert_false(_solve([3, 3], PackedFloat64Array([1.0, 0.0])).valid, "un peso que no es positivo")
	assert_false(_solve([3, 3], PackedFloat64Array([1.0, NAN])).valid)
	var nobody: MatchChain.Result = _solve([0, 0], _equal(2))
	assert_false(nobody.valid)
	assert_string_contains(nobody.error, "nadie")
	assert_true(MatchChain.next_ko_distribution(PackedInt32Array([0, 0]), _equal(2)).is_empty())
	assert_true(MatchChain.build(PackedInt32Array([1]), _equal(2)).states.is_empty())


func test_too_many_states_is_a_controlled_error() -> void:
	var huge: MatchChain.Result = _solve([99, 99, 99, 99], _equal(4))
	assert_false(huge.valid)
	assert_string_contains(huge.error, "estados")
	# 99 vidas en un 1 contra 1 si cabe (10000 estados) y sigue siendo 1/2.
	var long_match: MatchChain.Result = _solve([99, 99], _equal(2))
	assert_true(long_match.valid, long_match.error)
	assert_almost_eq(long_match.probabilities[0], 0.5, TOLERANCE)
