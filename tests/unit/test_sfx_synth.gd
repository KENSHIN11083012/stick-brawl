extends GutTest
## SfxSynth y SfxLibrary: cada sonido existe, dura lo que dice su receta, se oye, no satura y no
## hace clic; generarlos es determinista y rapido. Como suenan de verdad lo juzga una persona.

const MIN_RMS: float = 0.03
const MIN_PEAK: float = 0.25
const EDGE_MS: float = 1.0
const EDGE_FRACTION: float = 0.05
const MAX_RENDER_ALL_MS: float = 500.0
## Sonidos sin ruido: la semilla no los cambia.
const PURE_TONES: Array[StringName] = [
	SfxLibrary.JUMP,
	SfxLibrary.AIR_JUMP,
	SfxLibrary.RESPAWN,
	SfxLibrary.UI_MOVE,
	SfxLibrary.UI_ACCEPT,
	SfxLibrary.UI_BACK,
	SfxLibrary.COUNTDOWN_BEEP,
	SfxLibrary.GO,
	SfxLibrary.ROUND_END,
]


func test_library_has_the_fourteen_sounds() -> void:
	assert_eq(SfxLibrary.NAMES.size(), 16)
	var expected: PackedStringArray = [
		"jump",
		"air_jump",
		"land",
		"punch_whoosh",
		"hit_light",
		"hit_heavy",
		"ko",
		"respawn",
		"ui_move",
		"ui_accept",
		"ui_back",
		"countdown_beep",
		"go",
		"round_end",
	]
	for index: int in expected.size():
		assert_eq(String(SfxLibrary.NAMES[index]), expected[index])
		assert_true(SfxLibrary.has_sound(SfxLibrary.NAMES[index]))
		assert_not_null(SfxLibrary.get_recipe(SfxLibrary.NAMES[index]), expected[index])
	assert_false(SfxLibrary.has_sound(&"no_existe"))
	assert_null(SfxLibrary.get_recipe(&"no_existe"))
	assert_null(SfxLibrary.render(&"no_existe"), "un nombre desconocido no da sonido ni error")


func test_every_sound_has_the_expected_format_and_length() -> void:
	var streams: Dictionary[StringName, AudioStreamWAV] = SfxLibrary.render_all()
	assert_eq(streams.size(), SfxLibrary.NAMES.size())
	for sound: StringName in SfxLibrary.NAMES:
		var stream: AudioStreamWAV = streams[sound]
		assert_not_null(stream, "%s existe" % sound)
		assert_eq(stream.mix_rate, SfxSynth.SAMPLE_RATE, "%s: frecuencia de muestreo" % sound)
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, "%s: 16 bits" % sound)
		assert_false(stream.stereo, "%s: mono" % sound)
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED, "%s: sin bucle" % sound)
		var recipe_ms: float = SfxLibrary.get_recipe(sound).get_duration_ms()
		var samples: int = SfxSynth.get_samples(stream).size()
		assert_eq(samples, SfxSynth.ms_to_samples(recipe_ms), "%s: muestras de su receta" % sound)
		var length_ms: float = stream.get_length() * 1000.0
		assert_almost_eq(length_ms, recipe_ms, 0.1, "%s: duracion" % sound)
		assert_between(
			length_ms,
			SfxLibrary.MIN_DURATION_MS,
			SfxLibrary.MAX_DURATION_MS,
			"%s dura entre 30 y 600 ms" % sound,
		)


func test_every_sound_is_audible_does_not_clip_and_does_not_click() -> void:
	var edge: int = SfxSynth.ms_to_samples(EDGE_MS)
	assert_eq(edge, 22, "1 ms son 22 muestras")
	for sound: StringName in SfxLibrary.NAMES:
		var samples: PackedFloat32Array = SfxSynth.get_samples(SfxLibrary.render(sound))
		var peak: float = SfxSynth.get_peak(samples)
		var rms: float = SfxSynth.get_rms(samples)
		var head: float = SfxSynth.get_peak(samples, 0, edge)
		var tail: float = SfxSynth.get_peak(samples, samples.size() - edge)
		gut.p(
			"%s: %d ms, pico %.3f, rms %.3f, primer ms %.2f %%, ultimo ms %.2f %% del pico"
			% [
				sound,
				roundi(float(samples.size()) * 1000.0 / float(SfxSynth.SAMPLE_RATE)),
				peak,
				rms,
				100.0 * head / peak,
				100.0 * tail / peak,
			],
		)
		assert_gt(rms, MIN_RMS, "%s no esta en silencio (rms)" % sound)
		assert_gt(peak, MIN_PEAK, "%s se oye (pico)" % sound)
		assert_lte(peak, SfxSynth.MAX_PEAK, "%s no satura: pico <= 0.9" % sound)
		assert_almost_eq(
			peak,
			SfxLibrary.get_recipe(sound).peak,
			0.001,
			"%s: el pico es el de su receta" % sound,
		)
		assert_lt(head, EDGE_FRACTION * peak, "%s empieza cerca de cero" % sound)
		assert_lt(tail, EDGE_FRACTION * peak, "%s termina cerca de cero" % sound)


func test_rendering_the_whole_library_is_fast() -> void:
	# Corre al arrancar el juego. Se queda con la mejor de 3 pasadas: mide el codigo, no lo
	# ocupada que este la maquina en ese instante.
	var best_ms: float = INF
	for attempt: int in 3:
		var started: int = Time.get_ticks_usec()
		var streams: Dictionary[StringName, AudioStreamWAV] = SfxLibrary.render_all()
		best_ms = minf(best_ms, float(Time.get_ticks_usec() - started) / 1000.0)
		assert_eq(streams.size(), 16)
	gut.p("render_all: %.1f ms (mejor de 3)" % best_ms)
	assert_lt(best_ms, MAX_RENDER_ALL_MS, "generar los 16 sonidos tarda menos de 500 ms")


func test_same_recipe_and_seed_give_identical_samples() -> void:
	for sound: StringName in SfxLibrary.NAMES:
		var first: AudioStreamWAV = SfxLibrary.render(sound, 5)
		var second: AudioStreamWAV = SfxLibrary.render(sound, 5)
		assert_true(first.data == second.data, "%s: misma semilla, mismas muestras" % sound)


func test_different_seeds_differ_only_where_there_is_noise() -> void:
	for sound: StringName in SfxLibrary.NAMES:
		var first: AudioStreamWAV = SfxLibrary.render(sound, 1)
		var second: AudioStreamWAV = SfxLibrary.render(sound, 2)
		var uses_noise: bool = _uses_noise(SfxLibrary.get_recipe(sound))
		assert_eq(uses_noise, not PURE_TONES.has(sound), "%s: lista de tonos puros al dia" % sound)
		if uses_noise:
			assert_false(
				first.data == second.data,
				"%s lleva ruido: otra semilla, otro sonido" % sound,
			)
		else:
			assert_true(first.data == second.data, "%s no lleva ruido: la semilla da igual" % sound)


func test_noise_sounds_of_the_library_do_not_share_their_noise() -> void:
	assert_ne(
		SfxLibrary.get_sound_seed(SfxLibrary.HIT_LIGHT),
		SfxLibrary.get_sound_seed(SfxLibrary.HIT_HEAVY),
	)
	assert_ne(
		SfxLibrary.get_sound_seed(SfxLibrary.LAND, 1),
		SfxLibrary.get_sound_seed(SfxLibrary.LAND, 2),
	)


func test_sine_layer_has_its_frequency() -> void:
	var recipe: SfxSynth.Recipe = SfxSynth.Recipe.new()
	recipe.peak = 0.5
	var layer: SfxSynth.Layer = recipe.add(SfxSynth.Wave.SINE, 0.0, 500.0, 441.0, 441.0, 1.0, 0.0)
	layer.attack_ms = 0.0
	layer.release_ms = 0.0
	var samples: PackedFloat32Array = SfxSynth.render_samples(recipe)
	assert_eq(samples.size(), 11025, "500 ms a 22050 Hz")
	var crossings: int = 0
	for index: int in range(1, samples.size()):
		if samples[index - 1] < 0.0 and samples[index] >= 0.0:
			crossings += 1
	# 441 Hz durante 0.5 s son 220.5 ciclos.
	assert_between(crossings, 219, 222, "cruces por cero hacia arriba")
	assert_almost_eq(SfxSynth.get_peak(samples), 0.5, 0.0001, "normalizado a su pico")
	assert_almost_eq(SfxSynth.get_rms(samples), 0.5 / sqrt(2.0), 0.01, "rms de un seno")


func test_sweep_goes_from_one_frequency_to_the_other() -> void:
	var recipe: SfxSynth.Recipe = SfxSynth.Recipe.new()
	recipe.add(SfxSynth.Wave.SINE, 0.0, 400.0, 200.0, 1600.0, 1.0, 0.0)
	var samples: PackedFloat32Array = SfxSynth.render_samples(recipe)
	@warning_ignore("integer_division")
	var half: int = samples.size() / 2
	var first_half: int = _count_rising_crossings(samples, 0, half)
	var second_half: int = _count_rising_crossings(samples, half, samples.size())
	assert_gt(second_half, first_half * 2, "la segunda mitad es mucho mas aguda")


func test_layers_are_mixed_with_their_delay() -> void:
	var recipe: SfxSynth.Recipe = SfxSynth.Recipe.new()
	recipe.add(SfxSynth.Wave.SQUARE, 100.0, 50.0, 500.0, 500.0, 1.0, 0.0)
	assert_almost_eq(recipe.get_duration_ms(), 150.0, 0.001)
	var samples: PackedFloat32Array = SfxSynth.render_samples(recipe)
	assert_eq(samples.size(), SfxSynth.ms_to_samples(150.0))
	var delay: int = SfxSynth.ms_to_samples(100.0)
	assert_eq(SfxSynth.get_peak(samples, 0, delay), 0.0, "antes del retraso, silencio")
	assert_gt(SfxSynth.get_peak(samples, delay), 0.5, "despues, la capa")


func test_peak_is_capped_and_empty_recipes_are_harmless() -> void:
	var loud: SfxSynth.Recipe = SfxSynth.Recipe.new()
	loud.peak = 5.0
	loud.add(SfxSynth.Wave.SAW, 0.0, 60.0, 300.0, 300.0, 40.0, 0.0)
	assert_almost_eq(
		SfxSynth.get_peak(SfxSynth.render_samples(loud)),
		SfxSynth.MAX_PEAK,
		0.0001,
		"el pico nunca pasa de 0.9",
	)
	var empty: SfxSynth.Recipe = SfxSynth.Recipe.new()
	assert_eq(SfxSynth.render_samples(empty).size(), 0)
	var stream: AudioStreamWAV = SfxSynth.render(empty)
	assert_not_null(stream)
	assert_eq(stream.data.size(), 0)
	var silent: SfxSynth.Recipe = SfxSynth.Recipe.new()
	silent.add(SfxSynth.Wave.SINE, 0.0, 40.0, 300.0, 300.0, 0.0)
	assert_eq(SfxSynth.get_peak(SfxSynth.render_samples(silent)), 0.0, "ganancia 0: silencio")
	assert_eq(SfxSynth.get_rms(PackedFloat32Array()), 0.0)


func test_stream_round_trip_keeps_the_samples() -> void:
	var samples: PackedFloat32Array = PackedFloat32Array([0.0, 0.5, -0.5, 0.9, -0.9, 2.0, -2.0])
	var stream: AudioStreamWAV = SfxSynth.to_stream(samples)
	assert_eq(stream.data.size(), 14)
	var back: PackedFloat32Array = SfxSynth.get_samples(stream)
	for index: int in 5:
		assert_almost_eq(back[index], samples[index], 0.0001)
	assert_almost_eq(back[5], 1.0, 0.0001, "lo que pasa de 1 se recorta")
	assert_almost_eq(back[6], -1.0, 0.0001)
	assert_eq(SfxSynth.get_samples(null).size(), 0)


func _uses_noise(recipe: SfxSynth.Recipe) -> bool:
	for layer: SfxSynth.Layer in recipe.layers:
		if layer.wave == SfxSynth.Wave.NOISE and layer.gain != 0.0:
			return true
	return false


func _count_rising_crossings(samples: PackedFloat32Array, from: int, to: int) -> int:
	var count: int = 0
	for index: int in range(maxi(from, 1), to):
		if samples[index - 1] < 0.0 and samples[index] >= 0.0:
			count += 1
	return count
