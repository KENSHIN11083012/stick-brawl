extends GutTest
## Partidas encadenadas (sub-fase P10), sin partida en marcha: RoundFlow no encadena si nadie lo pide (las
## pruebas y escenarios de siempre siguen volviendo a la sala), Main lo pide al jugar, y cerrar la partida
## pidiendo la sala se acepta solo con partida en marcha. El encadenado de verdad lo prueba sc_chained_matches.


func test_round_flow_does_not_chain_unless_asked() -> void:
	var flow: RoundFlow = RoundFlow.new()
	assert_false(flow.chain_matches, "por defecto se vuelve a la sala")
	assert_eq(flow.chained_matches, 0)
	flow.free()


func test_ending_a_match_needs_one_in_progress() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	var flow: RoundFlow = RoundFlow.new()
	assert_false(
		flow.host_end_match(MatchState.NO_WINNER, true),
		"en la sala no hay partida que cerrar",
	)
	assert_false(flow.host_end_match(), "ni sin pedir la sala")
	flow.free()


func test_main_chains_when_playing_but_not_under_a_scenario() -> void:
	# GUT corre sin --scenario: lo que Main decide al arrancar es lo mismo que dice esta regla.
	var playing: bool = not CmdArgs.has_flag("scenario")
	assert_true(playing, "las pruebas unitarias no corren como escenario")
	var source: String = FileAccess.get_file_as_string("res://src/game/main.gd")
	assert_true(
		source.contains('_round_flow.chain_matches = not CmdArgs.has_flag("scenario")'),
		"Main enciende el encadenado al jugar",
	)
	assert_true(
		source.contains("_round_flow.host_end_match(MatchState.NO_WINNER, true)"),
		"y \"Salir al lobby\" pide la sala",
	)
