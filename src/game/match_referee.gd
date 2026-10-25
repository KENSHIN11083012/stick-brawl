class_name MatchReferee
extends Node
## El arbitro de la partida por vidas. Nodo `Main/MatchReferee` (lo crea Main). Aplica MatchRules
## con lo que ve y deja el resultado en MatchState, que es lo que leen los demas (HUD, pruebas).
##
## En todos los procesos:
##   - quien simula a un jugador avisa al host cuando su centro sale de la zona de muerte del nivel
##     (peticion KO: jugador, vida y donde estaba), una sola vez por vida;
##   - al llegar un KO decidido por el host se pide el estallido (FxRig); el sonido de KO ya lo pone
##     SfxPlayer cuando el jugador desaparece en plena ronda;
##   - cada jugador que aparece lleva un InvincibleBlink, que lo hace parpadear mientras es invencible;
##   - quien lleva la corona segun MatchState (el ganador de la partida anterior) lleva un nodo Crown
##     sobre la cabeza, y nadie mas.
##
## Solo en el host (y en la partida local, que es su propio host):
##   - al empezar cada ronda (RoundFlow.round_starting) reparte las vidas y fija el limite de tiempo;
##   - valida cada aviso de KO (dueno, vida, fase PLAYING, ronda aun sin decidir) y, si vale, lo
##     decide: una vida menos (valor absoluto en el evento), a quien se acredita (el ultimo que le dio
##     un golpe confirmado a esa vida hace poco) y el jugador desaparece. Lo que no vale se descarta
##     en silencio y se cuenta por motivo (Discard);
##   - respaldo: si el propio host ve a un jugador (su stickman o su titere) fuera de la zona de
##     muerte durante OUTSIDE_FALLBACK_MS sin aviso, o no recibe datos de un jugador de otro PC
##     durante SILENCE_FALLBACK_MS, decide el KO el;
##   - con vidas, el jugador reaparece a los RESPAWN_DELAY_MS en el punto mas alejado de los que
##     estan en el nivel, con INVINCIBLE_MS de invencibilidad (CombatAuthority descarta los golpes y
##     MatchState lo anuncia a todos); sin vidas no reaparece hasta la ronda siguiente;
##   - cuando la ronda queda decidida (queda uno con vidas, o ninguno) para el reloj y, tras
##     END_PAUSE_MS, la cierra con RoundFlow.host_end_round(ganador). Si se agota el tiempo la
##     cierra en ese momento con el ganador que diga MatchRules.pick_time_winner;
##   - un jugador que deja la partida a mitad (su cliente se fue) sale de la ronda: si con eso queda
##     uno, la ronda termina igual;
##   - al acabar cada partida (MATCH_END) la corona pasa a quien la gano (a nadie si no la gano
##     nadie), y si quien la lleva deja la sesion, se queda sin dueno.
## Todo lo que el host decide lo hace desde su tick o al atender una peticion, nunca dentro del
## reparto de un evento.
##
## Argumentos (pruebas y partida rapida): --stocks=N y --time-limit=S (segundos; 0 = sin limite).

## Motivos por los que el host descarta un aviso de KO, en el orden en que se comprueban.
enum Discard {
	## Bytes que no son un aviso de KO.
	MALFORMED,
	## La partida no esta en PLAYING.
	PHASE,
	## La ronda ya esta decidida: solo falta cerrarla.
	DECIDED,
	## El jugador no es de quien envia el aviso.
	NOT_OWNER,
	## El jugador no esta en juego (ya se le dio por KO, o no juega): aviso repetido.
	GONE,
	## El jugador esta en otra vida.
	LIFE,
}

## (Host) Se decidio un KO (ya anunciado a todos).
signal ko_decided(ko: Protocol.KoEvent)
## (Host) Se descarto un aviso de KO.
signal ko_discarded(reason: Discard)
## (Host) La ronda quedo decidida. `by_time`: se agoto el tiempo.
signal round_decided(winner_id: int, by_time: bool)

const DISCARD_NAMES: PackedStringArray = [
	"MALFORMED",
	"PHASE",
	"DECIDED",
	"NOT_OWNER",
	"GONE",
	"LIFE",
]
const NO_DISCARD: int = -1
const ARG_STOCKS: String = "stocks"
const ARG_TIME_LIMIT: String = "time-limit"

## (Host) Vidas con las que empieza cada jugador la proxima ronda y limite de tiempo en segundos
## (0 = sin limite). Solo cuenta el valor del host, y se lee al empezar cada ronda.
var stocks_per_player: int = MatchRules.DEFAULT_STOCKS
var time_limit_s: int = MatchRules.DEFAULT_TIME_LIMIT_S
## Solo para pruebas: este proceso no avisa de los KO de sus jugadores (como un PC que no se entera):
## el host tiene que decidirlos por su cuenta.
var debug_never_report: bool = false

## Avisos de KO enviados por este proceso y estallidos de KO pedidos aqui.
var reports_sent: int = 0
var ko_bursts: int = 0
## (Host) KOs decididos, y cuantos de ellos por cada respaldo.
var kos_decided: int = 0
var forced_outside: int = 0
var forced_silence: int = 0
## (Host) Reapariciones hechas.
var respawns: int = 0

var _discards: PackedInt32Array = PackedInt32Array()
## Vida por la que este proceso ya aviso del KO de cada jugador suyo.
var _reported_life: Dictionary[int, int] = { }
## (Host) Jugadores con los que empezo la ronda en curso.
var _started_players: int = 0
var _decided: bool = false
var _winner: int = MatchRules.NO_WINNER
var _end_at_ms: int = 0
## (Host) Hora de red a la que reaparece cada jugador que espera.
var _respawn_at_ms: Dictionary[int, int] = { }
## (Host) Desde cuando ve este proceso fuera de la zona a cada jugador, y en que vida.
var _outside_since_ms: Dictionary[int, int] = { }
var _outside_life: Dictionary[int, int] = { }
## (Host) Ultima vez que llego un snapshot de cada jugador de otro PC, y el contador con que se mide.
var _heard_ms: Dictionary[int, int] = { }
var _heard_count: Dictionary[int, int] = { }
## (Host) Ultimo golpe confirmado que recibio cada jugador.
var _last_hits: Dictionary[int, HitNote] = { }
## (Host) Hay que volver a anunciar el estado entero (alguien dejo la partida).
var _state_dirty: bool = false
var _spawn_turn: int = 0
## (Host) Hay que anunciar quien lleva la corona, y quien es.
var _crown_dirty: bool = false
var _crown_wanted: int = MatchRules.NO_WINNER

@onready var _spawner: SpawnManager = get_node("../SpawnManager") as SpawnManager
@onready var _loader: LevelLoader = get_node_or_null("../LevelLoader") as LevelLoader
@onready var _flow: RoundFlow = get_node_or_null("../RoundFlow") as RoundFlow
@onready var _relay: RagdollRelay = get_node_or_null("../RagdollRelay") as RagdollRelay
@onready var _combat: CombatAuthority = get_node_or_null("../CombatAuthority") as CombatAuthority


func _init() -> void:
	name = "MatchReferee"
	stocks_per_player = clampi(
		CmdArgs.get_int(ARG_STOCKS, MatchRules.DEFAULT_STOCKS),
		1,
		Protocol.MAX_STOCKS,
	)
	time_limit_s = maxi(CmdArgs.get_int(ARG_TIME_LIMIT, MatchRules.DEFAULT_TIME_LIMIT_S), 0)


func _ready() -> void:
	_discards.resize(Discard.size())
	NetManager.request_received.connect(_on_request)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.player_ko.connect(_on_player_ko)
	MatchState.crown_changed.connect(_on_crown_changed)
	PlayerRegistry.player_removed.connect(_on_player_removed)
	_spawner.player_spawned.connect(_on_player_spawned)
	_spawner.player_despawned.connect(_on_player_despawned)
	if _flow != null:
		_flow.round_starting.connect(_on_round_starting)
	if _combat != null:
		_combat.hit_committed.connect(_on_hit_committed)


func _physics_process(_delta: float) -> void:
	_report_own_kos()
	if NetManager.is_host():
		host_step(NetManager.now_ms())
		host_update_crown()

# --- Consultas ---


## (Host) Avisos de KO descartados por ese motivo en esta sesion.
func get_discard_count(reason: Discard) -> int:
	return _discards[reason]


func get_total_discards() -> int:
	var total: int = 0
	for count: int in _discards:
		total += count
	return total


## (Host) Los descartes en texto, solo los motivos con alguno: "PHASE:1 GONE:2".
func describe_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in _discards.size():
		if _discards[reason] > 0:
			parts.append("%s:%d" % [DISCARD_NAMES[reason], _discards[reason]])
	return " ".join(parts)


## (Host) La ronda en curso ya esta decidida y solo falta cerrarla.
func is_round_decided() -> bool:
	return _decided


## (Host) Hora de red a la que reaparecera ese jugador, o 0 si no espera para reaparecer.
func get_respawn_time_ms(player_id: int) -> int:
	return _respawn_at_ms.get(player_id, 0)


## Zona de muerte del nivel cargado (sin area si no hay nivel).
func get_blast_rect() -> Rect2:
	var level: Level = _loader.get_level() if _loader != null else null
	return level.blast_rect if level != null else Rect2()

# --- En todos los procesos ---


## Cada jugador de este proceso que acaba de salir de la zona de muerte avisa al host, una vez por
## vida. En el host (y en local) el aviso se atiende dentro de la propia llamada.
func _report_own_kos() -> void:
	if MatchState.phase != MatchState.Phase.PLAYING or debug_never_report:
		return
	var blast: Rect2 = get_blast_rect()
	if not blast.has_area():
		return
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var center: Vector2 = stickman.get_center()
		if blast.has_point(center):
			continue
		var life_id: int = _spawner.get_life_id(player_id)
		if _reported_life.get(player_id, SpawnManager.NO_LIFE) == life_id:
			continue
		_reported_life[player_id] = life_id
		reports_sent += 1
		NetManager.send_request(
			Protocol.Request.KO,
			Protocol.encode_ko_report(player_id, life_id, center),
		)


## Un KO decidido por el host: estallido en el borde de la pantalla mas cercano a donde ocurrio,
## hacia dentro del nivel. (El sonido lo pone SfxPlayer al desaparecer el jugador.)
func _on_player_ko(ko: Protocol.KoEvent) -> void:
	var rig: FxRig = FxRig.get_current()
	if rig == null:
		return
	var inward: Vector2 = get_blast_rect().get_center() - ko.position
	ko_bursts += 1
	rig.burst(
		FxParticles.KIND_KO,
		rig.clamp_to_view(ko.position),
		PlayerRegistry.get_color(ko.victim_id),
		inward,
	)


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	InvincibleBlink.attach(node, player_id)
	ChargeGlow.attach(node)
	Crown.apply_to(node, MatchState.has_crown(player_id), SpawnManager.CONFIG)
	_reported_life.erase(player_id)
	_outside_since_ms.erase(player_id)
	_heard_ms[player_id] = NetManager.now_ms()
	_heard_count[player_id] = 0


func _on_player_despawned(player_id: int) -> void:
	_outside_since_ms.erase(player_id)
	_heard_ms.erase(player_id)
	_heard_count.erase(player_id)

# --- Host: avisos de KO ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.KO:
		return
	var report: Protocol.KoReport = Protocol.decode_ko_report(data)
	var reason: int = _find_discard_reason(sender, report)
	if reason != NO_DISCARD:
		_discards[reason] += 1
		ko_discarded.emit(reason as Discard)
		return
	_host_ko(report.player_id, report.position, Protocol.KoCause.REPORTED, NetManager.now_ms())


## Por que no vale este aviso (Discard), o NO_DISCARD si vale. No cambia nada.
func _find_discard_reason(sender: int, report: Protocol.KoReport) -> int:
	if not report.valid:
		return Discard.MALFORMED
	if MatchState.phase != MatchState.Phase.PLAYING:
		return Discard.PHASE
	if _decided:
		return Discard.DECIDED
	if PlayerRegistry.get_owner_peer(report.player_id) != sender:
		return Discard.NOT_OWNER
	var life_id: int = _spawner.get_life_id(report.player_id)
	if life_id == SpawnManager.NO_LIFE or not MatchState.is_in_match(report.player_id):
		return Discard.GONE
	if life_id != report.life_id:
		return Discard.LIFE
	return NO_DISCARD


## (Host) Una trampa mortal toco a ese jugador en esa vida (TrapAuthority ya valido el aviso): KO con
## causa TRAP en `position`. Falso si no toca (fuera de la ronda, ya decidida, o en otra vida).
func host_trap_ko(player_id: int, life_id: int, position: Vector2) -> bool:
	if not NetManager.is_host() or MatchState.phase != MatchState.Phase.PLAYING or _decided:
		return false
	if not MatchState.is_in_match(player_id) or _spawner.get_life_id(player_id) != life_id:
		return false
	_host_ko(player_id, position, Protocol.KoCause.TRAP, NetManager.now_ms())
	return true


## Decide el KO de un jugador que esta en juego: anuncia las vidas que le quedan, lo hace
## desaparecer y, si le quedan, apunta cuando reaparece.
func _host_ko(victim_id: int, position: Vector2, cause: int, now_ms: int) -> void:
	var ko: Protocol.KoEvent = Protocol.KoEvent.new()
	ko.valid = true
	ko.victim_id = victim_id
	ko.victim_life = _spawner.get_life_id(victim_id)
	ko.stocks_left = MatchRules.stocks_after_ko(MatchState.get_stocks(victim_id))
	ko.attacker_id = _get_credit(victim_id, ko.victim_life, now_ms)
	ko.cause = cause
	ko.position = position if position.is_finite() else Vector2.ZERO
	kos_decided += 1
	_last_hits.erase(victim_id)
	MatchState.host_announce_ko(ko)
	_spawner.host_despawn_player(victim_id)
	if ko.stocks_left > 0:
		_respawn_at_ms[victim_id] = now_ms + MatchRules.RESPAWN_DELAY_MS
	ko_decided.emit(ko)


## A quien se acredita el KO de esa vida: quien le dio el ultimo golpe confirmado, si fue hace poco.
func _get_credit(victim_id: int, victim_life: int, now_ms: int) -> int:
	var note: HitNote = _last_hits.get(victim_id)
	if note == null or note.victim_life != victim_life:
		return MatchRules.NO_ATTACKER
	return MatchRules.credit_ko(note.attacker_id, note.time_ms, now_ms, victim_id)


## (Host) Un golpe confirmado como HIT: se apunta quien se lo dio a quien, para acreditar el KO.
func _on_hit_committed(commit: Protocol.HitCommit) -> void:
	if not NetManager.is_host() or commit.result != Protocol.HitResult.HIT:
		return
	if commit.attacker_id < 0:
		return
	var note: HitNote = HitNote.new()
	note.attacker_id = commit.attacker_id
	note.victim_life = commit.victim_life
	note.time_ms = NetManager.now_ms()
	_last_hits[commit.victim_id] = note

# --- Host: la ronda ---


## (Host) Empieza una ronda: todos los jugadores del registro, con todas sus vidas y el reloj entero.
func _on_round_starting(_round_number: int) -> void:
	if not NetManager.is_host():
		return
	_reset_round()
	_started_players = PlayerRegistry.get_player_count()
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.stocks_per_player = clampi(stocks_per_player, 1, Protocol.MAX_STOCKS)
	state.time_limit_s = maxi(time_limit_s, 0)
	for player_id: int in PlayerRegistry.get_player_ids():
		state.in_match_mask |= 1 << player_id
		state.stocks[player_id] = state.stocks_per_player
	MatchState.host_announce_stocks(state)


## (Host) Un paso del arbitro a la hora de red `now_ms`. Lo llama este nodo en cada tick.
func host_step(now_ms: int) -> void:
	if _state_dirty:
		_state_dirty = false
		_host_announce_state(MatchState.clock_stop_ms)
	if MatchState.phase != MatchState.Phase.PLAYING:
		return
	if _decided:
		if now_ms >= _end_at_ms:
			_host_end_round()
		return
	if (
		MatchState.time_limit_ms > 0
		and now_ms - MatchState.start_time_ms >= MatchState.time_limit_ms
	):
		_host_time_out()
		return
	_host_check_fallbacks(now_ms)
	_host_respawn_due(now_ms)
	var alive: PackedInt32Array = MatchState.get_alive_ids()
	if MatchState.get_in_match_mask() != 0 and MatchRules.is_decided(_started_players, alive.size()):
		_decided = true
		_winner = MatchRules.get_last_standing(_started_players, alive)
		_end_at_ms = now_ms + MatchRules.END_PAUSE_MS
		_respawn_at_ms.clear()
		# El reloj se queda parado en el instante del ultimo KO.
		_host_announce_state(maxi(now_ms, 1))
		round_decided.emit(_winner, false)


## Se agoto el tiempo: el reloj queda en 0:00 exacto y la ronda se cierra ya.
func _host_time_out() -> void:
	_decided = true
	_winner = MatchRules.pick_time_winner(
		_started_players,
		MatchState.get_all_stocks(),
		MatchState.get_all_percent_tenths(),
		MatchState.get_in_match_mask(),
	)
	_respawn_at_ms.clear()
	_host_announce_state(maxi(MatchState.start_time_ms + MatchState.time_limit_ms, 1))
	round_decided.emit(_winner, true)
	_host_end_round()


func _host_end_round() -> void:
	if _flow != null:
		_flow.host_end_round(_winner)


## Respaldo del host: jugadores que el ve fuera de la zona demasiado tiempo, o de los que no le
## llegan datos.
func _host_check_fallbacks(now_ms: int) -> void:
	var blast: Rect2 = get_blast_rect()
	for player_id: int in _spawner.get_spawned_ids():
		if not MatchState.is_in_match(player_id):
			continue
		var life_id: int = _spawner.get_life_id(player_id)
		var center: Vector2 = _spawner.get_player_center(player_id)
		if blast.has_area() and not blast.has_point(center):
			if (
				_outside_life.get(player_id, SpawnManager.NO_LIFE) != life_id
				or not _outside_since_ms.has(player_id)
			):
				_outside_since_ms[player_id] = now_ms
				_outside_life[player_id] = life_id
			elif now_ms - _outside_since_ms[player_id] >= MatchRules.OUTSIDE_FALLBACK_MS:
				forced_outside += 1
				_host_ko(player_id, center, Protocol.KoCause.HOST_OUTSIDE, now_ms)
				continue
		else:
			_outside_since_ms.erase(player_id)
		if PlayerRegistry.is_local(player_id) or _relay == null:
			continue
		var driver: PuppetDriver = _relay.get_driver(player_id)
		var count: int = driver.snapshots_applied if driver != null else 0
		if count != _heard_count.get(player_id, 0):
			_heard_count[player_id] = count
			_heard_ms[player_id] = now_ms
		# El silencio cuenta desde que empezo la ronda (en la cuenta atras nadie puede caerse).
		var heard_ms: int = _heard_ms.get(player_id, now_ms)
		var since_ms: int = maxi(heard_ms, MatchState.start_time_ms)
		if now_ms - since_ms >= MatchRules.SILENCE_FALLBACK_MS:
			forced_silence += 1
			_host_ko(player_id, center, Protocol.KoCause.HOST_SILENCE, now_ms)


## Reapariciones que ya tocan: en el punto mas alejado de los que estan en el nivel, invencible.
func _host_respawn_due(now_ms: int) -> void:
	for player_id: int in _respawn_at_ms.keys():
		if now_ms < _respawn_at_ms[player_id]:
			continue
		_respawn_at_ms.erase(player_id)
		if not PlayerRegistry.is_joined(player_id) or MatchState.get_stocks(player_id) <= 0:
			continue
		var level: Level = _loader.get_level() if _loader != null else null
		if level == null:
			continue
		var points: PackedVector2Array = PackedVector2Array()
		for point: SpawnPoint in level.get_spawn_points():
			points.append(point.global_position)
		var others: PackedVector2Array = PackedVector2Array()
		for other_id: int in _spawner.get_spawned_ids():
			if other_id != player_id:
				others.append(_spawner.get_player_center(other_id))
		var index: int = MatchRules.pick_farthest_spawn(points, others, _spawn_turn)
		if index < 0:
			continue
		_spawn_turn += 1
		respawns += 1
		_spawner.host_spawn_player(player_id, points[index])
		var until_ms: int = now_ms + MatchRules.INVINCIBLE_MS
		if _combat != null:
			_combat.host_set_invincible_until(player_id, until_ms)
		MatchState.host_announce_invincible(player_id, _spawner.get_life_id(player_id), until_ms)


## Anuncia el estado entero tal como esta en MatchState, sin los jugadores que ya no estan en el
## registro, con el reloj parado a la hora `clock_stop_ms` (0 = corre).
func _host_announce_state(clock_stop_ms: int) -> void:
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.stocks_per_player = MatchState.stocks_per_player
	@warning_ignore("integer_division")
	state.time_limit_s = MatchState.time_limit_ms / 1000
	state.clock_stop_ms = clock_stop_ms
	for player_id: int in Protocol.MAX_PLAYERS:
		if MatchState.is_in_match(player_id) and PlayerRegistry.is_joined(player_id):
			state.in_match_mask |= 1 << player_id
			state.stocks[player_id] = MatchState.get_stocks(player_id)
	MatchState.host_announce_stocks(state)


## (Host) Un jugador dejo la partida (su cliente se fue, o lo echaron): sale de la ronda. Llega
## dentro del reparto del registro: aqui solo se apunta, y el estado se anuncia en el tick.
func _on_player_removed(player_id: int) -> void:
	_reported_life.erase(player_id)
	_respawn_at_ms.erase(player_id)
	_last_hits.erase(player_id)
	if NetManager.is_host() and MatchState.is_in_match(player_id):
		_state_dirty = true
	if NetManager.is_host() and MatchState.has_crown(player_id):
		# Quien lleva la corona se va: se queda sin dueno.
		_crown_wanted = MatchRules.NO_WINNER
		_crown_dirty = true

# --- Corona ---


## (Host) Anuncia quien lleva la corona si ha cambiado. Lo llama este nodo en cada tick.
func host_update_crown() -> void:
	if not _crown_dirty:
		return
	_crown_dirty = false
	if MatchState.crown_player_id != _crown_wanted:
		MatchState.host_announce_crown(_crown_wanted)


## Cambio quien lleva la corona: se la pone quien toca y se la quitan los demas.
func _on_crown_changed(_player_id: int) -> void:
	for player_id: int in _spawner.get_spawned_ids():
		Crown.apply_to(
			_spawner.get_player_node(player_id),
			MatchState.has_crown(player_id),
			SpawnManager.CONFIG,
		)

# --- Limpieza ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_reset_round()
	elif phase == MatchState.Phase.MATCH_END and NetManager.is_host():
		# La corona es de quien gano esta partida; si no la gano nadie, de nadie. Llega dentro del
		# reparto del evento de fase: se anuncia en el tick.
		var winner: int = MatchState.winner_id
		_crown_wanted = winner if PlayerRegistry.is_joined(winner) else MatchRules.NO_WINNER
		_crown_dirty = true


func _on_session_changed(_what: Variant) -> void:
	_reset_round()
	_crown_dirty = false
	_crown_wanted = MatchRules.NO_WINNER
	_discards.fill(0)
	reports_sent = 0
	ko_bursts = 0
	kos_decided = 0
	forced_outside = 0
	forced_silence = 0
	respawns = 0


func _reset_round() -> void:
	_started_players = 0
	_decided = false
	_winner = MatchRules.NO_WINNER
	_end_at_ms = 0
	_state_dirty = false
	_spawn_turn = 0
	_reported_life.clear()
	_respawn_at_ms.clear()
	_outside_since_ms.clear()
	_outside_life.clear()
	_last_hits.clear()


class HitNote:
	var attacker_id: int = -1
	var victim_life: int = 0
	## Hora de red a la que el host confirmo el golpe.
	var time_ms: int = 0
