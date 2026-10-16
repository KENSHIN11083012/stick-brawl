extends GutTest
## Barriles explosivos (MechBarrel, sus datos MechKeg y PropAuthority): los datos, los mensajes, las
## reglas (cualquier golpe, bala o explosion lo enciende; explota a la hora que dijo el host; las
## explosiones encienden en cadena a los cercanos) y, con un arbol minimo como el de Main y el nivel de
## prueba 201, la cadena de verdad con el reloj de red. El dano a los jugadores lo prueba el
## escenario mech_barrels.

const TRAP_A: int = 6
const TRAP_B: int = 7
const TRAP_C: int = 8
const TRAP_D: int = 9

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


func _barrel(trap_id: int) -> MechBarrel:
	return _props.get_prop(trap_id) as MechBarrel

# --- Datos ---


func test_default_keg_is_valid_and_bad_values_are_flagged() -> void:
	assert_eq(MechKeg.new().validate(), PackedStringArray())
	var bad: MechKeg = MechKeg.new()
	bad.fuse_ms = -1
	bad.blast_inner_radius = 500.0
	bad.edge_damage = 90.0
	bad.lift = 5.0
	assert_eq(bad.validate().size(), 4, str(bad.validate()))


func test_the_keg_blast_is_full_inside_and_falls_to_the_edge() -> void:
	var shape: Explosion.Shape = MechKeg.new().make_shape()
	assert_eq(Explosion.get_shape_damage_tenths(shape, 40.0), 250, "dentro del radio interior")
	assert_eq(Explosion.get_shape_damage_tenths(shape, 170.0), 80, "en el borde")
	assert_eq(Explosion.get_shape_damage_tenths(shape, 171.0), -1, "fuera")


func test_a_map_piece_of_barrel_reads_its_params() -> void:
	var def: LevelDef = LevelDef.new()
	def.pieces = [{ "kind": "barrel", "rect": Rect2(0.0, -64.0, 48.0, 64.0), "fuse_ms": 800 }]
	assert_eq(def.get_piece_kind(0), HazardAnchor.Kind.BARREL)
	var keg: MechKeg = def.make_piece_params(0) as MechKeg
	assert_eq(keg.fuse_ms, 800)

# --- Mensajes ---


func test_strike_and_state_round_trip() -> void:
	var strike: PropAuthority.Strike = PropAuthority.Strike.new()
	strike.player_id = 1
	strike.life_id = 4
	strike.trap_id = 9
	strike.part = 1
	strike.attack_id = 2
	strike.attack_seq = 77
	var back: PropAuthority.Strike = PropAuthority.decode_strike(
		PropAuthority.encode_strike(strike)
	)
	assert_true(back.valid)
	assert_eq(
		[back.player_id, back.life_id, back.trap_id, back.part, back.attack_id, back.attack_seq],
		[1, 4, 9, 1, 2, 77],
	)
	var state: PropAuthority.State = PropAuthority.State.new()
	state.trap_id = 7
	state.part = 0
	state.toughness = 0
	state.by = -1
	state.time_ms = 987654
	var data: PackedByteArray = PropAuthority.encode_state(state)
	assert_eq(data.size(), PropAuthority.STATE_BYTES)
	var seen: PropAuthority.State = PropAuthority.decode_state(data)
	assert_true(seen.valid)
	assert_eq(
		[seen.trap_id, seen.part, seen.toughness, seen.by, seen.time_ms],
		[7, 0, 0, -1, 987654],
	)


func test_malformed_messages_are_refused() -> void:
	assert_false(PropAuthority.decode_strike(PackedByteArray([0, 0, 0, 0, 0, 0, 0])).valid, "trampa 0")
	assert_false(PropAuthority.decode_state(PackedByteArray([1, 0, 0, 9, 0, 0, 0, 0])).valid, "jugador 9")
	assert_false(PropAuthority.decode_state(PackedByteArray([1, 0, 0])).valid, "tamano")

# --- Reglas, en el nivel de prueba ---


func test_the_test_level_has_four_intact_barrels() -> void:
	_build_match()
	for trap_id: int in [TRAP_A, TRAP_B, TRAP_C, TRAP_D]:
		var barrel: MechBarrel = _barrel(trap_id)
		assert_not_null(barrel, "trampa %d" % trap_id)
		assert_false(barrel.is_lit())
		assert_true(barrel.is_solid())
		assert_eq(barrel.describe_at(0), "intact")


func test_a_bullet_ending_on_a_barrel_lights_it_with_the_full_fuse() -> void:
	_build_match()
	var barrel: MechBarrel = _barrel(TRAP_B)
	var before: int = NetManager.now_ms()
	var line: PackedVector2Array = PackedVector2Array(
		[Vector2(900.0, -40.0), Vector2(1276.0, -40.0)]
	)
	_props.host_notice_bullet(line, 6.0, 0, true)
	assert_true(barrel.is_lit())
	assert_between(barrel.get_explode_ms() - before, 1200, 1220)
	assert_eq(barrel.last_by, 0, "a nombre de quien disparo")
	assert_eq(_props.state_log.size(), 1)
	_props.host_notice_bullet(line, 6.0, 0, false)
	assert_eq(_props.state_log.size(), 1, "una bala que acaba en un jugador no lo toca")


func test_a_bullet_in_the_air_does_not_light_anything() -> void:
	_build_match()
	var line: PackedVector2Array = PackedVector2Array(
		[Vector2(900.0, -300.0), Vector2(1300.0, -300.0)]
	)
	_props.host_notice_bullet(line, 6.0, 0, true)
	assert_eq(_props.state_log.size(), 0)


func test_a_lit_barrel_explodes_at_its_hour_and_lights_the_near_one() -> void:
	_build_match()
	var line: PackedVector2Array = PackedVector2Array(
		[Vector2(900.0, -40.0), Vector2(1276.0, -40.0)]
	)
	_props.host_notice_bullet(line, 6.0, -1, true)
	var b: MechBarrel = _barrel(TRAP_B)
	var c: MechBarrel = _barrel(TRAP_C)
	_props.step_barrels(b.get_explode_ms() - 1)
	assert_false(b.is_exploded(), "antes de su hora no explota")
	_props.step_barrels(b.get_explode_ms())
	assert_true(b.is_exploded(), "B exploto a su hora")
	await wait_physics_frames(2)
	assert_false(b.is_solid(), "ya no es solido")
	assert_true(c.is_lit(), "C se encendio con la explosion")
	assert_eq(
		c.get_explode_ms() - b.get_explode_ms(),
		c.keg.chain_fuse_ms,
		"en cadena: mecha corta desde la hora de la explosion",
	)
	_props.step_barrels(c.get_explode_ms())
	assert_true(c.is_exploded())
	assert_false(_barrel(TRAP_D).is_lit(), "D queda fuera del radio")
	assert_eq(_props.explosion_log.size(), 2)


func test_a_second_blast_only_brings_the_explosion_forward() -> void:
	_build_match()
	var a: MechBarrel = _barrel(TRAP_A)
	_props.host_damage(a, 0, 1, 1)
	var first: int = a.get_explode_ms()
	_props.host_damage(a, 0, 1, 0)
	assert_eq(a.get_explode_ms(), first, "otro golpe no lo retrasa")
	_props.host_notice_blast(a.zone.get_center() + Vector2(100.0, 0.0), 170.0, 16.0, 0)
	assert_lt(a.get_explode_ms(), first, "una explosion cerca lo adelanta")
	assert_eq(a.last_by, 1, "sigue siendo de quien lo encendio")
