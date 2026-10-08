extends GutTest


func test_hello_round_trip() -> void:
	var data: PackedByteArray = Protocol.encode_hello(7, "0.3.1")
	var hello: Protocol.Hello = Protocol.decode_hello(data)
	assert_true(hello.valid)
	assert_eq(hello.protocol, 7)
	assert_eq(hello.game_version, "0.3.1")


func test_welcome_round_trip() -> void:
	var data: PackedByteArray = Protocol.encode_welcome(Protocol.VERSION, "1.2.3-beta", 123456)
	var welcome: Protocol.Welcome = Protocol.decode_welcome(data)
	assert_true(welcome.valid)
	assert_eq(welcome.protocol, Protocol.VERSION)
	assert_eq(welcome.last_event_seq, 123456)
	assert_eq(welcome.game_version, "1.2.3-beta")


func test_empty_and_truncated_messages_are_invalid() -> void:
	assert_false(Protocol.decode_hello(PackedByteArray()).valid, "vacio")
	assert_false(Protocol.decode_welcome(PackedByteArray()).valid, "vacio")
	var hello: PackedByteArray = Protocol.encode_hello(1, "0.0.1")
	assert_false(Protocol.decode_hello(hello.slice(0, 3)).valid, "cortado en la cabecera")
	assert_false(Protocol.decode_hello(hello.slice(0, hello.size() - 2)).valid, "texto cortado")
	var welcome: PackedByteArray = Protocol.encode_welcome(1, "0.0.1", 9)
	assert_false(Protocol.decode_welcome(welcome.slice(0, welcome.size() - 1)).valid, "texto cortado")


func test_oversized_version_text_is_rejected() -> void:
	# Un mensaje que declara un texto mas largo de lo permitido no se intenta leer.
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(1)
	buffer.put_u32(100000)
	buffer.put_data("abc".to_utf8_buffer())
	assert_false(Protocol.decode_hello(buffer.data_array).valid)


func test_version_text_is_truncated_when_encoding() -> void:
	var long_text: String = "x".repeat(300)
	var hello: Protocol.Hello = Protocol.decode_hello(Protocol.encode_hello(1, long_text))
	assert_true(hello.valid)
	assert_eq(hello.game_version.length(), Protocol.MAX_VERSION_TEXT_BYTES)


func test_message_kinds_are_never_zero() -> void:
	# 0 se reserva para "sin tipo": un buffer vacio no debe confundirse con un mensaje valido.
	for kind: int in Protocol.Request.values():
		assert_gt(kind, 0)
	for kind: int in Protocol.Event.values():
		assert_gt(kind, 0)


func test_registry_round_trip() -> void:
	var slots: Array[Protocol.PlayerSlot] = []
	for player_id: int in Protocol.MAX_PLAYERS:
		slots.append(Protocol.PlayerSlot.new())
	slots[1].joined = true
	slots[1].peer_id = 1894732561
	slots[1].local_index = 2
	slots[1].color_id = 3
	slots[1].ready = true
	var data: PackedByteArray = Protocol.encode_registry(slots)
	assert_eq(data.size(), Protocol.MAX_PLAYERS * Protocol.REGISTRY_SLOT_BYTES)
	var decoded: Array[Protocol.PlayerSlot] = Protocol.decode_registry(data)
	assert_eq(decoded.size(), Protocol.MAX_PLAYERS)
	assert_false(decoded[0].joined)
	assert_true(decoded[1].joined)
	assert_eq(decoded[1].peer_id, 1894732561, "el peer_id ocupa 32 bits")
	assert_eq(decoded[1].local_index, 2)
	assert_eq(decoded[1].color_id, 3)
	assert_true(decoded[1].ready)
	assert_false(decoded[0].ready)
	assert_true(slots[1].duplicate().ready, "la copia conserva el listo")
	assert_eq(Protocol.decode_registry(data.slice(1)).size(), 0, "tamano incorrecto")


func test_spawn_player_round_trip() -> void:
	var data: PackedByteArray = Protocol.encode_spawn_player(3, 200, Vector2(-330.5, -240.25))
	assert_eq(data.size(), 10)
	var spawn: Protocol.SpawnPlayer = Protocol.decode_spawn_player(data)
	assert_true(spawn.valid)
	assert_eq(spawn.player_id, 3)
	assert_eq(spawn.life_id, 200)
	assert_eq(spawn.hip_position, Vector2(-330.5, -240.25))


func test_spawn_player_rejects_bad_data() -> void:
	var good: PackedByteArray = Protocol.encode_spawn_player(0, 0, Vector2.ZERO)
	assert_false(Protocol.decode_spawn_player(good.slice(0, 9)).valid, "cortado")
	var bad_player: PackedByteArray = Protocol.encode_spawn_player(
		Protocol.MAX_PLAYERS,
		0,
		Vector2.ZERO,
	)
	assert_false(Protocol.decode_spawn_player(bad_player).valid, "player_id fuera de rango")
	var not_finite: PackedByteArray = Protocol.encode_spawn_player(0, 0, Vector2(NAN, 0.0))
	assert_false(Protocol.decode_spawn_player(not_finite).valid, "posicion no finita")


func test_player_requests_round_trip_and_reject_bad_data() -> void:
	var add: Protocol.AddPlayer = Protocol.decode_add_player(Protocol.encode_add_player(2, 1))
	assert_true(add.valid)
	assert_eq(add.local_index, 2)
	assert_eq(add.color_preference, 1)
	assert_false(Protocol.decode_add_player(PackedByteArray([9, 0])).valid, "indice local fuera de rango")
	assert_false(Protocol.decode_add_player(PackedByteArray([0])).valid, "cortado")
	var target: Protocol.PlayerRef = Protocol.decode_player_ref(Protocol.encode_player_ref(3, 17))
	assert_true(target.valid)
	assert_eq(target.player_id, 3)
	assert_eq(target.life_id, 17)
	assert_false(Protocol.decode_player_ref(PackedByteArray([4, 0])).valid, "player_id fuera de rango")


func test_message_kinds_are_unique() -> void:
	# Dos mensajes con el mismo numero se confundirian al llegar (RESPAWN entro en la version 4).
	for kinds: Array in [Protocol.Request.values(), Protocol.Event.values()]:
		var seen: Dictionary[int, bool] = { }
		for kind: int in kinds:
			assert_false(seen.has(kind), "numero de mensaje repetido: %d" % kind)
			seen[kind] = true
	assert_true(Protocol.Request.values().has(Protocol.Request.RESPAWN))
	assert_gte(Protocol.VERSION, 4)


func test_match_phase_round_trip() -> void:
	var data: PackedByteArray = Protocol.encode_match_phase(2, 3, 0, 1, 4000123456)
	assert_eq(data.size(), Protocol.MATCH_PHASE_BYTES)
	var message: Protocol.MatchPhase = Protocol.decode_match_phase(data)
	assert_true(message.valid)
	assert_eq(message.phase, 2)
	assert_eq(message.round_number, 3)
	assert_eq(message.level_id, 0)
	assert_eq(message.winner_id, 1)
	assert_eq(message.start_time_ms, 4000123456, "la hora ocupa 32 bits sin signo")


func test_match_phase_carries_no_level_and_no_winner() -> void:
	var message: Protocol.MatchPhase = Protocol.decode_match_phase(
		Protocol.encode_match_phase(0, 0, -1, -1, 0),
	)
	assert_true(message.valid)
	assert_eq(message.level_id, -1)
	assert_eq(message.winner_id, -1)
	assert_eq(message.start_time_ms, 0)


func test_match_phase_rejects_bad_data() -> void:
	var good: PackedByteArray = Protocol.encode_match_phase(1, 1, 0, -1, 500)
	assert_false(Protocol.decode_match_phase(good.slice(0, 7)).valid, "cortado")
	assert_false(Protocol.decode_match_phase(PackedByteArray()).valid, "vacio")
	var bad_phase: PackedByteArray = Protocol.encode_match_phase(
		Protocol.MATCH_PHASE_COUNT,
		1,
		0,
		-1,
		0,
	)
	assert_false(Protocol.decode_match_phase(bad_phase).valid, "fase que no existe")
	var bad_winner: PackedByteArray = Protocol.encode_match_phase(4, 1, 0, Protocol.MAX_PLAYERS, 0)
	assert_false(Protocol.decode_match_phase(bad_winner).valid, "ganador fuera de rango")


func test_level_loaded_round_trip_and_rejects_bad_data() -> void:
	var report: Protocol.LevelLoaded = Protocol.decode_level_loaded(
		Protocol.encode_level_loaded(7, 3),
	)
	assert_true(report.valid)
	assert_eq(report.round_number, 7)
	assert_eq(report.level_id, 3)
	assert_false(Protocol.decode_level_loaded(PackedByteArray([1])).valid, "cortado")
	assert_false(Protocol.decode_level_loaded(PackedByteArray([1, 0, 0])).valid, "de mas")
	assert_false(
		Protocol.decode_level_loaded(PackedByteArray([1, Protocol.NONE_BYTE])).valid,
		"'ningun nivel' no es un nivel cargado",
	)


func test_goodbye_round_trip_and_rejects_bad_data() -> void:
	for reason: int in Protocol.Goodbye.values():
		assert_gt(reason, 0, "0 se reserva para 'datos que no valen'")
		assert_eq(Protocol.decode_goodbye(Protocol.encode_goodbye(reason)), reason)
	assert_eq(Protocol.decode_goodbye(PackedByteArray()), 0, "vacio")
	assert_eq(Protocol.decode_goodbye(PackedByteArray([1, 2])), 0, "de mas")


func test_player_value_round_trip_and_rejects_bad_data() -> void:
	var wish: Protocol.PlayerValue = Protocol.decode_player_value(
		Protocol.encode_player_value(2, 3),
		Protocol.MAX_PLAYERS,
	)
	assert_true(wish.valid)
	assert_eq(wish.player_id, 2)
	assert_eq(wish.value, 3)
	assert_false(Protocol.decode_player_value(PackedByteArray([0]), 4).valid, "cortado")
	assert_false(Protocol.decode_player_value(PackedByteArray([4, 0]), 4).valid, "jugador")
	assert_false(Protocol.decode_player_value(PackedByteArray([0, 4]), 4).valid, "color")
	assert_false(
		Protocol.decode_player_value(Protocol.encode_player_value(1, 2), 2).valid,
		"listo solo admite 0 o 1",
	)


func test_version_was_bumped_for_the_lobby() -> void:
	# SET_COLOR, SET_READY y el "listo" del registro entraron en la version 6.
	assert_gte(Protocol.VERSION, 6)
	assert_eq(Protocol.REGISTRY_SLOT_BYTES, 8)
	assert_true(Protocol.Request.values().has(Protocol.Request.SET_COLOR))
	assert_true(Protocol.Request.values().has(Protocol.Request.SET_READY))


func test_version_was_bumped_for_match_phases() -> void:
	# MATCH_PHASE, GOODBYE y LEVEL_LOADED entraron en la version 5.
	assert_gte(Protocol.VERSION, 5)
	assert_true(Protocol.Event.values().has(Protocol.Event.MATCH_PHASE))
	assert_true(Protocol.Event.values().has(Protocol.Event.GOODBYE))
	assert_true(Protocol.Request.values().has(Protocol.Request.LEVEL_LOADED))
