extends Scenario
## Eleccion de nivel en el lobby, con teclas y botones simulados. Semilla 1, de tres formas:
##   sin argumentos de red   partida en este PC con dos jugadores (KB1 y KB2): elige cualquiera
##   --host                  anfitrion con dos jugadores (KB1 y un mando): elige el
##   --join=...              cliente con un jugador (KB1): mira, y no puede elegir
## Lo que comprueba:
##   - quien entra tarde ve lo que ya habia elegido el anfitrion (lo elige antes de dejar entrar);
##   - nueve cambios con arriba y abajo (teclado, stick y cruceta), uno por segundo de red: en los
##     dos procesos el lobby ensena el mismo nombre a menos de 0.5 s de la pulsacion, el dibujo va
##     con el, y la lista da la vuelta sin el nivel de prueba (que solo sale si se pide ensenarlo);
##   - el cliente pulsa abajo y ademas pide el cambio a mano: aviso, rechazo y nada cambia en nadie;
##   - con un nivel fijo, la partida carga justo ese en los dos; despues, cuatro partidas "al azar":
##     cuatro niveles de juego, nunca el mismo dos veces seguidas, y la misma serie en los dos.
## Las listas de cambios y de niveles deben ser iguales en los dos procesos (las compara
## tools\run_net_pair.ps1).
## --stall-ms=<ms> (solo el cliente, prueba de regresion): ver _stall_once.
## Semilla 2: el lobby quieto con un nivel elegido, para la captura y para comprobar que todo cabe.
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const KEY_TICKS: int = 6
const GAP_TICKS: int = 8
const REACT_TICKS: int = 30
const HOLD_TICKS: int = 60
const LINGER_TICKS: int = 120
const PLAY_TICKS: int = 60
const SHOT_TICK: int = 90
## Las pulsaciones medidas van una por PRESS_PERIOD_MS, cuando el reloj de red pasa por
## PRESS_OFFSET_MS dentro del periodo: asi cada proceso sabe a que hora fue cada una sin decirselo.
const PRESS_PERIOD_MS: int = 1000
const PRESS_OFFSET_MS: int = 100
const PRESS_SLOT_MS: int = 40
const MAX_CHOICE_DELAY_MS: int = 500
## Un cambio visto "antes" de la pulsacion por menos de esto es error de reloj, no un retraso enorme.
const EARLY_MARGIN_MS: int = 200
const SHORT_PAUSE_MS: int = 500
const RANDOM_MATCHES: int = 4
const FIXED_LEVEL: int = LevelLoader.LEVEL_03
const SHOT_LEVEL: int = LevelLoader.LEVEL_04
const KB1: String = "KB1"
const KB2: String = "KB2"
const PAD0: String = "PAD0"
const PAD_STICK: String = "PAD0 stick"
const PAD_DPAD: String = "PAD0 cruceta"
const PAD_DEVICE: int = 0
const RANDOM_NAME: String = "Aleatorio"
const EARLY_NAME: String = "Dos islas"
const TEST_NAME: String = "Nivel de prueba"
## Los nueve cambios medidos, desde EARLY_NAME.
const TIMED_LOG: String = "La torre > El puente > La torre > Dos islas > Clasico > Aleatorio > Islotes > Nivel de prueba > Aleatorio"
const TIMED_CHANGES: int = 9

var _main: Main = null
var _options: LobbyOptions = null
var _lobby: Lobby = null
var _flow: RoundFlow = null
var _router: InputRouter = null
var _role: String = "local"
var _tick: int = 0
var _leaving: bool = false
## Nombre que ensenaba el lobby en el tick anterior.
var _shown: String = RANDOM_NAME
## Cada cambio del nombre que ensena el lobby de este proceso, en orden.
var _changes: PackedStringArray = PackedStringArray()
## Indice en _changes del primer cambio medido.
var _timed_from: int = 0
## Ya se miden los cambios (los de antes son los que hace el anfitrion sin nadie mas dentro).
var _timing: bool = false
var _delays: Array[int] = []
var _levels: PackedInt32Array = PackedInt32Array()
var _lobby_returns: int = 0
var _stalled: bool = false
var _denied: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return SHOT_TICK if seed_value == 2 else 9000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_options = _main.get_lobby_options()
	_flow = _main.get_round_flow()
	_router = _main.get_router()
	if seed_value == 2:
		_setup_shot()
		return
	_flow.round_end_ms = SHORT_PAUSE_MS
	_flow.match_end_ms = SHORT_PAUSE_MS
	# Como en el juego de verdad: el nivel de prueba no esta en la lista hasta que se pida.
	_options.include_test_level = false
	MatchState.phase_changed.connect(_on_phase_changed)
	PlayerRegistry.request_denied.connect(_on_request_denied)
	NetManager.session_ended.connect(_on_session_ended)
	if CmdArgs.has_flag("host"):
		_role = "host"
	elif CmdArgs.has_flag("join"):
		_role = "client"
	metrics["role"] = _role
	if _role == "local":
		_main.start_local_game()
	else:
		_main.start_from_args()
	_lobby = _main.get_lobby()
	# Cada cambio de eleccion se apunta en cuanto llega (aunque lleguen varios en el mismo frame tras un
	# tiron de este PC), no sondeando el lobby una vez por tick: eso se saltaba los intermedios.
	_options.changed.connect(_on_options_changed)
	if _role == "client":
		_run_client()
	else:
		_run_chooser()


func step(tick: int) -> void:
	_tick = tick
	if seed_value == 2:
		if tick >= SHOT_TICK:
			_finish_shot()
		return
	if is_done():
		return
	_watch_choice()
	_stall_once()
	stepped.emit()

# --- Guiones ---


## Quien elige: el anfitrion, o la partida en este PC.
func _run_chooser() -> void:
	var second: String = KB2 if _role == "local" else PAD0
	if _role == "host":
		await _wait_until(_is_mode.bind(NetManager.Mode.HOSTING), WAIT_TICKS, "hostear")
	_expect(_lobby.visible, "no se ve el lobby")
	_expect(_lobby.describe_level() == RANDOM_NAME, "el lobby no empieza en 'Aleatorio'")
	_expect(
		_options.theme_choice == LevelPicker.THEME_ALL,
		"la lista de mapas no empieza en 'todos'",
	)
	# El guion recorre los 5 niveles de siempre: la lista del tema clasico. (Las demas listas y el
	# orden los prueban test_level_rotation y el par maps_smoke/rotation.)
	_options.request_set_theme_choice(LevelTheme.Id.CLASSIC)
	await _wait_until(_theme_is.bind(LevelTheme.Id.CLASSIC), WAIT_TICKS, "elegir la lista clasica")
	_expect(_arrows_enabled(), "quien elige tiene las flechas del nivel apagadas")
	# Sin jugador, arriba y abajo no eligen nada.
	await _press(KB1, 1)
	await _wait(REACT_TICKS)
	_expect(_changes.is_empty(), "un teclado sin jugador cambio el nivel")
	await _join(KB1, 0)
	# Dos cambios antes de que entre nadie mas: quien llegue despues debe verlos.
	await _press_expect(KB1, 1, "Clasico")
	await _press_expect(KB1, 1, EARLY_NAME)
	_timed_from = _changes.size()
	_timing = true
	metrics["choice_on_join"] = _lobby.describe_level()
	if not write_ready_file():
		return
	await _join(second, 1)
	if _role == "host":
		await _wait_until(_players_are.bind(3), WAIT_TICKS, "el jugador del cliente")
	await _wait(HOLD_TICKS)
	# Los nueve cambios medidos. El septimo da la vuelta sin pasar por el nivel de prueba; despues se
	# pide ensenarlo y el octavo llega a el.
	await _timed_press(KB1, 1, "La torre")
	await _timed_press(PAD_STICK if _role == "host" else KB2, 1, "El puente")
	await _timed_press(PAD_DPAD if _role == "host" else KB2, -1, "La torre")
	await _timed_press(KB1, -1, "Dos islas")
	await _timed_press(KB1, -1, "Clasico")
	await _timed_press(KB1, -1, RANDOM_NAME)
	await _timed_press(KB1, -1, "Islotes")
	_options.include_test_level = true
	await _timed_press(KB1, 1, TEST_NAME)
	await _timed_press(KB1, 1, RANDOM_NAME)
	if _role == "host":
		# El cliente intenta elegir por su cuenta y, al acabar, se marca listo: hasta entonces aqui
		# no se toca nada, para que cualquier cambio que se vea sea culpa suya.
		await _wait_until(
			PlayerRegistry.is_ready.bind(2),
			WAIT_TICKS,
			"que el cliente acabe su intento",
		)
		_expect(_lobby.describe_level() == RANDOM_NAME, "el intento del cliente cambio el nivel")
	# Un nivel fijo: dos pasos con el teclado y el tercero con la flecha de pantalla (la del raton).
	await _press_expect(KB1, 1, "Clasico")
	await _press_expect(KB1, 1, "Dos islas")
	(_lobby.find_child("LevelNext", true, false) as Button).pressed.emit()
	await _wait_until(_shows.bind("La torre"), WAIT_TICKS, "la flecha de pantalla")
	_expect(_options.level_choice == FIXED_LEVEL, "la eleccion no es el nivel %d" % FIXED_LEVEL)
	await _play_match([KB1, second], FIXED_LEVEL)
	_expect(
		_lobby.describe_level() == "La torre",
		"tras la partida el lobby olvido el nivel elegido",
	)
	# Vuelta a "al azar" y cuatro partidas seguidas.
	await _press_expect(KB1, -1, "Dos islas")
	await _press_expect(KB1, -1, "Clasico")
	await _press_expect(KB1, -1, RANDOM_NAME)
	for index: int in RANDOM_MATCHES:
		await _play_match([KB1, second], LevelPicker.RANDOM)
		_expect(_lobby.describe_level() == RANDOM_NAME, "tras una partida al azar el lobby cambio")
	_record_final()
	if _role == "host":
		metrics["denied_requests"] = _options.get_denied_count()
		_expect(
			_options.get_denied_count() == 1,
			"el anfitrion rechazo %d peticiones (1 esperada: la del cliente)"
			% _options.get_denied_count(),
		)
		await _wait_until(_no_peers, WAIT_TICKS, "que se vaya el cliente")
	else:
		_expect(_options.get_denied_count() == 0, "en local se rechazo algun cambio de nivel")
	_close()


func _run_client() -> void:
	await _wait_until(_is_mode.bind(NetManager.Mode.CLIENT), WAIT_TICKS, "entrar en la sesion")
	# Recien llegado: lo que el anfitrion ya habia elegido debe verse en menos de 0.5 s.
	var joined_ms: int = Time.get_ticks_msec()
	await _wait_until(_shows.bind(EARLY_NAME), HOLD_TICKS, "ver lo que ya eligio el anfitrion")
	metrics["choice_on_join"] = _lobby.describe_level()
	metrics["choice_on_join_ms"] = Time.get_ticks_msec() - joined_ms
	_expect(_changes.size() == 1, "al entrar el lobby cambio %d veces de nivel" % _changes.size())
	_timed_from = _changes.size()
	_timing = true
	_expect(not _arrows_enabled(), "el cliente tiene las flechas del nivel encendidas")
	await _join(KB1, 2)
	await _wait_until(_timed_changes_are.bind(TIMED_CHANGES), WAIT_TICKS * 2, "los nueve cambios")
	await _wait(REACT_TICKS)
	# El cliente intenta elegir: con su tecla (aviso y nada mas) y pidiendolo a mano (rechazado).
	var before: int = _changes.size()
	await _press(KB1, 1)
	await _wait(REACT_TICKS)
	_expect(_main.get_notice().contains("anfitrion"), "no se avisa de que elige el anfitrion")
	metrics["client_notice"] = _main.get_notice()
	var denied_before: int = _denied
	_options.request_set_level_choice(LevelLoader.LEVEL_01)
	# Se espera a ver el rechazo (con plazo), no un rato fijo: llega con la respuesta del anfitrion. Y
	# despues se deja el mismo rato de antes por si algo cambiara el nivel.
	await _wait_until(_denied_is.bind(denied_before + 1), WAIT_TICKS, "el rechazo del anfitrion")
	await _wait(REACT_TICKS)
	metrics["client_denied"] = _denied - denied_before
	_expect(_denied == denied_before + 1, "pedir el nivel desde el cliente no se rechazo")
	_expect(_changes.size() == before, "el cliente cambio el nivel")
	_expect(_options.level_choice == LevelPicker.RANDOM, "la eleccion del cliente cambio")
	# Listo: es la senal para que el anfitrion siga.
	await _toggle_ready(KB1, 2)
	for index: int in RANDOM_MATCHES + 1:
		await _follow_match()
		if index < RANDOM_MATCHES:
			await _toggle_ready(KB1, 2)
	_record_final()
	await _wait(LINGER_TICKS)
	_close()

# --- Elegir ---


## Arriba (-1) o abajo (1) en un dispositivo, un toque.
func _press(device: String, direction: int) -> void:
	_hold(device, direction)
	await _wait(KEY_TICKS)
	_hold(device, 0)
	await _wait(GAP_TICKS)


## Un toque que debe dejar ese nombre en el lobby, con su dibujo.
func _press_expect(device: String, direction: int, expected: String) -> void:
	var before: int = _changes.size()
	await _press(device, direction)
	await _wait_until(_shows.bind(expected), WAIT_TICKS, "que el lobby ensene '%s'" % expected)
	_expect(
		_changes.size() == before + 1,
		"un toque cambio el nivel %d veces" % (_changes.size() - before),
	)
	_expect(
		_lobby.get_preview_choice() == _options.level_choice,
		"el dibujo no va con el nivel elegido",
	)
	_expect(
		_options.get_level_choice_name() == expected,
		"la eleccion es '%s'" % _options.get_level_choice_name(),
	)


## Lo mismo, pulsando justo cuando el reloj de red pasa por la marca del periodo.
func _timed_press(device: String, direction: int, expected: String) -> void:
	var waited: int = 0
	while posmod(NetManager.now_ms() - PRESS_OFFSET_MS, PRESS_PERIOD_MS) >= PRESS_SLOT_MS:
		await stepped
		waited += 1
		if waited > WAIT_TICKS:
			await _abort("el reloj de red no pasa por la marca: %d" % NetManager.now_ms())
	await _press_expect(device, direction, expected)
	# Fuera de la marca antes de buscar la siguiente.
	await _wait(HOLD_TICKS)


## Cambio la eleccion de nivel (o de lista): el lobby se pone al dia y se apunta lo que ensena, ya.
func _on_options_changed() -> void:
	if _lobby == null:
		return
	_lobby.refresh()
	_watch_choice()


## Apunta cada cambio del nombre que ensena el lobby y, si es uno de los medidos, cuanto hace de la
## pulsacion (la ultima marca del periodo en el reloj de red). Se llama al llegar cada cambio
## (_on_options_changed) y, por si acaso, en cada tick.
func _watch_choice() -> void:
	if _lobby == null:
		return
	var shown: String = _lobby.describe_level()
	if shown == _shown:
		return
	_shown = shown
	_changes.append(shown)
	var timed_index: int = _changes.size() - 1 - _timed_from
	if not _timing or timed_index < 0 or timed_index >= TIMED_CHANGES:
		return
	var delay: int = posmod(NetManager.now_ms() - PRESS_OFFSET_MS, PRESS_PERIOD_MS)
	if delay > PRESS_PERIOD_MS - EARLY_MARGIN_MS:
		delay -= PRESS_PERIOD_MS
	_delays.append(delay)
	_expect(
		delay <= MAX_CHOICE_DELAY_MS,
		"el cambio a '%s' se vio %d ms despues de la pulsacion (max %d)"
		% [shown, delay, MAX_CHOICE_DELAY_MS],
	)


## (Prueba de regresion, cliente) Con --stall-ms=<ms> este proceso se queda parado esos ms la primera
## vez que ve el primer cambio de despues de los medidos: un tiron del PC. Los cambios que el anfitrion
## manda cada ~117 ms se acumulan y llegan juntos en el mismo frame.
func _stall_once() -> void:
	var stall_ms: int = CmdArgs.get_int("stall-ms", 0)
	if stall_ms <= 0 or _stalled or _role != "client" or not _timing:
		return
	if _changes.size() != _timed_from + TIMED_CHANGES + 1:
		return
	_stalled = true
	OS.delay_msec(stall_ms)


func _hold(device: String, direction: int) -> void:
	match device:
		KB1:
			DebugInput.simulate_key(KEY_W, direction < 0)
			DebugInput.simulate_key(KEY_S, direction > 0)
		KB2:
			DebugInput.simulate_key(KEY_UP, direction < 0)
			DebugInput.simulate_key(KEY_DOWN, direction > 0)
		PAD_DPAD:
			DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_DPAD_UP, direction < 0)
			DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_DPAD_DOWN, direction > 0)
		_:
			DebugInput.simulate_joy_axis(PAD_DEVICE, JOY_AXIS_LEFT_Y, float(direction))


func _arrows_enabled() -> bool:
	var previous: Button = _lobby.find_child("LevelPrev", true, false) as Button
	var next: Button = _lobby.find_child("LevelNext", true, false) as Button
	return previous != null and next != null and not previous.disabled and not next.disabled

# --- Partidas ---


## (Quien elige) Una partida: todos listos, F5, comprobar el nivel, F7 y de vuelta al lobby.
## `expected_level`: el nivel fijo, o LevelPicker.RANDOM si puede ser cualquiera de los de juego.
func _play_match(devices: Array[String], expected_level: int) -> void:
	for device: String in devices:
		await _toggle_ready(device, _player_of(device))
	await _wait_until(PlayerRegistry.are_all_ready, WAIT_TICKS, "que todos esten listos")
	await _tap_key(KEY_F5)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_note_level(expected_level)
	await _wait(PLAY_TICKS)
	var returns: int = _lobby_returns
	await _tap_key(KEY_F7)
	await _wait_until(_lobby_returns_are.bind(returns + 1), WAIT_TICKS, "volver al lobby")
	_expect(_lobby.visible, "de vuelta en el lobby no se ve el lobby")
	# Un rato en el lobby antes de tocar nada: lo que este pulsado justo al llegar no cuenta.
	await _wait(REACT_TICKS)


## (Cliente) Sigue una partida del anfitrion: el nivel, y de vuelta al lobby.
func _follow_match() -> void:
	var returns: int = _lobby_returns
	await _wait_until(
		_is_phase.bind(MatchState.Phase.PLAYING),
		WAIT_TICKS * 2,
		"que empiece la ronda",
	)
	_note_level(FIXED_LEVEL if _levels.is_empty() else LevelPicker.RANDOM)
	await _wait_until(_lobby_returns_are.bind(returns + 1), WAIT_TICKS, "volver al lobby")
	# Su propio jugador, no "nadie": si este proceso va lento, el anfitrion ya puede estar listo otra vez.
	await _wait_until(_is_not_ready.bind(2), WAIT_TICKS, "que el lobby le quite el listo")


## Apunta el nivel de la ronda que acaba de empezar y comprueba que es el que toca.
func _note_level(expected_level: int) -> void:
	var loader: LevelLoader = _main.get_level_loader()
	var level_id: int = loader.get_level_id()
	var previous: int = LevelLoader.NO_LEVEL if _levels.is_empty() else _levels[_levels.size() - 1]
	_levels.append(level_id)
	_expect(level_id == MatchState.level_id, "el nivel cargado (%d) no es el anunciado" % level_id)
	var level: Level = loader.get_level()
	if level == null:
		_problems.append("la ronda empezo sin nivel")
		return
	_expect(
		level.display_name == LevelLoader.get_level_name(level_id),
		"el nivel cargado se llama '%s'" % level.display_name,
	)
	if expected_level != LevelPicker.RANDOM:
		_expect(
			level_id == expected_level,
			"se cargo el nivel %d y se eligio el %d" % [level_id, expected_level],
		)
		return
	_expect(
		LevelPicker.get_random_pool(_options.theme_choice, _options.excluded_themes).has(level_id),
		"al azar salio el nivel %d, que no es de la lista elegida" % level_id,
	)
	_expect(level_id != previous, "al azar salio dos veces seguidas el nivel %d" % level_id)


func _denied_is(count: int) -> bool:
	return _denied >= count


func _theme_is(theme: int) -> bool:
	return _options.theme_choice == theme

# --- Lobby ---


func _join(device: String, player_id: int) -> void:
	await _tap_join(device)
	await _wait_until(_device_plays.bind(device, player_id), WAIT_TICKS, "que entre %s" % device)


func _toggle_ready(device: String, player_id: int) -> void:
	await _tap_join(device)
	await _wait_until(
		PlayerRegistry.is_ready.bind(player_id),
		WAIT_TICKS,
		"que %s este listo" % device,
	)


func _tap_join(device: String) -> void:
	match device:
		KB1:
			await _tap_key(KEY_SPACE)
		KB2:
			await _tap_key(KEY_ENTER)
		_:
			DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_A, true)
			await _wait(KEY_TICKS)
			DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_A, false)
			await _wait(GAP_TICKS)


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _player_of(device: String) -> int:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var local_index: int = PlayerRegistry.get_local_index(player_id)
		var device_name: String = InputRouter.device_name(
			_router.get_device_kind(local_index),
			_router.get_device_id(local_index),
		)
		if device_name == device:
			return player_id
	return PlayerRegistry.NO_PLAYER

# --- Medidas ---


func _record_final() -> void:
	var timed: PackedStringArray = _changes.slice(_timed_from, _timed_from + TIMED_CHANGES)
	metrics["choice_log"] = " > ".join(timed)
	metrics["choice_changes"] = _changes.size()
	metrics["choice_delay_ms"] = _delays
	var worst: int = 0
	for delay: int in _delays:
		worst = maxi(worst, delay)
	metrics["choice_delay_max_ms"] = worst
	var levels: PackedStringArray = PackedStringArray()
	for level_id: int in _levels:
		levels.append(str(level_id))
	metrics["level_log"] = ",".join(levels)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	_expect(" > ".join(timed) == TIMED_LOG, "cambios medidos: %s" % " > ".join(timed))
	_expect(
		_delays.size() == TIMED_CHANGES,
		"se midieron %d cambios de %d" % [_delays.size(), TIMED_CHANGES],
	)
	_expect(
		_levels.size() == RANDOM_MATCHES + 1,
		"se jugaron %d partidas de %d" % [_levels.size(), RANDOM_MATCHES + 1],
	)
	# Despues de los medidos: quien elige pasa por el nivel fijo y vuelve a "al azar" (6 cambios).
	var after: PackedStringArray = _changes.slice(_timed_from + TIMED_CHANGES)
	metrics["choice_log_after"] = " > ".join(after)
	_expect(
		" > ".join(after) == "Clasico > Dos islas > La torre > Dos islas > Clasico > Aleatorio",
		"cambios despues de los medidos: %s" % " > ".join(after),
	)

# --- Semilla 2: la captura ---


func _setup_shot() -> void:
	_main.start_local_game()
	_lobby = _main.get_lobby()
	var join: DeviceJoin = _main.get_device_join()
	join.join_device(InputRouter.DeviceKind.KB1)
	join.join_device(InputRouter.DeviceKind.KB2)
	join.join_device(InputRouter.DeviceKind.PAD, PAD_DEVICE)
	PlayerRegistry.request_set_ready(0, true)
	_options.request_set_level_choice(SHOT_LEVEL)


func _finish_shot() -> void:
	if _lobby == null or not _lobby.visible:
		finish(false, "el lobby no esta a la vista")
		return
	metrics["level"] = _lobby.describe_level()
	_expect(
		_lobby.describe_level() == LevelLoader.get_level_name(SHOT_LEVEL),
		"el lobby ensena '%s'" % _lobby.describe_level(),
	)
	_expect(_lobby.get_preview_choice() == SHOT_LEVEL, "el dibujo no es el del nivel elegido")
	_check_layout()
	finish(_problems.is_empty(), "; ".join(_problems))


## Todo lo que tiene texto, y el dibujo del nivel, cabe en la pantalla y no pisa a otro.
func _check_layout() -> void:
	var view: Rect2 = _lobby.get_viewport_rect()
	metrics["viewport"] = "%dx%d" % [roundi(view.size.x), roundi(view.size.y)]
	var controls: Array[Control] = _collect_text_controls(_lobby)
	var preview: Control = _lobby.find_child("LevelPreview", true, false) as Control
	if preview == null:
		_problems.append("no hay dibujo del nivel")
		return
	controls.append(preview)
	metrics["checked_controls"] = controls.size()
	metrics["preview_rect"] = str(preview.get_global_rect())
	for index: int in controls.size():
		var rect: Rect2 = controls[index].get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			_problems.append("'%s' no ocupa sitio" % _text_of(controls[index]))
		if not view.encloses(rect):
			_problems.append("'%s' se sale de la pantalla: %s" % [_text_of(controls[index]), rect])
		var needed: Vector2 = controls[index].get_combined_minimum_size()
		if needed.x > rect.size.x + 0.5 or needed.y > rect.size.y + 0.5:
			_problems.append("'%s' no cabe en su sitio" % _text_of(controls[index]))
		for other_index: int in range(index + 1, controls.size()):
			var other: Rect2 = controls[other_index].get_global_rect()
			if rect.grow(-1.0).intersects(other.grow(-1.0)):
				_problems.append(
					"'%s' pisa a '%s'"
					% [_text_of(controls[index]), _text_of(controls[other_index])],
				)


func _collect_text_controls(root: Control) -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in root.get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		if control is Label or control is Button:
			if not _text_of(control).is_empty():
				found.append(control)
		else:
			found.append_array(_collect_text_controls(control))
	return found


func _text_of(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	return String(control.name)

# --- Condiciones ---


func _shows(expected: String) -> bool:
	return _lobby.describe_level() == expected


func _timed_changes_are(count: int) -> bool:
	return _changes.size() - _timed_from >= count


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_mode(mode: int) -> bool:
	return NetManager.mode == mode


func _device_plays(device: String, player_id: int) -> bool:
	return _player_of(device) == player_id


func _is_not_ready(player_id: int) -> bool:
	return not PlayerRegistry.is_ready(player_id)


func _lobby_returns_are(count: int) -> bool:
	return _lobby_returns >= count


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Senales ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOBBY:
		_lobby_returns += 1


func _on_request_denied(kind: int) -> void:
	if kind == Protocol.Request.LOBBY_OPTIONS:
		_denied += 1


func _on_session_ended(reason: StringName) -> void:
	if not _leaving:
		_problems.append("la sesion termino cuando no tocaba: %s" % reason)
		_close()

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s', listos '%s', nivel '%s', cambios '%s', aviso '%s'"
				% [
					what,
					MatchState.describe(),
					PlayerRegistry.describe(),
					PlayerRegistry.describe_ready(),
					_lobby.describe_level(),
					" > ".join(_changes),
					_main.get_notice(),
				],
			)
		await stepped
		waited += 1


func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	for key: Key in [KEY_W, KEY_S, KEY_SPACE, KEY_UP, KEY_DOWN, KEY_ENTER, KEY_F5, KEY_F7]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_DEVICE)
	metrics["all_changes"] = " > ".join(_changes)
	metrics["problems"] = _problems.size()
	NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
