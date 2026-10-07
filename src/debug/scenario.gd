class_name Scenario
extends Node
## Guion de prueba que DebugHarness corre dentro del juego real y que termina solo con un veredicto.
## Cada escenario vive en res://src/debug/scenarios/sc_<nombre>.gd y hereda de esta clase.
## Reglas: contar ticks de fisica, nunca segundos; afirmar umbrales, nunca trayectorias exactas.

signal finished(passed: bool, message: String)

## Semilla de la corrida (--seed). Todo el azar del escenario sale de aqui.
var seed_value: int = 1
## Medidas que se vuelcan al JSON de resultado.
var metrics: Dictionary = { }
## Codigo de salida del proceso al terminar. -1 = el normal (0 si pasa, 1 si falla).
var exit_code: int = -1

var _done: bool = false


## Ticks de fisica que el escenario espera durar. El vigilante corta a los max_ticks() + 600.
func max_ticks() -> int:
	return 600


## Se llama una vez, con la escena principal ya en el arbol.
func setup() -> void:
	pass


## Se llama en cada tick de fisica; el primero es el tick 1.
func step(_tick: int) -> void:
	pass


func is_done() -> bool:
	return _done


## Cierra el escenario. Las llamadas posteriores se ignoran.
func finish(passed: bool, message: String = "") -> void:
	if _done:
		return
	_done = true
	finished.emit(passed, message)


## Abre la sesion de red que pidan los argumentos; sin ellos no hace nada (partida local).
##   --host --port=<n> --bind=<ip> --ready-file=<ruta>   hostea y avisa al lanzador de que ya escucha
##   --join=<ip> --port=<n>                              empieza a conectarse
## Si no se puede, cierra el escenario como fallido y devuelve false.
func start_net_from_args() -> bool:
	var port: int = CmdArgs.get_int("port", Protocol.DEFAULT_PORT)
	if CmdArgs.has_flag("host"):
		var error: Error = NetManager.host(port, CmdArgs.get_string("bind", "127.0.0.1"))
		if error != OK:
			finish(false, "no se pudo hostear en el puerto %d (error %d)" % [port, error])
			return false
		return write_ready_file()
	if CmdArgs.has_flag("join"):
		var error: Error = NetManager.join(CmdArgs.get_string("join", "127.0.0.1"), port)
		if error != OK:
			finish(false, "no se pudo empezar a conectar (error %d)" % error)
			return false
	return true


## (Host) Avisa al lanzador de que este proceso ya escucha: los clientes no se lanzan hasta que
## existe el archivo de --ready-file. Sin ese argumento no hace nada. Si no se puede escribir, cierra
## el escenario como fallido y devuelve false.
func write_ready_file() -> bool:
	var ready_path: String = CmdArgs.get_string("ready-file")
	if ready_path.is_empty():
		return true
	var file: FileAccess = FileAccess.open(ready_path, FileAccess.WRITE)
	if file == null:
		finish(false, "no se pudo escribir %s" % ready_path)
		return false
	file.store_string("listening")
	file.close()
	return true


## Contenedor fijo de la escena principal: "LevelSlot", "Players", "Entities" o "Fx".
func get_world_slot(slot: String) -> Node:
	return get_tree().current_scene.get_node("World/%s" % slot)


## Encuadra la camara fija en un rectangulo del mundo.
func frame_camera(rect: Rect2) -> void:
	(get_tree().current_scene.get_node("CameraRig") as FixedCamera).frame(rect)


## Instancia un nivel bajo World/LevelSlot y lo encuadra.
func add_level(scene: PackedScene) -> Level:
	var level: Level = scene.instantiate() as Level
	level.name = "Level"
	get_world_slot("LevelSlot").add_child(level)
	frame_camera(level.get_camera_rect())
	return level


## Crea una caja estatica visible (suelo, pared) bajo World/LevelSlot. `rect` en coordenadas globales.
func add_static_box(rect: Rect2, layer: int = Layers.WORLD_SOLID) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.position = rect.get_center()
	body.collision_layer = layer
	body.collision_mask = 0
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	body.add_child(shape_node)
	var half: Vector2 = rect.size * 0.5
	var visual: Polygon2D = Polygon2D.new()
	visual.polygon = PackedVector2Array(
		[
			Vector2(-half.x, -half.y),
			Vector2(half.x, -half.y),
			Vector2(half.x, half.y),
			Vector2(-half.x, half.y),
		]
	)
	visual.color = Level.COLOR_ONEWAY if layer == Layers.WORLD_ONEWAY else Level.COLOR_SOLID
	body.add_child(visual)
	get_world_slot("LevelSlot").add_child(body)
	return body


## Crea un stickman amarillo con la cadera en `hip_position` y lo anade bajo World/Players.
func spawn_stickman(config: StickmanConfig, hip_position: Vector2, player_id: int = 0) -> Stickman:
	var stickman: Stickman = Stickman.create(config, player_id, hip_position, Color(1.0, 0.85, 0.2))
	get_world_slot("Players").add_child(stickman)
	return stickman
