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
