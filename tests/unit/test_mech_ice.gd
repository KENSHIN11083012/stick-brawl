extends GutTest
## Hielo rompible (MechIce, sus datos MechFrost y PropAuthority): los datos, que le quita cada cosa
## (el jab nada, el golpe fuerte su dano, cada bala su dano, una explosion segun lo cerca), que a 0 se
## rompe y deja de ser solido, y con un arbol minimo como el de Main y el nivel 201, las reglas del
## host. Quien esta encima cae lo prueba el escenario mech_ice.

const TRAP_SLAB: int = 10
const TRAP_BLOCK: int = 11
const JAB: int = 1
const STRONG: int = 2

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


func test_default_frost_is_valid_and_bad_values_are_flagged() -> void:
	assert_eq(MechFrost.new().validate(), PackedStringArray())
	var bad: MechFrost = MechFrost.new()
	bad.toughness = 0
	bad.min_strike_damage = -1.0
	bad.blast_factor = 99.0
	assert_eq(bad.validate().size(), 3, str(bad.validate()))


func test_a_jab_does_nothing_and_strong_hits_and_bullets_take_their_damage() -> void:
	var ice: MechIce = MechIce.new()
	ice.setup(3, HazardAnchor.Kind.ICE, Rect2(0.0, -64.0, 64.0, 64.0), null)
	ice.configure(MechFrost.new())
	assert_eq(ice.get_strike_loss(0, ContentDB.get_attack(JAB)), 0, "jab")
	assert_eq(ice.get_strike_loss(0, ContentDB.get_attack(STRONG)), 13, "golpe fuerte")
	assert_eq(ice.get_bullet_loss(0, 6.0), 6, "bala de pistola")
	assert_eq(ice.get_blast_loss(0, 1.0, 16.0), 48, "cohete con el centro encima")
	assert_eq(ice.get_blast_loss(0, 0.1, 16.0), 5, "cohete en el borde")
	ice.free()


func test_the_test_level_has_two_whole_solid_ice_blocks() -> void:
	_build_match()
	for trap_id: int in [TRAP_SLAB, TRAP_BLOCK]:
		var ice: MechIce = _props.get_prop(trap_id) as MechIce
		assert_not_null(ice)
		assert_eq(ice.get_toughness(0), 26)
		assert_true(ice.is_solid())


func test_two_strong_hits_break_the_slab_exactly() -> void:
	_build_match()
	var slab: MechIce = _props.get_prop(TRAP_SLAB) as MechIce
	var strong: AttackData = ContentDB.get_attack(STRONG)
	_props.host_damage(slab, 0, slab.get_strike_loss(0, strong), 0)
	assert_eq(slab.get_toughness(0), 13)
	assert_false(slab.is_broken())
	_props.host_damage(slab, 0, slab.get_strike_loss(0, strong), 0)
	assert_eq(slab.get_toughness(0), 0)
	assert_true(slab.is_broken())
	await wait_physics_frames(2)
	assert_false(slab.is_solid(), "rota ya no es solida")
	assert_eq(_props.state_log.size(), 2)
	_props.host_damage(slab, 0, 13, 0)
	assert_eq(_props.state_log.size(), 2, "rota no cambia mas")


func test_five_pistol_bullets_break_the_block_and_four_do_not() -> void:
	_build_match()
	var block: MechIce = _props.get_prop(TRAP_BLOCK) as MechIce
	var line: PackedVector2Array = PackedVector2Array(
		[Vector2(2100.0, -40.0), Vector2(2300.0, -40.0)]
	)
	for shot: int in 4:
		_props.host_notice_bullet(line, 6.0, 0, true)
	assert_eq(block.get_toughness(0), 2)
	_props.host_notice_bullet(line, 6.0, 0, true)
	assert_true(block.is_broken())


func test_a_rocket_blast_on_top_breaks_a_block() -> void:
	_build_match()
	var block: MechIce = _props.get_prop(TRAP_BLOCK) as MechIce
	_props.host_notice_blast(Vector2(2332.0, -80.0), 170.0, 16.0, -1)
	assert_true(block.is_broken())
	var slab: MechIce = _props.get_prop(TRAP_SLAB) as MechIce
	assert_eq(slab.get_toughness(0), 26, "la losa queda lejos")
