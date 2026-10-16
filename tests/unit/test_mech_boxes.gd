extends GutTest
## Cajas fisicas (MechBoxes, sus datos MechStack y BoxAuthority): como se reparte una pieza en cajas,
## la validacion de los datos, los mensajes y, con un arbol minimo como el de Main y el nivel de
## prueba 201, la simulacion del host en su mundo aparte: una pila despertada no tiembla y se vuelve
## a congelar; una caja empujada se mueve, se para y se anuncia su pose. Lo de los jugadores (golpes,
## subirse, red) lo prueba el escenario mech_boxes.

const QUIET_TOP: int = 5
const TOWER_BOTTOM: int = 6
const FIELD_COUNT: int = 40

var _root: Node = null
var _traps: TrapAuthority = null
var _boxes: BoxAuthority = null


func _build_match() -> void:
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
	var level: Level = LevelLoader.get_scene(LevelLoader.LEVEL_MECH2).instantiate() as Level
	level.name = "Level"
	world.add_child(level)
	var spawner: SpawnManager = SpawnManager.new()
	spawner.name = "SpawnManager"
	_root.add_child(spawner)
	var combat: CombatAuthority = CombatAuthority.new()
	combat.name = "CombatAuthority"
	_root.add_child(combat)
	_traps = TrapAuthority.create(spawner, null)
	_root.add_child(_traps)
	add_child_autofree(_root)
	_traps.load_traps(level)
	_boxes = _traps.get_boxes()


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)

# --- Datos ---


func test_a_column_splits_into_boxes_from_the_bottom() -> void:
	var stack: MechStack = MechStack.new()
	stack.box_size = Vector2(64.0, 64.0)
	var boxes: Array[Rect2] = stack.split(Rect2(-32.0, -384.0, 64.0, 384.0))
	assert_eq(boxes.size(), 6)
	assert_eq(boxes[0], Rect2(-32.0, -64.0, 64.0, 64.0), "la primera es la de abajo")
	assert_eq(boxes[5], Rect2(-32.0, -384.0, 64.0, 64.0))


func test_without_box_size_the_rect_is_one_box() -> void:
	var boxes: Array[Rect2] = MechStack.new().split(Rect2(0.0, 0.0, 192.0, 48.0))
	assert_eq(boxes.size(), 1)
	assert_eq(boxes[0], Rect2(0.0, 0.0, 192.0, 48.0))


func test_a_grid_fills_rows_left_to_right() -> void:
	var stack: MechStack = MechStack.new()
	stack.box_size = Vector2(64.0, 64.0)
	var boxes: Array[Rect2] = stack.split(Rect2(0.0, -320.0, 512.0, 320.0))
	assert_eq(boxes.size(), FIELD_COUNT)
	assert_eq(boxes[1].position, Vector2(64.0, -64.0))
	assert_eq(boxes[8].position, Vector2(0.0, -128.0))


func test_default_data_are_valid_and_bad_data_are_flagged() -> void:
	assert_eq(MechStack.new().validate(), PackedStringArray())
	var bad: MechStack = MechStack.new()
	bad.box_size = Vector2(16.0, 64.0)
	bad.density = 0.0
	bad.bounce = 2.0
	bad.blast_speed = 99999.0
	assert_eq(bad.validate().size(), 4, str(bad.validate()))


func test_a_map_piece_of_boxes_reads_its_params() -> void:
	var def: LevelDef = LevelDef.new()
	def.pieces = [
		{
			"kind": "boxes",
			"rect": Rect2(0.0, -128.0, 64.0, 128.0),
			"box_size": Vector2(64.0, 64.0),
			"hit_speed": 30,
		}
	]
	assert_eq(def.get_piece_kind(0), HazardAnchor.Kind.BOXES)
	var params: MechStack = def.make_piece_params(0) as MechStack
	assert_not_null(params)
	assert_eq(params.box_size, Vector2(64.0, 64.0))
	assert_almost_eq(params.hit_speed, 30.0, 0.001)
	def.pieces = [{ "kind": "boxes", "rect": Rect2(0.0, -64.0, 64.0, 64.0), "spin": true }]
	assert_eq(def._validate_piece(0).size(), 1)


func test_heavier_boxes_weigh_more() -> void:
	assert_almost_eq(
		BoxAuthority.get_mass_of(Vector2(64.0, 64.0), 1.0),
		BoxAuthority.BASE_MASS,
		0.001,
	)
	assert_almost_eq(
		BoxAuthority.get_mass_of(Vector2(128.0, 64.0), 2.0),
		BoxAuthority.BASE_MASS * 4.0,
		0.001,
	)

# --- Mensajes ---


func test_strike_round_trip() -> void:
	var strike: BoxAuthority.Strike = BoxAuthority.Strike.new()
	strike.player_id = 2
	strike.life_id = 7
	strike.box_id = 41
	strike.attack_id = 2
	strike.attack_seq = 300
	strike.point = Vector2(-1830.5, -80.25)
	strike.direction = Vector2(1.0, 0.0)
	var data: PackedByteArray = BoxAuthority.encode_strike(strike)
	assert_eq(data.size(), BoxAuthority.STRIKE_BYTES)
	var back: BoxAuthority.Strike = BoxAuthority.decode_strike(data)
	assert_true(back.valid)
	assert_eq(
		[back.player_id, back.life_id, back.box_id, back.attack_id, back.attack_seq],
		[2, 7, 41, 2, 300],
	)
	assert_eq(back.point, strike.point)


func test_malformed_strikes_are_refused() -> void:
	var strike: BoxAuthority.Strike = BoxAuthority.Strike.new()
	strike.attack_seq = 1
	strike.direction = Vector2.ZERO
	assert_false(BoxAuthority.decode_strike(BoxAuthority.encode_strike(strike)).valid, "sin direccion")
	strike.direction = Vector2.RIGHT
	strike.box_id = BoxAuthority.MAX_BOXES
	assert_false(BoxAuthority.decode_strike(BoxAuthority.encode_strike(strike)).valid, "caja imposible")
	assert_false(BoxAuthority.decode_strike(PackedByteArray([1, 2, 3])).valid, "tamano")


func test_rest_round_trip_is_exact() -> void:
	var xf: Transform2D = Transform2D(0.3, Vector2(-1765.125, -31.875))
	var rest: BoxAuthority.Rest = BoxAuthority.decode_rest(BoxAuthority.encode_rest(9, 123456, xf))
	assert_true(rest.valid)
	assert_eq(rest.box_id, 9)
	assert_eq(rest.time_ms, 123456)
	assert_eq(rest.xf.origin, xf.origin)
	assert_almost_eq(rest.xf.get_rotation(), 0.3, 0.000001)


func test_state_packet_round_trip() -> void:
	var ids: PackedInt32Array = PackedInt32Array([3, 50])
	var poses: Array[Transform2D] = [
		Transform2D(0.0, Vector2(10.25, -20.5)),
		Transform2D(-1.2, Vector2(-1000.0, -333.75)),
	]
	var data: PackedByteArray = BoxAuthority.encode_state(70000, ids, poses)
	assert_eq(data.size(), BoxAuthority.STATE_HEADER_BYTES + 2 * BoxAuthority.STATE_ENTRY_BYTES)
	assert_true(BoxAuthority.is_state_packet(data))
	assert_false(WeaponMessages.is_state_packet(data), "no se confunde con el de las armas")
	var state: BoxAuthority.State = BoxAuthority.decode_state(data)
	assert_true(state.valid)
	assert_eq(state.time_ms, 70000 & RagdollCodec.TIME_MASK)
	assert_eq(state.ids, ids)
	assert_almost_eq(state.poses[1].origin.x, -1000.0, 0.25)
	assert_almost_eq(state.poses[1].get_rotation(), -1.2, 0.001)
	data.resize(data.size() - 1)
	assert_false(BoxAuthority.decode_state(data).valid)

# --- El nivel de prueba y la simulacion del host ---


func test_the_client_render_clock_advances_one_tick_per_tick() -> void:
	# La hora pedida sale del reloj de red en ms enteros y salta 7-10 ms por tick: la que se ensena
	# avanza siempre casi un tick exacto (8.33 ms), sin tirones que despeguen a quien va encima.
	var tick: float = 1000.0 / 120.0
	var shown: float = 1000.0
	var wanted_steps: Array[int] = [7, 10, 8, 9, 7, 10, 8, 8, 9, 7]
	var wanted: float = shown
	for step: int in wanted_steps:
		wanted += step
		var next: float = BoxAuthority.next_render_ms(shown, wanted, tick)
		assert_almost_eq(
			next - shown,
			tick,
			tick * 0.05,
			"avanza un tick, como mucho un 5 % mas o menos",
		)
		shown = next
	assert_almost_eq(shown, wanted, 3.0, "y se queda cerca de la pedida")


func test_the_client_render_clock_catches_up_slowly_and_follows_jumps() -> void:
	var tick: float = 1000.0 / 120.0
	var behind: float = BoxAuthority.next_render_ms(1000.0, 1100.0, tick)
	assert_almost_eq(
		behind - 1000.0,
		tick * 1.05,
		0.001,
		"100 ms por detras: solo un 5 % mas deprisa",
	)
	var ahead: float = BoxAuthority.next_render_ms(1000.0, 990.0, tick)
	assert_almost_eq(ahead - 1000.0, tick - (10.0 + tick) * 0.1, 0.001, "por delante: frena")
	assert_eq(
		BoxAuthority.next_render_ms(1000.0, 900.0, tick),
		1000.0,
		"muy por delante: se para, nunca atras",
	)
	assert_eq(
		BoxAuthority.next_render_ms(1000.0, 5000.0, tick),
		5000.0,
		"un salto del reloj se sigue",
	)


func test_a_box_pose_between_two_whole_ms_is_blended() -> void:
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	track.push(1000, Vector2(0.0, 0.0), 0.0, true)
	track.push(1010, Vector2(0.0, 100.0), 0.0, true)
	var sample: LooseWeapon.Sample = BoxAuthority.sample_between(track, 1004.5)
	assert_almost_eq(sample.center.y, 45.0, 0.01)


func test_the_test_level_loads_52_boxes_at_rest_in_order() -> void:
	_build_match()
	assert_eq(_boxes.get_box_count(), 52)
	assert_true(_boxes.are_all_resting())
	assert_eq(_boxes.get_box(0).home, Rect2(-2232.0, -64.0, 64.0, 64.0))
	assert_eq(_boxes.get_box(10).size, Vector2(96.0, 192.0))
	assert_eq(_boxes.get_piece_of(12).first_box_id, 12)
	assert_almost_eq(_boxes.get_rest_error(), 0.0, 0.0001)


func test_a_woken_stack_does_not_shake_and_freezes_again() -> void:
	_build_match()
	for box_id: int in 6:
		_boxes.host_wake_box(box_id)
	assert_false(_boxes.are_all_resting())
	var drift: float = 0.0
	for tick: int in 120:
		await wait_physics_frames(1)
		var top: MechBoxes.Box = _boxes.get_box(QUIET_TOP)
		drift = maxf(drift, top.last_xf.origin.distance_to(top.home.get_center()))
	assert_true(_boxes.are_all_resting(), "se vuelve a congelar")
	assert_lt(drift, 2.0, "la de arriba casi no se mueve")
	assert_eq(_boxes.rest_log.size(), 6, "un reposo por caja")


func test_a_pushed_box_moves_stops_and_is_announced() -> void:
	_build_match()
	var box: MechBoxes.Box = _boxes.get_box(TOWER_BOTTOM)
	_boxes.host_push_box(TOWER_BOTTOM, Vector2(600.0, -100.0), box.home.get_center())
	assert_eq(_boxes.pushes, 1)
	await wait_physics_frames(400)
	assert_true(_boxes.are_all_resting(), "todo quieto otra vez")
	assert_gt(box.last_xf.origin.distance_to(box.home.get_center()), 20.0, "la caja se movio")
	assert_lt(
		_boxes.get_rest_error(),
		0.01,
		"cada caja esta en su reposo anunciado (el giro viaja en f32)",
	)


func test_a_strong_push_in_the_middle_brings_the_tower_down() -> void:
	_build_match()
	var box: MechBoxes.Box = _boxes.get_box(TOWER_BOTTOM + 1)
	var point: Vector2 = box.home.get_center() + Vector2(-32.0, -10.0)
	_boxes.host_push_box(TOWER_BOTTOM + 1, Vector2(910.0, -230.0), point)
	await wait_physics_frames(480)
	assert_true(_boxes.are_all_resting(), "todo quieto otra vez")
	var top: MechBoxes.Box = _boxes.get_box(TOWER_BOTTOM + 3)
	assert_gt(top.last_xf.origin.y, top.home.get_center().y + 32.0, "la de arriba cayo")


func test_removing_a_support_drops_the_box_above() -> void:
	_build_match()
	var top: MechBoxes.Box = _boxes.get_box(11)
	_boxes.host_remove_box(10)
	assert_true(_boxes.get_box(10).gone)
	assert_eq(_boxes.gone_log, PackedStringArray(["10"]))
	await wait_physics_frames(240)
	assert_true(_boxes.is_box_resting(11))
	assert_almost_eq(top.last_xf.origin.y, -32.0, 1.0, "acaba en el suelo")
