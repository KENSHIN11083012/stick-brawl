extends GutTest
## CombatAuthority en partida local (este proceso es su propio host), con un arbol minimo como el de
## Main: World/Players, SpawnManager y CombatAuthority. Tres jugadores: el 0 y el 1 son de este
## proceso (stickmen simulados) y el 2 es de otro peer (un titere). Las peticiones de "otro peer" se
## inyectan por la senal de NetManager, que es por donde llegarian. No se dejan pasar ticks de fisica:
## el paso de CombatAuthority se llama a mano.

const HOST: int = 1
const REMOTE: int = 77
const ATTACKER: int = 0
const LOCAL_VICTIM: int = 1
const REMOTE_VICTIM: int = 2
const JAB_TENTHS: int = 50

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _confirmed: Array[Protocol.HitEvent] = []
var _commits: Array[Protocol.HitCommit] = []
var _applied: Array[Protocol.HitEvent] = []
var _discarded: Array[int] = []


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
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	add_child_autofree(_root)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	PlayerRegistry.host_add_player(REMOTE, 0, 2)
	_spawner.host_spawn_player(ATTACKER, Vector2(0.0, -56.0))
	_spawner.host_spawn_player(LOCAL_VICTIM, Vector2(50.0, -56.0))
	_spawner.host_spawn_player(REMOTE_VICTIM, Vector2(100.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_confirmed.clear()
	_commits.clear()
	_applied.clear()
	_discarded.clear()
	_combat.hit_confirmed.connect(_on_confirmed)
	_combat.hit_committed.connect(_on_committed)
	_combat.hit_applied.connect(_on_applied)
	_combat.hit_discarded.connect(_on_discarded)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func test_setup_is_what_the_tests_assume() -> void:
	assert_not_null(_spawner.get_stickman(ATTACKER))
	assert_not_null(_spawner.get_stickman(LOCAL_VICTIM))
	assert_null(_spawner.get_stickman(REMOTE_VICTIM), "el jugador de otro peer es un titere")
	assert_true(_spawner.get_player_node(REMOTE_VICTIM) is StickmanPuppet)
	assert_eq(MatchState.describe_percents(), "0:0.0 1:0.0 2:0.0")
	assert_eq(CombatAuthority.DISCARD_NAMES.size(), CombatAuthority.Discard.size())


func test_local_hit_goes_through_the_four_steps_in_one_tick() -> void:
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	assert_eq(_combat.hits_accepted, 1)
	assert_eq(_confirmed.size(), 1, "paso 2: el host difunde el golpe")
	assert_eq(_confirmed[0].hit_id, 1)
	assert_eq(_confirmed[0].attack_seq, 1)
	assert_eq(_confirmed[0].damage_tenths, JAB_TENTHS)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 0, "el % no cambia hasta el paso 4")
	assert_eq(_combat.get_pending_count(), 1)
	assert_false(_spawner.get_stickman(LOCAL_VICTIM).is_stunned(), "ni la victima recibe nada aun")
	_combat._physics_process(0.0)
	assert_eq(_applied.size(), 1, "paso 3: el dueno de la victima aplica el golpe")
	assert_true(_spawner.get_stickman(LOCAL_VICTIM).is_stunned())
	assert_eq(_commits.size(), 1, "paso 4: el host confirma")
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(_commits[0].hit_id, 1)
	assert_eq(_commits[0].attacker_id, ATTACKER)
	assert_eq(_commits[0].victim_id, LOCAL_VICTIM)
	assert_eq(_commits[0].percent_tenths, JAB_TENTHS, "% absoluto")
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), JAB_TENTHS)
	assert_eq(MatchState.get_percent_tenths(ATTACKER), 0)
	assert_eq(_combat.get_pending_count(), 0)
	assert_eq(_combat.hits_applied, 1)
	assert_eq(_combat.late_applies, 0)
	assert_eq(_combat.timeout_commits, 0)
	assert_eq(_combat.get_total_discards(), 0)
	_combat._physics_process(0.0)
	assert_eq(_applied.size(), 1, "y no se aplica dos veces")


func test_five_jabs_add_up_to_exactly_25() -> void:
	for index: int in 5:
		# El cooldown se mide con la hora de red y aqui no pasa el tiempo: se olvida el ataque
		# anterior para que el siguiente no llegue "demasiado rapido".
		_combat._ledger.clear()
		_send(HOST, _request(ATTACKER, LOCAL_VICTIM, index + 1))
		_combat._physics_process(0.0)
	assert_eq(_combat.hits_accepted, 5)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 250)
	assert_eq(MatchState.get_percent(LOCAL_VICTIM), 25.0)
	var ids: Array[int] = []
	for commit: Protocol.HitCommit in _commits:
		ids.append(commit.hit_id)
	assert_eq(ids, [1, 2, 3, 4, 5] as Array[int], "los golpes se numeran sin huecos")


func test_hit_numbers_come_from_the_formula() -> void:
	MatchState.host_set_percent(LOCAL_VICTIM, 50.0)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1, ContentDB.ATTACK_JAB, -1))
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var expected: Knockback.Result = Knockback.resolve(
		jab.compute_knockback(55.0),
		jab.angle_degrees,
		-1,
		SpawnManager.CONFIG.max_launch_speed,
	)
	var hit: Protocol.HitEvent = _confirmed[0]
	assert_false(hit.flinch)
	assert_eq(hit.facing, -1)
	assert_almost_eq(hit.velocity.x, expected.velocity.x, 0.01)
	assert_almost_eq(hit.velocity.y, expected.velocity.y, 0.01)
	assert_lt(hit.velocity.x, 0.0, "sale hacia donde mira el atacante")
	assert_eq(hit.hitstun_ticks, roundi(expected.hitstun_seconds * 120.0))
	_combat._physics_process(0.0)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 550)


func test_low_knockback_is_sent_as_a_flinch() -> void:
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	var hit: Protocol.HitEvent = _confirmed[0]
	assert_true(hit.flinch, "un jab al 0 % no llega a KB 30")
	assert_eq(hit.velocity, Vector2.ZERO)
	assert_eq(hit.hitstun_ticks, roundi(Knockback.HITSTUN_MIN * 120.0))


func test_flinch_shakes_the_victim_instead_of_launching_it() -> void:
	var victim: Stickman = _spawner.get_stickman(LOCAL_VICTIM)
	var launches: Array = []
	var flinches: Array = []
	victim.knocked_back.connect(
		func(launch: Vector2) -> void:
			launches.append(launch),
	)
	victim.flinched.connect(
		func(direction: int) -> void:
			flinches.append(direction),
	)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1, ContentDB.ATTACK_JAB, -1))
	_combat._physics_process(0.0)
	assert_true(_applied[0].flinch)
	assert_eq(flinches, [-1], "hacia donde miraba el atacante")
	assert_eq(launches, [], "un flinch no lanza")
	assert_true(victim.is_stunned())
	assert_almost_eq(victim.get_velocity().length(), 0.0, 0.01, "y no se lleva al personaje")
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), JAB_TENTHS, "pero el dano cuenta")


func test_a_real_hit_launches_the_victim_with_the_event_velocity() -> void:
	var victim: Stickman = _spawner.get_stickman(LOCAL_VICTIM)
	var launches: Array = []
	victim.knocked_back.connect(
		func(launch: Vector2) -> void:
			launches.append(launch),
	)
	MatchState.host_set_percent(LOCAL_VICTIM, 80.0)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1, ContentDB.ATTACK_STRONG_PUNCH))
	_combat._physics_process(0.0)
	assert_eq(launches.size(), 1)
	assert_almost_eq((launches[0] as Vector2).x, _applied[0].velocity.x, 0.01)
	assert_almost_eq((launches[0] as Vector2).y, _applied[0].velocity.y, 0.01)
	assert_gt(victim.get_velocity().x, 0.0, "sale hacia donde miraba el atacante")
	assert_lt(victim.get_velocity().y, 0.0, "y hacia arriba")


func test_strong_punch_does_its_own_damage() -> void:
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1, ContentDB.ATTACK_STRONG_PUNCH))
	_combat._physics_process(0.0)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 130)
	assert_false(_confirmed[0].flinch)


func test_malformed_request_is_discarded() -> void:
	_send_raw(HOST, PackedByteArray([1, 2, 3]))
	_expect_only_discard(CombatAuthority.Discard.MALFORMED)


func test_request_outside_playing_is_discarded() -> void:
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, MatchState.NO_LEVEL, 0x7FFFFFFF)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	_expect_only_discard(CombatAuthority.Discard.PHASE)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, MatchState.NO_LEVEL)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.PHASE), 2)
	assert_eq(_combat.hits_accepted, 0)


func test_request_for_someone_elses_attacker_is_discarded() -> void:
	_send(REMOTE, _request(ATTACKER, LOCAL_VICTIM, 1))
	_expect_only_discard(CombatAuthority.Discard.NOT_OWNER)
	_send(HOST, _request(REMOTE_VICTIM, LOCAL_VICTIM, 1))
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.NOT_OWNER), 2, "tampoco el host")
	assert_eq(_combat.hits_accepted, 0)


func test_nobody_can_hit_itself() -> void:
	_send(HOST, _request(ATTACKER, ATTACKER, 1))
	_expect_only_discard(CombatAuthority.Discard.SELF)


func test_unknown_attack_is_discarded() -> void:
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1, 99))
	_expect_only_discard(CombatAuthority.Discard.UNKNOWN_ATTACK)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1, AttackData.NO_ID))
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.UNKNOWN_ATTACK), 2)


func test_attacker_of_another_life_is_discarded() -> void:
	var request: Protocol.HitRequest = _request(ATTACKER, LOCAL_VICTIM, 1)
	request.attacker_life += 1
	_send(HOST, request)
	_expect_only_discard(CombatAuthority.Discard.ATTACKER_LIFE)


func test_victim_of_another_life_is_discarded() -> void:
	var request: Protocol.HitRequest = _request(ATTACKER, LOCAL_VICTIM, 1)
	request.victim_life += 1
	_send(HOST, request)
	_expect_only_discard(CombatAuthority.Discard.VICTIM_LIFE)


func test_victim_not_in_play_is_discarded() -> void:
	var request: Protocol.HitRequest = _request(ATTACKER, LOCAL_VICTIM, 1)
	_spawner.host_despawn_player(LOCAL_VICTIM)
	_send(HOST, request)
	_expect_only_discard(CombatAuthority.Discard.VICTIM_GONE)


func test_duplicate_attack_seq_is_discarded() -> void:
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 4))
	_combat._physics_process(0.0)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 4))
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 3))
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.DUPLICATE_SEQ), 2)
	assert_eq(_combat.get_total_discards(), 2)
	assert_eq(_combat.hits_accepted, 1)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), JAB_TENTHS, "solo conto el primero")


func test_one_attack_can_hit_two_victims() -> void:
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 4))
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 4))
	assert_eq(_combat.hits_accepted, 2)
	assert_eq(_combat.get_total_discards(), 0)


func test_attack_faster_than_the_cooldown_is_discarded() -> void:
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 4))
	_combat._physics_process(0.0)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 5))
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.COOLDOWN), 1)
	assert_eq(_combat.get_total_discards(), 1)
	assert_eq(_combat.hits_accepted, 1)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), JAB_TENTHS)


func test_invincible_victim_is_not_hit() -> void:
	var now_ms: int = NetManager.now_ms()
	_combat.host_set_invincible_until(LOCAL_VICTIM, now_ms + 60000)
	assert_true(_combat.is_invincible(LOCAL_VICTIM, now_ms))
	assert_false(_combat.is_invincible(LOCAL_VICTIM, now_ms + 60000), "hasta esa hora, no incluida")
	assert_false(_combat.is_invincible(ATTACKER, now_ms))
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	_expect_only_discard(CombatAuthority.Discard.INVINCIBLE)
	_combat.host_set_invincible_until(LOCAL_VICTIM, 0)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	assert_eq(_combat.hits_accepted, 1, "al acabar la invencibilidad el mismo golpe ya vale")


func test_victim_too_far_in_the_hosts_view_is_discarded() -> void:
	_spawner.host_spawn_player(LOCAL_VICTIM, Vector2(1000.0, -56.0))
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	_expect_only_discard(CombatAuthority.Discard.DISTANCE)
	# El limite es el alcance del ataque (60) + 250 px.
	_spawner.host_spawn_player(LOCAL_VICTIM, Vector2(311.0, -56.0))
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.DISTANCE), 2)
	_spawner.host_spawn_player(LOCAL_VICTIM, Vector2(309.0, -56.0))
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	assert_eq(_combat.hits_accepted, 1)


func test_a_discarded_request_does_not_block_the_real_one() -> void:
	# Un golpe falso con el numero de ataque que viene no debe "gastar" ese numero.
	var far: Protocol.HitRequest = _request(ATTACKER, LOCAL_VICTIM, 1)
	far.victim_life += 1
	_send(HOST, far)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	assert_eq(_combat.hits_accepted, 1)
	assert_eq(_combat.describe_discards(), "VICTIM_LIFE:1")


func test_remote_victim_waits_for_its_owner() -> void:
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 1))
	_combat._physics_process(0.0)
	assert_eq(_combat.get_pending_count(), 1, "el host no decide por el dueno")
	assert_eq(_applied.size(), 0, "ni aplica nada: la victima es un titere")
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), 0)
	_answer(HOST, 1, Protocol.HitResult.HIT)
	assert_eq(_combat.ignored_answers, 1, "solo vale la respuesta del dueno de la victima")
	_answer(REMOTE, 2, Protocol.HitResult.HIT)
	assert_eq(_combat.ignored_answers, 2, "ni la de un golpe que no existe")
	assert_eq(_commits.size(), 0)
	_answer(REMOTE, 1, Protocol.HitResult.HIT)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), JAB_TENTHS)
	assert_eq(_combat.get_pending_count(), 0)
	_answer(REMOTE, 1, Protocol.HitResult.HIT)
	assert_eq(_combat.ignored_answers, 3, "una respuesta repetida no hace nada")
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), JAB_TENTHS)


func test_void_answer_changes_nothing() -> void:
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 1))
	_answer(REMOTE, 1, Protocol.HitResult.VOID)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.VOID)
	assert_eq(_commits[0].percent_tenths, 0)
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), 0)
	assert_eq(_combat.get_pending_count(), 0)


func test_results_that_do_not_exist_yet_are_ignored() -> void:
	# PARRIED ya existe (el escudo): lo prueba test_shield.gd. REFLECTED llegara con los proyectiles.
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 1))
	_answer(REMOTE, 1, Protocol.HitResult.REFLECTED)
	_answer(REMOTE, 1, 0)
	assert_eq(_combat.ignored_answers, 2)
	assert_eq(_combat.get_pending_count(), 1, "el golpe sigue esperando")


func test_no_answer_in_400_ms_is_a_hit() -> void:
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 1))
	var now_ms: int = NetManager.now_ms()
	_combat.host_commit_expired(now_ms + 300)
	assert_eq(_commits.size(), 0, "aun no")
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), 0)
	_combat.host_commit_expired(now_ms + CombatAuthority.RESULT_TIMEOUT_MS + 20)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), JAB_TENTHS)
	assert_eq(_combat.timeout_commits, 1)
	_answer(REMOTE, 1, Protocol.HitResult.VOID)
	assert_eq(_combat.ignored_answers, 1, "la respuesta que llega tarde ya no cambia nada")
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), JAB_TENTHS)


func test_silent_owner_applies_the_hit_when_the_commit_arrives() -> void:
	_combat.debug_never_answer = true
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1, ContentDB.ATTACK_STRONG_PUNCH))
	_combat._physics_process(0.0)
	var victim: Stickman = _spawner.get_stickman(LOCAL_VICTIM)
	assert_eq(_applied.size(), 0, "el dueno no atiende el paso 3")
	assert_false(victim.is_stunned())
	assert_eq(_combat.get_pending_count(), 1)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 0)
	_combat.host_commit_expired(NetManager.now_ms() + CombatAuthority.RESULT_TIMEOUT_MS + 20)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 130, "el host lo da por bueno")
	assert_false(victim.is_stunned(), "el lanzamiento espera al tick de fisica")
	_combat._physics_process(0.0)
	assert_true(victim.is_stunned(), "con el % sube tambien el lanzamiento")
	assert_eq(_applied.size(), 1)
	assert_eq(_combat.late_applies, 1)
	_combat._physics_process(0.0)
	assert_eq(_applied.size(), 1)


func test_hit_on_a_respawned_victim_is_void() -> void:
	_combat.debug_never_answer = true
	MatchState.host_set_percent(LOCAL_VICTIM, 40.0)
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1, ContentDB.ATTACK_STRONG_PUNCH))
	_combat._physics_process(0.0)
	_spawner.host_spawn_player(LOCAL_VICTIM, Vector2(50.0, -56.0))
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 0, "la vida nueva empieza al 0 %")
	_combat.host_commit_expired(NetManager.now_ms() + CombatAuthority.RESULT_TIMEOUT_MS + 20)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.VOID)
	assert_eq(_commits[0].percent_tenths, 0)
	_combat._physics_process(0.0)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 0)
	assert_eq(_applied.size(), 0, "y la vida nueva no sale lanzada por un golpe a la anterior")
	assert_false(_spawner.get_stickman(LOCAL_VICTIM).is_stunned())


func test_hit_on_a_victim_who_left_is_void() -> void:
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 1))
	PlayerRegistry.host_remove_peer(REMOTE)
	assert_false(PlayerRegistry.is_joined(REMOTE_VICTIM))
	_combat.host_commit_expired(NetManager.now_ms() + CombatAuthority.RESULT_TIMEOUT_MS + 20)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.VOID)
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), 0)
	assert_eq(MatchState.describe_percents(), "0:0.0 1:0.0")


func test_late_owner_answer_after_a_respawn_is_void() -> void:
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 1))
	_spawner.host_spawn_player(REMOTE_VICTIM, Vector2(100.0, -56.0))
	_answer(REMOTE, 1, Protocol.HitResult.HIT)
	assert_eq(_commits[0].result, Protocol.HitResult.VOID)
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), 0)


func test_pending_hits_count_for_the_next_knockback_and_commits_stay_absolute() -> void:
	MatchState.host_set_percent(REMOTE_VICTIM, 100.0)
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 1, ContentDB.ATTACK_STRONG_PUNCH))
	_send(HOST, _request(LOCAL_VICTIM, REMOTE_VICTIM, 1, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_confirmed.size(), 2)
	assert_gt(
		_confirmed[1].velocity.length(),
		_confirmed[0].velocity.length(),
		"el segundo golpe cuenta con el dano del primero, que aun espera respuesta",
	)
	_answer(REMOTE, 2, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(REMOTE_VICTIM), 1130)
	_answer(REMOTE, 1, Protocol.HitResult.HIT)
	assert_eq(
		MatchState.get_percent_tenths(REMOTE_VICTIM),
		1260,
		"cada confirmacion lleva el total",
	)
	assert_eq(_commits[0].percent_tenths, 1130)
	assert_eq(_commits[1].percent_tenths, 1260)


func test_going_back_to_the_lobby_forgets_everything() -> void:
	_send(HOST, _request(ATTACKER, REMOTE_VICTIM, 1))
	_send(HOST, _request(ATTACKER, LOCAL_VICTIM, 1))
	_combat.host_set_invincible_until(ATTACKER, NetManager.now_ms() + 60000)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_eq(_combat.get_pending_count(), 0)
	assert_false(_combat.is_invincible(ATTACKER, NetManager.now_ms()))
	_combat._physics_process(0.0)
	assert_eq(_applied.size(), 0)
	assert_eq(_commits.size(), 0)
	assert_eq(MatchState.describe_percents(), "0:0.0 1:0.0 2:0.0")


func test_a_proposal_from_a_local_stickman_becomes_a_request() -> void:
	var proposal: HitProposal = HitProposal.new()
	proposal.attacker_id = ATTACKER
	proposal.attacker_life = _spawner.get_life_id(ATTACKER)
	proposal.victim_id = LOCAL_VICTIM
	proposal.victim_life = _spawner.get_life_id(LOCAL_VICTIM)
	proposal.attack_id = ContentDB.ATTACK_JAB
	proposal.attack_seq = 1
	proposal.hit_position = Vector2(40.0, -77.0)
	proposal.facing = 1
	_spawner.get_stickman(ATTACKER).hit_proposed.emit(proposal)
	assert_eq(_combat.proposals_seen, 1)
	assert_eq(_combat.requests_sent, 0, "se envia en el tick de fisica, no dentro del aviso")
	assert_eq(_combat.hits_accepted, 0)
	_combat._physics_process(0.0)
	assert_eq(_combat.requests_sent, 1)
	assert_eq(_combat.hits_accepted, 1)
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), JAB_TENTHS, "y se cierra en ese tick")
	assert_almost_eq(_confirmed[0].hit_position.x, 40.0, 0.001)


func _request(
	attacker_id: int,
	victim_id: int,
	attack_seq: int,
	attack_id: int = ContentDB.ATTACK_JAB,
	facing: int = 1,
) -> Protocol.HitRequest:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = attacker_id
	request.attacker_life = maxi(_spawner.get_life_id(attacker_id), 0)
	request.victim_id = victim_id
	request.victim_life = maxi(_spawner.get_life_id(victim_id), 0)
	request.attack_id = attack_id
	request.attack_seq = attack_seq
	request.hit_position = _spawner.get_player_center(victim_id)
	request.facing = facing
	return request


func _send(sender: int, request: Protocol.HitRequest) -> void:
	_send_raw(sender, Protocol.encode_hit_request(request))


func _send_raw(sender: int, data: PackedByteArray) -> void:
	NetManager.request_received.emit(sender, Protocol.Request.HIT, data)


func _answer(sender: int, hit_id: int, result: int) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.HIT_RESULT,
		Protocol.encode_hit_result(hit_id, result),
	)


## Solo se descarto una peticion, por ese motivo, y no cambio nada mas.
func _expect_only_discard(reason: CombatAuthority.Discard) -> void:
	assert_eq(_combat.get_discard_count(reason), 1, CombatAuthority.DISCARD_NAMES[reason])
	assert_eq(_combat.get_total_discards(), 1)
	assert_eq(_discarded, [int(reason)] as Array[int])
	assert_eq(_combat.hits_accepted, 0)
	assert_eq(_combat.get_pending_count(), 0)
	assert_eq(_confirmed.size(), 0)
	assert_eq(_commits.size(), 0)
	_combat._physics_process(0.0)
	assert_eq(_applied.size(), 0)
	assert_eq(MatchState.describe_percents(), "0:0.0 1:0.0 2:0.0")


func _on_confirmed(hit: Protocol.HitEvent) -> void:
	_confirmed.append(hit)


func _on_committed(commit: Protocol.HitCommit) -> void:
	_commits.append(commit)


func _on_applied(hit: Protocol.HitEvent) -> void:
	_applied.append(hit)


func _on_discarded(reason: CombatAuthority.Discard) -> void:
	_discarded.append(int(reason))
