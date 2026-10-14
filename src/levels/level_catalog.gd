class_name LevelCatalog
extends RefCounted
## Catalogo de mapas de datos. Anadir un mapa es dejar su archivo en `data/maps/<tema>/`: aqui no
## hay ninguna lista que tocar. La primera vez que se pregunta algo se leen todas las carpetas de
## tema (en orden de nombre de archivo) y se apunta cada LevelDef por su id.
##
## Un mapa solo entra si su `theme` es el de su carpeta y su `id` cae en el rango de ese tema
## (LevelTheme) y no lo tiene ya otro; lo que no entra queda explicado en get_load_problems(), que
## debe estar vacio (lo comprueba test_level_catalog).
##
## Los niveles del tema clasico (0-5) no estan aqui: son escenas hechas a mano y las lleva
## LevelLoader. get_theme_levels() y get_playable_ids() los incluyen para que quien elige mapa
## (LevelPicker) no tenga que saber de donde sale cada uno.

const MAPS_DIR: String = "res://data/maps"
const MAP_EXTENSION: String = ".tres"
## En un juego exportado los recursos de texto aparecen con este sufijo.
const REMAP_SUFFIX: String = ".remap"

static var _loaded: bool = false
static var _defs: Dictionary[int, LevelDef] = { }
static var _paths: Dictionary[int, String] = { }
static var _ids: PackedInt32Array = PackedInt32Array()
static var _problems: PackedStringArray = PackedStringArray()


## Verdadero si hay un mapa de datos con ese id.
static func has_map(level_id: int) -> bool:
	_ensure_loaded()
	return _defs.has(level_id)


## Mapa de datos con ese id, o null.
static func get_def(level_id: int) -> LevelDef:
	_ensure_loaded()
	return _defs.get(level_id) as LevelDef


## Ids de todos los mapas de datos, de menor a mayor (una copia: se puede cambiar).
static func get_map_ids() -> PackedInt32Array:
	_ensure_loaded()
	return _ids.duplicate()


## Archivo del que salio ese mapa, o "".
static func get_map_path(level_id: int) -> String:
	_ensure_loaded()
	var path: String = _paths.get(level_id, "")
	return path


## Lo que no se pudo cargar y por que; vacio si todo el catalogo entro.
static func get_load_problems() -> PackedStringArray:
	_ensure_loaded()
	return _problems


## Niveles de juego de un tema, de menor a mayor id: en el clasico, los de escena menos el de
## prueba; en los demas, sus mapas de datos.
static func get_theme_levels(theme: int) -> PackedInt32Array:
	var levels: PackedInt32Array = PackedInt32Array()
	if theme == LevelTheme.Id.CLASSIC:
		for level_id: int in LevelLoader.get_level_count():
			if level_id != LevelLoader.LEVEL_TEST:
				levels.append(level_id)
		return levels
	_ensure_loaded()
	for level_id: int in _ids:
		if LevelTheme.get_of_level(level_id) == theme:
			levels.append(level_id)
	return levels


## Todos los niveles de juego, de menor a mayor id, saltando los temas marcados en `excluded`
## (bit N = tema N).
static func get_playable_ids(excluded: int = 0) -> PackedInt32Array:
	var levels: PackedInt32Array = PackedInt32Array()
	for theme: int in LevelTheme.COUNT:
		if (excluded & (1 << theme)) == 0:
			levels.append_array(get_theme_levels(theme))
	return levels


## Temas que tienen algun nivel de juego, en orden.
static func get_themes_with_levels() -> PackedInt32Array:
	var themes: PackedInt32Array = PackedInt32Array()
	for theme: int in LevelTheme.COUNT:
		if not get_theme_levels(theme).is_empty():
			themes.append(theme)
	return themes


## Vuelve a leer las carpetas (pruebas, o tras anadir archivos con el juego abierto).
static func reload() -> void:
	_loaded = false
	_ensure_loaded()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_defs.clear()
	_paths.clear()
	_problems.clear()
	for theme: int in LevelTheme.COUNT:
		if theme != LevelTheme.Id.CLASSIC:
			_load_theme(theme)
	var ids: Array[int] = []
	ids.assign(_defs.keys())
	ids.sort()
	_ids = PackedInt32Array(ids)


static func _load_theme(theme: int) -> void:
	var folder: String = "%s/%s" % [MAPS_DIR, LevelTheme.get_key(theme)]
	if not DirAccess.dir_exists_absolute(folder):
		return
	var names: Array[String] = []
	for file_name: String in DirAccess.get_files_at(folder):
		var clean: String = file_name.trim_suffix(REMAP_SUFFIX)
		if clean.ends_with(MAP_EXTENSION) and not names.has(clean):
			names.append(clean)
	names.sort()
	for file_name: String in names:
		var path: String = "%s/%s" % [folder, file_name]
		var def: LevelDef = load(path) as LevelDef
		if def == null:
			_problems.append("%s: no es un LevelDef o no se pudo leer" % path)
		elif def.get_theme_id() != theme:
			_problems.append(
				"%s: dice ser del tema '%s' y esta en la carpeta '%s'"
				% [path, def.theme, LevelTheme.get_key(theme)]
			)
		elif LevelTheme.get_of_level(def.id) != theme:
			_problems.append(
				"%s: el id %d no esta en el rango de su tema (%d-%d)"
				% [path, def.id, LevelTheme.FIRST_ID[theme], LevelTheme.LAST_ID[theme]]
			)
		elif _defs.has(def.id):
			_problems.append("%s: el id %d ya lo tiene %s" % [path, def.id, _paths[def.id]])
		else:
			_defs[def.id] = def
			_paths[def.id] = path
