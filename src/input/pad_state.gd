class_name PadState
extends RefCounted
## De donde lee el juego los ejes y los botones de un mando, y como se aisla de los mandos de verdad
## en las pruebas. Clase con estado estatico (como Settings): la usan los proveedores, el router,
## PadCalibration y DebugInput.
##
## Dos modos:
##   normal             el estado sale de Input (lo que diga el motor: mandos de verdad y, si los hay,
##                      eventos simulados). Asi corre el juego, GUT y un escenario con --real-pads.
##   solo simulados     (con --scenario y sin --real-pads) los mandos de verdad no existen para el
##                      juego. Tres barreras, de fuera adentro:
##                      1. mute_real_pads(): a cada mando conectado se le pone un mapeo vacio, asi el
##                         motor deja de traducir sus ejes y botones: no llegan eventos, el estado de
##                         Input no cambia y las acciones ui_* no se disparan (medido con un mando de
##                         Xbox One con el stick en -0.81: 0 eventos en 3 s tras silenciarlo);
##                      2. los eventos simulados llevan una marca (DebugInput la pone) y el router
##                         descarta los de mando que no la traigan (get_ignored_real_events los cuenta);
##                      3. los proveedores no leen Input sino la tabla de aqui, que solo escriben los
##                         eventos simulados.
##                      Por eso un escenario con mandos simulados 0 y 1 da lo mismo con ventana y un
##                      mando de verdad enchufado que sin ventana.
##
## Un mando "de hardware" es uno que puede tener desvio: su reposo hay que verlo antes de fiarse de
## sus sticks (PadCalibration). Lo son los conectados de verdad; un mando simulado no lo es (nace en
## reposo), salvo que la prueba lo declare con set_synthetic_identity.

const ARG_SCENARIO: String = "scenario"
const ARG_REAL_PADS: String = "real-pads"
const META_SYNTHETIC: StringName = &"sb_synthetic"
## Marca de los eventos con los que esta clase pone a cero el estado de un mando silenciado.
const META_CLEANUP: StringName = &"sb_cleanup"
const STICK_AXES: Array[JoyAxis] = [
	JOY_AXIS_LEFT_X,
	JOY_AXIS_LEFT_Y,
	JOY_AXIS_RIGHT_X,
	JOY_AXIS_RIGHT_Y,
]
## Mapeo vacio: el motor conoce el mando pero no traduce ninguno de sus ejes ni botones.
const MUTE_MAPPING: String = "%s,Silenciado en pruebas,platform:Windows,"

static var _mode_known: bool = false
static var _synthetic_only: bool = false
## Mandos simulados: lo que dicen sus eventos, por `device`.
static var _pads: Dictionary[int, SyntheticPad] = { }
## GUID de los mandos de verdad ya silenciados.
static var _muted: Dictionary[String, bool] = { }
static var _ignored_real_events: int = 0


## Verdadero si para el juego solo existen los mandos simulados (ver arriba).
static func is_synthetic_only() -> bool:
	if not _mode_known:
		_mode_known = true
		_synthetic_only = CmdArgs.has_flag(ARG_SCENARIO) and not CmdArgs.has_flag(ARG_REAL_PADS)
	return _synthetic_only


## Fuerza el modo (pruebas).
static func set_synthetic_only(enabled: bool) -> void:
	_mode_known = true
	_synthetic_only = enabled


## Marca un evento como simulado. La marca viaja con el evento hasta _input.
static func tag(event: InputEvent) -> void:
	event.set_meta(META_SYNTHETIC, true)


static func is_synthetic(event: InputEvent) -> bool:
	return event.has_meta(META_SYNTHETIC)


## Apunta en la tabla lo que dice un evento simulado de mando (lo llama DebugInput al enviarlo).
static func note_synthetic(event: InputEvent) -> void:
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	if motion != null:
		_pad(motion.device).axes[motion.axis] = motion.axis_value
		return
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button == null:
		return
	if button.pressed:
		_pad(button.device).buttons[button.button_index] = true
	else:
		_pad(button.device).buttons.erase(button.button_index)


## Falso para un evento de un mando de verdad cuando solo valen los simulados: el router lo descarta.
static func accepts(event: InputEvent) -> bool:
	if not (event is InputEventJoypadMotion or event is InputEventJoypadButton):
		return true
	if not is_synthetic_only() or is_synthetic(event):
		return true
	if not event.has_meta(META_CLEANUP):
		_ignored_real_events += 1
	return false


## Eventos de mandos de verdad descartados (0 si la barrera 1 funciona).
static func get_ignored_real_events() -> int:
	return _ignored_real_events


static func get_axis(device: int, axis: JoyAxis) -> float:
	if is_synthetic_only():
		return _pads[device].axes.get(axis, 0.0) if _pads.has(device) else 0.0
	return Input.get_joy_axis(device, axis)


static func is_button_pressed(device: int, button: JoyButton) -> bool:
	if is_synthetic_only():
		return _pads.has(device) and _pads[device].buttons.has(button)
	return Input.is_joy_button_pressed(device, button)


## Los cuatro ejes de los sticks, en el orden de STICK_AXES.
static func get_stick_axes(device: int) -> PackedFloat32Array:
	var values: PackedFloat32Array = PackedFloat32Array()
	for axis: JoyAxis in STICK_AXES:
		values.append(get_axis(device, axis))
	return values


## Mandos que el juego ve ahora: los conectados de verdad (salvo en modo "solo simulados") y los
## simulados que hayan mandado algun evento o tengan identidad.
static func get_devices() -> PackedInt32Array:
	var devices: PackedInt32Array = PackedInt32Array()
	if not is_synthetic_only():
		devices = PackedInt32Array(Input.get_connected_joypads())
	for device: int in _pads:
		if not devices.has(device):
			devices.append(device)
	return devices


## Mandos conectados de verdad, tambien cuando el juego no los usa.
static func get_real_devices() -> PackedInt32Array:
	return PackedInt32Array(Input.get_connected_joypads())


## Verdadero si el juego esta usando ese mando de verdad (conectado y sin silenciar).
static func is_real(device: int) -> bool:
	return not is_synthetic_only() and Input.get_connected_joypads().has(device)


## Identificador del modelo de mando ("" si no tiene: un mando simulado sin identidad).
static func get_guid(device: int) -> String:
	if _pads.has(device) and not _pads[device].guid.is_empty():
		return _pads[device].guid
	return Input.get_joy_guid(device) if is_real(device) else ""


static func get_joy_name(device: int) -> String:
	return Input.get_joy_name(device) if is_real(device) else ""


## Verdadero si el motor conoce el mapeo de ese mando de verdad (sus botones tienen nombre).
static func is_known(device: int) -> bool:
	return is_real(device) and Input.is_joy_known(device)


## Verdadero si el reposo de sus sticks hay que verlo antes de fiarse de ellos.
static func is_hardware(device: int) -> bool:
	if _pads.has(device) and _pads[device].hardware:
		return true
	return is_real(device)


## (Pruebas) Da identidad a un mando simulado: su GUID y si se comporta como uno de hardware, es
## decir, si su reposo no se da por bueno hasta verlo.
static func set_synthetic_identity(device: int, guid: String, hardware: bool) -> void:
	var pad: SyntheticPad = _pad(device)
	pad.guid = guid
	pad.hardware = hardware


## Olvida un mando simulado: estado e identidad.
static func forget(device: int) -> void:
	_pads.erase(device)


## Olvida todos los mandos simulados (pruebas).
static func forget_all() -> void:
	_pads.clear()


## Botones que un mando tiene pulsados y ejes de stick fuera de cero, segun el juego y segun Input
## (los eventos simulados dejan su estado en los dos sitios): lo que hay que soltar para dejarlo
## como nuevo.
static func get_pressed_buttons(device: int) -> Array[JoyButton]:
	var pressed: Array[JoyButton] = []
	for index: int in JOY_BUTTON_MAX:
		var button: JoyButton = index as JoyButton
		if Input.is_joy_button_pressed(device, button) or is_button_pressed(device, button):
			pressed.append(button)
	return pressed


static func get_moved_axes(device: int) -> Array[JoyAxis]:
	var moved: Array[JoyAxis] = []
	for axis: JoyAxis in STICK_AXES:
		if Input.get_joy_axis(device, axis) != 0.0 or get_axis(device, axis) != 0.0:
			moved.append(axis)
	return moved


## En modo "solo simulados", silencia los mandos de verdad conectados (barrera 1) y deja a cero lo
## que el motor recordaba de ellos. Devuelve cuantos silencio. Lo llama el router al arrancar y
## cuando se conecta un mando; en modo normal no hace nada.
static func mute_real_pads() -> int:
	if not is_synthetic_only():
		return 0
	var muted_now: int = 0
	for device: int in Input.get_connected_joypads():
		var guid: String = Input.get_joy_guid(device)
		if guid.is_empty():
			continue
		if not _muted.has(guid):
			_muted[guid] = true
			Input.add_joy_mapping(MUTE_MAPPING % guid, true)
			muted_now += 1
		_zero_engine_state(device)
	return muted_now


## Cuantos modelos de mando de verdad se han silenciado en esta corrida.
static func get_muted_count() -> int:
	return _muted.size()


## Deja a cero en Input el estado de un mando recien silenciado (su ultimo valor se quedaria puesto
## para siempre). No llevan la marca de simulados: ni entran en la tabla ni los atiende el router.
static func _zero_engine_state(device: int) -> void:
	var sent: bool = false
	for index: int in JOY_AXIS_MAX:
		var axis: JoyAxis = index as JoyAxis
		if Input.get_joy_axis(device, axis) == 0.0:
			continue
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.device = device
		motion.axis = axis
		motion.axis_value = 0.0
		motion.set_meta(META_CLEANUP, true)
		Input.parse_input_event(motion)
		sent = true
	for index: int in JOY_BUTTON_MAX:
		var button: JoyButton = index as JoyButton
		if not Input.is_joy_button_pressed(device, button):
			continue
		var release: InputEventJoypadButton = InputEventJoypadButton.new()
		release.device = device
		release.button_index = button
		release.pressed = false
		release.set_meta(META_CLEANUP, true)
		Input.parse_input_event(release)
		sent = true
	if sent:
		Input.flush_buffered_events()


static func _pad(device: int) -> SyntheticPad:
	if not _pads.has(device):
		_pads[device] = SyntheticPad.new()
	return _pads[device]


## Estado de un mando simulado.
class SyntheticPad:
	var axes: Dictionary[int, float] = { }
	var buttons: Dictionary[int, bool] = { }
	var guid: String = ""
	var hardware: bool = false
