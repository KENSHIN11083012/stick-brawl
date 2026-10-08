class_name Knockback
extends RefCounted
## Formula de knockback tipo Smash (docs/PLAN.md 5.4). Funciones puras: no tocan nodos ni estado.
##
##   KB = ((p/10 + p*d/20) * 200/(w+100) * 1.4 + 18) * kbg/100 + bkb
##     p = % de la victima DESPUES de sumar el dano del golpe     d = dano del golpe (%)
##     w = peso de la victima (100 = normal)     kbg = crecimiento     bkb = knockback base
##
## De KB salen las tres cosas que recibe la victima:
##   velocidad de lanzamiento = min(KB * LAUNCH_K, tope), con LAUNCH_K = LAUNCH_FACTOR * sqrt(g / 980)
##   direccion                = el angulo del ataque sobre la horizontal, hacia donde mira el atacante
##   aturdimiento             = clamp(KB * 0.4 / 60, 0.1, 1.2) segundos
##
## "Flinch": con KB < 30 el golpe NO lanza. La victima no recibe velocidad y queda aturdida el minimo
## (0.1 s): se sacude en el sitio y sigue (Stickman.apply_flinch). Aqui solo se calcula (resolve()
## devuelve velocidad cero y flinch = true).
##
## Quien usa esto: el host, al validar un golpe (4d), con el % que el lleva de la victima. El dueno de
## la victima aplica el resultado tal cual le llega; no recalcula.

## Peso de un personaje normal. Mas peso = menos knockback.
const DEFAULT_WEIGHT: float = 100.0
## Gravedad con la que se calibro LAUNCH_FACTOR (px/s^2).
const BASE_GRAVITY: float = 980.0
## Velocidad de lanzamiento (px/s) por unidad de KB, con la gravedad base. Es el mando principal de
## "a que % mata un golpe": afinado en 4e (el plan partia de 7.2) para que, en el nivel de
## referencia, el golpe fuerte empiece a matar hacia el 115 % a una victima en el centro de la
## plataforma (docs/TUNING.md tiene la tabla medida). Con 7.2 mataba desde el 60 %. Era 3.6 hasta que
## se ablandaron los cuerpos ("Cuerpos de gelatina"): el golpeado cae encogido y ya no rebota sobre las
## piernas estiradas, asi que resbala menos y con 3.6 empezaba a morir al 130-140 %.
const LAUNCH_FACTOR: float = 3.9
## Segundos de aturdimiento por unidad de KB (0.4 frames de 60 Hz).
const HITSTUN_PER_KB: float = 0.4 / 60.0
const HITSTUN_MIN: float = 0.1
## Tope del aturdimiento. El plan decia 0.9 s; afinado en 4e: con 0.9 los golpes fuertes devolvian el
## control a la victima en pleno vuelo o justo al tocar el suelo, y lo que pasaba despues dependia de
## eso (al 100 % salia rebotada del nivel y al 120 % aterrizaba de pie y frenaba). Con 1.2 el
## aturdimiento dura mas que el vuelo de cualquier golpe que no saca a la victima de la plataforma.
const HITSTUN_MAX: float = 1.2
## Por debajo de este KB el golpe es solo un "flinch".
const FLINCH_KB: float = 30.0


## KB de un golpe. `percent_after`: % de la victima despues de sumar `damage`.
static func compute(
	percent_after: float,
	damage: float,
	weight: float,
	growth: float,
	base: float,
) -> float:
	var scaled: float = percent_after / 10.0 + percent_after * damage / 20.0
	scaled *= 200.0 / (weight + 100.0)
	scaled = scaled * 1.4 + 18.0
	return scaled * growth / 100.0 + base


## Velocidad (px/s) por unidad de KB con la gravedad dada: asi la trayectoria es la misma con otra gravedad.
static func get_launch_k(gravity: float = BASE_GRAVITY) -> float:
	return LAUNCH_FACTOR * sqrt(maxf(gravity, 0.0) / BASE_GRAVITY)


## Rapidez de lanzamiento (px/s), recortada a `max_speed` (StickmanConfig.max_launch_speed).
static func get_launch_speed(kb: float, max_speed: float, gravity: float = BASE_GRAVITY) -> float:
	return clampf(kb * get_launch_k(gravity), 0.0, max_speed)


## Direccion de lanzamiento (unitaria). `angle_degrees`: sobre la horizontal (90 = recto hacia arriba,
## negativo = hacia abajo). `facing`: hacia donde mira el atacante (+1 derecha, -1 izquierda).
## En pantalla la Y crece hacia abajo, por eso "hacia arriba" es Y negativa.
static func get_launch_direction(angle_degrees: float, facing: int) -> Vector2:
	var angle: float = deg_to_rad(angle_degrees)
	var side: float = -1.0 if facing < 0 else 1.0
	return Vector2(side * cos(angle), -sin(angle))


static func get_launch_velocity(
	kb: float,
	angle_degrees: float,
	facing: int,
	max_speed: float,
	gravity: float = BASE_GRAVITY,
) -> Vector2:
	return get_launch_direction(angle_degrees, facing) * get_launch_speed(kb, max_speed, gravity)


## Segundos que la victima queda aturdida (sin control y con los musculos flojos).
static func get_hitstun_seconds(kb: float) -> float:
	return clampf(kb * HITSTUN_PER_KB, HITSTUN_MIN, HITSTUN_MAX)


static func is_flinch(kb: float) -> bool:
	return kb < FLINCH_KB


## Todo lo que recibe la victima de un golpe ya decidido. Con KB de flinch: velocidad cero y el
## aturdimiento minimo.
static func resolve(
	kb: float,
	angle_degrees: float,
	facing: int,
	max_speed: float,
	gravity: float = BASE_GRAVITY,
) -> Result:
	var result: Result = Result.new()
	result.kb = kb
	result.flinch = is_flinch(kb)
	if result.flinch:
		result.hitstun_seconds = HITSTUN_MIN
		return result
	result.velocity = get_launch_velocity(kb, angle_degrees, facing, max_speed, gravity)
	result.hitstun_seconds = get_hitstun_seconds(kb)
	return result


class Result:
	var kb: float = 0.0
	## Velocidad de lanzamiento (px/s); cero si es flinch.
	var velocity: Vector2 = Vector2.ZERO
	var hitstun_seconds: float = 0.0
	var flinch: bool = false
