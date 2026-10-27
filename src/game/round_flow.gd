class_name RoundFlow
extends Node
## Unica maquina de fases de la partida. Solo trabaja en el host (y en la partida local, que es su
## propio host): decide cada cambio de fase y lo anuncia con MatchState.host_announce; los demas
## procesos solo aplican lo anunciado. Todos los cambios salen de _physics_process o de una llamada
## de fuera (nunca desde dentro del reparto de un evento).
##
##   LOBBY      host_start_match(): hacen falta min_players jugadores y que todos esten listos
##                                                            -> LOADING (ronda 1)
##   LOADING    todos avisaron "nivel cargado", o pasaron LOAD_TIMEOUT_MS (a quien falte se le echa
##              de la sesion con el motivo load_timeout)      -> COUNTDOWN
##   COUNTDOWN  aparecen los jugadores; la ronda empieza a la hora de red now + COUNTDOWN_MS
##              (lo aplica cada proceso con su reloj: MatchState) -> PLAYING
##   PLAYING    host_end_round(ganador)                       -> ROUND_END
##   ROUND_END  a los round_end_ms: otra ronda (LOADING) o, si era la ultima, MATCH_END
##   MATCH_END  a los match_end_ms                            -> LOBBY (nadie queda "listo"), o con
##              `chain_matches` la partida siguiente en otro nivel (LOADING, ronda 1)
##
## Partidas y rondas. Una partida son `rounds_per_match` rondas (1 por defecto: el modo por rondas
## queda fuera de v1); cada ronda carga un nivel, hace aparecer a todos y se juega hasta que alguien
## llama a host_end_round. El nivel de la primera ronda lo da quien empieza la partida; el de las
## siguientes, la funcion `next_level` que se pase a host_start_match (lo normal: la regla elegida
## en el lobby, LobbyOptions.host_pick_level) o, sin ella, el siguiente de la lista de escenas.
## Este nodo no sabe quien gana: se lo
## dicen. host_end_round(ganador o -1) cierra la ronda; host_end_match(ganador o -1) cierra la
## partida ya, este como este. El ganador que se anuncia en MATCH_END es el de la ultima ronda, o el
## que se pase a host_end_match. Las reglas (vidas, tiempo: Fase 4) llaman a esas dos funciones.
##
## Partidas encadenadas (sub-fase P10, `chain_matches`, lo enciende Main al jugar): al acabar una partida no
## se vuelve a la sala: empieza otra en el nivel siguiente (el de la regla del lobby) con los mismos
## jugadores, y cada uno aparece en el punto de aparicion libre mas cerca de donde quedo (su sitio a lo
## ancho del nivel, llevado al nuevo: get_carried_spawn). Solo se vuelve a la sala si no quedan jugadores
## suficientes o si se pide (host_end_match con `to_lobby`, lo que hace "Salir al lobby").
##
## Mientras la fase no es LOBBY no entra nadie: el registro rechaza las altas y NetManager despide a
## quien se conecte (match_in_progress). Si un cliente se va a mitad, sus jugadores desaparecen y la
## partida sigue; si no queda ningun jugador, se vuelve a LOBBY.

## El host no empezo la partida: `reason` es una de las constantes REFUSED_*.
signal start_refused(reason: StringName)
## (Host) La ronda va a empezar: se emite justo antes de anunciar COUNTDOWN y de hacer aparecer a
## los jugadores, desde el tick de este nodo. Quien lleve las reglas reparte ahi las vidas.
signal round_starting(round_number: int)

const COUNTDOWN_MS: int = 3000
const LOAD_TIMEOUT_MS: int = 10000
const DEFAULT_MIN_PLAYERS: int = 2
const REFUSED_NOT_HOST: StringName = &"not_host"
const REFUSED_NOT_IN_LOBBY: StringName = &"not_in_lobby"
const REFUSED_FEW_PLAYERS: StringName = &"few_players"
const REFUSED_NOT_READY: StringName = &"not_ready"
const REFUSED_NO_LEVEL: StringName = &"no_level"

## Jugadores que hacen falta para empezar. Bajarlo a 1 es solo para pruebas (--quick, escenarios).
var min_players: int = DEFAULT_MIN_PLAYERS
## Para empezar hace falta que todos esten "listos". El vestibulo jugable (ArenaLobby) lo apaga: ahi
## quien esta dentro de la sala ya cuenta como listo.
var require_ready: bool = true
var rounds_per_match: int = 1
## Al acabar una partida empieza la siguiente en otro nivel, sin volver a la sala (P10).
var chain_matches: bool = false
## Lo que dura ROUND_END y MATCH_END (ms de red). Solo cuenta el valor del host.
var round_end_ms: int = 3000
var match_end_ms: int = 3000

## Peers que ya avisaron de que tienen cargado el nivel de la ronda en curso.
var _loaded_peers: Dictionary[int, bool] = { }
var _loading_since_ms: int = 0
var _deadline_ms: int = 0
var _first_level: int = LevelLoader.LEVEL_TEST
## Quien dice el nivel de las rondas siguientes a la primera (`() -> int`); sin ella, rotan por
## orden los de la lista de escenas (LevelLoader.get_round_level).
var _next_level: Callable = Callable()
var _match_winner: int = MatchState.NO_WINNER
## Cuenta las apariciones decididas aqui: reparte los puntos de aparicion por turnos.
var _spawn_turn: int = 1
var _kicked_for_loading: int = 0
var _ignored_reports: int = 0
## Partida cerrada pidiendo volver a la sala: no se encadena la siguiente.
var _force_lobby: bool = false
## Donde quedo cada jugador al acabar la partida anterior (parte del ancho del nivel, 0..1): de ahi sale
## su punto de aparicion en la partida encadenada. Se vacia al hacerles aparecer.
var _carried: Dictionary[int, float] = { }
## Partidas encadenadas hasta ahora (para las pruebas).
var chained_matches: int = 0

@onready var _spawner: SpawnManager = get_node("../SpawnManager") as SpawnManager
@onready var _loader: LevelLoader = get_node("../LevelLoader") as LevelLoader


func _ready() -> void:
	NetManager.request_received.connect(_on_request)
	NetManager.session_started.connect(_on_session_started)
	MatchState.phase_changed.connect(_on_phase_changed)
	_spawner.respawn_requested.connect(_on_respawn_requested)


func _physics_process(_delta: float) -> void:
	if not NetManager.is_host() or MatchState.phase == MatchState.Phase.LOBBY:
		return
	if PlayerRegistry.get_player_count() == 0:
		# No queda nadie que juegue: la partida no tiene sentido.
		_enter_lobby()
		return
	var now_ms: int = NetManager.now_ms()
	match MatchState.phase:
		MatchState.Phase.LOADING:
			_step_loading(now_ms)
		MatchState.Phase.ROUND_END:
			if now_ms >= _deadline_ms:
				if MatchState.round_number >= rounds_per_match:
					_announce_match_end(now_ms)
				else:
					_begin_loading(MatchState.round_number + 1)
		MatchState.Phase.MATCH_END:
			if now_ms >= _deadline_ms:
				if _can_chain():
					_chain_next_match()
				else:
					_enter_lobby()

# --- Lo que puede pedir quien lleva las reglas (solo en el host) ---


## Motivo por el que ahora no se puede empezar una partida (REFUSED_*), o &"" si se puede.
func get_start_problem(level_id: int = LevelLoader.LEVEL_TEST) -> StringName:
	if not NetManager.is_host():
		return REFUSED_NOT_HOST
	if MatchState.phase != MatchState.Phase.LOBBY:
		return REFUSED_NOT_IN_LOBBY
	if not LevelLoader.has_level(level_id):
		return REFUSED_NO_LEVEL
	if PlayerRegistry.get_player_count() < maxi(min_players, 1):
		return REFUSED_FEW_PLAYERS
	if require_ready and not PlayerRegistry.are_all_ready():
		return REFUSED_NOT_READY
	return &""


func can_start_match(level_id: int = LevelLoader.LEVEL_TEST) -> bool:
	return get_start_problem(level_id).is_empty()


## (Host) Empieza una partida en el nivel `level_id`. Devuelve false (y emite start_refused) si no
## se puede: no se esta en LOBBY, faltan jugadores, alguno no esta listo o el nivel no existe.
## `next_level` (`() -> int`), si se pasa, dice el nivel de cada ronda siguiente en el momento de
## cargarla; si devuelve uno que no existe, se repite el de la ronda anterior.
func host_start_match(
	level_id: int = LevelLoader.LEVEL_TEST,
	next_level: Callable = Callable(),
) -> bool:
	var problem: StringName = get_start_problem(level_id)
	if not problem.is_empty():
		start_refused.emit(problem)
		return false
	_first_level = level_id
	_next_level = next_level
	_match_winner = MatchState.NO_WINNER
	_spawn_turn = 1
	_begin_loading(1)
	return true


## (Host) Cierra la ronda que se esta jugando. `winner_player_id`: quien la gano, o -1 (nadie).
## Devuelve false si no se esta en PLAYING.
func host_end_round(winner_player_id: int = MatchState.NO_WINNER) -> bool:
	if not NetManager.is_host() or MatchState.phase != MatchState.Phase.PLAYING:
		return false
	_match_winner = winner_player_id
	_deadline_ms = NetManager.now_ms() + round_end_ms
	MatchState.host_announce(
		MatchState.Phase.ROUND_END,
		MatchState.round_number,
		MatchState.level_id,
		MatchState.start_time_ms,
		winner_player_id,
	)
	return true


## (Host) Cierra la partida ya, queden las rondas que queden. `winner_player_id`: quien la gano, o
## -1 (nadie). `to_lobby`: despues se vuelve a la sala aunque `chain_matches` este encendido. Devuelve
## false si no hay partida en marcha o ya estaba cerrada.
func host_end_match(winner_player_id: int = MatchState.NO_WINNER, to_lobby: bool = false) -> bool:
	var phase: int = MatchState.phase
	if (
		not NetManager.is_host() or phase == MatchState.Phase.LOBBY
		or phase == MatchState.Phase.MATCH_END
	):
		return false
	_force_lobby = to_lobby
	_match_winner = winner_player_id
	_announce_match_end(NetManager.now_ms())
	return true


## (Host) Vuelve a empezar la ronda en curso en el mismo nivel ("Reiniciar ronda" del menu de la
## partida): se anuncia LOADING otra vez con la misma ronda y el mismo nivel, y de ahi sigue el camino
## de siempre (nivel recargado, mundo vacio, cuenta atras, todos al 0 % y con las vidas completas).
## Devuelve false si no se esta en COUNTDOWN, PLAYING o ROUND_END.
func host_restart_round() -> bool:
	var phase: int = MatchState.phase
	var in_round: bool = (
		phase == MatchState.Phase.COUNTDOWN or phase == MatchState.Phase.PLAYING
		or phase == MatchState.Phase.ROUND_END
	)
	if not NetManager.is_host() or not in_round:
		return false
	_loaded_peers.clear()
	_loading_since_ms = NetManager.now_ms()
	MatchState.host_announce(MatchState.Phase.LOADING, MatchState.round_number, MatchState.level_id)
	return true


## (Host) Peers echados por no avisar a tiempo de que tenian el nivel cargado.
func get_load_timeout_count() -> int:
	return _kicked_for_loading


## (Host) Avisos de "nivel cargado" que no se tuvieron en cuenta (otra ronda, otra fase).
func get_ignored_report_count() -> int:
	return _ignored_reports

# --- Fases ---


func _begin_loading(round_number: int) -> void:
	_loaded_peers.clear()
	_loading_since_ms = NetManager.now_ms()
	var level_id: int = LevelLoader.get_round_level(_first_level, round_number)
	if round_number > 1 and _next_level.is_valid():
		var wanted: int = _next_level.call()
		level_id = wanted if LevelLoader.has_level(wanted) else MatchState.level_id
	MatchState.host_announce(MatchState.Phase.LOADING, round_number, level_id)


## Espera el aviso de todos los peers (el propio host incluido). Pasado el plazo, a quien falte se
## le echa de la sesion y la ronda sigue con el resto.
func _step_loading(now_ms: int) -> void:
	var missing: PackedInt32Array = _get_missing_peers()
	if not missing.is_empty():
		if now_ms - _loading_since_ms < LOAD_TIMEOUT_MS:
			return
		for peer_id: int in missing:
			if peer_id == NetManager.get_local_peer_id():
				continue
			_kicked_for_loading += 1
			NetManager.host_kick_peer(peer_id, Protocol.Goodbye.LOAD_TIMEOUT)
	if _loader.get_level() == null:
		push_error("RoundFlow: el host no tiene el nivel %d cargado" % MatchState.level_id)
		_enter_lobby()
	elif PlayerRegistry.get_player_count() > 0:
		_begin_countdown(now_ms)


func _get_missing_peers() -> PackedInt32Array:
	var missing: PackedInt32Array = PackedInt32Array()
	if not _loaded_peers.has(NetManager.get_local_peer_id()):
		missing.append(NetManager.get_local_peer_id())
	for peer_id: int in NetManager.get_peers():
		if not _loaded_peers.has(peer_id):
			missing.append(peer_id)
	return missing


## Fija la hora de inicio y hace aparecer a todos. La fase va antes que las apariciones: quien la
## recibe ya tiene la entrada bloqueada cuando aparece su jugador.
func _begin_countdown(now_ms: int) -> void:
	round_starting.emit(MatchState.round_number)
	MatchState.host_announce(
		MatchState.Phase.COUNTDOWN,
		MatchState.round_number,
		MatchState.level_id,
		now_ms + COUNTDOWN_MS,
	)
	var taken: Array[Vector2] = []
	for player_id: int in PlayerRegistry.get_player_ids():
		var at: Vector2 = _pick_spawn_position(player_id)
		if _carried.has(player_id):
			at = get_carried_spawn(_carried[player_id], taken)
			taken.append(at)
		_spawner.host_spawn_player(player_id, at)
	_carried.clear()


func _announce_match_end(now_ms: int) -> void:
	_deadline_ms = now_ms + match_end_ms
	MatchState.host_announce(
		MatchState.Phase.MATCH_END,
		MatchState.round_number,
		MatchState.level_id,
		MatchState.start_time_ms,
		_match_winner,
	)


## Verdadero si al acabar la partida toca encadenar la siguiente (P10).
func _can_chain() -> bool:
	return (
		chain_matches and not _force_lobby
		and PlayerRegistry.get_player_count() >= maxi(min_players, 1)
	)


## (Host) La partida siguiente, sin volver a la sala: nivel siguiente (la regla del lobby, o el
## siguiente de la lista) y cada jugador apuntado donde quedo.
func _chain_next_match() -> void:
	_carried.clear()
	var level: Level = _loader.get_level()
	if level != null:
		var span: Rect2 = level.get_bounds()
		for player_id: int in _spawner.get_spawned_ids():
			var x: float = _spawner.get_player_center(player_id).x
			_carried[player_id] = clampf((x - span.position.x) / maxf(span.size.x, 1.0), 0.0, 1.0)
	var next: int = LevelLoader.get_round_level(_first_level, 2)
	if _next_level.is_valid():
		var wanted: int = _next_level.call()
		next = wanted if LevelLoader.has_level(wanted) else MatchState.level_id
	_first_level = next
	_match_winner = MatchState.NO_WINNER
	_spawn_turn = 1
	chained_matches += 1
	_begin_loading(1)


## (Host) Punto de aparicion libre (no en `taken`) del nivel cargado mas cerca de la parte `ratio` (0..1)
## de su ancho: donde quedo un jugador en la partida anterior, llevado a este nivel.
func get_carried_spawn(ratio: float, taken: Array[Vector2]) -> Vector2:
	var level: Level = _loader.get_level()
	var span: Rect2 = level.get_bounds()
	var wanted_x: float = span.position.x + ratio * span.size.x
	var best: Vector2 = Vector2.INF
	var best_gap: float = INF
	for point: SpawnPoint in level.get_spawn_points():
		var spot: Vector2 = point.global_position
		if taken.has(spot):
			continue
		var gap: float = absf(spot.x - wanted_x)
		if gap < best_gap:
			best_gap = gap
			best = spot
	if best == Vector2.INF:
		return level.get_spawn_points()[0].global_position
	return best


## Vuelta al lobby con los mismos jugadores, y ninguno "listo": la siguiente partida hay que pedirla.
func _enter_lobby() -> void:
	_force_lobby = false
	_carried.clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear_ready()


## Punto de aparicion mas alejado de los demas jugadores en juego. Sin nadie mas (o a igual
## distancia) van por turnos, para que reaparecer no caiga siempre en el mismo sitio.
func _pick_spawn_position(player_id: int) -> Vector2:
	var points: Array[SpawnPoint] = _loader.get_level().get_spawn_points()
	var first: int = _spawn_turn % points.size()
	_spawn_turn += 1
	var best: Vector2 = points[first].global_position
	var best_distance: float = -1.0
	for offset: int in points.size():
		var spot: Vector2 = points[(first + offset) % points.size()].global_position
		var nearest: float = INF
		for other_id: int in _spawner.get_spawned_ids():
			if other_id != player_id:
				var center: Vector2 = _spawner.get_player_center(other_id)
				nearest = minf(nearest, spot.distance_to(center))
		if nearest > best_distance:
			best = spot
			best_distance = nearest
	return best

# --- Senales ---


## (Host) Un peer avisa de que ya tiene el nivel. Solo cuenta si habla de la ronda que se carga.
func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.LEVEL_LOADED:
		return
	var report: Protocol.LevelLoaded = Protocol.decode_level_loaded(data)
	if (
		report.valid and MatchState.phase == MatchState.Phase.LOADING
		and report.round_number == MatchState.round_number
		and report.level_id == MatchState.level_id
	):
		_loaded_peers[sender] = true
	else:
		_ignored_reports += 1


## (Host) Fuera del lobby no se admite a nadie nuevo.
func _on_phase_changed(phase: int, _previous: int) -> void:
	if NetManager.mode != NetManager.Mode.HOSTING:
		return
	if phase == MatchState.Phase.LOBBY:
		NetManager.set_join_refusal(NetManager.NO_REFUSAL)
	else:
		NetManager.set_join_refusal(Protocol.Goodbye.MATCH_IN_PROGRESS)


## Se empieza a hostear con una partida local ya en marcha: tampoco se admite a nadie.
func _on_session_started(mode: int) -> void:
	if mode == NetManager.Mode.HOSTING and MatchState.phase != MatchState.Phase.LOBBY:
		NetManager.set_join_refusal(Protocol.Goodbye.MATCH_IN_PROGRESS)


## (Host) El dueno de un jugador pide otra vida para el (se salio del nivel): reaparece en un punto
## libre. Solo durante el juego.
func _on_respawn_requested(player_id: int) -> void:
	if (
		NetManager.is_host() and MatchState.phase == MatchState.Phase.PLAYING
		and _loader.get_level() != null
	):
		_spawner.host_spawn_player(player_id, _pick_spawn_position(player_id))
