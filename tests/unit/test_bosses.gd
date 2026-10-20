extends GutTest
## Los guardianes del trono (tema Jefes, docs/LORE.md), sin red: su patron es funcion pura de la hora de la
## ronda, el mareo (sin aguante y antes de la hora a la que despierta no ataca), lo que les quita aguante y sus
## datos. El Portero: aviso, golpe y dos ondas a ras de suelo que se esquivan saltando.

const ZONE: Rect2 = Rect2(-600.0, -400.0, 1200.0, 400.0)

var _boss: BossDoorkeeper = null


func before_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_boss = BossDoorkeeper.new()
	_boss.setup(
		1,
		HazardAnchor.Kind.BOSS_DOORKEEPER,
		ZONE,
		TrapAuthority.ATTACKS[HazardAnchor.Kind.BOSS_DOORKEEPER],
	)
	_boss.configure(MechGuardian.new())
	add_child_autofree(_boss)


func test_the_guardian_data_are_checked() -> void:
	assert_true(MechGuardian.new().validate().is_empty(), "los de por defecto valen")
	var bad: MechGuardian = MechGuardian.new()
	bad.toughness = 0
	bad.stun_ms = 50
	bad.period_ms = 100000
	assert_eq(bad.validate().size(), 3)
	assert_true(
		TrapAuthority.validate_attacks().is_empty(),
		"los golpes de las trampas (con el del Portero) valen",
	)


func test_the_doorkeeper_warns_then_slams_and_waves_run_along_the_floor() -> void:
	var period: int = _boss.spec.period_ms
	var slam: int = _boss.get_slam_phase()
	assert_false(
		_boss.is_attacking_at(slam - BossDoorkeeper.WINDUP_MS + 10),
		"durante el aviso, aun no pega",
	)
	assert_true(_boss.is_attacking_at(slam + 10), "al golpear, si")
	var floor_y: float = ZONE.end.y
	var center: float = ZONE.get_center().x
	var after: int = slam + 400
	var reach: float = 400.0 * BossDoorkeeper.WAVE_SPEED / 1000.0
	assert_almost_eq(_boss.get_wave_reach_at(after), reach, 0.5)
	assert_eq(
		_boss.get_attack_gap(Vector2(center + reach, floor_y - 10.0), after),
		0.0,
		"a ras de suelo, la onda derecha da",
	)
	assert_eq(
		_boss.get_attack_gap(Vector2(center - reach, floor_y - 10.0), after),
		0.0,
		"y la izquierda",
	)
	assert_gt(
		_boss.get_attack_gap(Vector2(center + reach, floor_y - 120.0), after),
		0.0,
		"saltando, no",
	)
	assert_gt(
		_boss.get_attack_gap(Vector2(center + reach + 200.0, floor_y - 10.0), after),
		0.0,
		"lejos del frente, no",
	)
	assert_false(_boss.is_attacking_at(period + 10), "la vuelta siguiente empieza tranquila")
	assert_eq(
		_boss.describe_at(after),
		_boss.describe_at(after + period),
		"el patron se repite igual",
	)


func test_without_toughness_it_is_stunned_until_it_wakes_up() -> void:
	var slam: int = _boss.get_slam_phase() + 50
	var start_ms: int = 100000
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, start_ms)
	var wake: int = start_ms + slam + 2000
	assert_true(_boss.apply_state(0, 0, wake, 0))
	assert_true(_boss.is_stunned_at(slam), "sin aguante y antes de despertar: mareado")
	assert_false(_boss.is_active_at(slam), "mareado no ataca")
	assert_true(_boss.is_attacking_at(slam), "aunque su patron siga corriendo")
	assert_eq(_boss.get_wake_ms(), wake)
	assert_false(_boss.is_stunned_at(slam + 2001), "pasada la hora, despierta")
	_boss.apply_state(0, _boss.get_max_toughness(0), wake, -1)
	assert_false(_boss.is_stunned_at(slam), "entero, no esta mareado")
	assert_eq(_boss.get_wake_ms(), -1)


func test_what_takes_toughness_away() -> void:
	var jab: AttackData = AttackData.new()
	jab.damage = 5.0
	var strong: AttackData = AttackData.new()
	strong.damage = 13.0
	assert_eq(_boss.get_strike_loss(0, jab), 0, "el jab no lo marea")
	assert_eq(_boss.get_strike_loss(0, strong), 13)
	assert_eq(_boss.get_blast_loss(0, 0.5, 20.0), 20, "una explosion, el doble")
	var body: Rect2 = _boss.get_body_rect_at(0)
	assert_true(ZONE.encloses(body), "el cuerpo cabe en la zona")
	var through: PackedVector2Array = PackedVector2Array(
		[body.get_center() - Vector2(500.0, 0.0), body.get_center() + Vector2(500.0, 0.0)]
	)
	assert_eq(_boss.find_bullet_part(through, false), 0, "una bala que le cruza le da")
	var above: PackedVector2Array = PackedVector2Array(
		[Vector2(-600.0, body.position.y - 50.0), Vector2(600.0, body.position.y - 50.0)]
	)
	assert_eq(_boss.find_bullet_part(above, false), MechProp.NO_PART, "una que pasa por encima, no")
	assert_true(
		_boss.touches_capsule(
			0,
			body.get_center() + Vector2(body.size.x * 0.5 + 10.0, 0.0),
			Vector2.LEFT,
			40.0,
			10.0,
		),
		"un golpe pegado al cuerpo le da",
	)
	assert_eq(_boss.get_blast_gap(0, body.get_center()), 0.0)


func test_the_armour_throws_its_sword_like_a_boomerang_to_alternating_sides() -> void:
	var armour: BossArmour = _make(BossArmour.new(), HazardAnchor.Kind.BOSS_ARMOUR) as BossArmour
	var period: int = armour.spec.period_ms
	var throw: int = armour.get_throw_phase()
	assert_false(armour.is_attacking_at(throw - 10), "con la espada en la mano, no da")
	var half: int = throw + BossArmour.FLIGHT_MS / 2
	var tip: Vector2 = armour.get_sword_center_at(half)
	assert_almost_eq(
		tip.x,
		ZONE.end.x - BossArmour.SWORD_SIZE.x * 0.5,
		1.0,
		"a mitad del viaje, en el borde derecho",
	)
	assert_eq(armour.get_attack_gap(tip, half), 0.0)
	assert_gt(
		armour.get_attack_gap(tip - Vector2(0.0, 120.0), half),
		0.0,
		"por encima de la espada, no",
	)
	assert_lt(
		armour.get_sword_center_at(period + half).x,
		ZONE.get_center().x,
		"la vuelta siguiente, a la izquierda",
	)
	assert_false(armour.is_attacking_at(throw + BossArmour.FLIGHT_MS + 10), "y vuelve a la mano")
	assert_eq(
		armour.describe_at(half),
		armour.describe_at(half + 2 * period),
		"cada dos vueltas, igual",
	)


func test_the_jester_throws_pies_and_bombs_that_land_in_the_same_place_everywhere() -> void:
	var jester: BossJester = _make(BossJester.new(), HazardAnchor.Kind.BOSS_JESTER) as BossJester
	var twin: BossJester = _make(BossJester.new(), HazardAnchor.Kind.BOSS_JESTER) as BossJester
	var bombs: int = 0
	for turn: int in 4:
		for index: int in BossJester.THROWS:
			var x: float = jester.get_target_x(turn, index)
			assert_eq(x, twin.get_target_x(turn, index), "sin azar: otro proceso ve lo mismo")
			assert_between(
				x,
				ZONE.position.x + BossJester.BLAST_RADIUS,
				ZONE.end.x - BossJester.BLAST_RADIUS,
			)
			assert_gt(
				absf(x - ZONE.get_center().x),
				BossJester.BODY_SIZE.x * 0.5,
				"lejos del propio Bufon",
			)
			if jester.is_bomb(turn, index):
				bombs += 1
	assert_between(bombs, 4, 8, "unas son bombas y otras tartas")
	# La primera bomba de la vuelta 0: vuela, cae y explota donde dijo.
	var index_bomb: int = 0 if jester.is_bomb(0, 0) else 1
	var thrown: int = roundi(jester.spec.period_ms * BossJester.THROW_AT[index_bomb])
	assert_ne(jester.get_flying_point(thrown + 100, index_bomb), Vector2.INF, "en el aire")
	assert_false(jester.is_attacking_at(thrown + 100), "en el aire no hace dano")
	var landed: int = thrown + BossJester.FLIGHT_MS + 20
	var blast: Vector2 = jester.get_blast_point(landed, index_bomb)
	assert_almost_eq(blast.x, jester.get_target_x(0, index_bomb), 0.5)
	assert_eq(
		jester.get_attack_gap(blast + Vector2(BossJester.BLAST_RADIUS - 5.0, 0.0), landed),
		0.0,
	)
	assert_gt(
		jester.get_attack_gap(blast + Vector2(BossJester.BLAST_RADIUS + 40.0, 0.0), landed),
		0.0,
	)
	var pie: int = 1 - index_bomb if not jester.is_bomb(0, 1 - index_bomb) else 2
	if not jester.is_bomb(0, pie):
		var pie_landed: int = roundi(jester.spec.period_ms * BossJester.THROW_AT[pie]) + BossJester.FLIGHT_MS + 20
		assert_eq(jester.get_blast_point(pie_landed, pie), Vector2.INF, "una tarta no explota")


func test_every_guardian_draws_awake_and_stunned() -> void:
	var guardians: Array[MechBoss] = [
		_boss,
		_make(BossArmour.new(), HazardAnchor.Kind.BOSS_ARMOUR),
		_make(BossJester.new(), HazardAnchor.Kind.BOSS_JESTER),
	]
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, 0)
	for guardian: MechBoss in guardians:
		for at: int in [0, 1000, 2000, 2500, 3000]:
			guardian.shown_ms = at
			guardian.queue_redraw()
			await wait_physics_frames(1)
		guardian.apply_state(0, 0, 100000, 0)
		guardian.queue_redraw()
		await wait_physics_frames(1)
		assert_true(guardian.is_stunned_at(1000), HazardAnchor.get_name_of(guardian.kind))


func _make(boss: MechBoss, kind: int) -> MechBoss:
	boss.setup(2, kind, ZONE, TrapAuthority.ATTACKS[kind])
	boss.configure(MechGuardian.new())
	add_child_autofree(boss)
	return boss


func test_the_throne_opens_its_eyes_and_crushes_its_seat() -> void:
	var throne: BossThrone = _make(BossThrone.new(), HazardAnchor.Kind.BOSS_THRONE) as BossThrone
	var slam: int = throne.get_slam_phase()
	assert_false(
		throne.is_attacking_at(slam - BossThrone.WINDUP_MS + 10),
		"con los ojos abiertos, aun no",
	)
	assert_true(throne.is_attacking_at(slam + 10), "al aplastar, si")
	assert_false(throne.is_attacking_at(slam + BossThrone.CRUSH_MS + 10), "y dura poco")
	var crush: Rect2 = throne.get_crush_rect()
	var seat: Vector2 = Vector2(ZONE.get_center().x, ZONE.end.y - BossThrone.SEAT_HEIGHT)
	assert_true(crush.has_point(seat), "aplasta el asiento")
	assert_eq(throne.get_attack_gap(seat, slam + 10), 0.0)
	assert_gt(
		throne.get_attack_gap(Vector2(ZONE.end.x - 20.0, ZONE.end.y - 10.0), slam + 10),
		0.0,
		"lejos, no",
	)
	assert_true(ZONE.encloses(throne.get_body_rect_at(0)), "el trono cabe en la zona")
	assert_true(ZONE.encloses(crush), "lo que aplasta, tambien")
