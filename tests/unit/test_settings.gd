extends GutTest
## Settings: valores por defecto, guardar y leer, archivos rotos y el volumen de los buses.
## Los archivos de prueba van a .out/tests/settings/ (nunca a la carpeta del usuario).

const DEFAULT_TEXT: String = "master_volume=80 sfx_volume=100 music_volume=70 fullscreen=0 vsync=1 screen_shake=100 show_help=1 glow=1 pad_deadzone=25"
const CHANGED: Dictionary[StringName, int] = {
	Settings.MASTER_VOLUME: 35,
	Settings.SFX_VOLUME: 0,
	Settings.MUSIC_VOLUME: 100,
	Settings.FULLSCREEN: 1,
	Settings.VSYNC: 0,
	Settings.SCREEN_SHAKE: 40,
	Settings.SHOW_HELP: 0,
	Settings.GLOW: 0,
	Settings.PAD_DEADZONE: 40,
}

var _folder: String = ""
var _changed_keys: PackedStringArray = PackedStringArray()


func before_all() -> void:
	_folder = ProjectSettings.globalize_path("res://").path_join(".out/tests/settings")
	DirAccess.make_dir_recursive_absolute(_folder)


func before_each() -> void:
	Settings.use_memory()
	_changed_keys.clear()


func after_each() -> void:
	if Settings.events.changed.is_connected(_on_changed):
		Settings.events.changed.disconnect(_on_changed)
	Settings.use_memory()


func test_defaults_without_boot_file() -> void:
	var path: String = _fresh_path("missing")
	Settings.boot(path)
	assert_eq(Settings.describe(), DEFAULT_TEXT, "sin archivo, los valores por defecto")
	assert_eq(Settings.get_storage_path(), path)
	assert_eq(Settings.get_loaded_version(), 0, "sin archivo no hay version leida")
	assert_false(FileAccess.file_exists(path), "arrancar no crea el archivo")
	assert_eq(Settings.get_master_volume(), 80)
	assert_eq(Settings.get_sfx_volume(), 100)
	assert_eq(Settings.get_music_volume(), 70)
	assert_false(Settings.is_fullscreen())
	assert_true(Settings.is_vsync_enabled())
	assert_eq(Settings.get_screen_shake(), 100)
	assert_almost_eq(Settings.get_screen_shake_scale(), 1.0, 0.0001)
	assert_true(Settings.is_help_shown())
	assert_true(Settings.is_glow_enabled())


func test_every_key_has_default_section_and_kind() -> void:
	assert_eq(Settings.KEYS.size(), 9)
	for key: StringName in Settings.KEYS:
		assert_true(Settings.DEFAULTS.has(key), "%s tiene valor por defecto" % key)
		assert_true(Settings.SECTIONS.has(key), "%s tiene seccion" % key)
		assert_true(CHANGED.has(key), "%s entra en la prueba de ida y vuelta" % key)
		assert_ne(CHANGED[key], Settings.DEFAULTS[key], "%s se prueba con otro valor" % key)


func test_save_and_load_round_trip_for_every_setting() -> void:
	var path: String = _fresh_path("round_trip")
	Settings.boot(path)
	for key: StringName in Settings.KEYS:
		Settings.set_value(key, CHANGED[key])
	var saved: String = Settings.describe()
	assert_eq(Settings.save(), OK)
	assert_true(FileAccess.file_exists(path), "save crea el archivo")
	Settings.use_memory()
	assert_eq(Settings.describe(), DEFAULT_TEXT, "en memoria vuelven los valores por defecto")
	Settings.boot(path)
	assert_eq(Settings.describe(), saved, "lo leido es lo guardado")
	for key: StringName in Settings.KEYS:
		assert_eq(Settings.get_value(key), CHANGED[key], "%s sobrevive a guardar y leer" % key)
	assert_eq(Settings.get_loaded_version(), Settings.VERSION, "el archivo lleva su version")


func test_each_setting_round_trips_alone() -> void:
	for key: StringName in Settings.KEYS:
		var path: String = _fresh_path("alone_%s" % key)
		Settings.boot(path)
		Settings.set_value(key, CHANGED[key])
		Settings.save()
		Settings.boot(path)
		for other: StringName in Settings.KEYS:
			var expected: int = CHANGED[other] if other == key else Settings.DEFAULTS[other]
			assert_eq(Settings.get_value(other), expected, "%s tras cambiar solo %s" % [other, key])


func test_memory_only_never_writes() -> void:
	Settings.use_memory()
	Settings.set_value(Settings.MASTER_VOLUME, 10)
	assert_eq(Settings.get_storage_path(), "")
	assert_eq(Settings.save(), OK, "sin archivo, guardar no hace nada")
	Settings.reread()
	assert_eq(Settings.get_master_volume(), 80, "sin archivo, releer vuelve a lo por defecto")


func test_binary_garbage_gives_defaults() -> void:
	var bytes: PackedByteArray = PackedByteArray()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for index: int in 4096:
		bytes.append(rng.randi_range(0, 255))
	var path: String = _write_bytes("binary", bytes)
	Settings.boot(path)
	assert_eq(Settings.describe(), DEFAULT_TEXT)


func test_text_garbage_gives_defaults() -> void:
	var path: String = _write_text(
		"garbage",
		"[[[audio\nmaster_volume==\n=5\n{\"master_volume\": 3}\n[audio\nsfx_volume=\nmusic_volume=1e400\n\"\n",
	)
	Settings.boot(path)
	assert_eq(Settings.describe(), DEFAULT_TEXT)


func test_empty_and_huge_files_give_defaults() -> void:
	Settings.boot(_write_text("empty", ""))
	assert_eq(Settings.describe(), DEFAULT_TEXT, "archivo vacio")
	var big: String = "[audio]\nmaster_volume=10\n" + "x".repeat(Settings.MAX_FILE_BYTES)
	Settings.boot(_write_text("huge", big))
	assert_eq(Settings.describe(), DEFAULT_TEXT, "un archivo enorme no se lee")


func test_wrong_types_fall_back_to_defaults() -> void:
	var path: String = _write_text(
		"wrong_types",
		"[meta]\nversion=\"uno\"\n[audio]\nmaster_volume=\"alto\"\nsfx_volume=true\nmusic_volume=Vector2(1, 2)\n"
		+ "[video]\nfullscreen=1\nvsync=0\n[game]\nscreen_shake=false\nshow_help=\"no\"\n",
	)
	Settings.boot(path)
	assert_eq(Settings.describe(), DEFAULT_TEXT, "un tipo equivocado deja el valor por defecto")
	assert_eq(Settings.get_loaded_version(), 0)


func test_out_of_range_values_are_clamped() -> void:
	var path: String = _write_text(
		"out_of_range",
		"[audio]\nmaster_volume=250\nsfx_volume=-20\nmusic_volume=55.4\n[game]\nscreen_shake=999999999\n",
	)
	Settings.boot(path)
	assert_eq(Settings.get_master_volume(), 100, "por encima del tope se recorta")
	assert_eq(Settings.get_sfx_volume(), 0, "por debajo de cero se recorta")
	assert_eq(Settings.get_music_volume(), 55, "un decimal se redondea")
	assert_eq(Settings.get_screen_shake(), 100)


func test_missing_keys_keep_defaults_and_good_lines_survive_bad_ones() -> void:
	var path: String = _write_text(
		"partial",
		"; escrito a mano\n[audio]\nmaster_volume = 30\nbasura sin sentido\n\n[video]\nvsync = false\n[otra]\nclave=5\n",
	)
	Settings.boot(path)
	assert_eq(Settings.get_master_volume(), 30, "con espacios alrededor del igual tambien vale")
	assert_false(Settings.is_vsync_enabled())
	assert_eq(Settings.get_sfx_volume(), 100, "lo que falta queda por defecto")
	assert_eq(Settings.get_screen_shake(), 100)
	assert_true(Settings.is_help_shown())
	assert_eq(Settings.get_loaded_version(), 0, "sin version en el archivo")


func test_file_of_a_later_version_is_read_key_by_key() -> void:
	var path: String = _write_text(
		"future",
		"[meta]\nversion=99\n[audio]\nmaster_volume=45\nnuevo_ajuste=3\n",
	)
	Settings.boot(path)
	assert_eq(Settings.get_loaded_version(), 99)
	assert_eq(Settings.get_master_volume(), 45)


func test_clean_text_keeps_only_safe_lines() -> void:
	var text: String = Settings.clean_text(
		"[audio]\r\nmaster_volume=5\r\nx=Object(Node,\"name\":\"a\")\ny=\"texto\"\nz=load(\"res://a\")\nfullscreen=true\n".to_utf8_buffer(),
	)
	assert_eq(text, "[audio]\nmaster_volume=5\nfullscreen=true\n")
	assert_eq(Settings.clean_text(PackedByteArray()), "")
	assert_eq(Settings.clean_text(PackedByteArray([0, 255, 10, 200])), "")


func test_sanitize_by_type() -> void:
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, 42), 42)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, 420), 100)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, -1), 0)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, 49.6), 50)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, NAN), 80)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, INF), 80)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, "50"), 80)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, null), 80)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, true), 80)
	assert_eq(Settings.sanitize(Settings.MASTER_VOLUME, Vector2.ONE), 80)
	assert_eq(Settings.sanitize(Settings.VSYNC, false), 0)
	assert_eq(Settings.sanitize(Settings.FULLSCREEN, true), 1)
	assert_eq(Settings.sanitize(Settings.VSYNC, 0), 1, "un interruptor solo admite true / false")
	assert_eq(Settings.sanitize(Settings.FULLSCREEN, "true"), 0)


func test_volume_curve() -> void:
	assert_almost_eq(Settings.volume_to_db(100), 0.0, 0.001, "100 = 0 dB")
	assert_almost_eq(Settings.volume_to_db(50), -6.0, 1.0, "50 = -6 dB (+/- 1)")
	assert_almost_eq(Settings.volume_to_db(50), -6.0206, 0.001)
	assert_almost_eq(Settings.volume_to_db(25), -12.0412, 0.001)
	assert_almost_eq(Settings.volume_to_db(10), -20.0, 0.001)
	assert_eq(Settings.volume_to_db(0), Settings.MUTE_DB)
	assert_eq(Settings.volume_to_db(-5), Settings.MUTE_DB)
	assert_almost_eq(Settings.volume_to_db(500), 0.0, 0.001)
	var previous: float = Settings.volume_to_db(1)
	for percent: int in range(2, 101):
		assert_gt(Settings.volume_to_db(percent), previous, "sube con el volumen (%d)" % percent)
		previous = Settings.volume_to_db(percent)


func test_three_buses_exist_and_follow_the_settings() -> void:
	for bus_name: StringName in [Settings.BUS_MASTER, Settings.BUS_SFX, Settings.BUS_MUSIC]:
		assert_gt(AudioServer.get_bus_index(bus_name), -1, "existe el bus %s" % bus_name)
	assert_eq(_send_of(Settings.BUS_SFX), Settings.BUS_MASTER, "SFX sale por Master")
	assert_eq(_send_of(Settings.BUS_MUSIC), Settings.BUS_MASTER, "Music sale por Master")
	Settings.set_value(Settings.MASTER_VOLUME, 100)
	Settings.set_value(Settings.SFX_VOLUME, 50)
	Settings.set_value(Settings.MUSIC_VOLUME, 0)
	assert_almost_eq(_db_of(Settings.BUS_MASTER), 0.0, 0.001)
	assert_almost_eq(_db_of(Settings.BUS_SFX), -6.0, 1.0)
	assert_false(_muted(Settings.BUS_MASTER))
	assert_false(_muted(Settings.BUS_SFX))
	assert_true(_muted(Settings.BUS_MUSIC), "a 0 el bus queda silenciado")
	Settings.set_value(Settings.MUSIC_VOLUME, 5)
	assert_false(_muted(Settings.BUS_MUSIC), "al subir de 0 deja de estar silenciado")
	assert_almost_eq(_db_of(Settings.BUS_MUSIC), Settings.volume_to_db(5), 0.001)
	Settings.use_memory()
	assert_almost_eq(_db_of(Settings.BUS_MASTER), Settings.volume_to_db(80), 0.001)
	assert_almost_eq(_db_of(Settings.BUS_SFX), 0.0, 0.001)
	assert_almost_eq(_db_of(Settings.BUS_MUSIC), Settings.volume_to_db(70), 0.001)


func test_set_value_clamps_notifies_and_ignores_unknown_keys() -> void:
	Settings.events.changed.connect(_on_changed)
	Settings.set_value(Settings.SCREEN_SHAKE, 250)
	assert_eq(Settings.get_screen_shake(), 100, "ya estaba a 100: no cambia")
	assert_eq(_changed_keys.size(), 0, "sin cambio no hay aviso")
	Settings.set_value(Settings.SCREEN_SHAKE, -30)
	assert_eq(Settings.get_screen_shake(), 0)
	assert_almost_eq(Settings.get_screen_shake_scale(), 0.0, 0.0001)
	Settings.set_value(Settings.FULLSCREEN, 7)
	assert_eq(Settings.get_value(Settings.FULLSCREEN), 1, "un interruptor vale 0 o 1")
	Settings.set_flag(Settings.SHOW_HELP, false)
	assert_false(Settings.is_help_shown())
	Settings.set_value(&"no_existe", 5)
	assert_eq(Settings.get_value(&"no_existe"), 0)
	assert_eq(
		" ".join(_changed_keys),
		"screen_shake fullscreen show_help",
		"un aviso por cada cambio de verdad, con su clave",
	)
	Settings.reread()
	assert_eq(_changed_keys[_changed_keys.size() - 1], "", "releer avisa con la clave vacia")


func test_window_settings_do_nothing_without_a_window() -> void:
	# Los tests corren en --headless: guardar el valor no debe tocar nada ni dar error.
	assert_eq(DisplayServer.get_name(), "headless")
	Settings.set_flag(Settings.FULLSCREEN, true)
	Settings.set_flag(Settings.VSYNC, false)
	Settings.apply_window()
	Settings.apply_all()
	assert_true(Settings.is_fullscreen())
	assert_false(Settings.is_vsync_enabled())


func _fresh_path(file_name: String) -> String:
	var path: String = _folder.path_join("%s.cfg" % file_name)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return path


func _write_text(file_name: String, text: String) -> String:
	return _write_bytes(file_name, text.to_utf8_buffer())


func _write_bytes(file_name: String, bytes: PackedByteArray) -> String:
	var path: String = _fresh_path(file_name)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	return path


func _db_of(bus_name: StringName) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus_name))


func _muted(bus_name: StringName) -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(bus_name))


func _send_of(bus_name: StringName) -> StringName:
	return AudioServer.get_bus_send(AudioServer.get_bus_index(bus_name))


func _on_changed(key: StringName) -> void:
	_changed_keys.append(String(key))


func test_weapon_director_mode_is_saved_clamped_and_defaults_to_bayes() -> void:
	var path: String = _fresh_path("director")
	Settings.boot(path)
	assert_eq(Settings.get_weapon_director(), 1, "por defecto Bayes")
	assert_eq(Settings.describe(), DEFAULT_TEXT, "no entra en la lista de ajustes de siempre")
	Settings.set_weapon_director(99)
	assert_eq(Settings.get_weapon_director(), Settings.MAX_WEAPON_DIRECTOR)
	Settings.set_weapon_director(-4)
	assert_eq(Settings.get_weapon_director(), 0)
	Settings.set_weapon_director(3)
	assert_eq(Settings.save(), OK)
	Settings.set_weapon_director(6)
	Settings.reread()
	assert_eq(Settings.get_weapon_director(), 3, "lo leido es lo guardado")
	var broken: String = _write_text(
		"director_broken",
		"[game]
weapon_director=true
",
	)
	Settings.boot(broken)
	assert_eq(
		Settings.get_weapon_director(),
		1,
		"un valor que no es un numero deja el de por defecto",
	)
	var huge: String = _write_text(
		"director_huge",
		"[game]
weapon_director=500
",
	)
	Settings.boot(huge)
	assert_eq(Settings.get_weapon_director(), Settings.MAX_WEAPON_DIRECTOR)
	assert_eq(Settings.MAX_WEAPON_DIRECTOR + 1, WeaponDirector.MODE_COUNT, "un valor por cada modo")
