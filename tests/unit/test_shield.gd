extends GutTest
## El escudo fuera de su maquina de estados: lo que hace el stickman con el, como viaja en el
## snapshot (marca BLOCKING y direccion en el byte 7), como lo ensena el titere y que decide
## CombatAuthority cuando un golpe llega a un jugador con el escudo levantado.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const HOST: int = 1
const REMOTE: int = 77
const ATTACKER: int = 0
const DEFENDER: int = 1
const REMOTE_PLAYER: int = 2
const JAB_TENTHS: int = 50

var _stickman: Stickman
var _input: PlayerInput
var _data: ShieldData
var _raised: int = 0
var _dropped: int = 0
var _parried: Array[Vector2] = []
## Arbol minimo para CombatAuthority (solo en los tests que lo piden).
var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _commits: Array[Protocol.HitCommit] = []
var _applied: int = 0


func before_each() -> void:
	_data = ContentDB.get_shield()
	_stickman = Stickman.create(CONFIG, 0, Vector2(100.0, -56.0), Color.WHITE)
	_input = PlayerInput.new()
	_stickman.input = _input
	add_child_autofree(_stickman)
	_raised = 0
	_dropped = 0
	_parried.clear()
	_stickman.shield_raised.connect(_on_raised)
	_stickman.shield_dropped.connect(_on_dropped)
	_stickman.hit_parried.connect(_on_parried)
	_root = null
	_commits.clear()
	_applied = 0


func after_each() -> void:
	if _root != null:
		NetManager.mode = NetManager.Mode.OFFLINE
		MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
		PlayerRegistry.host_clear()

# --- Stickman ---


func test_holding_block_raises_the_shield_towards_the_aim() -> void:
	assert_false(_stickman.is_shielding())
	_input.aim = Vector2(0.0, -2.0)
	await _press(&"block")
	assert_true(_stickman.is_shielding(), "se ve desde el tick en que se pulsa")
	assert_false(_stickman.is_shield_up(), "pero aun no protege")
	assert_eq(_raised, 1)
	assert_eq(_stickman.get_shield_direction(), Vector2.UP)
	await _ticks(_data.raise_ticks)
	assert_true(_stickman.is_shield_up())
	# Sigue al apuntado mientras esta levantado.
	_input.aim = Vector2.LEFT
	await _ticks(1)
	assert_eq(_stickman.get_shield_direction(), Vector2.LEFT)
	await _release(&"block")
	assert_false(_stickman.is_shielding())
	assert_eq(_dropped, 1)
	assert_eq(_raised, 1)


func test_without_aim_the_shield_faces_where_the_stickman_faces() -> void:
	_stickman.set_facing(-1)
	await _press(&"block")
	assert_eq(_stickman.get_shield_direction(), Vector2.LEFT)


func test_shield_runs_out_and_needs_a_new_press_after_the_cooldown() -> void:
	await _press(&"block")
	var controller: ShieldController = _stickman.get_shield_controller()
	# Cada espera del test pueden ser dos ticks de fisica: se cuenta con los ticks del propio escudo.
	while controller.is_active() and controller.get_held_ticks() < _data.max_hold_ticks - 3:
		await _ticks(1)
	assert_true(_stickman.is_shielding(), "a punto de agotarse sigue levantado")
	assert_lt(_stickman.get_shield_time_left(), 0.05, "y casi apagado")
	await _ticks(3)
	assert_false(_stickman.is_shielding(), "a los 120 ticks se baja solo")
	assert_eq(_dropped, 1)
	assert_gt(_stickman.get_shield_cooldown_left(), _data.cooldown_ticks - 10)
	await _release(&"block")
	await _press(&"block")
	assert_false(_stickman.is_shielding(), "en cooldown no se levanta")


func test_cannot_start_an_attack_while_shielding() -> void:
	await _press(&"block")
	await _ticks(3)
	await _press(&"attack")
	await _release(&"attack")
	await _ticks(3)
	assert_eq(_stickman.get_attack_seq(), 0, "con el escudo arriba no sale ningun ataque")
	assert_false(_stickman.is_attacking())
	assert_true(_stickman.is_shield_up(), "y el escudo sigue arriba")


func test_cannot_raise_the_shield_while_attacking() -> void:
	await _press(&"attack")
	await _release(&"attack")
	assert_true(_stickman.is_attacking())
	await _press(&"block")
	await _ticks(5)
	assert_false(_stickman.is_shielding(), "atacando no se levanta")
	assert_true(_stickman.is_attacking(), "y el ataque sigue")
	assert_eq(_stickman.get_shield_cooldown_left(), 0, "no levantarlo no gasta cooldown")
	assert_eq(_raised, 0)


func test_cannot_raise_the_shield_while_charging_an_attack() -> void:
	await _press(&"attack")
	await _press(&"block")
	await _ticks(3)
	assert_false(_stickman.is_shielding(), "con el boton de atacar mantenido tampoco")


func test_cannot_shield_while_stunned_and_a_stun_drops_it() -> void:
	await _press(&"block")
	await _ticks(4)
	assert_true(_stickman.is_shield_up())
	_stickman.apply_flinch(1, 0.5)
	await _ticks(1)
	assert_false(_stickman.is_shielding(), "aturdido: se baja")
	assert_eq(_dropped, 1)
	await _release(&"block")
	await _press(&"block")
	await _ticks(3)
	assert_true(_stickman.is_stunned())
	assert_false(_stickman.is_shielding(), "aturdido no se levanta")


func test_shield_blocks_what_comes_from_its_side_only() -> void:
	var center: Vector2 = _stickman.get_center()
	_input.aim = Vector2.RIGHT
	assert_false(
		_stickman.is_shield_blocking(center + Vector2(60.0, 0.0)),
		"bajado no bloquea nada",
	)
	await _press(&"block")
	assert_false(_stickman.is_shield_blocking(center + Vector2(60.0, 0.0)), "levantandose, tampoco")
	await _ticks(_data.raise_ticks)
	center = _stickman.get_center()
	assert_true(_stickman.is_shield_blocking(center + Vector2(60.0, 0.0)), "de frente")
	assert_true(
		_stickman.is_shield_blocking(center + Vector2(0.0, -60.0)),
		"desde arriba (90 grados)",
	)
	assert_false(_stickman.is_shield_blocking(center + Vector2(-60.0, 0.0)), "por la espalda")
	assert_false(
		_stickman.is_shield_blocking(center + Vector2(-60.0, -30.0)),
		"por detras y arriba",
	)


func test_attack_lock_delays_the_next_attack() -> void:
	_stickman.lock_attack(_data.attacker_lockout_ticks)
	var locked_at: int = Engine.get_physics_frames()
	var started_after: int = -1
	# Machacando el boton. Cada espera del test pueden ser dos ticks: se cuenta con los del motor.
	for step: int in 100:
		_input.end_tick()
		_input.set_held(&"attack", step % 2 == 0)
		await wait_physics_frames(1)
		if _stickman.get_attack_seq() > 0 and started_after < 0:
			started_after = Engine.get_physics_frames() - locked_at
	assert_between(started_after, _data.attacker_lockout_ticks, _data.attacker_lockout_ticks + 6)


func test_being_parried_is_reported_with_where_the_hit_came_from() -> void:
	_stickman.notify_parried(Vector2(7.0, 9.0))
	assert_eq(_parried, [Vector2(7.0, 9.0)] as Array[Vector2])

# --- Snapshot ---


func test_direction_fits_in_a_byte_with_less_than_a_degree_of_error() -> void:
	var worst: float = 0.0
	for step: int in 720:
		var direction: Vector2 = Vector2.from_angle(step * TAU / 720.0)
		var packed: int = RagdollCodec.pack_direction(direction)
		assert_between(packed, 0, 255)
		worst = maxf(worst, absf(direction.angle_to(RagdollCodec.unpack_direction(packed))))
	assert_lt(rad_to_deg(worst), 0.71, "256 pasos: medio paso son 0.70 grados")
	assert_eq(RagdollCodec.pack_direction(Vector2.RIGHT), 0)
	assert_eq(RagdollCodec.pack_direction(Vector2.DOWN), 64)
	assert_eq(RagdollCodec.pack_direction(Vector2.LEFT), 128)
	assert_eq(RagdollCodec.pack_direction(Vector2.UP), 192)
	assert_eq(RagdollCodec.pack_direction(Vector2.ZERO), 0, "sin direccion: 0")


func test_snapshot_carries_the_shield_in_the_flag_and_in_byte_seven() -> void:
	var idle: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 0, 0)
	assert_false(idle.has_flag(RagdollCodec.Flag.BLOCKING))
	assert_eq(RagdollCodec.encode(idle)[7], 0, "sin escudo el byte 7 va a 0")
	_input.aim = Vector2.UP
	await _press(&"block")
	var shielded: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 0, 0)
	assert_true(
		shielded.has_flag(RagdollCodec.Flag.BLOCKING),
		"tambien mientras se levanta: ya se ve",
	)
	assert_eq(shielded.shield_direction, 192)
	var data: PackedByteArray = RagdollCodec.encode(shielded)
	assert_eq(data.size(), RagdollCodec.SIZE, "sigue midiendo 74 bytes")
	assert_eq(data[7], 192)
	var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(data)
	assert_true(decoded.has_flag(RagdollCodec.Flag.BLOCKING))
	assert_eq(decoded.shield_direction, 192)
	assert_eq(decoded.teleport_seq, 0, "los bytes vecinos no se tocan")
	assert_eq(decoded.hit_ack, 0)


func test_buffer_gives_the_shield_direction_of_the_nearest_snapshot() -> void:
	var buffer: SnapshotBuffer = SnapshotBuffer.new()
	var first: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 0, 1000)
	first.flags |= RagdollCodec.Flag.BLOCKING
	first.shield_direction = 10
	var second: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 0, 1100)
	second.shield_direction = 200
	buffer.push(first, 1000)
	buffer.push(second, 1100)
	assert_eq(buffer.sample(1020).shield_direction, 10)
	assert_eq(buffer.sample(1080).shield_direction, 200)
	assert_eq(buffer.sample(900).shield_direction, 10, "antes del primero: el primero")
	assert_eq(buffer.sample(2000).shield_direction, 200, "despues del ultimo: el ultimo")

# --- Titere ---


func test_puppet_shows_the_shield_of_the_snapshot() -> void:
	var shown: StickmanPuppet = StickmanPuppet.create(CONFIG, 1, Vector2(300.0, -56.0), Color.RED)
	add_child_autofree(shown)
	assert_false(shown.is_shielding())
	assert_false(shown.get_shield_view().visible)
	shown.set_flags(RagdollCodec.Flag.BLOCKING | RagdollCodec.Flag.GROUNDED)
	shown.set_shield_direction_byte(RagdollCodec.pack_direction(Vector2.LEFT))
	assert_true(shown.is_shielding())
	var direction: Vector2 = shown.get_shield_direction()
	assert_lt(rad_to_deg(absf(direction.angle_to(Vector2.LEFT))), 0.71)
	await wait_process_frames(2)
	var view: ShieldView = shown.get_shield_view()
	assert_true(view.visible, "el dibujo sigue a la marca")
	assert_almost_eq(absf(angle_difference(view.rotation, PI)), 0.0, 0.02, "y mira a la izquierda")
	var chest: Vector2 = Vector2(
		shown.get_pose()[Segment.Id.CHEST * 3],
		shown.get_pose()[Segment.Id.CHEST * 3 + 1],
	)
	assert_almost_eq(view.position.distance_to(chest), 0.0, 0.01, "centrado en el torso")
	shown.set_flags(RagdollCodec.Flag.GROUNDED)
	await wait_process_frames(2)
	assert_false(view.visible)


func test_puppet_driver_passes_the_shield_of_the_shown_snapshot() -> void:
	var shown: StickmanPuppet = StickmanPuppet.create(CONFIG, 1, Vector2(300.0, -56.0), Color.RED)
	add_child_autofree(shown)
	var driver: PuppetDriver = PuppetDriver.attach(shown)
	_input.aim = Vector2.DOWN
	await _press(&"block")
	var now_ms: int = NetManager.now_ms()
	for offset_ms: int in [400, 300]:
		driver.push(RagdollCodec.capture(_stickman, 0, now_ms - offset_ms))
	driver._process(0.0)
	assert_true(shown.is_shielding())
	assert_eq(RagdollCodec.pack_direction(shown.get_shield_direction()), 64)


func test_stickman_draws_its_own_shield_and_fades_it() -> void:
	var view: ShieldView = _stickman.get_shield_view()
	assert_false(view.visible)
	_input.aim = Vector2.RIGHT
	await _press(&"block")
	await wait_process_frames(2)
	assert_true(view.visible)
	var full_arc: float = view.get_half_arc_degrees()
	var full_alpha: float = view.get_alpha()
	await _ticks(100)
	await wait_process_frames(2)
	assert_lt(view.get_half_arc_degrees(), full_arc - 20.0, "se estrecha al agotarse")
	assert_lt(view.get_alpha(), full_alpha - 0.3, "y se apaga")
	await _release(&"block")
	await wait_process_frames(2)
	assert_false(view.visible)

# --- CombatAuthority ---


func test_a_frontal_hit_on_a_raised_shield_is_parried() -> void:
	await _make_combat()
	var defender: Stickman = _spawner.get_stickman(DEFENDER)
	var attacker: Stickman = _spawner.get_stickman(ATTACKER)
	await _raise_shield(defender, Vector2.LEFT)
	var before: Vector2 = defender.get_velocity()
	_send(HOST, _request(ATTACKER, DEFENDER, 1))
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.PARRIED)
	assert_eq(_commits[0].percent_tenths, 0, "% absoluto: el que tenia")
	assert_eq(MatchState.get_percent_tenths(DEFENDER), 0)
	assert_false(defender.is_stunned(), "ni aturdimiento")
	assert_almost_eq(defender.get_velocity().distance_to(before), 0.0, 0.001, "ni empujon")
	assert_eq(_applied, 0)
	assert_eq(_combat.hits_parried, 1)
	assert_true(defender.is_shield_up(), "el escudo sigue arriba")
	assert_eq(attacker.get_attack_lock_left(), _data.attacker_lockout_ticks, "castigo al atacante")
	assert_eq(_combat.lockouts_applied, 1)


func test_a_hit_from_behind_the_shield_is_a_normal_hit() -> void:
	await _make_combat()
	var defender: Stickman = _spawner.get_stickman(DEFENDER)
	# El atacante esta a la izquierda; el escudo mira a la derecha.
	await _raise_shield(defender, Vector2.RIGHT)
	_send(HOST, _request(ATTACKER, DEFENDER, 1))
	_combat._physics_process(0.0)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(DEFENDER), JAB_TENTHS)
	assert_true(defender.is_stunned())
	assert_eq(_combat.hits_parried, 0)
	assert_eq(_spawner.get_stickman(ATTACKER).get_attack_lock_left(), 0)


func test_a_shield_that_is_still_raising_does_not_parry() -> void:
	await _make_combat()
	var defender: Stickman = _spawner.get_stickman(DEFENDER)
	var input: PlayerInput = PlayerInput.new()
	input.aim = Vector2.LEFT
	defender.input = input
	input.set_held(&"block", true)
	await wait_physics_frames(1)
	assert_true(defender.is_shielding())
	assert_false(defender.is_shield_up())
	_send(HOST, _request(ATTACKER, DEFENDER, 1))
	_combat._physics_process(0.0)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)


func test_host_accepts_a_parried_answer_from_the_owner_and_locks_the_attacker() -> void:
	await _make_combat()
	_send(HOST, _request(ATTACKER, REMOTE_PLAYER, 1))
	assert_eq(_combat.get_pending_count(), 1)
	_answer(REMOTE, 1, Protocol.HitResult.PARRIED)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.PARRIED)
	assert_eq(MatchState.get_percent_tenths(REMOTE_PLAYER), 0)
	assert_eq(_combat.ignored_answers, 0)
	var locked_until: int = _combat.host_get_parry_lock_until_ms(ATTACKER)
	assert_between(locked_until - NetManager.now_ms(), 400, 500)
	# El atacante es de este proceso: se entera por el HIT_COMMIT y se queda sin atacar.
	assert_eq(_spawner.get_stickman(ATTACKER).get_attack_lock_left(), _data.attacker_lockout_ticks)


func test_host_discards_hits_of_a_parried_attacker_during_the_lockout() -> void:
	await _make_combat()
	_send(HOST, _request(ATTACKER, REMOTE_PLAYER, 1))
	_answer(REMOTE, 1, Protocol.HitResult.PARRIED)
	var commit_ms: int = NetManager.now_ms()
	var next: Protocol.HitRequest = _request(ATTACKER, REMOTE_PLAYER, 2)
	# Pasado el cooldown del jab (300 ms menos la tolerancia) pero dentro de los 500 ms del castigo.
	assert_eq(
		_combat._find_discard_reason(HOST, next, commit_ms + 350),
		CombatAuthority.Discard.PARRY_LOCKOUT,
	)
	assert_eq(
		_combat._find_discard_reason(HOST, next, commit_ms + 520),
		CombatAuthority.NO_DISCARD,
		"pasado el castigo vuelve a valer",
	)
	# Los golpes de los demas no se ven afectados.
	var other: Protocol.HitRequest = _request(DEFENDER, ATTACKER, 1)
	assert_eq(
		_combat._find_discard_reason(HOST, other, commit_ms + 350),
		CombatAuthority.NO_DISCARD,
	)
	assert_eq(CombatAuthority.DISCARD_NAMES[CombatAuthority.Discard.PARRY_LOCKOUT], "PARRY_LOCKOUT")
	assert_eq(CombatAuthority.DISCARD_NAMES.size(), CombatAuthority.Discard.size())


func test_reflected_is_still_not_an_answer() -> void:
	await _make_combat()
	_send(HOST, _request(ATTACKER, REMOTE_PLAYER, 1))
	_answer(REMOTE, 1, Protocol.HitResult.REFLECTED)
	assert_eq(_combat.ignored_answers, 1)
	assert_eq(_combat.get_pending_count(), 1, "el golpe sigue esperando")


func test_a_parry_that_arrives_after_the_deadline_is_a_hit_and_is_applied() -> void:
	await _make_combat()
	var defender: Stickman = _spawner.get_stickman(DEFENDER)
	await _raise_shield(defender, Vector2.LEFT)
	_combat.debug_never_answer = true
	_send(HOST, _request(ATTACKER, DEFENDER, 1, ContentDB.ATTACK_STRONG_PUNCH))
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 0, "nadie respondio")
	_combat.host_commit_expired(NetManager.now_ms() + CombatAuthority.RESULT_TIMEOUT_MS + 20)
	_combat._physics_process(0.0)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT, "sin respuesta a tiempo, manda el host")
	assert_eq(_applied, 1, "y el golpe se aplica al llegar la confirmacion")
	assert_true(defender.is_stunned())

# --- Utilidades ---


func _press(button: StringName) -> void:
	_input.end_tick()
	_input.set_held(button, true)
	await wait_physics_frames(1)


func _release(button: StringName) -> void:
	_input.end_tick()
	_input.set_held(button, false)
	await wait_physics_frames(1)


func _ticks(count: int) -> void:
	for tick: int in count:
		_input.end_tick()
		await wait_physics_frames(1)


## Arbol minimo como el de Main (World/Players, SpawnManager, CombatAuthority) con tres jugadores: el
## atacante (0) y el que se defiende (1) son de este proceso; el 2 es de otro peer (un titere). El
## atacante esta a la izquierda del que se defiende, a 50 px.
func _make_combat() -> void:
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
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	add_child_autofree(_root)
	# El paso de CombatAuthority se llama a mano: asi cada test decide cuando pasa cada cosa.
	_combat.set_physics_process(false)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	PlayerRegistry.host_add_player(REMOTE, 0, 2)
	_spawner.host_spawn_player(ATTACKER, Vector2(0.0, -56.0))
	_spawner.host_spawn_player(DEFENDER, Vector2(50.0, -56.0))
	_spawner.host_spawn_player(REMOTE_PLAYER, Vector2(100.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_combat.hit_committed.connect(_on_committed)
	_combat.hit_applied.connect(_on_applied)
	await wait_physics_frames(1)


## Deja a ese stickman con el escudo levantado (ya protegiendo) hacia `direction`.
func _raise_shield(defender: Stickman, direction: Vector2) -> void:
	var input: PlayerInput = PlayerInput.new()
	input.aim = direction
	defender.input = input
	input.set_held(&"block", true)
	await wait_physics_frames(_data.raise_ticks + 1)
	assert_true(defender.is_shield_up(), "el escudo de la prueba esta levantado")


func _request(
	attacker_id: int,
	victim_id: int,
	attack_seq: int,
	attack_id: int = ContentDB.ATTACK_JAB,
) -> Protocol.HitRequest:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.valid = true
	request.attacker_id = attacker_id
	request.attacker_life = maxi(_spawner.get_life_id(attacker_id), 0)
	request.victim_id = victim_id
	request.victim_life = maxi(_spawner.get_life_id(victim_id), 0)
	request.attack_id = attack_id
	request.attack_seq = attack_seq
	request.hit_position = _spawner.get_player_center(victim_id)
	request.facing = 1
	return request


func _send(sender: int, request: Protocol.HitRequest) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.HIT,
		Protocol.encode_hit_request(request),
	)


func _answer(sender: int, hit_id: int, result: int) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.HIT_RESULT,
		Protocol.encode_hit_result(hit_id, result),
	)


func _on_raised() -> void:
	_raised += 1


func _on_dropped() -> void:
	_dropped += 1


func _on_parried(from_point: Vector2) -> void:
	_parried.append(from_point)


func _on_committed(commit: Protocol.HitCommit) -> void:
	_commits.append(commit)


func _on_applied(_hit: Protocol.HitEvent) -> void:
	_applied += 1
