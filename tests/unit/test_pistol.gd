extends GutTest
## Disparos en partida local (este proceso es su propio host), con un arbol minimo como el de Main.
## Tres jugadores: el 0 (tirador) y el 1 son de este proceso y el 2 es de otro peer (un titere). Las
## peticiones se inyectan por la senal de NetManager y el paso de cada nodo se llama a mano: lo que
## depende de la fisica (a que da el rayo, la bala devuelta que alcanza al tirador) lo prueba el
## escenario pistol.

const HOST: int = 1
const REMOTE: int = 77
const SHOOTER: int = 0
const OTHER: int = 1
const REMOTE_PLAYER: int = 2
const PISTOL: int = 1
const SHOT_TENTHS: int = 60

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _weapon_id: int = 0
var _seq: int = 0
var _shots: Array[WeaponMessages.Shot] = []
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
	_spawner.host_spawn_player(SHOOTER, Vector2(0.0, -56.0))
	_spawner.host_spawn_player(OTHER, Vector2(200.0, -56.0))
	_spawner.host_spawn_player(REMOTE_PLAYER, Vector2(-200.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_weapons.auto_pickup_enabled = false
	_shots.clear()
	_hits.clear()
	_commits.clear()
	_discarded.clear()
	_seq = 0
	_weapons.shot_fired.connect(_on_shot)
	_combat.hit_confirmed.connect(_on_hit)
	_combat.hit_committed.connect(_on_commit)
	_weapons.request_discarded.connect(_on_discarded)
	# El tirador empieza con una pistola en la mano.
	_weapon_id = _weapons.host_spawn_weapon(PISTOL, Vector2(10.0, -30.0), NetManager.now_ms())
	_weapons._physics_process(0.0)
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.WEAPON_PICKUP,
		WeaponMessages.encode_pickup_request(SHOOTER, _spawner.get_life_id(SHOOTER), _weapon_id),
	)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()

# --- Mensajes ---


func test_message_numbers() -> void:
	assert_eq(Protocol.Request.WEAPON_FIRE, 82)
	assert_eq(Protocol.Event.WEAPON_SHOT, 86)
	assert_eq(WeaponAuthority.DISCARD_NAMES.size(), WeaponAuthority.Discard.size())
	assert_eq(_weapons.get_holder(_weapon_id), SHOOTER, "el tirador lleva la pistola")
	assert_eq(_weapons.get_ammo(_weapon_id), 15)


func test_fire_request_round_trip() -> void:
	var fire: WeaponMessages.Fire = WeaponMessages.Fire.new()
	fire.player_id = 3
	fire.life_id = 7
	fire.weapon_id = 500
	fire.shot_seq = 65535
	fire.pellet = 4242
	fire.origin = Vector2(-10.5, 20.25)
	fire.direction = Vector2(0.6, -0.8)
	fire.distance = 312.5
	fire.victim_id = 2
	fire.victim_life = 9
	var data: PackedByteArray = WeaponMessages.encode_fire_request(fire)
	assert_eq(data.size(), WeaponMessages.FIRE_REQUEST_BYTES)
	assert_eq(data.size(), 30)
	var decoded: WeaponMessages.Fire = WeaponMessages.decode_fire_request(data)
	assert_true(decoded.valid)
	assert_eq([decoded.player_id, decoded.life_id, decoded.weapon_id], [3, 7, 500])
	assert_eq([decoded.shot_seq, decoded.pellet], [65535, 4242])
	assert_eq(decoded.origin, Vector2(-10.5, 20.25))
	assert_almost_eq(decoded.direction.distance_to(Vector2(0.6, -0.8)), 0.0, 0.0001)
	assert_eq(decoded.distance, 312.5)
	assert_eq([decoded.victim_id, decoded.victim_life], [2, 9])
	fire.victim_id = WeaponMessages.NO_PLAYER
	decoded = WeaponMessages.decode_fire_request(WeaponMessages.encode_fire_request(fire))
	assert_eq(decoded.victim_id, WeaponMessages.NO_PLAYER, "nadie")
	assert_false(WeaponMessages.decode_fire_request(data.slice(0, 29)).valid, "corto")
	fire.shot_seq = 0
	assert_false(WeaponMessages.decode_fire_request(WeaponMessages.encode_fire_request(fire)).valid)
	fire.shot_seq = 1
	fire.distance = -1.0
	assert_false(WeaponMessages.decode_fire_request(WeaponMessages.encode_fire_request(fire)).valid)
	fire.distance = 5.0
	fire.origin = Vector2(NAN, 0.0)
	assert_false(WeaponMessages.decode_fire_request(WeaponMessages.encode_fire_request(fire)).valid)


func test_shot_event_round_trip() -> void:
	var shot: WeaponMessages.Shot = WeaponMessages.Shot.new()
	shot.weapon_id = 9
	shot.player_id = 1
	shot.reflected = true
	shot.impact = true
	shot.shot_seq = 77
	shot.ammo = 14
	shot.origin = Vector2(100.0, -80.0)
	shot.direction = Vector2(-1.0, 0.0)
	shot.distance = 250.0
	shot.victim_id = 0
	var data: PackedByteArray = WeaponMessages.encode_shot(shot)
	assert_eq(data.size(), WeaponMessages.SHOT_BYTES)
	assert_eq(data.size(), 29)
	var decoded: WeaponMessages.Shot = WeaponMessages.decode_shot(data)
	assert_true(decoded.valid)
	assert_eq(
		[decoded.weapon_id, decoded.player_id, decoded.shot_seq, decoded.ammo],
		[9, 1, 77, 14],
	)
	assert_true(decoded.reflected and decoded.impact)
	assert_eq(decoded.get_end(), Vector2(-150.0, -80.0))
	assert_eq(decoded.victim_id, 0)
	shot.reflected = false
	shot.impact = false
	shot.victim_id = WeaponMessages.NO_PLAYER
	decoded = WeaponMessages.decode_shot(WeaponMessages.encode_shot(shot))
	assert_false(decoded.reflected or decoded.impact)
	assert_eq(decoded.victim_id, WeaponMessages.NO_PLAYER)
	assert_false(WeaponMessages.decode_shot(data.slice(1)).valid)

# --- Rayo ---


func test_distance_to_ray() -> void:
	var origin: Vector2 = Vector2(10.0, 0.0)
	assert_almost_eq(
		Hitscan.get_distance_to_ray(origin, Vector2.RIGHT, 300.0, Vector2(100.0, 40.0)),
		40.0,
		0.001,
	)
	assert_almost_eq(
		Hitscan.get_distance_to_ray(origin, Vector2.RIGHT, 300.0, Vector2(-20.0, 0.0)),
		30.0,
		0.001,
		"detras del origen cuenta la distancia al origen",
	)
	assert_almost_eq(
		Hitscan.get_distance_to_ray(origin, Vector2.RIGHT, 300.0, Vector2(410.0, 0.0)),
		100.0,
		0.001,
		"mas alla del alcance cuenta la distancia al final",
	)
	assert_almost_eq(
		Hitscan.get_distance_to_ray(origin, Vector2.DOWN, 300.0, Vector2(10.0, 120.0)),
		0.0,
		0.001,
	)


func test_shot_origin_is_the_muzzle_with_the_grip_down_on_both_sides() -> void:
	var hand: Vector2 = _weapons.get_hand_position(SHOOTER)
	var muzzle: Vector2 = ContentDB.get_weapon(PISTOL).muzzle_offset
	var right: Vector2 = _weapons.get_shot_origin(SHOOTER, Vector2.RIGHT)
	assert_almost_eq(right.distance_to(hand + Vector2(muzzle.x, muzzle.y)), 0.0, 0.001)
	var left: Vector2 = _weapons.get_shot_origin(SHOOTER, Vector2.LEFT)
	assert_almost_eq(left.distance_to(hand + Vector2(-muzzle.x, muzzle.y)), 0.0, 0.001, "espejo")
	assert_lt(right.y, hand.y, "el canon queda por encima de la mano")
	assert_lt(left.y, hand.y)
	assert_false(
		_weapons.get_shot_origin(OTHER, Vector2.RIGHT).is_finite(),
		"sin arma no hay origen",
	)

# --- El host valida ---


func test_a_valid_shot_spends_one_round_and_is_announced() -> void:
	_send(HOST, _fire_up())
	assert_eq(_discarded.size(), 0)
	assert_eq(_shots.size(), 1)
	assert_eq(_shots[0].ammo, 14, "municion absoluta")
	assert_eq(_shots[0].player_id, SHOOTER)
	assert_eq(_shots[0].victim_id, WeaponMessages.NO_PLAYER)
	assert_false(_shots[0].reflected)
	assert_false(_shots[0].impact, "al aire no da en nada")
	assert_eq(_weapons.get_ammo(_weapon_id), 14)
	assert_eq(_weapons.get_held_view(SHOOTER).ammo, 14)
	assert_eq(AmmoHud.get_ammo_text(_weapons, SHOOTER), "14", "el numero junto a su panel del HUD")
	assert_eq(AmmoHud.get_ammo_text(_weapons, OTHER), "", "quien no lleva arma no tiene numero")
	assert_eq(_hits.size(), 0)
	assert_eq(_weapons.shots_seen, 1)
	assert_eq(_weapons.get_shot_fx().tracers_shown, 1, "se dibuja el trazo")
	assert_eq(_weapons.get_shot_fx().flashes_shown, 1)


func test_fifteen_shots_empty_the_magazine_and_the_next_is_discarded() -> void:
	for index: int in 15:
		_weapons.get_record_for_tests(_weapon_id).fire_allowed_ms = 0
		_send(HOST, _fire_up())
		assert_eq(_weapons.get_ammo(_weapon_id), 14 - index)
	assert_eq(_shots.size(), 15)
	_weapons.get_record_for_tests(_weapon_id).fire_allowed_ms = 0
	_send(HOST, _fire_up())
	assert_eq(_shots.size(), 15, "sin balas no sale")
	assert_eq(_discarded, [WeaponAuthority.Discard.NO_AMMO])
	assert_eq(_weapons.get_ammo(_weapon_id), 0)


func test_faster_than_the_fire_rate_is_discarded() -> void:
	_send(HOST, _fire_up())
	_send(HOST, _fire_up())
	_send(HOST, _fire_up())
	assert_eq(_shots.size(), 1)
	assert_eq(_discarded, [WeaponAuthority.Discard.FIRE_RATE, WeaponAuthority.Discard.FIRE_RATE])
	assert_eq(_weapons.get_ammo(_weapon_id), 14)
	# Pasada la cadencia (menos lo que se perdona) vuelve a valer.
	var record: WeaponAuthority.Record = _weapons.get_record_for_tests(_weapon_id)
	record.fire_allowed_ms = NetManager.now_ms() + WeaponAuthority.FIRE_RATE_TOLERANCE_MS - 5
	_send(HOST, _fire_up())
	assert_eq(_shots.size(), 2)


func test_forged_shots_are_discarded_and_counted() -> void:
	var fire: WeaponMessages.Fire = _fire_up()
	fire.player_id = OTHER
	fire.life_id = _spawner.get_life_id(OTHER)
	_send(HOST, fire)
	assert_eq(_discarded, [WeaponAuthority.Discard.NOT_HOLDER], "no la lleva")
	fire = _fire_up()
	fire.origin += Vector2(300.0, 0.0)
	_send(HOST, fire)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.ORIGIN, "origen a 300 px de su mano")
	fire = _fire_up()
	fire.direction = Vector2.ZERO
	_send(HOST, fire)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.BAD_DIRECTION)
	fire = _fire_up()
	fire.victim_id = OTHER
	fire.victim_life = _spawner.get_life_id(OTHER)
	fire.distance = 200.0
	_send(HOST, fire)
	assert_eq(
		_discarded[-1],
		WeaponAuthority.Discard.VICTIM_FAR,
		"dispara hacia arriba y dice dar al de al lado",
	)
	fire = _fire_at(OTHER)
	fire.distance = 900.0
	_send(HOST, fire)
	assert_eq(
		_discarded[-1],
		WeaponAuthority.Discard.VICTIM_FAR,
		"dice haberle dado 700 px mas alla",
	)
	fire = _fire_at(OTHER)
	fire.victim_id = SHOOTER
	_send(HOST, fire)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.VICTIM_FAR, "a si mismo")
	_send(REMOTE, _fire_up())
	assert_eq(_discarded[-1], WeaponAuthority.Discard.NOT_OWNER)
	fire = _fire_up()
	fire.life_id += 1
	_send(HOST, fire)
	assert_eq(_discarded[-1], WeaponAuthority.Discard.PLAYER_LIFE)
	NetManager.request_received.emit(HOST, Protocol.Request.WEAPON_FIRE, PackedByteArray([9, 9]))
	assert_eq(_discarded[-1], WeaponAuthority.Discard.MALFORMED)
	assert_eq(_shots.size(), 0, "ninguna salio")
	assert_eq(_weapons.get_ammo(_weapon_id), 15)
	assert_eq(_hits.size(), 0)


## Al tirador de otro PC el host lo DIBUJA con retraso (0.1 s o mas). Si acaba de teletransportarse
## (blink, 200 px) su mano dibujada queda a mas de la tolerancia de donde ya esta: el origen del
## disparo se comprueba tambien contra el ultimo snapshot que mando, que ya lo trae en su sitio.
func test_a_remote_shooter_is_checked_against_its_newest_snapshot() -> void:
	var gun_id: int = _weapons.host_spawn_weapon(
		PISTOL,
		Vector2(-190.0, -30.0),
		NetManager.now_ms(),
	)
	_weapons._physics_process(0.0)
	NetManager.request_received.emit(
		REMOTE,
		Protocol.Request.WEAPON_PICKUP,
		WeaponMessages.encode_pickup_request(
			REMOTE_PLAYER,
			_spawner.get_life_id(REMOTE_PLAYER),
			gun_id,
		),
	)
	assert_eq(
		_weapons.get_holder(gun_id),
		REMOTE_PLAYER,
		"el jugador del otro PC lleva una pistola",
	)
	var relay: RagdollRelay = _root.get_node("RagdollRelay") as RagdollRelay
	var driver: PuppetDriver = relay.get_driver(REMOTE_PLAYER)
	assert_not_null(driver, "el jugador del otro PC es un titere aqui")
	# Su dueno se teletransporta 300 px: llega el snapshot, pero el titere aun no se ha movido.
	var drawn_hand: Vector2 = _weapons.get_hand_position(REMOTE_PLAYER)
	var jumped: RagdollCodec.Snapshot = RagdollCodec.Snapshot.new()
	jumped.valid = true
	jumped.player_id = REMOTE_PLAYER
	jumped.life_id = _spawner.get_life_id(REMOTE_PLAYER)
	jumped.time_ms = NetManager.now_ms() & RagdollCodec.TIME_MASK
	jumped.teleport_seq = 1
	jumped.pose = StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, Vector2(100.0, -56.0))
	assert_true(driver.push(jumped), "el snapshot nuevo entra")
	var new_hand: Vector2 = HeldWeapon.get_hand(jumped.pose, SpawnManager.CONFIG)
	assert_almost_eq(_weapons.get_hand_position(REMOTE_PLAYER), drawn_hand, Vector2(0.01, 0.01))
	assert_gt(new_hand.distance_to(drawn_hand), WeaponAuthority.FIRE_ORIGIN_TOLERANCE)
	# Dispara desde su mano nueva: vale.
	var fire: WeaponMessages.Fire = _remote_fire_from(gun_id, new_hand, 1)
	_send(REMOTE, fire)
	assert_eq(_discarded.size(), 0, "desde su mano del ultimo snapshot, el disparo vale")
	assert_eq(_shots.size(), 1)
	assert_eq(_weapons.get_ammo(gun_id), 14)
	# Desde donde el host todavia lo dibuja, tambien (el snapshot pudo adelantarse al disparo).
	_weapons.get_record_for_tests(gun_id).fire_allowed_ms = 0
	_send(REMOTE, _remote_fire_from(gun_id, drawn_hand, 2))
	assert_eq(_discarded.size(), 0, "desde su mano dibujada, tambien")
	assert_eq(_shots.size(), 2)
	# Lejos de las dos, no.
	_weapons.get_record_for_tests(gun_id).fire_allowed_ms = 0
	_send(REMOTE, _remote_fire_from(gun_id, new_hand + Vector2(300.0, 0.0), 3))
	assert_eq(_discarded, [WeaponAuthority.Discard.ORIGIN], "a 300 px de las dos manos")
	assert_eq(_shots.size(), 2)


func test_a_shot_that_hits_adds_six_percent_through_the_usual_steps() -> void:
	_send(HOST, _fire_at(OTHER))
	assert_eq(_shots.size(), 1)
	assert_eq(_shots[0].victim_id, OTHER)
	assert_true(_shots[0].impact)
	assert_eq(_hits.size(), 1)
	assert_eq(_hits[0].source, Protocol.HitSource.SHOT)
	assert_eq(_hits[0].attack_id, PISTOL)
	assert_eq(_hits[0].attacker_id, SHOOTER)
	assert_eq(_hits[0].damage_tenths, SHOT_TENTHS)
	assert_eq(_hits[0].facing, 1, "la victima sale hacia donde iba la bala")
	assert_eq(MatchState.get_percent_tenths(OTHER), 0, "el % no cambia hasta el paso 4")
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(OTHER), SHOT_TENTHS)
	assert_true(_spawner.get_stickman(OTHER).is_stunned(), "la victima reacciona")
	assert_eq(_weapons.shot_hits_opened, 1)


func test_a_victim_of_another_life_does_not_void_the_shot() -> void:
	var fire: WeaponMessages.Fire = _fire_at(OTHER)
	fire.victim_life += 1
	_send(HOST, fire)
	assert_eq(_discarded.size(), 0)
	assert_eq(_shots.size(), 1, "la bala sale")
	assert_eq(_shots[0].victim_id, WeaponMessages.NO_PLAYER, "pero no da a nadie")
	assert_eq(_hits.size(), 0)
	assert_eq(_weapons.get_ammo(_weapon_id), 14)

# --- Escudo ---


func test_a_shield_facing_the_shooter_reflects_the_shot() -> void:
	var defender: Stickman = _spawner.get_stickman(OTHER)
	_raise_shield(defender, Vector2.LEFT)
	_send(HOST, _fire_at(OTHER))
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.REFLECTED)
	assert_eq(MatchState.get_percent_tenths(OTHER), 0, "ni dano")
	assert_false(defender.is_stunned(), "ni empujon")
	assert_eq(_combat.host_get_parry_lock_until_ms(SHOOTER), 0, "al tirador no se le castiga")
	# En su siguiente tick el host lanza la bala de vuelta (sin fisica aqui no alcanza a nadie).
	_weapons._physics_process(0.0)
	assert_eq(_shots.size(), 2)
	assert_true(_shots[1].reflected)
	assert_eq(_shots[1].player_id, OTHER, "la devuelve el del escudo")
	assert_almost_eq(
		_shots[1].direction.distance_to(-_shots[0].direction),
		0.0,
		0.0001,
		"por la misma linea, hacia atras",
	)
	assert_lt(_shots[1].direction.x, 0.0)
	assert_eq(_shots[1].ammo, 14, "una bala devuelta no gasta municion")
	assert_eq(_weapons.get_ammo(_weapon_id), 14)
	assert_eq(_weapons.reflected_seen, 1)
	assert_eq(_weapons.get_shot_fx().tracers_shown, 2)
	assert_eq(_weapons.get_shot_fx().flashes_shown, 1, "la bala devuelta no lleva fogonazo")


func test_a_shield_facing_away_lets_the_shot_in() -> void:
	_raise_shield(_spawner.get_stickman(OTHER), Vector2.RIGHT)
	_send(HOST, _fire_at(OTHER))
	_combat._physics_process(0.0)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(OTHER), SHOT_TENTHS)


func test_a_reflected_bullet_is_not_reflected_again() -> void:
	# Una bala devuelta que da en otro escudo se queda ahi: PARRIED, no REFLECTED.
	var defender: Stickman = _spawner.get_stickman(OTHER)
	_raise_shield(defender, Vector2.LEFT)
	var spec: CombatAuthority.HitSpec = CombatAuthority.HitSpec.new()
	spec.attacker_id = SHOOTER
	spec.victim_id = OTHER
	spec.victim_life = _spawner.get_life_id(OTHER)
	spec.source = Protocol.HitSource.REFLECTED_SHOT
	spec.source_id = PISTOL
	spec.seq = 1
	spec.hit_position = defender.get_center()
	spec.damage = 6.0
	assert_gt(_combat.host_open_hit(spec), 0)
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.PARRIED)
	_weapons._physics_process(0.0)
	assert_eq(_shots.size(), 0, "nada vuelve a salir")


func test_reflected_is_only_accepted_for_shots() -> void:
	# Un cliente que responde REFLECTED a un arma lanzada: no vale, decide el plazo.
	var spec: CombatAuthority.HitSpec = CombatAuthority.HitSpec.new()
	spec.attacker_id = SHOOTER
	spec.victim_id = REMOTE_PLAYER
	spec.victim_life = _spawner.get_life_id(REMOTE_PLAYER)
	spec.source = Protocol.HitSource.THROWN_WEAPON
	spec.damage = 9.0
	var hit_id: int = _combat.host_open_hit(spec)
	NetManager.request_received.emit(
		REMOTE,
		Protocol.Request.HIT_RESULT,
		Protocol.encode_hit_result(hit_id, Protocol.HitResult.REFLECTED),
	)
	assert_eq(_commits.size(), 0)
	assert_eq(_combat.ignored_answers, 1)
	# A un disparo si: el dueno de la victima (otro peer) dice que su escudo lo devolvio.
	var fire: WeaponMessages.Fire = _fire_at(REMOTE_PLAYER)
	_send(HOST, fire)
	NetManager.request_received.emit(
		REMOTE,
		Protocol.Request.HIT_RESULT,
		Protocol.encode_hit_result(_hits[-1].hit_id, Protocol.HitResult.REFLECTED),
	)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.REFLECTED)

# --- Sonidos ---


func test_pistol_sounds_are_short_and_quiet() -> void:
	for sound: StringName in [SfxLibrary.PISTOL_SHOT, SfxLibrary.PISTOL_CLICK]:
		assert_true(SfxLibrary.has_sound(sound))
		var recipe: SfxSynth.Recipe = SfxLibrary.get_recipe(sound)
		assert_lte(recipe.peak, 0.5, "%s: pico <= 0.5" % sound)
		assert_lte(recipe.get_duration_ms(), 80.0, "%s es corto" % sound)
		assert_gte(recipe.get_duration_ms(), SfxLibrary.MIN_DURATION_MS)
		var samples: PackedFloat32Array = SfxSynth.render_samples(recipe, 1)
		assert_almost_eq(SfxSynth.get_peak(samples), recipe.peak, 0.001)

# --- Ayudas ---


func _send(sender: int, fire: WeaponMessages.Fire) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.WEAPON_FIRE,
		WeaponMessages.encode_fire_request(fire),
	)


## Un disparo valido del tirador, hacia arriba: no da a nadie.
func _fire_up() -> WeaponMessages.Fire:
	_seq += 1
	var fire: WeaponMessages.Fire = WeaponMessages.Fire.new()
	fire.player_id = SHOOTER
	fire.life_id = _spawner.get_life_id(SHOOTER)
	fire.weapon_id = _weapon_id
	fire.shot_seq = _seq
	fire.direction = Vector2.UP
	fire.origin = _weapons.get_shot_origin(SHOOTER, fire.direction)
	fire.distance = ContentDB.get_weapon(PISTOL).max_range
	return fire


## Un disparo al aire del jugador del otro PC, desde 20 px por encima de `hand`.
func _remote_fire_from(gun_id: int, hand: Vector2, shot_seq: int) -> WeaponMessages.Fire:
	var fire: WeaponMessages.Fire = WeaponMessages.Fire.new()
	fire.player_id = REMOTE_PLAYER
	fire.life_id = _spawner.get_life_id(REMOTE_PLAYER)
	fire.weapon_id = gun_id
	fire.shot_seq = shot_seq
	fire.direction = Vector2.UP
	fire.origin = hand + Vector2.UP * 20.0
	fire.distance = ContentDB.get_weapon(PISTOL).max_range
	return fire


## Un disparo valido del tirador que dice dar a ese jugador, apuntando a su cadera.
func _fire_at(victim_id: int) -> WeaponMessages.Fire:
	var fire: WeaponMessages.Fire = _fire_up()
	var target: Vector2 = _spawner.get_player_center(victim_id)
	fire.direction = (target - _weapons.get_hand_position(SHOOTER)).normalized()
	fire.origin = _weapons.get_shot_origin(SHOOTER, fire.direction)
	fire.direction = (target - fire.origin).normalized()
	fire.distance = fire.origin.distance_to(target)
	fire.victim_id = victim_id
	fire.victim_life = _spawner.get_life_id(victim_id)
	return fire


## Levanta el escudo de un stickman de este proceso hacia `direction` y espera a que proteja.
func _raise_shield(stickman: Stickman, direction: Vector2) -> void:
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	input.aim = direction
	input.set_held(ShieldController.BUTTON, true)
	for tick: int in 6:
		stickman._physics_process(1.0 / 120.0)
		input.end_tick()
	assert_true(stickman.is_shield_up(), "el escudo esta levantado")


func _on_shot(shot: WeaponMessages.Shot) -> void:
	_shots.append(shot)


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _on_commit(commit: Protocol.HitCommit) -> void:
	_commits.append(commit)


func _on_discarded(reason: int) -> void:
	_discarded.append(reason)
