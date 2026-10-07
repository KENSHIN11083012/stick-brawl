class_name JointLimits
extends RefCounted
## Limites angulares por script (los de PinJoint2D estan rotos en Godot Physics 4.7).
## Cuando el angulo del hijo respecto al padre sale de su rango, un resorte con amortiguamiento critico
## lo devuelve; dentro del rango no hace nada. Se resuelve de forma implicita (ver Muscles) y NO depende
## de la fuerza muscular: un ragdoll flojo tampoco dobla la rodilla al reves.

var _config: StickmanConfig = null
var _segments: Array[Segment] = []
var _stiffness: PackedFloat32Array = PackedFloat32Array()
var _damping: PackedFloat32Array = PackedFloat32Array()


## `muscles` aporta la rigidez de referencia de cada articulacion.
func setup(config: StickmanConfig, segments: Array[Segment], muscles: Muscles) -> void:
	_config = config
	_segments = segments
	_stiffness.resize(StickmanConfig.JOINT_COUNT)
	_damping.resize(StickmanConfig.JOINT_COUNT)
	for joint: int in StickmanConfig.JOINT_COUNT:
		var child: int = StickmanConfig.JOINT_CHILD[joint]
		var muscle_stiffness: float = muscles.get_stiffness(child)
		var wn: float = TAU * config.muscle_freqs_hz[child]
		_stiffness[joint] = config.limit_stiffness_factor * muscle_stiffness
		# Amortiguamiento critico del resorte de limite: 2 * sqrt(k * I), con I = k_musculo / wn^2.
		_damping[joint] = 2.0 * sqrt(config.limit_stiffness_factor) * muscle_stiffness / wn


func apply(facing: int) -> void:
	for joint: int in StickmanConfig.JOINT_COUNT:
		var excess: float = get_excess(joint, facing)
		if excess == 0.0:
			continue
		var child: Segment = _segments[StickmanConfig.JOINT_CHILD[joint]]
		var parent: Segment = _segments[StickmanConfig.JOINT_PARENT[joint]]
		var torque: float = Muscles.implicit_torque(
			-excess,
			child.angular_velocity - parent.angular_velocity,
			_stiffness[joint],
			_damping[joint],
			Muscles.get_inverse_inertia(child, parent),
		)
		child.apply_torque(torque)
		parent.apply_torque(-torque)


## Cuanto se sale una articulacion de su rango (rad, con signo); 0 si esta dentro.
func get_excess(joint: int, facing: int) -> float:
	var parent: Segment = _segments[StickmanConfig.JOINT_PARENT[joint]]
	var child: Segment = _segments[StickmanConfig.JOINT_CHILD[joint]]
	var angle: float = angle_difference(parent.global_rotation, child.global_rotation)
	var limits: Vector2 = _config.get_limit_range(joint, facing)
	if angle > limits.y:
		return angle - limits.y
	if angle < limits.x:
		return angle - limits.x
	return 0.0


## Mayor exceso (rad, en valor absoluto) entre todas las articulaciones.
func get_max_excess(facing: int) -> float:
	var worst: float = 0.0
	for joint: int in StickmanConfig.JOINT_COUNT:
		worst = maxf(worst, absf(get_excess(joint, facing)))
	return worst
