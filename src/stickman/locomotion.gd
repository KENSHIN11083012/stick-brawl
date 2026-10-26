class_name Locomotion
extends RefCounted
## Convierte la entrada del jugador en lo que el stickman intenta hacer en este tick: velocidad
## horizontal pedida, hacia donde mira y pose objetivo. No aplica fuerzas: eso lo hacen Balance y Muscles.

## Velocidad horizontal pedida (px/s, con signo).
var target_speed: float = 0.0
## +1 derecha, -1 izquierda. Se conserva al soltar el mando.
var facing: int = 1
## Pose objetivo para este tick (11 angulos de PoseLibrary).
var pose: PackedFloat32Array = PoseLibrary.stand()
## Agachado en este tick: en el suelo, sin moverse y con el mando hacia abajo (sub-fase P9).
var crouching: bool = false
## Ticks seguidos con el mando hacia abajo (ver StickmanConfig.crouch_delay_ticks).
var _down_ticks: int = 0

var _phase: float = 0.0


func update(
	config: StickmanConfig,
	input: PlayerInput,
	grounded: bool,
	velocity: Vector2,
	delta: float,
) -> void:
	var direction: float = input.move.x
	if absf(direction) < config.move_deadzone:
		direction = 0.0
	target_speed = clampf(direction, -1.0, 1.0) * config.run_speed
	if direction != 0.0:
		facing = 1 if direction > 0.0 else -1

	_down_ticks = _down_ticks + 1 if input.move.y > config.crouch_threshold else 0
	crouching = grounded and direction == 0.0 and _down_ticks >= config.crouch_delay_ticks
	if not grounded:
		# Y negativa = subiendo.
		pose = PoseLibrary.jump_rise() if velocity.y < 0.0 else PoseLibrary.fall()
	elif crouching:
		_phase = 0.0
		pose = PoseLibrary.crouch()
	elif direction != 0.0:
		_phase = wrapf(_phase + get_cadence(config, velocity.x) * TAU * delta, 0.0, TAU)
		pose = PoseLibrary.run(_phase)
	else:
		_phase = 0.0
		pose = PoseLibrary.stand()


func get_phase() -> float:
	return _phase


## Zancadas por segundo segun la velocidad real: una zancada cada `run_stride` px, con minimo y maximo
## para que las piernas no se queden paradas al arrancar ni se disparen.
static func get_cadence(config: StickmanConfig, speed_x: float) -> float:
	return clampf(absf(speed_x) / config.run_stride, config.run_cadence_min, config.run_cadence_max)
