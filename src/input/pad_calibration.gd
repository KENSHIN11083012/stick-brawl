class_name PadCalibration
extends RefCounted
## Compensa el desvio (drift) de los sticks de un mando: el valor que marca un eje con el stick
## suelto (su reposo) se resta antes de la zona muerta, y lo que queda de recorrido a cada lado se
## estira para que el tope fisico siga dando 1. Clase con estado estatico (como Settings): el router
## le pasa una lectura de cada mando por tick y los proveedores le piden el valor compensado.
##
## Lo medido con el mando de Xbox One de Erick (stick izquierdo roto), que es lo que manda aqui:
##   - su X en reposo marca entre -0.76 y -0.88 segun el dia, con +/-0.006 de ruido;
##   - el motor no informa de un eje hasta que se mueve algo: ese X se quedo en 0.000 exacto durante
##     8 s de una corrida y luego salto de golpe a -0.78 (en otras ya venia desviado desde el tick 1).
##     Un 0 exacto no demuestra nada: el eje aun no ha "dado senal".
##
## Por eje (los cuatro de los sticks, en el orden de PadState.STICK_AXES):
##   - Un mando de hardware (PadState.is_hardware) no es de fiar hasta ver su reposo. Mientras un eje
##     que ya dio senal no se haya visto en reposo ni tenga reposo aprendido, vale 0: un stick roto
##     no mueve ni apunta a nadie antes de calibrarse. Se da por visto en reposo cuando:
##       - su primera lectura distinta de 0 cae dentro de la zona muerta (un stick sano que se
##         empieza a mover);
##       - pasa REST_TICKS seguidos dentro de la zona muerta (cruzarla de camino no cuenta);
##       - o se aleja del centro OUTWARD_PROOF o mas desde su primera lectura (un stick sano
##         empujado tan deprisa que su primera lectura ya salio de la zona muerta: a un stick
##         desviado no le queda tanto recorrido hacia fuera).
##     Un mando simulado nace en reposo.
##   - El reposo se aprende solo de un eje quieto: los ultimos WINDOW_TICKS (0.5 s) con una
##     diferencia entre el mayor y el menor de STEADY_RANGE como mucho. Nunca de un stick en marcha.
##     a) solo, cuando el mando se une (el router lo enlaza) o pulsa su primer boton: un eje que no
##        es de fiar, quieto y fuera de la zona muerta, toma ese valor como reposo (salvo pegado al
##        tope, AUTO_MAX_REST: eso es un stick empujado a fondo, o uno que no sirve). Si en ese
##        momento el eje aun no ha dado senal, o no lleva 0.5 s dandola, lo aprende despues, en
##        cuanto lleve 0.5 s sin haberse movido de su primera lectura (un stick que alguien maneja
##        no se queda clavado donde aparecio). Un eje que ya tiene reposo y esta quieto cerca de el
##        (REFINE_RANGE) lo pone al dia: el reposo de un stick roto cambia de una sesion a otra.
##     b) a mano, con calibrate_all() (Opciones > "Calibrar mando"): todos los ejes quietos de todos
##        los mandos toman su valor de ahora como reposo.
##     c) de una sesion anterior: el reposo se guarda en Settings por GUID. Al arrancar, un eje que
##        no es de fiar y esta quieto a menos de REFINE_RANGE del reposo guardado lo recupera sin
##        pulsar nada. El GUID es del modelo, no de la unidad: otro mando igual pero sano se ve en
##        reposo dentro de la zona muerta y no hereda nada.
##   - Un lado al que le queda menos de MIN_SIDE_TRAVEL de recorrido no se usa (vale 0): estirarlo
##     multiplicaria el ruido y el vaiven del reposo. Con el reposo en -0.78 al stick le quedan 0.22
##     hacia la izquierda: ese lado se anula y hacia la derecha sigue llegando a 1. La cruceta no
##     pasa por aqui y siempre mueve.

const AXIS_COUNT: int = 4
## Primer eje de cada stick.
const LEFT_STICK: int = 0
const RIGHT_STICK: int = 2
const WINDOW_TICKS: int = 60
const STEADY_RANGE: float = 0.03
const REST_TICKS: int = 12
const OUTWARD_PROOF: float = 0.5
const MIN_SIDE_TRAVEL: float = 0.4
const AUTO_MAX_REST: float = 0.95
const REFINE_RANGE: float = 0.15
## Un reposo mas pequeno que esto no se guarda en el archivo (lo absorbe cualquier zona muerta).
const MIN_STORED_REST: float = 0.05
## El archivo no se reescribe por un cambio de reposo menor que esto.
const SAVE_STEP: float = 0.01

## Con false no se compensa nada y los ejes pasan tal cual, tambien los que no son de fiar (para
## demostrar en las pruebas lo que haria un mando con desvio sin esta clase).
static var enabled: bool = true

static var _devices: Dictionary[int, DeviceRest] = { }


## Una lectura por tick de todos los mandos que ve el juego. La hace el router antes de leer a
## nadie; los mandos que ya no estan se olvidan (uno que vuelva a conectarse empieza de cero).
static func observe_all() -> void:
	var seen: PackedInt32Array = PadState.get_devices()
	for device: int in _devices.keys():
		if not seen.has(device):
			_devices.erase(device)
	var deadzone: float = Settings.get_pad_deadzone()
	for device: int in seen:
		var rest: DeviceRest = _device(device, true)
		var raw: PackedFloat32Array = PadState.get_stick_axes(device)
		for index: int in AXIS_COUNT:
			rest.axes[index].observe(raw[index], deadzone)
		_adopt_stored(rest)
		if rest.armed:
			_learn_late(rest, deadzone)


## El mando pulso un boton. El primero de cada mando es un momento para aprender su reposo (a).
static func note_button(device: int) -> void:
	var rest: DeviceRest = _device(device, true)
	if rest.button_seen:
		return
	rest.button_seen = true
	_learn_now(rest)


## El mando se unio (el router lo enlazo con un jugador): otro momento para aprender su reposo (a).
static func note_join(device: int) -> void:
	_learn_now(_device(device, true))


## Calibracion a mano (b). Devuelve `pads` (mandos vistos), `axes` (ejes que tomaron su reposo) y
## `moving` (ejes que no estaban quietos y se quedan como estaban). Un eje que aun no ha dado senal
## no cuenta: si aparece desviado, se aprende entonces (como en a).
static func calibrate_all() -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = { &"pads": 0, &"axes": 0, &"moving": 0 }
	for device: int in PadState.get_devices():
		var rest: DeviceRest = _device(device, true)
		result[&"pads"] += 1
		rest.armed = true
		for axis: AxisRest in rest.axes:
			if not axis.reported:
				continue
			if axis.is_steady():
				axis.set_bias(axis.get_steady_value())
				result[&"axes"] += 1
			else:
				result[&"moving"] += 1
		_store(rest)
	return result


## Los dos ejes de un stick (`first_axis`: LEFT_STICK o RIGHT_STICK) ya compensados, antes de la
## zona muerta.
static func compensate(device: int, first_axis: int, raw: Vector2) -> Vector2:
	if not enabled:
		return raw
	var rest: DeviceRest = _device(device, false)
	return Vector2(
		rest.axes[first_axis].compensate(raw.x),
		rest.axes[first_axis + 1].compensate(raw.y),
	)


## Reposo de cada eje de los sticks de ese mando (0 donde no hay ninguno), en el orden de
## PadState.STICK_AXES.
static func get_rest_bias(device: int) -> PackedFloat32Array:
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(AXIS_COUNT)
	if _devices.has(device):
		for index: int in AXIS_COUNT:
			values[index] = _devices[device].axes[index].bias
	return values


## Verdadero si ese eje tiene un reposo aprendido (aunque sea 0).
static func has_rest_bias(device: int, axis: int) -> bool:
	return _devices.has(device) and _devices[device].axes[axis].has_bias


## Verdadero si ese eje ya dio alguna lectura distinta de 0 (o es de un mando simulado).
static func has_reported(device: int, axis: int) -> bool:
	return not _devices.has(device) or _devices[device].axes[axis].reported


## Falso mientras el reposo de ese eje no se haya visto: el eje vale 0.
static func is_trusted(device: int, axis: int) -> bool:
	return not _devices.has(device) or _devices[device].axes[axis].trusted


## Verdadero si los dos ejes de ese stick son de fiar (para quien quiera aceptar un empujon de
## stick de un mando que aun no maneja a nadie).
static func is_stick_trusted(device: int, first_axis: int) -> bool:
	return is_trusted(device, first_axis) and is_trusted(device, first_axis + 1)


## Los cuatro ejes en texto: "-0.81 0.00 0.00 0.00"; "?" el que dio senal y aun no es de fiar. "" si
## el mando no tiene nada que contar (ninguno asi y ninguno con reposo aprendido).
static func describe(device: int) -> String:
	if not _devices.has(device):
		return ""
	var parts: PackedStringArray = PackedStringArray()
	var notable: bool = false
	for axis: AxisRest in _devices[device].axes:
		if axis.reported and not axis.trusted:
			parts.append("?")
			notable = true
		else:
			parts.append("%.2f" % axis.bias)
			notable = notable or axis.has_bias
	return " ".join(parts) if notable else ""


## Mandos con algo que contar: "PAD0 reposo -0.81 0.00 0.00 0.00". "" si ninguno.
static func describe_all() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for device: int in _devices:
		var text: String = describe(device)
		if not text.is_empty():
			parts.append("PAD%d reposo %s" % [device, text])
	return "     ".join(parts)


## Olvida todo lo aprendido en esta sesion (lo guardado en Settings sigue ahi). Pruebas.
static func reset() -> void:
	_devices.clear()


static func _device(device: int, check_identity: bool) -> DeviceRest:
	var rest: DeviceRest = _devices[device] if _devices.has(device) else null
	if rest != null and not check_identity:
		return rest
	var guid: String = PadState.get_guid(device)
	var hardware: bool = PadState.is_hardware(device)
	if rest == null or rest.guid != guid or rest.hardware != hardware:
		rest = DeviceRest.new(guid, hardware)
		_devices[device] = rest
	return rest


## (a) Aprende ahora de los ejes quietos, y deja el mando pendiente de los que aun no se pueda.
static func _learn_now(rest: DeviceRest) -> void:
	rest.armed = true
	var deadzone: float = Settings.get_pad_deadzone()
	var learned: bool = false
	for axis: AxisRest in rest.axes:
		if not axis.reported or not axis.is_steady():
			continue
		var value: float = axis.get_steady_value()
		if axis.has_bias:
			if absf(value - axis.bias) <= REFINE_RANGE:
				axis.set_bias(value)
				learned = true
		elif not axis.trusted and _is_rest_candidate(value, deadzone):
			axis.set_bias(value)
			learned = true
	if learned:
		_store(rest)


## (a) Ejes que no se pudieron aprender en su momento: los que siguen sin ser de fiar y llevan 0.5 s
## clavados en su primera lectura.
static func _learn_late(rest: DeviceRest, deadzone: float) -> void:
	var learned: bool = false
	var waiting: bool = false
	for axis: AxisRest in rest.axes:
		if axis.trusted:
			continue
		waiting = true
		if not axis.reported or axis.moved_since_report or not axis.is_steady():
			continue
		var value: float = axis.get_steady_value()
		if _is_rest_candidate(value, deadzone):
			axis.set_bias(value)
			learned = true
	rest.armed = waiting
	if learned:
		_store(rest)


## Un valor quieto que puede ser un reposo desviado: fuera de la zona muerta y sin llegar al tope.
static func _is_rest_candidate(value: float, deadzone: float) -> bool:
	return absf(value) >= deadzone and absf(value) <= AUTO_MAX_REST


## (c) Un eje que aun no es de fiar, quieto y cerca del reposo guardado para su GUID, lo recupera.
static func _adopt_stored(rest: DeviceRest) -> void:
	if rest.guid.is_empty():
		return
	for index: int in AXIS_COUNT:
		var axis: AxisRest = rest.axes[index]
		if axis.trusted or not axis.reported or not Settings.has_pad_rest(rest.guid, index):
			continue
		if not axis.is_steady():
			continue
		var value: float = axis.get_steady_value()
		if absf(value - Settings.get_pad_rest(rest.guid, index)) <= REFINE_RANGE:
			axis.set_bias(value)


## Guarda en Settings el reposo de los ejes de ese mando, si cambio lo bastante.
static func _store(rest: DeviceRest) -> void:
	if rest.guid.is_empty():
		return
	var changed: bool = false
	for index: int in AXIS_COUNT:
		var axis: AxisRest = rest.axes[index]
		if not axis.has_bias:
			continue
		var had: bool = Settings.has_pad_rest(rest.guid, index)
		if absf(axis.bias) < MIN_STORED_REST:
			if had:
				Settings.clear_pad_rest(rest.guid, index)
				changed = true
		elif not had or absf(Settings.get_pad_rest(rest.guid, index) - axis.bias) >= SAVE_STEP:
			Settings.set_pad_rest(rest.guid, index, axis.bias)
			changed = true
	if changed:
		Settings.save()


## Lo que se sabe de un mando: su identidad y sus cuatro ejes.
class DeviceRest:
	var guid: String = ""
	var hardware: bool = false
	var axes: Array[AxisRest] = []
	var button_seen: bool = false
	## Ya hubo un momento para aprender (a) y queda algun eje que no es de fiar: se aprende en
	## cuanto se pueda.
	var armed: bool = false


	func _init(p_guid: String, p_hardware: bool) -> void:
		guid = p_guid
		hardware = p_hardware
		for index: int in PadCalibration.AXIS_COUNT:
			axes.append(AxisRest.new(not p_hardware))


## Un eje: sus ultimas lecturas, si es de fiar y su reposo. Logica pura, sin dispositivo.
class AxisRest:
	var bias: float = 0.0
	var has_bias: bool = false
	## Ya dio alguna lectura distinta de 0 (hasta entonces no se sabe nada de el).
	var reported: bool = false
	## Se le ha visto en reposo (o nacio en reposo, o lo tiene aprendido): hasta entonces vale 0.
	var trusted: bool = false
	## Desde su primera lectura se ha movido mas alla del ruido: alguien lo maneja.
	var moved_since_report: bool = false

	var _window: PackedFloat32Array = PackedFloat32Array()
	var _count: int = 0
	var _next: int = 0
	var _rest_run: int = 0
	var _first: float = 0.0


	func _init(born_at_rest: bool = false) -> void:
		trusted = born_at_rest
		reported = born_at_rest
		_window.resize(PadCalibration.WINDOW_TICKS)


	## Lectura de un tick. `deadzone`: la zona muerta del juego (dentro de ella el eje esta en reposo).
	func observe(raw: float, deadzone: float) -> void:
		if not reported:
			if raw == 0.0:
				return
			# Primera lectura de verdad: lo de antes (ceros) no cuenta para nada.
			reported = true
			_first = raw
			_count = 0
			_next = 0
			trusted = absf(raw) < deadzone
		_window[_next] = raw
		_next = (_next + 1) % PadCalibration.WINDOW_TICKS
		_count = mini(_count + 1, PadCalibration.WINDOW_TICKS)
		if absf(raw - _first) > PadCalibration.STEADY_RANGE:
			moved_since_report = true
		if trusted:
			return
		if absf(raw) < deadzone:
			_rest_run += 1
			if _rest_run >= PadCalibration.REST_TICKS:
				trusted = true
			return
		_rest_run = 0
		if (
			signf(raw) == signf(_first) and absf(raw) - absf(_first) >= PadCalibration.OUTWARD_PROOF
		):
			trusted = true


	## Verdadero si lleva 0.5 s sin moverse (mas alla del ruido).
	func is_steady() -> bool:
		if _count < PadCalibration.WINDOW_TICKS:
			return false
		var low: float = _window[0]
		var high: float = _window[0]
		for value: float in _window:
			low = minf(low, value)
			high = maxf(high, value)
		return high - low <= PadCalibration.STEADY_RANGE


	## Media de las ultimas lecturas (solo tiene sentido con is_steady()).
	func get_steady_value() -> float:
		var total: float = 0.0
		for value: float in _window:
			total += value
		return total / PadCalibration.WINDOW_TICKS


	func set_bias(value: float) -> void:
		bias = clampf(value, -1.0, 1.0)
		has_bias = true
		reported = true
		trusted = true


	## Valor del eje sin su reposo, de -1 a 1. 0 si el eje no es de fiar o si a ese lado no le
	## queda recorrido que usar.
	func compensate(raw: float) -> float:
		if not trusted:
			return 0.0
		if not has_bias:
			return raw
		var offset: float = raw - bias
		var travel: float = 1.0 - bias if offset >= 0.0 else 1.0 + bias
		if travel < PadCalibration.MIN_SIDE_TRAVEL:
			return 0.0
		return clampf(offset / travel, -1.0, 1.0)
