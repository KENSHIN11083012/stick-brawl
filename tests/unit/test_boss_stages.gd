extends GutTest
## Fases y castigo de los guardianes del trono (sub-fase P8a, ADR-010c), sin red: las tres fases segun la hora
## de la ronda (cada una mas rapida), que ninguna vuelta se corte al cambiar de fase, que todo ataque avise
## al menos MIN_WARNING_MS antes, el destello, los colores, el rugido y cuanto castigan sus golpes. Lo de
## siempre de cada guardian (su patron, el mareo) lo prueba test_bosses; el golpe de verdad, sc_boss_stages.

const ZONE: Rect2 = Rect2(-480.0, -400.0, 960.0, 400.0)
const KINDS: Array[int] = [
	HazardAnchor.Kind.BOSS_DOORKEEPER,
	HazardAnchor.Kind.BOSS_ARMOUR,
	HazardAnchor.Kind.BOSS_JESTER,
	HazardAnchor.Kind.BOSS_THRONE,
]
## Lo minimo que avisa cualquier ataque (ms) y el paso con el que se recorre el reloj (ms).
const MIN_WARNING_MS: int = 600
const SCAN_STEP_MS: int = 5
## Lo que puede apartarse el periodo medido del que toca (ms): un tick a 120 Hz mas el paso del recorrido.
const PERIOD_TOLERANCE_MS: int = 14
## Castigo: dano de cada golpe y si el golpe, el solo, saca del nivel. Los mapas de Jefes (160-163) tienen
## 2080 px de suelo firme (de -1040 a 1040) y la zona de muerte 1170 px por encima: no vale la referencia de
## test_trap_lethal (el golpe fuerte al 120 % saca de una plataforma de 1200 px porque resbala por el borde).
## Aqui, en tiro parabolico desde el centro, de pie: sale si sube mas de KO_RISE o cae mas alla del borde
## del suelo (KO_RANGE). Al 90 % sale con un MARGIN de sobra; al 30 % se queda con ese margen.
const MIN_DAMAGE: float = 25.0
const MAX_DAMAGE: float = 30.0
const KILLS_AT: float = 90.0
const SURVIVES_AT: float = 30.0
const KO_RISE: float = 1114.0
const KO_RANGE: float = 1040.0
const MARGIN: float = 1.1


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


func _all() -> Array[MechBoss]:
	var bosses: Array[MechBoss] = []
	for kind: int in KINDS:
		bosses.append(_make(kind))
	return bosses


func _name(boss: MechBoss) -> String:
	return HazardAnchor.get_name_of(boss.kind)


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


func test_three_stages_by_the_round_clock() -> void:
	for boss: MechBoss in _all():
		var label: String = _name(boss)
		assert_eq(boss.get_stage_at(-3000), 0, "%s: en la cuenta atras, la fase 1" % label)
		assert_eq(boss.get_stage_at(0), 0, label)
		assert_eq(boss.get_stage_at(39990), 0, "%s: a 39,99 s aun la fase 1" % label)
		assert_eq(boss.get_stage_at(40000), 1, "%s: a 40 s, la 2 (40 s es fin de vuelta)" % label)
		var third: int = boss.get_stage_start(2)
		assert_between(
			third,
			80000,
			80000 + boss.get_stage_period(1) - 1,
			"%s: la 3 empieza con la primera vuelta a partir de 80 s" % label,
		)
		assert_eq(boss.get_stage_at(third - 1), 1, label)
		assert_eq(boss.get_stage_at(third), 2, label)
		assert_eq(boss.get_stage_at(300000), 2, "%s: y se queda en la 3" % label)


func test_each_stage_is_faster() -> void:
	for boss: MechBoss in _all():
		var label: String = _name(boss)
		var period: int = boss.spec.period_ms
		assert_eq(boss.get_stage_period(0), period, label)
		assert_eq(boss.get_stage_period(1), roundi(period * 0.85), label)
		assert_eq(boss.get_stage_period(2), roundi(period * 0.7), label)
		for stage: int in MechBoss.STAGES:
			var start: int = boss.get_stage_start(stage)
			var wanted: int = boss.get_stage_period(stage)
			var starts: PackedInt32Array = _attack_starts(boss, start, start + wanted * 5)
			assert_gte(starts.size(), 3, "%s fase %d: ataca en cada vuelta" % [label, stage + 1])
			# Una vuelta nueva cada `wanted` ms.
			var first: int = boss.get_turn_at(start)
			for turn: int in range(1, 4):
				assert_eq(boss.get_turn_at(start + turn * wanted), first + turn, label)
				assert_eq(boss.get_turn_at(start + turn * wanted - 1), first + turn - 1, label)
			# El Bufon tira varias bombas por vuelta, y no siempre las mismas: basta con lo de arriba.
			if boss is BossJester:
				continue
			# Desde la fase 2 las vueltas alternan el ataque de siempre y el nuevo (P8b): el mismo
			# ataque vuelve cada dos vueltas.
			var step: int = 1 if stage == 0 else 2
			for index: int in range(step, starts.size()):
				assert_almost_eq(
					starts[index] - starts[index - step],
					wanted * step,
					PERIOD_TOLERANCE_MS,
					"%s fase %d: cada %d ms" % [label, stage + 1, wanted * step],
				)


func test_no_turn_is_cut_and_turns_keep_counting() -> void:
	for boss: MechBoss in _all():
		var label: String = _name(boss)
		for stage: int in range(1, MechBoss.STAGES):
			var start: int = boss.get_stage_start(stage)
			assert_eq(
				boss.get_phase_at(start),
				0,
				"%s: la fase %d empieza vuelta" % [label, stage + 1],
			)
			assert_false(boss.is_attacking_at(start - 1), "%s: no corta un ataque" % label)
			assert_false(boss.is_attacking_at(start), label)
			assert_eq(
				boss.get_turn_at(start),
				boss.get_turn_at(start - 1) + 1,
				"%s: la cuenta de vueltas sigue" % label,
			)
		var turn: int = boss.get_turn_at(0)
		for at: int in range(0, 130000, 250):
			var now: int = boss.get_turn_at(at)
			assert_true(now == turn or now == turn + 1, "%s: vuelta %d a %d ms" % [label, now, at])
			turn = now


func test_the_armour_keeps_alternating_sides_across_stages() -> void:
	var armour: BossArmour = _make(HazardAnchor.Kind.BOSS_ARMOUR) as BossArmour
	for stage: int in range(1, MechBoss.STAGES):
		var start: int = armour.get_stage_start(stage)
		assert_ne(
			armour.get_throw_side_at(start),
			armour.get_throw_side_at(start - 1),
			"al cambiar de fase lanza al otro lado",
		)


func test_every_attack_is_warned_for_long_enough() -> void:
	for boss: MechBoss in _all():
		var label: String = _name(boss)
		for stage: int in MechBoss.STAGES:
			var start: int = boss.get_stage_start(stage)
			var period: int = boss.get_stage_period(stage)
			for attack_ms: int in _attack_starts(boss, start, start + period * 3):
				var warned: bool = true
				for back: int in range(SCAN_STEP_MS, MIN_WARNING_MS + 1, SCAN_STEP_MS):
					warned = warned and boss.is_warning_at(attack_ms - back)
				assert_true(
					warned,
					"%s fase %d: el ataque de %d ms avisa %d ms antes"
					% [label, stage + 1, attack_ms, MIN_WARNING_MS],
				)


func test_stunned_it_does_not_warn() -> void:
	var boss: MechBoss = _make(HazardAnchor.Kind.BOSS_DOORKEEPER)
	var slam: int = (boss as BossDoorkeeper).get_slam_phase()
	var warning_ms: int = slam - 100
	assert_true(boss.is_warning_at(warning_ms))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, 0)
	boss.apply_state(0, 0, 100000, 0)
	assert_false(boss.is_warning_at(warning_ms), "mareado no avisa")


func test_stage_flash_colors_and_description() -> void:
	for boss: MechBoss in _all():
		var label: String = _name(boss)
		var second: int = boss.get_stage_start(1)
		assert_eq(boss.get_stage_flash_at(second - 1), 0.0, "%s: en la fase 1 no destella" % label)
		assert_eq(boss.get_stage_flash_at(second), 1.0, "%s: destella al cambiar" % label)
		assert_eq(
			boss.get_stage_flash_at(second + MechBoss.STAGE_FLASH_MS),
			0.0,
			"%s: y se apaga" % label,
		)
		var own: Color = Color(0.2, 0.3, 0.4)
		assert_eq(boss.get_eye_color(0, own), own, label)
		assert_eq(boss.get_eye_color(second, own), MechBoss.STAGE_COLORS[1], label)
		assert_eq(boss.get_eye_color(boss.get_stage_start(2), own), MechBoss.STAGE_COLORS[2], label)
		assert_true(boss.describe_at(0).ends_with("0"), label)
		assert_true(boss.describe_at(boss.get_stage_start(2)).ends_with("2"), label)


func test_every_guardian_draws_every_stage() -> void:
	var bosses: Array[MechBoss] = _all()
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, 0)
	for boss: MechBoss in bosses:
		for stage: int in MechBoss.STAGES:
			var start: int = boss.get_stage_start(stage)
			for offset: int in [0, 300, 900, 1500, 2100, 2600]:
				boss.shown_ms = start + offset
				boss.queue_redraw()
				await wait_physics_frames(1)
		assert_true(boss.is_inside_tree(), _name(boss))


func test_it_roars_once_on_each_stage_change() -> void:
	var boss: MechBoss = _make(HazardAnchor.Kind.BOSS_THRONE)
	var sfx: TrapSfx = TrapSfx.new()
	add_child_autofree(sfx)
	var centers: PackedVector2Array = PackedVector2Array([Vector2.ZERO])
	var second: int = boss.get_stage_start(1)
	var third: int = boss.get_stage_start(2)
	assert_eq(sfx.observe(boss, second - 20, centers), &"", "la primera vez solo apunta")
	assert_eq(sfx.observe(boss, second - 10, centers), &"")
	assert_eq(sfx.observe(boss, second, centers), SfxTraps.BOSS_ROAR, "ruge al pasar a la 2")
	assert_eq(sfx.observe(boss, second + 10, centers), &"", "una vez")
	assert_eq(sfx.observe(boss, third, centers), SfxTraps.BOSS_ROAR, "y al pasar a la 3")
	assert_eq(sfx.observe(boss, third + 10, centers), &"")
	assert_not_null(SfxTraps.get_recipe(SfxTraps.BOSS_ROAR))
	assert_lte(SfxTraps.get_recipe(SfxTraps.BOSS_ROAR).get_duration_ms(), 600.0)


## Cuanto se pasa (>1) o se queda (<1) el golpe de saca del nivel, a ese % antes del golpe: lo mayor entre
## lo que sube y lo que recorre, cada uno partido por lo que hace falta.
func _ko_ratio(attack: AttackData, percent_before: float) -> float:
	var kb: float = attack.compute_knockback(percent_before + attack.damage)
	var speed: float = Knockback.get_launch_speed(kb, SpawnManager.CONFIG.max_launch_speed)
	var gravity: float = Knockback.BASE_GRAVITY
	var angle: float = deg_to_rad(attack.angle_degrees)
	var rise: float = pow(speed * sin(angle), 2.0) / (2.0 * gravity)
	var run: float = speed * speed * sin(2.0 * angle) / gravity
	return maxf(rise / KO_RISE, run / KO_RANGE)


func test_guardian_hits_punish_hard_but_do_not_kill_on_touch() -> void:
	for kind: int in KINDS:
		var attack: AttackData = TrapAuthority.ATTACKS[kind]
		assert_false(Trap.LETHAL_KINDS.has(kind), "%s no mata al tocarlo" % attack.display_name)
		assert_between(attack.damage, MIN_DAMAGE, MAX_DAMAGE, attack.display_name)
		assert_gte(
			_ko_ratio(attack, KILLS_AT),
			MARGIN,
			"%s al %.0f %% saca del nivel" % [attack.display_name, KILLS_AT],
		)
		assert_lte(
			_ko_ratio(attack, SURVIVES_AT),
			1.0 / MARGIN,
			"%s al %.0f %% aun no" % [attack.display_name, SURVIVES_AT],
		)


func test_the_stage_length_is_checked() -> void:
	var guardian: MechGuardian = MechGuardian.new()
	assert_eq(guardian.stage_ms, 40000)
	guardian.stage_ms = 500
	assert_eq(guardian.validate().size(), 1)
