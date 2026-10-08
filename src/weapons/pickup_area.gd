class_name PickupArea
extends Area2D
## Zona de un arma suelta que se puede recoger. Solo se deja detectar: capa `pickup`, mascara 0 y sin
## `monitoring` (plan 5.2). Quien detecta es el sensor que lleva en la cadera cada stickman simulado
## en este proceso (ver make_sensor), asi que solo el PC del dueno de un jugador sabe que su jugador
## toca un arma; lo demas lo decide el host.
## Existe en todos los procesos: en el host cuelga del cuerpo del arma, en los demas la coloca
## LooseWeapon donde se esta dibujando.

## Radio de la zona de un arma (px) y del sensor de un jugador. Un arma posada tiene el centro a
## 9 px del suelo y la cadera de un jugador de pie esta a 56: con 20 + 40 se recoge pasando a menos
## de unos 37 px en horizontal, y no saltando por encima.
const RADIUS: float = 20.0
const SENSOR_RADIUS: float = 40.0

var weapon_id: int = 0


static func create(p_weapon_id: int) -> PickupArea:
	var area: PickupArea = PickupArea.new()
	area.name = "Pickup"
	area.weapon_id = p_weapon_id
	area.collision_layer = Layers.PICKUP
	area.collision_mask = 0
	area.monitoring = false
	area.monitorable = true
	area.add_child(_make_circle(RADIUS))
	return area


## El sensor de un jugador: un Area2D que detecta las zonas de recogida. Hay que colgarlo de la
## cadera de un stickman simulado.
static func make_sensor() -> Area2D:
	var sensor: Area2D = Area2D.new()
	sensor.name = "PickupSensor"
	sensor.collision_layer = 0
	sensor.collision_mask = Layers.PICKUP
	sensor.monitoring = true
	sensor.monitorable = false
	sensor.add_child(_make_circle(SENSOR_RADIUS))
	return sensor


static func _make_circle(radius: float) -> CollisionShape2D:
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = radius
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "Shape"
	shape_node.shape = circle
	return shape_node
