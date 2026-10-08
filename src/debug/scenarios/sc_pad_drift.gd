extends Scenario
## Un mando con desvio (drift) en el stick izquierdo, de principio a fin, en una partida de Main.
## Aqui el mando es simulado (va en el gate): un mando "de hardware" (su reposo no se da por bueno
## hasta verlo, ver PadState) cuyo stick izquierdo marca en reposo X = -0.88 e Y = 0.08 con un ruido
## de +/-0.006, que es lo medido en el mando de Xbox One de Erick. El escenario `pad_live` es este
## mismo guion con un mando de verdad.
##
## Nadie toca los sticks en toda la prueba. Los botones y la cruceta son eventos simulados.
##   a) 5 s en el lobby con el mando sin unirse: no se une nadie, no cambia el color ni el nivel, y
##      un proveedor de ese mando no da movimiento ni apuntado (su eje aun no es de fiar);
##   b) el mando pulsa A y se une: el reposo aprendido del stick izquierdo en X queda a menos de
##      0.03 del medido y se guarda en el archivo de ajustes; ya en la partida, su stickman no se
##      mueve del sitio en 5 s (cadera a 25 px como mucho) con el desvio presente;
##   c) la cruceta lo mueve 150 px o mas hacia cada lado;
##   d) apunta hacia donde se movio por ultima vez (el stick derecho esta suelto);
##   e) cada boton (A, X, B, Y, RB) llega una sola vez a su accion y a ninguna otra.
## Semilla 2: otro proceso, despues del 1 y con el mismo archivo: el reposo guardado se recupera
## solo, sin pulsar nada, antes de que acabe (a).
## Semilla 3 (solo con el mando simulado): el eje desviado no da senal hasta despues de unirse (el
## motor no informa de un eje hasta que se mueve algo: con el mando de verdad el X se quedo 8 s en 0
## antes de saltar a -0.78). Marca 0 durante (a) y al pulsar A; ya en la partida aparece desviado, y
## debe aprenderse solo en menos de un segundo sin que el stickman se mueva.
## Con el mando de verdad, antes de (a) se espera a que el eje de senal (hasta 30 s).
## Con --no-pad-compensation la compensacion se apaga: la prueba TIENE que fallar (el stickman se va
## corriendo 150 px o mas); asi se sabe que mide algo.
## El archivo es el de --settings-file; sin ese argumento, .out/settings/<escenario>.cfg.

signal stepped

const KB1_PLAYER: int = 0
const PAD_PLAYER: int = 1
const SIM_DEVICE: int = 0
const SIM_GUID: String = "mando-simulado-con-desvio"
const SIM_REST: Vector2 = Vector2(-0.88, 0.08)
const SIM_NOISE: float = 0.006
const ARG_NO_COMPENSATION: String = "no-pad-compensation"
const LEFT_X: int = 0
const REACT_TICKS: int = 20
const QUIET_TICKS: int = 600
## Lo que se espera a que el stick izquierdo de un mando de verdad de senal.
const SIGNAL_TIMEOUT_TICKS: int = 3600
## Semilla 3: tick de la espera en la partida en el que el eje mudo empieza a dar senal, y lo que
## puede tardar en aprenderse desde entonces (0.5 s quieto y un margen).
const SILENT_WAKE_TICK: int = 120
const LATE_LEARN_TICKS: int = 90
const HOLD_TICKS: int = 4
const RUN_TICKS: int = 80
const REST_TICKS: int = 60
const AIM_TICKS: int = 30
const BUTTON_GAP_TICKS: int = 40
const JUMP_TICKS: int = 130
const PLAYING_TIMEOUT_TICKS: int = 1200
const CALM_TIMEOUT_TICKS: int = 600
const CALM_TICKS: int = 60
const CALM_SPEED: float = 10.0
const BIAS_TOLERANCE: float = 0.03
const MAX_REST_DRIFT: float = 25.0
const MIN_RUNAWAY: float = 150.0
const MIN_MOVE: float = 150.0
const BUTTON_ORDER: Array[StringName] = [&"attack", &"block", &"ability", &"throw", &"jump"]

var _main: Main = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _device: int = SIM_DEVICE
var _guid: String = ""
var _path: String = ""
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _feeding: bool = false
## Semilla 3: el eje X del mando simulado aun no da senal.
var _silent_x: bool = false
var _counting: bool = false
var _presses: Dictionary[StringName, int] = { }
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 4800 + SIGNAL_TIMEOUT_TICKS


## Falso: el mando es simulado. `pad_live` lo cambia por el mando de verdad.
func _uses_real_pad() -> bool:
	return false


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_rng.seed = 20261008
	for button: StringName in PlayerInput.BUTTONS:
		_presses[button] = 0
	metrics["real_pad"] = _uses_real_pad()
	metrics["compensation"] = not CmdArgs.has_flag(ARG_NO_COMPENSATION)
	_silent_x = seed_value == 3 and not _uses_real_pad()
	if not _find_pad():
		return
	PadCalibration.enabled = not CmdArgs.has_flag(ARG_NO_COMPENSATION)
	# Los ajustes de esta corrida: la semilla 1 empieza sin archivo; la 2 lee el que dejo la 1.
	Settings.window_changes_enabled = false
	_path = CmdArgs.get_string(Settings.ARG_FILE)
	if _path.is_empty():
		_path = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(
			"settings/%s.cfg" % CmdArgs.get_string("scenario")
		)
	if seed_value != 2 and FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)
	Settings.boot(_path)
	PadCalibration.reset()
	metrics["settings_file"] = _path
	_run()


func step(_tick: int) -> void:
	if is_done():
		return
	if _feeding:
		_feed_simulated_rest()
	if _counting:
		_count_presses()
	stepped.emit()

# --- El mando ---


## Elige el mando de la prueba. Si hace falta uno de verdad y no lo hay, cierra el escenario.
func _find_pad() -> bool:
	if not _uses_real_pad():
		PadState.set_synthetic_identity(SIM_DEVICE, SIM_GUID, true)
		_device = SIM_DEVICE
		_guid = SIM_GUID
		_feeding = true
		_feed_simulated_rest()
		return true
	if PadState.is_synthetic_only():
		finish(false, "esta prueba usa un mando de verdad: lanzala con -Visual -Extra 'real-pads'")
		return false
	var devices: PackedInt32Array = PadState.get_real_devices()
	metrics["real_devices"] = Array(devices)
	if devices.is_empty():
		finish(false, "no hay ningun mando de verdad conectado (sin ventana el motor no ve mandos)")
		return false
	_device = devices[0]
	_guid = PadState.get_guid(_device)
	metrics["device"] = _device
	metrics["name"] = PadState.get_joy_name(_device)
	metrics["guid"] = _guid
	metrics["known"] = PadState.is_known(_device)
	_expect(PadState.is_known(_device), "el motor no conoce el mapeo de este mando")
	return true


## El stick izquierdo del mando simulado, suelto: su reposo desviado mas el ruido de un tick.
func _feed_simulated_rest() -> void:
	if not _silent_x:
		DebugInput.simulate_joy_axis(
			SIM_DEVICE,
			JOY_AXIS_LEFT_X,
			SIM_REST.x + _rng.randf_range(-SIM_NOISE, SIM_NOISE),
		)
	DebugInput.simulate_joy_axis(
		SIM_DEVICE,
		JOY_AXIS_LEFT_Y,
		SIM_REST.y + _rng.randf_range(-SIM_NOISE, SIM_NOISE),
	)

# --- Guion ---


func _run() -> void:
	_main.start_local_game()
	_main.get_device_join().join_device(InputRouter.DeviceKind.KB1)
	await _wait(REACT_TICKS)
	await _wait_for_signal()
	var rest: float = await _quiet_lobby()
	var drifting: bool = absf(rest) >= Settings.get_pad_deadzone()
	metrics["drifting"] = drifting
	await _join_with_a(rest, drifting)
	PlayerRegistry.request_set_ready(KB1_PLAYER, true)
	PlayerRegistry.request_set_ready(PAD_PLAYER, true)
	_expect(_main.get_round_flow().host_start_match(), "no se pudo empezar la partida")
	if not await _wait_playing():
		_close()
		return
	if not await _stay_put():
		# Se fue corriendo: lo demas ya no mide nada.
		_close()
		return
	var toward: int = -1 if _center().x > 0.0 else 1
	await _run_with_dpad(toward)
	await _run_with_dpad(-toward)
	await _press_every_button()
	_close()


## Con un mando de verdad: espera a que su stick izquierdo de senal en X (el motor calla un eje
## hasta que se mueve algo). Si no la da, la prueba sigue: para el juego ese stick esta sano.
func _wait_for_signal() -> void:
	var waited: int = 0
	while (
		_uses_real_pad() and waited < SIGNAL_TIMEOUT_TICKS
		and PadState.get_stick_axes(_device)[LEFT_X] == 0.0
	):
		await stepped
		waited += 1
	metrics["signal_wait_ticks"] = waited
	metrics["signal_seen"] = PadState.get_stick_axes(_device)[LEFT_X] != 0.0 or _silent_x


## (a) El mando no se ha unido. Devuelve lo que marca su stick izquierdo en X, de media.
func _quiet_lobby() -> float:
	var registry: String = PlayerRegistry.describe()
	var bindings: String = _router.describe()
	var color: int = PlayerRegistry.get_color_id(KB1_PLAYER)
	var level: String = _main.get_lobby_options().get_level_choice_name()
	_expect(_main.get_device_join().join_enabled, "el modo de unirse no esta activo en el lobby")
	_expect(PlayerRegistry.get_player_count() == 1, "al empezar hay %s" % registry)
	var probe: GamepadInputProvider = GamepadInputProvider.new(_device)
	var probe_input: PlayerInput = PlayerInput.new()
	var total: float = 0.0
	var low: float = INF
	var high: float = -INF
	var worst_move: float = 0.0
	var worst_aim: float = 0.0
	var changes: int = 0
	var adopted_tick: int = -1
	for tick: int in QUIET_TICKS:
		await stepped
		var raw: float = PadState.get_stick_axes(_device)[LEFT_X]
		total += raw
		low = minf(low, raw)
		high = maxf(high, raw)
		probe.poll(probe_input, tick)
		worst_move = maxf(worst_move, probe_input.move.length())
		worst_aim = maxf(worst_aim, probe_input.aim.length())
		if adopted_tick < 0 and PadCalibration.has_rest_bias(_device, LEFT_X):
			adopted_tick = tick
		if (
			PlayerRegistry.describe() != registry or _router.describe() != bindings
			or PlayerRegistry.get_color_id(KB1_PLAYER) != color
			or _main.get_lobby_options().get_level_choice_name() != level
		):
			changes += 1
	var rest: float = total / QUIET_TICKS
	metrics["rest_left_x"] = snappedf(rest, 0.001)
	metrics["rest_left_x_min"] = snappedf(low, 0.001)
	metrics["rest_left_x_max"] = snappedf(high, 0.001)
	metrics["rest_noise"] = snappedf(high - low, 0.001)
	metrics["rest_all_axes"] = Array(PadState.get_stick_axes(_device))
	metrics["quiet_changes"] = changes
	metrics["quiet_probe_move"] = snappedf(worst_move, 0.001)
	metrics["quiet_probe_aim"] = snappedf(worst_aim, 0.001)
	metrics["quiet_registry"] = PlayerRegistry.describe()
	metrics["quiet_bindings"] = _router.describe()
	metrics["bias_before_join"] = PadCalibration.describe(_device)
	metrics["bias_adopted_tick"] = adopted_tick
	_expect(changes == 0, "con el mando sin tocar, el lobby cambio en %d ticks" % changes)
	_expect(
		worst_move == 0.0 and worst_aim == 0.0,
		"antes de calibrar, el mando daria movimiento %.2f y apuntado %.2f"
		% [worst_move, worst_aim],
	)
	if absf(rest) < Settings.get_pad_deadzone():
		return rest
	if seed_value == 2:
		# El reposo que guardo la corrida anterior se recupera solo.
		var bias: float = PadCalibration.get_rest_bias(_device)[LEFT_X]
		_expect(adopted_tick >= 0, "el reposo guardado no se recupero sin pulsar nada")
		_expect(
			absf(bias - rest) <= BIAS_TOLERANCE,
			"el reposo recuperado es %.3f y el stick marca %.3f" % [bias, rest],
		)
	elif PadCalibration.enabled:
		_expect(adopted_tick < 0, "se aprendio un reposo sin que el mando pulsara nada")
		_expect(not PadCalibration.is_trusted(_device, LEFT_X), "el eje desviado se dio por bueno")
	return rest


## (b) El mando pulsa A: se une, y con eso se aprende y se guarda el reposo de su stick.
func _join_with_a(rest: float, drifting: bool) -> void:
	_counting = true
	DebugInput.simulate_joy_button(_device, JOY_BUTTON_A, true)
	await _wait(HOLD_TICKS)
	DebugInput.simulate_joy_button(_device, JOY_BUTTON_A, false)
	await _wait(REACT_TICKS)
	metrics["join_registry"] = PlayerRegistry.describe()
	metrics["join_bindings"] = _router.describe()
	_expect(
		PlayerRegistry.get_player_count() == 2,
		"tras pulsar A hay %s" % PlayerRegistry.describe(),
	)
	_expect(
		_router.find_device(InputRouter.DeviceKind.PAD, _device) == PAD_PLAYER,
		"el mando no quedo enlazado: %s" % _router.describe(),
	)
	var bias: float = PadCalibration.get_rest_bias(_device)[LEFT_X]
	metrics["bias_left_x"] = snappedf(bias, 0.001)
	metrics["bias_error"] = snappedf(absf(bias - rest), 0.001)
	metrics["bias_all_axes"] = PadCalibration.describe(_device)
	if _silent_x:
		_expect(
			not PadCalibration.has_rest_bias(_device, LEFT_X),
			"se aprendio de un eje sin senal",
		)
	if not drifting or not PadCalibration.enabled:
		return
	_expect(PadCalibration.has_rest_bias(_device, LEFT_X), "al unirse no se aprendio el reposo")
	_expect(
		absf(bias - rest) <= BIAS_TOLERANCE,
		"reposo aprendido %.3f, medido %.3f (max %.2f de diferencia)" % [bias, rest, BIAS_TOLERANCE],
	)
	var stored: float = Settings.get_pad_rest(_guid, LEFT_X)
	var saved: String = FileAccess.get_file_as_string(_path)
	metrics["stored_left_x"] = snappedf(stored, 0.001)
	metrics["stored_key"] = Settings.pad_rest_key(_guid, LEFT_X)
	metrics["file_has_pad_rest"] = saved.contains("[%s]" % Settings.SECTION_PAD_REST)
	_expect(Settings.has_pad_rest(_guid, LEFT_X), "el reposo no se apunto en los ajustes")
	_expect(
		saved.contains("[%s]" % Settings.SECTION_PAD_REST)
		and saved.contains(Settings.pad_rest_key(_guid, LEFT_X)),
		"el reposo no esta en %s" % _path,
	)
	_expect(
		absf(stored - rest) <= BIAS_TOLERANCE,
		"reposo guardado %.3f, medido %.3f" % [stored, rest],
	)


## (b) Ya en la partida y sin tocar nada: 5 s en el sitio. Falso si se fue corriendo.
func _stay_put() -> bool:
	var start: Vector2 = _center()
	var input: PlayerInput = _router.get_input(PAD_PLAYER)
	var drift: float = 0.0
	var worst_move: float = 0.0
	var worst_aim: float = 0.0
	var late: bool = _silent_x
	var learn_tick: int = -1
	for tick: int in QUIET_TICKS:
		if tick == SILENT_WAKE_TICK:
			# Semilla 3: el eje mudo empieza a dar senal, ya desviado.
			_silent_x = false
		await stepped
		drift = maxf(drift, _center().distance_to(start))
		worst_move = maxf(worst_move, input.move.length())
		worst_aim = maxf(worst_aim, input.aim.length())
		if learn_tick < 0 and PadCalibration.has_rest_bias(_device, LEFT_X):
			learn_tick = tick
	if late and PadCalibration.enabled:
		var bias: float = PadCalibration.get_rest_bias(_device)[LEFT_X]
		metrics["late_learn_ticks"] = learn_tick - SILENT_WAKE_TICK
		metrics["late_bias_left_x"] = snappedf(bias, 0.001)
		_expect(
			learn_tick >= SILENT_WAKE_TICK and learn_tick <= SILENT_WAKE_TICK + LATE_LEARN_TICKS,
			"el eje que aparecio desviado se aprendio en el tick %d (aparecio en el %d)"
			% [learn_tick, SILENT_WAKE_TICK],
		)
		_expect(
			absf(bias - SIM_REST.x) <= BIAS_TOLERANCE,
			"reposo aprendido tarde %.3f, el del mando es %.3f" % [bias, SIM_REST.x],
		)
	metrics["rest_drift_px"] = snappedf(drift, 0.1)
	metrics["rest_input_move"] = snappedf(worst_move, 0.001)
	metrics["rest_input_aim"] = snappedf(worst_aim, 0.001)
	metrics["runs_away"] = drift >= MIN_RUNAWAY
	_expect(
		drift <= MAX_REST_DRIFT,
		"con el mando suelto su stickman se mueve %.0f px en 5 s (max %.0f)"
		% [drift, MAX_REST_DRIFT],
	)
	_expect(worst_move == 0.0, "con el mando suelto hay movimiento %.2f" % worst_move)
	_expect(worst_aim == 0.0, "con el mando suelto y sin haberse movido apunta (%.2f)" % worst_aim)
	return drift <= MAX_REST_DRIFT


## (c) y (d) La cruceta hacia un lado: corre 150 px o mas, y despues sigue apuntando hacia alli.
func _run_with_dpad(direction: int) -> void:
	await _wait_calm()
	var label: String = "right" if direction > 0 else "left"
	var button: JoyButton = JOY_BUTTON_DPAD_RIGHT if direction > 0 else JOY_BUTTON_DPAD_LEFT
	var start: Vector2 = _center()
	var input: PlayerInput = _router.get_input(PAD_PLAYER)
	DebugInput.simulate_joy_button(_device, button, true)
	await _wait(RUN_TICKS)
	DebugInput.simulate_joy_button(_device, button, false)
	var moved: float = (_center().x - start.x) * direction
	metrics["dpad_%s_px" % label] = snappedf(moved, 0.1)
	_expect(moved >= MIN_MOVE, "cruceta %s: avanza %.0f px (min %.0f)" % [label, moved, MIN_MOVE])
	await _wait(REST_TICKS)
	var aim_faults: int = 0
	var move_faults: int = 0
	for tick: int in AIM_TICKS:
		await stepped
		if input.aim != Vector2(direction, 0.0):
			aim_faults += 1
		if input.move != Vector2.ZERO:
			move_faults += 1
	metrics["aim_after_%s" % label] = str(input.aim)
	_expect(aim_faults == 0, "tras la cruceta %s apunta a %s" % [label, input.aim])
	_expect(
		move_faults == 0,
		"soltada la cruceta sigue habiendo movimiento (%d ticks)" % move_faults,
	)


## (e) Cada boton del mando, uno a uno: llega a su accion una vez y a ninguna otra. A, el ultimo
## (salta). Unirse con A no conto como salto.
func _press_every_button() -> void:
	await _wait_calm()
	metrics["presses_before_buttons"] = _presses.duplicate()
	for action: StringName in PlayerInput.BUTTONS:
		_expect(
			_presses[action] == 0,
			"'%s' ya se habia pulsado %d veces" % [action, _presses[action]],
		)
	for index: int in BUTTON_ORDER.size():
		var action: StringName = BUTTON_ORDER[index]
		DebugInput.simulate_joy_button(_device, GamepadInputProvider.BUTTONS[action], true)
		await _wait(HOLD_TICKS)
		DebugInput.simulate_joy_button(_device, GamepadInputProvider.BUTTONS[action], false)
		await _wait(JUMP_TICKS if action == &"jump" else BUTTON_GAP_TICKS)
		for other: StringName in PlayerInput.BUTTONS:
			var expected: int = 1 if BUTTON_ORDER.find(other) <= index else 0
			_expect(
				_presses[other] == expected,
				"tras pulsar el boton de '%s', '%s' lleva %d pulsaciones (se esperaban %d)"
				% [action, other, _presses[other], expected],
			)
	metrics["presses"] = _presses.duplicate()

# --- Esperas y medidas ---


## El escenario corre antes que InputRouter en cada tick: lo que ve aqui es la entrada del tick
## anterior, todavia sin cerrar.
func _count_presses() -> void:
	var input: PlayerInput = _router.get_input(PAD_PLAYER)
	if input == null:
		return
	for button: StringName in PlayerInput.BUTTONS:
		if input.just_pressed(button):
			_presses[button] += 1


func _wait_playing() -> bool:
	for tick: int in PLAYING_TIMEOUT_TICKS:
		await stepped
		if (
			MatchState.phase == MatchState.Phase.PLAYING
			and _spawner.get_stickman(PAD_PLAYER) != null
		):
			return true
	_problems.append("la partida no llego a empezar")
	return false


## Los dos stickmen en el suelo y quietos CALM_TICKS seguidos.
func _wait_calm() -> void:
	var streak: int = 0
	for tick: int in CALM_TIMEOUT_TICKS:
		await stepped
		streak = streak + 1 if _all_calm() else 0
		if streak >= CALM_TICKS:
			return
	_problems.append("los jugadores no se quedan quietos")


func _all_calm() -> bool:
	for player_id: int in [KB1_PLAYER, PAD_PLAYER]:
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null or not stickman.is_grounded():
			return false
		if stickman.get_velocity().length() > CALM_SPEED:
			return false
	return true


func _center() -> Vector2:
	return _spawner.get_player_center(PAD_PLAYER)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _close() -> void:
	if is_done():
		return
	for button: JoyButton in PadState.get_pressed_buttons(_device):
		DebugInput.simulate_joy_button(_device, button, false)
	metrics["lives"] = _spawner.describe()
	metrics["ignored_real_events"] = PadState.get_ignored_real_events()
	metrics["muted_real_pads"] = PadState.get_muted_count()
	metrics["sticks"] = _router.describe_pads()
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))
