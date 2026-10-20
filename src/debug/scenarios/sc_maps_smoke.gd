extends Scenario
## Humo de TODO el catalogo de mapas de datos, por el camino del juego de verdad: Main, RoundFlow,
## LevelLoader (que construye cada mapa desde su LevelDef), TrapAuthority (sus piezas), FxRig (el
## fondo del tema), la camara de grupo y las reglas de partida. Quien anade un mapa no toca este
## archivo: entra solo en el recorrido.
##
##   sin argumentos de red   RECORRIDO. Cuatro jugadores en este PC (KB1, KB2 y dos mandos) juegan
##                           una partida por rondas con un mapa del catalogo por ronda, en orden. En
##                           cada mapa: se carga rapido el nivel anunciado y solo ese; aparecen los
##                           cuatro, cada uno en un punto de aparicion distinto; pasada la cuenta
##                           atras y PLAY_TICKS de ronda siguen los cuatro de pie y derechos donde
##                           aparecieron, dentro de la zona de muerte y a la vista de la camara de
##                           grupo, con 0 % de dano, todas las vidas y ningun KO ni golpe de trampa;
##                           el fondo lleva el matiz y el momento del viaje de la corona del tema
##                           del mapa (ThemeStory, docs/LORE.md). Al volver al lobby el arbol
##                           tiene los mismos nodos que tras una partida de calentamiento: cambiar de
##                           mapa no deja nada colgando.
##                           Semilla 1: todos los mapas. Semilla 100 + N: solo los del tema N
##                           (LevelTheme.Id), para repartir el recorrido en varias corridas cuando
##                           el catalogo crezca. Un tema sin mapas termina bien, sin hacer nada.
##   semilla 1000 + id       CAPTURA de ese mapa (con -Visual): una partida en el, y el escenario
##                           termina a los --shot-ms de ronda (por defecto 2550: con el ciclo normal
##                           de los fantasmas se ven todos). --markers dibuja ademas las apariciones
##                           y el contorno de las piezas.
##   --host / --join=...     ROTACION en red (par maps_smoke/rotation): anfitrion y cliente, un
##                           jugador cada uno, juegan cuatro partidas por rondas con cuatro reglas
##                           (en orden sin el clasico, al azar dentro de Halloween, al azar entre
##                           todos menos el bosque, y un mapa concreto). En cada ronda los dos cargan
##                           el nivel anunciado, y las listas de niveles y de opciones deben salir
##                           iguales en los dos procesos (las compara tools\run_net_pair.ps1).
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1800
const THEME_SEED_BASE: int = 100
const SHOT_SEED_BASE: int = 1000
const LOCAL_PLAYERS: int = 4
## Ticks de ronda (ya en PLAYING) antes de mirar como esta cada jugador.
const PLAY_TICKS: int = 150
const NET_PLAY_TICKS: int = 60
const LOBBY_TICKS: int = 30
## Lo que se espera tras pedir un cambio de opciones antes de pedir el siguiente (cada peticion
## parte de lo que hay aplicado).
const OPTION_TICKS: int = 6
const LINGER_TICKS: int = 240
## Lo que duran ROUND_END y MATCH_END en la prueba (en el juego, 3 s): solo es espera.
const SHORT_PAUSE_MS: int = 150
const NET_PAUSE_MS: int = 500
## Rondas por partida en el recorrido: el numero de ronda viaja en un byte.
const MAX_ROUNDS_PER_MATCH: int = 100
const WARMUP_ROUNDS: int = 2
const DEFAULT_SHOT_MS: int = 2550
const SHOT_TIMEOUT_TICKS: int = 2400
## Los mismos umbrales con los que levels_all da por bueno "de pie y derecho".
const MAX_HEIGHT_ERROR: float = 5.0
const MAX_CHEST_TILT: float = 0.15
const PEAK_SEPARATION: float = 6.0
const MAX_LOAD_MS: float = 50.0
## Lo mas que puede haberse apartado un jugador, en horizontal, del punto en el que aparecio (px).
const MAX_SPAWN_DRIFT: float = 48.0
## Rondas de cada partida de la rotacion en red.
const NET_ROUNDS: Array[int] = [4, 3, 3, 2]
const KEYS: Array[Key] = [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _loader: LevelLoader = null
var _options: LobbyOptions = null
var _camera: CameraRig = null
var _traps: TrapAuthority = null
var _rig: FxRig = null
var _world: Node = null
var _role: String = "local"
var _tick: int = 0
var _leaving: bool = false
var _problems: PackedStringArray = PackedStringArray()
## Mapas del recorrido en curso y por cual va.
var _tour: PackedInt32Array = PackedInt32Array()
var _tour_index: int = 0
var _ko_count: int = 0
var _invalid: bool = false
var _max_separation: float = 0.0
var _max_load_ms: float = 0.0
var _max_height_error: float = 0.0
var _max_tilt: float = 0.0
var _max_drift: float = 0.0
var _maps_checked: int = 0
var _world_nodes: Array[int] = []
## Lo que se compara entre procesos en la rotacion en red.
var _level_log: PackedStringArray = PackedStringArray()
var _loaded_log: PackedStringArray = PackedStringArray()
var _options_log: PackedStringArray = PackedStringArray()
var _playing_rounds: int = 0
var _lobby_returns: int = 0


func max_ticks() -> int:
	if _is_shot_seed():
		return SHOT_TIMEOUT_TICKS
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		return 14400
	# Por mapa: cuenta atras (3 s), la ronda y las esperas; mas el calentamiento y lo fijo.
	var maps: int = _get_tour_ids().size() + WARMUP_ROUNDS
	return maps * (360 + PLAY_TICKS + 120) + 1200


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_loader = _main.get_level_loader()
	_options = _main.get_lobby_options()
	_camera = _main.get_node("CameraRig") as CameraRig
	_traps = _main.get_node("TrapAuthority") as TrapAuthority
	_rig = _main.get_node("FxRig") as FxRig
	_world = _main.get_node("World")
	MatchState.phase_changed.connect(_on_phase_changed)
	NetManager.session_ended.connect(_on_session_ended)
	_main.get_referee().ko_decided.connect(_on_ko)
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
		_run_net_host()
	elif _role == "client":
		_run_net_client()
	elif _is_shot_seed():
		_run_shot()
	else:
		_run_tour()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	for player_id: int in _spawner.get_spawned_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman != null:
			_invalid = _invalid or stickman.has_invalid_state()
			_max_separation = maxf(_max_separation, stickman.get_max_joint_separation())
	stepped.emit()

# --- Recorrido (un proceso) ---


func _run_tour() -> void:
	_flow.round_end_ms = SHORT_PAUSE_MS
	_flow.match_end_ms = SHORT_PAUSE_MS
	# Como en el juego de verdad: durante la ronda la camara sigue al grupo.
	_camera.set_auto_group(true)
	var ids: PackedInt32Array = _get_tour_ids()
	metrics["maps"] = ids.size()
	metrics["theme"] = _get_tour_theme_name()
	if ids.is_empty():
		# Un tema que aun no tiene mapas: nada que recorrer.
		_close()
		return
	await _join_local_players(LOCAL_PLAYERS)
	# Calentamiento: lo que se crea una sola vez (la primera partida, la primera ronda siguiente)
	# no cuenta como "nodos que crecen".
	var warmup: PackedInt32Array = PackedInt32Array()
	for index: int in WARMUP_ROUNDS:
		warmup.append(ids[index % ids.size()])
	await _play_tour_match(warmup, false)
	var nodes_before: int = _count_nodes(get_tree().root)
	var orphans_before: int = _count_orphans()
	var from: int = 0
	while from < ids.size():
		var chunk: PackedInt32Array = ids.slice(from, from + MAX_ROUNDS_PER_MATCH)
		await _play_tour_match(chunk, true)
		from += chunk.size()
	var nodes_after: int = _count_nodes(get_tree().root)
	var orphans_after: int = _count_orphans()
	metrics["maps_checked"] = _maps_checked
	metrics["tree_nodes_before"] = nodes_before
	metrics["tree_nodes_after"] = nodes_after
	metrics["orphans_before"] = orphans_before
	metrics["orphans_after"] = orphans_after
	metrics["world_nodes_per_map"] = _world_nodes
	metrics["load_ms_max"] = snappedf(_max_load_ms, 0.01)
	metrics["stand_height_error_px"] = snappedf(_max_height_error, 0.01)
	metrics["stand_chest_tilt_rad"] = snappedf(_max_tilt, 0.001)
	metrics["spawn_drift_px"] = snappedf(_max_drift, 0.1)
	metrics["joint_separation_px"] = snappedf(_max_separation, 0.01)
	metrics["ko_count"] = _ko_count
	_expect(
		_maps_checked == ids.size(),
		"se revisaron %d mapas de %d" % [_maps_checked, ids.size()],
	)
	_expect(
		nodes_after == nodes_before,
		"el arbol paso de %d a %d nodos tras recorrer los mapas" % [nodes_before, nodes_after],
	)
	_expect(
		orphans_after <= orphans_before,
		"los nodos huerfanos pasaron de %d a %d" % [orphans_before, orphans_after],
	)
	_expect(not _invalid, "algun stickman tuvo un estado invalido")
	_expect(
		_max_separation <= PEAK_SEPARATION,
		"pico de separacion de articulaciones: %.2f px" % _max_separation,
	)
	_expect(_ko_count == 0, "hubo %d KO" % _ko_count)
	_close()


## Una partida con un mapa de `ids` por ronda. `checked`: se revisa cada mapa (el calentamiento, no).
func _play_tour_match(ids: PackedInt32Array, checked: bool) -> void:
	_tour = ids
	_tour_index = 0
	_ready_own_players()
	await _wait_until(PlayerRegistry.are_all_ready, WAIT_TICKS, "que todos esten listos")
	_flow.rounds_per_match = ids.size()
	_expect(
		_flow.host_start_match(ids[0], _next_tour_level),
		"no se pudo empezar la partida en el mapa %d" % ids[0],
	)
	for index: int in ids.size():
		var level_id: int = ids[index]
		await _wait_until(
			_is_round_in.bind(index + 1, MatchState.Phase.COUNTDOWN),
			WAIT_TICKS,
			"la cuenta atras del mapa %d" % level_id,
		)
		_check_loaded(level_id)
		await _wait_until(
			_is_round_in.bind(index + 1, MatchState.Phase.PLAYING),
			WAIT_TICKS,
			"la ronda del mapa %d" % level_id,
		)
		await _wait(PLAY_TICKS)
		if checked:
			_check_players(level_id)
			_maps_checked += 1
		_expect(_flow.host_end_round(), "no se pudo cerrar la ronda del mapa %d" % level_id)
	var returns: int = _lobby_returns
	await _wait_until(_lobby_returns_are.bind(returns + 1), WAIT_TICKS, "volver al lobby")
	await _wait(LOBBY_TICKS)


## El nivel de la ronda siguiente del recorrido (lo pide RoundFlow al cargarla).
func _next_tour_level() -> int:
	_tour_index += 1
	return _tour[_tour_index] if _tour_index < _tour.size() else LevelLoader.NO_LEVEL


## Recien cargado: es el mapa que toca, solo ese, tardo poco y lleva el fondo de su tema.
func _check_loaded(level_id: int) -> void:
	var def: LevelDef = LevelCatalog.get_def(level_id)
	var label: String = "mapa %d (%s)" % [level_id, def.display_name if def != null else "?"]
	var level: Level = _loader.get_level()
	_expect(
		MatchState.level_id == level_id and _loader.get_level_id() == level_id,
		"%s: se anuncio el %d y esta cargado el %d"
		% [label, MatchState.level_id, _loader.get_level_id()],
	)
	if level == null or def == null:
		_problems.append("%s: no hay nivel cargado" % label)
		return
	_expect(
		level.display_name == def.display_name,
		"%s: se llama '%s'" % [label, level.display_name],
	)
	_expect(
		_world.get_node("LevelSlot").get_child_count() == 1,
		"%s: hay %d niveles en el mundo" % [label, _world.get_node("LevelSlot").get_child_count()],
	)
	_max_load_ms = maxf(_max_load_ms, _loader.get_last_load_ms())
	_expect(
		_loader.get_last_load_ms() <= MAX_LOAD_MS,
		"%s: tardo %.1f ms en cargarse" % [label, _loader.get_last_load_ms()],
	)
	_expect(
		_traps.get_traps().size() == def.pieces.size(),
		"%s: %d piezas vivas de %d" % [label, _traps.get_traps().size(), def.pieces.size()],
	)
	var design: BackdropDesign = _rig.get_backdrop().get_design()
	_expect(
		design != null and design.center_color == LevelTheme.get_center_color(def.get_theme_id()),
		"%s: el fondo no lleva el matiz de su tema" % label,
	)
	_expect(
		_rig.get_backdrop().get_story().get_theme() == def.get_theme_id(),
		"%s: el fondo no cuenta el momento del viaje de su tema (docs/LORE.md)" % label,
	)
	_world_nodes.append(_count_nodes(_world.get_node("LevelSlot")))


## Con la ronda en juego: los cuatro siguen vivos, de pie y donde aparecieron.
func _check_players(level_id: int) -> void:
	var label: String = "mapa %d (%s)" % [level_id, LevelLoader.get_level_name(level_id)]
	var level: Level = _loader.get_level()
	if level == null:
		return
	var spawned: PackedInt32Array = _spawner.get_spawned_ids()
	_expect(
		spawned.size() == LOCAL_PLAYERS,
		"%s: hay %d jugadores en el mundo (%s)" % [label, spawned.size(), _spawner.describe()],
	)
	var points: Array[SpawnPoint] = level.get_spawn_points()
	var taken: Array[bool] = []
	taken.resize(points.size())
	taken.fill(false)
	var view: Rect2 = _camera.get_view_rect()
	for player_id: int in spawned:
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			_problems.append("%s: el jugador %d no tiene stickman" % [label, player_id])
			continue
		var who: String = "%s, jugador %d" % [label, player_id]
		var center: Vector2 = stickman.get_center()
		_expect(level.blast_rect.has_point(center), "%s: fuera de la zona de muerte" % who)
		_expect(view.has_point(center), "%s: la camara de grupo no lo ve" % who)
		var problem: String = _get_stand_problem(stickman, level)
		_expect(problem.is_empty(), "%s: %s" % [who, problem])
		# Sigue sobre su punto de aparicion, y cada punto lo ocupa uno solo.
		var nearest: int = -1
		var drift: float = INF
		for index: int in points.size():
			var offset: float = absf(points[index].global_position.x - center.x)
			if offset < drift and absf(points[index].global_position.y - center.y) < 120.0:
				drift = offset
				nearest = index
		if nearest < 0 or drift > MAX_SPAWN_DRIFT:
			_problems.append("%s: no esta en ningun punto de aparicion (%s)" % [who, center])
		else:
			_max_drift = maxf(_max_drift, drift)
			_expect(not taken[nearest], "%s: comparte el punto %d con otro" % [who, nearest])
			taken[nearest] = true
		_expect(
			is_zero_approx(MatchState.get_percent(player_id)),
			"%s: tiene %.1f %% de dano" % [who, MatchState.get_percent(player_id)],
		)
		_expect(
			MatchState.get_stocks(player_id) == MatchState.stocks_per_player,
			"%s: le quedan %d vidas" % [who, MatchState.get_stocks(player_id)],
		)
	_expect(
		_traps.hit_log.is_empty() and _traps.touches_sent == 0,
		"%s: alguna trampa toco a alguien (%s)" % [label, " ".join(_traps.hit_log)],
	)


## Por que un stickman no esta "de pie y derecho"; "" si lo esta.
func _get_stand_problem(stickman: Stickman, level: Level) -> String:
	if not stickman.is_grounded():
		return "no esta en el suelo"
	var height_error: float = absf(stickman.get_ground_distance() - CONFIG.stand_height)
	_max_height_error = maxf(_max_height_error, height_error)
	if height_error > MAX_HEIGHT_ERROR:
		return "tiene la cadera a %.1f px de su altura" % height_error
	var tilt: float = absf(
		angle_difference(0.0, stickman.segments[Segment.Id.CHEST].global_rotation)
	)
	_max_tilt = maxf(_max_tilt, tilt)
	if tilt > MAX_CHEST_TILT:
		return "tiene el pecho inclinado %.2f rad" % tilt
	var center: Vector2 = stickman.get_center()
	for piece: Level.Piece in level.get_pieces():
		if piece.rect.has_point(center):
			return "tiene la cadera dentro de '%s'" % piece.label
	return ""

# --- Captura de un mapa ---


func _run_shot() -> void:
	var level_id: int = seed_value - SHOT_SEED_BASE
	if not LevelLoader.has_level(level_id):
		finish(false, "la semilla %d pide un mapa que no existe" % seed_value)
		return
	metrics["level_id"] = level_id
	metrics["level_name"] = LevelLoader.get_level_name(level_id)
	await _join_local_players(LOCAL_PLAYERS)
	_ready_own_players()
	await _wait_until(PlayerRegistry.are_all_ready, WAIT_TICKS, "que todos esten listos")
	_expect(_flow.host_start_match(level_id), "no se pudo empezar la partida")
	await _wait_until(
		_is_round_in.bind(1, MatchState.Phase.COUNTDOWN),
		WAIT_TICKS,
		"la cuenta atras",
	)
	if CmdArgs.has_flag("markers") and _loader.get_level() != null:
		_loader.get_level().debug_draw_markers = true
	var shot_ms: int = CmdArgs.get_int("shot-ms", DEFAULT_SHOT_MS)
	await _wait_until(_round_time_is.bind(0), WAIT_TICKS, "que empiece la ronda")
	# La ayuda de prueba tapa el mapa: en la captura no hace falta.
	for node: Node in _main.find_children("*", "DebugOverlay", true, false):
		(node as CanvasItem).visible = false
	await _wait_until(_round_time_is.bind(shot_ms), WAIT_TICKS, "la hora de la captura")
	metrics["shot_ms"] = NetManager.now_ms() - MatchState.start_time_ms
	_leaving = true
	finish(_problems.is_empty(), "; ".join(_problems))

# --- Rotacion en red (dos procesos) ---


func _run_net_host() -> void:
	_flow.round_end_ms = NET_PAUSE_MS
	_flow.match_end_ms = NET_PAUSE_MS
	await _join_local_players(1)
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "el jugador del cliente")
	var maps: PackedInt32Array = LevelCatalog.get_map_ids()
	var woods: PackedInt32Array = LevelCatalog.get_theme_levels(LevelTheme.Id.WOODS)
	var halloween: PackedInt32Array = LevelCatalog.get_theme_levels(LevelTheme.Id.HALLOWEEN)
	_expect(woods.size() >= 2 and halloween.size() >= 2, "faltan mapas del bosque o de Halloween")
	# 1. En orden y sin el clasico: los mapas de datos, uno por ronda y por numero.
	_options.request_set_theme_choice(LevelPicker.THEME_ORDER)
	await _wait(OPTION_TICKS)
	_options.request_set_theme_excluded(LevelTheme.Id.CLASSIC, true)
	await _wait(OPTION_TICKS)
	_expect(
		_options.theme_choice == LevelPicker.THEME_ORDER
		and _options.excluded_themes == 1 << LevelTheme.Id.CLASSIC,
		"el host no pudo elegir 'en orden' sin el clasico",
	)
	var played: PackedInt32Array = await _play_net_match(NET_ROUNDS[0])
	_expect(
		played == maps.slice(0, NET_ROUNDS[0]),
		"en orden salieron %s y se esperaban %s" % [played, maps.slice(0, NET_ROUNDS[0])],
	)
	# 2. Al azar dentro de un tema: solo mapas de Halloween, nunca el mismo dos veces seguidas.
	_options.request_set_theme_choice(LevelTheme.Id.HALLOWEEN)
	await _wait(OPTION_TICKS)
	var previous: int = played[played.size() - 1]
	played = await _play_net_match(NET_ROUNDS[1])
	for level_id: int in played:
		_expect(halloween.has(level_id), "en Halloween salio el nivel %d" % level_id)
		_expect(level_id != previous, "al azar salio dos veces seguidas el nivel %d" % level_id)
		previous = level_id
	# 3. Al azar entre todos, con el bosque fuera (y el clasico otra vez dentro).
	_options.request_set_theme_choice(LevelPicker.THEME_ALL)
	await _wait(OPTION_TICKS)
	_options.request_set_theme_excluded(LevelTheme.Id.CLASSIC, false)
	await _wait(OPTION_TICKS)
	_options.request_set_theme_excluded(LevelTheme.Id.WOODS, true)
	await _wait(OPTION_TICKS)
	_expect(
		_options.theme_choice == LevelPicker.THEME_ALL
		and _options.excluded_themes == 1 << LevelTheme.Id.WOODS,
		"el host no pudo elegir 'todos' sin el bosque",
	)
	played = await _play_net_match(NET_ROUNDS[2])
	for level_id: int in played:
		_expect(not woods.has(level_id), "con el bosque fuera salio el nivel %d" % level_id)
		_expect(level_id != previous, "al azar salio dos veces seguidas el nivel %d" % level_id)
		previous = level_id
	# 4. Un mapa concreto: todas las rondas en el, diga lo que diga la lista.
	_options.request_set_level_choice(woods[1])
	await _wait(OPTION_TICKS)
	played = await _play_net_match(NET_ROUNDS[3])
	for level_id: int in played:
		_expect(level_id == woods[1], "con el mapa %d elegido salio el %d" % [woods[1], level_id])
	await _wait(LOBBY_TICKS)
	_record_net_final()
	await _wait_until(_no_peers, WAIT_TICKS, "que se vaya el cliente")
	_expect(NetManager.mode == NetManager.Mode.HOSTING, "el host dejo de hostear")
	_close()


## (Host) Una partida de `rounds` rondas con la regla elegida. Devuelve los niveles jugados.
func _play_net_match(rounds: int) -> PackedInt32Array:
	var played: PackedInt32Array = PackedInt32Array()
	await _wait(LOBBY_TICKS)
	_ready_own_players()
	await _wait_until(PlayerRegistry.are_all_ready, WAIT_TICKS, "que todos esten listos")
	_flow.rounds_per_match = rounds
	_options_log.append(_describe_options())
	_expect(
		_flow.host_start_match(_options.host_pick_level(), _options.host_pick_level),
		"el host no pudo empezar la partida",
	)
	for index: int in rounds:
		var seen: int = _playing_rounds
		await _wait_until(
			_playing_rounds_are.bind(seen + 1),
			WAIT_TICKS,
			"la ronda %d" % (index + 1),
		)
		played.append(MatchState.level_id)
		await _wait(NET_PLAY_TICKS)
		_expect(_flow.host_end_round(), "el host no pudo cerrar la ronda")
	var returns: int = _lobby_returns
	await _wait_until(_lobby_returns_are.bind(returns + 1), WAIT_TICKS, "volver al lobby")
	return played


func _run_net_client() -> void:
	await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_local_players(1)
	for rounds: int in NET_ROUNDS:
		_ready_own_players()
		for index: int in rounds:
			var seen: int = _playing_rounds
			await _wait_until(_playing_rounds_are.bind(seen + 1), WAIT_TICKS * 2, "una ronda")
			if index == 0:
				_options_log.append(_describe_options())
		var returns: int = _lobby_returns
		await _wait_until(_lobby_returns_are.bind(returns + 1), WAIT_TICKS, "volver al lobby")
		await _wait_until(_nobody_is_ready, WAIT_TICKS, "que nadie quede listo en el lobby")
	await _wait(LOBBY_TICKS)
	_record_net_final()
	await _wait(LINGER_TICKS)
	_close()


func _record_net_final() -> void:
	metrics["level_log"] = " ".join(_level_log)
	metrics["loaded_log"] = " | ".join(_loaded_log)
	metrics["options_log"] = " | ".join(_options_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["rounds"] = _playing_rounds
	metrics["load_ms_max"] = snappedf(_max_load_ms, 0.01)
	var total: int = 0
	for rounds: int in NET_ROUNDS:
		total += rounds
	_expect(_playing_rounds == total, "se jugaron %d rondas de %d" % [_playing_rounds, total])
	_expect(_ko_count == 0, "hubo %d KO" % _ko_count)


## Lo elegido en el lobby tal como lo ve este proceso: lista, nivel y temas excluidos.
func _describe_options() -> String:
	return "%s/%s/x%d" % [
		_options.get_theme_choice_name(),
		_options.get_level_choice_name(),
		_options.excluded_themes,
	]

# --- Senales ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING:
		_level_log.append("r%d:l%d" % [MatchState.round_number, MatchState.level_id])
	elif phase == MatchState.Phase.COUNTDOWN:
		# El nivel que este proceso tiene cargado de verdad al empezar la cuenta atras.
		var level: Level = _loader.get_level()
		_loaded_log.append(
			"%d:%s" % [_loader.get_level_id(), level.display_name if level != null else "-"]
		)
		_max_load_ms = maxf(_max_load_ms, _loader.get_last_load_ms())
		if _role != "local":
			_expect(
				_loader.get_level_id() == MatchState.level_id,
				"ronda %d: se anuncio el nivel %d y esta cargado el %d"
				% [MatchState.round_number, MatchState.level_id, _loader.get_level_id()],
			)
	elif phase == MatchState.Phase.PLAYING:
		_playing_rounds += 1
	elif phase == MatchState.Phase.LOBBY:
		_lobby_returns += 1


func _on_ko(_ko: Protocol.KoEvent) -> void:
	_ko_count += 1


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()

# --- Jugadores y condiciones ---


## Mapas que recorre esta corrida: todos, o los del tema que diga la semilla.
func _get_tour_ids() -> PackedInt32Array:
	var theme: int = seed_value - THEME_SEED_BASE
	if LevelTheme.is_valid(theme) and theme != LevelTheme.Id.CLASSIC:
		return LevelCatalog.get_theme_levels(theme)
	return LevelCatalog.get_map_ids()


func _get_tour_theme_name() -> String:
	var theme: int = seed_value - THEME_SEED_BASE
	if LevelTheme.is_valid(theme) and theme != LevelTheme.Id.CLASSIC:
		return String(LevelTheme.get_key(theme))
	return "todos"


func _is_shot_seed() -> bool:
	return seed_value >= SHOT_SEED_BASE


## Entra con `count` dispositivos de este proceso: KB1, KB2 y mandos.
func _join_local_players(count: int) -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if count >= 2:
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	for pad: int in maxi(count - 2, 0):
		_expect(
			_join.join_device(InputRouter.DeviceKind.PAD, pad),
			"un mando no pudo pedir su jugador",
		)
	await _wait_until(_own_players_are.bind(count), WAIT_TICKS, "tener jugador en el registro")


func _ready_own_players() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _nobody_is_ready() -> bool:
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.is_ready(player_id):
			return false
	return true


func _is_round_in(round_number: int, phase: int) -> bool:
	return MatchState.round_number == round_number and MatchState.phase == phase


func _round_time_is(elapsed_ms: int) -> bool:
	return (
		MatchState.phase == MatchState.Phase.PLAYING
		and NetManager.now_ms() - MatchState.start_time_ms >= elapsed_ms
	)


func _playing_rounds_are(count: int) -> bool:
	return _playing_rounds >= count


func _lobby_returns_are(count: int) -> bool:
	return _lobby_returns >= count


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


func _count_orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)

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
				"tiempo agotado esperando %s: fase %s, registro '%s', nodos '%s', niveles '%s'"
				% [
					what,
					MatchState.describe(),
					PlayerRegistry.describe(),
					_spawner.describe(),
					" ".join(_level_log),
				],
			)
		waited += 1
		await stepped


func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	for key: Key in KEYS:
		DebugInput.simulate_key(key, false)
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
