class_name Settings
extends RefCounted
## Ajustes del usuario y unico sitio que los guarda, los lee y los aplica. Clase con estado
## estatico (como CmdArgs y ContentDB), no un autoload: cualquiera pregunta con Settings.get_*()
## sin buscar un nodo y sin tocar la lista de autoloads. Los cambios se avisan por Settings.events.
##
## Los ajustes son todos enteros: un porcentaje (0-100) o un interruptor (0 / 1).
##   master_volume, sfx_volume, music_volume   volumen de los buses Master, SFX y Music
##   fullscreen                                pantalla completa sin bordes / ventana
##   vsync                                     sincronizacion vertical
##   screen_shake                              intensidad de la sacudida de camara (solo se guarda;
##                                             la camara lo lee con get_screen_shake_scale)
##   show_help                                 mostrar la ayuda en pantalla (solo se guarda)
##   glow                                      resplandor suave de lo claro (lo lee FxRig)
##   pad_deadzone                              zona muerta de los sticks del mando, 10-50 (la
##                                             lee GamepadInputProvider con get_pad_deadzone)
## Aparte, en la seccion [pad_rest], el reposo aprendido de los sticks de cada mando con desvio
## (PadCalibration): una clave por mando y eje, en milesimas (-1000 a 1000).
## Y uno de texto, aparte de los demas: player_name, el nombre del primer jugador de este PC (ya
## limpio, ver PlayerNames; "" = el de por defecto). En el archivo va en hexadecimal (name_hex), para
## que quepa cualquier letra sin que el archivo deje de ser ASCII.
##
## Y lo que lleva este PC del lore (docs/LORE.md), en la seccion [progress]: si ya vio la introduccion
## (intro_seen), cuantas partidas han ganado jugadores de este PC (wins, para el final oculto) y si ya vio el
## final (ending_seen). Enteros desde 0; se leen con get_progress y se cambian con set_progress.
##
## Archivo: ConfigFile en user://settings.cfg, o el de --settings-file=<ruta absoluta>. Con
## --scenario y sin --settings-file no hay archivo: los ajustes viven en memoria (las pruebas no
## tocan la carpeta del usuario). Hasta que alguien llama a boot() tampoco lo hay.
## Volumen: amplitud lineal. 100 = 0 dB, 50 = -6 dB, 25 = -12 dB, 0 = bus silenciado.

const VERSION: int = 1
const DEFAULT_PATH: String = "user://settings.cfg"
const ARG_FILE: String = "settings-file"
const SECTION_META: String = "meta"
const KEY_VERSION: String = "version"
## Un archivo de ajustes mayor que esto no es un archivo de ajustes: no se lee.
const MAX_FILE_BYTES: int = 65536

const MASTER_VOLUME: StringName = &"master_volume"
const SFX_VOLUME: StringName = &"sfx_volume"
const MUSIC_VOLUME: StringName = &"music_volume"
const FULLSCREEN: StringName = &"fullscreen"
const VSYNC: StringName = &"vsync"
const SCREEN_SHAKE: StringName = &"screen_shake"
const SHOW_HELP: StringName = &"show_help"
const GLOW: StringName = &"glow"
const PAD_DEADZONE: StringName = &"pad_deadzone"

## Todos los ajustes, en el orden en que se muestran.
const KEYS: Array[StringName] = [
	MASTER_VOLUME,
	SFX_VOLUME,
	MUSIC_VOLUME,
	FULLSCREEN,
	VSYNC,
	SCREEN_SHAKE,
	SHOW_HELP,
	GLOW,
	PAD_DEADZONE,
]
const TOGGLES: Array[StringName] = [FULLSCREEN, VSYNC, SHOW_HELP, GLOW]
const DEFAULTS: Dictionary[StringName, int] = {
	MASTER_VOLUME: 80,
	SFX_VOLUME: 100,
	MUSIC_VOLUME: 70,
	FULLSCREEN: 0,
	VSYNC: 1,
	SCREEN_SHAKE: 100,
	SHOW_HELP: 1,
	GLOW: 1,
	PAD_DEADZONE: 25,
}
const SECTIONS: Dictionary[StringName, String] = {
	MASTER_VOLUME: "audio",
	SFX_VOLUME: "audio",
	MUSIC_VOLUME: "audio",
	FULLSCREEN: "video",
	VSYNC: "video",
	SCREEN_SHAKE: "game",
	SHOW_HELP: "game",
	GLOW: "video",
	PAD_DEADZONE: "input",
}
const PERCENT_MAX: int = 100
## Los ajustes que no van de 0 a 100: x = minimo, y = maximo.
const RANGES: Dictionary[StringName, Vector2i] = { PAD_DEADZONE: Vector2i(10, 50) }
## Reposo aprendido de los sticks: seccion, sufijo de la clave de cada eje (stick izquierdo X e Y,
## derecho X e Y) y cuantas claves se leen como mucho de un archivo.
const SECTION_PAD_REST: String = "pad_rest"
const PAD_REST_AXES: PackedStringArray = ["lx", "ly", "rx", "ry"]
const PAD_REST_SCALE: float = 1000.0
const MAX_PAD_REST_KEYS: int = 64
## El nombre del jugador: clave con la que se avisa de su cambio, y donde va en el archivo.
const PLAYER_NAME: StringName = &"player_name"
## Modo del director de armas (WeaponDirector.Mode, 0 a 7; 1 = Bayes), aparte de los demas ajustes: no
## es un porcentaje ni un interruptor y tiene su propio selector en Opciones. Solo cuenta en el anfitrion.
const WEAPON_DIRECTOR: StringName = &"weapon_director"
const SECTION_GAME: String = "game"
const DEFAULT_WEAPON_DIRECTOR: int = 1
const MAX_WEAPON_DIRECTOR: int = 7
const SECTION_PLAYER: String = "player"
const SECTION_PROGRESS: String = "progress"
const INTRO_SEEN: StringName = &"intro_seen"
const WINS: StringName = &"wins"
const ENDING_SEEN: StringName = &"ending_seen"
const PROGRESS_KEYS: Array[StringName] = [INTRO_SEEN, WINS, ENDING_SEEN]
## Tope de cualquier contador del lore (un archivo con un numero enorme no lo rompe).
const MAX_PROGRESS: int = 1000000
const KEY_NAME_HEX: String = "name_hex"

const BUS_MASTER: StringName = &"Master"
const BUS_SFX: StringName = &"SFX"
const BUS_MUSIC: StringName = &"Music"
## Bus que mueve cada ajuste de volumen.
const VOLUME_BUSES: Dictionary[StringName, StringName] = {
	MASTER_VOLUME: BUS_MASTER,
	SFX_VOLUME: BUS_SFX,
	MUSIC_VOLUME: BUS_MUSIC,
}
## Lo que marca un bus silenciado (ademas de `mute`).
const MUTE_DB: float = -80.0

## Avisos de cambio: Settings.events.changed.connect(...).
static var events: Events = Events.new()
## Con false, fullscreen y vsync se guardan pero no tocan la ventana (pruebas con ventana).
static var window_changes_enabled: bool = true

static var _values: Dictionary[StringName, int] = DEFAULTS.duplicate()
static var _player_name: String = ""
static var _weapon_director: int = DEFAULT_WEAPON_DIRECTOR
static var _progress: Dictionary[StringName, int] = { }
## Archivo de los ajustes, o "" si viven solo en memoria.
static var _path: String = ""
## Version que decia el ultimo archivo leido (0 = no habia archivo o no lo decia).
static var _loaded_version: int = 0
static var _line_pattern: RegEx = null
## Reposo aprendido de los sticks: clave de pad_rest_key() -> milesimas.
static var _pad_rest: Dictionary[String, int] = { }


## Arranque: decide el archivo, lo lee y aplica los ajustes. `path` no vacio = ese archivo; si no,
## el de --settings-file; si no, user://settings.cfg, salvo con --scenario (solo memoria).
static func boot(path: String = "") -> void:
	var target: String = path
	if target.is_empty():
		target = CmdArgs.get_string(ARG_FILE)
	if target.is_empty() and not CmdArgs.has_flag("scenario"):
		target = DEFAULT_PATH
	_path = target
	reread()


## Los ajustes dejan de tener archivo y vuelven a los valores por defecto (pruebas).
static func use_memory() -> void:
	_path = ""
	reread()


## Vuelve a leer el archivo (lo que falte o no valga queda por defecto) y aplica todo.
## (No se llama reload: Settings.reload() seria el reload() nativo del script, no esta funcion.)
static func reread() -> void:
	_values = DEFAULTS.duplicate()
	_pad_rest.clear()
	_player_name = ""
	_weapon_director = DEFAULT_WEAPON_DIRECTOR
	_progress.clear()
	_loaded_version = 0
	if not _path.is_empty():
		_read_file(_path)
	apply_all()
	events.changed.emit(&"")


## Guarda los ajustes en su archivo. Sin archivo (solo memoria) no hace nada y devuelve OK.
static func save() -> Error:
	if _path.is_empty():
		return OK
	var config: ConfigFile = ConfigFile.new()
	config.set_value(SECTION_META, KEY_VERSION, VERSION)
	for key: StringName in KEYS:
		if is_toggle(key):
			config.set_value(SECTIONS[key], String(key), _values[key] != 0)
		else:
			config.set_value(SECTIONS[key], String(key), _values[key])
	for rest_key: String in _pad_rest:
		config.set_value(SECTION_PAD_REST, rest_key, _pad_rest[rest_key])
	config.set_value(SECTION_GAME, String(WEAPON_DIRECTOR), _weapon_director)
	for progress_key: StringName in _progress:
		config.set_value(SECTION_PROGRESS, String(progress_key), _progress[progress_key])
	if not _player_name.is_empty():
		config.set_value(SECTION_PLAYER, KEY_NAME_HEX, _player_name.to_utf8_buffer().hex_encode())
	var folder: String = _path.get_base_dir()
	if not DirAccess.dir_exists_absolute(folder):
		DirAccess.make_dir_recursive_absolute(folder)
	var error: Error = config.save(_path)
	if error != OK:
		push_warning("Settings: no se pudo guardar %s (error %d)" % [_path, error])
	return error


## Archivo de los ajustes, o "" si viven solo en memoria.
static func get_storage_path() -> String:
	return _path


## Version que decia el ultimo archivo leido (0 = no habia archivo, o no la decia).
static func get_loaded_version() -> int:
	return _loaded_version


static func is_toggle(key: StringName) -> bool:
	return TOGGLES.has(key)


## Valor de un ajuste: 0-100 los porcentajes, 0 / 1 los interruptores. Clave desconocida: 0.
static func get_value(key: StringName) -> int:
	return _values.get(key, 0)


static func get_flag(key: StringName) -> bool:
	return get_value(key) != 0


## Cambia un ajuste (recortado a su rango), lo aplica en el acto y avisa. No guarda: eso es save().
static func set_value(key: StringName, value: int) -> void:
	if not DEFAULTS.has(key):
		return
	var clean: int = clampi(value, get_min(key), get_max(key))
	if _values[key] == clean:
		return
	_values[key] = clean
	if VOLUME_BUSES.has(key):
		apply_audio()
	elif key == FULLSCREEN or key == VSYNC:
		apply_window()
	events.changed.emit(key)


static func set_flag(key: StringName, enabled: bool) -> void:
	set_value(key, 1 if enabled else 0)


static func get_master_volume() -> int:
	return get_value(MASTER_VOLUME)


static func get_sfx_volume() -> int:
	return get_value(SFX_VOLUME)


static func get_music_volume() -> int:
	return get_value(MUSIC_VOLUME)


static func is_fullscreen() -> bool:
	return get_flag(FULLSCREEN)


static func is_vsync_enabled() -> bool:
	return get_flag(VSYNC)


## Intensidad de la sacudida de camara, 0-100.
static func get_screen_shake() -> int:
	return get_value(SCREEN_SHAKE)


## Lo mismo como factor 0-1, para multiplicar el desplazamiento de la camara.
static func get_screen_shake_scale() -> float:
	return float(get_screen_shake()) / float(PERCENT_MAX)


static func is_help_shown() -> bool:
	return get_flag(SHOW_HELP)


static func is_glow_enabled() -> bool:
	return get_flag(GLOW)


## Todos los ajustes en una linea, en orden: "master_volume=80 sfx_volume=100 ..." (pruebas).
static func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for key: StringName in KEYS:
		parts.append("%s=%d" % [key, _values[key]])
	return " ".join(parts)


## Decibelios de un volumen 0-100 (amplitud lineal): 100 = 0 dB, 50 = -6 dB; 0 = MUTE_DB.
static func volume_to_db(percent: int) -> float:
	var clean: int = clampi(percent, 0, PERCENT_MAX)
	if clean == 0:
		return MUTE_DB
	return linear_to_db(float(clean) / float(PERCENT_MAX))


## Valor valido de un ajuste a partir de lo que diga el archivo: un interruptor solo admite
## true / false; un porcentaje, un numero (se redondea y se recorta a 0-100). Lo demas, el valor
## por defecto.
static func sanitize(key: StringName, raw: Variant) -> int:
	var fallback: int = DEFAULTS.get(key, 0)
	if is_toggle(key):
		if typeof(raw) == TYPE_BOOL:
			var enabled: bool = raw
			return 1 if enabled else 0
		return fallback
	if typeof(raw) == TYPE_INT:
		var whole: int = raw
		return clampi(whole, get_min(key), get_max(key))
	if typeof(raw) == TYPE_FLOAT:
		var number: float = raw
		if is_finite(number):
			return clampi(roundi(number), get_min(key), get_max(key))
	return fallback


static func apply_all() -> void:
	apply_audio()
	apply_window()


## Pone el volumen de los tres buses. Un bus que no exista se salta sin error.
static func apply_audio() -> void:
	for key: StringName in VOLUME_BUSES:
		var bus: int = AudioServer.get_bus_index(VOLUME_BUSES[key])
		if bus < 0:
			continue
		var percent: int = _values[key]
		AudioServer.set_bus_volume_db(bus, volume_to_db(percent))
		AudioServer.set_bus_mute(bus, percent == 0)


## Pone la ventana como digan fullscreen y vsync. Sin ventana (--headless) no hace nada.
static func apply_window() -> void:
	if not window_changes_enabled or DisplayServer.get_name() == "headless":
		return
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var is_full: bool = (
		mode == DisplayServer.WINDOW_MODE_FULLSCREEN
		or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	)
	if is_fullscreen() != is_full:
		DisplayServer.window_set_mode(
			(
				DisplayServer.WINDOW_MODE_FULLSCREEN
				if is_fullscreen()
				else DisplayServer.WINDOW_MODE_WINDOWED
			)
		)
	var vsync: DisplayServer.VSyncMode = (
		DisplayServer.VSYNC_ENABLED if is_vsync_enabled() else DisplayServer.VSYNC_DISABLED
	)
	if DisplayServer.window_get_vsync_mode() != vsync:
		DisplayServer.window_set_vsync_mode(vsync)


## Lee `path` y se queda con lo que valga. Un archivo que falta, ilegible o roto no es un error:
## lo que no se pueda leer queda con su valor por defecto.
static func _read_file(path: String) -> void:
	var config: ConfigFile = _parse_file(path)
	if config == null:
		return
	if config.has_section_key(SECTION_META, KEY_VERSION):
		var version: Variant = config.get_value(SECTION_META, KEY_VERSION)
		if typeof(version) == TYPE_INT:
			_loaded_version = version
	_migrate(config, _loaded_version)
	for key: StringName in KEYS:
		if config.has_section_key(SECTIONS[key], String(key)):
			_values[key] = sanitize(key, config.get_value(SECTIONS[key], String(key)))
	_read_pad_rest(config)
	if config.has_section_key(SECTION_GAME, String(WEAPON_DIRECTOR)):
		_weapon_director = sanitize_weapon_director(
			config.get_value(SECTION_GAME, String(WEAPON_DIRECTOR)),
		)
	if config.has_section_key(SECTION_PLAYER, KEY_NAME_HEX):
		_player_name = decode_name_hex(config.get_value(SECTION_PLAYER, KEY_NAME_HEX))
	for progress_key: StringName in PROGRESS_KEYS:
		if config.has_section_key(SECTION_PROGRESS, String(progress_key)):
			_progress[progress_key] = sanitize_progress(
				config.get_value(SECTION_PROGRESS, String(progress_key)),
			)


## Hueco para convertir archivos de versiones anteriores. Con la version 1 no hay nada que hacer:
## un archivo sin version o de una version posterior se lee igual, clave a clave.
static func _migrate(_config: ConfigFile, _from_version: int) -> void:
	pass


## ConfigFile con las lineas del archivo que se entienden, o null si no hay nada que leer.
## ConfigFile escribe un error en el log ante cualquier linea rara, asi que el texto se limpia
## antes: solo pasan cabeceras de seccion y lineas clave=numero o clave=true/false.
static func _parse_file(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var length: int = file.get_length()
	if length <= 0 or length > MAX_FILE_BYTES:
		file.close()
		return null
	var bytes: PackedByteArray = file.get_buffer(length)
	file.close()
	var text: String = clean_text(bytes)
	if text.is_empty():
		return null
	var config: ConfigFile = ConfigFile.new()
	if config.parse(text) != OK:
		return null
	return config


## Texto de un archivo de ajustes, solo con las lineas que ConfigFile entiende seguro. Los bytes que
## no son ASCII imprimible invalidan su linea (un archivo binario queda en nada).
static func clean_text(bytes: PackedByteArray) -> String:
	if _line_pattern == null:
		_line_pattern = RegEx.new()
		_line_pattern.compile(
			"^(\\[[a-z_]{1,32}\\]|[a-z_]{1,32}=(true|false|-?[0-9]{1,9}(\\.[0-9]{1,6})?)|name_hex=\"[0-9a-f]{0,128}\")$"
		)
	var kept: PackedStringArray = PackedStringArray()
	var line: PackedByteArray = PackedByteArray()
	var valid: bool = true
	for index: int in bytes.size() + 1:
		var byte: int = bytes[index] if index < bytes.size() else 10
		if byte == 10:
			if valid and not line.is_empty():
				var candidate: String = line.get_string_from_ascii().strip_edges()
				if _line_pattern.search(candidate) != null:
					kept.append(candidate)
			line = PackedByteArray()
			valid = true
		elif byte == 13 or byte == 9 or byte == 32:
			# Sin espacios: "fullscreen = true" escrito a mano vale igual.
			continue
		elif byte >= 32 and byte < 127:
			line.append(byte)
		else:
			valid = false
	if kept.is_empty():
		return ""
	return "\n".join(kept) + "\n"


## Valor minimo y maximo de un ajuste: 0-1 un interruptor, 0-100 un porcentaje, o lo que diga RANGES.
static func get_min(key: StringName) -> int:
	return RANGES[key].x if RANGES.has(key) else 0


static func get_max(key: StringName) -> int:
	if RANGES.has(key):
		return RANGES[key].y
	return 1 if is_toggle(key) else PERCENT_MAX


## Zona muerta de los sticks del mando como fraccion del recorrido (0.10 a 0.50).
static func get_pad_deadzone() -> float:
	return float(get_value(PAD_DEADZONE)) / float(PERCENT_MAX)


## Clave con la que se guarda el reposo de un eje (0-3, en el orden de PAD_REST_AXES) del mando con
## ese GUID: "g" + 8 letras (el GUID resumido; el archivo solo admite claves de letras) + eje. Dos
## mandos del mismo modelo comparten GUID: quien lee el reposo comprueba que el mando sigue ahi.
static func pad_rest_key(guid: String, axis: int) -> String:
	var digest: int = guid.hash()
	var letters: String = ""
	for index: int in 8:
		letters += char(97 + ((digest >> (index * 4)) & 15))
	return "g%s_%s" % [letters, PAD_REST_AXES[axis]]


static func has_pad_rest(guid: String, axis: int) -> bool:
	return not guid.is_empty() and _pad_rest.has(pad_rest_key(guid, axis))


## Reposo guardado de ese eje (-1 a 1), o 0 si no hay ninguno.
static func get_pad_rest(guid: String, axis: int) -> float:
	if not has_pad_rest(guid, axis):
		return 0.0
	return float(_pad_rest[pad_rest_key(guid, axis)]) / PAD_REST_SCALE


## Apunta el reposo de un eje. No guarda: eso es save(). Sin GUID (un mando simulado) no hace nada.
static func set_pad_rest(guid: String, axis: int, rest: float) -> void:
	if guid.is_empty() or not is_finite(rest):
		return
	_pad_rest[pad_rest_key(guid, axis)] = clampi(
		roundi(rest * PAD_REST_SCALE),
		-roundi(PAD_REST_SCALE),
		roundi(PAD_REST_SCALE),
	)


static func clear_pad_rest(guid: String, axis: int) -> void:
	if not guid.is_empty():
		_pad_rest.erase(pad_rest_key(guid, axis))


## Lee la seccion [pad_rest]: solo claves con la forma de pad_rest_key() y valores enteros.
static func _read_pad_rest(config: ConfigFile) -> void:
	if not config.has_section(SECTION_PAD_REST):
		return
	for rest_key: String in config.get_section_keys(SECTION_PAD_REST):
		if _pad_rest.size() >= MAX_PAD_REST_KEYS:
			return
		var parts: PackedStringArray = rest_key.split("_")
		if parts.size() != 2 or parts[0].length() != 9 or not PAD_REST_AXES.has(parts[1]):
			continue
		var raw: Variant = config.get_value(SECTION_PAD_REST, rest_key)
		if typeof(raw) != TYPE_INT:
			continue
		var whole: int = raw
		var limit: int = roundi(PAD_REST_SCALE)
		_pad_rest[rest_key] = clampi(whole, -limit, limit)


## Nombre del primer jugador de este PC ("" = el de por defecto).
static func get_player_name() -> String:
	return _player_name


## Cambia el nombre (se limpia y se recorta: PlayerNames.sanitize) y avisa con la clave PLAYER_NAME.
## No guarda: save().
static func set_player_name(text: String) -> void:
	var clean: String = PlayerNames.sanitize(text)
	if clean == _player_name:
		return
	_player_name = clean
	events.changed.emit(PLAYER_NAME)


## Modo del director de armas elegido en este PC (WeaponDirector.Mode).
static func get_weapon_director() -> int:
	return _weapon_director


## Cambia el modo (recortado a 0-7) y avisa con la clave WEAPON_DIRECTOR. No guarda: save().
static func set_weapon_director(mode: int) -> void:
	var clean: int = clampi(mode, 0, MAX_WEAPON_DIRECTOR)
	if clean == _weapon_director:
		return
	_weapon_director = clean
	events.changed.emit(WEAPON_DIRECTOR)


## Lo que lleva este PC del lore (ver la cabecera): 0 si nunca se apunto.
static func get_progress(key: StringName) -> int:
	return _progress[key] if _progress.has(key) else 0


## Cambia un contador del lore (desde 0, con tope) y avisa con su clave. No guarda: save().
static func set_progress(key: StringName, value: int) -> void:
	if not PROGRESS_KEYS.has(key):
		return
	var clean: int = clampi(value, 0, MAX_PROGRESS)
	if get_progress(key) == clean:
		return
	_progress[key] = clean
	events.changed.emit(key)


## Un contador del lore valido a partir de lo que diga el archivo (un numero; lo demas, 0).
static func sanitize_progress(raw: Variant) -> int:
	if typeof(raw) == TYPE_INT:
		var whole: int = raw
		return clampi(whole, 0, MAX_PROGRESS)
	return 0


## Modo valido a partir de lo que diga el archivo (un numero; lo demas, el de por defecto).
static func sanitize_weapon_director(raw: Variant) -> int:
	if typeof(raw) == TYPE_INT:
		var whole: int = raw
		return clampi(whole, 0, MAX_WEAPON_DIRECTOR)
	return DEFAULT_WEAPON_DIRECTOR


## El nombre que hay en un valor name_hex del archivo: bytes UTF-8 en hexadecimal. Lo que no sea
## eso (otro tipo, cifras sueltas, UTF-8 roto) queda en "".
static func decode_name_hex(raw: Variant) -> String:
	if typeof(raw) != TYPE_STRING:
		return ""
	var hex: String = raw
	if (
		hex.length() % 2 != 0 or hex.length() > 4 * PlayerNames.MAX_BYTES
		or not hex.is_valid_hex_number()
	):
		return ""
	return PlayerNames.from_utf8(hex.hex_decode())


## Senales de Settings (una clase estatica no puede tener senales propias).
class Events:
	extends RefCounted
	## Cambio un ajuste. `key` vacio = se leyeron todos de golpe (boot, reread).
	signal changed(key: StringName)
