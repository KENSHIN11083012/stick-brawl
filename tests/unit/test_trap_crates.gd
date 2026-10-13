extends GutTest
## Las cajas rompibles del nivel 1: solidas, sin dano, y con un aguante que decide y anuncia el host
## (TrapCrate y CrateAuthority). Partida local con un arbol minimo como el de Main (ver
## test_trap_spikes.gd, que prueba el marco). El jugador 0 esta junto a la caja de la derecha del
## suelo (la trampa 3: de x 536 a 600 y de y -64 a 0); el 1, lejos; el 2 es de otro peer.

const HOST: int = 1
const REMOTE: int = 77
const P0: int = 0
const P1: int = 1
const P_REMOTE: int = 2
const CRATE_TOP: int = 1
const CRATE_LEFT: int = 2
const CRATE_RIGHT: int = 3
const NEAR: Vector2 = Vector2(490.0, -56.0)
const FAR: Vector2 = Vector2(-300.0, -56.0)

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _traps: TrapAuthority = null
var _crates: CrateAuthority = null
var _level: Level = null
var _changes: Array[String] = []
var _reasons: Array[int] = []
var _hits: Array[Protocol.HitEvent] = []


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
	_level = LevelLoader.LEVELS[LevelLoader.LEVEL_01].instantiate() as Level
	_level.name = "Level"
	world.add_child(_level)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	_traps = TrapAuthority.create(_spawner, null)
	_root.add_child(_traps)
	add_child_autofree(_root)
	_crates = _traps.get_crates()
	_traps.load_traps(_level)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	PlayerRegistry.host_add_player(REMOTE, 0, 2)
	_spawner.host_spawn_player(P0, NEAR)
	_spawner.host_spawn_player(P1, FAR)
	_spawner.host_spawn_player(P_REMOTE, NEAR)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, LevelLoader.LEVEL_01)
	_changes.clear()
	_reasons.clear()
	_hits.clear()
	_crates.crate_changed.connect(_on_changed)
	_crates.strike_discarded.connect(_on_discarded)
	_combat.hit_confirmed.connect(_on_hit)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _on_changed(trap_id: int, toughness: int, player_id: int) -> void:
	_changes.append("%d:%d:%d" % [trap_id, toughness, player_id])


func _on_discarded(reason: int) -> void:
	_reasons.append(reason)


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _strike(
	player_id: int,
	seq: int,
	trap_id: int = CRATE_RIGHT,
	attack_id: int = ContentDB.ATTACK_JAB,
) -> CrateAuthority.Strike:
	var strike: CrateAuthority.Strike = CrateAuthority.Strike.new()
	strike.valid = true
	strike.player_id = player_id
	strike.life_id = _spawner.get_life_id(player_id)
	strike.trap_id = trap_id
	strike.attack_id = attack_id
	strike.attack_seq = seq
	return strike


func _send(sender: int, strike: CrateAuthority.Strike) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.TRAP_STRIKE,
		CrateAuthority.encode_strike(strike),
	)


## Como si el ultimo aviso aceptado de ese jugador hubiera llegado hace `ms` mas.
func _age(player_id: int, ms: int = 1000) -> void:
	_crates._last[player_id].time_ms -= ms


func _crate(trap_id: int) -> TrapCrate:
	return _crates.get_crate(trap_id)

# --- La caja ---


func test_level_one_has_three_solid_crates_that_do_not_hurt() -> void:
	assert_eq(_traps.get_traps().size(), 3)
	assert_eq(_crates.get_crates().size(), 3)
	for trap: Trap in _traps.get_traps():
		var crate: TrapCrate = trap as TrapCrate
		assert_not_null(crate, "la trampa %d es una caja" % trap.trap_id)
		assert_eq(crate.kind, HazardAnchor.Kind.CRATES)
		assert_false(crate.hurts(), "una caja no hace dano")
		assert_null(crate.attack)
		assert_eq(crate.toughness, TrapCrate.MAX_TOUGHNESS)
		assert_false(crate.is_broken())
		assert_true(crate.is_solid())
		assert_eq(crate.zone.size, Vector2(64.0, 64.0))
		var body: StaticBody2D = crate.get_node("Body") as StaticBody2D
		assert_eq(body.collision_layer, Layers.WORLD_SOLID)
		assert_eq(body.collision_mask, 0, "lo estatico lleva mascara 0")
		assert_eq(body.global_position, crate.zone.get_center())
		assert_true(body.is_in_group(Level.GROUP_NOT_GEOMETRY))
	assert_eq(_crate(CRATE_RIGHT).zone, Rect2(536.0, -64.0, 64.0, 64.0))
	assert_eq(_crate(CRATE_TOP).zone, Rect2(-32.0, -384.0, 64.0, 64.0))
	assert_eq(_crates.describe(), "1:20 2:20 3:20")
	assert_false(TrapAuthority.ATTACKS.has(HazardAnchor.Kind.CRATES))


func test_crates_are_not_level_geometry() -> void:
	assert_eq(_level.get_pieces().size(), 4, "el suelo y las tres plataformas, sin las cajas")
	var problems: PackedStringArray = _level.validate()
	assert_eq(problems.size(), 0, "; ".join(problems))
	assert_eq(_level.get_bounds(), Rect2(-640.0, -320.0, 1280.0, 384.0))


func test_a_standing_punch_next_to_a_crate_touches_it() -> void:
	var crate: TrapCrate = _crate(CRATE_RIGHT)
	# El hitbox de un jab de pie: 60 px de largo y 14 de radio, a la altura del pecho (y = -77).
	assert_true(crate.touches_capsule(Vector2(520.0, -77.0), Vector2.RIGHT, 60.0, 14.0))
	assert_false(crate.touches_capsule(Vector2(450.0, -77.0), Vector2.RIGHT, 60.0, 14.0), "lejos")
	assert_false(crate.touches_capsule(Vector2(460.0, -77.0), Vector2.LEFT, 60.0, 14.0))
	assert_false(
		crate.touches_capsule(Vector2(520.0, -160.0), Vector2.RIGHT, 60.0, 14.0),
		"por encima",
	)
	crate.set_toughness(0)
	assert_false(crate.touches_capsule(Vector2(520.0, -77.0), Vector2.RIGHT, 60.0, 14.0), "rota")


func test_toughness_is_clamped_and_reports_changes() -> void:
	var crate: TrapCrate = _crate(CRATE_LEFT)
	assert_eq(crate.get_toughness_after(5.0), 15)
	assert_eq(crate.get_toughness_after(13.0), 7)
	assert_eq(crate.get_toughness_after(0.2), 19, "cualquier golpe quita al menos 1")
	assert_eq(crate.get_toughness_after(99.0), 0)
	assert_false(crate.set_toughness(TrapCrate.MAX_TOUGHNESS), "sin cambio")
	assert_true(crate.set_toughness(7))
	assert_eq(crate.describe_at(0), "7")
	assert_true(crate.set_toughness(-4))
	assert_eq(crate.toughness, 0)
	assert_true(crate.is_broken())

# --- Los mensajes ---


func test_strike_and_state_round_trip() -> void:
	var strike: CrateAuthority.Strike = _strike(
		P1,
		65535,
		CRATE_LEFT,
		ContentDB.ATTACK_STRONG_PUNCH,
	)
	var data: PackedByteArray = CrateAuthority.encode_strike(strike)
	assert_eq(data.size(), 6)
	assert_eq(data.size(), CrateAuthority.STRIKE_BYTES)
	var back: CrateAuthority.Strike = CrateAuthority.decode_strike(data)
	assert_true(back.valid)
	assert_eq(back.player_id, P1)
	assert_eq(back.life_id, strike.life_id)
	assert_eq(back.trap_id, CRATE_LEFT)
	assert_eq(back.attack_id, ContentDB.ATTACK_STRONG_PUNCH)
	assert_eq(back.attack_seq, 65535)
	var state_data: PackedByteArray = CrateAuthority.encode_state(CRATE_TOP, 7, P_REMOTE)
	assert_eq(state_data.size(), 3)
	assert_eq(state_data.size(), CrateAuthority.STATE_BYTES)
	var state: CrateAuthority.State = CrateAuthority.decode_state(state_data)
	assert_true(state.valid)
	assert_eq(state.trap_id, CRATE_TOP)
	assert_eq(state.toughness, 7)
	assert_eq(state.player_id, P_REMOTE)
	assert_eq(CrateAuthority.decode_state(CrateAuthority.encode_state(2, 0, -1)).player_id, -1)


func test_malformed_messages_are_not_valid() -> void:
	var good: PackedByteArray = CrateAuthority.encode_strike(_strike(P0, 1))
	assert_false(CrateAuthority.decode_strike(PackedByteArray()).valid)
	assert_false(CrateAuthority.decode_strike(good.slice(0, 5)).valid)
	var bad_player: PackedByteArray = good.duplicate()
	bad_player[0] = 4
	assert_false(CrateAuthority.decode_strike(bad_player).valid)
	assert_false(CrateAuthority.decode_strike(CrateAuthority.encode_strike(_strike(P0, 1, 0))).valid)
	assert_false(CrateAuthority.decode_strike(CrateAuthority.encode_strike(_strike(P0, 0))).valid)
	assert_false(CrateAuthority.decode_state(PackedByteArray([1, 5])).valid)
	assert_false(CrateAuthority.decode_state(PackedByteArray([0, 5, 0])).valid, "trampa 0")
	assert_false(CrateAuthority.decode_state(PackedByteArray([1, 21, 0])).valid, "aguante imposible")
	assert_false(CrateAuthority.decode_state(PackedByteArray([1, 5, 9])).valid, "jugador imposible")
	_send(HOST, _strike(P0, 0))
	assert_eq(_crates.describe_discards(), "MALFORMED:1")

# --- El host decide el estado ---


func test_four_jabs_break_a_crate_and_everyone_gets_the_absolute_state() -> void:
	for seq: int in range(1, 5):
		if seq > 1:
			_age(P0)
		_send(HOST, _strike(P0, seq))
	assert_eq(_crates.strikes_accepted, 4)
	assert_eq(_changes, ["3:15:0", "3:10:0", "3:5:0", "3:0:0"])
	assert_eq(_crates.state_log, PackedStringArray(["3:15:0", "3:10:0", "3:5:0", "3:0:0"]))
	var crate: TrapCrate = _crate(CRATE_RIGHT)
	assert_true(crate.is_broken())
	assert_eq(_crates.describe(), "1:20 2:20 3:0")
	await wait_physics_frames(2)
	assert_false(crate.is_solid(), "rota deja de ser solida")
	assert_true(_crate(CRATE_LEFT).is_solid())
	# Nadie recibe dano por nada de esto.
	assert_eq(_hits.size(), 0)
	assert_eq(MatchState.get_percent_tenths(P0), 0)
	_age(P0)
	_send(HOST, _strike(P0, 5))
	assert_eq(_crates.describe_discards(), "BROKEN:1")


func test_a_strong_punch_takes_thirteen_and_two_break_it() -> void:
	_send(HOST, _strike(P0, 1, CRATE_RIGHT, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_crate(CRATE_RIGHT).toughness, 7)
	_age(P0)
	_send(REMOTE, _strike(P_REMOTE, 1))
	assert_eq(_crate(CRATE_RIGHT).toughness, 2, "el jab de otro jugador tambien cuenta")
	_send(HOST, _strike(P0, 2, CRATE_RIGHT, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_changes, ["3:7:0", "3:2:2", "3:0:0"])
	assert_true(_crate(CRATE_RIGHT).is_broken())


func test_strikes_that_are_not_valid_are_discarded_by_reason() -> void:
	_send(REMOTE, _strike(P0, 1))
	var stale: CrateAuthority.Strike = _strike(P0, 1)
	stale.life_id = (stale.life_id + 1) % 256
	_send(HOST, stale)
	_send(HOST, _strike(P0, 1, CRATE_RIGHT, 77))
	_send(HOST, _strike(P0, 1, 9))
	_send(HOST, _strike(P0, 1, CRATE_TOP))
	_send(HOST, _strike(P1, 1))
	assert_eq(
		_crates.describe_discards(),
		"NOT_OWNER:1 LIFE:1 UNKNOWN_ATTACK:1 UNKNOWN_TRAP:1 DISTANCE:2",
	)
	assert_eq(_crates.strikes_accepted, 0)
	assert_eq(_crates.describe(), "1:20 2:20 3:20")
	assert_eq(_changes.size(), 0)


func test_the_same_attack_counts_once_and_the_next_waits_for_the_cooldown() -> void:
	_send(HOST, _strike(P0, 7))
	_send(HOST, _strike(P0, 7))
	_send(HOST, _strike(P0, 6))
	assert_eq(_crates.describe_discards(), "DUPLICATE:2")
	_send(HOST, _strike(P0, 8))
	assert_eq(
		_crates.describe_discards(),
		"DUPLICATE:2 COOLDOWN:1",
		"el jab tiene 0.3 s de cooldown",
	)
	_age(P0, 150)
	_send(HOST, _strike(P0, 8))
	assert_eq(_crates.get_discard_count(CrateAuthority.Discard.COOLDOWN), 2, "a los 150 ms, aun no")
	_age(P0, 60)
	_send(HOST, _strike(P0, 8))
	assert_eq(_crates.strikes_accepted, 2, "a los 210 ms entra (300 menos 100 de tolerancia)")
	assert_eq(_crate(CRATE_RIGHT).toughness, 10)
	# El numero de ataque da la vuelta de 65535 a 1.
	_crates._last[P0].attack_seq = 65535
	_age(P0)
	_send(HOST, _strike(P0, 1))
	assert_eq(_crates.strikes_accepted, 3)


func test_outside_playing_crates_do_not_break() -> void:
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, LevelLoader.LEVEL_01)
	_send(HOST, _strike(P0, 1))
	assert_eq(_crates.describe_discards(), "PHASE:1")
	assert_eq(_crate(CRATE_RIGHT).toughness, TrapCrate.MAX_TOUGHNESS)


func test_a_crate_is_not_a_trap_that_can_hurt() -> void:
	# Ni quien esta pegado a ella avisa de nada, ni vale un aviso de "trampa" que hable de una caja.
	_traps._watch_own_players(NetManager.now_ms())
	assert_eq(_traps.touches_sent, 0)
	var touch: TrapAuthority.Touch = TrapAuthority.Touch.new()
	touch.valid = true
	touch.player_id = P0
	touch.life_id = _spawner.get_life_id(P0)
	touch.trap_id = CRATE_RIGHT
	touch.time_ms = NetManager.now_ms()
	touch.source = NEAR
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.TRAP_HIT,
		TrapAuthority.encode_touch(touch),
	)
	assert_eq(_traps.describe_discards(), "UNKNOWN_TRAP:1")
	assert_eq(_hits.size(), 0)

# --- Quien pega detecta y avisa ---


func test_owner_reports_one_crate_once_per_attack() -> void:
	var stickman: Stickman = _spawner.get_stickman(P0)
	var hitbox: Hitbox = stickman.get_hitbox()
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	_crates.watch_own_attacks()
	assert_eq(_crates.strikes_sent, 0, "sin atacar no avisa")
	hitbox.arm(jab, 3)
	hitbox.place(Vector2(490.0, -77.0), 1)
	hitbox.set_active(true)
	_crates.watch_own_attacks()
	_crates.watch_own_attacks()
	assert_eq(_crates.strikes_sent, 1, "una vez por ataque, aunque siga dentro")
	assert_eq(_changes, ["3:15:0"])
	hitbox.arm(jab, 4)
	hitbox.place(Vector2(490.0, -77.0), -1)
	_crates.watch_own_attacks()
	assert_eq(_crates.strikes_sent, 1, "pegando hacia el otro lado no la toca")
	hitbox.set_active(false)


func test_loading_the_level_again_brings_the_crates_back() -> void:
	_send(HOST, _strike(P0, 1, CRATE_RIGHT, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_crates.describe(), "1:20 2:20 3:7")
	var next_level: Level = LevelLoader.LEVELS[LevelLoader.LEVEL_01].instantiate() as Level
	add_child_autofree(next_level)
	_traps.load_traps(next_level)
	MatchState.host_announce(MatchState.Phase.LOADING, 2, LevelLoader.LEVEL_01)
	assert_eq(_crates.describe(), "1:20 2:20 3:20")
	assert_eq(_crates._last.size(), 0)
	assert_eq(_crates._marks.size(), 0)
