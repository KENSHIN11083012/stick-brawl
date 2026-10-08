extends Scenario
## Sonda de mandos reales (herramienta manual: no va en el gate). Sin que nadie toque nada, anota que
## mandos ve el motor y lo que marcan sus ejes en reposo: media, minimo, maximo, cuanto se mueve solo
## (ruido) y la media de cada segundo (para ver si el reposo se va desplazando). Con un mando con
## desvio (drift) dice cuanto se va cada eje y si la zona muerta del juego lo absorbe.
##   tools\run_scene.ps1 -Scenario pad_probe -Seconds 5 -Visual -Extra 'real-pads'
## Dura 3 s por cada unidad de la semilla (-Seed 10 = 30 s; subir -Seconds a la vez). Sin ventana el
## motor no ve mandos (0 dispositivos); sin --real-pads los ve pero el juego los silencia antes de
## que esta sonda mida (ver PadState), asi que marcan 0: eso mismo es lo que comprueba esa variante.
## Ojo al leerla: el motor no informa de un eje hasta que se mueve algo, asi que un eje desviado
## puede marcar 0.000 exacto unos segundos y saltar luego a su valor ("primera" y la media de cada
## segundo lo dejan ver).

const TICKS_PER_UNIT: int = 360
const TICKS_PER_SECOND: int = 120
const STICK_AXES: int = 4

var _devices: PackedInt32Array = PackedInt32Array()
var _sum: Dictionary[int, PackedFloat32Array] = { }
var _low: Dictionary[int, PackedFloat32Array] = { }
var _high: Dictionary[int, PackedFloat32Array] = { }
var _first: Dictionary[int, PackedFloat32Array] = { }
## Suma del segundo en curso y medias de los segundos ya cerrados, por mando y eje.
var _second_sum: Dictionary[int, PackedFloat32Array] = { }
var _series: Dictionary[int, Array] = { }
var _buttons_seen: Dictionary[int, Dictionary] = { }
## Eventos de movimiento de eje y de boton llegados por _input, por mando.
var _motion_events: Dictionary[int, int] = { }
var _button_events: Dictionary[int, int] = { }


func max_ticks() -> int:
	return TICKS_PER_UNIT * maxi(seed_value, 1)


func setup() -> void:
	_devices = PadProbe.get_devices()
	var described: Array = []
	for device: int in _devices:
		described.append(PadProbe.describe(device))
		var zeros: PackedFloat32Array = PackedFloat32Array()
		zeros.resize(PadProbe.AXES.size())
		_sum[device] = zeros.duplicate()
		_second_sum[device] = zeros.duplicate()
		_first[device] = PadProbe.read_axes(device)
		_low[device] = _first[device].duplicate()
		_high[device] = _first[device].duplicate()
		_series[device] = []
		_buttons_seen[device] = { }
	metrics["devices"] = described
	metrics["device_count"] = _devices.size()
	metrics["real_pads_enabled"] = not PadState.is_synthetic_only()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadMotion:
		_motion_events[event.device] = _motion_events.get(event.device, 0) + 1
	elif event is InputEventJoypadButton:
		_button_events[event.device] = _button_events.get(event.device, 0) + 1


func step(tick: int) -> void:
	for device: int in _devices:
		var axes: PackedFloat32Array = PadProbe.read_axes(device)
		for index: int in axes.size():
			_sum[device][index] += axes[index]
			_second_sum[device][index] += axes[index]
			_low[device][index] = minf(_low[device][index], axes[index])
			_high[device][index] = maxf(_high[device][index], axes[index])
		if tick % TICKS_PER_SECOND == 0:
			var means: PackedFloat32Array = PackedFloat32Array()
			for index: int in STICK_AXES:
				means.append(snappedf(_second_sum[device][index] / TICKS_PER_SECOND, 0.001))
				_second_sum[device][index] = 0.0
			_series[device].append(means)
		for button: int in PadProbe.read_buttons(device):
			_buttons_seen[device][button] = true
	if tick == max_ticks():
		_report(tick)


func _report(ticks: int) -> void:
	var worst_stick: float = 0.0
	var worst_noise: float = 0.0
	var deadzone: float = Settings.get_pad_deadzone()
	for device: int in _devices:
		var rest: Dictionary = { }
		for index: int in PadProbe.AXES.size():
			var low: float = _low[device][index]
			var high: float = _high[device][index]
			rest[PadProbe.AXIS_NAMES[index]] = (
				"media %.3f min %.3f max %.3f ruido %.3f primera %.3f"
				% [_sum[device][index] / ticks, low, high, high - low, _first[device][index]]
			)
			# Los gatillos no mueven al personaje: solo cuentan los cuatro ejes de los sticks.
			if index < STICK_AXES:
				worst_stick = maxf(worst_stick, maxf(absf(low), absf(high)))
				worst_noise = maxf(worst_noise, high - low)
		metrics["reposo_%d" % device] = rest
		metrics["media_por_segundo_%d" % device] = _series[device]
		metrics["botones_%d" % device] = _buttons_seen[device].keys()
		metrics["eventos_de_eje_%d" % device] = _motion_events.get(device, 0)
		metrics["eventos_de_boton_%d" % device] = _button_events.get(device, 0)
		metrics["sesgo_aprendido_%d" % device] = PadCalibration.describe(device)
	metrics["peor_eje_de_stick"] = snappedf(worst_stick, 0.001)
	metrics["peor_ruido"] = snappedf(worst_noise, 0.001)
	metrics["zona_muerta_del_juego"] = deadzone
	metrics["modelos_silenciados"] = PadState.get_muted_count()
	metrics["eventos_reales_descartados"] = PadState.get_ignored_real_events()
	metrics["la_zona_muerta_lo_absorbe"] = worst_stick < deadzone
	finish(true)
