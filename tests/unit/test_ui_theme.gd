extends GutTest
## El tema comun de la interfaz (UiTheme) y sus piezas, sin pantalla: que es uno solo, que lo
## hereda lo que cuelga de la capa de la interfaz, que la entrada con el foco se distingue, que los
## textos contrastan, y los dos fondos de menu.

const MIN_CONTRAST: float = 4.5


func test_theme_is_one_instance_with_the_shared_font() -> void:
	var theme: Theme = UiTheme.get_theme()
	assert_not_null(theme)
	assert_eq(UiTheme.get_theme(), theme, "siempre la misma instancia")
	assert_eq(theme.default_font, UiTheme.get_title_font())
	assert_eq(theme.default_font_size, UiTheme.SIZE_TEXT)
	assert_eq(theme.get_font_size(&"font_size", &"Button"), UiTheme.SIZE_BUTTON)
	assert_eq(theme.get_font_size(&"font_size", UiTheme.TYPE_ROW), UiTheme.SIZE_ROW)
	assert_eq(theme.get_font_size(&"font_size", UiTheme.TYPE_VALUE), UiTheme.SIZE_ROW)


func test_variations_extend_label_button_and_panel() -> void:
	var theme: Theme = UiTheme.get_theme()
	for type: StringName in [
		UiTheme.TYPE_TITLE,
		UiTheme.TYPE_HEADING,
		UiTheme.TYPE_HINT,
		UiTheme.TYPE_NOTE,
		UiTheme.TYPE_VALUE,
		UiTheme.TYPE_KEY,
		UiTheme.TYPE_BACKDROP_TEXT,
		UiTheme.TYPE_DEBUG,
	]:
		assert_eq(theme.get_type_variation_base(type), &"Label", "%s es una etiqueta" % type)
		assert_true(theme.has_font_size(&"font_size", type), "%s tiene tamano" % type)
		assert_true(theme.has_color(&"font_color", type), "%s tiene color" % type)
	assert_eq(theme.get_type_variation_base(UiTheme.TYPE_ROW), &"Button")
	assert_eq(theme.get_type_variation_base(UiTheme.TYPE_PANEL_CLEAR), &"PanelContainer")
	assert_gt(theme.get_font_size(&"font_size", UiTheme.TYPE_TITLE), UiTheme.SIZE_HEADING)
	assert_lt(theme.get_font_size(&"font_size", UiTheme.TYPE_HINT), UiTheme.SIZE_TEXT)
	assert_eq(
		theme.get_font(&"font", UiTheme.TYPE_DEBUG),
		ThemeDB.fallback_font,
		"los datos de prueba no llevan la fuente de la interfaz",
	)


func test_make_helpers_return_centered_labels_with_their_variation() -> void:
	var title: Label = autofree(UiTheme.make_title("TITULO"))
	assert_eq(title.text, "TITULO")
	assert_eq(title.theme_type_variation, UiTheme.TYPE_TITLE)
	assert_eq(title.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER)
	var heading: Label = autofree(UiTheme.make_heading("a"))
	assert_eq(heading.theme_type_variation, UiTheme.TYPE_HEADING)
	var hint: Label = autofree(UiTheme.make_hint("b"))
	assert_eq(hint.theme_type_variation, UiTheme.TYPE_HINT)
	var plain: Label = autofree(UiTheme.make_label("c"))
	assert_eq(plain.theme_type_variation, &"")
	var big: Label = autofree(UiTheme.make_backdrop_text("pulsa"))
	assert_eq(big.theme_type_variation, UiTheme.TYPE_BACKDROP_TEXT)
	assert_true(big.uppercase)
	assert_eq(big.text, "pulsa", "el texto no cambia: solo se ve en mayusculas")
	assert_eq(big.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_attach_gives_the_theme_to_children_now_and_later() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child_autofree(layer)
	var early: Button = Button.new()
	layer.add_child(early)
	var own_theme: Theme = Theme.new()
	var own: Label = Label.new()
	own.theme = own_theme
	layer.add_child(own)
	UiTheme.attach(layer)
	UiTheme.attach(layer)
	var late: PanelContainer = PanelContainer.new()
	layer.add_child(late)
	var inner: Button = Button.new()
	late.add_child(inner)
	assert_eq(early.theme, UiTheme.get_theme(), "el que ya estaba")
	assert_eq(late.theme, UiTheme.get_theme(), "el que llega despues")
	assert_eq(own.theme, own_theme, "el que trae un tema propio lo conserva")
	assert_null(inner.theme, "los descendientes lo heredan, no lo llevan puesto")
	assert_eq(inner.get_theme_font(&"font"), UiTheme.get_title_font())
	assert_true(inner.get_theme_stylebox(&"normal") is UiButtonBox)
	var followers: int = 0
	for child: Node in layer.get_children():
		if child is UiHoverFocus:
			followers += 1
	assert_eq(followers, 1, "un solo UiHoverFocus aunque se llame dos veces")


func test_a_plain_control_outside_the_layer_keeps_the_engine_look() -> void:
	var button: Button = Button.new()
	add_child_autofree(button)
	assert_false(button.get_theme_stylebox(&"normal") is UiButtonBox)
	UiTheme.apply(button)
	assert_true(button.get_theme_stylebox(&"normal") is UiButtonBox)


func test_focused_button_differs_in_colour_size_and_marker() -> void:
	var theme: Theme = UiTheme.get_theme()
	var rect: Rect2 = Rect2(100.0, 100.0, 520.0, 84.0)
	for type: StringName in [&"Button", UiTheme.TYPE_ROW]:
		var normal: UiButtonBox = theme.get_stylebox(&"normal", type) as UiButtonBox
		var hover: UiButtonBox = theme.get_stylebox(&"hover", type) as UiButtonBox
		var focus: UiButtonBox = theme.get_stylebox(&"focus", type) as UiButtonBox
		var pressed: UiButtonBox = theme.get_stylebox(&"pressed", type) as UiButtonBox
		assert_not_null(normal)
		assert_not_null(focus)
		assert_ne(normal.fill, focus.fill, "%s: otro relleno" % type)
		assert_eq(hover.fill, focus.fill, "%s: el raton da el mismo relleno que el foco" % type)
		assert_eq(normal.get_painted_rect(rect), rect, "%s: normal, su rectangulo" % type)
		assert_true(focus.get_box(rect).encloses(rect))
		assert_gt(focus.get_box(rect).get_area(), rect.get_area() * 1.05, "%s: mas grande" % type)
		assert_true(pressed.get_box(rect).encloses(focus.get_box(rect)), "pulsado asoma por fuera")
		assert_eq(normal.get_marker_points(rect).size(), 0)
		var marker: PackedVector2Array = focus.get_marker_points(rect)
		assert_eq(marker.size(), 3, "%s: flecha" % type)
		assert_lt(marker[1].x, focus.get_box(rect).position.x, "la punta queda fuera de la caja")
		assert_almost_eq(marker[1].y, rect.get_center().y, 0.001)
		assert_true(focus.get_painted_rect(rect).encloses(focus.get_box(rect)))
		assert_lt(focus.get_painted_rect(rect).position.x, marker[0].x + 0.001)
		assert_eq(normal.get_minimum_size(), focus.get_minimum_size(), "no cambia el tamano minimo")


func test_text_contrasts_with_what_is_behind() -> void:
	var theme: Theme = UiTheme.get_theme()
	var backdrop: Color = MenuBackdrop.get_lightest_color()
	for color: Color in [
		UiTheme.COLOR_TITLE,
		UiTheme.COLOR_TEXT,
		UiTheme.COLOR_TEXT_DIM,
		UiTheme.COLOR_NOTE,
		UiTheme.COLOR_ACCENT,
	]:
		assert_gte(UiTheme.contrast(color, backdrop), MIN_CONTRAST, "%s sobre el fondo" % color)
		assert_gte(
			UiTheme.contrast(color, UiTheme.COLOR_PANEL, backdrop),
			MIN_CONTRAST,
			"%s sobre un recuadro" % color,
		)
	var states: Dictionary[StringName, StringName] = {
		&"normal": &"font_color",
		&"hover": &"font_hover_color",
		&"focus": &"font_focus_color",
		&"pressed": &"font_pressed_color",
		&"disabled": &"font_disabled_color",
	}
	for type: StringName in [&"Button", UiTheme.TYPE_ROW]:
		for state: StringName in states:
			var box: UiButtonBox = theme.get_stylebox(state, type) as UiButtonBox
			var text: Color = theme.get_color(states[state], type)
			var value: float = UiTheme.contrast(text, box.fill, backdrop)
			assert_gte(value, MIN_CONTRAST, "%s %s: %.2f" % [type, state, value])
	# El valor de una fila (amarillo) se lee sobre la fila normal, la elegida y la pulsada.
	for fill: Color in [UiTheme.COLOR_ROW, UiTheme.COLOR_ROW_FOCUS, UiTheme.COLOR_ROW_PRESSED]:
		assert_gte(UiTheme.contrast(UiTheme.COLOR_ACCENT, fill, backdrop), MIN_CONTRAST)
	var key_box: UiButtonBox = theme.get_stylebox(&"normal", UiTheme.TYPE_KEY) as UiButtonBox
	assert_gte(
		UiTheme.contrast(theme.get_color(&"font_color", UiTheme.TYPE_KEY), key_box.fill),
		MIN_CONTRAST,
	)
	assert_lt(
		UiTheme.contrast(UiTheme.COLOR_BACKDROP_TEXT, backdrop),
		2.0,
		"el rotulo de fondo es apagado a proposito",
	)


func test_bright_fills_reach_the_glow_and_dark_ones_do_not() -> void:
	# El glow empieza en 0.5 lineal en el canal mas fuerte (FxRig.GLOW_THRESHOLD).
	for bright: Color in [UiTheme.COLOR_FILL, UiTheme.COLOR_FILL_FOCUS, UiTheme.COLOR_TITLE]:
		assert_gt(bright.srgb_to_linear().r, FxRig.GLOW_THRESHOLD, "%s resplandece" % bright)
	for dark: Color in [UiTheme.COLOR_ROW, UiTheme.COLOR_PANEL, UiTheme.COLOR_FILL_DISABLED]:
		assert_lt(dark.srgb_to_linear().b, FxRig.GLOW_THRESHOLD, "%s no resplandece" % dark)
	var focus: float = UiTheme.COLOR_FILL_FOCUS.srgb_to_linear().r - FxRig.GLOW_THRESHOLD
	var normal: float = UiTheme.COLOR_FILL.srgb_to_linear().r - FxRig.GLOW_THRESHOLD
	assert_gt(focus, normal * 2.0, "el boton con foco resplandece bastante mas")


func test_over_mixes_in_linear_space() -> void:
	assert_eq(UiTheme.over(Color(1.0, 0.0, 0.0, 0.0), Color.BLUE), Color.BLUE)
	var opaque: Color = UiTheme.over(Color(0.2, 0.4, 0.6, 1.0), Color.WHITE)
	assert_almost_eq(opaque.r, 0.2, 0.001)
	assert_almost_eq(opaque.b, 0.6, 0.001)
	var half: Color = UiTheme.over(Color(1.0, 1.0, 1.0, 0.5), Color.BLACK)
	assert_almost_eq(half.r, Color(0.5, 0.5, 0.5).linear_to_srgb().r, 0.001, "0.5 lineal")
	assert_eq(half.a, 1.0)


func test_menu_backdrop_is_the_dark_level_vignette() -> void:
	var backdrop: MenuBackdrop = MenuBackdrop.new()
	add_child_autofree(backdrop)
	assert_eq(backdrop.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(MenuBackdrop.get_design(), MenuBackdrop.get_design(), "siempre el mismo")
	assert_eq(MenuBackdrop.get_design().checksum(), BackdropDesign.build(0).checksum())
	assert_lte(
		BackdropDesign.luminance(MenuBackdrop.get_lightest_color()),
		BackdropDesign.MAX_LUMINANCE,
	)


func test_menu_blur_dims_and_can_drop_the_blur() -> void:
	var blur: MenuBlur = MenuBlur.new()
	add_child_autofree(blur)
	assert_eq(blur.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(blur.color, MenuBlur.TINT)
	var shader_material: ShaderMaterial = blur.material as ShaderMaterial
	assert_not_null(shader_material, "con desenfoque lleva el shader")
	assert_eq(shader_material.shader, MenuBlur.get_shader())
	assert_true(MenuBlur.get_shader().code.contains("hint_screen_texture"))
	blur.blur_enabled = false
	assert_null(blur.material, "sin desenfoque es un rectangulo translucido")
	blur.blur_enabled = true
	assert_not_null(blur.material)
	# Hasta un blanco puro detras deja leer el texto claro de la interfaz.
	assert_gte(
		BackdropDesign.contrast_ratio(UiTheme.COLOR_TEXT, MenuBlur.dim(Color.WHITE)),
		MIN_CONTRAST,
	)


func test_hover_focus_only_wants_focusable_enabled_buttons() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	add_child_autofree(box)
	var button: Button = Button.new()
	var no_focus: Button = Button.new()
	no_focus.focus_mode = Control.FOCUS_NONE
	var disabled: Button = Button.new()
	disabled.disabled = true
	var hidden: Button = Button.new()
	hidden.visible = false
	var edit: LineEdit = LineEdit.new()
	for control: Control in [button, no_focus, disabled, hidden, edit]:
		box.add_child(control)
	assert_true(UiHoverFocus.wants_focus(button))
	assert_false(UiHoverFocus.wants_focus(no_focus), "los del lobby no admiten foco")
	assert_false(UiHoverFocus.wants_focus(disabled))
	assert_false(UiHoverFocus.wants_focus(hidden))
	assert_false(UiHoverFocus.wants_focus(edit), "un campo de texto se elige con un clic")
	assert_false(UiHoverFocus.wants_focus(null))
	button.grab_focus()
	assert_false(UiHoverFocus.wants_focus(button), "ya lo tiene")


func test_screens_use_the_theme_instead_of_their_own_styles() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child_autofree(layer)
	UiTheme.attach(layer)
	var menu: MainMenu = MainMenu.new()
	layer.add_child(menu)
	var play: Button = menu.find_child("Play", true, false) as Button
	var address: LineEdit = menu.find_child("Address", true, false) as LineEdit
	assert_false(play.has_theme_font_size_override(&"font_size"))
	assert_true(play.get_theme_stylebox(&"focus") is UiButtonBox)
	assert_eq(play.get_theme_font_size(&"font_size"), UiTheme.SIZE_BUTTON)
	assert_false(address.has_theme_font_size_override(&"font_size"))
	assert_eq(address.get_theme_font(&"font"), UiTheme.get_title_font())
	assert_true(menu.get_child(0) is MenuBackdrop, "el fondo del menu es la vineta")
	var options: Options = menu.get_options()
	var row: Button = options.find_child("Row_master_volume", true, false) as Button
	var back: Button = options.find_child("Row_back", true, false) as Button
	assert_eq(row.theme_type_variation, UiTheme.TYPE_ROW)
	assert_eq((row.get_node("Value") as Label).theme_type_variation, UiTheme.TYPE_VALUE)
	assert_eq(back.theme_type_variation, &"", "Volver es un boton normal")
	for child: Node in options.get_children():
		assert_false(child is ColorRect, "las opciones no traen fondo propio")
	var match_menu: MatchMenu = MatchMenu.new()
	layer.add_child(match_menu)
	assert_true(match_menu.get_node("Dim") is MenuBlur, "el fondo del menu de la partida desenfoca")
	var panel: PanelContainer = match_menu.find_child("Panel", true, false) as PanelContainer
	assert_false(panel.has_theme_stylebox_override(&"panel"))
	assert_eq(panel.theme_type_variation, UiTheme.TYPE_PANEL_CLEAR)
