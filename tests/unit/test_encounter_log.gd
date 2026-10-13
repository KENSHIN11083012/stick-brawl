extends GutTest
## EncounterLog: los cruces entre dos jugadores (quien juega que y cuanto dano neto saca el primero).

const TOLERANCE: float = 1.0e-9
const ATTACK: int = ActionStates.Strategy.ATTACK
const SHIELD: int = ActionStates.Strategy.SHIELD
const WAIT: int = ActionStates.Strategy.WAIT
const WINDOW: int = EncounterLog.WINDOW_TICKS
const DECISION: int = EncounterLog.DECISION_TICKS

var _log: EncounterLog = null
## Lo que hace cada jugador desde un tick dado: tick -> estrategia.
var _first_plan: Dictionary[int, int] = { }
var _second_plan: Dictionary[int, int] = { }


func before_each() -> void:
	_log = EncounterLog.new(0, 1)
	_first_plan = { }
	_second_plan = { }


## Corre los ticks [from, to) con los dos a distancia de pelea y libres, siguiendo los planes.
func _run(
	from: int,
	to: int,
	engaged: bool = true,
	first_free: bool = true,
	second_free: bool = true,
) -> void:
	for tick: int in range(from, to):
		_log.step(
			tick,
			engaged,
			first_free,
			second_free,
			_state_at(_first_plan, tick),
			_state_at(_second_plan, tick),
		)


## La estrategia vigente en `tick`: la del ultimo cambio del plan que no es posterior.
func _state_at(plan: Dictionary[int, int], tick: int) -> int:
	var state: int = WAIT
	var latest: int = -1
	for start: int in plan:
		if start <= tick and start > latest:
			latest = start
			state = plan[start]
	return state


func _only() -> EncounterLog.Encounter:
	assert_eq(_log.encounters.size(), 1, "un solo cruce")
	return _log.encounters[0] if _log.encounters.size() >= 1 else EncounterLog.Encounter.new()


func test_an_attack_against_someone_waiting() -> void:
	_first_plan = { 10: ATTACK, 42: WAIT }
	_run(0, 10)
	assert_false(_log.has_open_encounter())
	_run(10, 20)
	assert_true(_log.has_open_encounter(), "se abre al empezar el ataque")
	_log.add_hit(20, 1, true, 5.0)
	_run(20, 24)
	_log.add_commit(1, true)
	_run(24, 10 + WINDOW)
	assert_true(_log.has_open_encounter(), "dura WINDOW_TICKS")
	_run(10 + WINDOW, 10 + WINDOW + 1)
	assert_false(_log.has_open_encounter())
	var encounter: EncounterLog.Encounter = _only()
	assert_eq(encounter.start_tick, 10)
	assert_eq(encounter.first, ATTACK)
	assert_eq(encounter.second, WAIT)
	assert_almost_eq(encounter.net, 5.0, TOLERANCE)
	assert_eq(encounter.hits, 1)


func test_a_blocked_attack_and_the_punish_inside_the_same_crossing() -> void:
	_first_plan = { 0: ATTACK, 32: WAIT }
	_second_plan = { 10: SHIELD, 40: WAIT, 50: ATTACK, 82: WAIT }
	_run(0, 12)
	_log.add_hit(12, 1, true, 5.0)
	_run(12, 16)
	_log.add_commit(1, false, true)
	_run(16, 60)
	# El castigo: el segundo pega mientras el primero no puede atacar.
	_log.add_hit(60, 2, false, 5.0)
	_log.add_commit(2, true)
	_run(60, WINDOW + 1)
	var encounter: EncounterLog.Encounter = _only()
	assert_eq(encounter.first, ATTACK)
	assert_eq(encounter.second, SHIELD, "lo primero que hizo: cubrirse, no el ataque de despues")
	assert_almost_eq(encounter.net, -5.0, TOLERANCE)
	assert_eq(encounter.blocks, 1)
	assert_eq(encounter.hits, 1)


func test_reacting_after_the_decision_window_counts_as_waiting() -> void:
	_first_plan = { 0: ATTACK, 32: WAIT }
	_second_plan = { DECISION: SHIELD }
	_run(0, WINDOW + 1)
	assert_eq(_only().second, WAIT, "el escudo llego tarde")


func test_reacting_inside_the_decision_window_counts() -> void:
	_first_plan = { 0: ATTACK, 32: WAIT }
	_second_plan = { DECISION - 1: SHIELD }
	_run(0, WINDOW + 1)
	assert_eq(_only().second, SHIELD)


func test_both_attacking_trade_hits() -> void:
	_first_plan = { 5: ATTACK, 37: WAIT }
	_second_plan = { 8: ATTACK, 40: WAIT }
	_run(0, 20)
	_log.add_hit(20, 1, true, 5.0)
	_log.add_hit(20, 2, false, 13.0)
	_log.add_commit(1, true)
	_log.add_commit(2, true)
	_run(20, 5 + WINDOW + 1)
	var encounter: EncounterLog.Encounter = _only()
	assert_eq(encounter.first, ATTACK)
	assert_eq(encounter.second, ATTACK)
	assert_almost_eq(encounter.net, -8.0, TOLERANCE, "5 que hace menos 13 que recibe")


func test_waiting_together_counts_one_crossing_per_window() -> void:
	_run(0, WINDOW - 1)
	assert_eq(_log.encounters.size(), 0)
	_run(WINDOW - 1, WINDOW)
	assert_eq(_log.encounters.size(), 1)
	assert_eq(_log.encounters[0].first, WAIT)
	assert_eq(_log.encounters[0].second, WAIT)
	assert_almost_eq(_log.encounters[0].net, 0.0, TOLERANCE)
	_run(WINDOW, 2 * WINDOW - 1)
	assert_eq(_log.encounters.size(), 1)
	_run(2 * WINDOW - 1, 2 * WINDOW)
	assert_eq(_log.encounters.size(), 2)


func test_far_apart_nothing_counts() -> void:
	_first_plan = { 10: ATTACK, 42: WAIT }
	_run(0, 3 * WINDOW, false)
	assert_eq(_log.encounters.size(), 0, "ni el ataque al aire ni la espera")
	assert_false(_log.has_open_encounter())


func test_the_idle_count_starts_again_when_they_separate() -> void:
	_run(0, WINDOW - 10)
	_run(WINDOW - 10, WINDOW - 5, false)
	_run(WINDOW - 5, 2 * WINDOW - 6)
	assert_eq(_log.encounters.size(), 0)
	_run(2 * WINDOW - 6, 2 * WINDOW - 5)
	assert_eq(_log.encounters.size(), 1)


func test_a_stunned_player_does_not_open_a_crossing_by_acting() -> void:
	_first_plan = { 10: ATTACK, 42: WAIT }
	_run(0, 60, true, true, false)
	assert_eq(_log.encounters.size(), 0)
	assert_false(_log.has_open_encounter())


func test_a_hit_without_an_open_crossing_opens_one() -> void:
	# Un golpe de lejos (una embestida) o a alguien aturdido: el golpe abre el cruce.
	_run(0, 30, false)
	_log.add_hit(30, 7, false, 5.0)
	_log.add_commit(7, true)
	_run(30, 30 + WINDOW + 1, false)
	var encounter: EncounterLog.Encounter = _only()
	assert_eq(encounter.start_tick, 30)
	assert_eq(encounter.first, WAIT)
	assert_eq(encounter.second, ATTACK)
	assert_almost_eq(encounter.net, -5.0, TOLERANCE)


func test_a_hit_marks_an_attack_even_without_the_attack_state() -> void:
	# El segundo levanta el escudo; el primero le da con algo que no marca "atacando".
	_second_plan = { 0: SHIELD, 60: WAIT }
	_run(0, 10)
	_log.add_hit(10, 3, true, 5.0)
	_log.add_commit(3, false, true)
	_run(10, WINDOW + 1)
	var encounter: EncounterLog.Encounter = _only()
	assert_eq(encounter.first, ATTACK)
	assert_eq(encounter.second, SHIELD)
	assert_almost_eq(encounter.net, 0.0, TOLERANCE)


func test_a_commit_that_arrives_after_the_crossing_closed_still_counts() -> void:
	_first_plan = { 0: ATTACK, 32: WAIT }
	_run(0, 100)
	_log.add_hit(100, 4, true, 13.0)
	_run(100, WINDOW + 10)
	assert_eq(_log.encounters.size(), 1)
	assert_almost_eq(_log.encounters[0].net, 0.0, TOLERANCE)
	_log.add_commit(4, true)
	assert_almost_eq(_log.encounters[0].net, 13.0, TOLERANCE)
	assert_almost_eq(_log.get_sums()[ATTACK][WAIT], 13.0, TOLERANCE)


func test_commits_that_do_not_count() -> void:
	_first_plan = { 0: ATTACK, 32: WAIT }
	_run(0, 10)
	_log.add_commit(99, true)
	_log.add_hit(10, 5, true, 5.0)
	_log.add_commit(5, false)
	# Repetido: ya no esta pendiente.
	_log.add_commit(5, true)
	_run(10, WINDOW + 1)
	var encounter: EncounterLog.Encounter = _only()
	assert_almost_eq(encounter.net, 0.0, TOLERANCE, "un golpe anulado (VOID) no suma")
	assert_eq(encounter.hits, 0)
	assert_eq(encounter.blocks, 0)


func test_a_shield_held_across_windows_is_one_crossing() -> void:
	_second_plan = { 0: SHIELD }
	_run(0, 3 * WINDOW)
	assert_eq(_log.encounters.size(), 1)
	assert_eq(_log.encounters[0].first, WAIT)
	assert_eq(_log.encounters[0].second, SHIELD)


func test_finish_closes_the_open_crossing() -> void:
	_first_plan = { 0: ATTACK }
	_run(0, 10)
	assert_true(_log.has_open_encounter())
	_log.finish()
	assert_false(_log.has_open_encounter())
	assert_eq(_only().first, ATTACK)
	assert_eq(_only().second, WAIT)


func test_tables_of_a_small_match() -> void:
	# Tres cruces: (atacar, esperar) +5 ; (atacar, cubrirse) 0 ; (esperar, esperar) 0.
	_first_plan = { 0: ATTACK, 32: WAIT, 200: ATTACK, 232: WAIT }
	_second_plan = { 205: SHIELD, 260: WAIT }
	_run(0, 10)
	_log.add_hit(10, 1, true, 5.0)
	_log.add_commit(1, true)
	_run(10, 200 + WINDOW + 1)
	_run(200 + WINDOW + 1, 200 + 2 * WINDOW + 1)
	assert_eq(_log.encounters.size(), 3)
	var counts: Array[PackedFloat64Array] = _log.get_counts()
	assert_almost_eq(counts[ATTACK][WAIT], 1.0, TOLERANCE)
	assert_almost_eq(counts[ATTACK][SHIELD], 1.0, TOLERANCE)
	assert_almost_eq(counts[WAIT][WAIT], 1.0, TOLERANCE)
	assert_almost_eq(_log.get_sums()[ATTACK][WAIT], 5.0, TOLERANCE)
	assert_eq(_log.get_plays(true), PackedFloat64Array([2.0, 0.0, 1.0]))
	assert_eq(_log.get_plays(false), PackedFloat64Array([0.0, 1.0, 2.0]))
	# El segundo: esperar -> cubrirse -> esperar.
	var follows: Array[PackedFloat64Array] = _log.get_follows(false)
	assert_almost_eq(follows[WAIT][SHIELD], 1.0, TOLERANCE)
	assert_almost_eq(follows[SHIELD][WAIT], 1.0, TOLERANCE)
	var first_follows: Array[PackedFloat64Array] = _log.get_follows(true)
	assert_almost_eq(first_follows[ATTACK][ATTACK], 1.0, TOLERANCE)
	assert_almost_eq(first_follows[ATTACK][WAIT], 1.0, TOLERANCE)


func test_reset_forgets_everything() -> void:
	_first_plan = { 0: ATTACK, 32: WAIT }
	_run(0, 10)
	_log.add_hit(10, 1, true, 5.0)
	_log.reset()
	assert_false(_log.has_open_encounter())
	assert_eq(_log.encounters.size(), 0)
	_log.add_commit(1, true)
	assert_eq(_log.encounters.size(), 0, "el golpe pendiente tambien se olvido")
	assert_eq(_log.first_id, 0)
	assert_eq(_log.second_id, 1)
