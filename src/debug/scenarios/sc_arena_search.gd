extends Scenario
## Buscar partida en la red local desde la sala online del vestibulo jugable (la caja BUSCAR
## PARTIDA y LanDiscovery). Nada sale de este PC: con --scenario las balizas van solo a 127.0.0.1.
## En un proceso (sin argumentos de red), con el teclado 1 simulado:
##   - quieto dentro de la caja, se cierra y empieza a buscar (lo dicen la caja y el rotulo);
##     saltar la abre y deja de buscar, sin haber empezado nada;
##   - sin nadie hosteando, a los SEARCH_TICKS se abre sola, dice que no encontro ninguna y senala
##     la alternativa (unirse por IP), y el jugador vuelve a moverse;
##   - al crear una partida (la otra caja), este proceso se anuncia: otro buscador de este mismo
##     proceso encuentra la baliza, con su puerto, sus jugadores y su version;
##   - con la sala llena deja de anunciarse, y vuelve al quedar hueco; en plena partida tampoco se
##     anuncia, y vuelve al regresar a la sala; al cerrar la partida, deja de enviar balizas.
## Semilla 101: captura (la caja cerrada, buscando).
## En red (tools\run_net_pair.ps1), segun --plan:
##   found      el anfitrion hostea (el camino de host.cmd) y el cliente, desde su sala local, se
##              mete en la caja: encuentra la partida en menos de MAX_FOUND_MS, se une y su teclado
##              cae solo en la sala del anfitrion. Mismo registro y mismos nodos en los dos.
##   refused    el anfitrion se anuncia SIEMPRE (apano de prueba) aunque no se pueda entrar, y el
##              cliente no debe ofrecer esa partida: --why=full (sala llena), match (en plena
##              partida) o version (el cliente usa otra version del protocolo). El cliente ve las
##              balizas, las rechaza todas y acaba con "no se encontro ninguna partida".
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 2400
const KEY_TICKS: int = 6
const GAP_TICKS: int = 8
const REACT_TICKS: int = 30
const LAND_TICKS: int = 300
const LINGER_TICKS: int = 240
## Lo que se espera una baliza (ticks): salen cada 120.
const BEACON_WAIT_TICKS: int = 300
const MAX_FOUND_MS: int = 2000
const WALL_WRAP_MS: float = 100000000.0
const STAND_SPEED: float = 40.0
const REMOTE_PEER: int = 77
const PAD_DEVICE: int = 0

var _main: Main = null
var _arena: ArenaLobby = null
var _room: ArenaRoom = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _discovery: LanDiscovery = null
## Otro buscador, de este escenario: lo que veria un proceso que busca.
var _probe: LanDiscovery = null
var _role: String = "local"
var _plan: String = "found"
var _why: String = ""
var _tick: int = 0
var _shared_path: String = ""
var _end_expected: bool = false
var _leaving: bool = false
var _ended: bool = false
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 12000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_main.arena_enabled = true
	_main.get_round_flow().match_end_ms = 1000
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_plan = CmdArgs.get_string("plan", "found")
	_why = CmdArgs.get_string("why")
	_shared_path = CmdArgs.get_string("shared-file")
	if CmdArgs.has_flag("host"):
		_role = "host"
	elif CmdArgs.has_flag("join"):
		_role = "client"
	metrics["role"] = _role
	NetManager.session_ended.connect(_on_session_ended)
	if _role == "local":
		if seed_value == 101:
			_run_shot()
		else:
			_run_local()
	elif _role == "host":
		_run_host()
	elif _plan == "found":
		_run_found_client()
	else:
		_run_refused_client()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	stepped.emit()

# --- Un proceso ---


func _run_local() -> void:
	_boot_local()
	# Un puerto distinto por corrida: varias pueden ir a la vez en esta maquina.
	_arena.host_port = 26000 + (seed_value * 41 + OS.get_process_id()) % 3000
	_expect(_discovery.loopback_only, "las pruebas enviarian balizas fuera de este PC")
	var box: LobbyBox = _room.get_box(ArenaLobby.BOX_SEARCH)
	await _join_and_go_to(box)
	# Quieto dentro: se cierra y busca.
	await _enter_box(box)
	_expect(
		_arena.get_box_occupant(ArenaLobby.BOX_SEARCH) == 0,
		"la caja no dice quien esta dentro",
	)
	await _wait(ArenaLobby.SEARCH_DELAY_TICKS + 3)
	_expect(_discovery.is_searching(), "con la caja cerrada no se busca")
	_expect(
		box.get_shown_text() == ArenaLobby.TEXT_BOX_SEARCHING,
		"la caja dice '%s'" % box.get_shown_text(),
	)
	_expect(_title() == ArenaLobby.TEXT_SEARCHING, "buscando, el rotulo es '%s'" % _title())
	var held_at: Vector2 = _spawner.get_player_center(0)
	_hold_move(1)
	await _wait(12)
	_hold_move(0)
	_expect(
		_spawner.get_player_center(0).distance_to(held_at) <= 10.0,
		"dentro de la caja cerrada el jugador se mueve",
	)
	# Saltar la abre: se deja de buscar y no ha empezado nada.
	await _tap_key(KEY_SPACE)
	_expect(not box.is_closed(), "saltar no abre la caja de buscar")
	_expect(not _discovery.is_searching(), "con la caja abierta se sigue buscando")
	_expect(NetManager.mode == NetManager.Mode.OFFLINE, "cancelar la busqueda abrio una sesion")
	_expect(_title() == ArenaLobby.TEXT_ONLINE, "tras cancelar el rotulo es '%s'" % _title())
	_expect(
		box.get_shown_text() == "BUSCAR PARTIDA",
		"tras cancelar la caja dice '%s'" % box.get_shown_text(),
	)
	# Sigue dentro y quieto: pasada la espera, se cierra otra vez y busca hasta rendirse.
	await _wait_until(
		box.is_closed,
		ArenaLobby.BOX_COOLDOWN_TICKS + 120,
		"que la caja se cierre otra vez",
	)
	var closed_at: int = _tick
	await _wait_until(
		_box_is_open.bind(box),
		ArenaLobby.SEARCH_TICKS + 120,
		"que la busqueda se rinda",
	)
	var searched: int = _tick - closed_at
	metrics["search_ticks"] = searched
	var wanted: int = ArenaLobby.SEARCH_DELAY_TICKS + ArenaLobby.SEARCH_TICKS
	_expect(
		absi(searched - wanted) <= 3,
		"la busqueda duro %d ticks (se esperaban %d)" % [searched, wanted],
	)
	_expect(not _discovery.is_searching(), "tras rendirse se sigue buscando")
	_expect(box.refusals == 1, "la caja no dice que no encontro nada")
	metrics["not_found_box_text"] = box.get_shown_text()
	_expect(
		box.get_shown_text() == "NO SE ENCONTRO NINGUNA PARTIDA",
		"la caja dice '%s'" % box.get_shown_text(),
	)
	_expect(_title() == ArenaLobby.TEXT_NOT_FOUND, "sin partidas, el rotulo es '%s'" % _title())
	_expect(
		_room.get_text(1, ArenaRoom.TEXT_SUBTITLE) == ArenaLobby.TEXT_NOT_FOUND_SUB,
		"no se senala la alternativa de unirse por IP",
	)
	_expect(
		NetManager.mode == NetManager.Mode.OFFLINE and PlayerRegistry.get_player_count() == 1,
		"la busqueda fallida cambio la sesion",
	)
	_expect(
		_discovery.beacons_seen == 0,
		"se vieron %d balizas sin nadie hosteando" % _discovery.beacons_seen,
	)
	# Y el jugador vuelve a moverse.
	var start_x: float = _spawner.get_player_center(0).x
	_hold_move(1)
	await _wait(70)
	_hold_move(0)
	_expect(
		_spawner.get_player_center(0).x - start_x > 100.0,
		"tras la busqueda el jugador no se mueve",
	)
	await _check_announcing()
	_close()


## Crear la partida y mirar, con otro buscador, cuando se anuncia y cuando no.
func _check_announcing() -> void:
	var host_box: LobbyBox = _room.get_box(ArenaLobby.BOX_HOST)
	_expect(not _discovery.is_announcing(), "se anuncia sin hostear")
	DebugInput.simulate_key(KEY_D, true)
	await _wait_until(
		_is_past.bind(0, host_box.get_inner_rect().get_center().x - 30.0),
		WAIT_TICKS,
		"llegar a la caja de crear",
	)
	DebugInput.simulate_key(KEY_D, false)
	await _wait_until(_is_mode.bind(NetManager.Mode.HOSTING), WAIT_TICKS, "crear la partida")
	await _wait(GAP_TICKS)
	_expect(_discovery.is_announcing(), "hosteando en el lobby no se anuncia")
	_probe = LanDiscovery.new()
	add_child(_probe)
	_expect(
		_probe.start_search(_arena.host_port) == OK,
		"el buscador de la prueba no puede escuchar",
	)
	var beacon: LanDiscovery.Beacon = await _probe_find()
	if beacon == null:
		await _abort("nadie ve la baliza de la partida recien creada")
	metrics["beacon"] = "%s:%d %d/%d v%d %s" % [
		beacon.address,
		beacon.port,
		beacon.players,
		beacon.max_players,
		beacon.protocol,
		"lobby" if beacon.in_lobby else "partida",
	]
	_expect(
		beacon.address == LanDiscovery.LOOPBACK_ADDRESS,
		"la baliza llega de %s" % beacon.address,
	)
	_expect(beacon.port == _arena.host_port, "la baliza dice el puerto %d" % beacon.port)
	_expect(
		beacon.players == 1 and beacon.max_players == Protocol.MAX_PLAYERS,
		"la baliza dice %d/%d" % [beacon.players, beacon.max_players],
	)
	_expect(
		beacon.protocol == Protocol.VERSION and beacon.in_lobby,
		"la baliza no dice version y lobby",
	)
	_expect(not beacon.host_name.is_empty(), "la baliza no lleva nombre")
	# Sala llena: deja de anunciarse. Con hueco otra vez, vuelve.
	var guests: PackedInt32Array = PackedInt32Array()
	for local_index: int in 3:
		guests.append(PlayerRegistry.host_add_player(REMOTE_PEER, local_index, 0))
	await _wait(GAP_TICKS)
	_expect(PlayerRegistry.get_player_count() == Protocol.MAX_PLAYERS, "la sala no se lleno")
	_expect(not _discovery.is_announcing(), "con la sala llena se sigue anunciando")
	_expect(await _probe_find() == null, "se ofrece una partida llena")
	PlayerRegistry.host_remove_player(guests[1])
	PlayerRegistry.host_remove_player(guests[2])
	await _wait(GAP_TICKS)
	beacon = await _probe_find()
	_expect(
		beacon != null and beacon.players == 2,
		"con hueco otra vez no se anuncia con 2 jugadores",
	)
	# En plena partida no se anuncia; de vuelta en la sala, si.
	MatchState.host_set_percent(guests[0], ArenaLobby.ELIMINATION_PERCENT)
	await _wait_until(
		_is_phase.bind(MatchState.Phase.PLAYING),
		WAIT_TICKS,
		"que empiece la partida",
	)
	_expect(not _discovery.is_announcing(), "en plena partida se sigue anunciando")
	_expect(await _probe_find() == null, "se ofrece una partida que ya ha empezado")
	await _tap_key(KEY_F7)
	await _wait_until(_is_phase.bind(MatchState.Phase.LOBBY), WAIT_TICKS, "volver a la sala")
	await _wait(GAP_TICKS)
	_expect(await _probe_find() != null, "de vuelta en la sala no se anuncia")
	# Al cerrar la partida, ni una baliza mas.
	_end_expected = true
	_main.leave_to_menu()
	await _wait(GAP_TICKS)
	_expect(NetManager.mode == NetManager.Mode.OFFLINE, "no se cerro la partida")
	_expect(not _discovery.is_announcing(), "sin hostear se sigue anunciando")
	var sent: int = _discovery.beacons_sent
	_expect(await _probe_find() == null, "se ofrece una partida cerrada")
	_expect(
		_discovery.beacons_sent == sent,
		"tras cerrar la partida se enviaron %d balizas" % (_discovery.beacons_sent - sent),
	)
	metrics["beacons_sent"] = sent
	_probe.stop_search()


## Captura: la caja cerrada, buscando.
func _run_shot() -> void:
	_boot_local()
	var box: LobbyBox = _room.get_box(ArenaLobby.BOX_SEARCH)
	await _join_and_go_to(box)
	_main.get_device_join().join_enabled = false
	await _enter_box(box)
	await _wait(90)
	_expect(_discovery.is_searching(), "no se esta buscando")
	_close()

# --- En red ---


## El anfitrion de los dos planes: hostea por el camino de host.cmd y, si el plan lo pide, se deja
## en un estado en el que no se puede entrar (anunciandose igualmente, para probar al que busca).
func _run_host() -> void:
	_main.start_from_args()
	_grab_arena()
	await _wait_until(_is_mode.bind(NetManager.Mode.HOSTING), REACT_TICKS, "hostear")
	if not write_ready_file():
		return
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "el teclado del anfitrion")
	if _plan == "found":
		await _wait_until(_players_are.bind(2), WAIT_TICKS, "el jugador del cliente")
		await _wait_until(_everyone_spawned, WAIT_TICKS, "que caiga")
		await _wait(LAND_TICKS)
		_record()
		metrics["beacons_sent"] = _discovery.beacons_sent
		_expect(_discovery.beacons_sent >= 1, "el anfitrion no envio ninguna baliza")
		await _wait_until(_players_are.bind(1), WAIT_TICKS, "que el cliente se vaya")
		_close()
		return
	_arena.debug_announce_always = _why != "version"
	if _why == "full":
		await _tap_key(KEY_ENTER)
		DebugInput.simulate_joy_button_tap(PAD_DEVICE, JOY_BUTTON_A)
		DebugInput.simulate_joy_button_tap(PAD_DEVICE + 1, JOY_BUTTON_A)
		await _wait_until(_players_are.bind(Protocol.MAX_PLAYERS), WAIT_TICKS, "llenar la sala")
	elif _why == "match":
		DebugInput.simulate_joy_button_tap(PAD_DEVICE, JOY_BUTTON_A)
		await _wait_until(_players_are.bind(2), WAIT_TICKS, "el segundo jugador")
		await _wait_until(_everyone_spawned, WAIT_TICKS, "que caigan")
		MatchState.host_set_percent(1, ArenaLobby.ELIMINATION_PERCENT)
		await _wait_until(
			_is_phase.bind(MatchState.Phase.PLAYING),
			WAIT_TICKS,
			"que empiece la partida",
		)
	await _wait(GAP_TICKS)
	_expect(_discovery.is_announcing(), "el anfitrion de la prueba no se anuncia")
	var players: int = PlayerRegistry.get_player_count()
	_write_shared("ready")
	await _wait_until(_shared_says.bind("done"), 3600, "que el cliente termine de buscar")
	metrics["beacons_sent"] = _discovery.beacons_sent
	_expect(
		PlayerRegistry.get_player_count() == players,
		"entro alguien en una partida en la que no se podia",
	)
	_expect(NetManager.get_peers().is_empty(), "el cliente llego a conectarse")
	_close()


func _run_found_client() -> void:
	_boot_local()
	var box: LobbyBox = _room.get_box(ArenaLobby.BOX_SEARCH)
	await _join_and_go_to(box)
	_end_expected = true
	await _enter_box(box)
	var closed_ms: float = _wall_ms()
	await _wait_until(
		_is_mode.bind(NetManager.Mode.CLIENT),
		WAIT_TICKS,
		"encontrar la partida y entrar",
	)
	var took: int = roundi(_wall_ms() - closed_ms)
	metrics["found_ms"] = took
	_expect(
		took <= MAX_FOUND_MS,
		"tardo %d ms en encontrar la partida y entrar (max %d)" % [took, MAX_FOUND_MS],
	)
	_expect(_arena.searches_found == 1, "partidas encontradas: %d" % _arena.searches_found)
	_expect(not _discovery.is_searching(), "ya dentro se sigue buscando")
	_expect(not box.is_closed(), "ya dentro la caja sigue cerrada")
	# El teclado entra solo en la sala del anfitrion.
	await _wait_until(_own_players_are.bind(1), WAIT_TICKS, "entrar solo en la sala del anfitrion")
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "ver a los dos jugadores")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "caer en la sala del anfitrion")
	await _wait(LAND_TICKS)
	_expect(
		_spawner.get_stickman(1) != null and _spawner.get_stickman(0) == null,
		"cada jugador no lo simula su dueno",
	)
	_expect(
		_room.get_room_at(_spawner.get_player_center(1)) == ArenaRoom.ROOM_LOCAL,
		"no cae en la sala principal del anfitrion",
	)
	_record()
	await _wait(LINGER_TICKS)
	_close()


func _run_refused_client() -> void:
	if CmdArgs.has_flag("fake-protocol"):
		NetManager.protocol_version = CmdArgs.get_int("fake-protocol", Protocol.VERSION)
	await _wait_until(_shared_says.bind("ready"), 3600, "que el anfitrion este como pide el plan")
	_boot_local()
	var box: LobbyBox = _room.get_box(ArenaLobby.BOX_SEARCH)
	await _join_and_go_to(box)
	await _enter_box(box)
	await _wait_until(
		_box_is_open.bind(box),
		ArenaLobby.SEARCH_TICKS + 240,
		"que la busqueda se rinda",
	)
	metrics["beacons_seen"] = _discovery.beacons_seen
	metrics["beacons_rejected"] = _discovery.beacons_rejected
	metrics["room_text"] = _title()
	_expect(_discovery.beacons_seen >= 1, "no llego ninguna baliza del anfitrion")
	_expect(
		_discovery.beacons_rejected == _discovery.beacons_seen,
		"de %d balizas solo se rechazaron %d"
		% [_discovery.beacons_seen, _discovery.beacons_rejected],
	)
	_expect(_arena.searches_found == 0, "se ofrecio una partida en la que no se puede entrar")
	_expect(_title() == ArenaLobby.TEXT_NOT_FOUND, "el rotulo es '%s'" % _title())
	_expect(
		NetManager.mode == NetManager.Mode.OFFLINE and not _ended,
		"la busqueda abrio una sesion",
	)
	_expect(PlayerRegistry.get_player_count() == 1, "el jugador no sigue en su sala local")
	_write_shared("done")
	_close()

# --- Pasos ---


func _boot_local() -> void:
	_main.open_menu()
	_grab_arena()


func _grab_arena() -> void:
	_arena = _main.get_arena()
	_room = _arena.get_room()
	_discovery = _arena.get_discovery()


## El teclado 1 entra en la sala local, cae, y aparece de golpe junto a esa caja de la sala online
## (la puerta ya la prueba arena_rooms).
func _join_and_go_to(box: LobbyBox) -> void:
	await _wait(REACT_TICKS)
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "entrar en la sala local")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "caer")
	await _wait_until(_is_standing.bind(0), LAND_TICKS, "quedar de pie")
	var stickman: Stickman = _spawner.get_stickman(0)
	var target_x: float = box.get_inner_rect().position.x - 160.0
	stickman.teleport(Vector2(target_x - stickman.get_center().x, 0.0))
	await _wait(REACT_TICKS)


## Entra andando en la caja, se queda quieto y espera a que se cierre.
func _enter_box(box: LobbyBox) -> void:
	_hold_move(1)
	await _wait_until(
		_is_past.bind(0, box.get_inner_rect().get_center().x - 30.0),
		WAIT_TICKS,
		"entrar en la caja",
	)
	_hold_move(0)
	await _wait_until(box.is_closed, 300, "que la caja se cierre")


## Lo que encuentra el buscador de la prueba en BEACON_WAIT_TICKS, tirando antes lo que tuviera
## pendiente: la primera partida en la que se puede entrar, o null.
func _probe_find() -> LanDiscovery.Beacon:
	await _wait(GAP_TICKS)
	_probe.take_found()
	for index: int in BEACON_WAIT_TICKS:
		await stepped
		var beacon: LanDiscovery.Beacon = _probe.take_found()
		if beacon != null:
			return beacon
	return null


func _record() -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["colors"] = PlayerRegistry.describe_colors()

# --- Dispositivos simulados y archivo compartido ---


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _hold_move(direction: int) -> void:
	DebugInput.simulate_key(KEY_A, direction < 0)
	DebugInput.simulate_key(KEY_D, direction > 0)


func _write_shared(text: String) -> void:
	if _shared_path.is_empty():
		return
	var file: FileAccess = FileAccess.open(_shared_path, FileAccess.WRITE)
	if file == null:
		_problems.append("no se pudo escribir %s" % _shared_path)
		return
	file.store_string(text)
	file.close()


func _shared_says(text: String) -> bool:
	if _shared_path.is_empty() or not FileAccess.file_exists(_shared_path):
		return false
	return FileAccess.get_file_as_string(_shared_path).strip_edges() == text


func _wall_ms() -> float:
	return snappedf(fmod(Time.get_unix_time_from_system() * 1000.0, WALL_WRAP_MS), 0.1)

# --- Consultas y condiciones ---


## El rotulo grande de la sala online.
func _title() -> String:
	return _room.get_text(1, ArenaRoom.TEXT_TITLE)


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _everyone_spawned() -> bool:
	return (
		PlayerRegistry.get_player_count() > 0
		and _spawner.get_spawned_ids() == PlayerRegistry.get_player_ids()
	)


func _is_mode(mode: int) -> bool:
	return NetManager.mode == mode


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_standing(player_id: int) -> bool:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	return (
		stickman != null and stickman.is_grounded() and not stickman.is_stunned()
		and stickman.get_velocity().length() < STAND_SPEED
	)


func _is_past(player_id: int, x: float) -> bool:
	return _spawner.get_player_center(player_id).x >= x


func _box_is_open(box: LobbyBox) -> bool:
	return not box.is_closed()


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	_ended = true
	if not _leaving and not _end_expected:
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
				"tiempo agotado esperando %s: fase %s, modo %d, registro '%s', nodos '%s', enlaces '%s', balizas vistas %d, aviso '%s'"
				% [
					what,
					MatchState.describe(),
					NetManager.mode,
					PlayerRegistry.describe(),
					_spawner.describe(),
					_router.describe(),
					_discovery.beacons_seen if _discovery != null else -1,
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
	for key: Key in [KEY_A, KEY_D, KEY_SPACE, KEY_ENTER, KEY_F7]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_DEVICE)
	DebugInput.release_joy(PAD_DEVICE + 1)
	if _probe != null:
		_probe.stop_search()
	metrics["problems"] = _problems.size()
	# Con ventana se deja como esta, para la captura.
	if DisplayServer.get_name() == "headless":
		NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
