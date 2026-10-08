class_name AbilityDash
extends Ability
## Embestida (rojo): un arranque horizontal muy rapido y corto, hacia el lado al que se apunta, que
## golpea a quien pilla por delante (una vez por rival y embestida).
##
## Durante `duration_ticks` ticks, los 11 cuerpos reciben en cada tick el mismo cambio de velocidad
## horizontal, el justo para que el conjunto vaya a la velocidad de la embestida (todos igual: las
## articulaciones no se estiran y cada hueso conserva su movimiento propio). En vertical no empuja:
## en el aire sigue cayendo o subiendo como iba. Y no deja ganar altura: si el conjunto sube mas de
## lo que ya subia al empezar (frenado por la gravedad), se le quita lo que sobra. Hace falta: a
## 1250 px/s un pie que se clava en el suelo hace de pertiga y levanta al stickman 80-130 px (medido
## al embestir hacia el lado contrario al que miraba). Al acabar se queda con `exit_speed` y frena
## solo.
## El golpe es `attack` (un AttackData normal): una capsula que sale del centro del que embiste, a
## la altura del pecho, hacia delante. A un rival que queda detras, o un piso mas arriba, no le da.
## De ese AttackData cuentan el dano, el knockback, el alcance y el radio; sus tiempos no (cuanto
## dura el golpe lo dice `duration_ticks`), y su cooldown se deja corto a proposito, para que el
## host no pare por "demasiado rapido" el punetazo que venga justo despues de un golpe de embestida.
## Mientras dura no se puede atacar ni levantar el escudo, y se recibe dano como siempre.

## Por debajo de esta componente horizontal del apuntado, la embestida va hacia donde se mira.
const AIM_SIDE_DEADZONE: float = 0.05
const MAX_DURATION_TICKS: int = 120

@export_group("Embestida")
## Ticks que dura el arranque.
@export var duration_ticks: int = 24
## Velocidad horizontal (px/s) si empieza en el suelo y si empieza en el aire.
@export var ground_speed: float = 1250.0
@export var air_speed: float = 875.0
## Velocidad horizontal (px/s) con la que se queda al terminar.
@export var exit_speed: float = 320.0
## Cuanto se echa hacia delante el pecho mientras dura (grados).
@export var lean_degrees: float = 24.0


func prepare(ctx: AbilityController) -> bool:
	var aim: Vector2 = ctx.get_aim()
	var side: int = ctx.stickman.facing
	if absf(aim.x) > AIM_SIDE_DEADZONE:
		side = 1 if aim.x > 0.0 else -1
	ctx.use_vector = Vector2(float(side), 0.0)
	return true


func start(ctx: AbilityController) -> void:
	ctx.use_speed = ground_speed if ctx.stickman.is_grounded() else air_speed
	if attack != null:
		ctx.arm_hitbox(attack)


func tick(ctx: AbilityController) -> bool:
	var side: int = -1 if ctx.use_vector.x < 0.0 else 1
	var stickman: Stickman = ctx.stickman
	if ctx.elapsed_ticks >= duration_ticks:
		ctx.set_horizontal_speed(side * minf(exit_speed, ctx.use_speed))
		return false
	stickman.set_facing(side)
	ctx.set_horizontal_speed(side * ctx.use_speed)
	# Lo mas que puede estar subiendo ahora: lo que subia al empezar, menos lo que ya freno la gravedad.
	var seconds: float = float(ctx.elapsed_ticks) / Engine.physics_ticks_per_second
	ctx.limit_rise_speed(minf(ctx.use_velocity.y + AbilityController.get_gravity() * seconds, 0.0))
	# Que el equilibrio no frene: su velocidad pedida es la de la embestida.
	stickman.move_target_speed = side * ctx.use_speed
	stickman.set_target_pose(get_pose())
	if attack != null:
		ctx.place_hitbox(stickman.get_aim_origin(), side, Vector2.ZERO)
		ctx.set_hitbox_active(true)
	return true


func finish(ctx: AbilityController, _interrupted: bool) -> void:
	ctx.set_hitbox_active(false)


## Pose de la embestida: una zancada larga con el torso echado hacia delante y los brazos atras.
func get_pose() -> PackedFloat32Array:
	var pose: PackedFloat32Array = PoseLibrary.run(PI * 0.5)
	pose[Segment.Id.CHEST] = lean_degrees
	pose[Segment.Id.HIP] = lean_degrees * 0.4
	pose[Segment.Id.UPPER_ARM_NEAR] = -45.0
	pose[Segment.Id.UPPER_ARM_FAR] = -45.0
	pose[Segment.Id.FOREARM_NEAR] = 15.0
	pose[Segment.Id.FOREARM_FAR] = 15.0
	return pose


## Lo que recorre en el suelo mientras dura (px).
func get_ground_distance() -> float:
	return ground_speed * duration_ticks / Engine.physics_ticks_per_second


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super.validate()
	if duration_ticks < 1 or duration_ticks > MAX_DURATION_TICKS:
		problems.append("dura %d ticks (1-%d)" % [duration_ticks, MAX_DURATION_TICKS])
	for speed: float in [ground_speed, air_speed, exit_speed]:
		if not (speed > 0.0 and speed <= MAX_SPEED):
			problems.append("velocidad %s fuera de (0, %s]" % [speed, MAX_SPEED])
	if exit_speed > ground_speed or air_speed > ground_speed:
		problems.append("la velocidad en el aire o al salir es mayor que la del suelo")
	if attack == null:
		problems.append("la embestida no tiene ataque")
	elif hit_window_ticks < duration_ticks:
		problems.append(
			"la ventana de golpes (%d) es mas corta que la embestida" % hit_window_ticks
		)
	return problems
