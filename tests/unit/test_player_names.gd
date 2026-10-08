extends GutTest
## Nombres de jugador: como se limpian (PlayerNames), como viajan (Protocol y la tabla del registro),
## quien los puede poner (PlayerRegistry, en partida local: este proceso hace de host), donde se
## guardan (Settings) y la corona en MatchState.

const HOST: int = 1
const REMOTE: int = 77

var _path: String = ""
var _crowns: Array[int] = []
var _denied: Array[int] = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	MatchState.host_announce_crown(MatchState.NO_WINNER)
	# Los archivos de prueba van a .out/tests/settings/ (nunca a la carpeta del usuario).
	var folder: String = ProjectSettings.globalize_path("res://").path_join(".out/tests/settings")
	DirAccess.make_dir_recursive_absolute(folder)
	_path = folder.path_join("names_%d.cfg" % Time.get_ticks_usec())
	Settings.use_memory()
	_crowns.clear()
	_denied.clear()
	MatchState.crown_changed.connect(_on_crown_changed)
	PlayerRegistry.request_denied.connect(_on_denied)


func after_each() -> void:
	MatchState.crown_changed.disconnect(_on_crown_changed)
	PlayerRegistry.request_denied.disconnect(_on_denied)
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	MatchState.host_announce_crown(MatchState.NO_WINNER)
	PlayerRegistry.host_clear()
	Settings.use_memory()
	if FileAccess.file_exists(_path):
		DirAccess.remove_absolute(_path)

# --- Limpieza ---


func test_plain_names_stay_as_they_are() -> void:
	assert_eq(PlayerNames.sanitize("Ana"), "Ana")
	assert_eq(PlayerNames.sanitize("Jose Luis"), "Jose Luis")
	assert_eq(PlayerNames.sanitize("Ñandú_99!"), "Ñandú_99!")
	assert_eq(PlayerNames.sanitize(""), "")


func test_names_are_cut_at_sixteen_characters() -> void:
	assert_eq(PlayerNames.MAX_LENGTH, 16)
	assert_eq(PlayerNames.sanitize("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmn"), "ABCDEFGHIJKLMNOP")
	assert_eq(PlayerNames.sanitize("ABCDEFGHIJKLMNOP"), "ABCDEFGHIJKLMNOP", "16 justos caben")
	assert_eq(PlayerNames.sanitize("ññññññññññññññññññññ").length(), 16, "cuenta letras, no bytes")
	assert_eq(PlayerNames.sanitize("ABCDEFGHIJKLMNO PQR"), "ABCDEFGHIJKLMNO", "no acaba en espacio")


func test_spaces_are_trimmed_and_collapsed() -> void:
	assert_eq(PlayerNames.sanitize("   Ana   "), "Ana")
	assert_eq(PlayerNames.sanitize("Ana     Maria"), "Ana Maria")
	assert_eq(PlayerNames.sanitize(" \t\n "), "")
	assert_eq(PlayerNames.sanitize("Ana\u00a0\u3000Maria"), "Ana Maria", "espacios de otros anchos")


func test_control_and_invisible_characters_are_removed() -> void:
	assert_eq(PlayerNames.sanitize("  Ka\tte\u0007 \n Li  "), "Ka te Li")
	assert_eq(PlayerNames.sanitize("A\u0001B\u001fC\u007fD\u0085E"), "ABCD E")
	assert_eq(PlayerNames.sanitize("Ze\u200bro\u202e\ufeff"), "Zero", "ancho cero y de formato")
	assert_eq(PlayerNames.sanitize("\u0001\u0002\u0003"), "")


func test_cleaning_twice_changes_nothing() -> void:
	for text: String in [
		"  Ka\tte\u0007 \n Li  ",
		"ABCDEFGHIJKLMNOPQRSTUVWXYZ",
		"a  b   c",
		"Ñandú",
		"",
	]:
		var once: String = PlayerNames.sanitize(text)
		assert_eq(PlayerNames.sanitize(once), once, "'%s'" % once)
		assert_lte(once.length(), PlayerNames.MAX_LENGTH)
		assert_lte(once.to_utf8_buffer().size(), PlayerNames.MAX_BYTES)


func test_default_and_display_names() -> void:
	assert_eq(PlayerNames.get_default(0), "Jugador 1")
	assert_eq(PlayerNames.get_default(3), "Jugador 4")
	assert_eq(PlayerNames.get_display(2, ""), "Jugador 3")
	assert_eq(PlayerNames.get_display(2, "Ana"), "Ana")


func test_utf8_is_checked_before_decoding() -> void:
	assert_true(PlayerNames.is_valid_utf8("Ñandú ✓ 😀".to_utf8_buffer()))
	assert_true(PlayerNames.is_valid_utf8(PackedByteArray()))
	assert_false(PlayerNames.is_valid_utf8(PackedByteArray([0x41, 0xFF])), "byte imposible")
	assert_false(PlayerNames.is_valid_utf8(PackedByteArray([0xC3])), "secuencia cortada")
	assert_false(PlayerNames.is_valid_utf8(PackedByteArray([0xC0, 0x80])), "mas larga de la cuenta")
	assert_false(PlayerNames.is_valid_utf8(PackedByteArray([0xED, 0xA0, 0x80])), "mitad de par")
	assert_false(
		PlayerNames.is_valid_utf8(PackedByteArray([0xF4, 0x90, 0x80, 0x80])),
		"fuera de Unicode",
	)
	assert_false(PlayerNames.is_valid_utf8(PackedByteArray([0x41, 0x00, 0x42])), "con un cero")
	assert_eq(PlayerNames.from_utf8("  Ana ".to_utf8_buffer()), "Ana")
	assert_eq(PlayerNames.from_utf8(PackedByteArray([0x41, 0xFF, 0x42])), "", "roto: sin nombre")

# --- Mensajes ---


func test_new_messages_use_their_reserved_numbers() -> void:
	assert_eq(Protocol.Request.SET_NAME, 71)
	assert_eq(Protocol.Event.CROWN, 73)


func test_set_name_round_trip_cleans_the_name() -> void:
	var data: PackedByteArray = Protocol.encode_set_name(2, "  Ka\tte\u0007 \n Li  ")
	var back: Protocol.PlayerName = Protocol.decode_set_name(data)
	assert_true(back.valid)
	assert_eq(back.player_id, 2)
	assert_eq(back.name, "Ka te Li")
	back = Protocol.decode_set_name(Protocol.encode_set_name(0, ""))
	assert_true(back.valid, "sin nombre vale: es volver al de por defecto")
	assert_eq(back.name, "")


func test_set_name_rejects_bad_data() -> void:
	assert_false(Protocol.decode_set_name(PackedByteArray()).valid)
	assert_false(Protocol.decode_set_name(Protocol.encode_set_name(4, "Ana")).valid, "jugador imposible")
	var huge: String = "x".repeat(Protocol.MAX_NAME_REQUEST_BYTES + 1)
	assert_false(Protocol.decode_set_name(Protocol.encode_set_name(0, huge)).valid, "demasiado largo")
	var broken: PackedByteArray = PackedByteArray([0, 0x41, 0xFF])
	assert_true(Protocol.decode_set_name(broken).valid)
	assert_eq(Protocol.decode_set_name(broken).name, "", "UTF-8 roto: sin nombre")


func test_crown_round_trip() -> void:
	assert_eq(Protocol.decode_crown(Protocol.encode_crown(2)).player_id, 2)
	assert_eq(Protocol.decode_crown(Protocol.encode_crown(-1)).player_id, -1)
	assert_true(Protocol.decode_crown(Protocol.encode_crown(-1)).valid)
	assert_false(Protocol.decode_crown(PackedByteArray([9])).valid)
	assert_false(Protocol.decode_crown(PackedByteArray()).valid)


func test_registry_without_names_keeps_its_size() -> void:
	var slots: Array[Protocol.PlayerSlot] = _make_table()
	var data: PackedByteArray = Protocol.encode_registry(slots)
	assert_eq(data.size(), Protocol.MAX_PLAYERS * Protocol.REGISTRY_SLOT_BYTES)
	assert_eq(Protocol.decode_registry(data)[0].name, "")


func test_registry_carries_names_after_the_table() -> void:
	var slots: Array[Protocol.PlayerSlot] = _make_table()
	slots[0].name = "Ana"
	slots[2].name = "Ñandú"
	var data: PackedByteArray = Protocol.encode_registry(slots)
	var names_bytes: int = 4 + "Ana".to_utf8_buffer().size() + "Ñandú".to_utf8_buffer().size()
	assert_eq(data.size(), Protocol.MAX_PLAYERS * Protocol.REGISTRY_SLOT_BYTES + names_bytes)
	var back: Array[Protocol.PlayerSlot] = Protocol.decode_registry(data)
	assert_eq(back.size(), Protocol.MAX_PLAYERS)
	assert_eq(back[0].name, "Ana")
	assert_eq(back[1].name, "")
	assert_eq(back[2].name, "Ñandú")
	assert_eq(back[0].peer_id, slots[0].peer_id, "lo de siempre sigue en su sitio")
	assert_eq(back[2].color_id, slots[2].color_id)


func test_registry_cleans_names_on_both_ends() -> void:
	var slots: Array[Protocol.PlayerSlot] = _make_table()
	slots[0].name = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmn"
	slots[3].name = "fantasma"
	var back: Array[Protocol.PlayerSlot] = Protocol.decode_registry(Protocol.encode_registry(slots))
	assert_eq(back[0].name, "ABCDEFGHIJKLMNOP", "recortado al enviar")
	assert_eq(back[3].name, "", "un hueco vacio no tiene nombre")
	# Un bloque de nombres hecho a mano con un nombre sin limpiar: se limpia al leerlo.
	var data: PackedByteArray = Protocol.encode_registry(_make_table())
	var raw: PackedByteArray = "  Ka\tte ".to_utf8_buffer()
	data.append(raw.size())
	data.append_array(raw)
	data.append_array(PackedByteArray([0, 0, 0]))
	assert_eq(Protocol.decode_registry(data)[0].name, "Ka te")


func test_registry_rejects_a_names_block_that_does_not_add_up() -> void:
	var slots: Array[Protocol.PlayerSlot] = _make_table()
	slots[0].name = "Ana"
	var data: PackedByteArray = Protocol.encode_registry(slots)
	assert_eq(Protocol.decode_registry(data.slice(0, data.size() - 1)).size(), 0, "le falta un byte")
	var longer: PackedByteArray = data.duplicate()
	longer.append(0)
	assert_eq(Protocol.decode_registry(longer).size(), 0, "le sobra un byte")
	var lying: PackedByteArray = data.duplicate()
	lying[Protocol.MAX_PLAYERS * Protocol.REGISTRY_SLOT_BYTES] = 200
	assert_eq(Protocol.decode_registry(lying).size(), 0, "longitud imposible")

# --- Registro ---


func test_players_are_called_jugador_n_by_default() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE, 0, 1)
	assert_eq(PlayerRegistry.get_player_name(0), "Jugador 1")
	assert_eq(PlayerRegistry.get_player_name(1), "Jugador 2")
	assert_eq(PlayerRegistry.get_stored_name(0), "")
	assert_eq(PlayerRegistry.get_player_name(3), "", "hueco vacio")
	assert_eq(PlayerRegistry.describe_names(), "0:Jugador 1 1:Jugador 2")


func test_owner_can_name_its_player_in_the_lobby() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE, 0, 1)
	_ask(REMOTE, 1, "Zoe")
	assert_eq(PlayerRegistry.get_player_name(1), "Zoe")
	assert_eq(PlayerRegistry.get_player_name(0), "Jugador 1")
	_ask(HOST, 0, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmn")
	assert_eq(PlayerRegistry.get_player_name(0), "ABCDEFGHIJKLMNOP", "el host lo recorta")
	_ask(HOST, 0, "  Ka\tte\u0007 \n Li  ")
	assert_eq(PlayerRegistry.get_player_name(0), "Ka te Li", "y lo limpia")
	_ask(HOST, 0, "   ")
	assert_eq(PlayerRegistry.get_player_name(0), "Jugador 1", "vacio: vuelve al de por defecto")
	assert_eq(_denied.size(), 0)


func test_naming_someone_elses_player_is_denied() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(REMOTE, 0, 1)
	_ask(REMOTE, 0, "Intruso")
	assert_eq(PlayerRegistry.get_player_name(0), "Jugador 1")
	_ask(HOST, 3, "Nadie")
	assert_eq(PlayerRegistry.describe_names(), "0:Jugador 1 1:Jugador 2")


func test_naming_outside_the_lobby_is_denied() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0)
	_ask(HOST, 0, "Tarde")
	assert_eq(PlayerRegistry.get_player_name(0), "Jugador 1")
	assert_eq(_denied, [int(Protocol.Request.SET_NAME)])


func test_name_goes_away_with_the_player() -> void:
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_set_name(0, "Ana")
	PlayerRegistry.host_remove_player(0)
	PlayerRegistry.host_add_player(REMOTE, 0, 0)
	assert_eq(
		PlayerRegistry.get_player_name(0),
		"Jugador 1",
		"quien ocupa su hueco no hereda el nombre",
	)
	assert_false(PlayerRegistry.host_set_name(2, "Nadie"), "no existe")

# --- Ajustes ---


func test_player_name_setting_is_cleaned_and_announced() -> void:
	var keys: Array[StringName] = []
	var listener: Callable = func(key: StringName) -> void:
		keys.append(key)
	Settings.events.changed.connect(listener)
	assert_eq(Settings.get_player_name(), "")
	Settings.set_player_name("  ABCDEFGHIJKLMNOPQRSTUVWXYZ  ")
	assert_eq(Settings.get_player_name(), "ABCDEFGHIJKLMNOP")
	Settings.set_player_name("ABCDEFGHIJKLMNOP")
	Settings.events.changed.disconnect(listener)
	assert_eq(keys, [Settings.PLAYER_NAME], "avisa una vez; el mismo nombre otra vez, no")


func test_player_name_survives_save_and_reread() -> void:
	Settings.boot(_path)
	Settings.set_player_name("Ñandú 2")
	Settings.set_value(Settings.SFX_VOLUME, 35)
	assert_eq(Settings.save(), OK)
	var text: String = FileAccess.get_file_as_string(_path)
	assert_true(text.contains("name_hex="), "el nombre va en hexadecimal: %s" % text)
	assert_false(text.contains("Ñ"), "el archivo sigue siendo ASCII")
	Settings.set_player_name("otro")
	Settings.reread()
	assert_eq(Settings.get_player_name(), "Ñandú 2")
	assert_eq(Settings.get_sfx_volume(), 35, "lo demas se lee igual")


func test_missing_or_broken_name_is_just_no_name() -> void:
	Settings.boot(_path)
	assert_eq(Settings.save(), OK)
	Settings.reread()
	assert_eq(Settings.get_player_name(), "", "sin nombre no se escribe nada")
	assert_false(FileAccess.get_file_as_string(_path).contains("name_hex"))
	assert_eq(Settings.decode_name_hex("416e61"), "Ana")
	assert_eq(Settings.decode_name_hex("416e6"), "", "cifras sueltas")
	assert_eq(Settings.decode_name_hex("41ff42"), "", "UTF-8 roto")
	assert_eq(Settings.decode_name_hex("zz"), "")
	assert_eq(Settings.decode_name_hex(12), "")
	assert_eq(Settings.decode_name_hex(""), "")


func test_local_wish_comes_from_the_settings() -> void:
	Settings.set_player_name("Ana")
	if not CmdArgs.has_flag(PlayerNames.ARG_NAME):
		assert_eq(PlayerNames.get_local_wish(), "Ana")
	Settings.set_player_name("")
	if not CmdArgs.has_flag(PlayerNames.ARG_NAME):
		assert_eq(PlayerNames.get_local_wish(), "")

# --- Pantalla de opciones ---


func test_options_screen_has_a_name_field_that_cleans_what_is_typed() -> void:
	var options: Options = Options.new()
	add_child_autofree(options)
	var changed: Array[StringName] = []
	options.value_changed.connect(
		func(key: StringName) -> void:
			changed.append(key),
	)
	options.open()
	assert_eq(options.get_name_text(), "", "sin nombre guardado, vacio")
	options.type_name("  Ana   Maria  ")
	assert_eq(Settings.get_player_name(), "Ana Maria")
	assert_eq(changed, [Settings.PLAYER_NAME])
	options.type_name("Ana Maria")
	assert_eq(changed.size(), 1, "el mismo nombre no es un cambio")
	options.dismiss()


func test_options_screen_shows_the_saved_name_and_keeps_the_rows_as_they_were() -> void:
	Settings.set_player_name("Zoe")
	var options: Options = Options.new()
	add_child_autofree(options)
	options.open()
	assert_eq(options.get_name_text(), "Zoe")
	assert_eq(
		options.get_row_keys().size(),
		Settings.KEYS.size() + 3,
		"el nombre no es una fila mas",
	)
	assert_eq(options.get_focused_row_count(), 1, "el foco sigue en la lista")
	options.dismiss()

# --- Corona ---


func test_nobody_wears_the_crown_at_first() -> void:
	assert_eq(MatchState.crown_player_id, MatchState.NO_WINNER)
	assert_false(MatchState.has_crown(0))
	assert_false(MatchState.has_crown(-1), "nadie no es un jugador")


func test_crown_event_moves_it_and_signals_once() -> void:
	MatchState.host_announce_crown(2)
	assert_true(MatchState.has_crown(2))
	assert_false(MatchState.has_crown(1))
	MatchState.host_announce_crown(2)
	MatchState.host_announce_crown(MatchState.NO_WINNER)
	assert_eq(_crowns, [2, -1])


func test_crown_stays_through_the_lobby_and_the_next_match() -> void:
	MatchState.host_announce_crown(1)
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	assert_true(MatchState.has_crown(1), "en el lobby se luce")
	MatchState.host_announce(MatchState.Phase.LOADING, 1, 0)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, 0)
	assert_true(MatchState.has_crown(1), "y en la partida siguiente")


func test_crown_is_lost_when_the_session_ends() -> void:
	MatchState.host_announce_crown(1)
	NetManager.session_ended.emit(NetManager.REASON_LEFT)
	assert_eq(MatchState.crown_player_id, MatchState.NO_WINNER)


func test_a_client_cannot_move_the_crown() -> void:
	NetManager.mode = NetManager.Mode.CLIENT
	MatchState.host_announce_crown(3)
	NetManager.mode = NetManager.Mode.OFFLINE
	assert_eq(MatchState.crown_player_id, MatchState.NO_WINNER)

# --- Utilidades ---


func _make_table() -> Array[Protocol.PlayerSlot]:
	var slots: Array[Protocol.PlayerSlot] = []
	for player_id: int in Protocol.MAX_PLAYERS:
		var slot: Protocol.PlayerSlot = Protocol.PlayerSlot.new()
		slot.joined = player_id != 3
		slot.peer_id = 100 + player_id
		slot.local_index = player_id % 2
		slot.color_id = (player_id + 1) % Protocol.MAX_PLAYERS
		slots.append(slot)
	return slots


## Una peticion de nombre como si llegara de `sender`.
func _ask(sender: int, player_id: int, text: String) -> void:
	NetManager.request_received.emit(
		sender,
		Protocol.Request.SET_NAME,
		Protocol.encode_set_name(player_id, text),
	)


func _on_crown_changed(player_id: int) -> void:
	_crowns.append(player_id)


func _on_denied(kind: int) -> void:
	_denied.append(kind)
