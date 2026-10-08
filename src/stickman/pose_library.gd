class_name PoseLibrary
extends RefCounted
## Poses objetivo del stickman: un angulo por segmento, en orden de Segment.Id, en grados y con
## "hacia delante" positivo. Cada angulo es absoluto o relativo al padre segun
## StickmanConfig.muscle_spaces. La conversion a radianes de Godot (y el espejado al mirar a la
## izquierda) la hace StickmanConfig.to_godot_angle().
##
## Orden: cabeza, pecho, cadera, brazo cercano, antebrazo cercano, brazo lejano, antebrazo lejano,
## muslo cercano, pantorrilla cercana, muslo lejano, pantorrilla lejana.
## Son valores de partida; se afinan en docs/TUNING.md.

const STAND: Array[float] = [0.0, 0.0, 0.0, 15.0, 25.0, -10.0, 25.0, 8.0, -10.0, -8.0, -10.0]
const JUMP_RISE: Array[float] = [
	0.0,
	-5.0,
	0.0,
	150.0,
	20.0,
	150.0,
	20.0,
	25.0,
	-35.0,
	-10.0,
	-35.0,
]
const FALL: Array[float] = [0.0, 5.0, 0.0, 70.0, 40.0, 70.0, 40.0, 20.0, -40.0, -20.0, -40.0]
## Lanzado y aturdido: encogido y suelto, con las rodillas dobladas. Con la fuerza del aturdimiento los
## musculos apenas tiran hacia ella, pero basta para que no vuele tieso ni caiga con las piernas
## estiradas (asi rebotaba en ellas como en una pertiga; medido en 4e).
const TUMBLE: Array[float] = [15.0, 10.0, 0.0, 55.0, 70.0, -35.0, 55.0, 35.0, -80.0, -15.0, -55.0]

## Columnas de poses de ataque: cada una tiene una pose de preparacion y otra de golpe. AttackData
## guarda cual usa por su numero, asi que el orden no se cambia: solo se anade al final.
enum AttackPose {
	PUNCH,
}

## Punetazo con el brazo cercano (docs/PLAN.md 5.3). Preparacion: torso algo hacia atras y brazo
## recogido. Golpe: torso hacia delante y brazo estirado al frente.
const PUNCH_PREP: Array[float] = [
	0.0,
	-10.0,
	0.0,
	-30.0,
	110.0,
	20.0,
	110.0,
	10.0,
	-15.0,
	-15.0,
	-15.0,
]
const PUNCH_STRIKE: Array[float] = [0.0, 15.0, 8.0, 85.0, 5.0, 20.0, 5.0, 10.0, -15.0, -15.0, -15.0]

## Punetazo apuntado. Con el brazo doblado PUNCH_CHAMBER_BEND grados por el codo y el hombro girado
## la mitad hacia atras, el puno queda recogido delante del hombro, sobre la misma linea por la que
## luego sale: estirar desde ahi es un golpe recto hacia donde se apunta, no un arco desde la cadera.
const PUNCH_CHAMBER_BEND: float = 125.0
## Mientras se carga el golpe, el torso se echa un poco hacia atras (en la pose de golpe va hacia
## delante).
const PUNCH_CHAMBER_CHEST: float = -5.0
## Lo que sube el brazo por encima de la horizontal en el golpe sin apuntar (el pecho inclinado 15,
## el hombro a 85 y medio codo): se conserva al apuntar en horizontal y se va quitando hacia la
## vertical, donde el peso del brazo ya no lo descuelga.
const PUNCH_LINE_LIFT: float = 12.5
## Tope del angulo del hombro que se pide al apuntar (los limites de la articulacion son -60 y 175).
const PUNCH_SHOULDER_MIN: float = -60.0
const PUNCH_SHOULDER_MAX: float = 175.0

## Segmentos de las piernas: un ataque hecho corriendo o en el aire no los toca.
const LEG_SEGMENTS: Array[int] = [
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]

## Segmentos que dan el punetazo: sus musculos van mas deprisa mientras dura la pose de golpe.
const PUNCH_STRIKING_SEGMENTS: Array[int] = [Segment.Id.UPPER_ARM_NEAR, Segment.Id.FOREARM_NEAR]
const NO_SEGMENTS: Array[int] = []

const RUN_HIP_LEAN: float = 6.0
const RUN_CHEST_LEAN: float = 10.0
const RUN_THIGH_SWING: float = 38.0
const RUN_KNEE_BASE: float = 15.0
const RUN_KNEE_LIFT: float = 50.0
const RUN_ARM_SWING: float = 30.0
const RUN_ELBOW: float = 60.0


## Pose de carrera para una fase del ciclo (0..TAU). Las piernas van en contrafase y cada brazo
## acompana a la pierna contraria; la rodilla se recoge mas cuando su pierna va hacia delante.
static func run(phase: float) -> PackedFloat32Array:
	var far_phase: float = phase + PI
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(Segment.COUNT)
	pose[Segment.Id.HEAD] = 0.0
	pose[Segment.Id.CHEST] = RUN_CHEST_LEAN
	pose[Segment.Id.HIP] = RUN_HIP_LEAN
	pose[Segment.Id.UPPER_ARM_NEAR] = -RUN_ARM_SWING * sin(phase)
	pose[Segment.Id.FOREARM_NEAR] = RUN_ELBOW
	pose[Segment.Id.UPPER_ARM_FAR] = -RUN_ARM_SWING * sin(far_phase)
	pose[Segment.Id.FOREARM_FAR] = RUN_ELBOW
	pose[Segment.Id.THIGH_NEAR] = RUN_THIGH_SWING * sin(phase)
	pose[Segment.Id.SHIN_NEAR] = -(RUN_KNEE_BASE + RUN_KNEE_LIFT * maxf(0.0, cos(phase)))
	pose[Segment.Id.THIGH_FAR] = RUN_THIGH_SWING * sin(far_phase)
	pose[Segment.Id.SHIN_FAR] = -(RUN_KNEE_BASE + RUN_KNEE_LIFT * maxf(0.0, cos(far_phase)))
	return pose


static func stand() -> PackedFloat32Array:
	return PackedFloat32Array(STAND)


static func jump_rise() -> PackedFloat32Array:
	return PackedFloat32Array(JUMP_RISE)


static func fall() -> PackedFloat32Array:
	return PackedFloat32Array(FALL)


static func tumble() -> PackedFloat32Array:
	return PackedFloat32Array(TUMBLE)


## Pone una pose de ataque encima de la pose de base (la de estar de pie, correr o saltar). Torso y
## brazos son siempre los del ataque; las piernas solo con `with_legs` (de pie y quieto): si no, se
## quedan las de la base y el stickman sigue corriendo o cayendo mientras golpea.
static func overlay_attack(
	base: PackedFloat32Array,
	attack: PackedFloat32Array,
	with_legs: bool,
) -> PackedFloat32Array:
	var pose: PackedFloat32Array = attack.duplicate()
	if not with_legs:
		for id: int in LEG_SEGMENTS:
			pose[id] = base[id]
	return pose


## Pose de golpe de un punetazo apuntado `pitch_degrees` por encima (+) o por debajo (-) de la
## horizontal, hacia el lado al que mira el stickman: 0 = al frente (identica a PUNCH_STRIKE), 90 =
## recto hacia arriba, -90 = recto hacia abajo. `bend_degrees`: cuanto se dobla el codo (0 = brazo
## estirado; PUNCH_CHAMBER_BEND = recogido); el hombro retrocede la mitad, asi el puno se mueve por
## la linea del golpe.
static func punch_aimed(pitch_degrees: float, bend_degrees: float = 0.0) -> PackedFloat32Array:
	var pose: PackedFloat32Array = PackedFloat32Array(PUNCH_STRIKE)
	var pitch: float = clampf(pitch_degrees, -90.0, 90.0)
	var level: float = cos(deg_to_rad(pitch))
	var chest: float = PUNCH_STRIKE[Segment.Id.CHEST] * level
	if bend_degrees > 0.0:
		chest = PUNCH_CHAMBER_CHEST * level
	pose[Segment.Id.CHEST] = chest
	pose[Segment.Id.HIP] = PUNCH_STRIKE[Segment.Id.HIP] * level if bend_degrees <= 0.0 else 0.0
	var elbow: float = PUNCH_STRIKE[Segment.Id.FOREARM_NEAR] + bend_degrees
	# Angulo, respecto a la vertical hacia abajo, de la linea hombro-puno que se quiere en el mundo.
	var line: float = 90.0 + pitch + PUNCH_LINE_LIFT * level
	# El hombro se pide respecto al pecho, y el puno queda medio codo por delante del brazo.
	var shoulder: float = line - chest - elbow * 0.5
	pose[Segment.Id.UPPER_ARM_NEAR] = clampf(shoulder, PUNCH_SHOULDER_MIN, PUNCH_SHOULDER_MAX)
	pose[Segment.Id.FOREARM_NEAR] = elbow
	return pose


## Segmentos que dan el golpe en una columna de ataque.
static func get_striking_segments(pose: AttackPose) -> Array[int]:
	match pose:
		AttackPose.PUNCH:
			return PUNCH_STRIKING_SEGMENTS
	return NO_SEGMENTS


static func has_attack_pose(pose: int) -> bool:
	return pose >= 0 and pose < AttackPose.size()


## Pose de preparacion de un ataque (el brazo se recoge antes de golpear).
static func attack_prep(pose: AttackPose) -> PackedFloat32Array:
	match pose:
		AttackPose.PUNCH:
			return PackedFloat32Array(PUNCH_PREP)
	return stand()


## Pose de golpe de un ataque (la que tiene mientras el hitbox esta activo).
static func attack_strike(pose: AttackPose) -> PackedFloat32Array:
	match pose:
		AttackPose.PUNCH:
			return PackedFloat32Array(PUNCH_STRIKE)
	return stand()
