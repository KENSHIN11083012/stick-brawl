extends GutTest
## Pantalla de opciones: filas, foco, cambio de valores con las acciones ui_* (que entran por el
## viewport, como las de un teclado o un mando) y guardado al salir.

var _options: Options = null
var _path: String = ""
var _closed: int = 0
var _changed: PackedStringArray = PackedStringArray()


func before_each() -> void:
	_path = ProjectSettings.globalize_path("res://").path_join(".out/tests/settings/options.cfg")
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)
	Settings.boot(_path)
	_closed = 0
	_changed.clear()
	_options = Options.new()
	add_child_autofree(_options)
	_options.closed.connect(_on_closed)
	_options.value_changed.connect(_on_value_changed)
	_options.open()


func after_each() -> void:
	Settings.use_memory()


func test_rows_are_the_settings_plus_back() -> void:
	var keys: Array[StringName] = _options.get_row_keys()
	assert_eq(keys.size(), Settings.KEYS.size() + 3)
	for index: int in Settings.KEYS.size():
		assert_eq(keys[index], Settings.KEYS[index])
		assert_true(Options.LABELS.has(keys[index]), "%s tiene nombre" % keys[index])
	assert_eq(keys[-2], Options.CONTROLS, "la penultima fila abre la tabla de controles")
	assert_eq(keys[-1], Options.BACK)
	assert_eq(_options.describe_row(Options.CONTROLS), "Controles | ")
	assert_eq(_options.describe_row(Settings.MASTER_VOLUME), "Volumen general | <  80  >")
	assert_eq(_options.describe_row(Settings.VSYNC), "Sincronizacion vertical | Si")
	assert_eq(_options.describe_row(Settings.FULLSCREEN), "Pantalla completa | No")
	assert_eq(_options.describe_row(Options.BACK), "Volver | ")


func test_every_percent_row_has_a_step() -> void:
	for key: StringName in Settings.KEYS:
		if not Settings.is_toggle(key):
			assert_true(Options.STEPS.has(key), "%s tiene paso" % key)
			assert_eq(100 % Options.STEPS[key], 0, "el paso de %s llega justo a 0 y a 100" % key)


func test_open_focuses_first_row_and_down_and_up_wrap() -> void:
	var keys: Array[StringName] = _options.get_row_keys()
	assert_true(_options.is_open())
	assert_eq(_options.get_focused_key(), keys[0])
	for index: int in range(1, keys.size()):
		_tap(&"ui_down")
		assert_eq(_options.get_focused_key(), keys[index], "abajo llega a %s" % keys[index])
		assert_eq(_options.get_focused_row_count(), 1)
	_tap(&"ui_down")
	assert_eq(_options.get_focused_key(), keys[0], "abajo desde la ultima da la vuelta")
	_tap(&"ui_up")
	assert_eq(_options.get_focused_key(), Options.BACK, "arriba desde la primera da la vuelta")
	_tap(&"ui_focus_next")
	assert_eq(_options.get_focused_key(), keys[0], "Tab recorre las mismas filas")


func test_left_and_right_change_a_percent_and_keep_the_focus() -> void:
	_tap(&"ui_left")
	assert_eq(Settings.get_master_volume(), 75)
	assert_eq(_options.describe_row(Settings.MASTER_VOLUME), "Volumen general | <  75  >")
	_tap(&"ui_right")
	_tap(&"ui_right")
	assert_eq(Settings.get_master_volume(), 85)
	assert_eq(_options.get_focused_key(), Settings.MASTER_VOLUME, "el foco no se mueve")
	assert_eq(" ".join(_changed), "master_volume master_volume master_volume")


func test_percent_stops_at_its_limits_without_notifying() -> void:
	for index: int in 10:
		_tap(&"ui_right")
	assert_eq(Settings.get_master_volume(), 100)
	assert_eq(_changed.size(), 4, "de 80 a 100 son 4 pasos; los demas no cambian nada")
	Settings.set_value(Settings.MASTER_VOLUME, 5)
	_changed.clear()
	_tap(&"ui_left")
	_tap(&"ui_left")
	assert_eq(Settings.get_master_volume(), 0)
	assert_eq(_changed.size(), 1)


func test_accept_does_not_change_a_percent() -> void:
	_tap(&"ui_accept")
	assert_eq(Settings.get_master_volume(), 80)
	assert_eq(_changed.size(), 0)
	assert_true(_options.is_open())


func test_accept_left_and_right_toggle_a_switch() -> void:
	_focus(Settings.VSYNC)
	_tap(&"ui_accept")
	assert_false(Settings.is_vsync_enabled(), "aceptar alterna")
	assert_eq(_options.describe_row(Settings.VSYNC), "Sincronizacion vertical | No")
	_tap(&"ui_left")
	assert_true(Settings.is_vsync_enabled(), "izquierda alterna")
	_tap(&"ui_right")
	assert_false(Settings.is_vsync_enabled(), "derecha alterna")
	assert_eq(_changed.size(), 3)
	assert_eq(_options.get_focused_key(), Settings.VSYNC)


func test_changes_apply_at_once_and_are_saved_on_leaving() -> void:
	_focus(Settings.SFX_VOLUME)
	for index: int in 10:
		_tap(&"ui_left")
	var bus: int = AudioServer.get_bus_index(Settings.BUS_SFX)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), -6.0, 1.0, "se aplica en el acto")
	assert_false(FileAccess.file_exists(_path), "no se guarda hasta salir")
	_tap(&"ui_cancel")
	assert_false(_options.is_open(), "cancelar cierra la pantalla")
	assert_eq(_closed, 1)
	assert_true(FileAccess.file_exists(_path), "al salir se guarda")
	Settings.use_memory()
	Settings.boot(_path)
	assert_eq(Settings.get_sfx_volume(), 50)


func test_leaving_without_changes_does_not_write() -> void:
	_tap(&"ui_cancel")
	assert_eq(_closed, 1)
	assert_false(FileAccess.file_exists(_path))


func test_back_row_closes_and_saves() -> void:
	_tap(&"ui_right")
	_focus(Options.BACK)
	_tap(&"ui_left")
	_tap(&"ui_right")
	assert_true(_options.is_open(), "izquierda y derecha no hacen nada en Volver")
	_tap(&"ui_accept")
	assert_false(_options.is_open())
	assert_eq(_closed, 1)
	assert_true(FileAccess.file_exists(_path))


func test_dismiss_saves_without_notifying() -> void:
	_tap(&"ui_left")
	_options.dismiss()
	assert_false(_options.is_open())
	assert_eq(_closed, 0, "dismiss no avisa: la cierra quien la abrio")
	assert_true(FileAccess.file_exists(_path))
	_tap(&"ui_cancel")
	assert_eq(_closed, 0, "cerrada, ya no atiende a cancelar")


func test_lost_focus_comes_back_to_the_last_row() -> void:
	_focus(Settings.SCREEN_SHAKE)
	get_viewport().gui_release_focus()
	assert_eq(_options.get_focused_row_count(), 0)
	await wait_process_frames(3)
	assert_eq(_options.get_focused_key(), Settings.SCREEN_SHAKE)
	assert_eq(_options.get_focused_row_count(), 1)


func test_rows_follow_changes_made_elsewhere() -> void:
	Settings.set_value(Settings.MUSIC_VOLUME, 15)
	assert_eq(_options.describe_row(Settings.MUSIC_VOLUME), "Volumen de musica | <  15  >")
	assert_eq(_changed.size(), 0, "value_changed es solo para los cambios hechos en la pantalla")


func test_pad_a_accepts_and_pad_b_cancels() -> void:
	assert_eq(_count_pad_events(&"ui_accept", JOY_BUTTON_A), 1, "A esta en ui_accept")
	assert_eq(_count_pad_events(&"ui_cancel", JOY_BUTTON_B), 1, "B esta en ui_cancel")
	Options.add_pad_actions()
	assert_eq(_count_pad_events(&"ui_accept", JOY_BUTTON_A), 1, "no se anade dos veces")
	_focus(Settings.SHOW_HELP)
	_tap_pad(JOY_BUTTON_A, 3)
	assert_false(Settings.is_help_shown(), "A de cualquier mando alterna")
	_tap_pad(JOY_BUTTON_DPAD_LEFT, 0)
	assert_true(Settings.is_help_shown(), "la cruceta tambien")
	_tap_pad(JOY_BUTTON_DPAD_UP, 0)
	assert_eq(_options.get_focused_key(), Settings.SCREEN_SHAKE)
	_tap_pad(JOY_BUTTON_DPAD_RIGHT, 1)
	assert_eq(Settings.get_screen_shake(), 100, "ya estaba en el tope")
	_tap_pad(JOY_BUTTON_DPAD_LEFT, 1)
	assert_eq(Settings.get_screen_shake(), 90)
	_tap_pad(JOY_BUTTON_B, 2)
	assert_false(_options.is_open(), "B cierra la pantalla")
	assert_eq(_closed, 1)


func test_format_value() -> void:
	assert_eq(Options.format_value(Settings.MASTER_VOLUME, 0), "<  0  >")
	assert_eq(Options.format_value(Settings.MASTER_VOLUME, 100), "<  100  >")
	assert_eq(Options.format_value(Settings.SHOW_HELP, 1), "Si")
	assert_eq(Options.format_value(Settings.SHOW_HELP, 0), "No")


## Pulsa y suelta una accion ui_*; entra por el viewport y llega a la fila con el foco.
func _tap(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event)


## Pulsa y suelta un boton del mando `device`.
func _tap_pad(button: JoyButton, device: int) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.device = device
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		get_viewport().push_input(event)


func _count_pad_events(action: StringName, button: JoyButton) -> int:
	var count: int = 0
	for event: InputEvent in InputMap.action_get_events(action):
		var pad_event: InputEventJoypadButton = event as InputEventJoypadButton
		if pad_event != null and pad_event.button_index == button:
			count += 1
	return count


## Lleva el foco a una fila bajando con ui_down.
func _focus(key: StringName) -> void:
	for index: int in _options.get_row_keys().size():
		if _options.get_focused_key() == key:
			return
		_tap(&"ui_down")
	assert_eq(_options.get_focused_key(), key, "se llega a la fila %s" % key)


func _on_closed() -> void:
	_closed += 1


func _on_value_changed(key: StringName) -> void:
	_changed.append(String(key))


func test_director_selector_cycles_with_the_mouse_saves_and_fits() -> void:
	assert_eq(_options.get_director_text(), "Bayes", "por defecto")
	_options.step_director(1)
	assert_eq(_options.get_director_text(), "Wald")
	assert_eq(Settings.get_weapon_director(), WeaponDirector.Mode.WALD)
	_options.step_director(-1)
	_options.step_director(-1)
	_options.step_director(-1)
	assert_eq(_options.get_director_text(), "Posibilidad", "da la vuelta hacia atras")
	_options.step_director(1)
	assert_eq(_options.get_director_text(), "Azar", "y hacia delante")
	assert_eq(_changed.count("weapon_director"), 5, "cada cambio se avisa")
	var rect: Rect2 = _options.get_director_rect()
	assert_false(rect.intersects(_options.get_name_rect()), "no pisa el nombre")
	for row: Rect2 in _options.get_row_rects():
		assert_false(rect.intersects(row), "no pisa ninguna fila")
	_options.dismiss()
	Settings.boot(_path)
	assert_eq(Settings.get_weapon_director(), WeaponDirector.Mode.RANDOM, "se guarda al salir")
