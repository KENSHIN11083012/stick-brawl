extends GutTest
## Blink: la busqueda de sitio (geometria pura, con rectangulos de prueba), sus numeros, y el salto
## de verdad sobre un stickman en un arbol minimo (sin dejar pasar ticks de fisica).

const HOST: int = 1
const YELLOW: int = 0
const COLOR_YELLOW: int = 0
const BOX: Rect2 = Rect2(-20.0, -100.0, 40.0, 100.0)

var _walls: Array[Rect2] = []
var _root: Node = null
var _spawner: SpawnManager = null
var _abilities: AbilityAuthority = null


func before_each() -> void:
	_walls.clear()
	_root = null


func after_each() -> void:
	if _root != null:
		MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
		PlayerRegistry.host_clear()


func _fits(candidate: Rect2) -> bool:
	for wall: Rect2 in _walls:
		if candidate.intersects(wall):
			return false
	return true


func _find(direction: Vector2, distance: float = 200.0, step: float = 4.0) -> Vector2:
	return AbilityBlink.find_offset(BOX, direction, distance, step, _fits)

# --- Busqueda de sitio ---


func test_open_space_gives_the_whole_distance_in_8_directions() -> void:
	for index: int in 8:
		var direction: Vector2 = Vector2.from_angle(TAU * index / 8.0)
		var offset: Vector2 = _find(direction)
		assert_almost_eq(offset.length(), 200.0, 0.01, "direccion %d" % index)
		assert_almost_eq(offset.normalized().dot(direction), 1.0, 0.0001, "direccion %d" % index)


func test_any_angle_and_any_length_of_aim_works() -> void:
	var offset: Vector2 = _find(Vector2(30.0, -40.0))
	assert_almost_eq(offset.x, 120.0, 0.01)
	assert_almost_eq(offset.y, -160.0, 0.01)
	assert_almost_eq(_find(Vector2.RIGHT, 50.0, 4.0).x, 50.0, 0.01, "la distancia la pone el dato")
	assert_almost_eq(_find(Vector2.RIGHT, 10.0, 4.0).x, 10.0, 0.01, "el ultimo paso es mas corto")


func test_stops_at_the_last_free_position_before_a_wall() -> void:
	# Pared de 48 px a 150 px del borde derecho de la caja (que esta en x = 20).
	_walls.append(Rect2(170.0, -300.0, 48.0, 600.0))
	var offset: Vector2 = _find(Vector2.RIGHT)
	assert_between(offset.x, 144.0, 150.0, "se queda pegado a la pared, sin entrar")
	assert_eq(offset.y, 0.0)
	assert_true(_fits(Rect2(BOX.position + offset, BOX.size)))
	# Y no la cruza aunque al otro lado haya sitio de sobra.
	assert_lt(_find(Vector2.RIGHT, 400.0).x, 151.0)


func test_no_room_means_no_move() -> void:
	# El suelo justo bajo los pies: recto hacia abajo no hay nada libre.
	_walls.append(Rect2(-600.0, 0.0, 1200.0, 48.0))
	assert_eq(_find(Vector2.DOWN), Vector2.ZERO)
	assert_eq(_find(Vector2.ZERO), Vector2.ZERO, "sin direccion")
	assert_eq(_find(Vector2(NAN, 1.0)), Vector2.ZERO)
	assert_eq(AbilityBlink.find_offset(BOX, Vector2.RIGHT, 200.0, 0.0, _fits), Vector2.ZERO)


func test_slides_along_the_floor_when_aiming_into_it() -> void:
	_walls.append(Rect2(-600.0, 0.0, 1200.0, 48.0))
	var offset: Vector2 = _find(Vector2(1.0, 1.0))
	assert_almost_eq(offset.x, 200.0 * cos(PI * 0.25), 0.01, "avanza lo que toca en horizontal")
	assert_eq(offset.y, 0.0, "y no baja")
	# Casi en horizontal, casi todo el salto.
	assert_gt(_find(Vector2(1.0, 0.1)).x, 195.0)


func test_slides_down_a_wall_and_stops_in_a_corner() -> void:
	_walls.append(Rect2(40.0, -600.0, 48.0, 1200.0))
	var offset: Vector2 = _find(Vector2(1.0, 1.0))
	assert_between(offset.x, 16.0, 20.0, "llega a la pared")
	assert_gt(offset.y, 130.0, "y sigue bajando pegado a ella")
	# Con suelo ademas: se queda en el rincon.
	_walls.append(Rect2(-600.0, 60.0, 1200.0, 48.0))
	offset = _find(Vector2(1.0, 1.0))
	assert_between(offset.x, 16.0, 20.0)
	assert_between(offset.y, 56.0, 60.0)
	assert_true(_fits(Rect2(BOX.position + offset, BOX.size)))


func test_result_is_always_free_and_never_longer_than_the_distance() -> void:
	_walls.append(Rect2(-600.0, 0.0, 1200.0, 48.0))
	_walls.append(Rect2(120.0, -260.0, 48.0, 140.0))
	_walls.append(Rect2(-260.0, -400.0, 140.0, 48.0))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for index: int in 200:
		var direction: Vector2 = Vector2.from_angle(rng.randf() * TAU)
		var offset: Vector2 = _find(direction)
		assert_true(_fits(Rect2(BOX.position + offset, BOX.size)), "angulo %f" % direction.angle())
		assert_lte(offset.length(), 200.01)
		if index % 20 == 0:
			# El recorrido entero esta libre: tampoco se salta nada por el camino.
			for part: int in 11:
				var along: Vector2 = offset * (part / 10.0)
				assert_true(_fits(Rect2(BOX.position + along, BOX.size).grow(-2.0)))

# --- Numeros ---


func test_blink_has_the_plan_numbers() -> void:
	var blink: AbilityBlink = AbilityDB.get_for_color(COLOR_YELLOW) as AbilityBlink
	assert_not_null(blink, "el amarillo tiene el blink")
	assert_eq(blink.id, Ability.Id.BLINK)
	assert_almost_eq(blink.get_cooldown_seconds(), 6.0, 0.0001)
	assert_eq(blink.distance, 200.0)
	assert_eq(blink.min_distance, 40.0)
	assert_null(blink.attack, "no golpea")
	assert_lt(blink.search_step, 48.0, "ningun paso salta un solido de 48 px")
	assert_false(blink.blocks_actions())
	assert_eq(blink.validate().size(), 0)

# --- Sobre un stickman ---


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
	_abilities = AbilityAuthority.create(_spawner, null, null)
	_root.add_child(_abilities)
	add_child_autofree(_root)
	PlayerRegistry.host_add_player(HOST, 0, COLOR_YELLOW)
	_spawner.host_spawn_player(YELLOW, Vector2(0.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)


func _press(aim: Vector2) -> AbilityController:
	var input: PlayerInput = PlayerInput.new()
	input.aim = aim
	_spawner.set_player_input(YELLOW, input)
	input.set_held(AbilityController.BUTTON, true)
	var controller: AbilityController = _abilities.get_controller(YELLOW)
	controller.physics_update(false)
	input.end_tick()
	return controller


func test_body_box_wraps_the_standing_stickman() -> void:
	_make_world()
	var stickman: Stickman = _spawner.get_stickman(YELLOW)
	var blink: AbilityBlink = AbilityDB.get_by_id(Ability.Id.BLINK) as AbilityBlink
	var box: Rect2 = AbilityBlink.get_body_box(stickman, blink.body_margin, blink.skin)
	for segment: Segment in stickman.segments:
		assert_true(box.has_point(segment.global_position), "%s dentro de la caja" % segment.name)
	assert_almost_eq(box.end.y, stickman.get_bottom_y() - blink.skin, 0.01, "por abajo, los pies")
	assert_between(box.size.y, 95.0, 125.0, "mas o menos la altura del stickman (110)")
	assert_between(box.size.x, 20.0, 70.0)


func test_blink_moves_the_eleven_bodies_once_and_tells_the_host() -> void:
	_make_world()
	var stickman: Stickman = _spawner.get_stickman(YELLOW)
	var before: int = stickman.teleport_seq
	stickman.set_uniform_velocity(Vector2(100.0, 400.0))
	var controller: AbilityController = _press(Vector2(0.0, -1.0))
	assert_eq(controller.uses, 1)
	assert_false(controller.active, "es instantaneo")
	assert_eq(stickman.teleport_seq, before + 1, "un teletransporte por blink")
	assert_almost_eq(controller.use_vector.x, 0.0, 0.01)
	assert_almost_eq(controller.use_vector.y, -200.0, 0.01, "sin geometria, el salto entero")
	var blink: AbilityBlink = controller.ability as AbilityBlink
	var velocity: Vector2 = stickman.get_velocity()
	assert_almost_eq(
		velocity.x,
		100.0 * blink.velocity_keep,
		0.5,
		"se queda con parte de la velocidad",
	)
	assert_almost_eq(velocity.y, 400.0 * blink.velocity_keep, 0.5)
	assert_eq(_abilities.uses_accepted, 1)
	assert_eq(
		_abilities.get_last_use(YELLOW).vector,
		controller.use_vector,
		"el host anuncia el salto",
	)
	assert_eq(_abilities.get_fx().get_count(AbilityFx.COUNT_BLINK), 1)


func test_blink_without_room_does_not_fire_or_start_the_cooldown() -> void:
	_make_world()
	var stickman: Stickman = _spawner.get_stickman(YELLOW)
	var controller: AbilityController = _abilities.get_controller(YELLOW)
	# Solo quedan 30 px libres hacia la derecha.
	var start_box: Rect2 = AbilityBlink.get_body_box(stickman, 16.0, 3.0)
	_walls.append(Rect2(start_box.end.x + 30.0, -600.0, 48.0, 1200.0))
	controller.space_probe = _fits
	var before: int = stickman.teleport_seq
	_press(Vector2.RIGHT)
	assert_eq(controller.uses, 0)
	assert_eq(controller.presses_refused, 1)
	assert_eq(stickman.teleport_seq, before)
	assert_eq(controller.get_cooldown_left_ms(), 0, "el cooldown no empieza")
	assert_eq(_abilities.requests_sent, 0)
	# Con 80 px libres si sale, y se queda pegado a la pared.
	_walls[0] = Rect2(_walls[0].position + Vector2(50.0, 0.0), _walls[0].size)
	controller.physics_update(false)
	_press(Vector2.RIGHT)
	assert_eq(controller.uses, 1)
	assert_between(controller.use_vector.x, 72.0, 80.0)


func test_blink_never_leaves_the_blast_rect_on_purpose() -> void:
	_make_world()
	var controller: AbilityController = _abilities.get_controller(YELLOW)
	var blink: AbilityBlink = controller.ability as AbilityBlink
	controller.blast_rect = func() -> Rect2:
		return Rect2(-1000.0, -1000.0, 1120.0, 2000.0)
	_press(Vector2.RIGHT)
	assert_eq(controller.uses, 1)
	# El borde derecho de la zona esta en x = 120; con el margen, el centro del cuerpo no pasa de 60.
	assert_between(controller.use_vector.x, 40.0, 120.0 - blink.blast_margin + 0.01)


func test_snapshot_counter_changes_together_with_the_pose() -> void:
	_make_world()
	var stickman: Stickman = _spawner.get_stickman(YELLOW)
	# Un paso de fisica para que el stickman este de verdad en el mundo.
	await wait_physics_frames(2)
	var before: RagdollCodec.Snapshot = RagdollCodec.capture(stickman, 0, 1000)
	var hip_before: float = before.pose[Segment.Id.HIP * 3]
	stickman.teleport(Vector2(150.0, 0.0))
	assert_eq(stickman.teleport_seq, 1, "el contador sube en el acto")
	# En el mismo tick los nodos siguen donde estaban: el snapshot lleva la pose de antes y, con
	# ella, el contador de antes. Nunca el contador nuevo con la pose vieja.
	var same_tick: RagdollCodec.Snapshot = RagdollCodec.capture(stickman, 0, 1008)
	assert_almost_eq(
		same_tick.pose[Segment.Id.HIP * 3],
		hip_before,
		1.0,
		"la pose aun es la de antes",
	)
	assert_eq(same_tick.teleport_seq, before.teleport_seq, "y el contador tambien")
	await wait_physics_frames(2)
	var after: RagdollCodec.Snapshot = RagdollCodec.capture(stickman, 0, 1033)
	assert_almost_eq(
		after.pose[Segment.Id.HIP * 3],
		hip_before + 150.0,
		2.0,
		"ya esta en el destino",
	)
	assert_eq(after.teleport_seq, 1, "y el snapshot lo dice")
	var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(RagdollCodec.encode(after))
	assert_eq(decoded.teleport_seq, 1)
	# El titere no cruza el hueco: entre los dos snapshots se queda en el de antes.
	var buffer: SnapshotBuffer = SnapshotBuffer.new()
	buffer.push(same_tick, 1008)
	buffer.push(after, 1033)
	var middle: SnapshotBuffer.Sample = buffer.sample(1020)
	assert_almost_eq(
		middle.pose[Segment.Id.HIP * 3],
		hip_before,
		1.0,
		"a medio camino no se dibuja",
	)
