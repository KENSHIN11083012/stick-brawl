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
##
## Ojo con el signo: los segmentos de arriba (cabeza, torso, cadera) y los de abajo (brazos, piernas) tienen
## "hacia delante" opuesto en Godot, asi que sumar lo mismo a todos NO gira el cuerpo entero. Para girarlo
## entero (volteretas, caidas) esta `tilt` en build(): se suma despues de pasar a Godot y es un giro rigido.
## Las poses tumbadas (LIE boca arriba, LIE_FRONT boca abajo) son el cuerpo recto girado 90 grados: el torso a
## -90 (o 90) y las piernas a 90 (o -90). Nunca torso y piernas hacia el mismo lado: eso lo dobla por la mitad.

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
## Andar: las dos posturas del paso (piernas y brazos alternos, menos que al correr).
const WALK_A: StringName = &"walk_a"
const WALK_B: StringName = &"walk_b"
## Patada alta hacia delante.
const KICK: StringName = &"kick"
## Uppercut: el puno hacia arriba, el cuerpo estirado.
const UPPERCUT: StringName = &"uppercut"
## Agachado del todo (esquivar por abajo).
const DUCK: StringName = &"duck"
## La Embestida de Rojo: inclinado hacia delante, hombro primero, brazos atras.
const DASH: StringName = &"dash"
## Derrape: echado hacia atras, las piernas por delante frenando.
const SKID: StringName = &"skid"
## La Onda de choque de Azul: el brazo estirado con la palma delante.
const BLAST: StringName = &"blast"
## Brazos cruzados (Azul, el listillo).
const CROSSED: StringName = &"crossed"
## Aterrizaje agachado, una rodilla abajo.
const LAND: StringName = &"land"
## Burla: un brazo arriba saludando.
const TAUNT: StringName = &"taunt"
## Enfadado: el puno en alto, agitandolo, inclinado hacia delante.
const ANGRY: StringName = &"angry"
const ANGRY_B: StringName = &"angry_b"
## Anticipacion del punetazo: el brazo atras, el cuerpo echado hacia atras.
const PUNCH_WINDUP: StringName = &"punch_windup"
## Recibir un golpe: la cabeza y el pecho hacia atras, los brazos sueltos.
const HURT: StringName = &"hurt"
## En el aire tras un golpe: brazos y piernas abiertos.
const FLY: StringName = &"fly"
## Anticipacion del pisoton: la rodilla bien arriba.
const STOMP_WINDUP: StringName = &"stomp_windup"
## Tumbado boca abajo.
const LIE_FRONT: StringName = &"lie_front"
## Sentado en el suelo, las piernas estiradas y apoyado en los brazos.
const SIT_GROUND: StringName = &"sit_ground"

## Grados por segmento: HEAD, CHEST, HIP, UPPER_ARM_NEAR, FOREARM_NEAR, UPPER_ARM_FAR, FOREARM_FAR,
## THIGH_NEAR, SHIN_NEAR, THIGH_FAR, SHIN_FAR.
const PRESETS: Dictionary[StringName, Array] = {
	STAND: [0.0, 0.0, 0.0, 8.0, 14.0, -8.0, -2.0, 4.0, 0.0, -4.0, 0.0],
	RUN_A: [8.0, 14.0, 6.0, -40.0, 30.0, 50.0, 100.0, 45.0, -10.0, -30.0, -75.0],
	RUN_B: [8.0, 14.0, 6.0, 50.0, 100.0, -40.0, 30.0, -30.0, -75.0, 45.0, -10.0],
	PUNCH: [8.0, 20.0, 8.0, 92.0, 90.0, -35.0, 20.0, 40.0, 0.0, -35.0, -15.0],
	REACH_UP: [-10.0, -4.0, 0.0, 165.0, 175.0, 20.0, 40.0, 4.0, 0.0, -4.0, 0.0],
	CHEER: [-8.0, -4.0, 0.0, 170.0, 180.0, 150.0, 170.0, 10.0, 0.0, -10.0, 0.0],
	CROUCH: [10.0, 20.0, 10.0, 40.0, 80.0, 20.0, 70.0, 80.0, -20.0, 70.0, -30.0],
	LIE: [-98.0, -90.0, -90.0, 96.0, 84.0, 78.0, 70.0, 92.0, 88.0, 80.0, 66.0],
	LOOK_UP: [-30.0, -6.0, 0.0, 20.0, 40.0, -10.0, 10.0, 4.0, 0.0, -4.0, 0.0],
	STOMP: [12.0, 16.0, 6.0, 40.0, 70.0, -40.0, -10.0, 35.0, 5.0, -20.0, -45.0],
	SIT: [0.0, 0.0, 0.0, 20.0, 60.0, 10.0, 50.0, 90.0, 0.0, 85.0, 0.0],
	KICK: [-6.0, -18.0, -10.0, 60.0, 30.0, -60.0, -30.0, 100.0, 96.0, -12.0, -24.0],
	UPPERCUT: [-12.0, -8.0, 0.0, 168.0, 176.0, -40.0, 10.0, 22.0, 0.0, -28.0, -36.0],
	DUCK: [26.0, 48.0, 24.0, 60.0, 130.0, 40.0, 120.0, 112.0, -30.0, 104.0, -42.0],
	DASH: [24.0, 48.0, 22.0, -70.0, -40.0, -80.0, -50.0, 62.0, 12.0, -55.0, -70.0],
	SKID: [-14.0, -24.0, -12.0, 50.0, 90.0, -40.0, 0.0, 48.0, 36.0, -26.0, -6.0],
	BLAST: [0.0, 6.0, 2.0, 90.0, 92.0, 70.0, 104.0, 26.0, 0.0, -26.0, -10.0],
	CROSSED: [-6.0, -3.0, 0.0, 42.0, 148.0, 38.0, 152.0, 6.0, 0.0, -6.0, 0.0],
	LAND: [28.0, 40.0, 18.0, 40.0, 10.0, -60.0, -80.0, 86.0, -8.0, -24.0, -100.0],
	ANGRY: [12.0, 14.0, 6.0, 150.0, 60.0, -20.0, 70.0, 20.0, 0.0, -20.0, -10.0],
	ANGRY_B: [8.0, 12.0, 6.0, 165.0, 95.0, -25.0, 60.0, 20.0, 0.0, -20.0, -10.0],
	TAUNT: [-10.0, -5.0, 0.0, 160.0, 125.0, -20.0, 10.0, 6.0, 0.0, -6.0, 0.0],
	WALK_A: [2.0, 4.0, 2.0, -18.0, -4.0, 18.0, 36.0, 24.0, 4.0, -18.0, -30.0],
	WALK_B: [2.0, 4.0, 2.0, 18.0, 36.0, -18.0, -4.0, -18.0, -30.0, 24.0, 4.0],
	PUNCH_WINDUP: [-4.0, -12.0, -4.0, -40.0, 110.0, 50.0, 130.0, 20.0, -5.0, -25.0, -30.0],
	HURT: [-35.0, -28.0, -10.0, 70.0, 120.0, 110.0, 160.0, 30.0, -20.0, -10.0, -40.0],
	FLY: [-20.0, -15.0, -10.0, 140.0, 175.0, 100.0, 150.0, 50.0, 10.0, -20.0, -60.0],
	STOMP_WINDUP: [-5.0, -8.0, 0.0, 70.0, 40.0, -70.0, -40.0, 105.0, 10.0, -5.0, -10.0],
	LIE_FRONT: [85.0, 90.0, 90.0, -84.0, -96.0, -100.0, -80.0, -88.0, -96.0, -95.0, -80.0],
	SIT_GROUND: [-5.0, 5.0, 0.0, -30.0, -20.0, -40.0, -20.0, 85.0, 85.0, 90.0, 90.0],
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
## `tilt`: giro del cuerpo entero alrededor de la cadera, en grados hacia delante (negativo, hacia atras).
static func build(
	config: StickmanConfig,
	hip: Vector2,
	facing: int,
	angles: PackedFloat32Array,
	tilt: float = 0.0,
) -> PackedFloat32Array:
	var rest_centers: PackedVector2Array = config.get_center_offsets()
	var rest_pivots: PackedVector2Array = config.get_pivot_offsets()
	var rotations: PackedFloat32Array = PackedFloat32Array()
	rotations.resize(Segment.COUNT)
	for segment: int in Segment.COUNT:
		rotations[segment] = (
			config.to_godot_angle(segment, angles[segment], facing) + deg_to_rad(tilt) * facing
		)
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
	tilt: float = 0.0,
) -> PackedFloat32Array:
	var trial: PackedFloat32Array = build(config, Vector2(hip_x, 0.0), facing, angles, tilt)
	var lowest: float = get_lowest_y(config, trial)
	return build(config, Vector2(hip_x, ground_y - lowest), facing, angles, tilt)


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


## Donde esta el centro del pecho de una pose.
static func get_chest(pose: PackedFloat32Array) -> Vector2:
	return Vector2(pose[Segment.Id.CHEST * 3], pose[Segment.Id.CHEST * 3 + 1])


## Angulo (grados, 0-180) entre el torso y el muslo cercano de una pose: 180 = recto, poco = doblado por la
## mitad. Para comprobar que una caida no parte el cuerpo.
static func get_fold_degrees(pose: PackedFloat32Array) -> float:
	var chest_rot: float = pose[Segment.Id.CHEST * 3 + 2]
	var thigh_rot: float = pose[Segment.Id.THIGH_NEAR * 3 + 2]
	# Del pecho hacia arriba (el resto del torso) y del muslo hacia abajo, en Godot.
	var up: Vector2 = Vector2(0.0, -1.0).rotated(chest_rot)
	var down: Vector2 = Vector2(0.0, 1.0).rotated(thigh_rot)
	return absf(rad_to_deg(up.angle_to(down)))


## Donde esta la cabeza de una pose (para poner la corona encima).
static func get_head(pose: PackedFloat32Array) -> Vector2:
	return Vector2(pose[Segment.Id.HEAD * 3], pose[Segment.Id.HEAD * 3 + 1])


## Donde esta la mano cercana de una pose (el final del antebrazo cercano).
static func get_near_hand(config: StickmanConfig, pose: PackedFloat32Array) -> Vector2:
	var at: int = Segment.Id.FOREARM_NEAR * 3
	var half: Vector2 = Vector2(0.0, config.bone_lengths[Segment.Id.FOREARM_NEAR] * 0.5)
	return Vector2(pose[at], pose[at + 1]) + half.rotated(pose[at + 2])
