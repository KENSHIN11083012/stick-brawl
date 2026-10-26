extends GutTest
## La sierra del nivel 2: 30 % (sub-fase P7; antes 14), y un vaiven y un giro que son funcion pura de la hora de la ronda.
## Partida local con un arbol minimo como el de Main (ver test_trap_spikes.gd, que prueba el marco).
## El jugador 0 esta abajo en el hueco entre las islas (donde la sierra llega a mitad de vaiven) y el
## 1, de pie en una isla.

const HOST: int = 1
const P0: int = 0
const P1: int = 1
const SAW: int = 1
const LOW_SPOT: Vector2 = Vector2(30.0, 250.0)
const ON_ISLAND: Vector2 = Vector2(-600.0, -56.0)
const TOP: Vector2 = Vector2(0.0, -20.0)
const BOTTOM: Vector2 = Vector2(0.0, 190.0)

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
	_level = LevelLoader.LEVELS[LevelLoader.LEVEL_02].instantiate() as Level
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
	_spawner.host_spawn_player(P0, LOW_SPOT)
	_spawner.host_spawn_player(P1, ON_ISLAND)
	_hits.clear()
	_combat.hit_confirmed.connect(_on_hit)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _saw() -> TrapSaw:
	return _traps.get_trap(SAW) as TrapSaw


## Pone la ronda en juego como si hubiera empezado hace `elapsed_ms`.
func _play_at(elapsed_ms: int) -> void:
	MatchState.host_announce(
		MatchState.Phase.PLAYING,
		1,
		LevelLoader.LEVEL_02,
		NetManager.now_ms() - elapsed_ms,
	)


func _standing(hip: Vector2) -> PackedFloat32Array:
	return StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, hip)


func test_level_two_has_one_saw_with_the_plan_numbers() -> void:
	assert_eq(_traps.get_traps().size(), 1)
	var saw: TrapSaw = _saw()
	assert_not_null(saw, "es una TrapSaw")
	assert_eq(saw.kind, HazardAnchor.Kind.SAW)
	assert_eq(saw.radius, 48.0)
	assert_eq(saw.attack.id, TrapAuthority.ATTACK_SAW)
	assert_eq(saw.attack.id, 42)
	assert_eq(saw.attack.damage, 30.0)
	assert_eq(saw.get_cooldown_ms(), 500)
	assert_true(saw.is_clock_driven())
	var problems: PackedStringArray = TrapAuthority.validate_attacks()
	assert_eq(problems.size(), 0, "; ".join(problems))
	assert_false(ContentDB.has_attack(42))


func test_position_is_a_pure_function_of_the_round_clock() -> void:
	var saw: TrapSaw = _saw()
	assert_eq(saw.get_center_at(0), TOP, "a la hora 0, arriba")
	assert_almost_eq(saw.get_center_at(2000).y, BOTTOM.y, 0.001, "a medio periodo, abajo")
	assert_almost_eq(saw.get_center_at(1000).y, 85.0, 0.001, "a un cuarto, en medio")
	assert_almost_eq(saw.get_center_at(3000).y, 85.0, 0.001)
	assert_eq(saw.get_center_at(4000), TOP, "y vuelve")
	var period: int = TrapSaw.TRAVEL_PERIOD_MS
	for elapsed_ms: int in [-7000, -3000, -1, 0, 1, 777, 1999, 2001, 3999, 123456789]:
		var center: Vector2 = saw.get_center_at(elapsed_ms)
		assert_eq(center.x, 0.0, "solo sube y baja")
		assert_between(center.y, TOP.y, BOTTOM.y, "hora %d" % elapsed_ms)
		assert_eq(saw.get_center_at(elapsed_ms + period), center, "se repite cada periodo")
		assert_eq(saw.get_center_at(elapsed_ms), center, "la misma hora da lo mismo")
	# La cuenta atras (horas negativas) sigue la misma funcion: 3 s antes = a 1 s del periodo.
	assert_eq(saw.get_center_at(-3000), saw.get_center_at(1000))


func test_two_processes_compute_the_same_saw() -> void:
	# Otra sierra hecha aparte del mismo nivel (como la del otro proceso): mismas respuestas, en
	# cualquier orden en que se pregunte.
	var other_level: Level = LevelLoader.LEVELS[LevelLoader.LEVEL_02].instantiate() as Level
	add_child_autofree(other_level)
	var others: Array[Trap] = TrapAuthority.build_traps(other_level)
	var theirs: TrapSaw = others[0] as TrapSaw
	autofree(theirs)
	var mine: TrapSaw = _saw()
	assert_eq(theirs.trap_id, mine.trap_id)
	var times: Array[int] = []
	for step: int in 800:
		times.append(-3000 + step * 37)
	for elapsed_ms: int in times:
		assert_eq(mine.describe_at(elapsed_ms), theirs.describe_at(elapsed_ms))
	times.reverse()
	var same: bool = true
	for elapsed_ms: int in times:
		same = same and mine.get_center_at(elapsed_ms) == theirs.get_center_at(elapsed_ms)
		same = same and TrapSaw.get_angle_at(elapsed_ms) == TrapSaw.get_angle_at(elapsed_ms)
	assert_true(same, "identicas bit a bit")


func test_spin_is_a_pure_function_of_the_round_clock() -> void:
	assert_eq(TrapSaw.get_angle_at(0), 0.0)
	assert_almost_eq(TrapSaw.get_angle_at(450), PI, 0.0001, "media vuelta a medio periodo")
	assert_almost_eq(TrapSaw.get_angle_at(225), PI * 0.5, 0.0001)
	for elapsed_ms: int in [-2000, -1, 0, 1, 899, 900, 5555]:
		var angle: float = TrapSaw.get_angle_at(elapsed_ms)
		assert_between(angle, 0.0, TAU)
		assert_eq(TrapSaw.get_angle_at(elapsed_ms + TrapSaw.SPIN_PERIOD_MS), angle)


func test_the_saw_moves_smoothly_and_stays_inside_its_reach() -> void:
	var saw: TrapSaw = _saw()
	var reach: Rect2 = saw.get_reach_rect()
	assert_eq(reach, Rect2(-48.0, -68.0, 96.0, 306.0))
	var worst_step: float = 0.0
	var before: Vector2 = saw.get_center_at(0)
	for elapsed_ms: int in range(8, 4100, 8):
		var center: Vector2 = saw.get_center_at(elapsed_ms)
		worst_step = maxf(worst_step, center.distance_to(before))
		before = center
		assert_true(reach.grow(-saw.radius + 0.001).has_point(center), "hora %d" % elapsed_ms)
	# 210 px de ida en 2 s: en un tick (8 ms) no se mueve mas de 1.4 px.
	assert_lt(worst_step, 1.4)
	assert_gt(worst_step, 1.0)


func test_what_it_touches_depends_on_the_time() -> void:
	var saw: TrapSaw = _saw()
	var low: PackedFloat32Array = _standing(LOW_SPOT)
	assert_eq(saw.find_touch(low, 0), Trap.NO_TOUCH, "con la sierra arriba, abajo no toca")
	assert_eq(saw.find_touch(low, 1000), Trap.NO_TOUCH)
	assert_ne(saw.find_touch(low, 2000), Trap.NO_TOUCH, "a medio vaiven esta alli")
	assert_eq(saw.find_touch(low, 4000), Trap.NO_TOUCH)
	assert_ne(saw.find_touch(low, 6000), Trap.NO_TOUCH)
	# El golpe viene del filo, del lado de la cadera.
	var source: Vector2 = saw.find_touch(low, 2000)
	assert_almost_eq(source.distance_to(BOTTOM), 48.0, 0.001)
	assert_gt(source.x, 0.0)
	assert_gt(source.y, BOTTOM.y)
	assert_eq(saw.get_gap_at(BOTTOM, 2000), 0.0)
	assert_almost_eq(saw.get_gap_at(BOTTOM + Vector2(58.0, 0.0), 2000), 10.0, 0.001)
	assert_almost_eq(saw.get_gap_at(BOTTOM, 0), 210.0 - 48.0, 0.001)
	assert_eq(saw.get_push_side(Vector2(30.0, 250.0), 2000), 1)
	assert_eq(saw.get_push_side(Vector2(-30.0, 250.0), 2000), -1)


func test_node_shows_what_the_clock_says() -> void:
	var saw: TrapSaw = _saw()
	for elapsed_ms: int in [0, 500, 2000, 3210]:
		saw._show(elapsed_ms)
		assert_eq(saw.shown_ms, elapsed_ms)
		assert_eq(saw.global_position, saw.get_center_at(elapsed_ms))
		assert_almost_eq(saw.rotation, TrapSaw.get_angle_at(elapsed_ms), 0.0001)
		assert_almost_eq(saw.get_show_error(), 0.0, 0.001)


func test_saw_cuts_exactly_thirty_percent_and_launches_away() -> void:
	_play_at(2000)
	_traps._watch_own_players(NetManager.now_ms())
	assert_eq(_traps.touches_sent, 1, "el 0 esta donde la sierra; el 1, en la isla")
	assert_eq(_hits.size(), 1)
	var hit: Protocol.HitEvent = _hits[0]
	assert_eq(hit.attacker_id, -1)
	assert_eq(hit.victim_id, P0)
	assert_eq(hit.attack_id, 42)
	assert_eq(hit.attack_seq, SAW)
	assert_eq(hit.damage_tenths, 300)
	assert_false(hit.flinch)
	assert_eq(hit.facing, 1, "esta a la derecha de la sierra")
	var attack: AttackData = _saw().attack
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var wanted: Vector2 = Knockback.get_launch_velocity(
		attack.compute_knockback(30.0),
		attack.angle_degrees,
		1,
		SpawnManager.CONFIG.max_launch_speed,
		gravity,
	)
	assert_almost_eq(hit.velocity.x, wanted.x, 0.01)
	assert_almost_eq(hit.velocity.y, wanted.y, 0.01)
	_combat._physics_process(0.0)
	assert_eq(MatchState.get_percent_tenths(P0), 300)
	assert_eq(MatchState.get_percent(P0), 30.0)
	assert_eq(MatchState.get_percent_tenths(P1), 0)
	assert_eq(_traps.get_total_discards(), 0)


func test_owner_does_not_report_while_the_saw_is_away() -> void:
	_play_at(0)
	_traps._watch_own_players(NetManager.now_ms())
	assert_eq(_traps.touches_sent, 0, "la sierra esta arriba")
	assert_eq(_hits.size(), 0)


func test_host_checks_the_claim_against_its_own_clock() -> void:
	# Un aviso del jugador de la isla, a 600 px del hueco: el host no lo ve cerca de la sierra a
	# ninguna hora.
	_play_at(2000)
	var touch: TrapAuthority.Touch = TrapAuthority.Touch.new()
	touch.valid = true
	touch.player_id = P1
	touch.life_id = _spawner.get_life_id(P1)
	touch.trap_id = SAW
	touch.time_ms = NetManager.now_ms()
	touch.source = ON_ISLAND
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.TRAP_HIT,
		TrapAuthority.encode_touch(touch),
	)
	assert_eq(_traps.describe_discards(), "DISTANCE:1")
	assert_eq(_hits.size(), 0)
