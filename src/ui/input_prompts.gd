class_name InputPrompts
extends RefCounted
## Iconos de teclas, raton y botones de mando (sub-fase 10j), de Kenney "Input Prompts" 1.5A (CC0,
## licenses/Kenney-Input-Prompts.txt). Solo entran los que usa el juego, juntos en una sola imagen
## (ATLAS_PATH): celdas de CELL px en COLUMNS columnas, en el orden de ICONS. La imagen se arma con
## los PNG de 64 px de las carpetas "Keyboard & Mouse/Default" y "Xbox Series/Default" del zip
## (VERSIONS.md); para anadir un icono se pone su nombre al final de ICONS y se vuelve a armar.
##
## Los mandos se dibujan como el de Xbox: SDL traduce los demas a esa disposicion. Lo que no tiene
## icono aqui devuelve "" y quien lo pinta escribe el nombre en texto.

const ATLAS_PATH: String = "res://assets/ui/input_prompts.png"
const CELL: int = 64
const COLUMNS: int = 8
## Separa dos iconos que hacen lo mismo ("W / Espacio"); se pinta como texto.
const SEPARATOR: String = "/"
const ICONS: PackedStringArray = [
	"keyboard_w",
	"keyboard_a",
	"keyboard_s",
	"keyboard_d",
	"keyboard_space",
	"keyboard_q",
	"keyboard_f",
	"keyboard_escape",
	"keyboard_ctrl",
	"keyboard_c",
	"keyboard_v",
	"keyboard_n",
	"keyboard_b",
	"keyboard_arrows",
	"keyboard_arrow_up",
	"mouse_left",
	"mouse_right",
	"mouse_move",
	"xbox_button_color_a",
	"xbox_button_color_b",
	"xbox_button_color_x",
	"xbox_button_color_y",
	"xbox_rb",
	"xbox_button_menu",
	"xbox_stick_l",
	"xbox_dpad",
	"xbox_stick_r",
]
## Iconos de las teclas que no son una letra.
const KEY_ICONS: Dictionary[Key, String] = {
	KEY_SPACE: "keyboard_space",
	KEY_ESCAPE: "keyboard_escape",
	KEY_CTRL: "keyboard_ctrl",
	KEY_UP: "keyboard_arrow_up",
}
const MOUSE_ICONS: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "mouse_left",
	MOUSE_BUTTON_RIGHT: "mouse_right",
}
## Botones del mando de Xbox Series (Start es el boton "Menu" de tres rayas).
const PAD_ICONS: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "xbox_button_color_a",
	JOY_BUTTON_B: "xbox_button_color_b",
	JOY_BUTTON_X: "xbox_button_color_x",
	JOY_BUTTON_Y: "xbox_button_color_y",
	JOY_BUTTON_RIGHT_SHOULDER: "xbox_rb",
	JOY_BUTTON_START: "xbox_button_menu",
}
const ICON_ARROWS: String = "keyboard_arrows"
const ICON_MOUSE_MOVE: String = "mouse_move"
const ICON_STICK_LEFT: String = "xbox_stick_l"
const ICON_DPAD: String = "xbox_dpad"
const ICON_STICK_RIGHT: String = "xbox_stick_r"

static var _atlas: Texture2D = null


## Verdadero si el icono esta en la imagen.
static func has_icon(icon: String) -> bool:
	return ICONS.has(icon)


## Rectangulo del icono en la imagen (vacio si no esta).
static func get_region(icon: String) -> Rect2i:
	var index: int = ICONS.find(icon)
	if index < 0:
		return Rect2i()
	return Rect2i(
		Vector2i(index % COLUMNS, int(float(index) / float(COLUMNS))) * CELL,
		Vector2i.ONE * CELL,
	)


## Tamano que debe tener la imagen con todos los iconos.
static func get_atlas_size() -> Vector2i:
	return Vector2i(COLUMNS, ceili(float(ICONS.size()) / float(COLUMNS))) * CELL


static func get_atlas() -> Texture2D:
	if _atlas == null:
		_atlas = load(ATLAS_PATH) as Texture2D
	return _atlas


## Textura de un icono (null si no esta).
static func get_texture(icon: String) -> Texture2D:
	if not has_icon(icon) or get_atlas() == null:
		return null
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = get_atlas()
	texture.region = Rect2(get_region(icon))
	return texture


## Icono de una tecla ("" si no hay).
static func for_key(key: Key) -> String:
	var icon: String = KEY_ICONS.get(key, "")
	if icon.is_empty() and key >= KEY_A and key <= KEY_Z:
		icon = "keyboard_%s" % OS.get_keycode_string(key).to_lower()
	return icon if has_icon(icon) else ""


static func for_mouse(button: MouseButton) -> String:
	var icon: String = MOUSE_ICONS.get(button, "")
	return icon if has_icon(icon) else ""


static func for_pad(button: JoyButton) -> String:
	var icon: String = PAD_ICONS.get(button, "")
	return icon if has_icon(icon) else ""
