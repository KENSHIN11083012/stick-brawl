class_name Hud
extends Control
## El HUD de la partida, como en Smash (docs/ESTILO.md): una fila de paneles ABAJO, uno por jugador
## de la ronda, ordenados por numero de jugador y centrados, con su color, su NOMBRE, sus VIDAS (un
## punto por vida; las perdidas, apagadas) y su PORCENTAJE en cifras grandes, que pasan de blanco a
## amarillo, naranja y rojo oscuro segun sube el dano y dan un pequeno salto cada vez que cambia.
## Quien se queda sin vidas tiene el panel apagado y "ELIMINADO" en vez del %. Arriba, en el centro,
## el reloj de la ronda (mm:ss; en los ultimos 10 s parpadea en rojo).
##
## Se ve en COUNTDOWN, PLAYING y ROUND_END. No tiene logica de juego: todo lo que muestra sale de
## MatchState y de PlayerRegistry, y se pone al dia dentro de sus senales (el texto de un panel
## coincide con el estado replicado en cuanto este cambia). No recibe raton ni foco.
##
## Las cuentas (color del %, textos, iconos de vidas, colocacion de los paneles) son funciones
## estaticas puras, para probarlas sin pantalla.

const PANEL_SIZE: Vector2 = Vector2(212.0, 70.0)
const PANEL_GAP: float = 16.0
const MIN_PANEL_GAP: float = 4.0
const BOTTOM_MARGIN: float = 14.0
const SIDE_MARGIN: float = 24.0
const BAR_WIDTH: float = 5.0
const PADDING: float = 8.0
## Hueco por encima de la fila del nombre y entre el nombre y las vidas.
const ROW_TOP: float = 3.0
const NAME_GAP: float = 6.0
const NAME_SIZE: int = 17
## Un nombre que no cabe a su tamano se escribe mas pequeno, hasta este minimo (y si no, se corta).
const MIN_NAME_SIZE: int = 11
const NAME_HEIGHT: float = 22.0
const PERCENT_SIZE: int = 44
const ELIMINATED_SIZE: int = 25
const TIMER_SIZE: int = 48
const TIMER_BOX: Vector2 = Vector2(200.0, 58.0)
const DEFAULT_TOP: float = 16.0
## Con mas vidas que esto no se dibuja un punto por vida: se escribe el numero ("x12").
const MAX_STOCK_ICONS: int = 5
const ICON_RADIUS: float = 4.5
const ICON_STEP: float = 13.0
const LOST_ICON_ALPHA: float = 0.22
## El salto del % al cambiar: escala inicial y lo que tarda en volver a 1 (s).
const POP_SCALE: float = 1.28
const POP_SECONDS: float = 0.2
## El reloj parpadea cuando queda este tiempo o menos (ms), con este medio periodo.
const TIMER_WARNING_MS: int = 10000
const TIMER_BLINK_HALF_MS: int = 250
const TIMER_DIM_ALPHA: float = 0.35
const TEXT_ELIMINATED: String = "ELIMINADO"
const ELIMINATED_ALPHA: float = 0.6
const COLOR_PANEL: Color = Color(0.02, 0.03, 0.06, 0.5)
const COLOR_TIMER: Color = Color(0.92, 0.91, 0.88)
const COLOR_TIMER_WARNING: Color = Color(1.0, 0.3, 0.22)
const COLOR_ELIMINATED: Color = Color(0.7, 0.72, 0.78)
## Curva de color del %: a 0 blanco, a 50 amarillo, a 100 naranja y de 150 en adelante rojo oscuro.
const PERCENT_STOPS: PackedFloat32Array = [0.0, 50.0, 100.0, 150.0]
const PERCENT_COLORS: PackedColorArray = [
	Color(0.96, 0.96, 0.93),
	Color(1.0, 0.86, 0.25),
	Color(1.0, 0.52, 0.14),
	Color(0.8, 0.1, 0.08),
]

var _panels: Dictionary[int, PanelView] = { }
var _timer: Label = null
var _top: float = DEFAULT_TOP
## Veces que se han rehecho los paneles y que ha saltado un % (para pruebas).
var _rebuilds: int = 0
var _pops: int = 0

# --- Cuentas puras ---


## Color de las cifras para ese % de dano (ver PERCENT_STOPS).
static func percent_color(percent: float) -> Color:
	var last: int = PERCENT_STOPS.size() - 1
	if percent <= PERCENT_STOPS[0]:
		return PERCENT_COLORS[0]
	if percent >= PERCENT_STOPS[last]:
		return PERCENT_COLORS[last]
	for index: int in last:
		var from: float = PERCENT_STOPS[index]
		var to: float = PERCENT_STOPS[index + 1]
		if percent <= to:
			return PERCENT_COLORS[index].lerp(
				PERCENT_COLORS[index + 1],
				(percent - from) / (to - from),
			)
	return PERCENT_COLORS[last]


## El % tal como se escribe, con un decimal: 250 decimas -> "25.0%".
static func format_percent(tenths: int) -> String:
	var value: int = maxi(tenths, 0)
	@warning_ignore("integer_division")
	var whole: int = value / Protocol.PERCENT_SCALE
	return "%d.%d%%" % [whole, value % Protocol.PERCENT_SCALE]


## El reloj tal como se escribe: los segundos que quedan, redondeados hacia arriba ("5:00" con
## 300 000 ms, "0:01" con 1 ms, "0:00" solo cuando se acabo). Sin limite (-1), "".
static func format_clock(left_ms: int) -> String:
	if left_ms < 0:
		return ""
	@warning_ignore("integer_division")
	var seconds: int = (left_ms + 999) / 1000
	@warning_ignore("integer_division")
	var minutes: int = seconds / 60
	return "%d:%02d" % [minutes, seconds % 60]


## Verdadero si el reloj debe avisar (rojo y parpadeando): quedan TIMER_WARNING_MS o menos.
static func is_clock_warning(left_ms: int) -> bool:
	return left_ms >= 0 and left_ms <= TIMER_WARNING_MS


## Transparencia del reloj a la hora `clock_ms`: entera salvo en la mitad apagada del parpadeo.
static func clock_alpha(left_ms: int, running: bool, clock_ms: int) -> float:
	if not running or not is_clock_warning(left_ms) or left_ms == 0:
		return 1.0
	@warning_ignore("integer_division")
	var half: int = clock_ms / TIMER_BLINK_HALF_MS
	return TIMER_DIM_ALPHA if half % 2 == 1 else 1.0


## Un icono por vida con la que se empezo: 1 = aun la tiene, 0 = perdida. Vacio si son mas de
## MAX_STOCK_ICONS (entonces se escribe el numero: stock_text).
static func stock_icons(stocks: int, per_player: int) -> PackedByteArray:
	var icons: PackedByteArray = PackedByteArray()
	if per_player > MAX_STOCK_ICONS:
		return icons
	for index: int in maxi(per_player, 0):
		icons.append(1 if index < stocks else 0)
	return icons


## Las vidas en texto cuando no caben como iconos ("x12"); "" si van como iconos.
static func stock_text(stocks: int, per_player: int) -> String:
	if per_player <= MAX_STOCK_ICONS:
		return ""
	return "x%d" % maxi(stocks, 0)


## Lo que dice un panel, en una linea: "Nombre | 2/3 | 25.0%" o "Nombre | 0/3 | ELIMINADO".
static func panel_text(
	player_name: String,
	stocks: int,
	per_player: int,
	percent_tenths: int,
	eliminated: bool,
) -> String:
	var last: String = TEXT_ELIMINATED if eliminated else format_percent(percent_tenths)
	return "%s | %d/%d | %s" % [player_name, stocks, per_player, last]


## Tamano de letra con el que `text` cabe en `width` px: NAME_SIZE si cabe; si no, lo que haga
## falta, sin bajar de MIN_NAME_SIZE.
static func fit_font_size(text: String, width: float) -> int:
	var font: Font = UiTheme.get_title_font()
	var needed: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE).x
	if needed <= width or needed <= 0.0:
		return NAME_SIZE
	return clampi(floori(NAME_SIZE * width / needed), MIN_NAME_SIZE, NAME_SIZE)


## Rectangulo de cada panel, de izquierda a derecha, para `count` jugadores en una pantalla de ese
## tamano: en fila, centrados y pegados abajo. Si no caben a su ancho, primero se junta el hueco
## entre ellos y despues se estrechan todos por igual.
static func layout_panels(count: int, viewport_size: Vector2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if count <= 0:
		return rects
	var room: float = maxf(viewport_size.x - 2.0 * SIDE_MARGIN, 1.0)
	var width: float = PANEL_SIZE.x
	var gap: float = PANEL_GAP
	if count * width + (count - 1) * gap > room and count > 1:
		gap = clampf((room - count * width) / (count - 1), MIN_PANEL_GAP, PANEL_GAP)
	if count * width + (count - 1) * gap > room:
		width = (room - (count - 1) * gap) / count
	var total: float = count * width + (count - 1) * gap
	var left: float = (viewport_size.x - total) * 0.5
	var top: float = viewport_size.y - BOTTOM_MARGIN - PANEL_SIZE.y
	for index: int in count:
		rects.append(Rect2(left + index * (width + gap), top, width, PANEL_SIZE.y))
	return rects

# --- El nodo ---


func _init() -> void:
	name = "Hud"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	_timer = Label.new()
	_timer.name = "Timer"
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer.add_theme_font_override("font", UiTheme.get_title_font())
	_timer.add_theme_font_size_override("font_size", TIMER_SIZE)
	_timer.add_theme_color_override("font_color", COLOR_TIMER)
	_timer.size = TIMER_BOX
	add_child(_timer)


func _ready() -> void:
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.rules_changed.connect(rebuild)
	MatchState.stocks_changed.connect(_on_stocks_changed)
	MatchState.percent_changed.connect(_on_percent_changed)
	PlayerRegistry.changed.connect(rebuild)
	resized.connect(_place)
	rebuild()


func _process(delta: float) -> void:
	if not visible:
		return
	for panel: PanelView in _panels.values():
		panel.step_pop(delta)
	_refresh_timer()

# --- Lo que se ve (para quien lo coloca y para las pruebas) ---


## Altura (px desde arriba) a la que va el reloj: Main la baja cuando la ayuda de prueba ocupa la
## parte de arriba de la pantalla.
func set_top(y: float) -> void:
	if is_equal_approx(y, _top):
		return
	_top = y
	_place()


## Jugadores que tienen panel, de izquierda a derecha.
func get_panel_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array(_panels.keys())
	ids.sort()
	return ids


## Lo que dice el panel de un jugador, en una linea (ver panel_text), o "" si no tiene panel.
func get_player_text(player_id: int) -> String:
	var panel: PanelView = _panels.get(player_id)
	return panel.describe() if panel != null else ""


## Todos los paneles en una linea: "Ana | 2/3 | 25.0%   Jugador 2 | 3/3 | 0.0%".
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in get_panel_ids():
		parts.append(get_player_text(player_id))
	return "   ".join(parts)


## Texto del reloj tal como se ve ("4:59"), o "" si no hay limite de tiempo.
func get_timer_text() -> String:
	return _timer.text if _timer.visible else ""


## Rectangulo en pantalla de cada panel, de izquierda a derecha.
func get_panel_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for player_id: int in get_panel_ids():
		rects.append(_panels[player_id].root.get_global_rect())
	return rects


func get_timer_rect() -> Rect2:
	return _timer.get_global_rect()


## Cifras del % de un jugador: su color, su escala de ahora y lo que ocupan frente a lo que tienen.
func get_percent_color(player_id: int) -> Color:
	var panel: PanelView = _panels.get(player_id)
	return panel.percent.get_theme_color("font_color") if panel != null else Color.BLACK


func get_percent_scale(player_id: int) -> float:
	var panel: PanelView = _panels.get(player_id)
	return panel.percent.scale.x if panel != null else 1.0


## Ancho que necesitan las cifras para escribir `text` y ancho que tienen en el panel.
func measure_percent(player_id: int, text: String) -> Vector2:
	var panel: PanelView = _panels.get(player_id)
	if panel == null:
		return Vector2.ZERO
	var font: Font = panel.percent.get_theme_font("font")
	var needed: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, PERCENT_SIZE).x
	return Vector2(needed, panel.percent.size.x)


## Ancho que necesita el nombre de un jugador con la letra con la que se escribe, y ancho que tiene.
func measure_name(player_id: int) -> Vector2:
	var panel: PanelView = _panels.get(player_id)
	if panel == null:
		return Vector2.ZERO
	var label: Label = panel.name_label
	var size_now: int = label.get_theme_font_size("font_size")
	var needed: float = label \
			.get_theme_font("font") \
			.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_now) \
			.x
	return Vector2(needed, label.size.x)


## Iconos de vidas que dibuja el panel de un jugador (1 = la tiene, 0 = perdida).
func get_stock_icons(player_id: int) -> PackedByteArray:
	var panel: PanelView = _panels.get(player_id)
	return panel.stocks.icons if panel != null else PackedByteArray()


func is_panel_dimmed(player_id: int) -> bool:
	var panel: PanelView = _panels.get(player_id)
	return panel != null and panel.root.modulate.a < 1.0


func get_rebuild_count() -> int:
	return _rebuilds


func get_pop_count() -> int:
	return _pops

# --- Puesta al dia ---


## Rehace la fila de paneles: uno por jugador que juega la ronda y sigue en el registro.
func rebuild() -> void:
	_rebuilds += 1
	var wanted: PackedInt32Array = PackedInt32Array()
	for player_id: int in PlayerRegistry.get_player_ids():
		if MatchState.is_in_match(player_id):
			wanted.append(player_id)
	for player_id: int in _panels.keys():
		if not wanted.has(player_id):
			var gone: PanelView = _panels[player_id]
			_panels.erase(player_id)
			remove_child(gone.root)
			gone.root.queue_free()
	for player_id: int in wanted:
		if not _panels.has(player_id):
			var panel: PanelView = PanelView.new(player_id)
			_panels[player_id] = panel
			add_child(panel.root)
		_refresh_player(player_id)
	_update_visibility()
	_place()
	_refresh_timer()


func _refresh_player(player_id: int) -> void:
	var panel: PanelView = _panels.get(player_id)
	if panel == null:
		return
	panel.show_state(
		PlayerRegistry.get_player_name(player_id),
		PlayerRegistry.get_color(player_id),
		MatchState.get_stocks(player_id),
		MatchState.stocks_per_player,
		MatchState.get_percent_tenths(player_id),
		MatchState.is_eliminated(player_id),
	)


func _refresh_timer() -> void:
	var left_ms: int = MatchState.get_time_left_ms()
	_timer.visible = left_ms >= 0
	if left_ms < 0:
		return
	_timer.text = format_clock(left_ms)
	var warning: bool = is_clock_warning(left_ms)
	_timer.add_theme_color_override("font_color", COLOR_TIMER_WARNING if warning else COLOR_TIMER)
	var running: bool = (
		MatchState.phase == MatchState.Phase.PLAYING and MatchState.clock_stop_ms == 0
	)
	_timer.modulate.a = clock_alpha(left_ms, running, Time.get_ticks_msec())


func _update_visibility() -> void:
	var phase: int = MatchState.phase
	visible = (
		phase == MatchState.Phase.COUNTDOWN or phase == MatchState.Phase.PLAYING
		or phase == MatchState.Phase.ROUND_END
	)


## Coloca los paneles abajo y el reloj arriba, con el tamano de pantalla de ahora.
func _place() -> void:
	var ids: PackedInt32Array = get_panel_ids()
	var rects: Array[Rect2] = layout_panels(ids.size(), size)
	for index: int in ids.size():
		_panels[ids[index]].place(rects[index])
	_timer.position = Vector2((size.x - TIMER_BOX.x) * 0.5, _top)


func _on_phase_changed(_phase: int, _previous: int) -> void:
	rebuild()


## Las vidas cambian tambien cuando empieza o se acaba una ronda (cambia quien juega): se rehace
## la fila entera, que son cuatro paneles como mucho.
func _on_stocks_changed(_player_id: int, _stocks: int) -> void:
	rebuild()


func _on_percent_changed(player_id: int, _percent: float) -> void:
	_refresh_player(player_id)
	var panel: PanelView = _panels.get(player_id)
	if panel != null:
		_pops += 1
		panel.start_pop()


## El panel de un jugador: fondo oscuro, barra de su color, nombre, vidas y cifras del %.
class PanelView:
	var player_id: int = 0
	var root: Control = Control.new()
	var back: ColorRect = ColorRect.new()
	var bar: ColorRect = ColorRect.new()
	var name_label: Label = Label.new()
	var stocks: StockIcons = StockIcons.new()
	var percent: Label = Label.new()
	var _text: String = ""
	var _pop_left: float = 0.0


	func _init(p_player_id: int) -> void:
		player_id = p_player_id
		root.name = "Panel%d" % player_id
		root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.color = Hud.COLOR_PANEL
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.name = "Name"
		name_label.clip_text = true
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_label.add_theme_font_override("font", UiTheme.get_title_font())
		name_label.add_theme_font_size_override("font_size", Hud.NAME_SIZE)
		percent.name = "Percent"
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		percent.add_theme_font_override("font", UiTheme.get_title_font())
		stocks.name = "Stocks"
		for node: Control in [back, bar, name_label, stocks, percent]:
			node.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(node)


	## Coloca el panel y reparte su interior: arriba el nombre y las vidas, debajo las cifras.
	func place(rect: Rect2) -> void:
		root.position = rect.position
		root.size = rect.size
		_arrange()


	## Reparte el interior con el tamano y las vidas de ahora. Las vidas ocupan lo justo (un hueco
	## por icono) y el nombre se queda con el resto; si aun asi no cabe, se escribe mas pequeno.
	func _arrange() -> void:
		var area: Vector2 = root.size
		if area.x <= 0.0:
			return
		back.position = Vector2.ZERO
		back.size = area
		bar.position = Vector2.ZERO
		bar.size = Vector2(Hud.BAR_WIDTH, area.y)
		var left: float = Hud.BAR_WIDTH + Hud.PADDING
		var inner: float = area.x - left - Hud.PADDING
		var slots: int = clampi(maxi(stocks.icons.size(), 2), 1, Hud.MAX_STOCK_ICONS)
		var stocks_width: float = minf(slots * Hud.ICON_STEP, inner * 0.45)
		name_label.position = Vector2(left, Hud.ROW_TOP)
		name_label.size = Vector2(inner - stocks_width - Hud.NAME_GAP, Hud.NAME_HEIGHT)
		stocks.position = Vector2(left + inner - stocks_width, Hud.ROW_TOP)
		stocks.size = Vector2(stocks_width, Hud.NAME_HEIGHT)
		# Las cifras van centradas en la franja de debajo del nombre. Una etiqueta no puede medir
		# menos que su linea de texto: si la franja es mas baja, sobresale lo mismo por arriba y
		# por abajo (son los margenes vacios de la letra, no las cifras).
		var top: float = Hud.ROW_TOP + Hud.NAME_HEIGHT
		var band: float = area.y - top - Hud.ROW_TOP
		var tall: float = maxf(band, percent.get_minimum_size().y)
		percent.size = Vector2(inner, tall)
		percent.position = Vector2(left, top + (band - tall) * 0.5)
		percent.pivot_offset = percent.size * 0.5
		name_label.add_theme_font_size_override(
			"font_size",
			Hud.fit_font_size(name_label.text, name_label.size.x),
		)


	func show_state(
		player_name: String,
		color: Color,
		stock_count: int,
		per_player: int,
		percent_tenths: int,
		eliminated: bool,
	) -> void:
		var bright: Color = StickmanView.boost(color)
		_text = Hud.panel_text(player_name, stock_count, per_player, percent_tenths, eliminated)
		bar.color = bright
		name_label.text = player_name
		name_label.add_theme_color_override("font_color", bright)
		stocks.show_stocks(stock_count, per_player, bright)
		if eliminated:
			percent.text = Hud.TEXT_ELIMINATED
			percent.add_theme_font_size_override("font_size", Hud.ELIMINATED_SIZE)
			percent.add_theme_color_override("font_color", Hud.COLOR_ELIMINATED)
		else:
			percent.text = Hud.format_percent(percent_tenths)
			percent.add_theme_font_size_override("font_size", Hud.PERCENT_SIZE)
			percent.add_theme_color_override(
				"font_color",
				Hud.percent_color(Protocol.tenths_to_percent(percent_tenths)),
			)
		root.modulate.a = Hud.ELIMINATED_ALPHA if eliminated else 1.0
		_arrange()


	func describe() -> String:
		return _text


	func start_pop() -> void:
		_pop_left = Hud.POP_SECONDS
		_apply_pop()


	func step_pop(delta: float) -> void:
		if _pop_left <= 0.0:
			return
		_pop_left = maxf(_pop_left - delta, 0.0)
		_apply_pop()


	func _apply_pop() -> void:
		var amount: float = _pop_left / Hud.POP_SECONDS
		percent.scale = Vector2.ONE * lerpf(1.0, Hud.POP_SCALE, amount)


## Las vidas de un panel: un punto por vida (las perdidas, apagadas), alineados a la derecha; o
## el numero, si son demasiadas para dibujarlas.
class StockIcons:
	extends Control
	var icons: PackedByteArray = PackedByteArray()
	var text: String = ""
	var color: Color = Color.WHITE


	func show_stocks(stock_count: int, per_player: int, p_color: Color) -> void:
		icons = Hud.stock_icons(stock_count, per_player)
		text = Hud.stock_text(stock_count, per_player)
		color = p_color
		queue_redraw()


	func _draw() -> void:
		var middle: float = size.y * 0.5
		if not text.is_empty():
			var font: Font = UiTheme.get_title_font()
			var width: float = font \
					.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, Hud.NAME_SIZE) \
					.x
			draw_string(
				font,
				Vector2(size.x - width, middle + Hud.NAME_SIZE * 0.36),
				text,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1.0,
				Hud.NAME_SIZE,
				color,
			)
			return
		for index: int in icons.size():
			# La primera vida, a la izquierda; la ultima, pegada al borde derecho.
			var from_right: int = icons.size() - 1 - index
			var center: Vector2 = Vector2(
				size.x - Hud.ICON_RADIUS - from_right * Hud.ICON_STEP,
				middle,
			)
			var alive: bool = icons[index] != 0
			draw_circle(
				center,
				Hud.ICON_RADIUS,
				color if alive else Color(color, Hud.LOST_ICON_ALPHA),
			)
