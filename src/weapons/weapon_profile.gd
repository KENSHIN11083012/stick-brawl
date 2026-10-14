class_name WeaponProfile
extends RefCounted
## Lo que el director de armas (WeaponDirector) necesita saber de un arma, sacado de su WeaponData:
## cuanto pega (`power`, 0 a 1) y a que distancia pelea (`range_norm`, 0 = cuerpo a cuerpo, 1 = de
## punta a punta del nivel). No lleva ninguna lista de armas: vale para cualquier arma, y si un
## numero falta (arma nueva a medio hacer) usa un valor por defecto sensato.
##
## Potencia (misma formula para todas):
##   golpe  = dano * perdigones * balas de la rafaga  (lo que hace un uso; mas la explosion de la
##            + dano de la explosion de la bala        bala, si la tiene)
##   fuerza = 1 + (bkb + kbg) / 250                    (el empujon cuenta: un arma que lanza lejos
##            + empuje del proyectil pegado / 1000      vale mas que otra que solo resta %; y un
##                                                      propulsor casi no hace dano, pero arrastra:
##                                                      aceleracion x segundos que dura, en px/s)
##   dps    = golpe * usos por segundo * fuerza
##   power  = 0.5 * min(dps / 60, 1) + 0.5 * min(golpe * fuerza / 30, 1)
## (la mitad pesa la cadencia y la otra mitad el golpe suelto: un sniper de 18 % cada 1.25 s y una
## uzi de 2.5 % diez veces por segundo no salen igual de potentes).
##
## Alcance: lo que llega su golpe, en px. Cuerpo a cuerpo = `reach` de su AttackData; de fuego =
## `max_range`; lanzador = lo que recorre su proyectil antes de explotar solo (velocidad x mecha) o,
## si cae en arco, su tiro mas largo (velocidad^2 / gravedad), lo que sea menor; sin dato,
## DEFAULT_REACH_PX. Se pasa a escala logaritmica (la distancia
## se percibe asi): range_norm = ln(alcance / 80) / ln(2600 / 80), recortado a [0, 1].

const POWER_DPS_REF: float = 60.0
const POWER_BURST_REF: float = 30.0
const KNOCK_REF: float = 250.0
## Velocidad (px/s) que un proyectil pegado le da a quien lo lleva y que cuenta como una fuerza de 1.
const PUSH_REF: float = 1000.0
## Sin ningun dato de dano, el arma se supone de potencia media.
const DEFAULT_POWER: float = 0.4
const DEFAULT_REACH_PX: float = 600.0
const DEFAULT_MELEE_REACH_PX: float = 100.0
const FALLBACK_COOLDOWN_TICKS: int = 60
const REACH_MIN_PX: float = 80.0
const REACH_MAX_PX: float = 2600.0

var weapon_id: int = WeaponData.NO_ID
var display_name: String = ""
var kind: int = WeaponData.Kind.HITSCAN
var power: float = DEFAULT_POWER
var reach_px: float = DEFAULT_REACH_PX
var range_norm: float = 0.5
## Cuanto se separa de los bordes de las piezas al soltarla (WeaponSpawner.get_drop_margin).
var margin: float = WeaponSpawner.EDGE_MARGIN


## El perfil de esa arma. Nunca falla: con datos que no valen, valores por defecto.
static func of(weapon: WeaponData) -> WeaponProfile:
	var profile: WeaponProfile = WeaponProfile.new()
	if weapon == null:
		return profile
	profile.weapon_id = weapon.id
	profile.display_name = weapon.display_name
	profile.kind = weapon.kind
	profile.margin = WeaponSpawner.get_drop_margin(weapon)
	profile.power = _power_of(weapon)
	profile.reach_px = _reach_of(weapon)
	profile.range_norm = clampf(
		log(profile.reach_px / REACH_MIN_PX) / log(REACH_MAX_PX / REACH_MIN_PX),
		0.0,
		1.0,
	)
	return profile


static func _power_of(weapon: WeaponData) -> float:
	var damage: float = weapon.damage if weapon.damage > 0.0 else weapon.throw_damage
	if not (damage > 0.0):
		return DEFAULT_POWER
	var burst: float = (
		damage * float(maxi(weapon.pellets, 1)) * float(maxi(weapon.burst_count, 1))
		+ maxf(weapon.blast_damage, 0.0)
	)
	var cooldown: int = (
		weapon.fire_cooldown_ticks if weapon.fire_cooldown_ticks > 0 else FALLBACK_COOLDOWN_TICKS
	)
	var uses_per_second: float = float(Engine.physics_ticks_per_second) / float(cooldown)
	var force: float = 1.0 + (weapon.base_knockback + weapon.knockback_growth) / KNOCK_REF
	var shell: ProjectileData = weapon.projectile
	if shell != null and shell.push_acceleration > 0.0:
		force += (
			shell.push_acceleration * float(shell.push_ticks)
			/ Engine.physics_ticks_per_second / PUSH_REF
		)
	var dps: float = burst * uses_per_second * force
	return clampf(
		0.5 * minf(dps / POWER_DPS_REF, 1.0) + 0.5 * minf(burst * force / POWER_BURST_REF, 1.0),
		0.0,
		1.0,
	)


static func _reach_of(weapon: WeaponData) -> float:
	var reach: float = 0.0
	if weapon.kind == WeaponData.Kind.MELEE:
		var attack: AttackData = ContentDB.get_weapon_attack(weapon)
		if attack != null and attack.reach > 0.0:
			reach = attack.reach
		else:
			reach = maxf(weapon.body_size.x, DEFAULT_MELEE_REACH_PX)
	elif weapon.max_range > 0.0:
		reach = weapon.max_range
	elif weapon.projectile != null and weapon.projectile.speed > 0.0:
		reach = _projectile_reach(weapon.projectile)
	else:
		reach = DEFAULT_REACH_PX
	return clampf(reach, REACH_MIN_PX, REACH_MAX_PX)


## Lo que llega el proyectil de un lanzador (px): lo que recorre hasta que se le acaba la mecha o,
## si cae en arco, su tiro mas largo; lo que sea menor.
static func _projectile_reach(shell: ProjectileData) -> float:
	var seconds: float = float(maxi(shell.fuse_ticks, 1)) / Engine.physics_ticks_per_second
	var reach: float = shell.speed * seconds
	var world_gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var gravity: float = shell.get_gravity(world_gravity)
	if gravity > 0.0:
		reach = minf(reach, shell.speed * shell.speed / gravity)
	return reach
