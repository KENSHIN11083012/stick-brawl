class_name PadProbe
extends RefCounted
## Lee los mandos REALES conectados, sin pasar por el enrutador: nombre, identificador y lo que marcan
## sus ejes y botones. Sirve para medir un mando con desvio (drift) y para saber si una corrida de
## pruebas esta viendo un mando de verdad. No lo usa el juego.

const AXES: Array[int] = [
	JOY_AXIS_LEFT_X,
	JOY_AXIS_LEFT_Y,
	JOY_AXIS_RIGHT_X,
	JOY_AXIS_RIGHT_Y,
	JOY_AXIS_TRIGGER_LEFT,
	JOY_AXIS_TRIGGER_RIGHT,
]
const AXIS_NAMES: PackedStringArray = [
	"izq_x",
	"izq_y",
	"der_x",
	"der_y",
	"gatillo_izq",
	"gatillo_der",
]
const BUTTON_COUNT: int = 16


## Ids de los mandos que el motor ve ahora mismo.
static func get_devices() -> PackedInt32Array:
	return PackedInt32Array(Input.get_connected_joypads())


## Nombre, GUID y si el motor conoce su mapeo.
static func describe(device: int) -> Dictionary:
	return {
		"device": device,
		"name": Input.get_joy_name(device),
		"guid": Input.get_joy_guid(device),
		"known": Input.is_joy_known(device),
		"info": str(Input.get_joy_info(device)),
	}


## Valor actual de cada eje, en el orden de AXES.
static func read_axes(device: int) -> PackedFloat32Array:
	var values: PackedFloat32Array = PackedFloat32Array()
	for axis: int in AXES:
		values.append(Input.get_joy_axis(device, axis as JoyAxis))
	return values


## Botones pulsados ahora mismo (indices de JoyButton).
static func read_buttons(device: int) -> PackedInt32Array:
	var pressed: PackedInt32Array = PackedInt32Array()
	for button: int in BUTTON_COUNT:
		if Input.is_joy_button_pressed(device, button as JoyButton):
			pressed.append(button)
	return pressed
