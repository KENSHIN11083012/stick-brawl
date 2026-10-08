extends Scenario
## Unirse y salir pulsando un boton, por el camino de Main (el de play.cmd, host.cmd y join.cmd) y
## con dispositivos simulados: KB1, KB2 y tres mandos. Se entra y se sale en el lobby; con la partida
## en marcha los botones de unirse y salir no hacen nada, pero un mando que se desconecta pierde a
## su jugador igual. Las partidas las empieza y las cierra el escenario (RoundFlow), para comprobar
## que cada dispositivo maneja solo a su stickman. Corre de tres formas:
##   sin argumentos de red   todo el guion en una sesion local (ver _run_local)
##   --host                  hostea, entra con su teclado y lleva las partidas
##   --join=...              entra con su teclado y despues unen jugadores tres mandos: dos caben, al
##                           tercero lo rechaza el host (tabla llena) y uno de los que entraron se va
## En red, el registro y los nodos de jugador finales deben ser iguales en host y cliente (los compara
## tools\run_net_pair.ps1): 3 jugadores, 2 de ellos del cliente, en la segunda partida.
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const KB1: int = 0
const KB2: int = 1
const PAD0: int = 2
const PAD1: int = 3
const PAD2: int = 4
const DEVICE_NAMES: PackedStringArray = ["KB1", "KB2", "PAD0", "PAD1", "PAD2"]
const DEVICE_KINDS: Array[InputRouter.DeviceKind] = [
	InputRouter.DeviceKind.KB1,
	InputRouter.DeviceKind.KB2,
	InputRouter.DeviceKind.PAD,
	InputRouter.DeviceKind.PAD,
	InputRouter.DeviceKind.PAD,
]
## `device` de Godot de cada dispositivo (los teclados no tienen).
const DEVICE_IDS: PackedInt32Array = [0, 0, 0, 1, 2]
## El orden en que pulsan unirse los cuatro primeros: deben ser los jugadores 0, 1, 2 y 3.
const JOIN_ORDER: PackedInt32Array = [PAD1, KB2, KB1, PAD0]
const SETTLE_TICKS: int = 150
const REACT_TICKS: int = 2
const JOIN_HOLD_TICKS: int = 10
## Un bloqueo corto con B: la mitad de lo que hay que mantenerlo para salir.
const SHORT_HOLD_TICKS: int = 30
const RUN_TICKS: int = 80
const REST_TICKS: int = 60
const KEY_HOLD_TICKS: int = 4
const JUMP_TICKS: int = 130
const CALM_TICKS: int = 60
const CALM_SPEED: float = 10.0
const CALM_TIMEOUT_TICKS: int = 900
const NET_WAIT_TICKS: int = 1200
## Lo que puede tardar una partida en empezar (la cuenta atras son 360 ticks) o en volver al lobby.
const START_TICKS: int = 600
## (Host) Con los 4 en el lobby, lo que espera antes de empezar: el cliente comprueba el rechazo.
const LOBBY_HOLD_TICKS: int = 240
## (Host) Lo que dura la primera partida: el cliente mueve a un jugador y hace saltar a otro.
const HOST_MATCH_TICKS: int = 720
## MATCH_END dura esto en la prueba (en el juego, 3 s): solo es espera.
const SHORT_PAUSE_MS: int = 500
const HOST_HOLD_TICKS: int = 90
## El cliente mide mas tarde que el host y se va despues: asi el host mide con el dentro.
const CLIENT_HOLD_TICKS: int = 300
const MIN_OWN_MOVE: float = 150.0
const MAX_OTHER_MOVE: float = 25.0

var _main: Main = null
var _spawner: SpawnManager = null
var _relay: RagdollRelay = null
var _router: InputRouter = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _matches_started_seen: int = 0
var _role: String = "local"
var _tick: int = 0
var _jumps: PackedInt32Array = [0, 0, 0, 0]
var _refused: PackedStringArray = PackedStringArray()
var _peers_left: int = 0
var _leaving: bool = false
var _own_moves: Dictionary[String, float] = { }
var _worst_other_move: float = 0.0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 9000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_router = _main.get_router()
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_flow.match_end_ms = SHORT_PAUSE_MS
	MatchState.phase_changed.connect(_on_phase_changed)
	_spawner.player_spawned.connect(_on_player_spawned)
	_join.join_refused.connect(_on_join_refused)
	NetManager.peer_left.connect(_on_peer_left)
	NetManager.session_ended.connect(_on_session_ended)
	# El mismo arranque que host.cmd y join.cmd (Main decide con --host / --join). Sin red, la
	# sesion local que abre "Jugar en este PC" (el menu lo prueba lobby_flow).
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
	else:
		_main.start_local_game()
	if CmdArgs.has_flag("host"):
		_role = "host"
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif CmdArgs.has_flag("join"):
		_role = "client"
		if NetManager.mode != NetManager.Mode.CONNECTING:
			finish(false, "Main no empezo a conectarse")
			return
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

# --- Guion local ---


func _run_local() -> void:
	# 1. Sesion local en el lobby: no hay nadie y el modo de unirse esta activo. KB1 pulsa unirse.
	await _wait(REACT_TICKS)
	_expect_state("al arrancar", "0:- 1:- 2:- 3:-", "0:- 1:- 2:- 3:-")
	_expect(_join.join_enabled, "el modo de unirse no esta activo en el lobby")
	await _press_join_and_release(KB1)
	_expect_state("con KB1", "0:p1/0/c0 1:- 2:- 3:-", "0:KB1 1:- 2:- 3:-")

	# 2. Un segundo dispositivo pulsa unirse y tiene su propio jugador.
	await _press_join_and_release(PAD1)
	_expect_state("con un mando mas", "0:p1/0/c0 1:p1/1/c1 2:- 3:-", "0:KB1 1:PAD1 2:- 3:-")

	# 3. Salen los dos: Esc en KB1 y Back en el mando.
	_tap_leave(KB1)
	_tap_leave(PAD1)
	await _wait(REACT_TICKS)
	_expect_state("tras salir todos", "0:- 1:- 2:- 3:-", "0:- 1:- 2:- 3:-")

	# 4. Cuatro dispositivos pulsan unirse por orden: jugadores 0, 1, 2 y 3.
	for position: int in JOIN_ORDER.size():
		var device: int = JOIN_ORDER[position]
		_set_join(device, true)
		if position == 0:
			# Dos pulsaciones seguidas del mismo boton antes del siguiente tick: un solo jugador.
			_set_join(device, false)
			_set_join(device, true)
		elif device == KB2:
			# Sus dos teclas de unirse a la vez: un solo jugador.
			DebugInput.simulate_key(KEY_KP_ENTER, true)
		await _wait(REACT_TICKS)
		_expect(
			_player_of(device) == position and _local_index(device) == position,
			(
				"%s pulso unirse en el puesto %d y es el jugador %d (indice local %d)"
				% [DEVICE_NAMES[device], position, _player_of(device), _local_index(device)]
			),
		)
		_expect(
			PlayerRegistry.get_player_count() == position + 1,
			"tras unirse %s hay %d jugadores"
			% [DEVICE_NAMES[device], PlayerRegistry.get_player_count()],
		)
		await _wait(JOIN_HOLD_TICKS)
		_set_join(device, false)
		DebugInput.simulate_key(KEY_KP_ENTER, false)
		await _wait(REACT_TICKS)
	_expect_state(
		"con los cuatro",
		"0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3",
		"0:PAD1 1:KB2 2:KB1 3:PAD0",
	)
	metrics["colors"] = _colors()
	_expect(_colors().size() == 4, "hay colores repetidos: %s" % str(_colors()))

	# 5. Primera partida: cada dispositivo mueve y hace saltar solo a su stickman. Unirse con A no
	# fue un salto.
	await _start_match()
	_expect_state(
		"en la primera partida",
		"0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3",
		"0:PAD1 1:KB2 2:KB1 3:PAD0",
	)
	for device: int in JOIN_ORDER:
		_expect(_stickman_reads_device(device), "%s no maneja a su jugador" % DEVICE_NAMES[device])
	for device: int in JOIN_ORDER:
		await _check_move(device)
		await _check_jump(device)
	metrics["jumps_after_first_round"] = Array(_jumps)
	_expect(Array(_jumps) == [1, 1, 1, 1], "saltos tras la primera ronda: %s" % str(_jumps))

	# 6. Con la partida en marcha nadie entra ni sale pulsando un boton: ni un quinto dispositivo,
	# ni la tecla de salir, ni B mantenido mas de medio segundo (es el boton de bloquear).
	_expect(not _join.join_enabled, "el modo de unirse sigue activo con la partida en marcha")
	DebugInput.simulate_joy_button_tap(DEVICE_IDS[PAD2], JOY_BUTTON_A)
	_tap_leave(KB2)
	DebugInput.simulate_joy_button(DEVICE_IDS[PAD1], JOY_BUTTON_B, true)
	await _wait(DeviceJoin.LEAVE_HOLD_TICKS + JOIN_HOLD_TICKS)
	DebugInput.simulate_joy_button(DEVICE_IDS[PAD1], JOY_BUTTON_B, false)
	await _wait(REACT_TICKS)
	_expect_state(
		"tras pulsar unirse y salir en plena partida",
		"0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3",
		"0:PAD1 1:KB2 2:KB1 3:PAD0",
	)
	_expect(_refused.is_empty(), "en plena partida se atendio un boton de unirse")
	await _end_match()
	_expect_state(
		"de vuelta en el lobby",
		"0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3",
		"0:PAD1 1:KB2 2:KB1 3:PAD0",
	)

	# 7. En el lobby, un quinto dispositivo no cabe y se queda sin jugador.
	DebugInput.simulate_joy_button_tap(DEVICE_IDS[PAD2], JOY_BUTTON_A)
	await _wait(REACT_TICKS)
	_expect(
		" ".join(_refused) == "PAD2",
		"rechazados: '%s' (se esperaba PAD2)" % " ".join(_refused),
	)
	_expect(_local_index(PAD2) == InputRouter.NO_INDEX, "el quinto dispositivo quedo enlazado")
	_expect(_main.get_notice().contains("llena"), "no se avisa de que la partida esta llena")
	_expect_state(
		"tras rechazar al quinto",
		"0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3",
		"0:PAD1 1:KB2 2:KB1 3:PAD0",
	)

	# 8. Sale KB2 (jugador 1) y el quinto entra en su hueco.
	_tap_leave(KB2)
	await _wait(REACT_TICKS)
	_expect_state("al salir KB2", "0:p1/0/c0 1:- 2:p1/2/c2 3:p1/3/c3", "0:PAD1 1:- 2:KB1 3:PAD0")
	await _press_join_and_release(PAD2)
	_expect_state(
		"al entrar el quinto",
		"0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3",
		"0:PAD1 1:PAD2 2:KB1 3:PAD0",
	)
	_expect(_refused.size() == 1, "al quinto se le rechazo %d veces" % _refused.size())

	# 9. En el lobby, B mantenido menos de medio segundo no saca a nadie; al llegar a medio segundo, si.
	DebugInput.simulate_joy_button(DEVICE_IDS[PAD1], JOY_BUTTON_B, true)
	await _wait(SHORT_HOLD_TICKS)
	DebugInput.simulate_joy_button(DEVICE_IDS[PAD1], JOY_BUTTON_B, false)
	await _wait(REACT_TICKS)
	_expect(_player_of(PAD1) == 0, "un bloqueo corto saco al jugador del mando")
	DebugInput.simulate_joy_button(DEVICE_IDS[PAD1], JOY_BUTTON_B, true)
	await _wait(DeviceJoin.LEAVE_HOLD_TICKS - 1)
	_expect(_player_of(PAD1) == 0, "salio antes de mantener B medio segundo")
	await _wait(REACT_TICKS)
	DebugInput.simulate_joy_button(DEVICE_IDS[PAD1], JOY_BUTTON_B, false)
	_expect_state("tras mantener B", "0:- 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3", "0:- 1:PAD2 2:KB1 3:PAD0")

	# 10. Segunda partida, con tres: el que entro en el hueco maneja a su stickman.
	await _start_match()
	_expect_state(
		"en la segunda partida",
		"0:- 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3",
		"0:- 1:PAD2 2:KB1 3:PAD0",
	)
	await _check_move(PAD2)

	# 11. Se desconecta un mando en plena partida: su jugador sale en 2 ticks y los demas siguen
	# como estaban.
	DebugInput.simulate_joy_connection(DEVICE_IDS[PAD0], false)
	await _wait(REACT_TICKS)
	_expect_state("al desconectar PAD0", "0:- 1:p1/1/c1 2:p1/2/c2 3:-", "0:- 1:PAD2 2:KB1 3:-")
	await _check_move(KB1)
	await _check_jump(KB1)
	await _check_move(PAD2)
	await _check_jump(PAD2)

	# 12. El mando vuelve: conectarlo no une a nadie, y con la partida en marcha su boton tampoco.
	DebugInput.simulate_joy_connection(DEVICE_IDS[PAD0], true)
	await _wait(REACT_TICKS)
	_expect(PlayerRegistry.get_player_count() == 2, "conectar un mando no debe unir a nadie")
	DebugInput.simulate_joy_button_tap(DEVICE_IDS[PAD0], JOY_BUTTON_START)
	await _wait(REACT_TICKS)
	_expect_state(
		"al pulsar unirse en plena partida",
		"0:- 1:p1/1/c1 2:p1/2/c2 3:-",
		"0:- 1:PAD2 2:KB1 3:-",
	)
	await _end_match()

	# 13. En el lobby pulsa unirse, ocupa el primer hueco libre y juega la tercera partida.
	await _press_join_and_release(PAD0)
	_expect_state("al volver PAD0", "0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:-", "0:PAD0 1:PAD2 2:KB1 3:-")
	await _start_match()
	_expect(_stickman_reads_device(PAD0), "PAD0 no maneja a su jugador al volver")
	await _check_move(PAD0)

	if NetManager.get_sent_bytes_total() != 0 or _relay.packets_sent > 0:
		_problems.append("en local se enviaron datos por red")
	_close()

# --- Guion en red ---


## (Host) Su teclado pulsa unirse en el lobby. El resto lo hace el cliente: llega a haber 4
## jugadores. El host empieza una partida (el cliente mueve a los suyos), la cierra, espera a que uno
## de los mandos del cliente salga en el lobby y empieza otra con los 3 que quedan. Mide con el
## cliente dentro y espera a que se vaya.
func _run_host() -> void:
	await _press_join_and_release(KB1)
	_expect(_player_of(KB1) == 0, "el teclado del host es el jugador %d" % _player_of(KB1))
	await _wait_until(_table_has.bind(4), NET_WAIT_TICKS, "los 4 jugadores en el lobby")
	# El cliente comprueba mientras tanto que al quinto lo rechaza el host.
	await _wait(LOBBY_HOLD_TICKS)
	await _start_match(NET_WAIT_TICKS)
	await _wait(HOST_MATCH_TICKS)
	await _end_match()
	await _wait_until(_table_has.bind(3), NET_WAIT_TICKS, "que salga un mando del cliente")
	await _start_match(NET_WAIT_TICKS)
	await _wait_until(_table_is_final, NET_WAIT_TICKS, "la tabla final de 3 jugadores")
	await _wait(HOST_HOLD_TICKS)
	_record_final()
	_expect(_router.describe() == "0:KB1 1:- 2:- 3:-", "enlaces del host: %s" % _router.describe())
	_expect(_refused.is_empty(), "el host no debe ver rechazos de dispositivos del cliente")
	await _wait_until(_a_peer_left, NET_WAIT_TICKS, "que se vaya el cliente")
	metrics["registry_after_leave"] = PlayerRegistry.describe()
	_expect(
		PlayerRegistry.describe() == "0:p1/0/c0 1:- 2:- 3:-"
		and _spawner.get_spawned_ids().size() == 1,
		"al irse el cliente queda '%s'" % PlayerRegistry.describe(),
	)
	_expect(
		NetManager.mode == NetManager.Mode.HOSTING,
		"al irse el cliente el host dejo de hostear",
	)
	_close()


## (Cliente) En el lobby entra con su teclado (jugador 1) y unen jugadores tres mandos: dos caben y
## al tercero lo rechaza el host. En la primera partida cada dispositivo maneja solo a su jugador; de
## vuelta en el lobby sale uno de los mandos, y la segunda partida se juega con 3.
func _run_client() -> void:
	await _wait_until(_client_is_connected, NET_WAIT_TICKS, "entrar en la sesion del host")
	await _press_join_and_release(KB1, NET_WAIT_TICKS)
	_expect(_player_of(KB1) == 1, "el teclado del cliente es el jugador %d" % _player_of(KB1))
	# Dos mandos caben: jugadores 2 y 3.
	await _press_join_and_release(PAD0, NET_WAIT_TICKS)
	await _press_join_and_release(PAD1, NET_WAIT_TICKS)
	_expect(
		_player_of(PAD0) == 2 and _player_of(PAD1) == 3,
		"los mandos son los jugadores %d y %d" % [_player_of(PAD0), _player_of(PAD1)],
	)
	_expect(_router.describe() == "0:KB1 1:PAD0 2:PAD1 3:-", "enlaces: %s" % _router.describe())
	# El tercero tiene indice local libre, pero el host ya no tiene hueco: lo rechaza el host.
	DebugInput.simulate_joy_button_tap(DEVICE_IDS[PAD2], JOY_BUTTON_A)
	await _wait_until(_someone_was_refused, NET_WAIT_TICKS, "el rechazo del host")
	_expect(" ".join(_refused) == "PAD2", "rechazados: '%s'" % " ".join(_refused))
	_expect(
		_router.describe() == "0:KB1 1:PAD0 2:PAD1 3:-",
		"tras el rechazo: %s" % _router.describe(),
	)
	_expect(_main.get_notice().contains("llena"), "no se avisa de que la partida esta llena")
	# Primera partida: cada dispositivo del cliente maneja solo a su jugador.
	_ready_local_players()
	await _wait_until(_is_playing, NET_WAIT_TICKS, "que el host empiece la partida")
	await _wait_until(_all_local_spawned, NET_WAIT_TICKS, "los stickmen de los mandos")
	await _check_move(PAD0)
	await _check_jump(PAD1)
	# De vuelta en el lobby, uno de los mandos se va: quedan 3 jugadores.
	await _wait_until(_is_lobby, NET_WAIT_TICKS, "volver al lobby")
	_tap_leave(PAD1)
	await _wait_until(_table_has.bind(3), NET_WAIT_TICKS, "que salga el mando")
	_ready_local_players()
	await _wait_until(_client_sees_final_table, NET_WAIT_TICKS, "la tabla final de 3 jugadores")
	await _wait(CLIENT_HOLD_TICKS)
	_record_final()
	_expect(
		_router.describe() == "0:KB1 1:PAD0 2:- 3:-",
		"enlaces finales: %s" % _router.describe(),
	)
	_close()


func _client_is_connected() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _is_playing() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING


func _is_lobby() -> bool:
	return MatchState.phase == MatchState.Phase.LOBBY


func _table_has(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _all_local_spawned() -> bool:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if _spawner.get_stickman(player_id) == null:
			return false
	return true


func _someone_was_refused() -> bool:
	return not _refused.is_empty()


func _a_peer_left() -> bool:
	return _peers_left >= 1


func _client_sees_final_table() -> bool:
	return _player_of(PAD1) == PlayerRegistry.NO_PLAYER and _table_is_final()


## Tres jugadores, los tres en juego en la segunda partida, y cada titere recibiendo ya datos de su
## dueno.
func _table_is_final() -> bool:
	if not _is_playing() or _matches_started_seen < 2:
		return false
	if PlayerRegistry.get_player_count() != 3 or _spawner.get_spawned_ids().size() != 3:
		return false
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.is_local(player_id):
			continue
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver == null or driver.snapshots_applied == 0:
			return false
	return true


## Estado final, antes de que nadie se vaya: es lo que se compara entre procesos.
func _record_final() -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["bindings"] = _router.describe()
	_expect(
		PlayerRegistry.get_player_count() == 3,
		"al final hay %d jugadores" % PlayerRegistry.get_player_count(),
	)
	var client_players: int = 0
	for player_id: int in PlayerRegistry.get_player_ids():
		var node: Node2D = _spawner.get_player_node(player_id)
		if node == null or (node is Stickman) != PlayerRegistry.is_local(player_id):
			_problems.append("el jugador %d no esta o no es del tipo que toca" % player_id)
		if PlayerRegistry.get_owner_peer(player_id) != NetManager.HOST_PEER_ID:
			client_players += 1
	_expect(client_players == 2, "el cliente tiene %d jugadores (se esperaban 2)" % client_players)
	_expect(_colors().size() == 3, "hay colores repetidos: %s" % str(_colors()))

# --- Pasos comunes ---


## (Host o local) Marca listos a sus jugadores, espera a que lo esten todos, empieza una partida y
## espera a que termine la cuenta atras.
func _start_match(timeout_ticks: int = START_TICKS) -> void:
	_ready_local_players()
	await _wait_until(PlayerRegistry.are_all_ready, timeout_ticks, "que todos esten listos")
	_expect(_flow.host_start_match(), "no se pudo empezar la partida")
	await _wait_until(_is_playing, timeout_ticks, "que empiece la ronda")


## Marca "listo" a todos los jugadores de este proceso (pedirlo dos veces no cambia nada).
func _ready_local_players() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)


## (Host o local) Cierra la partida y espera la vuelta al lobby.
func _end_match() -> void:
	_expect(_flow.host_end_match(), "no se pudo cerrar la partida")
	await _wait_until(_is_lobby, START_TICKS, "volver al lobby")
	await _wait(REACT_TICKS)


## Un dispositivo sin jugador pulsa unirse, espera a tener jugador y suelta.
func _press_join_and_release(device: int, timeout_ticks: int = REACT_TICKS) -> void:
	_set_join(device, true)
	await _wait_until(
		_device_has_player.bind(device),
		timeout_ticks,
		"que entre %s" % DEVICE_NAMES[device],
	)
	await _wait(JOIN_HOLD_TICKS)
	_set_join(device, false)
	await _wait(REACT_TICKS)


func _device_has_player(device: int) -> bool:
	return _player_of(device) != PlayerRegistry.NO_PLAYER


## Un dispositivo corre hacia el centro del nivel: su stickman avanza y los demas de este PC no se
## mueven del sitio.
func _check_move(device: int) -> void:
	await _wait_calm()
	var player_id: int = _player_of(device)
	if _spawner.get_stickman(player_id) == null:
		_problems.append("%s no tiene stickman que mover" % DEVICE_NAMES[device])
		return
	var watch: Watch = _watch_start()
	var direction: int = -1 if _spawner.get_player_center(player_id).x > 0.0 else 1
	_hold_move(device, direction)
	for tick: int in RUN_TICKS:
		await stepped
		_watch(watch)
	_hold_move(device, 0)
	var moved: float = (_spawner.get_player_center(player_id).x - watch.start[player_id].x) * direction
	_own_moves["%s_p%d_t%d" % [DEVICE_NAMES[device], player_id, _tick]] = snappedf(moved, 0.1)
	if moved < MIN_OWN_MOVE:
		_problems.append(
			"%s: su jugador avanza %.0f px (min %.0f)" % [DEVICE_NAMES[device], moved, MIN_OWN_MOVE],
		)
	for tick: int in REST_TICKS:
		await stepped
		_watch(watch)
	_check_others(watch, player_id, "al correr %s" % DEVICE_NAMES[device])


## Un dispositivo pulsa saltar: salta una vez su stickman y ningun otro.
func _check_jump(device: int) -> void:
	await _wait_calm()
	var player_id: int = _player_of(device)
	var before: PackedInt32Array = _jumps.duplicate()
	var watch: Watch = _watch_start()
	_hold_jump(device, true)
	for tick: int in JUMP_TICKS:
		await stepped
		_watch(watch)
		if tick == KEY_HOLD_TICKS:
			_hold_jump(device, false)
	for other_id: int in before.size():
		var expected: int = before[other_id] + (1 if other_id == player_id else 0)
		if _jumps[other_id] != expected:
			_problems.append(
				"tras saltar %s, el jugador %d lleva %d saltos (se esperaban %d)"
				% [DEVICE_NAMES[device], other_id, _jumps[other_id], expected],
			)
	_check_others(watch, player_id, "al saltar %s" % DEVICE_NAMES[device])


func _watch_start() -> Watch:
	var watch: Watch = Watch.new()
	for player_id: int in _spawner.get_spawned_ids():
		if _spawner.get_stickman(player_id) != null:
			watch.start[player_id] = _spawner.get_player_center(player_id)
			watch.moved[player_id] = 0.0
	return watch


func _watch(watch: Watch) -> void:
	for player_id: int in watch.start:
		var moved: float = _spawner.get_player_center(player_id).distance_to(watch.start[player_id])
		watch.moved[player_id] = maxf(watch.moved[player_id], moved)


func _check_others(watch: Watch, mover_id: int, moment: String) -> void:
	for player_id: int in watch.moved:
		if player_id == mover_id:
			continue
		_worst_other_move = maxf(_worst_other_move, watch.moved[player_id])
		if watch.moved[player_id] > MAX_OTHER_MOVE:
			_problems.append(
				"el jugador %d se mueve %.0f px %s (max %.0f)"
				% [player_id, watch.moved[player_id], moment, MAX_OTHER_MOVE],
			)


## Espera a que todos los stickmen de este PC lleven CALM_TICKS seguidos quietos y en el suelo.
func _wait_calm() -> void:
	var streak: int = 0
	var waited: int = 0
	while streak < CALM_TICKS:
		await stepped
		streak = streak + 1 if _all_calm() else 0
		waited += 1
		if waited > CALM_TIMEOUT_TICKS:
			await _abort("los jugadores no se quedan quietos")


func _all_calm() -> bool:
	if _tick < SETTLE_TICKS:
		return false
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null or not stickman.is_grounded():
			return false
		if stickman.get_velocity().length() > CALM_SPEED:
			return false
	return true

# --- Dispositivos simulados ---


## Boton de unirse de cada dispositivo: Espacio en KB1, Enter en KB2, Start en el mando 0 y A en los demas.
func _set_join(device: int, pressed: bool) -> void:
	match device:
		KB1:
			DebugInput.simulate_key(KEY_SPACE, pressed)
		KB2:
			DebugInput.simulate_key(KEY_ENTER, pressed)
		PAD0:
			DebugInput.simulate_joy_button(DEVICE_IDS[device], JOY_BUTTON_START, pressed)
		_:
			DebugInput.simulate_joy_button(DEVICE_IDS[device], JOY_BUTTON_A, pressed)


func _tap_leave(device: int) -> void:
	match device:
		KB1:
			DebugInput.simulate_key_tap(KEY_ESCAPE)
		KB2:
			DebugInput.simulate_key_tap(KEY_BACKSPACE)
		_:
			DebugInput.simulate_joy_button_tap(DEVICE_IDS[device], JOY_BUTTON_BACK)


func _hold_move(device: int, direction: int) -> void:
	match device:
		KB1:
			DebugInput.simulate_key(KEY_A, direction < 0)
			DebugInput.simulate_key(KEY_D, direction > 0)
		KB2:
			DebugInput.simulate_key(KEY_LEFT, direction < 0)
			DebugInput.simulate_key(KEY_RIGHT, direction > 0)
		_:
			DebugInput.simulate_joy_axis(DEVICE_IDS[device], JOY_AXIS_LEFT_X, float(direction))


func _hold_jump(device: int, pressed: bool) -> void:
	match device:
		KB1:
			DebugInput.simulate_key(KEY_W, pressed)
		KB2:
			DebugInput.simulate_key(KEY_UP, pressed)
		_:
			DebugInput.simulate_joy_button(DEVICE_IDS[device], JOY_BUTTON_A, pressed)

# --- Consultas ---


func _local_index(device: int) -> int:
	return _router.find_device(DEVICE_KINDS[device], DEVICE_IDS[device])


## player_id del jugador que maneja ese dispositivo, o NO_PLAYER si no maneja a nadie.
func _player_of(device: int) -> int:
	var local_index: int = _local_index(device)
	if local_index == InputRouter.NO_INDEX:
		return PlayerRegistry.NO_PLAYER
	return PlayerRegistry.find_player(NetManager.get_local_peer_id(), local_index)


func _stickman_reads_device(device: int) -> bool:
	var stickman: Stickman = _spawner.get_stickman(_player_of(device))
	var input: PlayerInput = _router.get_input(_local_index(device))
	return stickman != null and input != null and stickman.input == input


func _colors() -> Array[int]:
	var colors: Array[int] = []
	for player_id: int in PlayerRegistry.get_player_ids():
		if not colors.has(PlayerRegistry.get_color_id(player_id)):
			colors.append(PlayerRegistry.get_color_id(player_id))
	return colors


## Registro, enlaces y stickmen: en el lobby no hay ninguno; en una partida, uno por jugador del
## registro, ni mas ni menos.
func _expect_state(moment: String, registry: String, bindings: String) -> void:
	if PlayerRegistry.describe() != registry:
		_problems.append("%s el registro es '%s'" % [moment, PlayerRegistry.describe()])
	if _router.describe() != bindings:
		_problems.append("%s los enlaces son '%s'" % [moment, _router.describe()])
	if _is_lobby():
		if not _spawner.get_spawned_ids().is_empty():
			_problems.append("%s hay stickmen en el lobby: '%s'" % [moment, _spawner.describe()])
	elif _spawner.get_spawned_ids() != PlayerRegistry.get_player_ids():
		_problems.append(
			"%s los stickmen son '%s' con el registro '%s'"
			% [moment, _spawner.describe(), PlayerRegistry.describe()],
		)


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Senales ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING and MatchState.round_number == 1:
		_matches_started_seen += 1


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	var stickman: Stickman = node as Stickman
	if stickman != null:
		stickman.jumped.connect(_on_jumped.bind(player_id))


func _on_jumped(_air: bool, player_id: int) -> void:
	_jumps[player_id] += 1


func _on_join_refused(kind: InputRouter.DeviceKind, device_id: int) -> void:
	_refused.append(InputRouter.device_name(kind, device_id))


func _on_peer_left(_peer_id: int) -> void:
	_peers_left += 1


func _on_session_ended(reason: StringName) -> void:
	if not _leaving:
		_problems.append("la sesion termino cuando no tocaba: %s" % reason)
		_close()

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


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
				"tiempo agotado esperando %s: registro '%s', nodos '%s', enlaces '%s'"
				% [what, PlayerRegistry.describe(), _spawner.describe(), _router.describe()],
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
		KEY_A,
		KEY_D,
		KEY_W,
		KEY_SPACE,
		KEY_LEFT,
		KEY_RIGHT,
		KEY_UP,
		KEY_ENTER,
		KEY_KP_ENTER,
	]:
		DebugInput.simulate_key(key, false)
	for device: int in [PAD0, PAD1, PAD2]:
		DebugInput.release_joy(DEVICE_IDS[device])
	metrics["own_move_px"] = _own_moves
	metrics["worst_other_move_px"] = snappedf(_worst_other_move, 0.1)
	metrics["jumps"] = Array(_jumps)
	metrics["refused"] = " ".join(_refused)
	metrics["final_registry"] = PlayerRegistry.describe()
	metrics["final_bindings"] = _router.describe()
	metrics["final_nodes"] = _spawner.describe()
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))


class Watch:
	var start: Dictionary[int, Vector2] = { }
	var moved: Dictionary[int, float] = { }
