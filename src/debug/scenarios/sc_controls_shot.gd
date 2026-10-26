extends Scenario
## La pantalla "Controles", por el camino de las teclas y para mirarla en una captura (-Visual). La
## semilla elige desde donde se llega:
##   --seed=1   menu principal -> Opciones -> Controles (flechas y Enter). Captura con la tabla a la
##              vista; despues Esc vuelve a las opciones (con el foco en "Controles") y otro Esc, al
##              menu
##   --seed=2   en plena partida: Esc (menu de la partida) -> Opciones -> Controles. Mientras tanto
##              el jugador no recibe entrada; un Start de mando lo cierra todo de golpe
## En los dos casos: la tabla cabe en pantalla, ningun texto pisa a otro y siempre hay un foco.

signal stepped

const KEY_TICKS: int = 5
const GAP_TICKS: int = 8
const REACT_TICKS: int = 20
const WAIT_TICKS: int = 1200
const SHOT_HOLD_TICKS: int = 60
const PAD_DEVICE: int = 0
const MENU_OPTION: String = "Opciones"

var _main: Main = null
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 1500


func setup() -> void:
	_main = get_tree().current_scene as Main
	if seed_value == 2:
		_run_in_match()
	else:
		_run_from_menu()


func step(_tick: int) -> void:
	if not is_done():
		stepped.emit()


func _run_from_menu() -> void:
	_main.start_from_args()
	var menu: MainMenu = _main.get_menu()
	await _wait(REACT_TICKS)
	for tries: int in 6:
		if menu.get_focused_text() == MENU_OPTION:
			break
		await _tap_key(KEY_DOWN)
	_expect(menu.get_focused_text() == MENU_OPTION, "no se llega a 'Opciones' en el menu")
	await _tap_key(KEY_ENTER)
	var options: Options = menu.get_options()
	_expect(options.is_open(), "Enter sobre 'Opciones' no abre las opciones")
	await _open_controls(options)
	await _wait(SHOT_HOLD_TICKS)
	_check_table(options)
	await _tap_key(KEY_ESCAPE)
	_expect(not options.get_controls().is_open(), "Esc no cierra la tabla de controles")
	_expect(options.is_open(), "Esc cerro tambien las opciones")
	_expect(
		options.get_focused_key() == Options.CONTROLS,
		"al cerrar la tabla el foco queda en '%s'" % options.get_focused_key(),
	)
	await _tap_key(KEY_ESCAPE)
	_expect(not options.is_open(), "el segundo Esc no cierra las opciones")
	_expect(menu.get_focused_text() == MENU_OPTION, "el foco no vuelve a 'Opciones' del menu")
	_close()


func _run_in_match() -> void:
	_main.enable_quick()
	_main.start_local_game()
	await _wait_until(_is_playing, WAIT_TICKS, "que empiece la partida")
	await _wait(REACT_TICKS)
	var menu: MatchMenu = _main.get_match_menu()
	await _tap_key(KEY_ESCAPE)
	_expect(menu.is_open(), "Esc no abre el menu de la partida")
	# Seguir > Reiniciar ronda > Opciones.
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_DOWN)
	_expect(
		menu.get_focused_text() == MatchMenu.TEXT_OPTIONS,
		"abajo dos veces no lleva a 'Opciones'",
	)
	await _tap_key(KEY_ENTER)
	var options: Options = menu.get_options()
	_expect(options.is_open(), "Enter sobre 'Opciones' no abre las opciones")
	await _open_controls(options)
	_expect(_main.get_router().suspended, "con la tabla abierta el jugador recibe entrada")
	_expect(
		menu.get_focused_count() == 1,
		"con la tabla abierta hay %d focos" % menu.get_focused_count(),
	)
	await _wait(SHOT_HOLD_TICKS)
	_check_table(options)
	# Start cierra el menu entero, con la tabla y las opciones dentro.
	DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_START, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_START, false)
	await _wait(GAP_TICKS)
	_expect(not menu.is_open(), "Start no cierra el menu de la partida")
	_expect(not options.is_open() and not options.get_controls().is_open(), "queda algo abierto")
	_expect(not _main.get_router().suspended, "cerrado el menu, la entrada sigue en suspenso")
	_close()


## Baja hasta la fila "Controles" de las opciones y entra con Enter.
func _open_controls(options: Options) -> void:
	for tries: int in options.get_row_keys().size():
		if options.get_focused_key() == Options.CONTROLS:
			break
		await _tap_key(KEY_DOWN)
	_expect(options.get_focused_key() == Options.CONTROLS, "no se llega a la fila 'Controles'")
	await _tap_key(KEY_ENTER)
	var controls: ControlsScreen = options.get_controls()
	_expect(controls.is_open(), "Enter sobre 'Controles' no abre la tabla")
	_expect(controls.has_focus_inside(), "la tabla no tiene el foco")
	_expect(
		options.get_focused_row_count() == 1,
		"con la tabla abierta no hay un foco (y solo uno)",
	)


## La tabla esta a la vista, cabe en pantalla y ningun texto pisa a otro.
func _check_table(options: Options) -> void:
	var controls: ControlsScreen = options.get_controls()
	if not controls.is_visible_in_tree():
		_problems.append("la tabla de controles no esta a la vista")
		return
	var view: Rect2 = Rect2(Vector2.ZERO, controls.get_viewport_rect().size)
	var rects: Array[Rect2] = controls.get_text_rects()
	metrics["viewport"] = "%dx%d" % [roundi(view.size.x), roundi(view.size.y)]
	metrics["texts"] = rects.size()
	metrics["rows"] = ControlsScreen.get_row_count()
	metrics["attack_row"] = "%s | %s | %s" % [
		ControlsScreen.find_binding("Atacar", 1),
		ControlsScreen.find_binding("Atacar", 2),
		ControlsScreen.find_binding("Atacar", 3),
	]
	var lowest: float = 0.0
	var widest: float = 0.0
	for index: int in rects.size():
		var rect: Rect2 = rects[index]
		lowest = maxf(lowest, rect.end.y)
		widest = maxf(widest, rect.end.x)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			_problems.append("el texto %d no ocupa nada" % index)
		if not view.encloses(rect):
			_problems.append("el texto %d se sale de la pantalla: %s" % [index, rect])
		for other: int in range(index + 1, rects.size()):
			if rect.intersects(rects[other]):
				_problems.append("los textos %d y %d se pisan" % [index, other])
	metrics["lowest_text_px"] = snappedf(lowest, 0.1)
	metrics["rightmost_text_px"] = snappedf(widest, 0.1)


func _is_playing() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	for tick: int in timeout_ticks:
		if condition.call():
			return
		await stepped
	_problems.append("no llego %s en %d ticks" % [what, timeout_ticks])


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _close() -> void:
	if is_done():
		return
	for key: Key in [KEY_DOWN, KEY_ENTER, KEY_ESCAPE]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_DEVICE)
	finish(_problems.is_empty(), "; ".join(_problems))
