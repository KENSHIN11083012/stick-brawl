extends GutTest
## Correr como el original (sub-fase P6d): la pose de carrera (inclinada, zancada larga, brazos abiertos)
## y el polvo al correr, con un FxRig enganchado a un SpawnManager de verdad (como test_fx_rig): unas
## RUN_DUST_PER_SECOND bocanadas por segundo corriendo a fondo y ninguna quieto ni en el aire. La
## inclinacion y los pies de verdad los mide sc_run_body.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
## Bocanadas por segundo, como minimo, corriendo a fondo.
const MIN_DUST_PER_SECOND: float = 3.0
const RUN_TICKS: int = 240
const STILL_TICKS: int = 240
## Pose de carrera: inclinacion del pecho a fondo, recorrido de los muslos y de los brazos (grados).
const MIN_RUN_LEAN: float = 35.0
const MIN_THIGH_SWING: float = 50.0
const MIN_ARM_SWING: float = 50.0

var _rig: FxRig = null
var _spawner: SpawnManager = null
var _fx_root: Node2D = null
var _particles: FxParticles = null
var _input: PlayerInput = null
var _stickman: Stickman = null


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


## Un jugador de este PC de pie sobre un suelo largo.
func _stand_on_floor() -> void:
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = Layers.WORLD_SOLID
	floor_body.collision_mask = 0
	floor_body.position = Vector2(0.0, 24.0)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(12000.0, 48.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	floor_body.add_child(shape_node)
	_fx_root.get_parent().add_child(floor_body)
	PlayerRegistry.request_add_player(0)
	_input = PlayerInput.new()
	_spawner.set_player_input(0, _input)
	_spawner.host_spawn_player(0, Vector2(0.0, -80.0))
	_stickman = _spawner.get_stickman(0)
	await wait_physics_frames(150)


func test_running_at_full_speed_kicks_dust_steadily() -> void:
	await _stand_on_floor()
	_input.move = Vector2(1.0, 0.0)
	await wait_physics_frames(60)
	var before: int = _rig.get_auto_count(FxRig.AUTO_RUN)
	await wait_physics_frames(RUN_TICKS)
	var puffs: int = _rig.get_auto_count(FxRig.AUTO_RUN) - before
	var per_second: float = puffs * Engine.physics_ticks_per_second / float(RUN_TICKS)
	assert_gte(
		per_second,
		MIN_DUST_PER_SECOND,
		"%.1f bocanadas por segundo corriendo (min %.0f)" % [per_second, MIN_DUST_PER_SECOND],
	)


func test_standing_still_and_in_the_air_there_is_no_running_dust() -> void:
	await _stand_on_floor()
	var before: int = _rig.get_auto_count(FxRig.AUTO_RUN)
	await wait_physics_frames(STILL_TICKS)
	assert_eq(_rig.get_auto_count(FxRig.AUTO_RUN), before, "quieto, nada")
	# Corriendo y saltando: mientras esta en el aire no sale polvo de correr.
	_input.move = Vector2(1.0, 0.0)
	await wait_physics_frames(60)
	_input.set_held(&"jump", true)
	await wait_physics_frames(2)
	_input.set_held(&"jump", false)
	var airborne_ticks: int = 0
	var in_air: int = _rig.get_auto_count(FxRig.AUTO_RUN)
	for tick: int in 120:
		await wait_physics_frames(1)
		if _stickman.is_grounded():
			break
		airborne_ticks += 1
		assert_eq(_rig.get_auto_count(FxRig.AUTO_RUN), in_air, "en el aire, nada")
	assert_gt(airborne_ticks, 10, "llego a estar en el aire")


func test_the_dust_goes_behind_the_runner() -> void:
	var kick: Vector2 = FxRig.RUN_DUST_KICK
	assert_lt(kick.x, 0.0, "hacia atras (se da la vuelta segun hacia donde corre)")
	assert_lt(kick.y, 0.0, "y algo hacia arriba")
	assert_gt(FxRig.AUTO_REASONS.find(FxRig.AUTO_RUN), -1, "se cuenta como rafaga que sale sola")


func test_the_running_pose_leans_strides_and_swings_the_arms() -> void:
	assert_gte(CONFIG.run_lean_max, MIN_RUN_LEAN, "a fondo, muy inclinado")
	assert_gte(PoseLibrary.RUN_THIGH_SWING, MIN_THIGH_SWING, "zancada larga")
	assert_gte(PoseLibrary.RUN_ARM_SWING, MIN_ARM_SWING, "brazos abiertos")
	var front: PackedFloat32Array = PoseLibrary.run(PI * 0.5)
	assert_gt(front[Segment.Id.THIGH_NEAR], 0.0, "una pierna delante")
	assert_lt(front[Segment.Id.THIGH_FAR], 0.0, "y la otra detras")
	assert_lt(front[Segment.Id.UPPER_ARM_NEAR], 0.0, "cada brazo va al reves que su pierna")
