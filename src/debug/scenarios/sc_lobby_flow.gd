extends Scenario
## Del menu a la partida y vuelta, todo con teclas y botones simulados (ninguna llamada directa a
## Main, RoundFlow o el registro, salvo una peticion falsa a proposito): se elige la opcion del menu
## con abajo y Enter, en el lobby cada dispositivo se une, cambia de color y se marca listo con sus
## botones, el anfitrion elige el nivel de prueba con arriba (las medidas de movimiento son de ese
## nivel), empieza con F5 y cierra la ronda con F6. Corre de tres formas:
##   sin argumentos de red   "Jugar en este PC" con dos jugadores (KB1 y KB2)
##   --host                  "Crear partida" con dos jugadores del host (KB1 y un mando)
##   --join=...              "Unirse por IP" con un jugador (KB1): entre los dos procesos, 3 stickmen
## Lo que comprueba:
##   - empezar se rechaza con menos de 2 jugadores y mientras alguno no este listo; un cliente no
##     puede empezar;
##   - los colores cambian al siguiente libre y nunca hay dos jugadores con el mismo; pedir a mano
##     uno cogido se rechaza;
##   - en la partida, cada dispositivo mueve SOLO a su stickman: por turnos fijados con la hora de
##     red, quien lo simula mide que su stickman avanza y que los demas suyos no se mueven, y los
##     demas procesos miden que su titere le sigue y que los otros titeres no se mueven;
##   - dos veces seguidas lobby -> partida -> lobby, con el mundo vacio y los jugadores en sus huecos
##     (mismo color, nadie listo) en cada vuelta;
##   - "volver": en local, al menu sin jugadores. En red, el cliente vuelve al menu (su hueco queda
##     libre en el host en menos de 1 s), entra otra vez desde el menu, y cuando se va el host el
##     cliente acaba en el menu con el motivo.
## El registro, los colores, las fases y los nodos deben ser iguales en los dos procesos (los
## compara tools\run_net_pair.ps1).
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const KEY_TICKS: int = 6
const GAP_TICKS: int = 8
const REACT_TICKS: int = 30
const HOLD_TICKS: int = 120
const LINGER_TICKS: int = 240
## Turnos de movimiento, en ms de red desde el inicio de la ronda: el primero empieza en
## WINDOW_FIRST_MS y cada uno dura WINDOW_MS; el jugador corre RUN_MS y se mide hasta MEASURE_MS.
const WINDOW_FIRST_MS: int = 1500
const WINDOW_MS: int = 2400
const RUN_MS: int = 700
const MEASURE_MS: int = 1500
const SECOND_MATCH_TICKS: int = 120
const MIN_OWN_MOVE: float = 150.0
const MAX_OTHER_MOVE: float = 25.0
## El titere va con 100 ms de retraso: al medir aun le falta un poco para llegar.
const MIN_PUPPET_MOVE: float = 120.0
const MAX_SLOT_FREE_MS: int = 1000
## ROUND_END y MATCH_END duran esto en la prueba (en el juego, 3 s): solo es espera.
const SHORT_PAUSE_MS: int = 1000
const UNIX_WRAP_MS: int = 100000000
const KB1: String = "KB1"
const KB2: String = "KB2"
const PAD0: String = "PAD0"
const PAD_DEVICE: int = 0
const MATCH_LOG: String = "LOADING/r1/l0 > COUNTDOWN/r1/l0 > PLAYING/r1/l0 > ROUND_END/r1/l0/w-1 > MATCH_END/r1/l0/w-1 > LOBBY/r0/l-1"

var _main: Main = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _flow: RoundFlow = null
var _world: Node = null
var _role: String = "local"
var _tick: int = 0
var _leaving: bool = false
## La sesion va a terminar a proposito (alguien pulsa volver): no es un fallo.
var _end_expected: bool = false
var _ended: bool = false
var _end_reason: String = ""
var _refusals: PackedStringArray = PackedStringArray()
var _denied: int = 0
var _phase_log: PackedStringArray = PackedStringArray()
var _round_nodes: PackedStringArray = PackedStringArray()
var _world_nodes_at_start: int = 0
var _world_nodes_in_lobby: Array[int] = []
## Desde la ultima partida se vio, al menos una vez, el registro sin nadie listo. Se anota en el mismo
## instante en que llega el cambio: sondearlo despues puede perderlo, porque el anfitrion vuelve a
## ponerse listo ~0.1 s mas tarde y un tiron de este proceso se lo salta.
var _saw_nobody_ready: bool = false
var _registry_before_match: String = ""
var _colors_before_match: String = ""
var _own_moves: Dictionary[String, float] = { }
var _puppet_moves: Dictionary[String, float] = { }
var _worst_other_move: float = 0.0
var _worst_puppet_drift: float = 0.0
var _shared_path: String = ""
var _slot_free_ms: int = -1
var _watch_slot: bool = false
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 9000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_flow = _main.get_round_flow()
	_world = _main.get_node("World")
	_world_nodes_at_start = _count_nodes(_world)
	_shared_path = CmdArgs.get_string("shared-file")
	_flow.round_end_ms = SHORT_PAUSE_MS
	_flow.match_end_ms = SHORT_PAUSE_MS
	_flow.start_refused.connect(_on_start_refused)
	MatchState.phase_changed.connect(_on_phase_changed)
	PlayerRegistry.changed.connect(_on_registry_changed)
	PlayerRegistry.request_denied.connect(_on_request_denied)
	NetManager.session_ended.connect(_on_session_ended)
	if CmdArgs.has_flag("host"):
		_role = "host"
	elif CmdArgs.has_flag("join"):
		_role = "client"
	metrics["role"] = _role
	if _role == "host":
		_run_host()
	elif _role == "client":
		_run_client()
	else:
		_run_local()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	stepped.emit()

# --- Guiones ---


func _run_local() -> void:
	await _open_from_menu(0, "Jugar en este PC")
	_expect(NetManager.mode == NetManager.Mode.OFFLINE, "la partida local abrio una sesion de red")
	# Con un solo jugador, aunque este listo, no se empieza.
	await _join(KB1, 0)
	await _pick_test_level()
	await _toggle_ready(KB1, 0, true)
	await _press_start_expect_refusal(RoundFlow.REFUSED_FEW_PLAYERS, "hacen falta")
	# Con dos, mientras uno no este listo, tampoco.
	await _join(KB2, 1)
	await _press_start_expect_refusal(RoundFlow.REFUSED_NOT_READY, "listos")
	_expect_slot(0, "Este PC - KB1", "LISTO")
	_expect_slot(1, "Este PC - KB2", "no listo")
	# Colores: KB2 a la derecha (del 1 al 2) y KB1 a la izquierda (del 0 al 3).
	await _push_color(KB2, 1, 1, 2)
	await _push_color(KB1, -1, 0, 3)
	_expect(_colors_are("0:c3 1:c2"), "colores: %s" % PlayerRegistry.describe_colors())
	await _forge_taken_color(0, 2)
	await _toggle_ready(KB2, 1, true)
	await _play_first_match()
	await _ready_again([KB1, KB2])
	await _play_second_match()
	_record_final("0:c3 1:c2")
	# Volver: KB1 sale con Esc y, ya sin jugador, Esc otra vez vuelve al menu.
	await _tap_key(KEY_ESCAPE)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "que salga el jugador de KB1")
	_expect(_main.get_lobby().visible, "al salir un jugador se cerro el lobby")
	await _tap_key(KEY_ESCAPE)
	await _wait(REACT_TICKS)
	_expect_menu("tras volver", "")
	_close()


func _run_host() -> void:
	await _open_from_menu(1, "Crear partida")
	await _wait_until(_is_mode.bind(NetManager.Mode.HOSTING), WAIT_TICKS, "hostear desde el menu")
	if not write_ready_file():
		return
	await _join(KB1, 0)
	await _pick_test_level()
	await _toggle_ready(KB1, 0, true)
	await _press_start_expect_refusal(RoundFlow.REFUSED_FEW_PLAYERS, "hacen falta")
	await _join(PAD0, 1)
	await _press_start_expect_refusal(RoundFlow.REFUSED_NOT_READY, "listos")
	await _wait_until(_players_are.bind(3), WAIT_TICKS, "el jugador del cliente")
	_expect_slot(0, "Este PC - KB1", "LISTO")
	_expect_slot(1, "Este PC - PAD0", "no listo")
	_expect_slot(2, "Otro PC", "no listo")
	# Colores, por turnos con el cliente: el mando a la derecha (del 1 al 3), el cliente a la
	# izquierda (del 2 al 1) y KB1 a la izquierda (del 0 al 2: el 3 ya esta cogido).
	await _push_color(PAD0, 1, 1, 3)
	await _wait_until(_color_is.bind(2, 1), WAIT_TICKS, "el color del cliente")
	await _push_color(KB1, -1, 0, 2)
	_expect(_colors_are("0:c2 1:c3 2:c1"), "colores: %s" % PlayerRegistry.describe_colors())
	await _toggle_ready(PAD0, 1, true)
	await _wait_until(PlayerRegistry.are_all_ready, WAIT_TICKS, "que el cliente este listo")
	await _play_first_match()
	await _ready_again([KB1, PAD0])
	await _play_second_match()
	_record_final("0:c2 1:c3 2:c1")
	# El cliente vuelve al menu: su hueco debe quedar libre aqui en menos de 1 s.
	_watch_slot = true
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "que el cliente vuelva al menu")
	await _wait(REACT_TICKS)
	metrics["slot_free_ms"] = _slot_free_ms
	_expect(
		_slot_free_ms >= 0 and _slot_free_ms <= MAX_SLOT_FREE_MS,
		"el hueco del cliente tardo %d ms en quedar libre (max %d)"
		% [_slot_free_ms, MAX_SLOT_FREE_MS],
	)
	_expect(PlayerRegistry.describe_colors() == "0:c2 1:c3", "al irse el cliente cambio algo mas")
	_expect(
		NetManager.mode == NetManager.Mode.HOSTING and _main.get_lobby().visible,
		"al irse el cliente el host dejo el lobby",
	)
	# El cliente entra otra vez desde su menu. Entonces se va el host: Retroceso en KB2, que no
	# tiene jugador, es "volver".
	await _wait_until(_players_are.bind(3), WAIT_TICKS, "que el cliente vuelva a entrar")
	await _wait(HOLD_TICKS)
	_end_expected = true
	await _tap_key(KEY_BACKSPACE)
	await _wait(REACT_TICKS)
	_expect_menu("tras volver el host", "")
	_close()


func _run_client() -> void:
	await _open_from_menu(2, "Unirse por IP")
	await _wait_until(_is_mode.bind(NetManager.Mode.CLIENT), WAIT_TICKS, "unirse desde el menu")
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "los dos jugadores del host")
	await _join(KB1, 2)
	_expect_slot(0, "Otro PC", "LISTO")
	_expect_slot(2, "Este PC - KB1", "no listo")
	# Un cliente no puede empezar la partida.
	await _tap_key(KEY_F5)
	await _wait(REACT_TICKS)
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "un cliente empezo la partida")
	_expect(
		_main.get_notice().contains("anfitrion"),
		"no se avisa de que solo empieza el anfitrion",
	)
	# Colores, por turnos con el host.
	await _wait_until(_color_is.bind(1, 3), WAIT_TICKS, "el color del mando del host")
	await _push_color(KB1, -1, 2, 1)
	await _wait_until(_color_is.bind(0, 2), WAIT_TICKS, "el color de KB1 del host")
	_expect(_colors_are("0:c2 1:c3 2:c1"), "colores: %s" % PlayerRegistry.describe_colors())
	await _forge_taken_color(2, 3)
	await _toggle_ready(KB1, 2, true)
	await _play_first_match()
	await _ready_again([KB1])
	await _play_second_match()
	_record_final("0:c2 1:c3 2:c1")
	await _wait(LINGER_TICKS)
	# Volver al menu con el boton de salir de un dispositivo sin jugador (Back de un mando), con
	# el jugador de KB1 todavia dentro: el host lo tiene que quitar.
	_end_expected = true
	_write_shared("%d;" % _unix_ms())
	DebugInput.simulate_joy_button_tap(PAD_DEVICE, JOY_BUTTON_BACK)
	await _wait(REACT_TICKS)
	_expect_menu("tras volver el cliente", "")
	# Otra vez dentro, desde el menu.
	_ended = false
	await _open_from_menu(2, "Unirse por IP", false)
	await _wait_until(_is_mode.bind(NetManager.Mode.CLIENT), WAIT_TICKS, "unirse otra vez")
	await _join(KB1, 2)
	_expect(
		PlayerRegistry.describe_colors() == "0:c2 1:c3 2:c0",
		"al volver a entrar los colores son otros",
	)
	# Ahora se va el host: al menu, con el motivo.
	await _wait_until(_session_has_ended, WAIT_TICKS, "que se vaya el host")
	metrics["end_reason"] = _end_reason
	_expect(
		_end_reason == String(NetManager.REASON_HOST_CLOSED),
		"la sesion termino con '%s'" % _end_reason,
	)
	await _wait(REACT_TICKS)
	_expect_menu("al irse el host", "anfitrion")
	metrics["menu_reason"] = _main.get_menu().get_reason()
	_close()

# --- Menu ---


## Abre el menu (la primera vez; despues ya esta abierto), baja `downs` opciones con la tecla de
## abajo y elige con Enter.
func _open_from_menu(downs: int, option: String, open_first: bool = true) -> void:
	if open_first:
		_main.open_menu()
	await _wait(REACT_TICKS)
	var menu: MainMenu = _main.get_menu()
	_expect_menu("al abrir", "")
	_expect(
		menu.get_focused_text() == "Jugar en este PC",
		"el foco del menu empieza en '%s'" % menu.get_focused_text(),
	)
	for index: int in downs:
		await _tap_key(KEY_DOWN)
	_expect(
		menu.get_focused_text() == option,
		"con %d abajo el foco esta en '%s'" % [downs, menu.get_focused_text()],
	)
	await _tap_key(KEY_ENTER)
	await _wait_until(_main.is_in_session, WAIT_TICKS, "que '%s' abra la sesion" % option)
	_expect(not menu.visible, "el menu sigue a la vista con la sesion abierta")
	_expect(_main.get_lobby().visible, "con la sesion abierta no se ve el lobby")
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "la sesion no empieza en el lobby")


## Se ve el menu y nada mas: sin sesion, sin red, sin jugadores, sin mundo. `reason_word`: lo que
## debe decir el motivo ("" = no debe haber motivo).
func _expect_menu(moment: String, reason_word: String) -> void:
	var menu: MainMenu = _main.get_menu()
	if menu == null or not menu.visible:
		_problems.append("%s no se ve el menu" % moment)
		return
	_expect(not _main.get_lobby().visible, "%s se ve el lobby ademas del menu" % moment)
	_expect(not _main.is_in_session(), "%s sigue habiendo sesion" % moment)
	_expect(
		NetManager.mode == NetManager.Mode.OFFLINE and NetManager.is_offline_peer(),
		"%s no se esta en modo local" % moment,
	)
	_expect(
		PlayerRegistry.get_player_count() == 0 and _spawner.get_spawned_ids().is_empty(),
		"%s queda el registro '%s'" % [moment, PlayerRegistry.describe()],
	)
	_expect(_count_nodes(_world) == _world_nodes_at_start, "%s quedan nodos bajo World" % moment)
	_expect(_router.describe() == "0:- 1:- 2:- 3:-", "%s quedan dispositivos enlazados" % moment)
	if reason_word.is_empty():
		_expect(
			menu.get_reason().is_empty(),
			"%s el menu da un motivo: '%s'" % [moment, menu.get_reason()],
		)
	else:
		_expect(
			menu.get_reason().contains(reason_word),
			"%s el motivo es '%s'" % [moment, menu.get_reason()],
		)

# --- Lobby ---


## Un dispositivo pulsa su boton de unirse y debe quedar como el jugador `player_id`.
func _join(device: String, player_id: int) -> void:
	await _tap_join(device)
	await _wait_until(_device_plays.bind(device, player_id), WAIT_TICKS, "que entre %s" % device)
	_expect(not PlayerRegistry.is_ready(player_id), "%s entro ya listo" % device)


## Un dispositivo con jugador pulsa otra vez su boton de unirse: listo (o no listo).
func _toggle_ready(device: String, player_id: int, expected: bool) -> void:
	await _tap_join(device)
	await _wait_until(
		_ready_is.bind(player_id, expected),
		WAIT_TICKS,
		"que %s quede %s" % [device, "listo" if expected else "no listo"],
	)


## KB1, ya con jugador, empuja arriba: de "Aleatorio" se pasa a la ultima opcion, que en las pruebas
## es el nivel de prueba. Todo lo que mide este guion (y las fases que espera) es de ese nivel.
func _pick_test_level() -> void:
	DebugInput.simulate_key(KEY_W, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(KEY_W, false)
	await _wait_until(_level_is_test, WAIT_TICKS, "que el lobby ensene el nivel de prueba")
	await _wait(GAP_TICKS)


## Un dispositivo empuja a un lado: su jugador cambia al siguiente color libre.
func _push_color(device: String, direction: int, player_id: int, expected_color: int) -> void:
	_hold_move(device, direction)
	await _wait(KEY_TICKS)
	_hold_move(device, 0)
	await _wait_until(
		_color_is.bind(player_id, expected_color),
		WAIT_TICKS,
		"que el jugador %d tenga el color %d" % [player_id, expected_color],
	)
	await _wait(GAP_TICKS)


## Peticion hecha a mano (no hay boton que la haga): pedir un color que tiene otro. Se rechaza.
func _forge_taken_color(player_id: int, taken_color: int) -> void:
	var before: String = PlayerRegistry.describe_colors()
	var denied_before: int = _denied
	PlayerRegistry.request_set_color(player_id, taken_color)
	# Se espera a ver el rechazo (con plazo), no un rato fijo: llega con la respuesta del anfitrion. Y
	# despues se deja el mismo rato de antes por si algo cambiara los colores.
	await _wait_until(_denied_reached.bind(denied_before + 1), WAIT_TICKS, "el rechazo del color")
	await _wait(REACT_TICKS)
	_expect(_denied == denied_before + 1, "pedir un color cogido no se rechazo")
	_expect(PlayerRegistry.describe_colors() == before, "pedir un color cogido cambio los colores")
	metrics["taken_color_denied"] = _denied - denied_before


## F5 en el lobby cuando no se puede empezar: se sigue en el lobby y se dice por que.
func _press_start_expect_refusal(reason: StringName, status_word: String) -> void:
	var before: int = _refusals.size()
	await _tap_key(KEY_F5)
	await _wait(GAP_TICKS)
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "la partida empezo cuando no podia")
	_expect(
		_refusals.size() == before + 1 and _refusals[_refusals.size() - 1] == String(reason),
		"al pulsar empezar los rechazos son '%s' (se esperaba %s)" % [" ".join(_refusals), reason],
	)
	_expect(
		_main.get_lobby().get_status().contains(status_word),
		"el lobby no dice por que no se empieza: '%s'" % _main.get_lobby().get_status(),
	)


## De vuelta en el lobby nadie esta listo: cada dispositivo de este proceso lo pide otra vez.
func _ready_again(devices: Array[String]) -> void:
	await _wait_until(_nobody_was_ready, WAIT_TICKS, "que nadie quede listo en el lobby")
	for device: String in devices:
		await _toggle_ready(device, _player_of(device), true)


func _expect_slot(player_id: int, owner_text: String, ready_text: String) -> void:
	var text: String = _main.get_lobby().describe_slot(player_id)
	var parts: PackedStringArray = text.split(" | ")
	if parts.size() != 4 or parts[2] != owner_text or parts[3] != ready_text:
		_problems.append(
			"el hueco %d dice '%s' (se esperaba '%s' y '%s')"
			% [player_id, text, owner_text, ready_text],
		)

# --- Partidas ---


## Primera partida: el anfitrion la empieza con F5, cada jugador se mueve en su turno, y el
## anfitrion cierra la ronda con F6.
func _play_first_match() -> void:
	_registry_before_match = PlayerRegistry.describe()
	_colors_before_match = PlayerRegistry.describe_colors()
	if NetManager.is_host():
		_expect(PlayerRegistry.are_all_ready(), "el anfitrion va a empezar sin estar todos listos")
		await _tap_key(KEY_F5)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_expect(not _main.get_lobby().visible, "el lobby sigue a la vista en la partida")
	_expect(not _main.get_device_join().join_enabled, "en la partida se puede unir gente")
	_round_nodes.append(_spawner.describe())
	var order: PackedInt32Array = PlayerRegistry.get_player_ids()
	for turn: int in order.size():
		await _move_turn(order[turn], MatchState.start_time_ms + WINDOW_FIRST_MS + turn * WINDOW_MS)
	var end_ms: int = MatchState.start_time_ms + WINDOW_FIRST_MS + order.size() * WINDOW_MS
	await _wait_until_time(end_ms)
	await _finish_match()


## Segunda partida, corta: empezar, un segundo de juego y cerrar.
func _play_second_match() -> void:
	if NetManager.is_host():
		await _wait_until(PlayerRegistry.are_all_ready, WAIT_TICKS, "que todos esten listos")
		await _tap_key(KEY_F5)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "la segunda ronda")
	_round_nodes.append(_spawner.describe())
	await _wait(SECOND_MATCH_TICKS)
	await _finish_match()


## El anfitrion cierra la ronda con F6; todos esperan la vuelta al lobby, con todo en su sitio.
func _finish_match() -> void:
	var seen: int = _world_nodes_in_lobby.size()
	if NetManager.is_host():
		await _tap_key(KEY_F6)
	await _wait_until(_lobby_returns_are.bind(seen + 1), WAIT_TICKS, "volver al lobby")
	await _wait_until(_nobody_was_ready, WAIT_TICKS, "que nadie quede listo en el lobby")
	_expect(_main.get_lobby().visible, "de vuelta en el lobby no se ve el lobby")
	_expect(
		PlayerRegistry.describe() == _registry_before_match,
		"tras la partida el registro es '%s' (antes '%s')"
		% [PlayerRegistry.describe(), _registry_before_match],
	)
	_expect(
		PlayerRegistry.describe_colors() == _colors_before_match,
		"tras la partida los colores son '%s'" % PlayerRegistry.describe_colors(),
	)


## El turno de un jugador, de `start_ms` a `start_ms + MEASURE_MS` (hora de red, la misma en todos
## los procesos). Quien lo simula pulsa "correr" hacia el centro durante RUN_MS. Todos miden a todos
## los jugadores que ven: el del turno debe avanzar y los demas, quedarse donde estaban.
func _move_turn(mover_id: int, start_ms: int) -> void:
	await _wait_until_time(start_ms)
	var ids: PackedInt32Array = _spawner.get_spawned_ids()
	var start: Dictionary[int, Vector2] = { }
	var drift: Dictionary[int, float] = { }
	for player_id: int in ids:
		start[player_id] = _spawner.get_player_center(player_id)
		drift[player_id] = 0.0
	if not start.has(mover_id):
		await _abort("el jugador %d no esta en la partida en su turno" % mover_id)
	var direction: int = -1 if start[mover_id].x > 0.0 else 1
	var device: String = _device_of(mover_id)
	if not device.is_empty():
		_hold_move(device, direction)
	var running: bool = true
	while NetManager.now_ms() < start_ms + MEASURE_MS:
		await stepped
		if running and NetManager.now_ms() >= start_ms + RUN_MS:
			running = false
			if not device.is_empty():
				_hold_move(device, 0)
		for player_id: int in ids:
			if _spawner.get_player_node(player_id) != null:
				var moved: float = _spawner.get_player_center(player_id).distance_to(
					start[player_id]
				)
				drift[player_id] = maxf(drift[player_id], moved)
	if not device.is_empty():
		_hold_move(device, 0)
	for player_id: int in ids:
		var is_real: bool = _spawner.get_stickman(player_id) != null
		if player_id == mover_id:
			var advance: float = (_spawner.get_player_center(player_id).x - start[player_id].x) * direction
			var minimum: float = MIN_OWN_MOVE if is_real else MIN_PUPPET_MOVE
			if is_real:
				_own_moves["p%d_%s" % [player_id, device]] = snappedf(advance, 0.1)
			else:
				_puppet_moves["p%d" % player_id] = snappedf(advance, 0.1)
			_expect(
				advance >= minimum,
				"en su turno el jugador %d (%s) avanza %.0f px (min %.0f)"
				% [player_id, "real" if is_real else "titere", advance, minimum],
			)
		else:
			if is_real:
				_worst_other_move = maxf(_worst_other_move, drift[player_id])
			else:
				_worst_puppet_drift = maxf(_worst_puppet_drift, drift[player_id])
			_expect(
				drift[player_id] <= MAX_OTHER_MOVE,
				"en el turno del jugador %d, el %d (%s) se mueve %.0f px (max %.0f)"
				% [
					mover_id,
					player_id,
					"real" if is_real else "titere",
					drift[player_id],
					MAX_OTHER_MOVE,
				],
			)

# --- Medidas ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	var entry: String = MatchState.describe()
	if phase == MatchState.Phase.ROUND_END or phase == MatchState.Phase.MATCH_END:
		entry += "/w%d" % MatchState.winner_id
	_phase_log.append(entry)
	if phase == MatchState.Phase.PLAYING:
		_saw_nobody_ready = false
	if phase == MatchState.Phase.LOBBY:
		_check_empty_lobby()


## Recien llegado al lobby, el mundo debe estar como antes de la primera partida.
func _check_empty_lobby() -> void:
	var nodes: int = _count_nodes(_world)
	_world_nodes_in_lobby.append(nodes)
	var players: int = _world.get_node("Players").get_child_count()
	var entities: int = _world.get_node("Entities").get_child_count()
	var levels: int = _world.get_node("LevelSlot").get_child_count()
	_expect(
		players == 0 and entities == 0 and levels == 0,
		"en el lobby quedan %d jugadores, %d entidades y %d niveles" % [players, entities, levels],
	)
	_expect(
		nodes == _world_nodes_at_start,
		"bajo World hay %d nodos (al arrancar, %d)" % [nodes, _world_nodes_at_start],
	)
	_expect(_main.get_level() == null, "en el lobby sigue habiendo nivel")
	_expect(_main.get_device_join().join_enabled, "en el lobby no se puede unir nadie")


## Dos jugadores nunca tienen el mismo color, en ningun momento.
func _on_registry_changed() -> void:
	if _nobody_is_ready():
		_saw_nobody_ready = true
	var seen: Dictionary[int, bool] = { }
	for player_id: int in PlayerRegistry.get_player_ids():
		var color_id: int = PlayerRegistry.get_color_id(player_id)
		if seen.has(color_id):
			_problems.append(
				"dos jugadores con el color %d: %s" % [color_id, PlayerRegistry.describe_colors()]
			)
		seen[color_id] = true
	# (Host) El hueco del cliente quedo libre: cuanto hace que el cliente pulso "volver".
	if _watch_slot and _slot_free_ms < 0 and PlayerRegistry.get_player_count() == 2:
		var pressed_ms: int = _read_shared_ms()
		if pressed_ms >= 0:
			_slot_free_ms = posmod(_unix_ms() - pressed_ms, UNIX_WRAP_MS)


## Estado final de las dos partidas, antes de que nadie se vaya: es lo que se compara entre procesos.
func _record_final(expected_colors: String) -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["colors"] = PlayerRegistry.describe_colors()
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["round_nodes"] = "|".join(_round_nodes)
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["own_move_px"] = _own_moves
	metrics["puppet_move_px"] = _puppet_moves
	metrics["worst_other_move_px"] = snappedf(_worst_other_move, 0.1)
	metrics["worst_puppet_drift_px"] = snappedf(_worst_puppet_drift, 0.1)
	metrics["world_nodes_at_start"] = _world_nodes_at_start
	metrics["world_nodes_in_lobby"] = _world_nodes_in_lobby
	metrics["refusals"] = " ".join(_refusals)
	_expect(
		PlayerRegistry.describe_colors() == expected_colors,
		"al final los colores son '%s' (se esperaba '%s')"
		% [PlayerRegistry.describe_colors(), expected_colors],
	)
	_expect(
		" > ".join(_phase_log) == "%s > %s" % [MATCH_LOG, MATCH_LOG],
		"fases inesperadas: %s" % " > ".join(_phase_log),
	)
	_expect(
		_world_nodes_in_lobby.size() == 2,
		"se volvio al lobby %d veces" % _world_nodes_in_lobby.size(),
	)
	var local_players: int = PlayerRegistry.get_local_player_ids().size()
	_expect(
		_own_moves.size() == local_players,
		"se midieron %d jugadores propios de %d" % [_own_moves.size(), local_players],
	)
	var others: int = PlayerRegistry.get_player_count() - local_players
	_expect(
		_puppet_moves.size() == others,
		"se midieron %d titeres de %d" % [_puppet_moves.size(), others],
	)


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


## Hora de la maquina en ms, recortada: la misma en todos los procesos de este PC.
func _unix_ms() -> int:
	return posmod(int(Time.get_unix_time_from_system() * 1000.0), UNIX_WRAP_MS)

# --- Dispositivos simulados ---


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


## Boton de unirse (y de listo) de cada dispositivo.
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


## Izquierda (-1) o derecha (+1) en un dispositivo; 0 lo suelta. En el lobby cambia el color; en
## la partida, corre.
func _hold_move(device: String, direction: int) -> void:
	match device:
		KB1:
			DebugInput.simulate_key(KEY_A, direction < 0)
			DebugInput.simulate_key(KEY_D, direction > 0)
		KB2:
			DebugInput.simulate_key(KEY_LEFT, direction < 0)
			DebugInput.simulate_key(KEY_RIGHT, direction > 0)
		_:
			DebugInput.simulate_joy_axis(PAD_DEVICE, JOY_AXIS_LEFT_X, float(direction))


## Nombre del dispositivo de este PC que maneja a ese jugador, o "" si es de otro PC.
func _device_of(player_id: int) -> String:
	if not PlayerRegistry.is_local(player_id):
		return ""
	var local_index: int = PlayerRegistry.get_local_index(player_id)
	return InputRouter.device_name(
		_router.get_device_kind(local_index),
		_router.get_device_id(local_index),
	)


## player_id del jugador que maneja ese dispositivo de este PC, o NO_PLAYER.
func _player_of(device: String) -> int:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if _device_of(player_id) == device:
			return player_id
	return PlayerRegistry.NO_PLAYER

# --- Archivo compartido (el cliente dice al host cuando pulso "volver") ---


func _write_shared(text: String) -> void:
	if _shared_path.is_empty():
		return
	var file: FileAccess = FileAccess.open(_shared_path, FileAccess.WRITE)
	if file == null:
		_problems.append("no se pudo escribir %s" % _shared_path)
		return
	file.store_string(text)
	file.close()


## Hora que dejo escrita el cliente, o -1 si aun no hay.
func _read_shared_ms() -> int:
	if _shared_path.is_empty() or not FileAccess.file_exists(_shared_path):
		return -1
	var text: String = FileAccess.get_file_as_string(_shared_path)
	if not text.ends_with(";") or not text.trim_suffix(";").is_valid_int():
		return -1
	return text.trim_suffix(";").to_int()

# --- Condiciones ---


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_mode(mode: int) -> bool:
	return NetManager.mode == mode


func _device_plays(device: String, player_id: int) -> bool:
	return _player_of(device) == player_id


func _ready_is(player_id: int, expected: bool) -> bool:
	return PlayerRegistry.is_ready(player_id) == expected


func _color_is(player_id: int, color_id: int) -> bool:
	return (
		PlayerRegistry.is_joined(player_id) and PlayerRegistry.get_color_id(player_id) == color_id
	)


func _colors_are(expected: String) -> bool:
	return PlayerRegistry.describe_colors() == expected


func _level_is_test() -> bool:
	return (
		_main.get_lobby_options().level_choice == LevelLoader.LEVEL_TEST
		and _main.get_lobby().describe_level() == LevelLoader.get_level_name(LevelLoader.LEVEL_TEST)
	)


func _nobody_is_ready() -> bool:
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.is_ready(player_id):
			return false
	return true


func _nobody_was_ready() -> bool:
	return _saw_nobody_ready


func _lobby_returns_are(count: int) -> bool:
	return _world_nodes_in_lobby.size() >= count


func _session_has_ended() -> bool:
	return _ended


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Senales ---


func _on_start_refused(reason: StringName) -> void:
	_refusals.append(String(reason))


func _denied_reached(count: int) -> bool:
	return _denied >= count


func _on_request_denied(_kind: int) -> void:
	_denied += 1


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


## Espera a que se cumpla una condicion; si no llega en `timeout_ticks`, cierra el escenario.
func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s', colores '%s', listos '%s', enlaces '%s', aviso '%s'"
				% [
					what,
					MatchState.describe(),
					PlayerRegistry.describe(),
					PlayerRegistry.describe_colors(),
					PlayerRegistry.describe_ready(),
					_router.describe(),
					_main.get_notice(),
				],
			)
		await stepped
		waited += 1


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	for key: Key in [
		KEY_W,
		KEY_A,
		KEY_D,
		KEY_SPACE,
		KEY_LEFT,
		KEY_RIGHT,
		KEY_ENTER,
		KEY_DOWN,
		KEY_F5,
		KEY_F6,
	]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_DEVICE)
	metrics["final_phase_log"] = " > ".join(_phase_log)
	metrics["problems"] = _problems.size()
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
