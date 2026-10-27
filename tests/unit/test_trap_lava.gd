extends GutTest
## La lava del nivel 5: desde la sub-fase P7 mata al tocarla (antes, 12 % y recto hacia arriba). Partida
## local con un arbol minimo como el de Main (ver test_trap_spikes.gd, que prueba el marco), con su
## MatchReferee para decidir el KO. El jugador 0 esta metido en la lava y el 1, de pie en un islote.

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
	_root.add_child(MatchReferee.new())
	_traps = TrapAuthority.create(_spawner, null)
	_root.add_child(_traps)
	add_child_autofree(_root)
	_traps.load_traps(_level)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	_spawner.host_spawn_player(P0, IN_LAVA)
	_spawner.host_spawn_player(P1, ON_ISLAND)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, LevelLoader.LEVEL_05)
	_enter_match()
	_hits.clear()
	_combat.hit_confirmed.connect(_on_hit)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


## Mete a los dos jugadores en la partida con 3 vidas (lo que haria MatchReferee al empezar la ronda):
## sin esto el KO de una trampa mortal no tiene a quien quitar la vida.
func _enter_match() -> void:
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.valid = true
	state.in_match_mask = 0b11
	state.stocks_per_player = 3
	state.stocks = PackedInt32Array([3, 3, 0, 0])
	MatchState.host_announce_stocks(state)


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
	assert_true(lava.is_lethal(), "mata al tocarla (sub-fase P7)")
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


func test_lava_kills_whoever_touches_it() -> void:
	var life: int = _spawner.get_life_id(P0)
	_burn()
	assert_eq(_hits.size(), 0, "no abre ningun golpe")
	assert_eq(_traps.ko_log, PackedStringArray(["%d>%d:%d" % [LAVA, P0, life]]))
	assert_eq(MatchState.get_stocks(P0), 2, "pierde una vida")
	assert_eq(MatchState.get_stocks(P1), 3)
	assert_eq(MatchState.get_percent_tenths(P0), 0, "sin dano: la vida entera")
	assert_eq(_traps.get_total_discards(), 0)


func test_owner_reports_only_the_player_in_the_lava_and_does_not_launch_it() -> void:
	_traps._watch_own_players(NetManager.now_ms())
	assert_eq(_traps.touches_sent, 1)
	assert_eq(_hits.size(), 0, "una trampa mortal no se predice ni lanza")
	assert_eq(_traps.ko_log.size(), 1)
	assert_eq(MatchState.get_stocks(P0), 2)


## El KO de la lava se apunta a quien le dio el ultimo golpe (lo empujo a la lava), como cualquier KO.
func test_the_ko_goes_to_whoever_pushed_the_victim_in() -> void:
	var kos: Array[Protocol.KoEvent] = []
	var on_ko: Callable = func(ko: Protocol.KoEvent) -> void:
		kos.append(ko)
	MatchState.player_ko.connect(on_ko)
	var commit: Protocol.HitCommit = Protocol.HitCommit.new()
	commit.valid = true
	commit.result = Protocol.HitResult.HIT
	commit.attacker_id = P1
	commit.victim_id = P0
	commit.victim_life = _spawner.get_life_id(P0)
	_combat.hit_committed.emit(commit)
	_burn()
	MatchState.player_ko.disconnect(on_ko)
	assert_eq(kos.size(), 1)
	assert_eq(kos[0].victim_id, P0)
	assert_eq(kos[0].attacker_id, P1, "se apunta a quien lo empujo")
	assert_eq(kos[0].cause, Protocol.KoCause.TRAP)
