extends GutTest
## AttackLedger: lo que el host recuerda de los ataques de cada jugador para descartar golpes
## repetidos y ataques mas rapidos de lo que deja el cooldown.

const ATTACKER: int = 0
const VICTIM: int = 1
const OTHER_VICTIM: int = 2
const LIFE: int = 3
const COOLDOWN_MS: int = 300
const TOLERANCE_MS: int = 100

var _ledger: AttackLedger


func before_each() -> void:
	_ledger = AttackLedger.new()


func test_first_hit_of_anyone_is_ok() -> void:
	assert_eq(_check(1, VICTIM, 0), AttackLedger.Verdict.OK)
	assert_eq(
		_check(900, VICTIM, 0),
		AttackLedger.Verdict.OK,
		"sin historia, cualquier numero vale",
	)


func test_check_does_not_record_anything() -> void:
	for attempt: int in 3:
		assert_eq(_check(5, VICTIM, 1000), AttackLedger.Verdict.OK)


func test_same_attack_and_victim_twice_is_a_duplicate() -> void:
	_record(5, VICTIM, 1000)
	assert_eq(_check(5, VICTIM, 1000), AttackLedger.Verdict.DUPLICATE)
	assert_eq(_check(5, VICTIM, 99999), AttackLedger.Verdict.DUPLICATE, "aunque pase el tiempo")


func test_same_attack_can_hit_another_victim_once() -> void:
	_record(5, VICTIM, 1000)
	assert_eq(_check(5, OTHER_VICTIM, 1010), AttackLedger.Verdict.OK, "sin esperar al cooldown")
	_record(5, OTHER_VICTIM, 1010)
	assert_eq(_check(5, OTHER_VICTIM, 1020), AttackLedger.Verdict.DUPLICATE)
	assert_eq(_check(5, VICTIM, 1020), AttackLedger.Verdict.DUPLICATE)


func test_an_older_attack_number_is_a_duplicate() -> void:
	_record(5, VICTIM, 1000)
	assert_eq(_check(4, VICTIM, 5000), AttackLedger.Verdict.DUPLICATE)
	assert_eq(_check(4, OTHER_VICTIM, 5000), AttackLedger.Verdict.DUPLICATE)


func test_next_attack_must_wait_for_the_cooldown_minus_the_tolerance() -> void:
	_record(5, VICTIM, 1000)
	assert_eq(_check(6, VICTIM, 1001), AttackLedger.Verdict.TOO_FAST)
	assert_eq(_check(6, VICTIM, 1199), AttackLedger.Verdict.TOO_FAST)
	assert_eq(_check(6, VICTIM, 1200), AttackLedger.Verdict.OK, "cooldown 300 - tolerancia 100")
	assert_eq(_check(6, OTHER_VICTIM, 1199), AttackLedger.Verdict.TOO_FAST, "a cualquier victima")


func test_cooldown_counts_from_the_first_hit_of_the_attack() -> void:
	_record(5, VICTIM, 1000)
	_record(5, OTHER_VICTIM, 1150)
	assert_eq(_check(6, VICTIM, 1200), AttackLedger.Verdict.OK)


func test_a_rejected_attack_does_not_push_the_cooldown() -> void:
	_record(5, VICTIM, 1000)
	assert_eq(_check(6, VICTIM, 1100), AttackLedger.Verdict.TOO_FAST)
	assert_eq(_check(7, VICTIM, 1150), AttackLedger.Verdict.TOO_FAST)
	assert_eq(_check(8, VICTIM, 1200), AttackLedger.Verdict.OK, "lo rechazado no se apunto")


func test_skipped_numbers_are_fine() -> void:
	# Los ataques que no tocan a nadie no llegan al host.
	_record(5, VICTIM, 1000)
	assert_eq(_check(9, VICTIM, 2000), AttackLedger.Verdict.OK)


func test_attack_numbers_wrap_from_65535_to_1() -> void:
	_record(65535, VICTIM, 1000)
	assert_eq(_check(1, VICTIM, 2000), AttackLedger.Verdict.OK, "el 1 va despues del 65535")
	_record(1, VICTIM, 2000)
	assert_eq(_check(65535, VICTIM, 9000), AttackLedger.Verdict.DUPLICATE, "y el 65535 ya es viejo")
	assert_true(AttackLedger.is_ahead(1, 65535))
	assert_true(AttackLedger.is_ahead(2, 65534))
	assert_false(AttackLedger.is_ahead(65535, 1))
	assert_false(AttackLedger.is_ahead(7, 7))
	assert_true(AttackLedger.is_ahead(8, 7))


func test_a_new_life_starts_over() -> void:
	_record(40, VICTIM, 1000)
	assert_eq(
		_ledger.check(ATTACKER, LIFE + 1, 1, VICTIM, 1001, TOLERANCE_MS),
		AttackLedger.Verdict.OK,
		"cada vida del atacante vuelve a contar desde 1",
	)


func test_each_attacker_has_its_own_history() -> void:
	_record(5, VICTIM, 1000)
	assert_eq(
		_ledger.check(OTHER_VICTIM, LIFE, 5, VICTIM, 1000, TOLERANCE_MS),
		AttackLedger.Verdict.OK,
	)


func test_forget_and_clear() -> void:
	_record(5, VICTIM, 1000)
	_ledger.forget(ATTACKER)
	assert_eq(_check(5, VICTIM, 1000), AttackLedger.Verdict.OK)
	_record(5, VICTIM, 1000)
	_ledger.clear()
	assert_eq(_check(5, VICTIM, 1000), AttackLedger.Verdict.OK)


func _check(attack_seq: int, victim_id: int, now_ms: int) -> AttackLedger.Verdict:
	return _ledger.check(ATTACKER, LIFE, attack_seq, victim_id, now_ms, TOLERANCE_MS)


func _record(attack_seq: int, victim_id: int, now_ms: int) -> void:
	_ledger.record(ATTACKER, LIFE, attack_seq, victim_id, COOLDOWN_MS, now_ms)
