class_name StickmanConfig
extends Resource
## Medidas y parametros fisicos del stickman. Los valores viven en data/stickman_config.tres;
## la topologia (que hueso cuelga de cual) es fija y esta en las tablas de abajo.
##
## Convencion: de pie, todos los huesos estan verticales con rotation = 0. Las posiciones se dan
## relativas al centro de la cadera, con Y positiva hacia abajo.

enum Joint {
	WAIST,
	NECK,
	SHOULDER_NEAR,
	ELBOW_NEAR,
	SHOULDER_FAR,
	ELBOW_FAR,
	HIP_NEAR,
	KNEE_NEAR,
	HIP_FAR,
	KNEE_FAR,
}

const JOINT_COUNT: int = 10
const JOINT_NAMES: Array[StringName] = [
	&"Waist",
	&"Neck",
	&"ShoulderNear",
	&"ElbowNear",
	&"ShoulderFar",
	&"ElbowFar",
	&"HipNear",
	&"KneeNear",
	&"HipFar",
	&"KneeFar",
]
## Por articulacion, en orden de Joint y con los padres siempre antes que sus hijos.
const JOINT_CHILD: Array[int] = [
	Segment.Id.CHEST,
	Segment.Id.HEAD,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]
const JOINT_PARENT: Array[int] = [
	Segment.Id.HIP,
	Segment.Id.CHEST,
	Segment.Id.CHEST,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.CHEST,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.HIP,
	Segment.Id.THIGH_NEAR,
	Segment.Id.HIP,
	Segment.Id.THIGH_FAR,
]
## Extremo del padre donde va el pivote: -1 = arriba, +1 = abajo.
const JOINT_PARENT_END: Array[float] = [-1.0, -1.0, -1.0, 1.0, -1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## Hacia donde cuelga el hijo desde el pivote: -1 = hacia arriba, +1 = hacia abajo.
const JOINT_CHILD_DIR: Array[float] = [-1.0, -1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
## 1 si el pivote se desplaza `shoulder_drop` hacia abajo desde el extremo del padre (hombros).
const JOINT_USES_SHOULDER_DROP: Array[float] = [0.0, 0.0, 1.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0]

@export_group("Por segmento (orden de Segment.Id)")
@export var masses: PackedFloat32Array = PackedFloat32Array(
	[1.0, 2.5, 2.5, 0.6, 0.5, 0.6, 0.5, 1.0, 0.8, 1.0, 0.8]
)
## Distancia entre los dos extremos del hueso (px).
@export var bone_lengths: PackedFloat32Array = PackedFloat32Array(
	[20.0, 28.0, 14.0, 20.0, 20.0, 20.0, 20.0, 24.0, 24.0, 24.0, 24.0]
)
## Radio de la capsula de colision (de la cabeza, el radio del circulo).
@export var radii: PackedFloat32Array = PackedFloat32Array(
	[10.0, 6.0, 6.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0]
)
## Altura total de la capsula de colision, tapas incluidas (la cabeza la ignora).
@export var capsule_heights: PackedFloat32Array = PackedFloat32Array(
	[20.0, 40.0, 26.0, 28.0, 28.0, 28.0, 28.0, 32.0, 32.0, 32.0, 32.0]
)
@export var angular_damps: PackedFloat32Array = PackedFloat32Array(
	[2.0, 2.0, 2.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0, 4.0]
)
@export var frictions: PackedFloat32Array = PackedFloat32Array(
	[0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.9, 0.4, 0.9]
)

@export_group("Cuerpo")
## Cuanto baja el hombro respecto al extremo superior del pecho (px).
@export var shoulder_drop: float = 2.0
@export var max_linear_speed: float = 3250.0
@export var max_angular_speed: float = 40.0

@export_group("Dibujo")
@export var line_width: float = 8.0


## Centro de cada segmento de pie, relativo al centro de la cadera.
func get_center_offsets() -> PackedVector2Array:
	var centers: PackedVector2Array = PackedVector2Array()
	centers.resize(Segment.COUNT)
	for joint: int in JOINT_COUNT:
		var child: int = JOINT_CHILD[joint]
		var pivot: Vector2 = _pivot_from(joint, centers)
		centers[child] = pivot + Vector2(0.0, JOINT_CHILD_DIR[joint] * bone_lengths[child] * 0.5)
	return centers


## Pivote de cada articulacion de pie, relativo al centro de la cadera.
func get_pivot_offsets() -> PackedVector2Array:
	var centers: PackedVector2Array = get_center_offsets()
	var pivots: PackedVector2Array = PackedVector2Array()
	pivots.resize(JOINT_COUNT)
	for joint: int in JOINT_COUNT:
		pivots[joint] = _pivot_from(joint, centers)
	return pivots


## Momento de inercia de un segmento respecto a su centro (capsula aproximada como varilla gruesa;
## la cabeza como disco). Se fija explicito para que no dependa del motor de fisicas.
func get_inertia(segment: int) -> float:
	var mass: float = masses[segment]
	var radius: float = radii[segment]
	if segment == Segment.Id.HEAD:
		return mass * radius * radius * 0.5
	var width: float = 2.0 * radius
	var height: float = capsule_heights[segment]
	return mass * (width * width + height * height) / 12.0


func get_total_mass() -> float:
	var total: float = 0.0
	for mass: float in masses:
		total += mass
	return total


## Altura de pie, de la planta del pie a la coronilla.
func get_total_height() -> float:
	var centers: PackedVector2Array = get_center_offsets()
	var top: float = INF
	var bottom: float = -INF
	for segment: int in Segment.COUNT:
		top = minf(top, centers[segment].y - bone_lengths[segment] * 0.5)
		bottom = maxf(bottom, centers[segment].y + bone_lengths[segment] * 0.5)
	return bottom - top


## Distancia del centro de la cadera a la planta del pie, de pie.
func get_hip_height() -> float:
	var centers: PackedVector2Array = get_center_offsets()
	return centers[Segment.Id.SHIN_NEAR].y + bone_lengths[Segment.Id.SHIN_NEAR] * 0.5


## Lista de problemas de la configuracion; vacia si es valida.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var arrays: Dictionary[String, PackedFloat32Array] = {
		"masses": masses,
		"bone_lengths": bone_lengths,
		"radii": radii,
		"capsule_heights": capsule_heights,
		"angular_damps": angular_damps,
		"frictions": frictions,
	}
	for key: String in arrays:
		if arrays[key].size() != Segment.COUNT:
			problems.append(
				"%s tiene %d valores; hacen falta %d" % [key, arrays[key].size(), Segment.COUNT]
			)
	if not problems.is_empty():
		return problems
	var lightest: float = INF
	var heaviest: float = 0.0
	for segment: int in Segment.COUNT:
		if masses[segment] <= 0.0 or bone_lengths[segment] <= 0.0 or radii[segment] <= 0.0:
			problems.append("%s tiene masa, largo o radio no positivo" % Segment.NAMES[segment])
		if segment != Segment.Id.HEAD and capsule_heights[segment] < 2.0 * radii[segment]:
			problems.append("%s: la capsula es mas corta que su diametro" % Segment.NAMES[segment])
		lightest = minf(lightest, masses[segment])
		heaviest = maxf(heaviest, masses[segment])
	# Por encima de ~10:1 las articulaciones de Godot Physics se vuelven inestables; se disena para 5:1.
	if heaviest / lightest > 5.0 + 0.001:
		problems.append("ratio de masas %.1f:1; el maximo es 5:1" % (heaviest / lightest))
	return problems


func _pivot_from(joint: int, centers: PackedVector2Array) -> Vector2:
	var parent: int = JOINT_PARENT[joint]
	var offset: float = JOINT_PARENT_END[joint] * bone_lengths[parent] * 0.5
	offset += JOINT_USES_SHOULDER_DROP[joint] * shoulder_drop
	return centers[parent] + Vector2(0.0, offset)
