extends Scenario
## El vestibulo jugable en red: un anfitrion y un cliente (dos procesos), cada uno con teclas y raton
## simulados que entran por su Input. Lo lanza tools\run_net_pair.ps1; el plan sale de --plan:
##   basic (por defecto)   el camino de host.cmd y join.cmd (Main.start_from_args con --host y
##                         --join): los dos acaban en la sala del anfitrion, cada jugador simulado
##                         por su dueno y titere en el otro (trazas); el cliente golpea NIVEL (se le
##                         niega) y COLOR (cambia en los dos); el anfitrion elige nivel; un jugador
##                         elimina a otro a golpes y la partida empieza en los dos, en el mismo
##                         nivel; vuelven a la sala; al final el anfitrion cierra la partida desde
##                         el menu y el cliente vuelve a su sala local, que dice por que.
##                         Con --local-players=2 el anfitrion mete ademas un mando (M3), con
##                         --attacker y --victim se elige quien pega a quien, y con --forge el
##                         cliente envia golpes falsos (de un jugador que no es suyo) que no cuentan.
##                         Si pega el cliente, es el quien se va al final ("Salir de la partida").
##   crates                desde dos salas locales: el anfitrion se mete en la caja CREAR PARTIDA y
##                         el cliente golpea UNIRSE POR IP, escribe la direccion y el puerto y
##                         confirma. Su jugador deja la sala local y cae en la del anfitrion.
##   no_host               (--deaf en el "anfitrion": nadie escucha) el cliente se une por IP a un
##                         puerto cerrado: vuelve a su sala local con "no se pudo conectar" en menos
##                         de MAX_CONNECT_FAIL_MS, y su jugador entra otra vez.
##   in_progress           el anfitrion ya esta jugando: al cliente se le rechaza y su sala lo dice.
##   version               el cliente usa otra version del protocolo: su sala lo dice.
## Lo que debe valer igual en los dos procesos lo compara run_net_pair.ps1 (registro, colores,
## nodos, fases, nivel, eliminaciones, %).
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
const TRACE_TICKS: int = 600
const QUIET_TICKS: int = 90
const PLAY_TICKS: int = 120
const LINGER_TICKS: int = 300
const SHORT_PAUSE_MS: int = 1000
const JAB_DAMAGE: float = 5.0
const START_PERCENT: float = 40.0
const VICTIM_X: float = 300.0
const FORGED_HITS: int = 12
const MAX_CONNECT_FAIL_MS: int = 9000
const WALL_WRAP_MS: float = 100000000.0
const PAD_DEVICE: int = 0
const STAND_SPEED: float = 40.0

var _main: Main = null
var _arena: ArenaLobby = null
var _room: ArenaRoom = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _relay: RagdollRelay = null
var _combat: CombatAuthority = null
var _role: String = "local"
var _plan: String = "basic"
var _tick: int = 0
var _attacker: int = 0
var _victim: int = 1
var _local_players: int = 1
var _shared_path: String = ""
var _end_expected: bool = false
var _leaving: bool = false
var _ended: bool = false
var _end_reason: String = ""
var _phase_log: PackedStringArray = PackedStringArray()
var _level_log: PackedStringArray = PackedStringArray()
var _recording: bool = false
var _owned: Dictionary[int, Array] = { }
var _shown: Dictionary[int, Array] = { }
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 12000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_main.arena_enabled = true
	_main.get_round_flow().match_end_ms = SHORT_PAUSE_MS
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_plan = CmdArgs.get_string("plan", "basic")
	_attacker = CmdArgs.get_int("attacker", 0)
	_victim = CmdArgs.get_int("victim", 1)
	_local_players = CmdArgs.get_int("local-players", 1)
	_shared_path = CmdArgs.get_string("shared-file")
	if CmdArgs.has_flag("host"):
		_role = "host"
	elif CmdArgs.has_flag("join"):
		_role = "client"
	metrics["role"] = _role
	metrics["plan"] = _plan
	MatchState.phase_changed.connect(_on_phase_changed)
	NetManager.session_ended.connect(_on_session_ended)
	PlayerRegistry.changed.connect(_on_registry_changed)
	var is_host: bool = _role == "host"
	match _plan:
		"crates":
			if is_host:
				_run_crates_host()
			else:
				_run_crates_client()
		"no_host":
			if is_host:
				_run_bystander()
			else:
				_run_no_host_client()
		"in_progress":
			if is_host:
				_run_in_progress_host()
			else:
				_run_refused_client("playing", "match_in_progress")
		"version":
			if is_host:
				_run_bystander_host()
			else:
				_run_refused_client("", "version_mismatch")
		_:
			if is_host:
				_run_basic_host()
			else:
				_run_basic_client()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	if _recording:
		var time_ms: float = _relay.get_tick_time_ms()
		for player_id: int in PlayerRegistry.get_local_player_ids():
			var stickman: Stickman = _spawner.get_stickman(player_id)
			if stickman != null:
				var rows: Array = _owned.get_or_add(player_id, [])
				rows.append(_make_row(time_ms, stickman.get_pose()))
	stepped.emit()


func _process(_delta: float) -> void:
	if not _recording or is_done():
		return
	for player_id: int in PlayerRegistry.get_player_ids():
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver == null:
			continue
		var state: SnapshotBuffer.State = driver.get_state()
		if state == SnapshotBuffer.State.INTERPOLATED or state == SnapshotBuffer.State.HELD:
			var seen: StickmanPuppet = _spawner.get_player_node(player_id) as StickmanPuppet
			var rows: Array = _shown.get_or_add(player_id, [])
			rows.append(_make_row(float(driver.get_render_ms()), seen.get_pose()))

# --- Plan basic: el camino de host.cmd y join.cmd ---


func _run_basic_host() -> void:
	_boot_from_args()
	await _wait_until(_is_mode.bind(NetManager.Mode.HOSTING), REACT_TICKS, "hostear")
	if not write_ready_file():
		return
	await _wait(GAP_TICKS)
	_expect(_arena.is_active(), "hosteando no esta la sala")
	_expect(
		_room.get_text(0, ArenaRoom.TEXT_LABEL) == ArenaLobby.TEXT_ROOM_HOSTING,
		"la sala no dice que es tu partida",
	)
	_expect(
		_room.get_text(1, ArenaRoom.TEXT_TITLE) == ArenaLobby.TEXT_HOSTING,
		"la sala online no dice que hay partida",
	)
	await _tap_key(KEY_D)
	await _wait_until(_own_players_are.bind(1), WAIT_TICKS, "que entre el teclado del anfitrion")
	if _local_players > 1:
		DebugInput.simulate_joy_button_tap(PAD_DEVICE, JOY_BUTTON_A)
		await _wait_until(_own_players_are.bind(2), WAIT_TICKS, "que entre el mando del anfitrion")
	var total: int = _local_players + 1
	await _wait_until(_players_are.bind(total), WAIT_TICKS, "el jugador del cliente")
	await _basic_common(total)
	if _attacker_is_mine():
		# Pega el anfitrion: es el quien cierra la partida al final, desde el menu.
		await _wait(LINGER_TICKS)
		_end_expected = true
		await _leave_from_menu(LobbyMenu.TEXT_CLOSE_SESSION)
		await _expect_local_room("")
	else:
		await _wait_until(_players_are.bind(_local_players), WAIT_TICKS, "que se vaya el cliente")
		_expect(
			NetManager.mode == NetManager.Mode.HOSTING and _arena.is_active(),
			"al irse el cliente el host dejo la sala",
		)
	_close()


func _run_basic_client() -> void:
	_boot_from_args()
	await _wait_until(_is_mode.bind(NetManager.Mode.CLIENT), WAIT_TICKS, "que el anfitrion acepte")
	await _wait(GAP_TICKS)
	_expect(_arena.is_active(), "conectado no esta la sala")
	_expect(
		_room.get_text(1, ArenaRoom.TEXT_TITLE) == ArenaLobby.TEXT_CLIENT,
		"la sala online no dice que esta conectado",
	)
	_expect(
		_room.get_text(0, ArenaRoom.TEXT_LABEL).begins_with("PARTIDA DE "),
		"la sala no dice de quien es",
	)
	await _wait_until(_players_are.bind(_local_players), WAIT_TICKS, "los jugadores del anfitrion")
	await _tap_key(KEY_D)
	var total: int = _local_players + 1
	await _wait_until(_players_are.bind(total), WAIT_TICKS, "entrar en la sala del anfitrion")
	_expect(_own_id() == total - 1, "el jugador del cliente es el %d" % _own_id())
	await _basic_common(total)
	if _attacker_is_mine():
		# Pega el cliente: es el quien se va, desde el menu, y vuelve a su sala local sin motivo.
		await _wait(LINGER_TICKS)
		_end_expected = true
		await _leave_from_menu(LobbyMenu.TEXT_LEAVE_SESSION)
		await _expect_local_room("")
	else:
		# Se va el anfitrion: vuelta a la sala local, que dice por que.
		_end_expected = true
		await _wait_until(_session_has_ended, WAIT_TICKS, "que el anfitrion cierre la partida")
		metrics["end_reason"] = _end_reason
		_expect(
			_end_reason == String(NetManager.REASON_HOST_CLOSED),
			"la sesion termino con '%s'" % _end_reason,
		)
		await _expect_local_room(ArenaLobby.REASON_TEXTS[&"host_closed"])
	_close()


## Lo que hacen los dos procesos del plan basic una vez dentro, cada uno su parte.
func _basic_common(total: int) -> void:
	var is_host: bool = _role == "host"
	var client_player: int = total - 1
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caigan todos")
	await _wait(LAND_TICKS)
	_expect_ownership()
	_expect(
		_title() == ArenaLobby.TEXT_FIGHT,
		"con %d jugadores el rotulo es '%s'" % [total, _title()],
	)
	# Cada uno mueve al suyo un rato: las trazas de quien lo simula y de quien lo ve como titere.
	_recording = true
	await _trace_run(1 if is_host else -1)
	_recording = false
	_write_traces()
	var options: LobbyOptions = _main.get_lobby_options()
	options.include_test_level = false
	var level_crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_LEVEL)
	var color_crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_COLOR)
	var first_color: int = client_player
	if is_host:
		# El cliente golpea sus cajas; al cambiar su color, le toca a este proceso elegir nivel.
		await _wait_until(
			_color_differs.bind(client_player, first_color),
			WAIT_TICKS,
			"el color del cliente",
		)
		await _walk_to(0, level_crate.get_rect().get_center().x)
		await _punch()
		await _wait_until(_level_choice_is.bind(1), WAIT_TICKS, "elegir el nivel 1")
		_expect(
			level_crate.hits == 1,
			"el golpe del anfitrion a la caja de nivel conto %d veces" % level_crate.hits,
		)
	else:
		# NIVEL: a un cliente se le niega, y no cambia nada.
		await _walk_to(_own_id(), level_crate.get_rect().get_center().x)
		await _punch()
		await _wait(QUIET_TICKS)
		_expect(
			level_crate.refusals == 1 and level_crate.hits == 0,
			"al cliente no se le nego la caja de nivel",
		)
		metrics["client_level_text"] = level_crate.get_shown_text()
		_expect(options.level_choice == LevelPicker.RANDOM, "el cliente cambio el nivel")
		# COLOR: el suyo pasa al siguiente libre, aqui y alli.
		await _walk_to(_own_id(), color_crate.get_rect().get_center().x)
		await _punch()
		await _wait_until(
			_color_differs.bind(client_player, first_color),
			WAIT_TICKS,
			"cambiar de color",
		)
		await _wait_until(_level_choice_is.bind(1), WAIT_TICKS, "que el anfitrion elija el nivel 1")
	# La victima se queda quieta en su sitio; quien pega va a por ella.
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que esten todos tras el cambio de color")
	if PlayerRegistry.is_local(_victim):
		await _walk_to(_victim, VICTIM_X)
	else:
		await _wait_until(
			_is_near_x.bind(_victim, VICTIM_X, 80.0),
			WAIT_TICKS,
			"que la victima llegue a su sitio",
		)
		await _wait(QUIET_TICKS)
	if is_host:
		await _wait_until(
			_is_near_x.bind(_victim, VICTIM_X, 80.0),
			WAIT_TICKS,
			"la victima en su sitio",
		)
		MatchState.host_set_percent(_victim, START_PERCENT)
	await _wait_until(
		_percent_at_least.bind(_victim, START_PERCENT),
		WAIT_TICKS,
		"el %% de partida de la victima",
	)
	if _attacker_is_mine():
		if CmdArgs.has_flag("forge"):
			await _forge_hits()
		await _beat()
	await _wait_until(_ko_count_is.bind(1), WAIT_TICKS, "la eliminacion")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_expect(not _arena.is_active(), "la sala sigue puesta en la partida")
	_expect(MatchState.level_id == 1, "se juega el nivel %d" % MatchState.level_id)
	_expect_everyone_at_zero("al empezar la ronda")
	if is_host:
		await _wait(PLAY_TICKS)
		await _tap_key(KEY_F7)
	await _wait_until(_is_phase.bind(MatchState.Phase.LOBBY), WAIT_TICKS, "volver a la sala")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caigan todos otra vez")
	await _wait(LAND_TICKS)
	_expect(_arena.is_active(), "de vuelta no esta la sala")
	_expect(_title() == ArenaLobby.TEXT_FIGHT, "de vuelta el rotulo es '%s'" % _title())
	_expect_everyone_at_zero("de vuelta en la sala")
	_expect_ownership()
	_expect(_arena.ko_count == 1, "este proceso vio %d eliminaciones" % _arena.ko_count)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["colors"] = PlayerRegistry.describe_colors()
	metrics["player_nodes"] = _spawner.describe()
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["level_log"] = " ".join(_level_log)
	metrics["percents"] = MatchState.describe_percents()
	metrics["ko_count"] = _arena.ko_count
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	if is_host:
		metrics["discards"] = _combat.describe_discards()
		if CmdArgs.has_flag("forge"):
			_expect(
				_combat.get_discard_count(CombatAuthority.Discard.NOT_OWNER) == FORGED_HITS,
				"golpes falsos descartados: %s" % _combat.describe_discards(),
			)
	_expect(
		" > ".join(_phase_log)
		== "LOADING/r1/l1 > COUNTDOWN/r1/l1 > PLAYING/r1/l1 > MATCH_END/r1/l1 > LOBBY/r0/l-1",
		"fases: %s" % " > ".join(_phase_log),
	)


## Quien pega: se acerca a la victima y le da jabs (apuntando con el raton) hasta eliminarla.
func _beat() -> void:
	var landed: int = 0
	var attempts: int = 0
	while _arena.ko_count == 0:
		attempts += 1
		if attempts > 40:
			await _abort(
				"no se consigue eliminar al jugador %d: va por %.1f %%"
				% [_victim, MatchState.get_percent(_victim)]
			)
		if _spawner.get_player_node(_victim) == null:
			break
		await _approach(_attacker, _victim)
		var before: float = MatchState.get_percent(_victim)
		var viewport: Viewport = get_viewport()
		var chest: Vector2 = _spawner.get_player_center(_victim) + Vector2(0.0, -30.0)
		var aim_at: Vector2 = DebugInput.world_to_screen(viewport, chest)
		DebugInput.simulate_mouse_move(viewport, aim_at)
		await _wait(2)
		DebugInput.simulate_mouse_button(viewport, aim_at, MOUSE_BUTTON_LEFT, true)
		await _wait(KEY_TICKS)
		DebugInput.simulate_mouse_button(viewport, aim_at, MOUSE_BUTTON_LEFT, false)
		var waited: int = 0
		while (
			waited < 90 and is_equal_approx(MatchState.get_percent(_victim), before)
			and _arena.ko_count == 0
		):
			await stepped
			waited += 1
		if MatchState.get_percent(_victim) > before:
			landed += 1
		if _arena.ko_count == 0:
			await _wait(50)
	metrics["jabs_landed"] = landed
	metrics["jab_attempts"] = attempts


## (Cliente) Golpes falsos: dice que pega un jugador que no es suyo. El host los descarta todos.
func _forge_hits() -> void:
	var other: int = 0
	for index: int in FORGED_HITS:
		var request: Protocol.HitRequest = Protocol.HitRequest.new()
		request.attacker_id = other
		request.attacker_life = _spawner.get_life_id(other)
		request.victim_id = _victim if _victim != other else 1
		request.victim_life = _spawner.get_life_id(request.victim_id)
		request.attack_id = ContentDB.ATTACK_STRONG_PUNCH
		request.attack_seq = 1000 + index
		request.hit_position = _spawner.get_player_center(request.victim_id)
		request.facing = 1
		NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))
	await _wait(QUIET_TICKS)
	_expect(_arena.ko_count == 0, "los golpes falsos eliminaron a alguien")
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "los golpes falsos empezaron una partida")
	_expect(
		is_equal_approx(MatchState.get_percent(_victim), START_PERCENT),
		"los golpes falsos cambiaron el %% de la victima: %.1f" % MatchState.get_percent(_victim),
	)
	metrics["forged_sent"] = FORGED_HITS

# --- Plan crates: de dos salas locales a una partida, por las cajas ---


func _run_crates_host() -> void:
	_main.open_menu()
	_grab_arena()
	_expect(NetManager.mode == NetManager.Mode.OFFLINE, "la sala local abrio una sesion de red")
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "entrar en la sala local")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "caer")
	await _wait_until(_is_standing.bind(0), LAND_TICKS, "quedar de pie")
	# A la sala online de un salto (la puerta ya la prueba arena_rooms) y, andando, a la caja.
	var box: LobbyBox = _room.get_box(ArenaLobby.BOX_HOST)
	var inner: Rect2 = box.get_inner_rect()
	_teleport_to(0, inner.position.x - 160.0)
	await _wait(REACT_TICKS)
	DebugInput.simulate_key(KEY_D, true)
	await _wait_until(
		_is_past.bind(0, inner.get_center().x - 30.0),
		WAIT_TICKS,
		"entrar en la caja",
	)
	DebugInput.simulate_key(KEY_D, false)
	await _wait_until(
		_is_mode.bind(NetManager.Mode.HOSTING),
		WAIT_TICKS,
		"que la caja cree la partida",
	)
	if not write_ready_file():
		return
	_expect(
		PlayerRegistry.describe() == "0:p1/0/c0 1:- 2:- 3:-",
		"al crear la partida el registro es '%s'" % PlayerRegistry.describe(),
	)
	_expect(
		_room.get_text(1, ArenaRoom.TEXT_TITLE) == ArenaLobby.TEXT_HOSTING,
		"la sala no dice que hay partida",
	)
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "el jugador del cliente")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caiga el del cliente")
	await _wait(LAND_TICKS)
	_expect_ownership()
	_record_crates()
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "que el cliente se vaya")
	_expect(NetManager.mode == NetManager.Mode.HOSTING, "al irse el cliente se cerro la partida")
	_close()


func _run_crates_client() -> void:
	_main.open_menu()
	_grab_arena()
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "entrar en la sala local")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "caer")
	await _wait_until(_is_standing.bind(0), LAND_TICKS, "quedar de pie")
	var local_node: String = _spawner.describe()
	await _join_by_ip()
	await _wait_until(_is_mode.bind(NetManager.Mode.CLIENT), WAIT_TICKS, "que el anfitrion acepte")
	# El teclado entra solo en la sala del anfitrion, sin pulsar nada.
	await _wait_until(_own_players_are.bind(1), WAIT_TICKS, "entrar solo en la sala del anfitrion")
	_expect(_own_id() == 1, "en la sala del anfitrion el cliente es el jugador %d" % _own_id())
	await _wait_until(_everyone_spawned, WAIT_TICKS, "caer en la sala del anfitrion")
	await _wait(LAND_TICKS)
	_expect_ownership()
	_expect(_spawner.describe() != local_node, "los nodos siguen siendo los de la sala local")
	_expect(
		_room.get_room_at(_spawner.get_player_center(1)) == ArenaRoom.ROOM_LOCAL,
		"no cae en la sala principal del anfitrion",
	)
	_record_crates()
	await _wait(LINGER_TICKS)
	_end_expected = true
	await _leave_from_menu(LobbyMenu.TEXT_LEAVE_SESSION)
	await _expect_local_room("")
	_close()


func _record_crates() -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["colors"] = PlayerRegistry.describe_colors()

# --- Plan no_host: nadie escucha ---


## El "anfitrion" que no hostea: deja que el cliente se lance y espera a que termine.
func _run_bystander() -> void:
	if not write_ready_file():
		return
	metrics["role"] = "deaf"
	await _wait_until(_shared_says.bind("done"), 3600, "que el cliente termine")
	_close()


func _run_no_host_client() -> void:
	_main.open_menu()
	_grab_arena()
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "entrar en la sala local")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "caer")
	await _wait_until(_is_standing.bind(0), LAND_TICKS, "quedar de pie")
	_end_expected = true
	await _join_by_ip()
	var started: float = _wall_ms()
	_expect(
		_room.get_text(1, ArenaRoom.TEXT_TITLE) == ArenaLobby.TEXT_CONNECTING,
		"la sala no dice que se esta conectando",
	)
	await _wait_until(_session_has_ended, WAIT_TICKS, "rendirse")
	var took: int = roundi(_wall_ms() - started)
	metrics["connect_fail_ms"] = took
	metrics["end_reason"] = _end_reason
	_expect(
		_end_reason == String(NetManager.REASON_CONNECT_FAILED),
		"la sesion termino con '%s'" % _end_reason,
	)
	_expect(
		took <= MAX_CONNECT_FAIL_MS,
		"tardo %d ms en rendirse (max %d)" % [took, MAX_CONNECT_FAIL_MS],
	)
	await _expect_local_room(ArenaLobby.REASON_TEXTS[&"connect_failed"])
	_write_shared("done")
	_close()

# --- Planes in_progress y version: el anfitrion no admite a este cliente ---


## El anfitrion ya esta jugando (dos jugadores suyos; uno elimina al otro por el % que le pone el
## host) cuando llega el cliente.
func _run_in_progress_host() -> void:
	_boot_from_args()
	await _wait_until(_is_mode.bind(NetManager.Mode.HOSTING), REACT_TICKS, "hostear")
	if not write_ready_file():
		return
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "el teclado")
	DebugInput.simulate_joy_button_tap(PAD_DEVICE, JOY_BUTTON_A)
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "el mando")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caigan")
	MatchState.host_set_percent(1, ArenaLobby.ELIMINATION_PERCENT)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_write_shared("playing")
	await _wait_until(_shared_says.bind("seen"), 3600, "que el cliente vea el rechazo")
	metrics["refused_joins"] = NetManager.get_refused_join_count()
	_expect(
		NetManager.get_refused_join_count() == 1,
		"saludos rechazados: %d" % NetManager.get_refused_join_count(),
	)
	_expect(PlayerRegistry.get_player_count() == 2, "el cliente rechazado entro en el registro")
	_close()


## El anfitrion de siempre, en su sala, mientras el cliente intenta entrar con otra version.
func _run_bystander_host() -> void:
	_boot_from_args()
	await _wait_until(_is_mode.bind(NetManager.Mode.HOSTING), REACT_TICKS, "hostear")
	if not write_ready_file():
		return
	await _wait_until(_shared_says.bind("seen"), 3600, "que el cliente vea el rechazo")
	_expect(NetManager.get_peers().is_empty(), "el cliente de otra version fue aceptado")
	_close()


## Un cliente al que el anfitrion no admite: vuelve a su sala local, que dice por que. `wait_for`:
## lo que tiene que decir el archivo compartido antes de intentarlo ("" = ya).
func _run_refused_client(wait_for: String, reason: String) -> void:
	if not wait_for.is_empty():
		await _wait_until(_shared_says.bind(wait_for), 3600, "que el anfitrion este jugando")
	if CmdArgs.has_flag("fake-protocol"):
		NetManager.protocol_version = CmdArgs.get_int("fake-protocol", Protocol.VERSION)
	_end_expected = true
	_boot_from_args()
	await _wait_until(_session_has_ended, WAIT_TICKS, "el rechazo")
	metrics["end_reason"] = _end_reason
	_expect(
		_end_reason == reason,
		"la sesion termino con '%s' (se esperaba %s)" % [_end_reason, reason],
	)
	await _wait(REACT_TICKS)
	_expect(
		NetManager.mode == NetManager.Mode.OFFLINE and _arena.is_active(),
		"tras el rechazo no se esta en la sala local",
	)
	var wanted: String = ArenaLobby.REASON_TEXTS[StringName(reason)]
	metrics["room_text"] = _title()
	_expect(_title() == wanted, "la sala local dice '%s' (se esperaba '%s')" % [_title(), wanted])
	_expect(_room.get_text(1, ArenaRoom.TEXT_TITLE) == wanted, "la sala online no dice por que")
	_expect(
		_room.get_text(0, ArenaRoom.TEXT_LABEL) == ArenaLobby.TEXT_ROOM,
		"la sala no vuelve a ser la local",
	)
	# En la sala local se puede entrar como siempre.
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "entrar en la sala local tras el rechazo")
	_write_shared("seen")
	_close()

# --- Pasos comunes ---


## Arranca como host.cmd o join.cmd: Main lee --host, --join, --port y --bind.
func _boot_from_args() -> void:
	_main.start_from_args()
	_grab_arena()


func _grab_arena() -> void:
	_arena = _main.get_arena()
	_room = _arena.get_room()


## (Cliente, en su sala local) A la caja UNIRSE POR IP de un salto, un golpe, y escribir la
## direccion y el puerto del anfitrion en el recuadro.
func _join_by_ip() -> void:
	var crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_JOIN_IP)
	var overlay: JoinOverlay = _arena.get_join_overlay()
	_teleport_to(0, crate.get_rect().get_center().x)
	await _wait(REACT_TICKS)
	await _punch()
	await _wait_until(overlay.is_open, WAIT_TICKS, "que se abra el recuadro de unirse")
	DebugInput.simulate_text(CmdArgs.get_string("join", "127.0.0.1"))
	await _tap_key(KEY_TAB)
	DebugInput.simulate_text(str(CmdArgs.get_int("port", Protocol.DEFAULT_PORT)))
	await _wait(GAP_TICKS)
	metrics["typed_target"] = "%s:%d" % [overlay.get_address(), overlay.get_port()]
	_expect(
		overlay.get_port() == CmdArgs.get_int("port", 0),
		"el puerto escrito es %d" % overlay.get_port(),
	)
	await _tap_key(KEY_ENTER)
	_expect(not overlay.is_open(), "confirmar no cierra el recuadro")
	_expect(NetManager.mode != NetManager.Mode.OFFLINE, "confirmar no empieza a conectar")


## Deja la sesion desde el menu de la sala: Esc, bajar hasta `entry`, Enter, y confirmar.
func _leave_from_menu(entry: String) -> void:
	var menu: LobbyMenu = _arena.get_menu()
	await _tap_key(KEY_ESCAPE)
	_expect(menu.is_open(), "Esc no abre el menu de la sala")
	var steps: int = 0
	while menu.get_focused_text() != entry and steps < 6:
		await _tap_key(KEY_DOWN)
		steps += 1
	_expect(
		menu.get_focused_text() == entry,
		"no se llega a '%s' en el menu: %s" % [entry, " | ".join(menu.get_entry_texts())],
	)
	await _tap_key(KEY_ENTER)
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_ENTER)
	await _wait_until(_is_mode.bind(NetManager.Mode.OFFLINE), WAIT_TICKS, "dejar la sesion")


## De vuelta en la sala local: sin red, con la sala puesta, el motivo en los rotulos (o ninguno) y
## el teclado dentro otra vez sin pulsar nada.
func _expect_local_room(reason_text: String) -> void:
	await _wait(REACT_TICKS)
	_expect(
		NetManager.mode == NetManager.Mode.OFFLINE and NetManager.is_offline_peer(),
		"no se volvio al modo local",
	)
	_expect(_main.is_in_session() and _arena.is_active(), "no se volvio a la sala local")
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "la sala local no esta en LOBBY")
	metrics["room_text"] = _title()
	if reason_text.is_empty():
		_expect(
			_room.get_text(1, ArenaRoom.TEXT_TITLE) == ArenaLobby.TEXT_ONLINE,
			"la sala da un motivo sin haberlo: '%s'" % _room.get_text(1, ArenaRoom.TEXT_TITLE),
		)
	else:
		_expect(
			_title() == reason_text,
			"la sala local dice '%s' (se esperaba '%s')" % [_title(), reason_text],
		)
		_expect(
			_room.get_text(1, ArenaRoom.TEXT_TITLE) == reason_text,
			"la sala online no dice por que",
		)
	_expect(
		_room.get_text(0, ArenaRoom.TEXT_LABEL) == ArenaLobby.TEXT_ROOM,
		"la sala no vuelve a ser la local",
	)
	await _wait_until(
		_own_players_are.bind(1),
		WAIT_TICKS,
		"que el teclado entre solo en la sala local",
	)
	await _wait_until(_everyone_spawned, WAIT_TICKS, "caer en la sala local")
	metrics["local_registry"] = PlayerRegistry.describe()
	_expect(
		PlayerRegistry.get_player_count() == 1,
		"en la sala local hay %d jugadores" % PlayerRegistry.get_player_count(),
	)
	_expect(
		_router.find_device(InputRouter.DeviceKind.KB1) != InputRouter.NO_INDEX,
		"el teclado no quedo enlazado",
	)


## Unos segundos moviendo al jugador de teclado de este proceso: corre, para, vuelve y salta.
func _trace_run(direction: int) -> void:
	for index: int in TRACE_TICKS:
		match index:
			0:
				_hold_move(direction)
			90:
				_hold_move(0)
			150:
				_hold_move(-direction)
			240:
				_hold_move(0)
			300:
				DebugInput.simulate_key(KEY_SPACE, true)
			306:
				DebugInput.simulate_key(KEY_SPACE, false)
			330:
				_hold_move(direction)
			400:
				_hold_move(0)
		await stepped
	_hold_move(0)


## Lleva al jugador de teclado de este proceso hasta `x` andando, y espera a que se pare.
func _walk_to(player_id: int, x: float, tolerance: float = 45.0) -> void:
	for attempt: int in 6:
		var offset: float = x - _spawner.get_player_center(player_id).x
		if absf(offset) <= tolerance:
			break
		_hold_move(1 if offset > 0.0 else -1)
		var waited: int = 0
		while absf(x - _spawner.get_player_center(player_id).x) > tolerance * 0.8:
			await stepped
			waited += 1
			if waited > WAIT_TICKS or _spawner.get_stickman(player_id) == null:
				_hold_move(0)
				await _abort("el jugador %d no llega a x = %.0f" % [player_id, x])
		_hold_move(0)
		await _wait_until(
			_is_standing.bind(player_id),
			WAIT_TICKS,
			"que el jugador %d se pare" % player_id,
		)
		await _wait(20)


## Coloca al atacante (de este proceso) a tiro de la victima.
func _approach(attacker_id: int, victim_id: int) -> void:
	for attempt: int in 8:
		var offset: float = _spawner.get_player_center(victim_id).x - _spawner \
				.get_player_center(attacker_id) \
				.x
		if absf(offset) >= 18.0 and absf(offset) <= 56.0:
			return
		if absf(offset) < 18.0:
			_hold_move(-1 if offset > 0.0 else 1)
			await _wait(20)
		else:
			_hold_move(1 if offset > 0.0 else -1)
			var waited: int = 0
			while absf(
				_spawner.get_player_center(victim_id).x - _spawner.get_player_center(attacker_id).x
			) > 52.0:
				await stepped
				waited += 1
				if waited > WAIT_TICKS:
					break
		_hold_move(0)
		await _wait_until(_is_standing.bind(attacker_id), WAIT_TICKS, "que el atacante se pare")
		await _wait(15)


## Un jab del jugador de teclado de este proceso (clic izquierdo), entero.
func _punch() -> void:
	var viewport: Viewport = get_viewport()
	var at: Vector2 = viewport.get_visible_rect().get_center()
	DebugInput.simulate_mouse_button(viewport, at, MOUSE_BUTTON_LEFT, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_mouse_button(viewport, at, MOUSE_BUTTON_LEFT, false)
	await _wait(60)


## Lleva de golpe al jugador `player_id` (de este proceso) a `x`, sin cambiar su altura.
func _teleport_to(player_id: int, x: float) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	stickman.teleport(Vector2(x - stickman.get_center().x, 0.0))


func _expect_everyone_at_zero(moment: String) -> void:
	_expect(
		_spawner.get_spawned_ids() == PlayerRegistry.get_player_ids(),
		"%s no estan todos: %s" % [moment, _spawner.describe()],
	)
	for player_id: int in PlayerRegistry.get_player_ids():
		_expect(
			MatchState.get_percent_tenths(player_id) == 0,
			"%s el jugador %d tiene %.1f %%"
			% [moment, player_id, MatchState.get_percent(player_id)],
		)


## Cada jugador lo simula su dueno (un Stickman) y los demas lo ven como titere.
func _expect_ownership() -> void:
	for player_id: int in PlayerRegistry.get_player_ids():
		var node: Node2D = _spawner.get_player_node(player_id)
		var simulated: bool = node is Stickman
		_expect(
			node != null and simulated == PlayerRegistry.is_local(player_id),
			"el jugador %d es %s y %s de este proceso"
			% [
				player_id,
				"simulado" if simulated else "titere",
				"es" if PlayerRegistry.is_local(player_id) else "no es",
			],
		)

# --- Dispositivos simulados ---


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _hold_move(direction: int) -> void:
	DebugInput.simulate_key(KEY_A, direction < 0)
	DebugInput.simulate_key(KEY_D, direction > 0)

# --- Archivo compartido y trazas ---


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


## Trazas para comparar entre procesos (el formato de net_sync): {"role", "owned", "puppets"}.
func _write_traces() -> void:
	var out_path: String = CmdArgs.get_string("out")
	if out_path.is_empty():
		return
	var path: String = out_path.trim_suffix(".json") + ".trace.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_problems.append("no se pudo escribir %s" % path)
		return
	file.store_string(JSON.stringify({ "role": _role, "owned": _owned, "puppets": _shown }))
	file.close()


func _make_row(time_ms: float, pose: PackedFloat32Array) -> Array:
	var row: Array = [snappedf(time_ms, 0.01), _wall_ms()]
	for id: int in Segment.COUNT:
		row.append(snappedf(pose[id * 3], 0.01))
		row.append(snappedf(pose[id * 3 + 1], 0.01))
	return row


func _wall_ms() -> float:
	return snappedf(fmod(Time.get_unix_time_from_system() * 1000.0, WALL_WRAP_MS), 0.1)

# --- Consultas y condiciones ---


func _title() -> String:
	return _room.get_text(0, ArenaRoom.TEXT_TITLE)


## player_id del jugador de teclado de este proceso, o NO_PLAYER.
func _own_id() -> int:
	var local_index: int = _router.find_device(InputRouter.DeviceKind.KB1)
	if local_index == InputRouter.NO_INDEX:
		return PlayerRegistry.NO_PLAYER
	return PlayerRegistry.find_player(NetManager.get_local_peer_id(), local_index)


func _attacker_is_mine() -> bool:
	return (_attacker >= _local_players) == (_role == "client")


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


func _is_near_x(player_id: int, x: float, tolerance: float) -> bool:
	return (
		_spawner.get_player_node(player_id) != null
		and absf(_spawner.get_player_center(player_id).x - x) <= tolerance
	)


func _color_differs(player_id: int, color_id: int) -> bool:
	return (
		PlayerRegistry.is_joined(player_id) and PlayerRegistry.get_color_id(player_id) != color_id
	)


func _level_choice_is(choice: int) -> bool:
	return _main.get_lobby_options().level_choice == choice


func _percent_at_least(player_id: int, percent: float) -> bool:
	return MatchState.get_percent(player_id) >= percent - 0.01


func _ko_count_is(count: int) -> bool:
	return _arena.ko_count == count


func _session_has_ended() -> bool:
	return _ended


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Senales ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	_phase_log.append(MatchState.describe())
	if phase == MatchState.Phase.LOADING:
		_level_log.append(str(MatchState.level_id))


func _on_session_ended(reason: StringName) -> void:
	_ended = true
	_end_reason = String(reason)
	if not _leaving and not _end_expected:
		_problems.append("la sesion termino cuando no tocaba: %s" % reason)
		_close()


## Dos jugadores nunca tienen el mismo color, en ningun momento.
func _on_registry_changed() -> void:
	var seen: Dictionary[int, bool] = { }
	for player_id: int in PlayerRegistry.get_player_ids():
		var color_id: int = PlayerRegistry.get_color_id(player_id)
		if seen.has(color_id):
			_problems.append(
				"dos jugadores con el color %d: %s" % [color_id, PlayerRegistry.describe_colors()]
			)
		seen[color_id] = true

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
				"tiempo agotado esperando %s: fase %s, modo %d, registro '%s', colores '%s', nodos '%s', %% '%s', enlaces '%s', aviso '%s'"
				% [
					what,
					MatchState.describe(),
					NetManager.mode,
					PlayerRegistry.describe(),
					PlayerRegistry.describe_colors(),
					_spawner.describe(),
					MatchState.describe_percents(),
					_router.describe(),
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
	for key: Key in [KEY_A, KEY_D, KEY_SPACE, KEY_ENTER, KEY_TAB, KEY_ESCAPE, KEY_DOWN, KEY_F7]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_DEVICE)
	var viewport: Viewport = get_viewport()
	DebugInput.release_mouse(viewport, viewport.get_visible_rect().get_center())
	metrics["final_phase_log"] = " > ".join(_phase_log)
	metrics["problems"] = _problems.size()
	NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
