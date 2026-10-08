extends Scenario
## Knockback en red: a la victima la lanza el proceso que la simula y los demas la ven volar en su
## titere. Por el camino de verdad (Main, lobby, RoundFlow, nivel de prueba, CombatAuthority): el
## host pone a la victima al 100 %, el atacante le da un golpe fuerte y cada proceso anota lo que ve.
##
##   sin argumentos de red   partida local con dos jugadores (no hay titeres: solo el golpe)
##   --host / --join=...     en red, un jugador por proceso
##   --attacker=<id> --victim=<id>   quien pega y quien recibe (por defecto 0 y 1)
##
## Cada proceso vuelca dos trazas en <out>.trace.json, como net_sync: la pose real de sus stickmen
## en cada tick y la pose que mostraron sus titeres en cada frame, con la hora de red de la pose.
## tools\run_net_pair.ps1 las cruza: a la misma hora, el titere debe estar donde estaba el original,
## tambien mientras vuela. Todo va por la hora de red desde el inicio de la ronda.

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const WALL_WRAP_MS: float = 100000000.0
const HIT_DISTANCE: float = 57.0
const VICTIM_PERCENT: float = 100.0
const TRACE_FROM_MS: int = 1500
const PERCENT_AT_MS: int = 2000
const ALIGN_AT_MS: int = 2600
const HIT_AT_MS: int = 3000
const END_AT_MS: int = 9000
const STRONG_HOLD_TICKS: int = 45
const LINGER_TICKS: int = 240
## La victima, al 100 %, sale a 600 px/s: recorre mas de esto antes de pararse.
const MIN_FLIGHT_DISTANCE: float = 250.0
const MAX_STUN_TICK_ERROR: int = 2
## Lo que puede diferir el tiempo que el titere se ve aturdido del aturdimiento real (ms): los
## snapshots van cada 33 ms.
const MAX_PUPPET_STUN_ERROR_MS: float = 100.0
const MAX_GET_UP_TICKS: int = 360
const MAX_STANDING_TILT: float = 0.3
const MAX_STANDING_HEIGHT_ERROR: float = 5.0
const MAX_STANDING_SPEED: float = 30.0
const PEAK_SEPARATION: float = 6.0

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _combat: CombatAuthority = null
var _role: String = "local"
var _attacker_id: int = 0
var _victim_id: int = 1
var _tick: int = 0
var _start_ms: int = 0
var _leaving: bool = false
var _tracing: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _release_tick: int = 0
var _owned: Dictionary[int, Array] = { }
var _puppets: Dictionary[int, Array] = { }
var _commit_log: PackedStringArray = PackedStringArray()
var _hit: Protocol.HitEvent = null
var _knockbacks: int = 0
var _victim_start: Vector2 = Vector2.ZERO
var _victim_distance: float = 0.0
var _stun_ticks: int = 0
var _stun_end_tick: int = -1
var _ground_tick: int = -1
var _get_up_ticks: int = -1
var _peak_separation: float = 0.0
var _invalid: bool = false
## Lo que ve quien no simula a la victima: cuanto tiempo de red paso su titere aturdido y cuanto se
## alejo de donde estaba.
var _puppet_start: Vector2 = Vector2.INF
var _puppet_distance: float = 0.0
var _puppet_stun_ms: float = 0.0
var _puppet_last_ms: int = -1
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 3600


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	# Despues de los conductores de los titeres: la traza recoge la pose de este mismo frame.
	process_priority = 100
	_attacker_id = CmdArgs.get_int("attacker", 0)
	_victim_id = CmdArgs.get_int("victim", 1)
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
	else:
		_main.start_local_game()
	if _role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif _role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	metrics["role"] = _role
	NetManager.session_ended.connect(_on_session_ended)
	_combat.hit_applied.connect(_on_hit_applied)
	_combat.hit_committed.connect(_on_hit_committed)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	if _inputs.has(_attacker_id):
		var input: PlayerInput = _inputs[_attacker_id]
		input.end_tick()
		input.set_held(AttackController.BUTTON, tick < _release_tick)
	if _tracing:
		var time_ms: float = _relay.get_tick_time_ms()
		for player_id: int in PlayerRegistry.get_local_player_ids():
			var stickman: Stickman = _spawner.get_stickman(player_id)
			if stickman != null:
				var rows: Array = _owned.get_or_add(player_id, [])
				rows.append(_make_row(time_ms, stickman.get_pose()))
	_measure_victim()
	stepped.emit()


func _process(_delta: float) -> void:
	if not _tracing or is_done():
		return
	for player_id: int in PlayerRegistry.get_player_ids():
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver == null:
			continue
		var state: SnapshotBuffer.State = driver.get_state()
		if state != SnapshotBuffer.State.INTERPOLATED and state != SnapshotBuffer.State.HELD:
			continue
		var shown: StickmanPuppet = _spawner.get_player_node(player_id) as StickmanPuppet
		var rows: Array = _puppets.get_or_add(player_id, [])
		rows.append(_make_row(float(driver.get_render_ms()), shown.get_pose()))
		if player_id == _victim_id:
			_measure_puppet(shown, driver.get_render_ms())

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	var own_players: int = 1
	if _role == "local":
		own_players = 2
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	await _wait_until(_own_players_are.bind(own_players), WAIT_TICKS, "tener jugador")
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)
	if _role != "client":
		_flow.round_end_ms = 6000
		var wanted: int = own_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	if not (PlayerRegistry.is_joined(_attacker_id) and PlayerRegistry.is_joined(_victim_id)):
		await _abort("no existen el atacante %d y la victima %d" % [_attacker_id, _victim_id])
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	if _owns(_victim_id):
		_spawner.get_stickman(_victim_id).knocked_back.connect(_on_knocked_back)
	_place_all()
	await _until_ms(TRACE_FROM_MS)
	_tracing = true
	await _until_ms(PERCENT_AT_MS)
	if _role != "client":
		MatchState.host_set_percent(_victim_id, VICTIM_PERCENT)
	await _until_ms(ALIGN_AT_MS)
	_place_all()
	await _until_ms(HIT_AT_MS)
	_expect(
		MatchState.get_percent_tenths(_victim_id) == Protocol.percent_to_tenths(VICTIM_PERCENT),
		"la victima no esta al %.0f %% antes del golpe" % VICTIM_PERCENT,
	)
	if _owns(_attacker_id):
		_inputs[_attacker_id].set_held(AttackController.BUTTON, true)
		_release_tick = _tick + STRONG_HOLD_TICKS + 1
	await _until_ms(END_AT_MS)
	_tracing = false
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


## La victima en el centro de la plataforma y el atacante a HIT_DISTANCE, cara a cara.
func _place_all() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var x: float = 0.0 if player_id == _victim_id else -HIT_DISTANCE
		var offset: float = x - stickman.get_center().x
		if absf(offset) > 0.5:
			stickman.teleport(Vector2(offset, 0.0))
		stickman.set_facing(-1 if player_id == _victim_id else 1)

# --- Medidas ---


func _on_hit_applied(hit: Protocol.HitEvent) -> void:
	_hit = hit
	_victim_start = _spawner.get_player_center(hit.victim_id)


func _on_knocked_back(_launch: Vector2) -> void:
	_knockbacks += 1


func _on_hit_committed(commit: Protocol.HitCommit) -> void:
	_commit_log.append(
		"%d:%d>%d:%d:%d"
		% [
			commit.hit_id,
			commit.attacker_id,
			commit.victim_id,
			commit.result,
			commit.percent_tenths,
		],
	)


## En el proceso que simula a la victima, desde que recibe el golpe.
func _measure_victim() -> void:
	if _hit == null or not _owns(_victim_id):
		return
	var victim: Stickman = _spawner.get_stickman(_victim_id)
	if victim == null:
		return
	_invalid = _invalid or victim.has_invalid_state()
	_peak_separation = maxf(_peak_separation, victim.get_max_joint_separation())
	_victim_distance = maxf(_victim_distance, absf(victim.get_center().x - _victim_start.x))
	if victim.is_stunned():
		_stun_ticks += 1
	elif _stun_end_tick < 0:
		_stun_end_tick = _tick
	if _stun_end_tick >= 0 and _get_up_ticks < 0:
		if _ground_tick < 0 and victim.is_grounded():
			_ground_tick = _tick
		if _ground_tick >= 0 and _is_standing(victim):
			_get_up_ticks = _tick - _ground_tick


## En los demas procesos: lo que muestra el titere de la victima.
func _measure_puppet(shown: StickmanPuppet, render_ms: int) -> void:
	if _puppet_start == Vector2.INF:
		_puppet_start = shown.get_center()
	_puppet_distance = maxf(_puppet_distance, absf(shown.get_center().x - _puppet_start.x))
	if shown.is_stunned() and _puppet_last_ms >= 0:
		_puppet_stun_ms += render_ms - _puppet_last_ms
	_puppet_last_ms = render_ms


func _is_standing(stickman: Stickman) -> bool:
	if not stickman.is_grounded():
		return false
	var height_error: float = absf(
		stickman.get_ground_distance() - SpawnManager.CONFIG.stand_height
	)
	var chest: Segment = stickman.segments[Segment.Id.CHEST]
	var tilt: float = absf(angle_difference(0.0, chest.global_rotation))
	return (
		height_error < MAX_STANDING_HEIGHT_ERROR and tilt < MAX_STANDING_TILT
		and stickman.get_velocity().length() < MAX_STANDING_SPEED
	)


func _record_final() -> void:
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var after_tenths: int = Protocol.percent_to_tenths(VICTIM_PERCENT + strong.damage)
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(_commit_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	_expect(
		MatchState.get_percent_tenths(_victim_id) == after_tenths,
		"la victima acaba al %.1f %%" % MatchState.get_percent(_victim_id),
	)
	_expect(_commit_log.size() == 1, "se cerraron %d golpes (1 esperado)" % _commit_log.size())
	if _owns(_victim_id):
		_check_owner()
	else:
		_check_viewer()
	_write_traces()


## El proceso que simula a la victima: un solo lanzamiento, con la velocidad y el aturdimiento que
## decia el golpe, y despues se levanta.
func _check_owner() -> void:
	if _hit == null:
		_problems.append("la victima no recibio el golpe")
		return
	metrics["launch_speed"] = snappedf(_hit.velocity.length(), 0.1)
	metrics["hitstun_ticks"] = _hit.hitstun_ticks
	metrics["stun_ticks"] = _stun_ticks
	metrics["victim_distance_px"] = snappedf(_victim_distance, 0.1)
	metrics["get_up_ticks"] = _get_up_ticks
	metrics["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	_expect(_combat.hits_applied == 1 and _knockbacks == 1, "la victima no salio lanzada una vez")
	_expect(not _hit.flinch, "el golpe fuerte al 100 % llego como flinch")
	_expect(
		absi(_stun_ticks - _hit.hitstun_ticks) <= MAX_STUN_TICK_ERROR,
		"aturdida %d ticks (el golpe decia %d)" % [_stun_ticks, _hit.hitstun_ticks],
	)
	_expect(
		_victim_distance >= MIN_FLIGHT_DISTANCE,
		"la victima recorrio %.0f px (min %.0f)" % [_victim_distance, MIN_FLIGHT_DISTANCE],
	)
	_expect(
		_get_up_ticks >= 0 and _get_up_ticks <= MAX_GET_UP_TICKS,
		"tarda %d ticks en levantarse (max %d)" % [_get_up_ticks, MAX_GET_UP_TICKS],
	)
	_expect(not _invalid, "estado no finito")
	_expect(_peak_separation <= PEAK_SEPARATION, "pico de separacion %.2f px" % _peak_separation)


## Un proceso que ve a la victima como titere: la ve volar igual de lejos y aturdida el mismo tiempo.
func _check_viewer() -> void:
	_expect(_combat.hits_applied == 0, "un proceso sin la victima aplico el golpe")
	if _role == "local":
		return
	var expected_ms: float = 0.0
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var result: Knockback.Result = Knockback.resolve(
		strong.compute_knockback(VICTIM_PERCENT + strong.damage),
		strong.angle_degrees,
		1,
		SpawnManager.CONFIG.max_launch_speed,
	)
	expected_ms = result.hitstun_seconds * 1000.0
	metrics["puppet_distance_px"] = snappedf(_puppet_distance, 0.1)
	metrics["puppet_stun_ms"] = snappedf(_puppet_stun_ms, 1.0)
	metrics["expected_stun_ms"] = snappedf(expected_ms, 1.0)
	_expect(
		_puppet_distance >= MIN_FLIGHT_DISTANCE,
		"el titere de la victima recorrio %.0f px (min %.0f)"
		% [_puppet_distance, MIN_FLIGHT_DISTANCE],
	)
	_expect(
		absf(_puppet_stun_ms - expected_ms) <= MAX_PUPPET_STUN_ERROR_MS,
		"el titere se vio aturdido %.0f ms (el aturdimiento son %.0f)"
		% [_puppet_stun_ms, expected_ms],
	)


## Trazas para comparar entre procesos, en el formato de net_sync: {"role", "owned", "puppets"}.
## Fila: [hora de red de la pose (ms), hora del sistema (ms), x0, y0, ... x10, y10].
func _write_traces() -> void:
	var out_path: String = CmdArgs.get_string("out")
	if out_path.is_empty() or _role == "local":
		return
	var path: String = out_path.trim_suffix(".json") + ".trace.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_problems.append("no se pudo escribir %s" % path)
		return
	file.store_string(JSON.stringify({ "role": _role, "owned": _owned, "puppets": _puppets }))
	file.close()


func _make_row(time_ms: float, pose: PackedFloat32Array) -> Array:
	var row: Array = [snappedf(time_ms, 0.01), _wall_ms()]
	for id: int in Segment.COUNT:
		row.append(snappedf(pose[id * 3], 0.01))
		row.append(snappedf(pose[id * 3 + 1], 0.01))
	return row


func _wall_ms() -> float:
	return snappedf(fmod(Time.get_unix_time_from_system() * 1000.0, WALL_WRAP_MS), 0.1)

# --- Condiciones, avance y cierre ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _all_ready(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _until_ms(offset_ms: int) -> void:
	while NetManager.now_ms() - _start_ms < offset_ms:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe()],
			)
		await stepped
		waited += 1


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
