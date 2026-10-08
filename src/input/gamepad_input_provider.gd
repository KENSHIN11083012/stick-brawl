class_name GamepadInputProvider
extends InputProvider
## Un jugador con mando, identificado por el `device` que le da Godot (0, 1, 2...). Nombres de
## botones del mando de Xbox; SDL traduce los demas mandos a esa misma disposicion.
##   stick izquierdo o cruceta   mover (abajo + saltar = bajar de una plataforma)
##   stick derecho               apuntar; suelto, se apunta hacia donde se movio por ultima vez
##   A saltar   X atacar   B bloquear   Y habilidad   RB lanzar
## Los sticks tienen zona muerta circular: por debajo de ella no hay movimiento, y de ahi al tope la
## salida va de 0 a 1. Cuanto mide lo dice el ajuste "Zona muerta del mando" (Settings.PAD_DEADZONE).
## Antes de la zona muerta, a cada eje se le quita su desvio en reposo (PadCalibration): un stick
## que suelto no marca 0 no mueve ni apunta solo. La cruceta no pasa por ahi y siempre mueve.
## El estado del mando se lee de PadState (en las pruebas, solo lo que dicen los eventos simulados).

## Zona muerta por defecto (la del ajuste sin tocar).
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
	var stick: Vector2 = read_stick(device, PadCalibration.LEFT_STICK)
	var direction: Vector2 = Vector2(
		clampf(stick.x + _pad_axis(JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT), -1.0, 1.0),
		clampf(stick.y + _pad_axis(JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN), -1.0, 1.0),
	)
	into.move = direction
	if direction != Vector2.ZERO:
		_last_direction = direction.normalized()
	var aim_stick: Vector2 = read_stick(device, PadCalibration.RIGHT_STICK)
	if aim_stick != Vector2.ZERO:
		into.aim = aim_stick.normalized()
	elif _last_direction != Vector2.ZERO:
		into.aim = _last_direction
	for button: StringName in BUTTONS:
		into.set_held(
			button,
			_latches[button].sample(PadState.is_button_pressed(device, BUTTONS[button])),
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
		_latches[button].reset(PadState.is_button_pressed(device, BUTTONS[button]))


## Un stick de un mando (`first_axis`: PadCalibration.LEFT_STICK o RIGHT_STICK) tal como lo ve el
## juego: sin su desvio en reposo y con la zona muerta del ajuste. Vale tambien para un mando que
## aun no maneja a nadie (el lobby): un eje cuyo reposo no se ha visto da 0.
static func read_stick(p_device: int, first_axis: int) -> Vector2:
	var raw: Vector2 = Vector2(
		PadState.get_axis(p_device, PadState.STICK_AXES[first_axis]),
		PadState.get_axis(p_device, PadState.STICK_AXES[first_axis + 1]),
	)
	return apply_deadzone(
		PadCalibration.compensate(p_device, first_axis, raw),
		Settings.get_pad_deadzone(),
	)


## Zona muerta circular: cero por debajo de `deadzone`; de ahi al tope, de 0 a 1 sin salto.
static func apply_deadzone(raw: Vector2, deadzone: float = DEADZONE) -> Vector2:
	var length: float = raw.length()
	if length < deadzone:
		return Vector2.ZERO
	return raw / length * minf((length - deadzone) / (1.0 - deadzone), 1.0)


func _pad_axis(negative: JoyButton, positive: JoyButton) -> float:
	var value: float = 0.0
	if PadState.is_button_pressed(device, negative):
		value -= 1.0
	if PadState.is_button_pressed(device, positive):
		value += 1.0
	return value
