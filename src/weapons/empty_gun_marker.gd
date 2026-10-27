class_name EmptyGunMarker
extends Node2D
## Aviso de "sin balas" (sub-fase P5): encima de la cabeza de cada jugador de este PC que lleva un
## arma de gatillo vacia se escribe "SIN BALAS" y, debajo, la tecla o el boton para lanzarla
## ("F: lanzar", "RB: lanzar"...). Cada clic en vacio (WeaponAuthority.dry_fired) lo hace latir.
## Solo en el PC del jugador (a los demas no les sirve) y nunca con armas que no gastan municion
## (pistola dorada) ni con las de cuerpo a cuerpo (espada, lanza).
##
## Las balas que cuenta son las que predice este PC (WeaponAuthority.get_predicted_ammo): el aviso
## sale en el mismo tick en que se gasta la ultima, sin esperar al host. La tecla sale de lo que
## lee de verdad el dispositivo del jugador: la accion `kb1_throw` o `kb2_throw` del Input Map en el
## teclado, GamepadInputProvider.BUTTONS en el mando.
##
## Lo crea WeaponAuthority. Solo dibuja: no tiene logica de juego.

const TEXT_EMPTY: String = "SIN BALAS"
const TEXT_THROW: String = "%s: lanzar"
## Encima de la cabeza (px, hacia arriba desde su centro) hasta la base de la primera linea. Alto
## para que la linea de lanzar quede por encima del arma con el brazo estirado hacia arriba.
const RISE: float = 82.0
const LINE_GAP: float = 6.0
const FONT_SIZE: int = 30
const HINT_SIZE: int = 22
const COLOR: Color = Color(0.95, 0.45, 0.4)
const COLOR_HINT: Color = Color(0.92, 0.93, 0.96, 0.85)
const OUTLINE: int = 6
const COLOR_OUTLINE: Color = Color(0.05, 0.06, 0.1, 0.85)
## Latido de un clic en vacio: la letra crece y vuelve en PULSE_SECONDS.
const PULSE_SECONDS: float = 0.3
const PULSE_GROWTH: float = 0.35

var _weapons: WeaponAuthority = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
## Lo que se dibuja ahora: jugador -> punto de encima de la cabeza (global) y texto de lanzar.
var _anchors: Dictionary[int, Vector2] = { }
var _hints: Dictionary[int, String] = { }
## Latido que le queda a cada jugador (1 recien pulsado, 0 nada).
var _pulses: Dictionary[int, float] = { }
## Clics en vacio vistos (para pruebas).
var dry_clicks_seen: int = 0


static func create(
	weapons: WeaponAuthority,
	spawner: SpawnManager,
	router: InputRouter,
) -> EmptyGunMarker:
	var marker: EmptyGunMarker = EmptyGunMarker.new()
	marker.name = "EmptyGunMarker"
	marker._weapons = weapons
	marker._spawner = spawner
	marker._router = router
	# Por encima de los jugadores y de las armas.
	marker.z_index = 50
	weapons.dry_fired.connect(marker._on_dry_fired)
	return marker


func _process(delta: float) -> void:
	for player_id: int in _pulses.keys():
		_pulses[player_id] = maxf(_pulses[player_id] - delta / PULSE_SECONDS, 0.0)
	refresh()
	queue_redraw()


## Pone al dia a quien se le dibuja el aviso, con lo que lleva cada jugador de este PC ahora mismo.
func refresh() -> void:
	_anchors.clear()
	_hints.clear()
	if not is_instance_valid(_weapons) or not is_instance_valid(_spawner):
		return
	for player_id: int in PlayerRegistry.get_player_ids():
		if not PlayerRegistry.is_local(player_id) or not is_empty_gun(_weapons, player_id):
			continue
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var head: Vector2 = stickman.segments[Segment.Id.HEAD].global_position
		_anchors[player_id] = head + Vector2(0.0, -RISE)
		_hints[player_id] = get_throw_hint(player_id)


## Verdadero si ese jugador lleva un arma de gatillo que gasta municion y no le queda ninguna.
static func is_empty_gun(weapons: WeaponAuthority, player_id: int) -> bool:
	var weapon_id: int = weapons.get_held_weapon_id(player_id)
	var data: WeaponData = weapons.get_weapon_data(weapon_id)
	if data == null or data.infinite_ammo or not data.uses_ammo():
		return false
	var has_trigger: bool = (
		data.kind == WeaponData.Kind.HITSCAN or data.kind == WeaponData.Kind.LAUNCHER
	)
	return has_trigger and weapons.get_predicted_ammo(weapon_id) <= 0


## "F: lanzar", "RB: lanzar"...: la tecla o el boton del dispositivo de ese jugador para lanzar el
## arma, o "" si no se sabe (un jugador de guion en las pruebas).
func get_throw_hint(player_id: int) -> String:
	if _router == null:
		return ""
	var local_index: int = PlayerRegistry.get_local_index(player_id)
	match _router.get_device_kind(local_index):
		InputRouter.DeviceKind.KB1:
			return _keyboard_hint(KeyboardInputProvider.Layout.KB1)
		InputRouter.DeviceKind.KB2:
			return _keyboard_hint(KeyboardInputProvider.Layout.KB2)
		InputRouter.DeviceKind.PAD:
			var button: JoyButton = GamepadInputProvider.BUTTONS[&"throw"]
			return TEXT_THROW % ControlsScreen.get_pad_name(button)
	return ""


## Verdadero si ahora se le dibuja el aviso a ese jugador.
func is_shown(player_id: int) -> bool:
	return _anchors.has(player_id)


## Texto de lanzar que se le dibuja ("" si no se le dibuja o no se sabe la tecla).
func get_hint(player_id: int) -> String:
	return _hints.get(player_id, "")


## Latido que le queda (0 a 1).
func get_pulse(player_id: int) -> float:
	return _pulses.get(player_id, 0.0)


## Jugadores a los que se les dibuja, en una linea: "P0 P2".
func describe() -> String:
	var ids: Array[int] = _anchors.keys()
	ids.sort()
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in ids:
		parts.append("P%d" % player_id)
	return " ".join(parts)


func _keyboard_hint(layout: KeyboardInputProvider.Layout) -> String:
	var keys: Array[Key] = KeyboardInputProvider.get_action_keys(layout, &"throw")
	if keys.is_empty():
		return ""
	return TEXT_THROW % ControlsScreen.get_key_name(keys[0])


func _on_dry_fired(player_id: int) -> void:
	dry_clicks_seen += 1
	_pulses[player_id] = 1.0


func _draw() -> void:
	var font: Font = UiTheme.get_title_font()
	for player_id: int in _anchors:
		var size: int = roundi(FONT_SIZE * (1.0 + PULSE_GROWTH * get_pulse(player_id)))
		var base: Vector2 = _anchors[player_id] - global_position
		_draw_centered(font, base, TEXT_EMPTY, size, COLOR)
		var hint: String = _hints[player_id]
		if not hint.is_empty():
			_draw_centered(
				font,
				base + Vector2(0.0, HINT_SIZE + LINE_GAP),
				hint,
				HINT_SIZE,
				COLOR_HINT,
			)


func _draw_centered(font: Font, base: Vector2, text: String, size: int, color: Color) -> void:
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	var start: Vector2 = base - Vector2(width * 0.5, 0.0)
	draw_string_outline(
		font,
		start,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		size,
		OUTLINE,
		COLOR_OUTLINE,
	)
	draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)
