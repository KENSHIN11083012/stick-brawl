class_name ResultsOverlay
extends Control
## Lo que se ve al acabar la partida (fase MATCH_END), igual en todos los procesos: sobre una banda
## oscura, "GANADOR" y debajo el nombre de quien gano, en su color, y encima la ceremonia muda de la corona
## (CrownCeremony, docs/LORE.md): el ganador levanta la corona, se la pone y lo celebra, con los demas
## jugadores de la partida tirados a los lados;
## si nadie gano, "EMPATE" (o "FIN DE LA PARTIDA" si se cerro a mano, sin que la decidieran las
## reglas). Despues se vuelve al lobby (RoundFlow).
##
## Debajo del nombre puede ir UNA linea pequena y apagada con lo que estimaba la cadena de Markov de
## la partida antes del ultimo KO (DecisionTracker.get_results_line, ver docs/DECISIONES.md): la da
## `odds_source`, y solo se ve si hay ganador y hay algo que decir. Con SHOW_ODDS a false no sale nunca.
##
## Solo escucha a MatchState y a PlayerRegistry: no decide nada, no recibe raton ni foco.

const TEXT_WINNER: String = "GANADOR"
const TEXT_DRAW: String = "EMPATE"
const TEXT_OVER: String = "FIN DE LA PARTIDA"
const TITLE_SIZE: int = 84
const NAME_SIZE: int = 150
const DRAW_SIZE: int = 150
const CROWN_WIDTH: float = 150.0
const BAND_HEIGHT: float = 410.0
## La ceremonia: el hueco que ocupa en el bloque (encima de "GANADOR") y lo que crece la banda con ella.
const CEREMONY_SIZE: Vector2 = Vector2(900.0, 200.0)
const CEREMONY_BAND_EXTRA: float = 160.0
## Altura del centro del bloque, como fraccion de la pantalla.
const CENTER_HEIGHT: float = 0.38
const COLOR_BAND: Color = Color(0.0, 0.01, 0.03, 0.62)
const COLOR_TITLE: Color = Color(0.92, 0.91, 0.88)
## La linea de la probabilidad de victoria: pequena y apagada. Con ella la banda crece lo justo.
const SHOW_ODDS: bool = true
const ODDS_SIZE: int = 30
const ODDS_BAND_EXTRA: float = 44.0

var _band: ColorRect = null
var _crown: Control = null
var _title: Label = null
var _name: Label = null
var _odds: Label = null
## El hueco de la ceremonia y la ceremonia de esta partida (null sin ganador). Se monta al entrar en
## MATCH_END con un ganador, una vez por partida (_ceremony_for).
var _ceremony_slot: Control = null
var _ceremony: CrownCeremony = null
var _ceremony_for: int = MatchState.NO_WINNER

## Si es valido, `odds_source.call()` da el texto de la linea de la probabilidad de victoria ("" =
## nada que decir). Lo pone Main.
var odds_source: Callable = Callable()


func _init() -> void:
	name = "ResultsOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	visible = false
	_band = ColorRect.new()
	_band.name = "Band"
	_band.color = COLOR_BAND
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.anchor_left = 0.0
	_band.anchor_right = 1.0
	_band.anchor_top = CENTER_HEIGHT
	_band.anchor_bottom = CENTER_HEIGHT
	_band.offset_top = -BAND_HEIGHT * 0.5
	_band.offset_bottom = BAND_HEIGHT * 0.5
	add_child(_band)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	# El bloque va algo por encima del centro: asi no tapa a quien sigue de pie en el nivel.
	center.anchor_bottom = 2.0 * CENTER_HEIGHT
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(column)
	_crown = Crown.make_icon(CROWN_WIDTH)
	_crown.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_crown.visible = false
	column.add_child(_crown)
	_ceremony_slot = Control.new()
	_ceremony_slot.name = "CeremonySlot"
	_ceremony_slot.custom_minimum_size = CEREMONY_SIZE
	_ceremony_slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_ceremony_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_ceremony_slot)
	_title = _make_label("Title", TITLE_SIZE, COLOR_TITLE)
	column.add_child(_title)
	_name = _make_label("Winner", NAME_SIZE, COLOR_TITLE)
	column.add_child(_name)
	_odds = _make_label("Odds", ODDS_SIZE, UiTheme.COLOR_TEXT_DIM)
	_odds.visible = false
	column.add_child(_odds)


func _ready() -> void:
	MatchState.phase_changed.connect(_on_changed)
	MatchState.winner_changed.connect(_on_changed)
	PlayerRegistry.changed.connect(refresh)
	refresh()


## Pone al dia lo que se ve con el estado de este instante.
func refresh() -> void:
	visible = MatchState.phase == MatchState.Phase.MATCH_END
	if not visible:
		_clear_ceremony()
		return
	var winner: int = MatchState.winner_id
	var has_winner: bool = winner != MatchState.NO_WINNER and PlayerRegistry.is_joined(winner)
	_ceremony_slot.visible = has_winner
	if has_winner and _ceremony_for != winner:
		_start_ceremony(winner)
	elif not has_winner:
		_clear_ceremony()
	_name.visible = has_winner
	_odds.text = _read_odds() if has_winner else ""
	_odds.visible = not _odds.text.is_empty()
	var band_height: float = BAND_HEIGHT + (ODDS_BAND_EXTRA if _odds.visible else 0.0)
	band_height += CEREMONY_BAND_EXTRA if has_winner else 0.0
	_band.offset_top = -band_height * 0.5
	_band.offset_bottom = band_height * 0.5
	if has_winner:
		_title.text = TEXT_WINNER
		_title.add_theme_font_size_override("font_size", TITLE_SIZE)
		_name.text = PlayerRegistry.get_player_name(winner)
		_name.add_theme_color_override(
			"font_color",
			StickmanView.boost(PlayerRegistry.get_color(winner)),
		)
	else:
		# Con el reloj parado la decidieron las reglas (tiempo agotado, o nadie en pie): empate.
		_title.text = TEXT_DRAW if MatchState.clock_stop_ms > 0 else TEXT_OVER
		_title.add_theme_font_size_override("font_size", DRAW_SIZE)


## Lo que se lee, en una linea: "GANADOR | Ana", "EMPATE", "FIN DE LA PARTIDA" o "" si no se ve.
func get_text() -> String:
	if not visible:
		return ""
	if _name.visible:
		return "%s | %s" % [_title.text, _name.text]
	return _title.text


## La linea de la probabilidad de victoria que se esta viendo, o "".
func get_odds_text() -> String:
	return _odds.text if visible and _odds.visible else ""


## Verdadero si se esta viendo la corona (hay ganador): la de la ceremonia.
func is_crown_shown() -> bool:
	return visible and _ceremony != null and _ceremony_slot.visible


## La ceremonia de la corona que se esta viendo, o null (pruebas).
func get_ceremony() -> CrownCeremony:
	return _ceremony


## Color con el que se escribe el nombre del ganador.
func get_name_color() -> Color:
	return _name.get_theme_color("font_color")


## Rectangulos en pantalla de lo que se ve (para comprobar que nada se sale).
func get_text_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for control: Control in [_ceremony_slot, _title, _name, _odds]:
		if control.visible:
			rects.append(control.get_global_rect())
	return rects


## Monta y arranca la ceremonia: el ganador en su color y los demas jugadores (en su color) en el suelo.
func _start_ceremony(winner: int) -> void:
	_clear_ceremony()
	var others: Array[Color] = []
	for player_id: int in PlayerRegistry.get_player_ids():
		if player_id != winner:
			others.append(PlayerRegistry.get_color(player_id))
	_ceremony = CrownCeremony.new()
	_ceremony.name = "Ceremony"
	_ceremony.setup(PlayerRegistry.get_color(winner), others)
	_ceremony.position = Vector2(CEREMONY_SIZE.x * 0.5, CEREMONY_SIZE.y - 8.0)
	_ceremony_slot.add_child(_ceremony)
	_ceremony.play()
	_ceremony_for = winner


func _clear_ceremony() -> void:
	if _ceremony != null:
		_ceremony.queue_free()
		_ceremony = null
	_ceremony_for = MatchState.NO_WINNER


func _read_odds() -> String:
	if not SHOW_ODDS or not odds_source.is_valid():
		return ""
	var text: String = odds_source.call()
	return text


func _make_label(node_name: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.name = node_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", UiTheme.get_title_font())
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _on_changed(_first: Variant = null, _second: Variant = null) -> void:
	refresh()
