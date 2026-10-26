extends Scenario
## La puerta y la sala online del vestibulo jugable, en este PC, con teclas simuladas que entran
## por Input. Dos jugadores (KB1 y KB2) entran en la sala local y:
##   - la puerta no se abre para un cuerpo lanzado contra ella ni para quien "empuja" aturdido;
##   - andando contra ella se abre y se pasa en menos de 1 s; la camara encuadra las dos salas
##     mientras hay jugadores de este PC en las dos y solo la online cuando estan los dos alli; la
##     puerta se cierra sola cuando no queda nadie cerca;
##   - PASSES pasadas de un lado a otro (la mitad saltando en el hueco), quedarse parado en el
##     hueco y salir lanzado contra la puerta cerrada desde los dos lados: la separacion de
##     articulaciones no pasa de MAX_SEPARATION, la puerta nunca se cierra con alguien en el hueco y
##     nadie la atraviesa cerrada;
##   - la caja CREAR PARTIDA no se cierra al cruzarla corriendo ni al pararse dentro menos del
##     tiempo de espera; quieto dentro se cierra a los DWELL_TICKS con el jugador dentro y sin
##     entrada; saltar la abre y no se crea nada;
##   - la caja UNIRSE POR IP (a golpes) abre el recuadro: se escribe la direccion y el puerto con
##     teclas, un puerto que no vale se rechaza y Esc lo cierra sin unirse;
##   - quieto dentro de CREAR PARTIDA hasta el final, este proceso hostea (solo en este PC) en
##     menos de 0.5 s, con los mismos jugadores, y los rotulos lo dicen; despues la caja y la de
##     unirse se niegan ("ya estas en una partida");
##   - "Cerrar la partida" en el menu vuelve a la sala local y los dos dispositivos entran solos.
## Las semillas cambian en que pasadas se salta. Semillas 101 a 104: capturas (la sala online; el
## recuadro de unirse; la sala con la partida creada y un jugador de otro PC; la puerta abriendose).
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const KEY_TICKS: int = 6
const GAP_TICKS: int = 8
const REACT_TICKS: int = 30
const KB1: String = "KB1"
const KB2: String = "KB2"
const PASSES: int = 8
const MAX_SEPARATION: float = 6.0
const MAX_PASS_TICKS: int = 120
const MAX_HOST_TICKS: int = 60
const STAND_SPEED: float = 40.0
const STAND_HEAD_ABOVE: float = 40.0
const SIDE_GAP: float = 220.0
const FLING_TICKS: int = 300
const REMOTE_PEER: int = 77

var _main: Main = null
var _arena: ArenaLobby = null
var _room: ArenaRoom = null
var _door: LobbyDoor = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _join: DeviceJoin = null
var _camera: CameraRig = null
var _tick: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _peak_separation: float = 0.0
var _closed_on_someone: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 16000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_rng.seed = seed_value
	_main.arena_enabled = true
	_main.start_from_args()
	_arena = _main.get_arena()
	if _arena == null:
		finish(false, "con el vestibulo encendido, Main no crea ArenaLobby")
		return
	_room = _arena.get_room()
	_door = _room.get_door()
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_join = _main.get_device_join()
	_camera = _main.get_node("CameraRig") as CameraRig
	# Un puerto distinto por corrida: varias pueden ir a la vez en esta maquina.
	_arena.host_port = 22000 + (seed_value * 37 + OS.get_process_id()) % 4000
	_door.closed.connect(_on_door_closed)
	match seed_value:
		101:
			_run_shot_room()
		102:
			_run_shot_overlay()
		103:
			_run_shot_hosting()
		104:
			_run_shot_door()
		_:
			_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	_watch()
	stepped.emit()


## En cada tick: la peor separacion de articulaciones de cualquiera.
func _watch() -> void:
	if _spawner == null:
		return
	for player_id: int in _spawner.get_spawned_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman != null:
			_peak_separation = maxf(_peak_separation, stickman.get_max_joint_separation())

# --- Guion ---


func _run() -> void:
	await _boot()
	await _check_flung()
	await _check_push_through()
	await _check_passes()
	await _check_doorway_stay()
	await _check_pushed_against()
	await _check_box_rules()
	await _check_join_overlay()
	await _check_host_box()
	await _check_close_session()
	metrics["closed_on_someone"] = _closed_on_someone
	_expect(
		_closed_on_someone == 0,
		"la puerta se cerro %d veces con alguien en el hueco" % _closed_on_someone,
	)
	_expect(_arena.rescues == 0, "el host tuvo que devolver a alguien a la sala")
	_close()


func _boot() -> void:
	await _wait(REACT_TICKS)
	_expect(_arena.is_active(), "al abrir no esta la sala")
	_expect(not _door.is_open(), "la puerta empieza abierta")
	_expect(
		_arena.host_bind_ip == ArenaLobby.LOCAL_ONLY_IP,
		"las pruebas escucharian fuera de este PC",
	)
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "que entre KB1")
	await _tap_key(KEY_ENTER)
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "que entre KB2")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caigan")
	await _wait(240)
	await _wait_settled()
	_expect(
		_camera.get_view_rect().encloses(_room.get_room_rect(0)),
		"la camara no encuadra la sala local",
	)
	_expect(
		not _camera.get_view_rect().encloses(_room.get_room_rect(1)),
		"con todos en la sala local se ven las dos",
	)
	_expect(
		_room.get_text(0, ArenaRoom.TEXT_SIGN) == ArenaLobby.TEXT_SIGN_ONLINE,
		"falta el rotulo de la puerta",
	)
	_expect(
		_room.get_text(1, ArenaRoom.TEXT_SIGN) == ArenaLobby.TEXT_SIGN_LOCAL,
		"falta el rotulo de vuelta",
	)
	_expect(
		_room.get_text(1, ArenaRoom.TEXT_TITLE) == ArenaLobby.TEXT_ONLINE,
		"la sala online no dice que es",
	)


## Un cuerpo lanzado contra la puerta no la abre; tampoco quien mantiene el mando hacia ella
## mientras esta aturdido.
func _check_flung() -> void:
	var door: Rect2 = _door.get_rect()
	var reached: Array[float] = []
	for launch: Vector2 in [Vector2(300.0, -80.0), Vector2(700.0, -120.0)]:
		await _walk_to(KB1, 0, door.position.x - 110.0, 30.0)
		var stickman: Stickman = _spawner.get_stickman(0)
		stickman.apply_knockback(launch, 0.4, stickman.get_center())
		var nearest: float = INF
		for index: int in FLING_TICKS:
			await stepped
			nearest = minf(nearest, door.position.x - _spawner.get_player_center(0).x)
			if _door.is_open():
				await _abort(
					"la puerta se abrio para un cuerpo lanzado a %.0f px/s" % launch.length()
				)
		reached.append(snappedf(nearest, 0.1))
		_expect(
			nearest < LobbyDoor.PUSH_REACH,
			"el cuerpo lanzado no llego a la puerta: %.0f px" % nearest,
		)
		await _wait_settled()
	metrics["flung_nearest_px"] = reached
	# Aturdido y con el mando hacia la puerta: tampoco.
	await _walk_to(KB1, 0, door.position.x - 70.0, 25.0)
	var pusher: Stickman = _spawner.get_stickman(0)
	pusher.apply_knockback(Vector2(160.0, -40.0), 1.0, pusher.get_center())
	_hold_move(KB1, 1)
	for index: int in 100:
		await stepped
		if _door.is_open():
			await _abort("la puerta se abrio para alguien aturdido")
	_hold_move(KB1, 0)
	_expect(_door.opens == 0, "la puerta se abrio %d veces sin que nadie la empujara" % _door.opens)
	await _wait(60)
	await _wait_settled()


## Andando contra la puerta: se abre y se pasa. La camara sigue a los jugadores de este PC.
func _check_push_through() -> void:
	var door: Rect2 = _door.get_rect()
	await _walk_to(KB1, 0, door.position.x - 200.0, 30.0)
	var contact_tick: int = -1
	var closest: float = INF
	_hold_move(KB1, 1)
	var waited: int = 0
	while _spawner.get_player_center(0).x < door.end.x + 20.0:
		await stepped
		waited += 1
		var center: Vector2 = _spawner.get_player_center(0)
		if contact_tick < 0 and _door.is_pushing(center, 1.0):
			contact_tick = _tick
		if not _door.is_open():
			closest = minf(closest, door.position.x - center.x)
		if waited > WAIT_TICKS:
			_hold_move(KB1, 0)
			await _abort("KB1 no consigue pasar por la puerta")
	var pass_ticks: int = _tick - contact_tick
	metrics["push_through_ticks"] = pass_ticks
	metrics["push_closest_to_closed_door_px"] = snappedf(closest, 0.1)
	_expect(
		contact_tick >= 0 and pass_ticks <= MAX_PASS_TICKS,
		"pasar la puerta tarda %d ticks" % pass_ticks,
	)
	_expect(_door.opens == 1, "la puerta se abrio %d veces" % _door.opens)
	# Sigue un poco mas (sin llegar a la primera caja): hay un jugador de este PC en cada sala.
	while _spawner.get_player_center(0).x < door.end.x + 260.0:
		await stepped
	_hold_move(KB1, 0)
	await _wait_until(_view_shows.bind(true, true), 200, "que la camara encuadre las dos salas")
	_expect(
		_room.get_room_at(_spawner.get_player_center(0)) == ArenaRoom.ROOM_ONLINE,
		"KB1 no esta en la sala online",
	)
	# La puerta se cierra sola cuando no queda nadie cerca.
	await _wait_until(_door_is.bind(false), LobbyDoor.CLOSE_TICKS + 60, "que la puerta se cierre")
	# El otro jugador pasa tambien: la camara se queda con la sala online.
	_hold_move(KB2, 1)
	await _wait_until(_is_past.bind(1, door.end.x + 300.0, 1), WAIT_TICKS, "que pase KB2")
	_hold_move(KB2, 0)
	await _wait_until(
		_view_shows.bind(false, true),
		240,
		"que la camara encuadre solo la sala online",
	)
	_expect(_door.opens == 2, "la puerta se abrio %d veces para dos pasadas" % _door.opens)
	await _wait_settled()


## Pasadas de un lado a otro, la mitad saltando en el hueco.
func _check_passes() -> void:
	var door: Rect2 = _door.get_rect()
	var middle: float = door.get_center().x
	var before: float = _peak_separation
	var times: Array[int] = []
	var jumped: int = 0
	for index: int in PASSES:
		var direction: int = -1 if _spawner.get_player_center(0).x > middle else 1
		var goal: float = middle + direction * (door.size.x * 0.5 + SIDE_GAP)
		var jump: bool = _rng.randf() < 0.5
		var started: int = _tick
		var has_jumped: bool = false
		_hold_move(KB1, direction)
		while (goal - _spawner.get_player_center(0).x) * direction > 0.0:
			await stepped
			var center: Vector2 = _spawner.get_player_center(0)
			if jump and not has_jumped and absf(center.x - middle) < door.size.x * 0.5 + 20.0:
				has_jumped = true
				jumped += 1
				DebugInput.simulate_key(KEY_SPACE, true)
			if not _room.get_bounds().has_point(center):
				await _abort("KB1 se sale de las salas al pasar la puerta: %s" % center)
			if _tick - started > WAIT_TICKS:
				_hold_move(KB1, 0)
				await _abort("la pasada %d no termina" % (index + 1))
		DebugInput.simulate_key(KEY_SPACE, false)
		_hold_move(KB1, 0)
		times.append(_tick - started)
		await _wait_settled(15)
	metrics["pass_ticks"] = times
	metrics["passes_with_jump"] = jumped
	metrics["passes_peak_separation_px"] = snappedf(_peak_separation, 0.01)
	_expect(
		_peak_separation <= MAX_SEPARATION,
		"separacion de %.2f px al pasar la puerta (max %.1f; antes %.2f)"
		% [_peak_separation, MAX_SEPARATION, before],
	)


## Parado en mitad del hueco: la puerta no se cierra encima. Al salir, se cierra.
func _check_doorway_stay() -> void:
	var door: Rect2 = _door.get_rect()
	var middle: float = door.get_center().x
	var direction: int = -1 if _spawner.get_player_center(0).x > middle else 1
	_hold_move(KB1, direction)
	await _wait_until(
		_is_past.bind(0, middle - direction * 30.0, direction),
		WAIT_TICKS,
		"llegar al hueco",
	)
	_hold_move(KB1, 0)
	await _wait(40)
	var center: Vector2 = _spawner.get_player_center(0)
	metrics["doorway_stay_x_from_middle"] = snappedf(center.x - middle, 0.1)
	_expect(_door.is_near(center), "KB1 no se quedo en el hueco: %s" % center)
	for index: int in 3 * LobbyDoor.CLOSE_TICKS:
		await stepped
		if not _door.is_open():
			await _abort("la puerta se cerro con alguien en el hueco")
	_expect(
		_peak_separation <= MAX_SEPARATION,
		"separacion de %.2f px parado en el hueco" % _peak_separation,
	)
	# Sale hacia la sala local: se cierra.
	_hold_move(KB1, -1)
	await _wait_until(
		_is_past.bind(0, door.position.x - SIDE_GAP, -1),
		WAIT_TICKS,
		"salir del hueco",
	)
	_hold_move(KB1, 0)
	await _wait_until(_door_is.bind(false), LobbyDoor.CLOSE_TICKS + 60, "que la puerta se cierre")
	await _wait_settled()


## Lanzado contra la puerta cerrada, desde los dos lados: ni la abre, ni la cruza, ni se rompe.
func _check_pushed_against() -> void:
	var door: Rect2 = _door.get_rect()
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	# El lanzamiento mas fuerte que puede dar un golpe en la sala: un golpe fuerte al tope.
	var punch: Vector2 = Knockback \
			.resolve(strong.compute_knockback(ArenaLobby.ELIMINATION_PERCENT + strong.damage), strong.angle_degrees, 1, SpawnManager
	.CONFIG
	.max_launch_speed, gravity) \
			.velocity
	metrics["lobby_strongest_launch"] = snappedf(punch.length(), 1.0)
	var opens_before: int = _door.opens
	var peaks: Dictionary[String, float] = { }
	for side: int in [1, -1]:
		for speed: float in [punch.length(), 900.0, 1400.0]:
			var face: float = door.position.x if side > 0 else door.end.x
			await _walk_to(KB1, 0, face - side * 130.0, 30.0)
			await _wait_settled()
			var before: float = _peak_separation
			_peak_separation = 0.0
			var stickman: Stickman = _spawner.get_stickman(0)
			stickman.apply_knockback(Vector2(side * speed, -60.0), 0.5, stickman.get_center())
			for index: int in 240:
				await stepped
				var past: float = (_spawner.get_player_center(0).x - face) * side
				if past > 2.0 or _door.is_open():
					await _abort("un cuerpo lanzado a %.0f px/s cruzo o abrio la puerta" % speed)
			peaks["%s_%d" % ["izq" if side > 0 else "der", roundi(speed)]] = snappedf(
				_peak_separation,
				0.01,
			)
			_expect(
				_peak_separation <= MAX_SEPARATION,
				"separacion de %.2f px lanzado a %.0f px/s contra la puerta"
				% [_peak_separation, speed],
			)
			_peak_separation = maxf(_peak_separation, before)
			await _wait_settled()
		if side > 0:
			# Al otro lado, andando por la puerta.
			_hold_move(KB1, 1)
			await _wait_until(
				_is_past.bind(0, door.end.x + SIDE_GAP, 1),
				WAIT_TICKS,
				"pasar a la sala online",
			)
			_hold_move(KB1, 0)
			opens_before += 1
			await _wait_until(
				_door_is.bind(false),
				LobbyDoor.CLOSE_TICKS + 60,
				"que la puerta se cierre",
			)
	metrics["pushed_peak_separation_px"] = peaks
	_expect(_door.opens == opens_before, "la puerta se abrio sola al lanzar cuerpos contra ella")


## La caja de meterse: ni corriendo ni de paso; quieto dentro, se cierra; saltar la abre.
func _check_box_rules() -> void:
	var box: LobbyBox = _room.get_box(ArenaLobby.BOX_HOST)
	var inner: Rect2 = box.get_inner_rect()
	# Cruzarla corriendo, ida y vuelta.
	await _walk_to(KB1, 0, inner.position.x - 250.0, 30.0)
	_hold_move(KB1, 1)
	await _wait_until(_is_past.bind(0, inner.end.x + 150.0, 1), WAIT_TICKS, "cruzar la caja")
	_hold_move(KB1, -1)
	await _wait_until(
		_is_past.bind(0, inner.position.x - 150.0, -1),
		WAIT_TICKS,
		"cruzarla de vuelta",
	)
	_hold_move(KB1, 0)
	_expect(box.closes == 0 and not box.is_closed(), "la caja se cerro al cruzarla corriendo")
	await _wait_settled()
	# Pararse dentro la mitad del tiempo y seguir.
	_hold_move(KB1, 1)
	await _wait_until(
		_is_past.bind(0, inner.get_center().x - 30.0, 1),
		WAIT_TICKS,
		"entrar en la caja",
	)
	_hold_move(KB1, 0)
	await _wait(ArenaLobby.DWELL_TICKS - 24)
	_hold_move(KB1, 1)
	await _wait_until(_is_past.bind(0, inner.end.x + 150.0, 1), WAIT_TICKS, "salir de la caja")
	_hold_move(KB1, 0)
	_expect(box.closes == 0, "la caja se cerro con una parada corta")
	await _wait_settled()
	# Quieto dentro: se cierra a los DWELL_TICKS.
	var dwell: int = await _enter_box(box)
	metrics["box_dwell_ticks"] = dwell
	_expect(
		dwell >= ArenaLobby.DWELL_TICKS and dwell <= ArenaLobby.DWELL_TICKS + 12,
		"la caja se cerro a los %d ticks de estar quieto dentro" % dwell,
	)
	_expect(_arena.get_box_occupant(ArenaLobby.BOX_HOST) == 0, "la caja no dice quien esta dentro")
	# Dentro no hay entrada: mantener "correr" no lo mueve.
	var held_at: Vector2 = _spawner.get_player_center(0)
	_hold_move(KB1, 1)
	await _wait(12)
	_hold_move(KB1, 0)
	var moved: float = _spawner.get_player_center(0).distance_to(held_at)
	metrics["box_held_move_px"] = snappedf(moved, 0.1)
	_expect(moved <= 10.0, "dentro de la caja cerrada el jugador se mueve %.0f px" % moved)
	# Saltar la abre, y no se crea ninguna partida.
	DebugInput.simulate_key(KEY_SPACE, true)
	await _wait(3)
	DebugInput.simulate_key(KEY_SPACE, false)
	await _wait(3)
	_expect(not box.is_closed(), "saltar no abre la caja")
	_expect(
		_arena.get_box_occupant(ArenaLobby.BOX_HOST) == PlayerRegistry.NO_PLAYER,
		"la caja abierta sigue ocupada",
	)
	await _wait(2 * ArenaLobby.HOST_DELAY_TICKS)
	_expect(NetManager.mode == NetManager.Mode.OFFLINE, "tras cancelar se creo una partida")
	_expect(_title(1) == ArenaLobby.TEXT_ONLINE, "tras cancelar el rotulo es '%s'" % _title(1))
	# Y el jugador vuelve a moverse.
	var start: float = _spawner.get_player_center(0).x
	_hold_move(KB1, -1)
	await _wait(60)
	_hold_move(KB1, 0)
	_expect(
		start - _spawner.get_player_center(0).x > 100.0,
		"al salir de la caja el jugador no se mueve",
	)
	await _wait_settled()


## La caja UNIRSE POR IP abre el recuadro; se escribe con teclas; Esc lo cierra sin unirse.
func _check_join_overlay() -> void:
	var crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_JOIN_IP)
	var overlay: JoinOverlay = _arena.get_join_overlay()
	await _walk_to(KB2, 1, crate.get_rect().get_center().x)
	await _punch_kb2()
	_expect(overlay.is_open(), "golpear la caja no abre el recuadro de unirse")
	_expect(crate.hits == 1, "el golpe a la caja de unirse conto %d veces" % crate.hits)
	_expect(_arena.has_open_menu() and _router.suspended, "con el recuadro abierto hay entrada")
	_expect(not _join.join_enabled, "con el recuadro abierto se puede entrar en la sala")
	_expect(overlay.get_focused_name() == "Address", "el cursor no empieza en la direccion")
	_expect(
		overlay.get_address() == ArenaLobby.LOCAL_ONLY_IP,
		"la direccion por defecto es '%s'" % overlay.get_address(),
	)
	_expect(
		overlay.get_port() == _arena.host_port,
		"el puerto por defecto es %d" % overlay.get_port(),
	)
	DebugInput.simulate_text("10.0.0.7")
	await _wait(GAP_TICKS)
	_expect(
		overlay.get_address() == "10.0.0.7",
		"al escribir, la direccion queda '%s'" % overlay.get_address(),
	)
	await _tap_key(KEY_TAB)
	_expect(
		overlay.get_focused_name() == "Port",
		"Tab no pasa al puerto: '%s'" % overlay.get_focused_name(),
	)
	DebugInput.simulate_text("24999")
	await _wait(GAP_TICKS)
	_expect(overlay.get_port() == 24999, "al escribir, el puerto queda %d" % overlay.get_port())
	# Un puerto que no es un numero: no se acepta y el recuadro sigue abierto.
	overlay.focus_port()
	DebugInput.simulate_text("abc")
	await _tap_key(KEY_ENTER)
	_expect(overlay.is_open(), "un puerto que no vale cerro el recuadro")
	_expect(overlay.get_note() == JoinOverlay.TEXT_BAD_PORT, "no se dice que el puerto no vale")
	_expect(NetManager.mode == NetManager.Mode.OFFLINE, "un puerto que no vale empezo a conectar")
	await _tap_key(KEY_ESCAPE)
	_expect(not overlay.is_open(), "Esc no cierra el recuadro")
	_expect(
		not _router.suspended and _join.join_enabled,
		"al cerrar el recuadro no vuelve la entrada",
	)
	_expect(NetManager.mode == NetManager.Mode.OFFLINE, "cancelar empezo a conectar")
	_expect(
		PlayerRegistry.get_player_count() == 2,
		"escribir en el recuadro metio o saco a alguien",
	)
	await _wait_settled()


## Quieto dentro de CREAR PARTIDA: este proceso hostea, con los mismos jugadores.
func _check_host_box() -> void:
	var box: LobbyBox = _room.get_box(ArenaLobby.BOX_HOST)
	var registry: String = PlayerRegistry.describe()
	var nodes: String = _spawner.describe()
	await _wait(ArenaLobby.BOX_COOLDOWN_TICKS)
	await _enter_box(box)
	var closed_at: int = _tick
	await _wait_until(
		_is_mode.bind(NetManager.Mode.HOSTING),
		MAX_HOST_TICKS,
		"que se cree la partida",
	)
	metrics["host_ticks_after_close"] = _tick - closed_at
	await _wait(GAP_TICKS)
	_expect(not box.is_closed(), "con la partida creada la caja no suelta al jugador")
	_expect(PlayerRegistry.describe() == registry, "al crear la partida cambio el registro")
	_expect(
		_spawner.describe() == nodes,
		"al crear la partida los jugadores reaparecieron: %s" % _spawner.describe(),
	)
	_expect(
		_title(1) == ArenaLobby.TEXT_HOSTING,
		"con la partida creada el rotulo es '%s'" % _title(1),
	)
	var how: String = _room.get_text(1, ArenaRoom.TEXT_SUBTITLE)
	metrics["hosting_text"] = how
	_expect(how.contains(str(_arena.host_port)), "el rotulo no dice el puerto: '%s'" % how)
	_expect(
		how.contains(ArenaLobby.LOCAL_ONLY_IP),
		"el rotulo no dice que es solo este PC: '%s'" % how,
	)
	_expect(
		_room.get_text(0, ArenaRoom.TEXT_LABEL) == ArenaLobby.TEXT_ROOM_HOSTING,
		"la sala no dice que es tu partida",
	)
	_expect(
		MatchState.phase == MatchState.Phase.LOBBY and _arena.is_active(),
		"al crear la partida se dejo la sala",
	)
	# El jugador sale de la caja por su pie.
	_hold_move(KB1, -1)
	await _wait(80)
	_hold_move(KB1, 0)
	_expect(not box.contains(_spawner.get_player_center(0)), "el jugador no puede salir de la caja")
	await _wait_settled()
	# Otra vez dentro: la caja se niega y no pasa nada.
	await _wait(ArenaLobby.BOX_COOLDOWN_TICKS)
	_hold_move(KB1, 1)
	await _wait_until(
		_is_past.bind(0, box.get_inner_rect().get_center().x - 30.0, 1),
		WAIT_TICKS,
		"entrar otra vez",
	)
	_hold_move(KB1, 0)
	await _wait(ArenaLobby.DWELL_TICKS + 40)
	_expect(box.refusals == 1 and not box.is_closed(), "con la partida creada la caja no se niega")
	metrics["box_refusal_text"] = box.get_shown_text()
	_expect(
		NetManager.mode == NetManager.Mode.HOSTING,
		"entrar otra vez en la caja cerro la partida",
	)
	# La caja de unirse por IP, tambien.
	var crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_JOIN_IP)
	await _punch_kb2()
	_expect(
		crate.refusals == 1 and not _arena.get_join_overlay().is_open(),
		"hosteando se puede abrir el recuadro de unirse",
	)


## "Cerrar la partida" en el menu: vuelta a la sala local, y los dispositivos entran solos.
func _check_close_session() -> void:
	var menu: LobbyMenu = _arena.get_menu()
	await _tap_key(KEY_ESCAPE)
	_expect(
		" | ".join(menu.get_entry_texts())
		== "Seguir | Opciones | Creditos | Salir de la sala | Cerrar la partida | Salir del juego",
		"entradas del menu hosteando: %s" % " | ".join(menu.get_entry_texts()),
	)
	for index: int in 4:
		await _tap_key(KEY_DOWN)
	_expect(
		menu.get_focused_text() == LobbyMenu.TEXT_CLOSE_SESSION,
		"no se llega a Cerrar la partida",
	)
	await _tap_key(KEY_ENTER)
	_expect(menu.get_view_name() == "CONFIRM", "cerrar la partida no pide confirmar")
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_ENTER)
	await _wait_until(
		_is_mode.bind(NetManager.Mode.OFFLINE),
		REACT_TICKS,
		"que se cierre la partida",
	)
	_expect(not menu.is_open(), "tras cerrar la partida el menu sigue abierto")
	await _wait_until(_players_are.bind(2), 60, "que los dos dispositivos vuelvan a entrar")
	await _wait_until(_everyone_spawned, 60, "que caigan otra vez en la sala local")
	_expect(_arena.is_active() and _main.is_in_session(), "tras cerrar la partida no hay sala")
	_expect(
		_router.describe() == "0:KB1 1:KB2 2:- 3:-",
		"enlaces tras cerrar: %s" % _router.describe(),
	)
	_expect(_title(1) == ArenaLobby.TEXT_ONLINE, "tras cerrar el rotulo online es '%s'" % _title(1))
	_expect(
		_room.get_text(0, ArenaRoom.TEXT_LABEL) == ArenaLobby.TEXT_ROOM,
		"la sala no vuelve a ser la local",
	)
	_expect(
		_room.get_room_at(_spawner.get_player_center(0)) == ArenaRoom.ROOM_LOCAL,
		"no se cae en la sala local",
	)
	await _wait(120)
	_expect(_view_shows(true, false), "la camara no vuelve a la sala local")

# --- Capturas ---


func _run_shot_room() -> void:
	await _join_kb2_and_cross()
	await _walk_to(KB2, 0, _room.get_room_rect(1).get_center().x - 520.0, 40.0)
	await _wait(120)
	_close()


func _run_shot_overlay() -> void:
	await _join_kb2_and_cross()
	var crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_JOIN_IP)
	await _walk_to(KB2, 0, crate.get_rect().get_center().x)
	await _punch_kb2()
	await _wait(60)
	_expect(_arena.get_join_overlay().is_open(), "no se abrio el recuadro")
	_close()


func _run_shot_hosting() -> void:
	await _join_kb2_and_cross()
	var box: LobbyBox = _room.get_box(ArenaLobby.BOX_HOST)
	_hold_move(KB2, 1)
	await _wait_until(
		_is_past.bind(0, box.get_inner_rect().get_center().x - 30.0, 1),
		WAIT_TICKS,
		"entrar en la caja",
	)
	_hold_move(KB2, 0)
	await _wait_until(
		_is_mode.bind(NetManager.Mode.HOSTING),
		4 * MAX_HOST_TICKS,
		"que se cree la partida",
	)
	_join.join_enabled = false
	# Un jugador de otro PC (nadie lo mueve: se queda donde aparece, de pie).
	var guest: int = PlayerRegistry.host_add_player(REMOTE_PEER, 0, 2)
	await _wait(GAP_TICKS)
	var center: float = _room.get_room_rect(1).get_center().x
	_spawner.host_spawn_player(guest, Vector2(center - 200.0, -56.0))
	await _walk_to(KB2, 0, center + 40.0, 40.0)
	await _wait(60)
	_close()


## La puerta, recien empujada: el jugador en el hueco y la losa subiendo.
func _run_shot_door() -> void:
	await _wait(REACT_TICKS)
	await _tap_key(KEY_ENTER)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "que entre KB2")
	_join.join_enabled = false
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caiga")
	await _wait(240)
	_hold_move(KB2, 1)
	await _wait_until(_door_is.bind(true), WAIT_TICKS, "que se abra la puerta")
	await _wait(7)
	_hold_move(KB2, 0)
	_close()


## Para las capturas: solo el teclado 2 (con ventana, el raton y el teclado 1 pueden ser de verdad),
## que entra y pasa a la sala online.
func _join_kb2_and_cross() -> void:
	await _wait(REACT_TICKS)
	await _tap_key(KEY_ENTER)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "que entre KB2")
	_join.join_enabled = false
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caiga")
	await _wait(240)
	_hold_move(KB2, 1)
	await _wait_until(
		_is_past.bind(0, _door.get_rect().end.x + 200.0, 1),
		WAIT_TICKS,
		"pasar la puerta",
	)
	_hold_move(KB2, 0)
	await _wait(60)

# --- Pasos ---


## Mete a KB1 en la caja (viene de fuera, por un lado u otro), lo deja quieto dentro y espera a que
## se cierre. Devuelve los ticks que llevaba quieto dentro al cerrarse.
func _enter_box(box: LobbyBox) -> int:
	var inner: Rect2 = box.get_inner_rect()
	var middle: float = inner.get_center().x
	var direction: int = -1 if _spawner.get_player_center(0).x > middle else 1
	_hold_move(KB1, direction)
	await _wait_until(
		_is_past.bind(0, middle - direction * 35.0, direction),
		WAIT_TICKS,
		"entrar en la caja",
	)
	_hold_move(KB1, 0)
	var still: int = 0
	var waited: int = 0
	while not box.is_closed():
		await stepped
		waited += 1
		var stickman: Stickman = _spawner.get_stickman(0)
		var counts: bool = (
			box.contains(stickman.get_center()) and stickman.is_grounded()
			and absf(stickman.get_velocity().x) <= ArenaLobby.DWELL_MAX_SPEED
		)
		still = still + 1 if counts else 0
		if waited > 300:
			await _abort(
				"la caja no se cierra: jugador en %s, caja %s" % [stickman.get_center(), inner]
			)
	return still


## Un jab del jugador de KB2 (tecla C), entero.
func _punch_kb2() -> void:
	DebugInput.simulate_key(KEY_C, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(KEY_C, false)
	await _wait(60)


func _is_standing(stickman: Stickman) -> bool:
	var head: Vector2 = stickman.segments[Segment.Id.HEAD].global_position
	return (
		stickman.is_grounded() and stickman.get_velocity().length() < STAND_SPEED
		and head.y < stickman.get_center().y - STAND_HEAD_ABOVE
	)


## Espera a que todos los stickmen de este PC esten de pie y quietos un rato.
func _wait_settled(quiet: int = 40) -> void:
	var calm: int = 0
	var waited: int = 0
	while calm < quiet:
		await stepped
		waited += 1
		if waited > WAIT_TICKS:
			await _abort("los jugadores no se quedan quietos")
		var all_still: bool = true
		for player_id: int in _spawner.get_spawned_ids():
			var stickman: Stickman = _spawner.get_stickman(player_id)
			if stickman != null and not (_is_standing(stickman) and not stickman.is_stunned()):
				all_still = false
		calm = calm + 1 if all_still else 0


## Lleva al jugador de un dispositivo hasta `x` (mas o menos) andando, y espera a que se pare.
func _walk_to(device: String, player_id: int, x: float, tolerance: float = 45.0) -> void:
	for attempt: int in 6:
		var offset: float = x - _spawner.get_player_center(player_id).x
		if absf(offset) <= tolerance:
			break
		_hold_move(device, 1 if offset > 0.0 else -1)
		var waited: int = 0
		while absf(x - _spawner.get_player_center(player_id).x) > tolerance * 0.8:
			await stepped
			waited += 1
			if waited > WAIT_TICKS:
				_hold_move(device, 0)
				await _abort("el jugador %d no llega a x = %.0f" % [player_id, x])
		_hold_move(device, 0)
		await _wait_settled(20)
	_expect(
		absf(x - _spawner.get_player_center(player_id).x) <= tolerance + 25.0,
		"el jugador %d queda a %.0f px de x = %.0f"
		% [player_id, absf(x - _spawner.get_player_center(player_id).x), x],
	)

# --- Dispositivos simulados ---


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _hold_move(device: String, direction: int) -> void:
	if device == KB1:
		DebugInput.simulate_key(KEY_A, direction < 0)
		DebugInput.simulate_key(KEY_D, direction > 0)
	else:
		DebugInput.simulate_key(KEY_LEFT, direction < 0)
		DebugInput.simulate_key(KEY_RIGHT, direction > 0)

# --- Consultas y condiciones ---


func _title(room: int) -> String:
	return _room.get_text(room, ArenaRoom.TEXT_TITLE)


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _everyone_spawned() -> bool:
	return (
		PlayerRegistry.get_player_count() > 0
		and _spawner.get_spawned_ids() == PlayerRegistry.get_player_ids()
	)


func _is_mode(mode: int) -> bool:
	return NetManager.mode == mode


func _door_is(open: bool) -> bool:
	return _door.is_open() == open


## El centro de ese jugador ya paso de `x` yendo hacia `direction`.
func _is_past(player_id: int, x: float, direction: int) -> bool:
	return (_spawner.get_player_center(player_id).x - x) * direction >= 0.0


## La camara ensena (o no) entera cada una de las dos salas.
func _view_shows(local_room: bool, online_room: bool) -> bool:
	var view: Rect2 = _camera.get_view_rect()
	return (
		view.encloses(_room.get_room_rect(0)) == local_room
		and view.encloses(_room.get_room_rect(1)) == online_room
	)


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Senales ---


## La puerta se cerro: no puede haber nadie de este PC en el hueco.
func _on_door_closed() -> void:
	var rect: Rect2 = _door.get_rect()
	for player_id: int in _spawner.get_spawned_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		for segment: Segment in stickman.segments:
			if rect.has_point(segment.global_position):
				_closed_on_someone += 1
				return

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
				"tiempo agotado esperando %s: fase %s, modo %d, registro '%s', enlaces '%s', nodos '%s', puerta %s, vista %s, aviso '%s'"
				% [
					what,
					MatchState.describe(),
					NetManager.mode,
					PlayerRegistry.describe(),
					_router.describe(),
					_spawner.describe(),
					"abierta" if _door.is_open() else "cerrada",
					_camera.get_view_rect(),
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
	for key: Key in [
		KEY_A,
		KEY_D,
		KEY_SPACE,
		KEY_LEFT,
		KEY_RIGHT,
		KEY_ENTER,
		KEY_C,
		KEY_TAB,
		KEY_ESCAPE,
		KEY_DOWN,
	]:
		DebugInput.simulate_key(key, false)
	metrics["problems"] = _problems.size()
	metrics["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	metrics["door_opens"] = _door.opens if _door != null else -1
	metrics["door_closes"] = _door.closes if _door != null else -1
	# Con ventana se deja como esta, para la captura; sin ella, se cierra la sesion de red.
	if DisplayServer.get_name() == "headless":
		NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
