class_name ContentDB
extends RefCounted
## Unico sitio que traduce los ids estables del contenido a sus recursos. Los ids viajan por la red
## (y mas adelante en las partidas guardadas), asi que: cada uno es unico dentro de su tipo, no cambia
## nunca y no se reutiliza aunque el contenido desaparezca. Para anadir algo: crear su archivo en
## data/, darle el siguiente id libre, declarar su constante aqui y anadirlo a su lista.
##
## Hoy hay ataques. Las armas (Fase 6) y las habilidades (Fase 7) entran aqui igual: una lista, sus
## constantes de id y su get_*(). Los niveles siguen en LevelLoader.LEVELS, donde el id es la
## posicion en la lista; se traeran aqui cuando haya mas de uno (Fase 8).
##
## Los numeros del escudo (bloquear) tambien salen de aqui (get_shield): son un solo archivo, sin
## id, porque no viajan por la red.
##
## Se comprueba al arrancar: Main llama a report_problems() y cualquier fallo sale como error.

## Ataques sin arma.
const ATTACK_JAB: int = 1
const ATTACK_STRONG_PUNCH: int = 2
## Ataques de las armas cuerpo a cuerpo (solo valen con esa arma en la mano).
const ATTACK_SWORD: int = 3
const ATTACK_SPEAR: int = 4

## Todos los ids de ataque declarados arriba: cada uno debe tener su recurso en ATTACKS, y al reves.
const ATTACK_IDS: Array[int] = [ATTACK_JAB, ATTACK_STRONG_PUNCH, ATTACK_SWORD, ATTACK_SPEAR]
const ATTACKS: Array[AttackData] = [
	preload("res://data/attacks/jab.tres"),
	preload("res://data/attacks/strong_punch.tres"),
	preload("res://data/attacks/sword_slash.tres"),
	preload("res://data/attacks/spear_thrust.tres"),
]
## Golpes de las habilidades de color (Fase 7): ids del 20 en adelante (del 3 al 19 son de las
## armas). Los recursos estan en data/abilities/, junto a su habilidad (ver AbilityDB).
const ATTACK_DASH: int = 20
const ATTACK_STOMP: int = 21
const ATTACK_SHOCKWAVE: int = 22
const ABILITY_ATTACK_IDS: Array[int] = [ATTACK_DASH, ATTACK_STOMP, ATTACK_SHOCKWAVE]
const ABILITY_ATTACKS: Array[AttackData] = [
	preload("res://data/abilities/dash_attack.tres"),
	preload("res://data/abilities/stomp_attack.tres"),
	preload("res://data/abilities/shockwave_attack.tres"),
]
## Numeros del escudo: tiempos, cobertura y castigo al atacante (ver ShieldData).
const SHIELD: ShieldData = preload("res://data/shield.tres")

## Armas. El id es el "tipo" que viaja en los mensajes de armas (WeaponMessages).
const WEAPON_PISTOL: int = 1
const WEAPON_SWORD: int = 2
const WEAPON_SPEAR: int = 3
const WEAPON_UZI: int = 4
const WEAPON_SHOTGUN: int = 5
const WEAPON_SNIPER: int = 6
## Armas de fuego de la segunda tanda (del 10 al 19; del 20 al 29 son de los explosivos).
const WEAPON_REVOLVER: int = 10
const WEAPON_DESERT_EAGLE: int = 11
const WEAPON_AK47: int = 12
const WEAPON_M1: int = 13
const WEAPON_MILITARY_SHOTGUN: int = 14
const WEAPON_M16: int = 15
const WEAPON_GOLD_PISTOL: int = 16
const WEAPON_MINIGUN: int = 17
const WEAPON_LASER: int = 18
const WEAPON_BOUNCER: int = 19
## Explosivas (6d): del 20 al 29.
const WEAPON_ROCKET_LAUNCHER: int = 20
const WEAPON_GRENADE_LAUNCHER: int = 21
const WEAPON_THRUSTER: int = 22

## Todos los ids de arma declarados arriba: cada uno debe tener su recurso en WEAPONS, y al reves.
const WEAPON_IDS: Array[int] = [
	WEAPON_PISTOL,
	WEAPON_SWORD,
	WEAPON_SPEAR,
	WEAPON_UZI,
	WEAPON_SHOTGUN,
	WEAPON_SNIPER,
	WEAPON_REVOLVER,
	WEAPON_DESERT_EAGLE,
	WEAPON_AK47,
	WEAPON_M1,
	WEAPON_MILITARY_SHOTGUN,
	WEAPON_M16,
	WEAPON_GOLD_PISTOL,
	WEAPON_MINIGUN,
	WEAPON_LASER,
	WEAPON_BOUNCER,
	WEAPON_ROCKET_LAUNCHER,
	WEAPON_GRENADE_LAUNCHER,
	WEAPON_THRUSTER,
]
const WEAPONS: Array[WeaponData] = [
	preload("res://data/weapons/pistol.tres"),
	preload("res://data/weapons/sword.tres"),
	preload("res://data/weapons/spear.tres"),
	preload("res://data/weapons/uzi.tres"),
	preload("res://data/weapons/shotgun.tres"),
	preload("res://data/weapons/sniper.tres"),
	preload("res://data/weapons/revolver.tres"),
	preload("res://data/weapons/desert_eagle.tres"),
	preload("res://data/weapons/ak47.tres"),
	preload("res://data/weapons/m1.tres"),
	preload("res://data/weapons/military_shotgun.tres"),
	preload("res://data/weapons/m16.tres"),
	preload("res://data/weapons/gold_pistol.tres"),
	preload("res://data/weapons/minigun.tres"),
	preload("res://data/weapons/laser.tres"),
	preload("res://data/weapons/bouncer.tres"),
	preload("res://data/weapons/rocket_launcher.tres"),
	preload("res://data/weapons/grenade_launcher.tres"),
	preload("res://data/weapons/thruster.tres"),
]


## Ataque con ese id, o null si no existe (un id desconocido no es un error: puede venir de la red).
static func get_attack(id: int) -> AttackData:
	for attack: AttackData in ATTACKS:
		if attack.id == id:
			return attack
	for attack: AttackData in ABILITY_ATTACKS:
		if attack.id == id:
			return attack
	return null


static func has_attack(id: int) -> bool:
	return get_attack(id) != null


static func get_attacks() -> Array[AttackData]:
	return ATTACKS


## Numeros del escudo (bloquear).
static func get_shield() -> ShieldData:
	return SHIELD


## Arma con ese id, o null si no existe (un id desconocido no es un error: puede venir de la red).
static func get_weapon(id: int) -> WeaponData:
	for weapon: WeaponData in WEAPONS:
		if weapon.id == id:
			return weapon
	return null


static func has_weapon(id: int) -> bool:
	return get_weapon(id) != null


static func get_weapons() -> Array[WeaponData]:
	return WEAPONS


## El ataque que se da con esa arma cuerpo a cuerpo, o null si el arma no golpea asi.
static func get_weapon_attack(weapon: WeaponData) -> AttackData:
	if weapon == null or weapon.kind != WeaponData.Kind.MELEE:
		return null
	return get_attack(weapon.melee_attack_id)


## Verdadero si ese ataque es el de alguna arma (y por tanto no se puede dar sin ella).
static func is_weapon_attack(attack_id: int) -> bool:
	for weapon: WeaponData in WEAPONS:
		if weapon.kind == WeaponData.Kind.MELEE and weapon.melee_attack_id == attack_id:
			return true
	return false


## Lista de problemas de todo el contenido; vacia si esta bien.
static func validate() -> PackedStringArray:
	var problems: PackedStringArray = validate_attacks(ATTACKS, ATTACK_IDS)
	problems.append_array(validate_attacks(ABILITY_ATTACKS, ABILITY_ATTACK_IDS))
	for id: int in ABILITY_ATTACK_IDS:
		if ATTACK_IDS.has(id):
			problems.append("el id de ataque %d esta en los ataques y en los de habilidad" % id)
	if SHIELD == null:
		problems.append("data/shield.tres no se pudo cargar")
	else:
		for problem: String in SHIELD.validate():
			problems.append("escudo: %s" % problem)
	problems.append_array(validate_weapons(WEAPONS, WEAPON_IDS))
	return problems


## Vuelca los problemas como errores (el gate los ve en el log). Devuelve cuantos hay.
static func report_problems() -> int:
	var problems: PackedStringArray = validate()
	for problem: String in problems:
		push_error("ContentDB: %s" % problem)
	return problems.size()


## Problemas de una lista de ataques frente a los ids que se esperan: recurso que falta, numeros sin
## sentido (AttackData.validate), id repetido, id sin declarar o declarado sin recurso.
static func validate_attacks(
	attacks: Array[AttackData],
	declared_ids: Array[int],
) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var seen: Dictionary[int, String] = { }
	for index: int in attacks.size():
		var attack: AttackData = attacks[index]
		if attack == null:
			problems.append("el ataque %d de la lista no se pudo cargar" % index)
			continue
		var label: String = "ataque '%s' (id %d)" % [attack.display_name, attack.id]
		for problem: String in attack.validate():
			problems.append("%s: %s" % [label, problem])
		if seen.has(attack.id):
			problems.append("%s: id repetido, ya lo usa '%s'" % [label, seen[attack.id]])
		else:
			seen[attack.id] = attack.display_name
		if not declared_ids.has(attack.id):
			problems.append("%s: su id no esta declarado en ContentDB" % label)
	for id: int in declared_ids:
		if not seen.has(id):
			problems.append("el id de ataque %d esta declarado pero no tiene recurso" % id)
		if declared_ids.count(id) > 1:
			problems.append("el id de ataque %d esta declarado mas de una vez" % id)
	return problems


## Problemas de una lista de armas frente a los ids que se esperan: los mismos casos que con los
## ataques (recurso que falta, numeros sin sentido, id repetido, sin declarar o sin recurso).
static func validate_weapons(
	weapons: Array[WeaponData],
	declared_ids: Array[int],
) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var seen: Dictionary[int, String] = { }
	for index: int in weapons.size():
		var weapon: WeaponData = weapons[index]
		if weapon == null:
			problems.append("el arma %d de la lista no se pudo cargar" % index)
			continue
		var label: String = "arma '%s' (id %d)" % [weapon.display_name, weapon.id]
		for problem: String in weapon.validate():
			problems.append("%s: %s" % [label, problem])
		if seen.has(weapon.id):
			problems.append("%s: id repetido, ya lo usa '%s'" % [label, seen[weapon.id]])
		else:
			seen[weapon.id] = weapon.display_name
		if not declared_ids.has(weapon.id):
			problems.append("%s: su id no esta declarado en ContentDB" % label)
		if weapon.kind == WeaponData.Kind.MELEE:
			var attack: AttackData = get_attack(weapon.melee_attack_id)
			if attack == null:
				problems.append("%s: su ataque %d no existe" % [label, weapon.melee_attack_id])
			elif not is_equal_approx(attack.damage, weapon.damage):
				problems.append("%s: su dano no es el de su ataque" % label)
	for id: int in declared_ids:
		if not seen.has(id):
			problems.append("el id de arma %d esta declarado pero no tiene recurso" % id)
		if declared_ids.count(id) > 1:
			problems.append("el id de arma %d esta declarado mas de una vez" % id)
	return problems
