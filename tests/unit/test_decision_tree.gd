extends GutTest
## DecisionTree: evaluacion hacia atras y trayectoria optima, sobre el arbol completo de Goferbroke
## (Hillier y Lieberman), resuelto a mano:
##
##   sin sondeo:  perforar = 0.25*700 + 0.75*(-100) = 100 ; vender = 90            -> perforar, 100
##   con sondeo (cuesta 30):
##     desfavorable (0.7): perforar = (1/7)*700 + (6/7)*(-100) = 100/7 = 14.29 ; vender = 90 -> vender
##     favorable    (0.3): perforar = 0.5*700 + 0.5*(-100) = 300 ; vender = 90      -> perforar
##     nodo de azar: 0.7*90 + 0.3*300 = 153 ; menos el sondeo: 123
##   raiz: max(100, 123) = 123 -> hacer el sondeo; si sale desfavorable vender, si favorable perforar.

const TOLERANCE: float = 1.0e-9


func _drill(label: String, oil: float) -> DecisionTree.TreeNode:
	return DecisionTree.chance(
		label,
		[DecisionTree.terminal("petroleo", 700.0), DecisionTree.terminal("seco", -100.0)],
		PackedFloat64Array([oil, 1.0 - oil]),
	)


func _exploit(label: String, oil: float) -> DecisionTree.TreeNode:
	return DecisionTree.decision(
		label,
		[_drill("perforar", oil), DecisionTree.terminal("vender", 90.0)],
	)


func _goferbroke() -> DecisionTree.TreeNode:
	var survey: DecisionTree.TreeNode = DecisionTree.chance(
		"hacer sondeo",
		[_exploit("desfavorable", 1.0 / 7.0), _exploit("favorable", 0.5)],
		PackedFloat64Array([0.7, 0.3]),
	)
	return DecisionTree.decision(
		"Goferbroke",
		[_exploit("sin sondeo", 0.25), survey],
		PackedFloat64Array([0.0, -30.0]),
	)


func test_a_single_terminal_is_worth_its_payoff() -> void:
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(DecisionTree.terminal("fin", 12.5))
	assert_true(result.valid, result.error)
	assert_almost_eq(result.value, 12.5, TOLERANCE)
	assert_true(result.path.is_empty(), "sin decisiones no hay trayectoria")


func test_a_chance_node_is_worth_its_expected_value() -> void:
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(_drill("perforar", 0.25))
	assert_true(result.valid, result.error)
	assert_almost_eq(result.value, 100.0, TOLERANCE)


func test_a_decision_node_takes_its_best_branch() -> void:
	var root: DecisionTree.TreeNode = _exploit("sin sondeo", 0.25)
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(root)
	assert_almost_eq(result.value, 100.0, TOLERANCE)
	assert_eq(root.best, 0, "perforar")
	assert_eq(result.path, PackedStringArray(["sin sondeo -> perforar"]))


func test_goferbroke_full_tree() -> void:
	var root: DecisionTree.TreeNode = _goferbroke()
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(root)
	assert_true(result.valid, result.error)
	assert_almost_eq(result.value, 123.0, TOLERANCE)
	assert_eq(root.best, 1, "hacer el sondeo")
	var no_survey: DecisionTree.TreeNode = root.children[0]
	var survey: DecisionTree.TreeNode = root.children[1]
	assert_almost_eq(no_survey.value, 100.0, TOLERANCE)
	assert_almost_eq(survey.value, 153.0, TOLERANCE, "antes de restar el coste")
	var unfavorable: DecisionTree.TreeNode = survey.children[0]
	var favorable: DecisionTree.TreeNode = survey.children[1]
	assert_almost_eq(unfavorable.value, 90.0, TOLERANCE)
	assert_eq(unfavorable.best, 1, "vender")
	assert_almost_eq(
		unfavorable.children[0].value,
		100.0 / 7.0,
		TOLERANCE,
		"perforar tras desfavorable",
	)
	assert_almost_eq(favorable.value, 300.0, TOLERANCE)
	assert_eq(favorable.best, 0, "perforar")


func test_goferbroke_optimal_path() -> void:
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(_goferbroke())
	assert_eq(
		result.path,
		PackedStringArray(
			["Goferbroke -> hacer sondeo", "desfavorable -> vender", "favorable -> perforar"]
		),
	)


func test_a_dearer_survey_is_not_worth_it() -> void:
	# El sondeo vale 53 (153 - 100): con un coste de 60 ya no compensa.
	var root: DecisionTree.TreeNode = _goferbroke()
	root.gains = PackedFloat64Array([0.0, -60.0])
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(root)
	assert_almost_eq(result.value, 100.0, TOLERANCE)
	assert_eq(root.best, 0)
	assert_eq(
		result.path,
		PackedStringArray(["Goferbroke -> sin sondeo", "sin sondeo -> perforar"]),
	)


func test_a_survey_at_exactly_its_value_ties_and_keeps_the_first_branch() -> void:
	var root: DecisionTree.TreeNode = _goferbroke()
	root.gains = PackedFloat64Array([0.0, -53.0])
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(root)
	assert_almost_eq(result.value, 100.0, TOLERANCE)
	assert_eq(root.best, 0, "a igualdad, la primera rama")
	assert_eq(root.ties, PackedInt32Array([0, 1]))


func test_the_tree_matches_the_payoff_matrix_with_experiment() -> void:
	# Lo mismo que PayoffMatrix.with_experiment: 153 con el sondeo, 100 sin el.
	var info: PayoffMatrix.Information = PayoffMatrix.with_experiment(
		MatrixMath.from_rows([[700, -100], [90, 90]]),
		PackedFloat64Array([0.25, 0.75]),
		MatrixMath.from_rows([[0.4, 0.6], [0.8, 0.2]]),
	)
	var root: DecisionTree.TreeNode = _goferbroke()
	DecisionTree.evaluate(root)
	assert_almost_eq(root.children[1].value, info.with_information, TOLERANCE)
	assert_almost_eq(root.children[0].value, info.without_information, TOLERANCE)


func test_a_branch_that_cannot_happen_is_not_in_the_path() -> void:
	var root: DecisionTree.TreeNode = DecisionTree.chance(
		"moneda trucada",
		[_exploit("cara", 0.5), _exploit("cruz", 0.25)],
		PackedFloat64Array([1.0, 0.0]),
	)
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(root)
	assert_almost_eq(result.value, 300.0, TOLERANCE)
	assert_eq(result.path, PackedStringArray(["cara -> perforar"]))


func test_gains_on_chance_branches_are_added() -> void:
	# 0.5 * (10 + 100) + 0.5 * (-20 + 40) = 55 + 10 = 65
	var root: DecisionTree.TreeNode = DecisionTree.chance(
		"apuesta",
		[DecisionTree.terminal("gana", 100.0), DecisionTree.terminal("pierde", 40.0)],
		PackedFloat64Array([0.5, 0.5]),
		PackedFloat64Array([10.0, -20.0]),
	)
	assert_almost_eq(DecisionTree.evaluate(root).value, 65.0, TOLERANCE)


func test_describe_marks_the_chosen_branches() -> void:
	var root: DecisionTree.TreeNode = _exploit("sin sondeo", 0.25)
	DecisionTree.evaluate(root)
	var text: String = DecisionTree.describe(root)
	assert_string_contains(text, "[D] sin sondeo")
	assert_string_contains(text, "* (A) perforar")
	assert_string_contains(text, "p=0.25 petroleo")
	assert_eq(text.split("\n").size(), 5, "raiz, perforar, sus dos hojas y vender")


func test_chance_probabilities_that_do_not_add_up_to_one_are_a_controlled_error() -> void:
	var root: DecisionTree.TreeNode = DecisionTree.chance(
		"mal",
		[DecisionTree.terminal("a", 1.0), DecisionTree.terminal("b", 2.0)],
		PackedFloat64Array([0.5, 0.6]),
	)
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(root)
	assert_false(result.valid)
	assert_string_contains(result.error, "mal")
	assert_string_contains(result.error, "suman")


func test_other_broken_trees_are_controlled_errors() -> void:
	assert_false(DecisionTree.evaluate(null).valid)
	var no_branches: Array[DecisionTree.TreeNode] = []
	var empty: DecisionTree.Evaluation = DecisionTree.evaluate(
		DecisionTree.decision("vacio", no_branches),
	)
	assert_false(empty.valid)
	assert_string_contains(empty.error, "no tiene ramas")
	var wrong_sizes: DecisionTree.Evaluation = DecisionTree.evaluate(
		DecisionTree.chance(
			"tres para dos",
			[DecisionTree.terminal("a", 1.0), DecisionTree.terminal("b", 2.0)],
			PackedFloat64Array([0.2, 0.3, 0.5]),
		),
	)
	assert_false(wrong_sizes.valid)
	var wrong_gains: DecisionTree.Evaluation = DecisionTree.evaluate(
		DecisionTree.decision(
			"ganancias",
			[DecisionTree.terminal("a", 1.0), DecisionTree.terminal("b", 2.0)],
			PackedFloat64Array([1.0]),
		),
	)
	assert_false(wrong_gains.valid)
	assert_string_contains(wrong_gains.error, "ganancias")
	assert_false(DecisionTree.evaluate(DecisionTree.terminal("nan", NAN)).valid)


func test_a_tree_that_loops_on_itself_is_cut() -> void:
	var loop: DecisionTree.TreeNode = DecisionTree.decision("bucle", [])
	loop.children = [loop]
	var result: DecisionTree.Evaluation = DecisionTree.evaluate(loop)
	assert_false(result.valid)
	assert_string_contains(result.error, "niveles")
	# Se deshace el ciclo: dos objetos que se apuntan no se liberan solos.
	loop.children = []
