class_name AbilityDB
extends RefCounted
## Las habilidades que existen y de que color es cada una. Cada habilidad es un archivo en
## data/abilities/ con su script (src/abilities/ability_<nombre>.gd) y sus numeros.
## Un color sin habilidad en la lista no tiene ninguna: su boton no hace nada.
##
## Los golpes de las habilidades (ids 20 en adelante) son AttackData normales y estan dados de alta
## tambien en ContentDB, que es donde los busca la cadena de golpes.
##
## Se comprueba al arrancar: AbilityAuthority llama a report_problems().

const ABILITIES: Array[Ability] = [
	preload("res://data/abilities/dash.tres"),
	preload("res://data/abilities/blink.tres"),
	preload("res://data/abilities/stomp.tres"),
	preload("res://data/abilities/shockwave.tres"),
]


## Habilidad del jugador de ese color (PlayerRegistry.get_color_id), o null si su color no tiene.
static func get_for_color(color_id: int) -> Ability:
	for ability: Ability in ABILITIES:
		if ability.color_id == color_id:
			return ability
	return null


## Habilidad con ese id (Ability.Id), o null (un id desconocido puede venir de la red).
static func get_by_id(id: int) -> Ability:
	for ability: Ability in ABILITIES:
		if ability.id == id:
			return ability
	return null


## Habilidad cuyo golpe es el ataque `attack_id`, o null si ese ataque no es de ninguna.
static func get_for_attack(attack_id: int) -> Ability:
	if attack_id == AttackData.NO_ID:
		return null
	for ability: Ability in ABILITIES:
		if ability.get_attack_id() == attack_id:
			return ability
	return null


static func get_abilities() -> Array[Ability]:
	return ABILITIES


## Lista de problemas de todas las habilidades; vacia si esta bien.
static func validate() -> PackedStringArray:
	return validate_list(ABILITIES)


## Problemas de una lista de habilidades: recurso que falta, numeros sin sentido, id, color o
## ataque repetidos, y ataque sin dar de alta en ContentDB (o que no es el mismo recurso).
static func validate_list(abilities: Array[Ability]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var ids: Dictionary[int, String] = { }
	var colors: Dictionary[int, String] = { }
	var attacks: Dictionary[int, String] = { }
	for index: int in abilities.size():
		var ability: Ability = abilities[index]
		if ability == null:
			problems.append("la habilidad %d de la lista no se pudo cargar" % index)
			continue
		var label: String = "habilidad '%s' (id %d)" % [ability.display_name, ability.id]
		for problem: String in ability.validate():
			problems.append("%s: %s" % [label, problem])
		if ids.has(ability.id):
			problems.append("%s: id repetido, ya lo usa '%s'" % [label, ids[ability.id]])
		ids[ability.id] = ability.display_name
		if colors.has(ability.color_id):
			problems.append(
				"%s: el color %d ya tiene '%s'"
				% [label, ability.color_id, colors[ability.color_id]]
			)
		colors[ability.color_id] = ability.display_name
		if ability.attack == null:
			continue
		var attack_id: int = ability.attack.id
		if attacks.has(attack_id):
			problems.append(
				"%s: su ataque %d ya lo usa '%s'" % [label, attack_id, attacks[attack_id]]
			)
		attacks[attack_id] = ability.display_name
		if ContentDB.get_attack(attack_id) != ability.attack:
			problems.append(
				"%s: su ataque %d no esta dado de alta en ContentDB" % [label, attack_id]
			)
	return problems


## Vuelca los problemas como errores (el gate los ve en el log). Devuelve cuantos hay.
static func report_problems() -> int:
	var problems: PackedStringArray = validate()
	for problem: String in problems:
		push_error("AbilityDB: %s" % problem)
	return problems.size()
