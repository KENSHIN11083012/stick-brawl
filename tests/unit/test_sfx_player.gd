extends GutTest
## SfxPlayer: contadores de peticiones, limite de voces, panorama, bus de efectos y los sonidos que
## salen de las senales de un stickman. Sin salida de audio (--headless) se comprueba lo que se
## pide, no lo que se oye.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")

var _sfx: SfxPlayer = null
var _spawner: SpawnManager = null
var _heard: PackedStringArray = PackedStringArray()


func before_each() -> void:
	Settings.use_memory()
	PlayerRegistry.host_clear()
	var root: Node = Node.new()
	root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	root.add_child(world)
	var players: Node2D = Node2D.new()
	players.name = "Players"
	world.add_child(players)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	root.add_child(_spawner)
	_sfx = SfxPlayer.create(_spawner)
	root.add_child(_sfx)
	add_child_autofree(root)
	_heard.clear()
	_sfx.requested.connect(_on_requested)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()
	Settings.use_memory()


func test_every_library_sound_is_ready_at_startup() -> void:
	for sound: StringName in SfxLibrary.NAMES:
		assert_true(_sfx.has_sound(sound), "%s generado" % sound)
		assert_not_null(_sfx.get_stream(sound))
		assert_eq(_sfx.get_request_count(sound), 0)
	assert_false(_sfx.has_sound(&"no_existe"))
	assert_gt(_sfx.get_render_ms(), 0.0, "se midio lo que tardo en generarlos")
	assert_eq(_sfx.get_total_requests(), 0)
	assert_eq(_sfx.get_playing_count(), 0)


func test_play_counts_requests_by_name() -> void:
	for sound: StringName in SfxLibrary.NAMES:
		_sfx.play(sound)
	_sfx.play(SfxLibrary.JUMP)
	_sfx.play(SfxLibrary.JUMP, 300.0)
	for sound: StringName in SfxLibrary.NAMES:
		var expected: int = 3 if sound == SfxLibrary.JUMP else 1
		assert_eq(_sfx.get_request_count(sound), expected, "peticiones de %s" % sound)
	assert_eq(_sfx.get_total_requests(), 18)
	assert_eq(_heard.size(), 18, "una senal por peticion")
	assert_eq(_heard[_heard.size() - 1], "jump")
	assert_string_contains(_sfx.describe_requests(), "jump=3 air_jump=1")


func test_unknown_sound_is_counted_apart_and_does_nothing() -> void:
	_sfx.play(&"no_existe")
	_sfx.play(&"")
	assert_eq(_sfx.get_unknown_request_count(), 2)
	assert_eq(_sfx.get_total_requests(), 0)
	assert_eq(_sfx.get_request_count(&"no_existe"), 0)
	assert_eq(_heard.size(), 0)
	assert_eq(_sfx.get_playing_count(), 0)


func test_burst_never_plays_more_than_the_pool() -> void:
	for index: int in 50:
		_sfx.play(SfxLibrary.NAMES[index % SfxLibrary.NAMES.size()], float(index) * 40.0)
		assert_lte(_sfx.get_playing_count(), SfxPlayer.POOL_SIZE)
	assert_eq(_sfx.get_total_requests(), 50, "todas las peticiones cuentan")
	assert_eq(_sfx.get_playing_count(), SfxPlayer.POOL_SIZE, "suenan tantas como voces hay")
	assert_eq(
		_sfx.get_stolen_count(),
		50 - SfxPlayer.POOL_SIZE,
		"las demas cortaron a la mas antigua",
	)
	assert_eq(_count_voice_nodes(), SfxPlayer.POOL_SIZE, "no se crean voces nuevas")


func test_voices_play_on_the_sfx_bus_or_on_a_pan_bus_that_feeds_it() -> void:
	for bus_name: StringName in SfxPlayer.PAN_BUSES:
		var bus: int = AudioServer.get_bus_index(bus_name)
		assert_gt(bus, -1, "existe el bus %s" % bus_name)
		if bus_name != Settings.BUS_SFX:
			assert_eq(AudioServer.get_bus_send(bus), Settings.BUS_SFX, "%s sale por SFX" % bus_name)
			assert_eq(AudioServer.get_bus_effect_count(bus), 1, "%s tiene su panorama" % bus_name)
	var count_before: int = AudioServer.bus_count
	SfxPlayer.ensure_pan_buses()
	assert_eq(AudioServer.bus_count, count_before, "los buses no se crean dos veces")
	_sfx.play(SfxLibrary.UI_MOVE)
	assert_eq(_sfx.get_last_bus(), Settings.BUS_SFX, "sin posicion, por el centro")
	for voice: Node in _sfx.get_children():
		var player: AudioStreamPlayer = voice as AudioStreamPlayer
		if player != null:
			assert_true(SfxPlayer.PAN_BUSES.has(player.bus), "la voz %s va a SFX" % player.name)


func test_pan_follows_the_screen_position() -> void:
	assert_almost_eq(SfxPlayer.pan_from_fraction(0.5), 0.0, 0.0001)
	assert_almost_eq(SfxPlayer.pan_from_fraction(0.0), -0.6, 0.0001)
	assert_almost_eq(SfxPlayer.pan_from_fraction(1.0), 0.6, 0.0001)
	assert_almost_eq(
		SfxPlayer.pan_from_fraction(-3.0),
		-0.6,
		0.0001,
		"fuera de pantalla no pasa del tope",
	)
	assert_almost_eq(SfxPlayer.pan_from_fraction(9.0), 0.6, 0.0001)
	assert_eq(SfxPlayer.bus_for_pan(0.0), Settings.BUS_SFX)
	assert_eq(SfxPlayer.bus_for_pan(-0.6), &"SFX_L2")
	assert_eq(SfxPlayer.bus_for_pan(-0.25), &"SFX_L1")
	assert_eq(SfxPlayer.bus_for_pan(0.1), Settings.BUS_SFX)
	assert_eq(SfxPlayer.bus_for_pan(0.35), &"SFX_R1")
	assert_eq(SfxPlayer.bus_for_pan(0.6), &"SFX_R2")
	assert_almost_eq(_sfx.get_pan(NAN), 0.0, 0.0001, "sin x, centro")
	var view: Rect2 = get_viewport().get_visible_rect()
	var to_world: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	var left_x: float = (to_world * Vector2(0.0, 0.0)).x
	var right_x: float = (to_world * Vector2(view.size.x, 0.0)).x
	_sfx.play(SfxLibrary.JUMP, left_x)
	assert_eq(_sfx.get_last_bus(), &"SFX_L2", "en el borde izquierdo")
	_sfx.play(SfxLibrary.JUMP, right_x)
	assert_eq(_sfx.get_last_bus(), &"SFX_R2", "en el borde derecho")
	_sfx.play(SfxLibrary.JUMP, (left_x + right_x) * 0.5)
	assert_eq(_sfx.get_last_bus(), Settings.BUS_SFX, "en el centro")


func test_effects_volume_setting_moves_the_sfx_bus() -> void:
	var bus: int = AudioServer.get_bus_index(Settings.BUS_SFX)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), 0.0, 0.001, "por defecto, 100")
	Settings.set_value(Settings.SFX_VOLUME, 50)
	assert_almost_eq(AudioServer.get_bus_volume_db(bus), -6.0, 1.0)
	assert_false(AudioServer.is_bus_mute(bus))
	Settings.set_value(Settings.SFX_VOLUME, 0)
	assert_true(AudioServer.is_bus_mute(bus), "a 0 los efectos quedan silenciados")
	_sfx.play(SfxLibrary.HIT_HEAVY)
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 1, "silenciado tambien cuenta")
	for bus_name: StringName in SfxPlayer.PAN_BUSES:
		var pan_bus: int = AudioServer.get_bus_index(bus_name)
		if bus_name != Settings.BUS_SFX:
			assert_false(AudioServer.is_bus_mute(pan_bus), "el silencio lo pone SFX, aguas abajo")
			assert_almost_eq(AudioServer.get_bus_volume_db(pan_bus), 0.0, 0.001)
	Settings.set_value(Settings.SFX_VOLUME, 100)
	assert_false(AudioServer.is_bus_mute(bus))


func test_stickman_signals_become_sounds() -> void:
	var stickman: Stickman = _spawn_local_stickman()
	# Entrar en el lobby ya sono (ui_accept): se cuenta desde aqui.
	var base: int = _sfx.get_total_requests()
	_heard.clear()
	stickman.jumped.emit(false)
	assert_eq(_sfx.get_request_count(SfxLibrary.JUMP), 1)
	assert_eq(_sfx.get_request_count(SfxLibrary.AIR_JUMP), 0)
	stickman.jumped.emit(true)
	assert_eq(_sfx.get_request_count(SfxLibrary.JUMP), 1)
	assert_eq(_sfx.get_request_count(SfxLibrary.AIR_JUMP), 1)
	stickman.knocked_back.emit(Vector2(900.0, -500.0))
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_HEAVY), 1, "lanzamiento fuerte")
	stickman.knocked_back.emit(Vector2(200.0, -100.0))
	assert_eq(_sfx.get_request_count(SfxLibrary.HIT_LIGHT), 1, "lanzamiento flojo")
	stickman.dropped.emit()
	assert_eq(_sfx.get_total_requests(), base + 4, "bajar de una plataforma no suena")
	_sfx.knockback_sounds_enabled = false
	stickman.knocked_back.emit(Vector2(900.0, -500.0))
	assert_eq(_sfx.get_total_requests(), base + 4, "con el apano apagado, el knockback no suena")
	assert_eq(" ".join(_heard), "jump air_jump hit_heavy hit_light")


func test_spawns_only_sound_while_playing() -> void:
	_spawn_local_stickman()
	assert_eq(_sfx.get_request_count(SfxLibrary.RESPAWN), 0, "fuera de la ronda, aparecer no suena")
	_spawner.host_despawn_player(0)
	assert_eq(_sfx.get_request_count(SfxLibrary.KO), 0, "ni desaparecer")
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0)
	assert_eq(MatchState.phase, MatchState.Phase.PLAYING)
	assert_eq(_sfx.get_request_count(SfxLibrary.GO), 1, "al empezar la ronda suena 'ya'")
	_spawner.host_spawn_player(0, Vector2(100.0, -200.0))
	assert_eq(_sfx.get_request_count(SfxLibrary.RESPAWN), 1, "en plena ronda, aparecer suena")
	_spawner.host_despawn_player(0)
	assert_eq(_sfx.get_request_count(SfxLibrary.KO), 1, "y desaparecer es un KO")
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0)
	assert_eq(_sfx.get_request_count(SfxLibrary.ROUND_END), 1)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_eq(_sfx.get_request_count(SfxLibrary.GO), 1)
	assert_eq(_sfx.get_request_count(SfxLibrary.ROUND_END), 1)


func test_lobby_registry_changes_sound_like_ui() -> void:
	PlayerRegistry.request_add_player(0)
	assert_eq(_sfx.get_request_count(SfxLibrary.UI_ACCEPT), 1, "entrar")
	PlayerRegistry.request_add_player(1)
	assert_eq(_sfx.get_request_count(SfxLibrary.UI_ACCEPT), 2)
	PlayerRegistry.request_set_color(1, 3)
	assert_eq(_sfx.get_request_count(SfxLibrary.UI_MOVE), 1, "cambiar de color")
	PlayerRegistry.request_set_ready(0, true)
	assert_eq(_sfx.get_request_count(SfxLibrary.UI_ACCEPT), 3, "listo")
	PlayerRegistry.request_set_ready(0, false)
	assert_eq(_sfx.get_request_count(SfxLibrary.UI_ACCEPT), 3, "dejar de estar listo no suena")
	assert_eq(_sfx.get_request_count(SfxLibrary.UI_BACK), 0)
	PlayerRegistry.request_remove_player(1)
	assert_eq(_sfx.get_request_count(SfxLibrary.UI_BACK), 1, "salir")
	assert_eq(_sfx.get_request_count(SfxLibrary.UI_MOVE), 1)


func test_demo_plays_every_sound_in_order_with_its_name() -> void:
	assert_eq(_sfx.get_demo_text(), "", "sin --sfx-demo no hay cartel")
	_sfx.start_demo()
	for index: int in SfxLibrary.NAMES.size():
		_sfx.advance_demo()
		var sound: StringName = SfxLibrary.NAMES[index]
		assert_string_contains(_sfx.get_demo_text(), "SFX %d/16: %s " % [index + 1, sound])
		assert_eq(_sfx.get_request_count(sound), 1)
	_sfx.advance_demo()
	assert_string_contains(_sfx.get_demo_text(), "SFX 1/16: jump ", "al acabar vuelve a empezar")
	assert_eq(_sfx.get_total_requests(), 17)


## Da de alta un jugador de este proceso y lo hace aparecer (SpawnManager avisa a SfxPlayer).
func _spawn_local_stickman() -> Stickman:
	PlayerRegistry.request_add_player(0)
	_spawner.host_spawn_player(0, Vector2(0.0, -200.0))
	var stickman: Stickman = _spawner.get_stickman(0)
	assert_not_null(stickman, "el jugador aparece como stickman simulado")
	return stickman


func _count_voice_nodes() -> int:
	var count: int = 0
	for child: Node in _sfx.get_children():
		if child is AudioStreamPlayer:
			count += 1
	return count


func _on_requested(sound: StringName) -> void:
	_heard.append(String(sound))
