class_name Lobby
extends Control
## Pantalla del lobby (interfaz de depuracion: el acabado llega en la Fase 9). Cuatro huecos con el
## numero de jugador, su color, de quien es (este PC y con que dispositivo, u otro PC) y si esta
## listo. Solo escucha y pide: lo que muestra sale de PlayerRegistry y de InputRouter, y los botones
## de pantalla (para el raton) solo avisan. No usa el foco de Godot: Enter, Espacio y A son botones
## de unirse, asi que aqui todo va por los botones de cada dispositivo (DeviceJoin):
##   unirse / listo   KB1: Espacio o F    KB2: Enter o numerico 1    mando: A o Start
##   color            izquierda / derecha de cada dispositivo
##   salir            KB1: Esc            KB2: Retroceso             mando: Back, o B mantenido
##   empezar          F5 o Y del mando (solo el anfitrion)
##   volver al menu   el boton de salir de un dispositivo que no tiene jugador

signal start_pressed
signal back_pressed

const COLOR_NAMES: PackedStringArray = ["Amarillo", "Rojo", "Verde", "Azul"]
const HELP: String = "Unirse y despues listo: Espacio o F (teclado 1), Enter (teclado 2, flechas), A o Start (mando)\nColor: izquierda / derecha     Salir: Esc, Retroceso, Back     Volver al menu: salir otra vez, ya sin jugador"
const TITLE_SIZE: int = 64
const FONT_SIZE: int = 34
const SMALL_SIZE: int = 26
const SLOT_SIZE: Vector2 = Vector2(400.0, 330.0)
const SWATCH_SIZE: Vector2 = Vector2(360.0, 70.0)
const BUTTON_SIZE: Vector2 = Vector2(520.0, 84.0)
const COLOR_TEXT: Color = Color(0.92, 0.92, 0.95)
const COLOR_DIM: Color = Color(0.55, 0.57, 0.62)
const COLOR_READY: Color = Color(0.45, 0.95, 0.5)
const COLOR_STATUS: Color = Color(1.0, 0.72, 0.3)
const COLOR_BACKGROUND: Color = Color(0.07, 0.08, 0.11)
const COLOR_EMPTY: Color = Color(0.18, 0.19, 0.23)

var _router: InputRouter = null
var _title: Label = null
var _status: Label = null
var _start_button: Button = null
var _back_button: Button = null
var _slots: Array[SlotView] = []
var _session_text: String = ""
var _status_text: String = ""


func _init() -> void:
	name = "Lobby"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.color = COLOR_BACKGROUND
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 26)
	center.add_child(column)

	_title = _make_label("LOBBY", TITLE_SIZE, COLOR_TEXT)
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
	column.add_child(_make_label(HELP, SMALL_SIZE, COLOR_DIM))
	_start_button.pressed.connect(_on_start)
	_back_button.pressed.connect(_on_back)


func _ready() -> void:
	PlayerRegistry.changed.connect(refresh)
	refresh()


func _process(_delta: float) -> void:
	if visible:
		refresh()


## De donde sale el dispositivo de cada jugador de este PC.
func set_router(router: InputRouter) -> void:
	_router = router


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
	_start_button.disabled = not NetManager.is_host()


## Texto de un hueco tal como se ve, en una linea (para pruebas): "Jugador 2 | Rojo | Este PC - PAD0 | LISTO".
func describe_slot(player_id: int) -> String:
	return _slots[player_id].describe()


## Rectangulos en pantalla de todo lo que tiene texto (para comprobar que nada se sale ni se pisa).
func get_text_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [_title.get_global_rect(), _status.get_global_rect()]
	for slot: SlotView in _slots:
		rects.append(slot.panel.get_global_rect())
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
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	return button


func _on_start() -> void:
	start_pressed.emit()


func _on_back() -> void:
	back_pressed.emit()


## Un hueco del lobby: el panel y sus cuatro lineas.
class SlotView:
	var player_id: int = 0
	var panel: PanelContainer = PanelContainer.new()
	var number: Label = null
	var swatch: ColorRect = ColorRect.new()
	var color_name: Label = null
	var owner_line: Label = null
	var ready_line: Label = null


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


	func show_player(router: InputRouter) -> void:
		if not PlayerRegistry.is_joined(player_id):
			swatch.color = Lobby.COLOR_EMPTY
			color_name.text = "-"
			owner_line.text = "Libre"
			ready_line.text = ""
			number.add_theme_color_override("font_color", Lobby.COLOR_DIM)
			return
		number.add_theme_color_override("font_color", Lobby.COLOR_TEXT)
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
