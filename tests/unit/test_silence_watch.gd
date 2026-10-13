extends GutTest
## Un peer que muere de golpe no se despide: se le da por caido cuando lleva TIMEOUT_MS sin enviar
## nada. Mientras envie algo, aunque sea poco, sigue dentro. Y si quien se queda parado es este
## proceso, eso no cuenta como silencio del otro.

const PEER: int = 77
const OTHER: int = 88
const FRAME_MS: int = 8

var _watch: SilenceWatch = null


func before_each() -> void:
	_watch = SilenceWatch.new()


func test_nobody_is_watched_at_start() -> void:
	assert_false(_watch.is_tracking(PEER))
	assert_eq(_watch.get_silence_ms(PEER), -1)
	assert_eq(_watch.advance(FRAME_MS).size(), 0)


func test_a_peer_that_keeps_talking_never_times_out() -> void:
	_watch.track(PEER)
	var dropped: int = 0
	# Un ping cada medio segundo (60 frames) durante 40 s.
	for frame: int in 5000:
		if frame % 60 == 0:
			_watch.heard(PEER)
		dropped += _watch.advance(FRAME_MS).size()
	assert_eq(dropped, 0)
	assert_true(_watch.is_tracking(PEER))


func test_a_silent_peer_times_out_at_the_limit() -> void:
	_watch.track(PEER)
	var frames: int = 0
	var silent: PackedInt32Array = PackedInt32Array()
	while silent.is_empty() and frames < 10000:
		silent = _watch.advance(FRAME_MS)
		frames += 1
	assert_eq(Array(silent), [PEER])
	var elapsed: int = frames * FRAME_MS
	assert_gte(elapsed, SilenceWatch.TIMEOUT_MS, "no antes del plazo")
	assert_lt(elapsed, SilenceWatch.TIMEOUT_MS + FRAME_MS, "ni un frame despues")


func test_the_limit_leaves_margin_for_the_six_second_gate() -> void:
	assert_lte(SilenceWatch.TIMEOUT_MS, 4800, "20 % de margen sobre los 6 s del plan")
	assert_gte(SilenceWatch.TIMEOUT_MS, 2000, "varios pings perdidos seguidos no son una caida")


func test_a_timeout_is_reported_once() -> void:
	_watch.track(PEER)
	var reports: int = 0
	for _frame: int in 2000:
		reports += _watch.advance(FRAME_MS).size()
	assert_eq(reports, 1)
	assert_false(_watch.is_tracking(PEER), "deja de vigilarlo")


func test_hearing_resets_the_count() -> void:
	_watch.track(PEER)
	for _frame: int in 400:
		_watch.advance(FRAME_MS)
	assert_eq(_watch.get_silence_ms(PEER), 3200)
	_watch.heard(PEER)
	assert_eq(_watch.get_silence_ms(PEER), 0)
	var dropped: int = 0
	for _frame: int in 400:
		dropped += _watch.advance(FRAME_MS).size()
	assert_eq(dropped, 0, "3.2 s mas despues de oirle: sigue dentro")


func test_each_peer_has_its_own_count() -> void:
	_watch.track(PEER)
	_watch.track(OTHER)
	var silent: Array = []
	for _frame: int in 600:
		_watch.heard(OTHER)
		silent.append_array(Array(_watch.advance(FRAME_MS)))
	assert_eq(silent, [PEER])
	assert_true(_watch.is_tracking(OTHER))


func test_own_stall_does_not_count_as_their_silence() -> void:
	_watch.track(PEER)
	# Este proceso se queda parado 30 s (un solo frame larguisimo): el otro no ha dejado de hablar.
	assert_eq(_watch.advance(30000).size(), 0)
	assert_eq(_watch.get_silence_ms(PEER), SilenceWatch.MAX_STEP_MS)


func test_negative_time_is_ignored() -> void:
	_watch.track(PEER)
	_watch.advance(-500)
	assert_eq(_watch.get_silence_ms(PEER), 0)


func test_hearing_an_unknown_peer_does_not_start_watching_it() -> void:
	_watch.heard(PEER)
	assert_false(_watch.is_tracking(PEER))


func test_forget_and_clear_stop_watching() -> void:
	_watch.track(PEER)
	_watch.track(OTHER)
	_watch.forget(PEER)
	assert_false(_watch.is_tracking(PEER))
	_watch.clear()
	assert_false(_watch.is_tracking(OTHER))
	var dropped: int = 0
	for _frame: int in 1000:
		dropped += _watch.advance(FRAME_MS).size()
	assert_eq(dropped, 0)


func test_warning_comes_before_the_drop_and_is_not_one() -> void:
	assert_eq(SilenceWatch.WARN_MS, 2000, "el aviso es a los 2 s")
	assert_lt(SilenceWatch.WARN_MS, SilenceWatch.TIMEOUT_MS)
	assert_gte(SilenceWatch.WARN_MS, 1000, "un par de pings perdidos no es un aviso")
	assert_false(SilenceWatch.is_warning(-1), "un peer que no se vigila no avisa")
	assert_false(SilenceWatch.is_warning(0))
	assert_false(SilenceWatch.is_warning(SilenceWatch.WARN_MS - 1))
	assert_true(SilenceWatch.is_warning(SilenceWatch.WARN_MS))
	assert_true(SilenceWatch.is_warning(SilenceWatch.TIMEOUT_MS))


func test_silence_crosses_the_warning_then_the_drop_and_resets_when_heard() -> void:
	_watch.track(PEER)
	var step: int = SilenceWatch.MAX_STEP_MS
	@warning_ignore("integer_division")
	var warn_steps: int = SilenceWatch.WARN_MS / step
	@warning_ignore("integer_division")
	var drop_steps: int = SilenceWatch.TIMEOUT_MS / step
	for frame: int in warn_steps - 1:
		_watch.advance(step)
	assert_false(SilenceWatch.is_warning(_watch.get_silence_ms(PEER)), "a falta de un paso")
	_watch.advance(step)
	assert_true(SilenceWatch.is_warning(_watch.get_silence_ms(PEER)), "en el plazo")
	assert_true(_watch.is_tracking(PEER), "avisar no es dar por caido")
	# Si vuelve a hablar, el aviso se va en el acto.
	_watch.heard(PEER)
	assert_false(SilenceWatch.is_warning(_watch.get_silence_ms(PEER)))
	# Y si no, a los 4 s se le da por caido y deja de vigilarse (y de avisar).
	var dropped: PackedInt32Array = PackedInt32Array()
	for frame: int in drop_steps:
		dropped.append_array(_watch.advance(step))
	assert_eq(dropped, PackedInt32Array([PEER]))
	assert_false(SilenceWatch.is_warning(_watch.get_silence_ms(PEER)), "caido: -1, ya no avisa")
