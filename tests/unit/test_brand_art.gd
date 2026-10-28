extends GutTest
## Logo e iconos de armas (sub-fase 10i): el logo (LogoView) tiene las dos lineas del mismo ancho en la
## fuente de titulos, cabe en pantalla y sale en el menu principal y al final de la intro en lugar del
## rotulo; la hoja de armas (WeaponSheet) tiene todas las armas del juego, cada silueta dentro de su
## celda, y sale siempre igual (su huella en SHEET_CHECKSUM: si cambia, ha cambiado el dibujo de un arma).

const SHEET_CHECKSUM: String = "f9f3096606be6c61"
const CELL: int = 64
const COLUMNS: int = 5


func test_logo_lines_are_as_wide_as_each_other() -> void:
	var logo: LogoView = autofree(LogoView.new())
	assert_eq(logo.get_top_size(), LogoView.DEFAULT_TOP_SIZE)
	assert_gt(logo.get_bottom_size(), logo.get_top_size(), "BRAWL mas grande")
	var widths: PackedFloat32Array = logo.get_line_widths()
	assert_gt(widths[0], 0.0)
	assert_almost_eq(widths[1], widths[0], widths[0] * 0.03, "las dos lineas, igual de anchas")
	assert_lte(widths[1], widths[0], "BRAWL se redondea hacia abajo: nunca mas ancha")
	assert_eq(LogoView.TEXT, "%s %s" % [LogoView.TOP_TEXT, LogoView.BOTTOM_TEXT])


func test_logo_fits_and_grows_with_its_size() -> void:
	var logo: LogoView = autofree(LogoView.new())
	var normal: Vector2 = logo.get_minimum_size()
	assert_lt(normal.x, 1920.0 * 0.5, "cabe holgado en 1920")
	assert_lt(normal.y, 1080.0 * 0.4, "y deja sitio al menu")
	assert_gt(normal.y, logo.get_crown_size().y + logo.get_top_size(), "sitio para la corona")
	logo.set_top_size(LogoView.DEFAULT_TOP_SIZE * 2)
	var double: Vector2 = logo.get_minimum_size()
	assert_almost_eq(double.x, normal.x * 2.0, normal.x * 0.05)
	assert_almost_eq(double.y, normal.y * 2.0, normal.y * 0.05)


func test_logo_replaces_the_title_text() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	add_child_autofree(layer)
	UiTheme.attach(layer)
	var menu: MainMenu = MainMenu.new()
	layer.add_child(menu)
	assert_not_null(menu.find_child("Logo", true, false) as LogoView, "el menu lleva el logo")
	var intro: IntroOverlay = IntroOverlay.new()
	add_child_autofree(intro)
	assert_true(intro.get_node("Title") is LogoView, "la intro acaba en el logo")
	for root: Node in [menu, intro]:
		for label: Node in root.find_children("*", "Label", true, false):
			assert_ne((label as Label).text, LogoView.TEXT, "sin el rotulo de antes")


func test_weapon_sheet_has_every_weapon() -> void:
	var looks: Array = WeaponData.Look.values()
	assert_eq(WeaponSheet.LOOKS.size(), looks.size(), "una celda por arma")
	for look: int in looks:
		assert_true(
			WeaponSheet.LOOKS.has(look as WeaponData.Look),
			str(WeaponData.Look.find_key(look)),
		)


func test_each_silhouette_fills_its_cell_with_margin() -> void:
	var margin: float = CELL * WeaponSheet.MARGIN
	for look: WeaponData.Look in WeaponSheet.LOOKS:
		var polygons: Array[PackedVector2Array] = WeaponSheet.fit_polygons(look, CELL)
		var look_name: String = str(WeaponData.Look.find_key(look))
		assert_false(polygons.is_empty(), look_name)
		var bounds: Rect2 = Rect2(polygons[0][0], Vector2.ZERO)
		for polygon: PackedVector2Array in polygons:
			for point: Vector2 in polygon:
				bounds = bounds.expand(point)
		var room: Rect2 = Rect2(Vector2.ONE * margin, Vector2.ONE * (CELL - 2.0 * margin))
		assert_true(room.grow(0.01).encloses(bounds), "%s dentro de su celda" % look_name)
		assert_almost_eq(
			maxf(bounds.size.x, bounds.size.y),
			room.size.x,
			0.01,
			"%s llena su celda" % look_name,
		)


func test_weapon_sheet_is_always_the_same() -> void:
	var sheet: Image = WeaponSheet.make(CELL, COLUMNS)
	var rows: int = ceili(float(WeaponSheet.LOOKS.size()) / COLUMNS)
	assert_eq(sheet.get_size(), Vector2i(CELL * COLUMNS, CELL * rows))
	var sum: String = WeaponSheet.checksum(sheet)
	gut.p("huella de la hoja de armas: %s" % sum)
	assert_eq(WeaponSheet.checksum(WeaponSheet.make(CELL, COLUMNS)), sum)
	assert_eq(sum, SHEET_CHECKSUM)
	for index: int in WeaponSheet.LOOKS.size():
		assert_gt(
			WeaponSheet.count_inked(sheet, index, CELL, COLUMNS),
			CELL * CELL * 0.02,
			str(index),
		)
	# Las celdas que sobran en la ultima fila, vacias.
	for index: int in range(WeaponSheet.LOOKS.size(), COLUMNS * rows):
		assert_eq(WeaponSheet.count_inked(sheet, index, CELL, COLUMNS), 0, "celda %d" % index)
