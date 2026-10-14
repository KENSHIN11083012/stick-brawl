class_name LobbyOptions
extends Node
## Lo que se elige en el lobby para la partida siguiente: que mapas se juegan y si se juega con las
## habilidades de cada color (`abilities_enabled`; apagado es la opcion "sin habilidades").
## Los mapas se eligen con tres cosas (LevelPicker explica que sale de cada combinacion):
##   `theme_choice`      la lista: LevelPicker.THEME_ALL (todos, al azar; lo normal),
##                       LevelPicker.THEME_ORDER (todos, en orden) o un tema (LevelTheme.Id);
##   `level_choice`      dentro de la lista: LevelPicker.RANDOM (automatico) o un numero de nivel;
##   `excluded_themes`   temas que no entran en las listas de todos (un bit por tema).
## Igual en todos los procesos:
##   - lo cambia solo el host (en la partida local, cualquiera de sus jugadores), y solo en el lobby,
##     con la peticion LOBBY_OPTIONS; la de un cliente se rechaza (DENIED) y no cambia nada;
##   - el host lo difunde con el evento LOBBY_OPTIONS (el valor entero en cada cambio) y todos, el
##     host incluido, lo aplican al recibirlo; quien entra despues lo recibe al entrar;
##   - al entrar en la sesion de otro, o al terminar una sesion de red, vuelve a "todos, al azar",
##     sin temas excluidos y con habilidades.
## El nivel de verdad lo decide el host al empezar cada partida y cada ronda (host_pick_level) y
## viaja, como siempre, en el evento de fase: los demas no eligen nada.
##
## Argumentos:
##   --level-seed=N   semilla del azar de niveles (pruebas). Sin el, con --scenario vale --seed, y en
##                    el juego normal sale de la hora: cada vez una serie distinta.
##   --dev            el nivel de prueba aparece entre las opciones (con --scenario, tambien).

## Cambio la eleccion (en este proceso: al aplicar lo que dice el host).
signal changed

const SEED_ARG: String = "level-seed"

## Nivel elegido: LevelPicker.RANDOM o un numero de nivel. Solo se lee; se cambia con request_*.
var level_choice: int = LevelPicker.RANDOM
## Lista de mapas: LevelPicker.THEME_ALL, LevelPicker.THEME_ORDER o un tema (LevelTheme.Id). Solo se
## lee; se cambia con request_*.
var theme_choice: int = LevelPicker.THEME_ALL
## Temas que no entran en las listas de todos: bit N = tema N. Solo se lee; se cambia con request_*.
var excluded_themes: int = 0
## La partida se juega con las habilidades de cada color. Apagado, el boton de habilidad no hace
## nada en ningun proceso y el host rechaza los usos. Solo se lee; se cambia con request_*.
var abilities_enabled: bool = true
## El nivel de prueba aparece al recorrer las opciones en este proceso.
var include_test_level: bool = false

var _picker: LevelPicker = null
## (Host) Peticiones de cambio rechazadas: de un cliente, fuera del lobby o mal formadas.
var _denied_count: int = 0


func _init() -> void:
	name = "LobbyOptions"
	include_test_level = CmdArgs.has_flag("dev") or CmdArgs.has_flag("scenario")
	_picker = LevelPicker.new(_get_initial_seed())


func _ready() -> void:
	# El catalogo de mapas se lee aqui, al arrancar, y no a mitad de la carga de un nivel. Un mapa que
	# no entra (id repetido o fuera de su tema, archivo roto) se dice bien alto.
	for problem: String in LevelCatalog.get_load_problems():
		push_error("LevelCatalog: %s" % problem)
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.session_started.connect(_on_session_started)
	NetManager.session_ended.connect(_on_session_ended)


## Pide al host ese nivel (o LevelPicker.RANDOM). Solo se atiende si quien lo pide es el host.
func request_set_level_choice(choice: int) -> void:
	_request(choice, abilities_enabled, theme_choice, excluded_themes)


## Pide al host esa lista de mapas (LevelPicker.THEME_ALL, THEME_ORDER o un tema). Un nivel elegido
## a mano que no sea de la lista nueva vuelve a automatico.
func request_set_theme_choice(theme: int) -> void:
	var choice: int = level_choice
	if choice != LevelPicker.RANDOM and not LevelPicker.is_in_theme(choice, theme):
		choice = LevelPicker.RANDOM
	_request(choice, abilities_enabled, theme, excluded_themes)


## Pide al host dejar fuera (o volver a meter) un tema en las listas de todos.
func request_set_theme_excluded(theme: int, excluded: bool) -> void:
	if not LevelTheme.is_valid(theme):
		return
	var mask: int = excluded_themes & ~(1 << theme)
	if excluded:
		mask = excluded_themes | (1 << theme)
	_request(level_choice, abilities_enabled, theme_choice, mask)


## Pide al host jugar con habilidades o sin ellas. Solo se atiende si quien lo pide es el host.
func request_set_abilities_enabled(enabled: bool) -> void:
	_request(level_choice, enabled, theme_choice, excluded_themes)


## Pide lo contrario de lo que hay ahora: con habilidades <-> sin habilidades.
func request_toggle_abilities() -> void:
	request_set_abilities_enabled(not abilities_enabled)


## Pide la opcion de nivel siguiente (`direction` > 0) o la anterior a la de ahora, dentro de la
## lista elegida: automatico y sus niveles.
func request_step_level(direction: int) -> void:
	request_set_level_choice(
		LevelPicker.step_choice(level_choice, direction, include_test_level, theme_choice)
	)


## Pide la lista de mapas siguiente (`direction` > 0) o la anterior: todos, en orden y cada tema
## que tiene mapas.
func request_step_theme(direction: int) -> void:
	request_set_theme_choice(LevelPicker.step_theme(theme_choice, direction))


## Lo que hace la caja NIVEL de la sala: como request_step_level(1), pero con un tema por lista hay
## una opcion mas despues de su ultimo nivel, "fuera" (el tema queda excluido de las listas de
## todos), y la siguiente lo vuelve a meter y deja el nivel en automatico.
func request_step_map() -> void:
	if not LevelTheme.is_valid(theme_choice):
		request_step_level(1)
		return
	var bit: int = 1 << theme_choice
	if is_theme_excluded(theme_choice):
		_request(LevelPicker.RANDOM, abilities_enabled, theme_choice, excluded_themes & ~bit)
		return
	var choices: PackedInt32Array = LevelPicker.get_choices(include_test_level, theme_choice)
	if level_choice == choices[choices.size() - 1]:
		_request(LevelPicker.RANDOM, abilities_enabled, theme_choice, excluded_themes | bit)
	else:
		request_step_level(1)


## (Host) Nivel de la partida (o de la ronda) que va a empezar, segun lo elegido: el nivel fijo, el
## siguiente de la lista en orden, o uno al azar que no repite el anterior. Cada llamada cuenta
## como una partida jugada: llamar solo cuando empieza de verdad. En un cliente devuelve
## LevelLoader.NO_LEVEL.
func host_pick_level() -> int:
	if not NetManager.is_host():
		return LevelLoader.NO_LEVEL
	return _picker.pick(level_choice, theme_choice, excluded_themes)


## Verdadero si ese tema esta fuera de las listas de todos.
func is_theme_excluded(theme: int) -> bool:
	return LevelPicker.is_excluded(theme, excluded_themes)


## Nombre de lo elegido dentro de la lista, para ensenarlo: "Aleatorio", "En orden", el nombre del
## nivel o, si la lista es un tema excluido, "Fuera".
func get_level_choice_name() -> String:
	if is_theme_excluded(theme_choice):
		return LevelPicker.EXCLUDED_NAME
	return LevelPicker.get_choice_name(level_choice, theme_choice)


## Nombre de la lista de mapas elegida: "Todos", "En orden" o el nombre del tema.
func get_theme_choice_name() -> String:
	return LevelPicker.get_theme_name(theme_choice)


## Reinicia el azar de niveles con esa semilla (pruebas).
func set_seed(seed_value: int) -> void:
	_picker.set_seed(seed_value)


## (Host) Peticiones de cambio rechazadas en este proceso.
func get_denied_count() -> int:
	return _denied_count


func _get_initial_seed() -> int:
	if CmdArgs.has_flag(SEED_ARG):
		return CmdArgs.get_int(SEED_ARG, 1)
	if CmdArgs.has_flag("scenario"):
		return CmdArgs.get_int("seed", 1)
	# Sin semilla pedida, la hora: cada arranque da una serie distinta.
	return hash([Time.get_unix_time_from_system(), Time.get_ticks_usec()])


func _request(choice: int, enabled: bool, theme: int, excluded: int) -> void:
	NetManager.send_request(
		Protocol.Request.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(choice, enabled, theme, excluded),
	)


## Verdadero si el mensaje dice algo que existe: nivel, lista y temas.
static func _is_valid(message: Protocol.LobbyOptionsData) -> bool:
	return (
		message.valid and LevelPicker.is_valid_choice(message.level_choice)
		and LevelPicker.is_valid_theme(message.theme_choice)
		and (message.excluded_themes & ~LevelPicker.get_theme_mask()) == 0
	)


func _is_current(message: Protocol.LobbyOptionsData) -> bool:
	return (
		message.level_choice == level_choice and message.abilities_enabled == abilities_enabled
		and message.theme_choice == theme_choice and message.excluded_themes == excluded_themes
	)


func _apply(choice: int, enabled: bool, theme: int, excluded: int) -> void:
	if (
		choice == level_choice and enabled == abilities_enabled
		and theme == theme_choice and excluded == excluded_themes
	):
		return
	level_choice = choice
	abilities_enabled = enabled
	theme_choice = theme
	excluded_themes = excluded
	changed.emit()


## (Host) Alguien pide cambiar las opciones. Solo vale la peticion del propio host, en el lobby.
func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.LOBBY_OPTIONS:
		return
	var wish: Protocol.LobbyOptionsData = Protocol.decode_lobby_options(data)
	if (
		not _is_valid(wish) or sender != NetManager.get_local_peer_id()
		or not MatchState.is_in_lobby()
	):
		_denied_count += 1
		NetManager.send_event_to(sender, Protocol.Event.DENIED, PackedByteArray([kind & 0xFF]))
		return
	if not _is_current(wish):
		NetManager.broadcast_event(
			Protocol.Event.LOBBY_OPTIONS,
			Protocol.encode_lobby_options(
				wish.level_choice,
				wish.abilities_enabled,
				wish.theme_choice,
				wish.excluded_themes,
			),
		)


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Event.LOBBY_OPTIONS:
		return
	var message: Protocol.LobbyOptionsData = Protocol.decode_lobby_options(data)
	if _is_valid(message):
		_apply(
			message.level_choice,
			message.abilities_enabled,
			message.theme_choice,
			message.excluded_themes,
		)


## (Host) Un peer nuevo recibe lo elegido solo para el: los eventos anteriores no le llegaron.
func _on_peer_joined(peer_id: int) -> void:
	NetManager.send_event_to(
		peer_id,
		Protocol.Event.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(
			level_choice,
			abilities_enabled,
			theme_choice,
			excluded_themes,
		),
	)


## Al entrar en la sesion de otro se empieza de cero: lo que eligio el host llega despues.
func _on_session_started(mode: int) -> void:
	if mode == NetManager.Mode.CLIENT:
		_apply(LevelPicker.RANDOM, true, LevelPicker.THEME_ALL, 0)


func _on_session_ended(_reason: StringName) -> void:
	_apply(LevelPicker.RANDOM, true, LevelPicker.THEME_ALL, 0)
