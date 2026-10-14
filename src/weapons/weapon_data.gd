class_name WeaponData
extends Resource
## Los numeros de un arma. Cada arma es un archivo en data/weapons/ y esta dada de alta en
## ContentDB, que es quien la encuentra por su `id` (un byte; el 0 es "ninguna").
##
## Un arma hace dano de dos maneras, y las dos pasan por el golpe en 4 pasos de CombatAuthority:
##   - usandola (segun `kind`): con una de fuego, cada disparo es un rayo desde la boca del canon
##     (`damage`, `base_knockback`, `knockback_growth`, `angle_degrees`); con una cuerpo a cuerpo,
##     el boton de atacar da el ataque `melee_attack_id` (un AttackData como los punetazos);
##   - lanzandola: cualquier arma, tambien sin municion, golpea al primer rival que toca
##     (`throw_damage`, `throw_base_knockback`, `throw_knockback_growth`, `throw_angle_degrees`).
## Tiempos en ticks de fisica (120 por segundo).
##
## Como se dibuja: formas planas hechas por codigo (WeaponView) segun `look`, en un solo color. La
## empunadura es el origen del dibujo; `muzzle_offset` va desde ahi hasta la boca del canon, con el
## arma apuntando hacia +X.

## Como se usa un arma. HITSCAN: cada disparo es un rayo instantaneo. MELEE: golpea con su propio
## ataque. LAUNCHER: cada disparo es un proyectil del host que explota (`projectile`). Se anade al
## final, nunca se reordena.
enum Kind {
	HITSCAN,
	MELEE,
	LAUNCHER,
}

## Que forma dibuja WeaponView. Se anade al final, nunca se reordena. Los valores de 20 a 29 son de
## las armas de fuego de la segunda tanda (GunLooks) y los de 30 a 39 de las explosivas: los .tres
## guardan el numero.
enum Look {
	PISTOL,
	SWORD,
	SPEAR,
	UZI,
	SHOTGUN,
	SNIPER,
	REVOLVER = 20,
	DEAGLE = 21,
	AK47 = 22,
	M1 = 23,
	M16 = 24,
	MILITARY = 25,
	GOLD = 26,
	MINIGUN = 27,
	LASER = 28,
	BOUNCER = 29,
	# Explosivas (6d): del 30 al 39 (WeaponView).
	ROCKET_LAUNCHER = 30,
	GRENADE_LAUNCHER = 31,
	THRUSTER = 32,
}

## Los ids viajan en un byte; el 0 significa "ninguna arma".
const NO_ID: int = 0
const MAX_ID: int = 255
const MAX_AMMO: int = 999
const MAX_DAMAGE: float = 100.0
const MAX_BASE_KNOCKBACK: float = 200.0
const MAX_KNOCKBACK_GROWTH: float = 300.0
const MAX_COOLDOWN_TICKS: int = 1200
const MAX_RANGE: float = 6000.0
const MAX_THROW_SPEED: float = 2600.0
const MAX_THROW_SPIN: float = 40.0
const MAX_BODY_SIZE: float = 200.0
const MAX_WEIGHT: float = 1000.0
const MAX_PELLETS: int = 16
const MAX_SPREAD_DEGREES: float = 60.0
const MAX_RECOIL_PUSH: float = 2000.0
const MAX_BURST: int = 6
const MAX_BOUNCES: int = 7
const MAX_INACCURACY_DEGREES: float = 20.0
const MAX_BLAST_RADIUS: float = 300.0
const MAX_THRUST: float = 400.0
const MAX_LAUNCH_SPEED: float = 2600.0
const MAX_OBJECT_PUSH: float = 3000.0
## Giro (rad) entre un disparo y el siguiente en el patron de imprecision: el angulo aureo, para que
## no se repita ni se note un ritmo.
const INACCURACY_STEP: float = 2.39996323

## Id estable: viaja por la red y no se reutiliza ni se cambia nunca, aunque el arma desaparezca.
@export var id: int = NO_ID
@export var display_name: String = ""
@export var kind: Kind = Kind.HITSCAN
## Cuanto sale respecto a las demas cuando cae un arma al azar (0 = nunca cae sola).
@export var spawn_weight: float = 1.0

@export_group("Uso")
## Disparos (o usos) con los que aparece. 0 = no gasta (cuerpo a cuerpo).
@export var ammo: int = 0
## Dano de cada disparo o golpe, en puntos de %.
@export var damage: float = 0.0
@export var base_knockback: float = 0.0
@export var knockback_growth: float = 0.0
## Angulo de lanzamiento de la victima sobre la horizontal, en grados, hacia donde va el disparo.
@export var angle_degrees: float = 0.0
## Ticks entre dos disparos.
@export var fire_cooldown_ticks: int = 0
## Dispara sola mientras se mantiene el boton (si no, un disparo por pulsacion).
@export var auto_fire: bool = false
## Hasta donde llega el rayo de un disparo, en px desde la boca del canon.
@export var max_range: float = 0.0
## Lo que se levanta el brazo del tirador con cada disparo, en grados (solo se ve).
@export var recoil_degrees: float = 0.0
## Balas que salen con cada disparo (escopeta: perdigones). Cada una es un rayo con `damage` y
## entre todas gastan UNA unidad de municion. 1 = una bala.
@export var pellets: int = 1
## Abanico total de los perdigones, en grados: salen repartidos a partes iguales entre -spread/2 y
## +spread/2 alrededor de donde se apunta (patron fijo, igual en todos los procesos).
@export var spread_degrees: float = 0.0
## Empujon al tirador, hacia atras de donde apunta, en px/s (escopeta). 0 = ninguno.
@export var recoil_push: float = 0.0
## Dibuja una linea de mira desde la boca del canon hasta donde daria la bala (sniper).
@export var laser_sight: bool = false

@export_group("Lanzador")
## (Kind.LAUNCHER) El proyectil que dispara y su explosion (ver ProjectileData). El dano y el
## knockback de "Uso" son los del centro de la explosion.
@export var projectile: ProjectileData = null

@export_group("Mecanicas de la segunda tanda")
## Balas que salen con cada pulsacion, una detras de otra (M16: 3). Cada una gasta una de municion y
## es un disparo entero (fogonazo y sonido). 1 = una bala por pulsacion.
@export var burst_count: int = 1
## Ticks entre dos balas de una rafaga. `fire_cooldown_ticks` es lo que pasa entre el INICIO de una
## rafaga y el de la siguiente, asi que debe cubrir la rafaga entera.
@export var burst_interval_ticks: int = 0
## No gasta municion (pistola dorada). `ammo` solo es la cifra con la que aparece.
@export var infinite_ammo: bool = false
## Cuanto se desvia cada bala de donde se apunta, como mucho, en grados. El desvio sale de un patron
## fijo segun el numero de disparo (get_inaccuracy_offset): sin azar.
@export var inaccuracy_degrees: float = 0.0
## Velocidad (px/s) que cada bala le suma al tirador hacia atras, sin aturdirlo ni girarlo (minigun:
## apuntando abajo se vuela), y la velocidad maxima a la que lo empuja. 0 = nada.
@export var recoil_thrust: float = 0.0
@export var recoil_thrust_max_speed: float = 0.0
## Veces que la bala rebota en el mundo solido (bouncer). El alcance es el del recorrido entero.
@export var bounces: int = 0
## Explosion diminuta donde acaba la bala: a los jugadores a menos de `blast_radius` px del punto
## (el tirador tambien) se les abre un golpe con estos numeros. 0 = sin explosion.
@export var blast_radius: float = 0.0
@export var blast_damage: float = 0.0
@export var blast_base_knockback: float = 0.0
@export var blast_knockback_growth: float = 0.0
@export var blast_angle_degrees: float = 0.0
## Empuje (px/s) que la bala da a las armas sueltas que alcanza en su camino (laser). 0 = nada.
@export var object_push: float = 0.0

@export_group("Cuerpo a cuerpo")
## (Kind.MELEE) Id en ContentDB del ataque que se da con ella: alcance, tiempos, dano y knockback
## salen de ese AttackData (los de "Uso" de arriba deben decir el mismo dano). 0 = no golpea.
@export var melee_attack_id: int = 0

@export_group("Lanzada")
@export var throw_damage: float = 9.0
@export var throw_base_knockback: float = 0.0
@export var throw_knockback_growth: float = 0.0
@export var throw_angle_degrees: float = 0.0
## Velocidad con la que sale al lanzarla (px/s), hacia donde se apunta.
@export var throw_speed: float = 0.0
## Lo que gira al salir lanzada (rad/s). 0 = vuela recta, como una jabalina.
@export var throw_spin: float = 10.0

@export_group("Suelta")
## Caja con la que choca contra el mundo cuando esta suelta (px), con el arma apuntando a +X.
@export var body_size: Vector2 = Vector2.ZERO
@export var body_mass: float = 1.0

@export_group("Dibujo")
@export var look: Look = Look.PISTOL
@export var color: Color = Color(0.86, 0.88, 0.92)
## De la empunadura a la boca del canon (px), con el arma apuntando a +X y la empunadura abajo.
@export var muzzle_offset: Vector2 = Vector2.ZERO
## Centro de la caja de `body_size` respecto a la empunadura (px).
@export var body_center: Vector2 = Vector2.ZERO

@export_group("Pose")
## Codo del brazo que la sostiene, en grados (0 = brazo recto hacia donde se apunta).
@export var hold_bend_degrees: float = 0.0


func get_fire_cooldown_seconds() -> float:
	return float(fire_cooldown_ticks) / Engine.physics_ticks_per_second


func get_fire_cooldown_ms() -> int:
	return roundi(fire_cooldown_ticks * 1000.0 / Engine.physics_ticks_per_second)


## Verdadero si usarla gasta municion.
func uses_ammo() -> bool:
	return ammo > 0 and not infinite_ammo


## Dispara varias balas con cada pulsacion.
func is_burst() -> bool:
	return burst_count > 1


func get_burst_interval_ms() -> int:
	return roundi(burst_interval_ticks * 1000.0 / Engine.physics_ticks_per_second)


## La bala rebota en el mundo.
func is_bouncing() -> bool:
	return bounces > 0


## La bala explota donde acaba.
func has_blast() -> bool:
	return blast_radius > 0.0


## Cuanto se desvia (rad) el disparo numero `shot_seq` de donde se apunta: entre -inaccuracy y
## +inaccuracy, siempre el mismo para el mismo numero.
func get_inaccuracy_offset(shot_seq: int) -> float:
	if inaccuracy_degrees <= 0.0:
		return 0.0
	return deg_to_rad(inaccuracy_degrees) * sin(float(shot_seq) * INACCURACY_STEP)


## Hacia donde sale el perdigon `index` (0 a pellets-1) de un disparo que apunta a `aim`
## (unitaria): el abanico se reparte a partes iguales, sin azar, igual en todos los procesos.
func get_pellet_direction(aim: Vector2, index: int) -> Vector2:
	if pellets <= 1:
		return aim
	var step: float = deg_to_rad(spread_degrees) / float(pellets - 1)
	var offset: float = (float(index) - float(pellets - 1) * 0.5) * step
	return aim.rotated(offset).normalized()


## KB de un disparo contra una victima que queda en `percent_after` (ya con el dano sumado).
func compute_knockback(percent_after: float, weight: float = Knockback.DEFAULT_WEIGHT) -> float:
	return Knockback.compute(percent_after, damage, weight, knockback_growth, base_knockback)


## KB del arma lanzada contra una victima que queda en `percent_after`.
func compute_throw_knockback(
	percent_after: float,
	weight: float = Knockback.DEFAULT_WEIGHT,
) -> float:
	return Knockback.compute(
		percent_after,
		throw_damage,
		weight,
		throw_knockback_growth,
		throw_base_knockback,
	)


## Lista de problemas de esta arma; vacia si todos sus numeros tienen sentido.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if id <= NO_ID or id > MAX_ID:
		problems.append("id %d fuera de 1-%d" % [id, MAX_ID])
	if display_name.strip_edges().is_empty():
		problems.append("sin nombre")
	if kind < 0 or kind >= Kind.size():
		problems.append("tipo %d desconocido" % kind)
	if not Look.values().has(look):
		problems.append("dibujo %d desconocido" % look)
	if not (spawn_weight >= 0.0 and spawn_weight <= MAX_WEIGHT):
		problems.append("peso de aparicion %s fuera de [0, %s]" % [spawn_weight, MAX_WEIGHT])
	if ammo < 0 or ammo > MAX_AMMO:
		problems.append("municion %d fuera de 0-%d" % [ammo, MAX_AMMO])
	if kind == Kind.HITSCAN and ammo <= 0:
		problems.append("un arma de fuego necesita municion")
	if kind == Kind.MELEE and melee_attack_id <= 0:
		problems.append("un arma cuerpo a cuerpo necesita su ataque")
	if kind != Kind.MELEE and melee_attack_id != 0:
		problems.append("solo un arma cuerpo a cuerpo lleva ataque")
	if kind == Kind.LAUNCHER:
		if ammo <= 0:
			problems.append("un lanzador necesita municion")
		if projectile == null:
			problems.append("un lanzador necesita su proyectil")
		else:
			for problem: String in projectile.validate():
				problems.append("proyectil: %s" % problem)
			if projectile.edge_damage > damage:
				problems.append("el dano en el borde de la explosion supera al del centro")
	elif projectile != null:
		problems.append("solo un lanzador lleva proyectil")
	problems.append_array(
		_validate_hit("uso", damage, base_knockback, knockback_growth, angle_degrees)
	)
	problems.append_array(
		_validate_hit(
			"lanzada",
			throw_damage,
			throw_base_knockback,
			throw_knockback_growth,
			throw_angle_degrees,
		),
	)
	if fire_cooldown_ticks < 1 or fire_cooldown_ticks > MAX_COOLDOWN_TICKS:
		problems.append(
			"cadencia de %d ticks fuera de 1-%d" % [fire_cooldown_ticks, MAX_COOLDOWN_TICKS]
		)
	if kind == Kind.HITSCAN and not (max_range > 0.0 and max_range <= MAX_RANGE):
		problems.append("alcance %s fuera de (0, %s]" % [max_range, MAX_RANGE])
	if not (recoil_degrees >= 0.0 and recoil_degrees <= 90.0):
		problems.append("retroceso %s fuera de [0, 90]" % recoil_degrees)
	if pellets < 1 or pellets > MAX_PELLETS:
		problems.append("perdigones %d fuera de 1-%d" % [pellets, MAX_PELLETS])
	if not (spread_degrees >= 0.0 and spread_degrees <= MAX_SPREAD_DEGREES):
		problems.append("abanico %s fuera de [0, %s]" % [spread_degrees, MAX_SPREAD_DEGREES])
	if pellets == 1 and spread_degrees != 0.0:
		problems.append("una sola bala no abre abanico")
	if not (recoil_push >= 0.0 and recoil_push <= MAX_RECOIL_PUSH):
		problems.append("empujon %s fuera de [0, %s]" % [recoil_push, MAX_RECOIL_PUSH])
	problems.append_array(_validate_extras())
	if not (throw_spin >= 0.0 and throw_spin <= MAX_THROW_SPIN):
		problems.append("giro al lanzarla %s fuera de [0, %s]" % [throw_spin, MAX_THROW_SPIN])
	if not (throw_speed > 0.0 and throw_speed <= MAX_THROW_SPEED):
		problems.append(
			"velocidad de lanzamiento %s fuera de (0, %s]" % [throw_speed, MAX_THROW_SPEED]
		)
	if not (
		body_size.x > 0.0 and body_size.y > 0.0
		and body_size.x <= MAX_BODY_SIZE and body_size.y <= MAX_BODY_SIZE
	):
		problems.append("caja %s fuera de (0, %s]" % [body_size, MAX_BODY_SIZE])
	if not (body_mass > 0.0 and body_mass <= 20.0):
		problems.append("masa %s fuera de (0, 20]" % body_mass)
	if not muzzle_offset.is_finite() or muzzle_offset.length() > MAX_BODY_SIZE:
		problems.append("boca del canon %s fuera de rango" % muzzle_offset)
	if not body_center.is_finite() or body_center.length() > MAX_BODY_SIZE:
		problems.append("centro de la caja %s fuera de rango" % body_center)
	if not (hold_bend_degrees >= 0.0 and hold_bend_degrees <= 140.0):
		problems.append("codo %s fuera de [0, 140]" % hold_bend_degrees)
	return problems


## Problemas de los numeros de las mecanicas de la segunda tanda.
func _validate_extras() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if burst_count < 1 or burst_count > MAX_BURST:
		problems.append("rafaga de %d fuera de 1-%d" % [burst_count, MAX_BURST])
	elif burst_count == 1 and burst_interval_ticks != 0:
		problems.append("sin rafaga no hay intervalo entre balas")
	elif burst_count > 1:
		if burst_interval_ticks < 1:
			problems.append("una rafaga necesita intervalo entre balas")
		elif (burst_count - 1) * burst_interval_ticks >= fire_cooldown_ticks:
			problems.append("la cadencia no cubre la rafaga entera")
		if pellets > 1:
			problems.append("rafaga y perdigones a la vez")
	if not (inaccuracy_degrees >= 0.0 and inaccuracy_degrees <= MAX_INACCURACY_DEGREES):
		problems.append(
			"imprecision %s fuera de [0, %s]" % [inaccuracy_degrees, MAX_INACCURACY_DEGREES]
		)
	if not (recoil_thrust >= 0.0 and recoil_thrust <= MAX_THRUST):
		problems.append("impulso del retroceso %s fuera de [0, %s]" % [recoil_thrust, MAX_THRUST])
	if (
		recoil_thrust > 0.0
		and not (recoil_thrust_max_speed > 0.0 and recoil_thrust_max_speed <= MAX_LAUNCH_SPEED)
	):
		problems.append("el impulso del retroceso necesita una velocidad maxima")
	if bounces < 0 or bounces > MAX_BOUNCES:
		problems.append("rebotes %d fuera de 0-%d" % [bounces, MAX_BOUNCES])
	if bounces > 0 and pellets > 1:
		problems.append("rebotes y perdigones a la vez")
	if not (blast_radius >= 0.0 and blast_radius <= MAX_BLAST_RADIUS):
		problems.append(
			"radio de la explosion %s fuera de [0, %s]" % [blast_radius, MAX_BLAST_RADIUS]
		)
	if blast_radius > 0.0:
		problems.append_array(
			_validate_hit(
				"explosion",
				blast_damage,
				blast_base_knockback,
				blast_knockback_growth,
				blast_angle_degrees,
			),
		)
	if not (object_push >= 0.0 and object_push <= MAX_OBJECT_PUSH):
		problems.append("empuje a objetos %s fuera de [0, %s]" % [object_push, MAX_OBJECT_PUSH])
	return problems


static func _validate_hit(
	label: String,
	hit_damage: float,
	bkb: float,
	kbg: float,
	angle: float,
) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if not (hit_damage > 0.0 and hit_damage <= MAX_DAMAGE):
		problems.append("%s: dano %s fuera de (0, %s]" % [label, hit_damage, MAX_DAMAGE])
	if not (bkb >= 0.0 and bkb <= MAX_BASE_KNOCKBACK):
		problems.append("%s: bkb %s fuera de [0, %s]" % [label, bkb, MAX_BASE_KNOCKBACK])
	if not (kbg >= 0.0 and kbg <= MAX_KNOCKBACK_GROWTH):
		problems.append("%s: kbg %s fuera de [0, %s]" % [label, kbg, MAX_KNOCKBACK_GROWTH])
	if not (angle >= -90.0 and angle <= 90.0):
		problems.append("%s: angulo %s fuera de [-90, 90]" % [label, angle])
	return problems
