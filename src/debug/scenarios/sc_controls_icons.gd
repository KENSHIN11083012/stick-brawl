extends Scenario
## Iconos de teclas y botones en la pantalla de controles (sub-fase 10j). Abre la tabla en una
## pantalla de 1920 x 1080 y comprueba que cada celda con teclas sale con sus iconos (todas menos
## "Ultima direccion"), que cada icono mide lo que debe, cae dentro de su celda y de la pantalla y no
## pisa a otro, y que ninguna celda pisa a otra.
##   tools\run_scene.ps1 -Scenario controls_icons
##   tools\run_scene.ps1 -Scenario controls_icons -Visual    (para mirarla)

const SCREEN_SIZE: Vector2 = Vector2(1920.0, 1080.0)
const ICON_CELLS: int = 23
const SETTLE_TICKS: int = 10
## Tolerancia en px del lado de un icono.
const SIZE_TOLERANCE: float = 1.0

var _problems: PackedStringArray = PackedStringArray()
var _screen: ControlsScreen = null


func max_ticks() -> int:
	return 120


func setup() -> void:
	var frame: Control = Control.new()
	frame.size = SCREEN_SIZE
	add_child(frame)
	var started: int = Time.get_ticks_usec()
	_screen = ControlsScreen.new()
	frame.add_child(_screen)
	_screen.open()
	metrics["build_ms"] = snappedf((Time.get_ticks_usec() - started) / 1000.0, 0.1)


func step(tick: int) -> void:
	if tick != SETTLE_TICKS:
		return
	_check()
	finish(_problems.is_empty(), "; ".join(_problems))


func _check() -> void:
	var view: Rect2 = Rect2(Vector2.ZERO, SCREEN_SIZE)
	metrics["icon_cells"] = _screen.get_icon_cell_count()
	if _screen.get_icon_cell_count() != ICON_CELLS:
		_problems.append(
			"%d celdas con iconos (se esperaban %d)" % [_screen.get_icon_cell_count(), ICON_CELLS]
		)
	var cells: Array[Rect2] = _screen.get_text_rects()
	for index: int in cells.size():
		if not view.encloses(cells[index]):
			_problems.append("la celda %d se sale de la pantalla" % index)
		for other: int in range(index + 1, cells.size()):
			if cells[index].intersects(cells[other]):
				_problems.append("las celdas %d y %d se pisan" % [index, other])
	var icons: Array[Rect2] = []
	var smallest: float = INF
	for node: Node in _screen.find_children("*", "TextureRect", true, false):
		var picture: TextureRect = node as TextureRect
		var rect: Rect2 = picture.get_global_rect()
		var cell: Rect2 = (picture.get_parent() as Control).get_global_rect()
		smallest = minf(smallest, minf(rect.size.x, rect.size.y))
		if picture.texture == null:
			_problems.append("un icono sin textura")
		if absf(rect.size.x - ControlsScreen.ICON_SIZE) > SIZE_TOLERANCE:
			_problems.append(
				"un icono mide %.0f px (se esperaban %.0f)"
				% [rect.size.x, ControlsScreen.ICON_SIZE]
			)
		if not cell.grow(0.5).encloses(rect) or not view.encloses(rect):
			_problems.append("un icono se sale de su celda: %s" % rect)
		for other: Rect2 in icons:
			if rect.intersects(other):
				_problems.append("dos iconos se pisan: %s" % rect)
		icons.append(rect)
	metrics["icons"] = icons.size()
	metrics["smallest_icon_px"] = snappedf(smallest, 0.1)
	if icons.size() <= ICON_CELLS:
		_problems.append("solo %d iconos" % icons.size())
	var table: Control = _screen.find_child("Table", true, false) as Control
	if table != null:
		metrics["table_size"] = "%dx%d" % [roundi(table.size.x), roundi(table.size.y)]
