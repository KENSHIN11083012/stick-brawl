extends GutTest
## La linea de cooldown del HUD (AbilityHudView): donde va dentro de un panel y cuanto se llena.
## Lo que ensena en una partida de verdad lo mira el escenario ability_dash.


func test_line_sits_on_the_bottom_edge_of_the_panel() -> void:
	var panel: Rect2 = Rect2(Vector2(300.0, 636.0), Hud.PANEL_SIZE)
	var line: Rect2 = AbilityHudView.get_bar_rect(panel)
	assert_true(panel.encloses(line), "la linea no se sale del panel")
	assert_almost_eq(line.end.y, panel.end.y, 0.001, "pegada al borde de abajo")
	assert_almost_eq(line.size.y, AbilityHudView.BAR_HEIGHT, 0.001)
	# Empieza donde acaba la barra de color del jugador y llega al borde derecho.
	assert_almost_eq(line.position.x, panel.position.x + Hud.BAR_WIDTH, 0.001)
	assert_almost_eq(line.end.x, panel.end.x, 0.001)


func test_line_fits_in_the_bottom_margin_of_the_panel() -> void:
	# Debajo de las cifras del % el panel deja Hud.ROW_TOP px libres: la linea cabe ahi.
	assert_true(AbilityHudView.BAR_HEIGHT <= Hud.ROW_TOP, "la linea pisaria las cifras")


func test_line_of_a_narrow_panel_never_has_negative_width() -> void:
	var narrow: Rect2 = Rect2(10.0, 20.0, 3.0, 70.0)
	var line: Rect2 = AbilityHudView.get_bar_rect(narrow)
	assert_true(line.size.x >= 0.0)
	assert_true(narrow.encloses(line) or line.size.x == 0.0)


func test_fill_grows_from_the_left_with_the_cooldown() -> void:
	var line: Rect2 = Rect2(100.0, 50.0, 200.0, AbilityHudView.BAR_HEIGHT)
	assert_eq(AbilityHudView.get_fill_rect(line, 0.0).size.x, 0.0, "recien usada: vacia")
	assert_eq(AbilityHudView.get_fill_rect(line, 0.5).size.x, 100.0)
	assert_eq(AbilityHudView.get_fill_rect(line, 1.0).size.x, 200.0, "lista: llena")
	for fraction: float in [0.0, 0.25, 0.5, 1.0]:
		var fill: Rect2 = AbilityHudView.get_fill_rect(line, fraction)
		assert_eq(fill.position, line.position, "siempre desde la izquierda")
		assert_eq(fill.size.y, line.size.y)


func test_fill_is_clamped_and_whole_pixels() -> void:
	var line: Rect2 = Rect2(0.0, 0.0, 207.0, AbilityHudView.BAR_HEIGHT)
	assert_eq(AbilityHudView.get_fill_rect(line, -0.4).size.x, 0.0)
	assert_eq(AbilityHudView.get_fill_rect(line, 7.0).size.x, 207.0)
	var part: float = AbilityHudView.get_fill_rect(line, 0.333).size.x
	assert_eq(part, roundf(part), "px enteros: no se repinta por decimales")


func test_view_without_hud_shows_nothing() -> void:
	var view: AbilityHudView = AbilityHudView.create(null, null)
	add_child_autofree(view)
	view.refresh()
	assert_eq(view.get_shown_count(), 0)
	assert_eq(view.get_shown_fraction(0), -1.0)
	assert_false(view.get_shown_rect(0).has_area())
