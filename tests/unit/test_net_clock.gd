extends GutTest

## Desfase real entre el reloj local del cliente simulado y la hora del host: host = local + 5000.
const TRUE_OFFSET_MS: int = 5000

var _clock: NetClock


func before_each() -> void:
	_clock = NetClock.new()


func test_reference_clock_counts_from_its_start() -> void:
	_clock.start_as_reference(1000)
	assert_eq(_clock.get_time_ms(1000), 0)
	assert_eq(_clock.get_time_ms(1750), 750)
	assert_true(_clock.is_synced(), "la referencia siempre esta sincronizada")
	assert_eq(_clock.get_rtt_ms(), 0)
	assert_false(_clock.should_ping(999999), "la referencia no envia pings")


func test_follower_converges_with_variable_latency() -> void:
	_clock.start_as_follower()
	assert_false(_clock.is_synced())
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var local_ms: int = 100
	for i: int in 12:
		# Ida y vuelta de 20 a 80 ms, repartida de forma desigual entre la ida y la vuelta.
		var up: int = rng.randi_range(10, 40)
		var down: int = rng.randi_range(10, 40)
		var sent: int = local_ms
		var host_ms: int = sent + up + TRUE_OFFSET_MS
		local_ms = sent + up + down
		_clock.on_pong(sent, host_ms, local_ms)
		local_ms += 100
	for i: int in 200:
		_clock.update()
	assert_true(_clock.is_synced())
	var error: int = absi(_clock.get_time_ms(local_ms) - (local_ms + TRUE_OFFSET_MS))
	# El error es como mucho la mitad de la asimetria de la mejor muestra (15 ms en el peor caso).
	assert_lte(error, 15, "error de %d ms" % error)
	assert_between(_clock.get_rtt_ms(), 20, 80)


func test_symmetric_latency_gives_the_exact_time() -> void:
	_clock.start_as_follower()
	var local_ms: int = 0
	for i: int in 6:
		var sent: int = local_ms
		local_ms = sent + 40
		_clock.on_pong(sent, sent + 20 + TRUE_OFFSET_MS, local_ms)
		local_ms += 100
	assert_eq(_clock.get_time_ms(local_ms), local_ms + TRUE_OFFSET_MS)
	assert_eq(_clock.get_rtt_ms(), 40)


func test_uses_the_sample_with_the_lowest_round_trip() -> void:
	_clock.start_as_follower()
	# Muestra limpia: 10 ms de ida y 10 de vuelta.
	_clock.on_pong(0, 10 + TRUE_OFFSET_MS, 20)
	# Muestra con un atasco de 300 ms en la vuelta: su estimacion seria 150 ms erronea.
	_clock.on_pong(100, 110 + TRUE_OFFSET_MS, 420)
	for i: int in 400:
		_clock.update()
	assert_eq(_clock.get_time_ms(1000), 1000 + TRUE_OFFSET_MS, "se queda con la muestra limpia")
	assert_eq(_clock.get_rtt_ms(), 20)


func test_small_corrections_are_applied_gradually() -> void:
	_clock.start_as_follower()
	_clock.on_pong(0, 20 + TRUE_OFFSET_MS, 40)
	var before: int = _clock.get_time_ms(1000)
	# Una muestra mejor (ida y vuelta mas corta) que mueve la estimacion 10 ms.
	_clock.on_pong(100, 105 + TRUE_OFFSET_MS + 10, 110)
	assert_eq(_clock.get_time_ms(1000), before, "no salta en el acto")
	_clock.update()
	assert_eq(
		_clock.get_time_ms(1000),
		before + NetClock.MAX_SLEW_MS_PER_UPDATE,
		"avanza poco a poco",
	)
	for i: int in 50:
		_clock.update()
	assert_eq(_clock.get_time_ms(1000), before + 10, "y acaba llegando")


func test_large_corrections_jump() -> void:
	_clock.start_as_follower()
	_clock.on_pong(0, 20 + TRUE_OFFSET_MS, 40)
	_clock.on_pong(100, 105 + TRUE_OFFSET_MS + 2000, 110)
	assert_eq(_clock.get_time_ms(1000), 1000 + TRUE_OFFSET_MS + 2000)


func test_ping_schedule_is_a_burst_then_steady() -> void:
	_clock.start_as_follower()
	var sent_at: Array[int] = []
	for local_ms: int in range(0, 3000, 10):
		if _clock.should_ping(local_ms):
			sent_at.append(local_ms)
	assert_gte(sent_at.size(), NetClock.BURST_PINGS + 3)
	for index: int in range(1, NetClock.BURST_PINGS):
		assert_eq(sent_at[index] - sent_at[index - 1], NetClock.BURST_INTERVAL_MS, "rafaga inicial")
	var last: int = sent_at.size() - 1
	assert_eq(sent_at[last] - sent_at[last - 1], NetClock.STEADY_INTERVAL_MS, "ritmo estable")


func test_negative_round_trip_is_ignored() -> void:
	_clock.start_as_follower()
	_clock.on_pong(500, TRUE_OFFSET_MS, 100)
	assert_eq(_clock.get_sample_count(), 0)
