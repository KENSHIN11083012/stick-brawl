class_name CreditsScreen
extends Control
## Pantalla "Creditos": quien hizo el juego, el motor y las bibliotecas de terceros con su licencia, la
## fuente, de donde sale el arte y el sonido, y el uso de inteligencia artificial. Solo para leer.
## Con el aspecto comun de los menus (UiTheme): titulo grande que resplandece, un rotulo por apartado
## y un boton ancho "Volver".
##
## Se abre desde el menu de la sala (LobbyMenu, "Creditos") y es hija suya. No trae fondo propio: se ve
## el de quien la abrio (la sala oscurecida). Para que lo de debajo no se transparente, mientras esta
## abierta oculta a sus hermanas y al cerrarse las vuelve a mostrar. "Volver", Enter, Esc o B la
## cierran; el foco no sale de "Volver".
##
## El texto es el de CREDITS.md y el de la tabla de licencias del documento (capitulo 2.7): si entra
## una dependencia nueva, se anade en los tres sitios. Sin tildes, como el resto de textos del juego.

## Se cerro la pantalla.
signal closed

const TITLE: String = "CREDITOS"
## Marca de los rotulos de apartado en LINES.
const HEADING_MARK: String = "#"
## Todo el texto, linea a linea. Las que empiezan por HEADING_MARK son rotulos de apartado. Lista
## plana a proposito: una constante Array[PackedStringArray] cuelga Godot 4.7.2 (DF-22).
const LINES: PackedStringArray = [
	"#Equipo",
	"Erick Ocampo  -  lider tecnico y desarrollo",
	"Daniel Arteaga  -  calidad y pruebas",
	"Andres Rodriguez  -  diseno y documentacion",
	"Diseno Multimedia y Videojuegos, FESC, 2026",
	"#Motor y bibliotecas",
	"Godot Engine 4.7.2  -  (c) Juan Linietsky, Ariel Manzur y colaboradores de Godot  -  licencia MIT",
	"Godot Rapier Physics 2D 0.36.0  -  appsinacup y colaboradores  -  licencia MIT",
	"Rapier y Salva  -  Dimforge  -  licencia Apache 2.0",
	"EOSG 2.3.1  -  Delano Lourenco (3ddelano)  -  licencia MIT",
	"EOS SDK 1.19.1.2  -  Epic Games  -  licencia del EOS SDK de Epic",
	"xaudio2_9redist.dll  -  Microsoft  -  redistribuible del EOS SDK",
	"#Fuentes",
	"Anton, Barlow y Open Sans  -  The Anton, Barlow y Open Sans Project Authors  -  SIL Open Font License 1.1",
	"#Arte, musica y sonido",
	"Iconos de teclas y mando: Input Prompts 1.5A  -  Kenney (www.kenney.nl)  -  CC0",
	"El resto del arte, la musica y los efectos de sonido los genera el juego por codigo",
	"#Inteligencia artificial",
	"Desarrollado con ayuda de agentes de IA (Claude, de Anthropic)",
	"Sin IA generativa de imagen ni de audio",
]
const NOTE: String = "Textos completos de las licencias: carpeta licenses del juego y CREDITS.md"
const TEXT_BACK: String = "Volver"
const HINT: String = "Enter o A: volver     Esc o B: volver"
const BACK_SIZE: Vector2 = Vector2(560.0, 84.0)
const LINE_SIZE: int = 26
const HEADING_SIZE: int = 30

var _back_button: Button = null
## Rotulos y lineas, en orden (para comprobar que caben).
var _labels: Array[Label] = []
## Hermanas que esta pantalla oculto al abrirse.
var _covered: Array[Control] = []


func _init() -> void:
	name = "CreditsScreen"
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Tapa lo de debajo: los clics no pasan.
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	center.add_child(column)
	column.add_child(UiTheme.make_title(TITLE))
	for line: String in LINES:
		var label: Label = null
		if line.begins_with(HEADING_MARK):
			label = UiTheme.make_hint(line.substr(HEADING_MARK.length()))
			label.uppercase = true
			label.add_theme_font_size_override("font_size", HEADING_SIZE)
		else:
			label = UiTheme.make_label(line)
			label.add_theme_font_size_override("font_size", LINE_SIZE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(label)
		_labels.append(label)
	var note: Label = UiTheme.make_hint(NOTE)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	_labels.append(note)
	_back_button = Button.new()
	_back_button.name = "Back"
	_back_button.text = TEXT_BACK
	_back_button.custom_minimum_size = BACK_SIZE
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_back_button)
	_back_button.pressed.connect(_leave)
	column.add_child(UiTheme.make_hint(HINT))


func _ready() -> void:
	# El foco no sale del unico boton.
	for side: StringName in [
		&"focus_neighbor_top",
		&"focus_neighbor_bottom",
		&"focus_neighbor_left",
		&"focus_neighbor_right",
		&"focus_next",
		&"focus_previous",
	]:
		_back_button.set(side, _back_button.get_path_to(_back_button))


func _process(_delta: float) -> void:
	# El foco no se puede quedar fuera de la pantalla (un clic en otro sitio, una ventana que vuelve).
	if is_visible_in_tree() and not _back_button.has_focus():
		_back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_leave()


## Muestra la pantalla con el foco en "Volver" y oculta lo que tiene debajo (sus hermanas).
func open() -> void:
	_cover_siblings()
	visible = true
	if is_inside_tree():
		_back_button.grab_focus()


## Oculta la pantalla sin avisar (la cierra quien la abrio; `closed` es para cuando la cierra el
## jugador) y vuelve a mostrar lo que oculto.
func dismiss() -> void:
	if not visible:
		return
	visible = false
	if _back_button.has_focus():
		_back_button.release_focus()
	_uncover_siblings()


func is_open() -> bool:
	return visible


## Verdadero si "Volver" tiene el foco (con la pantalla abierta debe tenerlo siempre).
func has_focus_inside() -> bool:
	return _back_button.has_focus()


## Todo el texto que se ve, linea a linea, sin las marcas de los rotulos (para pruebas).
func get_shown_text() -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for label: Label in _labels:
		texts.append(label.text)
	return texts


## Rectangulos en pantalla de cada linea y de "Volver" (para comprobar que todo cabe).
func get_text_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for label: Label in _labels:
		rects.append(label.get_global_rect())
	rects.append(_back_button.get_global_rect())
	return rects


## Oculta a las hermanas que esten a la vista (lo que esta pantalla tapa) y las recuerda.
func _cover_siblings() -> void:
	var parent: Node = get_parent()
	if parent == null or not _covered.is_empty():
		return
	for child: Node in parent.get_children():
		var sibling: Control = child as Control
		if sibling != null and sibling != self and sibling.visible:
			sibling.visible = false
			_covered.append(sibling)


func _uncover_siblings() -> void:
	for sibling: Control in _covered:
		if is_instance_valid(sibling):
			sibling.visible = true
	_covered.clear()


func _leave() -> void:
	if not visible:
		return
	dismiss()
	closed.emit()
