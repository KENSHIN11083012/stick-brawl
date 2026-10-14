extends GutTest
## El formato de mapa (LevelDef), el constructor (LevelBuilder), los temas (LevelTheme) y el
## aspecto (LevelSkin). Aqui los mapas se fabrican a mano; el catalogo de verdad lo recorre
## test_level_catalog.


func test_theme_table_is_complete_and_ranges_do_not_overlap() -> void:
	assert_eq(LevelTheme.Id.size(), LevelTheme.COUNT)
	for table_size: int in [
		LevelTheme.KEYS.size(),
		LevelTheme.NAMES.size(),
		LevelTheme.FIRST_ID.size(),
		LevelTheme.LAST_ID.size(),
		LevelTheme.TARGET_MAPS.size(),
		LevelTheme.CENTER.size(),
		LevelTheme.EDGE.size(),
	]:
		assert_eq(table_size, LevelTheme.COUNT)
	var previous_last: int = -1
	for theme: int in LevelTheme.COUNT:
		assert_gt(LevelTheme.FIRST_ID[theme], previous_last, "tema %d: no pisa al anterior" % theme)
		assert_gte(LevelTheme.LAST_ID[theme], LevelTheme.FIRST_ID[theme])
		assert_gte(
			LevelTheme.get_capacity(theme),
			LevelTheme.TARGET_MAPS[theme],
			"tema %d: caben los mapas que se quieren" % theme,
		)
		assert_eq(LevelTheme.find(LevelTheme.KEYS[theme]), theme)
		assert_false(LevelTheme.get_display_name(theme).is_empty())
		previous_last = LevelTheme.LAST_ID[theme]
	assert_lt(previous_last, LevelLoader.LEVEL_MECH, "los temas no llegan a los niveles de prueba")
	assert_lt(LevelLoader.LEVEL_MECH, Protocol.NONE_BYTE, "todo cabe en un byte")


func test_theme_ids_are_stable() -> void:
	# Estos numeros viajan en los mensajes (ids de mapa y mascara de temas): no se cambian.
	assert_eq(int(LevelTheme.Id.CLASSIC), 0)
	assert_eq(int(LevelTheme.Id.WOODS), 1)
	assert_eq(int(LevelTheme.Id.HALLOWEEN), 9)
	assert_eq(int(LevelTheme.Id.BOSS), 10)
	var first: Array[int] = [0, 10, 20, 35, 55, 80, 100, 115, 130, 145, 160]
	var last: Array[int] = [9, 19, 34, 54, 79, 99, 114, 129, 144, 159, 169]
	assert_eq(LevelTheme.FIRST_ID, first)
	assert_eq(LevelTheme.LAST_ID, last)


func test_theme_of_a_level_comes_from_its_range() -> void:
	assert_eq(LevelTheme.get_of_level(0), LevelTheme.Id.CLASSIC)
	assert_eq(LevelTheme.get_of_level(5), LevelTheme.Id.CLASSIC)
	assert_eq(LevelTheme.get_of_level(10), LevelTheme.Id.WOODS)
	assert_eq(LevelTheme.get_of_level(19), LevelTheme.Id.WOODS)
	assert_eq(LevelTheme.get_of_level(20), LevelTheme.Id.DESERT)
	assert_eq(LevelTheme.get_of_level(151), LevelTheme.Id.HALLOWEEN)
	assert_eq(LevelTheme.get_of_level(170), LevelTheme.NONE, "ids libres")
	assert_eq(LevelTheme.get_of_level(LevelLoader.LEVEL_MECH), LevelTheme.NONE, "niveles de prueba")
	assert_eq(LevelTheme.get_of_level(-1), LevelTheme.NONE)
	assert_eq(LevelTheme.find(&"no_existe"), LevelTheme.NONE)


func test_every_theme_backdrop_is_dark_enough_for_the_player_colors() -> void:
	for theme: int in LevelTheme.COUNT:
		var label: String = "tema %s" % LevelTheme.get_key(theme)
		assert_lte(
			BackdropDesign.luminance(LevelTheme.get_center_color(theme)),
			BackdropDesign.MAX_LUMINANCE,
			"%s: centro" % label,
		)
		assert_lt(
			BackdropDesign.luminance(LevelTheme.get_edge_color(theme)),
			BackdropDesign.luminance(LevelTheme.get_center_color(theme)),
			"%s: el borde es mas oscuro que el centro" % label,
		)
		if theme == LevelTheme.Id.CLASSIC:
			continue
		var design: BackdropDesign = BackdropDesign.build(LevelTheme.FIRST_ID[theme])
		assert_eq(design.center_color, LevelTheme.get_center_color(theme), label)
		for backdrop_color: Color in design.get_backdrop_colors():
			for player_color: Color in PlayerRegistry.COLORS:
				assert_gte(
					BackdropDesign.contrast_ratio(player_color, backdrop_color),
					BackdropDesign.MIN_CONTRAST,
					"%s: contraste con un color de jugador" % label,
				)


func test_maps_of_a_theme_share_tint_and_differ_in_vignette() -> void:
	var first: BackdropDesign = BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.WOODS])
	var second: BackdropDesign = BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.WOODS] + 1)
	assert_eq(first.center_color, second.center_color)
	assert_eq(first.edge_color, second.edge_color)
	assert_ne(first.checksum(), second.checksum())
	assert_eq(first.checksum(), BackdropDesign.build(first.level_id).checksum(), "siempre el mismo")
	assert_ne(
		first.center_color,
		BackdropDesign.build(LevelTheme.FIRST_ID[LevelTheme.Id.HALLOWEEN]).center_color,
		"otro tema, otro matiz",
	)


func test_a_built_level_matches_its_def() -> void:
	var def: LevelDef = _make_def()
	assert_eq(def.validate().size(), 0, "; ".join(def.validate()))
	var level: Level = LevelBuilder.build(def)
	add_child_autofree(level)
	assert_eq(level.display_name, "De prueba")
	assert_eq(level.get_pieces().size(), 3)
	assert_eq(level.get_piece("Solid0").rect, Rect2(-640.0, 0.0, 1280.0, 64.0))
	assert_false(level.get_piece("Solid0").oneway)
	assert_eq(level.get_piece("Plat1").rect, Rect2(180.0, -160.0, 280.0, 48.0))
	assert_true(level.get_piece("Plat1").oneway)
	var body: StaticBody2D = level.get_node("Plat0") as StaticBody2D
	assert_eq(body.collision_layer, Layers.WORLD_ONEWAY)
	assert_eq(body.collision_mask, 0, "lo estatico lleva mascara 0")
	assert_eq((level.get_node("Solid0") as StaticBody2D).collision_layer, Layers.WORLD_SOLID)
	var points: Array[SpawnPoint] = level.get_spawn_points()
	assert_eq(points.size(), 4)
	assert_eq(points[0].global_position, Vector2(-500.0, -80.0), "la cadera, 80 px sobre el suelo")
	assert_eq(points[3].global_position, Vector2(320.0, -240.0))
	assert_eq(level.blast_rect, Rect2(-1240.0, -860.0, 2480.0, 1524.0), "zona de muerte automatica")
	assert_eq(level.validate().size(), 0, "; ".join(level.validate()))


func test_pieces_become_hazard_anchors_with_their_params() -> void:
	var def: LevelDef = _make_def()
	def.pieces = [
		{
			"kind": "ghost",
			"rect": Rect2(-100.0, -330.0, 200.0, 48.0),
			"phase_ms": 2500,
			"gone_ms": 900,
		},
		{ "kind": "spikes", "rect": Rect2(-60.0, -48.0, 120.0, 48.0) },
		{
			"kind": "platform",
			"rect": Rect2(500.0, -330.0, 200.0, 48.0),
			"travel": Vector2(0.0, -100.0),
			"period_ms": 3000,
		},
		{ "kind": "conveyor", "rect": Rect2(-700.0, -330.0, 200.0, 48.0), "speed": 200 },
	]
	assert_eq(def.validate().size(), 0, "; ".join(def.validate()))
	var level: Level = LevelBuilder.build(def)
	add_child_autofree(level)
	var anchors: Array[HazardAnchor] = level.get_hazard_anchors()
	assert_eq(anchors.size(), 4)
	assert_eq(anchors[0].kind, HazardAnchor.Kind.GHOST)
	assert_eq(anchors[0].get_rect(), Rect2(-100.0, -330.0, 200.0, 48.0))
	var blink: MechBlink = anchors[0].params as MechBlink
	assert_not_null(blink)
	assert_eq(blink.phase_ms, 2500)
	assert_eq(blink.gone_ms, 900)
	assert_eq(blink.solid_ms, 2600, "lo que no se escribe queda por defecto")
	assert_eq(anchors[1].kind, HazardAnchor.Kind.SPIKES)
	assert_null(anchors[1].params, "los pinchos no llevan parametros")
	var path: MechPath = anchors[2].params as MechPath
	assert_eq(path.travel, Vector2(0.0, -100.0))
	assert_eq(path.period_ms, 3000)
	assert_almost_eq(
		(anchors[3].params as MechBelt).speed,
		200.0,
		0.001,
		"un entero vale de decimal",
	)
	var traps: Array[Trap] = TrapAuthority.build_traps(level)
	assert_eq(traps.size(), 4)
	assert_true(traps[0] is MechGhost)
	assert_eq((traps[0] as MechGhost).blink.phase_ms, 2500)
	for trap: Trap in traps:
		trap.free()


func test_every_piece_kind_has_a_word_and_the_right_params() -> void:
	for kind: int in HazardAnchor.Kind.size():
		if kind == HazardAnchor.Kind.NONE:
			assert_eq(LevelDef.get_kind_key(kind), "")
			continue
		var key: String = LevelDef.get_kind_key(kind)
		assert_false(key.is_empty(), "el tipo %d se puede escribir en un mapa" % kind)
		var trap: Trap = TrapAuthority.make_trap(kind)
		# Cada pieza acepta el recurso de parametros que le toca (o ninguno).
		trap.configure(LevelDef.make_params(kind))
		trap.free()
	assert_true(LevelDef.make_params(HazardAnchor.Kind.GHOST) is MechBlink)
	assert_true(LevelDef.make_params(HazardAnchor.Kind.PLATFORM) is MechPath)
	assert_true(LevelDef.make_params(HazardAnchor.Kind.CONVEYOR) is MechBelt)
	assert_true(LevelDef.make_params(HazardAnchor.Kind.CRUSHER) is MechCrush)
	assert_true(LevelDef.make_params(HazardAnchor.Kind.PILLAR) is MechSink)
	assert_true(LevelDef.make_params(HazardAnchor.Kind.SWEEP_LASER) is MechSweep)
	assert_true(LevelDef.make_params(HazardAnchor.Kind.PENDULUM) is MechSwing)
	assert_null(LevelDef.make_params(HazardAnchor.Kind.LAVA))


func test_a_badly_written_def_says_what_is_wrong() -> void:
	var def: LevelDef = _make_def()
	def.id = 40
	def.display_name = "  "
	def.spawns = PackedVector2Array([Vector2.ZERO])
	def.solids = [Rect2(0.0, 0.0, -10.0, 64.0)]
	def.pieces = [
		{ "kind": "fantasma", "rect": Rect2(0.0, 0.0, 100.0, 48.0) },
		{ "kind": "ghost" },
		{ "kind": "ghost", "rect": Rect2(0.0, 0.0, 100.0, 48.0), "speed": 3 },
		{ "kind": "ghost", "rect": Rect2(0.0, 0.0, 100.0, 48.0), "phase_ms": "tarde" },
		{ "kind": "ghost", "rect": Rect2(0.0, 0.0, 100.0, 48.0), "warning_ms": 100 },
		{ "kind": "spikes", "rect": Rect2(0.0, 0.0, 100.0, 48.0), "phase_ms": 100 },
	]
	def.weapons = [{ "weapon": "pistol" }]
	var problems: PackedStringArray = def.validate()
	_expect(problems, "el id 40 no esta en el rango del tema 'woods' (10-19)")
	_expect(problems, "no tiene nombre")
	_expect(problems, "el solido 0 no tiene un rectangulo valido")
	_expect(problems, "tiene 1 puntos de aparicion; deben ser 4")
	_expect(problems, "pieza 1: \"rect\" debe ser un Rect2 con ancho y alto positivos")
	_expect(problems, "pieza 2: el tipo \"ghost\" no tiene el parametro \"speed\"")
	_expect(problems, "pieza 3: el parametro \"phase_ms\" no es del tipo que toca")
	_expect(problems, "pieza 4: avisa menos de 400 ms antes de irse")
	_expect(problems, "pieza 5: el tipo \"spikes\" no tiene el parametro \"phase_ms\"")
	_expect(problems, "arma 0: hacen falta \"weapon\" (texto) y \"at\" (Vector2)")
	var kind_problem: bool = false
	for problem: String in problems:
		kind_problem = kind_problem or problem.begins_with("pieza 0: \"kind\" debe ser uno de:")
	assert_true(kind_problem, "; ".join(problems))
	def = _make_def()
	def.theme = &"selva"
	_expect(def.validate(), "el tema 'selva' no existe")
	def.theme = &"classic"
	_expect(
		def.validate(),
		"el tema clasico es de los niveles hechos a mano: no admite mapas de datos",
	)


func test_blast_rect_can_be_written_by_hand() -> void:
	var def: LevelDef = _make_def()
	def.blast_rect = Rect2(-1000.0, -900.0, 2000.0, 1500.0)
	assert_eq(def.get_blast_rect(), Rect2(-1000.0, -900.0, 2000.0, 1500.0))
	var level: Level = LevelBuilder.build(def)
	assert_eq(level.blast_rect, def.blast_rect)
	level.free()
	def.blast_rect = Rect2()
	assert_eq(def.get_bounds(), Rect2(-640.0, -160.0, 1280.0, 224.0))


func test_the_skin_draws_the_level_and_can_be_swapped() -> void:
	var level: Level = LevelBuilder.build(_make_def())
	add_child_autofree(level)
	var skin: LevelSkin = level.get_skin()
	assert_not_null(skin)
	level.set_look(Color.RED, Color.GREEN, Color.BLUE)
	assert_eq(skin.fill_color, Color.RED, "set_look pone los colores en el aspecto")
	assert_eq(skin.edge_color, Color.GREEN)
	assert_eq(skin.oneway_color, Color.BLUE)
	var other: LevelSkin = LevelSkin.new()
	level.set_skin(other)
	assert_eq(level.get_skin(), other)
	level.set_skin(null)
	assert_eq(level.get_skin(), other, "sin aspecto no se cambia nada")
	# Los niveles de escena tambien tienen el suyo.
	var classic: Level = LevelLoader.make_level(LevelLoader.LEVEL_01)
	add_child_autofree(classic)
	assert_not_null(classic.get_skin())


func test_loader_makes_scene_levels_and_data_maps() -> void:
	var classic: Level = LevelLoader.make_level(LevelLoader.LEVEL_02)
	add_child_autofree(classic)
	assert_eq(classic.display_name, "Dos islas")
	assert_null(LevelLoader.make_level(199), "ese nivel no existe")
	assert_false(LevelLoader.has_level(199))
	assert_eq(LevelLoader.get_level_name(199), "")
	assert_gt(LevelCatalog.get_map_ids().size(), 0)
	for level_id: int in LevelCatalog.get_map_ids():
		assert_true(LevelLoader.has_level(level_id), "mapa %d" % level_id)
		assert_null(LevelLoader.get_scene(level_id), "un mapa de datos no tiene escena")
		assert_eq(LevelLoader.get_level_name(level_id), LevelCatalog.get_def(level_id).display_name)


## Un mapa pequeno y valido: un suelo y dos plataformas.
func _make_def() -> LevelDef:
	var def: LevelDef = LevelDef.new()
	def.id = 19
	def.theme = &"woods"
	def.display_name = "De prueba"
	def.solids = [Rect2(-640.0, 0.0, 1280.0, 64.0)]
	def.platforms = [Rect2(-460.0, -160.0, 280.0, 48.0), Rect2(180.0, -160.0, 280.0, 48.0)]
	def.spawns = PackedVector2Array(
		[Vector2(-500.0, 0.0), Vector2(-60.0, 0.0), Vector2(100.0, 0.0), Vector2(320.0, -160.0)]
	)
	return def


func _expect(problems: PackedStringArray, expected: String) -> void:
	assert_true(problems.has(expected), "falta '%s' en: %s" % [expected, "; ".join(problems)])
