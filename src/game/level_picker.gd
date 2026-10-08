class_name LevelPicker
extends RefCounted
## Que nivel se juega en cada partida. En el lobby se elige "al azar" (RANDOM) o un nivel concreto;
## al empezar, pick() lo convierte en un numero de nivel de LevelLoader:
##   - un nivel concreto sale tal cual;
##   - al azar sale uno de los niveles de juego (todos menos el de prueba), con la misma probabilidad
##     cada uno y nunca el mismo que la partida anterior.
## El azar es de esta instancia y con semilla: la misma semilla da siempre la misma serie. Solo elige
## el host; a los demas el nivel les llega en el evento de fase de partida.
##
## Las opciones del lobby van en este orden: al azar, los niveles de juego por numero y, solo con el
## nivel de prueba a la vista (pruebas, --dev), el de prueba al final.

## Eleccion "al azar" (no es un numero de nivel).
const RANDOM: int = -1
const RANDOM_NAME: String = "Aleatorio"

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Nivel de la ultima partida elegida aqui, o LevelLoader.NO_LEVEL.
var _last_level: int = LevelLoader.NO_LEVEL


func _init(seed_value: int = 1) -> void:
	set_seed(seed_value)


## Reinicia el azar con esa semilla. No olvida el ultimo nivel jugado.
func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value


## Nivel para la partida que empieza ahora con esa eleccion del lobby. Una eleccion que no existe
## cuenta como "al azar".
func pick(choice: int) -> int:
	var level_id: int = choice
	if choice == RANDOM or not LevelLoader.has_level(choice):
		var pool: PackedInt32Array = get_random_pool()
		if pool.size() > 1 and pool.has(_last_level):
			pool.remove_at(pool.find(_last_level))
		level_id = pool[_rng.randi_range(0, pool.size() - 1)]
	_last_level = level_id
	return level_id


## Nivel de la ultima partida elegida aqui, o LevelLoader.NO_LEVEL si aun no hubo ninguna.
func get_last_level() -> int:
	return _last_level


## Niveles que pueden salir al azar: todos menos el de prueba.
static func get_random_pool() -> PackedInt32Array:
	var pool: PackedInt32Array = PackedInt32Array()
	for level_id: int in LevelLoader.get_level_count():
		if level_id != LevelLoader.LEVEL_TEST:
			pool.append(level_id)
	return pool


## Opciones del lobby, en orden. `include_test`: con el nivel de prueba al final.
static func get_choices(include_test: bool) -> PackedInt32Array:
	var choices: PackedInt32Array = PackedInt32Array([RANDOM])
	choices.append_array(get_random_pool())
	if include_test:
		choices.append(LevelLoader.LEVEL_TEST)
	return choices


## Verdadero si es "al azar" o un nivel que existe (el de prueba tambien: que se ensene o no en el
## lobby es cosa de cada proceso).
static func is_valid_choice(choice: int) -> bool:
	return choice == RANDOM or LevelLoader.has_level(choice)


## Opcion siguiente (`direction` > 0) o anterior a `choice`, dando la vuelta. Desde una que no esta
## en la lista (el nivel de prueba cuando no se ensena) se pasa a la primera o a la ultima.
static func step_choice(choice: int, direction: int, include_test: bool) -> int:
	var choices: PackedInt32Array = get_choices(include_test)
	var index: int = choices.find(choice)
	if index < 0:
		return choices[0] if direction > 0 else choices[choices.size() - 1]
	var step: int = 1 if direction > 0 else -1
	return choices[posmod(index + step, choices.size())]


## Nombre de una opcion para ensenar al jugador.
static func get_choice_name(choice: int) -> String:
	if choice == RANDOM:
		return RANDOM_NAME
	var level_name: String = LevelLoader.get_level_name(choice)
	return level_name if not level_name.is_empty() else "Nivel %d" % choice
