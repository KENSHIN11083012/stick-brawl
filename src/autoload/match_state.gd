extends Node
## Estado de la partida que comparten todos los procesos: fase, numero de ronda, nivel, hora de red a
## la que empieza la ronda y ganador. Son datos, sin reglas: quien decide los cambios es RoundFlow, en
## el host, y los anuncia con el evento MATCH_PHASE (el estado entero cada vez). Todos, el host
## incluido, lo cambian solo al aplicar ese evento. Dos excepciones, que no las decide nadie:
##   - de COUNTDOWN a PLAYING pasa cada proceso por su cuenta cuando su reloj de red llega a
##     `start_time_ms` (la hora viaja en el evento de COUNTDOWN): asi empiezan todos a la vez;
##   - al empezar o terminar una sesion de red, cada proceso vuelve a LOBBY.
##
##   LOBBY -> LOADING -> COUNTDOWN -> PLAYING -> ROUND_END -> (LOADING | MATCH_END) -> LOBBY

enum Phase {
	## Sin partida: se puede entrar y salir. Sin nivel y sin jugadores en el mundo.
	LOBBY,
	## Cada proceso carga el nivel de la ronda y avisa al host.
	LOADING,
	## Los jugadores ya estan en el nivel, con la entrada bloqueada hasta `start_time_ms`.
	COUNTDOWN,
	PLAYING,
	## La ronda termino (`winner_id`); los jugadores siguen en el nivel.
	ROUND_END,
	## La partida termino (`winner_id`); despues se vuelve a LOBBY.
	MATCH_END,
}

## Cambio la fase. Se emite despues de actualizar todos los datos.
signal phase_changed(phase: Phase, previous: Phase)
signal round_changed(round_number: int)
signal level_changed(level_id: int)
signal start_time_changed(start_time_ms: int)
signal winner_changed(winner_id: int)

const NO_LEVEL: int = -1
const NO_WINNER: int = -1
const PHASE_NAMES: PackedStringArray = [
	"LOBBY",
	"LOADING",
	"COUNTDOWN",
	"PLAYING",
	"ROUND_END",
	"MATCH_END",
]

var phase: Phase = Phase.LOBBY
## Ronda en curso dentro de la partida (la primera es la 1); 0 en el lobby.
var round_number: int = 0
## Nivel de la ronda (ver LevelLoader), o NO_LEVEL en el lobby.
var level_id: int = NO_LEVEL
## Hora de red (NetManager.now_ms) a la que la ronda pasa de COUNTDOWN a PLAYING.
var start_time_ms: int = 0
## Ganador de la ronda (en ROUND_END) o de la partida (en MATCH_END); NO_WINNER si no hay.
var winner_id: int = NO_WINNER
## Hora de red de este proceso al entrar en PLAYING por ultima vez (para medir el arranque).
var playing_since_ms: int = 0


func _ready() -> void:
	NetManager.event_received.connect(_on_event)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.session_started.connect(_on_session_started)
	NetManager.session_ended.connect(_on_session_ended)


func _physics_process(_delta: float) -> void:
	if phase != Phase.COUNTDOWN or not NetManager.clock.is_synced():
		return
	var now_ms: int = NetManager.now_ms()
	if now_ms >= start_time_ms:
		playing_since_ms = now_ms
		_apply(Phase.PLAYING, round_number, level_id, start_time_ms, winner_id)


## (Host) Anuncia a todos el estado de la partida. Solo lo llama RoundFlow.
func host_announce(
	new_phase: Phase,
	new_round: int,
	new_level_id: int,
	new_start_time_ms: int = 0,
	new_winner_id: int = NO_WINNER,
) -> void:
	if not NetManager.is_host():
		return
	NetManager.broadcast_event(
		Protocol.Event.MATCH_PHASE,
		Protocol.encode_match_phase(
			new_phase,
			new_round,
			new_level_id,
			new_winner_id,
			new_start_time_ms,
		),
	)


func is_in_lobby() -> bool:
	return phase == Phase.LOBBY


## Milisegundos de red que faltan para que empiece la ronda (0 fuera de COUNTDOWN).
func get_countdown_left_ms() -> int:
	if phase != Phase.COUNTDOWN:
		return 0
	return maxi(0, start_time_ms - NetManager.now_ms())


func get_phase_name() -> String:
	return PHASE_NAMES[int(phase)]


## El estado en texto, igual en todos los procesos si estan de acuerdo: "PLAYING/r1/l0".
func describe() -> String:
	return "%s/r%d/l%d" % [get_phase_name(), round_number, level_id]


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Event.MATCH_PHASE:
		return
	var message: Protocol.MatchPhase = Protocol.decode_match_phase(data)
	if message.valid:
		_apply(
			message.phase as Phase,
			message.round_number,
			message.level_id,
			message.start_time_ms,
			message.winner_id,
		)


## Sustituye el estado y avisa de lo que cambio; la fase, lo ultimo.
func _apply(
	new_phase: Phase,
	new_round: int,
	new_level_id: int,
	new_start_time_ms: int,
	new_winner_id: int,
) -> void:
	var previous: Phase = phase
	var round_differs: bool = new_round != round_number
	var level_differs: bool = new_level_id != level_id
	var start_differs: bool = new_start_time_ms != start_time_ms
	var winner_differs: bool = new_winner_id != winner_id
	phase = new_phase
	round_number = new_round
	level_id = new_level_id
	start_time_ms = new_start_time_ms
	winner_id = new_winner_id
	if round_differs:
		round_changed.emit(round_number)
	if level_differs:
		level_changed.emit(level_id)
	if start_differs:
		start_time_changed.emit(start_time_ms)
	if winner_differs:
		winner_changed.emit(winner_id)
	if phase != previous or round_differs:
		phase_changed.emit(phase, previous)


func _reset() -> void:
	_apply(Phase.LOBBY, 0, NO_LEVEL, 0, NO_WINNER)


## (Host) Un peer nuevo recibe el estado actual solo para el: los eventos anteriores no le llegaron.
func _on_peer_joined(peer_id: int) -> void:
	NetManager.send_event_to(
		peer_id,
		Protocol.Event.MATCH_PHASE,
		Protocol.encode_match_phase(phase, round_number, level_id, winner_id, start_time_ms),
	)


## Al entrar en la sesion de otro se empieza de cero: lo que dice el host llega despues.
func _on_session_started(mode: int) -> void:
	if mode == NetManager.Mode.CLIENT:
		_reset()


func _on_session_ended(_reason: StringName) -> void:
	_reset()
