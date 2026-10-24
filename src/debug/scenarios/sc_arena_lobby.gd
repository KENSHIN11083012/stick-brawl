extends Scenario
## El vestibulo jugable (ArenaLobby) de principio a fin en este PC, con teclas, raton y mandos
## simulados que entran por Input (el mismo camino que un dispositivo de verdad). El juego arranca
## como con play.cmd (Main.start_from_args con el vestibulo encendido). Lo que comprueba, en orden:
##   - al abrir: la sala, 0 jugadores, el rotulo de fondo, ni menu ni lobby de paneles, y el mismo
##     numero de nodos bajo World tick tras tick;
##   - entrar: un mando cuyo stick ya llega empujado (deriva) NO entra; KB1 con una tecla de mover,
##     KB2 con Enter y un mando con el stick (visto antes en reposo) son los jugadores 0, 1 y 2;
##     cada uno aparece arriba y queda de pie en el suelo en menos de 2 s; pulsar otra vez no crea
##     otro jugador; con 1 jugador el rotulo invita a entrar y nadie queda eliminado aunque tenga el
##     % por encima del tope; con 2, el rotulo pasa a "elimina a un amigo" en menos de 0.5 s;
##   - cajas: NIVEL recorre las 6 opciones en orden; COLOR cambia solo el color de quien pega, al
##     siguiente libre, sin que haya nunca dos iguales; cada punetazo cuenta una vez y los que no
##     tocan ninguna caja no hacen nada; con todos los colores cogidos, la caja lo dice;
##   - un cuarto jugador entra con el boton A de otro mando y un quinto dispositivo es rechazado;
##   - cada dispositivo mueve solo a su stickman;
##   - nadie se sale: 20 s de carreras, saltos, golpes y lanzamientos (los de un golpe fuerte al
##     150 % y los mas rapidos que admite el juego, hacia paredes, techo y esquinas) con todos los
##     centros dentro de la sala;
##   - empezar: 9 jabs (45 %) no empiezan nada; el decimo llega al tope y el host elimina a la
##     victima (un solo aviso: un estallido y un sonido), una segunda eliminacion se rechaza y la
##     partida empieza en menos de 1 s, con todos, en el nivel elegido y con todos al 0 %;
##   - al acabar la partida todos vuelven a la sala con sus colores, al 0 %, con el rotulo de pelea
##     y los mismos nodos bajo World; y se puede empezar otra (dos vueltas). El HUD de la partida
##     se ve en la partida y no en la sala; quien gana la segunda lleva la corona en la sala, y
##     nadie mas;
##   - salir manteniendo: Retroceso 0.7 s saca al jugador de KB2, y no antes;
##   - menu (Esc o Start): se abre y se cierra, con el abierto nadie de este PC se mueve y siempre
##     hay una entrada con el foco, y "Salir de la sala" saca solo al jugador de quien lo abrio.
## Semillas 101 a 105: capturas (la sala vacia; con 3 jugadores; una caja recien golpeada; con un
## jugador; con dos y el rotulo de pelea).
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const KEY_TICKS: int = 6
const GAP_TICKS: int = 8
const REACT_TICKS: int = 30
## Cuanto puede haberse adelantado un jugador de la marca de una caja antes de volver a ella (el jab lo lanza ~36 px).
const CRATE_DRIFT: float = 30.0
const KB1: String = "KB1"
const KB2: String = "KB2"
const PAD0: String = "PAD0"
const PAD1: String = "PAD1"
const PAD2: String = "PAD2"
## Mando con deriva: su stick llega ya empujado, como el de Erick (-0.88).
const DRIFT_DEVICE: int = 7
const DRIFT_VALUE: float = -0.88
## Aterrizar: plazo, y lo que cuenta como "de pie".
const LAND_TICKS: int = 240
const STAND_SPEED: float = 40.0
const STAND_HEAD_ABOVE: float = 40.0
const TEXT_CHANGE_TICKS: int = 60
const MOVE_TICKS: int = 80
const MIN_OWN_MOVE: float = 150.0
const MAX_OTHER_MOVE: float = 25.0
const CHAOS_TICKS: int = 2400
const CHAOS_STEP_TICKS: int = 20
const CHAOS_LAUNCH_TICKS: int = 150
const HIGH_PERCENT: float = 150.0
const NEVER_PERCENT: float = 100000.0
const JAB_DAMAGE: float = 5.0
const JABS_BELOW: int = 9
const QUIET_TICKS: int = 150
const START_MAX_TICKS: int = 120
const PLAY_TICKS: int = 90
const SHORT_PAUSE_MS: int = 1000
const MENU_HOLD_TICKS: int = 90
const MENU_SETTLE_TICKS: int = 40
const SHOT_PLAYERS: int = 3

var _main: Main = null
var _arena: ArenaLobby = null
var _room: ArenaRoom = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _join: DeviceJoin = null
var _combat: CombatAuthority = null
var _world: Node = null
var _tick: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _refused: int = 0
var _phase_log: PackedStringArray = PackedStringArray()
var _commit_tick: int = -1
var _commit_percent: float = 0.0
var _zero_checks: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 20000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_rng.seed = seed_value
	_main.arena_enabled = true
	_main.get_round_flow().match_end_ms = SHORT_PAUSE_MS
	_main.start_from_args()
	_arena = _main.get_arena()
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_join = _main.get_device_join()
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_world = _main.get_node("World")
	if _arena == null:
		finish(false, "con el vestibulo encendido, Main no crea ArenaLobby")
		return
	_room = _arena.get_room()
	_join.join_refused.connect(_on_join_refused)
	_combat.hit_committed.connect(_on_hit_committed)
	MatchState.phase_changed.connect(_on_phase_changed)
	PlayerRegistry.changed.connect(_on_registry_changed)
	match seed_value:
		101:
			_run_shot_empty()
		102:
			_run_shot_players()
		103:
			_run_shot_crate()
		104:
			_run_shot_count(1)
		105:
			_run_shot_count(2)
		_:
			_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	stepped.emit()

# --- Guion ---


func _run() -> void:
	await _check_boot()
	await _check_joining()
	await _check_crates()
	await _check_fourth_and_fifth()
	await _check_each_moves_own()
	await _check_nobody_leaves()
	await _check_matches()
	await _check_hold_to_leave()
	await _check_menu()
	_close()


## Al abrir: la sala, sin nadie, con su rotulo, y nada del menu ni del lobby de paneles.
func _check_boot() -> void:
	await _wait(REACT_TICKS)
	_expect(_arena.is_active(), "al abrir no esta la sala")
	_expect(_main.is_in_session(), "al abrir no hay sesion local")
	_expect(
		MatchState.phase == MatchState.Phase.LOBBY,
		"al abrir la fase es %s" % MatchState.describe(),
	)
	_expect(PlayerRegistry.get_player_count() == 0, "al abrir ya hay jugadores")
	_expect(_world.get_node("Players").get_child_count() == 0, "al abrir ya hay stickmen")
	_expect(not _main.get_menu().visible, "se ve el menu principal")
	_expect(not _main.get_lobby().visible, "se ve el lobby de paneles")
	_expect(not _main.get_hud().visible, "en la sala se ve el HUD de la partida")
	_expect(_title() == ArenaLobby.TEXT_JOIN, "el rotulo al abrir es '%s'" % _title())
	_expect(not _subtitle().is_empty(), "al abrir no hay segunda linea")
	_expect(_room.get_text(0, ArenaRoom.TEXT_COUNT) == "0/4", "el contador no dice 0/4")
	# Ningun rotulo pisa a otro ni se sale de su sala.
	var kinds: Array[StringName] = [
		ArenaRoom.TEXT_TITLE,
		ArenaRoom.TEXT_SUBTITLE,
		ArenaRoom.TEXT_NOTICE,
		ArenaRoom.TEXT_COUNT,
		ArenaRoom.TEXT_SIGN,
		ArenaRoom.TEXT_LABEL,
	]
	for room: int in ArenaRoom.ROOM_COUNT:
		for first: int in kinds.size():
			var one: Rect2 = _room.get_text_rect(room, kinds[first])
			_expect(
				_room.get_room_rect(room).encloses(one),
				"el rotulo '%s' se sale de la sala %d: %s" % [kinds[first], room, one],
			)
			for second: int in range(first + 1, kinds.size()):
				_expect(
					not one.intersects(_room.get_text_rect(room, kinds[second])),
					"en la sala %d se pisan '%s' y '%s'" % [room, kinds[first], kinds[second]],
				)
	_expect(_room.get_crate(ArenaLobby.CRATE_LEVEL) != null, "falta la caja de nivel")
	_expect(_room.get_crate(ArenaLobby.CRATE_COLOR) != null, "falta la caja de color")
	_expect(not _room.get_door().is_open(), "la puerta empieza abierta")
	_expect(_join.join_enabled and _join.arena_mode, "en la sala no se puede entrar")
	var rig: FxRig = FxRig.get_current()
	_expect(rig != null and rig.get_backdrop().get_design() != null, "la sala no tiene fondo")
	var nodes: int = _count_nodes(_world)
	metrics["world_nodes_at_boot"] = nodes
	for index: int in 120:
		await stepped
		if _count_nodes(_world) != nodes:
			await _abort(
				"los nodos bajo World cambian solos: %d -> %d" % [nodes, _count_nodes(_world)]
			)
	# La camara encuadra la sala entera.
	var view: Rect2 = (_main.get_node("CameraRig") as CameraRig).get_view_rect()
	_expect(view.encloses(_room.get_room_rect(0)), "la camara no encuadra la sala: %s" % view)


## Entrar moviendose, caer de pie, y los rotulos segun cuantos hay.
func _check_joining() -> void:
	# Un stick que llega empujado sin haberse visto en reposo no mete a nadie.
	DebugInput.simulate_joy_axis(DRIFT_DEVICE, JOY_AXIS_LEFT_X, DRIFT_VALUE)
	await _wait(REACT_TICKS)
	DebugInput.simulate_joy_axis(DRIFT_DEVICE, JOY_AXIS_LEFT_Y, 0.08)
	await _wait(REACT_TICKS)
	_expect(PlayerRegistry.get_player_count() == 0, "un stick con deriva metio a un jugador")
	_expect(_router.describe() == "0:- 1:- 2:- 3:-", "un stick con deriva quedo enlazado")
	# KB1: una tecla de mover.
	var lands: Dictionary[String, int] = { }
	lands[KB1] = await _join_and_land(KB1, 0)
	_expect(_title() == ArenaLobby.TEXT_JOIN, "con 1 jugador el rotulo es '%s'" % _title())
	_expect(
		_subtitle() == ArenaLobby.TEXT_NEED_FRIEND,
		"con 1 jugador la segunda linea es '%s'" % _subtitle(),
	)
	# Solo, nadie lo elimina ni empieza nada, por mucho % que tenga.
	MatchState.host_set_percent(0, ArenaLobby.ELIMINATION_PERCENT + 10.0)
	await _wait(QUIET_TICKS)
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "con 1 jugador empezo una partida")
	_expect(_arena.ko_count == 0, "con 1 jugador hubo una eliminacion")
	_expect(_room.get_mark_texts().size() == 1, "no se ve el numero de dano del jugador")
	MatchState.host_set_percent(0, 0.0)
	# La misma tecla otra vez, y Espacio: sigue siendo un jugador.
	await _tap_key(KEY_D)
	await _tap_key(KEY_SPACE)
	await _wait(REACT_TICKS)
	_expect(PlayerRegistry.get_player_count() == 1, "KB1 entro dos veces")
	# KB2 con Enter: el rotulo cambia en cuanto son dos.
	var before: int = _tick
	DebugInput.simulate_key(KEY_ENTER, true)
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "que entre KB2")
	await _wait_until(
		_title_is.bind(ArenaLobby.TEXT_FIGHT),
		TEXT_CHANGE_TICKS,
		"el rotulo de pelea",
	)
	metrics["fight_text_ticks"] = _tick - before
	_expect(
		_tick - before <= TEXT_CHANGE_TICKS,
		"el rotulo de pelea tarda %d ticks desde que pulsa el segundo" % (_tick - before),
	)
	DebugInput.simulate_key(KEY_ENTER, false)
	_expect(_player_of(KB2) == 1, "KB2 no es el jugador 1")
	lands[KB2] = await _wait_landed(1, _tick)
	# Un mando: el stick en reposo y despues empujado.
	DebugInput.simulate_joy_axis(0, JOY_AXIS_LEFT_X, 0.0)
	await _wait(GAP_TICKS)
	_expect(PlayerRegistry.get_player_count() == 2, "un stick en reposo metio a un jugador")
	var pad_tick: int = _tick
	DebugInput.simulate_joy_axis(0, JOY_AXIS_LEFT_X, 1.0)
	await _wait(KEY_TICKS)
	DebugInput.simulate_joy_axis(0, JOY_AXIS_LEFT_X, 0.0)
	await _wait_until(_players_are.bind(3), WAIT_TICKS, "que entre el mando 0")
	_expect(_player_of(PAD0) == 2, "el mando 0 no es el jugador 2")
	lands[PAD0] = await _wait_landed(2, pad_tick)
	metrics["land_ticks"] = lands
	_expect(_room.get_text(0, ArenaRoom.TEXT_COUNT) == "3/4", "el contador no dice 3/4")
	_expect(_router.describe() == "0:KB1 1:KB2 2:PAD0 3:-", "enlaces: %s" % _router.describe())
	_expect(PlayerRegistry.describe_colors() == "0:c0 1:c1 2:c2", "colores al entrar")


## Las cajas, con el jugador de KB2 (ataca con C hacia donde mira).
func _check_crates() -> void:
	var options: LobbyOptions = _main.get_lobby_options()
	# Las opciones del juego de verdad: al azar y los 5 niveles.
	options.include_test_level = false
	var level_crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_LEVEL)
	var color_crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_COLOR)
	# Un punetazo lejos de las cajas no hace nada.
	await _punch(KB2)
	_expect(_arena.crate_hits == 0, "un golpe al aire activo una caja")
	await _walk_to(KB2, 1, level_crate.get_rect().get_center().x)
	# NIVEL con un GOLPE FUERTE: la lista de mapas siguiente. De "todos" a "en orden" y de ahi al
	# tema clasico, que es la lista con la que sigue el guion (los 5 niveles de siempre).
	_expect(
		options.theme_choice == LevelPicker.THEME_ALL,
		"la lista de mapas no empieza en 'todos'",
	)
	var lists: PackedStringArray = PackedStringArray()
	for wanted_list: int in [LevelPicker.THEME_ORDER, LevelTheme.Id.CLASSIC]:
		var hits_before: int = _arena.crate_hits
		await _return_to(KB2, 1, level_crate.get_rect().get_center().x)
		await _strong_crate_punch(KB2)
		lists.append(options.get_theme_choice_name())
		_expect(
			options.theme_choice == wanted_list,
			"tras el golpe fuerte la lista de mapas es %d (se esperaba %d)"
			% [options.theme_choice, wanted_list],
		)
		_expect(
			_arena.crate_hits == hits_before + 1,
			"el golpe fuerte a la caja de nivel conto %d veces" % (_arena.crate_hits - hits_before),
		)
		_expect(options.level_choice == LevelPicker.RANDOM, "el golpe fuerte cambio el nivel")
	metrics["list_choices"] = " > ".join(lists)
	_expect(
		level_crate.value == LevelPicker.RANDOM_NAME,
		"con la lista clasica la caja dice '%s'" % level_crate.value,
	)
	# NIVEL con golpes normales: las opciones de la lista, en orden. Tras el ultimo nivel el tema
	# queda "fuera" (excluido de las listas de todos) y el golpe siguiente lo vuelve a meter.
	var seen: PackedStringArray = PackedStringArray()
	var wanted: PackedInt32Array = PackedInt32Array(
		[1, 2, 3, 4, 5, LevelPicker.RANDOM, LevelPicker.RANDOM]
	)
	var base_hits: int = level_crate.hits
	for index: int in wanted.size():
		var hits_before: int = _arena.crate_hits
		await _punch_at(KB2, 1, level_crate.get_rect().get_center().x)
		seen.append(str(options.level_choice))
		_expect(
			options.level_choice == wanted[index],
			"tras %d golpes el nivel elegido es %d" % [index + 1, options.level_choice],
		)
		_expect(
			_arena.crate_hits == hits_before + 1 and level_crate.hits == base_hits + index + 1,
			"el golpe %d a la caja de nivel conto %d veces"
			% [index + 1, _arena.crate_hits - hits_before],
		)
		# El sexto golpe (despues del ultimo nivel) es el que deja el tema fuera.
		var excluded: bool = index == 5
		_expect(
			options.is_theme_excluded(LevelTheme.Id.CLASSIC) == excluded,
			"tras %d golpes el tema clasico %s"
			% [index + 1, "no esta fuera" if excluded else "esta fuera"],
		)
		if excluded:
			_expect(
				level_crate.value == LevelPicker.EXCLUDED_NAME,
				"con el tema fuera la caja dice '%s'" % level_crate.value,
			)
	metrics["level_choices"] = " ".join(seen)
	_expect(level_crate.value == LevelPicker.RANDOM_NAME, "la caja dice '%s'" % level_crate.value)
	_expect(options.excluded_themes == 0, "quedo algun tema fuera: %d" % options.excluded_themes)
	# Tres mas: se queda en el nivel 3, que es el que se jugara.
	for index: int in 3:
		await _punch_at(KB2, 1, level_crate.get_rect().get_center().x)
	_expect(options.level_choice == 3, "el nivel elegido no es el 3")
	_expect(
		level_crate.value == LevelLoader.get_level_name(3),
		"la caja de nivel dice '%s'" % level_crate.value,
	)
	# COLOR: el jugador 1 pasa del 1 al 3 (el 2 esta cogido), del 3 al 1 y otra vez al 3.
	await _walk_to(KB2, 1, color_crate.get_rect().get_center().x)
	var colors: PackedStringArray = PackedStringArray()
	for expected: int in [3, 1, 3]:
		var hits_before: int = color_crate.hits
		await _punch_at(KB2, 1, color_crate.get_rect().get_center().x)
		await _wait_until(_color_is.bind(1, expected), WAIT_TICKS, "el color %d" % expected)
		colors.append(PlayerRegistry.describe_colors())
		_expect(color_crate.hits == hits_before + 1, "un golpe a la caja de color conto de mas")
		# Aparece otra vez, ya con su color: hay que esperar a que se asiente.
		await _wait_settled()
	metrics["color_steps"] = " | ".join(colors)
	_expect(
		PlayerRegistry.describe_colors() == "0:c0 1:c3 2:c2",
		"los colores quedan '%s'" % PlayerRegistry.describe_colors(),
	)
	_expect(_arena.rescues == 0, "el host tuvo que devolver a alguien a la sala")


## Un cuarto jugador con el boton A de un mando, y un quinto dispositivo que no cabe.
func _check_fourth_and_fifth() -> void:
	DebugInput.simulate_joy_button_tap(1, JOY_BUTTON_A)
	await _wait_until(_players_are.bind(4), WAIT_TICKS, "que entre el mando 1")
	_expect(_player_of(PAD1) == 3, "el mando 1 no es el jugador 3")
	_expect(PlayerRegistry.get_color_id(3) == 1, "el cuarto jugador no recibe el color libre")
	metrics["land_ticks_pad_button"] = await _wait_landed(3, _tick)
	var refused_before: int = _refused
	DebugInput.simulate_joy_button_tap(2, JOY_BUTTON_A)
	await _wait(REACT_TICKS)
	_expect(_refused == refused_before + 1, "al quinto dispositivo no se le rechazo")
	_expect(
		PlayerRegistry.get_player_count() == 4,
		"con la sala llena hay %d jugadores" % PlayerRegistry.get_player_count(),
	)
	_expect(
		_router.find_device(InputRouter.DeviceKind.PAD, 2) == InputRouter.NO_INDEX,
		"el quinto quedo enlazado",
	)
	_expect(not _main.get_notice().is_empty(), "no se avisa de que la sala esta llena")
	_expect(
		_room.get_text(0, ArenaRoom.TEXT_NOTICE) == _main.get_notice(),
		"el aviso no se ve en la sala",
	)
	# Con los 4 colores cogidos, la caja de color lo dice y no cambia nada.
	var color_crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_COLOR)
	var refusals_before: int = color_crate.refusals
	await _walk_to(KB2, 1, color_crate.get_rect().get_center().x)
	await _punch(KB2)
	_expect(color_crate.refusals == refusals_before + 1, "la caja de color no se nego")
	_expect(PlayerRegistry.describe_colors() == "0:c0 1:c3 2:c2 3:c1", "los colores cambiaron")
	metrics["color_refusal_text"] = color_crate.get_shown_text()
	await _walk_to(KB2, 1, 300.0)


## Cada dispositivo mueve solo a su stickman.
func _check_each_moves_own() -> void:
	var own: Dictionary[String, float] = { }
	var worst_other: float = 0.0
	for device: String in [KB1, KB2, PAD0, PAD1]:
		await _wait_settled()
		var mover: int = _player_of(device)
		var start: Dictionary[int, Vector2] = { }
		var drift: Dictionary[int, float] = { }
		for player_id: int in _spawner.get_spawned_ids():
			start[player_id] = _spawner.get_player_center(player_id)
			drift[player_id] = 0.0
		var direction: int = -1 if start[mover].x > 0.0 else 1
		_hold_move(device, direction)
		for index: int in MOVE_TICKS:
			await stepped
			for player_id: int in start:
				var moved: float = _spawner.get_player_center(player_id).distance_to(
					start[player_id]
				)
				drift[player_id] = maxf(drift[player_id], moved)
		_hold_move(device, 0)
		var advance: float = (_spawner.get_player_center(mover).x - start[mover].x) * direction
		own[device] = snappedf(advance, 0.1)
		_expect(
			advance >= MIN_OWN_MOVE,
			"%s avanza %.0f px (min %.0f)" % [device, advance, MIN_OWN_MOVE],
		)
		for player_id: int in start:
			if player_id == mover:
				continue
			worst_other = maxf(worst_other, drift[player_id])
			_expect(
				drift[player_id] <= MAX_OTHER_MOVE,
				"con %s el jugador %d se mueve %.0f px" % [device, player_id, drift[player_id]],
			)
	metrics["own_move_px"] = own
	metrics["worst_other_move_px"] = snappedf(worst_other, 0.1)


## 20 s de jaleo con el tope de eliminacion quitado: nadie sale de la sala.
func _check_nobody_leaves() -> void:
	_arena.elimination_percent = NEVER_PERCENT
	var devices: Array[String] = [KB1, KB2, PAD0, PAD1]
	# Dentro: en una de las dos salas o en el hueco de la puerta que las une.
	var inside: Rect2 = _room.get_bounds()
	var door: Rect2 = _room.get_door_rect()
	var closest: float = INF
	var peak_separation: float = 0.0
	var peak_where: String = ""
	var peak_speed: float = 0.0
	var launches: int = 0
	var applied_before: int = _combat.hits_applied
	var crate_hits_before: int = _arena.crate_hits
	for player_id: int in PlayerRegistry.get_player_ids():
		MatchState.host_set_percent(player_id, HIGH_PERCENT)
	# Un golpe fuerte de verdad a alguien al 150 %: KB2 se acerca a KB1 y lo suelta.
	await _strong_punch(KB2, 1, 0)
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	for index: int in CHAOS_TICKS:
		if index % CHAOS_STEP_TICKS == 0:
			for device: String in devices:
				# El jaleo es en la sala local: quien se acerca a la puerta se da la vuelta (pasarla y
				# las cajas de la otra sala son cosa de arena_rooms).
				var direction: int = _rng.randi_range(-1, 1)
				var mover: int = _player_of(device)
				if (
					mover != PlayerRegistry.NO_PLAYER
					and _spawner.get_player_center(mover).x > door.position.x - 220.0
				):
					direction = -1
				_hold_move(device, direction)
				if _rng.randf() < 0.3:
					_press_button(device, &"jump", true)
				if _rng.randf() < 0.45:
					_press_button(device, &"attack", true)
		elif index % CHAOS_STEP_TICKS == KEY_TICKS:
			for device: String in devices:
				_press_button(device, &"jump", false)
				_press_button(device, &"attack", false)
		if index % CHAOS_LAUNCH_TICKS == CHAOS_LAUNCH_TICKS - 1:
			# Un lanzamiento a alguien: el de un golpe fuerte al 150 % (hacia un lado u otro) o el mas
			# rapido que admite el juego, hacia una de 8 direcciones.
			var ids: PackedInt32Array = _spawner.get_spawned_ids()
			var victim: Stickman = _spawner.get_stickman(ids[_rng.randi_range(0, ids.size() - 1)])
			var velocity: Vector2 = Vector2.ZERO
			if launches % 2 == 0:
				velocity = Knockback \
						.resolve(strong.compute_knockback(HIGH_PERCENT + strong.damage), strong.angle_degrees, (
					1
					if launches % 4 == 0
					else -1
				), SpawnManager.CONFIG.max_launch_speed, gravity) \
						.velocity
			else:
				var turn: float = TAU * float((launches >> 1) % 8) / 8.0
				velocity = Vector2.RIGHT.rotated(turn) * SpawnManager.CONFIG.max_launch_speed
			victim.apply_knockback(velocity, 0.5, victim.get_center())
			peak_speed = maxf(peak_speed, velocity.length())
			launches += 1
		await stepped
		for player_id: int in _spawner.get_spawned_ids():
			var stickman: Stickman = _spawner.get_stickman(player_id)
			var center: Vector2 = stickman.get_center()
			if stickman.has_invalid_state():
				await _abort("el jugador %d tiene un estado no finito" % player_id)
			var in_room: bool = (
				_room.get_room_rect(0).has_point(center)
				or _room.get_room_rect(1).has_point(center) or door.has_point(center)
			)
			if not in_room:
				await _abort(
					"el jugador %d se sale de la sala en el tick %d: %s"
					% [player_id, index, center]
				)
			var margin: float = minf(
				minf(center.x - inside.position.x, inside.end.x - center.x),
				minf(center.y - inside.position.y, inside.end.y - center.y),
			)
			closest = minf(closest, margin)
			var separation: float = stickman.get_max_joint_separation()
			if separation > peak_separation:
				peak_separation = separation
				peak_where = "tick %d jugador %d en %s a %.0f px/s" % [
					index,
					player_id,
					center.round(),
					stickman.get_velocity().length(),
				]
	for device: String in devices:
		_hold_move(device, 0)
		_press_button(device, &"jump", false)
		_press_button(device, &"attack", false)
	metrics["chaos_launches"] = launches
	metrics["chaos_peak_launch_speed"] = snappedf(peak_speed, 1.0)
	metrics["chaos_hits_applied"] = _combat.hits_applied - applied_before
	metrics["chaos_crate_hits"] = _arena.crate_hits - crate_hits_before
	metrics["chaos_door_opens"] = _room.get_door().opens
	_expect(_room.get_door().opens == 0, "en el jaleo se abrio la puerta")
	metrics["chaos_closest_to_wall_px"] = snappedf(closest, 0.1)
	metrics["chaos_peak_separation_px"] = snappedf(peak_separation, 0.01)
	metrics["chaos_peak_separation_at"] = peak_where
	_expect(_arena.rescues == 0, "el host devolvio a alguien a la sala %d veces" % _arena.rescues)
	_expect(MatchState.phase == MatchState.Phase.LOBBY, "el jaleo empezo una partida")
	_expect(_arena.ko_count == 0, "el jaleo elimino a alguien")
	_expect(_spawner.get_spawned_ids().size() == 4, "tras el jaleo falta alguien")
	await _wait(2 * REACT_TICKS)
	for player_id: int in PlayerRegistry.get_player_ids():
		MatchState.host_set_percent(player_id, 0.0)
	_arena.elimination_percent = ArenaLobby.ELIMINATION_PERCENT
	await _wait_settled()


## Dos vueltas sala -> partida -> sala, empezando cada una con una eliminacion.
func _check_matches() -> void:
	# En el jaleo alguien pudo dar a la caja de nivel (y con un golpe fuerte, cambiar de lista): se
	# vuelve a la lista clasica sin nada excluido y el nivel se deja en el 3, a golpes.
	var options: LobbyOptions = _main.get_lobby_options()
	for theme: int in LevelTheme.COUNT:
		options.request_set_theme_excluded(theme, false)
	options.request_set_theme_choice(LevelTheme.Id.CLASSIC)
	_expect(
		options.theme_choice == LevelTheme.Id.CLASSIC and options.excluded_themes == 0,
		"no se pudo volver a la lista clasica",
	)
	var level_crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_LEVEL)
	await _walk_to(KB2, 1, level_crate.get_rect().get_center().x)
	for index: int in 6:
		if options.level_choice == 3:
			break
		await _punch_at(KB2, 1, level_crate.get_rect().get_center().x)
	_expect(options.level_choice == 3, "no se pudo volver a elegir el nivel 3")
	# La pelea, lejos de las cajas y de los otros dos: quien pega esta a la izquierda de la victima.
	await _walk_to(KB1, 0, 150.0)
	await _walk_to(KB2, 1, -40.0)
	await _walk_to(PAD0, 2, 650.0)
	await _walk_to(PAD1, 3, 780.0)
	await _wait_settled()
	var registry: String = PlayerRegistry.describe()
	var colors: String = PlayerRegistry.describe_colors()
	var nodes_before: int = _count_nodes(_world)
	metrics["world_nodes_in_lobby"] = nodes_before
	var particles: FxParticles = FxRig.get_current().get_particles()
	var sfx: SfxPlayer = _main.get_node("SfxPlayer") as SfxPlayer
	var returns: Array[int] = []
	var delays: Array[int] = []
	for cycle: int in 2:
		var victim: int = 0 if cycle == 0 else 2
		var bursts_before: int = particles.get_burst_count(FxParticles.KIND_KO)
		var sounds_before: int = sfx.get_request_count(SfxLibrary.KO)
		var kos_before: int = _arena.ko_count
		var log_before: int = _phase_log.size()
		if cycle == 0:
			# 9 jabs: 45 %. Nadie queda eliminado y no empieza nada.
			await _jab_until(KB2, 1, victim, JABS_BELOW * JAB_DAMAGE)
			await _wait(QUIET_TICKS)
			_expect(MatchState.phase == MatchState.Phase.LOBBY, "9 jabs empezaron una partida")
			_expect(_arena.ko_count == kos_before, "9 jabs eliminaron a alguien")
			_expect(_mark_of(victim) == "45%", "el numero de dano dice '%s'" % _mark_of(victim))
		else:
			MatchState.host_set_percent(victim, ArenaLobby.ELIMINATION_PERCENT - JAB_DAMAGE)
			await _wait(GAP_TICKS)
		# El jab que llega al tope.
		_commit_tick = -1
		await _jab_until(KB2, 1, victim, ArenaLobby.ELIMINATION_PERCENT)
		await _wait_until(
			_arena_ko_count_is.bind(kos_before + 1),
			START_MAX_TICKS,
			"la eliminacion",
		)
		_expect(_spawner.get_player_node(victim) == null, "el eliminado sigue en la sala")
		_expect(PlayerRegistry.is_joined(victim), "el eliminado salio del registro")
		_expect(_title() == ArenaLobby.TEXT_STARTING, "tras eliminar el rotulo es '%s'" % _title())
		# Otra eliminacion ahora no vale: ni otro aviso ni otra partida.
		_expect(not _arena.host_eliminate(1), "se acepto una segunda eliminacion")
		await _wait_until(
			_is_phase.bind(MatchState.Phase.LOADING, true),
			START_MAX_TICKS,
			"que empiece la partida",
		)
		delays.append(_tick - _commit_tick)
		_expect(
			_commit_tick >= 0 and _tick - _commit_tick <= START_MAX_TICKS,
			"la partida empezo %d ticks despues del golpe" % (_tick - _commit_tick),
		)
		_expect(not _arena.host_eliminate(1), "se acepto una eliminacion con la partida en marcha")
		await _wait_until(
			_is_phase.bind(MatchState.Phase.COUNTDOWN, false),
			WAIT_TICKS,
			"la cuenta atras",
		)
		_expect_everyone_at_zero("en la cuenta atras")
		_expect(not _arena.is_active(), "la sala sigue puesta en la partida")
		_expect(not _room.is_inside_tree(), "la sala sigue en el mundo en la partida")
		_expect(
			_world.get_node("LevelSlot").get_child_count() == 1,
			"en la partida no hay un solo nivel",
		)
		_expect(not _join.join_enabled, "en la partida se puede entrar")
		var wanted_level: int = 3
		_expect(MatchState.level_id == wanted_level, "se juega el nivel %d" % MatchState.level_id)
		await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING, false), WAIT_TICKS, "la ronda")
		_expect_everyone_at_zero("al empezar la ronda")
		_expect(
			particles.get_burst_count(FxParticles.KIND_KO) == bursts_before + 1,
			"hubo %d estallidos de eliminacion"
			% (particles.get_burst_count(FxParticles.KIND_KO) - bursts_before),
		)
		_expect(
			sfx.get_request_count(SfxLibrary.KO) == sounds_before + 1,
			"el sonido de eliminacion sono %d veces"
			% (sfx.get_request_count(SfxLibrary.KO) - sounds_before),
		)
		_expect(_arena.ko_count == kos_before + 1, "hubo mas de un aviso de eliminacion")
		await _wait(PLAY_TICKS)
		_expect(_main.get_hud().visible, "en la partida no se ve el HUD")
		# Fin de la partida y vuelta a la sala. La primera, sin ganador (tecla de prueba del
		# anfitrion); la segunda la gana el jugador 1, como si lo dijeran las reglas.
		var crowned: int = MatchState.NO_WINNER
		if cycle == 0:
			await _tap_key(KEY_F7)
		else:
			crowned = 1
			_main.get_round_flow().host_end_match(crowned)
		await _wait_until(
			_is_phase.bind(MatchState.Phase.LOBBY, false),
			WAIT_TICKS,
			"volver a la sala",
		)
		await _wait_until(_everyone_spawned, WAIT_TICKS, "que todos caigan otra vez en la sala")
		_expect(_arena.is_active() and _room.is_inside_tree(), "de vuelta no esta la sala")
		_expect(
			PlayerRegistry.describe() == registry,
			"de vuelta el registro es '%s'" % PlayerRegistry.describe(),
		)
		_expect(PlayerRegistry.describe_colors() == colors, "de vuelta los colores son otros")
		_expect_everyone_at_zero("de vuelta en la sala")
		_expect(_title() == ArenaLobby.TEXT_FIGHT, "de vuelta el rotulo es '%s'" % _title())
		_expect(_world.get_node("LevelSlot").get_child_count() == 1, "de vuelta queda un nivel")
		_expect(not _main.get_hud().visible, "de vuelta en la sala se ve el HUD de la partida")
		_expect(not _main.get_results().visible, "de vuelta en la sala se ve el resultado")
		# La corona: la lleva quien gano la partida anterior, en la sala, y nadie mas.
		_expect(
			MatchState.crown_player_id == crowned,
			"la corona es del %d" % MatchState.crown_player_id,
		)
		for player_id: int in _spawner.get_spawned_ids():
			var has_crown: bool = Crown.find(_spawner.get_player_node(player_id)) != null
			_expect(
				has_crown == (player_id == crowned),
				"en la sala el jugador %d %s corona"
				% [player_id, "lleva" if has_crown else "no lleva"],
			)
		returns.append(_count_nodes(_world))
		# Los mismos nodos que antes de la partida (y uno mas si alguien lleva corona).
		var wanted_nodes: int = nodes_before + (1 if crowned != MatchState.NO_WINNER else 0)
		_expect(
			returns[cycle] == wanted_nodes,
			"de vuelta hay %d nodos bajo World (se esperaban %d)" % [returns[cycle], wanted_nodes],
		)
		var sequence: String = " > ".join(_phase_log.slice(log_before))
		var expected: String = (
			"LOADING/r1/l%d > COUNTDOWN/r1/l%d > PLAYING/r1/l%d > MATCH_END/r1/l%d > LOBBY/r0/l-1"
			% [wanted_level, wanted_level, wanted_level, wanted_level]
		)
		_expect(sequence == expected, "fases de la vuelta %d: %s" % [cycle + 1, sequence])
		await _wait_settled()
	metrics["start_delay_ticks"] = delays
	metrics["world_nodes_on_return"] = returns
	metrics["zero_percent_checks"] = _zero_checks
	metrics["phase_log"] = " > ".join(_phase_log)


## Salir manteniendo el boton de salir: 0.7 s, ni un tick antes.
func _check_hold_to_leave() -> void:
	DebugInput.simulate_key(KEY_BACKSPACE, true)
	await _wait(DeviceJoin.ARENA_LEAVE_HOLD_TICKS - 6)
	_expect(PlayerRegistry.is_joined(1), "KB2 salio antes de tiempo")
	await _wait(12)
	DebugInput.simulate_key(KEY_BACKSPACE, false)
	await _wait_until(_players_are.bind(3), WAIT_TICKS, "que salga KB2")
	_expect(not PlayerRegistry.is_joined(1), "no salio el jugador de KB2")
	_expect(_spawner.get_player_node(1) == null, "el stickman de KB2 sigue en la sala")
	_expect(
		_router.describe() == "0:KB1 1:- 2:PAD0 3:PAD1",
		"enlaces tras salir KB2: %s" % _router.describe(),
	)
	# Un toque corto no saca a nadie.
	await _tap_key(KEY_TAB)
	await _wait(REACT_TICKS)
	_expect(PlayerRegistry.get_player_count() == 3, "un toque de Tab saco a KB1")


## El menu de la sala.
func _check_menu() -> void:
	var menu: LobbyMenu = _arena.get_menu()
	await _wait_settled()
	# Esc lo abre; con el abierto, mantener "correr" no mueve a nadie.
	await _tap_key(KEY_ESCAPE)
	_expect(menu.is_open(), "Esc no abre el menu de la sala")
	_expect(_router.suspended, "con el menu abierto los jugadores tienen entrada")
	_expect(not _join.join_enabled, "con el menu abierto se puede entrar")
	_expect(
		" | ".join(menu.get_entry_texts())
		== "Seguir | Opciones | Creditos | Salir de la sala | Salir del juego",
		"entradas del menu: %s" % " | ".join(menu.get_entry_texts()),
	)
	_expect(menu.get_focused_text() == LobbyMenu.TEXT_RESUME, "el foco no empieza en Seguir")
	var start: Vector2 = _spawner.get_player_center(0)
	var unfocused: int = 0
	_hold_move(KB1, 1)
	_hold_move(PAD0, 1)
	for index: int in MENU_HOLD_TICKS:
		await stepped
		if menu.get_focused_count() != 1:
			unfocused += 1
	var blocked: float = _spawner.get_player_center(0).distance_to(start)
	metrics["menu_blocked_move_px"] = snappedf(blocked, 0.1)
	_expect(blocked <= MAX_OTHER_MOVE, "con el menu abierto KB1 se mueve %.0f px" % blocked)
	_expect(PlayerRegistry.get_player_count() == 3, "con el menu abierto entro o salio alguien")
	# Esc lo cierra; lo que seguia pulsado no cuenta hasta soltarlo.
	await _tap_key(KEY_ESCAPE)
	_expect(not menu.is_open(), "Esc no cierra el menu")
	_expect(not _router.suspended and _join.join_enabled, "al cerrar el menu no vuelve la entrada")
	await _wait(MENU_SETTLE_TICKS)
	_expect(
		_spawner.get_player_center(0).distance_to(start) <= MAX_OTHER_MOVE,
		"al cerrar el menu, la tecla que seguia pulsada mueve al jugador",
	)
	_hold_move(KB1, 0)
	_hold_move(PAD0, 0)
	await _wait(GAP_TICKS)
	# Start de un mando con jugador lo abre y lo cierra.
	DebugInput.simulate_joy_button_tap(0, JOY_BUTTON_START)
	await _wait(GAP_TICKS)
	_expect(menu.is_open(), "Start no abre el menu")
	unfocused += 0 if menu.get_focused_count() == 1 else 1
	DebugInput.simulate_joy_button_tap(0, JOY_BUTTON_START)
	await _wait(GAP_TICKS)
	_expect(not menu.is_open(), "Start no cierra el menu")
	# Opciones y vuelta.
	await _tap_key(KEY_ESCAPE)
	await _tap_key(KEY_DOWN)
	_expect(menu.get_focused_text() == LobbyMenu.TEXT_OPTIONS, "abajo no lleva a Opciones")
	await _tap_key(KEY_ENTER)
	_expect(menu.get_view_name() == "OPTIONS", "Enter no abre las opciones")
	unfocused += 0 if menu.get_focused_count() == 1 else 1
	await _tap_key(KEY_ESCAPE)
	_expect(
		menu.get_view_name() == "LIST" and menu.is_open(),
		"Esc en opciones no vuelve a la lista",
	)
	# Salir del juego pide confirmar, y "No" vuelve a la lista.
	await _tap_key(KEY_UP)
	await _tap_key(KEY_UP)
	_expect(
		menu.get_focused_text() == LobbyMenu.TEXT_QUIT,
		"arriba no da la vuelta hasta Salir del juego",
	)
	await _tap_key(KEY_ENTER)
	_expect(menu.get_view_name() == "CONFIRM", "Salir del juego no pide confirmar")
	_expect(
		menu.get_focused_text() == LobbyMenu.TEXT_CONFIRM_NO,
		"el foco de la confirmacion no esta en No",
	)
	unfocused += 0 if menu.get_focused_count() == 1 else 1
	await _tap_key(KEY_ENTER)
	_expect(menu.get_view_name() == "LIST", "No no vuelve a la lista")
	# Salir de la sala: sale el jugador de KB1 (quien abrio con Esc) y nadie mas.
	await _tap_key(KEY_UP)
	_expect(menu.get_focused_text() == LobbyMenu.TEXT_LEAVE_ROOM, "no se llega a Salir de la sala")
	await _tap_key(KEY_ENTER)
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "que salga KB1")
	_expect(not menu.is_open(), "tras Salir de la sala el menu sigue abierto")
	_expect(not PlayerRegistry.is_joined(0), "no salio el jugador de KB1")
	_expect(_spawner.get_player_node(0) == null, "el stickman de KB1 sigue en la sala")
	_expect(
		PlayerRegistry.describe_colors() == "2:c2 3:c1",
		"salio alguien mas: %s" % PlayerRegistry.describe_colors(),
	)
	_expect(
		_router.describe() == "0:- 1:- 2:PAD0 3:PAD1",
		"enlaces al final: %s" % _router.describe(),
	)
	_expect(unfocused == 0, "el menu estuvo %d veces sin una entrada con el foco" % unfocused)
	metrics["menu_unfocused_ticks"] = unfocused
	# Sin jugador de teclado, Esc abre el menu sin "Salir de la sala".
	await _tap_key(KEY_ESCAPE)
	_expect(
		not menu.get_entry_texts().has(LobbyMenu.TEXT_LEAVE_ROOM),
		"sin jugador de teclado se ofrece Salir de la sala",
	)
	await _tap_key(KEY_ESCAPE)
	metrics["final_registry"] = PlayerRegistry.describe()

# --- Capturas ---


func _run_shot_empty() -> void:
	# Con ventana, el teclado, el raton y los mandos de verdad tambien llegan: para la captura de la
	# sala vacia no entra nadie.
	_join.join_enabled = false
	await _wait(90)
	_expect(PlayerRegistry.get_player_count() == 0, "en la sala vacia hay alguien")
	_close()


func _run_shot_players() -> void:
	await _join_three()
	await _walk_to(KB2, 1, 380.0)
	_hold_move(KB1, 1)
	await _wait(12)
	_hold_move(KB1, 0)
	MatchState.host_set_percent(1, 25.0)
	MatchState.host_set_percent(0, 10.0)
	await _wait_settled()
	await _wait(30)
	_close()


func _run_shot_crate() -> void:
	await _join_three()
	var crate: LobbyCrate = _room.get_crate(ArenaLobby.CRATE_LEVEL)
	await _walk_to(KB2, 1, crate.get_rect().get_center().x + 70.0)
	var before: int = _arena.crate_hits
	DebugInput.simulate_key(KEY_C, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(KEY_C, false)
	await _wait_until(_crate_hits_are.bind(before + 1), WAIT_TICKS, "el golpe a la caja")
	await _wait(9)
	_close()


## Uno o dos jugadores recien llegados (el teclado 2 y un mando simulado), quietos: el rotulo que
## toca con cada numero.
func _run_shot_count(players: int) -> void:
	await _wait(REACT_TICKS)
	await _tap_key(KEY_ENTER)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "KB2")
	if players > 1:
		DebugInput.simulate_joy_button_tap(5, JOY_BUTTON_A)
		await _wait_until(_players_are.bind(2), WAIT_TICKS, "el mando")
	# Con ventana, el teclado y el raton de verdad tambien llegan: ya no entra nadie mas.
	_join.join_enabled = false
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caigan")
	await _wait(LAND_TICKS)
	await _wait_settled()
	_expect(
		_title() == (ArenaLobby.TEXT_FIGHT if players > 1 else ArenaLobby.TEXT_JOIN),
		"con %d jugadores el rotulo es '%s'" % [players, _title()],
	)
	_close()


## Tres jugadores para las capturas: los dos teclados y un mando simulado que no es el 0 (con
## ventana, el 0 puede ser un mando de verdad).
func _join_three() -> void:
	await _wait(REACT_TICKS)
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "KB1")
	await _tap_key(KEY_ENTER)
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "KB2")
	DebugInput.simulate_joy_button_tap(5, JOY_BUTTON_A)
	await _wait_until(_players_are.bind(SHOT_PLAYERS), WAIT_TICKS, "el mando")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caigan")
	await _wait(LAND_TICKS)
	await _wait_settled()

# --- Pasos ---


## Un dispositivo libre toca una tecla de mover y debe quedar como el jugador `player_id`, caer
## desde arriba y quedar de pie. Devuelve los ticks desde la pulsacion hasta estar de pie.
func _join_and_land(device: String, player_id: int) -> int:
	var before: int = _tick
	_hold_move(device, 1)
	await _wait(KEY_TICKS)
	_hold_move(device, 0)
	await _wait_until(_device_plays.bind(device, player_id), WAIT_TICKS, "que entre %s" % device)
	return await _wait_landed(player_id, before)


## Espera a que el stickman de ese jugador, recien aparecido, este de pie en el suelo. Devuelve los
## ticks desde `since`.
func _wait_landed(player_id: int, since: int) -> int:
	await _wait_until(
		_is_spawned.bind(player_id),
		REACT_TICKS,
		"el stickman del jugador %d" % player_id,
	)
	var stickman: Stickman = _spawner.get_stickman(player_id)
	var top: float = _room.get_room_rect(0).position.y
	_expect(
		stickman.get_center().y <= top + ArenaRoom.DROP_HEADROOM + 40.0,
		"el jugador %d no aparece arriba: y = %.0f" % [player_id, stickman.get_center().y],
	)
	_expect(
		_room.get_room_rect(0).has_point(stickman.get_center()),
		"el jugador %d aparece fuera de la sala" % player_id,
	)
	var standing: int = 0
	while standing < 12:
		await stepped
		if _tick - since > LAND_TICKS + 12:
			await _abort(
				"el jugador %d no queda de pie en %d ticks: suelo %s, velocidad %.0f, y %.0f"
				% [
					player_id,
					LAND_TICKS,
					stickman.is_grounded(),
					stickman.get_velocity().length(),
					stickman.get_center().y,
				],
			)
		standing = standing + 1 if _is_standing(stickman) else 0
	return _tick - since - 12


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


## Un jab del jugador de ese dispositivo, entero (hasta que el ataque termina).
func _punch(device: String) -> void:
	_press_button(device, &"attack", true)
	await _wait(KEY_TICKS)
	_press_button(device, &"attack", false)
	await _wait(60)


## Un jab a una caja desde su sitio. Cada golpe lanza al jugador hacia delante (lunge_speed), asi que
## si ya se paso de la marca, vuelve a ella viniendo desde atras (para mirar a la caja) antes de pegar.
func _punch_at(device: String, player_id: int, x: float) -> void:
	await _return_to(device, player_id, x)
	await _punch(device)


## Vuelve a la marca de una caja si el impulso del golpe anterior lo saco de ella. El jugador avanza
## hacia donde mira, asi que vuelve viniendo desde atras (para quedar mirando a la caja).
func _return_to(device: String, player_id: int, x: float) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if absf(_spawner.get_player_center(player_id).x - x) > CRATE_DRIFT:
		await _walk_to(device, player_id, x - stickman.facing * 2.0 * CRATE_DRIFT)
		await _walk_to(device, player_id, x)


## Un golpe fuerte (cargado) hacia donde mira: mantener atacar y soltar. Despues espera a que pase
## su cooldown (72 ticks), para que el golpe siguiente cuente.
func _strong_crate_punch(device: String) -> void:
	_press_button(device, &"attack", true)
	await _wait(48)
	_press_button(device, &"attack", false)
	await _wait(110)


## Coloca al atacante a tiro de la victima y mirandola.
func _approach(device: String, attacker_id: int, victim_id: int) -> void:
	for attempt: int in 8:
		var attacker: Stickman = _spawner.get_stickman(attacker_id)
		var offset: float = _spawner.get_player_center(victim_id).x - attacker.get_center().x
		var facing_it: bool = attacker.facing == (1 if offset > 0.0 else -1)
		if absf(offset) >= 18.0 and absf(offset) <= 58.0 and facing_it:
			return
		if absf(offset) < 75.0:
			# Demasiado cerca o de espaldas: se aparta y vuelve.
			_hold_move(device, -1 if offset > 0.0 else 1)
			await _wait(45)
			_hold_move(device, 0)
			await _wait_settled(15)
			continue
		_hold_move(device, 1 if offset > 0.0 else -1)
		var waited: int = 0
		while absf(_spawner.get_player_center(victim_id).x - attacker.get_center().x) > 54.0:
			await stepped
			waited += 1
			if waited > WAIT_TICKS:
				break
		_hold_move(device, 0)
		await _wait_settled(15)


## El atacante da jabs a la victima hasta que su % llega a `target`. Cada jab se comprueba: sube 5.
func _jab_until(device: String, attacker_id: int, victim_id: int, target: float) -> void:
	var attempts: int = 0
	while MatchState.get_percent(victim_id) < target - 0.01:
		attempts += 1
		if attempts > 60:
			await _abort(
				"el jugador %d no consigue llevar al %d al %.0f %% (va por %.1f)"
				% [attacker_id, victim_id, target, MatchState.get_percent(victim_id)],
			)
		if _spawner.get_player_node(victim_id) == null:
			return
		await _wait_settled(10)
		await _approach(device, attacker_id, victim_id)
		var before: float = MatchState.get_percent(victim_id)
		_press_button(device, &"attack", true)
		await _wait(KEY_TICKS)
		_press_button(device, &"attack", false)
		# Hasta que el host confirma el golpe (o el ataque se acaba sin dar a nadie).
		var waited: int = 0
		while waited < 50 and is_equal_approx(MatchState.get_percent(victim_id), before):
			await stepped
			waited += 1
		var gained: float = MatchState.get_percent(victim_id) - before
		_expect(
			is_zero_approx(gained) or is_equal_approx(gained, JAB_DAMAGE),
			"un jab sube el %% en %.1f" % gained,
		)
		if MatchState.get_percent(victim_id) < target - 0.01:
			# Lo que le queda al ataque y a su espera antes del siguiente.
			await _wait(45)


## Un golpe fuerte de verdad (mantener y soltar) del atacante a la victima.
func _strong_punch(device: String, attacker_id: int, victim_id: int) -> void:
	var before: float = MatchState.get_percent(victim_id)
	for attempt: int in 6:
		await _wait_settled(10)
		await _approach(device, attacker_id, victim_id)
		_press_button(device, &"attack", true)
		await _wait(48)
		_press_button(device, &"attack", false)
		await _wait(60)
		if MatchState.get_percent(victim_id) > before:
			break
	var gained: float = MatchState.get_percent(victim_id) - before
	metrics["strong_punch_gain"] = snappedf(gained, 0.1)
	_expect(is_equal_approx(gained, 13.0), "el golpe fuerte al 150 %% sube %.1f" % gained)


func _expect_everyone_at_zero(moment: String) -> void:
	_zero_checks += 1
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

# --- Dispositivos simulados ---


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


## Izquierda (-1) o derecha (+1) en un dispositivo; 0 lo suelta.
func _hold_move(device: String, direction: int) -> void:
	match device:
		KB1:
			DebugInput.simulate_key(KEY_A, direction < 0)
			DebugInput.simulate_key(KEY_D, direction > 0)
		KB2:
			DebugInput.simulate_key(KEY_LEFT, direction < 0)
			DebugInput.simulate_key(KEY_RIGHT, direction > 0)
		_:
			DebugInput.simulate_joy_axis(_pad_of(device), JOY_AXIS_LEFT_X, float(direction))


## Pulsa o suelta el boton de saltar o de atacar de un dispositivo.
func _press_button(device: String, button: StringName, pressed: bool) -> void:
	var jump: bool = button == &"jump"
	match device:
		KB1:
			if jump:
				DebugInput.simulate_key(KEY_SPACE, pressed)
			else:
				var viewport: Viewport = get_viewport()
				DebugInput.simulate_mouse_button(
					viewport,
					viewport.get_visible_rect().get_center(),
					MOUSE_BUTTON_LEFT,
					pressed,
				)
		KB2:
			DebugInput.simulate_key(KEY_CTRL if jump else KEY_C, pressed)
		_:
			DebugInput.simulate_joy_button(
				_pad_of(device),
				JOY_BUTTON_A if jump else JOY_BUTTON_X,
				pressed,
			)


func _pad_of(device: String) -> int:
	return device.trim_prefix("PAD").to_int()


## Nombre del dispositivo de este PC que maneja a ese jugador.
func _device_of(player_id: int) -> String:
	if not PlayerRegistry.is_local(player_id):
		return ""
	var local_index: int = PlayerRegistry.get_local_index(player_id)
	return InputRouter.device_name(
		_router.get_device_kind(local_index),
		_router.get_device_id(local_index),
	)


func _player_of(device: String) -> int:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if _device_of(player_id) == device:
			return player_id
	return PlayerRegistry.NO_PLAYER

# --- Consultas y condiciones ---


func _title() -> String:
	return _room.get_text(0, ArenaRoom.TEXT_TITLE)


func _subtitle() -> String:
	return _room.get_text(0, ArenaRoom.TEXT_SUBTITLE)


## Lo que dice el numero de dano de un jugador, o "" si no tiene.
func _mark_of(player_id: int) -> String:
	var index: int = 0
	for other: int in _spawner.get_spawned_ids():
		if MatchState.get_percent(other) <= 0.0:
			continue
		if other == player_id:
			var marks: PackedStringArray = _room.get_mark_texts()
			return marks[index] if index < marks.size() else ""
		index += 1
	return ""


func _title_is(text: String) -> bool:
	return _title() == text


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _device_plays(device: String, player_id: int) -> bool:
	return _player_of(device) == player_id


func _is_spawned(player_id: int) -> bool:
	return _spawner.get_stickman(player_id) != null


func _everyone_spawned() -> bool:
	return (
		PlayerRegistry.get_player_count() > 0
		and _spawner.get_spawned_ids() == PlayerRegistry.get_player_ids()
	)


func _color_is(player_id: int, color_id: int) -> bool:
	return PlayerRegistry.get_color_id(player_id) == color_id


func _crate_hits_are(count: int) -> bool:
	return _arena.crate_hits == count


func _arena_ko_count_is(count: int) -> bool:
	return _arena.ko_count == count


## `or_later`: vale tambien si la fase ya paso de largo (LOADING dura un tick en este PC).
func _is_phase(phase: int, or_later: bool) -> bool:
	if or_later:
		return MatchState.phase != MatchState.Phase.LOBBY
	return MatchState.phase == phase


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

# --- Senales ---


func _on_join_refused(_kind: InputRouter.DeviceKind, _device_id: int) -> void:
	_refused += 1


func _on_hit_committed(commit: Protocol.HitCommit) -> void:
	_commit_percent = Protocol.tenths_to_percent(commit.percent_tenths)
	if _commit_percent >= ArenaLobby.ELIMINATION_PERCENT and _commit_tick < 0:
		_commit_tick = _tick


func _on_phase_changed(_phase: int, _previous: int) -> void:
	_phase_log.append(MatchState.describe())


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
				"tiempo agotado esperando %s: fase %s, registro '%s', colores '%s', enlaces '%s', nodos '%s', rotulo '%s', aviso '%s'"
				% [
					what,
					MatchState.describe(),
					PlayerRegistry.describe(),
					PlayerRegistry.describe_colors(),
					_router.describe(),
					_spawner.describe(),
					_title(),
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
	for key: Key in [
		KEY_A,
		KEY_D,
		KEY_SPACE,
		KEY_LEFT,
		KEY_RIGHT,
		KEY_ENTER,
		KEY_CTRL,
		KEY_C,
		KEY_BACKSPACE,
		KEY_TAB,
		KEY_ESCAPE,
		KEY_F7,
	]:
		DebugInput.simulate_key(key, false)
	for device: int in [0, 1, 2, 5, DRIFT_DEVICE]:
		DebugInput.release_joy(device)
	var viewport: Viewport = get_viewport()
	DebugInput.release_mouse(viewport, viewport.get_visible_rect().get_center())
	metrics["problems"] = _problems.size()
	metrics["rescues"] = _arena.rescues if _arena != null else -1
	finish(_problems.is_empty(), "; ".join(_problems))
