extends Scenario
## Pausa y "Reiniciar ronda" en una partida en este PC (sub-fase P1), por el camino de verdad: Esc
## abre el menu de la partida, que pausa el arbol y la hora de la partida (Main._apply_pause).
## (El nombre `pause` ya es de la sonda del motor, sc_pause.gd.)
##   1. El jugador corre; con el menu abierto, ningun cuerpo del stickman se mueve mas de
##      MAX_PAUSED_MOVE en PAUSED_TICKS ticks, la hora de la partida y el reloj de la ronda no avanzan
##      y la fase no cambia.
##   2. Al cerrar el menu, el stickman vuelve a moverse en RESUME_TICKS ticks o menos (lo que llevaba
##      de velocidad al pausar), y la hora sigue sin salto.
##   3. Pierde una vida (llevado fuera de la zona de muerte) y, ya reaparecido, se le pone un %.
##      "Reiniciar ronda" con el teclado (Esc, abajo, Enter, abajo, Enter): la ronda vuelve a pasar por
##      LOADING y COUNTDOWN y empieza otra vez con todos al 0 % y con las vidas completas, el nivel
##      recargado y sin pausa.

signal stepped

const WAIT_TICKS: int = 1500
const SETTLE_TICKS: int = 120
const RUN_TICKS: int = 50
const PAUSED_TICKS: int = 240
const RESUME_TICKS: int = 2
const KEY_TICKS: int = 4
const GAP_TICKS: int = 6
## Lo que puede moverse un cuerpo con la partida en pausa (px).
const MAX_PAUSED_MOVE: float = 1.0
## Lo minimo que se mueve el stickman en RESUME_TICKS ticks al quitar la pausa (px).
const MIN_RESUME_MOVE: float = 1.0
## Salto que saca al stickman de la zona de muerte (Stickman.teleport, como un Blink muy largo).
const OUT_OF_BOUNDS: Vector2 = Vector2(0.0, -4000.0)
const PHASE_NAMES: PackedStringArray = [
	"LOBBY",
	"LOADING",
	"COUNTDOWN",
	"PLAYING",
	"ROUND_END",
	"MATCH_END",
]
const PERCENT_BEFORE: float = 40.0
const EXPECTED_PHASES: String = "LOADING > COUNTDOWN > PLAYING"

var _main: Main = null
var _menu: MatchMenu = null
var _spawner: SpawnManager = null
var _player_id: int = 0
var _phases: PackedStringArray = PackedStringArray()
var _watch_phases: bool = false
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	MatchState.phase_changed.connect(_on_phase_changed)
	_main.enable_quick(1)
	_main.start_local_game()
	_menu = _main.get_match_menu()
	_run()


func step(_tick: int) -> void:
	if not is_done():
		stepped.emit()


func _run() -> void:
	await _wait_until(_is_playing_with_player, "que empiece la partida")
	_player_id = _main.get_player().player_id
	await _wait(SETTLE_TICKS)
	await _check_pause()
	await _check_restart()
	_finish()

# --- 1 y 2: pausa ---


func _check_pause() -> void:
	DebugInput.simulate_key(KEY_D, true)
	await _wait(RUN_TICKS)
	var stickman: Stickman = _main.get_player()
	DebugInput.simulate_key_tap(KEY_ESCAPE)
	await _wait(2)
	_expect(_menu.is_open(), "Esc no abrio el menu")
	_expect(get_tree().paused, "con el menu abierto en este PC la partida no esta en pausa")
	_expect(NetManager.is_clock_frozen(), "con la partida en pausa la hora no esta congelada")
	_expect(_menu.get_note_text() == MatchMenu.NOTE_PAUSED, "el menu no dice que esta en pausa")
	var start: Array[Vector2] = _segment_positions(stickman)
	var clock_ms: int = NetManager.now_ms()
	var time_left_ms: int = MatchState.get_time_left_ms()
	var phase: int = MatchState.phase
	var worst: float = 0.0
	for tick: int in PAUSED_TICKS:
		await stepped
		worst = maxf(worst, _max_distance(start, _segment_positions(stickman)))
	DebugInput.simulate_key(KEY_D, false)
	metrics["paused_move_px"] = snappedf(worst, 0.001)
	metrics["paused_clock_ms"] = NetManager.now_ms() - clock_ms
	metrics["paused_time_left_ms"] = time_left_ms - MatchState.get_time_left_ms()
	_expect(
		worst <= MAX_PAUSED_MOVE,
		"con la partida en pausa un cuerpo se movio %.3f px en %d ticks (max %.1f)"
		% [worst, PAUSED_TICKS, MAX_PAUSED_MOVE],
	)
	_expect(NetManager.now_ms() == clock_ms, "con la partida en pausa la hora avanzo")
	_expect(
		MatchState.get_time_left_ms() == time_left_ms,
		"con la partida en pausa el reloj corrio",
	)
	_expect(MatchState.phase == phase, "con la partida en pausa cambio la fase")
	# Quitar la pausa: lo que llevaba de velocidad lo vuelve a mover enseguida.
	var frozen_at: Array[Vector2] = _segment_positions(stickman)
	DebugInput.simulate_key_tap(KEY_ESCAPE)
	var moved: float = 0.0
	var ticks: int = 0
	while ticks < RESUME_TICKS + 2:
		await stepped
		ticks += 1
		if not _menu.is_open() and ticks <= RESUME_TICKS + 1:
			moved = maxf(moved, _max_distance(frozen_at, _segment_positions(stickman)))
	metrics["resume_move_px"] = snappedf(moved, 0.01)
	_expect(not _menu.is_open(), "Esc no cerro el menu")
	_expect(not get_tree().paused, "al cerrar el menu la partida sigue en pausa")
	_expect(not NetManager.is_clock_frozen(), "al cerrar el menu la hora sigue congelada")
	_expect(
		moved >= MIN_RESUME_MOVE,
		"al quitar la pausa el stickman no se movio en %d ticks (%.2f px, min %.1f)"
		% [RESUME_TICKS, moved, MIN_RESUME_MOVE],
	)
	var jump_ms: int = NetManager.now_ms() - clock_ms
	metrics["resume_clock_jump_ms"] = jump_ms
	_expect(jump_ms <= 100, "al quitar la pausa la hora salto %d ms" % jump_ms)
	await _wait(SETTLE_TICKS)

# --- 3: reiniciar la ronda ---


func _check_restart() -> void:
	var stocks_full: int = MatchState.stocks_per_player
	metrics["stocks_per_player"] = stocks_full
	_main.get_player().teleport(OUT_OF_BOUNDS)
	await _wait_until(_lost_a_stock.bind(stocks_full), "que pierda una vida")
	await _wait_until(_is_playing_with_player, "que reaparezca")
	MatchState.host_set_percent(_player_id, PERCENT_BEFORE)
	await _wait(GAP_TICKS)
	_expect(MatchState.get_percent(_player_id) > 0.0, "no se pudo poner el % antes de reiniciar")
	metrics["before"] = _describe_player()
	var loader: LevelLoader = _main.get_node("LevelLoader") as LevelLoader
	var level_before: Level = loader.get_level()
	_phases.clear()
	_watch_phases = true
	DebugInput.simulate_key_tap(KEY_ESCAPE)
	await _wait(3)
	await _tap_key(KEY_DOWN)
	_expect(
		_menu.get_focused_text() == MatchMenu.TEXT_RESTART,
		"abajo no llega a 'Reiniciar ronda'",
	)
	await _tap_key(KEY_ENTER)
	_expect(_menu.get_view_name() == "CONFIRM", "'Reiniciar ronda' no pidio confirmar")
	await _tap_key(KEY_DOWN)
	_expect(
		_menu.get_focused_text() == MatchMenu.TEXT_CONFIRM_RESTART,
		"abajo no llega a confirmar",
	)
	await _tap_key(KEY_ENTER)
	_expect(not _menu.is_open(), "confirmar no cerro el menu")
	_expect(not get_tree().paused, "al reiniciar la partida sigue en pausa")
	await _wait_until(_is_playing_with_player, "que la ronda vuelva a empezar")
	_watch_phases = false
	metrics["phases"] = " > ".join(_phases)
	metrics["after"] = _describe_player()
	_expect(" > ".join(_phases) == EXPECTED_PHASES, "fases al reiniciar: %s" % " > ".join(_phases))
	_expect(
		MatchState.get_percent(_player_id) == 0.0,
		"tras reiniciar el jugador tiene %.1f %%" % MatchState.get_percent(_player_id),
	)
	_expect(
		MatchState.get_stocks(_player_id) == stocks_full,
		"tras reiniciar el jugador tiene %d vidas (de %d)"
		% [MatchState.get_stocks(_player_id), stocks_full],
	)
	var level_after: Level = loader.get_level()
	_expect(level_after != null and level_after != level_before, "el nivel no se recargo")
	_expect(not NetManager.is_clock_frozen(), "tras reiniciar la hora sigue congelada")

# --- Ayudas ---


func _segment_positions(stickman: Stickman) -> Array[Vector2]:
	var positions: Array[Vector2] = []
	for segment: Segment in stickman.segments:
		positions.append(segment.global_position)
	return positions


func _max_distance(a: Array[Vector2], b: Array[Vector2]) -> float:
	var worst: float = 0.0
	for index: int in mini(a.size(), b.size()):
		worst = maxf(worst, a[index].distance_to(b[index]))
	return worst


func _describe_player() -> String:
	return "%.1f %% / %d vidas" % [
		MatchState.get_percent(_player_id),
		MatchState.get_stocks(_player_id),
	]


func _is_playing_with_player() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING and _main.get_player() != null


func _lost_a_stock(stocks_full: int) -> bool:
	return MatchState.get_stocks(_player_id) == stocks_full - 1


func _on_phase_changed(phase: int, _previous: int) -> void:
	if _watch_phases:
		_phases.append(PHASE_NAMES[phase])


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, what: String) -> void:
	for tick: int in WAIT_TICKS:
		if condition.call():
			return
		await stepped
	_problems.append("no se llego a tiempo a %s (%s)" % [what, MatchState.describe()])
	_finish()


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _finish() -> void:
	if is_done():
		return
	DebugInput.simulate_key(KEY_D, false)
	finish(_problems.is_empty(), "; ".join(_problems))
