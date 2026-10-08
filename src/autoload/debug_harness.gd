extends Node
## Corre un escenario de prueba pedido por linea de comandos y cierra el juego con un veredicto.
## Inerte si no se pasa --scenario. Argumentos (despues de "--"):
##   --scenario=<nombre>   carga res://src/debug/scenarios/sc_<nombre>.gd
##   --out=<ruta.json>     vuelca el resultado (ruta absoluta)
##   --shot=<ruta.png>     guarda una captura al terminar (solo con ventana)
##   --shot-tick=<n>       toma la captura en ese tick en vez de al terminar (para ver movimiento)
##   --seed=<n>            semilla del escenario (por defecto 1)
## Salida: una linea "SCENARIO_RESULT {json}" y el centinela "HARNESS_DONE ok" o "HARNESS_DONE fail: <motivo>".

const SCENARIO_DIR: String = "res://src/debug/scenarios/"
const WATCHDOG_EXTRA_TICKS: int = 600
const EXIT_OK: int = 0
const EXIT_FAIL: int = 1
const EXIT_BAD_SCENARIO: int = 2
const EXIT_WATCHDOG: int = 3

var _scenario: Scenario = null
var _scenario_name: String = ""
var _tick: int = 0
var _closing: bool = false
var _shot_taken: bool = false


func _ready() -> void:
	# El harness (y el escenario, que es su hijo) sigue contando ticks aunque el juego este en pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_physics_process(false)
	_scenario_name = CmdArgs.get_string("scenario")
	if _scenario_name.is_empty():
		return
	# Los autoloads entran al arbol antes que la escena principal: esperar un frame.
	await get_tree().process_frame
	_start()


func _physics_process(_delta: float) -> void:
	if _closing or _scenario == null:
		return
	_tick += 1
	_scenario.step(_tick)
	if _tick == CmdArgs.get_int("shot-tick", -1):
		_shot_taken = true
		_save_shot(CmdArgs.get_string("shot"))
	if not _scenario.is_done() and _tick > _scenario.max_ticks() + WATCHDOG_EXTRA_TICKS:
		_close(false, "watchdog: el escenario no termino", EXIT_WATCHDOG)


func _start() -> void:
	var path: String = "%ssc_%s.gd" % [SCENARIO_DIR, _scenario_name]
	if not ResourceLoader.exists(path):
		_close(false, "no existe %s" % path, EXIT_BAD_SCENARIO)
		return
	var script: GDScript = load(path) as GDScript
	# Un script con error de parseo se carga pero no se puede instanciar.
	if script == null or not script.can_instantiate():
		_close(false, "%s no compila" % path, EXIT_BAD_SCENARIO)
		return
	var node: Scenario = script.new() as Scenario
	if node == null:
		_close(false, "%s no hereda de Scenario" % path, EXIT_BAD_SCENARIO)
		return
	_scenario = node
	_scenario.name = "Scenario"
	_scenario.seed_value = CmdArgs.get_int("seed", 1)
	_scenario.finished.connect(_on_scenario_finished)
	add_child(_scenario)
	_scenario.setup()
	set_physics_process(true)


func _on_scenario_finished(passed: bool, message: String) -> void:
	var code: int = EXIT_OK if passed else EXIT_FAIL
	if _scenario.exit_code >= 0:
		code = _scenario.exit_code
	_close(passed, message, code)


func _close(passed: bool, message: String, exit_code: int) -> void:
	if _closing:
		return
	_closing = true
	var result: Dictionary = {
		"scenario": _scenario_name,
		"passed": passed,
		"message": "" if passed else message,
		"ticks": _tick,
		"seed": CmdArgs.get_int("seed", 1),
		"headless": _is_headless(),
		"physics_engine": str(ProjectSettings.get_setting("physics/2d/physics_engine", "DEFAULT")),
		"metrics": _scenario.metrics if _scenario != null else { },
	}
	print("SCENARIO_RESULT ", JSON.stringify(result))
	_write_json(CmdArgs.get_string("out"), result)
	if not _shot_taken:
		await _save_shot(CmdArgs.get_string("shot"))
	print("HARNESS_DONE ok" if passed else "HARNESS_DONE fail: %s" % message)
	get_tree().quit(exit_code)


func _write_json(path: String, data: Dictionary) -> void:
	if path.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("DebugHarness: no se pudo escribir %s" % path)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func _save_shot(path: String) -> void:
	if path.is_empty():
		return
	if _is_headless():
		print("DebugHarness: sin captura en --headless")
		return
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	# Con HDR 2D el viewport guarda color lineal: sin convertir, el PNG sale mucho mas oscuro que la pantalla.
	# La conversion va en medio flotante (ShotImage): pasar antes a 8 bits lineales aplasta los tonos
	# oscuros y el fondo sale a bandas.
	if get_viewport().use_hdr_2d:
		image = ShotImage.to_srgb8(image)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err: Error = image.save_png(path)
	if err != OK:
		push_error("DebugHarness: no se pudo guardar %s (error %d)" % [path, err])


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"
