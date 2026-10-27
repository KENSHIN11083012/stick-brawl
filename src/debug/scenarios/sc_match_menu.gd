extends Scenario
## Menu de la partida (Esc o Start), con teclas y botones simulados. Semilla 1, de tres formas:
##   sin argumentos de red   partida en este PC con dos jugadores (KB1 y un mando)
##   --host                  anfitrion con un jugador (KB1)
##   --join=...              cliente con un jugador (KB1)
## En este PC comprueba:
##   - Esc abre y cierra; Start de un mando, tambien. Con el menu abierto, "correr" mantenido en los
##     dos dispositivos no mueve a nadie; al cerrarlo con todo aun pulsado, tampoco; soltando y
##     volviendo a pulsar, corren. Lo mismo con los botones (atacar, bloquear);
##   - con el mando: cruceta, A y B recorren el menu, abren las opciones y vuelven, piden confirmar
##     la salida y la cancelan. Mientras esta abierto, siempre hay una entrada (y solo una) con el foco;
##   - las teclas de prueba no hacen nada con el menu abierto y si con el cerrado;
##   - "Salir al lobby" confirmado: en el lobby en menos de 2 s, con el registro igual y el mundo vacio;
##   - se abre durante la cuenta atras y en el fin de ronda; en este PC la partida queda en pausa
##     (la cuenta atras y el fin de ronda no avanzan) hasta cerrarlo, y entonces sigue;
##   - con la partida terminada ya no esta disponible.
## En red, con la hora de red como guion (la misma en los dos procesos):
##   - primero el cliente y luego el anfitrion abren su menu: el que lo abre no mueve a su stickman
##     aunque mantenga "correr" (ni al cerrarlo, hasta soltar y volver a pulsar), y el otro proceso
##     juega igual que siempre: su jugador corre, y el titere del que tiene el menu abierto no se mueve;
##   - "Salir al lobby" en el anfitrion lleva a los dos al lobby en menos de 2 s, con todo en su sitio;
##   - en otra partida, "Salir de la partida" en el cliente: su hueco queda libre en el anfitrion en
##     menos de 1 s, el cliente acaba en el menu principal, en local, y la partida del anfitrion sigue.
## Semillas 2 y 3: el menu quieto encima de una partida (la lista y la confirmacion), para las capturas.
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
## Donde hace clic el raton simulado: una esquina de la pantalla, fuera del recuadro del menu.
const CLICK_AT: Vector2 = Vector2(60.0, 60.0)
const WAIT_TICKS: int = 1200
const KEY_TICKS: int = 6
const GAP_TICKS: int = 8
const REACT_TICKS: int = 30
const SETTLE_TICKS: int = 150
const RUN_TICKS: int = 120
const LEAK_TICKS: int = 60
const BUTTON_TICKS: int = 20
const HOLD_TICKS: int = 120
## Ticks que se mira que la partida no avanza con el menu abierto (en este PC queda en pausa).
const PAUSED_TICKS: int = 240
## Lo que puede moverse la cadera de un stickman sin entrada (asentarse de pie).
const MAX_BLOCKED_MOVE: float = 15.0
const MIN_OWN_MOVE: float = 150.0
const MAX_PUPPET_DRIFT: float = 25.0
## El titere va con 100 ms de retraso: al medir aun le falta un poco para llegar.
const MIN_PUPPET_MOVE: float = 120.0
const MAX_LOBBY_MS: int = 2000
const MAX_SLOT_FREE_MS: int = 1000
## Dos jugadores a mas de esto corren uno hacia el otro; mas cerca, se alejan (nunca se cruzan).
const FAR_APART: float = 600.0
const RUN_REACH: float = 450.0
const SAFE_X: float = 580.0
## Guion de red, en ms desde el inicio de la ronda. Cada ventana: abrir, correr, cerrar y medir.
const WINDOW_CLIENT_MS: int = 1500
const WINDOW_HOST_MS: int = 5000
const LEAVE_PREPARE_MS: int = 8400
const LEAVE_MS: int = 9500
const QUIT_PREPARE_MS: int = 1200
const QUIT_MS: int = 2500
## Dentro de una ventana, en ms desde que empieza.
const W_SAMPLE_MS: int = 300
const W_RUN_MS: int = 700
const W_CLOSE_MS: int = 1400
const W_CHECK_MS: int = 1900
const W_AGAIN_MS: int = 2100
const W_END_MS: int = 3200
const KB1: String = "KB1"
const PAD0: String = "PAD0"
const PAD_DEVICE: int = 0
const SHOT_OPEN_TICKS: int = 60
const SHOT_END_TICKS: int = 110
const ENTRIES_HOST: String = "Seguir | Reiniciar ronda | Opciones | Salir al lobby"
const ENTRIES_CLIENT: String = "Seguir | Opciones | Salir de la partida"
const ENTRIES_CONFIRM: String = "No, seguir jugando | Si, salir"
const LOG_UNTIL_LOBBY: String = "LOADING/r1/l0 > COUNTDOWN/r1/l0 > PLAYING/r1/l0 > MATCH_END/r1/l0 > LOBBY/r0/l-1"

var _main: Main = null
var _menu: MatchMenu = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _flow: RoundFlow = null
var _world: Node = null
var _role: String = "local"
var _tick: int = 0
var _leaving: bool = false
var _end_expected: bool = false
var _ended: bool = false
var _end_reason: String = ""
var _world_nodes_at_start: int = 0
var _phase_log: PackedStringArray = PackedStringArray()
var _lobby_returns: int = 0
var _lobby_at_ms: int = 0
var _usual_match_end_ms: int = 0
var _registry_in_match: String = ""
## Ticks con el menu abierto, y cuantos de ellos sin exactamente una entrada con el foco.
var _open_ticks: int = 0
var _unfocused_ticks: int = 0
var _blocked_moves: Array[float] = []
var _own_moves: Array[float] = []
var _puppet_moves: Array[float] = []
var _puppet_drifts: Array[float] = []
var _watch_slot: bool = false
var _slot_free_ms: int = -1
var _quit_at_ms: int = 0
## Semillas 2 y 3: tick en el que empezo la ronda.
var _shot_from: int = -1
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 900 if seed_value != 1 else 9000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_flow = _main.get_round_flow()
	_world = _main.get_node("World")
	_world_nodes_at_start = _count_nodes(_world)
	if seed_value != 1:
		_main.enable_quick(1)
		_main.start_local_game()
		_menu = _main.get_match_menu()
		return
	# Las pausas de fin de ronda y de partida son las del juego (3 s): lo que tarda "Salir al lobby"
	# se mide tal como lo vera un jugador.
	_usual_match_end_ms = _flow.match_end_ms
	metrics["match_end_ms"] = _usual_match_end_ms
	MatchState.phase_changed.connect(_on_phase_changed)
	PlayerRegistry.changed.connect(_on_registry_changed)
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
	_menu = _main.get_match_menu()
	if _role == "host":
		_run_host()
	elif _role == "client":
		_run_client()
	else:
		_run_local()


func step(tick: int) -> void:
	_tick = tick
	if seed_value != 1:
		_step_shot()
		return
	if is_done():
		return
	if _menu != null and _menu.is_open():
		_open_ticks += 1
		if _menu.get_focused_count() != 1:
			_unfocused_ticks += 1
	stepped.emit()

# --- Guion en este PC ---


func _run_local() -> void:
	await _join(KB1, 0)
	await _pick_test_level()
	await _join(PAD0, 1)
	_expect(not _menu.available, "en el lobby el menu de la partida esta disponible")
	await _start_match([KB1, PAD0])
	await _wait(SETTLE_TICKS)
	_registry_in_match = PlayerRegistry.describe()
	await _check_run_is_blocked("esc", "esc")
	await _check_buttons_are_blocked()
	await _walk_with_pad()
	await _check_debug_keys()
	await _leave_to_lobby_with_keys()
	_expect(
		" > ".join(_phase_log) == LOG_UNTIL_LOBBY,
		"fases hasta el lobby: %s" % " > ".join(_phase_log),
	)
	# Otra partida: el menu en la cuenta atras, en la ronda y en el fin de ronda.
	await _wait(REACT_TICKS)
	await _start_match([KB1, PAD0], MatchState.Phase.COUNTDOWN)
	await _wait(REACT_TICKS)
	await _open("esc")
	_expect(
		_router.frozen and _router.suspended,
		"en la cuenta atras con el menu abierto la entrada no esta bloqueada",
	)
	await _check_paused(MatchState.Phase.COUNTDOWN, "la cuenta atras")
	await _tap_key(KEY_ESCAPE)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	await _wait(SETTLE_TICKS)
	await _check_run_is_blocked("start", "start")
	await _tap_key(KEY_F6)
	await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el fin de ronda")
	await _open("start")
	await _check_paused(MatchState.Phase.ROUND_END, "el fin de ronda")
	await _tap_pad(JOY_BUTTON_START)
	await _wait_until(_is_phase.bind(MatchState.Phase.MATCH_END), WAIT_TICKS, "el fin de partida")
	_expect(not _menu.available, "al terminar la partida el menu sigue disponible")
	await _tap_key(KEY_ESCAPE)
	_expect(not _menu.is_open(), "el menu se abre con la partida terminada")
	await _wait_until(_lobby_returns_are.bind(2), WAIT_TICKS, "volver al lobby")
	_record_final()
	_close()


## Con el menu abierto en una partida en este PC, la partida esta en pausa: la fase `phase` y la hora
## de la partida no cambian en PAUSED_TICKS ticks. El menu sigue abierto.
func _check_paused(phase: MatchState.Phase, what: String) -> void:
	var clock_ms: int = NetManager.now_ms()
	await _wait(PAUSED_TICKS)
	_expect(_menu.is_open(), "el menu se cerro solo en %s" % what)
	_expect(get_tree().paused, "con el menu abierto en %s la partida no esta en pausa" % what)
	_expect(MatchState.phase == phase, "con la partida en pausa paso %s" % what)
	var advanced_ms: int = NetManager.now_ms() - clock_ms
	metrics["paused_clock_ms"] = advanced_ms
	_expect(
		advanced_ms == 0,
		"con la partida en pausa la hora avanzo %d ms en %s" % [advanced_ms, what],
	)


## Con el menu abierto, "correr" mantenido en los dos dispositivos no mueve a nadie; al cerrarlo
## con todo pulsado, tampoco; despues de soltar y volver a pulsar, corren los dos.
## `open_with` "" = el menu ya esta abierto.
func _check_run_is_blocked(open_with: String, close_with: String) -> void:
	if not open_with.is_empty():
		await _open(open_with)
	var ids: PackedInt32Array = _spawner.get_spawned_ids()
	var start: Dictionary[int, Vector2] = { }
	var direction: Dictionary[int, int] = { }
	for player_id: int in ids:
		start[player_id] = _spawner.get_player_center(player_id)
		direction[player_id] = _run_direction(player_id)
		_hold_run(_device_of(player_id), direction[player_id])
	var worst: float = 0.0
	for tick: int in RUN_TICKS:
		await stepped
		worst = maxf(worst, _worst_distance(ids, start))
	_expect(_menu.is_open(), "el menu se cerro solo mientras se corria")
	metrics["blocked_move_px"] = snappedf(worst, 0.1)
	_blocked_moves.append(snappedf(worst, 0.1))
	_expect(
		worst <= MAX_BLOCKED_MOVE,
		"con el menu abierto un stickman se movio %.1f px (max %.0f)" % [worst, MAX_BLOCKED_MOVE],
	)
	# Cerrar con todo aun pulsado: lo pulsado era para el menu.
	_tap_now(close_with)
	await _wait(2)
	_expect(not _menu.is_open(), "el menu no se cerro con '%s'" % close_with)
	_expect(not _router.suspended, "con el menu cerrado la entrada sigue en suspenso")
	for tick: int in LEAK_TICKS:
		await stepped
		worst = maxf(worst, _worst_distance(ids, start))
	metrics["leak_move_px"] = snappedf(worst, 0.1)
	_expect(
		worst <= MAX_BLOCKED_MOVE,
		"al cerrar el menu, lo que seguia pulsado movio a un stickman %.1f px (max %.0f)"
		% [worst, MAX_BLOCKED_MOVE],
	)
	for player_id: int in ids:
		_hold_run(_device_of(player_id), 0)
	await _wait(GAP_TICKS)
	for player_id: int in ids:
		start[player_id] = _spawner.get_player_center(player_id)
		direction[player_id] = _run_direction(player_id)
	for player_id: int in ids:
		_hold_run(_device_of(player_id), direction[player_id])
	await _wait(RUN_TICKS)
	for player_id: int in ids:
		_hold_run(_device_of(player_id), 0)
		var advance: float = (_spawner.get_player_center(player_id).x - start[player_id].x) * direction[
			player_id
		]
		_own_moves.append(snappedf(advance, 0.1))
		_expect(
			advance >= MIN_OWN_MOVE,
			"tras soltar y volver a pulsar, el jugador %d avanza %.0f px (min %.0f)"
			% [player_id, advance, MIN_OWN_MOVE],
		)
	await _wait(SETTLE_TICKS)


## Botones mantenidos al cerrarse el menu: atacar (clic izquierdo, el raton de KB1; era F hasta que
## los controles cambiaron) y bloquear (B, mando: es ademas el boton que lo cierra). No cuentan hasta
## soltarlos y volver a pulsarlos. El clic va a una esquina, lejos de los botones del menu.
func _check_buttons_are_blocked() -> void:
	await _open("esc")
	var keyboard: PlayerInput = _router.get_input(0)
	var pad: PlayerInput = _router.get_input(1)
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, true)
	await _wait(2)
	DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_B, true)
	await _wait(2)
	_expect(not _menu.is_open(), "B no cerro el menu")
	var leaked: int = 0
	for tick: int in BUTTON_TICKS:
		await stepped
		if keyboard.is_held(&"attack") or pad.is_held(&"block"):
			leaked += 1
	metrics["button_leak_ticks"] = leaked
	_expect(leaked == 0, "un boton mantenido al cerrar el menu conto %d ticks" % leaked)
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, false)
	DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_B, false)
	await _wait(GAP_TICKS)
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, true)
	DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_B, true)
	await _wait(3)
	_expect(
		keyboard.is_held(&"attack") and pad.is_held(&"block"),
		"tras soltar y volver a pulsar, los botones no cuentan",
	)
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, false)
	DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_B, false)
	await _wait(SETTLE_TICKS)


## Todo el menu con el mando: Start, cruceta, A y B.
func _walk_with_pad() -> void:
	await _open("start")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	_expect_focus("Reiniciar ronda", "cruceta abajo")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	_expect_focus("Opciones", "cruceta abajo otra vez")
	await _tap_pad(JOY_BUTTON_A)
	var options: Options = _menu.get_options()
	_expect(
		options.is_open() and _menu.get_view_name() == "OPTIONS",
		"A en 'Opciones' no las abrio",
	)
	_expect(
		options.get_focused_key() == Settings.KEYS[0],
		"las opciones no empiezan en la primera fila",
	)
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	_expect(
		options.get_focused_key() == Settings.KEYS[1],
		"la cruceta no mueve el foco en las opciones",
	)
	await _tap_pad(JOY_BUTTON_B)
	_expect(not options.is_open(), "B no cerro las opciones")
	_expect(_menu.is_open() and _menu.get_view_name() == "LIST", "B en las opciones cerro el menu")
	_expect_focus("Opciones", "al volver de las opciones")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	_expect_focus("Salir al lobby", "cruceta abajo desde las opciones")
	await _tap_pad(JOY_BUTTON_DPAD_DOWN)
	_expect_focus("Seguir", "abajo desde la ultima")
	await _tap_pad(JOY_BUTTON_DPAD_UP)
	_expect_focus("Salir al lobby", "arriba desde la primera")
	await _tap_pad(JOY_BUTTON_A)
	_expect(_menu.get_view_name() == "CONFIRM", "A en la salida no pidio confirmar")
	_expect(" | ".join(_menu.get_entry_texts()) == ENTRIES_CONFIRM, "entradas de la confirmacion")
	_expect_focus("No, seguir jugando", "en la confirmacion")
	await _tap_pad(JOY_BUTTON_B)
	_expect(
		_menu.is_open() and _menu.get_view_name() == "LIST",
		"B en la confirmacion no volvio a la lista",
	)
	_expect_focus("Salir al lobby", "al cancelar la confirmacion")
	await _tap_pad(JOY_BUTTON_A)
	await _tap_pad(JOY_BUTTON_A)
	_expect(_menu.is_open() and _menu.get_view_name() == "LIST", "elegir 'No' no volvio a la lista")
	_expect(MatchState.phase == MatchState.Phase.PLAYING, "pasear por el menu cambio la fase")
	await _tap_pad(JOY_BUTTON_START)
	_expect(not _menu.is_open(), "Start no cerro el menu")
	_expect(
		PlayerRegistry.describe() == _registry_in_match,
		"pasear por el menu cambio el registro",
	)
	await _wait(REACT_TICKS)


## K (golpe de prueba), F7 (fin de partida) y F3 (datos de red): con el menu abierto solo F3 hace
## algo; con el cerrado, todas.
func _check_debug_keys() -> void:
	var player: Stickman = _main.get_player()
	var net_overlay: CanvasItem = _main.get_node("UI/NetDebugOverlay") as CanvasItem
	var help: CanvasItem = _main.get_node("UI/DebugOverlay") as CanvasItem
	if player == null or net_overlay == null or help == null:
		await _abort("falta el jugador o alguna pantalla de prueba")
	await _open("esc")
	_expect(help.visible, "con el menu abierto se quito la ayuda de la partida")
	await _tap_key(KEY_K)
	await _wait(4)
	_expect(not player.is_stunned(), "K golpeo con el menu abierto")
	await _tap_key(KEY_F7)
	await _wait(4)
	_expect(MatchState.phase == MatchState.Phase.PLAYING, "F7 cerro la partida con el menu abierto")
	var shown: bool = net_overlay.visible
	await _tap_key(KEY_F3)
	_expect(net_overlay.visible != shown, "F3 no hace nada con el menu abierto")
	await _tap_key(KEY_ESCAPE)
	_expect(not _menu.is_open(), "Esc no cerro el menu")
	await _tap_key(KEY_F3)
	_expect(net_overlay.visible == shown, "F3 no hace nada con el menu cerrado")
	DebugInput.simulate_key(KEY_K, true)
	await _wait(3)
	_expect(player.is_stunned(), "K no golpea con el menu cerrado")
	DebugInput.simulate_key(KEY_K, false)
	await _wait(SETTLE_TICKS * 2)


## "Salir al lobby" con el teclado: Esc, abajo tres veces, Enter, abajo y Enter.
func _leave_to_lobby_with_keys() -> void:
	await _open("esc")
	_expect(
		" | ".join(_menu.get_entry_texts()) == ENTRIES_HOST,
		"entradas: %s" % " | ".join(_menu.get_entry_texts()),
	)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_DOWN)
	_expect_focus("Salir al lobby", "abajo tres veces")
	await _tap_key(KEY_ENTER)
	_expect(_menu.get_view_name() == "CONFIRM", "Enter en la salida no pidio confirmar")
	_expect(MatchState.phase == MatchState.Phase.PLAYING, "la partida termino sin confirmar")
	await _tap_key(KEY_DOWN)
	_expect_focus("Si, salir", "abajo en la confirmacion")
	var pressed_ms: int = NetManager.now_ms()
	var returns: int = _lobby_returns
	await _tap_key(KEY_ENTER)
	_expect(not _menu.is_open(), "confirmar no cerro el menu")
	await _wait_until(_lobby_returns_are.bind(returns + 1), WAIT_TICKS, "volver al lobby")
	_expect(
		_flow.match_end_ms == _usual_match_end_ms,
		"salir por el menu dejo cambiada la pausa de fin de partida: %d ms" % _flow.match_end_ms,
	)
	metrics["lobby_ms"] = _lobby_at_ms - pressed_ms
	_expect(
		_lobby_at_ms - pressed_ms <= MAX_LOBBY_MS,
		"se tardo %d ms en volver al lobby (max %d)" % [_lobby_at_ms - pressed_ms, MAX_LOBBY_MS],
	)

# --- Guion en red ---


func _run_host() -> void:
	await _wait_until(_is_mode.bind(NetManager.Mode.HOSTING), WAIT_TICKS, "hostear")
	if not write_ready_file():
		return
	await _join(KB1, 0)
	await _pick_test_level()
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "el jugador del cliente")
	await _start_match([KB1])
	_registry_in_match = PlayerRegistry.describe()
	var start_ms: int = MatchState.start_time_ms
	await _menu_window("client", start_ms + WINDOW_CLIENT_MS)
	await _menu_window("host", start_ms + WINDOW_HOST_MS)
	# "Salir al lobby", preparado antes y confirmado a la hora acordada.
	await _wait_until_time(start_ms + LEAVE_PREPARE_MS)
	await _open("esc")
	_expect(
		" | ".join(_menu.get_entry_texts()) == ENTRIES_HOST,
		"entradas: %s" % " | ".join(_menu.get_entry_texts()),
	)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_ENTER)
	await _tap_key(KEY_DOWN)
	_expect_focus("Si, salir", "preparando la salida")
	await _wait_until_time(start_ms + LEAVE_MS)
	await _tap_key(KEY_ENTER)
	await _after_leave_to_lobby(start_ms + LEAVE_MS)
	# Segunda partida: el cliente se sale por su menu y aqui se sigue jugando.
	await _wait(HOLD_TICKS)
	await _start_match([KB1])
	_quit_at_ms = MatchState.start_time_ms + QUIT_MS
	_watch_slot = true
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "que el cliente se salga")
	metrics["slot_free_ms"] = _slot_free_ms
	_expect(
		_slot_free_ms >= -100 and _slot_free_ms <= MAX_SLOT_FREE_MS,
		"el hueco del cliente tardo %d ms en quedar libre (max %d)"
		% [_slot_free_ms, MAX_SLOT_FREE_MS],
	)
	await _wait(HOLD_TICKS)
	# Desde 4f, con un solo jugador con vidas la ronda se cierra sola y la gana el que queda; los
	# jugadores siguen en el nivel (y se pueden mover) hasta que se vuelve al lobby.
	_expect(
		MatchState.phase == MatchState.Phase.ROUND_END and MatchState.winner_id == 0,
		"al irse el cliente la ronda no se cierra con el anfitrion como ganador: %s, gana %d"
		% [MatchState.get_phase_name(), MatchState.winner_id],
	)
	_expect(
		NetManager.mode == NetManager.Mode.HOSTING,
		"al irse el cliente el anfitrion dejo de hostear",
	)
	_expect(
		_spawner.get_stickman(0) != null,
		"al irse el cliente el anfitrion se quedo sin stickman",
	)
	_expect(_spawner.get_player_node(1) == null, "el stickman del cliente sigue en el anfitrion")
	_expect(
		not _menu.is_open() and _menu.available,
		"el menu del anfitrion cambio al irse el cliente",
	)
	var before: Vector2 = _spawner.get_player_center(0)
	var direction: int = _run_direction(0)
	_hold_run(KB1, direction)
	await _wait(RUN_TICKS)
	_hold_run(KB1, 0)
	var advance: float = (_spawner.get_player_center(0).x - before.x) * direction
	metrics["host_move_after_quit_px"] = snappedf(advance, 0.1)
	_expect(advance >= MIN_OWN_MOVE, "al irse el cliente el anfitrion avanza %.0f px" % advance)
	await _tap_key(KEY_F7)
	await _wait_until(_lobby_returns_are.bind(2), WAIT_TICKS, "volver al lobby")
	_record_final()
	_close()


func _run_client() -> void:
	await _wait_until(_is_mode.bind(NetManager.Mode.CLIENT), WAIT_TICKS, "entrar en la sesion")
	await _join(KB1, 1)
	await _toggle_ready(KB1)
	await _wait_until(
		_is_phase.bind(MatchState.Phase.PLAYING),
		WAIT_TICKS * 2,
		"que empiece la ronda",
	)
	_registry_in_match = PlayerRegistry.describe()
	var start_ms: int = MatchState.start_time_ms
	await _menu_window("client", start_ms + WINDOW_CLIENT_MS)
	await _menu_window("host", start_ms + WINDOW_HOST_MS)
	await _after_leave_to_lobby(start_ms + LEAVE_MS)
	await _wait_until(_is_not_ready.bind(1), WAIT_TICKS, "que el lobby le quite el listo")
	await _toggle_ready(KB1)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS * 2, "la segunda ronda")
	start_ms = MatchState.start_time_ms
	# "Salir de la partida", preparado antes y confirmado a la hora acordada.
	await _wait_until_time(start_ms + QUIT_PREPARE_MS)
	await _open("esc")
	_expect(
		" | ".join(_menu.get_entry_texts()) == ENTRIES_CLIENT,
		"entradas: %s" % " | ".join(_menu.get_entry_texts()),
	)
	await _tap_key(KEY_UP)
	_expect_focus("Salir de la partida", "arriba desde la primera")
	await _tap_key(KEY_ENTER)
	_expect(_menu.get_view_name() == "CONFIRM", "Enter en la salida no pidio confirmar")
	await _tap_key(KEY_DOWN)
	_expect_focus("Si, salir", "preparando la salida")
	_expect(NetManager.mode == NetManager.Mode.CLIENT, "el cliente se salio sin confirmar")
	await _wait_until_time(start_ms + QUIT_MS)
	_end_expected = true
	_record_final()
	await _tap_key(KEY_ENTER)
	await _wait(REACT_TICKS)
	metrics["end_reason"] = _end_reason
	_expect(
		_ended and _end_reason == String(NetManager.REASON_LEFT),
		"la sesion termino con '%s'" % _end_reason,
	)
	_expect_main_menu()
	_close()


## Una ventana del guion de red, igual en los dos procesos. `opener`: que proceso abre su menu.
## El que lo abre mantiene "correr" con el menu abierto y despues de cerrarlo (no se mueve), suelta,
## vuelve a pulsar (corre). El otro corre desde el principio. Cada uno mide a su jugador y al titere
## del otro.
func _menu_window(opener: String, from_ms: int) -> void:
	var mine: bool = opener == _role
	var own_id: int = _main.get_local_player_id()
	var other_id: int = 1 - own_id
	await _wait_until_time(from_ms)
	if mine:
		await _open("esc" if _role == "client" else "start")
		# En red no hay pausa: ni el arbol ni la hora de la partida se paran en quien lo abre.
		_expect(
			not get_tree().paused and not NetManager.is_clock_frozen(),
			"en red el menu de la partida pauso la partida (%s)" % _role,
		)
		_expect(
			_menu.get_note_text() == MatchMenu.NOTE_ONLINE,
			"en red el menu no avisa de que no hay pausa",
		)
	await _wait_until_time(from_ms + W_SAMPLE_MS)
	if _spawner.get_player_node(own_id) == null or _spawner.get_player_node(other_id) == null:
		await _abort("falta un jugador en la ventana de '%s'" % opener)
	var own_start: Vector2 = _spawner.get_player_center(own_id)
	var other_start: Vector2 = _spawner.get_player_center(other_id)
	var direction: int = _run_direction(own_id)
	var own_drift: float = 0.0
	var other_drift: float = 0.0
	var running: bool = true
	var closed: bool = false
	_hold_run(KB1, direction)
	while NetManager.now_ms() < from_ms + W_CHECK_MS:
		await stepped
		var now_ms: int = NetManager.now_ms()
		if not mine and running and now_ms >= from_ms + W_SAMPLE_MS + W_RUN_MS:
			running = false
			_hold_run(KB1, 0)
		if mine and not closed and now_ms >= from_ms + W_CLOSE_MS:
			closed = true
			_expect(_menu.is_open(), "el menu se cerro solo")
			_tap_now("esc" if _role == "client" else "start")
		own_drift = maxf(own_drift, _spawner.get_player_center(own_id).distance_to(own_start))
		other_drift = maxf(
			other_drift,
			_spawner.get_player_center(other_id).distance_to(other_start),
		)
	if mine:
		# Con el menu abierto y despues de cerrarlo, sin soltar: quieto. El otro, a lo suyo.
		_expect(not _menu.is_open(), "el menu no se cerro")
		_blocked_moves.append(snappedf(own_drift, 0.1))
		_expect(
			own_drift <= MAX_BLOCKED_MOVE,
			"con el menu abierto el stickman propio se movio %.1f px (max %.0f)"
			% [own_drift, MAX_BLOCKED_MOVE],
		)
		_note_puppet_move(
			absf(_spawner.get_player_center(other_id).x - other_start.x),
			"con el menu abierto aqui",
		)
		_hold_run(KB1, 0)
	else:
		var advance: float = (_spawner.get_player_center(own_id).x - own_start.x) * direction
		_own_moves.append(snappedf(advance, 0.1))
		_expect(
			advance >= MIN_OWN_MOVE,
			"con el menu abierto en el otro proceso, el jugador propio avanza %.0f px (min %.0f)"
			% [advance, MIN_OWN_MOVE],
		)
		_puppet_drifts.append(snappedf(other_drift, 0.1))
		_expect(
			other_drift <= MAX_PUPPET_DRIFT,
			"el titere de quien tiene el menu abierto se movio %.1f px (max %.0f)"
			% [other_drift, MAX_PUPPET_DRIFT],
		)
	# Segunda parte: quien abrio el menu ya solto; vuelve a pulsar y ahora corre.
	await _wait_until_time(from_ms + W_AGAIN_MS)
	own_start = _spawner.get_player_center(own_id)
	other_start = _spawner.get_player_center(other_id)
	direction = _run_direction(own_id)
	if mine:
		_hold_run(KB1, direction)
	await _wait_until_time(from_ms + W_AGAIN_MS + W_RUN_MS)
	_hold_run(KB1, 0)
	await _wait_until_time(from_ms + W_END_MS)
	if mine:
		var advance: float = (_spawner.get_player_center(own_id).x - own_start.x) * direction
		_own_moves.append(snappedf(advance, 0.1))
		_expect(
			advance >= MIN_OWN_MOVE,
			"tras cerrar el menu, soltar y volver a pulsar, el jugador avanza %.0f px (min %.0f)"
			% [advance, MIN_OWN_MOVE],
		)
	else:
		_note_puppet_move(
			absf(_spawner.get_player_center(other_id).x - other_start.x),
			"tras cerrar su menu",
		)


func _note_puppet_move(advance: float, moment: String) -> void:
	_puppet_moves.append(snappedf(advance, 0.1))
	_expect(
		advance >= MIN_PUPPET_MOVE,
		"%s, el titere del otro avanza %.0f px (min %.0f)" % [moment, advance, MIN_PUPPET_MOVE],
	)


## Los dos procesos, tras el "Salir al lobby" del anfitrion a la hora `pressed_ms`.
func _after_leave_to_lobby(pressed_ms: int) -> void:
	await _wait_until(_lobby_returns_are.bind(1), WAIT_TICKS, "volver al lobby")
	metrics["lobby_ms"] = _lobby_at_ms - pressed_ms
	_expect(
		_lobby_at_ms - pressed_ms <= MAX_LOBBY_MS,
		"se tardo %d ms en volver al lobby (max %d)" % [_lobby_at_ms - pressed_ms, MAX_LOBBY_MS],
	)
	_expect(_main.get_lobby().visible, "de vuelta en el lobby no se ve el lobby")
	_expect(
		" > ".join(_phase_log) == LOG_UNTIL_LOBBY,
		"fases hasta el lobby: %s" % " > ".join(_phase_log),
	)


## (Cliente) Tras salirse: en el menu principal, en local, sin nada de la partida.
func _expect_main_menu() -> void:
	var menu: MainMenu = _main.get_menu()
	_expect(menu != null and menu.visible, "tras salirse no se ve el menu principal")
	_expect(menu != null and menu.get_reason().is_empty(), "el menu principal da un motivo")
	_expect(not _main.get_lobby().visible, "tras salirse se ve el lobby")
	_expect(not _main.is_in_session(), "tras salirse sigue habiendo sesion")
	_expect(
		NetManager.mode == NetManager.Mode.OFFLINE and NetManager.is_offline_peer(),
		"tras salirse no se esta en modo local",
	)
	_expect(
		PlayerRegistry.get_player_count() == 0 and _spawner.get_spawned_ids().is_empty(),
		"tras salirse queda el registro '%s'" % PlayerRegistry.describe(),
	)
	_expect(_count_nodes(_world) == _world_nodes_at_start, "tras salirse quedan nodos bajo World")
	_expect(_router.describe() == "0:- 1:- 2:- 3:-", "tras salirse quedan dispositivos enlazados")
	_expect(
		not _menu.is_open() and not _menu.available,
		"tras salirse el menu de la partida sigue ahi",
	)
	_expect(not _router.suspended, "tras salirse la entrada sigue en suspenso")
	_expect(
		MatchState.phase == MatchState.Phase.LOBBY,
		"tras salirse la fase es %s" % MatchState.describe(),
	)

# --- Menu ---


## Abre el menu con Esc ("esc") o con Start del mando ("start") y comprueba como queda.
func _open(how: String) -> void:
	_expect(not _menu.is_open(), "el menu ya estaba abierto")
	_tap_now(how)
	await _wait(2)
	if not _menu.is_open():
		await _abort("el menu no se abrio con '%s' en %s" % [how, MatchState.describe()])
	_expect(_menu.get_view_name() == "LIST", "el menu no se abre por la lista")
	_expect_focus("Seguir", "al abrir")
	_expect(_router.suspended, "con el menu abierto la entrada no esta en suspenso")
	await _wait(GAP_TICKS)


## Un toque instantaneo de Esc o de Start (pulsar y soltar antes del tick siguiente).
func _tap_now(how: String) -> void:
	if how == "start":
		DebugInput.simulate_joy_button_tap(PAD_DEVICE, JOY_BUTTON_START)
	else:
		DebugInput.simulate_key_tap(KEY_ESCAPE)


func _expect_focus(text: String, moment: String) -> void:
	_expect(
		_menu.get_focused_text() == text,
		"%s el foco esta en '%s' (se esperaba '%s')" % [moment, _menu.get_focused_text(), text],
	)

# --- Lobby y partidas ---


func _join(device: String, player_id: int) -> void:
	await _tap_join(device)
	await _wait_until(_player_is_local.bind(player_id), WAIT_TICKS, "que entre %s" % device)


func _toggle_ready(device: String) -> void:
	await _tap_join(device)
	await _wait(GAP_TICKS)


## KB1 empuja arriba: de "Aleatorio" a la ultima opcion, que en las pruebas es el nivel de prueba.
func _pick_test_level() -> void:
	await _tap_key(KEY_W)
	await _wait_until(_level_is_test, WAIT_TICKS, "elegir el nivel de prueba")


## (Quien decide) Todos listos y F5; espera a la fase `until`.
func _start_match(devices: Array[String], until: int = MatchState.Phase.PLAYING) -> void:
	for device: String in devices:
		await _toggle_ready(device)
	await _wait_until(PlayerRegistry.are_all_ready, WAIT_TICKS, "que todos esten listos")
	await _tap_key(KEY_F5)
	await _wait_until(_is_phase.bind(until), WAIT_TICKS, "que empiece la partida")
	_expect(_menu.available, "con la partida en marcha el menu no esta disponible")
	_expect(not _menu.is_open(), "el menu se abre solo al empezar")


func _tap_join(device: String) -> void:
	if device == KB1:
		await _tap_key(KEY_SPACE)
	else:
		await _tap_pad(JOY_BUTTON_A)


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _tap_pad(button: JoyButton) -> void:
	DebugInput.simulate_joy_button(PAD_DEVICE, button, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_joy_button(PAD_DEVICE, button, false)
	await _wait(GAP_TICKS)


## Izquierda (-1) o derecha (1) mantenido en un dispositivo; 0 lo suelta.
func _hold_run(device: String, direction: int) -> void:
	if device == KB1:
		DebugInput.simulate_key(KEY_A, direction < 0)
		DebugInput.simulate_key(KEY_D, direction > 0)
	elif device == PAD0:
		DebugInput.simulate_joy_axis(PAD_DEVICE, JOY_AXIS_LEFT_X, float(direction))


func _device_of(player_id: int) -> String:
	if not PlayerRegistry.is_local(player_id):
		return ""
	var local_index: int = PlayerRegistry.get_local_index(player_id)
	return InputRouter.device_name(
		_router.get_device_kind(local_index),
		_router.get_device_id(local_index),
	)


## Hacia donde corre un jugador para no cruzarse con el otro ni salirse del suelo: lejos del otro,
## salvo que esten muy separados o que alejandose se acerque al borde; entonces, hacia el.
func _run_direction(player_id: int) -> int:
	var own_x: float = _spawner.get_player_center(player_id).x
	var other_x: float = own_x
	var nearest: float = INF
	for other_id: int in _spawner.get_spawned_ids():
		if other_id == player_id:
			continue
		var x: float = _spawner.get_player_center(other_id).x
		if absf(x - own_x) < nearest:
			nearest = absf(x - own_x)
			other_x = x
	if is_inf(nearest):
		return -1 if own_x > 0.0 else 1
	var away: int = 1 if own_x >= other_x else -1
	if nearest > FAR_APART or absf(own_x + away * RUN_REACH) > SAFE_X:
		return -away
	return away


func _worst_distance(ids: PackedInt32Array, start: Dictionary[int, Vector2]) -> float:
	var worst: float = 0.0
	for player_id: int in ids:
		if _spawner.get_player_node(player_id) != null:
			worst = maxf(worst, _spawner.get_player_center(player_id).distance_to(start[player_id]))
	return worst

# --- Medidas ---


func _record_final() -> void:
	metrics["registry"] = _registry_in_match
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["blocked_moves_px"] = _blocked_moves
	metrics["own_moves_px"] = _own_moves
	metrics["puppet_moves_px"] = _puppet_moves
	metrics["puppet_drifts_px"] = _puppet_drifts
	metrics["open_ticks"] = _open_ticks
	metrics["unfocused_ticks"] = _unfocused_ticks
	_expect(_open_ticks > 0, "el menu no llego a estar abierto")
	_expect(
		_unfocused_ticks == 0,
		"%d ticks con el menu abierto sin exactamente una entrada con el foco" % _unfocused_ticks,
	)


func _on_phase_changed(phase: int, _previous: int) -> void:
	_phase_log.append(MatchState.describe())
	if phase != MatchState.Phase.LOBBY or _leaving or _end_expected:
		# (Con la sesion cerrandose a proposito, lo que queda lo comprueba quien la cerro.)
		return
	_lobby_returns += 1
	_lobby_at_ms = NetManager.now_ms()
	# Recien llegado al lobby: todo como antes de la partida.
	if _lobby_returns == 1:
		metrics["registry_in_lobby"] = PlayerRegistry.describe()
		metrics["last_event_seq_in_lobby"] = NetManager.get_last_event_seq()
		metrics["phase_log_until_lobby"] = " > ".join(_phase_log)
		_expect(
			PlayerRegistry.describe() == _registry_in_match,
			"en el lobby el registro es '%s' (en la partida, '%s')"
			% [PlayerRegistry.describe(), _registry_in_match],
		)
	var nodes: int = _count_nodes(_world)
	metrics["world_nodes_in_lobby"] = nodes
	_expect(
		nodes == _world_nodes_at_start,
		"en el lobby hay %d nodos bajo World (al arrancar, %d)" % [nodes, _world_nodes_at_start],
	)
	_expect(_main.get_level() == null, "en el lobby sigue habiendo nivel")
	_expect(_spawner.get_spawned_ids().is_empty(), "en el lobby siguen los stickmen")
	_expect(not _menu.is_open(), "en el lobby el menu de la partida sigue abierto")


## (Host) El hueco del cliente quedo libre: cuanto hace de la hora a la que confirmo la salida.
func _on_registry_changed() -> void:
	if _watch_slot and _slot_free_ms < 0 and PlayerRegistry.get_player_count() == 1:
		_slot_free_ms = NetManager.now_ms() - _quit_at_ms


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total

# --- Semillas 2 y 3: las capturas ---


func _step_shot() -> void:
	if is_done():
		return
	if _shot_from < 0:
		if MatchState.phase == MatchState.Phase.PLAYING and _main.get_player() != null:
			_shot_from = _tick
		return
	var elapsed: int = _tick - _shot_from
	if elapsed == SHOT_OPEN_TICKS:
		DebugInput.simulate_key_tap(KEY_ESCAPE)
	elif elapsed == SHOT_OPEN_TICKS + 10:
		# Semilla 2: la lista, con el foco en "Reiniciar ronda". Semilla 3: la confirmacion de la salida.
		DebugInput.simulate_key_tap(KEY_DOWN if seed_value == 2 else KEY_UP)
	elif elapsed == SHOT_OPEN_TICKS + 20 and seed_value == 3:
		DebugInput.simulate_key_tap(KEY_ENTER)
	elif elapsed >= SHOT_END_TICKS:
		_finish_shot()


func _finish_shot() -> void:
	if not _menu.is_open():
		finish(false, "el menu no esta abierto")
		return
	var wanted_view: String = "LIST" if seed_value == 2 else "CONFIRM"
	var wanted_focus: String = "Reiniciar ronda" if seed_value == 2 else "No, seguir jugando"
	metrics["view"] = _menu.get_view_name()
	metrics["focused"] = _menu.get_focused_text()
	metrics["entries"] = " | ".join(_menu.get_entry_texts())
	_expect(_menu.get_view_name() == wanted_view, "se ve '%s'" % _menu.get_view_name())
	_expect_focus(wanted_focus, "en la captura")
	_expect(_menu.get_focused_count() == 1, "no hay exactamente una entrada con el foco")
	_expect(MatchState.phase == MatchState.Phase.PLAYING, "la partida no sigue con el menu abierto")
	var view: Rect2 = _menu.get_viewport_rect()
	var panel: Rect2 = _menu.get_panel_rect()
	metrics["viewport"] = "%dx%d" % [roundi(view.size.x), roundi(view.size.y)]
	metrics["panel_rect"] = str(panel)
	_expect(view.encloses(panel), "el recuadro del menu se sale de la pantalla: %s" % panel)
	var controls: Array[Control] = _collect_text_controls(_menu)
	metrics["text_controls"] = controls.size()
	_expect(controls.size() >= 5, "solo hay %d textos en el menu" % controls.size())
	for index: int in controls.size():
		var rect: Rect2 = controls[index].get_global_rect()
		if not panel.encloses(rect):
			_problems.append("'%s' se sale del recuadro" % _text_of(controls[index]))
		var needed: Vector2 = controls[index].get_combined_minimum_size()
		if needed.x > rect.size.x + 0.5 or needed.y > rect.size.y + 0.5:
			_problems.append("'%s' no cabe en su sitio" % _text_of(controls[index]))
		for other_index: int in range(index + 1, controls.size()):
			if rect.grow(-1.0).intersects(controls[other_index].get_global_rect().grow(-1.0)):
				_problems.append(
					"'%s' pisa a '%s'"
					% [_text_of(controls[index]), _text_of(controls[other_index])],
				)
	finish(_problems.is_empty(), "; ".join(_problems))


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


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _player_is_local(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_mode(mode: int) -> bool:
	return NetManager.mode == mode


func _level_is_test() -> bool:
	return _main.get_lobby_options().level_choice == LevelLoader.LEVEL_TEST


func _is_not_ready(player_id: int) -> bool:
	return not PlayerRegistry.is_ready(player_id)


func _lobby_returns_are(count: int) -> bool:
	return _lobby_returns >= count


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Senales ---


func _on_session_ended(reason: StringName) -> void:
	_ended = true
	_end_reason = String(reason)
	if not _leaving and not _end_expected:
		_problems.append("la sesion termino cuando no tocaba: %s" % reason)
		_close()

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


## Espera a que el reloj de red llegue a `time_ms`.
func _wait_until_time(time_ms: int) -> void:
	var waited: int = 0
	while NetManager.now_ms() < time_ms:
		await stepped
		waited += 1
		if waited > WAIT_TICKS * 2:
			await _abort(
				"el reloj de red no llega a %d (va por %d)" % [time_ms, NetManager.now_ms()]
			)


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s', listos '%s', menu %s/%s, aviso '%s'"
				% [
					what,
					MatchState.describe(),
					PlayerRegistry.describe(),
					PlayerRegistry.describe_ready(),
					"abierto" if _menu.is_open() else "cerrado",
					_menu.get_view_name(),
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
	for key: Key in [
		KEY_A,
		KEY_D,
		KEY_SPACE,
		KEY_W,
		KEY_K,
		KEY_UP,
		KEY_DOWN,
		KEY_ENTER,
		KEY_ESCAPE,
		KEY_F3,
		KEY_F5,
		KEY_F6,
		KEY_F7,
	]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_DEVICE)
	metrics["final_phase_log"] = " > ".join(_phase_log)
	metrics["problems"] = _problems.size()
	NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
