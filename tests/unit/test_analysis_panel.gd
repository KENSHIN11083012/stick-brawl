extends GutTest
## ReportText (lo calculado, en texto) y AnalysisPanel (el panel de F2), sobre una partida montada a
## mano: este proceso hace de host y los jugadores son titeres.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const GROUND: int = RagdollCodec.Flag.GROUNDED
const ATTACKING: int = RagdollCodec.Flag.GROUNDED | RagdollCodec.Flag.ATTACKING
const BLOCKING: int = RagdollCodec.Flag.GROUNDED | RagdollCodec.Flag.BLOCKING

var _tracker: DecisionTracker = null
var _panel: AnalysisPanel = null
var _nodes: Dictionary[int, StickmanPuppet] = { }


func before_each() -> void:
	Settings.use_memory()
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()
	_nodes.clear()
	_tracker = DecisionTracker.create(null)
	_tracker.node_source = _node_of
	add_child_autofree(_tracker)
	_panel = AnalysisPanel.create(_tracker)
	add_child_autofree(_panel)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _node_of(player_id: int) -> Node2D:
	return _nodes.get(player_id)


## Una partida de `count` jugadores a 3 vidas, con nombres largos, algo de accion entre el 0 y el 1
## y un KO del jugador 1.
func _play_match(count: int) -> void:
	var mask: int = 0
	for index: int in count:
		var player_id: int = PlayerRegistry.host_add_player(
			NetManager.get_local_peer_id(),
			index,
			index,
		)
		PlayerRegistry.request_set_name(player_id, "Maximiliana%d" % index)
		var shown: StickmanPuppet = StickmanPuppet.create(
			CONFIG,
			player_id,
			Vector2(80.0 * index, -56.0),
			Color.WHITE,
		)
		add_child_autofree(shown)
		shown.set_flags(GROUND)
		_nodes[player_id] = shown
		mask |= 1 << player_id
	MatchState.host_announce(MatchState.Phase.LOADING, 1, 0)
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.valid = true
	state.in_match_mask = mask
	state.stocks_per_player = 3
	for player_id: int in count:
		state.stocks[player_id] = 3
	MatchState.host_announce_stocks(state)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, NetManager.now_ms())
	_steps(8)
	if count < 2:
		return
	# El 0 ataca dos veces: una entra y otra la bloquea el 1, que luego le castiga.
	_nodes[0].set_flags(ATTACKING)
	_steps(10)
	_hit(1, 0, 1, 50, Protocol.HitResult.HIT)
	_nodes[0].set_flags(GROUND)
	_steps(EncounterLog.WINDOW_TICKS + 4)
	_nodes[1].set_flags(BLOCKING)
	_nodes[0].set_flags(ATTACKING)
	_steps(10)
	_hit(2, 0, 1, 50, Protocol.HitResult.PARRIED)
	_nodes[0].set_flags(GROUND)
	_nodes[1].set_flags(ATTACKING)
	_steps(30)
	_hit(3, 1, 0, 130, Protocol.HitResult.HIT)
	_nodes[1].set_flags(GROUND)
	_steps(2 * EncounterLog.WINDOW_TICKS)
	var ko: Protocol.KoEvent = Protocol.KoEvent.new()
	ko.valid = true
	ko.victim_id = 1
	ko.stocks_left = 2
	ko.attacker_id = 0
	MatchState.host_announce_ko(ko)


func _steps(ticks: int) -> void:
	for _tick: int in ticks:
		_tracker.step_tick()


func _hit(hit_id: int, attacker_id: int, victim_id: int, tenths: int, result: int) -> void:
	var hit: Protocol.HitEvent = Protocol.HitEvent.new()
	hit.valid = true
	hit.hit_id = hit_id
	hit.attacker_id = attacker_id
	hit.victim_id = victim_id
	hit.damage_tenths = tenths
	_tracker.on_hit(hit)
	var commit: Protocol.HitCommit = Protocol.HitCommit.new()
	commit.valid = true
	commit.hit_id = hit_id
	commit.result = result
	_tracker.on_commit(commit)


func _longest_line(blocks: PackedStringArray) -> String:
	var longest: String = ""
	for block: String in blocks:
		for line: String in block.split("\n"):
			if line.length() > longest.length():
				longest = line
	return longest

# --- Numeros ---


func test_number_formats() -> void:
	assert_eq(ReportText.percent(0.642), "64 %")
	assert_eq(ReportText.percent(0.8208, 1), "82.1 %")
	assert_eq(ReportText.percent(1.0), "100 %")
	assert_eq(ReportText.signed(1.3), "+1.30")
	assert_eq(ReportText.signed(-5.0), "-5.00")
	assert_eq(ReportText.signed(0.0), "0.00")
	assert_eq(ReportText.signed(-0.004), "0.00", "sin un '-0.00'")
	assert_eq(ReportText.number(4.125, 2), "4.13")
	assert_eq(ReportText.number(2.0, 0), "2")

# --- Texto ---


func test_without_a_match_every_page_says_so() -> void:
	for page: int in ReportText.PAGE_COUNT:
		assert_eq(ReportText.build_page(_tracker, page), PackedStringArray([ReportText.NO_DATA]))
	assert_eq(ReportText.build_page(null, 0), PackedStringArray([ReportText.NO_DATA]))
	assert_eq(ReportText.PAGE_TITLES.size(), ReportText.PAGE_COUNT)
	assert_eq(ReportText.PAGE_NOTES.size(), ReportText.PAGE_COUNT)


func test_actions_page_has_one_block_per_player_with_its_matrix() -> void:
	_play_match(2)
	var blocks: PackedStringArray = ReportText.build_page(_tracker, 0)
	assert_eq(blocks.size(), 2)
	assert_string_contains(blocks[0], "MAXIMILIANA0 (J1)")
	assert_string_contains(blocks[0], "acierto:")
	assert_string_contains(blocks[0], "a la larga:")
	assert_string_contains(blocks[0], "en 3 cambios:")
	var lines: PackedStringArray = blocks[0].split("\n")
	# Las seis filas de la matriz, una por accion, al final del bloque.
	for action: int in ActionStates.COUNT:
		var line: String = lines[lines.size() - ActionStates.COUNT + action]
		assert_true(line.begins_with(ActionStates.SHORT_NAMES[action]), line)
	# El jugador 0: quieto -> atacar dos veces y atacar -> quieto dos veces.
	assert_string_contains(blocks[0], "| 2")


func test_match_page_shows_state_odds_and_history() -> void:
	_play_match(2)
	var blocks: PackedStringArray = ReportText.build_page(_tracker, 1)
	assert_eq(blocks.size(), 2)
	var lines: PackedStringArray = blocks[0].split("\n")
	assert_string_contains(lines[0], "ESTADO ACTUAL")
	assert_string_contains(lines[0], "P(victoria)")
	# Jugador, vidas, probabilidad de sufrir el siguiente KO y de ganar.
	assert_eq(
		lines[1].split(" ", false),
		PackedStringArray(["Maximiliana0", "3", "40", "%", "82.1", "%"]),
	)
	assert_eq(
		lines[2].split(" ", false),
		PackedStringArray(["Maximiliana1", "2", "60", "%", "17.9", "%"]),
	)
	assert_string_contains(blocks[0], "KO decididos: 1")
	# De (3, 2) se alcanzan 4 * 3 - 1 = 11 estados; absorbentes (1..3, 0) y (0, 1..2).
	assert_string_contains(blocks[0], "estados desde aqui: 11  (5 absorbentes, 6 transitorios)")
	assert_string_contains(blocks[0], MatchChain.METHOD_FUNDAMENTAL)
	assert_string_contains(blocks[1], "(reparto)")
	assert_string_contains(blocks[1], "50.0 %")
	assert_string_contains(blocks[1], "3-2")
	assert_eq(blocks[1].split("\n").size(), 4, "titulo, cabecera, reparto y un KO")


func test_game_page_shows_the_matrix_and_its_solution() -> void:
	_play_match(2)
	var blocks: PackedStringArray = ReportText.build_page(_tracker, 2)
	assert_eq(blocks.size(), 2)
	assert_string_contains(blocks[0], "MATRIZ DE PAGOS")
	assert_string_contains(blocks[0], "+5.00 (1)", "atacar contra esperar, visto una vez")
	assert_string_contains(blocks[0], "-13.00 (1)", "atacar contra cubrirse, con su castigo")
	assert_string_contains(blocks[0], "*", "las casillas sin datos van marcadas")
	assert_string_contains(blocks[0], "DOMINADAS:")
	assert_string_contains(blocks[0], "PUNTO DE SILLA:")
	assert_string_contains(blocks[0], "MEZCLA OPTIMA")
	assert_string_contains(blocks[0], "VALOR DEL JUEGO:")
	assert_string_contains(blocks[1], "LO QUE JUGARON DE VERDAD")
	assert_string_contains(blocks[1], "MEJOR RESPUESTA")


func test_advice_page_lists_every_criterion_for_both_finalists() -> void:
	_play_match(2)
	var blocks: PackedStringArray = ReportText.build_page(_tracker, 3)
	assert_eq(blocks.size(), 2)
	for block: String in blocks:
		for word: String in [
			"Wald",
			"Maximax",
			"Hurwicz (alfa 0.5)",
			"Savage",
			"Laplace",
			"Maxima posibilidad",
			"Bayes",
			"VEIP",
			"venia de atacar",
			"arbol de decision",
			"utilidad con aversion",
			"utilidad con propension",
			"indiferencia:",
		]:
			assert_string_contains(block, word)
	assert_string_contains(blocks[0], "MAXIMILIAN DECIDE")


func test_every_line_fits_in_half_the_panel() -> void:
	_play_match(4)
	for page: int in ReportText.PAGE_COUNT:
		var blocks: PackedStringArray = ReportText.build_page(_tracker, page)
		assert_lte(blocks.size(), AnalysisPanel.MAX_BLOCKS, "pagina %d" % page)
		var longest: String = _longest_line(blocks)
		assert_lte(longest.length(), ReportText.MAX_LINE_CHARS, "pagina %d: '%s'" % [page, longest])


func test_a_match_with_a_single_player_explains_itself() -> void:
	_play_match(1)
	assert_string_contains(ReportText.build_page(_tracker, 1)[0], "un solo jugador")
	assert_string_contains(ReportText.build_page(_tracker, 2)[0], "dos jugadores")
	assert_string_contains(ReportText.build_page(_tracker, 3)[0], "dos jugadores")
	assert_eq(ReportText.build_page(_tracker, 0).size(), 1, "sus acciones si se siguen")

# --- Panel ---


func test_the_panel_starts_closed_and_does_nothing() -> void:
	assert_false(_panel.visible)
	assert_false(_panel.is_open())
	assert_false(_panel.is_processing())
	assert_eq(_panel.get_page(), AnalysisPanel.CLOSED)
	assert_eq(_panel.get_text(), "")
	assert_true(_panel.get_text_rects().is_empty())
	_play_match(2)
	await wait_physics_frames(10)
	assert_eq(_panel.refresh_count, 0, "cerrado no rehace ningun texto")


func test_the_key_goes_through_the_pages_and_then_closes() -> void:
	_play_match(2)
	for page: int in ReportText.PAGE_COUNT:
		_panel.advance()
		assert_true(_panel.is_open())
		assert_true(_panel.visible)
		assert_true(_panel.is_processing())
		assert_eq(_panel.get_page(), page)
		assert_string_contains(_panel.get_text(), ReportText.PAGE_TITLES[page])
	_panel.advance()
	assert_false(_panel.is_open())
	assert_false(_panel.visible)
	assert_false(_panel.is_processing())
	assert_eq(_panel.get_text(), "")
	_panel.advance()
	assert_eq(_panel.get_page(), 0, "y vuelta a empezar")


func test_the_open_panel_shows_what_the_tracker_has() -> void:
	_play_match(2)
	_panel.open_page(1)
	assert_string_contains(_panel.get_text(), "82.1 %")
	var before: int = _panel.refresh_count
	# Otro KO: al refrescar, el texto lo recoge.
	var ko: Protocol.KoEvent = Protocol.KoEvent.new()
	ko.valid = true
	ko.victim_id = 1
	ko.stocks_left = 1
	MatchState.host_announce_ko(ko)
	_panel.refresh()
	assert_eq(_panel.refresh_count, before + 1)
	assert_string_contains(_panel.get_text(), "96.3 %")
	_panel.open_page(99)
	assert_eq(_panel.get_page(), ReportText.PAGE_COUNT - 1)
	_panel.close()
	assert_false(_panel.is_open())


func test_the_open_panel_refreshes_by_itself_but_not_every_frame() -> void:
	_play_match(2)
	_panel.open_page(0)
	var before: int = _panel.refresh_count
	await wait_physics_frames(6)
	assert_lte(_panel.refresh_count - before, 2, "como mucho cada REFRESH_MS")


func test_four_players_fit_inside_the_box_on_every_page() -> void:
	_play_match(4)
	var screen: Rect2 = Rect2(Vector2.ZERO, _panel.get_viewport_rect().size)
	for page: int in ReportText.PAGE_COUNT:
		_panel.open_page(page)
		await wait_process_frames(2)
		var box: Rect2 = _panel.get_box_rect()
		assert_true(
			screen.encloses(box),
			"pagina %d: el recuadro %s se sale de %s" % [page, box, screen],
		)
		for rect: Rect2 in _panel.get_text_rects():
			assert_true(
				box.grow(1.0).encloses(rect),
				"pagina %d: el texto %s se sale del recuadro %s" % [page, rect, box],
			)


func test_the_panel_never_takes_mouse_or_focus() -> void:
	_panel.open_page(0)
	assert_eq(_panel.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(_panel.focus_mode, Control.FOCUS_NONE)
	for child: Node in _panel.find_children("*", "Control", true, false):
		var control: Control = child as Control
		assert_eq(control.mouse_filter, Control.MOUSE_FILTER_IGNORE, str(control.name))
	assert_eq(AnalysisPanel.get_mono_font(), AnalysisPanel.get_mono_font(), "una sola fuente")

# --- Pagina 5: el director de armas ---


## Una decision de verdad del director con las armas del juego y `count` jugadores.
func _director_decision(count: int, mode: int, slack_ms: int = 0) -> WeaponDirector.Decision:
	var floor_piece: Level.Piece = Level.Piece.new()
	floor_piece.rect = Rect2(-1000.0, 0.0, 2000.0, 100.0)
	var platform: Level.Piece = Level.Piece.new()
	platform.rect = Rect2(300.0, -200.0, 300.0, 30.0)
	var situation: DirectorSituation = DirectorSituation.new()
	situation.pieces = [floor_piece, platform]
	situation.blast_rect = Rect2(-1500.0, -1200.0, 3000.0, 2000.0)
	situation.slack_ms = slack_ms
	for index: int in count:
		situation.add_player(
			index,
			Vector2(-600.0 + 400.0 * index, -56.0),
			30.0 + 40.0 * index,
			3 - index % 2,
			0.5 - 0.15 * index,
			0.4,
			"Maximiliana%d" % index,
		)
		situation.predicted_actions[index] = ActionStates.Action.ATTACK
		situation.predicted_chances[index] = 0.62
	var params: WeaponDirector.Params = WeaponDirector.Params.new()
	params.mode = mode
	return WeaponDirector.decide(situation, ContentDB.get_weapons(), params)


func test_director_page_before_any_decision_explains_itself() -> void:
	_play_match(2)
	var blocks: PackedStringArray = ReportText.build_page(_tracker, 4)
	assert_eq(blocks.size(), 1)
	assert_string_contains(blocks[0], "AUN NO HA DECIDIDO")
	assert_string_contains(blocks[0], "anfitrion")


func test_director_page_shows_the_whole_decision() -> void:
	_play_match(2)
	_tracker.director_decision = _director_decision(2, WeaponDirector.Mode.BAYES, 4000)
	var blocks: PackedStringArray = ReportText.build_page(_tracker, 4)
	assert_eq(blocks.size(), 2)
	for word: String in [
		"modo Bayes",
		"a priori",
		"a posteriori",
		"MATRIZ DE PAGOS",
		"IG-CER",
		"DOM-LE",
	]:
		assert_string_contains(blocks[0], word)
	for word: String in [
		"Wald",
		"Maximax",
		"Hurwicz",
		"Savage",
		"Laplace",
		"Max. posibilidad",
		"Bayes",
		"PEIP",
		"VEIP",
		"equivalente cierto",
		"ARBOL DE DECISION",
		"TRAYECTORIA OPTIMA",
		"cuando ->",
	]:
		assert_string_contains(blocks[1], word)
	var longest: String = _longest_line(blocks)
	assert_lte(longest.length(), ReportText.MAX_LINE_CHARS, "'%s'" % longest)
	# La alternativa elegida va marcada en la matriz y cada criterio con su letra.
	assert_string_contains(blocks[0], "> ")


func test_director_page_fits_with_four_players_and_every_mode() -> void:
	_play_match(4)
	var screen: Rect2 = Rect2(Vector2.ZERO, _panel.get_viewport_rect().size)
	for mode: int in range(1, WeaponDirector.MODE_COUNT):
		_tracker.director_decision = _director_decision(4, mode, 4000)
		_panel.open_page(4)
		await wait_process_frames(2)
		var box: Rect2 = _panel.get_box_rect()
		assert_true(
			screen.encloses(box),
			"%s: el recuadro se sale" % WeaponDirector.MODE_NAMES[mode],
		)
		for rect: Rect2 in _panel.get_text_rects():
			assert_true(
				box.grow(1.0).encloses(rect),
				"%s: el texto %s se sale del recuadro %s"
				% [WeaponDirector.MODE_NAMES[mode], rect, box],
			)
		var longest: String = _longest_line(ReportText.build_page(_tracker, 4))
		assert_lte(longest.length(), ReportText.MAX_LINE_CHARS, "'%s'" % longest)
