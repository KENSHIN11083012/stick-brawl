extends GutTest
## Recoger, lanzar y soltar armas en partida local (este proceso es su propio host), con un arbol
## minimo como el de Main. Tres jugadores: el 0 y el 1 son de este proceso (stickmen simulados) y el
## 2 es de otro peer (un titere). Las peticiones de "otro peer" se inyectan por la senal de
## NetManager. No se dejan pasar ticks de fisica: el paso de cada nodo se llama a mano; lo que
## depende de la fisica (el sensor que recoge, el arma lanzada que toca a alguien) lo prueba el
## escenario weapon_pickup.

const HOST: int = 1
const REMOTE: int = 77
const HOLDER: int = 0
const OTHER: int = 1
const REMOTE_PLAYER: int = 2
const PISTOL: int = 1
const THROW_TENTHS: int = 90

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _hits: Array[Protocol.HitEvent] = []
var _commits: Array[Protocol.HitCommit] = []
var _discarded: Array[int] = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_root = Node.new()
	_root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	_root.add_child(world)
	for slot: String in ["LevelSlot", "Players", "Entities"]:
		var node: Node2D = Node2D.new()
		node.name = slot
		world.add_child(node)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	var loader: LevelLoader = LevelLoader.new()
	loader.name = "LevelLoader"
	_root.add_child(loader)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	var relay: RagdollRelay = RagdollRelay.new()
	relay.name = "RagdollRelay"
	_root.add_child(relay)
	_weapons = WeaponAuthority.new()
	_weapons.name = "WeaponAuthority"
	_root.add_child(_weapons)
	add_child_autofree(_root)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	PlayerRegistry.host_add_player(REMOTE, 0, 2)
	_spawner.host_spawn_player(HOLDER, Vector2(0.0, -56.0))
	_spawner.host_spawn_player(OTHER, Vector2(40.0, -56.0))
	_spawner.host_spawn_player(REMOTE_PLAYER, Vector2(80.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_weapons.auto_pickup_enabled = false
	_hits.clear()
	_commits.clear()
	_discarded.clear()
	_combat.hit_confirmed.connect(_on_hit)
	_combat.hit_committed.connect(_on_commit)
	_weapons.request_discarded.connect(_on_discarded)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()

# --- Mensajes ---


func test_message_numbers_are_explicit_and_from_80() -> void:
	assert_eq(Protocol.Request.WEAPON_PICKUP, 80)
	assert_eq(Protocol.Request.WEAPON_THROW, 81)
	assert_eq(Protocol.Event.WEAPON_PICKED, 83)
	assert_eq(Protocol.Event.WEAPON_DROPPED, 84)
	assert_eq(Protocol.Event.WEAPON_SAFE, 85)
	assert_eq(WeaponAuthority.DISCARD_NAMES.size(), WeaponAuthority.Discard.size())


func test_picked_and_safe_round_trip() -> void:
	var picked: WeaponMessages.Picked = WeaponMessages.Picked.new()
	picked.weapon_id = 300
	picked.player_id = 3
	picked.life_id = 250
	picked.ammo = 15
	var data: PackedByteArray = WeaponMessages.encode_picked(picked)
	assert_eq(data.size(), WeaponMessages.PICKED_BYTES)
	var decoded: WeaponMessages.Picked = WeaponMessages.decode_picked(data)
	assert_true(decoded.valid)
	assert_eq(
		[decoded.weapon_id, decoded.player_id, decoded.life_id, decoded.ammo],
		[300, 3, 250, 15],
	)
	data[2] = 4
	assert_false(WeaponMessages.decode_picked(data).valid, "jugador imposible")
	assert_false(WeaponMessages.decode_picked(data.slice(1)).valid)
	var safe: WeaponMessages.Gone = WeaponMessages.decode_safe(
		WeaponMessages.encode_safe(9, WeaponMessages.SafeReason.LANDED),
	)
	assert_true(safe.valid)
	assert_eq(safe.weapon_id, 9)
	assert_eq(safe.reason, WeaponMessages.SafeReason.LANDED)
	assert_eq(WeaponMessages.encode_safe(9, 1).size(), WeaponMessages.SAFE_BYTES)


func test_dropped_round_trip_is_exact() -> void:
	var dropped: WeaponMessages.Dropped = WeaponMessages.Dropped.new()
	dropped.weapon_id = 7
	dropped.player_id = 2
	dropped.thrown = true
	dropped.ammo = 3
	dropped.position = Vector2(-120.5, -80.25)
	dropped.rotation = 0.75
	dropped.velocity = Vector2(636.5, -636.5)
	dropped.spin = -10.0
	dropped.time_ms = 987654
	var data: PackedByteArray = WeaponMessages.encode_dropped(dropped)
	assert_eq(data.size(), WeaponMessages.DROPPED_BYTES)
	assert_eq(data.size(), 34)
	var decoded: WeaponMessages.Dropped = WeaponMessages.decode_dropped(data)
	assert_true(decoded.valid)
	assert_eq(decoded.weapon_id, 7)
	assert_eq(decoded.player_id, 2)
	assert_true(decoded.thrown)
	assert_eq(decoded.ammo, 3)
	assert_eq(decoded.position, Vector2(-120.5, -80.25))
	assert_eq(decoded.rotation, 0.75)
	assert_eq(decoded.velocity, Vector2(636.5, -636.5))
	assert_eq(decoded.spin, -10.0)
	assert_eq(decoded.time_ms, 987654)
	dropped.player_id = -1
	dropped.thrown = false
	decoded = WeaponMessages.decode_dropped(WeaponMessages.encode_dropped(dropped))
	assert_eq(decoded.player_id, -1, "nadie")
	assert_false(decoded.thrown)
	dropped.velocity = Vector2(INF, 0.0)
	assert_false(WeaponMessages.decode_dropped(WeaponMessages.encode_dropped(dropped)).valid)
	assert_false(WeaponMessages.decode_dropped(data.slice(0, 33)).valid)


func test_holder_requests_round_trip() -> void:
	var pickup: WeaponMessages.HolderRequest = WeaponMessages.decode_pickup_request(
		WeaponMessages.encode_pickup_request(3, 9, 513),
	)
	assert_true(pickup.valid)
	assert_eq([pickup.player_id, pickup.life_id, pickup.weapon_id], [3, 9, 513])
	assert_eq(WeaponMessages.encode_pickup_request(0, 0, 1).size(), 4)
	assert_false(WeaponMessages.decode_pickup_request(PackedByteArray([1, 2, 3])).valid)
	assert_false(
		WeaponMessages.decode_pickup_request(WeaponMessages.encode_pickup_request(4, 0, 1)).valid,
		"jugador imposible",
	)
	assert_false(
		WeaponMessages.decode_pickup_request(WeaponMessages.encode_pickup_request(0, 0, 0)).valid,
		"arma 0",
	)
	var thrown: WeaponMessages.HolderRequest = WeaponMessages.decode_throw_request(
		WeaponMessages.encode_throw_request(1, 2, 44, Vector2(-0.5, 0.25)),
	)
	assert_true(thrown.valid)
	assert_eq([thrown.player_id, thrown.life_id, thrown.weapon_id], [1, 2, 44])
	assert_eq(thrown.direction, Vector2(-0.5, 0.25))
	assert_eq(WeaponMessages.encode_throw_request(0, 0, 1, Vector2.RIGHT).size(), 12)
	assert_false(WeaponMessages.decode_throw_request(PackedByteArray([1, 2, 3, 4])).valid)


func test_hit_event_carries_its_source_without_changing_size() -> void:
	var hit: Protocol.HitEvent = Protocol.HitEvent.new()
	hit.hit_id = 5
	hit.attacker_id = 1
	hit.victim_id = 2
	hit.flinch = true
	hit.facing = -1
	for source: int in Protocol.HitSource.values():
		hit.source = source
		var data: PackedByteArray = Protocol.encode_hit_event(hit)
		assert_eq(data.size(), Protocol.HIT_EVENT_BYTES, "sigue midiendo 29 B")
		var decoded: Protocol.HitEvent = Protocol.decode_hit_event(data)
		assert_true(decoded.valid)
		assert_eq(decoded.source, source)
		assert_true(decoded.flinch, "las otras marcas no cambian")
		assert_eq(decoded.facing, -1)
	assert_eq(Protocol.HitEvent.new().source, Protocol.HitSource.ATTACK, "por defecto, un ataque")
	assert_eq(Protocol.HitSource.ATTACK, 0, "un golpe de antes de las armas se lee como ataque")
	assert_lte(Protocol.HitSource.size(), Protocol.HIT_FLAG_SOURCE_MASK + 1, "cabe en sus 3 bits")
	# Un origen que esta version no conoce: el golpe no vale.
	hit.source = 7
	assert_false(Protocol.decode_hit_event(Protocol.encode_hit_event(hit)).valid)

# --- Recoger ---


func test_pickup_gives_the_weapon_to_the_player_and_shows_it_in_hand() -> void:
	var weapon_id: int = _spawn_loose(Vector2(10.0, -30.0))
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.LOOSE)
	assert_not_null(_weapons.get_loose_node(weapon_id))
	_pickup(HOST, HOLDER, weapon_id)
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.HELD)
	assert_eq(_weapons.get_holder(weapon_id), HOLDER)
	assert_eq(_weapons.get_held_weapon_id(HOLDER), weapon_id)
	assert_null(_weapons.get_loose_node(weapon_id), "ya no esta en el suelo")
	assert_eq(_entities().get_child_count(), 0)
	assert_eq(_weapons.get_loose_count(), 0, "en la mano no cuenta como suelta")
	var stickman: Stickman = _spawner.get_stickman(HOLDER)
	assert_true(stickman.is_armed())
	assert_same(stickman.get_held_weapon(), ContentDB.get_weapon(PISTOL))
	var held: HeldWeapon = _weapons.get_held_view(HOLDER)
	assert_not_null(held)
	assert_same(held.get_parent(), stickman)
	assert_almost_eq(held.get_grip_position().distance_to(stickman.get_fist_position()), 0.0, 0.01)
	assert_eq(_weapons.describe(), "%d:1:HELD:15:P0" % weapon_id)
	assert_eq(_discarded.size(), 0)


func test_a_puppet_also_shows_the_weapon_in_its_hand() -> void:
	var weapon_id: int = _spawn_loose(Vector2(80.0, -30.0))
	_pickup(REMOTE, REMOTE_PLAYER, weapon_id)
	assert_eq(_weapons.get_holder(weapon_id), REMOTE_PLAYER)
	var shown: StickmanPuppet = _spawner.get_player_node(REMOTE_PLAYER) as StickmanPuppet
	var held: HeldWeapon = _weapons.get_held_view(REMOTE_PLAYER)
	assert_not_null(held)
	assert_same(held.get_parent(), shown)
	var hand: Vector2 = HeldWeapon.get_hand(shown.get_pose(), SpawnManager.CONFIG)
	assert_almost_eq(held.get_grip_position().distance_to(hand), 0.0, 0.01)
	assert_almost_eq(_weapons.get_hand_position(REMOTE_PLAYER).distance_to(hand), 0.0, 0.01)


func test_two_requests_for_the_same_weapon_give_it_to_the_first() -> void:
	var weapon_id: int = _spawn_loose(Vector2(20.0, -30.0))
	_pickup(HOST, OTHER, weapon_id)
	_pickup(HOST, HOLDER, weapon_id)
	assert_eq(_weapons.get_holder(weapon_id), OTHER, "gana la primera peticion")
	assert_eq(_weapons.get_held_weapon_id(HOLDER), WeaponMessages.NO_WEAPON)
	assert_false(_spawner.get_stickman(HOLDER).is_armed())
	assert_eq(_discarded, [WeaponAuthority.Discard.NOT_LOOSE])
	assert_eq(_weapons.describe_discards(), "NOT_LOOSE:1")


func test_pickup_requests_that_do_not_hold_are_discarded_and_counted() -> void:
	var near: int = _spawn_loose(Vector2(10.0, -30.0))
	var far: int = _spawn_loose(Vector2(500.0, -30.0))
	var life: int = _spawner.get_life_id(HOLDER)
	_send_pickup(HOST, HOLDER, life, far)
	assert_eq(_discarded, [WeaponAuthority.Discard.DISTANCE], "a mas de 150 px")
	_send_pickup(HOST, HOLDER, life + 1, near)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.PLAYER_LIFE)
	_send_pickup(REMOTE, HOLDER, life, near)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.NOT_OWNER)
	_send_pickup(HOST, HOLDER, life, 999)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.NOT_LOOSE, "arma que no existe")
	NetManager.request_received.emit(HOST, Protocol.Request.WEAPON_PICKUP, PackedByteArray([1]))
	assert_eq(_discarded[-1], WeaponAuthority.Discard.MALFORMED)
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, MatchState.NO_LEVEL)
	_send_pickup(HOST, HOLDER, life, near)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.PHASE)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	assert_eq(_weapons.get_held_weapon_id(HOLDER), WeaponMessages.NO_WEAPON, "nada cambio")
	_pickup(HOST, HOLDER, near)
	_send_pickup(HOST, HOLDER, life, far)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.ALREADY_ARMED)
	_send_pickup(HOST, OTHER, _spawner.get_life_id(OTHER), near)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.NOT_LOOSE, "la lleva otro")
	assert_eq(_discarded.size(), 8)
	assert_eq(_weapons.get_holder(near), HOLDER)


func test_a_weapon_not_yet_appeared_cannot_be_picked() -> void:
	var weapon_id: int = _weapons.host_spawn_weapon(PISTOL, Vector2(10.0, -30.0))
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.PENDING)
	_send_pickup(HOST, HOLDER, _spawner.get_life_id(HOLDER), weapon_id)
	assert_eq(_discarded, [WeaponAuthority.Discard.NOT_LOOSE])
	assert_false(_weapons.can_be_picked(weapon_id))

# --- Lanzar ---


func test_throw_puts_the_weapon_back_in_the_world_flying_where_it_is_aimed() -> void:
	var weapon_id: int = _spawn_loose(Vector2(10.0, -30.0))
	_pickup(HOST, HOLDER, weapon_id)
	var hand: Vector2 = _weapons.get_hand_position(HOLDER)
	var direction: Vector2 = Vector2(1.0, -1.0).normalized()
	_send_throw(HOST, HOLDER, weapon_id, direction * 3.0)
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.LOOSE)
	assert_eq(_weapons.get_holder(weapon_id), WeaponAuthority.NO_PLAYER)
	assert_eq(_weapons.get_thrown_by(weapon_id), HOLDER, "va lanzada")
	assert_false(_weapons.can_be_picked(weapon_id), "lanzada no se recoge")
	assert_eq(_weapons.get_held_weapon_id(HOLDER), WeaponMessages.NO_WEAPON)
	assert_null(_weapons.get_held_view(HOLDER))
	assert_false(_spawner.get_stickman(HOLDER).is_armed())
	assert_null(_spawner.get_stickman(HOLDER).get_node_or_null("HeldWeapon"))
	var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
	assert_not_null(node)
	assert_true(node.is_simulated())
	assert_eq(node.thrown_by, HOLDER)
	var velocity: Vector2 = node.get_linear_velocity()
	assert_almost_eq(velocity.length(), ContentDB.get_weapon(PISTOL).throw_speed, 0.01)
	assert_almost_eq(rad_to_deg(velocity.angle_to(direction)), 0.0, 0.01)
	assert_eq(_weapons.get_drop_velocity(weapon_id), velocity)
	assert_almost_eq(
		node.get_center().distance_to(hand),
		WeaponAuthority.THROW_START_OFFSET,
		0.01,
		"sale un poco por delante de la mano",
	)
	assert_eq(_weapons.get_ammo(weapon_id), 15, "lanzarla no gasta municion")
	assert_eq(_discarded.size(), 0)


func test_pickup_of_a_flying_weapon_is_discarded_until_it_is_safe() -> void:
	var weapon_id: int = _spawn_loose(Vector2(10.0, -30.0))
	_pickup(HOST, HOLDER, weapon_id)
	_send_throw(HOST, HOLDER, weapon_id, Vector2.RIGHT)
	_send_pickup(HOST, OTHER, _spawner.get_life_id(OTHER), weapon_id)
	assert_eq(_discarded, [WeaponAuthority.Discard.FLYING])
	NetManager.broadcast_event(
		Protocol.Event.WEAPON_SAFE,
		WeaponMessages.encode_safe(weapon_id, WeaponMessages.SafeReason.LANDED),
	)
	assert_eq(_weapons.get_thrown_by(weapon_id), WeaponAuthority.NO_PLAYER)
	assert_true(_weapons.can_be_picked(weapon_id))
	assert_eq(_weapons.get_loose_node(weapon_id).thrown_by, WeaponAuthority.NO_PLAYER)


func test_throw_requests_that_do_not_hold_are_discarded() -> void:
	var weapon_id: int = _spawn_loose(Vector2(10.0, -30.0))
	_send_throw(HOST, HOLDER, weapon_id, Vector2.RIGHT)
	assert_eq(_discarded, [WeaponAuthority.Discard.NOT_HOLDER], "esta suelta: nadie la lleva")
	_pickup(HOST, HOLDER, weapon_id)
	_send_throw(HOST, OTHER, weapon_id, Vector2.RIGHT)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.NOT_HOLDER, "la lleva otro")
	_send_throw(HOST, HOLDER, weapon_id, Vector2.ZERO)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.BAD_DIRECTION)
	_send_throw(HOST, HOLDER, weapon_id, Vector2(NAN, 1.0))
	assert_eq(_discarded[-1], WeaponAuthority.Discard.BAD_DIRECTION)
	_send_throw(REMOTE, HOLDER, weapon_id, Vector2.RIGHT)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.NOT_OWNER)
	assert_eq(_weapons.get_holder(weapon_id), HOLDER, "nada cambio")
	assert_true(_spawner.get_stickman(HOLDER).is_armed())


func test_request_throw_uses_the_held_weapon_of_a_local_player() -> void:
	var weapon_id: int = _spawn_loose(Vector2(10.0, -30.0))
	assert_false(_weapons.request_throw(HOLDER, Vector2.LEFT), "sin arma no hay nada que lanzar")
	_pickup(HOST, HOLDER, weapon_id)
	assert_true(_weapons.request_throw(HOLDER, Vector2.LEFT))
	assert_eq(_weapons.get_thrown_by(weapon_id), HOLDER)
	assert_lt(_weapons.get_drop_velocity(weapon_id).x, 0.0)
	assert_eq(_weapons.throws_requested, 1)

# --- Su dueno desaparece ---


func test_when_the_holder_respawns_the_weapon_stays_where_it_was() -> void:
	var weapon_id: int = _spawn_loose(Vector2(10.0, -30.0))
	_pickup(HOST, HOLDER, weapon_id)
	_weapons._physics_process(0.0)
	var hand: Vector2 = _weapons.get_hand_position(HOLDER)
	_spawner.host_spawn_player(HOLDER, Vector2(-400.0, -56.0))
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.HELD, "aun no")
	_weapons._physics_process(0.0)
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.LOOSE)
	assert_eq(_weapons.get_thrown_by(weapon_id), WeaponAuthority.NO_PLAYER, "suelta, no lanzada")
	assert_true(_weapons.can_be_picked(weapon_id))
	assert_almost_eq(_weapons.get_spawn_position(weapon_id).distance_to(hand), 0.0, 0.01)
	assert_eq(_weapons.get_held_weapon_id(HOLDER), WeaponMessages.NO_WEAPON)
	assert_false(_spawner.get_stickman(HOLDER).is_armed(), "la vida nueva empieza sin arma")
	assert_null(_weapons.get_held_view(HOLDER))


func test_when_the_holder_leaves_the_weapon_is_dropped() -> void:
	var weapon_id: int = _spawn_loose(Vector2(80.0, -30.0))
	_pickup(REMOTE, REMOTE_PLAYER, weapon_id)
	_weapons._physics_process(0.0)
	PlayerRegistry.host_remove_peer(REMOTE)
	_weapons._physics_process(0.0)
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.LOOSE)
	assert_eq(_weapons.get_holder(weapon_id), WeaponAuthority.NO_PLAYER)


func test_host_can_drop_or_remove_a_held_weapon() -> void:
	var weapon_id: int = _spawn_loose(Vector2(10.0, -30.0))
	assert_false(_weapons.host_drop_weapon_of(HOLDER))
	_pickup(HOST, HOLDER, weapon_id)
	_weapons._physics_process(0.0)
	assert_true(_weapons.host_drop_weapon_of(HOLDER))
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.LOOSE)
	_pickup(HOST, HOLDER, weapon_id)
	assert_true(_weapons.host_remove_weapon(weapon_id))
	assert_false(_weapons.has_weapon(weapon_id))
	assert_false(_spawner.get_stickman(HOLDER).is_armed())
	assert_null(_spawner.get_stickman(HOLDER).get_node_or_null("HeldWeapon"))


func test_leaving_the_round_clears_held_weapons_too() -> void:
	var weapon_id: int = _spawn_loose(Vector2(10.0, -30.0))
	_pickup(HOST, HOLDER, weapon_id)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_eq(_weapons.get_weapon_ids().size(), 0)
	assert_eq(_weapons.get_held_weapon_id(HOLDER), WeaponMessages.NO_WEAPON)
	assert_eq(_entities().get_child_count(), 0)

# --- Golpes que abre el host ---


func test_host_open_hit_goes_through_the_usual_steps_with_its_source() -> void:
	var hit_id: int = _combat.host_open_hit(_thrown_spec(OTHER))
	assert_gt(hit_id, 0)
	assert_eq(_combat.host_hits_opened, 1)
	assert_eq(_hits.size(), 1)
	assert_eq(_hits[0].source, Protocol.HitSource.THROWN_WEAPON)
	assert_eq(_hits[0].attack_id, PISTOL, "el tipo de arma")
	assert_eq(_hits[0].attack_seq, 12, "el numero del arma")
	assert_eq(_hits[0].damage_tenths, THROW_TENTHS)
	assert_false(_hits[0].flinch, "un arma lanzada lanza tambien al 0 %")
	assert_gt(_hits[0].velocity.x, 0.0)
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(OTHER), THROW_TENTHS)
	assert_true(_spawner.get_stickman(OTHER).is_stunned())
	assert_eq(_combat.get_total_discards(), 0, "no es una peticion: no cuenta como descarte")


func test_host_open_hit_is_refused_when_it_cannot_count() -> void:
	var spec: CombatAuthority.HitSpec = _thrown_spec(OTHER)
	spec.attacker_id = OTHER
	assert_eq(_combat.host_open_hit(spec), 0, "a si mismo")
	spec = _thrown_spec(OTHER)
	spec.victim_life += 1
	assert_eq(_combat.host_open_hit(spec), 0, "otra vida")
	spec = _thrown_spec(3)
	assert_eq(_combat.host_open_hit(spec), 0, "victima que no esta en juego")
	_combat.host_set_invincible_until(OTHER, NetManager.now_ms() + 5000)
	assert_eq(_combat.host_open_hit(_thrown_spec(OTHER)), 0, "invencible")
	_combat.host_set_invincible_until(OTHER, 0)
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, MatchState.NO_LEVEL)
	assert_eq(_combat.host_open_hit(_thrown_spec(OTHER)), 0, "fuera de PLAYING")
	assert_eq(_combat.host_hits_refused, 5)
	assert_eq(_hits.size(), 0)
	assert_eq(MatchState.get_percent_tenths(OTHER), 0)


func test_a_thrown_weapon_stopped_by_a_shield_does_not_punish_the_thrower() -> void:
	var hit_id: int = _combat.host_open_hit(_thrown_spec(REMOTE_PLAYER))
	NetManager.request_received.emit(
		REMOTE,
		Protocol.Request.HIT_RESULT,
		Protocol.encode_hit_result(hit_id, Protocol.HitResult.PARRIED),
	)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.PARRIED)
	assert_eq(MatchState.get_percent_tenths(REMOTE_PLAYER), 0)
	assert_eq(_combat.host_get_parry_lock_until_ms(HOLDER), 0, "el host no castiga")
	assert_eq(_spawner.get_stickman(HOLDER).get_attack_lock_left(), 0, "ni su proceso")
	assert_eq(_combat.lockouts_applied, 0)


func test_host_hit_closed_tells_the_whole_hit_before_the_commit() -> void:
	var closed: Array[Array] = []
	_combat.host_hit_closed.connect(
		func(hit: Protocol.HitEvent, result: int) -> void:
			closed.append([hit.hit_id, hit.source, result, _commits.size()]),
	)
	var hit_id: int = _combat.host_open_hit(_thrown_spec(OTHER))
	_combat._physics_process(0.0)
	assert_eq(closed.size(), 1)
	assert_eq(closed[0], [hit_id, Protocol.HitSource.THROWN_WEAPON, Protocol.HitResult.HIT, 0])

# --- Stickman con un arma en la mano ---


func test_armed_stickman_does_not_punch_and_is_flagged_in_the_snapshot() -> void:
	var stickman: Stickman = _spawner.get_stickman(HOLDER)
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	stickman.set_held_weapon(ContentDB.get_weapon(PISTOL))
	assert_true(stickman.is_armed())
	assert_true(RagdollCodec.capture(stickman, 0, 0).has_flag(RagdollCodec.Flag.ARMED))
	_tap_attack(stickman, input)
	assert_eq(stickman.get_attack_seq(), 0, "con arma no hay punetazo")
	assert_false(stickman.is_attacking())
	stickman.set_held_weapon(null)
	assert_false(RagdollCodec.capture(stickman, 0, 0).has_flag(RagdollCodec.Flag.ARMED))
	_tap_attack(stickman, input)
	assert_eq(stickman.get_attack_seq(), 1, "sin arma vuelve a pegar")


func test_armed_stickman_faces_and_aims_where_the_player_aims() -> void:
	var stickman: Stickman = _spawner.get_stickman(HOLDER)
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	assert_eq(
		stickman.get_aim_direction(),
		Vector2(stickman.facing, 0.0),
		"sin apuntado: al frente",
	)
	input.aim = Vector2(-3.0, -4.0)
	assert_almost_eq(stickman.get_aim_direction().distance_to(Vector2(-0.6, -0.8)), 0.0, 0.0001)
	stickman.set_held_weapon(ContentDB.get_weapon(PISTOL))
	stickman._physics_process(1.0 / 120.0)
	assert_eq(stickman.facing, -1, "mira hacia donde apunta")
	input.aim = Vector2(0.0, -1.0)
	stickman._physics_process(1.0 / 120.0)
	assert_eq(stickman.facing, -1, "apuntando recto hacia arriba no cambia de lado")


func test_held_weapon_points_along_the_arm_line() -> void:
	var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(
		SpawnManager.CONFIG,
		Vector2.ZERO,
	)
	var at: int = Segment.Id.FOREARM_NEAR * 3
	# Antebrazo horizontal hacia la derecha (un hueso con rotacion 0 cuelga hacia abajo).
	pose[at + 2] = -PI * 0.5
	var line: Vector2 = HeldWeapon.get_aim_line(pose, false, 0.0)
	assert_almost_eq(line.distance_to(Vector2.RIGHT), 0.0, 0.0001)
	var hand: Vector2 = HeldWeapon.get_hand(pose, SpawnManager.CONFIG)
	var half: float = SpawnManager.CONFIG.bone_lengths[Segment.Id.FOREARM_NEAR] * 0.5
	assert_almost_eq(hand.distance_to(Vector2(pose[at] + half, pose[at + 1])), 0.0, 0.001)
	# Con el codo doblado 10 grados, el antebrazo va 5 por delante de la linea de apuntado.
	pose[at + 2] = -PI * 0.5 - deg_to_rad(5.0)
	line = HeldWeapon.get_aim_line(pose, false, 10.0)
	assert_almost_eq(line.distance_to(Vector2.RIGHT), 0.0, 0.0001)
	# Mirando a la izquierda es el espejo.
	pose[at + 2] = PI * 0.5 + deg_to_rad(5.0)
	line = HeldWeapon.get_aim_line(pose, true, 10.0)
	assert_almost_eq(line.distance_to(Vector2.LEFT), 0.0, 0.0001)

# --- Ayudas ---


func _entities() -> Node:
	return _root.get_node("World/Entities")


## Un arma suelta ya aparecida con el centro ahi.
func _spawn_loose(center: Vector2) -> int:
	var weapon_id: int = _weapons.host_spawn_weapon(PISTOL, center, NetManager.now_ms())
	_weapons._physics_process(0.0)
	return weapon_id


func _pickup(sender: int, player_id: int, weapon_id: int) -> void:
	_send_pickup(sender, player_id, _spawner.get_life_id(player_id), weapon_id)


func _send_pickup(sender: int, player_id: int, life_id: int, weapon_id: int) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.WEAPON_PICKUP,
		WeaponMessages.encode_pickup_request(player_id, life_id, weapon_id),
	)


func _send_throw(sender: int, player_id: int, weapon_id: int, direction: Vector2) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.WEAPON_THROW,
		WeaponMessages.encode_throw_request(
			player_id,
			_spawner.get_life_id(player_id),
			weapon_id,
			direction,
		),
	)


func _thrown_spec(victim_id: int) -> CombatAuthority.HitSpec:
	var pistol: WeaponData = ContentDB.get_weapon(PISTOL)
	var spec: CombatAuthority.HitSpec = CombatAuthority.HitSpec.new()
	spec.attacker_id = HOLDER
	spec.victim_id = victim_id
	spec.victim_life = _spawner.get_life_id(victim_id)
	spec.source = Protocol.HitSource.THROWN_WEAPON
	spec.source_id = pistol.id
	spec.seq = 12
	spec.facing = 1
	spec.hit_position = _spawner.get_player_center(victim_id)
	spec.damage = pistol.throw_damage
	spec.base_knockback = pistol.throw_base_knockback
	spec.knockback_growth = pistol.throw_knockback_growth
	spec.angle_degrees = pistol.throw_angle_degrees
	return spec


## Un toque del boton de atacar: pulsado un tick y soltado al siguiente.
func _tap_attack(stickman: Stickman, input: PlayerInput) -> void:
	input.end_tick()
	input.set_held(AttackController.BUTTON, true)
	stickman._physics_process(1.0 / 120.0)
	input.end_tick()
	input.set_held(AttackController.BUTTON, false)
	stickman._physics_process(1.0 / 120.0)
	# Que acabe el ataque (y su cooldown) antes de lo siguiente.
	for tick: int in 80:
		input.end_tick()
		stickman._physics_process(1.0 / 120.0)


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _on_commit(commit: Protocol.HitCommit) -> void:
	_commits.append(commit)


func _on_discarded(reason: int) -> void:
	_discarded.append(reason)
