extends Scenario
## El aspecto comun de los menus (UiTheme), pantalla por pantalla y por el camino de verdad: menu
## principal, opciones, controles, lobby con 3 huecos ocupados, menu de la partida (lista y
## confirmacion) y las opciones y los controles abiertos desde la partida. La semilla elige que se
## hace:
##   --seed=1   recorre las pantallas con teclas simuladas y en cada una comprueba:
##              - tema: botones, campos y recuadros salen del tema comun, sin estilos puestos a
##                mano en el control (fuente, tamano, colores, cajas). Las etiquetas llevan la
##                fuente del tema; las que fijan tamano o color por su papel (avisos, lineas de un
##                hueco, IP y puerto) se cuentan en `label_overrides`;
##              - foco: exactamente una entrada con el foco (en el lobby ninguna: alli no se usa el
##                foco de Godot), y su caja se distingue de la normal en color (contraste entre
##                rellenos >= MIN_FOCUS_CONTRAST), en tamano (pinta >= MIN_FOCUS_GROWTH veces su
##                rectangulo) y por la flecha; lo que pinta de mas no pisa a ningun vecino;
##              - sitio: todo cabe en 1920x1080 con MARGIN de margen (16 px de la ventana de
##                1280x720), ningun hermano pisa a otro y ningun texto queda cortado;
##              - contraste (con los colores del tema): texto de cada boton contra su relleno en
##                cada estado, y cada etiqueta contra lo que tiene detras, >= MIN_CONTRAST;
##              - el raton (simulado): al pasar por una entrada, el foco se va a ella
##                (UiHoverFocus), y tras un clic, que da el foco sin ensenarlo, vuelve a verse en
##                cuanto el raton se mueve; nunca hay dos entradas con el foco;
##              - la ayuda de prueba y los datos de red siguen con la fuente normal del motor;
##              - la pantalla de controles (desde las opciones del menu principal y desde las de
##                la partida): todo lo anterior y, ademas, titulo de pantalla, una caja de tecla
##                (TYPE_KEY) por dispositivo y accion, todas igual de anchas, "Volver" ancho, la
##                tabla centrada, ningun fondo propio y nada de las opciones a la vista debajo.
##              Con -Visual ademas guarda una captura de cada pantalla, con glow y sin el, en
##              .out/shots/menus/, y mide en los pixeles lo mismo: el relleno de la entrada con
##              el foco es mas claro que el de otra y tiene flecha y borde donde la otra no, y el
##              contraste de cada texto con lo que tiene alrededor.
##   --seed=2   solo con -Visual: lo que cuesta el fondo del menu de la partida. Partida de 4
##              jugadores en el nivel mas grande y tiempo entre frames (sin vsync) con el menu
##              cerrado y abierto, con desenfoque y sin el, con glow y sin el. Con glow y
##              desenfoque: p95 < PERF_MAX_P95_MS. Sin vsync salen cientos de frames por segundo:
##              hay que dar margen al --quit-after del lanzador (-Seconds 900).
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const SEED_PERF: int = 2
const FRAME: Vector2 = Vector2(1920.0, 1080.0)
const MARGIN: float = 24.0
const MIN_CONTRAST: float = 4.5
const MIN_FOCUS_CONTRAST: float = 1.3
const MIN_FOCUS_GROWTH: float = 1.08
## En pixeles: el relleno de la entrada con el foco (la mediana de su rectangulo: el texto ocupa
## menos de la mitad), al menos esto mas claro que el de otra igual sin el.
const MIN_PIXEL_FOCUS_RATIO: float = 1.2
## En pixeles: luminancia minima de la flecha y del borde de la entrada con el foco, y maxima del
## mismo sitio junto a una entrada sin el.
const MIN_MARK_LUMINANCE: float = 0.5
const MAX_BLANK_LUMINANCE: float = 0.25
const KEY_TICKS: int = 4
const GAP_TICKS: int = 6
const REACT_TICKS: int = 20
const SETTLE_TICKS: int = 150
const GLOW_TICKS: int = 12
const WAIT_TICKS: int = 1500
const MAX_STEPS_TO_ENTRY: int = 12
## Pantalla de controles: ancho minimo de "Volver" y lo que puede desviarse la tabla del centro.
const MIN_BACK_WIDTH: float = 560.0
const MAX_OFF_CENTER: float = 2.0
const PAD_DEVICE: int = 0
const PLAYERS: int = 4
const REASON: String = "El anfitrion cerro la partida o se perdio la conexion."
const TEXT_MENU_OPTIONS: String = "Opciones"
const MATCH_LEVEL: int = LevelLoader.LEVEL_01
## El nivel mas ancho (el puente): el que mas pantalla pide.
const PERF_LEVEL: int = LevelLoader.LEVEL_04
const PERF_WARMUP_TICKS: int = 180
const PERF_TICKS: int = 720
const PERF_MAX_P95_MS: float = 8.3
const BOX_ITEMS: Array[StringName] = [
	&"normal",
	&"hover",
	&"pressed",
	&"hover_pressed",
	&"disabled",
	&"focus",
]
const TEXT_COLOR_ITEMS: Array[StringName] = [
	&"font_color",
	&"font_hover_color",
	&"font_focus_color",
	&"font_pressed_color",
	&"font_hover_pressed_color",
	&"font_disabled_color",
]
## Estado de un boton: la caja que lo pinta y el color de su texto.
const STATES: Dictionary[StringName, StringName] = {
	&"normal": &"font_color",
	&"hover": &"font_hover_color",
	&"focus": &"font_focus_color",
	&"pressed": &"font_pressed_color",
	&"disabled": &"font_disabled_color",
}

var _main: Main = null
var _rig: FxRig = null
var _tick: int = 0
var _problems: PackedStringArray = PackedStringArray()
var _lowest_contrast: float = INF
var _lowest_pixel_contrast: float = INF
var _label_overrides: int = 0
var _pilots: Array[Pilot] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
# Rendimiento.
var _perf_recording: bool = false
var _last_frame_usec: int = 0
var _frames_usec: PackedInt32Array = PackedInt32Array()


## Entrada de un jugador que decide el guion (prueba de rendimiento).
class Pilot:
	extends InputProvider

	var move: Vector2 = Vector2.ZERO
	var jump: bool = false


	func poll(into: PlayerInput, _poll_tick: int) -> void:
		into.move = move
		into.set_held(&"jump", jump)


func max_ticks() -> int:
	return 6000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_rig = _main.get_node_or_null("FxRig") as FxRig
	_rng.seed = seed_value
	metrics["font"] = UiTheme.get_title_font_name()
	metrics["glow_enabled"] = _rig != null and _rig.is_glow_enabled()
	if seed_value == SEED_PERF:
		_run_perf()
	else:
		_run_walk()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	if tick % 40 == 0:
		for pilot: Pilot in _pilots:
			pilot.move = Vector2(float(_rng.randi_range(-1, 1)), 0.0)
			pilot.jump = _rng.randf() < 0.3
	stepped.emit()


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _perf_recording:
		_frames_usec.append(now - _last_frame_usec)
	_last_frame_usec = now

# --- Guiones ---


func _run_walk() -> void:
	_check_theme()
	var menu_backdrop: Color = MenuBackdrop.get_lightest_color()
	var match_backdrop: Color = _get_dimmed_backdrop()
	await _review_sampler(menu_backdrop)
	_main.open_menu(REASON)
	await _wait(REACT_TICKS)
	var menu: MainMenu = _main.get_menu()
	if menu == null or not menu.visible:
		await _abort("no se abre el menu principal")
	await _check_hover(menu)
	await _review("main_menu", menu, 1, menu_backdrop)

	await _focus_entry(menu.get_focused_text, TEXT_MENU_OPTIONS, KEY_DOWN)
	await _tap_key(KEY_ENTER)
	await _wait(REACT_TICKS)
	var options: Options = menu.get_options()
	_expect(options.is_open(), "Enter sobre 'Opciones' no abre la pantalla")
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_DOWN)
	await _check_click(options)
	await _review("options", options, 1, menu_backdrop)
	await _review_controls("controls", options, options, menu_backdrop)
	await _tap_key(KEY_ESCAPE)
	await _wait(REACT_TICKS)
	_expect(not options.is_open(), "Esc no cierra las opciones")

	_main.start_local_game()
	var join: DeviceJoin = _main.get_device_join()
	join.join_device(InputRouter.DeviceKind.KB1)
	join.join_device(InputRouter.DeviceKind.KB2)
	join.join_device(InputRouter.DeviceKind.PAD, PAD_DEVICE)
	await _wait_until(_players_are.bind(3), "que entren los 3 jugadores")
	PlayerRegistry.request_set_color(1, 3)
	PlayerRegistry.request_set_ready(0, true)
	PlayerRegistry.request_set_ready(2, true)
	await _wait(REACT_TICKS)
	var lobby: Lobby = _main.get_lobby()
	_expect(lobby.visible and not menu.visible, "no se ve el lobby")
	await _review("lobby", lobby, 0, menu_backdrop)

	PlayerRegistry.request_set_ready(1, true)
	await _wait_until(PlayerRegistry.are_all_ready, "que esten todos listos")
	if not _main.get_round_flow().host_start_match(MATCH_LEVEL):
		await _abort("no se pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), "que empiece la ronda")
	await _wait(SETTLE_TICKS)
	var match_menu: MatchMenu = _main.get_match_menu()
	await _tap_key(KEY_ESCAPE)
	await _wait(REACT_TICKS)
	_expect(match_menu.is_open(), "Esc no abre el menu de la partida")
	await _focus_entry(match_menu.get_focused_text, MatchMenu.TEXT_OPTIONS, KEY_DOWN)
	await _review("match_menu", match_menu, 1, match_backdrop)

	await _focus_entry(match_menu.get_focused_text, match_menu.get_leave_text(), KEY_DOWN)
	await _tap_key(KEY_ENTER)
	await _wait(REACT_TICKS)
	_expect(match_menu.get_view_name() == "CONFIRM", "no se ve la confirmacion")
	await _review("match_confirm", match_menu, 1, match_backdrop)
	await _tap_key(KEY_ESCAPE)
	await _wait(REACT_TICKS)

	await _focus_entry(match_menu.get_focused_text, MatchMenu.TEXT_OPTIONS, KEY_UP)
	await _tap_key(KEY_ENTER)
	await _wait(REACT_TICKS)
	_expect(match_menu.get_view_name() == "OPTIONS", "no se ven las opciones de la partida")
	await _review("match_options", match_menu, 1, match_backdrop)
	await _review_controls("match_controls", match_menu, match_menu.get_options(), match_backdrop)
	await _tap_key(KEY_ESCAPE)
	await _wait(REACT_TICKS)
	await _tap_key(KEY_ESCAPE)
	await _wait(REACT_TICKS)
	_expect(not match_menu.is_open(), "Esc no cierra el menu de la partida")
	_expect(
		MatchState.phase == MatchState.Phase.PLAYING,
		"la partida no siguio con el menu abierto",
	)
	_check_debug_overlays()
	if not _is_headless():
		# La partida sin menu encima: lo que no debe cambiar (la ayuda de prueba, pequena y lisa).
		_save_image(await _grab(), "match_closed")
	_close()


func _run_perf() -> void:
	if _is_headless():
		await _abort("el rendimiento solo se mide con -Visual (sin pantalla no se dibuja nada)")
	(_main.get_node("CameraRig") as CameraRig).auto_group = true
	_main.start_local_game()
	var router: InputRouter = _main.get_router()
	for local_index: int in PLAYERS:
		var pilot: Pilot = Pilot.new()
		_pilots.append(pilot)
		if not router.bind_script(local_index, pilot):
			await _abort("no se pudo enlazar el piloto %d" % local_index)
		PlayerRegistry.request_add_player(local_index)
	await _wait_until(_players_are.bind(PLAYERS), "que entren los 4 jugadores")
	for player_id: int in PLAYERS:
		PlayerRegistry.request_set_ready(player_id, true)
	await _wait_until(PlayerRegistry.are_all_ready, "que esten todos listos")
	if not _main.get_round_flow().host_start_match(PERF_LEVEL):
		await _abort("no se pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), "que empiece la ronda")
	# Con vsync cada frame dura lo que diga la pantalla: se quita para medir lo que cuesta.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var forced_off: bool = CmdArgs.has_flag(FxRig.ARG_NO_GLOW)
	var match_menu: MatchMenu = _main.get_match_menu()
	var blur: MenuBlur = match_menu.get_node("Dim") as MenuBlur
	if blur == null:
		await _abort("el fondo del menu de la partida no es un MenuBlur")
	await _wait(SETTLE_TICKS)
	if not forced_off:
		await _measure("closed_glow", true)
	await _measure("closed_noglow", false)
	await _tap_key(KEY_ESCAPE)
	await _wait(REACT_TICKS)
	if not match_menu.is_open():
		await _abort("Esc no abre el menu de la partida")
	var gate_p95: float = -1.0
	for with_blur: bool in [true, false]:
		blur.blur_enabled = with_blur
		var blur_name: String = "blur" if with_blur else "dim"
		if not forced_off:
			var p95: float = await _measure("open_%s_glow" % blur_name, true)
			if with_blur:
				gate_p95 = p95
		await _measure("open_%s_noglow" % blur_name, false)
	blur.blur_enabled = true
	Settings.set_value(Settings.GLOW, 1)
	_expect(match_menu.is_open(), "el menu se cerro durante la medida")
	metrics["window"] = str(DisplayServer.window_get_size())
	metrics["adapter"] = RenderingServer.get_video_adapter_name()
	if forced_off:
		metrics["gate"] = "sin glow (--no-glow): solo se informa"
	elif gate_p95 >= PERF_MAX_P95_MS:
		_problems.append(
			"menu abierto con glow y desenfoque: p95 de %.2f ms por frame (maximo %.1f)"
			% [gate_p95, PERF_MAX_P95_MS],
		)
	_close()


## Mide el tiempo entre frames durante PERF_TICKS y lo apunta con ese nombre. Devuelve el p95 (ms).
func _measure(label: String, glow: bool) -> float:
	Settings.set_value(Settings.GLOW, 1 if glow else 0)
	await _wait(PERF_WARMUP_TICKS)
	_frames_usec.clear()
	_perf_recording = true
	await _wait(PERF_TICKS)
	_perf_recording = false
	var count: int = _frames_usec.size()
	if count < 100:
		_problems.append("%s: solo se midieron %d frames" % [label, count])
		return INF
	var sorted: PackedInt32Array = _frames_usec.duplicate()
	sorted.sort()
	var total: float = 0.0
	for sample: int in sorted:
		total += sample
	var p95_ms: float = sorted[int(count * 0.95)] / 1000.0
	metrics["perf_%s" % label] = (
		"frames %d  media %.3f ms  p50 %.3f  p95 %.3f  p99 %.3f  max %.2f"
		% [
			count,
			total / count / 1000.0,
			sorted[int(count * 0.5)] / 1000.0,
			p95_ms,
			sorted[int(count * 0.99)] / 1000.0,
			sorted[count - 1] / 1000.0,
		]
	)
	metrics["perf_%s_p95_ms" % label] = snappedf(p95_ms, 0.001)
	return p95_ms

# --- El tema, sin pantallas ---


## Lo que el tema promete por si solo: una instancia, la fuente comun, las variantes, y que la
## entrada elegida se distingue y todo texto se lee, con los colores en la mano.
func _check_theme() -> void:
	var theme: Theme = UiTheme.get_theme()
	_expect(theme == UiTheme.get_theme(), "el tema no es siempre la misma instancia")
	_expect(theme.default_font == UiTheme.get_title_font(), "la fuente del tema no es la comun")
	_expect(
		_main.get_node_or_null("UI/UiHoverFocus") is UiHoverFocus,
		"la capa de la interfaz no lleva el foco al raton (falta UiTheme.attach)",
	)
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
		_expect(theme.get_type_variation_base(type) == &"Label", "%s no es una etiqueta" % type)
	_expect(
		theme.get_type_variation_base(UiTheme.TYPE_ROW) == &"Button",
		"la fila no es una variante de Button",
	)
	_expect(
		theme.get_font(&"font", UiTheme.TYPE_DEBUG) != UiTheme.get_title_font(),
		"los datos de prueba llevan la fuente de la interfaz",
	)
	for type: StringName in UiTheme.TEXT_FONT_TYPES:
		_expect(
			theme.get_font(&"font", type) == UiTheme.get_text_font(),
			"%s no lleva la fuente de texto" % type,
		)
	var backdrop: Color = MenuBackdrop.get_lightest_color()
	var table: PackedStringArray = PackedStringArray()
	for pair: Array in [
		["titulo", UiTheme.COLOR_TITLE],
		["texto", UiTheme.COLOR_TEXT],
		["secundario", UiTheme.COLOR_TEXT_DIM],
		["aviso", UiTheme.COLOR_NOTE],
		["valor", UiTheme.COLOR_ACCENT],
	]:
		var text_name: String = pair[0]
		var color: Color = pair[1]
		var on_backdrop: float = UiTheme.contrast(color, backdrop)
		var on_panel: float = UiTheme.contrast(color, UiTheme.COLOR_PANEL, backdrop)
		table.append("%s %.1f / %.1f" % [text_name, on_backdrop, on_panel])
		_note_contrast(minf(on_backdrop, on_panel), "tema: %s" % text_name)
	metrics["theme_label_contrast_backdrop_panel"] = " | ".join(table)
	# El rotulo de fondo es apagado a proposito: forma parte del fondo, no es texto que leer.
	metrics["theme_backdrop_text_contrast"] = snappedf(
		UiTheme.contrast(UiTheme.COLOR_BACKDROP_TEXT, backdrop),
		0.01,
	)


## El fondo del menu de la partida en el peor caso del juego: el color mas claro de cualquier
## nivel (fondo o plataformas), visto a traves del oscurecido.
func _get_dimmed_backdrop() -> Color:
	var lightest: Color = Color.BLACK
	for level_id: int in LevelLoader.get_level_count():
		for color: Color in BackdropDesign.build(level_id).get_flat_colors():
			if BackdropDesign.luminance(color) > BackdropDesign.luminance(lightest):
				lightest = color
	metrics["lightest_game_color"] = lightest.to_html(false)
	metrics["dimmed_backdrop"] = MenuBlur.dim(lightest).to_html(false)
	# Solo informa: un blanco puro detras (no lo hay en el juego), visto a traves del oscurecido.
	metrics["text_contrast_over_dimmed_white"] = snappedf(
		BackdropDesign.contrast_ratio(UiTheme.COLOR_TEXT, MenuBlur.dim(Color.WHITE)),
		0.01,
	)
	return MenuBlur.dim(lightest)


## La ayuda de prueba y los datos de red (F3) cuelgan de la misma capa, pero no llevan la fuente
## de la interfaz ni crecen con el tema: la normal del motor, pequena, y dentro de la pantalla.
func _check_debug_overlays() -> void:
	for path: String in ["UI/DebugOverlay", "UI/NetDebugOverlay"]:
		var label: Label = _main.get_node_or_null(path) as Label
		if label == null:
			_problems.append("no existe %s" % path)
			continue
		_expect(label.theme_type_variation == UiTheme.TYPE_DEBUG, "%s no usa TYPE_DEBUG" % path)
		_expect(
			label.get_theme_font(&"font") == ThemeDB.fallback_font,
			"%s lleva la fuente de la interfaz" % path,
		)
		_expect(
			label.get_theme_font_size(&"font_size") <= UiTheme.SIZE_HINT,
			"%s tiene letra de %d" % [path, label.get_theme_font_size(&"font_size")],
		)
	var help: Label = _main.get_node_or_null("UI/DebugOverlay") as Label
	if help != null and help.is_visible_in_tree():
		metrics["debug_help_rect"] = str(help.get_global_rect())
		_expect(
			get_viewport().get_visible_rect().encloses(help.get_global_rect()),
			"la ayuda de prueba se sale de la pantalla: %s" % help.get_global_rect(),
		)

# --- La pantalla de controles ---


## Abre la tabla de controles desde la fila "Controles" de `options` (que esta abierta), la revisa
## como cualquier pantalla (`root` es lo que se ve entero: las opciones, o el menu de la partida) y
## la cierra con Esc: el foco vuelve a su fila.
func _review_controls(screen: String, root: Control, options: Options, backdrop: Color) -> void:
	await _focus_entry(
		_get_options_row_text.bind(options),
		Options.LABELS[Options.CONTROLS],
		KEY_DOWN,
	)
	await _tap_key(KEY_ENTER)
	await _wait(REACT_TICKS)
	var table: ControlsScreen = options.get_controls()
	if not table.is_open():
		_problems.append("%s: Enter sobre 'Controles' no abre la tabla" % screen)
		return
	# Solo tiene un boton ("Volver"): una entrada con la que elegir, no dos.
	await _review(screen, root, 1, backdrop, 1)
	_check_controls_screen(screen, options)
	await _tap_key(KEY_ESCAPE)
	await _wait(REACT_TICKS)
	_expect(not table.is_open() and options.is_open(), "%s: Esc no cierra solo la tabla" % screen)
	_expect(
		options.get_focused_key() == Options.CONTROLS,
		"%s: al cerrar la tabla el foco queda en '%s'" % [screen, options.get_focused_key()],
	)


## Texto de la fila de `options` que tiene el foco ("" si ninguna).
func _get_options_row_text(options: Options) -> String:
	var key: StringName = options.get_focused_key()
	var text: String = Options.LABELS.get(key, "")
	return text


## Lo propio de la pantalla de controles: como la referencia (titulo, una caja por tecla, boton
## ancho), sin fondo propio y sin que se vea debajo nada de las opciones.
func _check_controls_screen(screen: String, options: Options) -> void:
	var table: ControlsScreen = options.get_controls()
	var inside: Array[Control] = []
	_collect(table, inside)
	var titles: int = 0
	var keys: int = 0
	var key_width: float = -1.0
	var uneven: int = 0
	var grid: GridContainer = null
	for control: Control in inside:
		if (
			control is ColorRect or control is Panel or control is PanelContainer
			or (control is TextureRect and not _is_prompt(control))
		):
			_problems.append("%s: la tabla trae un fondo propio (%s)" % [screen, control.name])
		if control is GridContainer:
			grid = control as GridContainer
		var label: Label = control as Label
		if label == null:
			continue
		if label.theme_type_variation == UiTheme.TYPE_TITLE:
			titles += 1
		if label.theme_type_variation == UiTheme.TYPE_KEY:
			keys += 1
			_expect(label.uppercase, "%s: la tecla '%s' no va en mayusculas" % [screen, label.text])
			if key_width < 0.0:
				key_width = label.size.x
			elif absf(label.size.x - key_width) > 0.5:
				uneven += 1
	# Cada tecla va en su caja o con su icono (sub-fase 10j).
	var icon_cells: int = table.get_icon_cell_count()
	var wanted: int = ControlsScreen.get_row_count() * (ControlsScreen.COLUMNS - 1) - icon_cells
	metrics["%s_key_boxes" % screen] = keys
	metrics["%s_icon_cells" % screen] = icon_cells
	metrics["%s_key_box_width" % screen] = snappedf(key_width, 0.1)
	_expect(titles == 1, "%s: %d titulos de pantalla (se esperaba 1)" % [screen, titles])
	_expect(keys == wanted, "%s: %d cajas de tecla (se esperaban %d)" % [screen, keys, wanted])
	_expect(uneven == 0, "%s: %d cajas de tecla de otro ancho" % [screen, uneven])
	var back: Button = table.find_child("Back", true, false) as Button
	if back == null or grid == null:
		_problems.append("%s: falta 'Volver' o la tabla" % screen)
		return
	metrics["%s_back_width" % screen] = snappedf(back.size.x, 0.1)
	_expect(
		back.size.x >= MIN_BACK_WIDTH,
		"%s: 'Volver' mide %.0f de ancho (min %.0f)" % [screen, back.size.x, MIN_BACK_WIDTH],
	)
	var center_x: float = _get_frame().get_center().x
	for centered: Control in [grid, back]:
		var off: float = absf(centered.get_global_rect().get_center().x - center_x)
		_expect(
			off <= MAX_OFF_CENTER,
			"%s: '%s' esta a %.1f px del centro" % [screen, centered.name, off],
		)
	# Lo de debajo (las filas de las opciones) no se ve mientras la tabla esta abierta.
	var seen_below: int = 0
	for key: StringName in options.get_row_keys():
		var row: Control = options.find_child("Row_%s" % key, true, false) as Control
		if row != null and row.is_visible_in_tree():
			seen_below += 1
	metrics["%s_rows_seen_below" % screen] = seen_below
	_expect(seen_below == 0, "%s: se ven %d filas de las opciones debajo" % [screen, seen_below])


## Verdadero si es un icono de tecla o boton (InputPrompts) y no un fondo.
func _is_prompt(control: Control) -> bool:
	var picture: TextureRect = control as TextureRect
	var texture: AtlasTexture = picture.texture as AtlasTexture if picture != null else null
	return texture != null and texture.atlas == InputPrompts.get_atlas()

# --- Muestra del tema ---


## Una pantalla de muestra con lo que el tema trae y las pantallas de hoy aun no usan (rotulo de
## fondo, boton desactivado, fila, campo, deslizador, barra, interruptores, teclas, aviso y ayuda):
## colgada de la capa de la interfaz, como cualquier pantalla nueva, recibe el tema sin pedirlo.
func _review_sampler(backdrop: Color) -> void:
	var sampler: Control = _make_sampler()
	_main.get_node("UI").add_child(sampler)
	await _wait(REACT_TICKS)
	_expect(sampler.theme == UiTheme.get_theme(), "una pantalla nueva no recibe el tema")
	await _review("sampler", sampler, 0, backdrop)
	sampler.queue_free()
	await _wait(2)


func _make_sampler() -> Control:
	var root: Control = Control.new()
	root.name = "ThemeSampler"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(MenuBackdrop.new())
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	column.add_child(UiTheme.make_backdrop_text("pulsa un boton"))
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 40)
	column.add_child(buttons)
	var enabled: Button = Button.new()
	enabled.text = "Boton"
	var disabled: Button = Button.new()
	disabled.text = "Desactivado"
	disabled.disabled = true
	for button: Button in [enabled, disabled]:
		button.custom_minimum_size = Vector2(420.0, 84.0)
		buttons.add_child(button)
	var panel: PanelContainer = PanelContainer.new()
	column.add_child(panel)
	var inside: VBoxContainer = VBoxContainer.new()
	inside.add_theme_constant_override("separation", 14)
	panel.add_child(inside)
	var row: Button = Button.new()
	row.theme_type_variation = UiTheme.TYPE_ROW
	row.text = "   Fila de ajuste"
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var edit: LineEdit = LineEdit.new()
	edit.text = "Campo de texto"
	var slider: HSlider = HSlider.new()
	slider.value = 60.0
	var bar: ProgressBar = ProgressBar.new()
	bar.value = 40.0
	bar.show_percentage = false
	for control: Control in [row, edit, slider, bar]:
		control.custom_minimum_size = Vector2(900.0, 40.0)
		inside.add_child(control)
	var toggles: HBoxContainer = HBoxContainer.new()
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	toggles.add_theme_constant_override("separation", 40)
	inside.add_child(toggles)
	var check: CheckBox = CheckBox.new()
	check.text = "Casilla"
	check.button_pressed = true
	var toggle: CheckButton = CheckButton.new()
	toggle.text = "Interruptor"
	toggles.add_child(check)
	toggles.add_child(toggle)
	toggles.add_child(UiTheme.make_label("Saltar"))
	toggles.add_child(UiTheme.make_label("W", UiTheme.TYPE_KEY))
	toggles.add_child(UiTheme.make_label("Espacio", UiTheme.TYPE_KEY))
	column.add_child(UiTheme.make_label("Aviso de ejemplo", UiTheme.TYPE_NOTE))
	column.add_child(UiTheme.make_hint("Texto secundario de ayuda"))
	# Solo se mira: nada de la muestra se queda con el foco.
	for control: Control in [enabled, disabled, row, edit, slider, check, toggle]:
		control.focus_mode = Control.FOCUS_NONE
	return root

# --- El raton ---


## Al pasar el raton por una entrada, el foco se va a ella: nunca hay dos resaltadas.
func _check_hover(menu: MainMenu) -> void:
	var follower: UiHoverFocus = _main.get_node_or_null("UI/UiHoverFocus") as UiHoverFocus
	var target: Button = menu.find_child("Host", true, false) as Button
	if follower == null or target == null:
		_problems.append("no hay con que probar el raton")
		return
	_expect(not follower.enabled, "bajo --scenario el foco no debe seguir al raton por defecto")
	await _move_mouse(target.get_global_rect().get_center())
	_expect(not target.has_focus(), "apagado, el raton se lleva el foco")
	follower.enabled = true
	await _move_mouse(target.get_global_rect().get_center() + Vector2(6.0, 0.0))
	metrics["hover_focus"] = menu.get_focused_text()
	_expect(target.has_focus(), "el raton sobre '%s' no le da el foco" % target.text)
	_expect(
		_count_focused(menu) == 1,
		"con el raton hay %d entradas con el foco" % _count_focused(menu),
	)
	# Fuera de todo boton, el foco se queda donde estaba.
	follower.enabled = false
	await _move_mouse(_get_frame().position + Vector2(4.0, 4.0))
	_expect(target.has_focus(), "al apartar el raton se pierde el foco")
	await _focus_entry(menu.get_focused_text, "Jugar en este PC", KEY_UP)


## Un clic da el foco a la fila, pero el motor no lo ensena (lo reserva para teclado y mando): en
## cuanto el raton se mueve sobre ella, UiHoverFocus lo vuelve a ensenar. Nunca hay dos con el foco.
func _check_click(options: Options) -> void:
	var follower: UiHoverFocus = _main.get_node_or_null("UI/UiHoverFocus") as UiHoverFocus
	var row: Button = options.find_child("Row_%s" % Settings.SFX_VOLUME, true, false) as Button
	if follower == null or row == null:
		_problems.append("no hay con que probar el clic")
		return
	var at: Vector2 = row.get_global_rect().get_center()
	var before: int = Settings.get_value(Settings.SFX_VOLUME)
	await _move_mouse(at)
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		get_viewport().push_input(click, true)
		await _wait(3)
	metrics["click_focus_shown_by_engine"] = row.has_focus(true)
	_expect(row.has_focus(), "un clic sobre una fila no le da el foco")
	# Ya estaba en 100: el clic (subir) no lo cambia.
	_expect(
		Settings.get_value(Settings.SFX_VOLUME) == before,
		"el clic cambio un valor que estaba al tope",
	)
	follower.enabled = true
	await _move_mouse(at + Vector2(6.0, 0.0))
	follower.enabled = false
	metrics["click_focus_shown_after_move"] = row.has_focus(true)
	_expect(row.has_focus(true), "tras el clic, mover el raton no vuelve a ensenar el foco")
	_expect(
		_count_focused(options) == 1,
		"tras el clic hay %d filas con el foco" % _count_focused(options),
	)
	await _move_mouse(_get_frame().position + Vector2(4.0, 4.0))


## Mueve el raton (simulado) hasta `point`, en dos pasos: el primero lo pone encima, el segundo ya
## encuentra el control debajo.
func _move_mouse(point: Vector2) -> void:
	for offset: Vector2 in [Vector2(-3.0, 0.0), Vector2.ZERO]:
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = point + offset
		motion.global_position = point + offset
		motion.relative = Vector2(3.0, 0.0)
		get_viewport().push_input(motion, true)
		await _wait(2)

# --- Una pantalla ---


## `min_interactive`: con cuantos controles se puede elegir como poco en esa pantalla (2, salvo en
## las que solo tienen un boton).
func _review(
	screen: String,
	root: Control,
	focus_expected: int,
	backdrop: Color,
	min_interactive: int = 2,
) -> void:
	var controls: Array[Control] = []
	_collect(root, controls)
	metrics["%s_controls" % screen] = controls.size()
	_check_themed(screen, controls, min_interactive)
	var focused: Button = _check_focus(screen, controls, focus_expected, backdrop)
	_check_layout(screen, controls, focused)
	_check_text_fits(screen, controls)
	_check_contrast(screen, controls, backdrop)
	if _is_headless():
		return
	for glow: bool in [true, false]:
		if glow and CmdArgs.has_flag(FxRig.ARG_NO_GLOW):
			continue
		Settings.set_value(Settings.GLOW, 1 if glow else 0)
		await _wait(GLOW_TICKS)
		var shot_name: String = screen if glow else "%s_noglow" % screen
		var image: Image = await _grab()
		_save_image(image, shot_name)
		_check_pixels(shot_name, controls, focused, image, min_interactive < 2)
	Settings.set_value(Settings.GLOW, 1)
	await _wait(GLOW_TICKS)


## Todos los controles a la vista bajo `root`, en orden de arbol.
func _collect(root: Control, into: Array[Control]) -> void:
	for child: Node in root.get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		into.append(control)
		_collect(control, into)


## Botones, campos y recuadros salen del tema comun, sin nada puesto a mano.
func _check_themed(screen: String, controls: Array[Control], min_interactive: int) -> void:
	var theme: Theme = UiTheme.get_theme()
	var interactive: int = 0
	for control: Control in controls:
		var what: String = "%s: '%s'" % [screen, _describe(control)]
		if control is CheckBox or control is CheckButton:
			interactive += 1
			var type: StringName = StringName(control.get_class())
			for item: StringName in [&"checked", &"unchecked"]:
				_expect(
					control.get_theme_icon(item) == theme.get_icon(item, type),
					"%s: el icono %s no es el del tema" % [what, item],
				)
			_check_text_items(what, control, type)
		elif control is Range:
			var type: StringName = StringName(control.get_class())
			for item: StringName in [&"slider", &"background", &"fill", &"grabber_area"]:
				if theme.has_stylebox(item, type):
					_expect(
						control.get_theme_stylebox(item) == theme.get_stylebox(item, type),
						"%s: la caja %s no es la del tema" % [what, item],
					)
		elif control is Button:
			interactive += 1
			var type: StringName = _type_of(control, &"Button")
			for item: StringName in BOX_ITEMS:
				_expect(
					not control.has_theme_stylebox_override(item),
					"%s fija su caja %s" % [what, item],
				)
				var box: StyleBox = control.get_theme_stylebox(item)
				_expect(
					box is UiButtonBox and box == theme.get_stylebox(item, type),
					"%s: la caja %s no es la del tema" % [what, item],
				)
			_check_text_items(what, control, type)
		elif control is LineEdit:
			interactive += 1
			for item: StringName in [&"normal", &"focus", &"read_only"]:
				_expect(
					not control.has_theme_stylebox_override(item),
					"%s fija su caja %s" % [what, item],
				)
				_expect(
					control.get_theme_stylebox(item) == theme.get_stylebox(item, &"LineEdit"),
					"%s: la caja %s no es la del tema" % [what, item],
				)
			_check_text_items(what, control, &"LineEdit")
		elif control is PanelContainer:
			var type: StringName = _type_of(control, &"PanelContainer")
			_expect(not control.has_theme_stylebox_override(&"panel"), "%s fija su fondo" % what)
			_expect(
				control.get_theme_stylebox(&"panel") == theme.get_stylebox(&"panel", type),
				"%s: el fondo no es el del tema" % what,
			)
		elif control is Label:
			var wanted: Font = UiTheme.font_for(control.theme_type_variation)
			_expect(not control.has_theme_font_override(&"font"), "%s fija su fuente" % what)
			_expect(
				control.get_theme_font(&"font") == wanted,
				"%s: la fuente no es la del tema" % what,
			)
			if (
				control.has_theme_font_size_override(&"font_size")
				or control.has_theme_color_override(&"font_color")
			):
				_label_overrides += 1
	metrics["%s_interactive" % screen] = interactive
	metrics["label_overrides"] = _label_overrides
	_expect(
		interactive >= min_interactive,
		"%s: solo hay %d controles con los que elegir" % [screen, interactive],
	)


func _check_text_items(what: String, control: Control, type: StringName) -> void:
	var theme: Theme = UiTheme.get_theme()
	_expect(not control.has_theme_font_override(&"font"), "%s fija su fuente" % what)
	_expect(
		control.get_theme_font(&"font") == UiTheme.get_title_font(),
		"%s: la fuente no es la del tema" % what,
	)
	_expect(
		not control.has_theme_font_size_override(&"font_size"),
		"%s fija su tamano de letra" % what,
	)
	_expect(
		control.get_theme_font_size(&"font_size") == theme.get_font_size(&"font_size", type),
		"%s: el tamano de letra no es el del tema" % what,
	)
	for item: StringName in TEXT_COLOR_ITEMS:
		_expect(not control.has_theme_color_override(item), "%s fija su color %s" % [what, item])


## Cuantas entradas tienen el foco y, si es una, que se distingue con los datos del tema: otro
## color de relleno, mas grande y con flecha. Devuelve la entrada con el foco (o null).
func _check_focus(
	screen: String,
	controls: Array[Control],
	expected: int,
	backdrop: Color,
) -> Button:
	var focused: Array[Control] = []
	for control: Control in controls:
		if control.has_focus():
			focused.append(control)
	metrics["%s_focused" % screen] = focused.size()
	_expect(
		focused.size() == expected,
		"%s: %d controles con el foco (se esperaba %d)" % [screen, focused.size(), expected],
	)
	if expected == 0:
		var owner_now: Control = get_viewport().gui_get_focus_owner()
		_expect(
			owner_now == null or not controls.has(owner_now),
			"%s: hay un control con el foco" % screen,
		)
		return null
	if focused.is_empty():
		return null
	var button: Button = focused[0] as Button
	if button == null:
		_problems.append("%s: lo que tiene el foco no es un boton" % screen)
		return null
	metrics["%s_focus_text" % screen] = button.text.strip_edges()
	var normal: UiButtonBox = button.get_theme_stylebox(&"normal") as UiButtonBox
	var focus: UiButtonBox = button.get_theme_stylebox(&"focus") as UiButtonBox
	if normal == null or focus == null or normal == focus:
		_problems.append("%s: la caja del foco no se distingue de la normal" % screen)
		return button
	var fill_contrast: float = BackdropDesign.contrast_ratio(
		UiTheme.over(focus.fill, backdrop),
		UiTheme.over(normal.fill, backdrop),
	)
	var rect: Rect2 = button.get_global_rect()
	var growth: float = focus.get_painted_rect(rect).get_area() / rect.get_area()
	metrics["%s_focus_fill_contrast" % screen] = snappedf(fill_contrast, 0.01)
	metrics["%s_focus_growth" % screen] = snappedf(growth, 0.001)
	_expect(
		fill_contrast >= MIN_FOCUS_CONTRAST,
		"%s: el relleno con foco solo contrasta %.2f con el normal" % [screen, fill_contrast],
	)
	_expect(
		growth >= MIN_FOCUS_GROWTH and normal.get_painted_rect(rect).is_equal_approx(rect),
		"%s: la entrada con foco solo pinta %.3f veces su rectangulo" % [screen, growth],
	)
	_expect(
		focus.get_marker_points(rect).size() == 3 and normal.get_marker_points(rect).is_empty(),
		"%s: la flecha no distingue la entrada con el foco" % screen,
	)
	return button


## Todo cabe en la pantalla con margen y nada pisa a nada: ni los hermanos de un contenedor, ni un
## texto a otro, ni lo que la entrada con el foco pinta por fuera de su rectangulo.
func _check_layout(screen: String, controls: Array[Control], focused: Button) -> void:
	var view: Rect2 = get_viewport().get_visible_rect()
	var frame: Rect2 = _get_frame().grow(-MARGIN)
	metrics["viewport"] = "%dx%d" % [roundi(view.size.x), roundi(view.size.y)]
	var texts: Array[Control] = []
	var measured: int = 0
	var edge: float = INF
	for control: Control in controls:
		var rect: Rect2 = control.get_global_rect()
		if _takes_room(control):
			measured += 1
			edge = minf(edge, _gap_to_edge(rect))
			if not frame.encloses(rect):
				_problems.append(
					"%s: '%s' se sale de la pantalla o de su margen: %s"
					% [screen, _describe(control), rect]
				)
		if _is_text(control) and not _is_text(control.get_parent() as Control):
			texts.append(control)
		var box: BoxContainer = control.get_parent() as BoxContainer
		if box == null:
			continue
		for index: int in range(control.get_index() + 1, box.get_child_count()):
			var sibling: Control = box.get_child(index) as Control
			if sibling == null or not sibling.visible:
				continue
			if rect.grow(-1.0).intersects(sibling.get_global_rect().grow(-1.0)):
				_problems.append(
					"%s: '%s' pisa a su hermano '%s'"
					% [screen, _describe(control), _describe(sibling)]
				)
	metrics["%s_measured" % screen] = measured
	metrics["%s_edge_margin" % screen] = snappedf(edge, 0.1)
	for index: int in texts.size():
		var rect: Rect2 = texts[index].get_global_rect()
		if _text_of(texts[index]).is_empty():
			continue
		_expect(rect.has_area(), "%s: '%s' no ocupa sitio" % [screen, _describe(texts[index])])
		for other_index: int in range(index + 1, texts.size()):
			if _text_of(texts[other_index]).is_empty():
				continue
			if rect.grow(-1.0).intersects(texts[other_index].get_global_rect().grow(-1.0)):
				_problems.append(
					"%s: '%s' pisa a '%s'"
					% [screen, _describe(texts[index]), _describe(texts[other_index])]
				)
	if focused == null:
		return
	var focus: UiButtonBox = focused.get_theme_stylebox(&"focus") as UiButtonBox
	if focus == null:
		return
	var painted: Rect2 = focus.get_painted_rect(focused.get_global_rect())
	_expect(
		_get_frame().grow(-MARGIN).encloses(painted),
		"%s: el resalte del foco se sale de la pantalla: %s" % [screen, painted],
	)
	for other: Control in texts:
		if other == focused or _text_of(other).is_empty():
			continue
		if painted.grow(-1.0).intersects(other.get_global_rect().grow(-1.0)):
			_problems.append("%s: el resalte del foco pisa a '%s'" % [screen, _describe(other)])


## Ningun texto queda cortado: su control tiene al menos el tamano que pide, y el texto de un boton
## o de un campo cabe a lo ancho en el.
func _check_text_fits(screen: String, controls: Array[Control]) -> void:
	for control: Control in controls:
		if not _is_text(control):
			continue
		var what: String = "%s: '%s'" % [screen, _describe(control)]
		var needed: Vector2 = control.get_combined_minimum_size()
		if needed.x > control.size.x + 0.5 or needed.y > control.size.y + 0.5:
			_problems.append("%s no cabe en su sitio (%s en %s)" % [what, needed, control.size])
		var label: Label = control as Label
		if label != null:
			_expect(
				label.get_visible_line_count() >= label.get_line_count(),
				"%s: se ven %d lineas de %d"
				% [what, label.get_visible_line_count(), label.get_line_count()],
			)
			continue
		var box: StyleBox = control.get_theme_stylebox(&"normal")
		var text_width: float = control \
				.get_theme_font(&"font") \
				.get_string_size(_text_of(control), HORIZONTAL_ALIGNMENT_LEFT, -1.0, control.get_theme_font_size(
			&"font_size"
		)) \
				.x
		var room: float = control.size.x - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT)
		_expect(
			text_width <= room + 0.5,
			"%s: el texto mide %.0f y hay %.0f" % [what, text_width, room],
		)


## Contraste con los colores del tema: el texto de cada boton contra su relleno en cada estado, y
## cada etiqueta contra lo que tiene detras (su boton, su recuadro o el fondo de la pantalla).
func _check_contrast(screen: String, controls: Array[Control], backdrop: Color) -> void:
	var lowest: float = INF
	for control: Control in controls:
		var what: String = "%s: '%s'" % [screen, _describe(control)]
		if control is CheckBox or control is CheckButton:
			for behind: Color in _get_colors_behind(control, backdrop):
				var value: float = BackdropDesign.contrast_ratio(
					control.get_theme_color(&"font_color"),
					behind,
				)
				lowest = minf(lowest, value)
				_note_contrast(value, what)
		elif control is Button:
			for state: StringName in STATES:
				var box: UiButtonBox = control.get_theme_stylebox(state) as UiButtonBox
				if box == null:
					continue
				var fill: Color = UiTheme.over(box.fill, backdrop)
				var value: float = BackdropDesign.contrast_ratio(
					control.get_theme_color(STATES[state]),
					fill,
				)
				lowest = minf(lowest, value)
				_note_contrast(value, "%s (%s)" % [what, state])
		elif control is LineEdit:
			var field: StyleBoxFlat = control.get_theme_stylebox(&"normal") as StyleBoxFlat
			if field == null:
				continue
			var value: float = BackdropDesign.contrast_ratio(
				control.get_theme_color(&"font_color"),
				UiTheme.over(field.bg_color, backdrop),
			)
			lowest = minf(lowest, value)
			_note_contrast(value, what)
		elif control is Label:
			var label: Label = control as Label
			if label.text.strip_edges().is_empty():
				continue
			if label.theme_type_variation == UiTheme.TYPE_BACKDROP_TEXT:
				continue
			var color: Color = label.get_theme_color(&"font_color")
			for behind: Color in _get_colors_behind(label, backdrop):
				var value: float = BackdropDesign.contrast_ratio(color, behind)
				lowest = minf(lowest, value)
				_note_contrast(value, what)
	metrics["%s_lowest_contrast" % screen] = snappedf(lowest, 0.01)
	metrics["lowest_contrast"] = snappedf(_lowest_contrast, 0.01)


## Colores opacos que puede tener detras un texto: la caja de su boton (normal y con foco), su
## propia caja, el recuadro que lo contiene o, si no hay nada de eso, el fondo de la pantalla.
func _get_colors_behind(label: Control, backdrop: Color) -> PackedColorArray:
	var own: UiButtonBox = label.get_theme_stylebox(&"normal") as UiButtonBox
	if own != null and own.fill.a > 0.0:
		return PackedColorArray([UiTheme.over(own.fill, backdrop)])
	var node: Control = label.get_parent() as Control
	while node != null:
		if node is Button:
			var found: PackedColorArray = PackedColorArray()
			for state: StringName in [&"normal", &"focus", &"pressed"]:
				var box: UiButtonBox = node.get_theme_stylebox(state) as UiButtonBox
				if box != null:
					found.append(UiTheme.over(box.fill, backdrop))
			return found
		if node is PanelContainer:
			var panel: StyleBoxFlat = node.get_theme_stylebox(&"panel") as StyleBoxFlat
			if panel != null:
				return PackedColorArray([UiTheme.over(panel.bg_color, backdrop)])
		node = node.get_parent() as Control
	return PackedColorArray([backdrop])

# --- Pixeles (con ventana) ---


## Lo mismo, medido en la captura: la entrada con el foco es mas clara que otra igual sin el y
## tiene flecha y borde donde la otra no; y cada texto contrasta con lo que tiene alrededor.
## `alone`: la entrada con el foco es la unica de la pantalla (no hay otra con la que compararla:
## se mira solo que su flecha y su borde se ven).
func _check_pixels(
	shot: String,
	controls: Array[Control],
	focused: Button,
	image: Image,
	alone: bool = false,
) -> void:
	var lowest: float = INF
	var worst: String = ""
	for control: Control in controls:
		var value: float = INF
		if control is CheckBox or control is CheckButton:
			# Sin relleno propio: su texto va sobre lo que haya detras, como una etiqueta.
			value = _pixel_contrast_around(image, control.get_global_rect().grow(3.0))
		elif control is Button:
			value = _pixel_contrast_inside(image, control.get_global_rect().grow(-8.0))
		elif control is Label and not _has_button_above(control):
			var label: Label = control as Label
			if label.text.strip_edges().is_empty():
				continue
			if label.theme_type_variation == UiTheme.TYPE_BACKDROP_TEXT:
				continue
			if label.get_theme_stylebox(&"normal") is UiButtonBox:
				value = _pixel_contrast_inside(image, label.get_global_rect().grow(-4.0))
			else:
				value = _pixel_contrast_around(image, label.get_global_rect().grow(3.0))
		else:
			continue
		if value < lowest:
			lowest = value
			worst = _describe(control)
		if value < MIN_CONTRAST:
			_problems.append(
				"%s: en pixeles '%s' contrasta %.2f (minimo %.1f)"
				% [shot, _describe(control), value, MIN_CONTRAST]
			)
	_lowest_pixel_contrast = minf(_lowest_pixel_contrast, lowest)
	metrics["%s_pixel_contrast" % shot] = "%.2f en '%s'" % [lowest, worst]
	metrics["lowest_pixel_contrast"] = snappedf(_lowest_pixel_contrast, 0.01)
	if focused == null:
		return
	var other: Button = null
	for control: Control in controls:
		var candidate: Button = control as Button
		if candidate == null or candidate == focused or candidate.disabled:
			continue
		if candidate.is_hovered() or _type_of(candidate, &"Button") != _type_of(focused, &"Button"):
			continue
		other = candidate
		break
	var focus: UiButtonBox = focused.get_theme_stylebox(&"focus") as UiButtonBox
	if other == null and alone:
		var own_marker: float = _peak_luminance(
			image,
			_get_marker_center(focus, focused.get_global_rect()),
		)
		var own_rim: float = _peak_luminance(
			image,
			_get_rim_point(focus, focused.get_global_rect()),
		)
		metrics["%s_pixel_focus" % shot] = "unica entrada: flecha %.2f  borde %.2f" % [
			own_marker,
			own_rim,
		]
		_expect(
			own_marker >= MIN_MARK_LUMINANCE and own_rim >= MIN_MARK_LUMINANCE,
			"%s: no se ven la flecha (%.2f) o el borde (%.2f) de la entrada con el foco"
			% [shot, own_marker, own_rim],
		)
		return
	if other == null:
		_problems.append("%s: no hay otra entrada con la que comparar la del foco" % shot)
		return
	var focus_fill: float = _median_luminance(image, focused.get_global_rect())
	var other_fill: float = _median_luminance(image, other.get_global_rect())
	var marker: float = _peak_luminance(image, _get_marker_center(focus, focused.get_global_rect()))
	var marker_other: float = _peak_luminance(
		image,
		_get_marker_center(focus, other.get_global_rect()),
	)
	var rim: float = _peak_luminance(image, _get_rim_point(focus, focused.get_global_rect()))
	var rim_other: float = _peak_luminance(image, _get_rim_point(focus, other.get_global_rect()))
	metrics["%s_pixel_focus" % shot] = (
		"relleno %.3f contra %.3f ('%s')  flecha %.2f / %.2f  borde %.2f / %.2f"
		% [focus_fill, other_fill, other.text.strip_edges(), marker, marker_other, rim, rim_other]
	)
	_expect(
		focus_fill >= other_fill * MIN_PIXEL_FOCUS_RATIO,
		"%s: en pixeles la entrada con foco (%.3f) no destaca sobre otra (%.3f)"
		% [shot, focus_fill, other_fill],
	)
	_expect(
		marker >= MIN_MARK_LUMINANCE and marker_other <= MAX_BLANK_LUMINANCE,
		"%s: la flecha del foco no se ve solo en su entrada (%.2f / %.2f)"
		% [shot, marker, marker_other],
	)
	_expect(
		rim >= MIN_MARK_LUMINANCE and rim_other <= MAX_BLANK_LUMINANCE,
		"%s: la entrada con foco no se ve mas grande (%.2f / %.2f)" % [shot, rim, rim_other],
	)


func _get_marker_center(box: UiButtonBox, rect: Rect2) -> Vector2:
	var points: PackedVector2Array = box.get_marker_points(rect)
	if points.size() != 3:
		return rect.get_center()
	return (points[0] + points[1] + points[2]) / 3.0


## Un punto de lo que la entrada con foco pinta por fuera de su rectangulo, a la izquierda.
func _get_rim_point(box: UiButtonBox, rect: Rect2) -> Vector2:
	var painted: Rect2 = box.get_box(rect)
	return Vector2(painted.position.x + 3.0, rect.get_center().y)


## Luminancias (0-1) de los pixeles de un rectangulo de la pantalla, ordenadas de menor a mayor.
func _get_luminances(image: Image, rect: Rect2) -> PackedFloat32Array:
	var pixels: Rect2 = get_viewport().get_final_transform() * rect
	var from: Vector2i = Vector2i(ceili(pixels.position.x), ceili(pixels.position.y))
	var to: Vector2i = Vector2i(floori(pixels.end.x), floori(pixels.end.y))
	from = from.clamp(Vector2i.ZERO, image.get_size())
	to = to.clamp(Vector2i.ZERO, image.get_size())
	var found: PackedFloat32Array = PackedFloat32Array()
	for y: int in range(from.y, to.y):
		for x: int in range(from.x, to.x):
			found.append(BackdropDesign.luminance(image.get_pixel(x, y)))
	found.sort()
	return found


## Texto sobre un relleno que ocupa casi todo el rectangulo (un boton, una fila): el relleno es la
## mediana y el texto, lo que mas se aparta de ella.
func _pixel_contrast_inside(image: Image, rect: Rect2) -> float:
	var values: PackedFloat32Array = _get_luminances(image, rect)
	if values.size() < 16:
		return INF
	@warning_ignore("integer_division")
	var fill: float = values[values.size() / 2]
	var darkest: float = values[0]
	var lightest: float = values[values.size() - 1]
	return maxf((fill + 0.05) / (darkest + 0.05), (lightest + 0.05) / (fill + 0.05))


## Texto claro sobre un fondo oscuro que lo rodea: el fondo es el decil mas oscuro del rectangulo.
func _pixel_contrast_around(image: Image, rect: Rect2) -> float:
	var values: PackedFloat32Array = _get_luminances(image, rect)
	if values.size() < 16:
		return INF
	@warning_ignore("integer_division")
	var behind: float = values[values.size() / 10]
	return (values[values.size() - 1] + 0.05) / (behind + 0.05)


func _median_luminance(image: Image, rect: Rect2) -> float:
	var values: PackedFloat32Array = _get_luminances(image, rect)
	if values.is_empty():
		return 0.0
	@warning_ignore("integer_division")
	return values[values.size() / 2]


## La luminancia mas alta en el pixel de un punto de la pantalla y en sus ocho vecinos.
func _peak_luminance(image: Image, point: Vector2) -> float:
	var center: Vector2 = get_viewport().get_final_transform() * point
	var peak: float = 0.0
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var at: Vector2i = Vector2i(floori(center.x) + dx, floori(center.y) + dy)
			if Rect2i(Vector2i.ZERO, image.get_size()).has_point(at):
				peak = maxf(peak, BackdropDesign.luminance(image.get_pixelv(at)))
	return peak


## La imagen del frame que se esta dibujando, ya en sRGB (con HDR 2D el viewport guarda lineal).
func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if get_viewport().use_hdr_2d:
		return ShotImage.to_srgb8(image)
	image.convert(Image.FORMAT_RGB8)
	return image


func _save_image(image: Image, shot_name: String) -> void:
	var folder: String = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(
		"shots/menus"
	)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("%s.png" % shot_name)
	var error: Error = image.save_png(path)
	if error != OK:
		_problems.append("no se pudo guardar %s (error %d)" % [path, error])
	metrics["shot_%s" % shot_name] = path

# --- Ayudas ---


## El rectangulo de 1920x1080 centrado en la pantalla: sin ventana el viewport es mas alto, y las
## pantallas, que van centradas, se miden contra el tamano de verdad.
func _get_frame() -> Rect2:
	var view: Rect2 = get_viewport().get_visible_rect()
	return Rect2(view.get_center() - FRAME * 0.5, FRAME)


func _gap_to_edge(rect: Rect2) -> float:
	var frame: Rect2 = _get_frame()
	return minf(
		minf(rect.position.x - frame.position.x, rect.position.y - frame.position.y),
		minf(frame.end.x - rect.end.x, frame.end.y - rect.end.y),
	)


## Controles que ocupan un sitio propio (no los fondos a pantalla completa ni quien solo centra).
func _takes_room(control: Control) -> bool:
	if control is MenuBackdrop or control is MenuBlur or control is CenterContainer:
		return false
	return (
		_is_text(control) or control is PanelContainer or control is BoxContainer
		or control is ColorRect or control is LevelPreview or control is Range
	)


func _is_text(control: Control) -> bool:
	return control is Label or control is Button or control is LineEdit


func _has_button_above(control: Control) -> bool:
	var node: Control = control.get_parent() as Control
	while node != null:
		if node is Button:
			return true
		node = node.get_parent() as Control
	return false


func _type_of(control: Control, base: StringName) -> StringName:
	return control.theme_type_variation if control.theme_type_variation != &"" else base


func _text_of(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	if control is LineEdit:
		return (control as LineEdit).text
	return ""


func _describe(control: Control) -> String:
	var text: String = _text_of(control).strip_edges().replace("\n", " ")
	return text.left(40) if not text.is_empty() else String(control.name)


func _count_focused(root: Control) -> int:
	var controls: Array[Control] = []
	_collect(root, controls)
	var count: int = 0
	for control: Control in controls:
		if control.has_focus():
			count += 1
	return count


func _note_contrast(value: float, what: String) -> void:
	_lowest_contrast = minf(_lowest_contrast, value)
	if value < MIN_CONTRAST:
		_problems.append("%s contrasta %.2f (minimo %.1f)" % [what, value, MIN_CONTRAST])


## Pulsa `key` hasta que el foco este en la entrada `text` (`focused_text` dice donde esta).
func _focus_entry(focused_text: Callable, text: String, key: Key) -> void:
	for attempt: int in MAX_STEPS_TO_ENTRY:
		var now: String = focused_text.call()
		if now == text:
			return
		await _tap_key(key)
	var last: String = focused_text.call()
	if last != text:
		await _abort("no se llega a la entrada '%s' (el foco esta en '%s')" % [text, last])


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= WAIT_TICKS:
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe()],
			)
		await stepped
		waited += 1


func _close() -> void:
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked
