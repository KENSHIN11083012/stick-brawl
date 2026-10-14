extends GutTest
## Tabla de niveles y reglas de diseno que Level.validate() comprueba sin simular. Los niveles rotos
## se fabrican aqui a partir de una copia del nivel 1; lo que depende de la fisica (quedar de pie,
## llegar a cada plataforma, caer fuera) lo prueba el escenario levels_all.

const NAMES: Array[String] = [
	"Nivel de prueba",
	"Clasico",
	"Dos islas",
	"La torre",
	"El puente",
	"Islotes",
]
const HAZARDS: Array[int] = [
	HazardAnchor.Kind.NONE,
	HazardAnchor.Kind.CRATES,
	HazardAnchor.Kind.SAW,
	HazardAnchor.Kind.LASER,
	HazardAnchor.Kind.SPIKES,
	HazardAnchor.Kind.LAVA,
]


func test_level_ids_are_stable() -> void:
	# Estos numeros viajan en los mensajes: cambiarlos rompe la compatibilidad entre versiones.
	assert_eq(LevelLoader.LEVEL_TEST, 0)
	assert_eq(LevelLoader.LEVEL_01, 1)
	assert_eq(LevelLoader.LEVEL_02, 2)
	assert_eq(LevelLoader.LEVEL_03, 3)
	assert_eq(LevelLoader.LEVEL_04, 4)
	assert_eq(LevelLoader.LEVEL_05, 5)
	assert_eq(LevelLoader.get_level_count(), 6)


func test_level_names_come_from_the_scenes() -> void:
	for level_id: int in LevelLoader.get_level_count():
		assert_eq(LevelLoader.get_level_name(level_id), NAMES[level_id], "nivel %d" % level_id)
		assert_eq(_make(level_id).display_name, NAMES[level_id], "nivel %d" % level_id)
	assert_eq(LevelLoader.get_level_name(LevelLoader.get_level_count()), "")
	assert_eq(LevelLoader.get_level_name(LevelLoader.NO_LEVEL), "")


func test_every_level_is_valid() -> void:
	for level_id: int in LevelLoader.get_level_count():
		var problems: PackedStringArray = _make(level_id).validate()
		assert_eq(
			problems.size(),
			0,
			"nivel %d (%s): %s" % [level_id, NAMES[level_id], "; ".join(problems)],
		)


func test_every_level_has_four_spawn_points_in_view() -> void:
	for level_id: int in LevelLoader.get_level_count():
		var level: Level = _make(level_id)
		var points: Array[SpawnPoint] = level.get_spawn_points()
		assert_eq(points.size(), 4, "nivel %d" % level_id)
		var view: Rect2 = level.get_camera_rect()
		assert_true(
			level.blast_rect.encloses(view),
			"nivel %d: el encuadre cabe en la zona" % level_id,
		)
		for point: SpawnPoint in points:
			assert_true(
				view.has_point(point.global_position),
				"nivel %d punto %d" % [level_id, point.index],
			)
		for piece: Level.Piece in level.get_pieces():
			assert_true(
				view.encloses(piece.rect),
				"nivel %d: %s a la vista" % [level_id, piece.label],
			)
			assert_lt(absf(piece.rect.position.x), Level.MAX_COORDINATE)
			assert_lt(absf(piece.rect.end.y), Level.MAX_COORDINATE)


func test_each_new_level_reserves_its_own_hazard_kind() -> void:
	assert_eq(_make(LevelLoader.LEVEL_TEST).get_hazard_anchors().size(), 0, "el de prueba no lleva")
	for level_id: int in range(LevelLoader.LEVEL_01, LevelLoader.get_level_count()):
		var anchors: Array[HazardAnchor] = _make(level_id).get_hazard_anchors()
		assert_gt(anchors.size(), 0, "nivel %d: tiene trampas previstas" % level_id)
		for anchor: HazardAnchor in anchors:
			assert_eq(anchor.kind, HAZARDS[level_id], "nivel %d: %s" % [level_id, anchor.name])
			assert_gte(minf(anchor.size.x, anchor.size.y), Level.MIN_HAZARD_SIZE)


func test_no_spawn_point_is_inside_or_near_a_trap() -> void:
	# Las trampas de verdad (Fase 8), no solo el rectangulo que declara su HazardAnchor: todo lo que
	# cada una llega a ocupar a lo largo del tiempo, y donde esta en cada instante de 20 s de ronda.
	# En todos los niveles: los de escena y cada mapa de datos del catalogo (trampas y mecanicas).
	var level_ids: Array[int] = []
	for level_id: int in LevelLoader.get_level_count():
		level_ids.append(level_id)
	level_ids.append_array(LevelCatalog.get_map_ids())
	for level_id: int in level_ids:
		var level: Level = _make(level_id)
		var view: Rect2 = level.get_camera_rect()
		var traps: Array[Trap] = TrapAuthority.build_traps(level)
		assert_eq(traps.size(), level.get_hazard_anchors().size(), "nivel %d" % level_id)
		for trap: Trap in traps:
			autofree(trap)
			var label: String = "nivel %d, trampa %d" % [level_id, trap.trap_id]
			var reach: Rect2 = trap.get_reach_rect()
			assert_true(view.encloses(reach), "%s: a la vista" % label)
			assert_true(level.blast_rect.encloses(reach), "%s: dentro de la zona de muerte" % label)
			for point: SpawnPoint in level.get_spawn_points():
				var hip: Vector2 = point.global_position
				var where: String = "%s, aparicion %d" % [label, point.index]
				assert_gte(
					Level.get_point_gap(hip, reach),
					Level.MIN_HAZARD_SPAWN_DISTANCE,
					"%s: lejos de todo lo que la trampa llega a ocupar" % where,
				)
				var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(
					SpawnManager.CONFIG,
					hip,
				)
				var nearest: float = INF
				var touched: bool = false
				for elapsed_ms: int in range(-3000, 20000, 25):
					nearest = minf(nearest, trap.get_gap_at(hip, elapsed_ms))
					touched = touched or trap.find_touch(pose, elapsed_ms) != Trap.NO_TOUCH
				assert_gte(nearest, Level.MIN_HAZARD_SPAWN_DISTANCE, "%s: en cada instante" % where)
				assert_false(touched, "%s: quien aparece no toca la trampa" % where)


func test_hazard_anchor_rect_and_names() -> void:
	var anchor: HazardAnchor = (_make(LevelLoader.LEVEL_02).get_node("HazardSaw") as HazardAnchor)
	assert_eq(anchor.get_rect(), Rect2(-48.0, -8.0, 96.0, 96.0))
	assert_eq(anchor.get_kind_name(), "sierra")
	assert_eq(HazardAnchor.get_name_of(HazardAnchor.Kind.LAVA), "lava")
	assert_eq(HazardAnchor.get_name_of(99), "desconocida")
	assert_eq(HazardAnchor.KIND_NAMES.size(), HazardAnchor.Kind.size())
	assert_eq(HazardAnchor.COLORS.size(), HazardAnchor.Kind.size())


func test_pieces_know_their_layer_and_name() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	assert_eq(level.get_pieces().size(), 4)
	assert_eq(level.get_piece("Floor").rect, Rect2(-640.0, 0.0, 1280.0, 64.0))
	assert_false(level.get_piece("Floor").oneway)
	assert_eq(level.get_piece("PlatformTop").rect, Rect2(-140.0, -320.0, 280.0, 48.0))
	assert_true(level.get_piece("PlatformTop").oneway)
	assert_null(level.get_piece("NoExiste"))
	assert_eq(level.get_bounds(), Rect2(-640.0, -320.0, 1280.0, 384.0))


func test_rect_gap() -> void:
	var a: Rect2 = Rect2(0.0, 0.0, 100.0, 50.0)
	assert_eq(Level.get_rect_gap(a, Rect2(130.0, 10.0, 20.0, 20.0)), 30.0, "al lado")
	assert_eq(Level.get_rect_gap(a, Rect2(10.0, -90.0, 20.0, 20.0)), 70.0, "encima")
	assert_eq(Level.get_rect_gap(a, Rect2(103.0, 54.0, 20.0, 20.0)), 5.0, "en diagonal")
	assert_eq(Level.get_rect_gap(a, Rect2(100.0, 0.0, 20.0, 20.0)), 0.0, "pegados")
	assert_eq(Level.get_rect_gap(a, Rect2(50.0, 10.0, 20.0, 20.0)), 0.0, "uno dentro del otro")
	assert_eq(Level.get_point_gap(Vector2(50.0, -200.0), a), 200.0)
	assert_eq(Level.get_point_gap(Vector2(50.0, 25.0), a), 0.0)

# --- Niveles rotos a proposito: cada regla dice lo suyo ---


func test_a_broken_level_reports_every_problem() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_body(level, "PlatformTop").position = Vector2(0.0, -1100.0)
	_set_size(level, "Floor", Vector2(1280.0, 40.0))
	# Dentro de la plataforma izquierda (x -460..-180, y -160..-112).
	_spawn(level, 1).position = Vector2(-320.0, -136.0)
	(level.get_node("HazardCratesLeft") as HazardAnchor).position = Vector2(-320.0, -330.0)
	_remove(level, "Spawn3")
	var problems: PackedStringArray = level.validate()
	_expect(problems, "la geometria se sale de la zona de muerte por arriba")
	_expect(problems, "'Floor' mide 40 px de grosor (minimo 48)")
	_expect(problems, "el punto de aparicion 1 esta dentro de la geometria")
	_expect(
		problems,
		"la trampa 'HazardCratesLeft' esta a 58 px del punto de aparicion 0 (minimo 200)",
	)
	_expect(problems, "hay 3 puntos de aparicion; deben ser 4")


func test_spawn_inside_a_solid() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_spawn(level, 2).position = Vector2(100.0, 20.0)
	_expect_only(level, "el punto de aparicion 2 esta dentro de la geometria")


func test_platform_outside_the_blast_rect() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_body(level, "PlatformRight").position = Vector2(1400.0, -136.0)
	var problems: PackedStringArray = level.validate()
	_expect(problems, "la geometria se sale de la zona de muerte por la derecha")


func test_thin_solid() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_set_size(level, "PlatformTop", Vector2(280.0, 24.0))
	_expect_only(level, "'PlatformTop' mide 24 px de grosor (minimo 48)")


func test_anchor_too_close_to_a_spawn() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	(level.get_node("HazardCratesTop") as HazardAnchor).position = Vector2(0.0, -112.0)
	var problems: PackedStringArray = level.validate()
	assert_eq(problems.size(), 2, "; ".join(problems))
	_expect(
		problems,
		"la trampa 'HazardCratesTop' esta a 68 px del punto de aparicion 1 (minimo 200)",
	)
	_expect(
		problems,
		"la trampa 'HazardCratesTop' esta a 68 px del punto de aparicion 2 (minimo 200)",
	)


func test_three_spawn_points() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_remove(level, "Spawn3")
	_expect_only(level, "hay 3 puntos de aparicion; deben ser 4")


func test_five_spawn_points_are_too_many() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_remove(level, "HazardCratesLeft")
	var extra: SpawnPoint = SpawnPoint.new()
	extra.index = 4
	extra.position = Vector2(-560.0, -80.0)
	level.add_child(extra)
	_expect_only(level, "hay 5 puntos de aparicion; deben ser 4")


func test_spawn_indices_must_be_consecutive() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_spawn(level, 3).index = 7
	_expect_only(level, "los indices de aparicion no son 0..3 consecutivos")


func test_spawn_points_too_close_together() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_spawn(level, 2).position = Vector2(20.0, -80.0)
	_expect_only(level, "los puntos de aparicion 1 y 2 estan a 120 px (minimo 150)")


func test_spawn_without_ground_below() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_remove(level, "HazardCratesLeft")
	# Sobre el suelo pero a 200 px, y sin nada encima.
	_spawn(level, 1).position = Vector2(-560.0, -200.0)
	_expect_only(level, "el punto de aparicion 1 no tiene suelo debajo a menos de 120 px")
	# Fuera del suelo: debajo no hay nada.
	_spawn(level, 1).position = Vector2(-700.0, -80.0)
	_expect_only(level, "el punto de aparicion 1 no tiene suelo debajo a menos de 120 px")


func test_spawn_too_close_to_the_ground() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_spawn(level, 1).position = Vector2(-100.0, -40.0)
	_expect_only(level, "el punto de aparicion 1 esta a 40 px del suelo (minimo 60)")


func test_spawn_without_headroom() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	# En el suelo, debajo de la plataforma izquierda: la tiene a 32 px por encima de la cadera.
	_spawn(level, 1).position = Vector2(-320.0, -80.0)
	_expect_only(level, "el punto de aparicion 1 tiene geometria a menos de 130 px por encima")


func test_spawn_outside_the_blast_rect() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_spawn(level, 0).position = Vector2(-1400.0, -80.0)
	var problems: PackedStringArray = level.validate()
	_expect(problems, "el punto de aparicion 0 esta fuera de la zona de muerte")
	_expect(problems, "el punto de aparicion 0 queda fuera del encuadre")


func test_gap_that_can_wedge_a_ragdoll() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	# La plataforma izquierda queda a 30 px del borde de la de arriba, a la misma altura.
	_body(level, "PlatformLeft").position = Vector2(-310.0, -296.0)
	_spawn(level, 0).position = Vector2(-310.0, -400.0)
	_expect_only(
		level,
		"entre 'PlatformLeft' y 'PlatformTop' queda un hueco de 30 px (o menos de 8 o mas de 60)",
	)


func test_floor_made_of_two_pieces() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	# Pegada a la de arriba y a su altura: un suelo con costura.
	_body(level, "PlatformLeft").position = Vector2(-280.0, -296.0)
	_spawn(level, 0).position = Vector2(-280.0, -400.0)
	_expect_only(
		level,
		"'PlatformLeft' y 'PlatformTop' forman un mismo suelo con dos piezas (debe ser una sola forma)",
	)


func test_stacked_oneway_platforms_need_room() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	var top: Rect2 = level.get_piece("PlatformTop").rect
	var left: StaticBody2D = _body(level, "PlatformLeft")
	assert_eq(top.size.y, Level.MIN_SOLID_THICKNESS, "la de arriba mide 48 px de grosor")
	# La plataforma izquierda se mete 18 px bajo la de arriba, que queda 160 px por encima: entre
	# las dos quedan 112 px, justo lo que mide el stickman.
	left.position = Vector2(-262.0, -136.0)
	assert_almost_eq(level.get_piece("PlatformLeft").rect.position.y - top.position.y, 160.0, 0.01)
	_expect_only(
		level,
		"entre las plataformas atravesables 'PlatformLeft' y 'PlatformTop', una sobre otra, quedan 112 px libres (minimo 132)",
	)
	# Con 180 px entre sus partes de arriba (132 libres) ya vale: es el minimo.
	left.position = Vector2(-262.0, -116.0)
	assert_almost_eq(
		Level.get_oneway_headroom(top, level.get_piece("PlatformLeft").rect),
		Level.MIN_ONEWAY_HEADROOM,
		0.01,
	)
	assert_false(_has_stack_problem(level), "con 132 px libres vale")
	# Un pixel menos, no.
	left.position = Vector2(-262.0, -117.0)
	assert_true(_has_stack_problem(level), "con 131 px libres no vale")
	# Muy separadas tampoco se estorban.
	left.position = Vector2(-262.0, 114.0)
	assert_false(_has_stack_problem(level))


func test_oneway_headroom_fits_a_standing_stickman() -> void:
	var config: StickmanConfig = preload("res://data/stickman_config.tres")
	# De los pies a la coronilla, de pie: la altura de la cadera y, de ahi, a lo alto de la cabeza.
	var head_top: float = (
		config.get_center_offsets()[Segment.Id.HEAD].y - config.radii[Segment.Id.HEAD]
	)
	var height: float = config.stand_height - head_top
	gut.p("stickman de pie: %.1f px" % height)
	assert_between(
		Level.MIN_ONEWAY_HEADROOM - height,
		12.0,
		40.0,
		"cabe de pie, con algo de holgura",
	)
	# El hueco no depende del orden en que se den las dos plataformas.
	var upper: Rect2 = Rect2(0.0, -180.0, 400.0, 48.0)
	var lower: Rect2 = Rect2(100.0, 0.0, 400.0, 48.0)
	assert_almost_eq(Level.get_oneway_headroom(upper, lower), 132.0, 0.01)
	assert_almost_eq(Level.get_oneway_headroom(lower, upper), 132.0, 0.01)
	# Lo que pedia la regla de antes (410 px entre partes de arriba) sigue valiendo de sobra.
	assert_gt(410.0 - Level.MIN_SOLID_THICKNESS, Level.MIN_ONEWAY_HEADROOM)


func _has_stack_problem(level: Level) -> bool:
	for problem: String in level.validate():
		if problem.begins_with("entre las plataformas atravesables"):
			return true
	return false


func test_body_rules_of_the_collision_table() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_body(level, "PlatformLeft").collision_mask = Layers.WORLD_SOLID
	_expect_only(level, "'PlatformLeft' tiene mascara de colision (debe ser 0)")
	_body(level, "PlatformLeft").collision_mask = 0
	_body(level, "PlatformLeft").collision_layer = Layers.HAZARD
	_expect_only(level, "'PlatformLeft' no esta en la capa world_solid ni en world_oneway")
	_body(level, "PlatformLeft").collision_layer = Layers.WORLD_ONEWAY
	(_body(level, "PlatformTop").get_node("Shape") as CollisionShape2D).one_way_collision = true
	_expect_only(level, "'PlatformTop' usa one_way_collision (se atraviesa por mascara)")


func test_rotated_body() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_body(level, "PlatformTop").rotation = 0.2
	_expect(level.validate(), "'PlatformTop' esta girado o escalado")


func test_blast_margins() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	level.blast_rect = Rect2(-840.0, -1000.0, 1680.0, 1680.0)
	var problems: PackedStringArray = level.validate()
	assert_eq(problems.size(), 2, "; ".join(problems))
	_expect(
		problems,
		"por la izquierda hay 200 px entre la geometria y la zona de muerte (entre 300 y 700)",
	)
	_expect(
		problems,
		"por la derecha hay 200 px entre la geometria y la zona de muerte (entre 300 y 700)",
	)
	level.blast_rect = Rect2(-1260.0, -720.0, 2520.0, 1700.0)
	problems = level.validate()
	assert_eq(problems.size(), 2, "; ".join(problems))
	_expect(
		problems,
		"por arriba hay 400 px entre la geometria y la zona de muerte (entre 500 y 1000)",
	)
	_expect(
		problems,
		"por abajo hay 916 px entre la geometria y la zona de muerte (entre 300 y 700)",
	)
	level.blast_rect = Rect2(-9000.0, -1000.0, 10260.0, 1680.0)
	_expect(level.validate(), "la zona de muerte sale de +-8000 px")


func test_anchor_rules() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	var anchor: HazardAnchor = level.get_node("HazardCratesTop") as HazardAnchor
	anchor.kind = HazardAnchor.Kind.NONE
	_expect_only(level, "la trampa 'HazardCratesTop' no tiene tipo")
	anchor.kind = HazardAnchor.Kind.CRATES
	anchor.size = Vector2(64.0, 20.0)
	_expect_only(level, "la trampa 'HazardCratesTop' mide menos de 48 px")
	anchor.size = Vector2(64.0, 64.0)
	# El encuadre acaba 400 px por encima de la plataforma mas alta (y = -720).
	anchor.position = Vector2(0.0, -700.0)
	_expect_only(level, "la trampa 'HazardCratesTop' queda fuera del encuadre")


func test_level_too_big_for_the_screen() -> void:
	var level: Level = _make(LevelLoader.LEVEL_01)
	_set_size(level, "Floor", Vector2(2600.0, 64.0))
	level.blast_rect = Rect2(-1800.0, -1000.0, 3600.0, 1680.0)
	_expect_only(level, "el encuadre mide 3000 x 934 px y no cabe en pantalla (maximo 2844 x 1600)")


func test_level_without_name_or_geometry() -> void:
	var level: Level = Level.new()
	add_child_autofree(level)
	var problems: PackedStringArray = level.validate()
	_expect(problems, "el nivel no tiene nombre")
	_expect(problems, "el nivel no tiene geometria")
	_expect(problems, "hay 0 puntos de aparicion; deben ser 4")

# --- Ayudas ---


func _make(level_id: int) -> Level:
	var level: Level = LevelLoader.make_level(level_id)
	add_child_autofree(level)
	return level


func _body(level: Level, body_name: String) -> StaticBody2D:
	return level.get_node(body_name) as StaticBody2D


func _spawn(level: Level, index: int) -> SpawnPoint:
	return level.get_node("Spawn%d" % index) as SpawnPoint


## Cambia el tamano de un cuerpo con una forma nueva (la de la escena la comparten varios cuerpos).
func _set_size(level: Level, body_name: String, size: Vector2) -> void:
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = size
	(_body(level, body_name).get_node("Shape") as CollisionShape2D).shape = shape


func _remove(level: Level, node_name: String) -> void:
	var node: Node = level.get_node(node_name)
	level.remove_child(node)
	node.free()


func _expect(problems: PackedStringArray, expected: String) -> void:
	assert_true(problems.has(expected), "falta '%s' en: %s" % [expected, "; ".join(problems)])


## El nivel tiene ese problema y ningun otro.
func _expect_only(level: Level, expected: String) -> void:
	var problems: PackedStringArray = level.validate()
	assert_eq(problems.size(), 1, "; ".join(problems))
	_expect(problems, expected)
