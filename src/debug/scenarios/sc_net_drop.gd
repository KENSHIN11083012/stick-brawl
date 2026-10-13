extends Scenario
## Desconexiones bruscas: un proceso muere sin despedirse (lo mata tools\run_net_pair.ps1) y los
## demas deben enterarse solos, por el tiempo de espera del transporte. Corre de varias formas:
##   sin argumentos de red   2 jugadores locales; uno se da de baja y desaparece, sin enviar nada
##   --host                  1 jugador propio; hace aparecer a cada cliente que entra
##   --join=...              anade su jugador
## Y lo que se espera de cada proceso:
##   --wait-kill             a este lo van a matar: juega sin terminar nunca
##   --expect-drops=<n>      van a caer n clientes. El host debe quitar a sus jugadores (registro y
##                           mundo) en MAX_CLIENT_DROP_MS como mucho y seguir hosteando; los clientes
##                           que quedan deben acabar con el mismo registro y los mismos nodos
##   --expect-end=<motivo>   (cliente) va a caer el host: la sesion debe terminar con ese motivo en
##                           MAX_HOST_LOSS_MS como mucho, con el mundo vacio y en modo local; despues
##                           se comprueba que en local se puede seguir jugando
##   --players=<n>           (cliente) jugadores que tiene que haber antes de que caiga nadie
## El tiempo se mide desde el ultimo paquete de estado recibido del que cae (envia 30 por segundo).
## Ademas se comprueba el aviso de conexion perdida (ConnectionMarks): antes de caer, el jugador del que
## calla se marca con entre 2.0 y 2.4 s de silencio (SilenceWatch.WARN_MS); el host solo marca a quien cae
## y un cliente que sigue vivo no marca a nadie (solo ve el silencio del host); tras la caida no queda
## ninguna marca; en partida local nunca la hay.

enum Phase {
	GATHER,
	STEADY,
	AFTER_DROP,
	WAIT_LEAVE,
	FALLBACK,
}

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
## Lo que se espera a que caiga quien tiene que caer.
const DROP_WAIT_TICKS: int = 2400
## (Host) Ticks tras la caida: reaparicion propia (los eventos siguen saliendo) y medida final.
const RESPAWN_AFTER_TICKS: int = 30
const HOLD_TICKS: int = 150
## El cliente que queda mide mas tarde que el host y se va despues: asi el host mide con el dentro.
const CLIENT_HOLD_TICKS: int = 240
const FALLBACK_TICKS: int = 150
const OFFLINE_PLAYERS: int = 2
const OFFLINE_REMOVE_TICK: int = 60
const MAX_CLIENT_DROP_MS: int = 6000
const MAX_HOST_LOSS_MS: int = 10000
const FLOOR: Rect2 = Rect2(-600.0, 0.0, 1200.0, 48.0)
const VIEW: Rect2 = Rect2(-640.0, -400.0, 1280.0, 720.0)
const SPAWN_Y: float = -70.0
const NEVER_MS: int = -1
## Con cuanto silencio medido puede aparecer una marca: desde el plazo, y hasta un margen para frames lentos.
const MARK_MIN_MS: int = SilenceWatch.WARN_MS
const MARK_MAX_MS: int = SilenceWatch.WARN_MS + 400

var _spawner: SpawnManager = null
var _relay: RagdollRelay = null
var _marks: ConnectionMarks = null
var _role: String = "local"
var _wait_kill: bool = false
var _expect_peers: int = 0
var _expect_drops: int = 0
var _expect_end: String = ""
var _expect_players: int = OFFLINE_PLAYERS
var _phase: Phase = Phase.GATHER
var _phase_tick: int = 0
var _tick: int = 0
var _requested: bool = false
var _peers_left: int = 0
var _drop_detect_ms: Array[int] = []
var _end_reason: String = ""
var _host_loss_ms: int = NEVER_MS
var _leaving: bool = false
var _respawned: bool = false
var _fallback_started: bool = false
var _packets_sent_at_end: int = 0
## Reloj local (ms) del ultimo paquete de estado recibido de cada peer.
var _last_state_ms: Dictionary[int, int] = { }
## Peer dueno de cada jugador al que se vio con marca de conexion perdida -> silencio (ms) que se medio
## en el primer instante en que se vio. Y los peers que cayeron (host).
var _marked_owners: Dictionary[int, int] = { }
var _dropped_peers: PackedInt32Array = PackedInt32Array()
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return WAIT_TICKS + DROP_WAIT_TICKS + WAIT_TICKS


func setup() -> void:
	var main: Node = get_tree().current_scene
	_spawner = main.get_node("SpawnManager") as SpawnManager
	_relay = main.get_node("RagdollRelay") as RagdollRelay
	_marks = (main as Main).get_connection_marks()
	add_static_box(FLOOR)
	frame_camera(VIEW)
	NetManager.state_received.connect(
		func(sender: int, _data: PackedByteArray) -> void:
			_last_state_ms[sender] = Time.get_ticks_msec(),
	)
	NetManager.peer_left.connect(_on_peer_left)
	NetManager.session_ended.connect(_on_session_ended)
	_wait_kill = CmdArgs.has_flag("wait-kill")
	_expect_drops = CmdArgs.get_int("expect-drops", 0)
	_expect_end = CmdArgs.get_string("expect-end")
	if not start_net_from_args():
		return
	if CmdArgs.has_flag("join"):
		_role = "client"
		_expect_players = CmdArgs.get_int("players", 2)
	elif NetManager.is_online():
		_role = "host"
		_expect_peers = CmdArgs.get_int("expect-peers", 1)
		_expect_players = 1 + _expect_peers
	metrics["role"] = _role
	if _role == "client":
		return
	var own_players: int = 1 if _role == "host" else OFFLINE_PLAYERS
	for local_index: int in own_players:
		PlayerRegistry.request_add_player(local_index, local_index)


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	_poll_marks()
	match _phase:
		Phase.GATHER:
			_step_gather(tick)
		Phase.STEADY:
			_step_steady(tick)
		Phase.AFTER_DROP:
			_step_after_drop(tick)
		Phase.WAIT_LEAVE:
			if _peers_left >= _expect_peers:
				_record_after_leave()
				_close()
			elif tick > _phase_tick + WAIT_TICKS:
				_time_out("se fueron %d de %d peers" % [_peers_left, _expect_peers])
		Phase.FALLBACK:
			if not _fallback_started:
				# Paridad con la partida local: el mismo camino de alta y aparicion sirve ya sin red.
				_fallback_started = true
				_packets_sent_at_end = _relay.packets_sent
				PlayerRegistry.request_add_player(0, 0)
				_spawner.host_spawn_player(0, _spawn_position(0))
			elif tick >= _phase_tick + FALLBACK_TICKS:
				_check_fallback()
				_close()


## Todos entran y aparecen. Se pasa a STEADY cuando ademas cada titere ya recibe snapshots: desde
## ahi, lo que deje de llegar es porque alguien cayo.
func _step_gather(tick: int) -> void:
	if _role == "client":
		if NetManager.mode == NetManager.Mode.CLIENT and not _requested:
			_requested = true
			PlayerRegistry.request_add_player(0, 0)
	else:
		for player_id: int in PlayerRegistry.get_player_ids():
			if _spawner.get_player_node(player_id) == null:
				_spawner.host_spawn_player(player_id, _spawn_position(player_id))
	var own: PackedInt32Array = PlayerRegistry.get_local_player_ids()
	var all_here: bool = (
		_spawner.get_spawned_ids().size() == _expect_players
		and not own.is_empty() and _spawner.get_stickman(own[0]) != null
	)
	if all_here and _all_puppets_have_data():
		_enter(Phase.STEADY, tick)
	elif tick > WAIT_TICKS:
		_time_out("registro '%s', nodos '%s'" % [PlayerRegistry.describe(), _spawner.describe()])


func _step_steady(tick: int) -> void:
	if _wait_kill:
		return
	if _role == "local":
		if tick == _phase_tick + OFFLINE_REMOVE_TICK:
			_remove_local_player()
		return
	if _role == "client" and not _expect_end.is_empty():
		if tick > _phase_tick + DROP_WAIT_TICKS:
			_time_out("la sesion no termino (se esperaba '%s')" % _expect_end)
		return
	if _role == "client" and _survivors_agree_on_drop():
		_enter(Phase.AFTER_DROP, tick)
	elif tick > _phase_tick + DROP_WAIT_TICKS:
		_time_out(
			(
				"cayeron %d de %d; registro '%s'"
				% [_drop_detect_ms.size(), _expect_drops, PlayerRegistry.describe()]
			),
		)


## (Host y partida local) Tras la caida, el propio jugador reaparece: los eventos siguen saliendo.
## Luego la medida final, que es lo que se compara entre los procesos que quedan.
func _step_after_drop(tick: int) -> void:
	var held: int = tick - _phase_tick
	if _role == "client":
		if held >= CLIENT_HOLD_TICKS:
			_record_final()
			_close()
		return
	if held >= RESPAWN_AFTER_TICKS and not _respawned:
		_respawned = true
		_spawner.host_spawn_player(0, _spawn_position(0))
	if held >= HOLD_TICKS:
		_record_final()
		if _role == "host":
			_enter(Phase.WAIT_LEAVE, tick)
		else:
			_close()


## (Host) Un cliente dejo de responder y el transporte lo dio por perdido. PlayerRegistry y
## SpawnManager escuchan esta misma senal antes: aqui sus jugadores ya no deben existir.
func _on_peer_left(peer_id: int) -> void:
	_peers_left += 1
	if _leaving or _phase == Phase.AFTER_DROP or _phase == Phase.WAIT_LEAVE:
		return
	if _phase != Phase.STEADY or _drop_detect_ms.size() >= _expect_drops:
		_problems.append("un cliente se fue cuando no tocaba (fase %s)" % Phase.keys()[_phase])
		return
	var last_ms: int = _last_state_ms.get(peer_id, NEVER_MS)
	var elapsed: int = Time.get_ticks_msec() - last_ms if last_ms != NEVER_MS else NEVER_MS
	_drop_detect_ms.append(elapsed)
	_dropped_peers.append(peer_id)
	_check_mark_of(peer_id, "el cliente caido")
	if elapsed == NEVER_MS:
		_problems.append("el cliente que cayo no habia enviado ningun snapshot")
	elif elapsed > MAX_CLIENT_DROP_MS:
		_problems.append(
			"el host tardo %d ms en quitar al cliente caido (max %d)"
			% [elapsed, MAX_CLIENT_DROP_MS],
		)
	var expected: int = _expect_players - _drop_detect_ms.size()
	if PlayerRegistry.get_player_count() != expected:
		_problems.append("tras la caida el registro es '%s'" % PlayerRegistry.describe())
	if _spawner.get_spawned_ids().size() != expected:
		_problems.append("tras la caida quedan los nodos '%s'" % _spawner.describe())
	if NetManager.mode != NetManager.Mode.HOSTING:
		_problems.append("tras la caida el host dejo de hostear")
	if _drop_detect_ms.size() == _expect_drops:
		_enter(Phase.AFTER_DROP, _tick)


## (Cliente) La sesion termino. Si era lo esperado (cae el host), aqui ya debe estar todo vacio y en
## modo local: PlayerRegistry y SpawnManager escuchan esta misma senal antes.
func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_end_reason = String(reason)
	metrics["end_reason"] = _end_reason
	if _expect_end.is_empty() or _phase != Phase.STEADY:
		_problems.append(
			"la sesion termino cuando no tocaba: %s (fase %s)" % [_end_reason, Phase.keys()[_phase]],
		)
		_close()
		return
	if _end_reason != _expect_end:
		_problems.append(
			"la sesion termino con '%s' (se esperaba '%s')" % [_end_reason, _expect_end]
		)
	_check_mark_of(NetManager.HOST_PEER_ID, "el host caido")
	var last_ms: int = _last_state_ms.get(NetManager.HOST_PEER_ID, NEVER_MS)
	if last_ms == NEVER_MS:
		_problems.append("el host no habia enviado ningun snapshot")
	else:
		_host_loss_ms = Time.get_ticks_msec() - last_ms
		if _host_loss_ms > MAX_HOST_LOSS_MS:
			_problems.append(
				"se tardo %d ms en dar al host por perdido (max %d)"
				% [_host_loss_ms, MAX_HOST_LOSS_MS],
			)
	metrics["host_loss_detect_ms"] = _host_loss_ms
	metrics["registry_after_loss"] = PlayerRegistry.describe()
	metrics["player_nodes_after_loss"] = _spawner.describe()
	if PlayerRegistry.get_player_count() != 0:
		_problems.append("sin host el registro no quedo vacio: '%s'" % PlayerRegistry.describe())
	if not _spawner.get_spawned_ids().is_empty():
		_problems.append("sin host quedan jugadores en el mundo: '%s'" % _spawner.describe())
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("sin host no se volvio al modo local")
	_enter(Phase.FALLBACK, _tick)


## (Cliente, tras perder al host) Se sigue jugando en local: jugador propio simulado y nada enviado.
func _check_fallback() -> void:
	var stickman: Stickman = _spawner.get_stickman(0)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["local_after_loss"] = stickman != null and stickman.is_grounded()
	if not _marks.get_marked_ids().is_empty():
		_problems.append("sin sesion quedan marcas de conexion perdida")
	if stickman == null or not PlayerRegistry.is_local(0):
		_problems.append("en local no aparecio el jugador propio: '%s'" % _spawner.describe())
	elif not stickman.is_grounded():
		_problems.append("en local el jugador propio no esta de pie")
	if _relay.packets_sent != _packets_sent_at_end or NetManager.get_sent_bytes_total() != 0:
		_problems.append("en local se siguio enviando por red")


## (Partida local) Un jugador se da de baja: debe desaparecer igual que si su peer hubiera caido.
func _remove_local_player() -> void:
	PlayerRegistry.request_remove_player(1)
	if PlayerRegistry.get_player_count() != 1 or _spawner.get_spawned_ids().size() != 1:
		_problems.append(
			(
				"tras la baja: registro '%s', nodos '%s'"
				% [PlayerRegistry.describe(), _spawner.describe()]
			),
		)
	_enter(Phase.AFTER_DROP, _tick)


## (Cliente que queda) Verdadero cuando ya ve lo mismo que el host tras la caida: sin los jugadores
## del que cayo y con el jugador del host en su segunda vida.
func _survivors_agree_on_drop() -> bool:
	var expected: int = _expect_players - _expect_drops
	return (
		PlayerRegistry.get_player_count() == expected
		and _spawner.get_spawned_ids().size() == expected and _spawner.get_life_id(0) == 1
	)


## Estado final de quien sigue en la partida: es lo que se compara entre procesos.
func _record_final() -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["drop_detect_ms"] = _drop_detect_ms
	metrics["peers_connected"] = NetManager.get_peers().size()
	_check_marks_final()
	var expected: int = _expect_players - _expect_drops
	if _role == "local":
		expected = OFFLINE_PLAYERS - 1
	if (
		PlayerRegistry.get_player_count() != expected
		or _spawner.get_spawned_ids().size() != expected
	):
		_problems.append(
			"al final: registro '%s', nodos '%s'" % [PlayerRegistry.describe(), _spawner.describe()],
		)
	if _spawner.get_life_id(0) != 1:
		_problems.append("el jugador 0 va por la vida %d (se esperaba 1)" % _spawner.get_life_id(0))
	for player_id: int in PlayerRegistry.get_player_ids():
		var node: Node2D = _spawner.get_player_node(player_id)
		if node == null or (node is Stickman) != PlayerRegistry.is_local(player_id):
			_problems.append("el jugador %d no esta o no es del tipo que toca" % player_id)
	if not _all_puppets_have_data():
		_problems.append("tras la caida hay titeres que no reciben snapshots")
	if _role == "local":
		if _relay.packets_sent > 0 or _relay.packets_received > 0:
			_problems.append("en local no debe haber envios")
		if NetManager.get_sent_bytes_total() != 0:
			_problems.append("en local se enviaron bytes por red")
	elif _role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			_problems.append("el host ya no hostea")
		if NetManager.get_peers().size() != _expect_peers - _expect_drops:
			_problems.append("al host le quedan %d clientes" % NetManager.get_peers().size())
	elif NetManager.mode != NetManager.Mode.CLIENT:
		_problems.append("el cliente que queda perdio la sesion")


## (Host) Los clientes que quedaban ya se fueron: solo debe seguir el jugador propio.
func _record_after_leave() -> void:
	metrics["registry_after_leave"] = PlayerRegistry.describe()
	metrics["player_nodes_after_leave"] = _spawner.describe()
	if PlayerRegistry.get_player_count() != 1 or _spawner.get_spawned_ids().size() != 1:
		_problems.append("al irse todos quedan los nodos '%s'" % _spawner.describe())


## Mira las marcas de conexion perdida y guarda, por peer dueno, el silencio del primer instante en que
## se vio la de alguno de sus jugadores. Solo con la partida en marcha: durante la entrada de los
## procesos o su salida un silencio largo no es lo que se prueba.
func _poll_marks() -> void:
	if _marks == null or (_phase != Phase.STEADY and _phase != Phase.AFTER_DROP):
		return
	for player_id: int in _marks.get_marked_ids():
		var owner_peer: int = PlayerRegistry.get_owner_peer(player_id)
		if _marked_owners.has(owner_peer):
			continue
		_marked_owners[owner_peer] = ConnectionMarks.get_player_silence_ms(player_id)
		metrics["mark_silence_ms"] = _marked_owners.values()


## Antes de caer, `peer_id` tuvo que verse con marca, y no antes del plazo ni mucho despues.
func _check_mark_of(peer_id: int, who: String) -> void:
	if not _marked_owners.has(peer_id):
		_problems.append("%s no tuvo marca de conexion perdida antes de caer" % who)
		return
	var silence: int = _marked_owners[peer_id]
	if silence < MARK_MIN_MS or silence > MARK_MAX_MS:
		_problems.append(
			"la marca de %s salio con %d ms de silencio (entre %d y %d)"
			% [who, silence, MARK_MIN_MS, MARK_MAX_MS],
		)


## Al final: sin marcas pendientes, y ninguna que no fuera de quien cayo. Un cliente que sigue vivo solo
## mide el silencio del host, que no ha callado: no ve ninguna.
func _check_marks_final() -> void:
	if not _marks.get_marked_ids().is_empty():
		_problems.append("al final quedan marcas de conexion perdida")
	for owner_peer: int in _marked_owners:
		if _role != "host" or not _dropped_peers.has(owner_peer):
			_problems.append(
				"marca falsa en el peer %d (%d ms de silencio)"
				% [owner_peer, _marked_owners[owner_peer]],
			)


func _all_puppets_have_data() -> bool:
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.is_local(player_id):
			continue
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver == null or driver.snapshots_applied == 0:
			return false
	return true


func _close() -> void:
	_leaving = true
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))


func _time_out(detail: String) -> void:
	exit_code = EXIT_TIMEOUT
	_problems.append("tiempo agotado en la fase %s: %s" % [Phase.keys()[_phase], detail])
	_close()


func _enter(phase: Phase, tick: int) -> void:
	_phase = phase
	_phase_tick = tick


func _spawn_position(player_id: int) -> Vector2:
	return Vector2(-150.0 + 100.0 * player_id, SPAWN_Y)
