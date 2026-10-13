class_name PoseMotion
extends RefCounted
## Capa de animacion sobre la pose de Locomotion: hace que el stickman se vea vivo cuando nadie le
## pega (docs/TUNING.md, "Cuerpo vivo"). No aplica fuerzas: solo decide la pose objetivo de este tick
## y cuanto baja la cadera; Muscles y Balance hacen el resto.
##
## - Reposo: rodillas flexionadas, respiracion lenta (la cadera baja y sube, las rodillas ceden) y
##   un balanceo aun mas lento de brazos y cabeza. Las dos ondas son funcion del numero de tick
##   (deterministas, sin azar) y cada jugador empieza en un punto distinto de la onda.
## - Carrera: el torso se inclina hacia delante en proporcion a la velocidad, con tope; la cabeza
##   compensa parte para seguir mirando al frente y el codo se cierra cuando el brazo va delante.
## - Frenada: mientras resbala sin que el jugador pida moverse, el torso se echa atras en proporcion
##   a la velocidad.
## - Aire: estirado al subir, recogido al pasar por lo mas alto y con las piernas otra vez abajo al
##   caer deprisa (para aterrizar sobre ellas). Depende solo de la velocidad vertical: no hay salto
##   de pose en el apice.
## - Aterrizaje: un aplastamiento breve (cadera mas baja, rodillas dobladas, torso adelante) segun
##   lo fuerte que cae, encima de la blandura que ya da Stickman (`land_softness`).
## - Entre un modo y otro la pose se mezcla durante `pose_blend_ticks`.
##
## En red no viaja nada de esto: los titeres reproducen la pose de los cuerpos, que ya lo lleva.

enum Mode {
	IDLE,
	RUN,
	AIR,
}

const TORSO_SEGMENTS: Array[int] = [Segment.Id.HEAD, Segment.Id.CHEST]
const SPINE_SEGMENTS: Array[int] = [Segment.Id.HEAD, Segment.Id.CHEST]
const SOFT_SEGMENTS: Array[int] = [
	Segment.Id.HEAD,
	Segment.Id.CHEST,
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
]

## Cuanto sube (+) o baja (-) en este tick la altura a la que Balance sostiene la cadera (px).
var hip_offset: float = 0.0

var _tick: int = 0
var _mode: Mode = Mode.IDLE
var _last: PackedFloat32Array = PackedFloat32Array()
var _from: PackedFloat32Array = PackedFloat32Array()
var _blend_left: int = 0
var _blend_total: int = 0
var _squash_peak: float = 0.0
var _squash_left: int = 0
var _squash_total: int = 0
## Lo que resbala el cuerpo sin que el jugador lo pida, como fraccion de `run_speed` y con signo
## (+ = hacia donde mira): sube en el acto y baja despacio (ver _update_slide).
var _slide: float = 0.0
var _resting: bool = true
var _resume_ticks: int = -1
var _from_offset: float = 0.0
var _last_offset: float = 0.0


## Desplaza las ondas de reposo `ticks` ticks: asi dos jugadores no respiran a la vez.
func set_tick_offset(ticks: int) -> void:
	_tick = maxi(ticks, 0)


## Un tick. `base`: la pose de Locomotion (de ella solo se usa el ciclo de carrera). `moving`: el
## jugador pide moverse. Devuelve la pose objetivo (11 angulos, como las de PoseLibrary) y deja en
## `hip_offset` lo que baja la cadera.
func update(
	config: StickmanConfig,
	base: PackedFloat32Array,
	grounded: bool,
	moving: bool,
	velocity: Vector2,
	facing: int,
) -> PackedFloat32Array:
	_tick += 1
	var mode: Mode = Mode.AIR
	if grounded:
		mode = Mode.RUN if moving else Mode.IDLE
	var forward_speed: float = velocity.x * facing
	var slide: float = _update_slide(config, mode, forward_speed)
	var squash: float = _advance_squash()
	var target: PackedFloat32Array = PackedFloat32Array()
	hip_offset = 0.0
	match mode:
		Mode.AIR:
			target = air_pose(config, velocity.y)
		Mode.RUN:
			target = run_pose(config, base, forward_speed)
			hip_offset = -config.land_squash_px * squash
		Mode.IDLE:
			target = idle_pose(config, _tick)
			add_brake_lean(config, target, slide * config.run_speed)
			target = blend(target, config.pose_land_squash, squash)
			hip_offset = idle_hip_offset(config, _tick) - config.land_squash_px * squash
	if _last.size() == target.size() and (mode != _mode or _resting):
		_from = _last
		_from_offset = _last_offset
		_blend_total = maxi(config.pose_blend_ticks, 0)
		if _resting and _resume_ticks >= 0:
			_blend_total = _resume_ticks
		_blend_left = _blend_total
	_mode = mode
	_resting = false
	if _blend_left > 0:
		_blend_left -= 1
		var progress: float = 1.0 - float(_blend_left) / _blend_total
		var weight: float = smoothstep(0.0, 1.0, progress)
		target = blend(_from, target, weight)
		hip_offset = lerpf(_from_offset, hip_offset, weight)
	_last = target
	_last_offset = hip_offset
	return target


## Un tick sin animar (aturdido, o sin jugador al mando): la pose la pone otro. `shown`: esa pose;
## al volver se mezcla desde ella.
func rest(shown: PackedFloat32Array) -> void:
	_tick += 1
	_advance_squash()
	_slide = 0.0
	hold(shown)


## La pose que acaba de dar update() no vale en este tick: otro la ha cambiado por `shown` (un ataque
## dado de pie pone la pose entera). La cadera vuelve a su altura de siempre y, cuando la animacion
## siga, se mezcla desde `shown` durante `resume_ticks` (negativo = `pose_blend_ticks`).
func hold(shown: PackedFloat32Array, resume_ticks: int = -1) -> void:
	hip_offset = 0.0
	_last = shown
	_last_offset = 0.0
	_blend_left = 0
	_resume_ticks = resume_ticks
	_resting = true


## Acaba de aterrizar: `impact` de 0 (caida suave) a 1 (un salto entero o mas).
func notify_landing(config: StickmanConfig, impact: float) -> void:
	var peak: float = clampf(impact, 0.0, 1.0)
	if peak <= 0.0 or config.land_squash_ticks <= 0:
		return
	_squash_peak = peak
	_squash_total = config.land_squash_ticks
	_squash_left = _squash_total


## Modo de la ultima pose calculada.
func get_mode() -> Mode:
	return _mode


## Aplastamiento del aterrizaje en este tick (0..1).
func get_squash() -> float:
	if _squash_left <= 0 or _squash_total <= 0:
		return 0.0
	var left: float = float(_squash_left) / _squash_total
	return _squash_peak * left * left


## Blandura de base en este momento (0..1): la que tiene el cuerpo aunque nadie le haya pegado.
func get_base_softness(config: StickmanConfig) -> float:
	if _resting:
		return 0.0
	return base_softness(config, _mode)


## Segmentos que llevan la blandura de base ahora: columna y cabeza siempre; los brazos, solo en el
## aire. En el suelo los brazos ya van sueltos (zeta 0.3) y la blandura ademas los tensa: corriendo
## braceaban 120 grados y le quitaban zancada a las piernas (medido en `run`), y en reposo un golpe
## flojo los movia la mitad (medido en `jelly`: el brazo ya estaba tenso antes del golpe).
func get_soft_segments() -> Array[int]:
	if _resting:
		return PoseLibrary.NO_SEGMENTS
	return SOFT_SEGMENTS if _mode == Mode.AIR else SPINE_SEGMENTS


## Blandura de base de cada modo, recortada a [0, 1].
static func base_softness(config: StickmanConfig, mode: Mode) -> float:
	var value: float = config.idle_softness
	match mode:
		Mode.RUN:
			value = config.run_softness
		Mode.AIR:
			value = config.air_softness
	return clampf(value, 0.0, 1.0)


## Onda de la respiracion en el tick dado: de -1 (arriba del todo) a 1 (abajo del todo).
static func breath_wave(config: StickmanConfig, tick: int) -> float:
	return sin(TAU * float(tick) / maxi(config.idle_breath_ticks, 1))


## Onda del balanceo de brazos y cabeza en el tick dado, de -1 a 1. Es mas lenta que la respiracion
## y lleva un armonico: asi el conjunto tarda en repetirse y no parece un metronomo.
static func sway_wave(config: StickmanConfig, tick: int) -> float:
	var angle: float = TAU * float(tick) / maxi(config.idle_sway_ticks, 1)
	return (sin(angle) + 0.35 * sin(2.0 * angle + 1.0)) / 1.35


## Lo que baja la cadera en reposo en el tick dado (px, siempre <= 0): la flexion fija de las
## rodillas mas la respiracion.
static func idle_hip_offset(config: StickmanConfig, tick: int) -> float:
	var breath: float = 0.5 + 0.5 * breath_wave(config, tick)
	return -(config.idle_crouch + config.idle_breath_px * breath)


## Pose de reposo en el tick dado: `pose_idle` con la respiracion y el balanceo encima.
static func idle_pose(config: StickmanConfig, tick: int) -> PackedFloat32Array:
	var pose: PackedFloat32Array = config.pose_idle.duplicate()
	var breath: float = 0.5 + 0.5 * breath_wave(config, tick)
	var sway: float = sway_wave(config, tick)
	# El otro brazo va con un cuarto de onda de retraso: no se mueven a la vez.
	var late_sway: float = sway_wave(config, tick - roundi(config.idle_sway_ticks * 0.25))
	pose[Segment.Id.CHEST] += config.idle_chest_breath * (breath - 0.5) * 2.0
	pose[Segment.Id.HEAD] += config.idle_head_sway * late_sway
	pose[Segment.Id.UPPER_ARM_NEAR] += config.idle_arm_sway * sway
	pose[Segment.Id.FOREARM_NEAR] += config.idle_arm_sway * 0.6 * (late_sway + 1.0)
	pose[Segment.Id.UPPER_ARM_FAR] -= config.idle_arm_sway * late_sway
	pose[Segment.Id.FOREARM_FAR] += config.idle_arm_sway * 0.6 * (sway + 1.0)
	# Al bajar la cadera las rodillas ceden: el muslo va adelante y la pantorrilla atras.
	var knee: float = config.idle_knee_breath * breath
	pose[Segment.Id.THIGH_NEAR] += knee
	pose[Segment.Id.SHIN_NEAR] -= 2.0 * knee
	pose[Segment.Id.THIGH_FAR] += knee
	pose[Segment.Id.SHIN_FAR] -= 2.0 * knee
	return pose


## Inclinacion del torso al correr (grados hacia delante) con el cuerpo yendo a `forward_speed`
## px/s hacia donde mira: de `run_lean_min` parado a `run_lean_max` a la velocidad de carrera, y no
## mas aunque vaya mas deprisa. Yendo hacia atras (acaba de darse la vuelta) vale el minimo.
static func run_lean(config: StickmanConfig, forward_speed: float) -> float:
	var ratio: float = clampf(forward_speed / maxf(config.run_speed, 1.0), 0.0, 1.0)
	return lerpf(config.run_lean_min, config.run_lean_max, ratio)


## Inclinacion del torso al frenar (grados hacia delante; negativa = se echa atras) resbalando a
## `forward_speed` px/s hacia donde mira: proporcional a la velocidad, con tope en `brake_lean`.
static func brake_lean(config: StickmanConfig, forward_speed: float) -> float:
	var ratio: float = clampf(forward_speed / maxf(config.run_speed, 1.0), -1.0, 1.0)
	return -config.brake_lean * ratio


## Pose de carrera: el ciclo de piernas y brazos de `base` (PoseLibrary.run) con el pecho inclinado
## segun la velocidad, la cabeza compensando y el codo cerrandose cuando su brazo va delante. La
## cadera y las piernas no se tocan: son las que hacen correr.
static func run_pose(
	config: StickmanConfig,
	base: PackedFloat32Array,
	forward_speed: float,
) -> PackedFloat32Array:
	var pose: PackedFloat32Array = base.duplicate()
	var lean: float = run_lean(config, forward_speed)
	pose[Segment.Id.CHEST] = lean
	pose[Segment.Id.HEAD] = -lean * config.run_head_level
	for arm: int in PackedInt32Array([Segment.Id.UPPER_ARM_NEAR, Segment.Id.UPPER_ARM_FAR]):
		var swing: float = clampf(base[arm] / PoseLibrary.RUN_ARM_SWING, -1.0, 1.0)
		# El antebrazo va justo despues de su brazo en Segment.Id.
		pose[arm + 1] += config.run_elbow_pump * swing
	return pose


## Echa el torso atras (o adelante) en una pose de reposo segun lo que resbala el cuerpo.
static func add_brake_lean(
	config: StickmanConfig,
	pose: PackedFloat32Array,
	forward_speed: float,
) -> void:
	var lean: float = brake_lean(config, forward_speed)
	pose[Segment.Id.CHEST] += lean
	pose[Segment.Id.HIP] += lean * config.brake_hip_lean
	pose[Segment.Id.HEAD] -= lean * config.run_head_level


## Cuanto de recogido va el cuerpo en el aire segun la velocidad vertical (px/s, negativa =
## subiendo): 0 subiendo a `air_rise_speed` o mas, 1 cayendo a `air_tuck_speed`.
static func air_tuck(config: StickmanConfig, speed_y: float) -> float:
	return smoothstep(-config.air_rise_speed, config.air_tuck_speed, speed_y)


## Cuanto han vuelto a bajar las piernas para aterrizar: 0 hasta `air_tuck_speed` de caida, 1 desde
## `air_land_speed`.
static func air_reach(config: StickmanConfig, speed_y: float) -> float:
	return smoothstep(config.air_tuck_speed, config.air_land_speed, speed_y)


## Pose en el aire para una velocidad vertical: de `pose_air_rise` a `pose_air_tuck` y de ahi a
## `pose_air_land`.
static func air_pose(config: StickmanConfig, speed_y: float) -> PackedFloat32Array:
	var pose: PackedFloat32Array = blend(
		config.pose_air_rise,
		config.pose_air_tuck,
		air_tuck(config, speed_y),
	)
	return blend(pose, config.pose_air_land, air_reach(config, speed_y))


## Copia de `pose` con la cabeza y el pecho de `torso`.
static func with_torso(pose: PackedFloat32Array, torso: PackedFloat32Array) -> PackedFloat32Array:
	var result: PackedFloat32Array = pose.duplicate()
	if torso.size() != pose.size():
		return result
	for id: int in TORSO_SEGMENTS:
		result[id] = torso[id]
	return result


## Mezcla lineal de dos poses, angulo a angulo (`weight` 0 = la primera, 1 = la segunda).
static func blend(
	from: PackedFloat32Array,
	to: PackedFloat32Array,
	weight: float,
) -> PackedFloat32Array:
	var pose: PackedFloat32Array = from.duplicate()
	var amount: float = clampf(weight, 0.0, 1.0)
	if amount <= 0.0 or to.size() != from.size():
		return pose
	for id: int in pose.size():
		pose[id] = lerpf(from[id], to[id], amount)
	return pose


## Un tick de la medida de "resbalar": en reposo sigue a la velocidad en el acto cuando crece y baja
## hacia ella en `brake_lean_release_ticks` cuando decrece. Asi el torso se echa atras al soltar el
## mando y vuelve despacio cuando el cuerpo ya esta parado, en vez de volver de golpe (eso movia el
## centro de masas justo al final de la frenada). Corriendo es la velocidad sin mas; en el aire, 0.
func _update_slide(config: StickmanConfig, mode: Mode, forward_speed: float) -> float:
	var now: float = clampf(forward_speed / maxf(config.run_speed, 1.0), -1.0, 1.0)
	if mode == Mode.AIR:
		_slide = 0.0
	elif mode == Mode.RUN or absf(now) >= absf(_slide) or config.brake_lean_release_ticks <= 0:
		_slide = now
	else:
		_slide = lerpf(_slide, now, 1.0 / config.brake_lean_release_ticks)
	return _slide


func _advance_squash() -> float:
	var value: float = get_squash()
	if _squash_left > 0:
		_squash_left -= 1
	return value
