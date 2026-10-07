extends Scenario
## Carga el nivel de prueba, lo encuadra y comprueba que es valido y que sus capas de colision funcionan.

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const SETTLE_TICKS: int = 5
const RAY_LENGTH: float = 400.0

var _level: Level = null


func max_ticks() -> int:
	return 30


func setup() -> void:
	var main: Node = get_tree().current_scene
	_level = LEVEL_SCENE.instantiate() as Level
	_level.name = "Level"
	main.get_node("World/LevelSlot").add_child(_level)
	var camera: FixedCamera = main.get_node("CameraRig") as FixedCamera
	camera.frame(_level.get_camera_rect())


func step(tick: int) -> void:
	if tick < SETTLE_TICKS:
		return
	var problems: PackedStringArray = _level.validate()
	var points: Array[SpawnPoint] = _level.get_spawn_points()
	# Un rayo hacia abajo desde cada punto de aparicion debe tocar el mundo: prueba real de capas y mascaras.
	var space: PhysicsDirectSpaceState2D = _level.get_world_2d().direct_space_state
	var grounded: int = 0
	for point: SpawnPoint in points:
		var from: Vector2 = point.global_position
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			from,
			from + Vector2(0.0, RAY_LENGTH),
			Layers.WORLD,
		)
		if not space.intersect_ray(query).is_empty():
			grounded += 1
	metrics["spawn_points"] = points.size()
	metrics["spawn_points_over_ground"] = grounded
	metrics["world_rects"] = _level.get_world_rects().size()
	metrics["bounds"] = str(_level.get_bounds())
	metrics["problems"] = Array(problems)
	var passed: bool = problems.is_empty() and points.size() >= 4 and grounded == points.size()
	finish(
		passed,
		"nivel invalido: %s; puntos sobre suelo %d/%d"
		% [", ".join(problems), grounded, points.size()],
	)
