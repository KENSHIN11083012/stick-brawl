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
const MAX_STABILITY_WITH_LIMIT: float = 3.0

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
## `speed_scales`: opcional, un factor por segmento que multiplica la frecuencia de su musculo en este
## tick (el brazo que golpea se mueve mas deprisa que en reposo); vacio = todos a 1.
func apply(
	target_degrees: PackedFloat32Array,
	facing: int,
	strength: float,
	speed_scales: PackedFloat32Array = PackedFloat32Array(),
) -> void:
	var scaled: bool = speed_scales.size() == Segment.COUNT
	var damp_scale: float = _config.muscle_base_damp + (1.0 - _config.muscle_base_damp) * strength
	for id: int in Segment.COUNT:
		var child: Segment = _segments[id]
		var parent: Segment = _get_reference(id)
		var target: float = _get_target(id, target_degrees[id], facing)
		var error: float = clampf(
			angle_difference(_get_angle(child, parent), target),
			-_config.muscle_max_error,
			_config.muscle_max_error,
		)
		var speed: float = child.angular_velocity
		if parent != null:
			speed -= parent.angular_velocity
		var wn: float = TAU * _config.muscle_freqs_hz[id]
		if scaled:
			wn *= speed_scales[id]
		var kp: float = strength * _inertias[id] * wn * wn
		var kd: float = damp_scale * 2.0 * _config.muscle_zetas[id] * _inertias[id] * wn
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
