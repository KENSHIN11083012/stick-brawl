extends Scenario
## Herramienta: dibuja el icono de la aplicacion con IconMaker y lo guarda como PNG. No es una prueba
## del juego (no esta en gate.ps1): se lanza a mano.
##   tools\run_scene.ps1 -Scenario app_icon                           deja .out\icon\icon.png (256 x 256) y
##                                                                    .out\icon\sheet.png (el icono a varios
##                                                                    tamanos, para mirarlo)
##   tools\run_scene.ps1 -Scenario app_icon -Extra 'save-to-project'  ademas lo guarda en res://icon.png, que
##                                                                    es el que versiona el proyecto
## Comprueba al guardar que el PNG se lee de vuelta con las mismas medidas, que las esquinas son
## transparentes y que el centro no lo es.

const OUT_FOLDER: String = ".out/icon"
const PROJECT_PATH: String = "res://icon.png"
const SIZE: int = IconMaker.DEFAULT_SIZE
const SHEET_SIZES: Array[int] = [128, 64, 48, 32, 16]
const SHEET_GAP: int = 16
const HALF_GAP: int = 8
const CENTER: int = 128
const SHEET_COLORS: Array[Color] = [Color(0.1, 0.1, 0.12), Color(0.92, 0.92, 0.94)]


func max_ticks() -> int:
	return 60


func setup() -> void:
	var started: int = Time.get_ticks_msec()
	var icon: Image = IconMaker.make(SIZE)
	metrics["render_ms"] = Time.get_ticks_msec() - started
	var folder: String = ProjectSettings.globalize_path("res://").path_join(OUT_FOLDER)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("icon.png")
	var problems: PackedStringArray = PackedStringArray()
	_save(icon, path, problems)
	if CmdArgs.has_flag("save-to-project"):
		_save(icon, ProjectSettings.globalize_path(PROJECT_PATH), problems)
		metrics["saved_to_project"] = true
	_save(_make_sheet(icon), folder.path_join("sheet.png"), problems)
	metrics["path"] = path
	var back: Image = Image.load_from_file(path)
	if back == null:
		problems.append("no se pudo leer %s" % path)
	else:
		metrics["size"] = "%dx%d" % [back.get_width(), back.get_height()]
		if back.get_width() != SIZE or back.get_height() != SIZE:
			problems.append("el PNG mide %dx%d" % [back.get_width(), back.get_height()])
		if back.get_pixel(0, 0).a > 0.0 or back.get_pixel(SIZE - 1, SIZE - 1).a > 0.0:
			problems.append("las esquinas no son transparentes")
		if back.get_pixel(CENTER, CENTER).a < 1.0:
			problems.append("el centro no es opaco")
	finish(problems.is_empty(), "; ".join(problems))


## Hoja para mirar el icono: el original y sus reducciones sobre fondo oscuro y sobre fondo claro.
func _make_sheet(icon: Image) -> Image:
	var width: int = SHEET_GAP
	for size: int in SHEET_SIZES:
		width += size + SHEET_GAP
	var rows: int = SHEET_COLORS.size()
	var height: int = (SHEET_SIZES[0] + SHEET_GAP) * rows + SHEET_GAP
	var sheet: Image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	for row: int in rows:
		var top: int = SHEET_GAP + row * (SHEET_SIZES[0] + SHEET_GAP)
		sheet.fill_rect(
			Rect2i(0, top - HALF_GAP, width, SHEET_SIZES[0] + SHEET_GAP),
			SHEET_COLORS[row],
		)
		var left: int = SHEET_GAP
		for size: int in SHEET_SIZES:
			var small: Image = icon.duplicate() as Image
			small.resize(size, size, Image.INTERPOLATE_LANCZOS)
			sheet.blend_rect(small, Rect2i(0, 0, size, size), Vector2i(left, top))
			left += size + SHEET_GAP
	return sheet


func _save(image: Image, path: String, problems: PackedStringArray) -> void:
	var error: Error = image.save_png(path)
	if error != OK:
		problems.append("no se pudo guardar %s (error %d)" % [path, error])
