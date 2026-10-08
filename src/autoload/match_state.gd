extends Node
## Estado de la partida que comparten todos los procesos: fase, numero de ronda, nivel, hora de red a
## la que empieza la ronda y ganador. Son datos, sin reglas: quien decide los cambios es RoundFlow, en
## el host, y los anuncia con el evento MATCH_PHASE (el estado entero cada vez). Todos, el host
## incluido, lo cambian solo al aplicar ese evento. Dos excepciones, que no las decide nadie:
##   - de COUNTDOWN a PLAYING pasa cada proceso por su cuenta cuando su reloj de red llega a
##     `start_time_ms` (la hora viaja en el evento de COUNTDOWN): asi empiezan todos a la vez;
##   - al empezar o terminar una sesion de red, cada proceso vuelve a LOBBY.
##
## Tambien guarda el % de dano de cada jugador (en decimas, para que las sumas sean exactas). Lo
## escribe solo el host, y siempre con valores absolutos: llega en el evento que confirma un golpe
## (HIT_COMMIT) o en PLAYER_PERCENT (host_set_percent). Cada aparicion de un jugador (SPAWN_PLAYER)
## lo deja en 0 en todos los procesos, y al volver a LOBBY se borran todos. Aqui no hay reglas: quien
## decide cuanto dano hace un golpe es CombatAuthority.
##
## Y las vidas y el reloj de la ronda (4f), tambien sin reglas (las lleva MatchReferee, en el host):
##   - MATCH_STOCKS trae el estado entero: quien juega la ronda, con cuantas vidas se empieza, las
##     que le quedan a cada uno, el limite de tiempo y, si el reloj ya se paro, a que hora;
##   - KO trae las vidas ABSOLUTAS que le quedan a la victima, a quien se acredita y donde fue;
##   - INVINCIBLE dice hasta que hora de red es invencible una vida recien aparecida.
## El tiempo que queda no viaja: sale de `start_time_ms` (la misma hora en todos) y del reloj de red
## de cada proceso. Al volver a LOBBY se borra todo.
##
## Y quien lleva la corona (4g): el ganador de la partida anterior (`crown_player_id`, o NO_WINNER).
## La fija el host con el evento CROWN al acabar cada partida y la quita si ese jugador se va; no se
## borra al volver al lobby (ahi es donde se luce), solo al empezar o terminar una sesion.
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
## Cambio el % de dano de un jugador (valor absoluto).
signal percent_changed(player_id: int, percent: float)
## Cambiaron las vidas de un jugador (valor absoluto).
signal stocks_changed(player_id: int, stocks: int)
## Llego el estado entero de vidas y reloj (MATCH_STOCKS): quien juega, limite de tiempo, reloj.
signal rules_changed
## El host decidio un KO. MatchState ya tiene las vidas nuevas.
signal player_ko(ko: Protocol.KoEvent)
## Un jugador pasa a ser invencible hasta `until_ms` (hora de red; 0 = deja de serlo).
signal invincibility_changed(player_id: int, until_ms: int)
## Cambio quien lleva la corona (NO_WINNER = nadie).
signal crown_changed(player_id: int)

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

## Vidas con las que empezo cada jugador la ronda en curso (0 = aun no se han repartido).
var stocks_per_player: int = 0
## Limite de tiempo de la ronda en ms de red; 0 = sin limite.
var time_limit_ms: int = 0
## Hora de red a la que se paro el reloj de la ronda (fin por vidas o por tiempo); 0 = corre.
var clock_stop_ms: int = 0
## Ultimo KO decidido por el host en esta ronda, o null.
var last_ko: Protocol.KoEvent = null
## KOs decididos desde que empezo la ronda.
var ko_count: int = 0
## Jugador que lleva la corona: el ganador de la partida anterior, o NO_WINNER.
var crown_player_id: int = NO_WINNER

## % de dano de cada jugador, en decimas (25.0 % = 250). Indice = player_id.
var _percent_tenths: PackedInt32Array = PackedInt32Array()
## Vidas que le quedan a cada jugador. Indice = player_id.
var _stocks: PackedInt32Array = PackedInt32Array()
## Un bit por player_id: juega la ronda en curso.
var _in_match_mask: int = 0
## KOs acreditados a cada jugador en la ronda en curso.
var _ko_credits: PackedInt32Array = PackedInt32Array()
## Hora de red hasta la que es invencible cada jugador, y la vida a la que se refiere.
var _invincible_until_ms: PackedInt64Array = PackedInt64Array()
var _invincible_life: PackedInt32Array = PackedInt32Array()


func _ready() -> void:
	_percent_tenths.resize(Protocol.MAX_PLAYERS)
	_stocks.resize(Protocol.MAX_PLAYERS)
	_ko_credits.resize(Protocol.MAX_PLAYERS)
	_invincible_until_ms.resize(Protocol.MAX_PLAYERS)
	_invincible_life.resize(Protocol.MAX_PLAYERS)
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


## % de dano del jugador (0 si no esta en juego).
func get_percent(player_id: int) -> float:
	return Protocol.tenths_to_percent(get_percent_tenths(player_id))


## El mismo % en decimas, como numero entero: es el valor que viaja y el que se compara.
func get_percent_tenths(player_id: int) -> int:
	if player_id < 0 or player_id >= Protocol.MAX_PLAYERS:
		return 0
	return _percent_tenths[player_id]


## (Host) Fija el % de un jugador y lo anuncia a todos. Fuera de un golpe: pruebas, y mas adelante
## las reglas que lo necesiten. El % de una vida nueva no hace falta fijarlo: empieza en 0 sola.
func host_set_percent(player_id: int, percent: float) -> void:
	if not NetManager.is_host() or player_id < 0 or player_id >= Protocol.MAX_PLAYERS:
		return
	NetManager.broadcast_event(
		Protocol.Event.PLAYER_PERCENT,
		Protocol.encode_player_percent(player_id, Protocol.percent_to_tenths(percent)),
	)


## Los % de los jugadores del registro en texto, igual en todos los procesos si estan de acuerdo:
## "0:25.0 1:0.0".
func describe_percents() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in PlayerRegistry.get_player_ids():
		parts.append("%d:%.1f" % [player_id, get_percent(player_id)])
	return " ".join(parts)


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
	match kind:
		Protocol.Event.MATCH_PHASE:
			var message: Protocol.MatchPhase = Protocol.decode_match_phase(data)
			if message.valid:
				_apply(
					message.phase as Phase,
					message.round_number,
					message.level_id,
					message.start_time_ms,
					message.winner_id,
				)
		Protocol.Event.HIT_COMMIT:
			# Solo un golpe confirmado como HIT cambia el %; los demas resultados lo dejan igual.
			var commit: Protocol.HitCommit = Protocol.decode_hit_commit(data)
			if commit.valid and commit.result == Protocol.HitResult.HIT:
				_set_percent_tenths(commit.victim_id, commit.percent_tenths)
		Protocol.Event.PLAYER_PERCENT:
			var value: Protocol.PlayerValue = Protocol.decode_player_percent(data)
			if value.valid:
				_set_percent_tenths(value.player_id, value.value)
		Protocol.Event.SPAWN_PLAYER:
			# Cada vida empieza sin dano.
			var spawn: Protocol.SpawnPlayer = Protocol.decode_spawn_player(data)
			if spawn.valid:
				_set_percent_tenths(spawn.player_id, 0)
				# Ni es invencible, salvo que el host lo diga despues (INVINCIBLE).
				_set_invincible(spawn.player_id, spawn.life_id, 0)
		Protocol.Event.MATCH_STOCKS:
			var state: Protocol.MatchStocks = Protocol.decode_match_stocks(data)
			if state.valid:
				_apply_stocks(state)
		Protocol.Event.KO:
			var ko: Protocol.KoEvent = Protocol.decode_ko_event(data)
			if ko.valid:
				_apply_ko(ko)
		Protocol.Event.INVINCIBLE:
			var shield: Protocol.Invincible = Protocol.decode_invincible(data)
			if shield.valid:
				_set_invincible(shield.player_id, shield.life_id, shield.until_ms)
		Protocol.Event.CROWN:
			var holder: Protocol.PlayerName = Protocol.decode_crown(data)
			if holder.valid:
				_set_crown(holder.player_id)


func _set_percent_tenths(player_id: int, tenths: int) -> void:
	if _percent_tenths[player_id] == tenths:
		return
	_percent_tenths[player_id] = tenths
	percent_changed.emit(player_id, Protocol.tenths_to_percent(tenths))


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
	if phase == Phase.LOBBY:
		# Sin partida no hay dano que recordar.
		for player_id: int in Protocol.MAX_PLAYERS:
			_set_percent_tenths(player_id, 0)
		# Ni vidas, ni reloj, ni invencibles.
		_apply_stocks(Protocol.MatchStocks.new())
	elif phase == Phase.LOADING and previous != Phase.LOADING:
		# Otra ronda: las vidas se reparten de nuevo (MATCH_STOCKS, antes de la cuenta atras).
		_apply_stocks(Protocol.MatchStocks.new())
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
	# La corona es de la sesion: con otra sesion (o sin ninguna) no la lleva nadie.
	_set_crown(NO_WINNER)


## (Host) Un peer nuevo recibe el estado actual solo para el: los eventos anteriores no le llegaron.
func _on_peer_joined(peer_id: int) -> void:
	NetManager.send_event_to(
		peer_id,
		Protocol.Event.MATCH_PHASE,
		Protocol.encode_match_phase(phase, round_number, level_id, winner_id, start_time_ms),
	)
	NetManager.send_event_to(peer_id, Protocol.Event.CROWN, Protocol.encode_crown(crown_player_id))


## Al entrar en la sesion de otro se empieza de cero: lo que dice el host llega despues.
func _on_session_started(mode: int) -> void:
	if mode == NetManager.Mode.CLIENT:
		_reset()


func _on_session_ended(_reason: StringName) -> void:
	_reset()

# --- Vidas, reloj e invencibilidad (4f) ---


## (Host) Anuncia a todos el estado entero de vidas y reloj. Solo lo llama MatchReferee.
func host_announce_stocks(state: Protocol.MatchStocks) -> void:
	if NetManager.is_host():
		NetManager.broadcast_event(Protocol.Event.MATCH_STOCKS, Protocol.encode_match_stocks(state))


## (Host) Anuncia un KO ya decidido, con las vidas absolutas de la victima. Solo MatchReferee.
func host_announce_ko(ko: Protocol.KoEvent) -> void:
	if NetManager.is_host():
		NetManager.broadcast_event(Protocol.Event.KO, Protocol.encode_ko_event(ko))


## (Host) Anuncia que esa vida de un jugador es invencible hasta `until_ms`. Solo MatchReferee.
func host_announce_invincible(player_id: int, life_id: int, until_ms: int) -> void:
	if NetManager.is_host():
		NetManager.broadcast_event(
			Protocol.Event.INVINCIBLE,
			Protocol.encode_invincible(player_id, life_id, until_ms),
		)


## Vidas que le quedan al jugador (0 si no juega la ronda).
func get_stocks(player_id: int) -> int:
	if player_id < 0 or player_id >= Protocol.MAX_PLAYERS:
		return 0
	return _stocks[player_id]


## Las vidas de los cuatro player_id (copia).
func get_all_stocks() -> PackedInt32Array:
	return _stocks.duplicate()


## Los % de los cuatro player_id, en decimas (copia).
func get_all_percent_tenths() -> PackedInt32Array:
	return _percent_tenths.duplicate()


func get_in_match_mask() -> int:
	return _in_match_mask


## Verdadero si el jugador juega la ronda en curso (le queden vidas o no).
func is_in_match(player_id: int) -> bool:
	if player_id < 0 or player_id >= Protocol.MAX_PLAYERS:
		return false
	return _in_match_mask & (1 << player_id) != 0


## Verdadero si juega la ronda y ya no le quedan vidas: no reaparece hasta la siguiente.
func is_eliminated(player_id: int) -> bool:
	return is_in_match(player_id) and _stocks[player_id] <= 0


## Jugadores de la ronda a los que les quedan vidas, en orden.
func get_alive_ids() -> PackedInt32Array:
	return MatchRules.get_alive(_stocks, _in_match_mask)


## KOs acreditados al jugador en la ronda en curso.
func get_ko_credits(player_id: int) -> int:
	if player_id < 0 or player_id >= Protocol.MAX_PLAYERS:
		return 0
	return _ko_credits[player_id]


## Ms que le quedan al reloj de la ronda, o -1 si no hay limite. En el lobby, la carga y la cuenta
## atras esta entero; al acabar la ronda se queda parado donde estaba.
func get_time_left_ms() -> int:
	if phase == Phase.LOBBY or phase == Phase.LOADING or phase == Phase.COUNTDOWN:
		return MatchRules.get_time_left_ms(time_limit_ms, 0, 0)
	return MatchRules.get_time_left_ms(
		time_limit_ms,
		start_time_ms,
		NetManager.now_ms(),
		clock_stop_ms,
	)


## Verdadero si el jugador es invencible a la hora de red `now_ms`.
func is_invincible(player_id: int, now_ms: int) -> bool:
	if player_id < 0 or player_id >= Protocol.MAX_PLAYERS:
		return false
	return now_ms < _invincible_until_ms[player_id]


## Hora de red hasta la que es invencible el jugador (0 = no lo es).
func get_invincible_until_ms(player_id: int) -> int:
	if player_id < 0 or player_id >= Protocol.MAX_PLAYERS:
		return 0
	return _invincible_until_ms[player_id]


## Vida del jugador a la que se refiere su invencibilidad.
func get_invincible_life(player_id: int) -> int:
	if player_id < 0 or player_id >= Protocol.MAX_PLAYERS:
		return 0
	return _invincible_life[player_id]


## Las vidas de los jugadores de la ronda en texto, igual en todos los procesos si estan de
## acuerdo: "0:3 1:2". Un jugador que se fue a mitad no sale.
func describe_stocks() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in Protocol.MAX_PLAYERS:
		if is_in_match(player_id):
			parts.append("%d:%d" % [player_id, _stocks[player_id]])
	return " ".join(parts)


## Sustituye el estado de vidas y reloj. Con una ronda nueva (o sin ronda: mascara vacia) se olvidan
## tambien los KO y las invencibilidades de la anterior. Primero se cambia todo y despues se avisa:
## quien escucha cualquiera de las senales encuentra ya el estado entero.
func _apply_stocks(state: Protocol.MatchStocks) -> void:
	var restart: bool = state.in_match_mask == 0 or _in_match_mask == 0
	_in_match_mask = state.in_match_mask
	stocks_per_player = state.stocks_per_player
	time_limit_ms = state.time_limit_s * 1000
	clock_stop_ms = state.clock_stop_ms
	var changed: PackedInt32Array = PackedInt32Array()
	for player_id: int in Protocol.MAX_PLAYERS:
		if _stocks[player_id] != state.stocks[player_id]:
			_stocks[player_id] = state.stocks[player_id]
			changed.append(player_id)
	if restart:
		last_ko = null
		ko_count = 0
		_ko_credits.fill(0)
		for player_id: int in Protocol.MAX_PLAYERS:
			_set_invincible(player_id, 0, 0)
	for player_id: int in changed:
		stocks_changed.emit(player_id, _stocks[player_id])
	rules_changed.emit()


func _apply_ko(ko: Protocol.KoEvent) -> void:
	last_ko = ko
	ko_count += 1
	if ko.attacker_id >= 0:
		_ko_credits[ko.attacker_id] += 1
	_set_stocks(ko.victim_id, ko.stocks_left)
	player_ko.emit(ko)


func _set_stocks(player_id: int, stocks: int) -> void:
	if _stocks[player_id] == stocks:
		return
	_stocks[player_id] = stocks
	stocks_changed.emit(player_id, stocks)


func _set_invincible(player_id: int, life_id: int, until_ms: int) -> void:
	if _invincible_until_ms[player_id] == until_ms and _invincible_life[player_id] == life_id:
		return
	_invincible_until_ms[player_id] = until_ms
	_invincible_life[player_id] = life_id
	invincibility_changed.emit(player_id, until_ms)

# --- Corona (4g) ---


## (Host) Anuncia quien lleva la corona (NO_WINNER = nadie). Solo lo llama MatchReferee.
func host_announce_crown(player_id: int) -> void:
	if NetManager.is_host():
		NetManager.broadcast_event(Protocol.Event.CROWN, Protocol.encode_crown(player_id))


## Verdadero si ese jugador lleva la corona.
func has_crown(player_id: int) -> bool:
	return player_id >= 0 and player_id == crown_player_id


func _set_crown(player_id: int) -> void:
	if crown_player_id == player_id:
		return
	crown_player_id = player_id
	crown_changed.emit(player_id)
