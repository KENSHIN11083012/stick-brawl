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
## Agachado (sub-fase P9, abajo sin moverse): rodillas muy dobladas, el torso echado adelante y los
## brazos en guardia delante del pecho. La cabeza queda baja: el tajo alto de la Armadura le pasa por
## encima.
const CROUCH: Array[float] = [
	-25.0,
	60.0,
	30.0,
	60.0,
	90.0,
	40.0,
	100.0,
	62.0,
	-120.0,
	50.0,
	-110.0,
]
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
## recogido. Golpe: torso hacia delante y brazo estirado al frente, y (de pie y quieto) las piernas
## abiertas en zancada como en el original (P6c): la de delante adelantada y doblada, la de atras
## estirada hacia atras.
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
const PUNCH_STRIKE: Array[float] = [0.0, 15.0, 8.0, 85.0, 5.0, 20.0, 5.0, 35.0, -30.0, -35.0, -5.0]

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

## La cadera acompana al pecho en esta parte de su giro de la animacion del golpe.
const STYLE_HIP_FOLLOW: float = 0.6
## Brazo de compensacion durante un ataque con `counter_arm_degrees`: hombro y codo cuando cuelga atras
## (siempre algo detras del cuerpo: asi se distingue del brazo que golpea) y lo que se va mas atras al
## golpear, como parte de counter_arm_degrees.
const COUNTER_SHOULDER: float = -30.0
const COUNTER_ELBOW: float = 15.0
const COUNTER_STRIKE_RATIO: float = 0.5
## Piernas en el aire durante la animacion del golpe: lo que se recogen al cargar (parte de
## `air_leg_degrees`) y, al golpear, cuanto sube el muslo de delante y cuanto baja el de atras.
const AIR_TUCK_RATIO: float = 0.5
const AIR_BACK_RATIO: float = 0.6

## Segmentos de las piernas: un ataque hecho corriendo o en el aire no los toca.
const LEG_SEGMENTS: Array[int] = [
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]

## Segmentos que dan el punetazo: sus musculos van mas deprisa mientras dura la pose de golpe.
const PUNCH_STRIKING_SEGMENTS: Array[int] = [Segment.Id.UPPER_ARM_NEAR, Segment.Id.FOREARM_NEAR]
const PUNCH_STRIKING_SEGMENTS_FAR: Array[int] = [Segment.Id.UPPER_ARM_FAR, Segment.Id.FOREARM_FAR]
const NO_SEGMENTS: Array[int] = []
## Segmentos que se lanzan hacia el golpe con el cuerpo (StickmanConfig.attack_lean_speed).
const LEAN_SEGMENTS: Array[int] = [Segment.Id.CHEST, Segment.Id.HIP]

const RUN_HIP_LEAN: float = 18.0
const RUN_CHEST_LEAN: float = 10.0
const RUN_THIGH_SWING: float = 50.0
const RUN_KNEE_BASE: float = 15.0
const RUN_KNEE_LIFT: float = 50.0
const RUN_ARM_SWING: float = 55.0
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


static func crouch() -> PackedFloat32Array:
	return PackedFloat32Array(CROUCH)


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
static func punch_aimed(
	pitch_degrees: float,
	bend_degrees: float = 0.0,
	chest_extra: float = 0.0,
) -> PackedFloat32Array:
	var pose: PackedFloat32Array = PackedFloat32Array(PUNCH_STRIKE)
	var pitch: float = clampf(pitch_degrees, -90.0, 90.0)
	var level: float = cos(deg_to_rad(pitch))
	var chest: float = PUNCH_STRIKE[Segment.Id.CHEST] * level
	if bend_degrees > 0.0:
		chest = PUNCH_CHAMBER_CHEST * level
	# `chest_extra`: la animacion del golpe (AttackData): mas pecho y la cadera detras de el.
	chest += chest_extra * level
	pose[Segment.Id.CHEST] = chest
	var hip: float = PUNCH_STRIKE[Segment.Id.HIP] * level if bend_degrees <= 0.0 else 0.0
	var hip_follow: float = chest_extra * STYLE_HIP_FOLLOW * level
	pose[Segment.Id.HIP] = hip + hip_follow
	var elbow: float = PUNCH_STRIKE[Segment.Id.FOREARM_NEAR] + bend_degrees
	# Angulo, respecto a la vertical hacia abajo, de la linea hombro-puno que se quiere en el mundo.
	var line: float = 90.0 + pitch + PUNCH_LINE_LIFT * level
	# El hombro se pide respecto al pecho, y el puno queda medio codo por delante del brazo. La cadera
	# que acompana al pecho (`hip_follow`) tambien gira el brazo: se descuenta. Desde P6a el golpe la
	# inclina hasta 30 grados y, sin esto, el brazo apuntado se desviaba otro tanto (`attack_smoke`).
	var shoulder: float = line - chest - hip_follow - elbow * 0.5
	pose[Segment.Id.UPPER_ARM_NEAR] = clampf(shoulder, PUNCH_SHOULDER_MIN, PUNCH_SHOULDER_MAX)
	pose[Segment.Id.FOREARM_NEAR] = elbow
	return pose


## Pone en `pose` (la de un ataque, con el brazo cercano golpeando) el brazo de compensacion de la
## animacion de `attack`: al cargar y al golpear va atras (COUNTER_*), mas atras cuanto mas golpe.
## `strike`: 0 = recogiendo o cargando, 1 = golpeando.
static func apply_counter_arm(pose: PackedFloat32Array, attack: AttackData, strike: float) -> void:
	if attack == null or attack.counter_arm_degrees == 0.0:
		return
	var shoulder: float = (
		COUNTER_SHOULDER - absf(attack.counter_arm_degrees) * COUNTER_STRIKE_RATIO * strike
	)
	pose[Segment.Id.UPPER_ARM_FAR] = clampf(shoulder, PUNCH_SHOULDER_MIN, PUNCH_SHOULDER_MAX)
	pose[Segment.Id.FOREARM_FAR] = COUNTER_ELBOW


## Las piernas en el aire durante la animacion de `attack` (sobre las de la pose de base): al cargar
## las rodillas suben; al golpear el muslo de delante sube y el de atras baja. `windup` 0..1.
static func apply_air_legs(
	pose: PackedFloat32Array,
	attack: AttackData,
	strike: float,
	windup: float,
) -> void:
	if attack == null or attack.air_leg_degrees == 0.0:
		return
	var legs: float = attack.air_leg_degrees
	var tuck: float = legs * AIR_TUCK_RATIO * windup * (1.0 - strike)
	pose[Segment.Id.THIGH_NEAR] += tuck + legs * strike
	pose[Segment.Id.SHIN_NEAR] -= tuck * 1.5 + legs * strike * 0.5
	pose[Segment.Id.THIGH_FAR] += tuck - legs * AIR_BACK_RATIO * strike
	pose[Segment.Id.SHIN_FAR] -= tuck * 1.5


## El mismo pose con el brazo cercano y el lejano cambiados: el que golpea es el lejano.
static func swap_arms(pose: PackedFloat32Array) -> PackedFloat32Array:
	var swapped: PackedFloat32Array = pose.duplicate()
	swapped[Segment.Id.UPPER_ARM_NEAR] = pose[Segment.Id.UPPER_ARM_FAR]
	swapped[Segment.Id.FOREARM_NEAR] = pose[Segment.Id.FOREARM_FAR]
	swapped[Segment.Id.UPPER_ARM_FAR] = pose[Segment.Id.UPPER_ARM_NEAR]
	swapped[Segment.Id.FOREARM_FAR] = pose[Segment.Id.FOREARM_NEAR]
	return swapped


## Segmentos que dan el golpe en una columna de ataque.
static func get_striking_segments(pose: AttackPose, far: bool = false) -> Array[int]:
	match pose:
		AttackPose.PUNCH:
			return PUNCH_STRIKING_SEGMENTS_FAR if far else PUNCH_STRIKING_SEGMENTS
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
