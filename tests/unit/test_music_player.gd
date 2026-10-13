extends GutTest
## MusicPlayer: suena por el bus Music, el volumen de Opciones manda sobre ese bus, la fase de la
## partida elige la pista y los cambios son fundidos. Sin salida de audio (--headless) se comprueba
## lo que se pide, no lo que se oye.

const STEP: float = 1.0 / 60.0

var _music: MusicPlayer = null


func before_each() -> void:
	Settings.use_memory()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	Settings.use_memory()


func _make(deferred: bool = false) -> MusicPlayer:
	_music = MusicPlayer.create(deferred)
	add_child_autofree(_music)
	return _music


## Avanza el fundido `seconds` segundos.
func _run(seconds: float) -> void:
	for tick: int in ceili(seconds / STEP):
		_music.step_fade(STEP)


func test_phase_picks_the_track() -> void:
	assert_eq(MusicPlayer.track_for_phase(MatchState.Phase.LOBBY), MusicSynth.LOBBY)
	assert_eq(MusicPlayer.track_for_phase(MatchState.Phase.MATCH_END), MusicSynth.LOBBY)
	assert_eq(MusicPlayer.track_for_phase(MatchState.Phase.PLAYING), MusicSynth.PLAY)
	assert_eq(MusicPlayer.track_for_phase(MatchState.Phase.LOADING), MusicPlayer.NO_TRACK)
	assert_eq(MusicPlayer.track_for_phase(MatchState.Phase.COUNTDOWN), MusicPlayer.NO_TRACK)
	assert_eq(MusicPlayer.track_for_phase(MatchState.Phase.ROUND_END), MusicPlayer.NO_TRACK)


func test_voice_is_on_the_music_bus_which_feeds_master() -> void:
	_make()
	assert_eq(_music.get_bus_name(), Settings.BUS_MUSIC)
	assert_eq(_music.get_voice().bus, &"Music")
	var bus: int = AudioServer.get_bus_index(Settings.BUS_MUSIC)
	assert_gt(bus, -1, "existe el bus Music")
	assert_eq(AudioServer.get_bus_send(bus), Settings.BUS_MASTER)


func test_options_volume_rules_the_music_bus() -> void:
	_make()
	var bus: int = AudioServer.get_bus_index(Settings.BUS_MUSIC)
	Settings.set_value(Settings.MUSIC_VOLUME, 100)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), 0.0, 0.01, "100 = 0 dB")
	Settings.set_value(Settings.MUSIC_VOLUME, 50)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), -6.02, 0.1, "50 = -6 dB")
	Settings.set_value(Settings.MUSIC_VOLUME, 0)
	assert_true(AudioServer.is_bus_mute(bus), "0 = silenciado")
	Settings.set_value(Settings.MUSIC_VOLUME, 70)
	assert_false(AudioServer.is_bus_mute(bus))
	# El reproductor no toca el volumen del bus aunque suene y haga fundidos.
	_run(4.0)
	_music.request_track(MusicSynth.PLAY)
	_run(4.0)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), Settings.volume_to_db(70), 0.01)
	assert_true(_music.is_playing())
	assert_almost_eq(_music.get_voice().volume_db, 0.0, 0.01, "su propio volumen queda a tope")


func test_lobby_music_fades_in_when_the_tracks_are_ready() -> void:
	_make()
	assert_true(_music.is_ready())
	assert_eq(_music.get_wanted_track(), MusicSynth.LOBBY)
	assert_eq(_music.get_current_track(), MusicPlayer.NO_TRACK, "aun no ha empezado")
	_music.step_fade(STEP)
	assert_eq(_music.get_current_track(), MusicSynth.LOBBY)
	assert_true(_music.is_playing())
	assert_eq(_music.get_voice().stream, _music.get_stream(MusicSynth.LOBBY))
	assert_lt(_music.get_gain(), 0.1, "entra poco a poco")
	_run(MusicPlayer.FADE_IN_SECONDS + 0.2)
	assert_almost_eq(_music.get_gain(), 1.0, 0.0001)
	assert_almost_eq(_music.get_voice().volume_db, 0.0, 0.01)


func test_streams_are_the_synth_streams() -> void:
	_make()
	for track: StringName in MusicSynth.NAMES:
		var stream: AudioStreamWAV = _music.get_stream(track)
		assert_not_null(stream, track)
		assert_eq(
			stream.data,
			MusicSynth.render_pcm(track),
			"%s: lo mismo que genera MusicSynth" % track,
		)
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_FORWARD)


func test_match_phases_change_track_with_a_fade_and_no_jumps() -> void:
	_make()
	_run(3.0)
	assert_eq(_music.get_current_track(), MusicSynth.LOBBY)
	watch_signals(_music)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	assert_eq(MatchState.phase, MatchState.Phase.PLAYING)
	assert_eq(_music.get_wanted_track(), MusicSynth.PLAY)
	assert_eq(_music.get_current_track(), MusicSynth.LOBBY, "sigue la anterior mientras sale")
	var worst_jump: float = 0.0
	var previous: float = _music.get_gain()
	var lowest: float = 1.0
	var switched_at: float = -1.0
	for tick: int in 300:
		_music.step_fade(STEP)
		worst_jump = maxf(worst_jump, absf(_music.get_gain() - previous))
		previous = _music.get_gain()
		lowest = minf(lowest, previous)
		if switched_at < 0.0 and _music.get_current_track() == MusicSynth.PLAY:
			switched_at = float(tick) * STEP
	assert_eq(_music.get_current_track(), MusicSynth.PLAY)
	assert_eq(_music.get_voice().stream, _music.get_stream(MusicSynth.PLAY))
	assert_almost_eq(lowest, 0.0, 0.0001, "pasa por el silencio al cambiar")
	assert_almost_eq(switched_at, MusicPlayer.FADE_OUT_SECONDS, 0.1, "sale en lo que dice FADE_OUT")
	assert_lt(
		worst_jump,
		STEP / MusicPlayer.FADE_OUT_SECONDS + 0.001,
		"el volumen nunca da un salto",
	)
	assert_almost_eq(_music.get_gain(), 1.0, 0.0001)
	assert_signal_emit_count(_music, "track_changed", 1)


func test_countdown_and_round_end_are_silent_and_the_voice_stops() -> void:
	_make()
	_run(3.0)
	MatchState.host_announce(MatchState.Phase.COUNTDOWN, 1, MatchState.NO_LEVEL)
	assert_eq(_music.get_wanted_track(), MusicPlayer.NO_TRACK)
	_run(MusicPlayer.FADE_OUT_SECONDS + 0.3)
	assert_eq(_music.get_current_track(), MusicPlayer.NO_TRACK)
	assert_false(_music.is_playing(), "la voz se para")
	assert_almost_eq(_music.get_gain(), 0.0, 0.0001)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	_run(0.2)
	assert_eq(_music.get_current_track(), MusicSynth.PLAY)
	assert_true(_music.is_playing())


func test_tracks_are_generated_in_a_thread_without_blocking() -> void:
	var started: int = Time.get_ticks_usec()
	_make(true)
	var blocked_ms: float = float(Time.get_ticks_usec() - started) / 1000.0
	gut.p("MUSICA crear el nodo con la generacion en un hilo: %.1f ms" % blocked_ms)
	assert_lt(blocked_ms, 50.0, "el nodo no espera a la generacion (%.1f ms)" % blocked_ms)
	assert_eq(_music.get_generation_ms(), 0.0, "aun no ha acabado")
	watch_signals(_music)
	_music.wait_until_ready()
	assert_true(_music.is_ready())
	assert_signal_emitted(_music, "tracks_ready")
	assert_gt(_music.get_generation_ms(), 0.0, "se midio lo que tardo el hilo")
	gut.p("MUSICA el hilo tardo %.0f ms en generar las dos pistas" % _music.get_generation_ms())
	assert_eq(_music.get_stream(MusicSynth.PLAY).data, MusicSynth.render_pcm(MusicSynth.PLAY))
	_music.step_fade(STEP)
	assert_eq(_music.get_current_track(), MusicSynth.LOBBY)


func test_nothing_plays_before_the_tracks_exist() -> void:
	_make(true)
	_music.step_fade(1.0)
	if not _music.is_ready():
		assert_false(_music.is_playing())
		assert_eq(_music.get_current_track(), MusicPlayer.NO_TRACK)
	_music.wait_until_ready()
