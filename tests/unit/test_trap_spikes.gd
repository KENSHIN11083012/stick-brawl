extends GutTest
## Las trampas de los niveles: el marco (Trap, TrapAuthority, el golpe sin atacante de
## CombatAuthority) y los pinchos del nivel 4. Partida local (este proceso es su propio host) con
## un arbol minimo como el de Main. Tres jugadores: el 0 y el 1 son de este proceso; el 2, de otro
## peer (un titere). Las peticiones de "otro peer" se inyectan por la senal de NetManager. No se
## dejan pasar ticks de fisica: el paso de cada pieza se llama a mano.

const HOST: int = 1
const REMOTE: int = 77
const P0: int = 0
const P1: int = 1
const P_REMOTE: int = 2
## Los pinchos del suelo, a la derecha: de x 220 a 360 y de y -48 a 0.
const SPIKES_RIGHT: int = 3
const INSIDE: Vector2 = Vector2(300.0, -56.0)
const OUTSIDE: Vector2 = Vector2(400.0, -56.0)
const FAR: Vector2 = Vector2(-680.0, -56.0)

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _traps: TrapAuthority = null
var _level: Level = null
var _hits: Array[Protocol.HitEvent] = []
var _commits: Array[Protocol.HitCommit] = []
var _reasons: Array[int] = []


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
	_level = LevelLoader.LEVELS[LevelLoader.LEVEL_04].instantiate() as Level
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
	PlayerRegistry.host_add_player(REMOTE, 0, 2)
	_spawner.host_spawn_player(P0, INSIDE)
	_spawner.host_spawn_player(P1, FAR)
	_spawner.host_spawn_player(P_REMOTE, INSIDE)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, LevelLoader.LEVEL_04)
	_hits.clear()
	_commits.clear()
	_reasons.clear()
	_combat.hit_confirmed.connect(_on_hit)
	_combat.hit_committed.connect(_on_commit)
	_traps.touch_discarded.connect(_on_discarded)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _on_commit(commit: Protocol.HitCommit) -> void:
	_commits.append(commit)


func _on_discarded(reason: int) -> void:
	_reasons.append(reason)


func _touch(player_id: int, trap_id: int = SPIKES_RIGHT) -> TrapAuthority.Touch:
	var touch: TrapAuthority.Touch = TrapAuthority.Touch.new()
	touch.valid = true
	touch.player_id = player_id
	touch.life_id = _spawner.get_life_id(player_id)
	touch.trap_id = trap_id
	touch.side = 1
	touch.time_ms = NetManager.now_ms()
	touch.source = Vector2(300.0, -24.0)
	return touch


func _send(sender: int, touch: TrapAuthority.Touch) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.TRAP_HIT,
		TrapAuthority.encode_touch(touch),
	)


## Como si el ultimo aviso aceptado de ese jugador en esa trampa hubiera sido hace `ms` mas.
func _age_accepted(player_id: int, trap_id: int, ms: int) -> void:
	var key: int = TrapAuthority.make_key(player_id, _spawner.get_life_id(player_id), trap_id)
	_traps._accepted_at[key] -= ms


func _standing(hip: Vector2) -> PackedFloat32Array:
	return StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, hip)

# --- La zona: funciones puras ---


func test_level_four_gets_three_spike_traps_in_anchor_order() -> void:
	var traps: Array[Trap] = _traps.get_traps()
	assert_eq(traps.size(), 3)
	var anchors: Array[HazardAnchor] = _level.get_hazard_anchors()
	for index: int in traps.size():
		var trap: Trap = traps[index]
		assert_eq(trap.trap_id, index + 1)
		assert_eq(trap.kind, HazardAnchor.Kind.SPIKES)
		assert_eq(trap.zone, anchors[index].get_rect())
		assert_same(trap.get_parent(), _level, "cuelgan del nivel")
		assert_eq(trap.global_position, trap.zone.get_center())
		assert_true(trap.hurts())
		assert_false(trap.is_clock_driven(), "los pinchos no se mueven")
		assert_eq(trap.get_reach_rect(), trap.zone)
	assert_same(_traps.get_trap(SPIKES_RIGHT), traps[2])
	assert_eq(_traps.get_trap(SPIKES_RIGHT).zone, Rect2(220.0, -48.0, 140.0, 48.0))
	assert_null(_traps.get_trap(0))
	assert_null(_traps.get_trap(4))


func test_spikes_numbers_are_the_plan_ones() -> void:
	var attack: AttackData = _traps.get_trap(SPIKES_RIGHT).attack
	assert_eq(attack.id, TrapAuthority.ATTACK_SPIKES)
	assert_eq(attack.id, 40, "los ids de trampa empiezan en el 40 y no cambian")
	assert_eq(attack.damage, 35.0, "sub-fase P7: castiga mas")
	assert_eq(_traps.get_trap(SPIKES_RIGHT).get_cooldown_ms(), 500)
	var problems: PackedStringArray = TrapAuthority.validate_attacks()
	assert_eq(problems.size(), 0, "; ".join(problems))
	assert_true(TrapAuthority.is_trap_attack(40))
	assert_false(TrapAuthority.is_trap_attack(ContentDB.ATTACK_JAB))
	assert_false(ContentDB.has_attack(40), "nadie puede pedir un golpe con el ataque de una trampa")
	# Un golpe de trampa lanza siempre, tambien al 0 %.
	assert_false(Knockback.is_flinch(attack.compute_knockback(attack.damage)))


func test_touch_depends_only_on_the_pose() -> void:
	var trap: Trap = _traps.get_trap(SPIKES_RIGHT)
	var inside: PackedFloat32Array = _standing(INSIDE)
	var outside: PackedFloat32Array = _standing(OUTSIDE)
	var above: PackedFloat32Array = _standing(Vector2(300.0, -160.0))
	var first: Vector2 = trap.find_touch(inside, 0)
	assert_ne(first, Trap.NO_TOUCH, "de pie dentro, las piernas tocan")
	assert_eq(first, Vector2(300.0, -24.0), "el golpe viene de debajo de la cadera")
	assert_eq(trap.find_touch(outside, 0), Trap.NO_TOUCH, "a 40 px del borde no toca")
	assert_eq(trap.find_touch(above, 0), Trap.NO_TOUCH, "saltando por encima no toca")
	# Funcion pura: la misma pose da lo mismo a cualquier hora, las veces que se pregunte.
	for elapsed_ms: int in [-3000, -1, 1, 499, 500, 123456, 2000000000]:
		assert_eq(trap.find_touch(inside, elapsed_ms), first, "hora %d" % elapsed_ms)
		assert_eq(trap.find_touch(outside, elapsed_ms), Trap.NO_TOUCH, "hora %d" % elapsed_ms)
		assert_true(trap.is_active_at(elapsed_ms))
		assert_eq(trap.get_center_at(elapsed_ms), Vector2(290.0, -24.0))


func test_gap_reach_side_and_source() -> void:
	var trap: Trap = _traps.get_trap(SPIKES_RIGHT)
	assert_eq(trap.get_gap_at(Vector2(300.0, -10.0), 0), 0.0)
	assert_eq(trap.get_gap_at(Vector2(400.0, -10.0), 0), 40.0)
	assert_eq(trap.get_gap_at(Vector2(300.0, -148.0), 0), 100.0)
	assert_true(trap.is_within_reach(Vector2(400.0, -56.0), 0, 0.0))
	assert_false(trap.is_within_reach(Vector2(460.0, -56.0), 0, 0.0), "a mas de un cuerpo")
	assert_true(trap.is_within_reach(Vector2(460.0, -56.0), 0, TrapAuthority.REACH_MARGIN))
	assert_eq(trap.get_push_side(Vector2(300.0, -56.0), 0), 1)
	assert_eq(trap.get_push_side(Vector2(280.0, -56.0), 0), -1)
	assert_eq(trap.get_push_side(Vector2(290.0, -56.0), 0), 1, "en el centro, a la derecha")
	# El eje largo de un suelo de pinchos de 140 x 48: de x 244 a 336, a media altura.
	assert_eq(trap.get_source_point(Vector2(100.0, -56.0), 0), Vector2(244.0, -24.0))
	assert_eq(trap.get_source_point(Vector2(500.0, -56.0), 0), Vector2(336.0, -24.0))
	var column: Rect2 = Rect2(0.0, 0.0, 48.0, 360.0)
	assert_eq(Trap.get_axis_point(column, Vector2(90.0, 500.0)), Vector2(24.0, 336.0))
	var square: Rect2 = Rect2(0.0, 0.0, 64.0, 64.0)
	assert_eq(Trap.get_axis_point(square, Vector2(90.0, 500.0)), Vector2(32.0, 32.0))

# --- El aviso ---


func test_touch_round_trip_is_sixteen_bytes() -> void:
	var touch: TrapAuthority.Touch = _touch(P1)
	touch.side = -1
	touch.time_ms = 4000000123
	touch.source = Vector2(-12.5, 340.25)
	var data: PackedByteArray = TrapAuthority.encode_touch(touch)
	assert_eq(data.size(), 16)
	assert_eq(data.size(), TrapAuthority.TOUCH_BYTES)
	var back: TrapAuthority.Touch = TrapAuthority.decode_touch(data)
	assert_true(back.valid)
	assert_eq(back.player_id, P1)
	assert_eq(back.life_id, touch.life_id)
	assert_eq(back.trap_id, SPIKES_RIGHT)
	assert_eq(back.side, -1)
	assert_eq(back.time_ms, 4000000123)
	assert_eq(back.source, Vector2(-12.5, 340.25))


func test_malformed_touches_are_not_valid() -> void:
	var good: PackedByteArray = TrapAuthority.encode_touch(_touch(P0))
	assert_false(TrapAuthority.decode_touch(PackedByteArray()).valid)
	assert_false(TrapAuthority.decode_touch(good.slice(0, 15)).valid)
	var bad_player: PackedByteArray = good.duplicate()
	bad_player[0] = 4
	assert_false(TrapAuthority.decode_touch(bad_player).valid)
	var no_trap: PackedByteArray = good.duplicate()
	no_trap[2] = 0
	assert_false(TrapAuthority.decode_touch(no_trap).valid)
	var bad_flags: PackedByteArray = good.duplicate()
	bad_flags[3] = 2
	assert_false(TrapAuthority.decode_touch(bad_flags).valid)
	var bad_point: TrapAuthority.Touch = _touch(P0)
	bad_point.source = Vector2(NAN, 0.0)
	assert_false(TrapAuthority.decode_touch(TrapAuthority.encode_touch(bad_point)).valid)
	_send(HOST, bad_point)
	assert_eq(_traps.describe_discards(), "MALFORMED:1")


func test_time_is_clamped_to_the_host_clock() -> void:
	assert_eq(TrapAuthority.clamp_time(5000, 5000), 5000)
	assert_eq(TrapAuthority.clamp_time(1000, 5000), 4600, "como mucho 400 ms vieja")
	assert_eq(TrapAuthority.clamp_time(9000, 5000), 5100, "como mucho 100 ms adelantada")
	assert_eq(TrapAuthority.clamp_time(0, 100), 0)

# --- El host valida y abre el golpe ---


func test_valid_touch_opens_a_hit_without_attacker_for_exactly_thirty_five_percent() -> void:
	_send(HOST, _touch(P0))
	assert_eq(_traps.touches_accepted, 1)
	assert_eq(_hits.size(), 1, "sale por el evento HIT de siempre")
	var hit: Protocol.HitEvent = _hits[0]
	assert_eq(hit.attacker_id, -1, "sin atacante")
	assert_eq(hit.victim_id, P0)
	assert_eq(hit.attack_id, 40)
	assert_eq(hit.attack_seq, SPIKES_RIGHT, "el numero de la trampa viaja en el numero de ataque")
	assert_eq(hit.damage_tenths, 350)
	assert_false(hit.flinch)
	assert_eq(hit.hitstun_ticks, Trap.MAX_HITSTUN_TICKS, "aturdimiento recortado")
	assert_eq(hit.hit_position, Vector2(300.0, -24.0))
	var attack: AttackData = _traps.get_trap(SPIKES_RIGHT).attack
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var wanted: Vector2 = Knockback.get_launch_velocity(
		attack.compute_knockback(35.0),
		attack.angle_degrees,
		1,
		SpawnManager.CONFIG.max_launch_speed,
		gravity,
	)
	assert_almost_eq(hit.velocity.x, wanted.x, 0.01)
	assert_almost_eq(hit.velocity.y, wanted.y, 0.01)
	assert_lt(hit.velocity.y, 0.0, "hacia arriba")
	assert_gt(hit.velocity.x, 0.0, "y hacia su lado")
	assert_eq(MatchState.get_percent_tenths(P0), 0, "el % no cambia hasta el HIT_COMMIT")
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(_commits[0].attacker_id, -1)
	assert_eq(_commits[0].percent_tenths, 350)
	assert_eq(MatchState.get_percent_tenths(P0), 350)
	assert_eq(MatchState.get_percent(P0), 35.0)
	assert_eq(_combat.hits_applied, 1, "el lanzamiento lo aplica quien simula a la victima")
	assert_eq(_traps.hit_log, PackedStringArray(["3>0:%d:350" % _spawner.get_life_id(P0)]))
	assert_eq(_traps.get_total_discards(), 0)
	assert_eq(MatchState.get_percent_tenths(P1), 0)


func test_left_side_launches_to_the_left() -> void:
	var touch: TrapAuthority.Touch = _touch(P0)
	touch.side = -1
	_send(HOST, touch)
	assert_lt(_hits[0].velocity.x, 0.0)
	assert_lt(_hits[0].velocity.y, 0.0)


func test_same_trap_hurts_the_same_player_again_only_after_its_cooldown() -> void:
	_send(HOST, _touch(P0))
	_combat._physics_process(0.0)
	_send(HOST, _touch(P0))
	assert_eq(_traps.describe_discards(), "COOLDOWN:1")
	assert_eq(_reasons, [TrapAuthority.Discard.COOLDOWN])
	# Como si el primero hubiera sido hace 440 ms: aun no (500 menos 50 de tolerancia).
	_age_accepted(P0, SPIKES_RIGHT, 440)
	_send(HOST, _touch(P0))
	assert_eq(_traps.describe_discards(), "COOLDOWN:2")
	_age_accepted(P0, SPIKES_RIGHT, 20)
	_send(HOST, _touch(P0))
	_combat._physics_process(0.0)
	assert_eq(_traps.touches_accepted, 2)
	assert_eq(MatchState.get_percent_tenths(P0), 700, "35.0 + 35.0")
	# El mismo golpe a otro jugador no espera.
	_send(REMOTE, _touch(P_REMOTE))
	assert_eq(_traps.touches_accepted, 3)
	assert_eq(_traps.describe_discards(), "COOLDOWN:2")


func test_knockback_grows_with_the_percent_of_the_victim() -> void:
	_send(HOST, _touch(P0))
	_combat._physics_process(0.0)
	MatchState.host_set_percent(P0, 100.0)
	_age_accepted(P0, SPIKES_RIGHT, 1000)
	_send(HOST, _touch(P0))
	assert_eq(_hits.size(), 2)
	assert_gt(_hits[1].velocity.length(), _hits[0].velocity.length() * 1.5)
	assert_eq(_hits[1].hitstun_ticks, Trap.MAX_HITSTUN_TICKS)
	_combat._physics_process(0.0)
	assert_eq(MatchState.get_percent_tenths(P0), 1350)


func test_remote_victim_gets_the_hit_when_its_owner_answers() -> void:
	_send(REMOTE, _touch(P_REMOTE))
	assert_eq(_hits.size(), 1)
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 0, "espera la respuesta del dueno")
	NetManager.request_received.emit(
		REMOTE,
		Protocol.Request.HIT_RESULT,
		Protocol.encode_hit_result(_hits[0].hit_id, Protocol.HitResult.HIT),
	)
	assert_eq(MatchState.get_percent_tenths(P_REMOTE), 350)
	assert_eq(_combat.hits_applied, 0, "aqui es un titere: no se le aplica nada")


func test_touches_that_are_not_valid_are_discarded_by_reason() -> void:
	# El jugador de otro.
	_send(REMOTE, _touch(P0))
	# Otra vida.
	var stale: TrapAuthority.Touch = _touch(P0)
	stale.life_id = (stale.life_id + 1) % 256
	_send(HOST, stale)
	# Una trampa que no existe.
	_send(HOST, _touch(P0, 9))
	# Lejos de la trampa.
	_send(HOST, _touch(P1))
	assert_eq(_traps.describe_discards(), "NOT_OWNER:1 LIFE:1 UNKNOWN_TRAP:1 DISTANCE:1")
	assert_eq(_traps.get_discard_count(TrapAuthority.Discard.DISTANCE), 1)
	assert_eq(_traps.touches_accepted, 0)
	assert_eq(_hits.size(), 0)
	assert_eq(MatchState.get_percent_tenths(P0), 0)


func test_invincible_player_is_not_hurt() -> void:
	_combat.host_set_invincible_until(P0, NetManager.now_ms() + 2000)
	_send(HOST, _touch(P0))
	assert_eq(_traps.describe_discards(), "INVINCIBLE:1")
	assert_eq(_hits.size(), 0)
	_combat.host_set_invincible_until(P0, 0)
	_send(HOST, _touch(P0))
	assert_eq(_hits.size(), 1)


func test_outside_playing_nothing_is_accepted() -> void:
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, LevelLoader.LEVEL_04)
	_send(HOST, _touch(P0))
	assert_eq(_traps.describe_discards(), "PHASE:1")
	assert_eq(_hits.size(), 0)
	var opened: int = _combat.host_open_trap_hit(
		P0,
		_spawner.get_life_id(P0),
		_traps.get_trap(1).attack,
		1,
		1,
		INSIDE,
	)
	assert_eq(opened, 0, "y CombatAuthority tampoco abre el golpe")


func test_a_hit_request_with_a_trap_attack_is_unknown() -> void:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = P1
	request.attacker_life = _spawner.get_life_id(P1)
	request.victim_id = P0
	request.victim_life = _spawner.get_life_id(P0)
	request.attack_id = TrapAuthority.ATTACK_SPIKES
	request.attack_seq = 1
	request.hit_position = INSIDE
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.HIT,
		Protocol.encode_hit_request(request),
	)
	assert_eq(_combat.describe_discards(), "UNKNOWN_ATTACK:1")
	assert_eq(_hits.size(), 0)

# --- Quien simula a la victima detecta y avisa ---


func test_owner_reports_its_stickman_once_per_cooldown() -> void:
	var now_ms: int = NetManager.now_ms()
	_traps._watch_own_players(now_ms)
	assert_eq(_traps.touches_sent, 1, "el 0 esta dentro; el 1, lejos; el 2 es un titere")
	assert_eq(_hits.size(), 1)
	assert_eq(_hits[0].victim_id, P0)
	assert_eq(_hits[0].attack_seq, SPIKES_RIGHT)
	assert_eq(_hits[0].facing, 1, "esta a la derecha del centro de los pinchos")
	assert_eq(_hits[0].hit_position, Vector2(300.0, -24.0))
	_traps._watch_own_players(now_ms + 8)
	_traps._watch_own_players(now_ms + 499)
	assert_eq(_traps.touches_sent, 1, "no repite hasta que pasa el cooldown")
	_traps._watch_own_players(now_ms + 500)
	assert_eq(_traps.touches_sent, 2)


func test_each_touch_is_announced_with_the_time_it_carries() -> void:
	var now_ms: int = NetManager.now_ms()
	watch_signals(_traps)
	_traps._watch_own_players(now_ms + 3)
	assert_signal_emit_count(_traps, "touch_sent", 1)
	var touch: TrapAuthority.Touch = get_signal_parameters(_traps, "touch_sent")[0]
	assert_eq(touch.time_ms, now_ms + 3, "la hora que lleva el aviso, la de su tick")
	assert_eq(touch.player_id, P0)
	assert_eq(touch.trap_id, SPIKES_RIGHT)
	_traps._watch_own_players(now_ms + 503)
	assert_signal_emit_count(_traps, "touch_sent", 2)
	var again: TrapAuthority.Touch = get_signal_parameters(_traps, "touch_sent", 1)[0]
	assert_eq(again.time_ms - touch.time_ms, 500, "uno por cooldown, medido con esas horas")


func test_owner_does_not_report_an_invincible_player() -> void:
	var now_ms: int = NetManager.now_ms()
	MatchState.host_announce_invincible(P0, _spawner.get_life_id(P0), now_ms + 2000)
	_traps._watch_own_players(now_ms)
	assert_eq(_traps.touches_sent, 0)
	_traps._watch_own_players(now_ms + 2000 + TrapAuthority.INVINCIBLE_GUARD_MS - 1)
	assert_eq(_traps.touches_sent, 0, "ni en los 50 ms siguientes")
	_traps._watch_own_players(now_ms + 2000 + TrapAuthority.INVINCIBLE_GUARD_MS)
	assert_eq(_traps.touches_sent, 1)


func test_new_life_and_new_round_forget_the_cooldowns() -> void:
	_send(HOST, _touch(P0))
	_spawner.host_spawn_player(P0, INSIDE)
	_send(HOST, _touch(P0))
	assert_eq(_traps.touches_accepted, 2, "otra vida: la cuenta empieza de nuevo")
	MatchState.host_announce(MatchState.Phase.LOADING, 2, LevelLoader.LEVEL_04)
	assert_eq(_traps._accepted_at.size(), 0)
	assert_eq(_traps._sent_at.size(), 0)
