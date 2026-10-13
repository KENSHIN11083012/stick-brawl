extends Scenario
## Cierre de la Fase 9: menus, resultados, opciones y navegacion por mando, por el camino de verdad del
## juego (Main con la sala de entrada, ArenaLobby, RoundFlow, MatchReferee, GameFeel). Tres jugadores
## en la sala (KB1, KB2 y un mando) y, en orden:
##   1. Navegacion SOLO con el mando (cruceta, A, B y Start): Start abre el menu de la sala, abajo lleva
##      a Opciones, A entra, abajo y derecha cambian el volumen de la musica, un stick con desvio no
##      cambia nada, "Controles" se abre con A y se cierra con B (solo la tabla), B sale de las opciones
##      (que se guardan en el archivo de ajustes) y B cierra el menu. Siempre hay una entrada con el foco.
##   2. Persistencia: lo guardado en el archivo es lo que vuelve a leer Settings tras "reiniciar" (se
##      cambia un valor en memoria y se relee), y el archivo dice lo mismo que la pantalla.
##   3. Tres ciclos completos sala > partida > resultados > sala. En cada uno empieza la partida el
##      host al eliminar a un amigo en la sala, los otros dos pierden su unica vida (el KO final lleva la
##      camara lenta), la pantalla de resultados dice "GANADOR | nombre" con la corona y el color del que
##      gana, y de vuelta en la sala (todos al 0 %, la corona en su dueno) se cuentan los nodos de TODO el
##      arbol y los huerfanos de Godot: tras el primer ciclo (que crea lo que se crea una sola vez) no
##      puede crecer ninguno de los dos (ni el numero de objetos de Godot).
## Semillas 101 a 103: capturas (la pantalla de resultados; las opciones con el mando; la tabla de
## controles con el mando). Con ellas el guion para al llegar a la pantalla.
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1500
const KEY_TICKS: int = 6
const GAP_TICKS: int = 8
const REACT_TICKS: int = 30
const LAND_TICKS: int = 240
const PAD_DEVICE: int = 5
const DRIFT_VALUE: float = -0.88
const DRIFT_TICKS: int = 60
const STAND_SPEED: float = 40.0
const STAND_HEAD_ABOVE: float = 40.0
const PLAYERS: int = 3
const CYCLES: int = 3
const SHORT_PAUSE_MS: int = 1000
const BELOW_BLAST: float = 60.0
## Tras volver a la sala se espera a que se apaguen las particulas y los sonidos antes de contar.
const SETTLE_TICKS: int = 420
const MUSIC_START: int = 70
const MUSIC_AFTER_PAD: int = 80
const SETTINGS_FILE: String = "settings/ui_cycle.cfg"

var _main: Main = null
var _arena: ArenaLobby = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _flow: RoundFlow = null
var _referee: MatchReferee = null
var _world: Node = null
var _menu: LobbyMenu = null
var _tick: int = 0
var _path: String = ""
var _phase_log: PackedStringArray = PackedStringArray()
var _problems: PackedStringArray = PackedStringArray()
var _unfocused_ticks: int = 0
var _watch_focus: bool = false
var _counts: Array[Dictionary] = []
## Huerfanos de Godot al abrir la sala, antes de que nadie haga nada.
var _orphans_at_start: int = 0


func max_ticks() -> int:
	return 16000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_main.arena_enabled = true
	_flow = _main.get_round_flow()
	_flow.round_end_ms = SHORT_PAUSE_MS
	_flow.match_end_ms = SHORT_PAUSE_MS
	_referee = _main.get_referee()
	_referee.stocks_per_player = 1
	GameFeel.slowmo_enabled = true
	_path = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(SETTINGS_FILE)
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)
	Settings.boot(_path)
	_main.start_from_args()
	_arena = _main.get_arena()
	if _arena == null:
		finish(false, "con el vestibulo encendido, Main no crea ArenaLobby")
		return
	_menu = _arena.get_menu()
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_world = _main.get_node("World")
	MatchState.phase_changed.connect(_on_phase_changed)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	if _watch_focus and _menu.is_open() and _menu.get_focused_count() != 1:
		_unfocused_ticks += 1
	stepped.emit()

# --- Guion ---


func _run() -> void:
	_orphans_at_start = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	await _join_players()
	if seed_value == 101:
		await _play_cycle(0)
		_close()
		return
	await _check_pad_navigation()
	if seed_value >= 102:
		_close()
		return
	_check_persistence()
	for cycle: int in CYCLES:
		await _play_cycle(cycle)
	_check_no_growth()
	_close()


## KB1, KB2 y un mando entran en la sala y quedan de pie.
func _join_players() -> void:
	await _wait(REACT_TICKS)
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), WAIT_TICKS, "KB1")
	await _tap_key(KEY_ENTER)
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "KB2")
	DebugInput.simulate_joy_button_tap(PAD_DEVICE, JOY_BUTTON_A)
	await _wait_until(_players_are.bind(PLAYERS), WAIT_TICKS, "el mando")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que caigan")
	await _wait(LAND_TICKS)
	await _wait_settled()


## Menu de la sala, opciones y controles solo con el mando.
func _check_pad_navigation() -> void:
	_expect(Settings.get_value(Settings.MUSIC_VOLUME) == MUSIC_START, "la musica no empieza en 70")
	_watch_focus = true
	await _pad_tap(JOY_BUTTON_START)
	_expect(_menu.is_open(), "Start del mando no abre el menu de la sala")
	_expect(_router.suspended, "con el menu abierto los jugadores tienen entrada")
	_expect(_menu.get_focused_text() == LobbyMenu.TEXT_RESUME, "el foco no empieza en Seguir")
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	_expect(_menu.get_focused_text() == LobbyMenu.TEXT_OPTIONS, "la cruceta no lleva a Opciones")
	await _pad_tap(JOY_BUTTON_DPAD_UP)
	_expect(
		_menu.get_focused_text() == LobbyMenu.TEXT_RESUME,
		"la cruceta arriba no vuelve a Seguir",
	)
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	await _pad_tap(JOY_BUTTON_A)
	_expect(_menu.get_view_name() == "OPTIONS", "A no abre las opciones")
	var options: Options = _menu.get_options()
	_expect(options.get_focused_key() == Settings.MASTER_VOLUME, "las opciones no empiezan arriba")
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	_expect(options.get_focused_key() == Settings.MUSIC_VOLUME, "la cruceta no llega a la musica")
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	await _pad_tap(JOY_BUTTON_DPAD_RIGHT)
	_expect(
		Settings.get_value(Settings.MUSIC_VOLUME) == MUSIC_AFTER_PAD,
		"la cruceta derecha dejo la musica en %d" % Settings.get_value(Settings.MUSIC_VOLUME),
	)
	# Un stick con desvio (como el de Erick) manda "izquierda" sin parar: no cambia ningun valor ni
	# mueve el foco.
	DebugInput.simulate_joy_axis(PAD_DEVICE, JOY_AXIS_LEFT_X, DRIFT_VALUE)
	await _wait(DRIFT_TICKS)
	DebugInput.simulate_joy_axis(PAD_DEVICE, JOY_AXIS_LEFT_X, 0.0)
	_expect(
		Settings.get_value(Settings.MUSIC_VOLUME) == MUSIC_AFTER_PAD,
		"un stick con desvio cambio la musica a %d" % Settings.get_value(Settings.MUSIC_VOLUME),
	)
	_expect(options.get_focused_key() == Settings.MUSIC_VOLUME, "un stick con desvio movio el foco")
	if seed_value == 102:
		await _wait(30)
		return
	# Cuatro filas arriba (con vuelta): Volver y Controles. A abre la tabla; B cierra solo la tabla.
	for index: int in 4:
		await _pad_tap(JOY_BUTTON_DPAD_UP)
	_expect(options.get_focused_key() == Options.CONTROLS, "la cruceta no llega a Controles")
	await _pad_tap(JOY_BUTTON_A)
	_expect(options.get_controls().is_open(), "A en Controles no abre la tabla")
	_expect(options.get_focused_row_count() == 1, "con la tabla abierta no hay un solo foco")
	if seed_value == 103:
		await _wait(30)
		return
	await _pad_tap(JOY_BUTTON_B)
	_expect(not options.get_controls().is_open(), "B no cierra la tabla de controles")
	_expect(options.is_open() and _menu.is_open(), "B en la tabla cerro tambien las opciones")
	_expect(options.get_focused_key() == Options.CONTROLS, "al cerrar la tabla el foco no vuelve")
	# B sale de las opciones (y se guardan); otra B cierra el menu.
	await _pad_tap(JOY_BUTTON_B)
	_expect(
		_menu.get_view_name() == "LIST" and _menu.is_open(),
		"B en las opciones no vuelve a la lista",
	)
	_expect(
		_menu.get_focused_text() == LobbyMenu.TEXT_OPTIONS,
		"al volver el foco no esta en Opciones",
	)
	await _pad_tap(JOY_BUTTON_B)
	_expect(not _menu.is_open(), "B no cierra el menu")
	_expect(not _router.suspended, "al cerrar el menu los jugadores siguen sin entrada")
	_watch_focus = false
	_expect(
		_unfocused_ticks == 0,
		"el menu estuvo %d ticks sin una entrada con el foco" % _unfocused_ticks,
	)
	metrics["menu_unfocused_ticks"] = _unfocused_ticks
	await _wait(REACT_TICKS)


## Lo guardado es lo que vuelve a leer Settings al "reiniciar".
func _check_persistence() -> void:
	_expect(FileAccess.file_exists(_path), "salir de las opciones no guardo %s" % _path)
	var text: String = FileAccess.get_file_as_string(_path) if FileAccess.file_exists(_path) else ""
	_expect(
		text.contains("music_volume=%d" % MUSIC_AFTER_PAD),
		"el archivo no dice music_volume=80",
	)
	var shown: String = Settings.describe()
	Settings.set_value(Settings.MUSIC_VOLUME, 5)
	Settings.set_value(Settings.SFX_VOLUME, 5)
	Settings.reread()
	_expect(
		Settings.get_value(Settings.MUSIC_VOLUME) == MUSIC_AFTER_PAD,
		"tras reiniciar la musica es %d" % Settings.get_value(Settings.MUSIC_VOLUME),
	)
	_expect(
		Settings.describe() == shown,
		"tras reiniciar los ajustes son '%s'" % Settings.describe(),
	)
	metrics["settings_text"] = Settings.describe()

# --- Ciclos ---


## Sala > partida > resultados > sala, con `cycle` como ganador (un jugador distinto cada vez).
func _play_cycle(cycle: int) -> void:
	var winner: int = cycle
	var victim: int = (cycle + 1) % PLAYERS
	var log_before: int = _phase_log.size()
	_expect(_arena.host_eliminate(victim), "el ciclo %d no pudo eliminar a un amigo" % cycle)
	await _wait_until(_phase_is.bind(MatchState.Phase.COUNTDOWN), WAIT_TICKS, "la cuenta atras")
	await _wait_until(_phase_is.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "la ronda")
	_expect(_main.get_hud().visible, "en la partida no se ve el HUD")
	_expect(not _main.get_results().visible, "en la partida se ve el resultado")
	await _wait(60)
	# Los dos que no ganan se salen del nivel: el segundo KO decide la partida.
	for player_id: int in PlayerRegistry.get_player_ids():
		if player_id != winner:
			_throw_out(player_id)
	await _wait_until(_phase_is.bind(MatchState.Phase.MATCH_END), WAIT_TICKS, "los resultados")
	_expect(GameFeel.activations == cycle + 1, "la camara lenta: %s" % GameFeel.describe())
	_check_results(winner)
	if seed_value == 101 and cycle == 0:
		await _wait(40)
		_close()
		await parked
	await _wait_until(_phase_is.bind(MatchState.Phase.LOBBY), WAIT_TICKS, "volver a la sala")
	await _wait_until(_everyone_spawned, WAIT_TICKS, "que todos caigan otra vez en la sala")
	_expect(
		is_equal_approx(GameFeel.get_engine_scale(), 1.0) and not GameFeel.is_active(),
		"de vuelta en la sala el motor va a %f" % GameFeel.get_engine_scale(),
	)
	_expect(_arena.is_active(), "de vuelta no esta la sala")
	_expect(not _main.get_hud().visible, "de vuelta en la sala se ve el HUD de la partida")
	_expect(not _main.get_results().visible, "de vuelta en la sala se ve el resultado")
	_expect(
		MatchState.crown_player_id == winner,
		"la corona es del %d" % MatchState.crown_player_id,
	)
	for player_id: int in _spawner.get_spawned_ids():
		var has_crown: bool = Crown.find(_spawner.get_player_node(player_id)) != null
		_expect(
			has_crown == (player_id == winner),
			"en la sala el jugador %d %s corona" % [player_id, "lleva" if has_crown else "no lleva"],
		)
	var sequence: String = " > ".join(_phase_log.slice(log_before))
	_expect(
		sequence.contains("MATCH_END") and sequence.ends_with("LOBBY/r0/l-1"),
		"fases del ciclo %d: %s" % [cycle, sequence],
	)
	await _wait_settled()
	await _wait(SETTLE_TICKS)
	_counts.append(_measure())
	if cycle == 0:
		metrics["phase_log_cycle0"] = sequence


## La pantalla de resultados: GANADOR, el nombre, la corona y el color del que gana.
func _check_results(winner: int) -> void:
	var results: ResultsOverlay = _main.get_results()
	var expected: String = "%s | %s" % [
		ResultsOverlay.TEXT_WINNER,
		PlayerRegistry.get_player_name(winner),
	]
	_expect(
		MatchState.winner_id == winner,
		"gana el %d (se esperaba %d)" % [MatchState.winner_id, winner],
	)
	_expect(
		results.visible and results.get_text() == expected,
		"los resultados dicen '%s'" % results.get_text(),
	)
	_expect(results.is_crown_shown(), "los resultados no ensenan la corona")
	_expect(
		results
		.get_name_color()
		.is_equal_approx(StickmanView.boost(PlayerRegistry.get_color(winner))),
		"el nombre del ganador no va en su color",
	)
	var screen: Rect2 = Rect2(Vector2.ZERO, results.get_viewport_rect().size)
	for rect: Rect2 in results.get_text_rects():
		_expect(
			screen.encloses(rect),
			"un texto de los resultados se sale de la pantalla: %s" % rect,
		)


## Todo lo que podria crecer entre ciclos.
func _measure() -> Dictionary:
	return {
		"tree_nodes": _count_nodes(get_tree().root),
		"world_nodes": _count_nodes(_world),
		"ui_nodes": _count_nodes(_main.get_node("UI")),
		"monitor_nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"objects": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
	}


## El primer ciclo es el de calentar; los demas tienen que dejar exactamente lo mismo.
func _check_no_growth() -> void:
	metrics["counts_per_cycle"] = _counts
	metrics["orphans_at_start"] = _orphans_at_start
	if _counts.size() != CYCLES:
		_problems.append("se midieron %d ciclos" % _counts.size())
		return
	for cycle: int in range(1, CYCLES):
		for key: String in ["tree_nodes", "world_nodes", "ui_nodes", "monitor_nodes", "objects"]:
			var now: int = _counts[cycle][key]
			var first: int = _counts[0][key]
			_expect(
				now == first,
				"ciclo %d: %s %d (tras el ciclo 0, %d)" % [cycle, key, now, first],
			)
		var orphans: int = _counts[cycle]["orphans"]
		var first_orphans: int = _counts[0]["orphans"]
		_expect(
			orphans <= _orphans_at_start,
			"ciclo %d: huerfanos %d (al abrir la sala, %d)" % [cycle, orphans, _orphans_at_start],
		)
		_expect(
			orphans <= first_orphans,
			"ciclo %d: huerfanos %d (tras el ciclo 0, %d)" % [cycle, orphans, first_orphans],
		)
	var last: Dictionary = _counts[CYCLES - 1]
	metrics["orphans"] = last["orphans"]
	metrics["tree_nodes"] = last["tree_nodes"]

# --- Pasos ---


func _pad_tap(button: JoyButton) -> void:
	DebugInput.simulate_joy_button(PAD_DEVICE, button, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_joy_button(PAD_DEVICE, button, false)
	await _wait(GAP_TICKS)


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _throw_out(player_id: int) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		_problems.append("no hay stickman del jugador %d que sacar del nivel" % player_id)
		return
	var bottom: float = _main.get_level().blast_rect.end.y
	stickman.teleport(Vector2(0.0, bottom + BELOW_BLAST - stickman.get_center().y))


func _is_standing(stickman: Stickman) -> bool:
	var head: Vector2 = stickman.segments[Segment.Id.HEAD].global_position
	return (
		stickman.is_grounded() and stickman.get_velocity().length() < STAND_SPEED
		and head.y < stickman.get_center().y - STAND_HEAD_ABOVE
	)


## Espera a que todos los stickmen esten de pie y quietos un rato.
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

# --- Condiciones ---


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _everyone_spawned() -> bool:
	return (
		PlayerRegistry.get_player_count() > 0
		and _spawner.get_spawned_ids() == PlayerRegistry.get_player_ids()
	)


func _phase_is(phase: int) -> bool:
	return MatchState.phase == phase


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_phase_changed(_phase: int, _previous: int) -> void:
	_phase_log.append(MatchState.describe())

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		if condition.call():
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s', nodos '%s', %s"
				% [
					what,
					MatchState.describe(),
					PlayerRegistry.describe(),
					_spawner.describe(),
					GameFeel.describe(),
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
	for key: Key in [KEY_A, KEY_D, KEY_ENTER, KEY_ESCAPE]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_DEVICE)
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))
