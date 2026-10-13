class_name SlowMotionData
extends Resource
## Los numeros de la camara lenta del KO final (5d). Viven en data/slow_motion.tres; quien los usa es
## GameFeel (el unico sitio donde se toca Engine.time_scale).
##
## Es una curva de la velocidad del juego frente al tiempo REAL (segundos de pared, no del juego):
## baja de 1.0 a `min_scale` en `ramp_in_seconds`, se queda ahi `hold_seconds` y vuelve a 1.0 en
## `ramp_out_seconds`. Todo lo que no es dibujo (ticks de fisica, reloj de red, fases de la partida)
## sigue a su ritmo de siempre: Godot reparte los 120 ticks por segundo igual y solo recorta el paso de
## cada uno (ver docs/TUNING.md, "Camara lenta del KO final").
##
## Las funciones estaticas son las reglas (cuando toca y que escala toca) y no necesitan nodos.

## Piso de la escala: por debajo de esto el motor casi se detiene (el plan prohibe 0).
const MIN_ALLOWED_SCALE: float = 0.05

@export_group("Velocidad")
## Velocidad del juego en lo mas lento (1.0 = normal). 0.3 = a poco menos de un tercio.
@export_range(0.05, 1.0, 0.01) var min_scale: float = 0.3

@export_group("Tiempos (segundos reales)")
## Lo que tarda en bajar de 1.0 a `min_scale`.
@export var ramp_in_seconds: float = 0.08
## Lo que se queda en `min_scale`.
@export var hold_seconds: float = 0.55
## Lo que tarda en volver de `min_scale` a 1.0.
@export var ramp_out_seconds: float = 0.45


## Segundos reales que dura entera.
func get_duration() -> float:
	return maxf(ramp_in_seconds, 0.0) + maxf(hold_seconds, 0.0) + maxf(ramp_out_seconds, 0.0)


## Velocidad del juego `elapsed` segundos reales despues de empezar. 1.0 antes y despues de la curva.
func get_scale_at(elapsed: float) -> float:
	var floor_scale: float = clampf(min_scale, MIN_ALLOWED_SCALE, 1.0)
	var ramp_in: float = maxf(ramp_in_seconds, 0.0)
	var hold: float = maxf(hold_seconds, 0.0)
	var ramp_out: float = maxf(ramp_out_seconds, 0.0)
	if elapsed <= 0.0 or elapsed >= ramp_in + hold + ramp_out:
		return 1.0
	if elapsed < ramp_in:
		return lerpf(1.0, floor_scale, smoothstep(0.0, ramp_in, elapsed))
	if elapsed < ramp_in + hold:
		return floor_scale
	return lerpf(floor_scale, 1.0, smoothstep(0.0, ramp_out, elapsed - ramp_in - hold))


## Valida los numeros: texto de cada problema (vacio si estan bien).
func get_problems() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if min_scale < MIN_ALLOWED_SCALE or min_scale > 1.0:
		problems.append("min_scale %.2f fuera de %.2f..1.0" % [min_scale, MIN_ALLOWED_SCALE])
	if ramp_in_seconds < 0.0 or hold_seconds < 0.0 or ramp_out_seconds < 0.0:
		problems.append("los tiempos no pueden ser negativos")
	if get_duration() > 3.0:
		problems.append(
			"dura %.2f s: la camara lenta tiene que ser corta (max 3 s)" % get_duration()
		)
	return problems


## Verdadero si un KO acaba de dejar decidida la partida: con `started` jugadores en la ronda y
## `alive` con vidas. Es la misma regla que usa el arbitro (MatchRules.is_decided). Un jugador solo
## (practica) no gana nada: su ultimo KO no cuenta.
static func decides_match(started: int, alive: int) -> bool:
	return started >= 2 and MatchRules.is_decided(started, alive)


## Cuantos bits hay a 1 (jugadores de una mascara de partida).
static func count_players(mask: int) -> int:
	var total: int = 0
	var rest: int = mask
	while rest != 0:
		total += rest & 1
		rest >>= 1
	return total
