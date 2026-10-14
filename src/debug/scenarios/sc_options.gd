extends Scenario
## Pantalla de opciones y ajustes guardados, con teclas y botones de mando simulados que entran por
## Input (el mismo camino que un dispositivo de verdad). La semilla elige que se hace:
##   --seed=1   borra el archivo de ajustes, comprueba los valores por defecto y los tres buses, abre
##              el menu, entra en "Opciones", recorre todas las filas (teclado y despues cruceta de
##              un mando), cambia todos los valores y sale de tres formas (Esc, B y "Volver"). Al
##              acabar, el archivo guarda los valores de FINAL.
##   --seed=2   otro proceso, despues del 1: arranca con el mismo archivo y debe encontrar FINAL
##              en los ajustes, en los buses y en lo que muestra la pantalla.
##   --seed=3   la pantalla abierta y quieta, para la captura (-Visual) y para comprobar que nada
##              se sale ni se pisa. No toca ningun archivo.
## El archivo es el de --settings-file (asi lo lee Main al arrancar, como en el juego); sin ese
## argumento, .out/settings/options_scenario.cfg, junto a la carpeta de --out.
## La ventana de verdad no se cambia (pantalla completa y vsync solo se guardan) salvo con
## --real-window, que ademas comprueba el modo de la ventana (solo tiene sentido con -Visual; como
## deja la ventana sin vsync, el juego dibuja miles de frames por segundo y hay que dar margen al
## --quit-after del lanzador: -Seconds 900).
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const KEY_TICKS: int = 4
const GAP_TICKS: int = 6
const REACT_TICKS: int = 20
const WINDOW_TICKS: int = 90
const SHOT_HOLD_TICKS: int = 60
const PAD_DEVICE: int = 0
const DB_EXACT: float = 0.01
const HALF_DB: float = -6.0
const HALF_DB_TOLERANCE: float = 1.0
const DEFAULT_TEXT: String = "master_volume=80 sfx_volume=100 music_volume=70 fullscreen=0 vsync=1 screen_shake=100 show_help=1 glow=1 pad_deadzone=25"
const FINAL_TEXT: String = "master_volume=65 sfx_volume=90 music_volume=85 fullscreen=0 vsync=0 screen_shake=70 show_help=0 glow=1 pad_deadzone=25"
const MENU_OPTION: String = "Opciones"
const DOWNS_TO_OPTIONS: int = 3
const FALLBACK_FILE: String = "settings/options_scenario.cfg"

var _main: Main = null
var _menu: MainMenu = null
var _options: Options = null
var _path: String = ""
var _real_window: bool = false
## Ticks con la pantalla abierta en los que no habia exactamente una fila con el foco.
var _focus_faults: int = 0
var _open_ticks: int = 0
## El guion ha quitado el foco a proposito: esos ticks no cuentan como fallo.
var _focus_released: bool = false
var _closed_signals: int = 0
var _changes: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 3000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_real_window = CmdArgs.has_flag("real-window")
	Settings.window_changes_enabled = _real_window
	_path = CmdArgs.get_string(Settings.ARG_FILE)
	metrics["settings_file_from_args"] = not _path.is_empty()
	if _path.is_empty():
		_path = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(FALLBACK_FILE)
	metrics["real_window"] = _real_window
	if seed_value == 2:
		_run_verify()
	elif seed_value == 3:
		_run_shot()
	else:
		_run_change()


func step(_tick: int) -> void:
	if is_done():
		return
	if _options != null and _options.is_open():
		_open_ticks += 1
		if _options.get_focused_row_count() != 1 and not _focus_released:
			_focus_faults += 1
	stepped.emit()

# --- Guiones ---


func _run_change() -> void:
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)
	_expect(not FileAccess.file_exists(_path), "no se pudo borrar %s" % _path)
	Settings.boot(_path)
	_expect(Settings.get_storage_path() == _path, "los ajustes no usan el archivo pedido")
	_expect(
		Settings.describe() == DEFAULT_TEXT,
		"sin archivo los ajustes son '%s'" % Settings.describe(),
	)
	_check_buses("por defecto")
	metrics["default_bus_db"] = _describe_buses()
	await _open_menu()

	# --- Teclado ---
	await _enter_options_with_key()
	_check_layout()
	var keys: Array[StringName] = _options.get_row_keys()
	metrics["rows"] = keys.size()
	for index: int in range(1, keys.size()):
		await _tap_key(KEY_DOWN)
		_expect_focus(keys[index], "bajando con el teclado")
	await _tap_key(KEY_DOWN)
	_expect_focus(keys[0], "abajo desde la ultima fila")
	await _tap_key(KEY_UP)
	_expect_focus(Options.BACK, "arriba desde la primera fila")
	await _tap_key(KEY_DOWN)
	_expect_focus(Settings.MASTER_VOLUME, "de vuelta arriba")
	# Izquierda y derecha no mueven el foco: cambian el valor.
	await _press(KEY_LEFT, 3)
	_expect_value(Settings.MASTER_VOLUME, 65)
	_expect_focus(Settings.MASTER_VOLUME, "tras cambiar el valor")
	_check_buses("volumen general a 65")
	await _tap_key(KEY_DOWN)
	await _press(KEY_LEFT, 2)
	_expect_value(Settings.SFX_VOLUME, 90)
	_check_buses("efectos a 90")
	# Musica: hasta el tope (no pasa de 100), a la mitad, a cero (no baja de 0) y al valor final.
	await _tap_key(KEY_DOWN)
	_expect_focus(Settings.MUSIC_VOLUME, "en la fila de la musica")
	await _press(KEY_RIGHT, 8)
	_expect_value(Settings.MUSIC_VOLUME, 100)
	metrics["music_db_at_100"] = snappedf(_bus_db(Settings.BUS_MUSIC), 0.001)
	_expect(absf(_bus_db(Settings.BUS_MUSIC)) <= DB_EXACT, "a 100 el bus no esta a 0 dB")
	await _press(KEY_LEFT, 10)
	_expect_value(Settings.MUSIC_VOLUME, 50)
	metrics["music_db_at_50"] = snappedf(_bus_db(Settings.BUS_MUSIC), 0.001)
	_expect(
		absf(_bus_db(Settings.BUS_MUSIC) - HALF_DB) <= HALF_DB_TOLERANCE,
		"a 50 el bus esta a %.2f dB (se esperaba %.0f +/- %.0f)"
		% [_bus_db(Settings.BUS_MUSIC), HALF_DB, HALF_DB_TOLERANCE],
	)
	_expect(not _bus_muted(Settings.BUS_MUSIC), "a 50 el bus esta silenciado")
	await _press(KEY_LEFT, 12)
	_expect_value(Settings.MUSIC_VOLUME, 0)
	metrics["music_muted_at_0"] = _bus_muted(Settings.BUS_MUSIC)
	_expect(_bus_muted(Settings.BUS_MUSIC), "a 0 el bus no esta silenciado")
	await _press(KEY_RIGHT, 17)
	_expect_value(Settings.MUSIC_VOLUME, 85)
	_expect(not _bus_muted(Settings.BUS_MUSIC), "al subir de 0 el bus sigue silenciado")
	_check_buses("musica a 85")
	# Pantalla completa: Enter la pone y Enter la quita.
	await _tap_key(KEY_DOWN)
	_expect_focus(Settings.FULLSCREEN, "en la fila de pantalla completa")
	await _tap_key(KEY_ENTER)
	_expect_value(Settings.FULLSCREEN, 1)
	await _check_window(true)
	await _tap_key(KEY_ENTER)
	_expect_value(Settings.FULLSCREEN, 0)
	await _check_window(false)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_SPACE)
	_expect_value(Settings.VSYNC, 0)
	if _real_window and DisplayServer.get_name() != "headless":
		var vsync_mode: DisplayServer.VSyncMode = DisplayServer.window_get_vsync_mode()
		metrics["window_vsync_mode_off"] = int(vsync_mode)
		_expect(vsync_mode == DisplayServer.VSYNC_DISABLED, "la ventana sigue con vsync")
	await _tap_key(KEY_DOWN)
	await _press(KEY_LEFT, 3)
	_expect_value(Settings.SCREEN_SHAKE, 70)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_RIGHT)
	_expect_value(Settings.SHOW_HELP, 0)
	_expect(
		_options.describe_row(Settings.SHOW_HELP) == "Ayuda en pantalla | No",
		"la fila de la ayuda dice '%s'" % _options.describe_row(Settings.SHOW_HELP),
	)
	# El foco perdido vuelve solo a la fila que lo tenia.
	_focus_released = true
	get_viewport().gui_release_focus()
	await _wait(REACT_TICKS)
	_focus_released = false
	_expect_focus(Settings.SHOW_HELP, "tras perder el foco")
	_expect(not FileAccess.file_exists(_path), "los ajustes se guardaron antes de salir")
	await _tap_key(KEY_ESCAPE)
	_expect_closed("con Esc", 1)
	_expect(FileAccess.file_exists(_path), "al salir no se guardo %s" % _path)
	_expect(Settings.describe() == FINAL_TEXT, "tras el teclado: '%s'" % Settings.describe())

	# --- Mando: cruceta, A y B ---
	await _tap_pad(JOY_BUTTON_A)
	await _wait(REACT_TICKS)
	_expect(_options.is_open(), "A sobre 'Opciones' no abre la pantalla")
	_expect_focus(Settings.MASTER_VOLUME, "al abrir con el mando")
	for index: int in keys.size():
		var key: StringName = keys[index]
		_expect_focus(key, "bajando con la cruceta")
		if Options.is_setting(key):
			await _change_and_restore_with_pad(key)
		await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	_expect_focus(keys[0], "cruceta abajo desde la ultima fila")
	await _tap_pad(JOY_BUTTON_DPAD_UP)
	_expect_focus(Options.BACK, "cruceta arriba desde la primera fila")
	await _tap_pad(JOY_BUTTON_B)
	_expect_closed("con B", 2)
	_expect(Settings.describe() == FINAL_TEXT, "tras el mando: '%s'" % Settings.describe())

	# --- "Volver" ---
	await _tap_key(KEY_ENTER)
	await _wait(REACT_TICKS)
	_expect(_options.is_open(), "Enter sobre 'Opciones' no abre la pantalla otra vez")
	await _tap_key(KEY_UP)
	_expect_focus(Options.BACK, "en la fila Volver")
	await _tap_key(KEY_ENTER)
	_expect_closed("con Volver", 3)

	# Lo guardado se lee igual en este mismo proceso (entre procesos lo comprueba --seed=2).
	var saved: String = FileAccess.get_file_as_string(_path)
	metrics["file_has_version"] = saved.contains("version=%d" % Settings.VERSION)
	_expect(saved.contains("version=%d" % Settings.VERSION), "el archivo no dice su version")
	Settings.reread()
	_expect(Settings.describe() == FINAL_TEXT, "releido: '%s'" % Settings.describe())
	_check_buses("al final")
	_finish()


func _run_verify() -> void:
	_expect(FileAccess.file_exists(_path), "no existe %s: corre antes --seed=1" % _path)
	if CmdArgs.get_string(Settings.ARG_FILE).is_empty():
		Settings.boot(_path)
	# Con --settings-file no se relee: lo que hay es lo que cargo Main al arrancar.
	_expect(Settings.get_storage_path() == _path, "los ajustes no salen de %s" % _path)
	_expect(
		Settings.get_loaded_version() == Settings.VERSION,
		"version leida %d" % Settings.get_loaded_version(),
	)
	_expect(
		Settings.describe() == FINAL_TEXT,
		"en otro proceso los ajustes son '%s'" % Settings.describe(),
	)
	_check_buses("al arrancar con el archivo")
	metrics["loaded_bus_db"] = _describe_buses()
	await _open_menu()
	await _enter_options_with_key()
	var shown: PackedStringArray = PackedStringArray()
	for key: StringName in Settings.KEYS:
		shown.append(_options.describe_row(key))
		var expected: String = "%s | %s" % [
			Options.LABELS[key],
			Options.format_value(key, Settings.get_value(key)),
		]
		_expect(
			_options.describe_row(key) == expected,
			"la fila dice '%s'" % _options.describe_row(key),
		)
	metrics["shown"] = " ; ".join(shown)
	var before: String = FileAccess.get_file_as_string(_path)
	await _tap_key(KEY_ESCAPE)
	_expect_closed("con Esc", 1)
	_expect(
		FileAccess.get_file_as_string(_path) == before,
		"salir sin cambios reescribio el archivo",
	)
	_finish()


func _run_shot() -> void:
	Settings.use_memory()
	await _open_menu()
	await _enter_options_with_key()
	await _press(KEY_DOWN, 2)
	await _press(KEY_LEFT, 4)
	_expect_value(Settings.MUSIC_VOLUME, 50)
	await _wait(SHOT_HOLD_TICKS)
	_check_layout()
	_expect(_options.is_open(), "la pantalla de opciones no esta a la vista")
	# La captura la toma el harness al terminar, con la pantalla todavia abierta.
	_finish()

# --- Pasos ---


func _open_menu() -> void:
	_main.open_menu()
	await _wait(REACT_TICKS)
	_menu = _main.get_menu()
	if _menu == null or not _menu.visible:
		_problems.append("no se abre el menu")
		_finish()
		# La corrutina que llamo se queda parada para siempre: el escenario ya esta cerrado.
		await parked
	_options = _menu.get_options()
	_options.closed.connect(_on_options_closed)
	_options.value_changed.connect(_on_value_changed)
	_expect(not _options.is_open(), "las opciones estan abiertas al abrir el menu")
	_expect(
		_menu.get_focused_text() == "Jugar en este PC",
		"el foco del menu empieza en '%s'" % _menu.get_focused_text(),
	)


## Baja hasta "Opciones" con la tecla de abajo y entra con Enter.
func _enter_options_with_key() -> void:
	await _press(KEY_DOWN, DOWNS_TO_OPTIONS)
	_expect(
		_menu.get_focused_text() == MENU_OPTION,
		"con %d abajo el foco esta en '%s'" % [DOWNS_TO_OPTIONS, _menu.get_focused_text()],
	)
	await _tap_key(KEY_ENTER)
	await _wait(REACT_TICKS)
	_expect(_options.is_open(), "Enter sobre 'Opciones' no abre la pantalla")
	_expect(_menu.get_focused_text().is_empty(), "con las opciones abiertas el menu tiene el foco")
	_expect_focus(Settings.MASTER_VOLUME, "al abrir")


## Con el mando: cambia el ajuste de la fila con foco y lo deja como estaba. Un porcentaje, con
## derecha e izquierda de la cruceta (o al reves si ya esta en el tope); un interruptor, con A y
## con la cruceta.
func _change_and_restore_with_pad(key: StringName) -> void:
	var before: int = Settings.get_value(key)
	var changes_before: int = _changes
	if Settings.is_toggle(key):
		await _tap_pad(JOY_BUTTON_A)
		_expect_value(key, 1 - before)
		await _tap_pad(JOY_BUTTON_DPAD_LEFT)
		_expect_value(key, before)
	else:
		var step: int = Options.STEPS[key]
		var up_first: bool = before + step <= Settings.PERCENT_MAX
		var first: JoyButton = JOY_BUTTON_DPAD_RIGHT if up_first else JOY_BUTTON_DPAD_LEFT
		var second: JoyButton = JOY_BUTTON_DPAD_LEFT if up_first else JOY_BUTTON_DPAD_RIGHT
		await _tap_pad(first)
		_expect_value(key, before + (step if up_first else -step))
		await _tap_pad(second)
		_expect_value(key, before)
	_expect(_changes == changes_before + 2, "el mando no cambio dos veces %s" % key)
	_expect_focus(key, "tras cambiar con el mando")


## Con --real-window: la ventana de verdad esta (o no) a pantalla completa.
func _check_window(expect_full: bool) -> void:
	if not _real_window or DisplayServer.get_name() == "headless":
		return
	await _wait(WINDOW_TICKS)
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_full: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN
	metrics["window_mode_full_%s" % expect_full] = int(mode)
	metrics["window_size_full_%s" % expect_full] = str(DisplayServer.window_get_size())
	_expect(is_full == expect_full, "modo de ventana %d con fullscreen=%s" % [mode, expect_full])

# --- Comprobaciones ---


## Los tres buses existen y tienen el volumen de su ajuste; a 0, silenciados.
func _check_buses(moment: String) -> void:
	for key: StringName in Settings.VOLUME_BUSES:
		var bus_name: StringName = Settings.VOLUME_BUSES[key]
		var bus: int = AudioServer.get_bus_index(bus_name)
		if bus < 0:
			_problems.append("%s: no existe el bus %s" % [moment, bus_name])
			continue
		var percent: int = Settings.get_value(key)
		var expected: float = Settings.volume_to_db(percent)
		if absf(AudioServer.get_bus_volume_db(bus) - expected) > DB_EXACT:
			_problems.append(
				"%s: el bus %s esta a %.2f dB (se esperaba %.2f)"
				% [moment, bus_name, AudioServer.get_bus_volume_db(bus), expected],
			)
		if AudioServer.is_bus_mute(bus) != (percent == 0):
			_problems.append("%s: silencio del bus %s mal puesto" % [moment, bus_name])
	metrics["bus_count"] = AudioServer.bus_count


func _describe_buses() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for bus_name: StringName in [Settings.BUS_MASTER, Settings.BUS_SFX, Settings.BUS_MUSIC]:
		parts.append("%s=%.2f" % [bus_name, _bus_db(bus_name)])
	return " ".join(parts)


func _bus_db(bus_name: StringName) -> float:
	var bus: int = AudioServer.get_bus_index(bus_name)
	return AudioServer.get_bus_volume_db(bus) if bus >= 0 else NAN


func _bus_muted(bus_name: StringName) -> bool:
	var bus: int = AudioServer.get_bus_index(bus_name)
	return bus >= 0 and AudioServer.is_bus_mute(bus)


## Titulo, filas y ayuda caben en la pantalla y no se pisan; en cada fila caben el nombre y el
## valor sin tocarse.
func _check_layout() -> void:
	var view: Rect2 = _options.get_viewport_rect()
	metrics["viewport"] = "%dx%d" % [roundi(view.size.x), roundi(view.size.y)]
	var controls: Array[Control] = []
	_collect(_options, controls)
	metrics["text_controls"] = controls.size()
	# Titulo, una por fila, la ayuda, el rotulo "Nombre" de la esquina (4g) y, del director de armas, su
	# rotulo y el boton con el modo.
	if controls.size() != _options.get_row_keys().size() + 5:
		_problems.append(
			"hay %d textos (titulo, filas, ayuda, nombre y director)" % controls.size()
		)
	for index: int in controls.size():
		var control: Control = controls[index]
		var rect: Rect2 = control.get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			_problems.append("'%s' no ocupa sitio" % control.name)
		if not view.encloses(rect):
			_problems.append("'%s' se sale de la pantalla: %s" % [control.name, rect])
		var needed: Vector2 = control.get_combined_minimum_size()
		if needed.x > rect.size.x + 0.5 or needed.y > rect.size.y + 0.5:
			_problems.append("'%s' no cabe en su sitio" % control.name)
		for other_index: int in range(index + 1, controls.size()):
			if rect.grow(-1.0).intersects(controls[other_index].get_global_rect().grow(-1.0)):
				_problems.append("'%s' pisa a '%s'" % [control.name, controls[other_index].name])
		var button: Button = control as Button
		var value: Label = control.get_node_or_null("Value") as Label
		if button == null or value == null:
			continue
		if not rect.encloses(value.get_global_rect()):
			_problems.append("el valor de '%s' se sale de su fila" % control.name)
		var used: float = (
			button.get_minimum_size().x + value.get_minimum_size().x + Options.VALUE_MARGIN
		)
		if used > rect.size.x:
			_problems.append("en '%s' el nombre y el valor se pisan" % control.name)


## Etiquetas y botones visibles bajo `root`, en orden de arbol (sin entrar en los botones).
func _collect(root: Control, found: Array[Control]) -> void:
	for child: Node in root.get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		if control is Label or control is Button:
			found.append(control)
		else:
			_collect(control, found)


func _expect_focus(key: StringName, moment: String) -> void:
	if _options.get_focused_key() != key:
		_problems.append(
			"%s el foco esta en '%s' (se esperaba '%s')" % [moment, _options.get_focused_key(), key]
		)


func _expect_value(key: StringName, expected: int) -> void:
	if Settings.get_value(key) != expected:
		_problems.append("%s vale %d (se esperaba %d)" % [key, Settings.get_value(key), expected])
	var shown: String = "%s | %s" % [Options.LABELS[key], Options.format_value(key, expected)]
	if _options.describe_row(key) != shown:
		_problems.append("la fila muestra '%s'" % _options.describe_row(key))


## La pantalla se cerro, se ve el menu y el foco esta en "Opciones".
func _expect_closed(how: String, closed_signals: int) -> void:
	_expect(not _options.is_open(), "%s no se cierra la pantalla" % how)
	_expect(_closed_signals == closed_signals, "%s: %d avisos de cierre" % [how, _closed_signals])
	_expect(_menu.visible, "%s no se ve el menu" % how)
	_expect(
		_menu.get_focused_text() == MENU_OPTION,
		"%s el foco queda en '%s'" % [how, _menu.get_focused_text()],
	)


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Entrada, avance y cierre ---


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _press(key: Key, times: int) -> void:
	for index: int in times:
		await _tap_key(key)


func _tap_pad(button: JoyButton) -> void:
	DebugInput.simulate_joy_button(PAD_DEVICE, button, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_joy_button(PAD_DEVICE, button, false)
	await _wait(GAP_TICKS)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _on_options_closed() -> void:
	_closed_signals += 1


func _on_value_changed(_key: StringName) -> void:
	_changes += 1


func _finish() -> void:
	if is_done():
		return
	metrics["open_ticks"] = _open_ticks
	metrics["focus_faults"] = _focus_faults
	metrics["changes"] = _changes
	metrics["settings"] = Settings.describe()
	metrics["settings_file"] = _path
	_expect(_focus_faults == 0, "%d ticks sin una fila con el foco" % _focus_faults)
	_expect(_open_ticks > 0, "la pantalla de opciones no llego a abrirse")
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))
