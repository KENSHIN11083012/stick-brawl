extends GutTest
## Arte del Bosque (sub-fase 10a): los mapas del Bosque se pintan con madera (WoodSkin) y el resto como
## siempre; la madera no cambia la colision; el bosque del fondo (WoodsBackdrop) es siempre el mismo,
## oscuro (se ve a los cuatro jugadores), deja libre la franja de arriba y el centro de la capa cercana,
## solo sale con el tema del Bosque y se desplaza con la camara, las capas cercanas mas.

const NEAR: int = WoodsBackdrop.LAYER_COUNT - 1


func test_only_the_woods_theme_is_drawn_with_wood() -> void:
	for theme: int in LevelTheme.COUNT:
		var skin: LevelSkin = LevelTheme.make_skin(theme)
		assert_not_null(skin, LevelTheme.get_key(theme))
		assert_eq(skin is WoodSkin, theme == LevelTheme.Id.WOODS, LevelTheme.get_key(theme))
	var found: int = 0
	for level_id: int in _woods_level_ids():
		var level: Level = LevelLoader.make_level(level_id)
		add_child_autofree(level)
		assert_true(level.get_skin() is WoodSkin, "mapa %d" % level_id)
		found += 1
	assert_gt(found, 0, "hay mapas del Bosque")
	var classic: Level = LevelLoader.make_level(LevelLoader.LEVEL_01)
	add_child_autofree(classic)
	assert_false(classic.get_skin() is WoodSkin, "los clasicos siguen planos")


func test_wood_only_changes_the_drawing() -> void:
	for level_id: int in _woods_level_ids():
		var wood: Level = LevelLoader.make_level(level_id)
		var flat: Level = LevelLoader.make_level(level_id)
		flat.set_skin(LevelSkin.new())
		add_child_autofree(wood)
		add_child_autofree(flat)
		assert_eq(wood.get_world_rects(), flat.get_world_rects(), "mapa %d" % level_id)
		assert_eq(wood.get_bounds(), flat.get_bounds(), "mapa %d" % level_id)
	# Que se pinte de verdad (solidos de todos los tamanos y atravesables) sin errores.
	await wait_physics_frames(2)


func test_wood_looks_the_same_every_time() -> void:
	assert_eq(WoodSkin._noise(12, 34), WoodSkin._noise(12, 34))
	assert_ne(WoodSkin._noise(12, 34), WoodSkin._noise(13, 34))
	for a: int in 50:
		var value: float = WoodSkin._noise(a * 977, a)
		assert_between(value, 0.0, 1.0)


func test_the_forest_is_always_the_same() -> void:
	var first: Array[BackdropDesign.Layer] = WoodsBackdrop.build_layers()
	var second: Array[BackdropDesign.Layer] = WoodsBackdrop.build_layers()
	assert_eq(first.size(), WoodsBackdrop.LAYER_COUNT)
	assert_eq(WoodsBackdrop.checksum(first), WoodsBackdrop.checksum(second))
	assert_eq(WoodsBackdrop.checksum(first).length(), 16)
	for index: int in first.size():
		var layer: BackdropDesign.Layer = first[index]
		assert_gt(layer.get_triangle_count(), 0, "capa %d" % index)
		assert_eq(layer.points.size(), layer.colors.size(), "capa %d" % index)
		for corner: int in layer.indices:
			assert_between(corner, 0, layer.points.size() - 1)


func test_the_forest_is_dark_enough_to_see_every_player() -> void:
	var previous: float = INF
	for color: Color in WoodsBackdrop.get_colors():
		var luminance: float = BackdropDesign.luminance(color)
		assert_lte(luminance, BackdropDesign.MAX_LUMINANCE, color.to_html(false))
		assert_lt(luminance, previous, "cada capa mas cercana, mas oscura")
		previous = luminance
		for player_color: Color in PlayerRegistry.COLORS:
			assert_gte(
				BackdropDesign.contrast_ratio(player_color, color),
				BackdropDesign.MIN_CONTRAST,
				"%s sobre %s" % [player_color.to_html(false), color.to_html(false)],
			)
	var layers: Array[BackdropDesign.Layer] = WoodsBackdrop.build_layers()
	for index: int in layers.size():
		for color: Color in layers[index].colors:
			assert_eq(color, WoodsBackdrop.get_layer_color(index), "un solo color por capa")


func test_the_forest_leaves_the_top_and_the_middle_free() -> void:
	var layers: Array[BackdropDesign.Layer] = WoodsBackdrop.build_layers()
	var highest: float = INF
	for layer: BackdropDesign.Layer in layers:
		for point: Vector2 in layer.points:
			highest = minf(highest, point.y)
	assert_gte(highest, WoodsBackdrop.TOP_CLEAR, "arriba dibuja ThemeStory")
	# La capa cercana: lo que sube por encima de su loma (los arboles) esta a los lados.
	var hill_top: float = WoodsBackdrop.GROUND_Y[NEAR] - WoodsBackdrop.HILL_RISE[NEAR]
	var crown: float = WoodsBackdrop.TREE_HEIGHT[NEAR].y * WoodsBackdrop.TREE_WIDTH[NEAR] * 0.6
	var middle: float = WoodsBackdrop.REFERENCE.x * 0.5
	for point: Vector2 in layers[NEAR].points:
		if point.y < hill_top - 1.0:
			assert_gte(absf(point.x - middle), WoodsBackdrop.NEAR_SIDE_GAP - crown, str(point))


func test_parallax_moves_the_near_layers_more_and_stops_at_the_cap() -> void:
	for screen_dx: float in [120.0, -300.0]:
		var previous: float = 0.0
		for layer: int in WoodsBackdrop.LAYER_COUNT:
			var shift: float = WoodsBackdrop.get_shift(layer, screen_dx)
			assert_eq(signf(shift), -signf(screen_dx), "al lado contrario")
			assert_gt(absf(shift), absf(previous), "capa %d" % layer)
			previous = shift
	assert_eq(WoodsBackdrop.get_shift(NEAR, 100000.0), -WoodsBackdrop.MAX_SHIFT)
	assert_eq(WoodsBackdrop.get_shift(0, 0.0), 0.0)


func test_the_backdrop_shows_the_forest_only_in_the_woods() -> void:
	var backdrop: Backdrop = Backdrop.new()
	add_child_autofree(backdrop)
	var woods: WoodsBackdrop = backdrop.get_woods()
	assert_false(woods.visible, "sin nivel, nada")
	backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.WOODS]))
	assert_true(woods.visible)
	assert_eq(woods.get_theme(), LevelTheme.Id.WOODS)
	assert_eq(woods.get_layers().size(), WoodsBackdrop.LAYER_COUNT)
	await wait_physics_frames(2)
	var screen: Vector2 = woods.get_viewport_rect().size
	assert_almost_eq(woods.scale.y, screen.y / WoodsBackdrop.REFERENCE.y, 0.001, "escalado al alto")
	assert_lt(
		woods.get_index(),
		backdrop.get_story().get_index(),
		"por debajo del viaje de la corona",
	)
	for theme: int in LevelTheme.COUNT:
		if theme == LevelTheme.Id.WOODS:
			continue
		backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[theme]))
		assert_false(woods.visible, LevelTheme.get_key(theme))
	backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.WOODS]))
	backdrop.clear()
	assert_false(woods.visible, "al quitar el nivel")


func test_the_forest_follows_the_camera() -> void:
	var camera: Camera2D = Camera2D.new()
	add_child_autofree(camera)
	camera.make_current()
	var backdrop: Backdrop = Backdrop.new()
	add_child_autofree(backdrop)
	var woods: WoodsBackdrop = backdrop.get_woods()
	backdrop.show_design(BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.WOODS]))
	await wait_physics_frames(2)
	for layer: int in WoodsBackdrop.LAYER_COUNT:
		assert_eq(woods.get_layer_offset(layer), 0.0, "al cargar, en su sitio")
	camera.global_position.x += 400.0
	await wait_physics_frames(2)
	assert_lt(woods.get_layer_offset(0), 0.0, "camara a la derecha: capas a la izquierda")
	assert_lt(woods.get_layer_offset(NEAR), woods.get_layer_offset(0), "la cercana, mas")
	camera.global_position.x -= 400.0
	await wait_physics_frames(2)
	assert_almost_eq(woods.get_layer_offset(NEAR), 0.0, 0.01, "de vuelta, a su sitio")


func _woods_level_ids() -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	var theme: int = LevelTheme.Id.WOODS
	for level_id: int in range(LevelTheme.FIRST_ID[theme], LevelTheme.LAST_ID[theme] + 1):
		if LevelLoader.has_level(level_id):
			found.append(level_id)
	return found
