class_name LevelLoader
extends Node
## Unico sitio que pone y quita el nivel activo. Un nivel se pide por su numero (`level_id`), que
## viaja en los mensajes (un byte) y no cambia nunca. Hay tres clases de nivel (make_level):
##   - los de escena del tema clasico: su numero es su posicion en LEVELS (no cambiar el orden);
##   - los mapas de datos (LevelDef en data/maps/, ids 10-199 por tema: LevelCatalog y LevelTheme),
##     que se construyen por codigo con LevelBuilder;
##   - los de prueba (TEST_LEVELS, 200 en adelante).
## El nivel cargado cuelga de World/LevelSlot y se llama siempre "Level"; cargar otro libera el
## anterior.
##
## Sigue a MatchState en cada proceso: al entrar en LOADING carga el nivel de la ronda y avisa al
## host con la peticion LEVEL_LOADED (ronda y nivel); al volver a LOBBY lo quita. El host espera el
## aviso de todos antes de fijar la hora de inicio (RoundFlow).
##
## Los niveles de escena van precargados con el script (preload) y los mapas de datos se leen todos
## de una vez la primera vez que se consulta el catalogo (al arrancar: lo pide LobbyOptions): cargar un
## nivel es solo instanciarlo o construirlo, sin leer del disco, asi que no bloquea el proceso (un
## proceso parado mas de 4 s pierde la sesion, ADR-006).
## `get_last_load_ms()` dice lo que tardo la ultima carga.

signal level_loaded(level_id: int)
signal level_unloaded

const NO_LEVEL: int = -1
## Numeros de nivel. Viajan en los mensajes: no se cambian ni se reutilizan.
const LEVEL_TEST: int = 0
const LEVEL_01: int = 1
const LEVEL_02: int = 2
const LEVEL_03: int = 3
const LEVEL_04: int = 4
const LEVEL_05: int = 5
const LEVELS: Array[PackedScene] = [
	preload("res://src/levels/level_test.tscn"),
	preload("res://src/levels/level_01.tscn"),
	preload("res://src/levels/level_02.tscn"),
	preload("res://src/levels/level_03.tscn"),
	preload("res://src/levels/level_04.tscn"),
	preload("res://src/levels/level_05.tscn"),
]
## Niveles de prueba que no estan en la lista: ni salen en el selector ni entran en la rotacion de
## rondas; se piden por su numero (un escenario, o --level=200). Numeros del 200 en adelante.
const LEVEL_MECH: int = 200
## Nivel de prueba de las mecanicas de la segunda tanda (cajas fisicas, barriles, hielo, cadenas).
const LEVEL_MECH2: int = 201
const TEST_LEVELS: Dictionary[int, PackedScene] = {
	LEVEL_MECH: preload("res://src/levels/level_mech.tscn"),
	LEVEL_MECH2: preload("res://src/levels/level_mech2.tscn"),
}
## Valor de `debug_report_delay_ms` para no avisar nunca.
const NEVER_REPORT: int = -1

## Solo para pruebas: retrasa el aviso de "nivel cargado" esos milisegundos (NEVER_REPORT = no avisa
## nunca, como un proceso que se queda cargando).
var debug_report_delay_ms: int = 0

var _level: Level = null
var _level_id: int = NO_LEVEL
var _last_load_ms: float = 0.0
var _reports_sent: int = 0
## Aviso pendiente de enviar: ronda, nivel y hora local (ms) a la que toca.
var _pending_round: int = 0
var _pending_level: int = NO_LEVEL
var _pending_due_ms: int = 0

@onready var _slot: Node = get_node("../World/LevelSlot")


func _ready() -> void:
	set_process(false)
	MatchState.phase_changed.connect(_on_phase_changed)


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() < _pending_due_ms:
		return
	set_process(false)
	# Si mientras tanto cambio la ronda (o se volvio al lobby), el aviso ya no vale.
	if (
		MatchState.phase == MatchState.Phase.LOADING
		and MatchState.round_number == _pending_round and _level_id == _pending_level
	):
		_send_report(_pending_round, _pending_level)


static func has_level(level_id: int) -> bool:
	return get_scene(level_id) != null or LevelCatalog.has_map(level_id)


## Escena de un nivel de escena (de la lista o de prueba), o null si no existe o es un mapa de datos.
static func get_scene(level_id: int) -> PackedScene:
	if level_id >= 0 and level_id < LEVELS.size():
		return LEVELS[level_id]
	return TEST_LEVELS.get(level_id) as PackedScene


## Un nivel nuevo, sin meter en el arbol: instancia su escena o lo construye desde su mapa de
## datos. null si ese nivel no existe.
static func make_level(level_id: int) -> Level:
	var scene: PackedScene = get_scene(level_id)
	if scene != null:
		return scene.instantiate() as Level
	var def: LevelDef = LevelCatalog.get_def(level_id)
	if def != null:
		return LevelBuilder.build(def)
	return null


## Cuantos niveles de escena hay en la lista (el de prueba y los del tema clasico). Los mapas de
## datos no cuentan aqui: ver LevelCatalog.
static func get_level_count() -> int:
	return LEVELS.size()


## Nivel de la ronda `round_number` (la primera es la 1) de una partida que empezo en `first_level`:
## los de la lista van rotando en orden; un nivel de prueba se repite en todas las rondas.
static func get_round_level(first_level: int, round_number: int) -> int:
	if first_level < 0 or first_level >= LEVELS.size():
		return first_level
	return (first_level + round_number - 1) % LEVELS.size()


## Nombre del nivel para ensenar al jugador, leido de su mapa de datos o de su escena sin
## instanciarla; "" si no existe.
static func get_level_name(level_id: int) -> String:
	var scene: PackedScene = get_scene(level_id)
	if scene == null:
		var def: LevelDef = LevelCatalog.get_def(level_id)
		return def.display_name if def != null else ""
	var state: SceneState = scene.get_state()
	for index: int in state.get_node_property_count(0):
		if state.get_node_property_name(0, index) == &"display_name":
			return str(state.get_node_property_value(0, index))
	return ""


## Carga el nivel `level_id` (liberando el que hubiera). Devuelve false si ese nivel no existe.
func load_level(level_id: int) -> bool:
	if not has_level(level_id):
		push_error("LevelLoader: no existe el nivel %d" % level_id)
		return false
	unload_level()
	var started_usec: int = Time.get_ticks_usec()
	var level: Level = make_level(level_id)
	level.name = "Level"
	_slot.add_child(level)
	_level = level
	_level_id = level_id
	_last_load_ms = (Time.get_ticks_usec() - started_usec) / 1000.0
	level_loaded.emit(level_id)
	return true


## Quita el nivel activo. Sin nivel no hace nada.
func unload_level() -> void:
	if _level == null:
		return
	var old: Level = _level
	_level = null
	_level_id = NO_LEVEL
	# Se saca del arbol ya (para que el nombre "Level" quede libre) y se libera al final del frame.
	_slot.remove_child(old)
	old.queue_free()
	level_unloaded.emit()


## Nivel activo, o null si no hay.
func get_level() -> Level:
	return _level


func get_level_id() -> int:
	return _level_id


## Milisegundos que tardo la ultima carga (instanciar el nivel y meterlo en el arbol).
func get_last_load_ms() -> float:
	return _last_load_ms


## Avisos de "nivel cargado" enviados por este proceso.
func get_reports_sent() -> int:
	return _reports_sent


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOBBY:
		unload_level()
	elif phase == MatchState.Phase.LOADING:
		if not load_level(MatchState.level_id):
			return
		if debug_report_delay_ms == 0:
			_send_report(MatchState.round_number, MatchState.level_id)
		elif debug_report_delay_ms > 0:
			_pending_round = MatchState.round_number
			_pending_level = MatchState.level_id
			_pending_due_ms = Time.get_ticks_msec() + debug_report_delay_ms
			set_process(true)


func _send_report(round_number: int, level_id: int) -> void:
	_reports_sent += 1
	NetManager.send_request(
		Protocol.Request.LEVEL_LOADED,
		Protocol.encode_level_loaded(round_number, level_id),
	)
