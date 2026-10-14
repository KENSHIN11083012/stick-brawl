class_name AttackData
extends Resource
## Los numeros de un ataque. Cada ataque es un archivo en data/attacks/ y esta dado de alta en
## ContentDB, que es quien lo encuentra por su `id`.
##
## Como se lee un ataque en el tiempo, en ticks de fisica (120 por segundo), desde que se dispara:
##   preparacion  `startup_ticks`    el brazo sale hacia delante; aun no golpea
##   activo       `active_ticks`     el hitbox detecta
##   recuperacion `recovery_ticks`   ya no golpea; no se puede empezar otro ataque
## La pose de golpe empieza al dispararse y se mantiene hasta `strike_pose_ticks` ticks despues del
## primer tick activo (dura mas que el hitbox). La pose de preparacion (brazo recogido) es la de
## mantener el boton pulsado.
## `cooldown_ticks` cuenta desde el tick en que se dispara este ataque hasta que se puede disparar el
## siguiente (asi lo comprueba tambien el host), por eso nunca es menor que la duracion total.
## `charge_ticks`: ticks que hay que mantener el boton antes de soltarlo para que salga este ataque
## (0 = sale con un toque).

## Los ids viajan en un byte; el 0 significa "ningun ataque".
const NO_ID: int = 0
const MAX_ID: int = 255
const MAX_DAMAGE: float = 100.0
const MAX_BASE_KNOCKBACK: float = 200.0
const MAX_KNOCKBACK_GROWTH: float = 300.0
const MAX_REACH: float = 400.0
const MAX_HITBOX_RADIUS: float = 64.0
const MAX_LUNGE_SPEED: float = 600.0
## Tope (grados) de cada valor de la animacion del golpe.
const MAX_ANIM_DEGREES: float = 90.0
const MAX_PHASE_TICKS: int = 240
const MAX_COOLDOWN_TICKS: int = 1200

## Id estable: viaja por la red y no se reutiliza ni se cambia nunca, aunque el ataque desaparezca.
@export var id: int = NO_ID
@export var display_name: String = ""

@export_group("Golpe")
## Dano que suma a la victima, en puntos de %.
@export var damage: float = 0.0
## Knockback base (bkb) y crecimiento con el % de la victima (kbg): ver Knockback.
@export var base_knockback: float = 0.0
@export var knockback_growth: float = 0.0
## Angulo de lanzamiento sobre la horizontal, en grados, hacia donde mira el atacante.
@export var angle_degrees: float = 0.0

@export_group("Alcance")
## Hasta donde llega el hitbox por delante del atacante, en px desde su centro (el centro de masas,
## que de pie queda sobre la cadera). Contra un rival de pie conecta unos 8 px mas lejos: el radio de
## su cuerpo y lo que se adelanta el centro de masas del atacante al estirar el brazo.
@export var reach: float = 0.0
## Medio grosor del hitbox (px): una capsula tumbada de ese radio.
@export var hitbox_radius: float = 0.0
## Impulso con el que el atacante se lanza hacia donde golpea al empezar el ataque, en px/s que se
## suman a todo el cuerpo (0 = golpe sin avance). De pie solo cuenta la componente horizontal del
## apuntado; en el aire, la direccion entera. Ver Stickman._apply_lunge.
@export var lunge_speed: float = 0.0

@export_group("Tiempos (ticks de fisica)")
@export var charge_ticks: int = 0
@export var startup_ticks: int = 0
@export var active_ticks: int = 0
@export var recovery_ticks: int = 0
@export var cooldown_ticks: int = 0

@export_group("Pose")
## Que columna de poses de PoseLibrary usa (preparacion y golpe).
@export var pose: PoseLibrary.AttackPose = PoseLibrary.AttackPose.PUNCH
@export var strike_pose_ticks: int = 0

@export_group("Animacion del golpe (solo dibujo y pose; no toca danos, alcances ni tiempos)")
## Cuanto se echa atras el pecho al cargar (grados, negativo = atras): crece con lo cargado y, en un
## ataque sin carga, con el arranque. La cadera lo acompana (PoseLibrary.STYLE_HIP_FOLLOW).
@export var windup_chest_degrees: float = 0.0
## Cuanto se echa adelante el pecho de mas al golpear y en el seguimiento (grados, positivo =
## adelante) por encima del de PoseLibrary.PUNCH_STRIKE.
@export var strike_chest_degrees: float = 0.0
## Giro del brazo que golpea al empezar el swing, respecto a la linea del golpe (grados): positivo =
## sale desde arriba y por detras (de arriba abajo), negativo = desde abajo. Crece con la carga y se
## deshace durante el arranque: al llegar los ticks activos el brazo esta sobre la linea del golpe.
@export var swing_arc_degrees: float = 0.0
## Cuanto compensa el otro brazo (grados): al cargar sube como guardia, al golpear se va atras.
@export var counter_arm_degrees: float = 0.0
## Cuanto acompanan las piernas en el aire (grados): se recogen al cargar y al golpear una se adelanta
## y la otra se va atras. De pie o corriendo no cuenta.
@export var air_leg_degrees: float = 0.0
## Si este ataque lo da cada vez el brazo contrario al del anterior (los toques alternan).
@export var alternate_arms: bool = false


## Ticks desde que se dispara hasta que termina la recuperacion.
func get_total_ticks() -> int:
	return startup_ticks + active_ticks + recovery_ticks


func get_cooldown_seconds() -> float:
	return float(cooldown_ticks) / Engine.physics_ticks_per_second


func get_charge_seconds() -> float:
	return float(charge_ticks) / Engine.physics_ticks_per_second


## KB de este ataque contra una victima que queda en `percent_after` (ya con el dano sumado).
func compute_knockback(percent_after: float, weight: float = Knockback.DEFAULT_WEIGHT) -> float:
	return Knockback.compute(percent_after, damage, weight, knockback_growth, base_knockback)


## Lista de problemas de este ataque; vacia si todos sus numeros tienen sentido.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if id <= NO_ID or id > MAX_ID:
		problems.append("id %d fuera de 1-%d" % [id, MAX_ID])
	if display_name.strip_edges().is_empty():
		problems.append("sin nombre")
	if not (damage > 0.0 and damage <= MAX_DAMAGE):
		problems.append("dano %s fuera de (0, %s]" % [damage, MAX_DAMAGE])
	if not (base_knockback >= 0.0 and base_knockback <= MAX_BASE_KNOCKBACK):
		problems.append("bkb %s fuera de [0, %s]" % [base_knockback, MAX_BASE_KNOCKBACK])
	if not (knockback_growth >= 0.0 and knockback_growth <= MAX_KNOCKBACK_GROWTH):
		problems.append("kbg %s fuera de [0, %s]" % [knockback_growth, MAX_KNOCKBACK_GROWTH])
	if not (angle_degrees >= -90.0 and angle_degrees <= 90.0):
		problems.append("angulo %s fuera de [-90, 90]" % angle_degrees)
	if not (hitbox_radius > 0.0 and hitbox_radius <= MAX_HITBOX_RADIUS):
		problems.append("radio del hitbox %s fuera de (0, %s]" % [hitbox_radius, MAX_HITBOX_RADIUS])
	# El hitbox es una capsula de largo `reach`: no puede ser mas corta que su diametro.
	if not (reach >= 2.0 * hitbox_radius and reach > 0.0 and reach <= MAX_REACH):
		problems.append("alcance %s fuera de [2 x radio, %s]" % [reach, MAX_REACH])
	if not (lunge_speed >= 0.0 and lunge_speed <= MAX_LUNGE_SPEED):
		problems.append("impulso %s fuera de [0, %s]" % [lunge_speed, MAX_LUNGE_SPEED])
	if charge_ticks < 0 or charge_ticks > MAX_PHASE_TICKS:
		problems.append("carga de %d ticks fuera de 0-%d" % [charge_ticks, MAX_PHASE_TICKS])
	if startup_ticks < 0 or startup_ticks > MAX_PHASE_TICKS:
		problems.append("preparacion de %d ticks fuera de 0-%d" % [startup_ticks, MAX_PHASE_TICKS])
	if active_ticks < 1 or active_ticks > MAX_PHASE_TICKS:
		problems.append("activo %d ticks fuera de 1-%d" % [active_ticks, MAX_PHASE_TICKS])
	if recovery_ticks < 0 or recovery_ticks > MAX_PHASE_TICKS:
		problems.append(
			"recuperacion de %d ticks fuera de 0-%d" % [recovery_ticks, MAX_PHASE_TICKS]
		)
	if cooldown_ticks < get_total_ticks() or cooldown_ticks > MAX_COOLDOWN_TICKS:
		problems.append(
			"cooldown de %d ticks fuera de [duracion total %d, %d]"
			% [cooldown_ticks, get_total_ticks(), MAX_COOLDOWN_TICKS]
		)
	if strike_pose_ticks < active_ticks or strike_pose_ticks > active_ticks + recovery_ticks:
		problems.append(
			"pose de golpe de %d ticks fuera de [activo, activo + recuperacion]" % strike_pose_ticks
		)
	for degrees: float in [
		windup_chest_degrees,
		strike_chest_degrees,
		swing_arc_degrees,
		counter_arm_degrees,
		air_leg_degrees,
	]:
		if absf(degrees) > MAX_ANIM_DEGREES:
			problems.append(
				"animacion: %s fuera de [-%s, %s]" % [degrees, MAX_ANIM_DEGREES, MAX_ANIM_DEGREES]
			)
	if not PoseLibrary.has_attack_pose(pose):
		problems.append("pose %d desconocida" % pose)
	return problems
