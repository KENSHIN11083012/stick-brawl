extends AbilityScenario
## Partidas encadenadas (sub-fase P10), en local y por el camino de verdad (Main, RoundFlow, dos jugadores):
##   A  quien usa (--user) queda en el punto de aparicion mas a la izquierda y el rival en el mas a la
##      derecha; la partida se cierra (como al quedar uno con vidas). Con `chain_matches` no se vuelve a la
##      sala: en menos de NEXT_MATCH_MS empieza la partida siguiente en otro nivel, y cada uno aparece en el
##      punto libre mas cerca de su sitio (el de la izquierda, en el de mas a la izquierda; el otro, en el de
##      mas a la derecha).
##   B  "Salir al lobby" (host_end_match con `to_lobby`): se vuelve a la sala y alli se queda STAY_TICKS.
## En ningun momento de A se pasa por la sala (LOBBY).

const MATCH_END_MS: int = 1000
const NEXT_MATCH_MS: int = 6000
const STAY_TICKS: int = 360
## Lo que puede apartarse de su punto de aparicion el centro de un jugador recien aparecido (px).
const SPAWN_TOLERANCE: float = 40.0

var _lobby_seen: int = 0
var _first_level: int = -1
## El guion esta en el paso A: ahi no se debe ver la sala.
var _in_step_a: bool = false


func max_ticks() -> int:
	return 3600


func run_plan() -> void:
	if role != "local":
		await abort("chained_matches es solo local")
	MatchState.phase_changed.connect(_on_phase_changed)
	flow.chain_matches = true
	flow.match_end_ms = MATCH_END_MS
	await _step_a()
	await _step_b()


## A: la partida siguiente, sin sala, en otro nivel y cada uno por su lado.
func _step_a() -> void:
	var spots: Array[Vector2] = _sorted_spawns()
	place(user_id, spots[0] + Vector2(0.0, STAND_Y))
	place(rival_id, spots[spots.size() - 1] + Vector2(0.0, STAND_Y))
	await wait(30)
	_first_level = MatchState.level_id
	metrics["first_level"] = _first_level
	_in_step_a = true
	expect(flow.host_end_match(user_id), "A: no se pudo cerrar la partida")
	await wait_until(
		_new_match_counting_down,
		ceili(NEXT_MATCH_MS / TICK_MS),
		"A: la partida siguiente",
	)
	await wait(3)
	metrics["second_level"] = MatchState.level_id
	metrics["chained_matches"] = flow.chained_matches
	expect(MatchState.level_id != _first_level, "A: la partida siguiente es en el mismo nivel")
	expect(MatchState.round_number == 1, "A: la partida siguiente no empieza en la ronda 1")
	var new_spots: Array[Vector2] = _sorted_spawns()
	_expect_near(user_id, new_spots[0], "A: el de la izquierda")
	_expect_near(rival_id, new_spots[new_spots.size() - 1], "A: el de la derecha")
	await wait_until(is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "A: que se juegue")
	_in_step_a = false
	expect(_lobby_seen == 0, "A: se paso por la sala %d veces" % _lobby_seen)


## B: "Salir al lobby" vuelve a la sala aunque las partidas se encadenen.
func _step_b() -> void:
	expect(flow.host_end_match(MatchState.NO_WINNER, true), "B: no se pudo salir al lobby")
	await wait_until(is_phase.bind(MatchState.Phase.LOBBY), WAIT_TICKS, "B: volver a la sala")
	await wait(STAY_TICKS)
	expect(is_phase(MatchState.Phase.LOBBY), "B: no se quedo en la sala")
	expect(flow.chained_matches == 1, "B: se encadeno otra partida (%d)" % flow.chained_matches)


func _new_match_counting_down() -> bool:
	return (
		MatchState.level_id != _first_level
		and (is_phase(MatchState.Phase.COUNTDOWN) or is_phase(MatchState.Phase.PLAYING))
	)


## Los puntos de aparicion del nivel cargado, de izquierda a derecha.
func _sorted_spawns() -> Array[Vector2]:
	var level: Level = (get_tree().current_scene as Main).get_level_loader().get_level()
	var spots: Array[Vector2] = []
	for point: SpawnPoint in level.get_spawn_points():
		spots.append(point.global_position)
	spots.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.x < b.x,
	)
	return spots


func _expect_near(player_id: int, spot: Vector2, what: String) -> void:
	var gap: float = absf(get_center(player_id).x - spot.x)
	metrics["%d_spawn_gap_px" % player_id] = snappedf(gap, 0.1)
	expect(
		gap <= SPAWN_TOLERANCE,
		"%s aparecio a %.0f px de su punto (%.0f, max %.0f)" % [what, gap, spot.x, SPAWN_TOLERANCE],
	)


func _on_phase_changed(phase: int, _previous: int) -> void:
	if _in_step_a and phase == MatchState.Phase.LOBBY:
		_lobby_seen += 1


func record() -> void:
	metrics["lobby_seen"] = _lobby_seen
