extends GutTest
## MatchReferee en partida local (este proceso es su propio host), con un arbol minimo como el de
## Main: World (LevelSlot y Players), SpawnManager, LevelLoader, RoundFlow, RagdollRelay,
## CombatAuthority y MatchReferee. Los jugadores 0 y 1 son de este proceso; el 2, de otro peer (un
## titere). No se dejan pasar ticks de fisica: el paso del arbitro se llama a mano, con la hora.

const HOST: int = 1
const REMOTE: int = 77
const INSIDE: Vector2 = Vector2(0.0, -56.0)
const OUTSIDE: Vector2 = Vector2(0.0, 5000.0)

var _root: Node = null
var _spawner: SpawnManager = null
var _loader: LevelLoader = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _combat: CombatAuthority = null
var _referee: MatchReferee = null
var _base_ms: int = 0
var _decided: Array = []
var _discarded: Array[int] = []
var _kos: Array[Protocol.KoEvent] = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_root = Node.new()
	_root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	_root.add_child(world)
	for slot: String in ["LevelSlot", "Players"]:
		var node: Node2D = Node2D.new()
		node.name = slot
		world.add_child(node)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_loader = LevelLoader.new()
	_loader.name = "LevelLoader"
	_root.add_child(_loader)
	_flow = RoundFlow.new()
	_flow.name = "RoundFlow"
	_root.add_child(_flow)
	_relay = RagdollRelay.new()
	_relay.name = "RagdollRelay"
	_root.add_child(_relay)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	_referee = MatchReferee.new()
	_root.add_child(_referee)
	add_child_autofree(_root)
	# Nada corre solo: cada paso lo da la prueba.
	for node: Node in [_flow, _relay, _combat, _referee]:
		node.set_physics_process(false)
	_referee.stocks_per_player = 3
	_referee.time_limit_s = 0
	_decided.clear()
	_discarded.clear()
	_kos.clear()
	_referee.round_decided.connect(_on_round_decided)
	_referee.ko_discarded.connect(_on_ko_discarded)
	_referee.ko_decided.connect(_on_ko_decided)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	MatchState.host_announce_crown(MatchState.NO_WINNER)
	PlayerRegistry.host_clear()


func test_node_is_named_and_has_one_name_per_discard() -> void:
	assert_eq(String(_referee.name), "MatchReferee")
	assert_eq(MatchReferee.DISCARD_NAMES.size(), MatchReferee.Discard.size())


func test_round_start_gives_every_player_all_stocks_and_the_time_limit() -> void:
	_referee.stocks_per_player = 3
	_referee.time_limit_s = 300
	_start_round(3)
	assert_eq(MatchState.describe_stocks(), "0:3 1:3 2:3")
	assert_eq(MatchState.stocks_per_player, 3)
	assert_eq(MatchState.time_limit_ms, 300000)
	assert_eq(MatchState.clock_stop_ms, 0)
	assert_false(_referee.is_round_decided())


func test_stocks_and_limit_are_clamped_to_what_travels() -> void:
	_referee.stocks_per_player = 500
	_referee.time_limit_s = -4
	_start_round(2)
	assert_eq(
		MatchState.describe_stocks(),
		"0:%d 1:%d" % [Protocol.MAX_STOCKS, Protocol.MAX_STOCKS],
	)
	assert_eq(MatchState.time_limit_ms, 0)


func test_valid_report_takes_one_stock_and_despawns() -> void:
	_start_round(2)
	_report(HOST, 1)
	assert_eq(MatchState.get_stocks(1), 2)
	assert_eq(MatchState.get_stocks(0), 3)
	assert_null(_spawner.get_player_node(1), "el jugador desaparece")
	assert_eq(_kos.size(), 1)
	assert_eq(_kos[0].victim_id, 1)
	assert_eq(_kos[0].stocks_left, 2)
	assert_eq(_kos[0].cause, Protocol.KoCause.REPORTED)
	assert_eq(_kos[0].attacker_id, MatchRules.NO_ATTACKER)
	assert_eq(_kos[0].position, OUTSIDE)
	assert_eq(_referee.kos_decided, 1)
	assert_eq(_referee.get_total_discards(), 0)


func test_repeated_report_is_discarded_and_takes_nothing() -> void:
	_start_round(2)
	var life: int = _spawner.get_life_id(1)
	_report(HOST, 1)
	_report_life(HOST, 1, life)
	_report_life(HOST, 1, life)
	assert_eq(MatchState.get_stocks(1), 2, "una vida, una sola vez")
	assert_eq(_discarded, [MatchReferee.Discard.GONE, MatchReferee.Discard.GONE])
	assert_eq(_referee.describe_discards(), "GONE:2")


func test_report_for_another_life_is_discarded() -> void:
	_start_round(2)
	_report_life(HOST, 1, _spawner.get_life_id(1) + 1)
	assert_eq(_discarded, [MatchReferee.Discard.LIFE])
	assert_eq(MatchState.get_stocks(1), 3)
	assert_not_null(_spawner.get_player_node(1))


func test_report_from_someone_who_does_not_own_the_player_is_discarded() -> void:
	_start_round(3)
	_report(REMOTE, 1)
	_report(HOST, 2)
	assert_eq(_discarded, [MatchReferee.Discard.NOT_OWNER, MatchReferee.Discard.NOT_OWNER])
	assert_eq(MatchState.describe_stocks(), "0:3 1:3 2:3")
	_report(REMOTE, 2)
	assert_eq(MatchState.get_stocks(2), 2, "el de su dueno si vale")


func test_report_outside_playing_is_discarded() -> void:
	_start_round(2)
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, 0, _base_ms + 100000)
	_report(HOST, 1)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, _base_ms, 0)
	_report(HOST, 1)
	assert_eq(_discarded, [MatchReferee.Discard.PHASE, MatchReferee.Discard.PHASE])
	assert_eq(MatchState.get_stocks(1), 3)


func test_malformed_report_is_discarded() -> void:
	_start_round(2)
	NetManager.request_received.emit(HOST, Protocol.Request.KO, PackedByteArray([1, 2, 3]))
	assert_eq(_discarded, [MatchReferee.Discard.MALFORMED])


func test_respawn_after_the_delay_far_from_the_others_and_invincible() -> void:
	_start_round(2)
	_spawner.host_spawn_player(0, Vector2(-200.0, -56.0))
	MatchState.host_set_percent(1, 40.0)
	var before_ms: int = NetManager.now_ms()
	_report(HOST, 1)
	var after_ms: int = NetManager.now_ms()
	var asked_ms: int = _referee.get_respawn_time_ms(1)
	assert_between(
		asked_ms,
		before_ms + MatchRules.RESPAWN_DELAY_MS,
		after_ms + MatchRules.RESPAWN_DELAY_MS,
		"1.5 s desde el KO",
	)
	_referee.host_step(asked_ms - 1)
	assert_null(_spawner.get_player_node(1), "aun no toca")
	_referee.host_step(asked_ms)
	assert_not_null(_spawner.get_stickman(1))
	assert_eq(_referee.respawns, 1)
	assert_eq(_referee.get_respawn_time_ms(1), 0)
	# El punto mas alejado del jugador 0 (que esta a la izquierda) es el de arriba a la derecha.
	assert_eq(_spawner.get_player_center(1), Vector2(330.0, -240.0))
	assert_eq(MatchState.get_percent_tenths(1), 0, "reaparece con 0 %")
	assert_eq(MatchState.get_invincible_until_ms(1), asked_ms + MatchRules.INVINCIBLE_MS)
	assert_eq(MatchState.get_invincible_life(1), _spawner.get_life_id(1))
	assert_true(_combat.is_invincible(1, asked_ms + MatchRules.INVINCIBLE_MS - 1))
	assert_false(_combat.is_invincible(1, asked_ms + MatchRules.INVINCIBLE_MS))
	assert_not_null(InvincibleBlink.find(_spawner.get_player_node(1)))


func test_player_without_stocks_does_not_respawn() -> void:
	_referee.stocks_per_player = 1
	_start_round(3)
	_report(HOST, 1)
	assert_eq(MatchState.get_stocks(1), 0)
	assert_true(MatchState.is_eliminated(1))
	assert_eq(_referee.get_respawn_time_ms(1), 0)
	_referee.host_step(_base_ms + 2500)
	assert_null(_spawner.get_player_node(1))
	assert_eq(_referee.respawns, 0)
	assert_false(_referee.is_round_decided(), "quedan dos")


func test_host_forces_the_ko_of_a_player_it_sees_outside_for_a_second() -> void:
	_start_round(2)
	_referee.debug_never_report = true
	_spawner.host_spawn_player(1, OUTSIDE)
	_referee._report_own_kos()
	assert_eq(_referee.reports_sent, 0, "su dueno no avisa")
	_referee.host_step(_base_ms + 100)
	_referee.host_step(_base_ms + 100 + MatchRules.OUTSIDE_FALLBACK_MS - 1)
	assert_eq(MatchState.get_stocks(1), 3, "aun no ha pasado 1 s")
	_referee.host_step(_base_ms + 100 + MatchRules.OUTSIDE_FALLBACK_MS)
	assert_eq(MatchState.get_stocks(1), 2)
	assert_eq(_referee.forced_outside, 1)
	assert_eq(_kos[0].cause, Protocol.KoCause.HOST_OUTSIDE)
	assert_null(_spawner.get_player_node(1))


func test_coming_back_inside_restarts_the_outside_count() -> void:
	_start_round(2)
	_referee.debug_never_report = true
	_spawner.host_spawn_player(1, OUTSIDE)
	_referee.host_step(_base_ms + 100)
	_spawner.host_spawn_player(1, INSIDE)
	_referee.host_step(_base_ms + 600)
	_spawner.host_spawn_player(1, OUTSIDE)
	_referee.host_step(_base_ms + 900)
	_referee.host_step(_base_ms + 1800)
	assert_eq(MatchState.get_stocks(1), 3, "fuera solo 0.9 s seguidos")
	_referee.host_step(_base_ms + 1900)
	assert_eq(MatchState.get_stocks(1), 2)


func test_host_forces_the_ko_of_a_remote_player_after_three_silent_seconds() -> void:
	_start_round(3)
	# El silencio cuenta desde que aparecio el titere, que fue un instante despues de _base_ms.
	_referee.host_step(_base_ms + MatchRules.SILENCE_FALLBACK_MS - 1)
	assert_eq(MatchState.get_stocks(2), 3)
	_referee.host_step(_base_ms + MatchRules.SILENCE_FALLBACK_MS + 2000)
	assert_eq(MatchState.get_stocks(2), 2)
	assert_eq(_referee.forced_silence, 1)
	assert_eq(_kos[0].cause, Protocol.KoCause.HOST_SILENCE)
	assert_eq(MatchState.describe_stocks(), "0:3 1:3 2:2", "a los de este proceso no les afecta")


func test_a_snapshot_restarts_the_silence_count() -> void:
	_start_round(3)
	_relay.get_driver(2).snapshots_applied += 1
	_referee.host_step(_base_ms + 2000)
	_referee.host_step(_base_ms + 4999)
	assert_eq(MatchState.get_stocks(2), 3, "se le oyo a los 2 s")
	_referee.host_step(_base_ms + 5000)
	assert_eq(MatchState.get_stocks(2), 2)


func test_ko_is_credited_to_the_last_attacker_of_that_life() -> void:
	_start_round(2)
	_commit_hit(0, 1, _spawner.get_life_id(1))
	_report(HOST, 1)
	assert_eq(_kos[0].attacker_id, 0)
	assert_eq(MatchState.get_ko_credits(0), 1)
	# En la vida siguiente nadie le ha pegado: el KO no es de nadie.
	_referee.host_step(_referee.get_respawn_time_ms(1))
	_report(HOST, 1)
	assert_eq(_kos[1].attacker_id, MatchRules.NO_ATTACKER)
	assert_eq(MatchState.get_ko_credits(0), 1)


func test_old_hit_or_hit_to_another_life_gives_no_credit() -> void:
	_start_round(3)
	_commit_hit(0, 1, _spawner.get_life_id(1))
	_referee._last_hits[1].time_ms -= MatchRules.KO_CREDIT_WINDOW_MS + 1000
	_report(HOST, 1)
	assert_eq(_kos[0].attacker_id, MatchRules.NO_ATTACKER, "el golpe fue hace mucho")
	_commit_hit(1, 0, _spawner.get_life_id(0) + 3)
	_report(HOST, 0)
	assert_eq(_kos[1].attacker_id, MatchRules.NO_ATTACKER, "el golpe fue a otra vida")


func test_last_one_standing_wins_after_a_short_pause() -> void:
	_start_round(2)
	_lose_all_stocks(1)
	assert_eq(MatchState.get_stocks(1), 0)
	assert_eq(MatchState.phase, MatchState.Phase.PLAYING, "la ronda aun no se ha cerrado")
	assert_eq(_decided, [[0, false]])
	assert_true(_referee.is_round_decided())
	assert_gt(MatchState.clock_stop_ms, 0, "el reloj se para con el ultimo KO")
	var decided_ms: int = MatchState.clock_stop_ms
	_referee.host_step(decided_ms + MatchRules.END_PAUSE_MS - 1)
	assert_eq(MatchState.phase, MatchState.Phase.PLAYING)
	_referee.host_step(decided_ms + MatchRules.END_PAUSE_MS)
	assert_eq(MatchState.phase, MatchState.Phase.ROUND_END)
	assert_eq(MatchState.winner_id, 0)


func test_reports_are_discarded_once_the_round_is_decided() -> void:
	_start_round(2)
	_lose_all_stocks(1)
	_report(HOST, 0)
	assert_eq(_discarded, [MatchReferee.Discard.DECIDED])
	assert_eq(MatchState.get_stocks(0), 3, "el ganador ya no pierde vidas")


func test_with_three_players_the_round_goes_on_until_one_is_left() -> void:
	_start_round(3)
	_lose_all_stocks(1)
	assert_false(_referee.is_round_decided())
	assert_eq(_decided.size(), 0)
	_lose_all_stocks(0)
	assert_eq(_decided, [[2, false]])


func test_round_started_alone_ends_without_winner_when_the_stocks_run_out() -> void:
	_start_round(1)
	_report(HOST, 0)
	_referee.host_step(_base_ms + 200)
	assert_false(_referee.is_round_decided(), "queda uno, pero empezo solo")
	_lose_all_stocks(0)
	assert_eq(_decided, [[MatchRules.NO_WINNER, false]])


func test_time_out_ends_the_round_at_once_with_the_winner_of_the_rules() -> void:
	_referee.time_limit_s = 3
	_start_round(2)
	MatchState.host_set_percent(0, 30.0)
	MatchState.host_set_percent(1, 12.5)
	_referee.host_step(_base_ms + 2999)
	assert_eq(MatchState.phase, MatchState.Phase.PLAYING)
	_referee.host_step(_base_ms + 3000)
	assert_eq(MatchState.phase, MatchState.Phase.ROUND_END)
	assert_eq(MatchState.winner_id, 1, "mismas vidas: gana el de menor %")
	assert_eq(_decided, [[1, true]])
	assert_eq(MatchState.clock_stop_ms, _base_ms + 3000)
	assert_eq(MatchState.get_time_left_ms(), 0, "el reloj queda en 0:00")


func test_time_out_with_more_stocks_and_with_a_draw() -> void:
	_referee.time_limit_s = 3
	_start_round(2)
	MatchState.host_set_percent(0, 5.0)
	_report(HOST, 0)
	_referee.host_step(_base_ms + 3000)
	assert_eq(MatchState.winner_id, 1, "mas vidas, aunque tenga mas %")
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_start_round(2)
	_referee.host_step(_base_ms + 3000)
	assert_eq(MatchState.phase, MatchState.Phase.ROUND_END)
	assert_eq(MatchState.winner_id, MatchState.NO_WINNER, "todo igual: empate")


func test_player_who_leaves_is_out_of_the_round_and_the_rest_go_on() -> void:
	_start_round(3)
	PlayerRegistry.host_remove_peer(REMOTE)
	assert_eq(MatchState.describe_stocks(), "0:3 1:3 2:3", "se anuncia en el tick, no al irse")
	_referee.host_step(_base_ms + 100)
	assert_eq(MatchState.describe_stocks(), "0:3 1:3")
	assert_false(MatchState.is_in_match(2))
	assert_false(_referee.is_round_decided())


func test_if_only_one_is_left_after_someone_leaves_the_round_ends() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE, 0, 1)
	_begin_round()
	PlayerRegistry.host_remove_peer(REMOTE)
	_referee.host_step(_base_ms + 100)
	assert_eq(_decided, [[0, false]])
	_referee.host_step(_base_ms + 100 + MatchRules.END_PAUSE_MS)
	assert_eq(MatchState.phase, MatchState.Phase.ROUND_END)
	assert_eq(MatchState.winner_id, 0)


func test_without_stocks_dealt_nothing_is_decided() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	_base_ms = NetManager.now_ms()
	_spawner.host_spawn_player(0, INSIDE)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0, _base_ms)
	_referee.host_step(_base_ms + 5000)
	assert_false(_referee.is_round_decided())
	_report(HOST, 0)
	assert_eq(_discarded, [MatchReferee.Discard.GONE], "sin vidas repartidas no hay KO")

# --- Corona ---


func test_match_winner_gets_the_crown_and_wears_it() -> void:
	_start_round(2)
	MatchState.host_announce(MatchState.Phase.MATCH_END, 1, LevelLoader.LEVEL_TEST, _base_ms, 1)
	assert_eq(
		MatchState.crown_player_id,
		MatchState.NO_WINNER,
		"se anuncia en el tick, no al llegar la fase",
	)
	_referee.host_update_crown()
	assert_eq(MatchState.crown_player_id, 1)
	assert_not_null(Crown.find(_spawner.get_player_node(1)), "el ganador la lleva puesta")
	assert_null(Crown.find(_spawner.get_player_node(0)), "y nadie mas")


func test_crowned_player_wears_it_in_the_next_match_also_as_a_puppet() -> void:
	MatchState.host_announce_crown(2)
	_start_round(3)
	assert_null(Crown.find(_spawner.get_player_node(0)))
	assert_null(Crown.find(_spawner.get_player_node(1)))
	var crown: Crown = Crown.find(_spawner.get_player_node(2))
	assert_not_null(crown, "el titere del que la lleva")
	var pose: PackedFloat32Array = (_spawner.get_player_node(2) as StickmanPuppet).get_pose()
	assert_eq(crown.global_position, Crown.get_anchor(pose, Crown.get_lift(SpawnManager.CONFIG)))
	MatchState.host_announce_crown(0)
	assert_null(Crown.find(_spawner.get_player_node(2)), "al cambiar de dueno se la quita")
	assert_not_null(Crown.find(_spawner.get_player_node(0)))
	MatchState.host_announce_crown(MatchState.NO_WINNER)


func test_a_draw_or_a_match_without_winner_clears_the_crown() -> void:
	MatchState.host_announce_crown(1)
	_start_round(2)
	MatchState.host_announce(
		MatchState.Phase.MATCH_END,
		1,
		LevelLoader.LEVEL_TEST,
		_base_ms,
		MatchState.NO_WINNER,
	)
	_referee.host_update_crown()
	assert_eq(MatchState.crown_player_id, MatchState.NO_WINNER)
	assert_null(Crown.find(_spawner.get_player_node(1)))


func test_crown_is_cleared_when_its_wearer_leaves() -> void:
	_start_round(3)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	MatchState.host_announce_crown(2)
	PlayerRegistry.host_remove_player(0)
	_referee.host_update_crown()
	assert_eq(MatchState.crown_player_id, 2, "se fue otro: la corona sigue donde estaba")
	PlayerRegistry.host_remove_peer(REMOTE)
	assert_eq(MatchState.crown_player_id, 2, "se anuncia en el tick")
	_referee.host_update_crown()
	assert_eq(MatchState.crown_player_id, MatchState.NO_WINNER)

# --- Utilidades ---


## Mete `players` jugadores (los dos primeros de este proceso, el tercero de otro peer) y empieza una
## ronda como lo haria RoundFlow: reparto de vidas, apariciones y PLAYING.
func _start_round(players: int) -> void:
	if PlayerRegistry.get_player_count() == 0:
		PlayerRegistry.host_add_player(HOST, 0, 0)
		if players >= 2:
			PlayerRegistry.host_add_player(HOST, 1, 1)
		if players >= 3:
			PlayerRegistry.host_add_player(REMOTE, 0, 2)
	_begin_round()


func _begin_round() -> void:
	_base_ms = NetManager.now_ms()
	MatchState.host_announce(MatchState.Phase.LOADING, 1, LevelLoader.LEVEL_TEST)
	_flow.round_starting.emit(1)
	for player_id: int in PlayerRegistry.get_player_ids():
		_spawner.host_spawn_player(player_id, INSIDE + Vector2(40.0 * player_id, 0.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, LevelLoader.LEVEL_TEST, _base_ms)
	_decided.clear()
	_discarded.clear()
	_kos.clear()


## Aviso de KO de un jugador con su vida actual, como si llegara de `sender`.
func _report(sender: int, player_id: int) -> void:
	_report_life(sender, player_id, maxi(_spawner.get_life_id(player_id), 0))


func _report_life(sender: int, player_id: int, life_id: int) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.KO,
		Protocol.encode_ko_report(player_id, life_id, OUTSIDE),
	)


## El jugador (de este proceso) pierde todas sus vidas: KO, reaparicion, KO...
func _lose_all_stocks(player_id: int) -> void:
	while MatchState.get_stocks(player_id) > 0:
		# Los titeres siguen "hablando": que la prueba tarde no cuenta como silencio de nadie.
		for other_id: int in _spawner.get_spawned_ids():
			var driver: PuppetDriver = _relay.get_driver(other_id)
			if driver != null:
				driver.snapshots_applied += 1
		if _spawner.get_player_node(player_id) == null:
			_referee.host_step(_referee.get_respawn_time_ms(player_id))
		_report(HOST, player_id)
	_referee.host_step(NetManager.now_ms())


func _commit_hit(attacker_id: int, victim_id: int, victim_life: int) -> void:
	var commit: Protocol.HitCommit = Protocol.HitCommit.new()
	commit.valid = true
	commit.hit_id = 1
	commit.result = Protocol.HitResult.HIT
	commit.attacker_id = attacker_id
	commit.victim_id = victim_id
	commit.victim_life = victim_life
	_combat.hit_committed.emit(commit)


func _on_round_decided(winner_id: int, by_time: bool) -> void:
	_decided.append([winner_id, by_time])


func _on_ko_discarded(reason: MatchReferee.Discard) -> void:
	_discarded.append(reason)


func _on_ko_decided(ko: Protocol.KoEvent) -> void:
	_kos.append(ko)
