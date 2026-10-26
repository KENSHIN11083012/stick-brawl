extends GutTest
## Menu de la partida (MatchMenu) con teclas y botones que entran por el viewport, y la entrada en
## suspenso de InputRouter (lo que se queda pulsado al cerrar el menu no cuenta hasta soltarlo).

const PAD: int = 6
const KEYS: Array[Key] = [KEY_A, KEY_D, KEY_F, KEY_W, KEY_ESCAPE, KEY_SPACE]

var _menu: MatchMenu = null
var _opened: int = 0
var _closed: int = 0
var _leaves: int = 0
var _restarts: int = 0
var _path: String = ""


func before_each() -> void:
	_path = ProjectSettings.globalize_path("res://").path_join(".out/tests/settings/match_menu.cfg")
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)
	Settings.boot(_path)
	PlayerRegistry.host_clear()
	_menu = MatchMenu.new()
	add_child_autofree(_menu)
	_menu.opened.connect(_on_opened)
	_menu.closed.connect(_on_closed)
	_menu.leave_confirmed.connect(_on_leave)
	_menu.restart_confirmed.connect(_on_restart)
	_opened = 0
	_closed = 0
	_leaves = 0
	_restarts = 0


func after_each() -> void:
	for key: Key in KEYS:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD)
	NetManager.mode = NetManager.Mode.OFFLINE
	PlayerRegistry.host_clear()
	Settings.use_memory()

# --- Abrir y cerrar ---


func test_starts_closed_and_does_not_open_until_available() -> void:
	assert_false(_menu.is_open())
	_tap_key(KEY_ESCAPE)
	_tap_pad(JOY_BUTTON_START)
	_menu.open()
	assert_false(_menu.is_open(), "sin partida en marcha no se abre")
	assert_eq(_opened, 0)


func test_escape_opens_and_closes() -> void:
	_menu.available = true
	_tap_key(KEY_ESCAPE)
	assert_true(_menu.is_open())
	assert_eq(_menu.get_view_name(), "LIST")
	assert_eq(_menu.get_focused_text(), "Seguir", "el foco empieza en la primera entrada")
	assert_eq(_menu.get_focused_count(), 1)
	assert_eq(_opened, 1)
	_tap_key(KEY_ESCAPE)
	assert_false(_menu.is_open())
	assert_eq(_closed, 1)
	assert_eq(_menu.get_focused_count(), 0, "cerrado, el foco no se queda en el menu")


func test_pad_start_opens_and_closes_and_b_closes() -> void:
	_menu.available = true
	_tap_pad(JOY_BUTTON_START)
	assert_true(_menu.is_open())
	_tap_pad(JOY_BUTTON_START)
	assert_false(_menu.is_open())
	_tap_pad(JOY_BUTTON_START)
	_tap_pad(JOY_BUTTON_B)
	assert_false(_menu.is_open(), "B cierra")
	_tap_pad(JOY_BUTTON_B)
	assert_false(_menu.is_open(), "B no abre")
	_tap_pad(JOY_BUTTON_A)
	assert_false(_menu.is_open(), "A no abre")
	assert_eq(_opened, 2)
	assert_eq(_closed, 2)


func test_losing_availability_closes_it() -> void:
	_menu.available = true
	_menu.open()
	_menu.available = false
	assert_false(_menu.is_open())
	assert_eq(_closed, 1)
	_menu.available = false
	assert_eq(_closed, 1, "cerrado, apagarlo otra vez no avisa")

# --- Entradas ---


func test_entries_for_the_host_and_for_a_client() -> void:
	_menu.available = true
	_menu.open()
	assert_eq(
		" | ".join(_menu.get_entry_texts()),
		"Seguir | Reiniciar ronda | Opciones | Salir al lobby",
		"en este PC (o anfitrion) se puede reiniciar la ronda",
	)
	_menu.close()
	NetManager.mode = NetManager.Mode.CLIENT
	_menu.open()
	assert_eq(
		" | ".join(_menu.get_entry_texts()),
		"Seguir | Opciones | Salir de la partida",
		"un cliente no reinicia la ronda",
	)


func test_up_and_down_wrap_and_sideways_keep_the_focus() -> void:
	_menu.available = true
	_menu.open()
	var seen: PackedStringArray = PackedStringArray()
	for index: int in 4:
		_tap_action(&"ui_down")
		seen.append(_menu.get_focused_text())
		assert_eq(_menu.get_focused_count(), 1)
	assert_eq(" > ".join(seen), "Reiniciar ronda > Opciones > Salir al lobby > Seguir")
	_tap_action(&"ui_up")
	assert_eq(_menu.get_focused_text(), "Salir al lobby", "arriba desde la primera da la vuelta")
	_tap_action(&"ui_left")
	_tap_action(&"ui_right")
	assert_eq(_menu.get_focused_text(), "Salir al lobby")
	_tap_pad(JOY_BUTTON_DPAD_DOWN)
	assert_eq(_menu.get_focused_text(), "Seguir", "la cruceta tambien mueve el foco")


func test_resume_closes() -> void:
	_menu.available = true
	_menu.open()
	_tap_action(&"ui_accept")
	assert_false(_menu.is_open())
	assert_eq(_leaves, 0)


func test_focus_comes_back_if_it_is_lost() -> void:
	_menu.available = true
	_menu.open()
	_tap_action(&"ui_down")
	get_viewport().gui_release_focus()
	assert_eq(_menu.get_focused_count(), 0)
	await wait_process_frames(2)
	assert_eq(_menu.get_focused_text(), "Reiniciar ronda", "vuelve a la ultima entrada que lo tuvo")

# --- Opciones ---


func test_options_open_on_top_and_cancel_returns_to_the_list() -> void:
	_menu.available = true
	_menu.open()
	_tap_action(&"ui_down")
	_tap_action(&"ui_down")
	_tap_action(&"ui_accept")
	assert_true(_menu.get_options().is_open())
	assert_eq(_menu.get_view_name(), "OPTIONS")
	assert_eq(_menu.get_focused_count(), 1, "el foco esta en una fila de las opciones")
	assert_eq(_menu.get_focused_text(), "", "y no en una entrada del menu")
	_tap_action(&"ui_left")
	assert_eq(Settings.get_master_volume(), 75, "las opciones funcionan como en el menu principal")
	_tap_pad(JOY_BUTTON_B)
	assert_false(_menu.get_options().is_open())
	assert_true(_menu.is_open(), "B en las opciones vuelve al menu, no lo cierra")
	assert_eq(_menu.get_view_name(), "LIST")
	assert_eq(_menu.get_focused_text(), "Opciones")
	assert_eq(_closed, 0)


func test_start_closes_everything_from_the_options_and_saves() -> void:
	_menu.available = true
	_menu.open()
	_tap_action(&"ui_down")
	_tap_action(&"ui_down")
	_tap_action(&"ui_accept")
	_tap_action(&"ui_left")
	_tap_pad(JOY_BUTTON_START)
	assert_false(_menu.is_open())
	assert_false(_menu.get_options().is_open())
	assert_eq(_closed, 1)
	assert_true(FileAccess.file_exists(_path), "al cerrar se guardan los ajustes")

# --- Salir ---


func test_leaving_asks_once_and_no_is_the_default() -> void:
	_menu.available = true
	_menu.open()
	_tap_action(&"ui_up")
	_tap_action(&"ui_accept")
	assert_eq(_menu.get_view_name(), "CONFIRM")
	assert_eq(" | ".join(_menu.get_entry_texts()), "No, seguir jugando | Si, salir")
	assert_eq(_menu.get_focused_text(), "No, seguir jugando")
	assert_eq(_menu.get_focused_count(), 1)
	assert_eq(_leaves, 0, "elegir la salida no sale todavia")
	_tap_action(&"ui_accept")
	assert_eq(_menu.get_view_name(), "LIST")
	assert_eq(_menu.get_focused_text(), "Salir al lobby")
	assert_true(_menu.is_open())
	assert_eq(_leaves, 0)


func test_cancel_in_the_confirmation_goes_back_to_the_list() -> void:
	_menu.available = true
	_menu.open()
	_tap_action(&"ui_up")
	_tap_action(&"ui_accept")
	_tap_key(KEY_ESCAPE)
	assert_true(_menu.is_open(), "Esc en la confirmacion no cierra el menu")
	assert_eq(_menu.get_view_name(), "LIST")
	assert_eq(_menu.get_focused_text(), "Salir al lobby")
	_tap_action(&"ui_accept")
	_tap_pad(JOY_BUTTON_START)
	assert_false(_menu.is_open(), "Start cierra tambien desde la confirmacion")
	assert_eq(_leaves, 0)


func test_confirming_closes_and_tells() -> void:
	_menu.available = true
	_menu.open()
	_tap_action(&"ui_up")
	_tap_action(&"ui_accept")
	_tap_action(&"ui_down")
	assert_eq(_menu.get_focused_text(), "Si, salir")
	_tap_action(&"ui_accept")
	assert_eq(_leaves, 1)
	assert_false(_menu.is_open())
	assert_eq(_closed, 1)
	_menu.open()
	assert_eq(_menu.get_view_name(), "LIST", "al abrirlo otra vez se empieza por la lista")
	assert_eq(_menu.get_focused_text(), "Seguir")

# --- Pausa y reinicio ---


func test_note_says_if_the_match_is_paused() -> void:
	_menu.available = true
	_menu.open()
	assert_eq(_menu.get_note_text(), MatchMenu.NOTE_PAUSED, "en este PC la partida queda en pausa")
	_menu.close()
	NetManager.mode = NetManager.Mode.HOSTING
	_menu.open()
	assert_eq(_menu.get_note_text(), MatchMenu.NOTE_ONLINE, "en red no hay pausa")
	assert_true(
		_menu.get_entry_texts().has(MatchMenu.TEXT_RESTART),
		"el anfitrion tambien reinicia",
	)


func test_restarting_asks_once_and_tells() -> void:
	_menu.available = true
	_menu.open()
	_tap_action(&"ui_down")
	assert_eq(_menu.get_focused_text(), "Reiniciar ronda")
	_tap_action(&"ui_accept")
	assert_eq(_menu.get_view_name(), "CONFIRM")
	assert_eq(" | ".join(_menu.get_entry_texts()), "No, seguir jugando | Si, reiniciar")
	assert_eq(_menu.get_focused_text(), "No, seguir jugando", "no es lo que tiene el foco")
	_tap_action(&"ui_accept")
	assert_eq(_menu.get_view_name(), "LIST")
	assert_eq(_menu.get_focused_text(), "Reiniciar ronda", "al cancelar vuelve a la entrada")
	assert_eq(_restarts, 0)
	_tap_action(&"ui_accept")
	_tap_action(&"ui_down")
	_tap_action(&"ui_accept")
	assert_eq(_restarts, 1)
	assert_eq(_leaves, 0, "reiniciar no es salir")
	assert_false(_menu.is_open(), "al confirmar se cierra")
	_menu.open()
	_tap_action(&"ui_up")
	_tap_action(&"ui_accept")
	assert_eq(
		" | ".join(_menu.get_entry_texts()),
		"No, seguir jugando | Si, salir",
		"la salida vuelve a decir salir",
	)

# --- Entrada en suspenso ---


func test_suspended_router_gives_no_input() -> void:
	var router: InputRouter = _make_router()
	DebugInput.simulate_key(KEY_D, true)
	DebugInput.simulate_key(KEY_F, true)
	router.poll_tick(1)
	assert_eq(router.get_input(0).move.x, 1.0)
	assert_true(router.get_input(0).is_held(&"throw"))
	router.suspended = true
	assert_eq(router.get_input(0).move, Vector2.ZERO, "se vacia en el acto")
	for tick: int in range(2, 6):
		router.poll_tick(tick)
		assert_eq(router.get_input(0).move, Vector2.ZERO)
		assert_eq(router.get_input(0).to_bits(), 0)
		assert_false(router.get_input(0).just_released(&"throw"), "sin 'recien soltado' fantasma")


func test_what_is_held_when_resuming_does_not_count_until_released() -> void:
	var router: InputRouter = _make_router()
	router.bind_device(1, InputRouter.DeviceKind.PAD, PAD)
	router.suspended = true
	DebugInput.simulate_key(KEY_D, true)
	DebugInput.simulate_key(KEY_F, true)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -1.0)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_B, true)
	router.poll_tick(1)
	router.suspended = false
	for tick: int in range(2, 8):
		router.poll_tick(tick)
		assert_eq(router.get_input(0).move, Vector2.ZERO, "la direccion sigue pulsada: no cuenta")
		assert_eq(router.get_input(1).move, Vector2.ZERO, "el stick sigue empujado: no cuenta")
		assert_eq(router.get_input(0).to_bits(), 0, "el boton sigue pulsado: no cuenta")
		assert_eq(router.get_input(1).to_bits(), 0)
		assert_eq(router.get_input(0).aim, Vector2.ZERO)
	# El teclado suelta y vuelve a pulsar: ya cuenta. El mando sigue igual: aun no.
	DebugInput.simulate_key(KEY_D, false)
	DebugInput.simulate_key(KEY_F, false)
	router.poll_tick(8)
	DebugInput.simulate_key(KEY_D, true)
	DebugInput.simulate_key(KEY_F, true)
	router.poll_tick(9)
	assert_eq(router.get_input(0).move.x, 1.0)
	assert_true(router.get_input(0).just_pressed(&"throw"))
	assert_eq(router.get_input(1).move, Vector2.ZERO, "cada dispositivo por su cuenta")
	assert_false(router.get_input(1).is_held(&"block"))
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.0)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_B, false)
	router.poll_tick(10)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -1.0)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_B, true)
	router.poll_tick(11)
	assert_eq(router.get_input(1).move.x, -1.0)
	assert_true(router.get_input(1).is_held(&"block"))


func test_a_new_direction_after_resuming_counts_at_once() -> void:
	var router: InputRouter = _make_router()
	router.suspended = true
	router.poll_tick(1)
	router.suspended = false
	router.poll_tick(2)
	DebugInput.simulate_key(KEY_A, true)
	router.poll_tick(3)
	assert_eq(router.get_input(0).move.x, -1.0, "nada pulsado al reanudar: lo siguiente cuenta")


func test_frozen_still_reads_the_direction_when_it_ends() -> void:
	# La cuenta atras (frozen) no cambia: al acabar, la direccion se lee tal cual y los botones no.
	var router: InputRouter = _make_router()
	router.frozen = true
	DebugInput.simulate_key(KEY_D, true)
	DebugInput.simulate_key(KEY_F, true)
	router.poll_tick(1)
	assert_eq(router.get_input(0).move, Vector2.ZERO)
	router.frozen = false
	router.poll_tick(2)
	assert_eq(router.get_input(0).move.x, 1.0)
	assert_false(router.get_input(0).is_held(&"throw"))


func test_suspended_and_frozen_together() -> void:
	var router: InputRouter = _make_router()
	router.frozen = true
	router.suspended = true
	DebugInput.simulate_key(KEY_D, true)
	router.frozen = false
	router.poll_tick(1)
	assert_eq(router.get_input(0).move, Vector2.ZERO, "acabo la cuenta atras con el menu abierto")
	router.suspended = false
	router.poll_tick(2)
	assert_eq(router.get_input(0).move, Vector2.ZERO, "y al cerrarlo sigue sin contar lo pulsado")

# --- Ayudas ---


func _make_router() -> InputRouter:
	var router: InputRouter = InputRouter.new()
	add_child_autofree(router)
	router.set_physics_process(false)
	router.bind_device(0, InputRouter.DeviceKind.KB1)
	return router


func _tap_action(action: StringName) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventAction = InputEventAction.new()
		event.action = action
		event.pressed = pressed
		get_viewport().push_input(event)


func _tap_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventKey = InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		get_viewport().push_input(event)


func _tap_pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.device = PAD
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		get_viewport().push_input(event)


func _on_opened() -> void:
	_opened += 1


func _on_closed() -> void:
	_closed += 1


func _on_leave() -> void:
	_leaves += 1


func _on_restart() -> void:
	_restarts += 1
