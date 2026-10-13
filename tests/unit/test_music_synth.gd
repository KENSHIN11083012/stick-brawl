extends GutTest
## MusicSynth: los dos bucles existen, duran un numero exacto de pulsos, no saturan, dan la vuelta
## sin clic y se generan siempre igual. Como suenan lo juzga una persona.

## Tope del pico: la musica es fondo y los efectos van a 0.3-0.9.
const MAX_PEAK: float = 0.5
const MIN_RMS: float = 0.04
const MAX_RMS: float = 0.2
## El salto de la union no puede pasar de estas veces lo que cambia una muestra a otra en el resto.
const JOIN_STEP_FACTOR: float = 3.0
const JOIN_STEP_MAX: float = 0.01
## Aviso: si generar las dos pistas tarda mas de esto, algo va mal (el juego lo hace en un hilo).
const MAX_RENDER_MS: float = 8000.0

var _samples: Dictionary[StringName, PackedFloat32Array] = { }


func before_all() -> void:
	for track: StringName in MusicSynth.NAMES:
		_samples[track] = MusicSynth.render_samples(track)


func test_there_are_two_tracks_with_exact_lengths() -> void:
	assert_eq(MusicSynth.NAMES.size(), 2)
	assert_eq(MusicSynth.get_loop_samples(MusicSynth.LOBBY), 176400, "16 pulsos a 60 bpm")
	assert_eq(MusicSynth.get_loop_samples(MusicSynth.PLAY), 235200, "32 pulsos a 90 bpm")
	assert_almost_eq(MusicSynth.get_loop_seconds(MusicSynth.LOBBY), 16.0, 0.0001)
	assert_almost_eq(MusicSynth.get_loop_seconds(MusicSynth.PLAY), 21.3333, 0.001)
	assert_eq(MusicSynth.get_loop_samples(&"no_existe"), 0)
	for track: StringName in MusicSynth.NAMES:
		assert_true(MusicSynth.has_track(track))
		assert_eq(
			_samples[track].size(),
			MusicSynth.get_loop_samples(track),
			"%s: longitud" % track,
		)


func test_a_beat_is_a_whole_number_of_samples() -> void:
	assert_eq(
		MusicSynth.samples_per_beat(MusicSynth.LOBBY_BPM) * MusicSynth.LOBBY_BPM,
		60 * MusicSynth.SAMPLE_RATE,
	)
	assert_eq(
		MusicSynth.samples_per_beat(MusicSynth.PLAY_BPM) * MusicSynth.PLAY_BPM,
		60 * MusicSynth.SAMPLE_RATE,
	)


func test_unknown_track_gives_nothing() -> void:
	assert_true(MusicSynth.render_samples(&"no_existe").is_empty())
	assert_null(MusicSynth.render(&"no_existe"))
	assert_false(MusicSynth.has_track(&"no_existe"))


func test_streams_are_mono_16_bit_loops_over_their_whole_length() -> void:
	for track: StringName in MusicSynth.NAMES:
		var stream: AudioStreamWAV = MusicSynth.render(track)
		assert_not_null(stream, "%s existe" % track)
		assert_eq(stream.mix_rate, MusicSynth.SAMPLE_RATE, "%s: frecuencia" % track)
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, "%s: 16 bits" % track)
		assert_false(stream.stereo, "%s: mono" % track)
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s: en bucle" % track)
		assert_eq(stream.loop_begin, 0)
		assert_eq(
			stream.loop_end,
			MusicSynth.get_loop_samples(track),
			"%s: el bucle es todo" % track,
		)
		assert_almost_eq(stream.get_length(), MusicSynth.get_loop_seconds(track), 0.001)


func test_peak_is_low_and_never_saturates() -> void:
	for track: StringName in MusicSynth.NAMES:
		var peak: float = SfxSynth.get_peak(_samples[track])
		assert_lt(peak, 1.0, "%s: no satura" % track)
		assert_lte(peak, MAX_PEAK, "%s: pico bajo (%.3f)" % [track, peak])
		assert_gt(peak, 0.1, "%s: no es un susurro (%.3f)" % [track, peak])
		var stream_peak: float = SfxSynth.get_peak(SfxSynth.get_samples(MusicSynth.render(track)))
		assert_lt(stream_peak, 1.0, "%s: el pico en 16 bits tampoco satura" % track)


func test_the_music_is_audible_but_quiet() -> void:
	for track: StringName in MusicSynth.NAMES:
		var rms: float = SfxSynth.get_rms(_samples[track])
		assert_gt(rms, MIN_RMS, "%s: se oye (rms %.3f)" % [track, rms])
		assert_lt(rms, MAX_RMS, "%s: es fondo (rms %.3f)" % [track, rms])


func test_the_join_of_the_loop_has_no_click() -> void:
	for track: StringName in MusicSynth.NAMES:
		var samples: PackedFloat32Array = _samples[track]
		var typical: float = MusicSynth.get_step_rms(samples)
		var join: float = MusicSynth.get_join_step(samples)
		assert_lt(
			join,
			typical * JOIN_STEP_FACTOR,
			"%s: salto %.5f frente a %.5f de media" % [track, join, typical],
		)
		assert_lt(join, JOIN_STEP_MAX, "%s: salto absoluto %.5f" % [track, join])
		# La cola de la ultima nota suena bajo la primera: no se acaba a cero ni empieza de cero.
		var edge: int = MusicSynth.SAMPLE_RATE / 10
		assert_gt(
			SfxSynth.get_rms(samples.slice(0, edge)),
			MIN_RMS * 0.5,
			"%s: el principio suena" % track,
		)
		assert_gt(
			SfxSynth.get_rms(samples.slice(samples.size() - edge)),
			MIN_RMS * 0.5,
			"%s: el final suena" % track,
		)


func test_the_join_is_as_smooth_as_the_rest_of_the_track() -> void:
	for track: StringName in MusicSynth.NAMES:
		var samples: PackedFloat32Array = _samples[track]
		var inside: float = MusicSynth.get_max_curvature(samples)
		var join: float = MusicSynth.get_join_curvature(samples)
		assert_lte(
			join,
			inside,
			"%s: curvatura en la union %.5f, maxima del resto %.5f" % [track, join, inside],
		)


func test_the_join_check_does_catch_a_cut_loop() -> void:
	# Para que la prueba de arriba valga algo: la misma pista cortada a medias si da clic.
	for track: StringName in MusicSynth.NAMES:
		var cut: PackedFloat32Array = _samples[track].slice(0, MusicSynth.SAMPLE_RATE * 5 + 1234)
		assert_gt(
			MusicSynth.get_join_curvature(cut),
			MusicSynth.get_max_curvature(cut),
			"%s: un corte debe verse como clic" % track,
		)


func test_generation_is_deterministic() -> void:
	for track: StringName in MusicSynth.NAMES:
		var first: PackedByteArray = MusicSynth.render_pcm(track)
		var second: PackedByteArray = MusicSynth.render_pcm(track)
		assert_eq(first.size(), MusicSynth.get_loop_samples(track) * 2)
		assert_true(first == second, "%s: dos generaciones, los mismos bytes" % track)
		assert_eq(first.hex_encode().sha256_text(), second.hex_encode().sha256_text())
		assert_eq(first, MusicSynth.to_pcm(_samples[track]), "%s: igual que la de antes" % track)


func test_the_two_tracks_are_different() -> void:
	var lobby: PackedByteArray = MusicSynth.render_pcm(MusicSynth.LOBBY)
	var play: PackedByteArray = MusicSynth.render_pcm(MusicSynth.PLAY)
	assert_ne(lobby.size(), play.size())
	assert_false(lobby.slice(0, 2000) == play.slice(0, 2000))


func test_midi_notes_are_tuned() -> void:
	assert_almost_eq(MusicSynth.midi_to_hz(69.0), 440.0, 0.0001)
	assert_almost_eq(MusicSynth.midi_to_hz(57.0), 220.0, 0.0001)
	assert_almost_eq(MusicSynth.midi_to_hz(81.0), 880.0, 0.001)


func test_measurements_are_reported() -> void:
	for track: StringName in MusicSynth.NAMES:
		var samples: PackedFloat32Array = _samples[track]
		gut.p(
			"MUSICA %s: %.2f s, pico %.3f, rms %.3f, union %.5f (paso medio %.5f), curvatura union %.5f de max %.5f"
			% [
				track,
				MusicSynth.get_loop_seconds(track),
				SfxSynth.get_peak(samples),
				SfxSynth.get_rms(samples),
				MusicSynth.get_join_step(samples),
				MusicSynth.get_step_rms(samples),
				MusicSynth.get_join_curvature(samples),
				MusicSynth.get_max_curvature(samples),
			],
		)
	assert_eq(_samples.size(), MusicSynth.NAMES.size())


func test_tracks_can_be_saved_to_listen_to_them() -> void:
	# Para oirlas fuera del juego: .out/tests/music/<pista>.wav (no se versiona).
	var folder: String = ProjectSettings.globalize_path("res://").path_join(".out/tests/music")
	DirAccess.make_dir_recursive_absolute(folder)
	for track: StringName in MusicSynth.NAMES:
		var path: String = folder.path_join("%s.wav" % track)
		assert_eq(MusicSynth.render(track).save_to_wav(path), OK, path)
		assert_true(FileAccess.file_exists(path))


func test_generation_time_is_reported() -> void:
	var total_ms: float = 0.0
	for track: StringName in MusicSynth.NAMES:
		var started: int = Time.get_ticks_usec()
		MusicSynth.render_pcm(track)
		var elapsed: float = float(Time.get_ticks_usec() - started) / 1000.0
		total_ms += elapsed
		gut.p(
			"MUSICA generar %s: %.0f ms (%.1f s de audio)"
			% [track, elapsed, MusicSynth.get_loop_seconds(track)]
		)
	gut.p("MUSICA generar todo: %.0f ms" % total_ms)
	assert_lt(total_ms, MAX_RENDER_MS, "generar las dos pistas tardo %.0f ms" % total_ms)
