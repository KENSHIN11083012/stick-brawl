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

## Todos los ids de ataque declarados arriba: cada uno debe tener su recurso en ATTACKS, y al reves.
const ATTACK_IDS: Array[int] = [ATTACK_JAB, ATTACK_STRONG_PUNCH]
const ATTACKS: Array[AttackData] = [
	preload("res://data/attacks/jab.tres"),
	preload("res://data/attacks/strong_punch.tres"),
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
