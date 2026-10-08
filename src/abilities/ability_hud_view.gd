class_name AbilityHudView
extends Control
## El cooldown de la habilidad de cada jugador en el HUD de la partida: una linea fina en el borde
## de abajo de su panel, del color del jugador, que se llena de izquierda a derecha mientras la
## habilidad se recupera. Llena = lista. Vale para todos los jugadores y en todos los procesos (sale
## de AbilityAuthority.get_ability_cooldown_fraction). No hay linea si el jugador no tiene habilidad,
## si las habilidades estan apagadas o si esta eliminado.
##
## Es hijo del Hud (se ve y se oculta con el, y se dibuja encima de sus paneles) y no lo toca: solo
## le pregunta donde esta cada panel. Lo crea AbilityAuthority.attach_hud.
##
## Las cuentas (donde va la linea y cuanto se llena) son funciones estaticas puras.

## Alto de la linea (px). Cabe en el margen de abajo del panel (Hud.ROW_TOP).
const BAR_HEIGHT: float = 3.0
## Opacidad del carril (la linea entera, de fondo) y de la parte llena.
const TRACK_ALPHA: float = 0.16
const FILL_ALPHA: float = 0.8

var _authority: AbilityAuthority = null
var _hud: Hud = null
## Lo que se dibuja ahora, por jugador.
var _bars: Dictionary[int, Bar] = { }
## Resumen de lo dibujado la ultima vez: solo se repinta si cambia.
var _drawn: String = ""
var _redraws: int = 0


class Bar:
	extends RefCounted

	var rect: Rect2 = Rect2()
	var fraction: float = 1.0
	var color: Color = Color.WHITE

# --- Cuentas puras ---


## Donde va la linea dentro de un panel del HUD: pegada a su borde de abajo, desde la barra de
## color del jugador hasta el borde derecho.
static func get_bar_rect(panel: Rect2) -> Rect2:
	var left: float = minf(Hud.BAR_WIDTH, panel.size.x)
	return Rect2(
		panel.position.x + left,
		panel.end.y - BAR_HEIGHT,
		maxf(panel.size.x - left, 0.0),
		BAR_HEIGHT,
	)


## La parte llena de la linea para esa fraccion de cooldown recuperado (0 a 1), en px enteros.
static func get_fill_rect(bar: Rect2, fraction: float) -> Rect2:
	var width: float = roundf(bar.size.x * clampf(fraction, 0.0, 1.0))
	return Rect2(bar.position, Vector2(width, bar.size.y))

# --- El nodo ---


static func create(authority: AbilityAuthority, hud: Hud) -> AbilityHudView:
	var view: AbilityHudView = AbilityHudView.new()
	view.name = "AbilityHudView"
	view._authority = authority
	view._hud = hud
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view.focus_mode = Control.FOCUS_NONE
	return view


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	refresh()


## Pone al dia las lineas con los paneles y los cooldowns de ahora (lo hace solo cada frame).
func refresh() -> void:
	_bars.clear()
	var summary: PackedStringArray = PackedStringArray()
	if _authority != null and _hud != null and _authority.is_enabled():
		var ids: PackedInt32Array = _hud.get_panel_ids()
		var rects: Array[Rect2] = _hud.get_panel_rects()
		for index: int in mini(ids.size(), rects.size()):
			var player_id: int = ids[index]
			if _authority.get_ability_of(player_id) == null or _hud.is_panel_dimmed(player_id):
				continue
			var bar: Bar = Bar.new()
			var panel: Rect2 = rects[index]
			panel.position -= global_position
			bar.rect = get_bar_rect(panel)
			bar.fraction = _authority.get_ability_cooldown_fraction(player_id)
			bar.color = StickmanView.boost(PlayerRegistry.get_color(player_id))
			_bars[player_id] = bar
			summary.append(
				"%d:%s:%d:%s"
				% [
					player_id,
					bar.rect,
					roundi(get_fill_rect(bar.rect, bar.fraction).size.x),
					bar.color,
				],
			)
	var now: String = "|".join(summary)
	if now != _drawn:
		_drawn = now
		_redraws += 1
		queue_redraw()


func _draw() -> void:
	for player_id: int in _bars:
		var bar: Bar = _bars[player_id]
		draw_rect(bar.rect, Color(bar.color, TRACK_ALPHA))
		var fill: Rect2 = get_fill_rect(bar.rect, bar.fraction)
		if fill.size.x > 0.0:
			draw_rect(fill, Color(bar.color, FILL_ALPHA))

# --- Para las pruebas ---


## Jugadores que tienen linea ahora mismo.
func get_shown_count() -> int:
	return _bars.size()


## Fraccion que ensena la linea de un jugador (0 a 1), o -1 si no tiene linea.
func get_shown_fraction(player_id: int) -> float:
	var bar: Bar = _bars.get(player_id)
	return bar.fraction if bar != null else -1.0


## Rectangulo en pantalla de la linea de un jugador (sin area si no tiene).
func get_shown_rect(player_id: int) -> Rect2:
	var bar: Bar = _bars.get(player_id)
	if bar == null:
		return Rect2()
	return Rect2(bar.rect.position + global_position, bar.rect.size)


func get_redraw_count() -> int:
	return _redraws
