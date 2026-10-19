extends GutTest
## Las escenas mudas del lore (docs/LORE.md) sin ventana: las poses de ScenePose (de pie, apoyadas en el suelo y
## sin descoyuntarse), el reproductor MuteScene (lo que se ve a cada hora es funcion pura de la hora), la
## introduccion y el mural de la sala, y lo que guarda Settings del lore.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")


## Una escena minima: un actor que anda de x = 0 a x = 100 en 1 s, la corona que salta y luego en su cabeza.
class TinyScene:
	extends MuteScene

	func _init() -> void:
		duration = 2.0


	func _compose() -> void:
		var walker: int = add_actor(Color.RED)
		key(walker, 0.0, 0.0, 0.0, 1, ScenePose.STAND)
		key(walker, 1.0, 100.0, 0.0, 1, ScenePose.STAND)
		crown_at(0.0, Vector2(0.0, -10.0), 0.0, false)
		crown_at(0.5, Vector2(200.0, -10.0))
		crown_on_head(1.5, walker)
		shake_at(0.2, 10.0, 0.5)


func after_each() -> void:
	Settings.use_memory()


func test_all_zero_angles_give_the_rest_pose() -> void:
	var zeros: PackedFloat32Array = PackedFloat32Array()
	zeros.resize(Segment.COUNT)
	var hip: Vector2 = Vector2(50.0, -30.0)
	var pose: PackedFloat32Array = ScenePose.build(CONFIG, hip, 1, zeros)
	var rest: PackedVector2Array = CONFIG.get_center_offsets()
	for segment: int in Segment.COUNT:
		var center: Vector2 = Vector2(pose[segment * 3], pose[segment * 3 + 1])
		assert_almost_eq(
			center.distance_to(hip + rest[segment]),
			0.0,
			0.001,
			"segmento %d" % segment,
		)
		assert_almost_eq(pose[segment * 3 + 2], 0.0, 0.0001)


func test_every_preset_keeps_the_joints_together() -> void:
	var rest_centers: PackedVector2Array = CONFIG.get_center_offsets()
	var rest_pivots: PackedVector2Array = CONFIG.get_pivot_offsets()
	for preset_name: StringName in ScenePose.PRESETS:
		var angles: PackedFloat32Array = ScenePose.preset(preset_name)
		assert_eq(angles.size(), Segment.COUNT, "%s tiene un angulo por segmento" % preset_name)
		for facing: int in [1, -1]:
			var pose: PackedFloat32Array = ScenePose.build(CONFIG, Vector2.ZERO, facing, angles)
			for joint: int in StickmanConfig.JOINT_COUNT:
				var parent: int = StickmanConfig.JOINT_PARENT[joint]
				var child: int = StickmanConfig.JOINT_CHILD[joint]
				var from_parent: Vector2 = _center(pose, parent) + (
					(rest_pivots[joint] - rest_centers[parent]).rotated(pose[parent * 3 + 2])
				)
				var from_child: Vector2 = _center(pose, child) + (
					(rest_pivots[joint] - rest_centers[child]).rotated(pose[child * 3 + 2])
				)
				assert_almost_eq(
					from_parent.distance_to(from_child),
					0.0,
					0.01,
					"%s articulacion %d" % [preset_name, joint],
				)


func test_poses_on_the_ground_touch_it() -> void:
	for preset_name: StringName in [
		ScenePose.STAND,
		ScenePose.RUN_A,
		ScenePose.LIE,
		ScenePose.CHEER,
	]:
		var pose: PackedFloat32Array = ScenePose.build_on_ground(
			CONFIG,
			10.0,
			300.0,
			1,
			ScenePose.preset(preset_name),
		)
		assert_almost_eq(
			ScenePose.get_lowest_y(CONFIG, pose),
			300.0,
			0.01,
			"%s apoyado" % preset_name,
		)
	var lying: PackedFloat32Array = ScenePose.build_on_ground(
		CONFIG,
		0.0,
		0.0,
		1,
		ScenePose.preset(ScenePose.LIE),
	)
	var standing: PackedFloat32Array = ScenePose.build_on_ground(
		CONFIG,
		0.0,
		0.0,
		1,
		ScenePose.preset(ScenePose.STAND),
	)
	assert_gt(
		ScenePose.get_head(lying).y,
		ScenePose.get_head(standing).y + 40.0,
		"tumbado, la cabeza esta mucho mas abajo",
	)


func test_the_scene_is_a_pure_function_of_time() -> void:
	var scene: TinyScene = TinyScene.new()
	add_child_autofree(scene)
	var hip_mid: Vector2 = _center(scene.get_actor_pose(0, 0.5), Segment.Id.HIP)
	var hip_end: Vector2 = _center(scene.get_actor_pose(0, 1.0), Segment.Id.HIP)
	assert_almost_eq(hip_mid.x, 50.0, 0.01, "a mitad de camino")
	assert_almost_eq(hip_end.x, 100.0, 0.01)
	assert_almost_eq(
		_center(scene.get_actor_pose(0, 1.8), Segment.Id.HIP).x,
		100.0,
		0.01,
		"despues del ultimo, quieto",
	)
	assert_almost_eq(scene.get_crown_point(0.25).y, -10.0, 0.01, "en linea recta, sin arco")
	assert_lt(scene.get_crown_point(1.0).y, -10.0 - 1.0, "hacia la cabeza va por un arco: sube")
	var head: Vector2 = ScenePose.get_head(scene.get_actor_pose(0, 1.6))
	assert_lt(scene.get_crown_point(1.6).y, head.y, "en la cabeza, por encima de ella")
	assert_almost_eq(scene.get_crown_point(1.6).x, head.x, 1.0)
	assert_ne(scene.get_shake(0.3), Vector2.ZERO, "tiembla")
	assert_eq(scene.get_shake(0.71), Vector2.ZERO, "y se apaga")
	assert_eq(scene.get_shake(0.1), Vector2.ZERO, "y no antes de empezar")


func test_skipping_finishes_once_and_looping_does_not_finish() -> void:
	var scene: TinyScene = TinyScene.new()
	add_child_autofree(scene)
	watch_signals(scene)
	scene.play()
	scene.skip()
	scene.skip()
	assert_signal_emit_count(scene, "finished", 1)
	assert_true(scene.is_done())
	var loop: CrownLoop = CrownLoop.new()
	add_child_autofree(loop)
	watch_signals(loop)
	assert_true(loop.playing, "el mural empieza solo")
	loop.time = CrownLoop.LOOP_SECONDS - 0.01
	await wait_physics_frames(4)
	assert_lt(loop.time, 1.0, "da la vuelta")
	assert_signal_not_emitted(loop, "finished")
	assert_eq(loop.z_index, CrownLoop.BEHIND, "detras de los jugadores")


func test_the_intro_tells_the_crown_story() -> void:
	var intro: IntroOverlay = IntroOverlay.new()
	add_child_autofree(intro)
	var scene: IntroOverlay.IntroScene = intro.get_scene()
	assert_eq(scene.duration, IntroOverlay.DURATION)
	assert_eq(scene.get_actor_count(), 4, "los cuatro clanes")
	assert_lt(scene.get_crown_point(0.0).y, 0.0, "la corona empieza en el cielo")
	assert_almost_eq(
		scene.get_crown_point(1.5).y,
		IntroOverlay.IntroScene.CROWN_SPOT.y,
		45.0,
		"y cae al claro",
	)
	assert_false(scene.is_actor_visible(0, 1.0), "Amarillo aun no ha aparecido")
	assert_true(scene.is_actor_visible(0, 3.1), "aparece de un Blink")
	var blue_head: Vector2 = ScenePose.get_head(scene.get_actor_pose(3, 8.0)) * scene.figure_scale
	assert_almost_eq(
		scene.get_crown_point(8.0).distance_to(blue_head),
		0.0,
		60.0,
		"Azul acaba con la corona",
	)
	assert_false(scene.is_crown_visible(12.5), "y al final se la llevan al cielo")


func test_skipping_the_intro_closes_it() -> void:
	var intro: IntroOverlay = IntroOverlay.new()
	add_child(intro)
	watch_signals(intro)
	intro.skip()
	assert_signal_emitted(intro, "closed")
	assert_true(intro.is_closing())
	await wait_physics_frames(2)
	assert_false(is_instance_valid(intro), "se quita sola")


func test_lore_progress_is_stored() -> void:
	Settings.use_memory()
	assert_eq(Settings.get_progress(Settings.INTRO_SEEN), 0)
	Settings.set_progress(Settings.INTRO_SEEN, 1)
	Settings.set_progress(Settings.WINS, -5)
	assert_eq(Settings.get_progress(Settings.INTRO_SEEN), 1)
	assert_eq(Settings.get_progress(Settings.WINS), 0, "nunca negativo")
	Settings.set_progress(&"otra_cosa", 3)
	assert_eq(Settings.get_progress(&"otra_cosa"), 0, "solo las claves del lore")
	assert_eq(Settings.sanitize_progress("mucho"), 0)
	var folder: String = ProjectSettings.globalize_path("res://").path_join(".out/tests/settings")
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("lore_progress.cfg")
	DirAccess.remove_absolute(path)
	Settings.boot(path)
	Settings.set_progress(Settings.WINS, 7)
	Settings.set_progress(Settings.INTRO_SEEN, 1)
	assert_eq(Settings.save(), OK)
	Settings.reread()
	assert_eq(Settings.get_progress(Settings.WINS), 7, "se lee de vuelta")
	assert_eq(Settings.get_progress(Settings.INTRO_SEEN), 1)
	assert_false(
		ArenaLobby.should_show_intro(),
		"vista: no vuelve a salir (y en las pruebas nunca)",
	)


func _center(pose: PackedFloat32Array, segment: int) -> Vector2:
	return Vector2(pose[segment * 3], pose[segment * 3 + 1])
