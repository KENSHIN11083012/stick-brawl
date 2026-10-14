extends GutTest
## TODO el catalogo de mapas de datos, uno por uno: se carga sin problemas, esta bien escrito
## (LevelDef.validate), cumple las reglas de diseno de siempre (Level.validate) y pasa la revision
## de LevelAudit (solapes, trampas contra apariciones, encuadre y caminos). Quien anade un mapa no
## toca este archivo: basta con que su mapa pase.
## Lo que depende de la fisica (caer de pie al aparecer, que no crezcan los nodos al cambiar de
## mapa) lo prueba el escenario maps_smoke.

const MAPS_DIR: String = "res://data/maps"
## Lo mas que puede tardar la revision de un mapa (ms): con 100 mapas, este test entero.
const MAX_MS_PER_MAP: float = 250.0


func test_the_catalog_loads_every_file_without_problems() -> void:
	var problems: PackedStringArray = LevelCatalog.get_load_problems()
	assert_eq(problems.size(), 0, "; ".join(problems))
	var files: int = 0
	for theme: int in LevelTheme.COUNT:
		var folder: String = "%s/%s" % [MAPS_DIR, LevelTheme.get_key(theme)]
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file_name: String in DirAccess.get_files_at(folder):
			if file_name.ends_with(LevelCatalog.MAP_EXTENSION):
				files += 1
	assert_eq(LevelCatalog.get_map_ids().size(), files, "cada archivo de data/maps es un mapa")
	for folder_name: String in DirAccess.get_directories_at(MAPS_DIR):
		assert_ne(
			LevelTheme.find(StringName(folder_name)),
			LevelTheme.NONE,
			"la carpeta data/maps/%s es de un tema que existe" % folder_name,
		)
	assert_false(
		DirAccess.dir_exists_absolute(
			"%s/%s" % [MAPS_DIR, LevelTheme.get_key(LevelTheme.Id.CLASSIC)]
		),
		"el tema clasico no lleva mapas de datos",
	)


func test_ids_are_unique_in_range_and_sorted() -> void:
	var ids: PackedInt32Array = LevelCatalog.get_map_ids()
	var seen: Dictionary[int, bool] = { }
	var previous: int = -1
	for level_id: int in ids:
		assert_false(seen.has(level_id), "id %d repetido" % level_id)
		seen[level_id] = true
		assert_gt(level_id, previous, "de menor a mayor")
		previous = level_id
		var def: LevelDef = LevelCatalog.get_def(level_id)
		assert_eq(def.id, level_id)
		var theme: int = def.get_theme_id()
		assert_ne(theme, LevelTheme.NONE, "mapa %d: tema" % level_id)
		assert_ne(theme, LevelTheme.Id.CLASSIC, "mapa %d: no es del clasico" % level_id)
		assert_eq(LevelTheme.get_of_level(level_id), theme, "mapa %d: id en el rango" % level_id)
		assert_null(
			LevelLoader.get_scene(level_id),
			"mapa %d: no pisa un nivel de escena" % level_id,
		)
		assert_lt(
			level_id,
			LevelLoader.LEVEL_MECH,
			"mapa %d: por debajo de los de prueba" % level_id,
		)
		assert_true(
			LevelCatalog.get_map_path(level_id).contains("/%s/" % def.theme),
			"mapa %d: en la carpeta de su tema" % level_id,
		)


func test_names_are_set_and_unique() -> void:
	var names: Dictionary[String, int] = { }
	for level_id: int in LevelCatalog.get_playable_ids():
		var level_name: String = LevelLoader.get_level_name(level_id)
		assert_false(level_name.strip_edges().is_empty(), "nivel %d: tiene nombre" % level_id)
		var key: String = level_name.strip_edges().to_lower()
		assert_false(
			names.has(key),
			"'%s' es el nombre de los niveles %d y %d" % [level_name, names.get(key, -1), level_id],
		)
		names[key] = level_id


func test_every_map_is_well_written_valid_and_passes_the_audit() -> void:
	var ids: PackedInt32Array = LevelCatalog.get_map_ids()
	assert_gt(ids.size(), 0, "hay mapas")
	var started_usec: int = Time.get_ticks_usec()
	for level_id: int in ids:
		var def: LevelDef = LevelCatalog.get_def(level_id)
		var label: String = "mapa %d (%s, %s)" % [level_id, def.display_name, def.theme]
		var written: PackedStringArray = def.validate()
		assert_eq(written.size(), 0, "%s, formato: %s" % [label, "; ".join(written)])
		var level: Level = LevelLoader.make_level(level_id)
		add_child_autofree(level)
		assert_eq(level.display_name, def.display_name, label)
		assert_eq(level.get_spawn_points().size(), Level.SPAWN_POINT_COUNT, label)
		var rules: PackedStringArray = level.validate()
		assert_eq(rules.size(), 0, "%s, reglas: %s" % [label, "; ".join(rules)])
		var audit: PackedStringArray = LevelAudit.audit(level)
		assert_eq(audit.size(), 0, "%s, revision: %s" % [label, "; ".join(audit)])
		assert_eq(
			TrapAuthority.build_traps(level).map(_free_trap).size(),
			def.pieces.size(),
			"%s: una pieza de verdad por cada pieza escrita" % label,
		)
	var elapsed_ms: float = (Time.get_ticks_usec() - started_usec) / 1000.0
	gut.p(
		"catalogo: %d mapas revisados en %.0f ms (%.1f ms por mapa)"
		% [ids.size(), elapsed_ms, elapsed_ms / ids.size()]
	)
	assert_lt(elapsed_ms / ids.size(), MAX_MS_PER_MAP, "la revision de un mapa es rapida")


func test_the_scene_levels_pass_the_same_audit() -> void:
	# La revision vale tambien para los niveles hechos a mano: si alguno no la pasara, el modelo
	# seria mas estricto que lo que ya se juega (el recorrido de levels_all los pisa enteros).
	var slowest_ms: float = 0.0
	for level_id: int in LevelLoader.get_level_count():
		var level: Level = LevelLoader.make_level(level_id)
		add_child_autofree(level)
		var started_usec: int = Time.get_ticks_usec()
		var audit: PackedStringArray = LevelAudit.audit(level)
		slowest_ms = maxf(slowest_ms, (Time.get_ticks_usec() - started_usec) / 1000.0)
		assert_eq(audit.size(), 0, "nivel %d: %s" % [level_id, "; ".join(audit)])
	# Estos si tienen trampas que hacen dano (se recorren instante a instante): lo que tarda el peor
	# da una idea de lo que costara un mapa cargado de trampas.
	gut.p("revision del nivel de escena mas lento: %.0f ms" % slowest_ms)
	assert_lt(slowest_ms, MAX_MS_PER_MAP, "la revision de un nivel con trampas es rapida")


func test_theme_levels_and_playable_ids() -> void:
	assert_eq(
		LevelCatalog.get_theme_levels(LevelTheme.Id.CLASSIC),
		PackedInt32Array([1, 2, 3, 4, 5]),
		"el clasico: los de escena menos el de prueba",
	)
	var all: PackedInt32Array = LevelCatalog.get_playable_ids()
	assert_eq(all.size(), 5 + LevelCatalog.get_map_ids().size())
	assert_false(all.has(LevelLoader.LEVEL_TEST), "el de prueba no es de juego")
	var total: int = 0
	for theme: int in LevelTheme.COUNT:
		var levels: PackedInt32Array = LevelCatalog.get_theme_levels(theme)
		total += levels.size()
		assert_lte(levels.size(), LevelTheme.get_capacity(theme), "tema %d: caben" % theme)
		for level_id: int in levels:
			assert_eq(LevelTheme.get_of_level(level_id), theme)
		var without: PackedInt32Array = LevelCatalog.get_playable_ids(1 << theme)
		assert_eq(without.size(), all.size() - levels.size(), "tema %d excluido" % theme)
		assert_eq(
			LevelCatalog.get_themes_with_levels().has(theme),
			not levels.is_empty(),
			"tema %d" % theme,
		)
	assert_eq(total, all.size())
	assert_eq(LevelCatalog.get_playable_ids((1 << LevelTheme.COUNT) - 1).size(), 0)

# --- La revision dice lo que toca con mapas rotos a proposito ---


func test_audit_finds_overlapping_pieces() -> void:
	var def: LevelDef = _make_def()
	def.solids.append(Rect2(-100.0, -30.0, 200.0, 64.0))
	_expect(_audit(def), "'Solid0' y 'Solid1' se pisan (200 x 34 px)")


func test_audit_checks_surface_pieces_against_the_geometry() -> void:
	var def: LevelDef = _make_def()
	# Un fantasma metido en el suelo, otro a 40 px de una plataforma y otro justo debajo de ella.
	def.pieces = [
		{ "kind": "ghost", "rect": Rect2(-100.0, 40.0, 200.0, 48.0) },
		{ "kind": "ghost", "rect": Rect2(500.0, -160.0, 200.0, 48.0) },
		{ "kind": "ghost", "rect": Rect2(-400.0, -60.0, 200.0, 48.0) },
	]
	var problems: PackedStringArray = _audit(def)
	_expect(problems, "'Solid0' y 'Piece0' se pisan (200 x 24 px)")
	_expect(problems, "entre 'Plat1' y 'Piece1' queda un hueco de 40 px (o menos de 8 o mas de 60)")
	_expect(
		problems,
		"entre las atravesables 'Plat0' y 'Piece2', una sobre otra, quedan 52 px libres (minimo 132)",
	)
	# Pegado a una plataforma y a su altura si vale: la alarga.
	def.platforms.append(Rect2(-140.0, -340.0, 280.0, 48.0))
	def.pieces = [{ "kind": "ghost", "rect": Rect2(140.0, -340.0, 180.0, 48.0) }]
	assert_eq(_audit(def).size(), 0, "; ".join(_audit(def)))


func test_audit_checks_the_whole_travel_of_a_moving_platform() -> void:
	var def: LevelDef = _make_def()
	def.pieces = [
		{
			"kind": "platform",
			"rect": Rect2(-100.0, -400.0, 200.0, 48.0),
			"travel": Vector2(0.0, 380.0),
		},
	]
	_expect(_audit(def), "'Solid0' y 'Piece0' se pisan (200 x 28 px)")


func test_audit_finds_traps_that_reach_a_spawn_point() -> void:
	var def: LevelDef = _make_def()
	# Un pendulo cuya bola pasa por encima de quien aparece en el punto 1.
	def.pieces = [{ "kind": "pendulum", "rect": Rect2(-360.0, -420.0, 600.0, 330.0) }]
	var problems: PackedStringArray = _audit(def)
	var near: bool = false
	var touched: bool = false
	for problem: String in problems:
		near = near or problem.begins_with("la pieza 1 (pendulo) llega a ")
		touched = touched or problem == "la pieza 1 (pendulo) toca a quien aparece en el punto 1"
	assert_true(near, "; ".join(problems))
	assert_true(touched, "; ".join(problems))
	# Y una pieza fuera de lo que ensena la camara.
	def.pieces = [{ "kind": "ghost", "rect": Rect2(900.0, -160.0, 200.0, 48.0) }]
	_expect(_audit(def), "la pieza 1 (fantasma) se sale de lo que ensena la camara")


func test_audit_finds_spawn_points_nobody_can_reach() -> void:
	var def: LevelDef = _make_def()
	# Una plataforma a 420 px de altura: no se sube ni con el salto aereo.
	def.platforms.append(Rect2(-140.0, -580.0, 280.0, 48.0))
	def.spawns[3] = Vector2(0.0, -580.0)
	var problems: PackedStringArray = _audit(def)
	_expect(problems, "desde el punto de aparicion 0 no se llega al 3 ni a pie ni saltando")
	assert_false(
		problems.has("desde el punto de aparicion 3 no se llega al 0 ni a pie ni saltando"),
		"bajar si se puede",
	)
	# Con un escalon en medio (fantasma incluido), si.
	def.pieces = [{ "kind": "ghost", "rect": Rect2(-140.0, -370.0, 280.0, 48.0) }]
	assert_eq(_audit(def).size(), 0, "; ".join(_audit(def)))
	# Y una isla demasiado lejos, a la misma altura.
	def = _make_def()
	def.solids.append(Rect2(1100.0, 0.0, 300.0, 64.0))
	def.spawns[3] = Vector2(1250.0, 0.0)
	_expect(_audit(def), "desde el punto de aparicion 0 no se llega al 3 ni a pie ni saltando")


func test_jump_model_matches_the_stickman() -> void:
	var single: float = LevelAudit.get_single_jump_rise()
	var double: float = LevelAudit.get_double_jump_rise()
	gut.p("salto: sube %.0f px; con salto aereo, %.0f px" % [single, double])
	# El salto de verdad sube ~207 px (escenario jump) y con el aereo ~420 (Level): el modelo se
	# queda por debajo.
	assert_between(single, 170.0, 200.0)
	assert_between(double, 300.0, 400.0)
	assert_almost_eq(LevelAudit.get_jump_reach(0.0), 299.4, 2.0, "hueco al mismo nivel")
	assert_gt(LevelAudit.get_jump_reach(-200.0), LevelAudit.get_jump_reach(0.0), "bajando, mas")
	assert_lt(LevelAudit.get_jump_reach(160.0), LevelAudit.get_jump_reach(0.0), "subiendo, menos")
	assert_gt(LevelAudit.get_jump_reach(160.0), 200.0)
	assert_eq(LevelAudit.get_jump_reach(single + 1.0), LevelAudit.DOUBLE_JUMP_REACH)
	assert_eq(LevelAudit.get_jump_reach(double + 1.0), -1.0, "demasiado alto")


func test_camera_and_blast_checks() -> void:
	var def: LevelDef = _make_def()
	def.blast_rect = Rect2(-1000.0, -500.0, 2000.0, 1000.0)
	_expect(_audit(def), "la zona de muerte no envuelve lo que ensena la camara fija")
	def = _make_def()
	def.solids = [Rect2(-1350.0, 0.0, 2700.0, 64.0)]
	var problems: PackedStringArray = _audit(def)
	_expect(
		problems,
		"la camara de grupo no puede encuadrar el mapa entero: 2900 x 360 px (maximo 2844 x 1600)",
	)

# --- Ayudas ---


## Un mapa pequeno y valido: un suelo y dos plataformas.
func _make_def() -> LevelDef:
	var def: LevelDef = LevelDef.new()
	def.id = 19
	def.theme = &"woods"
	def.display_name = "De prueba"
	def.solids = [Rect2(-640.0, 0.0, 1280.0, 64.0)]
	def.platforms = [Rect2(-460.0, -160.0, 280.0, 48.0), Rect2(180.0, -160.0, 280.0, 48.0)]
	def.spawns = PackedVector2Array(
		[Vector2(-560.0, 0.0), Vector2(-60.0, 0.0), Vector2(100.0, 0.0), Vector2(560.0, 0.0)]
	)
	return def


func _audit(def: LevelDef) -> PackedStringArray:
	var level: Level = LevelBuilder.build(def)
	add_child_autofree(level)
	return LevelAudit.audit(level)


func _free_trap(trap: Trap) -> bool:
	trap.free()
	return true


func _expect(problems: PackedStringArray, expected: String) -> void:
	assert_true(problems.has(expected), "falta '%s' en: %s" % [expected, "; ".join(problems)])
