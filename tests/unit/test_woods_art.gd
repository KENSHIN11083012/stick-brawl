extends GutTest
## Arte del Bosque (sub-fase 10a): lo propio del bosque. Lo comun a todos los temas con arte (aspecto por
## tema, colision intacta, colores oscuros, franja de arriba libre, paralaje, Backdrop) esta en
## test_theme_art. Aqui: solo el Bosque se pinta con madera, el bosque es el de siempre y los arboles
## de la capa cercana se quedan a los lados, copa incluida.

const NEAR: int = ThemeScenery.NEAR
const FOREST_CHECKSUM: String = "1d0784738f56c6fd"


func test_only_the_woods_theme_is_drawn_with_wood() -> void:
	for theme: int in LevelTheme.COUNT:
		var skin: LevelSkin = LevelTheme.make_skin(theme)
		assert_eq(skin is WoodSkin, theme == LevelTheme.Id.WOODS, LevelTheme.get_key(theme))
	var found: int = 0
	var woods: int = LevelTheme.Id.WOODS
	for level_id: int in range(LevelTheme.FIRST_ID[woods], LevelTheme.LAST_ID[woods] + 1):
		if not LevelLoader.has_level(level_id):
			continue
		var level: Level = LevelLoader.make_level(level_id)
		add_child_autofree(level)
		assert_true(level.get_skin() is WoodSkin, "mapa %d" % level_id)
		found += 1
	assert_gt(found, 0, "hay mapas del Bosque")


func test_the_forest_is_the_same_as_ever() -> void:
	var layers: Array[BackdropDesign.Layer] = WoodsBackdrop.build_layers()
	assert_eq(ThemeScenery.checksum(layers), FOREST_CHECKSUM)
	assert_eq(ThemeScenery.checksum(ThemeScenery.build_for(LevelTheme.Id.WOODS)), FOREST_CHECKSUM)


func test_the_near_trees_stay_at_the_sides() -> void:
	var layers: Array[BackdropDesign.Layer] = WoodsBackdrop.build_layers()
	# Lo que sube por encima de la loma cercana (los arboles) esta a los lados, copa incluida.
	var hill_top: float = WoodsBackdrop.GROUND_Y[NEAR] - WoodsBackdrop.HILL_RISE[NEAR]
	var crown: float = WoodsBackdrop.TREE_HEIGHT[NEAR].y * WoodsBackdrop.TREE_WIDTH[NEAR] * 0.6
	var middle: float = ThemeScenery.REFERENCE.x * 0.5
	for point: Vector2 in layers[NEAR].points:
		if point.y < hill_top - 1.0:
			assert_gte(absf(point.x - middle), WoodsBackdrop.NEAR_SIDE_GAP - crown, str(point))
