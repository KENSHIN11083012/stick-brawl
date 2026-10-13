extends GutTest
## Camara lenta del KO final (5d): la curva y sus numeros (data/slow_motion.tres), la regla de cuando
## toca, y GameFeel con MatchState (partida local: este proceso hace de host). La prueba de que un
## partido entero la dispara una sola vez y de que los dos procesos de una red la ven igual es el
## escenario final_slowmo.

var _data: SlowMotionData
var _was_enabled: bool = true
var _started: int = 0
var _finished: int = 0


func before_each() -> void:
	_data = load("res://data/slow_motion.tres") as SlowMotionData
	_was_enabled = GameFeel.slowmo_enabled
	GameFeel.slowmo_enabled = true
	GameFeel.activations = 0
	GameFeel.completions = 0
	GameFeel.lowest_scale = 1.0
	_started = 0
	_finished = 0
	GameFeel.slow_motion_started.connect(_on_started)
	GameFeel.slow_motion_finished.connect(_on_finished)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)


func after_each() -> void:
	GameFeel.slow_motion_started.disconnect(_on_started)
	GameFeel.slow_motion_finished.disconnect(_on_finished)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	GameFeel.slowmo_enabled = _was_enabled
	Engine.time_scale = 1.0

# --- La curva y sus numeros ---


func test_data_file_is_valid_and_short() -> void:
	assert_not_null(_data)
	assert_eq(_data.get_problems().size(), 0, "los numeros de data/slow_motion.tres")
	assert_lte(_data.get_duration(), 1.5, "discreta y corta")
	assert_gte(_data.min_scale, 0.2, "no tan lenta que parezca un fallo")
	assert_lte(_data.min_scale, 0.5, "y se nota")


func test_curve_goes_down_holds_and_comes_back() -> void:
	var total: float = _data.get_duration()
	assert_eq(_data.get_scale_at(-1.0), 1.0, "antes de empezar")
	assert_eq(_data.get_scale_at(0.0), 1.0)
	assert_eq(_data.get_scale_at(total), 1.0, "al terminar vuelve a 1.0 exacto")
	assert_eq(_data.get_scale_at(total + 5.0), 1.0)
	var hold_at: float = _data.ramp_in_seconds + _data.hold_seconds * 0.5
	assert_almost_eq(_data.get_scale_at(hold_at), _data.min_scale, 0.0001, "en lo mas lento")
	var previous: float = 1.0
	var steps: int = 40
	for index: int in steps + 1:
		var elapsed: float = _data.ramp_in_seconds * float(index) / float(steps)
		var value: float = _data.get_scale_at(elapsed)
		assert_lte(value, previous + 0.0001, "baja sin subir")
		previous = value
	for index: int in steps + 1:
		var elapsed: float = _data.ramp_in_seconds + _data.hold_seconds
		elapsed += _data.ramp_out_seconds * float(index) / float(steps)
		var value: float = _data.get_scale_at(elapsed)
		assert_gte(value, previous - 0.0001, "sube sin bajar")
		previous = value


func test_curve_never_reaches_zero() -> void:
	var extreme: SlowMotionData = SlowMotionData.new()
	extreme.min_scale = 0.0
	for index: int in 100:
		assert_gte(extreme.get_scale_at(extreme.get_duration() * float(index) / 100.0), 0.05)


func test_curve_without_ramps_is_a_step() -> void:
	var step: SlowMotionData = SlowMotionData.new()
	step.min_scale = 0.4
	step.ramp_in_seconds = 0.0
	step.hold_seconds = 1.0
	step.ramp_out_seconds = 0.0
	assert_eq(step.get_scale_at(0.5), 0.4)
	assert_eq(step.get_scale_at(1.0), 1.0)


func test_bad_numbers_are_reported() -> void:
	var bad: SlowMotionData = SlowMotionData.new()
	bad.hold_seconds = 10.0
	assert_gt(bad.get_problems().size(), 0, "dura demasiado")
	bad = SlowMotionData.new()
	bad.min_scale = 0.0
	assert_gt(bad.get_problems().size(), 0, "escala 0")

# --- Cuando toca ---


func test_only_the_ko_that_decides_the_match_counts() -> void:
	assert_false(SlowMotionData.decides_match(2, 2), "nadie ha perdido")
	assert_true(SlowMotionData.decides_match(2, 1), "queda uno")
	assert_true(SlowMotionData.decides_match(2, 0), "no queda nadie")
	assert_false(SlowMotionData.decides_match(3, 2), "con 3, el primero eliminado no decide")
	assert_true(SlowMotionData.decides_match(3, 1))
	assert_true(SlowMotionData.decides_match(4, 1))
	assert_false(SlowMotionData.decides_match(1, 0), "practica en solitario")
	assert_eq(SlowMotionData.count_players(0b0000), 0)
	assert_eq(SlowMotionData.count_players(0b1011), 3)

# --- GameFeel ---


func test_normal_ko_does_nothing() -> void:
	_start_round(0b0011, [3, 3, 0, 0])
	MatchState.host_announce_ko(_make_ko(1, 2))
	assert_eq(GameFeel.activations, 0)
	assert_false(GameFeel.is_active())
	assert_eq(Engine.time_scale, 1.0)


func test_final_ko_starts_once_and_everything_comes_back() -> void:
	_start_round(0b0011, [3, 1, 0, 0])
	MatchState.host_announce_ko(_make_ko(1, 0))
	assert_eq(GameFeel.activations, 1)
	assert_true(GameFeel.is_active())
	assert_eq(_started, 1)
	# Un KO repetido o posterior en la misma ronda no la repite.
	MatchState.host_announce_ko(_make_ko(1, 0))
	assert_eq(GameFeel.activations, 1)
	# Termina sola: se le da el tiempo que dura, en pasos como los de un juego.
	var time: float = 0.0
	while GameFeel.is_active() and time < 5.0:
		GameFeel._process(1.0 / 120.0 * Engine.time_scale)
		assert_gte(Engine.time_scale, 0.05)
		time += 1.0 / 120.0
	assert_false(GameFeel.is_active())
	assert_eq(Engine.time_scale, 1.0)
	assert_eq(_finished, 1)
	assert_almost_eq(GameFeel.last_real_seconds, _data.get_duration(), 0.02)
	assert_almost_eq(GameFeel.lowest_scale, _data.min_scale, 0.0001)


func test_going_back_to_lobby_stops_it_at_once() -> void:
	_start_round(0b0011, [3, 1, 0, 0])
	MatchState.host_announce_ko(_make_ko(1, 0))
	GameFeel._process(0.01)
	assert_lt(Engine.time_scale, 1.0)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_false(GameFeel.is_active())
	assert_eq(Engine.time_scale, 1.0)
	assert_eq(_finished, 1)


func test_new_round_gets_its_own_slow_motion() -> void:
	_start_round(0b0011, [3, 1, 0, 0])
	MatchState.host_announce_ko(_make_ko(1, 0))
	MatchState.host_announce(MatchState.Phase.LOADING, 2, 0)
	assert_eq(Engine.time_scale, 1.0)
	_start_round(0b0011, [3, 1, 0, 0])
	MatchState.host_announce_ko(_make_ko(1, 0))
	assert_eq(GameFeel.activations, 2)


func test_disabled_or_outside_playing_it_never_starts() -> void:
	GameFeel.slowmo_enabled = false
	_start_round(0b0011, [3, 1, 0, 0])
	MatchState.host_announce_ko(_make_ko(1, 0))
	assert_eq(GameFeel.activations, 0, "apagada")
	GameFeel.slowmo_enabled = true
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0)
	MatchState.host_announce_ko(_make_ko(0, 0))
	assert_eq(GameFeel.activations, 0, "fuera de PLAYING")


func test_three_players_only_the_last_ko_counts() -> void:
	_start_round(0b0111, [1, 1, 1, 0])
	MatchState.host_announce_ko(_make_ko(2, 0))
	assert_eq(GameFeel.activations, 0, "el primero de tres")
	MatchState.host_announce_ko(_make_ko(1, 0))
	assert_eq(GameFeel.activations, 1, "el segundo deja a uno")

# --- Utilidades ---


func _start_round(mask: int, stocks: Array[int]) -> void:
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0)
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.in_match_mask = mask
	state.stocks_per_player = 3
	state.stocks = PackedInt32Array(stocks)
	MatchState.host_announce_stocks(state)


func _make_ko(victim_id: int, stocks_left: int) -> Protocol.KoEvent:
	var ko: Protocol.KoEvent = Protocol.KoEvent.new()
	ko.valid = true
	ko.victim_id = victim_id
	ko.victim_life = 0
	ko.stocks_left = stocks_left
	ko.attacker_id = -1
	ko.cause = Protocol.KoCause.REPORTED
	return ko


func _on_started() -> void:
	_started += 1


func _on_finished() -> void:
	_finished += 1
