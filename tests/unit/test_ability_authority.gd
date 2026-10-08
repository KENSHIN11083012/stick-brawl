extends GutTest
## AbilityAuthority en partida local (este proceso es su propio host), con un arbol minimo como el
## de Main: World/Players, SpawnManager, CombatAuthority y AbilityAuthority. Tres jugadores: el 0
## (rojo: embestida) y el 1 (azul) son de este proceso; el 2 (verde) es de otro peer (un titere).
## Las peticiones de "otro peer" se inyectan por la senal de NetManager. No se dejan pasar ticks de
## fisica: el paso de cada pieza se llama a mano.

const HOST: int = 1
const REMOTE: int = 77
const RED: int = 0
const BLUE: int = 1
const GREEN_REMOTE: int = 2
const COLOR_RED: int = 1
const COLOR_BLUE: int = 3
const COLOR_GREEN: int = 2

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _options: LobbyOptions = null
var _abilities: AbilityAuthority = null
var _used: Array[AbilityMessage] = []
var _predicted: Array[AbilityMessage] = []
var _denials: Array[AbilityMessage.Denial] = []
var _reasons: Array[int] = []
var _usual_dash_cooldown: int = 0


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_usual_dash_cooldown = AbilityDB.get_by_id(Ability.Id.DASH).cooldown_ticks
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
	_options = LobbyOptions.new()
	_root.add_child(_options)
	_abilities = AbilityAuthority.create(_spawner, null, _options)
	_root.add_child(_abilities)
	add_child_autofree(_root)
	PlayerRegistry.host_add_player(HOST, 0, COLOR_RED)
	PlayerRegistry.host_add_player(HOST, 1, COLOR_BLUE)
	PlayerRegistry.host_add_player(REMOTE, 0, COLOR_GREEN)
	_spawner.host_spawn_player(RED, Vector2(0.0, -56.0))
	_spawner.host_spawn_player(BLUE, Vector2(50.0, -56.0))
	_spawner.host_spawn_player(GREEN_REMOTE, Vector2(100.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_used.clear()
	_predicted.clear()
	_denials.clear()
	_reasons.clear()
	_abilities.ability_used.connect(_on_used)
	_abilities.ability_predicted.connect(_on_predicted)
	_abilities.ability_denied.connect(_on_denied)
	_abilities.request_denied.connect(_on_request_denied)


func after_each() -> void:
	AbilityDB.get_by_id(Ability.Id.DASH).cooldown_ticks = _usual_dash_cooldown
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _on_used(use: AbilityMessage) -> void:
	_used.append(use)


func _on_predicted(use: AbilityMessage) -> void:
	_predicted.append(use)


func _on_denied(denial: AbilityMessage.Denial) -> void:
	_denials.append(denial)


func _on_request_denied(reason: int) -> void:
	_reasons.append(reason)


func _use(player_id: int, seq: int = 1, ability_id: int = Ability.Id.DASH) -> AbilityMessage:
	var use: AbilityMessage = AbilityMessage.new()
	use.valid = true
	use.player_id = player_id
	use.life_id = _spawner.get_life_id(player_id)
	use.ability_id = ability_id
	use.stage = Ability.Stage.START
	use.use_seq = seq
	use.time_ms = NetManager.now_ms()
	use.origin = _spawner.get_player_center(player_id)
	use.vector = Vector2.RIGHT
	return use


func _send(sender: int, use: AbilityMessage) -> void:
	NetManager.request_received.emit(sender, Protocol.Request.ABILITY, AbilityMessage.encode(use))


func _hit(attacker_id: int, victim_id: int, attack_id: int, seq: int) -> PackedByteArray:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = attacker_id
	request.attacker_life = _spawner.get_life_id(attacker_id)
	request.victim_id = victim_id
	request.victim_life = _spawner.get_life_id(victim_id)
	request.attack_id = attack_id
	request.attack_seq = seq
	request.hit_position = _spawner.get_player_center(victim_id)
	request.facing = 1
	return Protocol.encode_hit_request(request)


func _press_ability(player_id: int) -> AbilityController:
	var input: PlayerInput = PlayerInput.new()
	_spawner.set_player_input(player_id, input)
	input.set_held(AbilityController.BUTTON, true)
	var controller: AbilityController = _abilities.get_controller(player_id)
	controller.physics_update(false)
	input.end_tick()
	return controller

# --- Quien tiene habilidad ---


func test_only_simulated_players_whose_color_has_an_ability_get_a_controller() -> void:
	var red: Stickman = _spawner.get_stickman(RED)
	assert_not_null(red.ability, "el rojo de este PC tiene su controlador")
	assert_same(red.ability, _abilities.get_controller(RED))
	assert_eq(red.ability.ability.id, Ability.Id.DASH)
	assert_eq(_abilities.get_ability_of(RED).id, Ability.Id.DASH)
	assert_null(_abilities.get_controller(GREEN_REMOTE), "un titere no tiene controlador")
	assert_null(_abilities.get_ability_of(3), "un hueco vacio no tiene habilidad")
	assert_same(_combat.ability_gate, _abilities, "la puerta de los golpes queda puesta")
	for player_id: int in [RED, BLUE, GREEN_REMOTE]:
		assert_eq(_abilities.get_ability_cooldown_fraction(player_id), 1.0, "todas listas")
		assert_eq(_abilities.get_ability_cooldown_left_ms(player_id), 0)

# --- El host valida ---


func test_valid_use_is_broadcast_with_the_time_that_counts() -> void:
	var use: AbilityMessage = _use(RED)
	_send(HOST, use)
	assert_eq(_abilities.uses_accepted, 1)
	assert_eq(_used.size(), 1)
	assert_eq(_used[0].describe(), use.describe(), "la hora del dueno se respeta")
	assert_eq(_abilities.event_log.size(), 1)
	assert_eq(_abilities.get_total_denials(), 0)
	assert_eq(_abilities.get_last_use(RED).time_ms, use.time_ms)
	assert_eq(_abilities.get_last_use(RED).vector, Vector2.RIGHT)


func test_second_use_before_the_cooldown_is_denied_and_answered() -> void:
	var first: AbilityMessage = _use(RED, 1)
	_send(HOST, first)
	_send(HOST, _use(RED, 2))
	assert_eq(_abilities.uses_accepted, 1)
	assert_eq(_used.size(), 1, "nada difundido")
	assert_eq(_abilities.get_denial_count(AbilityAuthority.Denial.COOLDOWN), 1)
	assert_eq(_abilities.describe_denials(), "COOLDOWN:1")
	assert_eq(_reasons, [AbilityAuthority.Denial.COOLDOWN])
	assert_eq(_denials.size(), 1, "quien pidio recibe el rechazo")
	assert_eq(_denials[0].reason, AbilityAuthority.Denial.COOLDOWN)
	assert_eq(_denials[0].use_seq, 2)
	assert_true(_denials[0].has_last)
	assert_eq(_denials[0].last_time_ms, first.time_ms, "con la hora del ultimo uso aceptado")
	assert_eq(_abilities.denials_received, 1)


func test_use_is_accepted_again_once_the_cooldown_has_passed() -> void:
	_send(HOST, _use(RED, 1))
	var entry: AbilityLedger.Entry = _abilities._host_ledger.get_entry(RED)
	var cooldown_ms: int = AbilityDB.get_by_id(Ability.Id.DASH).get_cooldown_ms()
	# Como si el primer uso hubiera sido hace 4.45 s: aun no.
	entry.time_ms -= cooldown_ms - AbilityLedger.TOLERANCE_MS - 500
	_send(HOST, _use(RED, 2))
	assert_eq(_abilities.uses_accepted, 1)
	# Y hace mas de 5 s: ya vale.
	entry.time_ms -= 1000
	_send(HOST, _use(RED, 2))
	assert_eq(_abilities.uses_accepted, 2)
	assert_eq(_abilities.describe_denials(), "COOLDOWN:1")


func test_stale_or_future_times_are_clamped_before_they_count() -> void:
	var stale: AbilityMessage = _use(RED, 1)
	var now_ms: int = NetManager.now_ms()
	stale.time_ms = maxi(now_ms - 60000, 0)
	_send(HOST, stale)
	assert_eq(_used.size(), 1)
	assert_between(
		_used[0].time_ms,
		maxi(now_ms - AbilityLedger.MAX_AGE_MS, 0),
		NetManager.now_ms(),
		"una hora viejisima cuenta como hace MAX_AGE_MS",
	)
	# Mentir con la hora no salta el cooldown: el siguiente uso "en el futuro" tambien se acota.
	var future: AbilityMessage = _use(RED, 2)
	future.time_ms = NetManager.now_ms() + 60000
	_send(HOST, future)
	assert_eq(_abilities.uses_accepted, 1)
	assert_eq(_abilities.describe_denials(), "COOLDOWN:1")


func test_requests_that_are_not_valid_are_denied_by_reason() -> void:
	# De otro peer, para un jugador que no es suyo.
	_send(REMOTE, _use(RED))
	# De otra vida.
	var other_life: AbilityMessage = _use(RED)
	other_life.life_id = (other_life.life_id + 1) % 256
	_send(HOST, other_life)
	# El azul pide la embestida: no es la habilidad de su color.
	_send(HOST, _use(BLUE))
	# Una habilidad que no existe.
	_send(HOST, _use(RED, 1, 99))
	# Bytes que no son un uso.
	NetManager.request_received.emit(HOST, Protocol.Request.ABILITY, PackedByteArray([1, 2, 3]))
	# Un segundo tiempo sin uso aceptado.
	var impact: AbilityMessage = _use(RED)
	impact.stage = Ability.Stage.IMPACT
	_send(HOST, impact)
	assert_eq(_abilities.uses_accepted, 0)
	assert_eq(_used.size(), 0)
	assert_eq(
		_abilities.describe_denials(),
		"MALFORMED:1 NOT_OWNER:1 LIFE:1 WRONG_ABILITY:2 NO_START:1",
	)
	assert_eq(_abilities.get_total_denials(), 6)


func test_outside_playing_nothing_is_accepted() -> void:
	for phase: MatchState.Phase in [MatchState.Phase.COUNTDOWN, MatchState.Phase.ROUND_END]:
		MatchState.host_announce(phase, 1, MatchState.NO_LEVEL)
		_send(HOST, _use(RED))
	assert_eq(_abilities.uses_accepted, 0)
	assert_eq(_abilities.describe_denials(), "PHASE:2")
	assert_false(_abilities.can_use_now())


func test_with_abilities_off_requests_are_denied_and_presses_do_nothing() -> void:
	_options.abilities_enabled = false
	assert_false(_abilities.is_enabled())
	_send(HOST, _use(RED))
	assert_eq(_abilities.uses_accepted, 0)
	assert_eq(_abilities.describe_denials(), "DISABLED:1")
	var controller: AbilityController = _press_ability(RED)
	assert_eq(controller.uses, 0)
	assert_eq(controller.presses_gated, 1)
	assert_eq(_abilities.requests_sent, 0)
	assert_eq(_predicted.size(), 0)
	assert_eq(_abilities.get_ability_cooldown_fraction(RED), 1.0)

# --- El dueno ---


func test_press_fires_at_once_and_the_host_answer_arrives_inside_the_call() -> void:
	var red: Stickman = _spawner.get_stickman(RED)
	var controller: AbilityController = _press_ability(RED)
	assert_eq(controller.uses, 1)
	assert_true(controller.active, "la embestida esta en marcha")
	# Sin ticks de fisica el stickman no ha medido el suelo: cuenta como embestida en el aire.
	var dash: AbilityDash = controller.ability as AbilityDash
	assert_almost_eq(
		red.get_velocity().x,
		dash.air_speed,
		1.0,
		"ya va a la velocidad de la embestida",
	)
	assert_eq(_predicted.size(), 1, "el efecto inmediato")
	assert_eq(_abilities.requests_sent, 1)
	assert_eq(_abilities.uses_accepted, 1)
	assert_eq(controller.accepted, 1)
	assert_eq(controller.get_last_use_ms(), _used[0].time_ms, "misma cuenta que el host")
	assert_eq(controller.max_rebase_ms, 0)
	assert_lt(_abilities.get_ability_cooldown_fraction(RED), 0.05)
	assert_gt(_abilities.get_ability_cooldown_left_ms(RED), 4900)
	# Otra pulsacion en pleno cooldown, con la embestida ya terminada: nada.
	var input: PlayerInput = red.input
	input.set_held(AbilityController.BUTTON, false)
	for index: int in dash.duration_ticks + 2:
		controller.physics_update(false)
	assert_false(controller.active)
	input.end_tick()
	input.set_held(AbilityController.BUTTON, true)
	controller.physics_update(false)
	assert_eq(controller.uses, 1)
	assert_eq(controller.presses_on_cooldown, 1)
	assert_eq(_abilities.requests_sent, 1)


func test_stun_cuts_the_dash_and_blocks_the_button() -> void:
	var controller: AbilityController = _press_ability(RED)
	assert_true(controller.active)
	controller.physics_update(true)
	assert_false(controller.active, "aturdido se corta")
	AbilityDB.get_by_id(Ability.Id.DASH).cooldown_ticks = 1
	var input: PlayerInput = _spawner.get_stickman(RED).input
	input.set_held(AbilityController.BUTTON, false)
	controller.physics_update(true)
	input.end_tick()
	input.set_held(AbilityController.BUTTON, true)
	controller.physics_update(true)
	assert_eq(controller.uses, 1, "aturdido no se dispara")
	assert_eq(controller.presses, 1)


func test_denial_puts_the_owner_cooldown_where_the_host_has_it() -> void:
	var controller: AbilityController = _press_ability(RED)
	var host_time: int = controller.get_last_use_ms()
	# El dueno cree haber usado la habilidad otra vez (mas tarde) y el host lo rechaza.
	controller.use_seq += 1
	controller._last_use_ms = host_time + 3000
	var denial: AbilityMessage.Denial = AbilityMessage.Denial.new()
	denial.player_id = RED
	denial.ability_id = Ability.Id.DASH
	denial.reason = AbilityAuthority.Denial.COOLDOWN
	denial.use_seq = controller.use_seq
	denial.has_last = true
	denial.last_time_ms = host_time
	NetManager.event_received.emit(
		Protocol.SEQ_DIRECT,
		Protocol.Event.ABILITY_DENIED,
		AbilityMessage.encode_denial(denial),
	)
	assert_eq(controller.denied, 1)
	assert_eq(controller.get_last_use_ms(), host_time, "vuelve a la hora del host")
	assert_eq(controller.max_rebase_ms, 3000)
	# Un rechazo de otro numero de uso no toca nada; y sin uso aceptado en el host, queda lista.
	denial.use_seq = controller.use_seq + 5
	denial.has_last = false
	NetManager.event_received.emit(
		Protocol.SEQ_DIRECT,
		Protocol.Event.ABILITY_DENIED,
		AbilityMessage.encode_denial(denial),
	)
	assert_eq(controller.get_last_use_ms(), host_time)
	denial.use_seq = controller.use_seq
	NetManager.event_received.emit(
		Protocol.SEQ_DIRECT,
		Protocol.Event.ABILITY_DENIED,
		AbilityMessage.encode_denial(denial),
	)
	assert_eq(controller.get_last_use_ms(), -1)
	assert_eq(controller.get_cooldown_left_ms(), 0)


func test_acceptance_rebases_the_owner_cooldown_on_the_host_time() -> void:
	var controller: AbilityController = _press_ability(RED)
	var local_time: int = controller.get_last_use_ms()
	var accepted: AbilityMessage = _used[0].duplicate()
	accepted.time_ms = local_time + 120
	NetManager.event_received.emit(7, Protocol.Event.ABILITY, AbilityMessage.encode(accepted))
	assert_eq(controller.get_last_use_ms(), local_time + 120)
	assert_eq(controller.max_rebase_ms, 120)
	assert_eq(_abilities.get_last_use(RED).time_ms, local_time + 120)


func test_respawn_starts_a_new_life_with_the_ability_ready() -> void:
	_press_ability(RED)
	assert_lt(_abilities.get_ability_cooldown_fraction(RED), 0.05)
	_spawner.host_spawn_player(RED, Vector2(0.0, -56.0))
	assert_eq(_abilities.get_ability_cooldown_fraction(RED), 1.0)
	assert_null(_abilities.get_last_use(RED))
	var controller: AbilityController = _press_ability(RED)
	assert_eq(controller.uses, 1, "el controlador es nuevo")
	assert_eq(_abilities.uses_accepted, 2, "y el host lo acepta sin esperar al cooldown")
	assert_eq(_abilities.get_total_denials(), 0)

# --- La puerta de los golpes ---


func test_ability_hits_need_an_accepted_use() -> void:
	assert_true(_abilities.is_ability_attack(ContentDB.ATTACK_DASH))
	assert_false(_abilities.is_ability_attack(ContentDB.ATTACK_JAB))
	var now_ms: int = NetManager.now_ms()
	assert_false(_abilities.host_allows_hit(RED, 0, ContentDB.ATTACK_DASH, now_ms))
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.HIT,
		_hit(RED, BLUE, ContentDB.ATTACK_DASH, 1),
	)
	assert_eq(_combat.hits_accepted, 0)
	assert_eq(_combat.describe_discards(), "ABILITY_UNUSED:1")
	_send(HOST, _use(RED))
	now_ms = NetManager.now_ms()
	var life: int = _spawner.get_life_id(RED)
	assert_true(_abilities.host_allows_hit(RED, life, ContentDB.ATTACK_DASH, now_ms))
	assert_false(
		_abilities.host_allows_hit(RED, life + 1, ContentDB.ATTACK_DASH, now_ms),
		"otra vida",
	)
	assert_false(_abilities.host_allows_hit(BLUE, 0, ContentDB.ATTACK_DASH, now_ms), "otro jugador")
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.HIT,
		_hit(RED, BLUE, ContentDB.ATTACK_DASH, 1),
	)
	assert_eq(_combat.hits_accepted, 1)
	# Pasada la ventana de golpes de la embestida, ya no.
	var window_ms: int = AbilityDB.get_by_id(Ability.Id.DASH).get_hit_window_ms()
	assert_false(
		_abilities.host_allows_hit(RED, life, ContentDB.ATTACK_DASH, now_ms + window_ms + 1),
	)


func test_ability_hits_skip_the_punch_cooldown_but_not_duplicates() -> void:
	# Un jab aceptado y, en el mismo instante, un golpe de embestida: el cooldown del jab no lo para.
	NetManager.request_received.emit(HOST, Protocol.Request.HIT, _hit(RED, BLUE, 1, 1))
	_send(HOST, _use(RED))
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.HIT,
		_hit(RED, BLUE, ContentDB.ATTACK_DASH, 2),
	)
	assert_eq(_combat.hits_accepted, 2)
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.COOLDOWN), 0)
	# El mismo golpe otra vez sigue siendo un duplicado.
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.HIT,
		_hit(RED, BLUE, ContentDB.ATTACK_DASH, 2),
	)
	assert_eq(_combat.hits_accepted, 2)
	assert_eq(_combat.describe_discards(), "DUPLICATE_SEQ:1")
	# Un jab justo despues del golpe de la embestida vale (su ataque no deja cooldown que cuente)...
	NetManager.request_received.emit(HOST, Protocol.Request.HIT, _hit(RED, BLUE, 1, 3))
	assert_eq(_combat.hits_accepted, 3)
	assert_eq(
		_combat.get_discard_count(CombatAuthority.Discard.COOLDOWN),
		0,
		"tras la embestida, no",
	)
	# ... y otro jab justo despues de ese jab sigue parado por el cooldown de los punetazos.
	NetManager.request_received.emit(HOST, Protocol.Request.HIT, _hit(RED, BLUE, 1, 4))
	assert_eq(_combat.hits_accepted, 3)
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.COOLDOWN), 1)


func test_dash_hit_is_ten_percent_and_launches() -> void:
	_send(HOST, _use(RED))
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.HIT,
		_hit(RED, BLUE, ContentDB.ATTACK_DASH, 1),
	)
	_combat._physics_process(0.0)
	assert_eq(MatchState.get_percent_tenths(BLUE), 100, "10.0 % exactos")
	assert_true(_spawner.get_stickman(BLUE).is_stunned())
	assert_gt(_spawner.get_stickman(BLUE).get_velocity().x, 100.0, "sale lanzado")


func test_controller_hitbox_proposes_one_hit_per_victim_with_the_shared_sequence() -> void:
	var red: Stickman = _spawner.get_stickman(RED)
	var proposals: Array[HitProposal] = []
	red.hit_proposed.connect(
		func(proposal: HitProposal) -> void:
			proposals.append(proposal),
	)
	var before: int = red.get_attack_seq()
	var controller: AbilityController = _press_ability(RED)
	assert_eq(red.get_attack_seq(), before + 1, "la embestida gasta un numero de ataque")
	var hitbox: Hitbox = controller.get_hitbox()
	assert_not_null(hitbox)
	assert_true(hitbox.is_active())
	assert_eq(hitbox.attack_id, ContentDB.ATTACK_DASH)
	assert_eq(hitbox.attack_seq, before + 1)
	var target: Hurtbox = _spawner.get_stickman(BLUE).get_hurtboxes()[1]
	hitbox.area_entered.emit(target)
	hitbox.area_entered.emit(_spawner.get_stickman(BLUE).get_hurtboxes()[2])
	hitbox.area_entered.emit(red.get_hurtboxes()[1])
	assert_eq(proposals.size(), 1, "una propuesta por victima, y nunca a si mismo")
	assert_eq(proposals[0].attack_id, ContentDB.ATTACK_DASH)
	assert_eq(proposals[0].attacker_id, RED)
	assert_eq(proposals[0].victim_id, BLUE)
	assert_eq(proposals[0].facing, 1)
	assert_eq(controller.hits_proposed, 1)
	# Al acabar la embestida el hitbox se apaga.
	for index: int in 40:
		controller.physics_update(false)
	assert_false(controller.active)
	assert_false(hitbox.is_active())
