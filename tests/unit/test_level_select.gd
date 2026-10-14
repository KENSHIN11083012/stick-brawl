extends GutTest
## Eleccion de nivel: LevelPicker (que nivel sale), LobbyOptions en partida local (este proceso es su
## propio host), el mensaje de opciones, los botones de arriba y abajo de DeviceJoin y el dibujo del
## nivel.

const PICKS: int = 600
const MIN_SHARE: float = 0.15
const MAX_SHARE: float = 0.25
const SEEDS: Array[int] = [1, 2, 3, 7, 12345, 987654321]
const REMOTE: int = 77
const PAD: int = 6
const KEYS: Array[Key] = [KEY_SPACE, KEY_ENTER, KEY_W, KEY_S, KEY_A, KEY_UP, KEY_DOWN]

var _options: LobbyOptions = null
var _changes: int = 0
var _denied: Array[int] = []
var _steps: Array[int] = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	_options = LobbyOptions.new()
	add_child_autofree(_options)
	_options.changed.connect(_on_changed)
	PlayerRegistry.request_denied.connect(_on_denied)
	_changes = 0
	_denied.clear()
	_steps.clear()


func after_each() -> void:
	PlayerRegistry.request_denied.disconnect(_on_denied)
	for key: Key in KEYS:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD)
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()

# --- LevelPicker ---


func test_random_pool_is_every_level_but_the_test_one() -> void:
	var pool: PackedInt32Array = LevelPicker.get_random_pool()
	assert_eq(pool.size(), LevelLoader.get_level_count() - 1)
	assert_eq(pool.size(), 5, "cinco niveles de juego")
	assert_false(pool.has(LevelLoader.LEVEL_TEST))
	for level_id: int in pool:
		assert_true(LevelLoader.has_level(level_id))


func test_random_never_repeats_the_previous_level() -> void:
	for seed_value: int in SEEDS:
		var picker: LevelPicker = LevelPicker.new(seed_value)
		var previous: int = LevelLoader.NO_LEVEL
		var repeats: int = 0
		for index: int in PICKS:
			var level_id: int = picker.pick(LevelPicker.RANDOM)
			if level_id == previous:
				repeats += 1
			previous = level_id
		assert_eq(repeats, 0, "semilla %d: dos veces seguidas el mismo nivel" % seed_value)


func test_random_is_uniform_enough_over_600_picks() -> void:
	var pool: PackedInt32Array = LevelPicker.get_random_pool()
	for seed_value: int in SEEDS:
		var picker: LevelPicker = LevelPicker.new(seed_value)
		var counts: Dictionary[int, int] = { }
		for index: int in PICKS:
			var level_id: int = picker.pick(LevelPicker.RANDOM)
			assert_true(pool.has(level_id), "sale un nivel que no es de juego: %d" % level_id)
			var seen: int = counts.get(level_id, 0)
			counts[level_id] = seen + 1
		assert_eq(counts.size(), pool.size(), "semilla %d: salen todos los niveles" % seed_value)
		for level_id: int in pool:
			var times: int = counts.get(level_id, 0)
			var share: float = float(times) / float(PICKS)
			assert_between(
				share,
				MIN_SHARE,
				MAX_SHARE,
				"semilla %d: el nivel %d sale el %.1f %%" % [seed_value, level_id, share * 100.0],
			)


func test_same_seed_gives_the_same_series_and_another_seed_another() -> void:
	var first: PackedInt32Array = _series(LevelPicker.new(42), 40)
	var again: PackedInt32Array = _series(LevelPicker.new(42), 40)
	var other: PackedInt32Array = _series(LevelPicker.new(43), 40)
	assert_eq(first, again, "misma semilla, misma serie")
	assert_ne(first, other, "otra semilla, otra serie")
	# Volver a sembrar reinicia el azar: desde el mismo ultimo nivel, la misma serie.
	var picker: LevelPicker = LevelPicker.new(5)
	picker.pick(LevelLoader.LEVEL_02)
	picker.set_seed(42)
	var reseeded: PackedInt32Array = _series(picker, 40)
	var fresh: LevelPicker = LevelPicker.new(42)
	fresh.pick(LevelLoader.LEVEL_02)
	assert_eq(reseeded, _series(fresh, 40))


func test_a_fixed_choice_is_respected_every_time() -> void:
	var picker: LevelPicker = LevelPicker.new(9)
	for level_id: int in LevelLoader.get_level_count():
		for index: int in 3:
			assert_eq(picker.pick(level_id), level_id, "el nivel fijo se repite tal cual")
	assert_eq(picker.get_last_level(), LevelLoader.get_level_count() - 1)


func test_random_after_a_fixed_level_does_not_repeat_it() -> void:
	for seed_value: int in 200:
		var picker: LevelPicker = LevelPicker.new(seed_value)
		picker.pick(LevelLoader.LEVEL_03)
		assert_ne(picker.pick(LevelPicker.RANDOM), LevelLoader.LEVEL_03)


func test_a_choice_that_does_not_exist_counts_as_random() -> void:
	var picker: LevelPicker = LevelPicker.new(3)
	# El 199 es un id libre: ni nivel de escena, ni mapa de un tema, ni nivel de prueba.
	var level_id: int = picker.pick(199)
	assert_true(LevelPicker.get_random_pool().has(level_id))
	assert_false(LevelPicker.is_valid_choice(LevelLoader.get_level_count()))
	assert_false(LevelPicker.is_valid_choice(-2))
	assert_true(LevelPicker.is_valid_choice(LevelPicker.RANDOM))
	assert_true(LevelPicker.is_valid_choice(LevelLoader.LEVEL_TEST))


func test_choices_start_at_random_and_hide_the_test_level() -> void:
	assert_eq(LevelPicker.get_choices(false), PackedInt32Array([-1, 1, 2, 3, 4, 5]))
	assert_eq(LevelPicker.get_choices(true), PackedInt32Array([-1, 1, 2, 3, 4, 5, 0]))
	assert_eq(LevelPicker.step_choice(LevelPicker.RANDOM, 1, false), 1)
	assert_eq(LevelPicker.step_choice(5, 1, false), LevelPicker.RANDOM, "da la vuelta")
	assert_eq(LevelPicker.step_choice(LevelPicker.RANDOM, -1, false), 5)
	assert_eq(LevelPicker.step_choice(LevelPicker.RANDOM, -1, true), LevelLoader.LEVEL_TEST)
	assert_eq(LevelPicker.step_choice(5, 1, true), LevelLoader.LEVEL_TEST)
	# Desde el nivel de prueba, si no se ensena, se vuelve a la lista por un extremo.
	assert_eq(LevelPicker.step_choice(LevelLoader.LEVEL_TEST, 1, false), LevelPicker.RANDOM)
	assert_eq(LevelPicker.step_choice(LevelLoader.LEVEL_TEST, -1, false), 5)


func test_choice_names_are_what_the_player_reads() -> void:
	assert_eq(LevelPicker.get_choice_name(LevelPicker.RANDOM), "Aleatorio")
	assert_eq(LevelPicker.get_choice_name(LevelLoader.LEVEL_TEST), "Nivel de prueba")
	assert_eq(LevelPicker.get_choice_name(LevelLoader.LEVEL_01), "Clasico")
	assert_eq(LevelPicker.get_choice_name(LevelLoader.LEVEL_05), "Islotes")
	var seen: Dictionary[String, bool] = { }
	for choice: int in LevelPicker.get_choices(true):
		var choice_name: String = LevelPicker.get_choice_name(choice)
		assert_false(choice_name.is_empty())
		assert_false(seen.has(choice_name), "nombre repetido: %s" % choice_name)
		seen[choice_name] = true

# --- Mensaje ---


func test_lobby_options_message_round_trip() -> void:
	for choice: int in LevelPicker.get_choices(true):
		var data: PackedByteArray = Protocol.encode_lobby_options(choice)
		assert_eq(data.size(), Protocol.LOBBY_OPTIONS_BYTES)
		var decoded: Protocol.LobbyOptionsData = Protocol.decode_lobby_options(data)
		assert_true(decoded.valid)
		assert_eq(decoded.level_choice, choice)
	assert_false(Protocol.decode_lobby_options(PackedByteArray()).valid, "vacio")
	assert_false(Protocol.decode_lobby_options(PackedByteArray([1, 0, 2])).valid, "de mas")
	assert_eq(int(Protocol.Request.LOBBY_OPTIONS), 40, "numero reservado para este mensaje")
	assert_eq(int(Protocol.Event.LOBBY_OPTIONS), 40)

# --- LobbyOptions ---


func test_starts_at_random_and_the_local_host_can_change_it() -> void:
	assert_eq(_options.level_choice, LevelPicker.RANDOM)
	assert_eq(_options.get_level_choice_name(), "Aleatorio")
	_options.request_set_level_choice(LevelLoader.LEVEL_02)
	assert_eq(_options.level_choice, LevelLoader.LEVEL_02, "en local se aplica en el acto")
	assert_eq(_options.get_level_choice_name(), "Dos islas")
	assert_eq(_changes, 1)
	_options.request_set_level_choice(LevelLoader.LEVEL_02)
	assert_eq(_changes, 1, "pedir lo que ya hay no avisa de nada")
	assert_eq(_denied.size(), 0)


func test_stepping_walks_the_choices_and_wraps() -> void:
	_options.include_test_level = false
	# Dentro de la lista del tema clasico: los 5 niveles de siempre.
	_options.request_set_theme_choice(LevelTheme.Id.CLASSIC)
	var names: PackedStringArray = PackedStringArray()
	for index: int in 7:
		_options.request_step_level(1)
		names.append(_options.get_level_choice_name())
	assert_eq(
		" > ".join(names),
		"Clasico > Dos islas > La torre > El puente > Islotes > Aleatorio > Clasico",
	)
	_options.request_step_level(-1)
	_options.request_step_level(-1)
	assert_eq(_options.level_choice, LevelLoader.LEVEL_05)
	_options.include_test_level = true
	_options.request_step_level(1)
	assert_eq(
		_options.get_level_choice_name(),
		"Nivel de prueba",
		"solo con el nivel de prueba a la vista",
	)


func test_requests_from_another_peer_are_denied() -> void:
	NetManager.mode = NetManager.Mode.HOSTING
	NetManager.request_received.emit(
		REMOTE,
		Protocol.Request.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(LevelLoader.LEVEL_04),
	)
	assert_eq(_options.level_choice, LevelPicker.RANDOM, "un cliente no cambia el nivel")
	assert_eq(_changes, 0)
	assert_eq(_options.get_denied_count(), 1)


func test_bad_requests_and_requests_outside_the_lobby_are_denied() -> void:
	_options.request_set_level_choice(LevelLoader.get_level_count())
	assert_eq(_options.level_choice, LevelPicker.RANDOM, "ese nivel no existe")
	assert_eq(_denied, [int(Protocol.Request.LOBBY_OPTIONS)])
	NetManager.send_request(Protocol.Request.LOBBY_OPTIONS, PackedByteArray([1, 2, 3]))
	assert_eq(_denied.size(), 2, "mensaje mal formado")
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, LevelLoader.LEVEL_TEST)
	_options.request_set_level_choice(LevelLoader.LEVEL_01)
	assert_eq(_options.level_choice, LevelPicker.RANDOM, "con la partida en marcha no se cambia")
	assert_eq(_denied.size(), 3)
	assert_eq(_options.get_denied_count(), 3)
	assert_eq(_changes, 0)


func test_host_pick_follows_the_choice() -> void:
	_options.set_seed(11)
	_options.request_set_level_choice(LevelLoader.LEVEL_04)
	assert_eq(_options.host_pick_level(), LevelLoader.LEVEL_04)
	assert_eq(_options.host_pick_level(), LevelLoader.LEVEL_04, "fijo: siempre el mismo")
	_options.request_set_level_choice(LevelPicker.RANDOM)
	var previous: int = LevelLoader.LEVEL_04
	var pool: PackedInt32Array = LevelPicker.get_random_pool(
		_options.theme_choice,
		_options.excluded_themes,
	)
	assert_eq(pool, LevelCatalog.get_playable_ids(), "por defecto, al azar entre todos")
	for index: int in 30:
		var level_id: int = _options.host_pick_level()
		assert_true(pool.has(level_id))
		assert_ne(level_id, previous, "al azar no repite el de la partida anterior")
		previous = level_id
	NetManager.mode = NetManager.Mode.CLIENT
	assert_eq(_options.host_pick_level(), LevelLoader.NO_LEVEL, "un cliente no elige")


func test_same_seed_same_matches() -> void:
	var other: LobbyOptions = LobbyOptions.new()
	add_child_autofree(other)
	_options.set_seed(77)
	other.set_seed(77)
	for index: int in 12:
		assert_eq(_options.host_pick_level(), other.host_pick_level())


func test_ending_a_net_session_goes_back_to_random() -> void:
	_options.request_set_level_choice(LevelLoader.LEVEL_03)
	NetManager.session_ended.emit(NetManager.REASON_LEFT)
	assert_eq(_options.level_choice, LevelPicker.RANDOM)
	_options.request_set_level_choice(LevelLoader.LEVEL_03)
	NetManager.session_started.emit(NetManager.Mode.HOSTING)
	assert_eq(_options.level_choice, LevelLoader.LEVEL_03, "al hostear se conserva lo elegido")
	NetManager.session_started.emit(NetManager.Mode.CLIENT)
	assert_eq(_options.level_choice, LevelPicker.RANDOM, "en la sesion de otro manda el host")

# --- Arriba y abajo en DeviceJoin ---


func test_up_and_down_on_a_joined_device_ask_for_another_level() -> void:
	var router: InputRouter = InputRouter.new()
	add_child_autofree(router)
	router.set_physics_process(false)
	var join: DeviceJoin = DeviceJoin.new()
	join.router = router
	add_child_autofree(join)
	join.set_physics_process(false)
	join.join_enabled = true
	join.level_step_pressed.connect(_on_step)
	# Sin jugador, arriba y abajo no piden nada.
	DebugInput.simulate_key(KEY_S, true)
	router.poll_tick(0)
	join.process_tick()
	DebugInput.simulate_key(KEY_S, false)
	assert_eq(_steps, [] as Array[int])
	DebugInput.simulate_key_tap(KEY_SPACE)
	DebugInput.simulate_key_tap(KEY_ENTER)
	DebugInput.simulate_joy_button_tap(PAD, JOY_BUTTON_A)
	join.process_tick()
	_tick(router, join)
	assert_eq(PlayerRegistry.get_player_count(), 3)
	# KB1: S es abajo (el siguiente) y W arriba (el anterior). Mantenerlo no repite.
	DebugInput.simulate_key(KEY_S, true)
	_tick(router, join)
	_tick(router, join)
	_tick(router, join)
	DebugInput.simulate_key(KEY_S, false)
	_tick(router, join)
	assert_eq(_steps, [1] as Array[int])
	DebugInput.simulate_key(KEY_W, true)
	_tick(router, join)
	DebugInput.simulate_key(KEY_W, false)
	_tick(router, join)
	assert_eq(_steps, [1, -1] as Array[int])
	# KB2 con las flechas y el mando con el stick y con la cruceta.
	DebugInput.simulate_key(KEY_DOWN, true)
	_tick(router, join)
	DebugInput.simulate_key(KEY_DOWN, false)
	_tick(router, join)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_Y, -1.0)
	_tick(router, join)
	DebugInput.simulate_joy_axis(PAD, JOY_AXIS_LEFT_Y, 0.0)
	_tick(router, join)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_DPAD_DOWN, true)
	_tick(router, join)
	DebugInput.simulate_joy_button(PAD, JOY_BUTTON_DPAD_DOWN, false)
	_tick(router, join)
	assert_eq(_steps, [1, -1, 1, -1, 1] as Array[int])
	# Hacia un lado es el color, no el nivel.
	var colors_before: String = PlayerRegistry.describe_colors()
	DebugInput.simulate_key(KEY_A, true)
	_tick(router, join)
	DebugInput.simulate_key(KEY_A, false)
	_tick(router, join)
	assert_eq(_steps.size(), 5, "izquierda no cambia el nivel")
	assert_ne(PlayerRegistry.describe_colors(), colors_before, "izquierda cambia el color")
	# Fuera del lobby, nada.
	join.join_enabled = false
	DebugInput.simulate_key(KEY_S, true)
	_tick(router, join)
	DebugInput.simulate_key(KEY_S, false)
	_tick(router, join)
	assert_eq(_steps.size(), 5, "solo en el lobby")

# --- Dibujo ---


func test_preview_layout_matches_the_level_in_the_tree() -> void:
	for level_id: int in LevelLoader.get_level_count():
		var layout: LevelPreview.Layout = LevelPreview.get_layout(level_id)
		var level: Level = LevelLoader.LEVELS[level_id].instantiate() as Level
		add_child_autofree(level)
		var rects: Array[Rect2] = level.get_world_rects()
		assert_gt(rects.size(), 0)
		assert_eq(layout.rects.size(), rects.size(), "nivel %d: mismas piezas" % level_id)
		for index: int in mini(rects.size(), layout.rects.size()):
			assert_true(
				layout.rects[index].is_equal_approx(rects[index]),
				"nivel %d, pieza %d: %s frente a %s"
				% [level_id, index, layout.rects[index], rects[index]],
			)
		assert_true(layout.bounds.is_equal_approx(level.get_bounds()))
		assert_eq(layout.oneway.size(), layout.rects.size())
	assert_null(LevelPreview.get_layout(LevelPicker.RANDOM), "al azar no hay forma que dibujar")
	assert_null(LevelPreview.get_layout(LevelLoader.get_level_count()))


func test_preview_fits_every_piece_inside_its_box() -> void:
	var box: Rect2 = Rect2(Vector2.ZERO, LevelPreview.BOX_SIZE)
	for level_id: int in LevelLoader.get_level_count():
		var layout: LevelPreview.Layout = LevelPreview.get_layout(level_id)
		for rect: Rect2 in layout.rects:
			var drawn: Rect2 = LevelPreview.map_rect(rect, layout.bounds, box)
			assert_true(box.encloses(drawn), "nivel %d: una pieza se sale del recuadro" % level_id)
			assert_gt(
				minf(drawn.size.x, drawn.size.y),
				1.0,
				"nivel %d: una pieza no se ve" % level_id,
			)
		# El nivel entero llena el recuadro en al menos una direccion (menos el margen), centrado.
		var whole: Rect2 = LevelPreview.map_rect(layout.bounds, layout.bounds, box)
		var fill: Vector2 = whole.size / LevelPreview.BOX_SIZE
		assert_almost_eq(
			maxf(fill.x, fill.y),
			LevelPreview.FILL,
			0.001,
			"nivel %d: escala" % level_id,
		)
		assert_true(
			whole.get_center().is_equal_approx(box.get_center()),
			"nivel %d: centro" % level_id,
		)

# --- Ayudas ---


func _series(picker: LevelPicker, count: int) -> PackedInt32Array:
	var series: PackedInt32Array = PackedInt32Array()
	for index: int in count:
		series.append(picker.pick(LevelPicker.RANDOM))
	return series


func _tick(router: InputRouter, join: DeviceJoin) -> void:
	router.poll_tick(0)
	join.process_tick()


func _on_changed() -> void:
	_changes += 1


func _on_denied(kind: int) -> void:
	_denied.append(kind)


func _on_step(direction: int) -> void:
	_steps.append(direction)
