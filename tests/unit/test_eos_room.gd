extends GutTest
## Partidas por internet sin red (sub-fase 11c): los codigos de las salas, que sin credenciales ni login no se
## toca EOS, que el transporte de EOS no crea peers sin login y que NetManager vuelve a ENet si falla, y el
## recuadro del codigo. Crear y unirse de verdad lo prueba Erick con dos PCs en redes distintas.

const ENET_NAME: String = "ENet (IP directa)"


func after_each() -> void:
	NetManager.use_transport(null)


func test_codes_use_only_the_unambiguous_alphabet() -> void:
	var bytes: PackedByteArray = PackedByteArray([0, 1, 31, 32, 255, 100])
	var code: String = EosRoom.make_code(bytes)
	assert_eq(code.length(), EosRoom.CODE_LENGTH)
	assert_eq(code, "AB9A9E", "cada byte, modulo 32, es una letra del alfabeto")
	for character: String in EosRoom.CODE_ALPHABET:
		assert_false(character in ["0", "O", "1", "I"], "el alfabeto no tiene %s" % character)
	for attempt: int in 20:
		var fresh: String = EosRoom.new_code()
		assert_eq(EosRoom.normalize_code(fresh), fresh, "un codigo nuevo es valido: %s" % fresh)


func test_typed_codes_are_cleaned_or_refused() -> void:
	assert_eq(EosRoom.normalize_code("k7q3xm"), "K7Q3XM", "en minusculas")
	assert_eq(EosRoom.normalize_code("  K7Q-3XM "), "K7Q3XM", "con espacios y guion")
	assert_eq(EosRoom.normalize_code("SSB-K7Q3XM"), "K7Q3XM", "el id entero de la sala")
	assert_eq(EosRoom.normalize_code("K7Q3X"), "", "corto")
	assert_eq(EosRoom.normalize_code("K7Q3XMM"), "", "largo")
	assert_eq(EosRoom.normalize_code("K7Q3X0"), "", "con un cero")
	assert_eq(EosRoom.normalize_code("KOQ3XM"), "", "con una O")
	assert_eq(EosRoom.normalize_code(""), "", "vacio")
	assert_eq(EosRoom.lobby_id_for("K7Q3XM"), "SSB-K7Q3XM")


func test_a_bad_code_fails_without_touching_eos() -> void:
	var room: EosRoom = EosRoom.new()
	add_child_autofree(room)
	watch_signals(room)
	room.find("??", "PRUEBA")
	assert_signal_emitted_with_parameters(room, "failed", [EosRoom.TEXT_BAD_CODE])
	assert_eq(room.step, EosRoom.Step.IDLE)
	assert_eq(room.service.state, EosService.State.IDLE, "ni siquiera intenta entrar en EOS")


func test_without_credentials_hosting_fails_cleanly() -> void:
	var room: EosRoom = EosRoom.new()
	room.service.credentials_path = "res://data/eos/no_existe.cfg"
	add_child_autofree(room)
	watch_signals(room)
	room.host("PRUEBA")
	assert_signal_emitted_with_parameters(room, "failed", [EosRoom.TEXT_NO_CREDENTIALS])
	assert_eq(room.step, EosRoom.Step.IDLE)
	assert_eq(room.code, "")
	room.find("K7Q3XM", "PRUEBA")
	assert_signal_emit_count(room, "failed", 2, "unirse tambien falla, sin quedarse a medias")


func test_the_eos_transport_needs_a_login() -> void:
	assert_true(EosTransport.is_available(), "el peer de EOSG existe")
	var transport: EosTransport = EosTransport.new()
	assert_null(transport.create_host(0, "*", 3), "sin jugador de EOS no hay servidor")
	assert_null(transport.create_client("algun_id", 0), "ni cliente")
	assert_null(EosTransport.new("yo").create_client("  ", 0), "sin a quien conectarse, tampoco")
	assert_eq(transport.get_display_name(), "EOS")


func test_net_manager_goes_back_to_enet_when_eos_cannot_start() -> void:
	assert_eq(NetManager.mode, NetManager.Mode.OFFLINE)
	assert_eq(NetManager.use_transport(EosTransport.new()), OK)
	assert_eq(NetManager.get_transport_name(), "EOS")
	assert_eq(NetManager.host(), ERR_CANT_CREATE, "sin login no se puede hostear por EOS")
	assert_eq(NetManager.mode, NetManager.Mode.OFFLINE)
	assert_eq(NetManager.get_transport_name(), ENET_NAME, "la siguiente sesion vuelve a ser por IP")


func test_the_code_box_cleans_the_code_and_refuses_bad_ones() -> void:
	var overlay: CodeOverlay = CodeOverlay.new()
	add_child_autofree(overlay)
	watch_signals(overlay)
	overlay.open()
	assert_true(overlay.is_open())
	overlay.set_code_text("k7q-3xm")
	overlay.confirm_join()
	assert_signal_emitted_with_parameters(overlay, "join_requested", ["K7Q3XM"])
	assert_false(overlay.is_open(), "se cierra al unirse")
	overlay.open()
	overlay.set_code_text("hola")
	overlay.confirm_join()
	assert_signal_emit_count(overlay, "join_requested", 1, "un codigo malo no se acepta")
	assert_true(overlay.is_open(), "y el recuadro sigue abierto")
	assert_eq(overlay.get_note(), CodeOverlay.TEXT_BAD_CODE)
	overlay.request_host()
	assert_signal_emitted(overlay, "host_requested")
	assert_false(overlay.is_open())
	overlay.open()
	overlay.cancel()
	assert_signal_emitted(overlay, "cancelled")
