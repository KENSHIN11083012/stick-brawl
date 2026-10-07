class_name Segment
extends RigidBody2D
## Un hueso del stickman. El orden de Id es fijo: lo usan la pose, la vista y el snapshot de red.
## "Near" es la extremidad del lado de la camara y "Far" la del otro lado (vista lateral).

enum Id {
	HEAD,
	CHEST,
	HIP,
	UPPER_ARM_NEAR,
	FOREARM_NEAR,
	UPPER_ARM_FAR,
	FOREARM_FAR,
	THIGH_NEAR,
	SHIN_NEAR,
	THIGH_FAR,
	SHIN_FAR,
}

const COUNT: int = 11
const NAMES: Array[StringName] = [
	&"Head",
	&"Chest",
	&"Hip",
	&"UpperArmNear",
	&"ForearmNear",
	&"UpperArmFar",
	&"ForearmFar",
	&"ThighNear",
	&"ShinNear",
	&"ThighFar",
	&"ShinFar",
]

var segment_id: Id = Id.HIP
## Red de seguridad: ningun cuerpo supera estas velocidades aunque un choque o un fallo lo dispare.
var max_linear_speed: float = 3250.0
var max_angular_speed: float = 40.0


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	state.linear_velocity = state.linear_velocity.limit_length(max_linear_speed)
	state.angular_velocity = clampf(state.angular_velocity, -max_angular_speed, max_angular_speed)
