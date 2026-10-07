extends Scenario
## Registro de jugadores y aparicion decidida por el host. El mismo guion corre de tres formas:
##   sin argumentos de red   partida local con 2 jugadores, los dos simulados aqui
##   --host ...              hostea con 1 jugador propio y espera a que cada cliente anada el suyo
##   --join=...              se conecta, anade su jugador y espera a ver lo mismo que el host
## Quien decide (partida local u host) hace aparecer a cada jugador en cuanto entra y luego hace
## reaparecer al jugador 0. Al final, el registro y los nodos de jugador deben ser iguales en todos
## los procesos: lo compara tools\run_net_pair.ps1 con las medidas "registry" y "player_nodes".

enum Phase {
	GATHER,
	SETTLE,
	RESPAWNED,
	WAIT_LEAVE,
}

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const HOLD_TICKS: int = 180
## El cliente espera mas que el host tras la reaparicion: asi el host mide antes de que el cliente se vaya.
const CLIENT_HOLD_TICKS: int = 360
const OFFLINE_PLAYERS: int = 2
const FLOOR: Rect2 = Rect2(-600.0, 0.0, 1200.0, 48.0)
const VIEW: Rect2 = Rect2(-640.0, -400.0, 1280.0, 720.0)
const SPAWN_Y: float = -70.0
## Aparece 14 px por encima de su altura de pie y puede asentarse unos pixeles a un lado.
const MAX_PUPPET_OFFSET: float = 40.0

var _spawner: SpawnManager = null
var _is_client: bool = false
var _local_players: int = 1
var _expect_peers: int = 0
var _phase: Phase = Phase.GATHER
var _phase_tick: int = 0
var _requested: bool = false
var _bad_requests_sent: bool = false
var _denied: int = 0
var _expected_denied: int = 0
var _peers_left: int = 0
var _end_reason: String = ""
var _leaving: bool = false
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return WAIT_TICKS * 3


func setup() -> void:
	_spawner = get_tree().current_scene.get_node("SpawnManager") as SpawnManager
	add_static_box(FLOOR)
	frame_camera(VIEW)
	PlayerRegistry.request_denied.connect(
		func(_kind: int) -> void:
			_denied += 1,
	)
	NetManager.peer_left.connect(
		func(_peer: int) -> void:
			_peers_left += 1,
	)
	NetManager.session_ended.connect(
		func(reason: StringName) -> void:
			_end_reason = String(reason),
	)
	_is_client = CmdArgs.has_flag("join")
	if not start_net_from_args():
		return
	metrics["role"] = "client" if _is_client else ("host" if NetManager.is_online() else "local")
	if _is_client:
		# Repetir jugador y quitar al del host: las dos se rechazan.
		_expected_denied = 2
		return
	if NetManager.is_online():
		_expect_peers = CmdArgs.get_int("expect-peers", 1)
	else:
		_local_players = OFFLINE_PLAYERS
		# En local se pide una vez de mas el jugador 0.
		_expected_denied = 1
	for local_index: int in _local_players:
		# Todos piden el color 0: cada uno debe acabar con un color distinto.
		PlayerRegistry.request_add_player(local_index, 0)


func step(tick: int) -> void:
	if is_done():
		return
	if _is_client:
		_step_client(tick)
	else:
		_step_decider(tick)

# --- Quien decide: partida local u host ---


func _step_decider(tick: int) -> void:
	match _phase:
		Phase.GATHER:
			# Cada jugador aparece en cuanto esta en el registro; los del host, antes de que llegue nadie.
			for player_id: int in PlayerRegistry.get_player_ids():
				if _spawner.get_player_node(player_id) == null:
					_spawner.host_spawn_player(player_id, _spawn_position(player_id))
			if _spawner.get_spawned_ids().size() == _local_players + _expect_peers:
				_enter(Phase.SETTLE, tick)
			elif tick > WAIT_TICKS:
				_time_out("hay %d jugadores en juego" % _spawner.get_spawned_ids().size())
		Phase.SETTLE:
			if tick < _phase_tick + HOLD_TICKS:
				return
			if not NetManager.is_online():
				PlayerRegistry.request_add_player(0, 0)
			_spawner.host_spawn_player(0, _spawn_position(0))
			_enter(Phase.RESPAWNED, tick)
		Phase.RESPAWNED:
			if tick < _phase_tick + HOLD_TICKS:
				return
			_record_final()
			if _spawner.get_life_id(0) != 1:
				_problems.append(
					"el jugador 0 va por la vida %d (se esperaba 1)" % _spawner.get_life_id(0)
				)
			if NetManager.is_online():
				_enter(Phase.WAIT_LEAVE, tick)
			else:
				_close()
		Phase.WAIT_LEAVE:
			if _peers_left >= _expect_peers:
				_record_after_leave()
				_close()
			elif tick > _phase_tick + WAIT_TICKS:
				_time_out("se fueron %d de %d peers" % [_peers_left, _expect_peers])


## (Host) Los clientes ya se fueron: solo deben quedar los jugadores propios.
func _record_after_leave() -> void:
	metrics["registry_after_leave"] = PlayerRegistry.describe()
	metrics["player_nodes_after_leave"] = _spawner.describe()
	if PlayerRegistry.get_player_count() != _local_players:
		_problems.append(
			"tras irse los clientes quedan %d jugadores" % PlayerRegistry.get_player_count()
		)
	if _spawner.get_spawned_ids().size() != _local_players:
		_problems.append(
			"tras irse los clientes quedan %d nodos" % _spawner.get_spawned_ids().size()
		)

# --- Cliente ---


func _step_client(tick: int) -> void:
	if not _end_reason.is_empty() and not _leaving:
		_problems.append("la sesion termino: %s" % _end_reason)
		_close()
		return
	match _phase:
		Phase.GATHER:
			if NetManager.mode == NetManager.Mode.CLIENT and not _requested:
				_requested = true
				PlayerRegistry.request_add_player(0, 0)
			if PlayerRegistry.get_local_player_ids().size() == 1 and not _bad_requests_sent:
				_bad_requests_sent = true
				PlayerRegistry.request_add_player(0, 1)
				PlayerRegistry.request_remove_player(0)
			# El final llega cuando el host ya hizo reaparecer al jugador 0 y este cliente ve a todos.
			var all_spawned: bool = (
				PlayerRegistry.get_player_count() >= 2
				and _spawner.get_spawned_ids().size() == PlayerRegistry.get_player_count()
			)
			if _bad_requests_sent and all_spawned and _spawner.get_life_id(0) == 1:
				_enter(Phase.SETTLE, tick)
			elif tick > WAIT_TICKS * 2:
				_time_out(
					"registro '%s', nodos '%s'" % [PlayerRegistry.describe(), _spawner.describe()]
				)
		Phase.SETTLE:
			if tick >= _phase_tick + CLIENT_HOLD_TICKS:
				_record_final()
				_close()

# --- Comun ---


## Estado final, antes de que nadie se vaya: es lo que se compara entre procesos.
func _record_final() -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["denied"] = _denied
	var simulated: int = 0
	var puppets: int = 0
	var colors: Array[int] = []
	for player_id: int in PlayerRegistry.get_player_ids():
		var node: Node2D = _spawner.get_player_node(player_id)
		var is_local: bool = PlayerRegistry.is_local(player_id)
		if node == null:
			_problems.append("el jugador %d no esta en juego" % player_id)
			continue
		if node is Stickman:
			simulated += 1
			if not (node as Stickman).is_grounded():
				_problems.append("el jugador %d no esta de pie en el suelo" % player_id)
		else:
			puppets += 1
			# El titere sigue a su dueno, que esta de pie sin moverse cerca de donde aparecio.
			var offset: Vector2 = _spawner.get_player_center(player_id) - _spawn_position(player_id)
			if offset.length() > MAX_PUPPET_OFFSET:
				_problems.append(
					"el titere %d esta a %.1f px de su sitio" % [player_id, offset.length()]
				)
		if (node is Stickman) != is_local:
			_problems.append(
				"el jugador %d no es del tipo que toca (local: %s)" % [player_id, is_local]
			)
		if node.get_multiplayer_authority() != PlayerRegistry.get_owner_peer(player_id):
			_problems.append("el jugador %d no tiene a su dueno como autoridad" % player_id)
		if colors.has(PlayerRegistry.get_color_id(player_id)):
			_problems.append("el jugador %d repite color" % player_id)
		colors.append(PlayerRegistry.get_color_id(player_id))
	metrics["simulated"] = simulated
	metrics["puppets"] = puppets
	if simulated != PlayerRegistry.get_local_player_ids().size():
		_problems.append("hay %d stickmen simulados" % simulated)
	if _denied != _expected_denied:
		_problems.append("%d peticiones rechazadas (se esperaban %d)" % [_denied, _expected_denied])


func _close() -> void:
	_leaving = true
	NetManager.leave()
	# Al cerrar la sesion no debe quedar nadie: ni en el registro ni en el mundo.
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	if metrics["role"] != "local":
		if PlayerRegistry.get_player_count() != 0 or not _spawner.get_spawned_ids().is_empty():
			_problems.append("tras salir quedan jugadores: '%s'" % _spawner.describe())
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
