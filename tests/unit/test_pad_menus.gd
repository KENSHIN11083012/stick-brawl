extends GutTest
## Pantallas que un mando puede manejar solo (Fase 9): el recuadro de "unirse por IP" (escribir hace
## falta teclado, pero se puede aceptar la direccion que trae o cancelar) y que un stick con desvio
## no mueve ningun foco. Las demas (menu de la sala, opciones, controles) las recorre el escenario
## ui_cycle con el mando de principio a fin.

var _overlay: JoinOverlay = null
var _confirmed: Array[String] = []
var _cancelled: int = 0


func before_each() -> void:
	Options.add_pad_actions()
	_confirmed.clear()
	_cancelled = 0
	_overlay = JoinOverlay.new()
	add_child_autofree(_overlay)
	_overlay.confirmed.connect(_on_confirmed)
	_overlay.cancelled.connect(_on_cancelled)
	_overlay.open("192.168.1.20", 24565)


func test_pad_b_cancels_the_join_box() -> void:
	_tap_pad(JOY_BUTTON_B)
	assert_false(_overlay.is_open(), "B cierra el recuadro")
	assert_eq(_cancelled, 1)
	assert_eq(_confirmed.size(), 0)


func test_pad_can_accept_the_address_it_already_has() -> void:
	assert_eq(_overlay.get_focused_name(), "Address", "empieza en la direccion")
	_tap_pad(JOY_BUTTON_DPAD_DOWN)
	assert_ne(_overlay.get_focused_name(), "Address", "abajo sale del campo de texto")
	assert_true(
		_overlay.get_focused_name() in ["Join", "Cancel", "Port"],
		"el foco cae en un control del recuadro: %s" % _overlay.get_focused_name(),
	)
	# Hasta "Unirse", con la cruceta, y A lo acepta.
	for step: int in 4:
		if _overlay.get_focused_name() == "Join":
			break
		_tap_pad(
			JOY_BUTTON_DPAD_LEFT if _overlay.get_focused_name() == "Cancel" else JOY_BUTTON_DPAD_DOWN
		)
	assert_eq(_overlay.get_focused_name(), "Join", "la cruceta llega a Unirse")
	_tap_pad(JOY_BUTTON_A)
	assert_eq(_confirmed, ["192.168.1.20:24565"] as Array[String], "A acepta la direccion escrita")
	assert_false(_overlay.is_open())


func test_a_drifting_stick_moves_no_focus_in_the_join_box() -> void:
	var focused: String = _overlay.get_focused_name()
	for index: int in 30:
		_push_axis(JOY_AXIS_LEFT_X, -0.88)
	_push_axis(JOY_AXIS_LEFT_X, 0.0)
	assert_eq(_overlay.get_focused_name(), focused, "el foco se movio solo con un stick desviado")
	assert_true(_overlay.is_open())
	assert_eq(_overlay.get_address(), "192.168.1.20")


func _on_confirmed(address: String, port: int) -> void:
	_confirmed.append("%s:%d" % [address, port])


func _on_cancelled() -> void:
	_cancelled += 1


func _tap_pad(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event: InputEventJoypadButton = InputEventJoypadButton.new()
		event.device = 0
		event.button_index = button
		event.pressed = pressed
		event.pressure = 1.0 if pressed else 0.0
		get_viewport().push_input(event)


func _push_axis(axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = 0
	event.axis = axis
	event.axis_value = value
	get_viewport().push_input(event)
