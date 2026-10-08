class_name ShieldData
extends Resource
## Los numeros del escudo (bloquear). Viven en data/shield.tres; quien los usa los pide a ContentDB.
##
## Mantener el boton de bloquear levanta un escudo hacia donde se apunta. Tarda `raise_ticks` en
## proteger, dura mientras se mantenga el boton hasta `max_hold_ticks` (contados desde que se pulso)
## y, al bajarse -porque se solto, porque se agoto o porque aturdieron a su dueno-, no se puede
## volver a levantar hasta `cooldown_ticks` despues.
## Levantado, un golpe cuyo atacante esta dentro del arco que cubre (`cover_degrees` a cada lado de
## la direccion del escudo) no hace nada al que se defiende, y el ATACANTE no puede empezar otro
## ataque durante `attacker_lockout_ticks`.
## Todo en ticks de fisica (120 por segundo).

const MAX_TICKS: int = 1200

@export_group("Tiempos (ticks de fisica)")
## Ticks desde que se pulsa hasta que el escudo protege.
@export var raise_ticks: int = 0
## Lo mas que aguanta levantado, contado desde que se pulso.
@export var max_hold_ticks: int = 0
## Ticks, desde que se baja, sin poder levantarlo otra vez.
@export var cooldown_ticks: int = 0
## Ticks que el atacante de un golpe bloqueado pasa sin poder empezar otro ataque.
@export var attacker_lockout_ticks: int = 0

@export_group("Cobertura")
## Angulo, a cada lado de la direccion del escudo, dentro del cual un atacante queda bloqueado. Con
## 100, el escudo cubre 200 grados: todo lo de delante y un poco de los lados.
@export var cover_degrees: float = 0.0


func get_cooldown_seconds() -> float:
	return float(cooldown_ticks) / Engine.physics_ticks_per_second


func get_max_hold_seconds() -> float:
	return float(max_hold_ticks) / Engine.physics_ticks_per_second


## Lo que dura el castigo al atacante, en ms (el host lo cuenta con la hora de red).
func get_attacker_lockout_ms() -> int:
	return roundi(attacker_lockout_ticks * 1000.0 / Engine.physics_ticks_per_second)


## Verdadero si un escudo que mira hacia `direction` cubre a alguien que esta hacia `to_attacker`
## (los dos vectores salen del que se defiende; no hace falta que sean unitarios).
func covers(direction: Vector2, to_attacker: Vector2) -> bool:
	if direction.length_squared() < 0.000001 or to_attacker.length_squared() < 0.000001:
		# Sin direccion, o con el atacante encima: no hay "detras".
		return true
	return absf(direction.angle_to(to_attacker)) <= deg_to_rad(cover_degrees)


## Lista de problemas de estos numeros; vacia si tienen sentido.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if raise_ticks < 0 or raise_ticks > MAX_TICKS:
		problems.append("raise_ticks %d fuera de 0-%d" % [raise_ticks, MAX_TICKS])
	if max_hold_ticks <= raise_ticks or max_hold_ticks > MAX_TICKS:
		problems.append(
			"max_hold_ticks %d fuera de (raise_ticks %d, %d]"
			% [max_hold_ticks, raise_ticks, MAX_TICKS]
		)
	if cooldown_ticks < 0 or cooldown_ticks > MAX_TICKS:
		problems.append("cooldown_ticks %d fuera de 0-%d" % [cooldown_ticks, MAX_TICKS])
	if attacker_lockout_ticks < 0 or attacker_lockout_ticks > MAX_TICKS:
		problems.append(
			"attacker_lockout_ticks %d fuera de 0-%d" % [attacker_lockout_ticks, MAX_TICKS]
		)
	if not (cover_degrees > 0.0 and cover_degrees <= 180.0):
		problems.append("cover_degrees %s fuera de (0, 180]" % cover_degrees)
	return problems
