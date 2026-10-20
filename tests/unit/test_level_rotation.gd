extends GutTest
## Rotacion y seleccion de mapas por listas: al azar entre todos, al azar dentro de un tema, en
## orden o un mapa concreto, y temas excluidos. LevelPicker (que sale), LobbyOptions en partida
## local (este proceso es su propio host), el mensaje de opciones y las rondas de RoundFlow.
## Los 5 niveles de siempre los prueba test_level_select; en red, el par maps_smoke/rotation.

const PICKS: int = 400
const REMOTE: int = 77
const HOST: int = 1
const WOODS: int = LevelTheme.Id.WOODS
const HALLOWEEN: int = LevelTheme.Id.HALLOWEEN
const CLASSIC: int = LevelTheme.Id.CLASSIC

var _options: LobbyOptions = null
var _changes: int = 0
var _denied: Array[int] = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	_options = LobbyOptions.new()
	add_child_autofree(_options)
	_options.changed.connect(_on_changed)
	_options.include_test_level = false
	PlayerRegistry.request_denied.connect(_on_denied)
	_changes = 0
	_denied.clear()


func after_each() -> void:
	PlayerRegistry.request_denied.disconnect(_on_denied)
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()

# --- LevelPicker: listas ---


func test_list_values_are_stable() -> void:
	# Viajan en el mensaje de opciones (255 y 254): no se cambian.
	assert_eq(LevelPicker.THEME_ALL, -1)
	assert_eq(LevelPicker.THEME_ORDER, -2)
	assert_eq(Protocol.LOBBY_THEME_ALL, 255)
	assert_eq(Protocol.LOBBY_THEME_ORDER, 254)


func test_lists_are_all_order_and_every_theme_with_maps() -> void:
	var lists: PackedInt32Array = LevelPicker.get_theme_choices()
	assert_eq(lists[0], LevelPicker.THEME_ALL)
	assert_eq(lists[1], LevelPicker.THEME_ORDER)
	assert_eq(lists[2], CLASSIC)
	assert_true(lists.has(WOODS))
	assert_true(lists.has(HALLOWEEN))
	for theme: int in LevelTheme.COUNT:
		assert_eq(
			lists.has(theme),
			not LevelCatalog.get_theme_levels(theme).is_empty(),
			"tema %d: solo sale si tiene mapas" % theme,
		)
	# Dar la vuelta en los dos sentidos.
	var walked: PackedInt32Array = PackedInt32Array()
	var theme: int = LevelPicker.THEME_ALL
	for index: int in lists.size():
		walked.append(theme)
		theme = LevelPicker.step_theme(theme, 1)
	assert_eq(walked, lists)
	assert_eq(theme, LevelPicker.THEME_ALL, "da la vuelta")
	assert_eq(LevelPicker.step_theme(LevelPicker.THEME_ALL, -1), lists[lists.size() - 1])
	# Desde un tema sin mapas (no esta en la lista) se pasa a la primera o a la ultima.
	assert_eq(LevelPicker.step_theme(LevelTheme.Id.BOSS, 1), LevelPicker.THEME_ALL)
	assert_true(LevelPicker.is_valid_theme(LevelTheme.Id.BOSS), "existe, aunque aun no tenga mapas")
	assert_false(LevelPicker.is_valid_theme(LevelTheme.COUNT))
	assert_false(LevelPicker.is_valid_theme(-3))
	assert_eq(LevelPicker.get_theme_name(LevelPicker.THEME_ALL), "Todos")
	assert_eq(LevelPicker.get_theme_name(LevelPicker.THEME_ORDER), "En orden")
	assert_eq(LevelPicker.get_theme_name(WOODS), "Bosque")
	assert_eq(LevelPicker.get_theme_name(HALLOWEEN), "Halloween")


func test_pools_follow_the_list_and_the_excluded_themes() -> void:
	var all: PackedInt32Array = LevelCatalog.get_playable_ids()
	assert_eq(LevelPicker.get_random_pool(LevelPicker.THEME_ALL), all)
	assert_eq(LevelPicker.get_random_pool(LevelPicker.THEME_ORDER), all)
	assert_eq(LevelPicker.get_random_pool(WOODS), LevelCatalog.get_theme_levels(WOODS))
	assert_eq(
		LevelPicker.get_random_pool(),
		PackedInt32Array([1, 2, 3, 4, 5]),
		"por defecto, el clasico",
	)
	var no_classic: PackedInt32Array = LevelPicker.get_random_pool(
		LevelPicker.THEME_ALL,
		1 << CLASSIC,
	)
	assert_eq(no_classic, LevelCatalog.get_map_ids(), "sin el clasico quedan los mapas de datos")
	# Un tema excluido elegido como lista cuenta como "todos" (menos los excluidos).
	assert_eq(LevelPicker.get_random_pool(CLASSIC, 1 << CLASSIC), no_classic)
	# Un tema sin mapas, tambien.
	assert_eq(LevelPicker.get_random_pool(LevelTheme.Id.WINTER), all)
	# Con todo excluido no se puede quedar sin nivel: las exclusiones dejan de contar.
	assert_eq(LevelPicker.get_random_pool(LevelPicker.THEME_ALL, LevelPicker.get_theme_mask()), all)
	assert_false(all.has(LevelLoader.LEVEL_TEST))
	assert_false(all.has(LevelLoader.LEVEL_MECH))


func test_random_inside_a_theme_only_gives_its_maps_and_never_repeats() -> void:
	var woods: PackedInt32Array = LevelCatalog.get_theme_levels(WOODS)
	assert_gte(woods.size(), 4)
	var picker: LevelPicker = LevelPicker.new(5)
	var seen: Dictionary[int, int] = { }
	var previous: int = LevelLoader.NO_LEVEL
	for index: int in PICKS:
		var level_id: int = picker.pick(LevelPicker.RANDOM, WOODS)
		assert_true(woods.has(level_id), "sale un mapa del bosque")
		assert_ne(level_id, previous, "nunca dos veces seguidas")
		seen[level_id] = seen.get(level_id, 0) + 1
		previous = level_id
	assert_eq(seen.size(), woods.size(), "salen todos")
	for level_id: int in seen:
		var share: float = float(seen[level_id]) / PICKS
		assert_between(share, 0.5 / woods.size(), 1.5 / woods.size(), "mapa %d" % level_id)


func test_random_among_all_skips_excluded_themes() -> void:
	var picker: LevelPicker = LevelPicker.new(9)
	var excluded: int = _all_but(WOODS)
	var seen: Dictionary[int, bool] = { }
	for index: int in PICKS:
		var level_id: int = picker.pick(LevelPicker.RANDOM, LevelPicker.THEME_ALL, excluded)
		assert_eq(LevelTheme.get_of_level(level_id), WOODS, "solo queda el bosque")
		seen[level_id] = true
	assert_eq(seen.size(), LevelCatalog.get_theme_levels(WOODS).size())
	seen.clear()
	for index: int in PICKS:
		seen[picker.pick(LevelPicker.RANDOM, LevelPicker.THEME_ALL)] = true
	assert_eq(seen.size(), LevelCatalog.get_playable_ids().size(), "sin excluir nada salen todos")


func test_order_walks_every_map_by_id_and_wraps() -> void:
	var all: PackedInt32Array = LevelCatalog.get_playable_ids()
	var picker: LevelPicker = LevelPicker.new(1)
	var played: PackedInt32Array = PackedInt32Array()
	for index: int in all.size() + 2:
		played.append(picker.pick(LevelPicker.RANDOM, LevelPicker.THEME_ORDER))
	assert_eq(played.slice(0, all.size()), all, "la primera vuelta, por numero")
	assert_eq(played[all.size()], all[0], "y vuelta a empezar")
	assert_eq(played[all.size() + 1], all[1])
	# La semilla no pinta nada en el orden fijo.
	var other: LevelPicker = LevelPicker.new(999)
	assert_eq(other.pick(LevelPicker.RANDOM, LevelPicker.THEME_ORDER), all[0])
	# Sin el clasico, el orden salta sus niveles.
	var skipping: LevelPicker = LevelPicker.new(1)
	var maps: PackedInt32Array = LevelCatalog.get_map_ids()
	for index: int in maps.size():
		assert_eq(
			skipping.pick(LevelPicker.RANDOM, LevelPicker.THEME_ORDER, 1 << CLASSIC),
			maps[index],
		)
	# Tras un mapa concreto, el orden sigue desde el.
	var after_fixed: LevelPicker = LevelPicker.new(1)
	after_fixed.pick(LevelLoader.LEVEL_03)
	assert_eq(after_fixed.pick(LevelPicker.RANDOM, LevelPicker.THEME_ORDER), LevelLoader.LEVEL_04)
	assert_eq(LevelPicker.get_next_in_order(all, all[all.size() - 1]), all[0])
	assert_eq(LevelPicker.get_next_in_order(all, LevelLoader.NO_LEVEL), all[0])


func test_a_fixed_map_wins_over_the_list() -> void:
	var picker: LevelPicker = LevelPicker.new(3)
	var woods_map: int = LevelCatalog.get_theme_levels(WOODS)[1]
	for index: int in 5:
		assert_eq(picker.pick(woods_map, HALLOWEEN), woods_map)
		assert_eq(picker.pick(woods_map, LevelPicker.THEME_ORDER, 1 << WOODS), woods_map)


func test_level_choices_of_each_list() -> void:
	var woods: PackedInt32Array = LevelCatalog.get_theme_levels(WOODS)
	var expected: PackedInt32Array = PackedInt32Array([LevelPicker.RANDOM])
	expected.append_array(woods)
	assert_eq(LevelPicker.get_choices(false, WOODS), expected)
	assert_eq(LevelPicker.get_choices(true, WOODS), expected, "el de prueba no es del bosque")
	var all_choices: PackedInt32Array = LevelPicker.get_choices(true, LevelPicker.THEME_ALL)
	assert_eq(all_choices.size(), LevelCatalog.get_playable_ids().size() + 2)
	assert_eq(all_choices[1], LevelLoader.LEVEL_01, "en 'todos', el primero es el Clasico")
	assert_eq(all_choices[all_choices.size() - 1], LevelLoader.LEVEL_TEST)
	assert_eq(LevelPicker.step_choice(LevelPicker.RANDOM, 1, false, WOODS), woods[0])
	assert_eq(LevelPicker.step_choice(woods[woods.size() - 1], 1, false, WOODS), LevelPicker.RANDOM)
	assert_eq(LevelPicker.step_choice(LevelLoader.LEVEL_03, 1, false, WOODS), LevelPicker.RANDOM)
	assert_eq(LevelPicker.get_choice_name(LevelPicker.RANDOM, WOODS), "Aleatorio")
	assert_eq(LevelPicker.get_choice_name(LevelPicker.RANDOM, LevelPicker.THEME_ORDER), "En orden")
	assert_eq(
		LevelPicker.get_choice_name(woods[0], WOODS),
		LevelCatalog.get_def(woods[0]).display_name,
	)
	assert_true(LevelPicker.is_in_theme(woods[0], WOODS))
	assert_false(LevelPicker.is_in_theme(woods[0], HALLOWEEN))
	assert_true(LevelPicker.is_in_theme(woods[0], LevelPicker.THEME_ALL))

# --- El mensaje ---


func test_lobby_options_message_carries_list_and_excluded_themes() -> void:
	for theme: int in [
		LevelPicker.THEME_ALL,
		LevelPicker.THEME_ORDER,
		CLASSIC,
		WOODS,
		LevelTheme.Id.BOSS,
	]:
		for excluded: int in [0, 1, 1 << HALLOWEEN, LevelPicker.get_theme_mask()]:
			var data: PackedByteArray = Protocol.encode_lobby_options(151, false, theme, excluded)
			assert_eq(data.size(), Protocol.LOBBY_OPTIONS_BYTES)
			var decoded: Protocol.LobbyOptionsData = Protocol.decode_lobby_options(data)
			assert_true(decoded.valid)
			assert_eq(decoded.level_choice, 151)
			assert_false(decoded.abilities_enabled)
			assert_eq(decoded.theme_choice, theme)
			assert_eq(decoded.excluded_themes, excluded)
	var plain: Protocol.LobbyOptionsData = Protocol.decode_lobby_options(
		Protocol.encode_lobby_options(LevelPicker.RANDOM)
	)
	assert_eq(plain.level_choice, LevelPicker.RANDOM)
	assert_eq(plain.theme_choice, LevelPicker.THEME_ALL, "sin decir nada: todos al azar")
	assert_eq(plain.excluded_themes, 0)
	assert_true(plain.abilities_enabled)
	assert_eq(
		Protocol.encode_lobby_options(3, true, WOODS, 0x0201),
		PackedByteArray([3, 0, 1, 0x01, 0x02]),
		"nivel, marcas, lista y temas excluidos (u16, byte bajo primero)",
	)

# --- LobbyOptions ---


func test_starts_at_all_random_with_nothing_excluded() -> void:
	assert_eq(_options.theme_choice, LevelPicker.THEME_ALL)
	assert_eq(_options.level_choice, LevelPicker.RANDOM)
	assert_eq(_options.excluded_themes, 0)
	assert_eq(_options.get_theme_choice_name(), "Todos")
	assert_eq(_options.get_level_choice_name(), "Aleatorio")


func test_the_local_host_changes_the_list() -> void:
	_options.request_set_theme_choice(WOODS)
	assert_eq(_options.theme_choice, WOODS, "en local se aplica en el acto")
	assert_eq(_options.get_theme_choice_name(), "Bosque")
	assert_eq(_changes, 1)
	_options.request_set_theme_choice(WOODS)
	assert_eq(_changes, 1, "pedir lo que ya hay no avisa de nada")
	var woods: PackedInt32Array = LevelCatalog.get_theme_levels(WOODS)
	for index: int in 20:
		assert_true(woods.has(_options.host_pick_level()), "al azar dentro del tema")
	# Un mapa concreto del tema se conserva al volver a "todos"; al pasar a otro tema, no.
	_options.request_set_level_choice(woods[2])
	_options.request_set_theme_choice(LevelPicker.THEME_ALL)
	assert_eq(_options.level_choice, woods[2])
	assert_eq(_options.host_pick_level(), woods[2])
	_options.request_set_theme_choice(HALLOWEEN)
	assert_eq(_options.level_choice, LevelPicker.RANDOM, "ese mapa no es de Halloween")
	assert_eq(LevelTheme.get_of_level(_options.host_pick_level()), HALLOWEEN)
	assert_eq(_denied.size(), 0)


func test_stepping_the_list_walks_all_order_and_themes() -> void:
	var lists: PackedInt32Array = LevelPicker.get_theme_choices()
	var names: PackedStringArray = PackedStringArray()
	for index: int in lists.size():
		_options.request_step_theme(1)
		assert_eq(_options.theme_choice, lists[(index + 1) % lists.size()])
		names.append(_options.get_theme_choice_name())
	gut.p("listas: %s" % " > ".join(names))
	assert_eq(names[0], "En orden")
	assert_eq(names[1], "Clasico")
	assert_true(names.has("Bosque"))
	assert_true(names.has("Halloween"))
	assert_eq(names[names.size() - 1], "Todos", "da la vuelta")
	_options.request_step_theme(-1)
	assert_eq(_options.theme_choice, lists[lists.size() - 1])
	_options.request_step_theme(1)
	_options.request_step_theme(1)
	assert_eq(_options.theme_choice, LevelPicker.THEME_ORDER)
	assert_eq(_options.get_level_choice_name(), "En orden")
	var all: PackedInt32Array = LevelCatalog.get_playable_ids()
	for index: int in 3:
		assert_eq(_options.host_pick_level(), all[index], "en orden, desde el primero")


func test_stepping_the_map_walks_the_theme_and_then_leaves_it_out() -> void:
	_options.request_set_theme_choice(WOODS)
	var woods: PackedInt32Array = LevelCatalog.get_theme_levels(WOODS)
	for index: int in woods.size():
		_options.request_step_map()
		assert_eq(_options.level_choice, woods[index])
		assert_false(_options.is_theme_excluded(WOODS))
	# Despues del ultimo mapa: el tema queda fuera.
	_options.request_step_map()
	assert_eq(_options.level_choice, LevelPicker.RANDOM)
	assert_true(_options.is_theme_excluded(WOODS))
	assert_eq(_options.get_level_choice_name(), "Fuera")
	assert_eq(_options.excluded_themes, 1 << WOODS)
	# Con el tema fuera se juega "todos menos ese", se mire la lista que se mire.
	for index: int in 30:
		assert_ne(LevelTheme.get_of_level(_options.host_pick_level()), WOODS)
	_options.request_set_theme_choice(LevelPicker.THEME_ALL)
	assert_eq(_options.get_level_choice_name(), "Aleatorio")
	for index: int in 30:
		assert_ne(LevelTheme.get_of_level(_options.host_pick_level()), WOODS)
	# En "todos", la caja recorre todos los mapas (no hay "fuera").
	_options.request_step_map()
	assert_eq(_options.level_choice, LevelLoader.LEVEL_01)
	_options.request_set_level_choice(LevelPicker.RANDOM)
	# Otro golpe con el tema excluido delante lo vuelve a meter.
	_options.request_set_theme_choice(WOODS)
	assert_eq(_options.get_level_choice_name(), "Fuera")
	_options.request_step_map()
	assert_false(_options.is_theme_excluded(WOODS))
	assert_eq(_options.level_choice, LevelPicker.RANDOM)
	assert_eq(_options.get_level_choice_name(), "Aleatorio")
	assert_eq(_options.excluded_themes, 0)


func test_excluding_themes_by_hand() -> void:
	for theme: int in LevelTheme.COUNT:
		if theme != WOODS:
			_options.request_set_theme_excluded(theme, true)
	assert_eq(_options.excluded_themes, _all_but(WOODS))
	assert_true(_options.is_theme_excluded(HALLOWEEN))
	assert_false(_options.is_theme_excluded(WOODS))
	for index: int in 30:
		assert_eq(LevelTheme.get_of_level(_options.host_pick_level()), WOODS)
	_options.request_set_theme_excluded(HALLOWEEN, false)
	assert_eq(_options.excluded_themes, _all_but(WOODS) & ~(1 << HALLOWEEN))
	assert_false(_options.is_theme_excluded(HALLOWEEN))
	var before: int = _options.excluded_themes
	_options.request_set_theme_excluded(LevelTheme.COUNT, true)
	assert_eq(_options.excluded_themes, before, "ese tema no existe")
	assert_eq(_denied.size(), 0)


func test_bad_lists_and_other_peers_are_denied() -> void:
	NetManager.send_request(
		Protocol.Request.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(LevelPicker.RANDOM, true, LevelTheme.COUNT, 0),
	)
	assert_eq(_denied.size(), 1, "esa lista no existe")
	NetManager.send_request(
		Protocol.Request.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(LevelPicker.RANDOM, true, WOODS, 1 << LevelTheme.COUNT),
	)
	assert_eq(_denied.size(), 2, "ese tema excluido no existe")
	assert_eq(_changes, 0)
	NetManager.mode = NetManager.Mode.HOSTING
	NetManager.request_received.emit(
		REMOTE,
		Protocol.Request.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(LevelPicker.RANDOM, true, WOODS, 0),
	)
	assert_eq(_options.theme_choice, LevelPicker.THEME_ALL, "un cliente no cambia la lista")
	assert_eq(_options.get_denied_count(), 3)
	assert_eq(_changes, 0)


func test_a_net_session_resets_list_and_excluded_themes() -> void:
	_options.request_set_theme_choice(WOODS)
	_options.request_set_theme_excluded(CLASSIC, true)
	NetManager.session_started.emit(NetManager.Mode.HOSTING)
	assert_eq(_options.theme_choice, WOODS, "al hostear se conserva lo elegido")
	assert_eq(_options.excluded_themes, 1 << CLASSIC)
	NetManager.session_started.emit(NetManager.Mode.CLIENT)
	assert_eq(_options.theme_choice, LevelPicker.THEME_ALL, "en la sesion de otro manda el host")
	assert_eq(_options.excluded_themes, 0)
	# Lo que dice el host llega en el evento y se aplica entero.
	NetManager.event_received.emit(
		0,
		Protocol.Event.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(LevelPicker.RANDOM, true, HALLOWEEN, 1 << WOODS),
	)
	assert_eq(_options.theme_choice, HALLOWEEN)
	assert_eq(_options.excluded_themes, 1 << WOODS)
	NetManager.session_ended.emit(NetManager.REASON_LEFT)
	assert_eq(_options.theme_choice, LevelPicker.THEME_ALL)
	assert_eq(_options.excluded_themes, 0)

# --- RoundFlow: cada ronda, el mapa que diga la regla ---


func test_each_round_of_a_match_loads_the_next_map_of_the_rule() -> void:
	var root: Node = Node.new()
	root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	root.add_child(world)
	for slot: String in ["LevelSlot", "Players"]:
		var node: Node2D = Node2D.new()
		node.name = slot
		world.add_child(node)
	var spawner: SpawnManager = SpawnManager.new()
	spawner.name = "SpawnManager"
	root.add_child(spawner)
	var loader: LevelLoader = LevelLoader.new()
	loader.name = "LevelLoader"
	root.add_child(loader)
	var flow: RoundFlow = RoundFlow.new()
	flow.name = "RoundFlow"
	root.add_child(flow)
	add_child_autofree(root)
	flow.round_end_ms = 0
	flow.match_end_ms = 600000
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 0)
	PlayerRegistry.host_set_ready(0, true)
	PlayerRegistry.host_set_ready(1, true)
	# En orden y sin el clasico: los mapas de datos, uno por ronda.
	_options.request_set_theme_choice(LevelPicker.THEME_ORDER)
	_options.request_set_theme_excluded(CLASSIC, true)
	var maps: PackedInt32Array = LevelCatalog.get_map_ids()
	var rounds: int = 4
	flow.rounds_per_match = rounds
	assert_true(flow.host_start_match(_options.host_pick_level(), _options.host_pick_level))
	var played: PackedInt32Array = PackedInt32Array()
	for round_index: int in rounds:
		await wait_physics_frames(3)
		assert_eq(MatchState.phase, MatchState.Phase.COUNTDOWN, "ronda %d" % (round_index + 1))
		assert_eq(MatchState.round_number, round_index + 1)
		played.append(MatchState.level_id)
		assert_eq(loader.get_level_id(), MatchState.level_id, "el nivel cargado es el anunciado")
		assert_eq(
			loader.get_level().display_name,
			LevelCatalog.get_def(MatchState.level_id).display_name,
		)
		MatchState.host_announce(
			MatchState.Phase.PLAYING,
			MatchState.round_number,
			MatchState.level_id,
			MatchState.start_time_ms,
		)
		flow.host_end_round(0)
	assert_eq(played, maps.slice(0, rounds), "cada ronda, el siguiente de la lista")
	await wait_physics_frames(3)
	assert_eq(MatchState.phase, MatchState.Phase.MATCH_END)
	# La partida siguiente sigue por donde iba la lista.
	assert_eq(_options.host_pick_level(), maps[rounds])


func _on_changed() -> void:
	_changes += 1


func _on_denied(request_kind: int) -> void:
	_denied.append(request_kind)


## Mascara que deja fuera todos los temas menos `theme` (valga lo que valga el catalogo de hoy).
func _all_but(theme: int) -> int:
	return LevelPicker.get_theme_mask() & ~(1 << theme)
