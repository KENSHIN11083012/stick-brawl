extends GutTest
## Onda de choque: el cono (geometria pura, en las 8 direcciones), hacia donde lanza, sus numeros,
## el gancho para los proyectiles y la onda de verdad en un arbol minimo (sin ticks de fisica).

const HOST: int = 1
const BLUE: int = 0
const RIVAL: int = 1
const COLOR_BLUE: int = 3
const COLOR_RED: int = 1
const ORIGIN: Vector2 = Vector2(40.0, -56.0)

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _abilities: AbilityAuthority = null
var _wave: AbilityShockwave = null
var _proposals: Array[HitProposal] = []


func before_each() -> void:
	_root = null
	_proposals.clear()
	_wave = AbilityDB.get_by_id(Ability.Id.SHOCKWAVE) as AbilityShockwave


func after_each() -> void:
	if _root != null:
		MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
		PlayerRegistry.host_clear()


func _in_cone(aim: Vector2, point: Vector2) -> bool:
	return AbilityShockwave.is_in_cone(
		ORIGIN,
		aim,
		point,
		_wave.cone_range,
		_wave.half_angle_degrees,
	)

# --- El cono ---


func test_cone_works_the_same_in_the_8_aim_directions() -> void:
	var cone_range: float = _wave.cone_range
	var half: float = deg_to_rad(_wave.half_angle_degrees)
	for index: int in 8:
		var aim: Vector2 = Vector2.from_angle(TAU * index / 8.0)
		var label: String = "direccion %d" % index
		# Dentro: en el eje, y con un 10 % de margen en largo y en angulo.
		assert_true(_in_cone(aim, ORIGIN + aim * 100.0), label)
		assert_true(_in_cone(aim, ORIGIN + aim * cone_range * 0.9), label)
		assert_true(_in_cone(aim, ORIGIN + aim * cone_range), "%s: el borde cuenta" % label)
		assert_true(_in_cone(aim, ORIGIN + aim.rotated(half * 0.9) * 100.0), label)
		assert_true(_in_cone(aim, ORIGIN + aim.rotated(-half * 0.9) * 100.0), label)
		# Fuera: un 10 % mas alla en largo o en angulo, a 45 grados, a 220 px, de lado y detras.
		assert_false(_in_cone(aim, ORIGIN + aim * cone_range * 1.1), label)
		assert_false(_in_cone(aim, ORIGIN + aim.rotated(half * 1.1) * 100.0), label)
		assert_false(_in_cone(aim, ORIGIN + aim.rotated(-half * 1.1) * 100.0), label)
		assert_false(_in_cone(aim, ORIGIN + aim.rotated(deg_to_rad(45.0)) * 100.0), label)
		assert_false(_in_cone(aim, ORIGIN + aim * 220.0), label)
		assert_false(_in_cone(aim, ORIGIN + aim.rotated(PI * 0.5) * 60.0), label)
		assert_false(_in_cone(aim, ORIGIN - aim * 100.0), "%s: detras" % label)
		assert_false(_in_cone(aim, ORIGIN - aim * 10.0), "%s: detras y pegado" % label)


func test_cone_edge_cases() -> void:
	assert_true(
		_in_cone(Vector2.RIGHT, ORIGIN),
		"el propio origen cuenta (dos jugadores encimados)",
	)
	assert_true(
		_in_cone(Vector2.RIGHT * 37.5, ORIGIN + Vector2(100.0, 0.0)),
		"el apuntado no hace falta unitario",
	)
	assert_false(_in_cone(Vector2.ZERO, ORIGIN + Vector2(100.0, 0.0)), "sin direccion no hay cono")
	assert_false(_in_cone(Vector2(NAN, 0.0), ORIGIN + Vector2(100.0, 0.0)))
	# Mas cerca cabe menos de lado: a 30 px, 25 px de lado ya esta fuera del medio angulo.
	assert_true(_in_cone(Vector2.RIGHT, ORIGIN + Vector2(30.0, 15.0)))
	assert_false(_in_cone(Vector2.RIGHT, ORIGIN + Vector2(30.0, 25.0)))


func test_launch_follows_the_aim_lifted_a_little() -> void:
	var lift: float = _wave.lift
	var right: Vector2 = AbilityShockwave.get_launch_direction(Vector2.RIGHT, lift)
	assert_almost_eq(right.length(), 1.0, 0.0001)
	assert_gt(right.x, 0.9, "sobre todo hacia donde se apunta")
	assert_lt(right.y, -0.2, "y un poco hacia arriba")
	var left: Vector2 = AbilityShockwave.get_launch_direction(Vector2.LEFT, lift)
	assert_almost_eq(left.x, -right.x, 0.0001, "espejado")
	assert_almost_eq(left.y, right.y, 0.0001)
	assert_almost_eq(AbilityShockwave.get_launch_direction(Vector2.UP, lift).y, -1.0, 0.0001)
	var down: Vector2 = AbilityShockwave.get_launch_direction(Vector2.DOWN, lift)
	assert_almost_eq(down.y, 1.0, 0.0001, "hacia abajo sigue siendo hacia abajo")
	assert_eq(AbilityShockwave.get_launch_direction(Vector2.DOWN, 1.0), Vector2.UP, "nunca cero")
	for index: int in 8:
		var aim: Vector2 = Vector2.from_angle(TAU * index / 8.0)
		var launch: Vector2 = AbilityShockwave.get_launch_direction(aim, lift)
		assert_lt(
			rad_to_deg(absf(aim.angle_to(launch))),
			21.0,
			"direccion %d: cerca del apuntado" % index,
		)

# --- Numeros ---


func test_shockwave_has_its_numbers() -> void:
	assert_not_null(_wave, "existe")
	assert_same(AbilityDB.get_for_color(COLOR_BLUE), _wave, "es del azul")
	assert_almost_eq(_wave.get_cooldown_seconds(), 8.0, 0.0001)
	assert_eq(_wave.cone_range, 170.0)
	assert_eq(_wave.half_angle_degrees, 35.0)
	assert_eq(_wave.validate().size(), 0)
	assert_false(_wave.blocks_actions(), "es instantanea")
	var attack: AttackData = _wave.attack
	assert_eq(attack.id, ContentDB.ATTACK_SHOCKWAVE)
	assert_eq(attack.id, 22)
	assert_eq(attack.damage, 5.0)
	assert_gte(attack.reach, _wave.cone_range, "el host no lo descarta por distancia")
	# Empuja mucho desde el 0 % y casi no crece: del 0 al 150 %, menos de un 25 % mas.
	var low: float = attack.compute_knockback(attack.damage)
	var high: float = attack.compute_knockback(150.0 + attack.damage)
	assert_false(Knockback.is_flinch(low))
	assert_gt(
		low,
		ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH).compute_knockback(13.0) * 1.5,
	)
	assert_lt(high, low * 1.25, "no es un golpe para matar")
	assert_eq(AbilityDB.validate().size(), 0)
	assert_eq(AbilityDB.get_abilities().size(), 4, "una habilidad por color")

# --- Sobre el arbol minimo ---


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
	PlayerRegistry.host_add_player(HOST, 0, COLOR_BLUE)
	PlayerRegistry.host_add_player(HOST, 1, COLOR_RED)
	_spawner.host_spawn_player(BLUE, Vector2(0.0, -56.0))
	_spawner.host_spawn_player(RIVAL, Vector2(100.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_spawner.get_stickman(BLUE).hit_proposed.connect(_on_proposed)


func _on_proposed(proposal: HitProposal) -> void:
	_proposals.append(proposal)


func _press(aim: Vector2) -> AbilityController:
	var input: PlayerInput = PlayerInput.new()
	input.aim = aim
	_spawner.set_player_input(BLUE, input)
	input.set_held(AbilityController.BUTTON, true)
	var controller: AbilityController = _abilities.get_controller(BLUE)
	controller.physics_update(false)
	input.end_tick()
	return controller


func test_wave_hits_who_is_inside_the_cone_once_and_pushes_along_the_aim() -> void:
	_make_world()
	var rival: Stickman = _spawner.get_stickman(RIVAL)
	var controller: AbilityController = _press(Vector2.RIGHT)
	assert_eq(controller.uses, 1)
	assert_false(controller.active, "es instantanea")
	assert_eq(_proposals.size(), 1, "el rival, a 100 px delante")
	assert_eq(_proposals[0].attack_id, ContentDB.ATTACK_SHOCKWAVE)
	assert_eq(_proposals[0].victim_id, RIVAL)
	assert_eq(_proposals[0].facing, 1)
	assert_eq(_abilities.uses_accepted, 1)
	_combat._physics_process(0.0)
	assert_eq(_combat.hits_accepted, 1)
	assert_eq(MatchState.get_percent_tenths(RIVAL), 50, "5.0 % exactos")
	assert_eq(MatchState.get_percent_tenths(BLUE), 0)
	# Sale lanzado hacia donde se apunto, levantado lo que dice el dato, a la velocidad de su KB.
	var velocity: Vector2 = rival.get_velocity()
	var wanted: Vector2 = AbilityShockwave.get_launch_direction(Vector2.RIGHT, _wave.lift)
	assert_lt(rad_to_deg(absf(velocity.angle_to(wanted))), 3.0, "direccion del lanzamiento")
	var speed: float = Knockback.get_launch_speed(
		_wave.attack.compute_knockback(5.0),
		SpawnManager.CONFIG.max_launch_speed,
	)
	assert_almost_eq(velocity.length(), speed, speed * 0.05)
	assert_eq(_abilities.get_fx().get_count(AbilityFx.COUNT_WAVE), 1)


func test_wave_misses_who_is_behind_or_too_far() -> void:
	_make_world()
	_press(Vector2.LEFT)
	assert_eq(_proposals.size(), 0, "apuntando al otro lado no le da")
	_spawner.host_spawn_player(BLUE, Vector2(0.0, -56.0))
	_spawner.get_stickman(BLUE).hit_proposed.connect(_on_proposed)
	_press(Vector2(1.0, -1.0))
	assert_eq(_proposals.size(), 0, "a 45 grados del apuntado tampoco")
	_spawner.host_spawn_player(BLUE, Vector2(-120.0, -56.0))
	_spawner.get_stickman(BLUE).hit_proposed.connect(_on_proposed)
	_press(Vector2.RIGHT)
	assert_eq(_proposals.size(), 0, "ni a 220 px")
	assert_eq(_abilities.uses_accepted, 3, "las tres ondas salieron")


func test_projectile_hook_tells_whose_wave_covers_a_point() -> void:
	_make_world()
	var now_ms: int = NetManager.now_ms()
	assert_eq(_abilities.find_shockwave_at(Vector2(100.0, -56.0), now_ms), -1, "sin onda")
	assert_false(_abilities.is_point_in_shockwave(Vector2(100.0, -56.0), now_ms))
	_press(Vector2.RIGHT)
	# Todo se cuenta desde la hora del uso que acepto el host, no desde el reloj de ahora (entre
	# una cosa y otra puede pasar un milisegundo, y el ultimo instante de la onda es justo).
	now_ms = _abilities.get_last_use(BLUE).time_ms
	assert_eq(_abilities.find_shockwave_at(Vector2(100.0, -56.0), now_ms), BLUE, "delante, dentro")
	assert_true(_abilities.is_point_in_shockwave(Vector2(160.0, -100.0), now_ms))
	assert_eq(_abilities.find_shockwave_at(Vector2(-100.0, -56.0), now_ms), -1, "detras")
	assert_eq(_abilities.find_shockwave_at(Vector2(100.0, -200.0), now_ms), -1, "muy arriba")
	assert_eq(_abilities.find_shockwave_at(Vector2(230.0, -56.0), now_ms), -1, "fuera del largo")
	# La onda desvia proyectiles solo un momento.
	var later: int = now_ms + _wave.get_active_ms() + 1
	assert_eq(_abilities.find_shockwave_at(Vector2(100.0, -56.0), later), -1, "ya paso")
	assert_true(
		_abilities.is_point_in_shockwave(Vector2(100.0, -56.0), now_ms + _wave.get_active_ms())
	)
