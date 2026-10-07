class_name Stickman
extends Node2D
## Un stickman simulado por fisicas: 11 cuerpos y 10 articulaciones, hijos directos de este nodo.
##
## Este nodo NO se mueve nunca despues de crearse (en Godot 4.7 mover un ancestro de un RigidBody2D
## lo congela o le da tirones). Su `position` es solo donde aparecio: para saber donde esta el
## personaje hay que usar get_center(). Reaparecer = liberar este nodo y crear otro.

var player_id: int = -1
var segments: Array[Segment] = []
var joints: Array[PinJoint2D] = []

var _config: StickmanConfig = null
var _view: StickmanView = null
var _total_mass: float = 0.0
## Pivote de cada articulacion en coordenadas locales del padre y del hijo, para medir su separacion.
var _anchors_parent: PackedVector2Array = PackedVector2Array()
var _anchors_child: PackedVector2Array = PackedVector2Array()


## Crea un stickman de pie con la cadera en `hip_position`. Hay que anadirlo al arbol despues.
static func create(
	config: StickmanConfig,
	p_player_id: int,
	hip_position: Vector2,
	color: Color,
) -> Stickman:
	var stickman: Stickman = Stickman.new()
	stickman.player_id = p_player_id
	stickman.position = hip_position
	stickman._config = config
	stickman._total_mass = config.get_total_mass()
	stickman.segments = StickmanBuilder.build_segments(stickman, config, p_player_id)
	stickman.joints = StickmanBuilder.build_joints(stickman, config, stickman.segments)
	stickman._store_anchors()

	stickman._view = StickmanView.new()
	stickman._view.name = "View"
	stickman._view.setup(config, color)
	stickman.add_child(stickman._view)
	return stickman


func _ready() -> void:
	_view.set_pose(get_pose())


func _process(_delta: float) -> void:
	_view.set_pose(get_pose())


## Posicion del personaje: el centro de la cadera.
func get_center() -> Vector2:
	return segments[Segment.Id.HIP].global_position


## Velocidad del centro de masas.
func get_velocity() -> Vector2:
	var momentum: Vector2 = Vector2.ZERO
	for segment: Segment in segments:
		momentum += segment.linear_velocity * segment.mass
	return momentum / _total_mass


## Pose actual: x, y y rotacion global de cada segmento, en orden de Segment.Id.
func get_pose() -> PackedFloat32Array:
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		var segment: Segment = segments[id]
		pose[id * 3] = segment.global_position.x
		pose[id * 3 + 1] = segment.global_position.y
		pose[id * 3 + 2] = segment.global_rotation
	return pose


## Distancia (px) entre los dos lados de la articulacion que mas se ha separado. 0 = ragdoll intacto.
func get_max_joint_separation() -> float:
	var worst: float = 0.0
	for index: int in StickmanConfig.JOINT_COUNT:
		worst = maxf(worst, get_joint_separation(index))
	return worst


## Distancia (px) entre los dos lados de una articulacion (indice de StickmanConfig.Joint).
func get_joint_separation(index: int) -> float:
	var parent: Segment = segments[StickmanConfig.JOINT_PARENT[index]]
	var child: Segment = segments[StickmanConfig.JOINT_CHILD[index]]
	return parent.to_global(_anchors_parent[index]).distance_to(
		child.to_global(_anchors_child[index])
	)


## Velocidad lineal mas alta entre todos los segmentos.
func get_max_segment_speed() -> float:
	var fastest: float = 0.0
	for segment: Segment in segments:
		fastest = maxf(fastest, segment.linear_velocity.length())
	return fastest


## Verdadero si algun cuerpo tiene posicion, rotacion o velocidad no finita (NaN o infinito).
func has_invalid_state() -> bool:
	for segment: Segment in segments:
		var position_ok: bool = (
			segment.global_position.is_finite() and is_finite(segment.global_rotation)
		)
		var velocity_ok: bool = (
			segment.linear_velocity.is_finite() and is_finite(segment.angular_velocity)
		)
		if not (position_ok and velocity_ok):
			return true
	return false


func _store_anchors() -> void:
	var centers: PackedVector2Array = _config.get_center_offsets()
	var pivots: PackedVector2Array = _config.get_pivot_offsets()
	_anchors_parent.resize(StickmanConfig.JOINT_COUNT)
	_anchors_child.resize(StickmanConfig.JOINT_COUNT)
	for index: int in StickmanConfig.JOINT_COUNT:
		# De pie todos los cuerpos tienen rotacion 0: el ancla local es la diferencia de posiciones.
		_anchors_parent[index] = pivots[index] - centers[StickmanConfig.JOINT_PARENT[index]]
		_anchors_child[index] = pivots[index] - centers[StickmanConfig.JOINT_CHILD[index]]
