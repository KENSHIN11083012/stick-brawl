extends GutTest
## La espada y la lanza: sus numeros (los del plan 5.7 son reglas del juego), su dibujo, el ataque
## que dan y quien puede darlo. Partida local con un arbol minimo como el de Main: los jugadores 0
## y 1 son de este proceso y el 2 es de otro peer. No se dejan pasar ticks de fisica: el paso de
## cada nodo se llama a mano; el golpe de verdad (hitbox contra hurtbox) lo prueba el escenario
## melee_weapons.

const HOST: int = 1
const REMOTE: int = 77
const HOLDER: int = 0
const OTHER: int = 1
const REMOTE_PLAYER: int = 2
const TICK: float = 1.0 / 120.0

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _hits: Array[Protocol.HitEvent] = []
var _commits: Array[Protocol.HitCommit] = []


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
	_combat.hit_confirmed.connect(_on_hit)
	_combat.hit_committed.connect(_on_commit)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()

# --- Datos ---


func test_ids_are_stable() -> void:
	# Estos numeros viajan por la red: cambiarlos rompe la compatibilidad entre versiones.
	assert_eq(ContentDB.WEAPON_SWORD, 2)
	assert_eq(ContentDB.WEAPON_SPEAR, 3)
	assert_eq(ContentDB.ATTACK_SWORD, 3)
	assert_eq(ContentDB.ATTACK_SPEAR, 4)
	assert_eq(ContentDB.get_weapon(ContentDB.WEAPON_SWORD).display_name, "Espada")
	assert_eq(ContentDB.get_weapon(ContentDB.WEAPON_SPEAR).display_name, "Lanza")
	assert_eq(ContentDB.validate().size(), 0, "contenido: %s" % ContentDB.validate())


func test_sword_and_spear_have_the_plan_numbers() -> void:
	var sword: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SWORD)
	var spear: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SPEAR)
	var slash: AttackData = ContentDB.get_weapon_attack(sword)
	var thrust: AttackData = ContentDB.get_weapon_attack(spear)
	assert_eq(sword.kind, WeaponData.Kind.MELEE)
	assert_eq(spear.kind, WeaponData.Kind.MELEE)
	assert_eq(slash.id, ContentDB.ATTACK_SWORD)
	assert_eq(thrust.id, ContentDB.ATTACK_SPEAR)
	assert_eq(slash.damage, 12.0, "espada: 12 %")
	assert_eq(sword.throw_damage, 14.0, "espada lanzada: 14 %")
	assert_eq(thrust.damage, 8.0, "lanza: 8 %")
	assert_eq(spear.throw_damage, 9.0, "lanza lanzada: 9 %, como cualquier arma")
	assert_gte(thrust.reach, slash.reach * 1.5, "la lanza llega al menos 1.5 veces mas lejos")
	assert_gt(thrust.knockback_growth, slash.knockback_growth, "la lanza: crecimiento alto")
	assert_gt(thrust.knockback_growth, 100.0)
	for weapon: WeaponData in [sword, spear]:
		assert_false(weapon.uses_ammo(), "%s no gasta municion" % weapon.display_name)
		assert_gt(weapon.spawn_weight, 0.0, "%s cae sola" % weapon.display_name)
		var attack: AttackData = ContentDB.get_weapon_attack(weapon)
		assert_eq(attack.charge_ticks, 0, "sale con un toque")
		assert_eq(attack.damage, weapon.damage, "el arma dice el dano de su ataque")


func test_weapon_attacks_hit_harder_than_a_jab_and_launch_from_zero() -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	for id: int in [ContentDB.ATTACK_SWORD, ContentDB.ATTACK_SPEAR]:
		var attack: AttackData = ContentDB.get_attack(id)
		assert_gt(attack.reach, jab.reach, attack.display_name)
		assert_gte(
			attack.compute_knockback(attack.damage),
			Knockback.FLINCH_KB,
			"%s lanza tambien al 0 %%" % attack.display_name,
		)
	var slash: AttackData = ContentDB.get_attack(ContentDB.ATTACK_SWORD)
	var thrust: AttackData = ContentDB.get_attack(ContentDB.ATTACK_SPEAR)
	assert_gt(
		thrust.compute_knockback(100.0),
		slash.compute_knockback(100.0) * 0.9,
		"al 100 % la lanza ya empuja como la espada, con menos dano",
	)


func test_which_attacks_belong_to_a_weapon() -> void:
	assert_false(ContentDB.is_weapon_attack(ContentDB.ATTACK_JAB))
	assert_false(ContentDB.is_weapon_attack(ContentDB.ATTACK_STRONG_PUNCH))
	assert_true(ContentDB.is_weapon_attack(ContentDB.ATTACK_SWORD))
	assert_true(ContentDB.is_weapon_attack(ContentDB.ATTACK_SPEAR))
	assert_false(ContentDB.is_weapon_attack(0))
	assert_null(ContentDB.get_weapon_attack(null))
	assert_null(ContentDB.get_weapon_attack(ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)))


func test_validate_ties_melee_weapons_to_their_attack() -> void:
	var copy: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SWORD).duplicate() as WeaponData
	copy.melee_attack_id = 0
	assert_eq(copy.validate().size(), 1, "cuerpo a cuerpo sin ataque")
	copy.melee_attack_id = 99
	assert_eq(copy.validate().size(), 0, "que exista lo mira ContentDB")
	var declared: Array[int] = [copy.id]
	var single: Array[WeaponData] = [copy]
	assert_eq(ContentDB.validate_weapons(single, declared).size(), 1, "ataque que no existe")
	copy.melee_attack_id = ContentDB.ATTACK_SPEAR
	assert_eq(ContentDB.validate_weapons(single, declared).size(), 1, "dano distinto al del ataque")
	copy = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL).duplicate() as WeaponData
	copy.melee_attack_id = ContentDB.ATTACK_SWORD
	assert_eq(copy.validate().size(), 1, "un arma de fuego no lleva ataque")
	copy = ContentDB.get_weapon(ContentDB.WEAPON_SPEAR).duplicate() as WeaponData
	copy.throw_spin = -1.0
	assert_eq(copy.validate().size(), 1, "giro negativo")

# --- Dibujo ---


func test_each_look_draws_its_own_shape_up_to_the_tip() -> void:
	var sword: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SWORD)
	var spear: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SPEAR)
	assert_eq(sword.look, WeaponData.Look.SWORD)
	assert_eq(spear.look, WeaponData.Look.SPEAR)
	for weapon: WeaponData in [sword, spear]:
		var polygons: Array[PackedVector2Array] = WeaponView.build_polygons(weapon.look)
		assert_gt(polygons.size(), 1, "%s son varias formas" % weapon.display_name)
		var bounds: Rect2 = Rect2(polygons[0][0], Vector2.ZERO)
		for polygon: PackedVector2Array in polygons:
			assert_gte(polygon.size(), 3)
			for point: Vector2 in polygon:
				bounds = bounds.expand(point)
		# La punta es el punto mas adelantado del dibujo y la caja de fisica lo cubre a lo largo.
		assert_almost_eq(bounds.end.x, weapon.muzzle_offset.x, 0.01, weapon.display_name)
		assert_almost_eq(bounds.size.x, weapon.body_size.x, 2.0, weapon.display_name)
		assert_almost_eq(bounds.get_center().x, weapon.body_center.x, 1.0, weapon.display_name)
		assert_almost_eq(bounds.get_center().y, 0.0, 0.01, "%s es simetrica" % weapon.display_name)
	assert_gt(spear.muzzle_offset.x, sword.muzzle_offset.x * 1.5, "la lanza es mucho mas larga")


func test_a_melee_weapon_in_hand_shows_no_ammo_number() -> void:
	var weapon_id: int = _give(HOLDER, ContentDB.WEAPON_SWORD)
	var held: HeldWeapon = _weapons.get_held_view(HOLDER)
	assert_not_null(held)
	assert_eq(AmmoHud.get_ammo_text(_weapons, HOLDER), "", "sin municion no hay numero")
	assert_eq(_weapons.describe(), "%d:2:HELD:0:P0" % weapon_id)

# --- Aparicion ---


func test_long_weapons_drop_further_from_the_edges() -> void:
	var pistol: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)
	var spear: WeaponData = ContentDB.get_weapon(ContentDB.WEAPON_SPEAR)
	assert_eq(WeaponSpawner.get_drop_margin(pistol), WeaponSpawner.EDGE_MARGIN)
	var margin: float = WeaponSpawner.get_drop_margin(spear)
	assert_eq(margin, spear.body_size.x * 0.5 + WeaponSpawner.LONG_WEAPON_CLEARANCE)
	var floor_piece: Level.Piece = Level.Piece.new()
	floor_piece.rect = Rect2(-300.0, 0.0, 600.0, 40.0)
	var ledge: Level.Piece = Level.Piece.new()
	ledge.rect = Rect2(-100.0, -150.0, 120.0, 20.0)
	ledge.oneway = true
	var pieces: Array[Level.Piece] = [floor_piece, ledge]
	var spawner: WeaponSpawner = WeaponSpawner.new()
	spawner.set_seed(7)
	for index: int in 200:
		var at: Vector2 = spawner.pick_drop_position_in(
			pieces,
			Rect2(-900, -900, 1800, 1800),
			margin,
		)
		assert_true(WeaponSpawner.is_over_ground(pieces, at.x, margin - 0.01), "x %.1f" % at.x)
		if not WeaponSpawner.is_over_ground(pieces, at.x, margin - 0.01):
			break

# --- El stickman con un arma cuerpo a cuerpo ---


func test_the_attack_button_gives_the_weapon_attack_with_a_tap_or_a_hold() -> void:
	var stickman: Stickman = _spawner.get_stickman(HOLDER)
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SWORD))
	assert_true(stickman.is_armed())
	_hold_attack(stickman, input, 1)
	assert_true(stickman.is_attacking())
	assert_eq(stickman.get_attack_id(), ContentDB.ATTACK_SWORD)
	assert_eq(stickman.get_attack_seq(), 1)
	_idle(stickman, input, 80)
	assert_false(stickman.is_attacking())
	# Manteniendo el boton no hay golpe cargado: sale el mismo.
	_hold_attack(stickman, input, 60)
	assert_eq(stickman.get_attack_id(), ContentDB.ATTACK_SWORD)
	assert_eq(stickman.get_attack_seq(), 2)
	_idle(stickman, input, 80)
	stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SPEAR))
	_hold_attack(stickman, input, 1)
	assert_eq(stickman.get_attack_id(), ContentDB.ATTACK_SPEAR)
	_idle(stickman, input, 80)
	# Sin arma vuelven los punetazos: toque y cargado.
	stickman.set_held_weapon(null)
	_hold_attack(stickman, input, 1)
	assert_eq(stickman.get_attack_id(), ContentDB.ATTACK_JAB)
	_idle(stickman, input, 80)
	_hold_attack(stickman, input, 60)
	assert_eq(stickman.get_attack_id(), ContentDB.ATTACK_STRONG_PUNCH)


func test_a_weapon_strike_always_goes_where_the_holder_aims() -> void:
	var stickman: Stickman = _spawner.get_stickman(HOLDER)
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SPEAR))
	# Sin apuntado: al frente, pero ya como golpe apuntado (el brazo del arma lo lleva el stickman).
	_hold_attack(stickman, input, 1)
	assert_true(stickman.get_attack_controller().aimed)
	assert_eq(stickman.get_attack_direction(), Vector2(stickman.facing, 0.0))
	_idle(stickman, input, 80)
	input.aim = Vector2(-3.0, -4.0)
	_hold_attack(stickman, input, 1)
	assert_almost_eq(stickman.get_attack_direction().distance_to(Vector2(-0.6, -0.8)), 0.0, 0.0001)
	assert_eq(stickman.facing, -1)


func test_changing_what_is_in_hand_cuts_the_attack_in_progress() -> void:
	var stickman: Stickman = _spawner.get_stickman(HOLDER)
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	_hold_attack(stickman, input, 1)
	assert_eq(stickman.get_attack_id(), ContentDB.ATTACK_JAB)
	stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SWORD))
	assert_false(stickman.is_attacking(), "el punetazo se corta al coger la espada")
	_idle(stickman, input, 80)
	_hold_attack(stickman, input, 1)
	assert_eq(stickman.get_attack_id(), ContentDB.ATTACK_SWORD)
	stickman.set_held_weapon(null)
	assert_false(stickman.is_attacking(), "el espadazo se corta al soltarla")
	_idle(stickman, input, 1)
	var hitbox: Hitbox = stickman.get_node("Hitbox") as Hitbox
	assert_false(hitbox.is_active(), "y su hitbox se apaga")
	# Poner la misma arma otra vez no corta nada.
	stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SWORD))
	_idle(stickman, input, 80)
	_hold_attack(stickman, input, 1)
	stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SWORD))
	assert_true(stickman.is_attacking())


func test_attack_controller_cancel_keeps_the_cooldown() -> void:
	var controller: AttackController = AttackController.new()
	var slash: AttackData = ContentDB.get_attack(ContentDB.ATTACK_SWORD)
	controller.setup(slash, null)
	var input: PlayerInput = PlayerInput.new()
	input.set_held(AttackController.BUTTON, true)
	controller.update(input, false)
	input.set_held(AttackController.BUTTON, false)
	controller.update(input, false)
	assert_true(controller.is_attacking())
	assert_eq(controller.get_cooldown_left(), slash.cooldown_ticks)
	controller.cancel()
	assert_false(controller.is_attacking())
	assert_eq(controller.get_attack_id(), AttackData.NO_ID)
	assert_eq(controller.get_cooldown_left(), slash.cooldown_ticks, "el cooldown sigue")
	assert_false(controller.can_start())

# --- El host: quien puede dar cada ataque ---


func test_host_gate_matches_attacks_with_what_is_in_hand() -> void:
	assert_true(_weapons.host_can_use_attack(HOLDER, ContentDB.ATTACK_JAB))
	assert_true(_weapons.host_can_use_attack(HOLDER, ContentDB.ATTACK_STRONG_PUNCH))
	assert_false(_weapons.host_can_use_attack(HOLDER, ContentDB.ATTACK_SWORD))
	assert_false(_weapons.host_can_use_attack(HOLDER, ContentDB.ATTACK_SPEAR))
	_give(HOLDER, ContentDB.WEAPON_SWORD)
	assert_false(_weapons.host_can_use_attack(HOLDER, ContentDB.ATTACK_JAB))
	assert_true(_weapons.host_can_use_attack(HOLDER, ContentDB.ATTACK_SWORD))
	assert_false(_weapons.host_can_use_attack(HOLDER, ContentDB.ATTACK_SPEAR))
	assert_true(_weapons.host_can_use_attack(OTHER, ContentDB.ATTACK_JAB), "el otro sigue sin arma")
	_give(OTHER, ContentDB.WEAPON_PISTOL)
	assert_false(_weapons.host_can_use_attack(OTHER, ContentDB.ATTACK_JAB), "con pistola no pega")
	assert_false(_weapons.host_can_use_attack(OTHER, ContentDB.ATTACK_SWORD))


func test_hit_requests_with_the_wrong_weapon_are_discarded() -> void:
	_send_hit(HOST, HOLDER, OTHER, ContentDB.ATTACK_SWORD, 1)
	_send_hit(REMOTE, REMOTE_PLAYER, OTHER, ContentDB.ATTACK_SPEAR, 1)
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.WRONG_WEAPON), 2)
	_give(HOLDER, ContentDB.WEAPON_SWORD)
	_send_hit(HOST, HOLDER, OTHER, ContentDB.ATTACK_JAB, 1)
	_send_hit(HOST, HOLDER, OTHER, ContentDB.ATTACK_SPEAR, 1)
	assert_eq(_combat.get_discard_count(CombatAuthority.Discard.WRONG_WEAPON), 4)
	assert_eq(_combat.describe_discards(), "WRONG_WEAPON:4")
	assert_eq(_hits.size(), 0)
	assert_eq(MatchState.get_percent_tenths(OTHER), 0)


func test_a_sword_hit_adds_twelve_percent_through_the_usual_steps() -> void:
	_give(HOLDER, ContentDB.WEAPON_SWORD)
	_send_hit(HOST, HOLDER, OTHER, ContentDB.ATTACK_SWORD, 1)
	assert_eq(_hits.size(), 1)
	assert_eq(_hits[0].source, Protocol.HitSource.ATTACK)
	assert_eq(_hits[0].attack_id, ContentDB.ATTACK_SWORD)
	assert_eq(_hits[0].damage_tenths, 120)
	assert_false(_hits[0].flinch, "un espadazo lanza tambien al 0 %")
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(OTHER), 120)
	assert_eq(_combat.get_total_discards(), 0)


func test_a_spear_hit_on_a_remote_shield_is_parried_and_punishes_the_holder() -> void:
	_give(HOLDER, ContentDB.WEAPON_SPEAR)
	_send_hit(HOST, HOLDER, REMOTE_PLAYER, ContentDB.ATTACK_SPEAR, 1)
	assert_eq(_hits.size(), 1)
	assert_eq(_hits[0].damage_tenths, 80)
	NetManager.request_received.emit(
		REMOTE,
		Protocol.Request.HIT_RESULT,
		Protocol.encode_hit_result(_hits[0].hit_id, Protocol.HitResult.PARRIED),
	)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.PARRIED)
	assert_eq(MatchState.get_percent_tenths(REMOTE_PLAYER), 0)
	assert_gt(_combat.host_get_parry_lock_until_ms(HOLDER), 0, "un arma en la mano si se castiga")
	assert_gt(_spawner.get_stickman(HOLDER).get_attack_lock_left(), 0)

# --- Ayudas ---


## Pone un arma de esa clase ya aparecida sobre el jugador y hace que la recoja.
func _give(player_id: int, kind: int) -> int:
	var center: Vector2 = _spawner.get_player_center(player_id)
	var weapon_id: int = _weapons.host_spawn_weapon(kind, center, NetManager.now_ms())
	_weapons._physics_process(0.0)
	NetManager.request_received.emit(
		PlayerRegistry.get_owner_peer(player_id),
		Protocol.Request.WEAPON_PICKUP,
		WeaponMessages.encode_pickup_request(player_id, _spawner.get_life_id(player_id), weapon_id),
	)
	assert_eq(_weapons.get_holder(weapon_id), player_id, "el jugador %d recoge el arma" % player_id)
	return weapon_id


func _send_hit(sender: int, attacker_id: int, victim_id: int, attack_id: int, seq: int) -> void:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = attacker_id
	request.attacker_life = _spawner.get_life_id(attacker_id)
	request.victim_id = victim_id
	request.victim_life = _spawner.get_life_id(victim_id)
	request.attack_id = attack_id
	request.attack_seq = seq
	request.hit_position = _spawner.get_player_center(victim_id)
	request.facing = 1
	NetManager.request_received.emit(
		sender,
		Protocol.Request.HIT,
		Protocol.encode_hit_request(request),
	)


## Mantiene el boton de atacar `ticks` ticks y lo suelta: el ataque empieza en ese ultimo tick.
func _hold_attack(stickman: Stickman, input: PlayerInput, ticks: int) -> void:
	for tick: int in ticks:
		input.end_tick()
		input.set_held(AttackController.BUTTON, true)
		stickman._physics_process(TICK)
	input.end_tick()
	input.set_held(AttackController.BUTTON, false)
	stickman._physics_process(TICK)


func _idle(stickman: Stickman, input: PlayerInput, ticks: int) -> void:
	for tick: int in ticks:
		input.end_tick()
		stickman._physics_process(TICK)


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _on_commit(commit: Protocol.HitCommit) -> void:
	_commits.append(commit)
