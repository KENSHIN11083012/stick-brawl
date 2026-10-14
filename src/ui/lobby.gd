class_name Lobby
extends Control
## Pantalla del lobby (interfaz de depuracion: el acabado llega en la Fase 9). Cuatro huecos con el
## numero de jugador, su color, de quien es (este PC y con que dispositivo, u otro PC) y si esta
## listo. Solo escucha y pide: lo que muestra sale de PlayerRegistry y de InputRouter, y los botones
## de pantalla (para el raton) solo avisan. No usa el foco de Godot: Enter, Espacio y A son botones
## de unirse, asi que aqui todo va por los botones de cada dispositivo (DeviceJoin):
##   unirse / listo   KB1: Espacio        KB2: Enter                 mando: A o Start
##   color            izquierda / derecha de cada dispositivo
##   nivel            arriba / abajo de cualquier dispositivo con jugador (solo el anfitrion; en la
##                    partida en este PC, cualquiera): al azar o uno concreto, con su dibujo
##   salir            KB1: Esc            KB2: Retroceso             mando: Back, o B mantenido
##   empezar          F5 o Y del mando (solo el anfitrion)
##   habilidades      H o LB del mando: con o sin las habilidades de cada color (solo el anfitrion)
##   volver al menu   el boton de salir de un dispositivo que no tiene jugador

signal start_pressed
signal back_pressed
## Se pulso una de las flechas de pantalla del nivel: -1 el anterior, 1 el siguiente.
signal level_step_pressed(direction: int)

const COLOR_NAMES: PackedStringArray = ["Amarillo", "Rojo", "Verde", "Azul"]
const HELP: String = "Unirse y despues listo: Espacio (teclado 1), Enter (teclado 2, flechas), A o Start (mando)\nColor: izquierda / derecha     Nivel: arriba / abajo (lo elige el anfitrion)\nSalir: Esc, Retroceso, Back     Volver al menu: salir otra vez, ya sin jugador"
const LEVEL_CAPTION_HOST: String = "NIVEL  -  arriba / abajo para cambiarlo"
const LEVEL_CAPTION_CLIENT: String = "NIVEL  -  lo elige el anfitrion"
const ABILITIES_ON: String = "HABILIDADES: SI"
const ABILITIES_OFF: String = "SIN HABILIDADES"
const ABILITIES_HINT_HOST: String = "  -  H para cambiar"
const ABILITIES_HINT_CLIENT: String = "  -  lo decide el anfitrion"
const FONT_SIZE: int = 34
const SMALL_SIZE: int = 26
const LEVEL_NAME_SIZE: int = 52
const LEVEL_TEXT_WIDTH: float = 620.0
const ARROW_SIZE: Vector2 = Vector2(84.0, 84.0)
const SLOT_SIZE: Vector2 = Vector2(400.0, 330.0)
const SWATCH_SIZE: Vector2 = Vector2(360.0, 70.0)
const BUTTON_SIZE: Vector2 = Vector2(520.0, 84.0)
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const COLOR_DIM: Color = UiTheme.COLOR_TEXT_DIM
const COLOR_READY: Color = Color(0.45, 0.95, 0.5)
const COLOR_STATUS: Color = Color(1.0, 0.72, 0.3)
const COLOR_LEVEL: Color = Color(1.0, 0.85, 0.2)
const COLOR_EMPTY: Color = Color(0.18, 0.19, 0.23)
## Ancho de la corona que marca el hueco del ganador de la partida anterior.
const CROWN_WIDTH: float = 46.0

var _router: InputRouter = null
var _options: LobbyOptions = null
var _title: Label = null
var _status: Label = null
var _start_button: Button = null
var _back_button: Button = null
var _slots: Array[SlotView] = []
var _level_caption: Label = null
var _level_name: Label = null
var _level_prev: Button = null
var _level_next: Button = null
var _level_preview: LevelPreview = null
var _abilities_line: Label = null
var _session_text: String = ""
var _status_text: String = ""


func _init() -> void:
	name = "Lobby"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackdrop.new())
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)

	_title = UiTheme.make_heading("LOBBY")
	_title.name = "Title"
	column.add_child(_title)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Slots"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	column.add_child(row)
	for player_id: int in Protocol.MAX_PLAYERS:
		var slot: SlotView = SlotView.new(player_id, self)
		_slots.append(slot)
		row.add_child(slot.panel)
	column.add_child(_make_level_row())
	_status = _make_label("", FONT_SIZE, COLOR_STATUS)
	_status.name = "Status"
	_status.custom_minimum_size = Vector2(0.0, 48.0)
	column.add_child(_status)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 40)
	column.add_child(buttons)
	_start_button = _make_button("Empezar  (F5 o Y)", "Start")
	_back_button = _make_button("Volver al menu", "Back")
	buttons.add_child(_start_button)
	buttons.add_child(_back_button)
	column.add_child(UiTheme.make_hint(HELP))
	_start_button.pressed.connect(_on_start)
	_back_button.pressed.connect(_on_back)
	_level_prev.pressed.connect(_on_level_step.bind(-1))
	_level_next.pressed.connect(_on_level_step.bind(1))


func _ready() -> void:
	PlayerRegistry.changed.connect(refresh)
	MatchState.crown_changed.connect(_on_crown_changed)
	refresh()


func _process(_delta: float) -> void:
	if visible:
		refresh()


## De donde sale el dispositivo de cada jugador de este PC.
func set_router(router: InputRouter) -> void:
	_router = router


## De donde sale el nivel elegido para la partida.
func set_options(options: LobbyOptions) -> void:
	_options = options
	_options.changed.connect(refresh)
	refresh()


## Que sesion es, para el titulo: "partida local", "anfitrion en 127.0.0.1:24565"...
func set_session_text(text: String) -> void:
	_session_text = text
	refresh()


## Linea de aviso bajo los huecos (por que no se puede empezar, quien no cabe...). "" la borra.
func set_status(text: String) -> void:
	if text == _status_text:
		return
	_status_text = text
	refresh()


func get_status() -> String:
	return _status_text


## Pone al dia todos los textos con el registro de este instante.
func refresh() -> void:
	_title.text = "LOBBY" if _session_text.is_empty() else "LOBBY  -  %s" % _session_text
	for slot: SlotView in _slots:
		slot.show_player(_router)
	_status.text = _status_text if not _status_text.is_empty() else _default_status()
	var is_host: bool = NetManager.is_host()
	_start_button.disabled = not is_host
	var choice: int = _options.level_choice if _options != null else LevelPicker.RANDOM
	_level_name.text = (
		_options.get_level_choice_name()
		if _options != null
		else LevelPicker.get_choice_name(choice)
	)
	_level_preview.set_choice(choice)
	_level_caption.text = LEVEL_CAPTION_HOST if is_host else LEVEL_CAPTION_CLIENT
	_level_prev.disabled = not is_host
	_level_next.disabled = not is_host
	var abilities_on: bool = _options == null or _options.abilities_enabled
	_abilities_line.text = (
		(ABILITIES_ON if abilities_on else ABILITIES_OFF)
		+ (ABILITIES_HINT_HOST if is_host else ABILITIES_HINT_CLIENT)
	)
	_abilities_line.add_theme_color_override(
		"font_color",
		COLOR_DIM if abilities_on else COLOR_STATUS,
	)


## Texto de un hueco tal como se ve, en una linea (para pruebas): "Jugador 2 | Rojo | Este PC - PAD0 | LISTO".
func describe_slot(player_id: int) -> String:
	return _slots[player_id].describe()


## Nombre del nivel elegido tal como se ve: "Aleatorio", "Clasico"... (para pruebas).
func describe_level() -> String:
	return _level_name.text


## La linea de las habilidades tal como se ve: "HABILIDADES: SI  -  H para cambiar" (para pruebas).
func describe_abilities() -> String:
	return _abilities_line.text


## Lo que dibuja el recuadro del nivel: un numero de nivel o LevelPicker.RANDOM (para pruebas).
func get_preview_choice() -> int:
	return _level_preview.get_choice()


## Rectangulos en pantalla de todo lo que tiene texto (para comprobar que nada se sale ni se pisa).
func get_text_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [_title.get_global_rect(), _status.get_global_rect()]
	for slot: SlotView in _slots:
		rects.append(slot.panel.get_global_rect())
	for control: Control in [_level_prev, _level_caption, _level_name, _level_next, _level_preview]:
		rects.append(control.get_global_rect())
	rects.append(_abilities_line.get_global_rect())
	rects.append(_start_button.get_global_rect())
	rects.append(_back_button.get_global_rect())
	return rects


func _default_status() -> String:
	var players: int = PlayerRegistry.get_player_count()
	if NetManager.mode == NetManager.Mode.CONNECTING:
		return "Conectando ..."
	if players == 0:
		return "Pulsa tu boton de unirse para entrar"
	if not PlayerRegistry.are_all_ready():
		return "Esperando a que todos esten listos"
	if NetManager.is_host():
		return "Todos listos: el anfitrion puede empezar (F5 o Y)"
	return "Todos listos: esperando a que el anfitrion empiece"


func _make_label(text: String, size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(text: String, node_name: String) -> Button:
	var button: Button = Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = BUTTON_SIZE
	button.focus_mode = Control.FOCUS_NONE
	return button


## La fila del nivel: flecha, rotulo y nombre, flecha y dibujo. Las flechas son para el raton.
func _make_level_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "LevelRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_level_prev = _make_button("<", "LevelPrev")
	_level_next = _make_button(">", "LevelNext")
	for arrow: Button in [_level_prev, _level_next]:
		arrow.custom_minimum_size = ARROW_SIZE
		arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var texts: VBoxContainer = VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.custom_minimum_size = Vector2(LEVEL_TEXT_WIDTH, 0.0)
	_level_caption = _make_label(LEVEL_CAPTION_HOST, SMALL_SIZE, COLOR_DIM)
	_level_caption.name = "LevelCaption"
	_level_name = _make_label(LevelPicker.RANDOM_NAME, LEVEL_NAME_SIZE, COLOR_LEVEL)
	_level_name.name = "LevelName"
	_abilities_line = _make_label(ABILITIES_ON + ABILITIES_HINT_HOST, SMALL_SIZE, COLOR_DIM)
	_abilities_line.name = "AbilitiesLine"
	texts.add_child(_level_caption)
	texts.add_child(_level_name)
	texts.add_child(_abilities_line)
	_level_preview = LevelPreview.new()
	_level_preview.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for control: Control in [_level_prev, texts, _level_next, _level_preview]:
		row.add_child(control)
	return row


func _on_start() -> void:
	start_pressed.emit()


func _on_back() -> void:
	back_pressed.emit()


func _on_level_step(direction: int) -> void:
	level_step_pressed.emit(direction)


func _on_crown_changed(_player_id: int) -> void:
	refresh()


## Verdadero si el hueco de ese jugador lleva la marca de la corona (para pruebas).
func is_slot_crowned(player_id: int) -> bool:
	return _slots[player_id].crown.visible


## Un hueco del lobby: el panel y sus cuatro lineas.
class SlotView:
	var player_id: int = 0
	var panel: PanelContainer = PanelContainer.new()
	var number: Label = null
	var swatch: ColorRect = ColorRect.new()
	var color_name: Label = null
	var owner_line: Label = null
	var ready_line: Label = null
	## La corona del ganador de la partida anterior: va en la esquina del hueco, sin mover lo demas.
	var crown: Control = null


	func _init(p_player_id: int, lobby: Lobby) -> void:
		player_id = p_player_id
		panel.name = "Slot%d" % player_id
		panel.custom_minimum_size = Lobby.SLOT_SIZE
		var column: VBoxContainer = VBoxContainer.new()
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", 14)
		panel.add_child(column)
		number = lobby._make_label(
			"Jugador %d" % (player_id + 1),
			Lobby.FONT_SIZE,
			Lobby.COLOR_TEXT,
		)
		swatch.custom_minimum_size = Lobby.SWATCH_SIZE
		swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		color_name = lobby._make_label("", Lobby.SMALL_SIZE, Lobby.COLOR_TEXT)
		owner_line = lobby._make_label("", Lobby.SMALL_SIZE, Lobby.COLOR_TEXT)
		ready_line = lobby._make_label("", Lobby.FONT_SIZE, Lobby.COLOR_DIM)
		for node: Control in [number, swatch, color_name, owner_line, ready_line]:
			column.add_child(node)
		var corner: Control = Control.new()
		corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(corner)
		crown = Crown.make_icon(Lobby.CROWN_WIDTH)
		crown.position = Vector2(10.0, 8.0)
		crown.visible = false
		corner.add_child(crown)


	func show_player(router: InputRouter) -> void:
		crown.visible = MatchState.has_crown(player_id) and PlayerRegistry.is_joined(player_id)
		if not PlayerRegistry.is_joined(player_id):
			number.text = PlayerNames.get_default(player_id)
			swatch.color = Lobby.COLOR_EMPTY
			color_name.text = "-"
			owner_line.text = "Libre"
			ready_line.text = ""
			number.add_theme_color_override("font_color", Lobby.COLOR_DIM)
			return
		number.add_theme_color_override("font_color", Lobby.COLOR_TEXT)
		number.text = PlayerRegistry.get_player_name(player_id)
		swatch.color = PlayerRegistry.get_color(player_id)
		color_name.text = Lobby.COLOR_NAMES[PlayerRegistry.get_color_id(player_id)]
		owner_line.text = "Otro PC"
		if PlayerRegistry.is_local(player_id):
			var device: String = "sin dispositivo"
			var local_index: int = PlayerRegistry.get_local_index(player_id)
			if router != null and router.is_bound(local_index):
				device = InputRouter.device_name(
					router.get_device_kind(local_index),
					router.get_device_id(local_index),
				)
			owner_line.text = "Este PC - %s" % device
		var ready: bool = PlayerRegistry.is_ready(player_id)
		ready_line.text = "LISTO" if ready else "no listo"
		ready_line.add_theme_color_override(
			"font_color",
			Lobby.COLOR_READY if ready else Lobby.COLOR_DIM,
		)


	func describe() -> String:
		return "%s | %s | %s | %s" % [
			number.text,
			color_name.text,
			owner_line.text,
			ready_line.text,
		]
