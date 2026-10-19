extends Scenario
## La ceremonia de la corona (sub-fase L2, docs/LORE.md) en el ResultsOverlay de verdad de Main, avanzando
## frame a frame: con 3 jugadores, al anunciarse el fin de la partida con un ganador, la ceremonia esta en
## marcha, con el ganador y los otros dos; a los 2,5 s la corona esta en la cabeza del ganador; todo lo que se
## lee y la ceremonia caben en la pantalla; y al volver al lobby ya no esta.
## Semilla 1: gana el jugador 1; semilla 2: gana el 2 (otro color).

const MAX_TICKS: int = 600
## A los 2,5 s: la ceremonia (2,4 s) ya acabo con la corona en la cabeza, y MATCH_END (3 s) sigue.
const CROWNED_TICK: int = 300
const HOST: int = 1
const PLAYERS: int = 3
const CANVAS: Rect2 = Rect2(0.0, 0.0, 1920.0, 1080.0)
## Radio de la cabeza (StickmanConfig.radii): la corona sigue la inclinacion de la cabeza y no cae en su vertical
## exacta, pero no se sale de su anchura.
const HEAD_RADIUS: float = 10.0

var _main: Main = null
var _results: ResultsOverlay = null
var _winner: int = 1
var _start_tick: int = -1
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return MAX_TICKS


func setup() -> void:
	_main = get_tree().current_scene as Main
	# Las pantallas (y con ellas ResultsOverlay) se crean al arrancar: aqui, con el menu.
	_main.start_from_args()
	_results = _main.get_results()
	if _results == null:
		finish(false, "Main no crea la pantalla de resultados")
		return
	_winner = 1 if seed_value == 1 else 2
	PlayerRegistry.host_clear()
	for index: int in PLAYERS:
		PlayerRegistry.host_add_player(HOST, index, index)
	# Por el camino de verdad (RoundFlow.host_end_match), para que MATCH_END dure lo de siempre.
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, 0, _winner)
	if not _main.get_round_flow().host_end_match(_winner):
		finish(false, "RoundFlow no cierra la partida")


func step(tick: int) -> void:
	if _start_tick < 0:
		_start_tick = tick
		var ceremony: CrownCeremony = _results.get_ceremony()
		_expect(ceremony != null, "no hay ceremonia con ganador")
		if ceremony != null:
			_expect(ceremony.playing, "la ceremonia no esta en marcha")
			_expect(
				ceremony.get_actor_count() == PLAYERS,
				"la ceremonia no tiene a los %d jugadores" % PLAYERS,
			)
		return
	if tick - _start_tick < CROWNED_TICK:
		return
	var shown: CrownCeremony = _results.get_ceremony()
	_expect(
		shown != null,
		"a los 2,5 s ya no hay ceremonia (fase %d, ganador %d, visible %s)"
		% [MatchState.phase, MatchState.winner_id, _results.visible],
	)
	if shown != null:
		var head: Vector2 = ScenePose.get_head(shown.get_actor_pose(0, shown.time)) * shown.figure_scale
		var crown: Vector2 = shown.get_crown_point(shown.time)
		metrics["crown_above_head_px"] = snappedf(head.y - crown.y, 0.1)
		metrics["ceremony_time_s"] = snappedf(shown.time, 0.01)
		_expect(
			crown.y < head.y and absf(crown.x - head.x) < HEAD_RADIUS * shown.figure_scale,
			"a los 2,5 s la corona no esta en la cabeza",
		)
		_expect(shown.is_done(), "la ceremonia no ha terminado en %.1f s" % CrownCeremony.SECONDS)
	for rect: Rect2 in _results.get_text_rects():
		_expect(CANVAS.encloses(rect), "algo del resultado se sale de la pantalla: %s" % rect)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_expect(_results.get_ceremony() == null, "al volver al lobby sigue la ceremonia")
	PlayerRegistry.host_clear()
	finish(_problems.is_empty(), "; ".join(_problems))


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)
