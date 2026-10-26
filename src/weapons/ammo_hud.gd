class_name AmmoHud
extends Control
## La municion del arma que lleva cada jugador: un numero pequeno y apagado pegado a su panel del
## HUD, justo encima de su esquina derecha, con una bala diminuta delante. Solo se ve mientras ese
## jugador lleva un arma que gasta municion (rojo y mas grande cuando le quedan 0; ademas, sobre su
## cabeza sale el aviso de EmptyGunMarker) y mientras se ve el HUD.
##
## No toca el HUD: lee de el donde esta cada panel (Hud.get_panel_ids y get_panel_rects) y de
## WeaponAuthority que lleva cada jugador. Lo crea WeaponAuthority, como hermano del HUD y justo
## encima de el. Solo dibuja: no recibe raton ni foco y no tiene logica de juego.

const FONT_SIZE: int = 20
## Con el arma vacia el numero crece para que se vea de un vistazo.
const FONT_SIZE_EMPTY: int = 30
const EMPTY_TEXT: String = "0"
## Del borde derecho del panel al final del numero, y del borde de arriba a la base del texto (px).
const RIGHT_INSET: float = 8.0
const RISE: float = 6.0
## La bala: un rectangulo de pie, a la izquierda del numero.
const BULLET_SIZE: Vector2 = Vector2(4.0, 12.0)
const BULLET_GAP: float = 6.0
## Lo que se escribe con un arma que no gasta municion (pistola dorada).
const INFINITE_TEXT: String = "INF"
const COLOR: Color = Color(0.86, 0.88, 0.92, 0.7)
const COLOR_EMPTY: Color = Color(0.95, 0.45, 0.4, 0.85)

var _hud: Hud = null
var _weapons: WeaponAuthority = null
## Lo que se dibuja ahora: jugador -> texto, y jugador -> rectangulo de su panel.
var _texts: Dictionary[int, String] = { }
var _rects: Dictionary[int, Rect2] = { }


static func create(hud: Hud, weapons: WeaponAuthority) -> AmmoHud:
	var node: AmmoHud = AmmoHud.new()
	node.name = "AmmoHud"
	node._hud = hud
	node._weapons = weapons
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.focus_mode = Control.FOCUS_NONE
	return node


func _process(_delta: float) -> void:
	refresh()


## Pone al dia lo que se ve con lo que lleva cada jugador ahora mismo.
func refresh() -> void:
	var texts: Dictionary[int, String] = { }
	var rects: Dictionary[int, Rect2] = { }
	if is_instance_valid(_hud) and is_instance_valid(_weapons) and _hud.visible:
		var ids: PackedInt32Array = _hud.get_panel_ids()
		var panel_rects: Array[Rect2] = _hud.get_panel_rects()
		for index: int in mini(ids.size(), panel_rects.size()):
			var text: String = get_ammo_text(_weapons, ids[index])
			if not text.is_empty():
				texts[ids[index]] = text
				rects[ids[index]] = panel_rects[index]
	if texts != _texts or rects != _rects:
		_texts = texts
		_rects = rects
		queue_redraw()


## Lo que se escribe junto al panel de un jugador: las balas que le quedan a su arma, o "" si no
## lleva ninguna o la que lleva no gasta municion.
static func get_ammo_text(weapons: WeaponAuthority, player_id: int) -> String:
	var weapon_id: int = weapons.get_held_weapon_id(player_id)
	var data: WeaponData = weapons.get_weapon_data(weapon_id)
	if data == null:
		return ""
	if data.infinite_ammo:
		return INFINITE_TEXT
	if not data.uses_ammo():
		return ""
	return str(maxi(weapons.get_ammo(weapon_id), 0))


## El texto que se esta dibujando para ese jugador ("" = nada).
func get_text(player_id: int) -> String:
	return _texts.get(player_id, "")


## Todo lo que se dibuja, en una linea: "P0:15 P2:3".
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	var ids: Array[int] = _texts.keys()
	ids.sort()
	for player_id: int in ids:
		parts.append("P%d:%s" % [player_id, _texts[player_id]])
	return " ".join(parts)


## Donde acaba (abajo a la derecha) el numero de un jugador, en pantalla; Vector2.INF si no se ve.
func get_text_end(player_id: int) -> Vector2:
	if not _rects.has(player_id):
		return Vector2.INF
	var rect: Rect2 = _rects[player_id]
	return Vector2(rect.end.x - RIGHT_INSET, rect.position.y - RISE)


func _draw() -> void:
	var font: Font = UiTheme.get_title_font()
	for player_id: int in _texts:
		var text: String = _texts[player_id]
		var empty: bool = text == EMPTY_TEXT
		var color: Color = COLOR_EMPTY if empty else COLOR
		var size: int = FONT_SIZE_EMPTY if empty else FONT_SIZE
		var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		var end: Vector2 = get_text_end(player_id) - global_position
		var start: Vector2 = Vector2(end.x - width, end.y)
		draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
		draw_rect(
			Rect2(
				Vector2(start.x - BULLET_GAP - BULLET_SIZE.x, end.y - BULLET_SIZE.y - 1.0),
				BULLET_SIZE,
			),
			color,
		)
