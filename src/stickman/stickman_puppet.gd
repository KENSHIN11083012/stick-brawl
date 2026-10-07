class_name StickmanPuppet
extends Node2D
## Stickman de un jugador que simula OTRO proceso: no tiene cuerpos fisicos ni articulaciones, solo
## la vista, que se mueve con las poses que llegan por red. De momento se queda en la pose de pie
## donde aparecio; el movimiento llega con los snapshots (sub-fases 2d y 2e).

var player_id: int = -1

var _view: StickmanView = null
var _pose: PackedFloat32Array = PackedFloat32Array()


## Crea un titere de pie con la cadera en `hip_position`. Hay que anadirlo al arbol despues.
static func create(
	config: StickmanConfig,
	p_player_id: int,
	hip_position: Vector2,
	color: Color,
) -> StickmanPuppet:
	var result: StickmanPuppet = StickmanPuppet.new()
	result.player_id = p_player_id
	result.position = hip_position
	result._view = StickmanView.new()
	result._view.name = "View"
	result._view.setup(config, color)
	result.add_child(result._view)
	result.set_pose(make_standing_pose(config, hip_position))
	return result


func set_pose(pose: PackedFloat32Array) -> void:
	if pose.size() != StickmanView.POSE_FLOATS:
		return
	_pose = pose
	_view.set_pose(pose)


func get_pose() -> PackedFloat32Array:
	return _pose


## Posicion del personaje: el centro de la cadera en la ultima pose recibida.
func get_center() -> Vector2:
	return Vector2(_pose[Segment.Id.HIP * 3], _pose[Segment.Id.HIP * 3 + 1])


## Pose de pie (33 numeros: x, y, rotacion por segmento) con la cadera en `hip_position`.
static func make_standing_pose(config: StickmanConfig, hip_position: Vector2) -> PackedFloat32Array:
	var centers: PackedVector2Array = config.get_center_offsets()
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		pose[id * 3] = hip_position.x + centers[id].x
		pose[id * 3 + 1] = hip_position.y + centers[id].y
		pose[id * 3 + 2] = 0.0
	return pose
