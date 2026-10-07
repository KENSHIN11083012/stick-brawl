class_name GamepadInputProvider
extends InputProvider
## Un jugador con mando, identificado por el `device` que le da Godot (0, 1, 2...). Nombres de
## botones del mando de Xbox; SDL traduce los demas mandos a esa misma disposicion.
##   stick izquierdo o cruceta   mover (abajo + saltar = bajar de una plataforma)
##   stick derecho               apuntar; suelto, se apunta hacia donde se movio por ultima vez
##   A saltar   X atacar   B bloquear   Y habilidad   RB lanzar
## Los sticks tienen zona muerta circular: por debajo de DEADZONE no hay movimiento, y de ahi al
## tope la salida va de 0 a 1.

const DEADZONE: float = 0.25
const BUTTONS: Dictionary[StringName, JoyButton] = {
	&"jump": JOY_BUTTON_A,
	&"attack": JOY_BUTTON_X,
	&"block": JOY_BUTTON_B,
	&"ability": JOY_BUTTON_Y,
	&"throw": JOY_BUTTON_RIGHT_SHOULDER,
}

var device: int = 0

var _latches: Dictionary[StringName, ButtonLatch] = { }
var _last_direction: Vector2 = Vector2.ZERO


func _init(p_device: int = 0) -> void:
	device = p_device
	for button: StringName in BUTTONS:
		_latches[button] = ButtonLatch.new()


func poll(into: PlayerInput, _tick: int) -> void:
	var stick: Vector2 = apply_deadzone(_stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y))
	var direction: Vector2 = Vector2(
		clampf(stick.x + _pad_axis(JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT), -1.0, 1.0),
		clampf(stick.y + _pad_axis(JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN), -1.0, 1.0),
	)
	into.move = direction
	if direction != Vector2.ZERO:
		_last_direction = direction.normalized()
	var aim_stick: Vector2 = apply_deadzone(_stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y))
	if aim_stick != Vector2.ZERO:
		into.aim = aim_stick.normalized()
	elif _last_direction != Vector2.ZERO:
		into.aim = _last_direction
	for button: StringName in BUTTONS:
		into.set_held(
			button,
			_latches[button].sample(Input.is_joy_button_pressed(device, BUTTONS[button])),
		)


func handle_event(event: InputEvent) -> void:
	var button_event: InputEventJoypadButton = event as InputEventJoypadButton
	if button_event == null or button_event.device != device:
		return
	for button: StringName in BUTTONS:
		if BUTTONS[button] == button_event.button_index:
			_latches[button].note(button_event.pressed)


func reset() -> void:
	_last_direction = Vector2.ZERO
	for button: StringName in BUTTONS:
		_latches[button].reset(Input.is_joy_button_pressed(device, BUTTONS[button]))


## Zona muerta circular: cero por debajo de DEADZONE; de ahi al tope, de 0 a 1 sin salto.
static func apply_deadzone(raw: Vector2) -> Vector2:
	var length: float = raw.length()
	if length < DEADZONE:
		return Vector2.ZERO
	return raw / length * minf((length - DEADZONE) / (1.0 - DEADZONE), 1.0)


func _stick(axis_x: JoyAxis, axis_y: JoyAxis) -> Vector2:
	return Vector2(Input.get_joy_axis(device, axis_x), Input.get_joy_axis(device, axis_y))


func _pad_axis(negative: JoyButton, positive: JoyButton) -> float:
	var value: float = 0.0
	if Input.is_joy_button_pressed(device, negative):
		value -= 1.0
	if Input.is_joy_button_pressed(device, positive):
		value += 1.0
	return value
