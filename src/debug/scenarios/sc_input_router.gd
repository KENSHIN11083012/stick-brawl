extends Scenario
## Cuatro jugadores locales en una partida de Main (entran en el lobby y el escenario la empieza),
## cada uno con su dispositivo: KB1, KB2, mando 0 y mando 1. Todo se maneja con eventos sinteticos de teclado y de mando, por el camino
## completo: Input -> InputRouter -> proveedor -> PlayerInput -> Stickman. Comprueba que:
##   - cada dispositivo mueve y hace saltar SOLO a su stickman (los demas no se mueven del sitio);
##   - cada pulsacion de salto es "recien pulsado" durante 1 tick exacto y da 1 salto, tambien si es
##     un toque que baja y sube entre dos ticks;
##   - las teclas de KB1 y KB2 pulsadas a la vez no se mezclan;
##   - el stick con 0.2 de inclinacion no mueve (zona muerta) y con 0.9 corre.
## El mando 0 se mueve con el stick y el mando 1 con la cruceta.

enum Kind {
	GATHER,
	MOVE,
	JUMP,
	TAP,
	TOGETHER,
	STICK_LOW,
	STICK_HIGH,
}

const DEVICES: int = 4
const KB1: int = 0
const KB2: int = 1
const PAD_A: int = 2
const PAD_B: int = 3
const DEVICE_NAMES: PackedStringArray = ["KB1", "KB2", "PAD0", "PAD1"]
## `device` de Godot de cada mando simulado.
const PAD_A_DEVICE: int = 0
const PAD_B_DEVICE: int = 1
const SETTLE_TICKS: int = 150
const RUN_TICKS: int = 80
## Lo que se sigue mirando a los demas despues de soltar (el que corria aun esta frenando).
const REST_TICKS: int = 60
const KEY_HOLD_TICKS: int = 4
const JUMP_TICKS: int = 130
## En el paso de los dos teclados: cuando saltan, ya parados tras correr.
const TOGETHER_JUMP_TICK: int = 230
const STICK_TICKS: int = 120
const CALM_TIMEOUT_TICKS: int = 600
const CALM_SPEED: float = 10.0
## Ticks seguidos que todos deben llevar quietos: tras aterrizar, un stickman tarda en acabar de
## ponerse de pie aunque ya casi no se mueva.
const CALM_TICKS: int = 60
const MIN_OWN_MOVE: float = 150.0
const MAX_OTHER_MOVE: float = 25.0
const STICK_LOW: float = 0.2
const STICK_HIGH: float = 0.9
## Sitio que debe quedar hasta el borde del suelo para correr hacia fuera sin caerse del nivel.
const RUN_ROOM: float = 400.0
const FLOOR_HALF_WIDTH: float = 580.0
## Donde hace clic el raton simulado (una esquina de la pantalla).
const CLICK_AT: Vector2 = Vector2(60.0, 60.0)

var _main: Main = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _plan: Array[Vector2i] = []
var _index: int = 0
var _stage_tick: int = 0
var _entered: bool = false
var _calm: bool = false
var _calm_streak: int = 0
var _tick: int = 0
var _jumps: PackedInt32Array = [0, 0, 0, 0]
var _expected_jumps: PackedInt32Array = [0, 0, 0, 0]
## Ticks en los que el salto de cada jugador fue "recien pulsado".
var _press_ticks: PackedInt32Array = [0, 0, 0, 0]
var _start: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
var _max_moved: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0]
var _directions: PackedInt32Array = [0, 0, 0, 0]
var _worst_other_move: float = 0.0
var _own_moves: Dictionary[String, float] = { }
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 5800


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_spawner.player_spawned.connect(_on_player_spawned)
	# Sesion local en el lobby: el jugador 0 (KB1) entra como si pulsara unirse y los otros tres se
	# enlazan a mano. Con los cuatro dentro y listos empieza la partida; el guion espera a que
	# acabe la cuenta atras (hasta entonces la entrada esta bloqueada).
	_main.start_local_game()
	_main.get_device_join().join_device(InputRouter.DeviceKind.KB1)
	_router.bind_device(KB2, InputRouter.DeviceKind.KB2)
	_router.bind_device(PAD_A, InputRouter.DeviceKind.PAD, PAD_A_DEVICE)
	_router.bind_device(PAD_B, InputRouter.DeviceKind.PAD, PAD_B_DEVICE)
	for local_index: int in range(1, DEVICES):
		PlayerRegistry.request_add_player(local_index)
	for player_id: int in DEVICES:
		PlayerRegistry.request_set_ready(player_id, true)
	# Sin habilidades (opcion del lobby): aqui se pulsa el boton de habilidad solo para ver que llega
	# a la entrada de su jugador, y una embestida de verdad moveria a los demas, que es lo que se mide.
	_main.get_lobby_options().request_set_abilities_enabled(false)
	if not _main.get_round_flow().host_start_match():
		_problems.append("no se pudo empezar la partida con los cuatro jugadores")
	_plan.append(Vector2i(Kind.GATHER, 0))
	for device: int in DEVICES:
		_plan.append(Vector2i(Kind.MOVE, device))
		_plan.append(Vector2i(Kind.JUMP, device))
	for device: int in DEVICES:
		_plan.append(Vector2i(Kind.TAP, device))
	_plan.append(Vector2i(Kind.TOGETHER, 0))
	_plan.append(Vector2i(Kind.STICK_LOW, PAD_A))
	_plan.append(Vector2i(Kind.STICK_HIGH, PAD_A))


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	_count_presses()
	# Entre paso y paso, todos quietos y en el suelo: asi lo que se mide es solo de ese paso.
	if not _calm:
		_calm_streak = _calm_streak + 1 if _all_calm() else 0
		if _calm_streak >= CALM_TICKS:
			_calm = true
			_calm_streak = 0
			_stage_tick = tick
		elif tick - _stage_tick > CALM_TIMEOUT_TICKS + SETTLE_TICKS:
			_problems.append("los jugadores no se quedan quietos antes del paso %d" % _index)
			_close()
		return
	var first: bool = not _entered
	_entered = true
	var held: int = tick - _stage_tick
	var device: int = _plan[_index].y
	if first:
		_watch_start()
	_watch()
	match _plan[_index].x:
		Kind.GATHER:
			_step_gather()
		Kind.MOVE:
			_step_move(first, held, device)
		Kind.JUMP:
			_step_jump(first, held, device, false)
		Kind.TAP:
			_step_jump(first, held, device, true)
		Kind.TOGETHER:
			_step_together(first, held)
		Kind.STICK_LOW:
			_step_stick_low(first, held)
		Kind.STICK_HIGH:
			_step_stick_high(first, held)

# --- Pasos ---


func _step_gather() -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["bindings"] = _router.describe()
	if PlayerRegistry.describe() != "0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3":
		_problems.append("registro inesperado: %s" % PlayerRegistry.describe())
	if _router.describe() != "0:KB1 1:KB2 2:PAD0 3:PAD1":
		_problems.append("enlaces inesperados: %s" % _router.describe())
	for device: int in DEVICES:
		var input: PlayerInput = _router.get_input(device)
		if input == null or input.player_id != device or _stickman(device).input != input:
			_problems.append(
				"el jugador %d no lee la entrada de %s" % [device, DEVICE_NAMES[device]]
			)
	_next()


## Un dispositivo corre hacia el centro del nivel; los demas no tocan nada.
func _step_move(first: bool, held: int, device: int) -> void:
	if first:
		_directions[device] = _toward_center(device)
		_hold_move(device, _directions[device])
	elif held == RUN_TICKS:
		_hold_move(device, 0)
		_check_own_move("move_%s" % DEVICE_NAMES[device], device, MIN_OWN_MOVE)
	elif held >= RUN_TICKS + REST_TICKS:
		_check_others([device], "al correr %s" % DEVICE_NAMES[device])
		_next()


## Un dispositivo pulsa saltar (mantenido unos ticks, o un toque mas corto que un tick).
func _step_jump(first: bool, held: int, device: int, tap: bool) -> void:
	if first:
		_expected_jumps[device] += 1
		if tap:
			_tap_jump(device)
		else:
			_hold_jump(device, true)
	elif held == KEY_HOLD_TICKS and not tap:
		_hold_jump(device, false)
	elif held >= JUMP_TICKS:
		var label: String = "toque corto" if tap else "salto"
		_check_jumps("%s de %s" % [label, DEVICE_NAMES[device]])
		_check_others([device], "en el %s de %s" % [label, DEVICE_NAMES[device]])
		_next()


## KB1 y KB2 a la vez: corren en sentidos contrarios, saltan en el mismo tick y cada uno pulsa
## ademas un boton que el otro no. Los mandos no tocan nada.
## Los botones son bloquear (KB1: clic derecho) y habilidad (KB2: N). Hasta 4c eran atacar y
## bloquear; desde que atacar golpea, ese toque era un jab que lanzaba al jugador que hubiera
## delante, y aqui se mide que los demas no se mueven. Bloquear (el escudo) no mueve a nadie.
func _step_together(first: bool, held: int) -> void:
	if first:
		_directions[KB1] = _toward_center(KB1)
		_directions[KB2] = -_directions[KB1]
		var target: float = _center(KB2).x + _directions[KB2] * RUN_ROOM
		if absf(target) > FLOOR_HALF_WIDTH:
			_problems.append("KB2 no tiene sitio para correr en sentido contrario a KB1")
			_directions[KB2] = _directions[KB1]
		_hold_move(KB1, _directions[KB1])
		_hold_move(KB2, _directions[KB2])
		DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_RIGHT, true)
		DebugInput.simulate_key(KEY_N, true)
	elif held == KEY_HOLD_TICKS:
		var first_input: PlayerInput = _router.get_input(KB1)
		var second_input: PlayerInput = _router.get_input(KB2)
		var separate: bool = (
			first_input.is_held(&"block") and not first_input.is_held(&"ability")
			and second_input.is_held(&"ability") and not second_input.is_held(&"block")
			and signf(first_input.move.x) == _directions[KB1]
			and signf(second_input.move.x) == _directions[KB2]
		)
		metrics["keyboards_separate"] = separate
		if not separate:
			_problems.append("las teclas de KB1 y KB2 pulsadas a la vez se mezclan")
		for pad: int in [PAD_A, PAD_B]:
			var pad_input: PlayerInput = _router.get_input(pad)
			if pad_input.to_bits() != 0 or pad_input.move != Vector2.ZERO:
				_problems.append("el teclado llega a la entrada de %s" % DEVICE_NAMES[pad])
		DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_RIGHT, false)
		DebugInput.simulate_key(KEY_N, false)
	elif held == RUN_TICKS:
		_hold_move(KB1, 0)
		_hold_move(KB2, 0)
		_check_own_move("together_KB1", KB1, MIN_OWN_MOVE)
		_check_own_move("together_KB2", KB2, MIN_OWN_MOVE)
	elif held == TOGETHER_JUMP_TICK:
		_expected_jumps[KB1] += 1
		_expected_jumps[KB2] += 1
		_hold_jump(KB1, true)
		_hold_jump(KB2, true)
	elif held == TOGETHER_JUMP_TICK + KEY_HOLD_TICKS:
		_hold_jump(KB1, false)
		_hold_jump(KB2, false)
	elif held >= TOGETHER_JUMP_TICK + JUMP_TICKS:
		_check_jumps("salto de KB1 y KB2 a la vez")
		_check_others([KB1, KB2], "con KB1 y KB2 a la vez")
		_next()


## Stick apenas inclinado: dentro de la zona muerta, nadie se mueve.
func _step_stick_low(first: bool, held: int) -> void:
	if first:
		_directions[PAD_A] = _toward_center(PAD_A)
		DebugInput.simulate_joy_axis(PAD_A_DEVICE, JOY_AXIS_LEFT_X, STICK_LOW * _directions[PAD_A])
	elif held >= STICK_TICKS:
		metrics["stick_low_drift_px"] = snappedf(_max_moved[PAD_A], 0.1)
		_check_others([], "con el stick a %.1f" % STICK_LOW)
		# El stick sigue inclinado: el paso siguiente lo empuja mas, sin soltarlo.
		_next(false)


## Stick casi a fondo: corre.
func _step_stick_high(first: bool, held: int) -> void:
	if first:
		DebugInput.simulate_joy_axis(PAD_A_DEVICE, JOY_AXIS_LEFT_X, STICK_HIGH * _directions[PAD_A])
	elif held == STICK_TICKS:
		DebugInput.simulate_joy_axis(PAD_A_DEVICE, JOY_AXIS_LEFT_X, 0.0)
		_check_own_move("stick_high", PAD_A, MIN_OWN_MOVE)
	elif held >= STICK_TICKS + REST_TICKS:
		_check_others([PAD_A], "con el stick a %.1f" % STICK_HIGH)
		_next()

# --- Dispositivos simulados ---


## Mantiene "mover" hacia la izquierda (-1) o la derecha (+1) en un dispositivo; 0 lo suelta.
func _hold_move(device: int, direction: int) -> void:
	match device:
		KB1:
			DebugInput.simulate_key(KEY_A, direction < 0)
			DebugInput.simulate_key(KEY_D, direction > 0)
		KB2:
			DebugInput.simulate_key(KEY_LEFT, direction < 0)
			DebugInput.simulate_key(KEY_RIGHT, direction > 0)
		PAD_A:
			DebugInput.simulate_joy_axis(PAD_A_DEVICE, JOY_AXIS_LEFT_X, float(direction))
		PAD_B:
			DebugInput.simulate_joy_button(PAD_B_DEVICE, JOY_BUTTON_DPAD_LEFT, direction < 0)
			DebugInput.simulate_joy_button(PAD_B_DEVICE, JOY_BUTTON_DPAD_RIGHT, direction > 0)


func _hold_jump(device: int, pressed: bool) -> void:
	match device:
		KB1:
			DebugInput.simulate_key(KEY_W, pressed)
		KB2:
			DebugInput.simulate_key(KEY_UP, pressed)
		PAD_A:
			DebugInput.simulate_joy_button(PAD_A_DEVICE, JOY_BUTTON_A, pressed)
		PAD_B:
			DebugInput.simulate_joy_button(PAD_B_DEVICE, JOY_BUTTON_A, pressed)


## Toque que baja y sube antes del siguiente tick, con la otra tecla de salto de cada teclado.
func _tap_jump(device: int) -> void:
	match device:
		KB1:
			DebugInput.simulate_key_tap(KEY_SPACE)
		KB2:
			DebugInput.simulate_key_tap(KEY_CTRL)
		PAD_A:
			DebugInput.simulate_joy_button_tap(PAD_A_DEVICE, JOY_BUTTON_A)
		PAD_B:
			DebugInput.simulate_joy_button_tap(PAD_B_DEVICE, JOY_BUTTON_A)

# --- Medidas ---


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	var stickman: Stickman = node as Stickman
	if stickman != null:
		stickman.jumped.connect(_on_jumped.bind(player_id))


func _on_jumped(_air: bool, player_id: int) -> void:
	_jumps[player_id] += 1


## El escenario corre antes que InputRouter en cada tick: lo que ve aqui es la entrada del tick
## anterior, todavia sin cerrar.
func _count_presses() -> void:
	for device: int in DEVICES:
		var input: PlayerInput = _router.get_input(device)
		if input != null and input.just_pressed(&"jump"):
			_press_ticks[device] += 1


func _watch_start() -> void:
	for device: int in DEVICES:
		_start[device] = _center(device)
		_max_moved[device] = 0.0


func _watch() -> void:
	for device: int in DEVICES:
		_max_moved[device] = maxf(_max_moved[device], _center(device).distance_to(_start[device]))


## Lo que avanzo un jugador en el sentido que se le pidio desde que empezo el paso.
func _check_own_move(key: String, device: int, minimum: float) -> void:
	var moved: float = (_center(device).x - _start[device].x) * _directions[device]
	_own_moves[key] = snappedf(moved, 0.1)
	if moved < minimum:
		_problems.append("%s: su jugador avanza %.0f px (min %.0f)" % [key, moved, minimum])


## Nadie mas que `movers` se ha movido del sitio en todo el paso.
func _check_others(movers: Array[int], moment: String) -> void:
	for device: int in DEVICES:
		if movers.has(device):
			continue
		_worst_other_move = maxf(_worst_other_move, _max_moved[device])
		if _max_moved[device] > MAX_OTHER_MOVE:
			_problems.append(
				"el jugador de %s se mueve %.0f px %s (max %.0f)"
				% [DEVICE_NAMES[device], _max_moved[device], moment, MAX_OTHER_MOVE],
			)


## Cada jugador ha saltado tantas veces como se ha pulsado su boton, y cada pulsacion fue "recien
## pulsado" durante un solo tick.
func _check_jumps(moment: String) -> void:
	for device: int in DEVICES:
		if _jumps[device] != _expected_jumps[device]:
			_problems.append(
				"tras el %s, el jugador de %s lleva %d saltos (se esperaban %d)"
				% [moment, DEVICE_NAMES[device], _jumps[device], _expected_jumps[device]],
			)
		if _press_ticks[device] != _expected_jumps[device]:
			_problems.append(
				"tras el %s, el salto de %s fue 'recien pulsado' %d ticks (se esperaban %d)"
				% [moment, DEVICE_NAMES[device], _press_ticks[device], _expected_jumps[device]],
			)


func _all_calm() -> bool:
	if MatchState.phase != MatchState.Phase.PLAYING:
		return false
	if _tick < SETTLE_TICKS or _spawner.get_spawned_ids().size() != DEVICES:
		return false
	for device: int in DEVICES:
		var stickman: Stickman = _stickman(device)
		if stickman == null or not stickman.is_grounded():
			return false
		if stickman.get_velocity().length() > CALM_SPEED:
			return false
	return true


func _stickman(device: int) -> Stickman:
	return _spawner.get_stickman(device)


func _center(device: int) -> Vector2:
	return _spawner.get_player_center(device)


func _toward_center(device: int) -> int:
	return -1 if _center(device).x > 0.0 else 1

# --- Avance y cierre ---


func _next(wait_calm: bool = true) -> void:
	_index += 1
	_stage_tick = _tick
	_entered = false
	_calm = not wait_calm
	if _index >= _plan.size():
		_close()


func _close() -> void:
	for key: Key in [KEY_A, KEY_D, KEY_W, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_N]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_mouse(get_viewport(), CLICK_AT)
	DebugInput.release_joy(PAD_A_DEVICE)
	DebugInput.release_joy(PAD_B_DEVICE)
	metrics["jumps"] = Array(_jumps)
	metrics["expected_jumps"] = Array(_expected_jumps)
	metrics["jump_press_ticks"] = Array(_press_ticks)
	metrics["own_move_px"] = _own_moves
	metrics["worst_other_move_px"] = snappedf(_worst_other_move, 0.1)
	metrics["lives"] = _spawner.describe()
	if _spawner.describe() != "P0_L0 P1_L0 P2_L0 P3_L0":
		_problems.append("alguien reaparecio durante la prueba: %s" % _spawner.describe())
	finish(_problems.is_empty(), "; ".join(_problems))
