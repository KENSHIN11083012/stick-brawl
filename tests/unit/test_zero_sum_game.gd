extends GutTest
## ZeroSumGame: dominadas, punto de silla y estrategias mixtas, con juegos resueltos a mano.
##
## Juego A (Hillier y Lieberman, variacion 1): [[1, 2, 4], [1, 0, 5], [0, 1, -1]]
##   minimos de fila 1, 0, -1 (maximin 1) ; maximos de columna 1, 2, 5 (minimax 1) -> silla en
##   (0, 0), valor 1. Dominadas (estrictas): fila 2 por fila 0; luego columna 2 por columna 0.
##   Con dominacion debil ademas: fila 1 por fila 0 y columna 1 por columna 0 -> queda [[1]].
## Juego B: [[3, -1], [-2, 4]], sin silla (maximin -1, minimax 3). D = 3 + 1 + 2 + 4 = 10
##   p = (4 + 2) / 10 = 0.6 ; q = (4 + 1) / 10 = 0.5 ; valor = (12 - 2) / 10 = 1
## Juego C (Hillier y Lieberman, variacion 3): [[0, -2, 2], [5, 4, -3], [2, 3, -4]]
##   fila 2 dominada por fila 1 y, sin ella, columna 0 por columna 1. Solucion: x = (7/11, 4/11, 0), y = (0, 5/11, 6/11), valor 2/11.
##   Comprobacion: x A = (20/11, 2/11, 2/11) ; A y = (2/11, 2/11, -9/11).
## Piedra, papel o tijera: [[0, -1, 1], [1, 0, -1], [-1, 1, 0]] -> (1/3, 1/3, 1/3), valor 0.
## Con pesos: [[0, -1, 2], [1, 0, -1], [-2, 1, 0]] -> (1/4, 1/2, 1/4) los dos, valor 0.

const TOLERANCE: float = 1.0e-9
const SOLVE_TOLERANCE: float = 1.0e-7


func _game_a() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[1, 2, 4], [1, 0, 5], [0, 1, -1]])


func _game_b() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[3, -1], [-2, 4]])


func _game_c() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[0, -2, 2], [5, 4, -3], [2, 3, -4]])


func _rock_paper_scissors() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[0, -1, 1], [1, 0, -1], [-1, 1, 0]])


func _assert_mix(mix: PackedFloat64Array, expected: Array[float], what: String) -> void:
	assert_eq(mix.size(), expected.size(), what)
	for index: int in mini(mix.size(), expected.size()):
		assert_almost_eq(mix[index], expected[index], SOLVE_TOLERANCE, "%s [%d]" % [what, index])


## El certificado: las mezclas son probabilidades, x asegura al menos v y y no deja pasar de v.
func _assert_optimal(
	payoffs: Array[PackedFloat64Array],
	solution: ZeroSumGame.Solution,
	what: String,
) -> void:
	assert_true(solution.valid, "%s: %s" % [what, solution.error])
	if not solution.valid:
		return
	assert_eq(MatrixMath.distribution_error(solution.row_strategy, payoffs.size()), "", what)
	assert_eq(MatrixMath.distribution_error(solution.col_strategy, payoffs[0].size()), "", what)
	var scale: float = 1.0e-6 * maxf(1.0, absf(solution.value))
	assert_gte(
		ZeroSumGame.row_guarantee(payoffs, solution.row_strategy),
		solution.value - scale,
		"%s: la mezcla de filas asegura el valor" % what,
	)
	assert_lte(
		ZeroSumGame.col_guarantee(payoffs, solution.col_strategy),
		solution.value + scale,
		"%s: la mezcla de columnas no deja pasar del valor" % what,
	)


func test_saddle_point_of_game_a() -> void:
	var saddle: ZeroSumGame.Saddle = ZeroSumGame.find_saddle(_game_a())
	assert_true(saddle.valid, saddle.error)
	assert_eq(saddle.row_minima, PackedFloat64Array([1.0, 0.0, -1.0]))
	assert_eq(saddle.col_maxima, PackedFloat64Array([1.0, 2.0, 5.0]))
	assert_true(saddle.exists)
	assert_almost_eq(saddle.value, 1.0, TOLERANCE)
	var expected: Array[Vector2i] = [Vector2i(0, 0)]
	assert_eq(saddle.points, expected)
	assert_eq(saddle.maximin_row, 0)
	assert_eq(saddle.minimax_col, 0)


func test_another_saddle_point() -> void:
	# Minimos 3, 1, 0 ; maximos 3, 5, 6 -> silla en (0, 0) con valor 3.
	var saddle: ZeroSumGame.Saddle = ZeroSumGame.find_saddle(
		MatrixMath.from_rows([[3, 5, 4], [2, 1, 6], [1, 0, 2]]),
	)
	assert_true(saddle.exists)
	assert_almost_eq(saddle.value, 3.0, TOLERANCE)
	var expected: Array[Vector2i] = [Vector2i(0, 0)]
	assert_eq(saddle.points, expected)


func test_game_without_saddle_point() -> void:
	var saddle: ZeroSumGame.Saddle = ZeroSumGame.find_saddle(_game_b())
	assert_true(saddle.valid)
	assert_false(saddle.exists)
	assert_almost_eq(saddle.maximin, -1.0, TOLERANCE)
	assert_almost_eq(saddle.minimax, 3.0, TOLERANCE)
	assert_true(saddle.points.is_empty())
	assert_false(ZeroSumGame.find_saddle(_rock_paper_scissors()).exists)


func test_every_cell_is_a_saddle_when_all_payoffs_are_equal() -> void:
	var saddle: ZeroSumGame.Saddle = ZeroSumGame.find_saddle(MatrixMath.from_rows([[2, 2], [2, 2]]))
	assert_true(saddle.exists)
	assert_eq(saddle.points.size(), 4)
	assert_almost_eq(saddle.value, 2.0, TOLERANCE)


func test_strictly_dominated_strategies_of_game_a() -> void:
	var reduction: ZeroSumGame.Reduction = ZeroSumGame.eliminate_dominated(_game_a())
	assert_true(reduction.valid, reduction.error)
	assert_eq(
		reduction.steps,
		PackedStringArray(["fila 2 dominada por fila 0", "columna 2 dominada por columna 0"]),
	)
	assert_eq(reduction.rows, PackedInt32Array([0, 1]))
	assert_eq(reduction.cols, PackedInt32Array([0, 1]))
	assert_eq(reduction.removed_rows, PackedInt32Array([2]))
	assert_eq(reduction.removed_cols, PackedInt32Array([2]))
	assert_true(
		MatrixMath.is_equal_approx_matrix(reduction.matrix, MatrixMath.from_rows([[1, 2], [1, 0]])),
	)


func test_weakly_dominated_strategies_of_game_a_leave_the_saddle() -> void:
	var reduction: ZeroSumGame.Reduction = ZeroSumGame.eliminate_dominated(_game_a(), false)
	assert_eq(
		reduction.steps,
		PackedStringArray(
			[
				"fila 2 dominada por fila 0",
				"columna 2 dominada por columna 0",
				"fila 1 dominada por fila 0",
				"columna 1 dominada por columna 0",
			]
		),
	)
	assert_eq(reduction.rows, PackedInt32Array([0]))
	assert_eq(reduction.cols, PackedInt32Array([0]))
	assert_true(MatrixMath.is_equal_approx_matrix(reduction.matrix, MatrixMath.from_rows([[1]])))


func test_dominated_strategies_of_game_c() -> void:
	# Sin la fila 2 queda [[0, -2, 2], [5, 4, -3]]: la columna 0 paga mas que la 1 en las dos filas
	# (0 > -2 y 5 > 4), asi que el de las columnas no la juega nunca (por eso y0 = 0 en la solucion).
	var reduction: ZeroSumGame.Reduction = ZeroSumGame.eliminate_dominated(_game_c())
	assert_eq(
		reduction.steps,
		PackedStringArray(["fila 2 dominada por fila 1", "columna 0 dominada por columna 1"]),
	)
	assert_eq(reduction.rows, PackedInt32Array([0, 1]))
	assert_eq(reduction.cols, PackedInt32Array([1, 2]))
	assert_true(
		MatrixMath.is_equal_approx_matrix(
			reduction.matrix,
			MatrixMath.from_rows([[-2, 2], [4, -3]]),
		),
	)
	# Y el 2 x 2 que queda, con la formula: D = -2 - 2 - 4 - 3 = -11
	#   p = (-3 - 4) / -11 = 7/11 ; q = (-3 - 2) / -11 = 5/11 ; valor = (6 - 8) / -11 = 2/11
	var reduced: ZeroSumGame.Solution = ZeroSumGame.solve_2x2(reduction.matrix)
	_assert_mix(reduced.row_strategy, [7.0 / 11.0, 4.0 / 11.0], "filas")
	_assert_mix(reduced.col_strategy, [5.0 / 11.0, 6.0 / 11.0], "columnas")
	assert_almost_eq(reduced.value, 2.0 / 11.0, TOLERANCE)


func test_nothing_is_dominated_in_rock_paper_scissors() -> void:
	for strict: bool in [true, false]:
		var reduction: ZeroSumGame.Reduction = ZeroSumGame.eliminate_dominated(
			_rock_paper_scissors(),
			strict,
		)
		assert_true(reduction.steps.is_empty())
		assert_eq(reduction.rows, PackedInt32Array([0, 1, 2]))
		assert_eq(reduction.cols, PackedInt32Array([0, 1, 2]))


func test_identical_strategies_do_not_dominate_each_other() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2], [1, 2]])
	assert_eq(ZeroSumGame.eliminate_dominated(payoffs, false).rows, PackedInt32Array([0, 1]))
	assert_eq(ZeroSumGame.eliminate_dominated(payoffs, true).rows, PackedInt32Array([0, 1]))
	# Pero la columna 1 (paga 2) si esta dominada por la 0 (paga 1): el de las columnas paga menos.
	assert_eq(ZeroSumGame.eliminate_dominated(payoffs).cols, PackedInt32Array([0]))


func test_eliminating_dominated_strategies_does_not_change_the_value() -> void:
	for payoffs: Array[PackedFloat64Array] in [_game_a(), _game_b(), _game_c()]:
		var whole: ZeroSumGame.Solution = ZeroSumGame.solve(payoffs)
		for strict: bool in [true, false]:
			var reduction: ZeroSumGame.Reduction = ZeroSumGame.eliminate_dominated(payoffs, strict)
			var reduced: ZeroSumGame.Solution = ZeroSumGame.solve(reduction.matrix)
			assert_almost_eq(reduced.value, whole.value, SOLVE_TOLERANCE)


func test_2x2_formula_of_game_b() -> void:
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve_2x2(_game_b())
	assert_true(solution.valid, solution.error)
	assert_false(solution.pure)
	_assert_mix(solution.row_strategy, [0.6, 0.4], "filas")
	_assert_mix(solution.col_strategy, [0.5, 0.5], "columnas")
	assert_almost_eq(solution.value, 1.0, TOLERANCE)
	_assert_optimal(_game_b(), solution, "juego B")


func test_2x2_matching_pennies() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, -1], [-1, 1]])
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve_2x2(payoffs)
	_assert_mix(solution.row_strategy, [0.5, 0.5], "filas")
	_assert_mix(solution.col_strategy, [0.5, 0.5], "columnas")
	assert_almost_eq(solution.value, 0.0, TOLERANCE)


func test_2x2_with_saddle_gives_pure_strategies() -> void:
	# Minimos 2, 0 ; maximos 3, 2 -> silla en (0, 1), valor 2.
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[3, 2], [0, 1]])
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve_2x2(payoffs)
	assert_true(solution.pure)
	assert_eq(solution.method, "punto de silla")
	_assert_mix(solution.row_strategy, [1.0, 0.0], "filas")
	_assert_mix(solution.col_strategy, [0.0, 1.0], "columnas")
	assert_almost_eq(solution.value, 2.0, TOLERANCE)


func test_general_solver_agrees_with_the_2x2_formula() -> void:
	var general: ZeroSumGame.Solution = ZeroSumGame.solve(_game_b())
	_assert_mix(general.row_strategy, [0.6, 0.4], "filas")
	_assert_mix(general.col_strategy, [0.5, 0.5], "columnas")
	assert_almost_eq(general.value, 1.0, SOLVE_TOLERANCE)
	assert_string_contains(general.method, "2 x 2")


func test_general_solver_on_a_game_with_saddle() -> void:
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(_game_a())
	assert_true(solution.pure)
	_assert_mix(solution.row_strategy, [1.0, 0.0, 0.0], "filas")
	_assert_mix(solution.col_strategy, [1.0, 0.0, 0.0], "columnas")
	assert_almost_eq(solution.value, 1.0, TOLERANCE)


func test_game_c_mixed_solution() -> void:
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(_game_c())
	assert_true(solution.valid, solution.error)
	assert_false(solution.pure)
	_assert_mix(solution.row_strategy, [7.0 / 11.0, 4.0 / 11.0, 0.0], "filas")
	_assert_mix(solution.col_strategy, [0.0, 5.0 / 11.0, 6.0 / 11.0], "columnas")
	assert_almost_eq(solution.value, 2.0 / 11.0, SOLVE_TOLERANCE)
	_assert_optimal(_game_c(), solution, "juego C")


func test_game_c_reduced_to_2x3_gives_the_same() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[0, -2, 2], [5, 4, -3]])
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(payoffs)
	_assert_mix(solution.row_strategy, [7.0 / 11.0, 4.0 / 11.0], "filas")
	_assert_mix(solution.col_strategy, [0.0, 5.0 / 11.0, 6.0 / 11.0], "columnas")
	assert_almost_eq(solution.value, 2.0 / 11.0, SOLVE_TOLERANCE)


func test_rock_paper_scissors() -> void:
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(_rock_paper_scissors())
	assert_true(solution.valid, solution.error)
	var third: float = 1.0 / 3.0
	_assert_mix(solution.row_strategy, [third, third, third], "filas")
	_assert_mix(solution.col_strategy, [third, third, third], "columnas")
	assert_almost_eq(solution.value, 0.0, SOLVE_TOLERANCE)
	assert_string_contains(solution.method, "3 x 3")


func test_weighted_rock_paper_scissors() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[0, -1, 2], [1, 0, -1], [-2, 1, 0]]
	)
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(payoffs)
	_assert_mix(solution.row_strategy, [0.25, 0.5, 0.25], "filas")
	_assert_mix(solution.col_strategy, [0.25, 0.5, 0.25], "columnas")
	assert_almost_eq(solution.value, 0.0, SOLVE_TOLERANCE)


func test_a_single_row_or_a_single_column() -> void:
	# Una sola fila: el de las columnas elige la que menos paga.
	var one_row: ZeroSumGame.Solution = ZeroSumGame.solve(MatrixMath.from_rows([[3, 1, 2]]))
	assert_true(one_row.valid, one_row.error)
	assert_almost_eq(one_row.value, 1.0, TOLERANCE)
	_assert_mix(one_row.col_strategy, [0.0, 1.0, 0.0], "columnas")
	_assert_mix(one_row.row_strategy, [1.0], "filas")
	# Una sola columna: el de las filas elige la que mas paga.
	var one_col: ZeroSumGame.Solution = ZeroSumGame.solve(MatrixMath.from_rows([[3], [7], [2]]))
	assert_almost_eq(one_col.value, 7.0, TOLERANCE)
	_assert_mix(one_col.row_strategy, [0.0, 1.0, 0.0], "filas")
	var one_cell: ZeroSumGame.Solution = ZeroSumGame.solve(MatrixMath.from_rows([[-4]]))
	assert_almost_eq(one_cell.value, -4.0, TOLERANCE)


func test_a_game_with_repeated_rows_is_still_solved() -> void:
	var payoffs: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, -1], [1, -1], [-1, 1]])
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(payoffs)
	_assert_optimal(payoffs, solution, "filas repetidas")
	assert_almost_eq(solution.value, 0.0, SOLVE_TOLERANCE)
	_assert_mix(solution.col_strategy, [0.5, 0.5], "columnas")


func test_adding_a_constant_shifts_the_value_and_scaling_scales_it() -> void:
	var base: ZeroSumGame.Solution = ZeroSumGame.solve(_game_c())
	var shifted: Array[PackedFloat64Array] = _game_c()
	var scaled: Array[PackedFloat64Array] = _game_c()
	for row: int in 3:
		for col: int in 3:
			shifted[row][col] += 10.0
			scaled[row][col] *= 3.0
	assert_almost_eq(ZeroSumGame.solve(shifted).value, base.value + 10.0, SOLVE_TOLERANCE)
	assert_almost_eq(ZeroSumGame.solve(scaled).value, base.value * 3.0, SOLVE_TOLERANCE)
	_assert_mix(
		ZeroSumGame.solve(shifted).row_strategy,
		[7.0 / 11.0, 4.0 / 11.0, 0.0],
		"las mezclas no cambian",
	)


func test_swapping_the_players_changes_the_sign_of_the_value() -> void:
	# El juego visto por el de las columnas: -A traspuesta.
	var swapped: Array[PackedFloat64Array] = MatrixMath.transpose(_game_c())
	for row: int in 3:
		for col: int in 3:
			swapped[row][col] = -swapped[row][col]
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(swapped)
	assert_almost_eq(solution.value, -2.0 / 11.0, SOLVE_TOLERANCE)
	_assert_mix(solution.row_strategy, [0.0, 5.0 / 11.0, 6.0 / 11.0], "filas = columnas de C")


func test_random_games_pass_the_optimality_certificate() -> void:
	# 80 juegos de 2 x 2 a 5 x 5 con pagos enteros entre -9 y 9 (semilla fija): en todos la
	# solucion cumple el certificado minimax, que es la prueba de que es optima.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261012
	for game: int in 80:
		var row_total: int = rng.randi_range(2, 5)
		var col_total: int = rng.randi_range(2, 5)
		var payoffs: Array[PackedFloat64Array] = MatrixMath.make(row_total, col_total)
		for row: int in row_total:
			for col: int in col_total:
				payoffs[row][col] = float(rng.randi_range(-9, 9))
		var solution: ZeroSumGame.Solution = ZeroSumGame.solve(payoffs)
		_assert_optimal(payoffs, solution, "juego %d (%d x %d)" % [game, row_total, col_total])
		var saddle: ZeroSumGame.Saddle = ZeroSumGame.find_saddle(payoffs)
		# El valor siempre queda entre el maximin y el minimax de estrategias puras.
		assert_gte(solution.value, saddle.maximin - SOLVE_TOLERANCE, "juego %d" % game)
		assert_lte(solution.value, saddle.minimax + SOLVE_TOLERANCE, "juego %d" % game)
		assert_eq(solution.pure, saddle.exists, "juego %d" % game)


func test_random_2x2_games_agree_with_the_formula() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for game: int in 60:
		var payoffs: Array[PackedFloat64Array] = MatrixMath.make(2, 2)
		for row: int in 2:
			for col: int in 2:
				payoffs[row][col] = float(rng.randi_range(-5, 5))
		var formula: ZeroSumGame.Solution = ZeroSumGame.solve_2x2(payoffs)
		var general: ZeroSumGame.Solution = ZeroSumGame.solve(payoffs)
		assert_almost_eq(general.value, formula.value, SOLVE_TOLERANCE, "juego %d" % game)
		_assert_optimal(payoffs, formula, "formula, juego %d" % game)


func test_expected_payoff_and_guarantees() -> void:
	var third: PackedFloat64Array = PackedFloat64Array([1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0])
	var rock: PackedFloat64Array = PackedFloat64Array([1.0, 0.0, 0.0])
	var paper: PackedFloat64Array = PackedFloat64Array([0.0, 1.0, 0.0])
	var game: Array[PackedFloat64Array] = _rock_paper_scissors()
	assert_almost_eq(ZeroSumGame.expected_payoff(game, third, rock), 0.0, TOLERANCE)
	assert_almost_eq(ZeroSumGame.expected_payoff(game, rock, paper), -1.0, TOLERANCE)
	assert_almost_eq(ZeroSumGame.expected_payoff(game, paper, rock), 1.0, TOLERANCE)
	# Jugar siempre piedra asegura -1 (el otro saca papel); la mezcla uniforme asegura 0.
	assert_almost_eq(ZeroSumGame.row_guarantee(game, rock), -1.0, TOLERANCE)
	assert_almost_eq(ZeroSumGame.row_guarantee(game, third), 0.0, TOLERANCE)
	assert_almost_eq(ZeroSumGame.col_guarantee(game, rock), 1.0, TOLERANCE)
	assert_almost_eq(ZeroSumGame.col_guarantee(game, third), 0.0, TOLERANCE)
	# Juego B con (0.6, 0.4) contra cada columna: 1 y 1.
	assert_almost_eq(
		ZeroSumGame.row_guarantee(_game_b(), PackedFloat64Array([0.6, 0.4])),
		1.0,
		TOLERANCE,
	)
	assert_true(is_nan(ZeroSumGame.expected_payoff(game, rock, PackedFloat64Array([1.0]))))
	assert_true(is_nan(ZeroSumGame.row_guarantee(game, PackedFloat64Array([1.0]))))
	assert_true(is_nan(ZeroSumGame.col_guarantee(game, PackedFloat64Array([1.0]))))


func test_bad_matrices_are_controlled_errors() -> void:
	var ragged: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2], [3]])
	var empty: Array[PackedFloat64Array] = []
	for payoffs: Array[PackedFloat64Array] in [ragged, empty]:
		assert_false(ZeroSumGame.find_saddle(payoffs).valid)
		assert_false(ZeroSumGame.eliminate_dominated(payoffs).valid)
		assert_false(ZeroSumGame.solve(payoffs).valid)
		assert_false(ZeroSumGame.solve_2x2(payoffs).valid)
	var not_2x2: ZeroSumGame.Solution = ZeroSumGame.solve_2x2(_game_a())
	assert_false(not_2x2.valid)
	assert_string_contains(not_2x2.error, "2 x 2")


func test_a_game_too_large_is_a_controlled_error() -> void:
	var size: int = ZeroSumGame.MAX_STRATEGIES + 1
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(MatrixMath.make(size, size, 1.0))
	assert_false(solution.valid)
	assert_string_contains(solution.error, "maximo")


func test_the_largest_allowed_game_is_solved() -> void:
	# Un "piedra, papel o tijera" ciclico de 5 estrategias (cada una gana a las dos siguientes),
	# incrustado en uno de 6 con una sexta estrategia que siempre pierde 2: valor 0 y mezcla 1/5.
	var size: int = ZeroSumGame.MAX_STRATEGIES
	var payoffs: Array[PackedFloat64Array] = MatrixMath.make(size, size)
	for row: int in 5:
		for col: int in 5:
			var gap: int = posmod(col - row, 5)
			if gap == 1 or gap == 2:
				payoffs[row][col] = 1.0
			elif gap == 3 or gap == 4:
				payoffs[row][col] = -1.0
	for index: int in size:
		payoffs[size - 1][index] = -2.0
		payoffs[index][size - 1] = 2.0
	payoffs[size - 1][size - 1] = 0.0
	var solution: ZeroSumGame.Solution = ZeroSumGame.solve(payoffs)
	_assert_optimal(payoffs, solution, "ciclico de 5 en 6 x 6")
	assert_almost_eq(solution.value, 0.0, SOLVE_TOLERANCE)
	_assert_mix(solution.row_strategy, [0.2, 0.2, 0.2, 0.2, 0.2, 0.0], "filas")
