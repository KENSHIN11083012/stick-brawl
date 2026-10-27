class_name Muscles
extends RefCounted
## Musculos del stickman: un control PD por segmento que aplica torque hacia un angulo objetivo.
##
## Las ganancias se normalizan por la inercia efectiva de lo que mueve cada musculo (el hueso mas todo
## lo que cuelga de el), para que un antebrazo y el torso respondan a la frecuencia pedida:
##   Kp = I_eff * wn^2      Kd = 2 * zeta * I_eff * wn      wn = TAU * f
##
## El torque NO se aplica con la formula explicita (Kp*error - Kd*velocidad): el cuerpo que recibe el
## torque tiene mucha menos inercia propia que I_eff y, flotando o en el aire, el lazo explicito diverge
## (medido en la sub-fase 1d: 37 rad/s y articulaciones separadas 380 px). Se usa un PD implicito:
## se calcula la velocidad que tendria el cuerpo AL FINAL del tick y se aplica el torque que lleva a
## ella. Con ganancias bajas equivale al PD clasico; con ganancias altas se convierte en un servo de
## velocidad con constante de tiempo 2*zeta/wn, que es estable con cualquier ganancia.

enum Space {
	WORLD,
	PARENT,
}

const MAX_STABILITY: float = 2.0
## Los que van firmes de pie y quieto (`calm_zeta`).
const CALM_SEGMENTS: Array[int] = [
	Segment.Id.HEAD,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
]
const MAX_STABILITY_WITH_LIMIT: float = 3.0

## Blandura de este tick (0 = normal, 1 = recien golpeado): baja la rigidez y el amortiguamiento de
## cada musculo segun `soft_strengths` y `soft_zeta_scales` de la configuracion.
var softness: float = 0.0
## Blandura de base de este tick (0..1): la que tienen siempre los segmentos de `base_segments`
## (columna, cabeza y, salvo corriendo, brazos) aunque nadie haya pegado al stickman. Cada uno se
## queda con la mayor de las dos.
var base_softness: float = 0.0
var base_segments: Array[int] = []
## Fuerza de los musculos en espacio mundo (los que mantienen derecho al stickman) en este tick.
## Negativa = la misma que el resto (`strength` de apply).
var upright_strength: float = -1.0
## Tope extra del error angular (rad) en este tick; por defecto solo vale el de la configuracion.
var max_error: float = INF
## Segmentos "firmes" en este tick (los del brazo que da un golpe, mientras dura el ataque): su musculo
## va a `attack_muscle_freq_hz` y `attack_muscle_zeta`, sin blandura, aunque ya no se acelere.
var firm_segments: Array[int] = []
## Amortiguamiento minimo (zeta) de cabeza y brazos en este tick: de pie y quieto van firmes, como en el
## original. 0 = nada. Se pierde en proporcion a la blandura (un golpe los deja sueltos igual).
var calm_zeta: float = 0.0
## Amortiguamiento minimo de cabeza y brazos que no quita la blandura: el que llevan mientras se
## levanta tras un lanzamiento, para que al volver la fuerza no den un latigazo. 0 = nada.
var hold_zeta: float = 0.0

var _config: StickmanConfig = null
var _segments: Array[Segment] = []
var _parents: PackedInt32Array = PackedInt32Array()
var _inertias: PackedFloat32Array = PackedFloat32Array()


func setup(config: StickmanConfig, segments: Array[Segment]) -> void:
	_config = config
	_segments = segments
	_inertias = compute_effective_inertias(config)
	_parents.resize(Segment.COUNT)
	for segment: int in Segment.COUNT:
		_parents[segment] = config.get_parent_segment(segment)


## Aplica un tick de torques. `target_degrees`: pose de PoseLibrary. `strength`: 0 = flojo, 1 = normal.
## `speed_scales`: opcional, un factor por segmento; los que no valen 1 son los que dan un golpe en
## este tick: su musculo va a `attack_muscle_freq_hz` por ese factor y con `attack_muscle_zeta`, sin
## blandura (el golpe no depende de lo blando que este el brazo). Vacio = nadie golpea. Los de
## `firm_segments` van igual, por su factor si lo tienen.
func apply(
	target_degrees: PackedFloat32Array,
	facing: int,
	strength: float,
	speed_scales: PackedFloat32Array = PackedFloat32Array(),
) -> void:
	var scaled: bool = speed_scales.size() == Segment.COUNT
	var error_limit: float = minf(_config.muscle_max_error, max_error)
	for id: int in Segment.COUNT:
		var child: Segment = _segments[id]
		var parent: Segment = _get_reference(id)
		var target: float = _get_target(id, target_degrees[id], facing)
		var error: float = clampf(
			angle_difference(_get_angle(child, parent), target),
			-error_limit,
			error_limit,
		)
		var speed: float = child.angular_velocity
		if parent != null:
			speed -= parent.angular_velocity
		var striking: bool = firm_segments.has(id) or (scaled and speed_scales[id] != 1.0)
		var power: float = get_segment_strength(id, strength, striking)
		var wn: float = TAU * _config.muscle_freqs_hz[id]
		if striking:
			wn = TAU * _config.attack_muscle_freq_hz
			if scaled:
				wn *= speed_scales[id]
		var kp: float = power * _inertias[id] * wn * wn
		var kd: float = get_segment_damping(id, strength, striking) * 2.0 * _inertias[id] * wn
		var torque: float = implicit_torque(
			error,
			speed,
			kp,
			kd,
			get_inverse_inertia(child, parent),
		)
		child.apply_torque(torque)
		if parent != null:
			parent.apply_torque(-torque)


## Rigidez de un musculo en este tick, como fraccion de la suya (0 = flojo, 1 = entera): la fuerza
## pedida (la de mantenerse derecho para los de espacio mundo) y lo que quite la blandura.
func get_segment_strength(segment: int, strength: float, striking: bool = false) -> float:
	var power: float = strength
	if _is_world(segment) and upright_strength >= 0.0:
		power = upright_strength
	if striking:
		return power
	return power * lerpf(1.0, _config.soft_strengths[segment], get_segment_softness(segment))


## Amortiguamiento relativo (zeta) de un musculo en este tick: el suyo con la fuerza entera y, con la
## fuerza a 0, lo que queda siempre (`muscle_base_damp`, o `muscle_base_damp_world` para los de espacio
## mundo): el ragdoll flojo no gira sin freno, pero puede dar vueltas en el aire. Ese resto no depende
## de lo poco amortiguado que este el musculo: con los brazos blandos y la fuerza baja, un choque a
## 2600 px/s contra una pared separaba las articulaciones 5.9 px (medido en el pase de gelatina).
func get_segment_damping(segment: int, strength: float, striking: bool = false) -> float:
	var power: float = strength
	var base: float = _config.muscle_base_damp
	if _is_world(segment):
		base = _config.muscle_base_damp_world
		if upright_strength >= 0.0:
			power = upright_strength
	var zeta: float = _config.attack_muscle_zeta
	if not striking:
		var soft: float = lerpf(
			1.0,
			_config.soft_zeta_scales[segment],
			get_segment_softness(segment),
		)
		zeta = _config.muscle_zetas[segment] * soft
		if calm_zeta > zeta and CALM_SEGMENTS.has(segment):
			zeta = lerpf(calm_zeta, zeta, get_segment_softness(segment))
		if hold_zeta > zeta and CALM_SEGMENTS.has(segment):
			zeta = hold_zeta
	return lerpf(base, zeta, clampf(power, 0.0, 1.0))


## Blandura de un segmento en este tick (0..1): la del cuerpo o, si es de los de `base_segments`,
## la de base cuando es mayor.
func get_segment_softness(segment: int) -> float:
	var value: float = softness
	if base_softness > value and base_segments.has(segment):
		value = base_softness
	return clampf(value, 0.0, 1.0)


## Error angular medio (rad, sin saturar) entre la pose actual y la objetivo.
func get_mean_error(target_degrees: PackedFloat32Array, facing: int) -> float:
	var total: float = 0.0
	for id: int in Segment.COUNT:
		var target: float = _get_target(id, target_degrees[id], facing)
		total += absf(angle_difference(_get_angle(_segments[id], _get_reference(id)), target))
	return total / Segment.COUNT


## Torque de un resorte-amortiguador resuelto de forma implicita para un tick.
## error: objetivo - angulo actual (rad). speed: velocidad angular (relativa al padre si hay reaccion).
## inverse_inertia: respuesta instantanea del cuerpo al torque (ver get_inverse_inertia).
static func implicit_torque(
	error: float,
	speed: float,
	kp: float,
	kd: float,
	inverse_inertia: float,
) -> float:
	var dt: float = 1.0 / Engine.physics_ticks_per_second
	var gain: float = (kd * dt + kp * dt * dt) * inverse_inertia
	var next_speed: float = (speed + kp * error * dt * inverse_inertia) / (1.0 + gain)
	return (next_speed - speed) / (dt * inverse_inertia)


## Cuanto cambia la velocidad angular (relativa) por unidad de torque: 1/I del cuerpo, mas 1/I del
## padre si este recibe el torque de reaccion. Usa la inercia propia de cada cuerpo, que es la cota
## segura: las articulaciones solo pueden hacer que el cuerpo responda menos, nunca mas.
static func get_inverse_inertia(child: Segment, parent: Segment) -> float:
	var inverse: float = 1.0 / child.inertia
	if parent != null:
		inverse += 1.0 / parent.inertia
	return inverse


## Rigidez (Kp) del musculo de un segmento; la usa el resorte de limite de su articulacion.
func get_stiffness(segment: int) -> float:
	var wn: float = TAU * _config.muscle_freqs_hz[segment]
	return _inertias[segment] * wn * wn


## Inercia de todo lo que cuelga de cada segmento, respecto al pivote del que cuelga (la cadera, respecto
## a su centro). Los sub-arboles se tratan como masas puntuales en su articulacion: no depende de la
## pose y nunca sobrestima.
static func compute_effective_inertias(config: StickmanConfig) -> PackedFloat32Array:
	var centers: PackedVector2Array = config.get_center_offsets()
	var pivots: PackedVector2Array = config.get_pivot_offsets()
	# Masa de cada segmento mas todo lo que cuelga de el (los hijos van despues que sus padres).
	var subtree_mass: PackedFloat32Array = config.masses.duplicate()
	for joint: int in range(StickmanConfig.JOINT_COUNT - 1, -1, -1):
		subtree_mass[StickmanConfig.JOINT_PARENT[joint]] += subtree_mass[
			StickmanConfig.JOINT_CHILD[joint]
		]

	var inertias: PackedFloat32Array = PackedFloat32Array()
	inertias.resize(Segment.COUNT)
	for id: int in Segment.COUNT:
		var parent_joint: int = config.get_parent_joint(id)
		var pivot: Vector2 = pivots[parent_joint] if parent_joint >= 0 else centers[id]
		var inertia: float = config.get_inertia(id)
		inertia += config.masses[id] * centers[id].distance_squared_to(pivot)
		for joint: int in StickmanConfig.JOINT_COUNT:
			if StickmanConfig.JOINT_PARENT[joint] == id:
				var hanging: float = subtree_mass[StickmanConfig.JOINT_CHILD[joint]]
				inertia += hanging * pivots[joint].distance_squared_to(pivot)
		inertias[id] = inertia
	return inertias


## Factor S = wn^2*dt^2 + 4*zeta*wn*dt del lazo de un segmento al tick de fisica actual. Por debajo de 2
## el PD implicito se comporta como el clasico cuando el musculo mueve toda su carga (personaje apoyado);
## por encima, la frecuencia pedida no es alcanzable a este tick. No es la garantia de estabilidad:
## esa la da la formulacion implicita.
static func get_stability(config: StickmanConfig, segment: int, with_limit: bool) -> float:
	var dt: float = 1.0 / Engine.physics_ticks_per_second
	var x: float = TAU * config.muscle_freqs_hz[segment] * dt
	var stiffness_factor: float = 1.0 + (config.limit_stiffness_factor if with_limit else 0.0)
	return stiffness_factor * x * x + 4.0 * config.muscle_zetas[segment] * x


func _is_world(segment: int) -> bool:
	return _config.muscle_spaces[segment] != Space.PARENT


func _get_reference(segment: int) -> Segment:
	if _config.muscle_spaces[segment] == Space.PARENT and _parents[segment] >= 0:
		return _segments[_parents[segment]]
	return null


func _get_angle(child: Segment, parent: Segment) -> float:
	if parent == null:
		return child.global_rotation
	return angle_difference(parent.global_rotation, child.global_rotation)


func _get_target(segment: int, forward_degrees: float, facing: int) -> float:
	var target: float = _config.to_godot_angle(segment, forward_degrees, facing)
	if _config.muscle_spaces[segment] != Space.PARENT:
		return target
	# Un objetivo relativo al padre nunca pide mas de lo que permite la articulacion.
	var limits: Vector2 = _config.get_limit_range(_config.get_parent_joint(segment), facing)
	return clampf(target, limits.x, limits.y)
