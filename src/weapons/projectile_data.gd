class_name ProjectileData
extends Resource
## Los numeros del proyectil de un arma lanzadora (WeaponData.Kind.LAUNCHER) y de su explosion.
## Van dentro del archivo del arma (data/weapons/*.tres, campo `projectile`).
##
## El proyectil no tiene cuerpo: su trayectoria es una cuenta (ProjectilePath) que hacen igual
## todos los procesos a partir de donde sale, con que velocidad y a que hora de red. El host decide
## donde choca, rebota, se pega y explota, y lo anuncia (ProjectileAuthority).
## La explosion: dano y empuje a todos los jugadores dentro de `blast_radius`, enteros hasta
## `blast_inner_radius` y bajando en linea recta hasta el borde (Explosion). El dano y el knockback
## del centro son los de "Uso" del arma (WeaponData.damage, base_knockback, knockback_growth).
## Tiempos en ticks de fisica (120 por segundo).

## Que hace al tocar el mundo (y, si `hits_players`, a un jugador).
enum Contact {
	## Explota ahi (cohete).
	EXPLODE,
	## Rebota y sigue; solo explota al acabarse la mecha (granada). No toca a los jugadores.
	BOUNCE,
	## Se queda pegado y explota al rato; pegado a un jugador, lo empuja (propulsor).
	STICK,
}

## Que forma dibuja ProjectileFx. Se anade al final, nunca se reordena.
enum Look {
	ROCKET,
	GRENADE,
	THRUSTER,
}

const MAX_SPEED: float = 4000.0
const MAX_RADIUS: float = 40.0
const MAX_FUSE_TICKS: int = 1200
const MAX_BLAST_RADIUS: float = 600.0
const MAX_LIFT: float = 2.0
const MAX_CRATE_DAMAGE: float = 100.0
const MAX_PUSH_ACCELERATION: float = 6000.0
const MAX_PUSH_TICKS: int = 1200

@export var look: Look = Look.ROCKET
@export var color: Color = Color(0.9, 0.9, 0.86)

@export_group("Vuelo")
## Velocidad con la que sale (px/s), hacia donde se apunta.
@export var speed: float = 0.0
## Cuanta gravedad del juego nota (0 = vuela recto; 1 = cae como cualquier cosa).
@export var gravity_scale: float = 0.0
## Radio del proyectil (px): lo que se dibuja y lo que se separa de lo que toca.
@export var radius: float = 5.0
## Mecha: ticks desde el disparo hasta que explota por su cuenta, toque lo que toque antes.
@export var fuse_ticks: int = 0

@export_group("Contacto")
@export var contact: Contact = Contact.EXPLODE
## Tambien le pasa al tocar a un jugador (que no sea quien lo disparo). Una granada los atraviesa.
@export var hits_players: bool = true
## (BOUNCE) Parte de la velocidad contra la superficie que conserva al rebotar, y parte de la
## velocidad a lo largo de ella.
@export var restitution: float = 0.5
@export var friction_keep: float = 0.75

@export_group("Explosion")
## Hasta donde llega (px, del centro de la explosion al punto mas cercano del cuerpo del jugador).
@export var blast_radius: float = 0.0
## Hasta aqui el dano y el empuje son los del centro.
@export var blast_inner_radius: float = 0.0
## Dano en el borde del radio, en puntos de % (en el centro es WeaponData.damage).
@export var edge_damage: float = 0.0
## Parte del knockback del centro que queda en el borde (0 a 1).
@export var edge_knockback_scale: float = 0.5
## Cuanto "levanta" la explosion: se suma hacia arriba a la direccion en que sale cada victima
## (0 = sale justo en la linea que va del centro a su cuerpo).
@export var lift: float = 0.35
## Aguante que le quita a una caja rompible que este dentro del radio (una caja entera tiene 20).
@export var crate_damage: float = 0.0

@export_group("Propulsor")
## (STICK) Aceleracion con la que empuja al jugador al que se pega (px/s^2), en la direccion en la
## que se clavo, y durante cuantos ticks (despues explota).
@export var push_acceleration: float = 0.0
@export var push_ticks: int = 0


func get_fuse_ms() -> int:
	return ticks_to_ms(fuse_ticks)


func get_push_ms() -> int:
	return ticks_to_ms(push_ticks)


## Gravedad que nota el proyectil (px/s^2) con la gravedad del juego dada.
func get_gravity(world_gravity: float) -> float:
	return world_gravity * gravity_scale


static func ticks_to_ms(ticks: int) -> int:
	return roundi(ticks * 1000.0 / Engine.physics_ticks_per_second)


## Lista de problemas de este proyectil; vacia si todos sus numeros tienen sentido.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if not Look.values().has(look):
		problems.append("dibujo de proyectil %d desconocido" % look)
	if not Contact.values().has(contact):
		problems.append("contacto %d desconocido" % contact)
	if not (speed > 0.0 and speed <= MAX_SPEED):
		problems.append("velocidad %s fuera de (0, %s]" % [speed, MAX_SPEED])
	if not (gravity_scale >= 0.0 and gravity_scale <= 3.0):
		problems.append("gravedad %s fuera de [0, 3]" % gravity_scale)
	if not (radius > 0.0 and radius <= MAX_RADIUS):
		problems.append("radio del proyectil %s fuera de (0, %s]" % [radius, MAX_RADIUS])
	if fuse_ticks < 1 or fuse_ticks > MAX_FUSE_TICKS:
		problems.append("mecha de %d ticks fuera de 1-%d" % [fuse_ticks, MAX_FUSE_TICKS])
	if contact == Contact.BOUNCE and hits_players:
		problems.append("un proyectil que rebota no toca a los jugadores")
	if not (restitution >= 0.0 and restitution < 1.0):
		problems.append("rebote %s fuera de [0, 1)" % restitution)
	if not (friction_keep >= 0.0 and friction_keep <= 1.0):
		problems.append("roce %s fuera de [0, 1]" % friction_keep)
	if not (blast_radius > 0.0 and blast_radius <= MAX_BLAST_RADIUS):
		problems.append("radio de explosion %s fuera de (0, %s]" % [blast_radius, MAX_BLAST_RADIUS])
	if not (blast_inner_radius >= 0.0 and blast_inner_radius < blast_radius):
		problems.append("radio interior %s fuera de [0, %s)" % [blast_inner_radius, blast_radius])
	if not (edge_damage >= 0.0 and edge_damage <= WeaponData.MAX_DAMAGE):
		problems.append(
			"dano en el borde %s fuera de [0, %s]" % [edge_damage, WeaponData.MAX_DAMAGE]
		)
	if not (edge_knockback_scale >= 0.0 and edge_knockback_scale <= 1.0):
		problems.append("knockback en el borde %s fuera de [0, 1]" % edge_knockback_scale)
	if not (lift >= 0.0 and lift <= MAX_LIFT):
		problems.append("levantamiento %s fuera de [0, %s]" % [lift, MAX_LIFT])
	if not (crate_damage >= 0.0 and crate_damage <= MAX_CRATE_DAMAGE):
		problems.append("dano a cajas %s fuera de [0, %s]" % [crate_damage, MAX_CRATE_DAMAGE])
	if not (push_acceleration >= 0.0 and push_acceleration <= MAX_PUSH_ACCELERATION):
		problems.append("empuje %s fuera de [0, %s]" % [push_acceleration, MAX_PUSH_ACCELERATION])
	if push_ticks < 0 or push_ticks > MAX_PUSH_TICKS:
		problems.append("empuje de %d ticks fuera de 0-%d" % [push_ticks, MAX_PUSH_TICKS])
	if contact == Contact.STICK and (push_ticks < 1 or push_acceleration <= 0.0):
		problems.append("un proyectil que se pega necesita empuje y duracion")
	return problems
