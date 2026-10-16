extends GutTest
## Cadenas (MechChain, MechHang, sus datos MechLink y PropAuthority): los datos, que las balas que las
## cruzan les quitan aguante (y las que pasan lejos no), que la plataforma cae solo con todas rotas y
## se posa en el suelo que tiene debajo, el vaiven y, con un arbol minimo como el de Main y el nivel
## 201, las reglas del host. Quien esta encima cae con ella lo prueba el escenario mech_chains.

const TRAP_HANG: int = 12
const TRAP_CHAIN: int = 13

var _traps: TrapAuthority = null
var _props: PropAuthority = null


func _build_match() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	var root: Node = Node.new()
	root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	root.add_child(world)
	var players: Node2D = Node2D.new()
	players.name = "Players"
	world.add_child(players)
	var level: Level = LevelLoader.get_scene(LevelLoader.LEVEL_MECH2).instantiate() as Level
	level.name = "Level"
	world.add_child(level)
	var spawner: SpawnManager = SpawnManager.new()
	spawner.name = "SpawnManager"
	root.add_child(spawner)
	var combat: CombatAuthority = CombatAuthority.new()
	combat.name = "CombatAuthority"
	root.add_child(combat)
	_traps = TrapAuthority.create(spawner, null)
	root.add_child(_traps)
	add_child_autofree(root)
	_traps.load_traps(level)
	_props = _traps.get_props()


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)


func _hang() -> MechHang:
	return _props.get_prop(TRAP_HANG) as MechHang


func test_default_link_is_valid_and_bad_values_are_flagged() -> void:
	assert_eq(MechLink.new().validate(), PackedStringArray())
	var bad: MechLink = MechLink.new()
	bad.chains = 3
	bad.toughness = 0
	bad.sway_px = 100.0
	assert_eq(bad.validate().size(), 3, str(bad.validate()))


func test_the_test_level_has_a_hanging_platform_with_two_chains() -> void:
	_build_match()
	var hang: MechHang = _hang()
	assert_not_null(hang)
	assert_eq(hang.get_part_count(), 2)
	assert_eq(hang.get_chain_top(0), Vector2(2586.0, -520.0))
	assert_eq(hang.get_chain_top(1), Vector2(2754.0, -520.0))
	assert_almost_eq(hang.landing_drop, 212.0, 0.01, "se posa en el suelo")
	assert_false(hang.is_falling())
	assert_not_null(_props.get_prop(TRAP_CHAIN) as MechChain)


func test_a_bullet_crossing_a_chain_cuts_into_it_and_one_passing_by_does_not() -> void:
	_build_match()
	var hang: MechHang = _hang()
	var across: PackedVector2Array = PackedVector2Array(
		[Vector2(2300.0, -80.0), Vector2(2600.0, -440.0)]
	)
	_props.host_notice_bullet(across, 6.0, 0, false)
	assert_eq(hang.get_toughness(0), 6, "la cruza: le quita su dano")
	assert_eq(hang.get_toughness(1), 12)
	var below: PackedVector2Array = PackedVector2Array(
		[Vector2(2300.0, -80.0), Vector2(3000.0, -80.0)]
	)
	_props.host_notice_bullet(below, 6.0, 0, true)
	assert_eq(hang.get_toughness(0), 6, "por debajo no toca ninguna")


func test_the_platform_falls_only_with_every_chain_broken_and_lands() -> void:
	_build_match()
	var hang: MechHang = _hang()
	_props.host_damage(hang, 0, 12, 0)
	assert_true(hang.is_part_broken(0))
	assert_false(hang.is_falling(), "con una cadena sigue colgada")
	_props.host_damage(hang, 1, 12, 0)
	assert_true(hang.is_falling())
	var start: float = float(hang.last_change_ms - MatchState.start_time_ms)
	assert_almost_eq(hang.offset_at(start + 200.0).y, 0.5 * 980.0 * 0.04, 0.01, "caida libre")
	assert_almost_eq(
		hang.offset_at(start + 5000.0).y,
		hang.landing_drop,
		0.01,
		"posada en el suelo",
	)
	# El cuerpo sigue la funcion con el reloj de la ronda (de pared: aqui no se espera a que llegue).
	await wait_physics_frames(10)
	assert_lt(hang.get_show_error(), 0.01, "el cuerpo esta donde dice la funcion")


func test_someone_landing_makes_it_sway_and_stop() -> void:
	_build_match()
	var hang: MechHang = _hang()
	var state: PropAuthority.State = PropAuthority.State.new()
	state.trap_id = TRAP_HANG
	state.part = MechHang.SWAY_PART
	state.by = 1
	state.time_ms = NetManager.now_ms()
	NetManager.broadcast_event(Protocol.Event.PROP_STATE, PropAuthority.encode_state(state))
	var start: float = float(state.time_ms - MatchState.start_time_ms)
	var widest: float = 0.0
	for step_ms: int in range(0, 1200, 25):
		widest = maxf(widest, absf(hang.offset_at(start + step_ms).x))
	assert_gt(widest, 3.0, "se balancea")
	assert_lte(widest, hang.link.sway_px, "poco")
	assert_eq(hang.offset_at(start + hang.link.sway_ms + 1.0), Vector2.ZERO, "y se para")


func test_two_bullets_break_the_loose_chain() -> void:
	_build_match()
	var chain: MechChain = _props.get_prop(TRAP_CHAIN) as MechChain
	var line: PackedVector2Array = PackedVector2Array(
		[Vector2(2300.0, -80.0), Vector2(3100.0, -480.0)]
	)
	_props.host_notice_bullet(line, 6.0, 0, false)
	assert_eq(chain.get_toughness(0), 6)
	_props.host_notice_bullet(line, 6.0, 0, false)
	assert_true(chain.is_part_broken(0))
