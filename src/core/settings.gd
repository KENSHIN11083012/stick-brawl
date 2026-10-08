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
}
const PERCENT_MAX: int = 100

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
## Archivo de los ajustes, o "" si viven solo en memoria.
static var _path: String = ""
## Version que decia el ultimo archivo leido (0 = no habia archivo o no lo decia).
static var _loaded_version: int = 0
static var _line_pattern: RegEx = null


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
	var clean: int = clampi(value, 0, 1 if is_toggle(key) else PERCENT_MAX)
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
		return clampi(whole, 0, PERCENT_MAX)
	if typeof(raw) == TYPE_FLOAT:
		var number: float = raw
		if is_finite(number):
			return clampi(roundi(number), 0, PERCENT_MAX)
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
			"^(\\[[a-z_]{1,32}\\]|[a-z_]{1,32}=(true|false|-?[0-9]{1,9}(\\.[0-9]{1,6})?))$"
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


## Senales de Settings (una clase estatica no puede tener senales propias).
class Events:
	extends RefCounted
	## Cambio un ajuste. `key` vacio = se leyeron todos de golpe (boot, reread).
	signal changed(key: StringName)
