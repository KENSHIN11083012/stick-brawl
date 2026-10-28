extends GutTest
## Acabado visual que se puede comprobar sin pantalla: la cuenta atras (que texto toca, su
## animacion y su fuente), como se construye la figura de un stickman, el entorno del glow y los
## colores del nivel.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_01.tscn")

# --- Cuenta atras ---


func test_countdown_text_follows_the_time_left() -> void:
	assert_eq(CountdownOverlay.countdown_text(3000), "3")
	assert_eq(CountdownOverlay.countdown_text(2001), "3")
	assert_eq(CountdownOverlay.countdown_text(2000), "2")
	assert_eq(CountdownOverlay.countdown_text(1001), "2")
	assert_eq(CountdownOverlay.countdown_text(1000), "1")
	assert_eq(CountdownOverlay.countdown_text(1), "1")
	assert_eq(CountdownOverlay.countdown_text(0), "", "a la hora de inicio ya no hay numero")
	assert_eq(CountdownOverlay.countdown_text(-50), "")
	assert_eq(CountdownOverlay.countdown_text(3001), "", "antes de los 3 s tampoco")
	assert_eq(RoundFlow.COUNTDOWN_MS, CountdownOverlay.COUNT_FROM * 1000)


func test_countdown_progress_restarts_every_second() -> void:
	assert_almost_eq(CountdownOverlay.countdown_progress(3000), 0.0, 0.0001)
	assert_almost_eq(CountdownOverlay.countdown_progress(2500), 0.5, 0.0001)
	assert_almost_eq(CountdownOverlay.countdown_progress(2001), 0.999, 0.0001)
	assert_almost_eq(CountdownOverlay.countdown_progress(2000), 0.0, 0.0001)
	assert_almost_eq(CountdownOverlay.countdown_progress(250), 0.75, 0.0001)
	assert_almost_eq(CountdownOverlay.countdown_progress(0), 0.0, 0.0001)


func test_text_pops_in_and_fades_out() -> void:
	assert_almost_eq(CountdownOverlay.pop_scale(0.0), CountdownOverlay.POP_SCALE, 0.0001)
	assert_almost_eq(CountdownOverlay.pop_scale(CountdownOverlay.POP_FRACTION), 1.0, 0.0001)
	assert_almost_eq(CountdownOverlay.pop_scale(1.0), 1.0, 0.0001)
	var previous: float = CountdownOverlay.pop_scale(0.0)
	for step: int in range(1, 21):
		var scale: float = CountdownOverlay.pop_scale(step / 20.0)
		assert_lte(scale, previous + 0.0001, "la escala nunca vuelve a crecer")
		previous = scale
	assert_almost_eq(CountdownOverlay.pop_alpha(0.0), 1.0, 0.0001)
	assert_almost_eq(CountdownOverlay.pop_alpha(1.0 - CountdownOverlay.FADE_FRACTION), 1.0, 0.0001)
	assert_almost_eq(CountdownOverlay.pop_alpha(1.0), 0.0, 0.0001)
	assert_between(CountdownOverlay.pop_alpha(0.9), 0.01, 0.99)


func test_overlay_ignores_mouse_and_focus_and_shows_banners() -> void:
	var overlay: CountdownOverlay = CountdownOverlay.new()
	add_child_autofree(overlay)
	assert_eq(overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(overlay.focus_mode, Control.FOCUS_NONE)
	assert_eq(overlay.get_shown_text(), "")
	assert_false(overlay.get_text_rect().has_area())
	# De la cuenta atras a jugar: el aviso de salida, durante GO_SECONDS.
	overlay._on_phase_changed(MatchState.Phase.PLAYING, MatchState.Phase.COUNTDOWN)
	overlay._process(0.1)
	assert_eq(overlay.get_shown_text(), CountdownOverlay.TEXT_GO)
	assert_true(overlay.get_text_rect().has_area())
	overlay._process(CountdownOverlay.GO_SECONDS)
	assert_eq(overlay.get_shown_text(), "")
	# Fin de ronda.
	overlay._on_phase_changed(MatchState.Phase.ROUND_END, MatchState.Phase.PLAYING)
	overlay._process(0.5)
	assert_eq(overlay.get_shown_text(), CountdownOverlay.TEXT_ROUND_END)
	# Volver al lobby lo quita aunque no haya acabado.
	overlay._on_phase_changed(MatchState.Phase.LOBBY, MatchState.Phase.ROUND_END)
	overlay._process(0.01)
	assert_eq(overlay.get_shown_text(), "")
	assert_eq(" ".join(overlay.get_history()), "%s FIN DE RONDA" % CountdownOverlay.TEXT_GO)
	# Entrar a jugar sin venir de la cuenta atras (un cliente que llega tarde) no avisa.
	overlay._on_phase_changed(MatchState.Phase.PLAYING, MatchState.Phase.LOBBY)
	overlay._process(0.1)
	assert_eq(overlay.get_shown_text(), "")
	assert_eq(CountdownOverlay.TEXT_GO.length(), 4)
	assert_eq(CountdownOverlay.TEXT_GO.unicode_at(0), 0xA1, "empieza con el signo de apertura")

# --- Stickman ---


func test_view_is_five_thin_lines_and_a_small_head_without_details() -> void:
	var view: StickmanView = StickmanView.new()
	add_child_autofree(view)
	view.setup(CONFIG, Color(0.3, 0.6, 1.0))
	assert_eq(view.get_child_count(), LimbPath.COUNT + 1, "torso, 4 miembros y la cabeza")
	for limb: int in LimbPath.COUNT:
		var line: Line2D = view.get_node_or_null(NodePath(String(LimbPath.NAMES[limb]))) as Line2D
		assert_not_null(line)
		assert_eq(line.get_child_count(), 0, "sin contorno, ojo ni otros detalles")
		assert_almost_eq(line.width, CONFIG.line_width, 0.001, "todos con el grosor de los datos")
		assert_eq(line.begin_cap_mode, Line2D.LINE_CAP_ROUND)
		assert_eq(line.end_cap_mode, Line2D.LINE_CAP_ROUND)
		assert_eq(line.joint_mode, Line2D.LINE_JOINT_ROUND)
		assert_true(line.antialiased)
	var arm: Line2D = view.get_node("ArmNear") as Line2D
	var head: Polygon2D = view.get_node("Head") as Polygon2D
	assert_eq(head.get_child_count(), 0)
	var radius: float = head.polygon[0].length()
	assert_lte(radius, CONFIG.radii[Segment.Id.HEAD], "cabeza mas pequena que la que choca")
	assert_almost_eq(radius, CONFIG.head_draw_radius, 0.001)
	# Plano: ni el lado lejano se oscurece.
	var far_arm: Line2D = view.get_node("ArmFar") as Line2D
	assert_lt(BackdropDesign.contrast_ratio(arm.default_color, far_arm.default_color), 1.05)
	assert_lte(CONFIG.far_side_darken, 0.1)


func test_player_colors_are_drawn_vivid_without_changing_hue() -> void:
	for color: Color in PlayerRegistry.COLORS:
		var drawn: Color = StickmanView.boost(color)
		var strongest: float = maxf(maxf(drawn.r, drawn.g), drawn.b)
		assert_almost_eq(strongest, StickmanView.COLOR_PEAK, 0.0001, "su canal mas fuerte, a tope")
		assert_almost_eq(drawn.h, color.h, 0.002, "mismo tono")
		assert_almost_eq(drawn.s, color.s, 0.002, "misma saturacion")
		assert_lte(strongest, 1.0, "sin pasarse de 1.0: no se recorta ni se aclara")
		# Lo bastante claro para resplandecer.
		assert_gt(Color(strongest, 0.0, 0.0).srgb_to_linear().r, FxRig.GLOW_THRESHOLD)
	assert_eq(StickmanView.boost(Color(0.0, 0.0, 0.0)), Color(0.0, 0.0, 0.0), "el negro no rompe")


func test_set_pose_moves_the_head_and_every_line() -> void:
	var view: StickmanView = StickmanView.new()
	add_child_autofree(view)
	view.setup(CONFIG, Color.WHITE)
	var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(CONFIG, Vector2(300.0, -80.0))
	pose[Segment.Id.SHIN_FAR * 3 + 2] = 0.7
	view.set_pose(pose)
	view._process(0.0)
	var head: Node2D = view.get_node("Head") as Node2D
	assert_almost_eq(head.position, LimbPath.head_center(pose), Vector2(0.001, 0.001))
	for limb: int in LimbPath.COUNT:
		var line: Line2D = view.get_node(NodePath(String(LimbPath.NAMES[limb]))) as Line2D
		assert_eq(line.points, LimbPath.get_line(pose, CONFIG, limb), LimbPath.NAMES[limb])
	# Una pose de otro tamano no se aplica.
	view.set_pose(PackedFloat32Array([1.0, 2.0, 3.0]))
	view._process(0.0)
	assert_almost_eq(head.position.x, pose[0], 0.001)

# --- FxRig ---


func test_environment_glows_softly_on_bright_things_only() -> void:
	var environment: Environment = FxRig.make_environment()
	assert_eq(environment.background_mode, Environment.BG_CANVAS)
	assert_eq(environment.background_canvas_max_layer, FxRig.GLOW_MAX_LAYER)
	assert_gte(FxRig.GLOW_MAX_LAYER, FxRig.OVERLAY_LAYER, "la cuenta atras entra en el glow")
	assert_true(environment.glow_enabled)
	assert_almost_eq(environment.glow_hdr_threshold, FxRig.GLOW_THRESHOLD, 0.0001)
	assert_almost_eq(environment.glow_bloom, 0.0, 0.0001, "lo oscuro no resplandece nada")
	assert_lte(environment.glow_intensity, 1.0, "suave")
	assert_eq(environment.tonemap_mode, Environment.TONE_MAPPER_LINEAR)
	assert_lt(Backdrop.LAYER_INDEX, 0)
	# El fondo, en su punto mas claro, queda muy por debajo del umbral.
	for level_id: int in BackdropDesign.DESIGN_COUNT:
		var brightest: Color = BackdropDesign.build(level_id).center_color
		var strongest: float = maxf(maxf(brightest.r, brightest.g), brightest.b)
		assert_lt(Color(strongest, 0.0, 0.0).srgb_to_linear().r, FxRig.GLOW_THRESHOLD * 0.25)
	# El texto de la cuenta atras, por encima.
	var text: Color = CountdownOverlay.COLOR_TEXT
	assert_gt(Color(text.g, 0.0, 0.0).srgb_to_linear().r, FxRig.GLOW_THRESHOLD)


func test_fonts_ship_with_the_game() -> void:
	var font: Font = UiTheme.get_title_font()
	assert_not_null(font)
	assert_eq(UiTheme.get_title_font(), font, "siempre la misma instancia")
	assert_true(font is FontFile, "va con el juego: no se pide al sistema")
	assert_eq(UiTheme.get_title_font_name(), "Anton")
	var text: Font = UiTheme.get_text_font()
	assert_true(text is FontFile, "va con el juego")
	assert_eq(text.get_font_name(), "Barlow SemiBold")
	assert_eq(UiTheme.get_text_font(), text, "siempre la misma instancia")
	assert_ne(text, font, "dos fuentes distintas")
	assert_eq(UiTheme.font_for(UiTheme.TYPE_HINT), text)
	assert_eq(UiTheme.font_for(UiTheme.TYPE_NOTE), text)
	assert_eq(UiTheme.font_for(UiTheme.TYPE_TITLE), font)
	assert_eq(UiTheme.font_for(&""), font)
	assert_eq(UiTheme.font_for(UiTheme.TYPE_DEBUG), ThemeDB.fallback_font)
	# Las licencias viajan con el juego.
	for path: String in ["res://licenses/OFL-Anton.txt", "res://licenses/OFL-Barlow.txt"]:
		assert_true(FileAccess.file_exists(path), path)
	# Medir un texto da algo con sentido.
	var size: Vector2 = font.get_string_size(
		CountdownOverlay.TEXT_ROUND_END,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		CountdownOverlay.ROUND_END_SIZE,
	)
	assert_gt(size.x, size.y, "el texto mide algo")


func test_rig_follows_the_glow_setting() -> void:
	Settings.use_memory()
	var rig: FxRig = FxRig.create(null, null)
	add_child_autofree(rig)
	assert_true(rig.is_glow_enabled(), "por defecto, encendido")
	Settings.set_flag(Settings.GLOW, false)
	assert_false(rig.is_glow_enabled())
	Settings.set_flag(Settings.GLOW, true)
	assert_true(rig.is_glow_enabled())
	assert_not_null(rig.get_particles())
	assert_eq(rig.get_particles().get_parent(), rig, "sin World/Fx las particulas cuelgan de el")
	assert_gt(rig.burst(FxParticles.KIND_DUST, Vector2.ZERO, Color.WHITE), 0)
	assert_eq(rig.get_auto_count(FxRig.AUTO_JUMP), 0)
	assert_string_contains(rig.describe_auto(), "jump=0 land=0 attack=0 spawn=0 hit=0 ko=0")
	Settings.use_memory()

# --- Nivel ---


func test_level_look_changes_colors_and_nothing_else() -> void:
	var level: Level = LEVEL_SCENE.instantiate() as Level
	add_child_autofree(level)
	var before: Array[Rect2] = level.get_world_rects()
	var problems: PackedStringArray = level.validate()
	var design: BackdropDesign = BackdropDesign.build(1)
	level.set_look(design.platform_fill, design.platform_edge, design.oneway_color)
	level.debug_draw_markers = true
	assert_eq(level.get_world_rects(), before, "la geometria no cambia")
	assert_eq(level.validate(), problems)
	assert_eq(problems.size(), 0)
	assert_eq(Level.COLOR_SOLID, Color(0.62, 0.62, 0.68), "el gris por defecto sigue ahi")
