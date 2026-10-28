extends GutTest
## Arte de los temas (fase 10): cada tema con arte se pinta con su aspecto (LevelTheme.make_skin) y lleva su
## paisaje (ThemeScenery); el resto sigue plano y sin paisaje. El aspecto no cambia la colision; cada
## paisaje es siempre el mismo (su huella en CHECKSUMS: si cambia, se ha tocado un tema sin querer), oscuro
## (se ve a los cuatro jugadores), deja libre la franja de arriba y el centro de la capa cercana, solo sale
## con su tema y se desplaza con la camara, las capas cercanas mas.

const NEAR: int = ThemeScenery.NEAR
## Huella del paisaje de cada tema con arte. Un tema nuevo se anade aqui con la huella de su primera
## corrida; una huella que cambia es un paisaje que cambia.
const CHECKSUMS: Dictionary[int, String] = {
	LevelTheme.Id.WOODS: "1d0784738f56c6fd",
	LevelTheme.Id.FACTORY: "a2c86a7bba46368c",
	LevelTheme.Id.CASTLE: "906bbc6e1fcdb73e",
	LevelTheme.Id.LASER: "db2b2f9331226d32",
	LevelTheme.Id.LAVA: "3cc464336c673f8a",
	LevelTheme.Id.HALLOWEEN: "fd7cdd194b280812",
	LevelTheme.Id.BOSS: "abbfd5dec55258af",
}


func test_each_theme_is_drawn_with_its_own_skin() -> void:
	var flat: Script = LevelSkin.new().get_script()
	for theme: int in LevelTheme.COUNT:
		var skin: LevelSkin = LevelTheme.make_skin(theme)
		assert_not_null(skin, LevelTheme.get_key(theme))
		assert_eq((skin.get_script() as Script), _expected_skin(theme), LevelTheme.get_key(theme))
		assert_eq(
			(skin.get_script() as Script) != flat,
			CHECKSUMS.has(theme),
			"%s: aspecto propio si y solo si tiene arte" % LevelTheme.get_key(theme),
		)


func test_skins_only_change_the_drawing() -> void:
	var found: int = 0
	for theme: int in CHECKSUMS:
		for level_id: int in _level_ids(theme):
			var painted: Level = LevelLoader.make_level(level_id)
			var flat: Level = LevelLoader.make_level(level_id)
			flat.set_skin(LevelSkin.new())
			add_child_autofree(painted)
			add_child_autofree(flat)
			assert_eq(
				(painted.get_skin().get_script() as Script),
				_expected_skin(theme),
				"mapa %d" % level_id,
			)
			assert_eq(painted.get_world_rects(), flat.get_world_rects(), "mapa %d" % level_id)
			assert_eq(painted.get_bounds(), flat.get_bounds(), "mapa %d" % level_id)
			found += 1
	assert_gt(found, 0, "hay mapas con arte")
	var classic: Level = LevelLoader.make_level(LevelLoader.LEVEL_01)
	add_child_autofree(classic)
	assert_eq(
		(classic.get_skin().get_script() as Script),
		(LevelSkin.new().get_script() as Script),
		"los clasicos siguen planos",
	)
	# Que se pinte de verdad (solidos de todos los tamanos y atravesables) sin errores.
	await wait_physics_frames(2)


func test_the_joints_look_the_same_every_time() -> void:
	assert_eq(LevelSkin.noise(12, 34), LevelSkin.noise(12, 34))
	assert_ne(LevelSkin.noise(12, 34), LevelSkin.noise(13, 34))
	for a: int in 50:
		assert_between(LevelSkin.noise(a * 977, a), 0.0, 1.0)
	assert_eq(
		LevelSkin.key_of(Rect2(10.0, 20.0, 5.0, 5.0)),
		LevelSkin.key_of(Rect2(10.0, 20.0, 99.0, 1.0)),
	)


func test_each_scenery_is_always_the_same() -> void:
	for theme: int in LevelTheme.COUNT:
		assert_eq(ThemeScenery.has_scenery(theme), CHECKSUMS.has(theme), LevelTheme.get_key(theme))
		if not CHECKSUMS.has(theme):
			assert_true(ThemeScenery.build_for(theme).is_empty(), LevelTheme.get_key(theme))
			continue
		var first: Array[BackdropDesign.Layer] = ThemeScenery.build_for(theme)
		var second: Array[BackdropDesign.Layer] = ThemeScenery.build_for(theme)
		var sum: String = ThemeScenery.checksum(first)
		assert_eq(first.size(), ThemeScenery.LAYER_COUNT)
		assert_eq(sum, ThemeScenery.checksum(second), LevelTheme.get_key(theme))
		assert_eq(sum, CHECKSUMS[theme], "huella de %s" % LevelTheme.get_key(theme))
		for index: int in first.size():
			var layer: BackdropDesign.Layer = first[index]
			assert_gt(layer.get_triangle_count(), 0, "capa %d" % index)
			assert_eq(layer.points.size(), layer.colors.size(), "capa %d" % index)
			for corner: int in layer.indices:
				assert_between(corner, 0, layer.points.size() - 1)


func test_each_scenery_is_dark_enough_to_see_every_player() -> void:
	for theme: int in CHECKSUMS:
		var previous: float = INF
		for color: Color in ThemeScenery.colors_for(theme):
			var luminance: float = BackdropDesign.luminance(color)
			var label: String = "%s %s" % [LevelTheme.get_key(theme), color.to_html(false)]
			assert_lte(luminance, BackdropDesign.MAX_LUMINANCE, label)
			assert_lt(luminance, previous, "%s: cada capa mas cercana, mas oscura" % label)
			previous = luminance
			for player_color: Color in PlayerRegistry.COLORS:
				assert_gte(
					BackdropDesign.contrast_ratio(player_color, color),
					BackdropDesign.MIN_CONTRAST,
					"%s sobre %s" % [player_color.to_html(false), label],
				)
		var layers: Array[BackdropDesign.Layer] = ThemeScenery.build_for(theme)
		for index: int in layers.size():
			for color: Color in layers[index].colors:
				assert_eq(color, ThemeScenery.layer_color(theme, index), "un solo color por capa")


func test_each_scenery_leaves_the_top_and_the_middle_free() -> void:
	var middle: float = ThemeScenery.REFERENCE.x * 0.5
	for theme: int in CHECKSUMS:
		var layers: Array[BackdropDesign.Layer] = ThemeScenery.build_for(theme)
		var highest: float = INF
		for layer: BackdropDesign.Layer in layers:
			for point: Vector2 in layer.points:
				highest = minf(highest, point.y)
		assert_gte(
			highest,
			ThemeScenery.TOP_CLEAR,
			"%s: arriba dibuja ThemeStory" % LevelTheme.get_key(theme),
		)
		var crossing: int = 0
		for point: Vector2 in layers[NEAR].points:
			if (
				point.y < ThemeScenery.CENTER_FREE_Y
				and absf(point.x - middle) < ThemeScenery.CENTER_FREE_HALF
			):
				crossing += 1
		assert_eq(crossing, 0, "%s: la capa cercana entra en el centro" % LevelTheme.get_key(theme))


func test_parallax_moves_the_near_layers_more_and_stops_at_the_cap() -> void:
	for screen_dx: float in [120.0, -300.0]:
		var previous: float = 0.0
		for layer: int in ThemeScenery.LAYER_COUNT:
			var shift: float = ThemeScenery.get_shift(layer, screen_dx)
			assert_eq(signf(shift), -signf(screen_dx), "al lado contrario")
			assert_gt(absf(shift), absf(previous), "capa %d" % layer)
			previous = shift
	assert_eq(ThemeScenery.get_shift(NEAR, 100000.0), -ThemeScenery.MAX_SHIFT)
	assert_eq(ThemeScenery.get_shift(0, 0.0), 0.0)


func test_the_backdrop_shows_the_scenery_of_each_theme() -> void:
	var backdrop: Backdrop = Backdrop.new()
	add_child_autofree(backdrop)
	var scenery: ThemeScenery = backdrop.get_scenery()
	assert_false(scenery.visible, "sin nivel, nada")
	for theme: int in LevelTheme.COUNT:
		backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[theme]))
		assert_eq(scenery.visible, CHECKSUMS.has(theme), LevelTheme.get_key(theme))
		assert_eq(scenery.get_theme(), theme)
		if CHECKSUMS.has(theme):
			assert_eq(ThemeScenery.checksum(scenery.get_layers()), CHECKSUMS[theme])
	backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.FACTORY]))
	await wait_physics_frames(2)
	var screen: Vector2 = scenery.get_viewport_rect().size
	assert_almost_eq(
		scenery.scale.y,
		screen.y / ThemeScenery.REFERENCE.y,
		0.001,
		"escalado al alto",
	)
	assert_lt(
		scenery.get_index(),
		backdrop.get_story().get_index(),
		"por debajo del viaje de la corona",
	)
	backdrop.clear()
	assert_false(scenery.visible, "al quitar el nivel")
	assert_true(scenery.get_layers().is_empty(), "al quitar el nivel no se queda con las capas")


func test_the_scenery_follows_the_camera() -> void:
	var camera: Camera2D = Camera2D.new()
	add_child_autofree(camera)
	camera.make_current()
	var backdrop: Backdrop = Backdrop.new()
	add_child_autofree(backdrop)
	var scenery: ThemeScenery = backdrop.get_scenery()
	backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.FACTORY]))
	await wait_physics_frames(2)
	for layer: int in ThemeScenery.LAYER_COUNT:
		assert_eq(scenery.get_layer_offset(layer), 0.0, "al cargar, en su sitio")
	camera.global_position.x += 400.0
	await wait_physics_frames(2)
	assert_lt(scenery.get_layer_offset(0), 0.0, "camara a la derecha: capas a la izquierda")
	assert_lt(scenery.get_layer_offset(NEAR), scenery.get_layer_offset(0), "la cercana, mas")
	camera.global_position.x -= 400.0
	await wait_physics_frames(2)
	assert_almost_eq(scenery.get_layer_offset(NEAR), 0.0, 0.01, "de vuelta, a su sitio")
	# Al cambiar de tema vuelve a empezar en su sitio.
	backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.WOODS]))
	for layer: int in ThemeScenery.LAYER_COUNT:
		assert_eq(scenery.get_layer_offset(layer), 0.0, "otro tema, en su sitio")


static func _expected_skin(theme: int) -> Script:
	match theme:
		LevelTheme.Id.WOODS:
			return WoodSkin
		LevelTheme.Id.FACTORY:
			return MetalSkin
		LevelTheme.Id.CASTLE:
			return StoneSkin
		LevelTheme.Id.LASER:
			return LabSkin
		LevelTheme.Id.LAVA:
			return BasaltSkin
		LevelTheme.Id.HALLOWEEN:
			return GraveSkin
		LevelTheme.Id.BOSS:
			return ThroneSkin
	return LevelSkin


static func _level_ids(theme: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for level_id: int in range(LevelTheme.FIRST_ID[theme], LevelTheme.LAST_ID[theme] + 1):
		if LevelLoader.has_level(level_id):
			found.append(level_id)
	return found
