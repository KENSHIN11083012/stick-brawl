extends Scenario
## Logo e iconos de armas (sub-fase 10i). Guarda en .out\brand\:
##   weapons.png  la hoja de siluetas de armas (WeaponSheet), tambien sin ventana;
##   logo.png     el logo (LogoView) sobre transparente, solo con ventana (sin ventana no se dibuja).
## Comprueba que la hoja sale siempre igual y con una silueta de verdad en cada celda, y que el logo
## tiene las dos lineas del mismo ancho, cabe en una pantalla de 1920 y deja sitio a la corona.
##   tools\run_scene.ps1 -Scenario brand_art            (gate: sin ventana)
##   tools\run_scene.ps1 -Scenario brand_art -Visual    (ademas logo.png)

const OUT_FOLDER: String = ".out/brand"
const CELL: int = WeaponSheet.DEFAULT_CELL
const COLUMNS: int = WeaponSheet.DEFAULT_COLUMNS
## Una silueta llena al menos esta parte de su celda.
const MIN_INK_SHARE: float = 0.03
## Las dos lineas del logo miden lo mismo de ancho con esta tolerancia.
const WIDTH_TOLERANCE: float = 0.03
const SCREEN_WIDTH: float = 1920.0
const LOGO_PADDING: int = 24
const CAPTURE_TICK: int = 20

var _problems: PackedStringArray = PackedStringArray()
var _folder: String = ""
var _viewport: SubViewport = null


func max_ticks() -> int:
	return 120


func setup() -> void:
	_folder = ProjectSettings.globalize_path("res://").path_join(OUT_FOLDER)
	DirAccess.make_dir_recursive_absolute(_folder)
	_check_sheet()
	_check_logo()
	if DisplayServer.get_name() == "headless":
		finish(_problems.is_empty(), "; ".join(_problems))
		return
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var logo: LogoView = LogoView.new()
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewport.size = Vector2i(logo.get_combined_minimum_size().ceil()) + Vector2i.ONE * LOGO_PADDING * 2
	_viewport.add_child(logo)
	add_child(_viewport)


func step(tick: int) -> void:
	if _viewport == null or tick != CAPTURE_TICK:
		return
	var image: Image = _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		_problems.append("no se pudo capturar el logo")
	else:
		var path: String = _folder.path_join("logo.png")
		_save(image, path)
		metrics["logo_png"] = "%dx%d" % [image.get_width(), image.get_height()]
		if image.get_pixel(0, 0).a > 0.0:
			_problems.append("la esquina del logo no es transparente")
		metrics["logo_inked_share"] = snappedf(_inked_share(image), 0.001)
		if _inked_share(image) < MIN_INK_SHARE:
			_problems.append("el logo sale casi vacio")
	finish(_problems.is_empty(), "; ".join(_problems))


func _check_sheet() -> void:
	var started: int = Time.get_ticks_msec()
	var sheet: Image = WeaponSheet.make(CELL, COLUMNS)
	metrics["sheet_ms"] = Time.get_ticks_msec() - started
	var sum: String = WeaponSheet.checksum(sheet)
	metrics["sheet_checksum"] = sum
	metrics["sheet_size"] = "%dx%d" % [sheet.get_width(), sheet.get_height()]
	if WeaponSheet.checksum(WeaponSheet.make(CELL, COLUMNS)) != sum:
		_problems.append("la hoja de armas cambia de una vez a otra")
	var thinnest: float = 1.0
	for index: int in WeaponSheet.LOOKS.size():
		var share: float = (
			float(WeaponSheet.count_inked(sheet, index, CELL, COLUMNS)) / float(CELL * CELL)
		)
		thinnest = minf(thinnest, share)
		if share < MIN_INK_SHARE:
			_problems.append(
				"%s: silueta casi vacia" % WeaponData.Look.find_key(WeaponSheet.LOOKS[index])
			)
	metrics["sheet_thinnest_share"] = snappedf(thinnest, 0.001)
	_save(sheet, _folder.path_join("weapons.png"))


func _check_logo() -> void:
	var logo: LogoView = LogoView.new()
	var widths: PackedFloat32Array = logo.get_line_widths()
	var size: Vector2 = logo.get_combined_minimum_size()
	metrics["logo_size"] = "%dx%d" % [roundi(size.x), roundi(size.y)]
	metrics["logo_bottom_size"] = logo.get_bottom_size()
	metrics["logo_widths"] = "%d / %d" % [roundi(widths[0]), roundi(widths[1])]
	if absf(widths[0] - widths[1]) > widths[0] * WIDTH_TOLERANCE:
		_problems.append("las lineas del logo no miden lo mismo: %s" % metrics["logo_widths"])
	if size.x > SCREEN_WIDTH:
		_problems.append("el logo no cabe en 1920: %s" % metrics["logo_size"])
	if size.y < logo.get_crown_size().y + logo.get_top_size():
		_problems.append("el logo no deja sitio a la corona")
	logo.free()


func _inked_share(image: Image) -> float:
	var inked: int = 0
	for y: int in range(0, image.get_height(), 2):
		for x: int in range(0, image.get_width(), 2):
			if image.get_pixel(x, y).a > 0.5:
				inked += 1
	return float(inked) / float(ceili(image.get_width() / 2.0) * ceili(image.get_height() / 2.0))


func _save(image: Image, path: String) -> void:
	var error: Error = image.save_png(path)
	if error != OK:
		_problems.append("no se pudo guardar %s (error %d)" % [path, error])
