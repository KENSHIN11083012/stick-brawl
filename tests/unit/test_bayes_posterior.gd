extends GutTest
## BayesPosterior: probabilidades a posteriori y arbol de probabilidad, con ejemplos hechos a mano.
##
## Ejemplo 1 (Goferbroke, Hillier y Lieberman). Estados: petroleo (0.25), seco (0.75). Hallazgos del
## sondeo: desfavorable, favorable.
##   P(desf | petroleo) = 0.4   P(fav | petroleo) = 0.6   P(desf | seco) = 0.8   P(fav | seco) = 0.2
##   conjuntas: petroleo y desf 0.10, petroleo y fav 0.15, seco y desf 0.60, seco y fav 0.15
##   marginales: P(desf) = 0.70, P(fav) = 0.30
##   a posteriori: P(petroleo | desf) = 1/7, P(seco | desf) = 6/7, P(petroleo | fav) = 1/2
##
## Ejemplo 2 (prueba medica). Enfermo 0.01. La prueba acierta el 90 % de los enfermos y da positivo
## en el 5 % de los sanos.
##   P(enfermo | positivo) = 0.009 / (0.009 + 0.0495) = 0.153846...
##   P(enfermo | negativo) = 0.001 / (0.001 + 0.9405) = 0.00106213...

const TOLERANCE: float = 1.0e-9


func _survey() -> Array[PackedFloat64Array]:
	return MatrixMath.from_rows([[0.4, 0.6], [0.8, 0.2]])


func test_goferbroke_probability_tree() -> void:
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		PackedFloat64Array([0.25, 0.75]),
		_survey(),
	)
	assert_true(tree.valid, tree.error)
	var joint: Array[PackedFloat64Array] = MatrixMath.from_rows([[0.10, 0.15], [0.60, 0.15]])
	assert_true(MatrixMath.is_equal_approx_matrix(tree.joint, joint, TOLERANCE), "conjuntas")
	assert_almost_eq(tree.marginal[0], 0.7, TOLERANCE)
	assert_almost_eq(tree.marginal[1], 0.3, TOLERANCE)
	assert_almost_eq(tree.posterior[0][0], 1.0 / 7.0, TOLERANCE, "petroleo | desfavorable")
	assert_almost_eq(tree.posterior[0][1], 6.0 / 7.0, TOLERANCE, "seco | desfavorable")
	assert_almost_eq(tree.posterior[1][0], 0.5, TOLERANCE, "petroleo | favorable")
	assert_almost_eq(tree.posterior[1][1], 0.5, TOLERANCE, "seco | favorable")
	assert_true(tree.impossible_findings.is_empty())


func test_medical_test() -> void:
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		PackedFloat64Array([0.01, 0.99]),
		MatrixMath.from_rows([[0.9, 0.1], [0.05, 0.95]]),
	)
	assert_true(tree.valid, tree.error)
	assert_almost_eq(tree.marginal[0], 0.0585, TOLERANCE, "P(positivo)")
	assert_almost_eq(tree.posterior[0][0], 0.009 / 0.0585, TOLERANCE)
	assert_almost_eq(tree.posterior[0][0], 0.153846, 0.000001, "enfermo | positivo")
	assert_almost_eq(tree.posterior[1][0], 0.00106213, 0.00000001, "enfermo | negativo")


func test_every_posterior_row_and_the_joint_add_up_to_one() -> void:
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		PackedFloat64Array([0.2, 0.5, 0.3]),
		MatrixMath.from_rows([[0.7, 0.2, 0.1], [0.1, 0.6, 0.3], [0.25, 0.25, 0.5]]),
	)
	assert_true(tree.valid, tree.error)
	var total: float = 0.0
	for row: PackedFloat64Array in tree.joint:
		total += MatrixMath.sum(row)
	assert_almost_eq(total, 1.0, TOLERANCE, "las conjuntas suman 1")
	assert_almost_eq(MatrixMath.sum(tree.marginal), 1.0, TOLERANCE, "las marginales suman 1")
	for finding: int in tree.posterior.size():
		assert_almost_eq(
			MatrixMath.sum(tree.posterior[finding]),
			1.0,
			TOLERANCE,
			"fila %d" % finding,
		)
	# P(hallazgo 0) = 0.2*0.7 + 0.5*0.1 + 0.3*0.25 = 0.265 ; P(estado 0 | hallazgo 0) = 0.14 / 0.265
	assert_almost_eq(tree.marginal[0], 0.265, TOLERANCE)
	assert_almost_eq(tree.posterior[0][0], 0.14 / 0.265, TOLERANCE)


func test_a_finding_that_says_nothing_leaves_the_prior() -> void:
	var prior: PackedFloat64Array = PackedFloat64Array([0.3, 0.7])
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		prior,
		MatrixMath.from_rows([[0.5, 0.5], [0.5, 0.5]]),
	)
	for finding: int in 2:
		assert_almost_eq(tree.posterior[finding][0], 0.3, TOLERANCE)
		assert_almost_eq(tree.posterior[finding][1], 0.7, TOLERANCE)


func test_an_impossible_finding_is_marked_and_keeps_the_prior() -> void:
	var prior: PackedFloat64Array = PackedFloat64Array([0.4, 0.6])
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		prior,
		MatrixMath.from_rows([[1.0, 0.0], [1.0, 0.0]]),
	)
	assert_true(tree.valid, tree.error)
	assert_eq(tree.impossible_findings, PackedInt32Array([1]))
	assert_almost_eq(tree.marginal[1], 0.0, TOLERANCE)
	assert_eq(tree.posterior[1], prior)


func test_a_state_with_zero_prior_stays_at_zero() -> void:
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		PackedFloat64Array([0.0, 1.0]),
		_survey(),
	)
	assert_almost_eq(tree.posterior[0][0], 0.0, TOLERANCE)
	assert_almost_eq(tree.posterior[1][1], 1.0, TOLERANCE)


func test_update_with_a_single_finding() -> void:
	# Favorable en Goferbroke: P(fav | petroleo) = 0.6, P(fav | seco) = 0.2.
	var after: PackedFloat64Array = BayesPosterior.update(
		PackedFloat64Array([0.25, 0.75]),
		PackedFloat64Array([0.6, 0.2]),
	)
	assert_eq(after.size(), 2)
	assert_almost_eq(after[0], 0.5, TOLERANCE)
	assert_almost_eq(after[1], 0.5, TOLERANCE)


func test_update_twice_is_the_same_as_once_with_both_findings() -> void:
	# Dos sondeos favorables seguidos e independientes: 0.25*0.36 / (0.25*0.36 + 0.75*0.04) = 0.75
	var prior: PackedFloat64Array = PackedFloat64Array([0.25, 0.75])
	var favorable: PackedFloat64Array = PackedFloat64Array([0.6, 0.2])
	var twice: PackedFloat64Array = BayesPosterior.update(
		BayesPosterior.update(prior, favorable),
		favorable,
	)
	assert_almost_eq(twice[0], 0.75, TOLERANCE)


func test_update_with_bad_data_is_empty() -> void:
	var prior: PackedFloat64Array = PackedFloat64Array([0.25, 0.75])
	assert_true(BayesPosterior.update(prior, PackedFloat64Array([0.6])).is_empty(), "tamano")
	assert_true(
		BayesPosterior.update(PackedFloat64Array([0.5, 0.6]), PackedFloat64Array([0.6, 0.2])).is_empty(),
		"a priori que no suma 1",
	)
	assert_true(BayesPosterior.update(prior, PackedFloat64Array([0.0, 0.0])).is_empty(), "hallazgo imposible")
	assert_true(BayesPosterior.update(prior, PackedFloat64Array([1.5, 0.2])).is_empty())
	assert_true(BayesPosterior.update(prior, PackedFloat64Array([-0.1, 0.2])).is_empty())


func test_a_prior_that_does_not_add_up_to_one_is_a_controlled_error() -> void:
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		PackedFloat64Array([0.25, 0.25]),
		_survey(),
	)
	assert_false(tree.valid)
	assert_string_contains(tree.error, "a priori")
	assert_string_contains(tree.error, "suman 0.5")
	assert_true(tree.posterior.is_empty())


func test_likelihoods_that_do_not_add_up_to_one_are_a_controlled_error() -> void:
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		PackedFloat64Array([0.25, 0.75]),
		MatrixMath.from_rows([[0.4, 0.6], [0.8, 0.3]]),
	)
	assert_false(tree.valid)
	assert_string_contains(tree.error, "estado 1")


func test_sizes_that_do_not_match_are_a_controlled_error() -> void:
	var tree: BayesPosterior.Result = BayesPosterior.compute(
		PackedFloat64Array([0.2, 0.3, 0.5]),
		_survey(),
	)
	assert_false(tree.valid)
	assert_string_contains(tree.error, "3 estados")
	assert_false(BayesPosterior.compute(PackedFloat64Array([1.0]), []).valid)
