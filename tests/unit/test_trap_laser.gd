extends GutTest
## El laser del nivel 3: 10 % por tick de dano (uno cada 0.25 s) y un ciclo de apagado, aviso y
## encendido que es funcion pura de la hora de la ronda. Partida local con un arbol minimo como el de
## Main (ver test_trap_spikes.gd, que prueba el marco). El jugador 0 esta de pie dentro de la columna
## y el 1, abajo.

const HOST: int = 1
const P0: int = 0
const P1: int = 1
const LASER: int = 1
const INSIDE: Vector2 = Vector2(10.0, -626.0)
const BELOW: Vector2 = Vector2(-200.0, -56.0)
## Horas de la ronda con el laser apagado, avisando y encendido.
const OFF_AT: int = 1000
const WARNING_AT: int = 2500
const ON_AT: int = 3400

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
	_level = LevelLoader.LEVELS[LevelLoader.LEVEL_03].instantiate() as Level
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
	_spawner.host_spawn_player(P0, INSIDE)
	_spawner.host_spawn_player(P1, BELOW)
	_hits.clear()
	_combat.hit_confirmed.connect(_on_hit)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _laser() -> TrapLaser:
	return _traps.get_trap(LASER) as TrapLaser


## Pone la ronda en juego como si hubiera empezado hace `elapsed_ms`.
func _play_at(elapsed_ms: int) -> void:
	MatchState.host_announce(
		MatchState.Phase.PLAYING,
		1,
		LevelLoader.LEVEL_03,
		NetManager.now_ms() - elapsed_ms,
	)


## Aviso del jugador 0 con la hora de ahora mas `offset_ms`.
func _send_touch(offset_ms: int = 0) -> void:
	var touch: TrapAuthority.Touch = TrapAuthority.Touch.new()
	touch.valid = true
	touch.player_id = P0
	touch.life_id = _spawner.get_life_id(P0)
	touch.trap_id = LASER
	touch.time_ms = NetManager.now_ms() + offset_ms
	touch.source = Vector2(0.0, INSIDE.y)
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.TRAP_HIT,
		TrapAuthority.encode_touch(touch),
	)


func _age_accepted(ms: int) -> void:
	var key: int = TrapAuthority.make_key(P0, _spawner.get_life_id(P0), LASER)
	_traps._accepted_at[key] -= ms


func test_level_three_has_one_laser_with_the_plan_numbers() -> void:
	assert_eq(_traps.get_traps().size(), 1)
	var laser: TrapLaser = _laser()
	assert_not_null(laser, "es una TrapLaser")
	assert_eq(laser.kind, HazardAnchor.Kind.LASER)
	assert_eq(laser.zone, Rect2(-24.0, -930.0, 48.0, 360.0))
	assert_eq(laser.attack.id, TrapAuthority.ATTACK_LASER)
	assert_eq(laser.attack.id, 43)
	assert_eq(laser.attack.damage, 10.0)
	assert_eq(laser.get_cooldown_ms(), 250, "un tick de dano cada cuarto de segundo")
	assert_true(laser.is_clock_driven())
	assert_eq(laser.get_reach_rect(), laser.zone)
	var problems: PackedStringArray = TrapAuthority.validate_attacks()
	assert_eq(problems.size(), 0, "; ".join(problems))
	assert_false(ContentDB.has_attack(43))


func test_cycle_is_a_pure_function_of_the_round_clock() -> void:
	assert_eq(TrapLaser.CYCLE_MS, 4000)
	var table: Dictionary[int, int] = {
		0: TrapLaser.State.OFF,
		2199: TrapLaser.State.OFF,
		2200: TrapLaser.State.WARNING,
		2999: TrapLaser.State.WARNING,
		3000: TrapLaser.State.ON,
		3999: TrapLaser.State.ON,
		4000: TrapLaser.State.OFF,
		7000: TrapLaser.State.ON,
		# La cuenta atras sigue la misma funcion: 1 s antes de empezar = a los 3 s del ciclo.
		-1: TrapLaser.State.ON,
		-1000: TrapLaser.State.ON,
		-1001: TrapLaser.State.WARNING,
		-3000: TrapLaser.State.OFF,
	}
	for elapsed_ms: int in table:
		assert_eq(TrapLaser.get_state_at(elapsed_ms), table[elapsed_ms], "hora %d" % elapsed_ms)
		assert_eq(
			TrapLaser.get_state_at(elapsed_ms + TrapLaser.CYCLE_MS * 5),
			table[elapsed_ms],
			"se repite cada ciclo",
		)
	var laser: TrapLaser = _laser()
	assert_false(laser.is_active_at(OFF_AT))
	assert_false(laser.is_active_at(WARNING_AT), "el aviso no quema")
	assert_true(laser.is_active_at(ON_AT))
	assert_eq(laser.describe_at(OFF_AT), "off")
	assert_eq(laser.describe_at(WARNING_AT), "warning")
	assert_eq(laser.describe_at(ON_AT), "on")
	assert_eq(TrapLaser.get_ms_to_next_beam(0), 3000)
	assert_eq(TrapLaser.get_ms_to_next_beam(2999), 1)
	assert_eq(TrapLaser.get_ms_to_next_beam(3500), 0)
	assert_eq(TrapLaser.get_ms_to_next_beam(4100), 2900)


func test_warning_line_blinks_only_during_the_warning() -> void:
	assert_true(TrapLaser.is_warning_lit_at(2200))
	assert_true(TrapLaser.is_warning_lit_at(2279))
	assert_false(TrapLaser.is_warning_lit_at(2280))
	assert_true(TrapLaser.is_warning_lit_at(2360))
	for elapsed_ms: int in [0, 1000, 2199, 3000, 3500, 3999]:
		assert_false(TrapLaser.is_warning_lit_at(elapsed_ms), "hora %d" % elapsed_ms)


func test_two_processes_compute_the_same_laser() -> void:
	var other_level: Level = LevelLoader.LEVELS[LevelLoader.LEVEL_03].instantiate() as Level
	add_child_autofree(other_level)
	var theirs: TrapLaser = TrapAuthority.build_traps(other_level)[0] as TrapLaser
	autofree(theirs)
	var mine: TrapLaser = _laser()
	var counts: Dictionary[String, int] = { }
	for step: int in 1000:
		var elapsed_ms: int = -3000 + step * 23
		var state: String = mine.describe_at(elapsed_ms)
		assert_eq(state, theirs.describe_at(elapsed_ms))
		counts[state] = counts.get(state, 0) + 1
	# De 23 s de ronda: mas de la mitad apagado, encendido un cuarto y avisando un quinto.
	var off_count: int = counts.get("off", 0)
	var on_count: int = counts.get("on", 0)
	var warning_count: int = counts.get("warning", 0)
	assert_eq(off_count + on_count + warning_count, 1000)
	assert_gt(off_count, 500)
	assert_between(on_count, 230, 280)
	assert_between(warning_count, 180, 230)


func test_what_it_touches_depends_on_the_time() -> void:
	var laser: TrapLaser = _laser()
	var inside: PackedFloat32Array = StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, INSIDE)
	var beside: PackedFloat32Array = StickmanPuppet.make_standing_pose(
		SpawnManager.CONFIG,
		Vector2(70.0, INSIDE.y),
	)
	assert_eq(laser.find_touch(inside, OFF_AT), Trap.NO_TOUCH, "apagado no toca")
	assert_eq(laser.find_touch(inside, WARNING_AT), Trap.NO_TOUCH, "avisando no toca")
	assert_eq(laser.find_touch(inside, ON_AT), Vector2(0.0, INSIDE.y), "viene del eje, a su altura")
	assert_eq(laser.find_touch(beside, ON_AT), Trap.NO_TOUCH, "a 46 px de la columna no toca")
	assert_eq(laser.get_push_side(INSIDE, ON_AT), 1)
	assert_eq(laser.get_push_side(Vector2(-10.0, INSIDE.y), ON_AT), -1)


func test_node_draws_what_the_clock_says() -> void:
	var laser: TrapLaser = _laser()
	for elapsed_ms: int in [OFF_AT, WARNING_AT, ON_AT, 4000, 7999]:
		laser._show(elapsed_ms)
		assert_eq(laser.shown_ms, elapsed_ms)
		assert_eq(
			laser.get_drawn_state(),
			TrapLaser.get_state_at(elapsed_ms),
			"hora %d" % elapsed_ms,
		)
		assert_eq(laser.get_show_error(), 0.0)
	assert_eq(laser.global_position, laser.zone.get_center(), "no se mueve")


func test_beam_burns_exactly_ten_percent_per_tick_and_pushes_away() -> void:
	_play_at(ON_AT)
	_traps._watch_own_players(NetManager.now_ms())
	assert_eq(_traps.touches_sent, 1, "el 0 esta dentro; el 1, abajo")
	assert_eq(_hits.size(), 1)
	var hit: Protocol.HitEvent = _hits[0]
	assert_eq(hit.attacker_id, -1)
	assert_eq(hit.attack_id, 43)
	assert_eq(hit.attack_seq, LASER)
	assert_eq(hit.damage_tenths, 100)
	assert_false(hit.flinch)
	assert_eq(hit.facing, 1)
	assert_eq(hit.hit_position, Vector2(0.0, INSIDE.y))
	var attack: AttackData = _laser().attack
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var wanted: Vector2 = Knockback.get_launch_velocity(
		attack.compute_knockback(10.0),
		attack.angle_degrees,
		1,
		SpawnManager.CONFIG.max_launch_speed,
		gravity,
	)
	assert_almost_eq(hit.velocity.x, wanted.x, 0.01)
	assert_almost_eq(hit.velocity.y, wanted.y, 0.01)
	assert_gt(hit.velocity.x, absf(hit.velocity.y), "sobre todo hacia el lado")
	_combat._physics_process(0.0)
	assert_eq(MatchState.get_percent_tenths(P0), 100)
	assert_eq(MatchState.get_percent(P0), 10.0)
	# Tres ticks de dano mas, uno por cooldown.
	for tick: int in 3:
		_age_accepted(250)
		_send_touch()
		_combat._physics_process(0.0)
	assert_eq(MatchState.get_percent_tenths(P0), 400, "10.0 x 4")
	assert_eq(MatchState.get_percent_tenths(P1), 0)
	assert_eq(_traps.get_total_discards(), 0)


func test_next_tick_of_damage_waits_for_the_cooldown() -> void:
	_play_at(ON_AT)
	_send_touch()
	_combat._physics_process(0.0)
	_age_accepted(150)
	_send_touch()
	assert_eq(_traps.describe_discards(), "COOLDOWN:1", "a los 150 ms, aun no")
	_age_accepted(60)
	_send_touch()
	assert_eq(_traps.touches_accepted, 2, "a los 210 ms entra (250 menos 50 de tolerancia)")


func test_owner_does_not_report_while_the_laser_is_off_or_warning() -> void:
	_play_at(OFF_AT)
	_traps._watch_own_players(NetManager.now_ms())
	_play_at(WARNING_AT)
	_traps._watch_own_players(NetManager.now_ms())
	assert_eq(_traps.touches_sent, 0)
	assert_eq(_hits.size(), 0)


func test_host_discards_a_touch_claimed_while_the_laser_was_off() -> void:
	_play_at(OFF_AT)
	_send_touch()
	assert_eq(_traps.describe_discards(), "INACTIVE:1")
	assert_eq(_hits.size(), 0)
	# Avisando tampoco vale, salvo que falten menos de 100 ms para el rayo (el reloj de un cliente
	# no es exactamente el del host).
	_play_at(WARNING_AT)
	_send_touch()
	assert_eq(_traps.describe_discards(), "INACTIVE:2")
	_play_at(2940)
	_send_touch()
	assert_eq(_traps.touches_accepted, 1)
	assert_eq(_hits.size(), 1)
