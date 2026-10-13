extends GutTest
## MatrixMath: el algebra de la biblioteca de decision, con cuentas hechas a mano.

const TOLERANCE: float = 1.0e-9


func test_product_of_two_2x2_matrices() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2], [3, 4]])
	var b: Array[PackedFloat64Array] = MatrixMath.from_rows([[5, 6], [7, 8]])
	# [1*5+2*7, 1*6+2*8; 3*5+4*7, 3*6+4*8]
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows([[19, 22], [43, 50]])
	assert_true(MatrixMath.is_equal_approx_matrix(MatrixMath.multiply(a, b), expected))


func test_product_of_a_2x3_by_a_3x1() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 0, 2], [0, 3, 1]])
	var b: Array[PackedFloat64Array] = MatrixMath.from_rows([[4], [5], [6]])
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows([[16], [21]])
	assert_true(MatrixMath.is_equal_approx_matrix(MatrixMath.multiply(a, b), expected))


func test_product_with_shapes_that_do_not_match_is_empty() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2], [3, 4]])
	var b: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2, 3]])
	assert_true(MatrixMath.multiply(a, b).is_empty())


func test_power_by_repeated_squaring() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 1], [0, 1]])
	# [[1, 1], [0, 1]]^n = [[1, n], [0, 1]]
	assert_true(
		MatrixMath.is_equal_approx_matrix(
			MatrixMath.power(a, 5),
			MatrixMath.from_rows([[1, 5], [0, 1]]),
		),
	)
	assert_true(
		MatrixMath.is_equal_approx_matrix(
			MatrixMath.power(a, 12),
			MatrixMath.from_rows([[1, 12], [0, 1]]),
		),
	)
	assert_true(
		MatrixMath.is_equal_approx_matrix(MatrixMath.power(a, 0), MatrixMath.identity(2)),
		"A^0 es la identidad",
	)
	assert_true(MatrixMath.is_equal_approx_matrix(MatrixMath.power(a, 1), a))


func test_power_of_a_non_square_matrix_or_negative_exponent_is_empty() -> void:
	assert_true(MatrixMath.power(MatrixMath.from_rows([[1, 2, 3]]), 2).is_empty())
	assert_true(MatrixMath.power(MatrixMath.identity(2), -1).is_empty())


func test_transpose() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2, 3], [4, 5, 6]])
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 4], [2, 5], [3, 6]])
	assert_true(MatrixMath.is_equal_approx_matrix(MatrixMath.transpose(a), expected))


func test_matrix_by_column_vector_and_row_vector_by_matrix() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2], [3, 4]])
	var v: PackedFloat64Array = PackedFloat64Array([10.0, 1.0])
	assert_eq(MatrixMath.mul_vector(a, v), PackedFloat64Array([12.0, 34.0]), "A v")
	assert_eq(MatrixMath.vector_mul(v, a), PackedFloat64Array([13.0, 24.0]), "v A")
	assert_true(MatrixMath.mul_vector(a, PackedFloat64Array([1.0])).is_empty())
	assert_true(MatrixMath.vector_mul(PackedFloat64Array([1.0]), a).is_empty())


func test_solve_a_2x2_system() -> void:
	# 2x + y = 5 ; x - y = 1  ->  x = 2, y = 1
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[2, 1], [1, -1]])
	var x: PackedFloat64Array = MatrixMath.solve(a, PackedFloat64Array([5.0, 1.0]))
	assert_eq(x.size(), 2)
	assert_almost_eq(x[0], 2.0, TOLERANCE)
	assert_almost_eq(x[1], 1.0, TOLERANCE)


func test_solve_a_3x3_system() -> void:
	# x + y + z = 6 ; 2y + 5z = -4 ; 2x + 5y - z = 27  ->  x = 5, y = 3, z = -2
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 1, 1], [0, 2, 5], [2, 5, -1]])
	var x: PackedFloat64Array = MatrixMath.solve(a, PackedFloat64Array([6.0, -4.0, 27.0]))
	assert_eq(x.size(), 3)
	assert_almost_eq(x[0], 5.0, TOLERANCE)
	assert_almost_eq(x[1], 3.0, TOLERANCE)
	assert_almost_eq(x[2], -2.0, TOLERANCE)


func test_solve_needs_to_swap_rows_when_the_first_pivot_is_zero() -> void:
	# y = 2 ; x = 3
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[0, 1], [1, 0]])
	var x: PackedFloat64Array = MatrixMath.solve(a, PackedFloat64Array([2.0, 3.0]))
	assert_eq(x.size(), 2)
	assert_almost_eq(x[0], 3.0, TOLERANCE)
	assert_almost_eq(x[1], 2.0, TOLERANCE)


func test_a_singular_system_gives_an_empty_answer() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2], [2, 4]])
	assert_true(MatrixMath.solve(a, PackedFloat64Array([1.0, 2.0])).is_empty())
	assert_true(MatrixMath.inverse(a).is_empty())


func test_solve_with_wrong_sizes_gives_an_empty_answer() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2, 3], [4, 5, 6]])
	assert_true(MatrixMath.solve(a, PackedFloat64Array([1.0, 2.0])).is_empty(), "no es cuadrada")
	assert_true(MatrixMath.solve(MatrixMath.identity(2), PackedFloat64Array([1.0])).is_empty(), "b no casa")


func test_inverse_of_a_2x2() -> void:
	# det = 4*6 - 7*2 = 10 ; inversa = [[6, -7], [-2, 4]] / 10
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[4, 7], [2, 6]])
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.6, -0.7], [-0.2, 0.4]])
	assert_true(MatrixMath.is_equal_approx_matrix(MatrixMath.inverse(a), expected, TOLERANCE))
	assert_true(
		MatrixMath.is_equal_approx_matrix(
			MatrixMath.multiply(a, MatrixMath.inverse(a)),
			MatrixMath.identity(2),
			TOLERANCE,
		),
		"A por su inversa es la identidad",
	)


func test_inverse_of_a_3x3_that_needs_row_swaps() -> void:
	# A = [[0, 2, 1], [1, 1, 0], [2, 0, 3]] ; det = 0*(3) - 2*(3) + 1*(-2) = -8
	# adjunta / det -> A^-1 = [[-3, 6, 1], [3, 2, -1], [2, -4, 2]] / 8
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[0, 2, 1], [1, 1, 0], [2, 0, 3]])
	var expected: Array[PackedFloat64Array] = MatrixMath.from_rows(
		[[-0.375, 0.75, 0.125], [0.375, 0.25, -0.125], [0.25, -0.5, 0.25]]
	)
	assert_true(MatrixMath.is_equal_approx_matrix(MatrixMath.inverse(a), expected, TOLERANCE))
	assert_true(
		MatrixMath.is_equal_approx_matrix(
			MatrixMath.multiply(MatrixMath.inverse(a), a),
			MatrixMath.identity(3),
			TOLERANCE,
		),
	)
	assert_true(MatrixMath.inverse(MatrixMath.from_rows([[1, 2, 3]])).is_empty(), "no es cuadrada")


func test_shape_error_explains_what_is_wrong() -> void:
	assert_eq(MatrixMath.shape_error(MatrixMath.from_rows([[1, 2], [3, 4]])), "")
	assert_string_contains(MatrixMath.shape_error([]), "vacia")
	assert_string_contains(MatrixMath.shape_error(MatrixMath.from_rows([[1, 2], [3]])), "fila 1")
	var broken: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2]])
	broken[0][1] = NAN
	assert_string_contains(MatrixMath.shape_error(broken), "finito")


func test_distribution_error_explains_what_is_wrong() -> void:
	assert_eq(MatrixMath.distribution_error(PackedFloat64Array([0.25, 0.75])), "")
	assert_eq(MatrixMath.distribution_error(PackedFloat64Array([1.0])), "")
	assert_eq(
		MatrixMath.distribution_error(PackedFloat64Array([1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0]), 3),
		"",
		"tres tercios suman 1 dentro de la holgura",
	)
	assert_string_contains(
		MatrixMath.distribution_error(PackedFloat64Array([0.5, 0.6])),
		"suman 1.1",
	)
	assert_string_contains(
		MatrixMath.distribution_error(PackedFloat64Array([0.2, 0.2])),
		"suman 0.4",
	)
	assert_string_contains(
		MatrixMath.distribution_error(PackedFloat64Array([1.2, -0.2])),
		"negativa",
	)
	assert_string_contains(
		MatrixMath.distribution_error(PackedFloat64Array([0.5, 0.5]), 3),
		"hacen falta 3",
	)
	assert_string_contains(MatrixMath.distribution_error(PackedFloat64Array()), "no hay")
	assert_string_contains(
		MatrixMath.distribution_error(PackedFloat64Array([NAN, 1.0])),
		"no es un numero",
	)


func test_argmax_and_argmin_take_the_first_on_ties() -> void:
	var values: PackedFloat64Array = PackedFloat64Array([3.0, 7.0, 7.0, 1.0, 1.0])
	assert_eq(MatrixMath.argmax(values), 1)
	assert_eq(MatrixMath.argmin(values), 3)
	assert_eq(MatrixMath.indices_equal_to(values, 7.0), PackedInt32Array([1, 2]))
	assert_eq(MatrixMath.argmax(PackedFloat64Array()), -1)
	assert_eq(MatrixMath.argmin(PackedFloat64Array()), -1)


func test_from_rows_accepts_integers_and_floats() -> void:
	var a: Array[PackedFloat64Array] = MatrixMath.from_rows([[1, 2.5], [-3, 0]])
	assert_eq(MatrixMath.row_count(a), 2)
	assert_eq(MatrixMath.col_count(a), 2)
	assert_almost_eq(a[0][1], 2.5, TOLERANCE)
	assert_almost_eq(a[1][0], -3.0, TOLERANCE)
