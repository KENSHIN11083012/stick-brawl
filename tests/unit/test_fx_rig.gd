extends GutTest
## FxRig enganchado a un SpawnManager de verdad: que rafagas salen solas con las senales de un
## stickman, con las apariciones y desapariciones en plena ronda y con un titere, y donde se cuelga
## cada pieza.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")

var _rig: FxRig = null
var _spawner: SpawnManager = null
var _fx_root: Node2D = null
var _particles: FxParticles = null


func before_each() -> void:
	Settings.use_memory()
	PlayerRegistry.host_clear()
	var root: Node = Node.new()
	root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	root.add_child(world)
	var players: Node2D = Node2D.new()
	players.name = "Players"
	world.add_child(players)
	_fx_root = Node2D.new()
	_fx_root.name = "Fx"
	world.add_child(_fx_root)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	root.add_child(_spawner)
	_rig = FxRig.create(_spawner, null)
	root.add_child(_rig)
	add_child_autofree(root)
	_particles = _rig.get_particles()
	_particles.set_seed(3)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()
	Settings.use_memory()


func test_pieces_hang_where_they_should() -> void:
	assert_eq(_particles.get_parent(), _fx_root, "las particulas, bajo World/Fx")
	assert_eq(_rig.get_strike_trail().get_parent(), _fx_root, "y la estela del puno (P6b)")
	assert_eq(_fx_root.get_child_count(), 2, "y no hay nada mas ahi")
	assert_not_null(_rig.get_node_or_null("Glow") as WorldEnvironment)
	assert_eq(_rig.get_backdrop().get_parent(), _rig)
	assert_false(_rig.get_backdrop().visible, "sin nivel no hay fondo")
	var layer: CanvasLayer = _rig.get_node("Overlay") as CanvasLayer
	assert_eq(layer.layer, FxRig.OVERLAY_LAYER)
	assert_eq(_rig.get_overlay().get_parent(), layer)
	assert_eq(_rig.get_environment().background_mode, Environment.BG_CANVAS)
	assert_true(_rig.is_glow_enabled())


func test_spawn_burst_reaches_the_rig_in_the_tree() -> void:
	assert_eq(FxRig.get_current(), _rig)
	var emitted: int = FxRig.spawn_burst(FxParticles.KIND_HIT_LIGHT, Vector2.ZERO, Color.RED)
	assert_gt(emitted, 0)
	assert_eq(_particles.get_burst_count(FxParticles.KIND_HIT_LIGHT), 1)
	assert_eq(FxRig.spawn_burst(&"no_existe", Vector2.ZERO, Color.RED), 0)
	# Sin FxRig en el arbol no hace nada (y no falla).
	var parent: Node = _rig.get_parent()
	parent.remove_child(_rig)
	assert_null(FxRig.get_current())
	assert_eq(FxRig.spawn_burst(FxParticles.KIND_KO, Vector2.ZERO, Color.RED), 0)
	parent.add_child(_rig)
	assert_eq(FxRig.get_current(), _rig)


func test_stickman_signals_become_bursts() -> void:
	var stickman: Stickman = _spawn_local_stickman()
	assert_eq(_particles.get_total_bursts(), 0, "aparecer en el lobby no emite nada")
	stickman.jumped.emit(false)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_JUMP), 1)
	assert_eq(_particles.get_burst_count(FxParticles.KIND_DUST), 1)
	assert_eq(_particles.get_live_count(), FxParticles.DUST_COUNT, "una bocanada pequena")
	stickman.jumped.emit(true)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_JUMP), 1, "el salto aereo no levanta polvo")
	stickman.dropped.emit()
	assert_eq(_particles.get_total_bursts(), 1, "bajar de una plataforma no emite nada")
	# Los golpes no echan nada por defecto: los pide el combate con burst.
	assert_false(_rig.knockback_bursts_enabled)
	stickman.knocked_back.emit(Vector2(900.0, -500.0))
	assert_eq(_particles.get_total_bursts(), 1, "por defecto, el knockback no echa chispas")
	assert_eq(_rig.get_auto_count(FxRig.AUTO_HIT), 0)
	# Con el apano encendido, si.
	_rig.knockback_bursts_enabled = true
	stickman.knocked_back.emit(Vector2(900.0, -500.0))
	assert_eq(_particles.get_burst_count(FxParticles.KIND_HIT_HEAVY), 1, "lanzamiento fuerte")
	stickman.knocked_back.emit(Vector2(200.0, -100.0))
	assert_eq(_particles.get_burst_count(FxParticles.KIND_HIT_LIGHT), 1, "lanzamiento flojo")
	assert_eq(_rig.get_auto_count(FxRig.AUTO_HIT), 2)
	assert_eq(_fx_root.get_child_count(), 2, "ninguna rafaga crea nodos (particulas y estela)")
	assert_string_contains(_rig.describe_auto(), "jump=1 land=0 attack=0 spawn=0 hit=2 ko=0")


func test_attack_puffs_white_smoke_at_the_fist() -> void:
	var stickman: Stickman = _spawn_local_stickman()
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	# Cada bocanada: de quien, donde, hacia donde, y donde estaba el puno en ese mismo instante.
	var puffs: Array[Array] = []
	_rig.attack_smoke_emitted.connect(
		func(player_id: int, at: Vector2, direction: Vector2) -> void:
			puffs.append([player_id, at, direction, stickman.get_fist_position()]),
	)
	await wait_physics_frames(3)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_ATTACK), 0)
	# Un toque de atacar: el ataque sale al soltar.
	input.set_held(&"attack", true)
	await wait_physics_frames(2)
	input.end_tick()
	input.set_held(&"attack", false)
	await wait_physics_frames(2)
	input.end_tick()
	assert_eq(stickman.get_attack_seq(), 1, "el ataque se disparo")
	assert_eq(_rig.get_auto_count(FxRig.AUTO_ATTACK), 0, "el humo no sale al dispararse el ataque")
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	await wait_physics_frames(jab.startup_ticks + jab.active_ticks + 2)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_ATTACK), 1, "una bocanada por ataque")
	assert_eq(_particles.get_burst_count(FxParticles.KIND_SMOKE), 1)
	assert_eq(_particles.get_total_bursts(), 1, "y nada mas")
	await wait_physics_frames(30)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_ATTACK), 1, "no se repite mientras dura el ataque")
	assert_eq(puffs.size(), 1, "y avisa una vez")
	var player_id: int = puffs[0][0]
	var at: Vector2 = puffs[0][1]
	var direction: Vector2 = puffs[0][2]
	var fist: Vector2 = puffs[0][3]
	assert_eq(player_id, 0)
	assert_almost_eq(at, fist, Vector2(0.01, 0.01), "sale en el puno que golpea")
	assert_almost_eq(direction, Vector2.RIGHT, Vector2(0.01, 0.01), "hacia donde va el ataque")
	assert_gt(_particles.get_last_burst_velocity().x, 10.0, "y deriva hacia alli")


func test_cut_attack_puffs_nothing() -> void:
	var stickman: Stickman = _spawn_local_stickman()
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	await wait_physics_frames(3)
	input.set_held(&"attack", true)
	await wait_physics_frames(2)
	input.set_held(&"attack", false)
	await wait_physics_frames(3)
	assert_eq(stickman.get_attack_seq(), 1, "el ataque se disparo")
	# Un golpe lo aturde antes de que llegue a pegar.
	stickman.apply_knockback(Vector2(200.0, -100.0), 0.3)
	await wait_physics_frames(80)
	assert_false(stickman.is_attacking())
	assert_eq(_rig.get_auto_count(FxRig.AUTO_ATTACK), 0, "un ataque cortado no echa humo")
	assert_eq(_particles.get_burst_count(FxParticles.KIND_SMOKE), 0)


func test_puppet_attack_puffs_at_the_fist_of_its_pose() -> void:
	PlayerRegistry.request_add_player(1)
	var other: StickmanPuppet = StickmanPuppet.create(CONFIG, 1, Vector2(300.0, -100.0), Color.RED)
	add_child_autofree(other)
	_rig._on_player_spawned(1, other)
	# Pose de pie con el brazo que golpea estirado hacia la derecha.
	var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(CONFIG, Vector2(300.0, -100.0))
	var upper: int = Segment.Id.UPPER_ARM_NEAR * 3
	var forearm: int = Segment.Id.FOREARM_NEAR * 3
	var shoulder: Vector2 = FxRig.get_pose_shoulder(pose)
	var upper_length: float = CONFIG.bone_lengths[Segment.Id.UPPER_ARM_NEAR]
	var forearm_length: float = CONFIG.bone_lengths[Segment.Id.FOREARM_NEAR]
	pose[upper] = shoulder.x + upper_length * 0.5
	pose[upper + 1] = shoulder.y
	pose[upper + 2] = -PI * 0.5
	pose[forearm] = shoulder.x + upper_length + forearm_length * 0.5
	pose[forearm + 1] = shoulder.y
	pose[forearm + 2] = -PI * 0.5
	other.set_pose(pose)
	var fist: Vector2 = shoulder + Vector2(upper_length + forearm_length, 0.0)
	assert_almost_eq(FxRig.get_pose_fist(pose), fist, Vector2(0.01, 0.01))
	var puffs: Array[Array] = []
	_rig.attack_smoke_emitted.connect(
		func(player_id: int, at: Vector2, direction: Vector2) -> void:
			puffs.append([player_id, at, direction]),
	)
	await wait_physics_frames(3)
	assert_eq(puffs.size(), 0, "sin atacar no hay humo")
	other.set_flags(RagdollCodec.Flag.ATTACKING)
	await wait_physics_frames(FxRig.PUPPET_SMOKE_DELAY_TICKS - 2)
	assert_eq(puffs.size(), 0, "no sale al empezar el ataque")
	await wait_physics_frames(4)
	assert_eq(puffs.size(), 1, "una bocanada al golpear")
	await wait_physics_frames(30)
	assert_eq(puffs.size(), 1, "no se repite mientras dura la marca")
	var player_id: int = puffs[0][0]
	var at: Vector2 = puffs[0][1]
	var direction: Vector2 = puffs[0][2]
	assert_eq(player_id, 1)
	assert_almost_eq(at, fist, Vector2(0.01, 0.01), "en el puno de la pose que muestra")
	assert_almost_eq(direction, Vector2.RIGHT, Vector2(0.01, 0.01), "hacia donde apunta el brazo")
	assert_eq(_rig.get_auto_count(FxRig.AUTO_ATTACK), 1)
	# Otro ataque: otra bocanada. Uno que se corta antes de golpear: ninguna.
	other.set_flags(0)
	await wait_physics_frames(2)
	other.set_flags(RagdollCodec.Flag.ATTACKING)
	await wait_physics_frames(FxRig.PUPPET_SMOKE_DELAY_TICKS + 2)
	assert_eq(puffs.size(), 2)
	other.set_flags(0)
	await wait_physics_frames(2)
	other.set_flags(RagdollCodec.Flag.ATTACKING)
	await wait_physics_frames(4)
	other.set_flags(RagdollCodec.Flag.HITSTUN)
	await wait_physics_frames(FxRig.PUPPET_SMOKE_DELAY_TICKS + 2)
	assert_eq(puffs.size(), 2, "un ataque cortado no echa humo")


func test_puppet_smoke_delay_falls_inside_the_strike() -> void:
	# La marca ATTACKING de un titere se enciende hasta 2 ticks antes o despues del inicio real.
	for id: int in [ContentDB.ATTACK_JAB, ContentDB.ATTACK_STRONG_PUNCH]:
		var attack: AttackData = ContentDB.get_attack(id)
		assert_gte(FxRig.PUPPET_SMOKE_DELAY_TICKS - 2, attack.startup_ticks, attack.display_name)
		assert_lt(
			FxRig.PUPPET_SMOKE_DELAY_TICKS + 2,
			attack.startup_ticks + attack.active_ticks,
			attack.display_name,
		)


func test_running_kicks_dust_and_turning_and_stopping_do_not() -> void:
	# De pie sobre un suelo, corre, da la vuelta y para: solo el polvo de correr (P6d), nada mas.
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = Layers.WORLD_SOLID
	floor_body.collision_mask = 0
	floor_body.position = Vector2(0.0, 24.0)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(6000.0, 48.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	floor_body.add_child(shape_node)
	_fx_root.get_parent().add_child(floor_body)
	PlayerRegistry.request_add_player(0)
	var input: PlayerInput = PlayerInput.new()
	_spawner.set_player_input(0, input)
	_spawner.host_spawn_player(0, Vector2(0.0, -80.0))
	var stickman: Stickman = _spawner.get_stickman(0)
	await wait_physics_frames(150)
	assert_true(stickman.is_grounded(), "esta de pie antes de correr")
	# Lo que haya salido al asentarse no cuenta: se mira desde aqui.
	var bursts_before: int = _particles.get_total_bursts()
	var runs_before: int = _rig.get_auto_count(FxRig.AUTO_RUN)
	var top_speed: float = 0.0
	for direction: float in [1.0, -1.0, 0.0, 1.0, 0.0]:
		input.move = Vector2(direction, 0.0)
		for tick: int in 70:
			await wait_physics_frames(1)
			top_speed = maxf(top_speed, absf(stickman.get_velocity().x))
	assert_gt(top_speed, 300.0, "llego a correr de verdad (%d px/s)" % top_speed)
	var runs: int = _rig.get_auto_count(FxRig.AUTO_RUN) - runs_before
	assert_gt(runs, 0, "corriendo levanta polvo")
	assert_eq(
		_particles.get_total_bursts() - bursts_before,
		runs,
		"girar y frenar no echan nada mas",
	)


func test_spawn_ring_and_ko_only_while_playing() -> void:
	_spawn_local_stickman()
	_spawner.host_despawn_player(0)
	assert_eq(_particles.get_total_bursts(), 0, "fuera de la ronda, ni anillo ni estallido")
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0)
	_spawner.host_spawn_player(0, Vector2(100.0, -200.0))
	assert_eq(_rig.get_auto_count(FxRig.AUTO_SPAWN), 1, "reaparecer en plena ronda")
	assert_eq(_particles.get_burst_count(FxParticles.KIND_SPAWN), 1)
	assert_almost_eq(
		_particles.get_particle_position(0),
		Vector2(100.0, -200.0),
		Vector2(0.01, 0.01),
		"el anillo sale donde aparece el jugador",
	)
	assert_eq(_particles.get_live_count(), FxParticles.SPAWN_COUNT, "un anillo pequeno")
	assert_false(_rig.ko_bursts_enabled)
	_spawner.host_despawn_player(0)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_KO), 0, "por defecto, desaparecer no echa nada")
	assert_eq(_particles.get_burst_count(FxParticles.KIND_KO), 0)
	_rig.ko_bursts_enabled = true
	_spawner.host_spawn_player(0, Vector2(100.0, -200.0))
	_spawner.host_despawn_player(0)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_KO), 1, "con el apano encendido es un KO")
	assert_eq(_particles.get_burst_count(FxParticles.KIND_KO), 1)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_SPAWN), 2)


func test_stickman_that_leaves_is_no_longer_followed() -> void:
	var stickman: Stickman = _spawn_local_stickman()
	_spawner.host_despawn_player(0)
	await wait_physics_frames(2)
	assert_false(is_instance_valid(stickman) and stickman.is_inside_tree())
	# Seguir un nodo liberado daria un error en el siguiente tick: no lo hay.
	assert_eq(_particles.get_total_bursts(), 0)


func test_ko_of_a_puppet_comes_out_where_it_was_last_seen() -> void:
	PlayerRegistry.request_add_player(1)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0)
	var view: Rect2 = get_viewport().get_visible_rect()
	var start: Vector2 = view.get_center()
	var other: StickmanPuppet = StickmanPuppet.create(CONFIG, 1, start, Color.WHITE)
	add_child_autofree(other)
	_rig._on_player_spawned(1, other)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_SPAWN), 1, "un titere tambien lleva anillo")
	_particles.clear()
	# El titere se mueve con las poses que llegan por red.
	var last: Vector2 = start + Vector2(120.0, 60.0)
	other.set_pose(StickmanPuppet.make_standing_pose(CONFIG, last))
	await wait_physics_frames(2)
	_rig.ko_bursts_enabled = true
	_rig._on_player_despawned(1)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_KO), 1)
	assert_almost_eq(
		_particles.get_particle_position(0),
		last,
		Vector2(0.01, 0.01),
		"el estallido sale de su ultima posicion, no de donde aparecio",
	)


func test_ko_outside_the_screen_is_brought_inside() -> void:
	var view: Rect2 = get_viewport().get_visible_rect()
	var inside: Vector2 = view.get_center()
	assert_almost_eq(_rig.clamp_to_view(inside), inside, Vector2(0.01, 0.01))
	var far: Vector2 = _rig.clamp_to_view(view.end + Vector2(900.0, 900.0))
	assert_true(view.has_point(far), "un punto fuera de la vista se trae dentro")
	assert_almost_eq(
		far,
		view.end - Vector2.ONE * FxRig.KO_VIEW_MARGIN,
		Vector2(0.01, 0.01),
		"con su margen",
	)


func test_feet_are_under_the_hip() -> void:
	var stickman: Stickman = _spawn_local_stickman()
	var feet: Vector2 = FxRig.get_feet(stickman)
	var hip: Vector2 = stickman.get_center()
	assert_almost_eq(feet.x, hip.x, 0.01)
	# Sin suelo debajo se usa la altura de estar de pie.
	assert_almost_eq(feet.y, hip.y + FxRig.FEET_FALLBACK, 0.01)
	assert_almost_eq(FxRig.FEET_FALLBACK, CONFIG.stand_height, 0.01)


## Da de alta un jugador de este proceso y lo hace aparecer (SpawnManager avisa a FxRig).
func _spawn_local_stickman() -> Stickman:
	PlayerRegistry.request_add_player(0)
	_spawner.host_spawn_player(0, Vector2(0.0, -200.0))
	var stickman: Stickman = _spawner.get_stickman(0)
	assert_not_null(stickman, "el jugador aparece como stickman simulado")
	return stickman
