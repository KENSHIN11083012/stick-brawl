extends GutTest
## ActionStates (que hace un jugador, como estado) y ActionPredictor (la cadena de Markov de sus
## acciones y su acierto), con una secuencia seguida a mano:
##
##   quieto, mover, atacar, quieto, mover, atacar, quieto, mover, aire
##   cambios: quieto->mover x3, mover->atacar x2, atacar->quieto x2, mover->aire x1  (8 en total)
##   predicciones (la que se hizo al entrar en cada accion, puntuada al salir de ella):
##     quieto (1a vez)  sin datos                    no puntua
##     mover  (1a vez)  sin datos de nada mas        no puntua
##     atacar (1a vez)  fila vacia; lo mas visto: mover       -> sale quieto: fallo
##     quieto           fila: mover x1 -> mover                -> sale mover: acierto
##     mover            fila: atacar x1 -> atacar              -> sale atacar: acierto
##     atacar           fila: quieto x1 -> quieto              -> sale quieto: acierto
##     quieto           mover                                  -> sale mover: acierto
##     mover            atacar (x2)                            -> sale aire: fallo
##   puntuadas 6, aciertos 4.
##   Matriz (0.5 ficticias en cada casilla fuera de la diagonal): la fila "quieto" tiene 3 + 5*0.5 =
##   5.5 -> P(mover | quieto) = 3.5 / 5.5 = 0.636364 y 0.5 / 5.5 = 0.090909 a las otras cuatro.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const TOLERANCE: float = 1.0e-9
const IDLE: int = ActionStates.Action.IDLE
const MOVE: int = ActionStates.Action.MOVE
const AIR: int = ActionStates.Action.AIR
const ATTACK: int = ActionStates.Action.ATTACK
const SHIELD: int = ActionStates.Action.SHIELD
const STUNNED: int = ActionStates.Action.STUNNED


## Mantiene una accion los ticks que hacen falta para darla por buena.
func _hold(
	predictor: ActionPredictor,
	action: int,
	ticks: int = ActionPredictor.MIN_HOLD_TICKS,
) -> void:
	for _tick: int in ticks:
		predictor.observe(action)


func _play(sequence: Array[int]) -> ActionPredictor:
	var predictor: ActionPredictor = ActionPredictor.new()
	for action: int in sequence:
		_hold(predictor, action)
	return predictor


func _example() -> ActionPredictor:
	return _play([IDLE, MOVE, ATTACK, IDLE, MOVE, ATTACK, IDLE, MOVE, AIR])

# --- ActionStates ---


func test_classify_by_priority() -> void:
	assert_eq(ActionStates.classify(true, false, false, false, 0.0), IDLE)
	assert_eq(ActionStates.classify(true, false, false, false, 200.0), MOVE)
	assert_eq(ActionStates.classify(true, false, false, false, -200.0), MOVE, "hacia la izquierda")
	assert_eq(ActionStates.classify(false, false, false, false, 200.0), AIR)
	assert_eq(ActionStates.classify(false, true, false, false, 0.0), ATTACK, "atacar en el aire")
	assert_eq(ActionStates.classify(true, true, true, false, 0.0), SHIELD, "el escudo manda")
	assert_eq(
		ActionStates.classify(false, true, true, true, 500.0),
		STUNNED,
		"aturdido manda sobre todo",
	)


func test_move_needs_more_than_the_standing_sway() -> void:
	assert_eq(ActionStates.classify(true, false, false, false, ActionStates.MOVE_SPEED), IDLE)
	assert_eq(ActionStates.classify(true, false, false, false, ActionStates.MOVE_SPEED + 1.0), MOVE)


func test_names_cover_every_action_and_strategy() -> void:
	assert_eq(ActionStates.Action.size(), ActionStates.COUNT)
	assert_eq(ActionStates.NAMES.size(), ActionStates.COUNT)
	assert_eq(ActionStates.SHORT_NAMES.size(), ActionStates.COUNT)
	assert_eq(ActionStates.Strategy.size(), ActionStates.STRATEGY_COUNT)
	assert_eq(ActionStates.STRATEGY_NAMES.size(), ActionStates.STRATEGY_COUNT)
	assert_eq(ActionStates.STRATEGY_SHORT_NAMES.size(), ActionStates.STRATEGY_COUNT)
	assert_eq(ActionStates.NAMES[ATTACK], "atacar")
	assert_eq(ActionStates.NAMES[SHIELD], "cubrir")


func test_strategy_of_each_action() -> void:
	assert_eq(ActionStates.to_strategy(ATTACK), ActionStates.Strategy.ATTACK)
	assert_eq(ActionStates.to_strategy(SHIELD), ActionStates.Strategy.SHIELD)
	for action: int in [IDLE, MOVE, AIR, STUNNED, ActionStates.NO_ACTION]:
		assert_eq(ActionStates.to_strategy(action), ActionStates.Strategy.WAIT)


func test_observe_reads_the_flags_of_a_remote_player() -> void:
	var shown: StickmanPuppet = StickmanPuppet.create(CONFIG, 1, Vector2(40.0, -56.0), Color.WHITE)
	add_child_autofree(shown)
	shown.set_flags(RagdollCodec.Flag.GROUNDED)
	assert_eq(ActionStates.observe(shown, 0.0), IDLE)
	assert_eq(ActionStates.observe(shown, 300.0), MOVE)
	shown.set_flags(0)
	assert_eq(ActionStates.observe(shown, 0.0), AIR)
	shown.set_flags(RagdollCodec.Flag.GROUNDED | RagdollCodec.Flag.ATTACKING)
	assert_eq(ActionStates.observe(shown, 300.0), ATTACK)
	shown.set_flags(RagdollCodec.Flag.GROUNDED | RagdollCodec.Flag.BLOCKING)
	assert_eq(ActionStates.observe(shown, 0.0), SHIELD)
	shown.set_flags(RagdollCodec.Flag.HITSTUN | RagdollCodec.Flag.BLOCKING)
	assert_eq(ActionStates.observe(shown, 0.0), STUNNED)


func test_observe_reads_a_local_player() -> void:
	var stickman: Stickman = Stickman.create(CONFIG, 0, Vector2.ZERO, Color.WHITE)
	add_child_autofree(stickman)
	# Recien creado, sin suelo debajo: en el aire.
	assert_eq(ActionStates.observe(stickman, 0.0), AIR)
	stickman.apply_knockback(Vector2(300.0, -300.0), 0.5, stickman.get_center())
	assert_eq(ActionStates.observe(stickman, 0.0), STUNNED)


func test_observe_of_something_that_is_not_a_player() -> void:
	var other: Node2D = Node2D.new()
	assert_eq(ActionStates.observe(other, 0.0), ActionStates.NO_ACTION)
	assert_eq(ActionStates.observe(null, 0.0), ActionStates.NO_ACTION)
	other.free()

# --- ActionPredictor ---


func test_the_first_action_is_not_a_transition() -> void:
	var predictor: ActionPredictor = ActionPredictor.new()
	_hold(predictor, IDLE)
	assert_eq(predictor.current, IDLE)
	assert_eq(predictor.transitions, 0)
	assert_eq(predictor.prediction, ActionStates.NO_ACTION, "sin datos no se predice")
	assert_almost_eq(predictor.get_accuracy(), -1.0, TOLERANCE)


func test_an_action_must_hold_some_ticks_to_count() -> void:
	var predictor: ActionPredictor = ActionPredictor.new()
	_hold(predictor, IDLE)
	_hold(predictor, AIR, ActionPredictor.MIN_HOLD_TICKS - 1)
	assert_eq(predictor.current, IDLE, "un parpadeo no es un cambio")
	assert_eq(predictor.transitions, 0)
	assert_true(predictor.observe(AIR), "el tick que completa el minimo anota el cambio")
	assert_eq(predictor.current, AIR)
	assert_eq(predictor.transitions, 1)


func test_a_flicker_that_goes_back_starts_counting_again() -> void:
	var predictor: ActionPredictor = ActionPredictor.new()
	_hold(predictor, IDLE)
	for _round: int in 5:
		_hold(predictor, AIR, ActionPredictor.MIN_HOLD_TICKS - 1)
		predictor.observe(IDLE)
	assert_eq(predictor.transitions, 0)
	# Y dos acciones nuevas alternandose tampoco suman entre las dos.
	for _round: int in 5:
		predictor.observe(AIR)
		predictor.observe(MOVE)
	assert_eq(predictor.current, IDLE)
	assert_eq(predictor.transitions, 0)


func test_counts_of_the_example() -> void:
	var predictor: ActionPredictor = _example()
	assert_eq(predictor.transitions, 8)
	assert_almost_eq(predictor.counts[IDLE][MOVE], 3.0, TOLERANCE)
	assert_almost_eq(predictor.counts[MOVE][ATTACK], 2.0, TOLERANCE)
	assert_almost_eq(predictor.counts[ATTACK][IDLE], 2.0, TOLERANCE)
	assert_almost_eq(predictor.counts[MOVE][AIR], 1.0, TOLERANCE)
	var total: float = 0.0
	for row: PackedFloat64Array in predictor.counts:
		total += MatrixMath.sum(row)
	assert_almost_eq(total, 8.0, TOLERANCE, "no hay mas cambios que esos")
	assert_eq(predictor.get_row_totals(), PackedFloat64Array([3.0, 3.0, 0.0, 2.0, 0.0, 0.0]))
	assert_eq(predictor.current, AIR)


func test_accuracy_of_the_example() -> void:
	var predictor: ActionPredictor = _example()
	assert_eq(predictor.predictions_made, 6)
	assert_eq(predictor.predictions_right, 4)
	assert_almost_eq(predictor.get_accuracy(), 4.0 / 6.0, TOLERANCE)


func test_prediction_follows_the_most_frequent_next_action() -> void:
	var predictor: ActionPredictor = _example()
	assert_eq(predictor.predict_after(IDLE), MOVE)
	assert_eq(predictor.predict_after(MOVE), ATTACK, "atacar x2 frente a aire x1")
	assert_eq(predictor.predict_after(ATTACK), IDLE)
	# De "aire" y de "cubrir" no hay datos: lo mas visto en general (mover x3).
	assert_eq(predictor.predict_after(AIR), MOVE)
	assert_eq(predictor.predict_after(SHIELD), MOVE)
	assert_eq(predictor.prediction, MOVE, "la prediccion pendiente, desde aire")
	assert_eq(predictor.predict_after(-1), ActionStates.NO_ACTION)
	assert_eq(predictor.predict_after(99), ActionStates.NO_ACTION)


func test_prediction_ties_take_the_lowest_action() -> void:
	var predictor: ActionPredictor = _play([ATTACK, SHIELD, ATTACK, AIR, ATTACK])
	# atacar -> cubrir x1 y atacar -> aire x1: empate, gana aire (indice menor).
	assert_eq(predictor.predict_after(ATTACK), AIR)


func test_matrix_of_the_example() -> void:
	var matrix: Array[PackedFloat64Array] = _example().get_matrix()
	assert_eq(MarkovChain.stochastic_error(matrix), "", "cada fila suma 1")
	for action: int in ActionStates.COUNT:
		assert_almost_eq(matrix[action][action], 0.0, TOLERANCE, "la diagonal es 0")
	assert_almost_eq(matrix[IDLE][MOVE], 3.5 / 5.5, TOLERANCE)
	assert_almost_eq(matrix[IDLE][ATTACK], 0.5 / 5.5, TOLERANCE)
	# mover: atacar 2.5, aire 1.5 y 0.5 a las otras tres -> total 5.5
	assert_almost_eq(matrix[MOVE][ATTACK], 2.5 / 5.5, TOLERANCE)
	assert_almost_eq(matrix[MOVE][AIR], 1.5 / 5.5, TOLERANCE)
	# Una fila sin datos queda uniforme entre las otras cinco.
	assert_almost_eq(matrix[SHIELD][IDLE], 0.2, TOLERANCE)


func test_matrix_without_any_data_is_uniform_off_the_diagonal() -> void:
	var matrix: Array[PackedFloat64Array] = ActionPredictor.new().get_matrix()
	assert_eq(MarkovChain.stochastic_error(matrix), "")
	for row: int in ActionStates.COUNT:
		for col: int in ActionStates.COUNT:
			assert_almost_eq(matrix[row][col], 0.0 if row == col else 0.2, TOLERANCE)


func test_one_step_distribution_is_the_row_of_the_current_action() -> void:
	var predictor: ActionPredictor = _example()
	var matrix: Array[PackedFloat64Array] = predictor.get_matrix()
	var next: PackedFloat64Array = predictor.get_distribution_after(1)
	for action: int in ActionStates.COUNT:
		assert_almost_eq(next[action], matrix[AIR][action], TOLERANCE)
	var from_idle: PackedFloat64Array = predictor.get_distribution_after(1, IDLE)
	assert_almost_eq(from_idle[MOVE], 3.5 / 5.5, TOLERANCE)


func test_n_step_distribution_is_the_row_of_the_matrix_power() -> void:
	var predictor: ActionPredictor = _example()
	var cubed: Array[PackedFloat64Array] = MatrixMath.power(predictor.get_matrix(), 3)
	var after: PackedFloat64Array = predictor.get_distribution_after(3, IDLE)
	assert_almost_eq(MatrixMath.sum(after), 1.0, TOLERANCE)
	for action: int in ActionStates.COUNT:
		assert_almost_eq(after[action], cubed[IDLE][action], TOLERANCE)
	# A dos pasos desde quieto lo mas probable es atacar (quieto -> mover -> atacar).
	var two: PackedFloat64Array = predictor.get_distribution_after(2, IDLE)
	assert_eq(MatrixMath.argmax(two), ATTACK)


func test_distribution_without_a_current_action_is_empty() -> void:
	var predictor: ActionPredictor = ActionPredictor.new()
	assert_true(predictor.get_distribution_after(1).is_empty())
	assert_true(_example().get_distribution_after(-1).is_empty())


func test_stationary_distribution_exists_and_does_not_move() -> void:
	var predictor: ActionPredictor = _example()
	var stationary: PackedFloat64Array = predictor.get_stationary()
	assert_eq(stationary.size(), ActionStates.COUNT)
	assert_almost_eq(MatrixMath.sum(stationary), 1.0, TOLERANCE)
	var next: PackedFloat64Array = MatrixMath.vector_mul(stationary, predictor.get_matrix())
	for action: int in ActionStates.COUNT:
		assert_almost_eq(next[action], stationary[action], TOLERANCE)
	assert_gt(stationary[MOVE], stationary[SHIELD], "lo que mas hace pesa mas a la larga")


func test_breaking_the_sequence_keeps_what_was_learned() -> void:
	var predictor: ActionPredictor = _example()
	predictor.break_sequence()
	assert_eq(predictor.current, ActionStates.NO_ACTION)
	_hold(predictor, IDLE)
	assert_eq(predictor.transitions, 8, "reaparecer no es un cambio de accion")
	assert_eq(predictor.predictions_made, 6, "ni puntua")
	assert_eq(predictor.prediction, MOVE, "pero ya predice con lo aprendido")
	_hold(predictor, MOVE)
	assert_eq(predictor.predictions_made, 7)
	assert_eq(predictor.predictions_right, 5)


func test_reset_forgets_everything() -> void:
	var predictor: ActionPredictor = _example()
	predictor.reset()
	assert_eq(predictor.transitions, 0)
	assert_eq(predictor.predictions_made, 0)
	assert_eq(predictor.current, ActionStates.NO_ACTION)
	assert_eq(predictor.predict_after(IDLE), ActionStates.NO_ACTION)
	assert_eq(predictor.get_row_totals(), PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0]))


func test_values_that_are_not_actions_are_ignored() -> void:
	var predictor: ActionPredictor = ActionPredictor.new()
	_hold(predictor, IDLE)
	for _tick: int in 10:
		assert_false(predictor.observe(ActionStates.NO_ACTION))
		assert_false(predictor.observe(ActionStates.COUNT))
	assert_eq(predictor.current, IDLE)
	assert_eq(predictor.transitions, 0)


func test_a_player_who_always_repeats_a_cycle_is_predicted_almost_always() -> void:
	var cycle: Array[int] = []
	for _round: int in 20:
		for action: int in [IDLE, MOVE, AIR, ATTACK]:
			cycle.append(action)
	var predictor: ActionPredictor = _play(cycle)
	# Solo fallan (o no puntuan) las primeras, mientras aprende.
	assert_gt(predictor.get_accuracy(), 0.9)
	assert_eq(predictor.predictions_made, predictor.transitions - 2)
