extends GutTest
## Cuando, cual y donde cae un arma (WeaponSpawner, logica pura), contra la geometria de los 6
## niveles; y la mezcla de posiciones de un arma que simula otro proceso (LooseWeapon.Track).

const PICKS_PER_LEVEL: int = 400
const HALF_WEAPON_WIDTH: float = 14.0


func test_first_weapon_at_8_s_and_then_every_8_to_12_s() -> void:
	var spawner: WeaponSpawner = WeaponSpawner.new()
	spawner.set_seed(5)
	assert_eq(spawner.get_next_ms(), WeaponSpawner.NO_TIME, "sin ronda no hay intentos")
	assert_eq(spawner.advance(), WeaponSpawner.NO_TIME)
	spawner.start_round(100000)
	assert_eq(spawner.get_next_ms(), 108000)
	var previous: int = spawner.get_next_ms()
	var shortest: int = 1 << 30
	var longest: int = 0
	for index: int in 500:
		var next: int = spawner.advance()
		var interval: int = next - previous
		assert_between(interval, 8000, 12000, "intervalo %d" % index)
		shortest = mini(shortest, interval)
		longest = maxi(longest, interval)
		previous = next
	assert_lt(shortest, 8200, "usa todo el rango por abajo")
	assert_gt(longest, 11800, "y por arriba")
	spawner.stop()
	assert_eq(spawner.get_next_ms(), WeaponSpawner.NO_TIME)


func test_same_seed_gives_the_same_sequence() -> void:
	var level: Level = _make(LevelLoader.LEVEL_TEST)
	var first: WeaponSpawner = WeaponSpawner.new()
	var second: WeaponSpawner = WeaponSpawner.new()
	var other: WeaponSpawner = WeaponSpawner.new()
	first.set_seed(77)
	second.set_seed(77)
	other.set_seed(78)
	first.start_round(0)
	second.start_round(0)
	other.start_round(0)
	var differs: bool = false
	for index: int in 20:
		assert_eq(first.advance(), second.advance())
		var a: Vector2 = first.pick_drop_position(level)
		assert_eq(a, second.pick_drop_position(level))
		differs = differs or a != other.pick_drop_position(level)
	assert_true(differs, "otra semilla da otros sitios")


func test_never_drops_over_a_pit_on_any_level() -> void:
	var spawner: WeaponSpawner = WeaponSpawner.new()
	for level_id: int in LevelLoader.get_level_count():
		var level: Level = _make(level_id)
		var pieces: Array[Level.Piece] = level.get_pieces()
		spawner.set_seed(1000 + level_id)
		var leftmost: float = INF
		var rightmost: float = -INF
		for index: int in PICKS_PER_LEVEL:
			var drop: Vector2 = spawner.pick_drop_position(level)
			assert_true(drop.is_finite(), "nivel %d tiene donde soltar" % level_id)
			# Comprobacion independiente de la que usa el spawner: una pieza cubre esa x con margen
			# y el arma (28 px de ancho) no roza al caer el canto de ninguna otra.
			var covered: bool = false
			var clipped: bool = false
			var top: float = INF
			for piece: Level.Piece in pieces:
				top = minf(top, piece.rect.position.y)
				if (
					drop.x - WeaponSpawner.EDGE_MARGIN >= piece.rect.position.x - 0.01
					and drop.x + WeaponSpawner.EDGE_MARGIN <= piece.rect.end.x + 0.01
				):
					covered = true
				for edge: float in [piece.rect.position.x, piece.rect.end.x]:
					clipped = clipped or absf(drop.x - edge) < HALF_WEAPON_WIDTH + 10.0
			if not covered:
				fail_test("nivel %d: x = %.1f cae sobre un hueco" % [level_id, drop.x])
				return
			if clipped:
				fail_test("nivel %d: x = %.1f roza el canto de una pieza" % [level_id, drop.x])
				return
			if not level.blast_rect.has_point(drop) or drop.y >= top:
				fail_test("nivel %d: aparece en %s, fuera de sitio" % [level_id, drop])
				return
			leftmost = minf(leftmost, drop.x)
			rightmost = maxf(rightmost, drop.x)
		var bounds: Rect2 = level.get_bounds()
		assert_lt(
			leftmost,
			bounds.position.x + bounds.size.x * 0.25,
			"nivel %d: usa la izquierda" % level_id,
		)
		assert_gt(
			rightmost,
			bounds.end.x - bounds.size.x * 0.25,
			"nivel %d: usa la derecha" % level_id,
		)


## Una caja rompible es solida pero no es suelo: el arma que se posara encima se quedaria congelada
## en el aire al romperse la caja. No cae ninguna sobre el sitio de una caja, este entera o rota.
## Quien fuera a recoger un arma no puede quedar dentro de una trampa que hace dano: no cae ninguna
## donde una de ellas ocupa los HAZARD_CLEARANCE px por encima del suelo en que se posaria.
func test_never_drops_next_to_a_harmful_trap() -> void:
	# Logica pura: un suelo, pinchos encima en el centro y un laser muy por encima a la derecha.
	var pieces: Array[Level.Piece] = [_piece(Rect2(-400.0, 0.0, 800.0, 40.0))]
	var spikes: Rect2 = Rect2(-50.0, -24.0, 100.0, 24.0)
	var high_laser: Rect2 = Rect2(200.0, -600.0, 40.0, 300.0)
	var cuts: Array[Rect2] = WeaponSpawner.get_hazard_cuts(pieces, [spikes, high_laser])
	assert_gt(cuts.size(), 0, "los pinchos en el suelo cortan")
	for cut: Rect2 in cuts:
		assert_lt(cut.get_center().x, 100.0, "el laser alto no corta nada")
	var spawner: WeaponSpawner = WeaponSpawner.new()
	spawner.set_seed(3)
	for index: int in PICKS_PER_LEVEL:
		var at: Vector2 = spawner.pick_drop_position_in(
			pieces,
			Rect2(-1000.0, -1000.0, 2000.0, 2000.0),
			WeaponSpawner.EDGE_MARGIN,
			cuts,
		)
		assert_true(absf(at.x) >= 50.0 + WeaponSpawner.EDGE_MARGIN - 0.01, "x = %.1f" % at.x)
	# Los mapas del catalogo con trampas: ninguna caida junto a una de ellas.
	var checked: int = 0
	for level_id: int in LevelCatalog.get_map_ids():
		var level: Level = LevelLoader.make_level(level_id)
		add_child_autofree(level)
		var harmful: Array[Rect2] = WeaponSpawner.get_harmful_rects(level)
		if harmful.is_empty():
			continue
		checked += 1
		var map_pieces: Array[Level.Piece] = level.get_pieces()
		spawner.set_seed(3000 + level_id)
		for index: int in 100:
			var drop: Vector2 = spawner.pick_drop_position(level)
			assert_true(drop.is_finite(), "nivel %d tiene donde soltar" % level_id)
			var landing: float = WeaponSpawner.get_landing_y(map_pieces, drop.x)
			for rect: Rect2 in harmful:
				var near: bool = (
					drop.x >= rect.position.x and drop.x <= rect.end.x
					and rect.end.y >= landing - WeaponSpawner.HAZARD_CLEARANCE
					and rect.position.y <= landing
				)
				if near:
					fail_test(
						"nivel %d: x = %.1f cae junto a la trampa %s" % [level_id, drop.x, rect]
					)
					return
	assert_gt(checked, 10, "hay mapas con trampas que mirar")
	# El director de armas elige dentro de los mismos tramos (get_free_spans con get_blocked_rects).
	for level_id: int in LevelCatalog.get_map_ids():
		var level: Level = LevelLoader.make_level(level_id)
		add_child_autofree(level)
		var harmful: Array[Rect2] = WeaponSpawner.get_harmful_rects(level)
		var map_pieces: Array[Level.Piece] = level.get_pieces()
		var spans: Array[Vector2] = WeaponSpawner.get_free_spans(
			map_pieces,
			WeaponSpawner.EDGE_MARGIN,
			WeaponSpawner.get_blocked_rects(level),
		)
		for span: Vector2 in spans:
			var x: float = span.x
			while x <= span.y:
				var landing: float = WeaponSpawner.get_landing_y(map_pieces, x)
				for rect: Rect2 in harmful:
					var near: bool = (
						x >= rect.position.x and x <= rect.end.x
						and rect.end.y >= landing - WeaponSpawner.HAZARD_CLEARANCE
						and rect.position.y <= landing
					)
					if near:
						fail_test(
							"nivel %d: el director podria soltar en x = %.1f, junto a %s"
							% [level_id, x, rect]
						)
						return
				x += 4.0


func test_never_drops_over_a_breakable_crate() -> void:
	var spawner: WeaponSpawner = WeaponSpawner.new()
	var levels_with_crates: int = 0
	for level_id: int in LevelLoader.get_level_count():
		var level: Level = _make(level_id)
		var crates: Array[Rect2] = WeaponSpawner.get_crate_rects(level)
		if crates.is_empty():
			continue
		levels_with_crates += 1
		spawner.set_seed(2000 + level_id)
		for index: int in PICKS_PER_LEVEL:
			var drop: Vector2 = spawner.pick_drop_position(level)
			assert_true(drop.is_finite(), "nivel %d tiene donde soltar" % level_id)
			for crate: Rect2 in crates:
				var clear: bool = (
					drop.x <= crate.position.x - WeaponSpawner.EDGE_MARGIN + 0.01
					or drop.x >= crate.end.x + WeaponSpawner.EDGE_MARGIN - 0.01
				)
				if not clear:
					fail_test("nivel %d: x = %.1f cae sobre la caja %s" % [level_id, drop.x, crate])
					return
	assert_gt(levels_with_crates, 0, "algun nivel tiene cajas")
	# Logica pura: un rectangulo vetado en medio de una pieza deja dos tramos, y el margen cuenta.
	var pieces: Array[Level.Piece] = [_piece(Rect2(-300.0, 0.0, 600.0, 40.0))]
	var blocked: Array[Rect2] = [Rect2(-32.0, -64.0, 64.0, 64.0)]
	spawner.set_seed(9)
	for index: int in PICKS_PER_LEVEL:
		var at: Vector2 = spawner.pick_drop_position_in(
			pieces,
			Rect2(-1000.0, -1000.0, 2000.0, 2000.0),
			40.0,
			blocked,
		)
		assert_true(absf(at.x) >= 72.0 - 0.01 and absf(at.x) <= 260.0 + 0.01, "x = %.1f" % at.x)


func test_ground_spans_leave_out_the_gap_between_two_islands() -> void:
	# "Dos islas": dos solidos separados por un hueco, con un puente atravesable por encima.
	var level: Level = _make(LevelLoader.LEVEL_02)
	var spans: Array[Vector2] = WeaponSpawner.get_ground_spans(
		level.get_pieces(),
		WeaponSpawner.EDGE_MARGIN,
	)
	assert_gt(spans.size(), 1, "hay mas de un tramo: %s" % str(spans))
	for index: int in spans.size():
		assert_gt(spans[index].y, spans[index].x)
		if index > 0:
			assert_gt(spans[index].x, spans[index - 1].y, "ordenados y sin solaparse")
	# Entre las islas y el puente queda hueco a los dos lados del puente: ahi no hay tramo.
	var bridge: Level.Piece = level.get_piece("Bridge")
	var island: Level.Piece = level.get_piece("IslandLeft")
	var pit_x: float = (island.rect.end.x + bridge.rect.position.x) * 0.5
	assert_false(
		WeaponSpawner.is_over_ground(level.get_pieces(), pit_x, 0.0),
		"x = %.0f es hueco" % pit_x,
	)
	for span: Vector2 in spans:
		assert_false(pit_x >= span.x and pit_x <= span.y, "el hueco no esta en ningun tramo")


func test_ground_spans_merge_overlapping_pieces_and_drop_narrow_ones() -> void:
	var pieces: Array[Level.Piece] = [
		_piece(Rect2(0.0, 0.0, 300.0, 48.0)),
		_piece(Rect2(200.0, -200.0, 300.0, 48.0)),
		_piece(Rect2(900.0, 0.0, 60.0, 48.0)),
	]
	var spans: Array[Vector2] = WeaponSpawner.get_ground_spans(pieces, 40.0)
	# Las dos primeras se solapan en x: un solo tramo de 40 a 460, menos 40 px a cada lado de los
	# cantos que caen dentro (x = 200 y x = 300). La pieza de 60 px no deja sitio.
	assert_eq(spans.size(), 3, str(spans))
	assert_eq(spans[0], Vector2(40.0, 160.0))
	assert_eq(spans[1], Vector2(240.0, 260.0))
	assert_eq(spans[2], Vector2(340.0, 460.0))
	assert_true(WeaponSpawner.is_over_ground(pieces, 100.0, 40.0))
	assert_false(
		WeaponSpawner.is_over_ground(pieces, 210.0, 40.0),
		"junto al canto de la de arriba",
	)
	assert_false(WeaponSpawner.is_over_ground(pieces, 930.0, 40.0), "pieza estrecha")
	assert_false(WeaponSpawner.is_over_ground(pieces, 700.0, 40.0), "hueco")
	var empty: Array[Level.Piece] = []
	assert_eq(WeaponSpawner.get_ground_spans(empty, 40.0).size(), 0)
	var spawner: WeaponSpawner = WeaponSpawner.new()
	assert_false(spawner.pick_drop_position_in(empty, Rect2(-100, -100, 200, 200)).is_finite())


func test_drop_height_is_above_the_level_and_inside_the_blast_zone() -> void:
	for level_id: int in LevelLoader.get_level_count():
		var level: Level = _make(level_id)
		var y: float = WeaponSpawner.get_drop_y(level.get_pieces(), level.blast_rect)
		assert_lt(y, level.get_bounds().position.y - 200.0, "nivel %d: cae desde arriba" % level_id)
		assert_gt(y, level.blast_rect.position.y, "nivel %d: dentro de la zona" % level_id)


func test_pick_weapon_follows_weights() -> void:
	var spawner: WeaponSpawner = WeaponSpawner.new()
	spawner.set_seed(9)
	var common: WeaponData = WeaponData.new()
	common.spawn_weight = 3.0
	var rare: WeaponData = WeaponData.new()
	rare.spawn_weight = 1.0
	var never: WeaponData = WeaponData.new()
	never.spawn_weight = 0.0
	var pool: Array[WeaponData] = [never, common, rare]
	var counts: Dictionary[WeaponData, int] = { common: 0, rare: 0, never: 0 }
	for index: int in 2000:
		counts[spawner.pick_weapon(pool)] += 1
	assert_eq(counts[never], 0, "peso 0 no cae nunca")
	assert_between(counts[common], 1400, 1600, "3 de cada 4")
	assert_between(counts[rare], 400, 600, "1 de cada 4")
	var none: Array[WeaponData] = [never]
	assert_null(spawner.pick_weapon(none))
	var real: WeaponData = spawner.pick_weapon(ContentDB.get_weapons())
	assert_not_null(real, "con las armas de verdad siempre sale alguna")

# --- LooseWeapon.Track ---


func test_track_blends_between_the_two_surrounding_positions() -> void:
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	track.push(1000, Vector2(0.0, 0.0), 0.0)
	track.push(1066, Vector2(0.0, 66.0), 1.0)
	var middle: LooseWeapon.Sample = track.sample(1033)
	assert_almost_eq(middle.center.y, 33.0, 0.01)
	assert_almost_eq(middle.angle, 0.5, 0.01)
	assert_false(middle.held)
	assert_false(middle.final)
	assert_eq(track.sample(900).center, Vector2.ZERO, "antes del primero: el primero")
	var late: LooseWeapon.Sample = track.sample(1200)
	assert_eq(late.center, Vector2(0.0, 66.0), "sin datos: la ultima, sin inventar")
	assert_true(late.held)
	assert_false(track.sample(1066).held, "justo en la ultima aun hay dato")


func test_track_accepts_positions_out_of_order_and_repeated() -> void:
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	track.push(1000, Vector2(0.0, 0.0), 0.0)
	track.push(1200, Vector2(200.0, 0.0), 0.0)
	track.push(1100, Vector2(100.0, 50.0), 0.0)
	track.push(1100, Vector2(100.0, 60.0), 0.0)
	assert_eq(track.size(), 3, "la repetida sustituye")
	assert_eq(track.sample(1100).center, Vector2(100.0, 60.0))
	assert_almost_eq(track.sample(1050).center.y, 30.0, 0.01)
	assert_eq(track.get_newest_time_ms(), 1200)


func test_track_final_position_is_exact_and_discards_what_comes_after() -> void:
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	track.push(1000, Vector2(0.0, 0.0), 0.0)
	track.push(1066, Vector2(0.0, 60.0), 0.2)
	track.push(1300, Vector2(5.0, 70.0), 0.2)
	track.finish(1250, Vector2(3.5, 64.25), 0.125)
	assert_eq(track.get_newest_time_ms(), 1250, "lo posterior a la hora final se quita")
	# Un estado atrasado, anterior a la hora final, aun entra; uno posterior ya no.
	track.push(1133, Vector2(1.0, 63.0), 0.15)
	track.push(1280, Vector2(99.0, 99.0), 0.0)
	assert_eq(track.size(), 4)
	var resting: LooseWeapon.Sample = track.sample(5000)
	assert_eq(resting.center, Vector2(3.5, 64.25))
	assert_eq(resting.angle, 0.125)
	assert_true(resting.final)
	assert_false(resting.held, "quieta no es 'sin datos'")
	assert_false(track.sample(1200).final, "antes de la hora final aun se mueve")


func test_track_follows_a_free_fall_when_a_packet_is_missing() -> void:
	# Caida libre muestreada cada 66 ms: y = 490 t^2 (gravedad 980), con 100 px/s hacia la derecha.
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	for index: int in 4:
		var t: float = 0.5 + index * 0.066
		track.push(roundi(t * 1000.0), Vector2(100.0 * t, 490.0 * t * t), 0.0)
	# Falta el paquete siguiente: 60 ms mas alla del ultimo, el arma sigue cayendo donde debe.
	var last_ms: int = track.get_newest_time_ms()
	var ahead: LooseWeapon.Sample = track.sample(last_ms + 60)
	var t_ahead: float = (last_ms + 60) / 1000.0
	assert_true(ahead.held, "faltan datos")
	assert_true(ahead.extrapolated)
	assert_almost_eq(ahead.center.x, 100.0 * t_ahead, 0.5)
	assert_almost_eq(ahead.center.y, 490.0 * t_ahead * t_ahead, 0.5)
	# Mas alla del tope ya no se inventa nada: se queda en la ultima posicion.
	var far: LooseWeapon.Sample = track.sample(last_ms + LooseWeapon.Track.EXTRAPOLATE_MAX_MS + 1)
	assert_false(far.extrapolated)
	assert_almost_eq(far.center.y, 490.0 * (last_ms / 1000.0) * (last_ms / 1000.0), 0.01)


func test_track_follows_the_start_of_a_fall_too() -> void:
	# Recien soltada va despacio, pero es caida libre igual: y = 490 t^2 desde el reposo.
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	track.push(1000, Vector2(0.0, 0.0), 0.0)
	track.push(1066, Vector2(0.0, 490.0 * 0.066 * 0.066), 0.0)
	var ahead: LooseWeapon.Sample = track.sample(1132)
	assert_true(ahead.extrapolated)
	assert_almost_eq(ahead.center.y, 490.0 * 0.132 * 0.132, 0.3)
	assert_eq(ahead.anchor, Vector2(0.0, 490.0 * 0.066 * 0.066), "desde donde se adelanta")


func test_track_does_not_extrapolate_once_the_weapon_has_touched_something() -> void:
	var hit: LooseWeapon.Track = LooseWeapon.Track.new()
	hit.push(1000, Vector2(0.0, 0.0), 0.0)
	hit.push(1066, Vector2(0.0, 60.0), 0.0, true)
	var after: LooseWeapon.Sample = hit.sample(1100)
	assert_true(after.held)
	assert_false(after.extrapolated, "su ultima posicion era un choque")
	assert_eq(after.center, Vector2(0.0, 60.0))
	# Y tampoco despues, aunque vuelva a moverse: ya rueda o resbala, no cae libre.
	hit.push(1132, Vector2(40.0, 50.0), 0.0)
	hit.push(1198, Vector2(80.0, 48.0), 0.0)
	assert_false(hit.sample(1240).extrapolated)
	assert_eq(hit.sample(1240).center, Vector2(80.0, 48.0))
	var single: LooseWeapon.Track = LooseWeapon.Track.new()
	single.push(1000, Vector2(5.0, 5.0), 0.0)
	assert_false(single.sample(1050).extrapolated, "con una sola posicion no hay velocidad")
	var stale: LooseWeapon.Track = LooseWeapon.Track.new()
	stale.push(1000, Vector2(0.0, 0.0), 0.0)
	stale.push(1400, Vector2(0.0, 300.0), 0.0)
	assert_false(stale.sample(1450).extrapolated, "dos posiciones demasiado separadas")


func test_track_reaches_the_ground_on_time_when_the_impact_packet_is_lost() -> void:
	# Caida libre (y = 490 t^2) muestreada cada 66 ms. Choca con el suelo en t = 0.75 (y = 275.6) y
	# se queda ahi, pero el paquete del choque y el siguiente se pierden: lo siguiente que llega
	# es la posicion en reposo, 200 ms despues de la ultima en vuelo.
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	for index: int in 4:
		var t: float = 0.5 + index * 0.066
		track.push(roundi(t * 1000.0), Vector2(0.0, 490.0 * t * t), 0.0)
	var ground: float = 490.0 * 0.75 * 0.75
	track.finish(898, Vector2(0.0, ground), 0.0)
	# A mitad de camino sigue cayendo como el cuerpo del host, no en linea recta hacia el final.
	var falling: LooseWeapon.Sample = track.sample(730)
	assert_almost_eq(falling.center.y, 490.0 * 0.73 * 0.73, 0.5, "sigue la caida")
	assert_false(falling.held)
	# En el instante del choque ya esta en el suelo, y ahi se queda.
	assert_almost_eq(track.sample(752).center.y, ground, 1.5)
	assert_eq(track.sample(800).center.y, ground, "no rebasa la posicion siguiente")
	assert_eq(track.sample(898).center.y, ground)
	# La recta habria ido por detras: a los 752 ms estaria aun 30 px por encima.
	var straight: float = lerpf(490.0 * 0.698 * 0.698, ground, (752.0 - 698.0) / 200.0)
	assert_gt(ground - straight, 25.0)


func test_track_goes_straight_when_the_next_position_is_not_on_the_fall() -> void:
	# Volaba hacia la derecha y lo siguiente que llega esta a la izquierda (reboto): linea recta.
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	track.push(1000, Vector2(0.0, 0.0), 0.0)
	track.push(1066, Vector2(60.0, 0.0), 0.0)
	track.push(1132, Vector2(20.0, 10.0), 0.0)
	var middle: LooseWeapon.Sample = track.sample(1099)
	assert_almost_eq(middle.center.x, 40.0, 0.01)
	assert_almost_eq(middle.center.y, 5.0, 0.01)
	# Y tras un choque conocido tampoco se sigue ninguna caida.
	var hit: LooseWeapon.Track = LooseWeapon.Track.new()
	hit.push(1000, Vector2(0.0, 0.0), 0.0)
	hit.push(1066, Vector2(0.0, 30.0), 0.0, true)
	hit.push(1132, Vector2(0.0, 60.0), 0.0)
	hit.push(1198, Vector2(0.0, 90.0), 0.0)
	assert_almost_eq(hit.sample(1165).center.y, 75.0, 0.01)


func test_track_keeps_a_bounded_history() -> void:
	var track: LooseWeapon.Track = LooseWeapon.Track.new()
	for index: int in 100:
		track.push(1000 + index * 66, Vector2(index, 0.0), 0.0)
	assert_eq(track.size(), LooseWeapon.Track.CAPACITY)
	assert_eq(track.sample(1000 + 99 * 66).center.x, 99.0)


func _make(level_id: int) -> Level:
	var level: Level = LevelLoader.LEVELS[level_id].instantiate() as Level
	add_child_autofree(level)
	return level


func _piece(rect: Rect2) -> Level.Piece:
	var piece: Level.Piece = Level.Piece.new()
	piece.rect = rect
	return piece
