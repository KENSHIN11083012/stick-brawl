extends GutTest
## Pisoton: a quien alcanza la onda (geometria pura), sus numeros, y sus dos tiempos frente al host
## en un arbol minimo (sin dejar pasar ticks de fisica: el aterrizaje se provoca a mano).

const HOST: int = 1
const GREEN: int = 0
const RIVAL: int = 1
const COLOR_GREEN: int = 2
const COLOR_RED: int = 1
const IMPACT: Vector2 = Vector2(100.0, 0.0)

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _abilities: AbilityAuthority = null
var _stomp: AbilityStomp = null
var _proposals: Array[HitProposal] = []
var _fake_targets: Array[AbilityTarget] = []


func before_each() -> void:
	_root = null
	_proposals.clear()
	_fake_targets.clear()
	_stomp = AbilityDB.get_by_id(Ability.Id.STOMP) as AbilityStomp


func after_each() -> void:
	if _root != null:
		MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
		PlayerRegistry.host_clear()


func _reaches(hip: Vector2) -> bool:
	return AbilityStomp.is_in_shockwave(
		IMPACT,
		hip,
		_stomp.radius,
		_stomp.reach_above,
		_stomp.reach_below,
	)

# --- Geometria ---


func test_wave_reaches_players_standing_within_the_radius() -> void:
	# De pie en el suelo del impacto, la cadera esta 56 px por encima de la linea.
	for distance: float in [0.0, 50.0, 100.0, 135.0, 150.0]:
		assert_true(_reaches(IMPACT + Vector2(distance, -56.0)), "a %d px a la derecha" % distance)
		assert_true(
			_reaches(IMPACT + Vector2(-distance, -56.0)),
			"a %d px a la izquierda" % distance,
		)
	for distance: float in [150.5, 165.0, 200.0, 400.0]:
		assert_false(_reaches(IMPACT + Vector2(distance, -56.0)), "a %d px" % distance)
		assert_false(_reaches(IMPACT + Vector2(-distance, -56.0)), "a -%d px" % distance)


func test_wave_stays_low() -> void:
	# Pies hasta unos 60 px sobre el suelo (cadera a 116): le da. Mas arriba, no.
	assert_true(_reaches(IMPACT + Vector2(80.0, -116.0)), "un saltito no libra")
	assert_true(_reaches(IMPACT + Vector2(80.0, -120.0)))
	assert_false(_reaches(IMPACT + Vector2(80.0, -121.0)))
	assert_false(_reaches(IMPACT + Vector2(80.0, -176.0)), "pies a 120 px del suelo")
	assert_false(_reaches(IMPACT + Vector2(80.0, -216.0)), "un piso mas arriba")
	# Tumbado en el suelo (cadera casi en la linea) le da; un piso mas abajo, no.
	assert_true(_reaches(IMPACT + Vector2(80.0, -8.0)))
	assert_true(_reaches(IMPACT + Vector2(80.0, 40.0)))
	assert_false(_reaches(IMPACT + Vector2(80.0, 41.0)))
	assert_false(_reaches(IMPACT + Vector2(80.0, 104.0)), "debajo de la plataforma donde se pisa")

# --- Numeros ---


func test_stomp_has_the_plan_numbers() -> void:
	assert_not_null(_stomp, "existe")
	assert_same(AbilityDB.get_for_color(COLOR_GREEN), _stomp, "es del verde")
	assert_almost_eq(_stomp.get_cooldown_seconds(), 7.0, 0.0001)
	assert_eq(_stomp.radius, 150.0, "radio del plan")
	assert_lte(_stomp.dive_speed, Ability.MAX_SPEED)
	assert_gt(_stomp.dive_speed, 1000.0, "una caida rapida de verdad")
	assert_eq(_stomp.validate().size(), 0)
	var attack: AttackData = _stomp.attack
	assert_eq(attack.id, ContentDB.ATTACK_STOMP)
	assert_eq(attack.id, 21)
	assert_eq(attack.damage, 8.0)
	assert_gte(attack.reach, _stomp.radius, "el host no lo descarta por distancia")
	assert_gt(attack.angle_degrees, 45.0, "lanza sobre todo hacia arriba")
	for percent: float in [0.0, 50.0, 100.0]:
		var kb: float = attack.compute_knockback(percent + attack.damage)
		assert_false(Knockback.is_flinch(kb), "al %d %% lanza" % percent)
	# El segundo tiempo vale mientras pueda durar la caida, y algo mas por la red.
	assert_gte(_stomp.get_impact_window_ms(), 2000)
	assert_true(_stomp.blocks_actions(), "cayendo no se ataca ni se bloquea")

# --- Dos tiempos ---


func _make_world() -> void:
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
	_abilities = AbilityAuthority.create(_spawner, null, null)
	_root.add_child(_abilities)
	add_child_autofree(_root)
	PlayerRegistry.host_add_player(HOST, 0, COLOR_GREEN)
	PlayerRegistry.host_add_player(HOST, 1, COLOR_RED)
	_spawner.host_spawn_player(GREEN, Vector2(0.0, -300.0))
	_spawner.host_spawn_player(RIVAL, Vector2(90.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_spawner.get_stickman(GREEN).hit_proposed.connect(_on_proposed)


func _on_proposed(proposal: HitProposal) -> void:
	_proposals.append(proposal)


func _get_fake_targets() -> Array[AbilityTarget]:
	return _fake_targets


func _press() -> AbilityController:
	var input: PlayerInput = PlayerInput.new()
	_spawner.set_player_input(GREEN, input)
	input.set_held(AbilityController.BUTTON, true)
	var controller: AbilityController = _abilities.get_controller(GREEN)
	controller.physics_update(false)
	input.end_tick()
	input.set_held(AbilityController.BUTTON, false)
	return controller


func test_dive_starts_at_once_and_goes_straight_down() -> void:
	_make_world()
	var stickman: Stickman = _spawner.get_stickman(GREEN)
	stickman.set_uniform_velocity(Vector2(300.0, -200.0))
	# Sin ticks de fisica el stickman no ha medido suelo: cuenta como en el aire, lejos del suelo.
	var controller: AbilityController = _press()
	assert_eq(controller.uses, 1)
	assert_true(controller.active, "la caida esta en marcha")
	var velocity: Vector2 = stickman.get_velocity()
	assert_almost_eq(
		velocity.y,
		_stomp.dive_speed,
		1.0,
		"baja a la velocidad de la caida en el acto",
	)
	assert_almost_eq(velocity.x, 300.0 * _stomp.horizontal_keep, 1.0, "casi sin velocidad de lado")
	assert_eq(_abilities.uses_accepted, 1)
	assert_eq(_abilities.event_log.size(), 1)
	assert_eq(_proposals.size(), 0, "hasta aterrizar no hay onda")
	# Sigue cayendo igual tick tras tick, y se rinde si no encuentra suelo.
	for index: int in _stomp.max_dive_ticks + 5:
		controller.physics_update(false)
	assert_false(controller.active)
	assert_false(controller.use_flag, "no aterrizo")
	assert_eq(_abilities.event_log.size(), 1, "sin impacto que anunciar")


func test_landing_announces_the_impact_and_hits_who_is_near() -> void:
	_make_world()
	var stickman: Stickman = _spawner.get_stickman(GREEN)
	var controller: AbilityController = _press()
	controller.targets = _get_fake_targets
	var center: Vector2 = stickman.get_center()
	var floor_y: float = center.y + AbilityStomp.STAND_HEIGHT
	_fake_targets.append(AbilityTarget.create(GREEN, 0, center))
	_fake_targets.append(AbilityTarget.create(1, 0, Vector2(center.x + 120.0, floor_y - 56.0)))
	_fake_targets.append(AbilityTarget.create(2, 0, Vector2(center.x - 60.0, floor_y - 56.0)))
	_fake_targets.append(AbilityTarget.create(3, 0, Vector2(center.x + 220.0, floor_y - 56.0)))
	var seq_before: int = stickman.get_attack_seq()
	_stomp._land(controller)
	assert_true(controller.use_flag)
	assert_almost_eq(stickman.get_velocity().length(), 0.0, 0.5, "se queda parado")
	assert_eq(_abilities.event_log.size(), 2, "el host acepto el segundo tiempo")
	var entry: AbilityLedger.Entry = _abilities.get_last_use(GREEN)
	assert_true(entry.impact_done)
	assert_almost_eq(entry.impact_origin.y, floor_y, 0.01, "el impacto es la linea del suelo")
	assert_eq(_proposals.size(), 2, "los dos que estan cerca; ni el que pisa ni el lejano")
	assert_eq(stickman.get_attack_seq(), seq_before + 1, "un solo ataque para toda la onda")
	for proposal: HitProposal in _proposals:
		assert_eq(proposal.attack_id, ContentDB.ATTACK_STOMP)
		assert_eq(proposal.attack_seq, seq_before + 1)
		assert_eq(proposal.attacker_id, GREEN)
	assert_eq(_proposals[0].victim_id, 1)
	assert_eq(_proposals[0].facing, 1, "al de la derecha lo lanza hacia la derecha")
	assert_eq(_proposals[1].victim_id, 2)
	assert_eq(_proposals[1].facing, -1, "y al de la izquierda, hacia la izquierda")


func test_host_only_takes_wave_hits_after_the_accepted_impact() -> void:
	_make_world()
	var controller: AbilityController = _press()
	var life: int = _spawner.get_life_id(GREEN)
	var now_ms: int = NetManager.now_ms()
	assert_false(
		_abilities.host_allows_hit(GREEN, life, ContentDB.ATTACK_STOMP, now_ms),
		"cayendo todavia no vale un golpe de onda",
	)
	controller.targets = _get_fake_targets
	_stomp._land(controller)
	now_ms = NetManager.now_ms()
	assert_true(_abilities.host_allows_hit(GREEN, life, ContentDB.ATTACK_STOMP, now_ms))
	assert_false(
		_abilities.host_allows_hit(
			GREEN,
			life,
			ContentDB.ATTACK_STOMP,
			now_ms + _stomp.get_hit_window_ms() + 1,
		),
		"pasada su ventana, tampoco",
	)
	assert_false(
		_abilities.host_allows_hit(GREEN, life, ContentDB.ATTACK_DASH, now_ms),
		"otra habilidad",
	)
	# Un segundo impacto del mismo pisoton no vale.
	controller.send_impact(Vector2.ZERO)
	assert_eq(_abilities.describe_denials(), "NO_START:1")
	assert_eq(_abilities.event_log.size(), 2)


func test_wave_hit_goes_through_the_pipeline_and_launches_away_and_up() -> void:
	_make_world()
	var controller: AbilityController = _press()
	var rival: Stickman = _spawner.get_stickman(RIVAL)
	var center: Vector2 = _spawner.get_stickman(GREEN).get_center()
	# El rival de verdad, colocado a la izquierda del impacto.
	rival.teleport(Vector2(center.x - 100.0, center.y) - rival.get_center())
	_fake_targets.append(
		AbilityTarget.create(
			RIVAL,
			_spawner.get_life_id(RIVAL),
			Vector2(center.x - 100.0, center.y),
		)
	)
	controller.targets = _get_fake_targets
	_stomp._land(controller)
	_combat._physics_process(0.0)
	_combat._physics_process(0.0)
	assert_eq(_combat.hits_accepted, 1)
	assert_eq(_combat.get_total_discards(), 0)
	assert_eq(MatchState.get_percent_tenths(RIVAL), 80, "8.0 % exactos")
	assert_eq(MatchState.get_percent_tenths(GREEN), 0)
	var velocity: Vector2 = rival.get_velocity()
	assert_lt(velocity.x, -50.0, "sale hacia fuera del impacto")
	assert_lt(velocity.y, -50.0, "y hacia arriba")


func test_grounded_or_low_stickman_cannot_start_the_dive() -> void:
	_make_world()
	var stickman: Stickman = _spawner.get_stickman(GREEN)
	var controller: AbilityController = _abilities.get_controller(GREEN)
	# Marcas del equilibrio puestas a mano: de pie en el suelo.
	stickman._balance._grounded = true
	stickman._balance._ground_distance = 56.0
	_press()
	assert_eq(controller.uses, 0)
	assert_eq(controller.presses_refused, 1)
	assert_eq(controller.get_cooldown_left_ms(), 0, "el cooldown no empieza")
	assert_eq(_abilities.requests_sent, 0)
	# En el aire pero con el suelo a un palmo: tampoco.
	stickman._balance._grounded = false
	stickman._balance._ground_distance = 70.0
	_press()
	assert_eq(controller.uses, 0)
	assert_eq(controller.presses_refused, 2)
	# En el aire de verdad: si.
	stickman._balance._ground_distance = 140.0
	_press()
	assert_eq(controller.uses, 1)
