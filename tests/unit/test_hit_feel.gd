extends GutTest
## HitFeel con un arbol minimo como el de Main (World/Players, World/Fx, SpawnManager,
## CombatAuthority, CameraRig, SfxPlayer, FxRig): que pide con cada golpe. Tres jugadores: el 0 y el 1
## son de este proceso (stickmen simulados) y el 2 es de otro peer (un titere). Los golpes se
## inyectan por las senales de CombatAuthority, que es por donde llegan.

const HOST: int = 1
const OTHER_PEER: int = 77
const ATTACKER: int = 0
const LOCAL_VICTIM: int = 1
const PUPPET_VICTIM: int = 2
const JAB_TENTHS: int = 50
const STRONG_TENTHS: int = 130
const STRONG_SECONDS: float = 0.085

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _camera: CameraRig = null
var _sfx: SfxPlayer = null
var _particles: FxParticles = null
var _feel: HitFeel = null


func before_each() -> void:
	Settings.use_memory()
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_root = Node.new()
	_root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	_root.add_child(world)
	for slot: String in ["Players", "Fx"]:
		var node: Node2D = Node2D.new()
		node.name = slot
		world.add_child(node)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	_camera = CameraRig.new()
	_camera.name = "CameraRig"
	_root.add_child(_camera)
	_sfx = SfxPlayer.create(_spawner)
	_root.add_child(_sfx)
	var rig: FxRig = FxRig.create(_spawner, null)
	_root.add_child(rig)
	_feel = HitFeel.new()
	_root.add_child(_feel)
	add_child_autofree(_root)
	_particles = rig.get_particles()
	_particles.set_seed(5)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	PlayerRegistry.host_add_player(OTHER_PEER, 0, 2)
	_spawner.host_spawn_player(ATTACKER, Vector2(0.0, -56.0))
	_spawner.host_spawn_player(LOCAL_VICTIM, Vector2(50.0, -56.0))
	_spawner.host_spawn_player(PUPPET_VICTIM, Vector2(100.0, -56.0))
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()
	Settings.use_memory()


func _hit(
	victim_id: int,
	attack_seq: int,
	damage_tenths: int,
	flinch: bool = false,
) -> Protocol.HitEvent:
	var hit: Protocol.HitEvent = Protocol.HitEvent.new()
	hit.valid = true
	hit.hit_id = attack_seq
	hit.attacker_id = ATTACKER
	hit.victim_id = victim_id
	hit.victim_life = _spawner.get_life_id(victim_id)
	hit.attack_id = ContentDB.ATTACK_JAB
	if damage_tenths >= STRONG_TENTHS:
		hit.attack_id = ContentDB.ATTACK_STRONG_PUNCH
	hit.attack_seq = attack_seq
	hit.flinch = flinch
	hit.facing = 1
	hit.damage_tenths = damage_tenths
	hit.hitstun_ticks = 60
	hit.velocity = Vector2.ZERO if flinch else Vector2(300.0, -200.0)
	hit.hit_position = Vector2(40.0, -80.0)
	return hit


func _proposal(victim_id: int, attack_seq: int, attack_id: int) -> HitProposal:
	var proposal: HitProposal = HitProposal.new()
	proposal.attacker_id = ATTACKER
	proposal.attacker_life = _spawner.get_life_id(ATTACKER)
	proposal.victim_id = victim_id
	proposal.victim_life = _spawner.get_life_id(victim_id)
	proposal.attack_id = attack_id
	proposal.attack_seq = attack_seq
	proposal.hit_position = Vector2(40.0, -80.0)
	proposal.facing = 1
	return proposal


func _view_of(player_id: int) -> StickmanView:
	return HitFeel.get_view(_spawner.get_player_node(player_id))


func test_rules_follow_the_plan_numbers() -> void:
	assert_false(HitFeel.is_heavy(7.9, false))
	assert_true(HitFeel.is_heavy(8.0, false))
	assert_false(HitFeel.is_heavy(13.0, true), "un flinch nunca es un golpe fuerte")
	assert_eq(HitFeel.get_hitstop_seconds(5.0), 0.0, "el jab no tiene pausa")
	assert_eq(HitFeel.get_hitstop_seconds(13.0, true), 0.0)
	assert_almost_eq(HitFeel.get_hitstop_seconds(8.0), 0.06, 0.0001)
	assert_almost_eq(HitFeel.get_hitstop_seconds(13.0), STRONG_SECONDS, 0.0001, "el golpe fuerte")
	assert_almost_eq(HitFeel.get_hitstop_seconds(20.0), 0.12, 0.0001)
	assert_almost_eq(HitFeel.get_hitstop_seconds(99.0), 0.12, 0.0001, "con tope")
	assert_eq(HitFeel.get_trauma(5.0), 0.0)
	assert_almost_eq(HitFeel.get_trauma(13.0), 0.35, 0.0001)
	assert_almost_eq(HitFeel.get_trauma(99.0), HitFeel.TRAUMA_MAX, 0.0001)
	var last_seconds: float = 0.0
	var last_trauma: float = 0.0
	for step: int in 200:
		var damage: float = step * 0.25
		assert_gte(HitFeel.get_hitstop_seconds(damage), last_seconds, "dano %s" % damage)
		assert_gte(HitFeel.get_trauma(damage), last_trauma, "dano %s" % damage)
		last_seconds = HitFeel.get_hitstop_seconds(damage)
		last_trauma = HitFeel.get_trauma(damage)
	assert_eq(HitFeel.get_spark_kind(5.0, false), FxParticles.KIND_HIT_LIGHT)
	assert_eq(HitFeel.get_spark_kind(13.0, false), FxParticles.KIND_HIT_HEAVY)
	assert_eq(HitFeel.get_spark_kind(13.0, true), FxParticles.KIND_HIT_LIGHT)
	assert_eq(HitFeel.get_contact_sound(13.0, false), SfxLibrary.HIT_HEAVY)
	assert_eq(HitFeel.get_contact_sound(5.0, false), SfxLibrary.HIT_LIGHT)
	# La clave distingue atacante, numero de ataque y victima.
	var keys: Dictionary[int, bool] = { }
	for attacker: int in 4:
		for victim: int in 4:
			for seq: int in [1, 2, 255, 256, 65535]:
				keys[HitFeel.make_key(attacker, seq, victim)] = true
	assert_eq(keys.size(), 4 * 4 * 5)


func test_it_takes_over_the_hit_sounds_from_sfx_player() -> void:
	assert_false(_sfx.knockback_sounds_enabled, "el apano de SfxPlayer queda apagado")
	_spawner.get_stickman(LOCAL_VICTIM).knocked_back.emit(Vector2(900.0, -500.0))
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 0, "un knockback suelto ya no suena")
	assert_eq(_particles.get_total_bursts(), 0)


func test_a_light_hit_is_sparks_a_splat_and_a_sound_and_nothing_else() -> void:
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 1, JAB_TENTHS))
	assert_eq(_feel.sparks_light, 1)
	assert_eq(_particles.get_burst_count(FxParticles.KIND_HIT_LIGHT), 1)
	assert_eq(_particles.get_burst_count(FxParticles.KIND_SPLAT), 1, "una rafaga de manchas (P6b)")
	assert_eq(
		_particles.get_live_count(),
		FxParticles.HIT_LIGHT_SPARKS + FxParticles.SPLAT_COUNT,
		"5 chispas y las manchas",
	)
	assert_almost_eq(
		_particles.get_particle_position(0),
		Vector2(40.0, -80.0),
		Vector2(0.01, 0.01),
		"salen donde dio el golpe",
	)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_LIGHT), 1)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 0)
	assert_eq(_feel.victim_holds.size() + _feel.attacker_holds.size(), 0, "sin pausa")
	assert_false(_view_of(LOCAL_VICTIM).is_holding())
	assert_false(_view_of(LOCAL_VICTIM).is_flashing())
	assert_eq(_camera.get_trauma(), 0.0, "sin sacudida")
	# Un golpe fuerte que llega como flinch tambien es flojo.
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 2, STRONG_TENTHS, true))
	assert_eq(_feel.sparks_light, 2)
	assert_eq(_feel.sparks_heavy, 0)
	assert_eq(_camera.get_trauma(), 0.0)
	assert_eq(_feel.describe(), "chispas 2+0 sonidos 2+0 pausas 0/0 destellos 0 sacudidas 0")


func test_a_heavy_hit_holds_both_views_flashes_and_shakes() -> void:
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 1, STRONG_TENTHS))
	assert_eq(_feel.sparks_heavy, 1)
	assert_eq(_particles.get_burst_count(FxParticles.KIND_HIT_HEAVY), 1)
	# Y, desde P6b, dos rafagas de manchas del color de la victima.
	assert_eq(_feel.splats, 2)
	assert_eq(_particles.get_burst_count(FxParticles.KIND_SPLAT), 2)
	assert_eq(
		_particles.get_live_count(),
		FxParticles.HIT_HEAVY_SPARKS + FxParticles.HIT_HEAVY_FLASHES + 2 * FxParticles.SPLAT_COUNT,
	)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 1)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_LIGHT), 0)
	assert_true(_view_of(LOCAL_VICTIM).is_holding(), "la victima se clava")
	assert_true(_view_of(ATTACKER).is_holding(), "y el atacante")
	assert_false(_view_of(PUPPET_VICTIM).is_holding(), "nadie mas")
	assert_almost_eq(_view_of(LOCAL_VICTIM).get_hold_left(), STRONG_SECONDS, 0.0001)
	assert_almost_eq(_view_of(ATTACKER).get_hold_left(), STRONG_SECONDS, 0.0001)
	assert_true(_view_of(LOCAL_VICTIM).is_flashing(), "destello en la victima")
	assert_false(_view_of(ATTACKER).is_flashing(), "y solo en ella")
	assert_almost_eq(_camera.get_trauma(), 0.35, 0.0001)
	assert_eq(Array(_feel.victim_holds).size(), 1)
	assert_almost_eq(_feel.victim_holds[0], STRONG_SECONDS, 0.0001)
	assert_almost_eq(_feel.attacker_holds[0], STRONG_SECONDS, 0.0001)
	assert_almost_eq(_feel.hold_damages[0], 13.0, 0.0001)
	# Los cuerpos no se han tocado: la pausa es solo de dibujo.
	assert_false(_spawner.get_stickman(LOCAL_VICTIM).is_stunned())
	assert_eq(MatchState.get_percent_tenths(LOCAL_VICTIM), 0)


func test_shake_from_hits_never_passes_the_cap() -> void:
	for seq: int in 5:
		_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, seq + 1, 400))
	assert_eq(_feel.trauma_adds.size(), 5)
	assert_almost_eq(_camera.get_trauma(), HitFeel.TRAUMA_MAX, 0.0001)
	assert_almost_eq(_feel.peak_trauma, HitFeel.TRAUMA_MAX, 0.0001)
	for added: float in _feel.trauma_adds:
		assert_lte(added, HitFeel.TRAUMA_MAX + 0.0001)
	# Lo que ya traia la camara de otra cosa no se recorta, pero un golpe no suma encima.
	_camera.add_trauma(0.4)
	var before: float = _camera.get_trauma()
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 9, STRONG_TENTHS))
	assert_almost_eq(_camera.get_trauma(), before, 0.0001)


func test_a_predicted_contact_is_not_repeated_when_confirmed() -> void:
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 7, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_feel.predicted, 1)
	assert_eq(_feel.sparks_heavy, 1, "el contacto sale con la propuesta")
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 1)
	assert_eq(_feel.get_open_prediction_count(), 1)
	assert_false(_view_of(LOCAL_VICTIM).is_holding(), "la pausa espera a la confirmacion")
	assert_eq(_camera.get_trauma(), 0.0)
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 7, STRONG_TENTHS))
	assert_eq(_feel.deduped, 1)
	assert_eq(_feel.sparks_heavy, 1, "una sola rafaga por golpe")
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 1, "y un solo sonido")
	assert_eq(_particles.get_burst_count(FxParticles.KIND_HIT_HEAVY), 1)
	assert_eq(_feel.get_open_prediction_count(), 0)
	assert_true(_view_of(LOCAL_VICTIM).is_holding(), "la pausa si llega")
	assert_gt(_camera.get_trauma(), 0.0)
	# Otro ataque (o el mismo contra otra victima) es otro golpe.
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 8, STRONG_TENTHS))
	_combat.hit_confirmed.emit(_hit(PUPPET_VICTIM, 7, STRONG_TENTHS))
	assert_eq(_feel.sparks_heavy, 3)
	assert_eq(_feel.deduped, 1)


func test_predicted_size_follows_the_attack_and_the_percent() -> void:
	# Un jab a alguien al 0 % es un flinch; a alguien al 100 %, lanza: flojo las dos veces.
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 1, ContentDB.ATTACK_JAB))
	MatchState.host_set_percent(LOCAL_VICTIM, 100.0)
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 2, ContentDB.ATTACK_JAB))
	assert_eq(_feel.sparks_light, 2)
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 3, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_feel.sparks_heavy, 1)
	# Un ataque que no existe no se adelanta.
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 4, 99))
	assert_eq(_feel.predicted, 3)


func test_nothing_is_predicted_outside_the_round() -> void:
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, MatchState.NO_LEVEL)
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 1, ContentDB.ATTACK_JAB))
	assert_eq(_feel.predicted, 0)
	assert_eq(_particles.get_total_bursts(), 0)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_LIGHT), 0)


func test_nothing_is_predicted_against_an_invincible_victim() -> void:
	# El host anuncia la invencibilidad de quien reaparece (MatchReferee): la conocen todos.
	var life: int = _spawner.get_life_id(LOCAL_VICTIM)
	MatchState.host_announce_invincible(LOCAL_VICTIM, life, NetManager.now_ms() + 60000)
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 1, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_feel.predicted, 0, "el host lo va a descartar: no se adelanta nada")
	assert_eq(_feel.skipped_invincible, 1)
	assert_eq(_feel.get_open_prediction_count(), 0)
	assert_eq(_particles.get_total_bursts(), 0)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 0)
	# A otra victima, que no es invencible, si.
	_combat.hit_proposed.emit(_proposal(PUPPET_VICTIM, 1, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_feel.predicted, 1)
	# Y a la misma en cuanto se le acaba.
	MatchState.host_announce_invincible(LOCAL_VICTIM, life, 1)
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 2, ContentDB.ATTACK_STRONG_PUNCH))
	assert_eq(_feel.predicted, 2)
	assert_eq(_feel.skipped_invincible, 1)


func test_a_hit_to_another_life_does_nothing() -> void:
	var hit: Protocol.HitEvent = _hit(LOCAL_VICTIM, 1, STRONG_TENTHS)
	_spawner.host_spawn_player(LOCAL_VICTIM, Vector2(50.0, -56.0))
	_combat.hit_confirmed.emit(hit)
	assert_eq(_feel.stale_hits, 1)
	assert_eq(_feel.get_spark_count(), 0)
	assert_eq(_feel.get_contact_sound_count(), 0)
	assert_false(_view_of(LOCAL_VICTIM).is_holding(), "la vida nueva no se clava")
	assert_false(_view_of(ATTACKER).is_holding())
	assert_eq(_camera.get_trauma(), 0.0)


func test_a_new_life_forgets_the_predictions_of_the_old_one() -> void:
	_combat.hit_proposed.emit(_proposal(LOCAL_VICTIM, 1, ContentDB.ATTACK_JAB))
	assert_eq(_feel.get_open_prediction_count(), 1)
	# El atacante reaparece: su numero de ataque vuelve a 1 y ese 1 es otro golpe.
	_spawner.host_spawn_player(ATTACKER, Vector2(0.0, -56.0))
	assert_eq(_feel.get_open_prediction_count(), 0)
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 1, JAB_TENTHS))
	assert_eq(_feel.deduped, 0)
	assert_eq(_feel.sparks_light, 2)


func test_a_puppet_victim_holds_when_its_puppet_shows_the_hit() -> void:
	var other: StickmanPuppet = _spawner.get_player_node(PUPPET_VICTIM) as StickmanPuppet
	_combat.hit_confirmed.emit(_hit(PUPPET_VICTIM, 1, STRONG_TENTHS))
	assert_eq(_feel.sparks_heavy, 1, "las chispas y la sacudida no esperan")
	assert_gt(_camera.get_trauma(), 0.0)
	assert_true(_view_of(ATTACKER).is_holding(), "ni la pausa del atacante")
	assert_eq(_feel.get_pending_hold_count(), 1)
	_feel._process(0.0)
	assert_false(_view_of(PUPPET_VICTIM).is_holding(), "el titere aun no ensena el golpe")
	assert_eq(_feel.victim_holds.size(), 0)
	other.set_flags(RagdollCodec.Flag.HITSTUN)
	_feel._process(0.0)
	assert_true(_view_of(PUPPET_VICTIM).is_holding(), "se clava cuando pasa a aturdido")
	assert_true(_view_of(PUPPET_VICTIM).is_flashing())
	assert_eq(_feel.victim_holds.size(), 1)
	assert_eq(_feel.get_pending_hold_count(), 0)
	assert_eq(_feel.dropped_holds, 0)


func test_a_puppet_already_stunned_holds_by_its_clock() -> void:
	var other: StickmanPuppet = _spawner.get_player_node(PUPPET_VICTIM) as StickmanPuppet
	other.set_flags(RagdollCodec.Flag.HITSTUN)
	_combat.hit_confirmed.emit(_hit(PUPPET_VICTIM, 1, STRONG_TENTHS))
	assert_false(_view_of(PUPPET_VICTIM).is_holding())
	# Sin conductor (aqui no hay RagdollRelay) su reloj es la hora de red: ya toca.
	_feel._process(0.0)
	assert_true(_view_of(PUPPET_VICTIM).is_holding())
	assert_eq(_feel.victim_holds.size(), 1)


func test_a_victim_that_leaves_during_the_wait_or_the_hold_is_no_problem() -> void:
	_combat.hit_confirmed.emit(_hit(PUPPET_VICTIM, 1, STRONG_TENTHS))
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 2, STRONG_TENTHS))
	assert_eq(_feel.get_pending_hold_count(), 1)
	assert_true(_view_of(LOCAL_VICTIM).is_holding())
	_spawner.host_despawn_player(PUPPET_VICTIM)
	_spawner.host_despawn_player(LOCAL_VICTIM)
	assert_eq(_feel.get_pending_hold_count(), 0)
	assert_eq(_feel.dropped_holds, 1)
	await wait_physics_frames(4)
	assert_eq(_feel.victim_holds.size(), 1)
	# Y un golpe que llegue despues, a quien ya no esta, tampoco hace nada.
	_combat.hit_confirmed.emit(_hit(LOCAL_VICTIM, 3, STRONG_TENTHS))
	assert_eq(_feel.stale_hits, 1)


func test_each_attack_of_a_local_stickman_whooshes_once_and_quietly() -> void:
	var stickman: Stickman = _spawner.get_stickman(ATTACKER)
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	await wait_physics_frames(3)
	assert_eq(_feel.whooshes, 0)
	input.set_held(&"attack", true)
	await wait_physics_frames(2)
	input.end_tick()
	input.set_held(&"attack", false)
	await wait_physics_frames(2)
	input.end_tick()
	assert_eq(stickman.get_attack_seq(), 1, "el ataque se disparo")
	assert_eq(_feel.whooshes, 1)
	assert_eq(_sfx.get_request_count(SfxLibrary.PUNCH_WHOOSH), 1)
	await wait_physics_frames(30)
	assert_eq(_feel.whooshes, 1, "una vez por ataque")
	assert_lt(HitFeel.WHOOSH_VOLUME_DB, -6.0, "bastante mas flojo que su volumen normal")
	var quiet: bool = false
	for voice: Node in _sfx.get_children():
		var player: AudioStreamPlayer = voice as AudioStreamPlayer
		if player != null and player.stream == _sfx.get_stream(SfxLibrary.PUNCH_WHOOSH):
			quiet = is_equal_approx(player.volume_db, HitFeel.WHOOSH_VOLUME_DB)
	assert_true(quiet, "sale por una voz con el volumen bajado")
	# La voz siguiente vuelve a su volumen normal.
	# Un sonido ocupa como mucho MAX_SAME_SOUND voces: para repasar todas, sonidos distintos.
	for index: int in SfxPlayer.POOL_SIZE:
		_sfx.play(SfxLibrary.NAMES[index])
	for voice: Node in _sfx.get_children():
		var player: AudioStreamPlayer = voice as AudioStreamPlayer
		if player != null:
			assert_eq(player.volume_db, 0.0)


func _trap_hit(attack_id: int, attack_seq: int) -> Protocol.HitEvent:
	var hit: Protocol.HitEvent = _hit(LOCAL_VICTIM, attack_seq, STRONG_TENTHS)
	hit.attacker_id = -1
	hit.attack_id = attack_id
	return hit


func test_a_trap_hit_sounds_like_its_trap_and_not_like_a_punch() -> void:
	var expected: Dictionary[int, StringName] = {
		TrapAuthority.ATTACK_SPIKES: SfxTraps.SPIKES,
		TrapAuthority.ATTACK_LAVA: SfxTraps.LAVA,
		TrapAuthority.ATTACK_SAW: SfxTraps.SAW,
		TrapAuthority.ATTACK_LASER: SfxTraps.LASER_HIT,
		TrapAuthority.ATTACK_SWEEP_LASER: SfxTraps.LASER_HIT,
		TrapAuthority.ATTACK_PENDULUM: SfxTraps.PENDULUM_HIT,
	}
	var seq: int = 100
	for attack_id: int in expected:
		seq += 1
		var before: int = _sfx.get_request_count(expected[attack_id])
		_combat.hit_confirmed.emit(_trap_hit(attack_id, seq))
		assert_eq(_sfx.get_request_count(expected[attack_id]), before + 1, "trampa %d" % attack_id)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 0, "ninguno suena a golpe fuerte")
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_LIGHT), 0)
	assert_eq(_feel.sounds_trap, expected.size())
	assert_eq(_feel.sounds_heavy + _feel.sounds_light, 0, "ni cuenta como golpe de puno")
	assert_eq(_feel.get_contact_sound_count(), expected.size())


func test_the_crusher_keeps_the_generic_heavy_hit_because_it_thuds_when_it_closes() -> void:
	_combat.hit_confirmed.emit(_trap_hit(TrapAuthority.ATTACK_CRUSHER, 200))
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 1)
	assert_eq(_feel.sounds_trap, 0)


func test_a_sword_and_a_spear_swing_with_their_own_sounds() -> void:
	var stickman: Stickman = _spawner.get_stickman(ATTACKER)
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	var expected: Dictionary[int, StringName] = {
		ContentDB.WEAPON_SWORD: SfxGuns.SWORD_SWING,
		ContentDB.WEAPON_SPEAR: SfxGuns.SPEAR_THRUST,
	}
	for weapon_id: int in expected:
		stickman.set_held_weapon(ContentDB.get_weapon(weapon_id))
		await wait_physics_frames(3)
		var attacks_before: int = stickman.get_attack_seq()
		input.set_held(&"attack", true)
		await wait_physics_frames(2)
		input.end_tick()
		input.set_held(&"attack", false)
		await wait_physics_frames(2)
		input.end_tick()
		assert_gt(stickman.get_attack_seq(), attacks_before, "el ataque se disparo")
		assert_eq(_sfx.get_request_count(expected[weapon_id]), 1, "suena %s" % expected[weapon_id])
		await wait_physics_frames(80)
	assert_eq(_sfx.get_request_count(SfxLibrary.PUNCH_WHOOSH), 0, "ninguno suena a puno")
