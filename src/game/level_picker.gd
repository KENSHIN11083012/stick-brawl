class_name LevelPicker
extends RefCounted
## Que nivel se juega en cada partida (y en cada ronda de una partida por rondas). En el lobby el
## anfitrion elige una LISTA de mapas (`theme`) y, dentro de ella, "automatico" o un nivel concreto
## (`choice`); ademas puede dejar temas FUERA (`excluded`, un bit por tema). Al empezar, pick() lo
## convierte en un numero de nivel de LevelLoader:
##   - un nivel concreto sale tal cual, siempre el mismo ("mapa concreto");
##   - con la lista THEME_ALL sale uno al azar entre todos los niveles de juego de los temas no
##     excluidos ("al azar entre todos");
##   - con un tema por lista sale uno al azar de ese tema ("al azar dentro de un tema"). Si ese tema
##     esta excluido, cuenta como THEME_ALL;
##   - con la lista THEME_ORDER salen todos los de los temas no excluidos uno detras de otro, por
##     numero, y al acabar se vuelve al primero ("orden fijo").
## Al azar, cada nivel de la lista tiene la misma probabilidad y nunca sale el mismo que la vez
## anterior. Si no queda ningun nivel (todo excluido), las exclusiones no cuentan.
## El azar es de esta instancia y con semilla: la misma semilla da siempre la misma serie. Solo elige
## el host; a los demas el nivel les llega en el evento de fase de partida.
##
## Las opciones de nivel de una lista van en este orden: automatico (RANDOM), sus niveles de juego
## por numero y, solo con el nivel de prueba a la vista (pruebas, --dev) y en las listas que lo
## contienen, el de prueba al final. Por defecto las funciones hablan del tema clasico (los 5
## niveles de siempre): quien quiera otra lista la pasa.

## Eleccion "automatico" (no es un numero de nivel): al azar o, en la lista THEME_ORDER, el que
## toque.
const RANDOM: int = -1
const RANDOM_NAME: String = "Aleatorio"
const ORDER_NAME: String = "En orden"
const EXCLUDED_NAME: String = "Fuera"
## Listas que no son un tema: todos los temas al azar y todos en orden.
const THEME_ALL: int = -1
const THEME_ORDER: int = -2
const THEME_ALL_NAME: String = "Todos"
const THEME_ORDER_NAME: String = "En orden"

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Nivel de la ultima partida elegida aqui, o LevelLoader.NO_LEVEL.
var _last_level: int = LevelLoader.NO_LEVEL


func _init(seed_value: int = 1) -> void:
	set_seed(seed_value)


## Reinicia el azar con esa semilla. No olvida el ultimo nivel jugado.
func set_seed(seed_value: int) -> void:
	_rng.seed = seed_value


## Nivel para la partida (o la ronda) que empieza ahora con esa eleccion del lobby. Una eleccion
## que no existe cuenta como "automatico".
func pick(choice: int, theme: int = LevelTheme.Id.CLASSIC, excluded: int = 0) -> int:
	var level_id: int = choice
	if choice == RANDOM or not LevelLoader.has_level(choice):
		var pool: PackedInt32Array = get_random_pool(theme, excluded)
		if theme == THEME_ORDER:
			level_id = get_next_in_order(pool, _last_level)
		else:
			if pool.size() > 1 and pool.has(_last_level):
				pool.remove_at(pool.find(_last_level))
			level_id = pool[_rng.randi_range(0, pool.size() - 1)]
	_last_level = level_id
	return level_id


## Nivel de la ultima partida elegida aqui, o LevelLoader.NO_LEVEL si aun no hubo ninguna.
func get_last_level() -> int:
	return _last_level


## El que va despues de `last` en `pool` (ordenada de menor a mayor), dando la vuelta; el primero si
## `last` no es un nivel o ya no queda ninguno mayor.
static func get_next_in_order(pool: PackedInt32Array, last: int) -> int:
	for level_id: int in pool:
		if level_id > last:
			return level_id
	return pool[0]


## Niveles que pueden salir en automatico con esa lista, de menor a mayor: los de juego del tema, o
## los de todos los temas no excluidos. Nunca el de prueba, y nunca vacia.
static func get_random_pool(
	theme: int = LevelTheme.Id.CLASSIC,
	excluded: int = 0,
) -> PackedInt32Array:
	if LevelTheme.is_valid(theme) and not is_excluded(theme, excluded):
		var levels: PackedInt32Array = LevelCatalog.get_theme_levels(theme)
		if not levels.is_empty():
			return levels
	var pool: PackedInt32Array = LevelCatalog.get_playable_ids(excluded)
	if pool.is_empty():
		pool = LevelCatalog.get_playable_ids()
	return pool


## Opciones de nivel del lobby para esa lista, en orden. `include_test`: con el nivel de prueba al
## final (solo en las listas que lo contienen: el tema clasico y las dos de todos los temas).
static func get_choices(include_test: bool, theme: int = LevelTheme.Id.CLASSIC) -> PackedInt32Array:
	var choices: PackedInt32Array = PackedInt32Array([RANDOM])
	choices.append_array(get_random_pool(theme))
	if include_test and (theme == LevelTheme.Id.CLASSIC or not LevelTheme.is_valid(theme)):
		choices.append(LevelLoader.LEVEL_TEST)
	return choices


## Verdadero si es "automatico" o un nivel que existe (el de prueba tambien: que se ensene o no en
## el lobby es cosa de cada proceso).
static func is_valid_choice(choice: int) -> bool:
	return choice == RANDOM or LevelLoader.has_level(choice)


## Opcion siguiente (`direction` > 0) o anterior a `choice` en esa lista, dando la vuelta. Desde una
## que no esta (el nivel de prueba cuando no se ensena, un nivel de otro tema) se pasa a la primera
## o a la ultima.
static func step_choice(
	choice: int,
	direction: int,
	include_test: bool,
	theme: int = LevelTheme.Id.CLASSIC,
) -> int:
	var choices: PackedInt32Array = get_choices(include_test, theme)
	var index: int = choices.find(choice)
	if index < 0:
		return choices[0] if direction > 0 else choices[choices.size() - 1]
	var step: int = 1 if direction > 0 else -1
	return choices[posmod(index + step, choices.size())]


## Nombre de una opcion de nivel para ensenar al jugador. En la lista THEME_ORDER el automatico es
## "En orden".
static func get_choice_name(choice: int, theme: int = LevelTheme.Id.CLASSIC) -> String:
	if choice == RANDOM:
		return ORDER_NAME if theme == THEME_ORDER else RANDOM_NAME
	var level_name: String = LevelLoader.get_level_name(choice)
	return level_name if not level_name.is_empty() else "Nivel %d" % choice

# --- Listas (temas) ---


## Listas que se pueden elegir, en orden: todos al azar, todos en orden y cada tema que tiene algun
## nivel de juego.
static func get_theme_choices() -> PackedInt32Array:
	var themes: PackedInt32Array = PackedInt32Array([THEME_ALL, THEME_ORDER])
	themes.append_array(LevelCatalog.get_themes_with_levels())
	return themes


## Verdadero si es THEME_ALL, THEME_ORDER o un tema que existe (tenga mapas o no).
static func is_valid_theme(theme: int) -> bool:
	return theme == THEME_ALL or theme == THEME_ORDER or LevelTheme.is_valid(theme)


## Lista siguiente (`direction` > 0) o anterior a `theme`, dando la vuelta.
static func step_theme(theme: int, direction: int) -> int:
	var themes: PackedInt32Array = get_theme_choices()
	var index: int = themes.find(theme)
	if index < 0:
		return themes[0] if direction > 0 else themes[themes.size() - 1]
	var step: int = 1 if direction > 0 else -1
	return themes[posmod(index + step, themes.size())]


## Nombre de una lista para ensenar al jugador.
static func get_theme_name(theme: int) -> String:
	if theme == THEME_ALL:
		return THEME_ALL_NAME
	if theme == THEME_ORDER:
		return THEME_ORDER_NAME
	return LevelTheme.get_display_name(theme)


## Verdadero si ese tema esta marcado en la mascara de temas excluidos.
static func is_excluded(theme: int, excluded: int) -> bool:
	return LevelTheme.is_valid(theme) and (excluded & (1 << theme)) != 0


## Mascara con todos los bits que puede llevar `excluded`.
static func get_theme_mask() -> int:
	return (1 << LevelTheme.COUNT) - 1


## Verdadero si un nivel elegido a mano pertenece a esa lista (cualquiera, en las de todos los
## temas).
static func is_in_theme(level_id: int, theme: int) -> bool:
	if not LevelTheme.is_valid(theme):
		return true
	return LevelTheme.get_of_level(level_id) == theme
