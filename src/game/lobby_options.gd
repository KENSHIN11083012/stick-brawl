class_name LobbyOptions
extends Node
## Lo que se elige en el lobby para la partida siguiente: el nivel (`level_choice`:
## LevelPicker.RANDOM o un numero de nivel) y si se juega con las habilidades de cada color
## (`abilities_enabled`; apagado es la opcion "sin habilidades"). Igual en todos los procesos:
##   - lo cambia solo el host (en la partida local, cualquiera de sus jugadores), y solo en el lobby,
##     con la peticion LOBBY_OPTIONS; la de un cliente se rechaza (DENIED) y no cambia nada;
##   - el host lo difunde con el evento LOBBY_OPTIONS (el valor entero en cada cambio) y todos, el
##     host incluido, lo aplican al recibirlo; quien entra despues lo recibe al entrar;
##   - al entrar en la sesion de otro, o al terminar una sesion de red, vuelve a "al azar" y con
##     habilidades.
## El nivel de verdad lo decide el host al empezar la partida (host_pick_level) y viaja, como
## siempre, en el evento de fase: los demas no eligen nada.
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
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.session_started.connect(_on_session_started)
	NetManager.session_ended.connect(_on_session_ended)


## Pide al host ese nivel (o LevelPicker.RANDOM). Solo se atiende si quien lo pide es el host.
func request_set_level_choice(choice: int) -> void:
	NetManager.send_request(
		Protocol.Request.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(choice, abilities_enabled),
	)


## Pide al host jugar con habilidades o sin ellas. Solo se atiende si quien lo pide es el host.
func request_set_abilities_enabled(enabled: bool) -> void:
	NetManager.send_request(
		Protocol.Request.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(level_choice, enabled),
	)


## Pide lo contrario de lo que hay ahora: con habilidades <-> sin habilidades.
func request_toggle_abilities() -> void:
	request_set_abilities_enabled(not abilities_enabled)


## Pide la opcion siguiente (`direction` > 0) o la anterior a la de ahora.
func request_step_level(direction: int) -> void:
	request_set_level_choice(LevelPicker.step_choice(level_choice, direction, include_test_level))


## (Host) Nivel de la partida que va a empezar, segun lo elegido: el nivel fijo, o uno al azar que
## no repite el de la partida anterior. Cada llamada cuenta como una partida: llamar solo cuando la
## partida empieza de verdad. En un cliente devuelve LevelLoader.NO_LEVEL.
func host_pick_level() -> int:
	if not NetManager.is_host():
		return LevelLoader.NO_LEVEL
	return _picker.pick(level_choice)


## Nombre de lo elegido, para ensenarlo: "Aleatorio" o el nombre del nivel.
func get_level_choice_name() -> String:
	return LevelPicker.get_choice_name(level_choice)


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


func _apply(choice: int, enabled: bool) -> void:
	if choice == level_choice and enabled == abilities_enabled:
		return
	level_choice = choice
	abilities_enabled = enabled
	changed.emit()


## (Host) Alguien pide cambiar las opciones. Solo vale la peticion del propio host, en el lobby.
func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.LOBBY_OPTIONS:
		return
	var wish: Protocol.LobbyOptionsData = Protocol.decode_lobby_options(data)
	if (
		not wish.valid or sender != NetManager.get_local_peer_id()
		or not MatchState.is_in_lobby() or not LevelPicker.is_valid_choice(wish.level_choice)
	):
		_denied_count += 1
		NetManager.send_event_to(sender, Protocol.Event.DENIED, PackedByteArray([kind & 0xFF]))
		return
	if wish.level_choice != level_choice or wish.abilities_enabled != abilities_enabled:
		NetManager.broadcast_event(
			Protocol.Event.LOBBY_OPTIONS,
			Protocol.encode_lobby_options(wish.level_choice, wish.abilities_enabled),
		)


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Event.LOBBY_OPTIONS:
		return
	var message: Protocol.LobbyOptionsData = Protocol.decode_lobby_options(data)
	if message.valid and LevelPicker.is_valid_choice(message.level_choice):
		_apply(message.level_choice, message.abilities_enabled)


## (Host) Un peer nuevo recibe lo elegido solo para el: los eventos anteriores no le llegaron.
func _on_peer_joined(peer_id: int) -> void:
	NetManager.send_event_to(
		peer_id,
		Protocol.Event.LOBBY_OPTIONS,
		Protocol.encode_lobby_options(level_choice, abilities_enabled),
	)


## Al entrar en la sesion de otro se empieza de cero: lo que eligio el host llega despues.
func _on_session_started(mode: int) -> void:
	if mode == NetManager.Mode.CLIENT:
		_apply(LevelPicker.RANDOM, true)


func _on_session_ended(_reason: StringName) -> void:
	_apply(LevelPicker.RANDOM, true)
