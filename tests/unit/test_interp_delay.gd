extends GutTest
## El retraso de interpolacion de un titere se adapta a lo tarde que llegan sus snapshots: se queda
## en el minimo con buena red, sube para cubrir una latencia sostenida, no hace caso a un snapshot
## aislado que llega tardisimo, baja despacio cuando la red mejora y nunca cambia a saltos.

const START: int = 700000
## Un snapshot cada 33 ms y un frame dibujado cada 8 ms, como en el juego.
const SEND_MS: int = 33
const FRAME_MS: int = 8
const EPSILON: float = 0.001

var _delay: InterpDelay = null
var _clock: int = START
var _next_send: int = START
## Mayor subida y mayor bajada vistas entre dos frames seguidos, en ms por segundo.
var _fastest_rise: float = 0.0
var _fastest_fall: float = 0.0
var _lowest: float = 0.0
var _highest: float = 0.0


func before_each() -> void:
	_delay = InterpDelay.new()
	_clock = START
	_next_send = START
	_delay.advance(_clock)
	_reset_stats()


func test_starts_at_the_floor() -> void:
	assert_almost_eq(_delay.get_delay_ms(), InterpDelay.MIN_DELAY_MS, EPSILON)
	assert_almost_eq(InterpDelay.MIN_DELAY_MS, 100.0, EPSILON, "el minimo es el retraso de 2e1")


func test_stays_at_the_floor_with_small_ages() -> void:
	# Red local: los snapshots llegan con 5 a 25 ms de edad (uno o dos tramos de un frame).
	_run(
		5000,
		func(index: int) -> int:
			return 5 + (index * 7) % 21,
	)
	assert_almost_eq(_delay.get_delay_ms(), InterpDelay.MIN_DELAY_MS, EPSILON)
	assert_almost_eq(_highest, InterpDelay.MIN_DELAY_MS, EPSILON, "ni un instante por encima")
	assert_almost_eq(_lowest, InterpDelay.MIN_DELAY_MS, EPSILON, "ni por debajo")


func test_new_puppet_starts_covering_a_sustained_high_age() -> void:
	# Dos tramos con latencia desde el primer snapshot: no hay que esperar a que suba poco a poco.
	_run(
		400,
		func(_index: int) -> int:
			return 115,
	)
	assert_almost_eq(_delay.get_delay_ms(), 115.0 + InterpDelay.MARGIN_MS, EPSILON)
	assert_gt(_delay.get_delay_ms(), 115.0 + SEND_MS, "cubre la edad mas un intervalo de envio")


func test_rises_to_cover_a_sustained_high_age_without_jumping() -> void:
	_run(
		3000,
		func(_index: int) -> int:
			return 20,
	)
	_reset_stats()
	# La red empeora: los snapshots pasan a llegar con 115 ms.
	_run(
		3000,
		func(_index: int) -> int:
			return 115,
	)
	assert_almost_eq(_delay.get_delay_ms(), 115.0 + InterpDelay.MARGIN_MS, EPSILON)
	assert_lte(_fastest_rise, InterpDelay.RISE_MS_PER_SECOND + EPSILON, "sube sin saltos")
	assert_gt(_fastest_rise, 0.0)
	assert_almost_eq(_fastest_fall, 0.0, EPSILON, "mientras sube no baja")


func test_takes_about_a_second_and_a_half_to_rise_55_ms() -> void:
	_run(
		3000,
		func(_index: int) -> int:
			return 20,
	)
	_run(
		1000,
		func(_index: int) -> int:
			return 115,
	)
	assert_lt(_delay.get_delay_ms(), 100.0 + InterpDelay.RISE_MS_PER_SECOND + 1.0, "aun subiendo")
	assert_gt(_delay.get_delay_ms(), 130.0, "pero ya ha subido casi 40 ms")
	_run(
		1000,
		func(_index: int) -> int:
			return 115,
	)
	assert_almost_eq(_delay.get_delay_ms(), 155.0, EPSILON, "a los 2 s ya llego")


func test_single_outlier_does_not_move_it() -> void:
	_run(
		3000,
		func(_index: int) -> int:
			return 20,
	)
	_reset_stats()
	# Un unico snapshot llega con 400 ms; los demas, como siempre.
	_run(
		4000,
		func(index: int) -> int:
			return 400 if index == 10 else 20,
	)
	assert_almost_eq(_highest, InterpDelay.MIN_DELAY_MS, EPSILON, "no se movio del minimo")
	assert_almost_eq(_delay.get_target_ms(), InterpDelay.MIN_DELAY_MS, EPSILON)


func test_single_outlier_on_a_slow_link_does_not_move_it() -> void:
	_run(
		3000,
		func(_index: int) -> int:
			return 115,
	)
	var before: float = _delay.get_delay_ms()
	_reset_stats()
	_run(
		4000,
		func(index: int) -> int:
			return 290 if index == 5 else 115,
	)
	assert_almost_eq(_highest, before, EPSILON)
	assert_almost_eq(_lowest, before, EPSILON)


func test_two_outliers_in_the_window_count_but_still_no_jump() -> void:
	_run(
		3000,
		func(_index: int) -> int:
			return 20,
	)
	_reset_stats()
	_run(
		1500,
		func(index: int) -> int:
			return 200 if index == 3 or index == 9 else 20,
	)
	assert_gt(_highest, InterpDelay.MIN_DELAY_MS + 20.0, "dos seguidos ya no son casualidad")
	assert_lte(_fastest_rise, InterpDelay.RISE_MS_PER_SECOND + EPSILON)


func test_comes_back_down_slowly_when_the_network_improves() -> void:
	_run(
		3000,
		func(_index: int) -> int:
			return 115,
	)
	assert_almost_eq(_delay.get_delay_ms(), 155.0, EPSILON)
	_reset_stats()
	# La red mejora. Las edades altas tardan WINDOW_MS en salir de la ventana; luego baja 10 ms/s.
	_run(
		InterpDelay.WINDOW_MS + 2000,
		func(_index: int) -> int:
			return 20,
	)
	assert_lt(_delay.get_delay_ms(), 155.0 - 15.0, "ya esta bajando")
	assert_gt(_delay.get_delay_ms(), 155.0 - 22.0, "pero despacio: unos 20 ms en 2 s")
	assert_lte(_fastest_fall, InterpDelay.FALL_MS_PER_SECOND + EPSILON)
	assert_almost_eq(_fastest_rise, 0.0, EPSILON)
	_run(
		6000,
		func(_index: int) -> int:
			return 20,
	)
	assert_almost_eq(_delay.get_delay_ms(), InterpDelay.MIN_DELAY_MS, EPSILON, "vuelve al minimo")
	assert_almost_eq(_lowest, InterpDelay.MIN_DELAY_MS, EPSILON, "y nunca baja de el")


func test_falls_slower_than_it_rises() -> void:
	assert_lt(InterpDelay.FALL_MS_PER_SECOND, InterpDelay.RISE_MS_PER_SECOND)


func test_never_exceeds_the_cap() -> void:
	_run(
		2000,
		func(_index: int) -> int:
			return 20,
	)
	_run(
		12000,
		func(index: int) -> int:
			return 900 + (index % 5) * 100,
	)
	assert_almost_eq(_delay.get_delay_ms(), InterpDelay.MAX_DELAY_MS, EPSILON)
	assert_almost_eq(
		_highest,
		InterpDelay.MAX_DELAY_MS,
		EPSILON,
		"ni un instante por encima del tope",
	)
	assert_almost_eq(InterpDelay.MAX_DELAY_MS, 300.0, EPSILON)


func test_cap_also_holds_for_a_new_puppet() -> void:
	_run(
		300,
		func(_index: int) -> int:
			return 5000,
	)
	assert_almost_eq(_delay.get_delay_ms(), InterpDelay.MAX_DELAY_MS, EPSILON)


func test_negative_ages_stay_at_the_floor() -> void:
	# El reloj de red aun no esta fino y el snapshot parece venir del futuro.
	_run(
		2000,
		func(_index: int) -> int:
			return -30,
	)
	assert_almost_eq(_delay.get_delay_ms(), InterpDelay.MIN_DELAY_MS, EPSILON)


func test_keeps_the_delay_when_snapshots_stop() -> void:
	_run(
		3000,
		func(_index: int) -> int:
			return 115,
	)
	# El dueno deja de enviar 5 s: la ventana se vacia, pero no hay motivo para cambiar.
	for _frame: int in 600:
		_clock += FRAME_MS
		_delay.advance(_clock)
	assert_almost_eq(_delay.get_delay_ms(), 155.0, EPSILON)


func test_a_long_stall_counts_as_one_short_step() -> void:
	_run(
		3000,
		func(_index: int) -> int:
			return 20,
	)
	_run(
		SEND_MS * 3,
		func(_index: int) -> int:
			return 250,
	)
	var before: float = _delay.get_delay_ms()
	# El proceso se queda parado 10 s: al volver no puede subir 400 ms de golpe.
	_clock += 10000
	var after: float = _delay.advance(_clock)
	var most: float = InterpDelay.RISE_MS_PER_SECOND * InterpDelay.MAX_STEP_MS / 1000.0
	assert_lte(after - before, most + EPSILON)


func test_jitter_settles_near_the_highest_age() -> void:
	# 100 +/- 20 ms con un patron fijo: el retraso acaba cubriendo la parte alta, no la media.
	_run(
		6000,
		func(index: int) -> int:
			return 80 + (index * 13) % 41,
	)
	assert_gt(_delay.get_delay_ms(), 119.0 + SEND_MS, "cubre casi la edad mas alta")
	assert_lte(_delay.get_delay_ms(), 120.0 + InterpDelay.MARGIN_MS + EPSILON)

# --- La hora mostrada no retrocede ---


func test_render_time_moves_forward_normally() -> void:
	assert_eq(PuppetDriver.next_render_ms(1000, 1008), 1008)
	assert_eq(PuppetDriver.next_render_ms(1000, 1000), 1000)


func test_render_time_waits_instead_of_going_back() -> void:
	# El retraso acaba de subir 30 ms: se espera en la hora ya mostrada.
	assert_eq(PuppetDriver.next_render_ms(1000, 970), 1000)
	assert_eq(PuppetDriver.next_render_ms(1000, 999), 1000)


func test_render_time_follows_a_clock_jump() -> void:
	var far_back: int = 1000000 - PuppetDriver.CLOCK_JUMP_MS - 1
	assert_eq(PuppetDriver.next_render_ms(1000000, far_back), far_back)

# --- Ayudas ---


## Simula `duration_ms` de juego: un frame cada FRAME_MS y un snapshot cada SEND_MS con la edad que
## diga `age_of` (recibe el numero de snapshot dentro de esta llamada).
func _run(duration_ms: int, age_of: Callable) -> void:
	var end: int = _clock + duration_ms
	var index: int = 0
	_next_send = maxi(_next_send, _clock)
	while _clock < end:
		_clock += FRAME_MS
		# Antes de entregar los snapshots: un salto al llegar uno tambien cuenta como subida.
		var before: float = _delay.get_delay_ms()
		while _next_send <= _clock:
			var age: int = age_of.call(index)
			_delay.add_sample(age, _next_send)
			_next_send += SEND_MS
			index += 1
		var after: float = _delay.advance(_clock)
		var rate: float = (after - before) * 1000.0 / FRAME_MS
		_fastest_rise = maxf(_fastest_rise, rate)
		_fastest_fall = maxf(_fastest_fall, -rate)
		_lowest = minf(_lowest, after)
		_highest = maxf(_highest, after)


func _reset_stats() -> void:
	_fastest_rise = 0.0
	_fastest_fall = 0.0
	_lowest = _delay.get_delay_ms()
	_highest = _delay.get_delay_ms()
