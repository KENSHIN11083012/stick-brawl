extends GutTest
## La ceremonia de la corona al ganar (sub-fase L2, docs/LORE.md): el ganador levanta la corona y se la pone,
## los demas en el suelo, en sus colores; y ResultsOverlay la monta al acabar la partida, una vez, solo con
## ganador.

const HOST: int = 1

var _results: ResultsOverlay = null


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_results = ResultsOverlay.new()
	add_child_autofree(_results)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func test_the_winner_raises_the_crown_and_puts_it_on() -> void:
	var ceremony: CrownCeremony = CrownCeremony.new()
	ceremony.setup(Color.RED, [Color.YELLOW, Color.BLUE] as Array[Color])
	add_child_autofree(ceremony)
	assert_eq(ceremony.get_actor_count(), 3, "el ganador y los dos que perdieron")
	assert_eq(ceremony.get_loser_count(), 2)
	var start_hand: Vector2 = ceremony.get_crown_point(0.0)
	var raised: Vector2 = ceremony.get_crown_point(1.0)
	assert_lt(raised.y, start_hand.y - 40.0, "la levanta por encima de la cabeza")
	var head: Vector2 = ScenePose.get_head(ceremony.get_actor_pose(0, 2.0)) * ceremony.figure_scale
	assert_lt(ceremony.get_crown_point(2.0).y, head.y, "y acaba puesta en la cabeza")
	# Sobre la cabeza: la corona sigue la inclinacion de la cabeza (Crown.get_anchor), asi que se mira que no se
	# salga de su anchura, no que este en la vertical exacta.
	var head_radius: float = StickmanConfig.new().radii[Segment.Id.HEAD] * ceremony.figure_scale
	assert_almost_eq(ceremony.get_crown_point(2.0).x, head.x, head_radius)
	for loser: int in [1, 2]:
		var loser_head: Vector2 = ScenePose.get_head(ceremony.get_actor_pose(loser, 1.0))
		var winner_head: Vector2 = ScenePose.get_head(ceremony.get_actor_pose(0, 1.0))
		assert_gt(loser_head.y, winner_head.y + 30.0, "los demas, tirados en el suelo")
	assert_lt(CrownCeremony.SECONDS * 1000.0, 3000.0, "cabe en lo que dura MATCH_END por defecto")


func test_at_most_three_lie_around() -> void:
	var ceremony: CrownCeremony = CrownCeremony.new()
	ceremony.setup(Color.RED, [Color.YELLOW, Color.BLUE, Color.GREEN, Color.WHITE] as Array[Color])
	add_child_autofree(ceremony)
	assert_eq(ceremony.get_loser_count(), CrownCeremony.MAX_LOSERS)


func test_results_start_the_ceremony_with_the_players_colours() -> void:
	for index: int in 3:
		PlayerRegistry.host_add_player(HOST, index, index)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, 1)
	var ceremony: CrownCeremony = _results.get_ceremony()
	assert_not_null(ceremony, "con ganador hay ceremonia")
	if ceremony == null:
		return
	assert_true(ceremony.playing, "y esta en marcha")
	assert_eq(ceremony.get_loser_count(), 2, "los otros dos jugadores")
	_results.refresh()
	assert_eq(_results.get_ceremony(), ceremony, "refrescar no la vuelve a empezar")
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_null(_results.get_ceremony(), "fuera de MATCH_END no hay ceremonia")


func test_no_winner_no_ceremony() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, MatchState.NO_WINNER)
	assert_null(_results.get_ceremony())
	assert_false(_results.is_crown_shown())
