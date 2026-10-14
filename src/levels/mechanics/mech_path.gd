class_name MechPath
extends Resource
## Como se mueve una plataforma (MechPlatform): va y viene por un tramo recto, gira sobre su centro,
## o las dos cosas. Es el recurso de datos que lleva su HazardAnchor (`params`): cada plataforma de
## un nivel puede tener el suyo.
##
## Todo es FUNCION PURA de la hora de la ronda en ms (con decimales: el cuerpo se mueve tick a
## tick): el vaiven es un coseno (frena en los extremos, sin tirones), el giro es uniforme o, con
## `swing_degrees`, un balanceo. Las horas negativas (la cuenta atras) valen igual.

## De un extremo al otro (px), medido desde donde esta el HazardAnchor: a la hora `phase_ms` esta
## en el ancla y medio periodo despues en ancla + travel. (0, -240) es un ascensor.
@export var travel: Vector2 = Vector2(240.0, 0.0)
## Ms de una ida y vuelta. 0 = no se desplaza.
@export var period_ms: int = 4000
## Desfase del vaiven (ms): dos plataformas con el mismo periodo y distinta fase se cruzan.
@export var phase_ms: int = 0
## Ms de una vuelta sobre su centro. 0 = no gira; negativo = gira al reves (antihorario).
@export var spin_period_ms: int = 0
@export var spin_phase_ms: int = 0
## Si es mayor que 0, en vez de dar vueltas se balancea entre +-estos grados (un seno de periodo
## `spin_period_ms`).
@export var swing_degrees: float = 0.0
## Atravesable (se sube saltando a traves y no aplasta a nadie contra el suelo). Una que gira es
## siempre solida.
@export var oneway: bool = true


## Desplazamiento (px) desde el ancla a esa hora de la ronda.
func get_offset_at(time_ms: float) -> Vector2:
	if period_ms <= 0:
		return Vector2.ZERO
	var phase: float = fposmod(time_ms - phase_ms, float(period_ms)) / period_ms
	return travel * (0.5 - 0.5 * cos(phase * TAU))


## Giro (rad) a esa hora de la ronda: de -PI a PI dando vueltas, o +-swing_degrees.
func get_angle_at(time_ms: float) -> float:
	if spin_period_ms == 0:
		return 0.0
	var period: float = absf(spin_period_ms)
	var phase: float = fposmod(time_ms - spin_phase_ms, period) / period
	if swing_degrees > 0.0:
		return deg_to_rad(swing_degrees) * sin(phase * TAU)
	return wrapf(phase * TAU * signf(spin_period_ms), -PI, PI)


func spins() -> bool:
	return spin_period_ms != 0


func is_oneway() -> bool:
	return oneway and not spins()


## Lo mas rapido que llega a ir el centro (px/s).
func get_max_speed() -> float:
	if period_ms <= 0:
		return 0.0
	return travel.length() * PI * 1000.0 / period_ms


## Lo mas rapido que llega a girar (rad/s).
func get_max_spin() -> float:
	if spin_period_ms == 0:
		return 0.0
	var turn: float = TAU * 1000.0 / absf(spin_period_ms)
	return turn * deg_to_rad(swing_degrees) if swing_degrees > 0.0 else turn


## Problemas de los datos; vacio si valen.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if period_ms < 0:
		problems.append("period_ms negativo")
	if period_ms > 0 and travel.is_zero_approx():
		problems.append("tiene periodo pero no recorrido")
	if not spins() and (period_ms == 0 or travel.is_zero_approx()):
		problems.append("ni se desplaza ni gira")
	if swing_degrees < 0.0 or swing_degrees > 90.0:
		problems.append("swing_degrees fuera de 0-90")
	return problems
