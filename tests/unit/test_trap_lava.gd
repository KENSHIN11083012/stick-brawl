extends GutTest
## La lava del nivel 5: 12 % y recto hacia arriba, nunca muerte instantanea. Partida local con un
## arbol minimo como el de Main (ver test_trap_spikes.gd, que prueba el marco). El jugador 0 esta
## metido en la lava y el 1, de pie en un islote.

const HOST: int = 1
const P0: int = 0
const P1: int = 1
const LAVA: int = 1
const IN_LAVA: Vector2 = Vector2(360.0, 220.0)
const ON_ISLAND: Vector2 = Vector2(150.0, 4.0)

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _traps: TrapAuthority = null
var _level: Level = null
var _hits: Array[Protocol.HitEvent] = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_root = Node.new()
	_root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	_root.add_child(world)
	var players: Node2D = Node2D.new()
	players.name = "Players"
	world.add_child(players)
	_level = LevelLoader.LEVELS[LevelLoader.LEVEL_05].instantiate() as Level
	_level.name = "Level"
	world.add_child(_level)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	_traps = TrapAuthority.create(_spawner, null)
	_root.add_child(_traps)
	add_child_autofree(_root)
	_traps.load_traps(_level)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	_spawner.host_spawn_player(P0, IN_LAVA)
	_spawner.host_spawn_player(P1, ON_ISLAND)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, LevelLoader.LEVEL_05)
	_hits.clear()
	_combat.hit_confirmed.connect(_on_hit)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


## Aviso de que el jugador 0 toca la lava, como si el anterior aceptado fuera de hace un segundo.
func _burn() -> void:
	var key: int = TrapAuthority.make_key(P0, _spawner.get_life_id(P0), LAVA)
	if _traps._accepted_at.has(key):
		_traps._accepted_at[key] -= 1000
	var touch: TrapAuthority.Touch = TrapAuthority.Touch.new()
	touch.valid = true
	touch.player_id = P0
	touch.life_id = _spawner.get_life_id(P0)
	touch.trap_id = LAVA
	touch.time_ms = NetManager.now_ms()
	touch.source = Vector2(IN_LAVA.x, 230.0)
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.TRAP_HIT,
		TrapAuthority.encode_touch(touch),
	)
	_combat._physics_process(0.0)


func _launch_speed(percent_after: float) -> float:
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	return Knockback.get_launch_speed(
		_traps.get_trap(LAVA).attack.compute_knockback(percent_after),
		SpawnManager.CONFIG.max_launch_speed,
		gravity,
	)


func test_level_five_has_one_lava_trap_with_the_plan_numbers() -> void:
	assert_eq(_traps.get_traps().size(), 1)
	var lava: TrapLava = _traps.get_trap(LAVA) as TrapLava
	assert_not_null(lava, "es una TrapLava")
	assert_eq(lava.kind, HazardAnchor.Kind.LAVA)
	assert_eq(lava.zone, Rect2(-850.0, 190.0, 1640.0, 80.0))
	assert_eq(lava.attack.id, TrapAuthority.ATTACK_LAVA)
	assert_eq(lava.attack.id, 41)
	assert_eq(lava.attack.damage, 12.0)
	assert_eq(lava.attack.angle_degrees, 90.0, "recto hacia arriba")
	assert_eq(lava.get_cooldown_ms(), 500)
	var problems: PackedStringArray = TrapAuthority.validate_attacks()
	assert_eq(problems.size(), 0, "; ".join(problems))
	assert_false(ContentDB.has_attack(41))


func test_touch_is_pure_and_comes_from_below() -> void:
	var lava: Trap = _traps.get_trap(LAVA)
	var inside: PackedFloat32Array = StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, IN_LAVA)
	var above: PackedFloat32Array = StickmanPuppet.make_standing_pose(
		SpawnManager.CONFIG,
		ON_ISLAND,
	)
	for elapsed_ms: int in [-3000, 0, 1, 1599, 1600, 3200, 987654]:
		assert_eq(
			lava.find_touch(inside, elapsed_ms),
			Vector2(360.0, 230.0),
			"hora %d" % elapsed_ms,
		)
		assert_eq(lava.find_touch(above, elapsed_ms), Trap.NO_TOUCH, "hora %d" % elapsed_ms)
		assert_true(lava.is_active_at(elapsed_ms))
	assert_eq(lava.get_reach_rect(), lava.zone)
	# Fuera de la franja por los lados no hay lava: por ahi se cae sin mas.
	assert_gt(lava.get_gap_at(Vector2(900.0, 220.0), 0), 0.0)


func test_glow_is_a_pure_function_of_the_round_clock() -> void:
	var period: int = TrapLava.PULSE_PERIOD_MS
	for elapsed_ms: int in [-5000, -1, 0, 1, 799, 1600, 3199, 3200, 100000]:
		var glow: float = TrapLava.get_glow_at(elapsed_ms)
		assert_between(glow, 1.0 - TrapLava.PULSE_DEPTH, 1.0, "hora %d" % elapsed_ms)
		assert_eq(TrapLava.get_glow_at(elapsed_ms + period), glow, "se repite cada periodo")
		assert_eq(TrapLava.get_glow_at(elapsed_ms), glow, "la misma hora da lo mismo")
	assert_eq(TrapLava.get_glow_at(0), 1.0)
	assert_almost_eq(TrapLava.get_glow_at(period / 2), 1.0 - TrapLava.PULSE_DEPTH, 0.0001)


func test_lava_burns_exactly_twelve_percent_and_launches_straight_up() -> void:
	_burn()
	assert_eq(_hits.size(), 1)
	var hit: Protocol.HitEvent = _hits[0]
	assert_eq(hit.attacker_id, -1)
	assert_eq(hit.attack_id, 41)
	assert_eq(hit.attack_seq, LAVA)
	assert_eq(hit.damage_tenths, 120)
	assert_false(hit.flinch)
	assert_eq(hit.hitstun_ticks, Trap.MAX_HITSTUN_TICKS)
	assert_almost_eq(hit.velocity.x, 0.0, 0.001, "nada hacia los lados")
	assert_lt(hit.velocity.y, 0.0, "hacia arriba")
	assert_almost_eq(hit.velocity.length(), _launch_speed(12.0), 0.01)
	assert_eq(MatchState.get_percent_tenths(P0), 120)
	assert_eq(MatchState.get_percent(P0), 12.0)
	_burn()
	_burn()
	assert_eq(MatchState.get_percent_tenths(P0), 360, "12.0 + 12.0 + 12.0")
	assert_gt(_hits[2].velocity.length(), _hits[0].velocity.length(), "cada rebote, mas fuerte")
	assert_eq(MatchState.get_percent_tenths(P1), 0)
	assert_eq(_traps.get_total_discards(), 0)


func test_owner_reports_only_the_player_in_the_lava() -> void:
	_traps._watch_own_players(NetManager.now_ms())
	assert_eq(_traps.touches_sent, 1)
	assert_eq(_hits.size(), 1)
	assert_eq(_hits[0].victim_id, P0)
	assert_eq(_hits[0].hit_position, Vector2(360.0, 230.0))


func test_the_bounce_never_reaches_the_top_blast_zone_at_playable_percents() -> void:
	# La lava lanza hacia arriba: que el rebote no saque a nadie por arriba ni con un % absurdo.
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var lava: Trap = _traps.get_trap(LAVA)
	var room: float = lava.zone.position.y - _level.blast_rect.position.y
	var last: float = 0.0
	for percent: float in [12.0, 100.0, 200.0, 300.0]:
		var speed: float = _launch_speed(percent)
		var apex: float = speed * speed / (2.0 * gravity)
		assert_lt(apex, room, "al %.0f %% sube %.0f px (hay %.0f)" % [percent, apex, room])
		assert_gt(apex, last, "y cada vez mas")
		last = apex
	# Al 12 % (el primer rebote) sube lo que un salto: unos 200 px.
	var first: float = _launch_speed(12.0)
	assert_between(first * first / (2.0 * gravity), 180.0, 230.0)
