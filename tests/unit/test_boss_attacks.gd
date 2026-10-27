extends GutTest
## El ataque nuevo de cada guardian del trono (sub-fase P8b, ADR-010d), sin red: desde la fase 2 las vueltas
## impares son del ataque nuevo, avisa al menos MIN_WARNING_MS antes, cabe entero en la vuelta (no se corta)
## y solo mata en la fase 3. La forma de cada uno: rocas del Portero, tajo bajo de la Armadura, bomba gigante
## del Bufon y rayo del Trono. El golpe de verdad (y que mata) lo prueba sc_boss_attacks.

const ZONE: Rect2 = Rect2(-480.0, -400.0, 960.0, 400.0)
const KINDS: Array[int] = [
	HazardAnchor.Kind.BOSS_DOORKEEPER,
	HazardAnchor.Kind.BOSS_ARMOUR,
	HazardAnchor.Kind.BOSS_JESTER,
	HazardAnchor.Kind.BOSS_THRONE,
]
const MIN_WARNING_MS: int = 600
const SCAN_STEP_MS: int = 5
## Alturas sobre el suelo (px) de un cuerpo de pie: tobillos, cadera, pecho; y lo que sube un salto.
const ANKLE: float = 20.0
const HIP: float = 56.0
const CHEST: float = 85.0
const JUMP: float = 200.0


func before_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)


func _make(kind: int) -> MechBoss:
	var boss: MechBoss = null
	match kind:
		HazardAnchor.Kind.BOSS_DOORKEEPER:
			boss = BossDoorkeeper.new()
		HazardAnchor.Kind.BOSS_ARMOUR:
			boss = BossArmour.new()
		HazardAnchor.Kind.BOSS_JESTER:
			boss = BossJester.new()
		_:
			boss = BossThrone.new()
	boss.setup(1, kind, ZONE, TrapAuthority.ATTACKS[kind])
	boss.configure(MechGuardian.new())
	add_child_autofree(boss)
	return boss


func _name(boss: MechBoss) -> String:
	return HazardAnchor.get_name_of(boss.kind)


## Hora (ms de la ronda) a la que empieza la vuelta `turn`.
func _turn_start(boss: MechBoss, turn: int) -> int:
	var at: int = 0
	while boss.get_turn_at(at) < turn:
		at += 50
	while at > 0 and boss.get_turn_at(at - 1) == turn:
		at -= 1
	return at


## La primera vuelta de su ataque nuevo en la fase `stage` (1 o 2).
func _new_turn(boss: MechBoss, stage: int) -> int:
	var turn: int = boss.get_turn_at(boss.get_stage_start(stage))
	return turn if posmod(turn, 2) == 1 else turn + 1


## Horas (ms) a las que empieza un ataque entre `from_ms` y `to_ms`.
func _attack_starts(boss: MechBoss, from_ms: int, to_ms: int) -> PackedInt32Array:
	var starts: PackedInt32Array = PackedInt32Array()
	var before: bool = boss.is_attacking_at(from_ms - SCAN_STEP_MS)
	for at: int in range(from_ms, to_ms, SCAN_STEP_MS):
		var now: bool = boss.is_attacking_at(at)
		if now and not before:
			starts.append(at)
		before = now
	return starts


func test_from_stage_two_the_odd_turns_are_the_new_attack() -> void:
	for kind: int in KINDS:
		var boss: MechBoss = _make(kind)
		var label: String = _name(boss)
		for at: int in range(0, boss.get_stage_start(1), 250):
			assert_false(boss.is_new_attack_at(at), "%s: en la fase 1, nunca (%d ms)" % [label, at])
		for stage: int in range(1, MechBoss.STAGES):
			var first: int = boss.get_turn_at(boss.get_stage_start(stage))
			for turn: int in range(first, first + 4):
				var middle: int = _turn_start(boss, turn) + roundi(
					boss.get_stage_period(stage) * 0.5
				)
				assert_eq(
					boss.is_new_attack_at(middle),
					posmod(turn, 2) == 1,
					"%s fase %d vuelta %d" % [label, stage + 1, turn],
				)


func test_the_new_attack_is_warned_and_fits_in_its_turn() -> void:
	for kind: int in KINDS:
		var boss: MechBoss = _make(kind)
		var label: String = _name(boss)
		for stage: int in range(1, MechBoss.STAGES):
			var turn: int = _new_turn(boss, stage)
			var start: int = _turn_start(boss, turn)
			var period: int = boss.get_stage_period(stage)
			assert_false(boss.is_attacking_at(start), "%s: no empieza pegando" % label)
			assert_false(boss.is_attacking_at(start + period - 1), "%s: ni se corta" % label)
			var starts: PackedInt32Array = _attack_starts(boss, start, start + period)
			assert_gte(starts.size(), 1, "%s fase %d: el ataque nuevo pega" % [label, stage + 1])
			for attack_ms: int in starts:
				assert_true(boss.is_new_attack_at(attack_ms), label)
				for back: int in range(SCAN_STEP_MS, MIN_WARNING_MS + 1, SCAN_STEP_MS):
					assert_true(
						boss.is_warning_at(attack_ms - back),
						"%s fase %d: avisa %d ms antes" % [label, stage + 1, back],
					)


func test_only_the_new_attack_in_stage_three_kills() -> void:
	for kind: int in KINDS:
		var boss: MechBoss = _make(kind)
		var label: String = _name(boss)
		var second_new: int = _turn_start(boss, _new_turn(boss, 1)) + 10
		var third_new: int = _turn_start(boss, _new_turn(boss, 2)) + 10
		var third_old: int = _turn_start(boss, _new_turn(boss, 2) + 1) + 10
		assert_false(boss.is_lethal_at(1000), "%s: en la fase 1, no" % label)
		assert_false(boss.is_lethal_at(second_new), "%s: el nuevo en la fase 2, no" % label)
		assert_true(boss.is_lethal_at(third_new), "%s: el nuevo en la fase 3, si" % label)
		assert_false(boss.is_lethal_at(third_old), "%s: el de siempre en la fase 3, no" % label)
		assert_false(boss.is_lethal(), "%s: no es de las que matan siempre" % label)


func test_other_traps_kill_always_or_never() -> void:
	var lava: Trap = Trap.new()
	lava.setup(1, HazardAnchor.Kind.LAVA, ZONE, null)
	var spikes: Trap = Trap.new()
	spikes.setup(2, HazardAnchor.Kind.SPIKES, ZONE, null)
	for at: int in [0, 50000, 100000]:
		assert_true(lava.is_lethal_at(at))
		assert_false(spikes.is_lethal_at(at))
	lava.free()
	spikes.free()


## Primera hora (ms) de la vuelta `turn` a la que su ataque esta pegando.
func _first_hit(boss: MechBoss, turn: int) -> int:
	var at: int = _turn_start(boss, turn)
	while not boss.is_attacking_at(at):
		at += 1
	return at + 20


func test_the_doorkeeper_rocks_fall_where_they_were_marked() -> void:
	var boss: BossDoorkeeper = _make(HazardAnchor.Kind.BOSS_DOORKEEPER) as BossDoorkeeper
	var turn: int = _new_turn(boss, 1)
	var hit: int = _first_hit(boss, turn)
	var floor_y: float = ZONE.end.y
	var body: Rect2 = boss.get_body_rect_at(hit)
	for index: int in BossDoorkeeper.ROCKS:
		var x: float = boss.get_rock_x(turn, index)
		assert_eq(boss.get_attack_gap(Vector2(x, floor_y - HIP), hit), 0.0, "debajo de la roca")
		assert_true(ZONE.has_point(Vector2(x, floor_y - 1.0)), "dentro de la zona")
		assert_true(absf(x - body.get_center().x) > body.size.x * 0.5, "fuera del gigante")
	assert_eq(boss.get_wave_reach_at(hit), -1.0, "en esa vuelta no hay ondas")


func test_the_armour_low_slash_is_jumped_over() -> void:
	var boss: BossArmour = _make(HazardAnchor.Kind.BOSS_ARMOUR) as BossArmour
	var turn: int = _new_turn(boss, 1)
	var hit: int = _first_hit(boss, turn)
	var sword: Vector2 = boss.get_sword_center_at(hit)
	assert_eq(sword.y, ZONE.end.y - BossArmour.LOW_SWORD_HEIGHT, "a ras de suelo")
	assert_eq(boss.get_attack_gap(Vector2(sword.x, ZONE.end.y - ANKLE), hit), 0.0, "los tobillos")
	assert_gt(boss.get_attack_gap(Vector2(sword.x, ZONE.end.y - JUMP), hit), 0.0, "saltando, no")


func test_the_jester_giant_bomb_reaches_twice_as_far() -> void:
	var boss: BossJester = _make(HazardAnchor.Kind.BOSS_JESTER) as BossJester
	var turn: int = _new_turn(boss, 1)
	var hit: int = _first_hit(boss, turn)
	var blast: Vector2 = boss.get_big_blast_point(hit)
	assert_ne(blast, Vector2.INF, "explota")
	assert_almost_eq(blast.x, boss.get_big_target_x(turn), 0.5)
	var far: Vector2 = blast + Vector2(BossJester.BIG_BLAST_RADIUS - 5.0, 0.0)
	assert_eq(boss.get_attack_gap(far, hit), 0.0, "alcanza el doble que una bomba normal")
	assert_eq(BossJester.BIG_BLAST_RADIUS, BossJester.BLAST_RADIUS * 2.0)
	for index: int in BossJester.THROWS:
		assert_eq(boss.get_flying_point(hit, index), Vector2.INF, "en esa vuelta no hay mas")


func test_the_throne_beam_hits_the_chest_and_not_a_jump() -> void:
	var boss: BossThrone = _make(HazardAnchor.Kind.BOSS_THRONE) as BossThrone
	var turn: int = _new_turn(boss, 1)
	var hit: int = _first_hit(boss, turn)
	assert_true(boss.is_beaming_at(hit))
	assert_false(boss.is_crushing_at(hit), "en esa vuelta no aplasta")
	for side: float in [-1.0, 1.0]:
		var x: float = ZONE.get_center().x + side * (ZONE.size.x * 0.4)
		assert_eq(boss.get_attack_gap(Vector2(x, ZONE.end.y - CHEST), hit), 0.0, "el pecho")
		assert_gt(boss.get_attack_gap(Vector2(x, ZONE.end.y - JUMP), hit), 0.0, "saltando, no")


func test_every_guardian_draws_its_new_attack() -> void:
	var bosses: Array[MechBoss] = []
	for kind: int in KINDS:
		bosses.append(_make(kind))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, 0)
	for boss: MechBoss in bosses:
		var start: int = _turn_start(boss, _new_turn(boss, 2))
		for offset: int in range(0, boss.get_stage_period(2), 200):
			boss.shown_ms = start + offset
			boss.queue_redraw()
			await wait_physics_frames(1)
		assert_true(boss.is_inside_tree(), _name(boss))
