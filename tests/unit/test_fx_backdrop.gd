extends GutTest
## Fondos generados por codigo (BackdropDesign) y como los coloca Backdrop: mismos datos para el
## mismo nivel, distintos entre niveles, una vineta fuerte y valida que cubre la pantalla y colores
## lo bastante oscuros para que se vea a los cuatro jugadores.


func test_same_level_gives_the_same_design() -> void:
	for level_id: int in BackdropDesign.DESIGN_COUNT:
		var first: BackdropDesign = BackdropDesign.build(level_id)
		var second: BackdropDesign = BackdropDesign.build(level_id)
		assert_eq(first.checksum(), second.checksum(), "nivel %d" % level_id)
		assert_eq(first.checksum().length(), 16)
		assert_eq(first.focus, second.focus)
		assert_eq(first.outer, second.outer)
		assert_eq(first.vignette.points, second.vignette.points)
		assert_eq(first.vignette.colors, second.vignette.colors)
		assert_eq(first.vignette.indices, second.vignette.indices)


func test_every_level_has_its_own_design() -> void:
	var sums: PackedStringArray = PackedStringArray()
	var centers: PackedColorArray = PackedColorArray()
	var focuses: PackedVector2Array = PackedVector2Array()
	for level_id: int in LevelLoader.get_level_count():
		var design: BackdropDesign = BackdropDesign.build(level_id)
		assert_false(sums.has(design.checksum()), "la huella del nivel %d es nueva" % level_id)
		assert_false(centers.has(design.center_color), "el matiz del nivel %d es nuevo" % level_id)
		assert_false(focuses.has(design.focus), "el foco del nivel %d es nuevo" % level_id)
		sums.append(design.checksum())
		centers.append(design.center_color)
		focuses.append(design.focus)
	assert_eq(sums.size(), 6, "hay un fondo por cada uno de los 6 niveles")
	assert_eq(LevelLoader.get_level_count(), BackdropDesign.DESIGN_COUNT)


func test_levels_beyond_the_table_reuse_a_tint_with_another_vignette() -> void:
	var base: BackdropDesign = BackdropDesign.build(1)
	var later: BackdropDesign = BackdropDesign.build(1 + BackdropDesign.DESIGN_COUNT)
	assert_eq(later.center_color, base.center_color)
	assert_eq(later.edge_color, base.edge_color)
	assert_ne(later.checksum(), base.checksum())
	assert_eq(
		BackdropDesign.build(-1).center_color,
		BackdropDesign.build(5).center_color,
		"un id negativo no rompe",
	)


func test_tints_are_all_dark_navy_variations() -> void:
	# Sobrio: los seis matices son variaciones pequenas del mismo gris azulado oscuro.
	var reference: Color = BackdropDesign.CENTER[0]
	for level_id: int in BackdropDesign.DESIGN_COUNT:
		var design: BackdropDesign = BackdropDesign.build(level_id)
		var center: Color = design.center_color
		var where: String = "nivel %d" % level_id
		assert_lt(absf(center.r - reference.r), 0.06, "%s: rojo parecido" % where)
		assert_lt(absf(center.g - reference.g), 0.06, "%s: verde parecido" % where)
		assert_lt(absf(center.b - reference.b), 0.06, "%s: azul parecido" % where)
		assert_lt(center.s, 0.4, "%s: grisaceo en el centro" % where)
		assert_lt(maxf(maxf(center.r, center.g), center.b), 0.3, "%s: oscuro" % where)
		assert_lt(design.edge_color.v, 0.15, "%s: bordes casi negros" % where)
		assert_lte(absf(design.focus.x), BackdropDesign.FOCUS_RANGE.x)
		assert_lte(absf(design.focus.y), BackdropDesign.FOCUS_RANGE.y)
		assert_between(
			design.outer,
			BackdropDesign.VIGNETTE_OUTER_MIN,
			BackdropDesign.VIGNETTE_OUTER_MAX,
		)


func test_vignette_is_light_in_the_middle_and_almost_black_at_the_edges() -> void:
	for level_id: int in BackdropDesign.DESIGN_COUNT:
		var design: BackdropDesign = BackdropDesign.build(level_id)
		var middle: float = BackdropDesign.luminance(design.color_at(0.0))
		var half: float = BackdropDesign.luminance(design.color_at(0.6))
		var border: float = BackdropDesign.luminance(design.color_at(1.0))
		var corner: float = BackdropDesign.luminance(design.color_at(1.6))
		var where: String = "nivel %d" % level_id
		assert_eq(design.color_at(0.0), design.center_color, "%s: el centro" % where)
		assert_gt(middle, half, "%s: se oscurece hacia fuera" % where)
		assert_gt(half, border, "%s: se oscurece hacia fuera" % where)
		assert_gte(border, corner, "%s: las esquinas, lo mas oscuro" % where)
		assert_gt(middle, 4.0 * border, "%s: la vineta es fuerte" % where)
		assert_lt(corner, 0.006, "%s: las esquinas son casi negras" % where)
		# Nunca vuelve a aclararse.
		var previous: float = middle
		for step: int in range(1, 37):
			var value: float = BackdropDesign.luminance(design.color_at(step * 0.05))
			assert_lte(value, previous + 0.00001, "%s: radio %.2f" % [where, step * 0.05])
			previous = value


func test_vignette_mesh_is_valid_and_covers_the_screen() -> void:
	for level_id: int in BackdropDesign.DESIGN_COUNT:
		var design: BackdropDesign = BackdropDesign.build(level_id)
		var mesh: BackdropDesign.Layer = design.vignette
		var where: String = "nivel %d" % level_id
		assert_eq(mesh.points.size(), mesh.colors.size(), "%s: un color por vertice" % where)
		assert_eq(mesh.indices.size() % 3, 0, "%s: triangulos enteros" % where)
		assert_eq(
			mesh.points.size(),
			1 + BackdropDesign.VIGNETTE_RINGS * BackdropDesign.VIGNETTE_SEGMENTS,
		)
		assert_eq(mesh.points[0], design.focus, "%s: el abanico sale del foco" % where)
		var in_range: bool = true
		var finite: bool = true
		for point: Vector2 in mesh.points:
			finite = finite and point.is_finite()
		for vertex: int in mesh.indices:
			in_range = in_range and vertex >= 0 and vertex < mesh.points.size()
		assert_true(finite, "%s: puntos finitos" % where)
		assert_true(in_range, "%s: indices dentro de los puntos" % where)
		# El ultimo anillo es un poligono: su lado queda algo mas cerca del foco que sus vertices.
		var reach: float = BackdropDesign.VIGNETTE_REACH * cos(
			PI / BackdropDesign.VIGNETTE_SEGMENTS
		)
		for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			assert_gt(
				reach,
				corner.distance_to(design.focus),
				"%s: la malla llega a la esquina %s" % [where, corner],
			)
		assert_lt(design.get_triangle_count(), 2500, "%s: sin pasarse de triangulos" % where)


func test_luminance_and_contrast_follow_wcag() -> void:
	assert_almost_eq(BackdropDesign.luminance(Color.WHITE), 1.0, 0.001)
	assert_almost_eq(BackdropDesign.luminance(Color.BLACK), 0.0, 0.001)
	assert_almost_eq(BackdropDesign.luminance(Color(1.0, 0.0, 0.0)), 0.2126, 0.001)
	assert_almost_eq(BackdropDesign.luminance(Color(3.0, 3.0, 3.0)), 1.0, 0.001, "se recorta a 1")
	assert_almost_eq(BackdropDesign.contrast_ratio(Color.WHITE, Color.BLACK), 21.0, 0.01)
	assert_almost_eq(BackdropDesign.contrast_ratio(Color.BLACK, Color.WHITE), 21.0, 0.01)
	assert_almost_eq(BackdropDesign.contrast_ratio(Color.GRAY, Color.GRAY), 1.0, 0.001)


func test_every_player_color_stands_out_on_every_backdrop_color() -> void:
	var lowest: float = INF
	for level_id: int in BackdropDesign.DESIGN_COUNT:
		var design: BackdropDesign = BackdropDesign.build(level_id)
		for color: Color in design.get_backdrop_colors():
			assert_lte(
				BackdropDesign.luminance(color),
				BackdropDesign.MAX_LUMINANCE,
				"nivel %d: %s es lo bastante oscuro" % [level_id, color.to_html(false)],
			)
			for player_color: Color in PlayerRegistry.COLORS:
				var contrast: float = BackdropDesign.contrast_ratio(player_color, color)
				lowest = minf(lowest, contrast)
				assert_gte(
					contrast,
					BackdropDesign.MIN_CONTRAST,
					"nivel %d: %s sobre %s"
					% [level_id, player_color.to_html(false), color.to_html(false)],
				)
	gut.p("contraste mas bajo entre un jugador y un color de fondo: %.2f" % lowest)


func test_platforms_are_flat_and_slightly_lighter_than_the_backdrop() -> void:
	for level_id: int in BackdropDesign.DESIGN_COUNT:
		var design: BackdropDesign = BackdropDesign.build(level_id)
		var where: String = "nivel %d" % level_id
		var fill: float = BackdropDesign.luminance(design.platform_fill)
		var back: float = BackdropDesign.luminance(design.center_color)
		assert_gt(fill, back * 1.8, "%s: la plataforma se distingue del fondo" % where)
		assert_lt(
			BackdropDesign.contrast_ratio(design.platform_fill, design.center_color),
			2.2,
			"%s: pero solo un poco mas clara (sobria)" % where,
		)
		assert_gt(
			BackdropDesign.luminance(design.platform_edge),
			fill,
			"%s: la linea de arriba, algo mas clara" % where,
		)
		assert_gt(
			BackdropDesign.luminance(design.oneway_color),
			BackdropDesign.luminance(design.platform_edge),
			"%s: la atravesable, mas clara que los solidos" % where,
		)
		# Ni las plataformas resplandecen: quedan por debajo del umbral del glow.
		var strongest: float = maxf(
			maxf(design.oneway_color.r, design.oneway_color.g),
			design.oneway_color.b,
		)
		assert_lt(
			Color(strongest, 0.0, 0.0).srgb_to_linear().r,
			FxRig.GLOW_THRESHOLD,
			"%s: la plataforma mas clara no resplandece" % where,
		)


func test_backdrop_node_shows_and_clears_a_design() -> void:
	var backdrop: Backdrop = Backdrop.new()
	add_child_autofree(backdrop)
	assert_false(backdrop.visible, "sin nivel no se ve")
	assert_eq(backdrop.layer, Backdrop.LAYER_INDEX)
	assert_lt(backdrop.layer, 0, "va por detras del mundo")
	assert_false(backdrop.follow_viewport_enabled, "va pegado a la pantalla, no al mundo")
	# La vineta, el bosque (solo en los mapas del Bosque, sub-fase 10a) y el dibujo tenue del viaje de
	# la corona (docs/LORE.md). Sin nivel del Bosque, el bosque no se ve.
	assert_eq(
		backdrop.get_child_count(),
		3,
		"la vineta, el bosque y el viaje de la corona, nada mas",
	)
	assert_false(backdrop.get_woods().visible, "sin nivel del Bosque no hay bosque")
	assert_not_null(backdrop.get_story())
	var design: BackdropDesign = BackdropDesign.build(3)
	var screen: Vector2 = backdrop.get_viewport().get_visible_rect().size
	backdrop.show_design(design)
	assert_true(backdrop.visible)
	assert_eq(backdrop.get_design(), design)
	assert_almost_eq(backdrop.get_vignette_extent(), screen, Vector2(0.01, 0.01))
	backdrop.clear()
	assert_false(backdrop.visible)
	assert_null(backdrop.get_design())
