extends Scenario
## Comprueba que motor de fisicas 2D corre DE VERDAD y que coincide con el configurado.
## Si la extension de Rapier no carga, Godot usa su motor por defecto sin avisar: una comparacion A/B
## sin esta sonda podria estar midiendo dos veces el mismo motor.
##
## Sonda de colision asimetrica: una bola que no enmascara al suelo cae sobre un suelo que si la
## enmascara. Godot Physics decide por el lado que se mueve (la bola lo atraviesa); Rapier colisiona
## si cualquiera de los dos enmascara al otro (la bola se queda encima).

const LAYER_PROBE: int = 1 << 20
const LAYER_FLOOR: int = 1 << 21
const TICKS: int = 120
const FLOOR_RECT: Rect2 = Rect2(-200.0, 100.0, 400.0, 48.0)
const ENGINE_GODOT: String = "GodotPhysics2D"
const ENGINE_RAPIER: String = "Rapier2D"

var _probe: RigidBody2D = null


func max_ticks() -> int:
	return TICKS


func setup() -> void:
	frame_camera(Rect2(-400.0, -200.0, 800.0, 600.0))
	var floor_body: StaticBody2D = add_static_box(FLOOR_RECT, LAYER_FLOOR)
	floor_body.collision_mask = LAYER_PROBE
	_probe = RigidBody2D.new()
	_probe.collision_layer = LAYER_PROBE
	_probe.collision_mask = 0
	_probe.can_sleep = false
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 10.0
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	_probe.add_child(shape_node)
	get_world_slot("Entities").add_child(_probe)


func step(tick: int) -> void:
	if tick < TICKS:
		return
	var setting: String = str(ProjectSettings.get_setting("physics/2d/physics_engine", "DEFAULT"))
	var expected: String = ENGINE_RAPIER if setting == ENGINE_RAPIER else ENGINE_GODOT
	var rested: bool = _probe.global_position.y < FLOOR_RECT.position.y
	var detected: String = ENGINE_RAPIER if rested else ENGINE_GODOT
	metrics["engine_setting"] = setting
	metrics["engine_expected"] = expected
	metrics["engine_detected"] = detected
	metrics["probe_y"] = snappedf(_probe.global_position.y, 0.1)
	finish(detected == expected, "ENGINE_MISMATCH: configurado %s, corre %s" % [expected, detected])
