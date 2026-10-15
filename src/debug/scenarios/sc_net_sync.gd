extends Scenario
## Sincronizacion de ragdolls por red. Cada proceso mueve a su stickman con un guion (correr, saltar,
## salto aereo, recibir un golpe) y ve a los demas como titeres. Corre de tres formas:
##   sin argumentos de red   2 jugadores locales: no debe enviarse nada
##   --host ...              1 jugador propio; espera a que cada cliente anada el suyo
##   --join=...              anade su jugador y ademas envia dos snapshots falsos que el host debe tirar
##   --host-late=<ticks>     (prueba de regresion, en red) el host mide ese numero de ticks mas tarde
## Cada proceso vuelca dos trazas en <out>.trace.json: la pose real de sus stickmen en cada tick y la
## pose que mostraron sus titeres en cada frame, las dos con la hora de red de la pose.
## tools\run_net_pair.ps1 las cruza: a la misma hora, el titere debe estar donde estaba el original.
##
## Con --net-sim (mala red simulada) cambian tres comprobaciones, y solo entonces: se admiten frames
## sin datos hasta MAX_UNDERRUN_PERCENT_WITH_SIM, un snapshot falso puede haberse perdido antes de
## llegar al host, y el ping del cliente debe corresponder al retraso pedido.
## Sin --net-sim el retraso de interpolacion de cada titere debe quedarse en su minimo (100 ms).
## Los frames sin datos se cuentan desde el primer frame de cada titere, sin calentamiento.

enum Phase {
	GATHER,
	RUN,
	WAIT_LEAVE,
}

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const MEASURE_TICKS: int = 600
## El cliente se queda al menos un poco mas que el host y hasta que este avise de que ha medido.
const LEAVE_DELAY_TICKS: int = 45
const MEASURED_MARK: String = "measured"
const OFFLINE_PLAYERS: int = 2
const FLOOR: Rect2 = Rect2(-3000.0, 0.0, 6000.0, 48.0)
const VIEW: Rect2 = Rect2(-960.0, -700.0, 1920.0, 1080.0)
const SPAWN_Y: float = -70.0

const RUN_TICK: int = 30
const JUMP_TICK: int = 120
const STOP_TICK: int = 210
const RUN_BACK_TICK: int = 270
const SECOND_JUMP_TICK: int = 330
const AIR_JUMP_TICK: int = 360
const SECOND_STOP_TICK: int = 450
const KNOCK_TICK: int = 480
const KNOCKBACK: Vector2 = Vector2(700.0, -450.0)
const HITSTUN_SECONDS: float = 0.35
const STATS_START_TICK: int = 60
const FORGE_TICK: int = 100

const MIN_RENDERED_FRAMES: int = 300
const MAX_UPLOAD_KBPS: float = 26.0
const WALL_WRAP_MS: float = 100000000.0
## Solo con --net-sim: frames sin datos admitidos por titere, en % de los dibujados.
const MAX_UNDERRUN_PERCENT_WITH_SIM: float = 5.0
## Solo con --net-sim: el ping debe estar entre 2 x (lag - jitter) y 2 x (lag + jitter), mas esto
## (un frame de espera en cada extremo). Con 50,10 son 90 y 130 ms.
const SIM_PING_SLACK_MS: int = 10

var _spawner: SpawnManager = null
var _relay: RagdollRelay = null
var _net_overlay: NetDebugOverlay = null
var _is_client: bool = false
var _local_players: int = 1
var _expect_peers: int = 0
var _phase: Phase = Phase.GATHER
var _start_tick: int = 0
var _requested: bool = false
var _measured: bool = false
var _peers_left: int = 0
var _end_reason: String = ""
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _scripts: Dictionary[int, ScriptInputProvider] = { }
var _owned: Dictionary[int, Array] = { }
var _puppets: Dictionary[int, Array] = { }
var _stats_started: bool = false
var _stats_start_wall: float = 0.0
var _invalid_seen: bool = false
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return WAIT_TICKS * 2 + MEASURE_TICKS


func setup() -> void:
	var main: Node = get_tree().current_scene
	_spawner = main.get_node("SpawnManager") as SpawnManager
	_relay = main.get_node("RagdollRelay") as RagdollRelay
	# Despues de los conductores de los titeres: la traza recoge la pose de este mismo frame.
	process_priority = 100
	# La pantalla de datos de red, a la vista: al medir debe tener una linea por titere.
	_net_overlay = NetDebugOverlay.create(_relay)
	main.get_node("UI").add_child(_net_overlay)
	_net_overlay.set_shown(true)
	add_static_box(FLOOR)
	frame_camera(VIEW)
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
		return
	if NetManager.is_online():
		_expect_peers = CmdArgs.get_int("expect-peers", 1)
	else:
		_local_players = OFFLINE_PLAYERS
	for local_index: int in _local_players:
		PlayerRegistry.request_add_player(local_index, local_index)


func step(tick: int) -> void:
	if is_done():
		return
	if _is_client and not _end_reason.is_empty() and not _leaving:
		_problems.append("la sesion termino: %s" % _end_reason)
		_close()
		return
	match _phase:
		Phase.GATHER:
			_step_gather(tick)
		Phase.RUN:
			_step_run(tick - _start_tick)
		Phase.WAIT_LEAVE:
			if _peers_left >= _expect_peers:
				_close()
			elif tick > _start_tick + _measure_tick() + WAIT_TICKS:
				_time_out("se fueron %d de %d peers" % [_peers_left, _expect_peers])


func _process(_delta: float) -> void:
	if _phase != Phase.RUN or _measured or is_done():
		return
	for player_id: int in PlayerRegistry.get_player_ids():
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver == null:
			continue
		var state: SnapshotBuffer.State = driver.get_state()
		if state == SnapshotBuffer.State.INTERPOLATED or state == SnapshotBuffer.State.HELD:
			var shown: StickmanPuppet = _spawner.get_player_node(player_id) as StickmanPuppet
			var rows: Array = _puppets.get_or_add(player_id, [])
			rows.append(_make_row(float(driver.get_render_ms()), shown.get_pose()))


func _step_gather(tick: int) -> void:
	var registered: int = PlayerRegistry.get_player_count()
	if _is_client:
		if NetManager.mode == NetManager.Mode.CLIENT and not _requested:
			_requested = true
			PlayerRegistry.request_add_player(0, 1)
	elif registered == _local_players + _expect_peers and _spawner.get_spawned_ids().is_empty():
		# Todos a la vez, cuando ya estan todos: asi los guiones empiezan casi en el mismo instante.
		for player_id: int in PlayerRegistry.get_player_ids():
			_spawner.host_spawn_player(player_id, Vector2(-300.0 + 200.0 * player_id, SPAWN_Y))
	var own: PackedInt32Array = PlayerRegistry.get_local_player_ids()
	var all_spawned: bool = registered > 0 and _spawner.get_spawned_ids().size() == registered
	if not own.is_empty() and all_spawned and _spawner.get_stickman(own[0]) != null:
		for player_id: int in own:
			_inputs[player_id] = PlayerInput.new()
			_scripts[player_id] = _make_script(player_id)
			_spawner.set_player_input(player_id, _inputs[player_id])
		_start_tick = tick
		_phase = Phase.RUN
	elif tick > WAIT_TICKS:
		_time_out("%d registrados, %d en juego" % [registered, _spawner.get_spawned_ids().size()])


## `tick` cuenta desde que todos aparecieron.
func _step_run(tick: int) -> void:
	if _measured:
		if tick >= MEASURE_TICKS + LEAVE_DELAY_TICKS and _host_has_measured():
			_close()
		elif tick > MEASURE_TICKS + WAIT_TICKS:
			_time_out("el host no avisa de que ha medido")
		return
	var time_ms: float = _relay.get_tick_time_ms()
	for player_id: int in _inputs:
		var stickman: Stickman = _spawner.get_stickman(player_id)
		_inputs[player_id].end_tick()
		_scripts[player_id].poll(_inputs[player_id], tick)
		if tick == KNOCK_TICK:
			var launch: Vector2 = Vector2(KNOCKBACK.x * _direction(player_id), KNOCKBACK.y)
			stickman.apply_knockback(launch, HITSTUN_SECONDS, stickman.get_center())
		if stickman.has_invalid_state() and not _invalid_seen:
			_invalid_seen = true
			_problems.append("el jugador %d tiene un estado no valido" % player_id)
		var rows: Array = _owned.get_or_add(player_id, [])
		rows.append(_make_row(time_ms, stickman.get_pose()))
	# La subida se mide desde aqui, pero no antes de que circulen todos los snapshots: un cliente no
	# envia los suyos hasta tener el reloj sincronizado, y ese rato a cero falsearia la media.
	if tick >= STATS_START_TICK and not _stats_started and _all_streams_flowing():
		_stats_started = true
		NetManager.pop_sent_bytes()
		_stats_start_wall = _wall_ms()
	if tick == FORGE_TICK and _is_client:
		_send_forged_snapshots()
	if tick == _measure_tick():
		_measure()
		_measured = true
		_announce_measured()
		if metrics["role"] == "host":
			_phase = Phase.WAIT_LEAVE
		elif metrics["role"] == "local":
			_close()


## (Host) Avisa a los clientes, por el archivo compartido del lanzador, de que ya ha medido: hasta
## entonces un cliente no se va (un host que va por detras perderia al titere antes de medirlo).
func _announce_measured() -> void:
	var path: String = CmdArgs.get_string("shared-file")
	if path.is_empty() or metrics["role"] != "host":
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_problems.append("no se pudo escribir %s" % path)
		return
	file.store_string(MEASURED_MARK)
	file.close()


## (Cliente) El host ya ha medido. Sin archivo compartido (a mano) no hay a quien esperar.
func _host_has_measured() -> bool:
	var path: String = CmdArgs.get_string("shared-file")
	if path.is_empty() or metrics["role"] != "client":
		return true
	return FileAccess.file_exists(path) and FileAccess.get_file_as_string(path) == MEASURED_MARK


## Tick (desde que todos aparecieron) en que este proceso mide. Con --host-late=<ticks> (prueba de
## regresion) el host mide esos ticks mas tarde: un host que va por detras de los clientes.
func _measure_tick() -> int:
	if metrics["role"] == "host":
		return MEASURE_TICKS + CmdArgs.get_int("host-late", 0)
	return MEASURE_TICKS


## Verdadero cuando este proceso ya envia snapshots y todos sus titeres ya reciben los suyos (en el
## host eso significa que ya reenvia los de todos los clientes). En local, siempre.
func _all_streams_flowing() -> bool:
	if not NetManager.is_online():
		return true
	if _relay.packets_sent == 0:
		return false
	for player_id: int in PlayerRegistry.get_player_ids():
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver != null and driver.snapshots_applied == 0:
			return false
	return true


## (Cliente) Dos snapshots que el host no debe aceptar ni reenviar: uno que dice ser el jugador del
## host y otro del jugador propio pero de una vida que no existe.
func _send_forged_snapshots() -> void:
	var own_id: int = PlayerRegistry.get_local_player_ids()[0]
	var stickman: Stickman = _spawner.get_stickman(own_id)
	var time_ms: int = roundi(_relay.get_tick_time_ms())
	var impostor: RagdollCodec.Snapshot = RagdollCodec.capture(
		stickman,
		_spawner.get_life_id(0),
		time_ms,
	)
	impostor.player_id = 0
	NetManager.send_state_to_host(RagdollCodec.encode_packet([RagdollCodec.encode(impostor)]))
	var other_life: int = _spawner.get_life_id(own_id) + 5
	var stale: RagdollCodec.Snapshot = RagdollCodec.capture(stickman, other_life, time_ms)
	NetManager.send_state_to_host(RagdollCodec.encode_packet([RagdollCodec.encode(stale)]))


func _measure() -> void:
	var online: bool = NetManager.is_online()
	var sim: NetSim = NetManager.get_net_sim()
	var sim_on: bool = online and sim.is_enabled()
	var worst_underruns: int = 0
	var worst_underrun_percent: float = 0.0
	var fewest_rendered: int = -1
	var puppet_count: int = 0
	var delays: Dictionary[String, int] = { }
	var min_delay: int = roundi(InterpDelay.MIN_DELAY_MS)
	var top_delay: int = 0
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.is_local(player_id):
			continue
		puppet_count += 1
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver == null:
			_problems.append("el jugador %d no tiene titere" % player_id)
			continue
		worst_underruns = maxi(worst_underruns, driver.underrun_frames)
		worst_underrun_percent = maxf(worst_underrun_percent, driver.get_underrun_percent())
		if fewest_rendered < 0 or driver.rendered_frames < fewest_rendered:
			fewest_rendered = driver.rendered_frames
		delays[str(player_id)] = driver.get_delay_ms()
		top_delay = maxi(top_delay, driver.get_delay_ms())
		if not sim_on and online and driver.get_delay_ms() != min_delay:
			_problems.append(
				(
					"el titere %d va con %d ms de retraso sin mala red (debe quedarse en %d)"
					% [player_id, driver.get_delay_ms(), min_delay]
				)
			)
	var overlay_text: String = _net_overlay.build_text()
	var overlay_puppet_lines: int = overlay_text.count("jugador ")
	metrics["puppets"] = puppet_count
	metrics["underrun_frames"] = worst_underruns
	metrics["underrun_percent"] = snappedf(worst_underrun_percent, 0.01)
	metrics["puppet_delay_ms"] = delays
	metrics["rendered_frames"] = fewest_rendered
	metrics["net_sim"] = sim.describe() if sim_on else "apagado"
	metrics["rtt_ms"] = NetManager.clock.get_rtt_ms()
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["overlay_text"] = overlay_text
	if overlay_puppet_lines != puppet_count:
		_problems.append(
			(
				"la pantalla de red tiene %d lineas de titere (hay %d titeres)"
				% [overlay_puppet_lines, puppet_count]
			)
		)
	metrics["packets_sent"] = _relay.packets_sent
	metrics["packets_received"] = _relay.packets_received
	metrics["snapshots_applied"] = _relay.snapshots_applied
	metrics["rejected_malformed"] = _relay.rejected_malformed
	metrics["rejected_owner"] = _relay.rejected_owner
	metrics["rejected_life"] = _relay.rejected_life
	metrics["rejected_unsynced"] = _relay.rejected_unsynced
	if _relay.rejected_malformed > 0:
		_problems.append("%d paquetes malformados" % _relay.rejected_malformed)
	if not online:
		if _relay.packets_sent > 0 or _relay.packets_received > 0 or puppet_count > 0:
			_problems.append("en local no debe haber envios ni titeres")
		return

	if puppet_count == 0:
		_problems.append("no hay ningun titere")
	if not overlay_text.contains("ping"):
		_problems.append("la pantalla de red no muestra el ping")
	if not overlay_text.contains("retraso %d ms" % top_delay):
		_problems.append("la pantalla de red no muestra el retraso de cada titere")
	if sim_on:
		# Con perdida simulada faltan datos a ratos; lo que se limita es cuanto.
		if worst_underrun_percent > MAX_UNDERRUN_PERCENT_WITH_SIM:
			_problems.append(
				(
					"%.1f %% de frames sin datos (max %.0f %% con net-sim)"
					% [worst_underrun_percent, MAX_UNDERRUN_PERCENT_WITH_SIM]
				)
			)
	elif worst_underruns > 0:
		_problems.append("%d frames sin datos" % worst_underruns)
	if sim_on and _is_client:
		var rtt: int = NetManager.clock.get_rtt_ms()
		var min_rtt: int = 2 * (sim.get_lag_ms() - sim.get_jitter_ms()) + SIM_PING_SLACK_MS
		var max_rtt: int = 2 * (sim.get_lag_ms() + sim.get_jitter_ms()) + SIM_PING_SLACK_MS
		if rtt < min_rtt or rtt > max_rtt:
			_problems.append("ping de %d ms (se esperaba entre %d y %d)" % [rtt, min_rtt, max_rtt])
	if fewest_rendered < MIN_RENDERED_FRAMES:
		_problems.append(
			"un titere solo se movio %d frames (min %d)" % [fewest_rendered, MIN_RENDERED_FRAMES]
		)
	_check_rejects(sim, sim_on, puppet_count)
	# Flujos de snapshots que salen de aqui: un cliente sube el suyo; el host envia a cada cliente
	# el propio y los de los demas clientes.
	var streams: int = 1 if _is_client else _expect_peers * _expect_peers
	if not _stats_started:
		_problems.append("no se envio ningun snapshot")
	var seconds: float = (_wall_ms() - _stats_start_wall) / 1000.0
	var kbps: float = NetManager.pop_sent_bytes() * 8.0 / 1000.0 / maxf(seconds, 0.001) / streams
	metrics["upload_kbps_per_stream"] = snappedf(kbps, 0.1)
	metrics["upload_streams"] = streams
	if kbps > MAX_UPLOAD_KBPS:
		_problems.append("subida de %.1f kbps por jugador (max %.0f)" % [kbps, MAX_UPLOAD_KBPS])
	_write_traces()


## Cada cliente envia dos snapshots falsos y solo el host los ve: sin net-sim, el host cuenta
## exactamente un rechazo por dueno y otro por vida por cliente, y nadie rechaza nada mas.
## Con net-sim cambian dos cosas. Un falso puede perderse por el camino: pueden faltar tantos
## rechazos como paquetes de estado perdio el simulador, pero nunca sobrar. Y el primer snapshot de
## un jugador puede adelantarse al evento que lo hace aparecer (canales distintos, retrasos
## distintos): como mucho uno por titere, porque el jitter es menor que el intervalo de envio.
func _check_rejects(sim: NetSim, sim_on: bool, puppet_count: int) -> void:
	var expected: int = _expect_peers
	var lost_state: int = sim.get_dropped_count(NetSim.Delivery.ORDERED) if sim_on else 0
	var at_least: int = maxi(0, expected - lost_state)
	var max_unspawned: int = puppet_count if sim_on else 0
	metrics["rejected_unspawned"] = _relay.rejected_unspawned
	metrics["sim_lost_state"] = lost_state
	metrics["sim_lost_clock"] = sim.get_dropped_count(NetSim.Delivery.UNORDERED) if sim_on else 0
	var owner_ok: bool = _relay.rejected_owner >= at_least and _relay.rejected_owner <= expected
	var life_ok: bool = _relay.rejected_life >= at_least and _relay.rejected_life <= expected
	if not owner_ok or not life_ok:
		_problems.append(
			(
				"rechazos: %d por dueno y %d por vida (se esperaban entre %d y %d de cada)"
				% [_relay.rejected_owner, _relay.rejected_life, at_least, expected]
			)
		)
	if _relay.rejected_unspawned > max_unspawned:
		_problems.append(
			(
				"%d snapshots llegaron antes que su jugador (max %d)"
				% [_relay.rejected_unspawned, max_unspawned]
			)
		)


## Trazas para comparar entre procesos: {"role": host o client, "owned": {pid: filas},
## "puppets": {pid: filas}}.
## Fila: [hora de red de la pose (ms), hora del sistema (ms), x0, y0, ... x10, y10].
func _write_traces() -> void:
	var out_path: String = CmdArgs.get_string("out")
	if out_path.is_empty():
		return
	var path: String = out_path.trim_suffix(".json") + ".trace.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_problems.append("no se pudo escribir %s" % path)
		return
	file.store_string(
		JSON.stringify({ "role": metrics["role"], "owned": _owned, "puppets": _puppets }),
	)
	file.close()


func _make_row(time_ms: float, pose: PackedFloat32Array) -> Array:
	var row: Array = [snappedf(time_ms, 0.01), _wall_ms()]
	for id: int in Segment.COUNT:
		row.append(snappedf(pose[id * 3], 0.01))
		row.append(snappedf(pose[id * 3 + 1], 0.01))
	return row


## Hora del sistema en ms, comun a todos los procesos de esta maquina (recortada para que quepa bien
## en un numero de JSON).
func _wall_ms() -> float:
	return snappedf(fmod(Time.get_unix_time_from_system() * 1000.0, WALL_WRAP_MS), 0.1)


func _make_script(player_id: int) -> ScriptInputProvider:
	var forward: Vector2 = Vector2(_direction(player_id), 0.0)
	var provider: ScriptInputProvider = ScriptInputProvider.new()
	provider.move(RUN_TICK, forward).move(STOP_TICK, Vector2.ZERO)
	provider.move(RUN_BACK_TICK, -forward).move(SECOND_STOP_TICK, Vector2.ZERO)
	provider.tap(JUMP_TICK, &"jump", 4).tap(SECOND_JUMP_TICK, &"jump", 4)
	provider.tap(AIR_JUMP_TICK, &"jump", 4)
	return provider


## Los jugadores pares empiezan corriendo a la derecha; los impares, a la izquierda.
func _direction(player_id: int) -> float:
	return 1.0 if player_id % 2 == 0 else -1.0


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
