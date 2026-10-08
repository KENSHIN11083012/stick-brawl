extends GutTest
## MatchRules: las reglas de la partida por vidas, como funciones puras.

const ALL: int = 0b1111


func test_defaults_are_the_ones_of_the_plan() -> void:
	assert_eq(MatchRules.DEFAULT_STOCKS, 3)
	assert_eq(MatchRules.DEFAULT_TIME_LIMIT_S, 300, "5 minutos")
	assert_eq(MatchRules.RESPAWN_DELAY_MS, 1500)
	assert_eq(MatchRules.INVINCIBLE_MS, 2000)
	assert_eq(MatchRules.OUTSIDE_FALLBACK_MS, 1000)
	assert_eq(MatchRules.SILENCE_FALLBACK_MS, 3000)


func test_a_ko_takes_exactly_one_stock_and_never_goes_below_zero() -> void:
	assert_eq(MatchRules.stocks_after_ko(3), 2)
	assert_eq(MatchRules.stocks_after_ko(1), 0)
	assert_eq(MatchRules.stocks_after_ko(0), 0)


func test_alive_are_the_players_in_the_match_with_stocks() -> void:
	var stocks: PackedInt32Array = PackedInt32Array([3, 0, 1, 2])
	assert_eq(MatchRules.get_alive(stocks, ALL), PackedInt32Array([0, 2, 3]))
	assert_eq(MatchRules.get_alive(stocks, 0b0101), PackedInt32Array([0, 2]))
	assert_eq(MatchRules.get_alive(stocks, 0b1000), PackedInt32Array([3]), "el 3 juega solo")
	assert_eq(MatchRules.get_alive(stocks, 0), PackedInt32Array())


func test_round_with_several_players_is_decided_when_one_or_none_is_left() -> void:
	assert_false(MatchRules.is_decided(2, 2))
	assert_true(MatchRules.is_decided(2, 1))
	assert_true(MatchRules.is_decided(2, 0))
	assert_false(MatchRules.is_decided(4, 2))
	assert_true(MatchRules.is_decided(4, 1))
	assert_false(MatchRules.is_decided(3, 3))


func test_round_started_alone_is_decided_only_when_that_player_has_no_stocks() -> void:
	assert_false(MatchRules.is_decided(1, 1), "queda uno, pero empezo solo: sigue")
	assert_true(MatchRules.is_decided(1, 0))


func test_last_standing_wins_only_if_the_round_started_with_several() -> void:
	assert_eq(MatchRules.get_last_standing(2, PackedInt32Array([1])), 1)
	assert_eq(MatchRules.get_last_standing(3, PackedInt32Array([2])), 2)
	assert_eq(MatchRules.get_last_standing(2, PackedInt32Array()), MatchRules.NO_WINNER)
	assert_eq(MatchRules.get_last_standing(2, PackedInt32Array([0, 1])), MatchRules.NO_WINNER)
	assert_eq(MatchRules.get_last_standing(1, PackedInt32Array([0])), MatchRules.NO_WINNER)
	assert_eq(MatchRules.get_last_standing(1, PackedInt32Array()), MatchRules.NO_WINNER)


func test_time_out_more_stocks_wins() -> void:
	var stocks: PackedInt32Array = PackedInt32Array([2, 3, 1, 0])
	var percents: PackedInt32Array = PackedInt32Array([0, 999, 0, 0])
	assert_eq(
		MatchRules.pick_time_winner(4, stocks, percents, ALL),
		1,
		"las vidas mandan sobre el %",
	)


func test_time_out_same_stocks_lower_percent_wins() -> void:
	var stocks: PackedInt32Array = PackedInt32Array([3, 3, 3, 0])
	var percents: PackedInt32Array = PackedInt32Array([300, 125, 400, 0])
	assert_eq(MatchRules.pick_time_winner(3, stocks, percents, 0b0111), 1)
	percents = PackedInt32Array([300, 125, 124, 0])
	assert_eq(MatchRules.pick_time_winner(3, stocks, percents, 0b0111), 2, "una decima decide")


func test_time_out_same_stocks_and_percent_is_a_draw() -> void:
	var stocks: PackedInt32Array = PackedInt32Array([3, 3, 0, 0])
	var percents: PackedInt32Array = PackedInt32Array([50, 50, 0, 0])
	assert_eq(MatchRules.pick_time_winner(2, stocks, percents, 0b0011), MatchRules.NO_WINNER)
	stocks = PackedInt32Array([2, 2, 2, 1])
	percents = PackedInt32Array([10, 80, 10, 0])
	assert_eq(
		MatchRules.pick_time_winner(4, stocks, percents, ALL),
		MatchRules.NO_WINNER,
		"empatan los dos mejores",
	)


func test_time_out_a_tie_below_the_best_does_not_matter() -> void:
	var stocks: PackedInt32Array = PackedInt32Array([1, 1, 3, 0])
	var percents: PackedInt32Array = PackedInt32Array([50, 50, 990, 0])
	assert_eq(MatchRules.pick_time_winner(3, stocks, percents, 0b0111), 2)
	stocks = PackedInt32Array([3, 1, 1, 0])
	assert_eq(MatchRules.pick_time_winner(3, stocks, percents, 0b0111), 0, "el mejor, primero")


func test_time_out_ignores_players_out_of_the_match_or_without_stocks() -> void:
	var stocks: PackedInt32Array = PackedInt32Array([0, 2, 3, 3])
	var percents: PackedInt32Array = PackedInt32Array([0, 100, 0, 0])
	assert_eq(MatchRules.pick_time_winner(3, stocks, percents, 0b0011), 1, "el 2 y el 3 no juegan")
	assert_eq(MatchRules.pick_time_winner(3, stocks, percents, 0b0001), MatchRules.NO_WINNER)


func test_time_out_of_a_round_started_alone_has_no_winner() -> void:
	var stocks: PackedInt32Array = PackedInt32Array([3, 0, 0, 0])
	var percents: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	assert_eq(MatchRules.pick_time_winner(1, stocks, percents, 0b0001), MatchRules.NO_WINNER)


func test_time_left_runs_from_the_start_and_stops_at_zero() -> void:
	assert_eq(MatchRules.get_time_left_ms(300000, 10000, 10000), 300000)
	assert_eq(MatchRules.get_time_left_ms(300000, 10000, 70000), 240000)
	assert_eq(MatchRules.get_time_left_ms(300000, 10000, 310000), 0)
	assert_eq(MatchRules.get_time_left_ms(300000, 10000, 999999), 0, "no baja de cero")
	assert_eq(MatchRules.get_time_left_ms(300000, 10000, 5000), 300000, "antes de empezar, entero")


func test_time_left_without_limit_is_minus_one() -> void:
	assert_eq(MatchRules.get_time_left_ms(0, 10000, 70000), -1)


func test_time_left_freezes_when_the_clock_was_stopped() -> void:
	assert_eq(MatchRules.get_time_left_ms(300000, 10000, 999999, 70000), 240000)
	assert_eq(MatchRules.get_time_left_ms(3000, 10000, 999999, 13000), 0, "se agoto: 0:00")


func test_farthest_spawn_is_the_one_whose_nearest_player_is_farthest() -> void:
	var points: PackedVector2Array = PackedVector2Array(
		[Vector2(-330, -240), Vector2(-100, -80), Vector2(100, -80), Vector2(330, -240)]
	)
	var others: PackedVector2Array = PackedVector2Array([Vector2(-200, -56)])
	assert_eq(MatchRules.pick_farthest_spawn(points, others), 3)
	others = PackedVector2Array([Vector2(-200, -56), Vector2(300, -56)])
	# El de la izquierda arriba queda a 225 px del mas cercano; el del centro derecha, a 201.
	assert_eq(MatchRules.pick_farthest_spawn(points, others), 0)
	others = PackedVector2Array([Vector2(-330, -216), Vector2(330, -216)])
	assert_eq(MatchRules.pick_farthest_spawn(points, others), 1, "entre los dos, el primer hueco")
	others = PackedVector2Array([Vector2(400, -56), Vector2(250, -56)])
	assert_eq(MatchRules.pick_farthest_spawn(points, others, 2), 0)


func test_farthest_spawn_without_others_takes_turns() -> void:
	var points: PackedVector2Array = PackedVector2Array(
		[Vector2(-330, -240), Vector2(-100, -80), Vector2(100, -80), Vector2(330, -240)]
	)
	var nobody: PackedVector2Array = PackedVector2Array()
	assert_eq(MatchRules.pick_farthest_spawn(points, nobody, 0), 0)
	assert_eq(MatchRules.pick_farthest_spawn(points, nobody, 1), 1)
	assert_eq(MatchRules.pick_farthest_spawn(points, nobody, 6), 2)
	assert_eq(MatchRules.pick_farthest_spawn(PackedVector2Array(), nobody), -1)


func test_farthest_spawn_tie_goes_to_the_first_in_turn() -> void:
	var points: PackedVector2Array = PackedVector2Array([Vector2(-300, 0), Vector2(300, 0)])
	var others: PackedVector2Array = PackedVector2Array([Vector2(0, 0)])
	assert_eq(MatchRules.pick_farthest_spawn(points, others, 0), 0)
	assert_eq(MatchRules.pick_farthest_spawn(points, others, 1), 1)


func test_ko_credit_goes_to_a_recent_attacker_only() -> void:
	assert_eq(MatchRules.credit_ko(2, 10000, 12000, 0), 2)
	assert_eq(MatchRules.credit_ko(2, 10000, 10000 + MatchRules.KO_CREDIT_WINDOW_MS, 0), 2)
	assert_eq(
		MatchRules.credit_ko(2, 10000, 10001 + MatchRules.KO_CREDIT_WINDOW_MS, 0),
		MatchRules.NO_ATTACKER,
		"demasiado tarde",
	)
	assert_eq(MatchRules.credit_ko(-1, 10000, 10500, 0), MatchRules.NO_ATTACKER, "nadie le pego")
	assert_eq(MatchRules.credit_ko(0, 10000, 10500, 0), MatchRules.NO_ATTACKER, "no a si mismo")
	assert_eq(MatchRules.credit_ko(2, 10000, 9000, 0), MatchRules.NO_ATTACKER, "golpe del futuro")
