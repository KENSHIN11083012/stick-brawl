extends GutTest
## Hud: las cuentas puras (color del %, textos, iconos de vidas, colocacion de los paneles) y el
## nodo siguiendo a MatchState y PlayerRegistry en partida local. Tambien ResultsOverlay y Crown.

const HOST: int = 1
## Lo que mide el lienzo de la interfaz tanto a 1280x720 como a 1920x1080: el juego estira un
## lienzo de 1920x1080 (stretch "canvas_items"), asi que las dos ventanas colocan igual.
const CANVAS: Vector2 = Vector2(1920.0, 1080.0)

var _hud: Hud = null
var _results: ResultsOverlay = null


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	MatchState.host_announce_crown(MatchState.NO_WINNER)
	_hud = Hud.new()
	add_child_autofree(_hud)
	_hud.size = CANVAS
	_results = ResultsOverlay.new()
	add_child_autofree(_results)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	MatchState.host_announce_crown(MatchState.NO_WINNER)
	PlayerRegistry.host_clear()

# --- Color del % ---


func test_percent_color_goes_from_white_to_deep_red() -> void:
	assert_eq(Hud.percent_color(0.0), Hud.PERCENT_COLORS[0], "0 %: blanco")
	assert_eq(Hud.percent_color(50.0), Hud.PERCENT_COLORS[1], "50 %: amarillo")
	assert_eq(Hud.percent_color(100.0), Hud.PERCENT_COLORS[2], "100 %: naranja")
	assert_eq(Hud.percent_color(150.0), Hud.PERCENT_COLORS[3], "150 %: rojo oscuro")
	assert_eq(Hud.percent_color(999.9), Hud.PERCENT_COLORS[3], "de ahi en adelante, igual")
	assert_eq(Hud.percent_color(-5.0), Hud.PERCENT_COLORS[0])


func test_percent_color_curve_is_what_the_names_say() -> void:
	var white: Color = Hud.percent_color(0.0)
	var yellow: Color = Hud.percent_color(50.0)
	var orange: Color = Hud.percent_color(100.0)
	var red: Color = Hud.percent_color(150.0)
	assert_gt(minf(white.r, minf(white.g, white.b)), 0.9, "blanco: los tres canales altos")
	assert_true(yellow.r > 0.9 and yellow.g > 0.75 and yellow.b < 0.4, "amarillo")
	assert_true(orange.r > 0.9 and orange.g > 0.4 and orange.g < 0.65 and orange.b < 0.3, "naranja")
	assert_true(red.r > 0.6 and red.g < 0.2 and red.b < 0.2, "rojo oscuro")


func test_percent_color_changes_smoothly_and_only_gets_redder() -> void:
	var mid: Color = Hud.percent_color(25.0)
	assert_almost_eq(mid.b, (Hud.PERCENT_COLORS[0].b + Hud.PERCENT_COLORS[1].b) * 0.5, 0.001)
	var previous: Color = Hud.percent_color(0.0)
	for step: int in range(1, 201):
		var color: Color = Hud.percent_color(float(step))
		assert_true(color.g <= previous.g + 0.0001, "el verde no vuelve a subir (%d %%)" % step)
		assert_true(color.b <= previous.b + 0.0001, "el azul no vuelve a subir (%d %%)" % step)
		assert_true(absf(color.g - previous.g) < 0.02, "sin saltos (%d %%)" % step)
		previous = color

# --- Textos ---


func test_format_percent_keeps_one_decimal() -> void:
	assert_eq(Hud.format_percent(0), "0.0%")
	assert_eq(Hud.format_percent(5), "0.5%")
	assert_eq(Hud.format_percent(250), "25.0%")
	assert_eq(Hud.format_percent(375), "37.5%")
	assert_eq(Hud.format_percent(9999), "999.9%")
	assert_eq(Hud.format_percent(-3), "0.0%")


func test_format_clock_rounds_seconds_up() -> void:
	assert_eq(Hud.format_clock(300000), "5:00")
	assert_eq(Hud.format_clock(299999), "5:00")
	assert_eq(Hud.format_clock(299000), "4:59")
	assert_eq(Hud.format_clock(61000), "1:01")
	assert_eq(Hud.format_clock(10000), "0:10")
	assert_eq(Hud.format_clock(1), "0:01")
	assert_eq(Hud.format_clock(0), "0:00", "solo marca 0:00 cuando se acabo")
	assert_eq(Hud.format_clock(-1), "", "sin limite no hay reloj")


func test_clock_warns_and_blinks_in_the_last_ten_seconds() -> void:
	assert_false(Hud.is_clock_warning(10001))
	assert_true(Hud.is_clock_warning(10000))
	assert_true(Hud.is_clock_warning(0))
	assert_false(Hud.is_clock_warning(-1))
	assert_eq(Hud.clock_alpha(20000, true, 250), 1.0, "con tiempo de sobra no parpadea")
	assert_eq(Hud.clock_alpha(5000, true, 0), 1.0)
	assert_eq(Hud.clock_alpha(5000, true, 250), Hud.TIMER_DIM_ALPHA, "media vuelta apagado")
	assert_eq(Hud.clock_alpha(5000, true, 500), 1.0)
	assert_eq(Hud.clock_alpha(5000, false, 250), 1.0, "con el reloj parado no parpadea")
	assert_eq(Hud.clock_alpha(0, true, 250), 1.0, "en 0:00 se queda fijo")


func test_stock_icons_one_per_starting_stock_lost_ones_last() -> void:
	assert_eq(Hud.stock_icons(3, 3), PackedByteArray([1, 1, 1]))
	assert_eq(Hud.stock_icons(2, 3), PackedByteArray([1, 1, 0]))
	assert_eq(Hud.stock_icons(0, 3), PackedByteArray([0, 0, 0]))
	assert_eq(Hud.stock_icons(1, 1), PackedByteArray([1]))
	assert_eq(Hud.stock_icons(5, 5).size(), Hud.MAX_STOCK_ICONS)
	assert_eq(
		Hud.stock_icons(7, 3),
		PackedByteArray([1, 1, 1]),
		"nunca mas iconos que vidas iniciales",
	)
	assert_eq(Hud.stock_text(2, 3), "", "con iconos no hay numero")


func test_many_stocks_are_written_not_drawn() -> void:
	assert_eq(Hud.stock_icons(12, 99), PackedByteArray())
	assert_eq(Hud.stock_text(12, 99), "x12")
	assert_eq(Hud.stock_text(0, 6), "x0")


func test_panel_text() -> void:
	assert_eq(Hud.panel_text("Ana", 2, 3, 250, false), "Ana | 2/3 | 25.0%")
	assert_eq(Hud.panel_text("Jugador 2", 0, 3, 1200, true), "Jugador 2 | 0/3 | ELIMINADO")

# --- Colocacion ---


func test_panels_are_centred_at_the_bottom_and_do_not_overlap() -> void:
	for count: int in [1, 2, 3, 4]:
		var rects: Array[Rect2] = Hud.layout_panels(count, CANVAS)
		assert_eq(rects.size(), count)
		var screen: Rect2 = Rect2(Vector2.ZERO, CANVAS)
		for index: int in count:
			assert_true(
				screen.encloses(rects[index]),
				"%d jugadores: el panel %d cabe" % [count, index],
			)
			assert_eq(rects[index].size, Hud.PANEL_SIZE, "a 1920 de ancho nadie se estrecha")
			assert_almost_eq(
				rects[index].end.y,
				CANVAS.y - Hud.BOTTOM_MARGIN,
				0.01,
				"pegados abajo",
			)
			if index > 0:
				assert_almost_eq(
					rects[index].position.x - rects[index - 1].end.x,
					Hud.PANEL_GAP,
					0.01,
					"separados",
				)
		var left: float = rects[0].position.x
		var right: float = CANVAS.x - rects[count - 1].end.x
		assert_almost_eq(left, right, 0.01, "%d jugadores: centrados" % count)


func test_panels_fit_other_screens_too() -> void:
	# Mas alto que ancho (sin ventana el lienzo es 1920x1920), 4:3 y un lienzo estrecho de prueba.
	for size: Vector2 in [Vector2(1920.0, 1920.0), Vector2(1920.0, 1440.0), Vector2(1000.0, 700.0)]:
		var rects: Array[Rect2] = Hud.layout_panels(4, size)
		var screen: Rect2 = Rect2(Vector2.ZERO, size)
		for index: int in rects.size():
			assert_true(screen.encloses(rects[index]), "%s: el panel %d cabe" % [size, index])
			if index > 0:
				assert_gt(rects[index].position.x, rects[index - 1].end.x, "%s: no se pisan" % size)
	assert_eq(Hud.layout_panels(0, CANVAS).size(), 0)

# --- El nodo ---


func test_hud_shows_only_while_the_round_is_on_screen() -> void:
	_start_round(2, 3)
	assert_false(_hud.visible, "cargando no se ve")
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, 0, NetManager.now_ms() + 60000)
	assert_true(_hud.visible)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, NetManager.now_ms())
	assert_true(_hud.visible)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, 0, 1)
	assert_true(_hud.visible)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, 1)
	assert_false(_hud.visible, "en el fin de partida se ve el resultado")
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_false(_hud.visible)
	assert_eq(_hud.get_panel_ids().size(), 0, "en el lobby no hay paneles")


func test_one_panel_per_player_in_the_round_in_player_order() -> void:
	_start_round(3, 3)
	assert_eq(_hud.get_panel_ids(), PackedInt32Array([0, 1, 2]))
	assert_eq(_hud.get_player_text(0), "Jugador 1 | 3/3 | 0.0%")
	assert_eq(_hud.get_player_text(2), "Jugador 3 | 3/3 | 0.0%")
	assert_eq(_hud.get_player_text(3), "", "el 3 no juega")
	var rects: Array[Rect2] = _hud.get_panel_rects()
	assert_eq(rects.size(), 3)
	assert_lt(rects[0].position.x, rects[1].position.x)
	assert_lt(rects[1].position.x, rects[2].position.x)
	assert_eq(rects, Hud.layout_panels(3, CANVAS), "donde dice la cuenta")


func test_panel_follows_percent_stocks_and_name_at_once() -> void:
	_start_round(2, 3)
	MatchState.host_set_percent(1, 37.5)
	assert_eq(_hud.get_player_text(1), "Jugador 2 | 3/3 | 37.5%")
	assert_eq(_hud.get_percent_color(1), Hud.percent_color(37.5))
	_ko(1, 2)
	assert_eq(_hud.get_player_text(1), "Jugador 2 | 2/3 | 37.5%")
	assert_eq(_hud.get_stock_icons(1), PackedByteArray([1, 1, 0]))
	PlayerRegistry.host_set_name(1, "Ana")
	assert_eq(_hud.get_player_text(1), "Ana | 2/3 | 37.5%")
	assert_eq(_hud.get_player_text(0), "Jugador 1 | 3/3 | 0.0%", "el otro no cambia")


func test_percent_pops_when_it_changes_and_settles_back() -> void:
	_start_round(2, 3)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, NetManager.now_ms())
	assert_eq(_hud.get_percent_scale(0), 1.0)
	MatchState.host_set_percent(0, 13.0)
	assert_eq(_hud.get_pop_count(), 1)
	assert_almost_eq(_hud.get_percent_scale(0), Hud.POP_SCALE, 0.001)
	assert_eq(_hud.get_percent_scale(1), 1.0, "solo salta el que cambia")
	_hud._process(Hud.POP_SECONDS * 0.5)
	assert_between(_hud.get_percent_scale(0), 1.01, Hud.POP_SCALE - 0.01, "va bajando")
	_hud._process(Hud.POP_SECONDS)
	assert_eq(_hud.get_percent_scale(0), 1.0)


func test_eliminated_player_keeps_a_dimmed_panel() -> void:
	_start_round(2, 1)
	_ko(0, 0)
	assert_eq(_hud.get_player_text(0), "Jugador 1 | 0/1 | ELIMINADO")
	assert_true(_hud.is_panel_dimmed(0))
	assert_false(_hud.is_panel_dimmed(1))
	assert_eq(_hud.get_stock_icons(0), PackedByteArray([0]))


func test_player_who_leaves_loses_the_panel() -> void:
	_start_round(3, 3)
	PlayerRegistry.host_remove_player(1)
	assert_eq(_hud.get_panel_ids(), PackedInt32Array([0, 2]))
	assert_eq(_hud.get_panel_rects(), Hud.layout_panels(2, CANVAS), "los que quedan se recolocan")


func test_big_digits_fit_in_the_panel() -> void:
	_start_round(4, 3)
	for player_id: int in 4:
		var measure: Vector2 = _hud.measure_percent(player_id, "999.9%")
		assert_gt(measure.x, 0.0)
		assert_lte(measure.x, measure.y, "999.9 %% cabe en el panel del jugador %d" % player_id)


func test_long_names_are_written_smaller_to_fit() -> void:
	assert_eq(Hud.fit_font_size("Ana", 200.0), Hud.NAME_SIZE)
	var long_size: int = Hud.fit_font_size("WWWWWWWWWWWWWWWW", 200.0)
	assert_between(long_size, Hud.MIN_NAME_SIZE, Hud.NAME_SIZE - 1, "16 letras anchas: mas pequeno")
	assert_eq(Hud.fit_font_size("WWWWWWWWWWWWWWWW", 20.0), Hud.MIN_NAME_SIZE, "nunca ilegible")
	assert_eq(Hud.fit_font_size("", 0.0), Hud.NAME_SIZE)


func test_panels_are_small() -> void:
	# Erick pidio un HUD claramente mas pequeno y discreto (2026-10-08): que no vuelva a crecer.
	assert_lte(Hud.PANEL_SIZE.x, 220.0)
	assert_lte(Hud.PANEL_SIZE.y, 72.0)
	assert_between(Hud.PERCENT_SIZE, 40, 48, "las cifras se siguen leyendo")
	var rects: Array[Rect2] = Hud.layout_panels(4, CANVAS)
	assert_lt(
		rects[3].end.x - rects[0].position.x,
		CANVAS.x * 0.5,
		"4 paneles: menos de media pantalla",
	)


func test_sixteen_character_names_fit_without_clipping() -> void:
	_start_round(4, 3)
	for text: String in ["ABCDEFGHIJKLMNOP", "WWWWWWWWWWWWWWWW", "Jugador 4"]:
		PlayerRegistry.host_set_name(3, text)
		var measure: Vector2 = _hud.measure_name(3)
		assert_gt(measure.x, 0.0)
		assert_lte(measure.x, measure.y, "'%s' cabe en su sitio" % text)


func test_timer_shows_the_time_left_and_hides_without_limit() -> void:
	_start_round(2, 3)
	# Una sola lectura del reloj: la hora de inicio tiene que ser la misma en las tres cosas.
	var start_ms: int = NetManager.now_ms() + 60000
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, 0, start_ms)
	assert_eq(_hud.get_timer_text(), "5:00")
	var state: Protocol.MatchStocks = _make_state(2, 3, 300)
	state.clock_stop_ms = start_ms + 300000
	MatchState.host_announce_stocks(state)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, start_ms, 0)
	assert_eq(_hud.get_timer_text(), "0:00", "parado al agotarse")
	MatchState.host_announce_stocks(_make_state(2, 3, 0))
	assert_eq(_hud.get_timer_text(), "", "sin limite no hay reloj")


func test_timer_goes_at_the_top_centre_and_can_be_moved_down() -> void:
	_start_round(2, 3)
	var rect: Rect2 = _hud.get_timer_rect()
	assert_almost_eq(rect.get_center().x, CANVAS.x * 0.5, 0.5)
	assert_almost_eq(rect.position.y, Hud.DEFAULT_TOP, 0.5)
	_hud.set_top(300.0)
	assert_almost_eq(_hud.get_timer_rect().position.y, 300.0, 0.5)
	for panel: Rect2 in _hud.get_panel_rects():
		assert_false(panel.intersects(_hud.get_timer_rect()), "el reloj no pisa los paneles")

# --- Resultado ---


func test_results_show_the_winner_in_its_colour_with_a_crown() -> void:
	_start_round(2, 3)
	PlayerRegistry.host_set_name(1, "Ana")
	assert_false(_results.visible)
	assert_eq(_results.get_text(), "")
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, 1)
	assert_true(_results.visible)
	assert_eq(_results.get_text(), "GANADOR | Ana")
	assert_true(_results.is_crown_shown())
	assert_eq(_results.get_name_color(), StickmanView.boost(PlayerRegistry.get_color(1)))
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_false(_results.visible)


func test_results_say_draw_when_the_rules_gave_no_winner() -> void:
	_start_round(2, 3)
	var state: Protocol.MatchStocks = _make_state(2, 3, 300)
	state.clock_stop_ms = 123456
	MatchState.host_announce_stocks(state)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, MatchState.NO_WINNER)
	assert_eq(_results.get_text(), "EMPATE")
	assert_false(_results.is_crown_shown())


func test_results_of_a_match_closed_by_hand() -> void:
	_start_round(2, 3)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, MatchState.NO_WINNER)
	assert_eq(_results.get_text(), "FIN DE LA PARTIDA", "nadie la decidio: no es un empate")
	assert_false(_results.is_crown_shown())


func test_results_have_no_odds_line_unless_someone_gives_it() -> void:
	_start_round(2, 3)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, 1)
	assert_eq(_results.get_odds_text(), "")
	assert_eq(_results.get_text_rects().size(), 3, "corona, titulo y nombre")


func test_results_show_the_odds_line_under_the_winner() -> void:
	_start_round(2, 3)
	PlayerRegistry.host_set_name(1, "Ana")
	_results.odds_source = func() -> String:
		return "antes del ultimo KO:  Ana 82 %"
	assert_eq(_results.get_odds_text(), "", "fuera de la pantalla de resultados no hay linea")
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, 1)
	assert_eq(_results.get_odds_text(), "antes del ultimo KO:  Ana 82 %")
	assert_eq(_results.get_text(), "GANADOR | Ana", "el texto principal no cambia")
	assert_eq(_results.get_text_rects().size(), 4, "la linea cuenta como texto que debe caber")
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_eq(_results.get_odds_text(), "")


func test_results_show_no_odds_line_without_a_winner_or_without_text() -> void:
	_start_round(2, 3)
	_results.odds_source = func() -> String:
		return "antes del ultimo KO:  Ana 82 %"
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, MatchState.NO_WINNER)
	assert_eq(_results.get_odds_text(), "", "sin ganador no se dice nada")
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_start_round(2, 3)
	_results.odds_source = func() -> String:
		return ""
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, 0, 0, 1)
	assert_eq(_results.get_odds_text(), "", "una linea vacia no se ensena")
	assert_eq(_results.get_text_rects().size(), 3)

# --- Corona ---


func test_crown_shape_is_three_points_over_a_flat_base() -> void:
	var points: PackedVector2Array = Crown.make_points(Vector2(20.0, 12.0))
	assert_eq(points.size(), 7)
	var peaks: int = 0
	for point: Vector2 in points:
		assert_between(point.x, -10.0, 10.0, "dentro de su ancho")
		assert_between(point.y, -12.0, 0.0, "hacia arriba desde la base")
		if is_equal_approx(point.y, -12.0):
			peaks += 1
	assert_eq(peaks, 3, "tres puntas")
	assert_eq(points[0], Vector2(-10.0, 0.0))
	assert_eq(points[6], Vector2(10.0, 0.0))


func test_crown_sits_above_the_head_and_follows_its_tilt() -> void:
	var config: StickmanConfig = SpawnManager.CONFIG
	var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(config, Vector2(100.0, 200.0))
	var at: int = Segment.Id.HEAD * 3
	var head: Vector2 = Vector2(pose[at], pose[at + 1])
	var lift: float = Crown.get_lift(config)
	assert_gt(lift, config.radii[Segment.Id.HEAD] * 0.9, "por encima de la cabeza dibujada")
	assert_eq(Crown.get_anchor(pose, lift), head + Vector2(0.0, -lift))
	pose[at + 2] = PI * 0.5
	assert_almost_eq(
		Crown.get_anchor(pose, lift).x,
		head.x + lift,
		0.001,
		"cabeza tumbada: al lado",
	)
	assert_almost_eq(Crown.get_anchor(pose, lift).y, head.y, 0.001)
	assert_eq(Crown.get_anchor(PackedFloat32Array(), lift), Vector2.ZERO)


func test_crown_node_is_put_on_and_taken_off_a_player() -> void:
	var config: StickmanConfig = SpawnManager.CONFIG
	var other: StickmanPuppet = StickmanPuppet.create(config, 0, Vector2(50.0, 80.0), Color.RED)
	add_child_autofree(other)
	assert_null(Crown.find(other))
	var crown: Crown = Crown.apply_to(other, true, config)
	assert_not_null(crown)
	assert_eq(Crown.find(other), crown)
	assert_eq(Crown.apply_to(other, true, config), crown, "ponerla dos veces no crea otra")
	assert_eq(crown.global_position, Crown.get_anchor(other.get_pose(), Crown.get_lift(config)))
	var moved: PackedFloat32Array = StickmanPuppet.make_standing_pose(config, Vector2(400.0, -30.0))
	other.set_pose(moved)
	crown.follow()
	assert_eq(
		crown.global_position,
		Crown.get_anchor(moved, Crown.get_lift(config)),
		"sigue a la pose",
	)
	assert_null(Crown.apply_to(other, false, config))
	assert_null(Crown.find(other))


func test_crown_stays_on_the_drawn_head_during_a_hit_stop() -> void:
	var config: StickmanConfig = SpawnManager.CONFIG
	var other: StickmanPuppet = StickmanPuppet.create(config, 0, Vector2(50.0, 80.0), Color.RED)
	add_child_autofree(other)
	var crown: Crown = Crown.apply_to(other, true, config)
	var held: PackedFloat32Array = other.get_pose()
	# La vista se queda clavada (pausa de golpe) y la pose real sigue: la corona va con lo que se ve.
	HitFeel.get_view(other).hold_for(0.1)
	other.set_pose(StickmanPuppet.make_standing_pose(config, Vector2(300.0, 80.0)))
	crown.follow()
	assert_eq(crown.global_position, Crown.get_anchor(held, Crown.get_lift(config)))


func test_crown_icon_is_a_control_of_the_asked_width() -> void:
	var icon: Control = Crown.make_icon(150.0)
	add_child_autofree(icon)
	assert_eq(icon.custom_minimum_size.x, 150.0)
	assert_not_null(Crown.find(icon))

# --- Utilidades ---


func _start_round(players: int, stocks: int) -> void:
	for index: int in players:
		PlayerRegistry.host_add_player(HOST, index, index)
	MatchState.host_announce(MatchState.Phase.LOADING, 1, 0)
	MatchState.host_announce_stocks(_make_state(players, stocks, 300))


func _make_state(players: int, stocks: int, time_limit_s: int) -> Protocol.MatchStocks:
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.stocks_per_player = stocks
	state.time_limit_s = time_limit_s
	for player_id: int in players:
		state.in_match_mask |= 1 << player_id
		state.stocks[player_id] = (
			MatchState.get_stocks(player_id)
			if MatchState.is_in_match(player_id)
			else stocks
		)
	return state


func _ko(victim_id: int, stocks_left: int) -> void:
	var ko: Protocol.KoEvent = Protocol.KoEvent.new()
	ko.valid = true
	ko.victim_id = victim_id
	ko.stocks_left = stocks_left
	MatchState.host_announce_ko(ko)
