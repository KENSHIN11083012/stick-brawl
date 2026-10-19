class_name ScenePose
extends RefCounted
## Poses de stickman para las escenas mudas del lore (docs/LORE.md), sin fisica: a partir de donde esta la
## cadera, hacia donde mira y el angulo de cada segmento, da los 33 numeros que dibuja StickmanView (los
## mismos que da Stickman.get_pose). Cinematica directa con la geometria de StickmanConfig: con todos los
## angulos a 0 sale la pose de pie de reposo.
##
## Angulos: uno por segmento, en orden de Segment.Id, en grados "hacia delante" (StickmanConfig.to_godot_angle):
## 0 = como de pie; un brazo a 90 apunta hacia delante y a 180 hacia arriba; el torso a 90 esta tumbado hacia
## delante. Son angulos absolutos (respecto a la vertical), no respecto al padre: asi se escriben mas facil.
##
## Las poses con nombre (PRESETS) son las que usan las escenas; blend() mezcla dos para animar.

const STAND: StringName = &"stand"
const RUN_A: StringName = &"run_a"
const RUN_B: StringName = &"run_b"
const PUNCH: StringName = &"punch"
const REACH_UP: StringName = &"reach_up"
const CHEER: StringName = &"cheer"
const CROUCH: StringName = &"crouch"
const LIE: StringName = &"lie"
const LOOK_UP: StringName = &"look_up"
const STOMP: StringName = &"stomp"
const SIT: StringName = &"sit"

## Grados por segmento: HEAD, CHEST, HIP, UPPER_ARM_NEAR, FOREARM_NEAR, UPPER_ARM_FAR, FOREARM_FAR,
## THIGH_NEAR, SHIN_NEAR, THIGH_FAR, SHIN_FAR.
const PRESETS: Dictionary[StringName, Array] = {
	STAND: [0.0, 0.0, 0.0, 8.0, 14.0, -8.0, -2.0, 4.0, 0.0, -4.0, 0.0],
	RUN_A: [8.0, 14.0, 6.0, -40.0, 30.0, 50.0, 100.0, 45.0, -10.0, -30.0, -75.0],
	RUN_B: [8.0, 14.0, 6.0, 50.0, 100.0, -40.0, 30.0, -30.0, -75.0, 45.0, -10.0],
	PUNCH: [4.0, 10.0, 4.0, 90.0, 90.0, -20.0, 60.0, 25.0, 0.0, -25.0, -10.0],
	REACH_UP: [-10.0, -4.0, 0.0, 165.0, 175.0, 20.0, 40.0, 4.0, 0.0, -4.0, 0.0],
	CHEER: [-8.0, -4.0, 0.0, 170.0, 180.0, 150.0, 170.0, 10.0, 0.0, -10.0, 0.0],
	CROUCH: [10.0, 20.0, 10.0, 40.0, 80.0, 20.0, 70.0, 80.0, -20.0, 70.0, -30.0],
	LIE: [90.0, 90.0, 90.0, 120.0, 140.0, 60.0, 80.0, 95.0, 90.0, 80.0, 85.0],
	LOOK_UP: [-30.0, -6.0, 0.0, 20.0, 40.0, -10.0, 10.0, 4.0, 0.0, -4.0, 0.0],
	STOMP: [6.0, 10.0, 4.0, 30.0, 60.0, -30.0, 10.0, 70.0, 0.0, -6.0, 0.0],
	SIT: [0.0, 0.0, 0.0, 20.0, 60.0, 10.0, 50.0, 90.0, 0.0, 85.0, 0.0],
}


## Los grados de una pose con nombre (copia), o los de STAND si no existe.
static func preset(name: StringName) -> PackedFloat32Array:
	var values: Array = PRESETS.get(name, PRESETS[STAND])
	var angles: PackedFloat32Array = PackedFloat32Array()
	for value: Variant in values:
		angles.append(value as float)
	return angles


## Mezcla de dos juegos de grados (t = 0 da `a`, t = 1 da `b`).
static func blend(a: PackedFloat32Array, b: PackedFloat32Array, t: float) -> PackedFloat32Array:
	var mixed: PackedFloat32Array = PackedFloat32Array()
	mixed.resize(Segment.COUNT)
	for index: int in Segment.COUNT:
		mixed[index] = lerpf(a[index], b[index], t)
	return mixed


## La pose (33 numeros) con el centro de la cadera en `hip`, mirando a `facing` (+1 derecha, -1 izquierda).
static func build(
	config: StickmanConfig,
	hip: Vector2,
	facing: int,
	angles: PackedFloat32Array,
) -> PackedFloat32Array:
	var rest_centers: PackedVector2Array = config.get_center_offsets()
	var rest_pivots: PackedVector2Array = config.get_pivot_offsets()
	var rotations: PackedFloat32Array = PackedFloat32Array()
	rotations.resize(Segment.COUNT)
	for segment: int in Segment.COUNT:
		rotations[segment] = config.to_godot_angle(segment, angles[segment], facing)
	var centers: PackedVector2Array = PackedVector2Array()
	centers.resize(Segment.COUNT)
	centers[Segment.Id.HIP] = hip
	# Las articulaciones van con los padres antes que los hijos (StickmanConfig.JOINT_CHILD).
	for joint: int in StickmanConfig.JOINT_COUNT:
		var parent: int = StickmanConfig.JOINT_PARENT[joint]
		var child: int = StickmanConfig.JOINT_CHILD[joint]
		var pivot: Vector2 = (
			centers[parent] + (rest_pivots[joint] - rest_centers[parent]).rotated(rotations[parent])
		)
		centers[child] = pivot + (
			rest_centers[child] - rest_pivots[joint]
		).rotated(rotations[child])
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(StickmanView.POSE_FLOATS)
	for segment: int in Segment.COUNT:
		pose[segment * 3] = centers[segment].x
		pose[segment * 3 + 1] = centers[segment].y
		pose[segment * 3 + 2] = rotations[segment]
	return pose


## La pose apoyada en el suelo: la misma que build() pero con la cadera a la altura que deja el punto mas
## bajo del cuerpo justo en `ground_y`, con la cadera en `hip_x`.
static func build_on_ground(
	config: StickmanConfig,
	hip_x: float,
	ground_y: float,
	facing: int,
	angles: PackedFloat32Array,
) -> PackedFloat32Array:
	var trial: PackedFloat32Array = build(config, Vector2(hip_x, 0.0), facing, angles)
	var lowest: float = get_lowest_y(config, trial)
	return build(config, Vector2(hip_x, ground_y - lowest), facing, angles)


## Y del punto mas bajo de una pose (extremos de cada hueso y borde de la cabeza).
static func get_lowest_y(config: StickmanConfig, pose: PackedFloat32Array) -> float:
	var lowest: float = -INF
	for segment: int in Segment.COUNT:
		var center: Vector2 = Vector2(pose[segment * 3], pose[segment * 3 + 1])
		if segment == Segment.Id.HEAD:
			lowest = maxf(lowest, center.y + config.radii[segment])
			continue
		var half: Vector2 = Vector2(0.0, config.bone_lengths[segment] * 0.5).rotated(
			pose[segment * 3 + 2]
		)
		lowest = maxf(lowest, maxf(center.y + half.y, center.y - half.y))
	return lowest


## Donde esta la cabeza de una pose (para poner la corona encima).
static func get_head(pose: PackedFloat32Array) -> Vector2:
	return Vector2(pose[Segment.Id.HEAD * 3], pose[Segment.Id.HEAD * 3 + 1])


## Donde esta la mano cercana de una pose (el final del antebrazo cercano).
static func get_near_hand(config: StickmanConfig, pose: PackedFloat32Array) -> Vector2:
	var at: int = Segment.Id.FOREARM_NEAR * 3
	var half: Vector2 = Vector2(0.0, config.bone_lengths[Segment.Id.FOREARM_NEAR] * 0.5)
	return Vector2(pose[at], pose[at + 1]) + half.rotated(pose[at + 2])
