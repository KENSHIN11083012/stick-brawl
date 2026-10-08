extends Scenario
## Pantallas del menu y del lobby, para mirarlas en una captura (-Visual) y para comprobar sin
## ventana que nada se sale de la pantalla ni se pisa. La semilla elige la pantalla:
##   --seed=1   menu principal, abierto como lo abre play.cmd (Main.start_from_args sin argumentos
##              de sesion) y despues con un motivo de fin de sesion a la vista
##   --seed=2   lobby local con 3 huecos ocupados (KB1, KB2 y un mando), uno con otro color y dos
##              listos, y el cuarto libre
## Aqui los jugadores entran por llamadas directas: lo que se prueba es lo que se ve. El camino de
## las teclas lo prueba lobby_flow.

const SHOT_TICK: int = 90
const PAD_DEVICE: int = 0
const REASON: String = "El anfitrion cerro la partida o se perdio la conexion."

var _main: Main = null
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return SHOT_TICK


func setup() -> void:
	_main = get_tree().current_scene as Main
	if seed_value == 1:
		# Como play.cmd: sin --host, --join ni --quick, lo que se abre es el menu, sin motivo.
		_main.start_from_args()
		var menu: MainMenu = _main.get_menu()
		if menu == null or not menu.visible or not menu.get_reason().is_empty():
			_problems.append("sin argumentos no se abre el menu limpio")
		if _main.is_in_session() or MatchState.phase != MatchState.Phase.LOBBY:
			_problems.append("sin argumentos se abrio una sesion")
		_main.open_menu(REASON)
		return
	_main.start_local_game()
	var join: DeviceJoin = _main.get_device_join()
	join.join_device(InputRouter.DeviceKind.KB1)
	join.join_device(InputRouter.DeviceKind.KB2)
	join.join_device(InputRouter.DeviceKind.PAD, PAD_DEVICE)
	PlayerRegistry.request_set_color(1, 3)
	PlayerRegistry.request_set_ready(0, true)
	PlayerRegistry.request_set_ready(2, true)


func step(tick: int) -> void:
	if seed_value == 1:
		_walk_menu_with_pad(tick)
	if tick < SHOT_TICK:
		return
	var screen: Control = _main.get_menu() if seed_value == 1 else _main.get_lobby()
	var other: Control = _main.get_lobby() if seed_value == 1 else _main.get_menu()
	if screen == null or not screen.visible:
		finish(false, "la pantalla no esta a la vista")
		return
	if other.visible:
		_problems.append("se ven el menu y el lobby a la vez")
	if seed_value == 1:
		_check_menu()
	else:
		_check_lobby()
	_check_layout(screen)
	finish(_problems.is_empty(), "; ".join(_problems))


## El menu tambien se recorre con la cruceta de un mando (simulado): abajo y de vuelta arriba. No
## se pulsa A: elegiria la opcion. (El stick no se prueba aqui: con un evento de stick simulado el
## foco no se mueve; con un mando de verdad no se ha podido comprobar.)
func _walk_menu_with_pad(tick: int) -> void:
	var menu: MainMenu = _main.get_menu()
	match tick:
		10:
			DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_DPAD_DOWN, true)
		14:
			DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_DPAD_DOWN, false)
		20:
			metrics["focus_after_dpad_down"] = menu.get_focused_text()
			if menu.get_focused_text() != "Crear partida":
				_problems.append("cruceta abajo deja el foco en '%s'" % menu.get_focused_text())
			DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_DPAD_UP, true)
		24:
			DebugInput.simulate_joy_button(PAD_DEVICE, JOY_BUTTON_DPAD_UP, false)


func _check_menu() -> void:
	var menu: MainMenu = _main.get_menu()
	metrics["reason"] = menu.get_reason()
	metrics["focused"] = menu.get_focused_text()
	metrics["address"] = menu.get_address()
	metrics["port"] = menu.get_port()
	if menu.get_reason() != REASON:
		_problems.append("el menu no muestra el motivo")
	if menu.get_focused_text() != "Jugar en este PC":
		_problems.append("el foco no esta en la primera opcion: '%s'" % menu.get_focused_text())
	if menu.get_address() != "127.0.0.1" or menu.get_port() != Protocol.DEFAULT_PORT:
		_problems.append("IP y puerto por defecto: %s:%d" % [menu.get_address(), menu.get_port()])
	var texts: PackedStringArray = PackedStringArray()
	for control: Control in _collect_text_controls(menu):
		var button: Button = control as Button
		if button != null:
			texts.append(button.text)
	metrics["options"] = " | ".join(texts)
	if " | ".join(texts) != "Jugar en este PC | Crear partida | Unirse por IP | Opciones | Salir":
		_problems.append("opciones del menu: %s" % " | ".join(texts))


func _check_lobby() -> void:
	var lobby: Lobby = _main.get_lobby()
	var expected: PackedStringArray = [
		"Jugador 1 | Amarillo | Este PC - KB1 | LISTO",
		"Jugador 2 | Azul | Este PC - KB2 | no listo",
		"Jugador 3 | Verde | Este PC - PAD0 | LISTO",
		"Jugador 4 | - | Libre | ",
	]
	var slots: PackedStringArray = PackedStringArray()
	for player_id: int in Protocol.MAX_PLAYERS:
		slots.append(lobby.describe_slot(player_id))
		if lobby.describe_slot(player_id) != expected[player_id]:
			_problems.append("el hueco %d dice '%s'" % [player_id, lobby.describe_slot(player_id)])
	metrics["slots"] = slots
	metrics["status"] = lobby.get_status()


## Todo lo que tiene texto cabe en la pantalla y no pisa a otro texto.
func _check_layout(screen: Control) -> void:
	var view: Rect2 = screen.get_viewport_rect()
	metrics["viewport"] = "%dx%d" % [roundi(view.size.x), roundi(view.size.y)]
	var controls: Array[Control] = _collect_text_controls(screen)
	metrics["text_controls"] = controls.size()
	if controls.size() < 6:
		_problems.append("solo hay %d textos en pantalla" % controls.size())
	for index: int in controls.size():
		var rect: Rect2 = controls[index].get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			_problems.append("'%s' no ocupa sitio" % _text_of(controls[index]))
		if not view.encloses(rect):
			_problems.append("'%s' se sale de la pantalla: %s" % [_text_of(controls[index]), rect])
		var needed: Vector2 = controls[index].get_combined_minimum_size()
		if needed.x > rect.size.x + 0.5 or needed.y > rect.size.y + 0.5:
			_problems.append("'%s' no cabe en su sitio" % _text_of(controls[index]))
		for other_index: int in range(index + 1, controls.size()):
			var other: Rect2 = controls[other_index].get_global_rect()
			if rect.grow(-1.0).intersects(other.grow(-1.0)):
				_problems.append(
					"'%s' pisa a '%s'"
					% [_text_of(controls[index]), _text_of(controls[other_index])],
				)


## Etiquetas, botones y campos de texto visibles bajo `root`, en orden de arbol.
func _collect_text_controls(root: Control) -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in root.get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		if control is Label or control is Button or control is LineEdit:
			if not _text_of(control).is_empty():
				found.append(control)
		else:
			found.append_array(_collect_text_controls(control))
	return found


func _text_of(control: Control) -> String:
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	if control is LineEdit:
		return (control as LineEdit).text
	return ""
