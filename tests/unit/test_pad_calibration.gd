extends GutTest
## Desvio (drift) de los sticks: aprender el reposo, compensarlo, no fiarse de un eje sin reposo
## visto, guardarlo por GUID, y el aislamiento de las pruebas frente a los mandos de verdad.
## Todo con mandos simulados (ningun dispositivo real); los "de hardware" son simulados que se
## declaran asi (PadState.set_synthetic_identity) para que su reposo haya que verlo.
## Los archivos de prueba van a .out/tests/pad_calibration/.

const PAD: int = 6
const OTHER_PAD: int = 7
const GUID_A: String = "guid-de-prueba-a"
const GUID_B: String = "guid-de-prueba-b"
const NOISE: float = 0.006
const DEADZONE: float = 0.25
const LEFT_X: int = 0
const LEFT_Y: int = 1
const RIGHT_X: int = 2
## La pantalla de 1920x1080 y el margen que el escenario ui_style pide a todo lo que se dibuja.
const FRAME_HEIGHT: float = 1080.0
const FRAME_MARGIN: float = 24.0

var _router: InputRouter = null
var _tick: int = 0
var _folder: String = ""


func before_all() -> void:
	_folder = ProjectSettings.globalize_path("res://").path_join(".out/tests/pad_calibration")
	DirAccess.make_dir_recursive_absolute(_folder)


func before_each() -> void:
	Settings.use_memory()
	PadCalibration.reset()
	PadCalibration.enabled = true
	PadState.set_synthetic_only(false)
	# Los mandos simulados de otros tests siguen "vistos": aqui se empieza sin ninguno.
	PadState.forget_all()
	_router = InputRouter.new()
	add_child_autofree(_router)
	# Los ticks los marca cada test.
	_router.set_physics_process(false)
	_tick = 0


func after_each() -> void:
	for pad: int in [PAD, OTHER_PAD]:
		DebugInput.release_joy(pad)
		PadState.forget(pad)
	PadState.set_synthetic_only(false)
	PadCalibration.reset()
	PadCalibration.enabled = true
	Settings.use_memory()

# --- Un eje suelto (logica pura) ---


func test_axis_is_steady_only_after_half_a_second_without_moving() -> void:
	var axis: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	for tick: int in PadCalibration.WINDOW_TICKS - 1:
		axis.observe(_noisy(-0.88, tick), DEADZONE)
	assert_false(axis.is_steady(), "con menos de 0.5 s de lecturas no se sabe")
	axis.observe(-0.88, DEADZONE)
	assert_true(axis.is_steady(), "0.5 s con +/-0.006 de ruido es estar quieto")
	assert_almost_eq(axis.get_steady_value(), -0.88, 0.006)


func test_axis_is_not_steady_while_it_moves() -> void:
	var axis: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	for tick: int in 200:
		axis.observe(-0.9 + 0.001 * tick, DEADZONE)
		assert_false(
			axis.is_steady(),
			"un stick que avanza 0.06 en 0.5 s no esta quieto (%d)" % tick,
		)
	for tick: int in PadCalibration.WINDOW_TICKS - 1:
		axis.observe(0.5, DEADZONE)
		assert_false(axis.is_steady(), "aun queda en la ventana una lectura del movimiento")
	axis.observe(0.5, DEADZONE)
	assert_true(axis.is_steady(), "0.5 s despues de parar si")
	axis.observe(0.55, DEADZONE)
	assert_false(axis.is_steady(), "un solo salto de 0.05 lo desmiente")


func test_compensated_output_is_zero_at_rest() -> void:
	for bias: float in [-0.88, 0.5, 0.0]:
		var axis: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
		axis.set_bias(bias)
		assert_eq(axis.compensate(bias), 0.0, "reposo %.2f" % bias)
		for step: int in 13:
			var raw: float = bias + NOISE * (step - 6) / 6.0
			var stick: Vector2 = GamepadInputProvider.apply_deadzone(
				Vector2(axis.compensate(raw), 0.0),
				0.1,
			)
			assert_eq(stick, Vector2.ZERO, "reposo %.2f con ruido %.4f" % [bias, raw - bias])


func test_full_deflection_gives_full_output_on_the_usable_sides() -> void:
	var broken: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	broken.set_bias(-0.88)
	assert_gte(broken.compensate(1.0), 0.95, "reposo -0.88: a la derecha llega al tope")
	assert_almost_eq(broken.compensate(0.06), 0.5, 0.001, "y a medio camino da la mitad")
	assert_eq(broken.compensate(-1.0), 0.0, "a la izquierda quedan 0.12: ese lado no se usa")
	var offset: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	offset.set_bias(0.5)
	assert_gte(offset.compensate(1.0), 0.95, "reposo 0.5: a la derecha quedan 0.5 y se estiran")
	assert_lte(offset.compensate(-1.0), -0.95, "y a la izquierda tambien llega al tope")
	assert_almost_eq(offset.compensate(0.75), 0.5, 0.001)
	assert_almost_eq(offset.compensate(-0.25), -0.5, 0.001)
	var clean: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	clean.set_bias(0.0)
	assert_eq(clean.compensate(1.0), 1.0)
	assert_eq(clean.compensate(-1.0), -1.0)
	assert_eq(clean.compensate(0.3), 0.3, "sin desvio el eje pasa tal cual")


func test_axis_with_unknown_rest_gives_zero_until_seen_at_rest() -> void:
	var axis: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	assert_false(axis.trusted)
	for tick: int in 300:
		axis.observe(_noisy(-0.88, tick), DEADZONE)
		assert_eq(axis.compensate(_noisy(-0.88, tick)), 0.0, "desviado y sin reposo visto: nada")
	assert_eq(axis.compensate(1.0), 0.0, "ni empujandolo")
	# Pasar por el centro de camino a otro lado no es estar en reposo.
	for tick: int in PadCalibration.REST_TICKS - 1:
		axis.observe(0.1, DEADZONE)
	axis.observe(0.9, DEADZONE)
	assert_false(axis.trusted, "menos de REST_TICKS seguidos dentro de la zona muerta no cuentan")
	for tick: int in PadCalibration.REST_TICKS:
		axis.observe(0.1, DEADZONE)
	assert_true(axis.trusted, "visto en reposo")
	assert_eq(axis.compensate(0.9), 0.9, "desde entonces pasa tal cual")


func test_an_exact_zero_says_nothing_about_an_axis() -> void:
	# El motor calla un eje hasta que se mueve: el X roto de Erick marco 0 exacto 8 s y salto a -0.78.
	var axis: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	for tick: int in 1000:
		axis.observe(0.0, DEADZONE)
	assert_false(axis.reported, "ceros exactos: aun no ha dado senal")
	assert_false(axis.trusted, "y eso no es haberlo visto en reposo")
	assert_false(axis.is_steady(), "ni cuenta como estar quieto")
	for tick: int in PadCalibration.WINDOW_TICKS - 1:
		axis.observe(_noisy(-0.78, tick), DEADZONE)
		assert_false(axis.trusted, "aparece desviado: no es de fiar")
		assert_false(axis.is_steady(), "y hasta 0.5 s despues no se sabe si esta quieto")
	axis.observe(-0.78, DEADZONE)
	assert_true(axis.is_steady())
	assert_false(axis.moved_since_report, "clavado donde aparecio: nadie lo maneja")
	assert_eq(axis.compensate(-0.78), 0.0)


func test_a_healthy_stick_is_trusted_as_soon_as_it_shows_up() -> void:
	var slow: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	for tick: int in 300:
		slow.observe(0.0, DEADZONE)
	slow.observe(0.1, DEADZONE)
	assert_true(slow.trusted, "su primera lectura cae en la zona muerta: salia del reposo")
	assert_eq(slow.compensate(0.9), 0.9)
	# Empujado tan deprisa que la primera lectura ya esta fuera: se fia en cuanto sigue hacia fuera.
	var fast: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	fast.observe(0.0, DEADZONE)
	fast.observe(0.4, DEADZONE)
	assert_false(fast.trusted, "con una sola lectura fuera de la zona muerta no se sabe")
	fast.observe(0.7, DEADZONE)
	assert_false(fast.trusted)
	fast.observe(0.95, DEADZONE)
	assert_true(fast.trusted, "se alejo del centro mas de lo que le queda a un stick desviado")
	assert_true(fast.moved_since_report)


func test_pushing_a_drifting_stick_does_not_make_it_trusted() -> void:
	var axis: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	axis.observe(0.0, DEADZONE)
	# Aparece en su reposo desviado porque alguien lo empuja hacia el otro lado, a fondo, y lo suelta.
	for raw: float in [-0.76, -0.4, 0.1, 0.6, 1.0, 1.0, 1.0, 0.5, -0.2, -0.7, -0.78, -0.78]:
		axis.observe(raw, DEADZONE)
		assert_false(axis.trusted, "en %.2f" % raw)
	assert_eq(axis.compensate(1.0), 0.0, "sin reposo visto ni aprendido sigue valiendo 0")
	# Y hacia fuera le quedan 0.22: no llega a parecer un stick sano.
	axis.observe(-1.0, DEADZONE)
	assert_false(axis.trusted)


func test_axis_with_unknown_rest_gives_zero_until_calibrated() -> void:
	var axis: PadCalibration.AxisRest = PadCalibration.AxisRest.new()
	assert_eq(axis.compensate(0.4), 0.0)
	axis.set_bias(-0.88)
	assert_true(axis.trusted)
	assert_almost_eq(axis.compensate(0.06), 0.5, 0.001)


func test_axis_born_at_rest_is_trusted_from_the_start() -> void:
	var axis: PadCalibration.AxisRest = PadCalibration.AxisRest.new(true)
	assert_eq(axis.compensate(-0.7), -0.7, "un mando simulado no tiene desvio que ver")

# --- Aprender el reposo ---


func test_joining_learns_the_rest_of_a_steady_drifting_stick() -> void:
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, -0.88, 0.08, PadCalibration.WINDOW_TICKS)
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "sin unirse ni pulsar no se aprende")
	assert_false(PadCalibration.is_trusted(PAD, LEFT_X))
	assert_true(PadCalibration.is_trusted(PAD, LEFT_Y), "0.08 esta dentro de la zona muerta")
	assert_false(PadCalibration.is_stick_trusted(PAD, PadCalibration.LEFT_STICK))
	assert_false(PadCalibration.has_reported(PAD, RIGHT_X), "el stick derecho aun no dio senal")
	assert_eq(
		GamepadInputProvider.read_stick(PAD, PadCalibration.LEFT_STICK),
		Vector2.ZERO,
		"sin manejar a nadie, su stick desviado tampoco cuenta como empujado",
	)
	assert_false(PadCalibration.is_stick_trusted(PAD, PadCalibration.RIGHT_STICK), "ni es de fiar")
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	assert_true(PadCalibration.has_rest_bias(PAD, LEFT_X), "al unirse si")
	assert_almost_eq(PadCalibration.get_rest_bias(PAD)[LEFT_X], -0.88, 0.03)
	assert_almost_eq(_router.get_rest_bias(PAD)[LEFT_X], -0.88, 0.03, "tambien por el router")
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_Y), "lo que cabe en la zona muerta no")
	assert_string_starts_with(PadCalibration.describe(PAD), "-0.88 0.00")
	_hold_rest(PAD, -0.88, 0.08, 120)
	assert_eq(_router.get_input(0).move, Vector2.ZERO, "suelto, no mueve")
	assert_eq(_router.get_input(0).aim, Vector2.ZERO, "ni apunta")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 1.0)
	_poll()
	assert_gte(_router.get_input(0).move.x, 0.95, "a fondo a la derecha, corre a tope")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -1.0)
	_poll()
	assert_eq(_router.get_input(0).move.x, 0.0, "a la izquierda el stick no tiene recorrido")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -0.88)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_DPAD_LEFT, true)
	_poll()
	assert_eq(_router.get_input(0).move.x, -1.0, "la cruceta si mueve a la izquierda")
	assert_eq(_router.get_input(0).aim, Vector2.LEFT, "y se apunta hacia donde se movio")


func test_first_button_press_learns_without_joining() -> void:
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, 0.6, 0.0, PadCalibration.WINDOW_TICKS)
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_X)
	assert_almost_eq(PadCalibration.get_rest_bias(PAD)[LEFT_X], 0.6, 0.03)
	assert_true(PadCalibration.has_rest_bias(PAD, LEFT_X))


func test_a_press_before_half_a_second_learns_as_soon_as_there_is_enough() -> void:
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, -0.88, 0.0, 20)
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "con 20 ticks aun no se sabe")
	_hold_rest(PAD, -0.88, 0.0, PadCalibration.WINDOW_TICKS - 21)
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X))
	_hold_rest(PAD, -0.88, 0.0, 1)
	assert_true(PadCalibration.has_rest_bias(PAD, LEFT_X), "al completar 0.5 s quieto")


func test_an_axis_that_shows_up_after_joining_is_learned_once_it_is_seen_still() -> void:
	_make_hardware(PAD, GUID_A)
	# Solo da senal el eje Y: el X desviado sigue en 0 exacto al unirse.
	for tick: int in 100:
		DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_Y, _noisy(0.08, tick))
		_poll()
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	assert_false(PadCalibration.has_reported(PAD, LEFT_X))
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "de un eje sin senal no se aprende")
	for tick: int in 200:
		_poll()
		assert_eq(_router.get_input(0).move, Vector2.ZERO)
	_hold_rest(PAD, -0.78, 0.08, PadCalibration.WINDOW_TICKS - 1)
	assert_true(PadCalibration.has_reported(PAD, LEFT_X))
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "aparece desviado: aun no")
	assert_eq(_router.get_input(0).move, Vector2.ZERO, "y mientras tanto no mueve")
	_hold_rest(PAD, -0.78, 0.08, 1)
	assert_true(PadCalibration.has_rest_bias(PAD, LEFT_X), "0.5 s clavado donde aparecio")
	assert_almost_eq(PadCalibration.get_rest_bias(PAD)[LEFT_X], -0.78, 0.03)
	_hold_rest(PAD, -0.78, 0.08, 10)
	assert_eq(_router.get_input(0).move, Vector2.ZERO)


func test_an_axis_that_shows_up_moving_is_not_learned_alone() -> void:
	_make_hardware(PAD, GUID_A)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	# Alguien lo empuja en diagonal, deprisa, y lo mantiene: aparece en 0.4 y se queda en 0.7.
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.4)
	_poll()
	for tick: int in 300:
		DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, _noisy(0.7, tick))
		_poll()
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "un stick mantenido no es un reposo")
	_hold_rest(PAD, 0.01, 0.0, PadCalibration.REST_TICKS)
	assert_true(PadCalibration.is_trusted(PAD, LEFT_X), "al soltarlo se ve en reposo")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.7)
	_poll()
	assert_gt(_router.get_input(0).move.x, 0.5, "y desde entonces mueve")


func test_nothing_is_learned_while_the_stick_moves() -> void:
	_make_hardware(PAD, GUID_A)
	for tick: int in 120:
		DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -0.7 + 0.25 * sin(tick * 0.2))
		_poll()
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "un stick en marcha no ensena nada")
	assert_eq(PadCalibration.calibrate_all()[&"moving"], 1, "ni calibrando a mano")
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X))
	_poll()
	assert_eq(_router.get_input(0).move, Vector2.ZERO, "y como su reposo no se ha visto, vale 0")


func test_a_healthy_stick_held_while_joining_is_not_taken_as_drift() -> void:
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, 0.02, -0.01, 30)
	assert_true(PadCalibration.is_trusted(PAD, LEFT_X), "en reposo dentro de la zona muerta")
	_hold_rest(PAD, 0.8, 0.0, 200)
	assert_gt(
		GamepadInputProvider.read_stick(PAD, PadCalibration.LEFT_STICK).x,
		0.7,
		"un stick sano empujado se lee tambien sin manejar a nadie",
	)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "ese stick ya se vio en reposo")
	_poll()
	assert_gt(_router.get_input(0).move.x, 0.7, "y sigue moviendo como siempre")


func test_a_stick_resting_on_its_stop_is_not_learned_alone() -> void:
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, -1.0, 0.0, PadCalibration.WINDOW_TICKS)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "pegado al tope: no se aprende solo")
	_poll()
	assert_eq(_router.get_input(0).move, Vector2.ZERO, "y como no es de fiar, vale 0")


func test_manual_calibration_takes_every_steady_axis() -> void:
	_make_hardware(PAD, GUID_A)
	assert_eq(PadCalibration.calibrate_all()[&"pads"], 1)
	assert_eq(PadCalibration.calibrate_all()[&"axes"], 0, "de ejes sin senal no se aprende nada")
	_hold_rest(PAD, -0.88, 0.08, PadCalibration.WINDOW_TICKS - 1)
	assert_eq(PadCalibration.calibrate_all()[&"moving"], 2, "sin 0.5 s de lecturas, tampoco")
	_hold_rest(PAD, -0.88, 0.08, 1)
	var result: Dictionary[StringName, int] = PadCalibration.calibrate_all()
	assert_eq(result[&"pads"], 1)
	assert_eq(result[&"axes"], 2, "los dos ejes que dan senal; el stick derecho sigue en 0 exacto")
	assert_eq(result[&"moving"], 0)
	assert_false(PadCalibration.has_rest_bias(PAD, RIGHT_X))
	assert_almost_eq(PadCalibration.get_rest_bias(PAD)[LEFT_X], -0.88, 0.03)
	assert_almost_eq(PadCalibration.get_rest_bias(PAD)[LEFT_Y], 0.08, 0.03)
	assert_eq(PadCalibration.get_rest_bias(PAD)[RIGHT_X], 0.0)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	_hold_rest(PAD, -0.88, 0.08, 10)
	assert_eq(_router.get_input(0).move, Vector2.ZERO)


func test_calibration_without_pads_says_so() -> void:
	var result: Dictionary[StringName, int] = PadCalibration.calibrate_all()
	assert_eq(result[&"pads"], 0)
	assert_eq(Options.format_calibration(result), Options.TEXT_CALIBRATE_NO_PADS)
	var moving: Dictionary[StringName, int] = { &"pads": 2, &"axes": 7, &"moving": 1 }
	assert_eq(Options.format_calibration(moving), Options.TEXT_CALIBRATE_MOVING)
	var done: Dictionary[StringName, int] = { &"pads": 2, &"axes": 8, &"moving": 0 }
	assert_eq(Options.format_calibration(done), "Hecho: 2")


func test_a_simulated_pad_is_never_compensated_nor_distrusted() -> void:
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -0.9)
	_poll()
	assert_almost_eq(_router.get_input(0).move.x, -0.8667, 0.001, "primer valor fuera de reposo")
	for tick: int in 200:
		_poll()
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	_poll()
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X))
	assert_almost_eq(_router.get_input(0).move.x, -0.8667, 0.001)
	assert_eq(PadCalibration.describe(PAD), "", "nada que contar de un mando sin desvio")
	assert_eq(_router.describe_pads(), "")


func test_disabling_compensation_lets_the_drift_through() -> void:
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, -0.88, 0.0, PadCalibration.WINDOW_TICKS)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	PadCalibration.enabled = false
	_poll()
	assert_lt(
		_router.get_input(0).move.x,
		-0.8,
		"sin compensar, el desvio corre hacia la izquierda",
	)

# --- Zona muerta ---


func test_deadzone_setting_is_respected() -> void:
	assert_almost_eq(Settings.get_pad_deadzone(), 0.25, 0.0001, "por defecto, 25 %")
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.35)
	_poll()
	assert_almost_eq(_router.get_input(0).move.x, 0.1333, 0.001, "con 25 %, 0.35 ya mueve")
	Settings.set_value(Settings.PAD_DEADZONE, 40)
	_poll()
	assert_eq(_router.get_input(0).move, Vector2.ZERO, "con 40 %, 0.35 no mueve")
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.7)
	_poll()
	assert_almost_eq(_router.get_input(0).move.x, 0.5, 0.001, "y de 0.4 a 1 va de 0 a 1")
	Settings.set_value(Settings.PAD_DEADZONE, 10)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.15)
	_poll()
	assert_gt(_router.get_input(0).move.x, 0.0, "con 10 %, 0.15 mueve")
	Settings.set_value(Settings.PAD_DEADZONE, 0)
	assert_eq(Settings.get_value(Settings.PAD_DEADZONE), 10, "no baja de 10 %")
	Settings.set_value(Settings.PAD_DEADZONE, 99)
	assert_eq(Settings.get_value(Settings.PAD_DEADZONE), 50, "ni sube de 50 %")
	assert_eq(Settings.sanitize(Settings.PAD_DEADZONE, 3), 10)
	assert_eq(Settings.sanitize(Settings.PAD_DEADZONE, 80.0), 50)
	assert_eq(Settings.sanitize(Settings.PAD_DEADZONE, "x"), 25)


func test_deadzone_applies_after_compensation() -> void:
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, 0.5, 0.0, PadCalibration.WINDOW_TICKS)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	# Con reposo 0.5 quedan 0.5 a la derecha: 0.6 es un 20 % de ese lado, dentro de la zona muerta.
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.6)
	_poll()
	assert_eq(_router.get_input(0).move, Vector2.ZERO)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 0.8)
	_poll()
	assert_almost_eq(_router.get_input(0).move.x, (0.6 - 0.25) / 0.75, 0.01)

# --- Guardado por GUID ---


func test_rest_round_trips_through_the_settings_file_per_guid() -> void:
	var path: String = _fresh_path("round_trip")
	Settings.boot(path)
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, -0.88, 0.08, PadCalibration.WINDOW_TICKS)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	assert_true(FileAccess.file_exists(path), "aprender el reposo lo guarda")
	assert_true(Settings.has_pad_rest(GUID_A, LEFT_X))
	assert_almost_eq(Settings.get_pad_rest(GUID_A, LEFT_X), -0.88, 0.03)
	assert_false(Settings.has_pad_rest(GUID_A, LEFT_Y), "solo se guarda el eje desviado")
	assert_false(Settings.has_pad_rest(GUID_B, LEFT_X))
	var saved: String = FileAccess.get_file_as_string(path)
	assert_string_contains(saved, "[pad_rest]")
	assert_string_contains(saved, Settings.pad_rest_key(GUID_A, LEFT_X))
	# Otra sesion: todo lo aprendido en memoria se olvida y el archivo se vuelve a leer.
	_router.unbind_all()
	PadCalibration.reset()
	Settings.use_memory()
	assert_false(Settings.has_pad_rest(GUID_A, LEFT_X), "en memoria no queda nada")
	Settings.boot(path)
	assert_almost_eq(Settings.get_pad_rest(GUID_A, LEFT_X), -0.88, 0.03, "lo leido es lo guardado")
	assert_eq(Settings.get_value(Settings.PAD_DEADZONE), 25)
	# El mismo mando, ahora reposando un poco mas alla (el reposo se mueve entre sesiones).
	_hold_rest(PAD, -0.81, 0.0, PadCalibration.WINDOW_TICKS - 1)
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "hasta verlo 0.5 s quieto, nada")
	_hold_rest(PAD, -0.81, 0.0, 1)
	assert_true(PadCalibration.has_rest_bias(PAD, LEFT_X), "se recupera sin pulsar nada")
	assert_almost_eq(PadCalibration.get_rest_bias(PAD)[LEFT_X], -0.81, 0.03, "con el valor de hoy")
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	_hold_rest(PAD, -0.81, 0.0, 10)
	assert_eq(_router.get_input(0).move, Vector2.ZERO)
	assert_almost_eq(
		Settings.get_pad_rest(GUID_A, LEFT_X),
		-0.81,
		0.03,
		"y al unirse se pone al dia",
	)


func test_a_different_guid_starts_clean() -> void:
	var path: String = _fresh_path("other_guid")
	Settings.boot(path)
	Settings.set_pad_rest(GUID_A, LEFT_X, -0.88)
	assert_eq(Settings.save(), OK)
	Settings.boot(path)
	_make_hardware(OTHER_PAD, GUID_B)
	_hold_rest(OTHER_PAD, -0.88, 0.0, 200)
	assert_false(PadCalibration.has_rest_bias(OTHER_PAD, LEFT_X), "otro mando no hereda el reposo")
	assert_false(PadCalibration.is_trusted(OTHER_PAD, LEFT_X), "y su eje desviado sigue valiendo 0")
	assert_ne(Settings.pad_rest_key(GUID_A, LEFT_X), Settings.pad_rest_key(GUID_B, LEFT_X))
	assert_ne(Settings.pad_rest_key(GUID_A, LEFT_X), Settings.pad_rest_key(GUID_A, LEFT_Y))


func test_a_healthy_pad_of_the_same_model_does_not_inherit_the_rest() -> void:
	var path: String = _fresh_path("same_model")
	Settings.boot(path)
	Settings.set_pad_rest(GUID_A, LEFT_X, -0.88)
	Settings.save()
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, 0.01, 0.0, 200)
	assert_false(PadCalibration.has_rest_bias(PAD, LEFT_X), "reposa en el centro: no hay desvio")
	assert_true(PadCalibration.is_trusted(PAD, LEFT_X))
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, -1.0)
	_poll()
	assert_almost_eq(_router.get_input(0).move.x, -1.0, 0.001, "y su stick va entero")


func test_pad_rest_section_ignores_junk() -> void:
	var path: String = _fresh_path("junk")
	var good: String = Settings.pad_rest_key(GUID_A, LEFT_X)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(
		"[pad_rest]\n%s=-880\notra_cosa=5\ngabcdefgh_zz=10\n%s=true\n[input]\npad_deadzone=35\n"
		% [good, Settings.pad_rest_key(GUID_B, LEFT_X)]
	)
	file.close()
	Settings.boot(path)
	assert_almost_eq(Settings.get_pad_rest(GUID_A, LEFT_X), -0.88, 0.0001)
	assert_false(Settings.has_pad_rest(GUID_B, LEFT_X), "un valor que no es un numero no vale")
	assert_eq(Settings.get_value(Settings.PAD_DEADZONE), 35)
	Settings.set_pad_rest(GUID_A, LEFT_X, 7.0)
	assert_eq(Settings.get_pad_rest(GUID_A, LEFT_X), 1.0, "recortado a 1")
	Settings.set_pad_rest("", LEFT_X, 0.5)
	assert_false(Settings.has_pad_rest("", LEFT_X), "sin GUID no se guarda nada")
	Settings.clear_pad_rest(GUID_A, LEFT_X)
	assert_false(Settings.has_pad_rest(GUID_A, LEFT_X))

# --- Aislamiento: en las pruebas, los mandos de verdad no existen ---


func test_synthetic_only_mode_ignores_what_did_not_come_from_debug_input() -> void:
	PadState.set_synthetic_only(true)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	var ignored_before: int = PadState.get_ignored_real_events()
	# Lo que haria un mando de verdad con el mismo `device`: eventos sin marca que cambian Input.
	_send_untagged_axis(PAD, JOY_AXIS_LEFT_X, -0.88)
	_send_untagged_button(PAD, JOY_BUTTON_A, true)
	_poll()
	assert_eq(_router.get_input(0).move, Vector2.ZERO, "el stick de verdad no mueve")
	assert_false(_router.get_input(0).is_held(&"jump"), "ni su boton salta")
	assert_eq(PadState.get_ignored_real_events(), ignored_before + 2, "y los dos se cuentan")
	assert_eq(PadState.get_axis(PAD, JOY_AXIS_LEFT_X), 0.0)
	# El simulado si, aunque Input diga otra cosa para ese mismo mando.
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_X, 1.0)
	_send_untagged_axis(PAD, JOY_AXIS_LEFT_X, -0.88)
	_poll()
	assert_eq(_router.get_input(0).move.x, 1.0, "manda el evento simulado")
	_send_untagged_button(PAD, JOY_BUTTON_A, false)
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	var pressed_ticks: int = 0
	for tick: int in 5:
		_poll()
		pressed_ticks += int(_router.get_input(0).just_pressed(&"jump"))
	assert_eq(pressed_ticks, 1, "un toque simulado mas corto que un tick: 1 tick exacto")
	assert_true(PadState.get_devices().has(PAD))
	_send_untagged_axis(PAD, JOY_AXIS_LEFT_X, 0.0)


func test_normal_mode_reads_what_the_engine_says() -> void:
	assert_false(PadState.is_synthetic_only(), "GUT no corre con --scenario")
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.PAD, PAD))
	_send_untagged_axis(PAD, JOY_AXIS_LEFT_X, 1.0)
	_poll()
	assert_eq(_router.get_input(0).move.x, 1.0, "en el juego, un evento sin marca es un mando")
	_send_untagged_axis(PAD, JOY_AXIS_LEFT_X, 0.0)


func test_events_keep_their_synthetic_mark() -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	assert_false(PadState.is_synthetic(event))
	PadState.tag(event)
	assert_true(PadState.is_synthetic(event))
	assert_true(PadState.accepts(InputEventKey.new()), "lo que no es de mando pasa siempre")


func test_release_joy_and_disconnect_leave_a_simulated_pad_clean() -> void:
	PadState.set_synthetic_only(true)
	_make_hardware(PAD, GUID_A)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_B, true)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_RIGHT_Y, 0.7)
	assert_true(PadState.is_button_pressed(PAD, JOY_BUTTON_B))
	DebugInput.release_joy(PAD)
	assert_false(PadState.is_button_pressed(PAD, JOY_BUTTON_B))
	assert_eq(PadState.get_axis(PAD, JOY_AXIS_RIGHT_Y), 0.0)
	assert_true(PadState.is_hardware(PAD))
	assert_eq(PadState.get_guid(PAD), GUID_A)
	DebugInput.simulate_joy_connection(PAD, false)
	assert_false(PadState.is_hardware(PAD), "desconectado, se olvida su identidad")
	assert_eq(PadState.get_guid(PAD), "")
	assert_false(PadState.get_devices().has(PAD))

# --- Opciones ---


func test_options_has_the_deadzone_and_calibrate_rows() -> void:
	var options: Options = Options.new()
	add_child_autofree(options)
	options.open()
	var keys: Array[StringName] = options.get_row_keys()
	assert_true(keys.has(Settings.PAD_DEADZONE))
	assert_eq(keys[-3], Options.CALIBRATE, "justo encima de Controles")
	assert_eq(options.describe_row(Settings.PAD_DEADZONE), "Zona muerta del mando | <  25  >")
	assert_eq(
		options.describe_row(Options.CALIBRATE),
		"Calibrar mando | Suelta los sticks y acepta",
	)
	assert_false(Options.is_setting(Options.CALIBRATE))
	_make_hardware(PAD, GUID_A)
	_hold_rest(PAD, -0.88, 0.0, PadCalibration.WINDOW_TICKS)
	var button: Button = options.find_child("Row_%s" % Options.CALIBRATE, true, false) as Button
	button.pressed.emit()
	assert_eq(options.describe_row(Options.CALIBRATE), "Calibrar mando | Hecho: 1")
	assert_almost_eq(PadCalibration.get_rest_bias(PAD)[LEFT_X], -0.88, 0.03)
	options.open()
	assert_eq(
		options.describe_row(Options.CALIBRATE),
		"Calibrar mando | Suelta los sticks y acepta",
	)


func test_options_values_do_not_change_with_a_stick() -> void:
	var options: Options = Options.new()
	add_child_autofree(options)
	options.open()
	var row: Button = options.find_child("Row_%s" % Settings.MASTER_VOLUME, true, false) as Button
	var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
	motion.axis = JOY_AXIS_LEFT_X
	motion.axis_value = -0.88
	for repeat: int in 5:
		row.gui_input.emit(motion)
	assert_eq(Settings.get_master_volume(), 80, "un stick desviado a la izquierda no baja nada")
	var dpad: InputEventJoypadButton = InputEventJoypadButton.new()
	dpad.button_index = JOY_BUTTON_DPAD_LEFT
	dpad.pressed = true
	row.gui_input.emit(dpad)
	assert_eq(Settings.get_master_volume(), 75, "la cruceta si")


func test_options_rows_fit_in_a_1080_screen() -> void:
	var options: Options = Options.new()
	UiTheme.apply(options)
	add_child_autofree(options)
	options.open()
	await wait_physics_frames(3)
	var column: Control = options.get_child(0).get_child(0) as Control
	gut.p("columna de opciones: %s px de alto" % column.get_combined_minimum_size().y)
	assert_lte(
		column.get_combined_minimum_size().y,
		FRAME_HEIGHT - 2.0 * FRAME_MARGIN,
		"titulo, filas y ayuda caben en 1080 con su margen",
	)

# --- Ayudas ---


func _poll() -> void:
	_tick += 1
	_router.poll_tick(_tick)


func _noisy(rest: float, tick: int) -> float:
	return rest + NOISE * sin(tick * 1.7)


func _make_hardware(pad: int, guid: String) -> void:
	PadState.set_synthetic_identity(pad, guid, true)


## El stick izquierdo suelto en ese reposo (con su ruido) durante `ticks` ticks.
func _hold_rest(pad: int, rest_x: float, rest_y: float, ticks: int) -> void:
	for tick: int in ticks:
		DebugInput.simulate_joy_axis(pad, JOY_AXIS_LEFT_X, _noisy(rest_x, _tick))
		DebugInput.simulate_joy_axis(pad, JOY_AXIS_LEFT_Y, _noisy(rest_y, _tick + 7))
		_poll()


func _send_untagged_axis(pad: int, axis: JoyAxis, value: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = pad
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _send_untagged_button(pad: int, button: JoyButton, pressed: bool) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = pad
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _fresh_path(file_name: String) -> String:
	var path: String = _folder.path_join("%s.cfg" % file_name)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return path
