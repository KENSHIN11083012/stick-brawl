class_name UiTheme
extends RefCounted
## El aspecto comun de toda la interfaz: UN tema (Theme), hecho por codigo, que heredan todas las
## pantallas. Sale de docs/ESTILO.md: tipografia condensada y muy gruesa, botones rectangulares
## blancos con texto oscuro (sin esquinas redondeadas), titulos blancos que resplandecen, paneles
## oscuros translucidos y fondo azul marino.
##
## Como se usa:
##   UiTheme.attach(capa)      (lo llama Main una vez, con su CanvasLayer "UI") todo Control que
##                             cuelgue directamente de `capa`, ahora o despues, recibe el tema, y
##                             con el todos sus descendientes. Nadie mas tiene que hacer nada: un
##                             Button, Label, LineEdit o PanelContainer normal ya sale con este
##                             aspecto.
##   UiTheme.apply(control)    lo mismo para un Control que no cuelga de esa capa (otra CanvasLayer).
##   UiTheme.get_theme()       el tema (siempre la misma instancia).
##
## Variantes (theme_type_variation), para lo que no es el aspecto por defecto de su tipo:
##   TYPE_TITLE          Label   titulo de pantalla: enorme, blanco, con resplandor
##   TYPE_HEADING        Label   titulo de un apartado o de un recuadro
##   TYPE_HINT           Label   ayuda y texto secundario: gris apagado, pequeno
##   TYPE_NOTE           Label   aviso (por que no se puede empezar, por que termino la sesion)
##   TYPE_VALUE          Label   un valor elegido (el volumen, el nivel): color de acento
##   TYPE_KEY            Label   una tecla en una tabla de controles: caja blanca con texto oscuro
##   TYPE_BACKDROP_TEXT  Label   rotulo gigante y apagado que forma parte del fondo, detras del juego
##   TYPE_DEBUG          Label   datos de prueba (ayuda, F3): fuente normal del motor, pequena
##   TYPE_ROW            Button  fila de una lista de ajustes: franja oscura con texto blanco
##   TYPE_PANEL_CLEAR    PanelContainer   recuadro sin fondo (solo sus margenes)
## Y para no escribir ni eso: make_title(), make_heading(), make_hint(), make_backdrop_text() y
## make_label(texto, variante) devuelven la etiqueta ya hecha y centrada.
##
## El tipo por defecto de cada control:
##   Button      rectangulo blanco roto con texto oscuro. El que tiene el foco es blanco puro, se
##               dibuja mas grande y lleva una flecha a su izquierda; con el raton encima, blanco
##               puro (y UiHoverFocus le da el foco si lo admite); pulsado, amarillo; desactivado,
##               una losa oscura con el texto gris.
##   Label       blanco roto. Lo claro de verdad (titulos, botones) resplandece con el glow.
##   LineEdit, PanelContainer, HSlider, ProgressBar, CheckBox, CheckButton
##               oscuros y translucidos, con el acento en blanco.
##
## Las fuentes van con el juego (sub-fase 10h, assets/fonts, SIL OFL 1.1: licencias en licenses/):
## Anton (get_title_font), condensada y muy gruesa, para todo lo que es rotulo, boton o titulo; y
## Barlow SemiBold (get_text_font), mas abierta, para los textos de ayuda y las notas (font_for
## dice cual lleva cada variante). Se ven igual en cualquier PC: no se piden al sistema.
##
## Los tamanos son para la base de 1920x1080 (la ventana de 1280x720 lo ve todo a 2/3).

## Fuentes de la interfaz: titulos y rotulos, y textos de ayuda.
const TITLE_FONT: FontFile = preload("res://assets/fonts/Anton-Regular.ttf")
const TEXT_FONT: FontFile = preload("res://assets/fonts/Barlow-SemiBold.ttf")

const TYPE_TITLE: StringName = &"UiTitle"
const TYPE_HEADING: StringName = &"UiHeading"
const TYPE_HINT: StringName = &"UiHint"
const TYPE_NOTE: StringName = &"UiNote"
const TYPE_VALUE: StringName = &"UiValue"
const TYPE_KEY: StringName = &"UiKey"
const TYPE_BACKDROP_TEXT: StringName = &"UiBackdropText"
const TYPE_DEBUG: StringName = &"UiDebug"
const TYPE_ROW: StringName = &"UiRow"
const TYPE_PANEL_CLEAR: StringName = &"UiPanelClear"
## Variantes de etiqueta que van con la fuente de texto (Barlow) y no con la de titulos.
const TEXT_FONT_TYPES: Array[StringName] = [TYPE_HINT, TYPE_NOTE]

const SIZE_TITLE: int = 112
const SIZE_HEADING: int = 72
const SIZE_BUTTON: int = 52
## Filas de ajustes, sus valores y campos de texto.
const SIZE_ROW: int = 44
const SIZE_TEXT: int = 34
const SIZE_HINT: int = 28
const SIZE_BACKDROP_TEXT: int = 230
const SIZE_DEBUG: int = 24

## Texto oscuro de los botones.
const COLOR_INK: Color = Color(0.12, 0.12, 0.14)
const COLOR_INK_DISABLED: Color = Color(0.64, 0.65, 0.7)
## Relleno de un boton: normal, con el foco (o el raton), pulsado y desactivado. El del foco no es
## blanco puro a proposito: con el glow encendido lo que resplandece se suma tambien encima del
## texto oscuro y lo aclara; con 0.94 el relleno se ve blanco igual (el glow lo lleva al tope) y el
## texto conserva un contraste de 4.5:1 de sobra (medido en pixeles por el escenario ui_style).
const COLOR_FILL: Color = Color(0.8, 0.79, 0.76)
const COLOR_FILL_FOCUS: Color = Color(0.94, 0.93, 0.9)
const COLOR_FILL_PRESSED: Color = Color(1.0, 0.85, 0.36)
const COLOR_FILL_DISABLED: Color = Color(0.17, 0.18, 0.23, 0.92)
## Textos sobre el fondo oscuro.
const COLOR_TEXT: Color = Color(0.94, 0.93, 0.9)
const COLOR_TITLE: Color = Color(1.0, 0.99, 0.95)
const COLOR_TEXT_DIM: Color = Color(0.64, 0.66, 0.72)
const COLOR_NOTE: Color = Color(1.0, 0.72, 0.3)
const COLOR_ACCENT: Color = Color(1.0, 0.85, 0.2)
const COLOR_BACKDROP_TEXT: Color = Color(0.25, 0.26, 0.3)
const COLOR_DEBUG: Color = Color(0.92, 0.92, 0.95)
## Paneles y filas: oscuros y translucidos.
const COLOR_PANEL: Color = Color(0.03, 0.05, 0.1, 0.62)
const COLOR_PANEL_EDGE: Color = Color(1.0, 1.0, 1.0, 0.16)
const COLOR_ROW: Color = Color(0.04, 0.06, 0.12, 0.72)
const COLOR_ROW_FOCUS: Color = Color(0.2, 0.24, 0.34, 0.94)
const COLOR_ROW_PRESSED: Color = Color(0.3, 0.35, 0.47, 0.96)
const COLOR_FIELD: Color = Color(0.03, 0.05, 0.1, 0.8)
const CLEAR: Color = Color(0.0, 0.0, 0.0, 0.0)

## Cuanto mas grande se dibuja la entrada elegida (por fuera de su rectangulo, a cada lado).
const FOCUS_GROW: Vector2 = Vector2(10.0, 4.0)
const PRESSED_GROW: Vector2 = Vector2(16.0, 8.0)
const BUTTON_MARGIN: Vector2 = Vector2(28.0, 4.0)
const PANEL_MARGIN: float = 20.0
const PANEL_CLEAR_MARGIN: float = 48.0
const FOCUS_BORDER: int = 4
const TEXT_STATES: Array[StringName] = [
	&"font_color",
	&"font_hover_color",
	&"font_focus_color",
	&"font_pressed_color",
	&"font_hover_pressed_color",
]
## Marca que deja attach() en la capa: no se engancha dos veces.
const META_ATTACHED: StringName = &"ui_theme_attached"

static var _theme: Theme = null


## Fuente de titulos, rotulos y botones (Anton). Siempre la misma instancia.
static func get_title_font() -> Font:
	return TITLE_FONT


## Fuente de los textos de ayuda y las notas (Barlow SemiBold). Siempre la misma instancia.
static func get_text_font() -> Font:
	return TEXT_FONT


## Nombre de la familia de la fuente de titulos ("Anton").
static func get_title_font_name() -> String:
	return TITLE_FONT.get_font_name()


## La fuente que lleva una etiqueta de la variante `type` (&"" = la etiqueta normal).
static func font_for(type: StringName) -> Font:
	if type == TYPE_DEBUG:
		return ThemeDB.fallback_font
	if type in TEXT_FONT_TYPES:
		return TEXT_FONT
	return TITLE_FONT


## El tema de la interfaz. Se construye la primera vez que se pide.
static func get_theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


## Da el tema a todo Control que cuelgue directamente de `root` (una CanvasLayer no lo propaga
## sola), a los que ya estan y a los que lleguen, salvo a los que traigan uno propio. Anade ademas
## a `root` el nodo que lleva el foco a la entrada sobre la que pasa el raton (UiHoverFocus).
static func attach(root: Node) -> void:
	if root.has_meta(META_ATTACHED):
		return
	root.set_meta(META_ATTACHED, true)
	for child: Node in root.get_children():
		_adopt(child)
	root.child_entered_tree.connect(_adopt)
	root.add_child(UiHoverFocus.new())


## Da el tema a `control` (y con el a sus descendientes).
static func apply(control: Control) -> void:
	control.theme = get_theme()


## Etiqueta centrada con una variante del tema (&"" = el aspecto por defecto).
static func make_label(text: String, variation: StringName = &"") -> Label:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.theme_type_variation = variation
	return label


## Titulo de pantalla: enorme, blanco, con resplandor.
static func make_title(text: String) -> Label:
	return make_label(text, TYPE_TITLE)


## Titulo de un apartado o de un recuadro.
static func make_heading(text: String) -> Label:
	return make_label(text, TYPE_HEADING)


## Ayuda o texto secundario: gris apagado y pequeno.
static func make_hint(text: String) -> Label:
	return make_label(text, TYPE_HINT)


## Rotulo gigante y apagado para el fondo, detras del juego. No recibe el raton.
static func make_backdrop_text(text: String) -> Label:
	var label: Label = make_label(text, TYPE_BACKDROP_TEXT)
	label.uppercase = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Color que se ve al pintar `top` (con su alpha) encima de `below` (opaco). La mezcla se hace en
## lineal, como la hace el motor con HDR 2D.
static func over(top: Color, below: Color) -> Color:
	var mixed: Color = below.srgb_to_linear().lerp(top.srgb_to_linear(), top.a)
	mixed.a = 1.0
	return mixed.linear_to_srgb()


## Contraste de luminancia (como WCAG, de 1 a 21) entre un texto y lo que tiene detras. Si el
## fondo es translucido, se cuenta pintado encima de `behind`.
static func contrast(text: Color, background: Color, behind: Color = Color.BLACK) -> float:
	return BackdropDesign.contrast_ratio(text, over(background, behind))


static func _adopt(node: Node) -> void:
	var control: Control = node as Control
	if control != null and control.theme == null:
		control.theme = get_theme()


static func _build() -> Theme:
	var theme: Theme = Theme.new()
	theme.default_font = get_title_font()
	theme.default_font_size = SIZE_TEXT
	_build_labels(theme)
	_build_buttons(theme)
	_build_panels(theme)
	_build_fields(theme)
	_build_toggles(theme)
	return theme


static func _build_labels(theme: Theme) -> void:
	theme.set_color(&"font_color", &"Label", COLOR_TEXT)
	theme.set_font_size(&"font_size", &"Label", SIZE_TEXT)
	_label_variation(theme, TYPE_TITLE, SIZE_TITLE, COLOR_TITLE)
	_label_variation(theme, TYPE_HEADING, SIZE_HEADING, COLOR_TITLE)
	_label_variation(theme, TYPE_HINT, SIZE_HINT, COLOR_TEXT_DIM)
	_label_variation(theme, TYPE_NOTE, SIZE_TEXT, COLOR_NOTE)
	_label_variation(theme, TYPE_VALUE, SIZE_ROW, COLOR_ACCENT)
	_label_variation(theme, TYPE_BACKDROP_TEXT, SIZE_BACKDROP_TEXT, COLOR_BACKDROP_TEXT)
	_label_variation(theme, TYPE_KEY, SIZE_TEXT, COLOR_INK)
	for type: StringName in TEXT_FONT_TYPES:
		theme.set_font(&"font", type, TEXT_FONT)
	var key_box: UiButtonBox = _box(COLOR_FILL)
	key_box.content_margin_left = 16.0
	key_box.content_margin_right = 16.0
	theme.set_stylebox(&"normal", TYPE_KEY, key_box)
	# Los datos de prueba no llevan la fuente de la interfaz: la normal del motor, pequena.
	_label_variation(theme, TYPE_DEBUG, SIZE_DEBUG, COLOR_DEBUG)
	theme.set_font(&"font", TYPE_DEBUG, ThemeDB.fallback_font)
	theme.set_color(&"default_color", &"RichTextLabel", COLOR_TEXT)
	theme.set_font_size(&"normal_font_size", &"RichTextLabel", SIZE_TEXT)


static func _label_variation(theme: Theme, type: StringName, size: int, color: Color) -> void:
	theme.set_type_variation(type, &"Label")
	theme.set_font_size(&"font_size", type, size)
	theme.set_color(&"font_color", type, color)


static func _build_buttons(theme: Theme) -> void:
	_set_button(
		theme,
		&"Button",
		[
			_box(COLOR_FILL),
			_box(COLOR_FILL_FOCUS),
			_box(COLOR_FILL_FOCUS, FOCUS_GROW, COLOR_FILL_FOCUS),
			_box(COLOR_FILL_PRESSED, PRESSED_GROW),
			_box(COLOR_FILL_DISABLED),
		],
		COLOR_INK,
	)
	# Fila de ajustes: oscura, y la elegida mas clara, con borde blanco y flecha.
	theme.set_type_variation(TYPE_ROW, &"Button")
	var row_focus: UiButtonBox = _box(COLOR_ROW_FOCUS, FOCUS_GROW, COLOR_FILL_FOCUS)
	row_focus.border = COLOR_FILL_FOCUS
	row_focus.border_width = FOCUS_BORDER
	var row_pressed: UiButtonBox = _box(COLOR_ROW_PRESSED, PRESSED_GROW)
	row_pressed.border = COLOR_FILL_PRESSED
	row_pressed.border_width = FOCUS_BORDER
	_set_button(
		theme,
		TYPE_ROW,
		[_box(COLOR_ROW), _box(COLOR_ROW_FOCUS), row_focus, row_pressed, _box(COLOR_FILL_DISABLED)],
		COLOR_TEXT,
	)
	theme.set_font_size(&"font_size", TYPE_ROW, SIZE_ROW)


## Las cajas de un tipo de boton, por orden: normal, con el raton encima, con el foco (se pinta
## encima de la anterior), pulsado y desactivado; y el color de su texto mientras esta activo.
static func _set_button(
	theme: Theme,
	type: StringName,
	boxes: Array[UiButtonBox],
	text: Color,
) -> void:
	theme.set_stylebox(&"normal", type, boxes[0])
	theme.set_stylebox(&"hover", type, boxes[1])
	theme.set_stylebox(&"focus", type, boxes[2])
	theme.set_stylebox(&"pressed", type, boxes[3])
	theme.set_stylebox(&"hover_pressed", type, boxes[3])
	theme.set_stylebox(&"disabled", type, boxes[4])
	for item: StringName in TEXT_STATES:
		theme.set_color(item, type, text)
	theme.set_color(&"font_disabled_color", type, COLOR_INK_DISABLED)
	theme.set_font_size(&"font_size", type, SIZE_BUTTON)
	theme.set_constant(&"outline_size", type, 0)


static func _box(fill: Color, grow: Vector2 = Vector2.ZERO, marker: Color = CLEAR) -> UiButtonBox:
	var box: UiButtonBox = UiButtonBox.new()
	box.fill = fill
	box.grow = grow
	box.marker = marker
	box.content_margin_left = BUTTON_MARGIN.x
	box.content_margin_right = BUTTON_MARGIN.x
	box.content_margin_top = BUTTON_MARGIN.y
	box.content_margin_bottom = BUTTON_MARGIN.y
	return box


static func _build_panels(theme: Theme) -> void:
	var panel: StyleBoxFlat = _flat(COLOR_PANEL, COLOR_PANEL_EDGE, 2)
	panel.set_content_margin_all(PANEL_MARGIN)
	theme.set_stylebox(&"panel", &"PanelContainer", panel)
	theme.set_stylebox(&"panel", &"Panel", panel)
	var clear: StyleBoxEmpty = StyleBoxEmpty.new()
	clear.set_content_margin_all(PANEL_CLEAR_MARGIN)
	theme.set_type_variation(TYPE_PANEL_CLEAR, &"PanelContainer")
	theme.set_stylebox(&"panel", TYPE_PANEL_CLEAR, clear)


static func _build_fields(theme: Theme) -> void:
	var normal: StyleBoxFlat = _flat(COLOR_FIELD, COLOR_TEXT_DIM, 0)
	normal.border_width_bottom = FOCUS_BORDER
	normal.content_margin_left = 16.0
	normal.content_margin_right = 16.0
	# El foco se pinta encima del normal: solo el borde, entero y blanco.
	var focus: StyleBoxFlat = _flat(CLEAR, COLOR_FILL_FOCUS, FOCUS_BORDER)
	focus.draw_center = false
	theme.set_stylebox(&"normal", &"LineEdit", normal)
	theme.set_stylebox(&"read_only", &"LineEdit", normal)
	theme.set_stylebox(&"focus", &"LineEdit", focus)
	theme.set_font_size(&"font_size", &"LineEdit", SIZE_ROW)
	theme.set_color(&"font_color", &"LineEdit", COLOR_TEXT)
	theme.set_color(&"font_selected_color", &"LineEdit", COLOR_INK)
	theme.set_color(&"font_uneditable_color", &"LineEdit", COLOR_TEXT_DIM)
	theme.set_color(&"font_placeholder_color", &"LineEdit", COLOR_TEXT_DIM)
	theme.set_color(&"caret_color", &"LineEdit", COLOR_FILL_FOCUS)
	theme.set_color(&"selection_color", &"LineEdit", COLOR_FILL)
	theme.set_constant(&"caret_width", &"LineEdit", 3)


## Deslizador, barra de progreso e interruptores: pista oscura, relleno y tirador blancos.
static func _build_toggles(theme: Theme) -> void:
	var track: StyleBoxFlat = _flat(COLOR_FIELD, COLOR_PANEL_EDGE, 2)
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0
	theme.set_stylebox(&"slider", &"HSlider", track)
	theme.set_stylebox(&"grabber_area", &"HSlider", _flat(COLOR_FILL, CLEAR, 0))
	theme.set_stylebox(&"grabber_area_highlight", &"HSlider", _flat(COLOR_FILL_FOCUS, CLEAR, 0))
	theme.set_icon(&"grabber", &"HSlider", _icon(Vector2i(16, 40), COLOR_FILL, COLOR_FILL, 0))
	theme.set_icon(
		&"grabber_highlight",
		&"HSlider",
		_icon(Vector2i(20, 46), COLOR_FILL_FOCUS, COLOR_FILL_FOCUS, 0),
	)
	theme.set_icon(
		&"grabber_disabled",
		&"HSlider",
		_icon(Vector2i(16, 40), COLOR_INK_DISABLED, COLOR_INK_DISABLED, 0),
	)
	theme.set_stylebox(&"background", &"ProgressBar", _flat(COLOR_FIELD, COLOR_PANEL_EDGE, 2))
	theme.set_stylebox(&"fill", &"ProgressBar", _flat(COLOR_FILL, CLEAR, 0))
	theme.set_color(&"font_color", &"ProgressBar", COLOR_TEXT)
	var on: Texture2D = _icon(Vector2i(40, 40), COLOR_FILL_FOCUS, COLOR_FILL_FOCUS, 0)
	var off: Texture2D = _icon(Vector2i(40, 40), COLOR_FIELD, COLOR_FILL, 4)
	var on_disabled: Texture2D = _icon(Vector2i(40, 40), COLOR_INK_DISABLED, COLOR_INK_DISABLED, 0)
	var off_disabled: Texture2D = _icon(Vector2i(40, 40), COLOR_FIELD, COLOR_INK_DISABLED, 4)
	var focus: StyleBoxFlat = _flat(CLEAR, COLOR_FILL_FOCUS, FOCUS_BORDER)
	focus.draw_center = false
	focus.set_expand_margin_all(6.0)
	for type: StringName in [&"CheckBox", &"CheckButton"]:
		theme.set_icon(&"checked", type, on)
		theme.set_icon(&"unchecked", type, off)
		theme.set_icon(&"checked_disabled", type, on_disabled)
		theme.set_icon(&"unchecked_disabled", type, off_disabled)
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			theme.set_stylebox(state, type, StyleBoxEmpty.new())
		theme.set_stylebox(&"focus", type, focus)
		for item: StringName in TEXT_STATES:
			theme.set_color(item, type, COLOR_TEXT)
		theme.set_color(&"font_disabled_color", type, COLOR_INK_DISABLED)
		# Sin esto heredarian el tamano de letra de Button, que es su clase base.
		theme.set_font_size(&"font_size", type, SIZE_TEXT)
		theme.set_constant(&"h_separation", type, 16)


static func _flat(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(0)
	style.anti_aliasing = false
	return style


## Icono liso hecho por codigo: un rectangulo `border`, con el interior `fill` a `inset` pixeles.
static func _icon(size: Vector2i, fill: Color, border: Color, inset: int) -> Texture2D:
	var image: Image = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(border)
	if inset > 0 and size.x > 2 * inset and size.y > 2 * inset:
		image.fill_rect(Rect2i(inset, inset, size.x - 2 * inset, size.y - 2 * inset), fill)
	return ImageTexture.create_from_image(image)
