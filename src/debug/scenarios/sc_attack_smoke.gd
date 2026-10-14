extends Scenario
## El humo del ataque (FxRig): una bocanada blanca por ataque, en el puno que golpea y en el momento
## del golpe, que deriva hacia donde va el ataque. Por el camino de verdad (Main, RoundFlow, nivel
## de prueba, SpawnManager), con la entrada del atacante escrita por el guion (boton y apuntado).
##
##   sin argumentos de red   partida local de dos jugadores; ataca el 0 y el 1 hace de rival:
##       quiet    correr, girar, saltar y levantar el escudo: ninguna bocanada
##       click    un clic normal (7-9 ticks segun la semilla) apuntando a 8 direcciones (0, 45...
##                315 grados; 90 = arriba)
##       tap      lo mismo con el toque mas corto (1 tick)
##       plain    sin apuntar, mirando a la derecha y a la izquierda (el golpe de 4c)
##       strong   el golpe cargado
##       air      un jab en pleno salto, apuntando hacia abajo y adelante
##       hit      un jab que le da al rival (los demas son al aire)
##       cut      un ataque cortado por un golpe antes de llegar a pegar: no echa humo
##     En cada ataque: 1 bocanada exacta (0 en `cut`), del atacante; sale con el hitbox encendido;
##     su punto esta a <= MAX_FIST_ERROR px de donde estaba el puno en ese mismo tick (el guion
##     apunta donde esta el puno en cada tick, por su cuenta); va hacia donde se ataca y la
##     velocidad media con la que salen sus particulas se desvia <= MAX_DRIFT_ERROR_DEG de ahi.
##     El rival no echa ninguna. El tope de particulas es el de siempre.
##     Con -Visual guarda capturas del golpe en .out/shots/fx/ (entera y el recorte del puno
##     ampliado x4).
##   --host / --join=...     en red, un jugador por proceso; ataca el del host. El host anota la hora
##       de cada bocanada; el cliente, la hora de cada bocanada del TITERE del atacante, su retraso
##       de interpolacion y si salio en el puno de la pose que mostraba y hacia donde iba el golpe.
##       tools\run_net_pair.ps1 cruza las horas: una bocanada por ataque, y la del titere como
##       mucho (retraso de interpolacion + PuffLatency) ms despues de la del original.
## Las semillas cambian la duracion del clic y las esperas.

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const ATTACKER: int = 0
const RIVAL: int = 1
const DIRECTIONS: int = 8
const WAIT_TICKS: int = 1200
const SETTLE_TICKS: int = 420
const QUIET_TICKS: int = 480
## Ticks entre un ataque y el siguiente: mas que el cooldown del jab (36) y que su duracion (32).
const SLOT_TICKS: int = 66
const STRONG_SLOT_TICKS: int = 110
const MAX_EXTRA_SLOT: int = 6
const CLICK_TICKS: int = 8
const STRONG_HOLD_TICKS: int = 45
const HIT_DISTANCE: float = 57.0
const RIVAL_PARK_X: float = 260.0
const CUT_AFTER_TICKS: int = 3
const CUT_LAUNCH: Vector2 = Vector2(-220.0, -160.0)
## Limites.
const MAX_FIST_ERROR: float = 12.0
const MAX_DRIFT_ERROR_DEG: float = 30.0
const MAX_DIRECTION_ERROR_DEG: float = 1.0
const EXPECTED_PARTICLE_CAP: int = 160
## En red: el titere apunta con el brazo, no con el dato; se le pide lo mismo que a la deriva.
const MAX_PUPPET_DIRECTION_ERROR_DEG: float = 30.0
const NET_FIRST_ATTACK_MS: int = 2500
const NET_END_MS: int = 2500
const NET_ATTACKS: int = 10
## Los ultimos ataques de red van tan seguidos como deja el cooldown del jab.
const NET_FAST_ATTACKS: int = 3
const NET_FAST_SLOT_TICKS: int = 40
const LINGER_TICKS: int = 240
const UNIX_WRAP_MS: int = 100000000
## Capturas (con -Visual): ticks tras la bocanada (recien salida, a media vida y apagandose), y
## recorte alrededor del puno.
const SHOT_DELAYS: Array[int] = [4, 12, 22]
const SHOT_CROP: int = 160
const SHOT_ZOOM: int = 4
const SHOT_LABELS: Array[String] = ["click_0", "click_45", "click_225", "strong"]

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _rig: FxRig = null
var _particles: FxParticles = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _role: String = "local"
var _tick: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _attacker: Stickman = null
## Donde estaba el puno del atacante en cada tick de fisica (lo apunta el guion por su cuenta).
var _fist_by_frame: Dictionary[int, Vector2] = { }
## Bocanadas vistas desde la ultima vez que se vacio (una fila por bocanada).
var _puffs: Array[Dictionary] = []
var _total_puffs: int = 0
var _rival_puffs: int = 0
var _attacks: int = 0
var _cut_attacks: int = 0
var _proposals: int = 0
var _rows: Array[Dictionary] = []
var _worst_fist_error: float = 0.0
var _worst_drift_error: float = 0.0
var _lowest_reach: float = INF
var _fallback_puffs: int = 0
var _shots_pending: Dictionary[String, int] = { }
## El ataque que esta en curso (para saber de cual es la captura).
var _current_label: String = ""
# En red.
var _puff_unix: Array[int] = []
var _puppet_delays: Array[int] = []
var _puppet_angles: Array[int] = []
var _net_directions: Array[Vector2] = []
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6600


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_rig = _main.get_node_or_null("FxRig") as FxRig
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	if _rig == null:
		finish(false, "Main no tiene FxRig")
		return
	_particles = _rig.get_particles()
	_rng.seed = seed_value
	_particles.set_seed(seed_value)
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
	_rig.attack_smoke_emitted.connect(_on_smoke)
	for step_index: int in NET_ATTACKS:
		var angle: float = deg_to_rad(step_index * 360.0 / DIRECTIONS)
		_net_directions.append(Vector2(cos(angle), -sin(angle)))
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	if _attacker != null and is_instance_valid(_attacker) and _attacker.is_inside_tree():
		var frame: int = Engine.get_physics_frames()
		_fist_by_frame[frame] = _attacker.get_fist_position()
		_fist_by_frame.erase(frame - 240)
	for label: String in _shots_pending.keys():
		if _shots_pending[label] == tick:
			_shots_pending.erase(label)
			_shoot(label)
	stepped.emit()

# --- Guion ---


func _run() -> void:
	await _start_match()
	if _role == "local":
		await _run_local()
	else:
		await _run_net()
	_close()


## Sesion con dos jugadores (los dos de este PC, o uno por proceso) y la partida empezada en el
## nivel de prueba. La entrada de los jugadores de este proceso la escribe el guion.
func _start_match() -> void:
	if _role == "client":
		await _wait_until(_is_client, "entrar en la sesion del host")
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	var own_players: int = 1
	if _role == "local":
		own_players = 2
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	await _wait_until(_own_players_are.bind(own_players), "tener jugador")
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)
	if _role != "client":
		var wanted: int = own_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), "los jugadores listos en el lobby")
		_expect(_flow.host_start_match(LevelLoader.LEVEL_TEST), "no se pudo empezar la partida")
	await _wait_until(_is_playing, "que empiece la ronda")
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	_attacker = _spawner.get_stickman(ATTACKER)
	if _attacker != null:
		_attacker.hit_proposed.connect(_on_proposal)
	if _role == "local":
		# Como en el juego: la camara sigue al grupo (bajo --scenario no lo hace sola).
		(_main.get_node("CameraRig") as CameraRig).auto_group = true
		var help: CanvasItem = _main.get_node_or_null("UI/DebugOverlay") as CanvasItem
		if help != null and not _is_headless():
			help.visible = false
	metrics["particle_cap"] = FxParticles.MAX_PARTICLES
	metrics["smoke_particles"] = FxParticles.SMOKE_COUNT


func _run_local() -> void:
	if _attacker == null:
		await _abort("el atacante no aparecio")
	_park_rival()
	await _wait(SETTLE_TICKS)
	_park_rival()
	await _quiet()
	var click: int = CLICK_TICKS + _rng.randi_range(-1, 1)
	metrics["click_ticks"] = click
	for step_index: int in DIRECTIONS:
		var degrees: int = roundi(step_index * 360.0 / DIRECTIONS)
		await _attack("click_%d" % degrees, _direction(degrees), click, 1)
	for step_index: int in DIRECTIONS:
		var degrees: int = roundi(step_index * 360.0 / DIRECTIONS)
		await _attack("tap_%d" % degrees, _direction(degrees), 1, 1)
	_attacker.set_facing(1)
	await _attack("plain_right", Vector2.ZERO, 2, 1)
	_attacker.set_facing(-1)
	await _attack("plain_left", Vector2.ZERO, 2, 1)
	await _attack("strong", Vector2.RIGHT, STRONG_HOLD_TICKS, 1)
	await _air_attack()
	await _hit_attack()
	await _cut_attack()
	_check_totals()


## Un rato de juego sin atacar: correr a los dos lados, saltar y levantar el escudo. Ni una bocanada.
func _quiet() -> void:
	var input: PlayerInput = _inputs[ATTACKER]
	var before: int = _total_puffs
	var bursts_before: int = _particles.get_burst_count(FxParticles.KIND_SMOKE)
	for tick: int in QUIET_TICKS:
		@warning_ignore("integer_division")
		var part: int = tick / 80
		input.end_tick()
		input.move = Vector2(1.0 if part % 2 == 0 else -1.0, 0.0) if part < 4 else Vector2.ZERO
		input.set_held(&"jump", tick % 80 >= 30 and tick % 80 < 34 and part < 4)
		input.set_held(&"block", part == 4 and tick % 80 >= 10 and tick % 80 < 50)
		await stepped
	input.end_tick()
	input.move = Vector2.ZERO
	input.set_held(&"jump", false)
	input.set_held(&"block", false)
	await _wait(240)
	metrics["quiet_puffs"] = _total_puffs - before
	_expect(
		_total_puffs == before
		and _particles.get_burst_count(FxParticles.KIND_SMOKE) == bursts_before,
		"sin atacar salieron %d bocanadas de humo" % (_total_puffs - before),
	)
	# Vuelve al centro de la plataforma antes de los ataques.
	var back: float = -_attacker.get_center().x
	if absf(back) > 1.0:
		_attacker.teleport(Vector2(back, 0.0))
	await _wait(120)


## Un ataque: apunta hacia `aim` (cero = sin apuntar), mantiene el boton `hold` ticks, lo suelta y
## espera a que acabe. Comprueba que echa `expected` bocanadas y como es cada una.
func _attack(label: String, aim: Vector2, hold: int, expected: int) -> void:
	var input: PlayerInput = _inputs[ATTACKER]
	var seq_before: int = _attacker.get_attack_seq()
	_puffs.clear()
	_current_label = label
	input.aim = aim
	await _hold_attack(input, hold)
	var slot: int = STRONG_SLOT_TICKS if hold >= STRONG_HOLD_TICKS else SLOT_TICKS
	# El guion va antes que el stickman en cada tick: lo que ve ahora paso en el tick anterior.
	var start_frame: int = -1
	if _attacker.get_attack_seq() != seq_before:
		start_frame = Engine.get_physics_frames() - 1
	for tick: int in slot + _rng.randi_range(0, MAX_EXTRA_SLOT):
		await stepped
		if start_frame < 0 and _attacker.get_attack_seq() != seq_before:
			start_frame = Engine.get_physics_frames() - 1
	var attacks: int = _attacker.get_attack_seq() - seq_before
	_attacks += attacks
	var row: Dictionary = { "label": label, "attacks": attacks, "puffs": _puffs.size() }
	_expect(attacks == 1, "%s: %d ataques (se esperaba 1)" % [label, attacks])
	_expect(
		_puffs.size() == expected,
		"%s: %d bocanadas (se esperaban %d)" % [label, _puffs.size(), expected],
	)
	if not _puffs.is_empty():
		var direction: Vector2 = aim if aim != Vector2.ZERO else Vector2(_attacker.facing, 0.0)
		_check_puff(label, _puffs[0], direction, start_frame, row)
	_rows.append(row)
	_current_label = ""
	input.aim = Vector2.ZERO


## Mantiene el boton de atacar `hold` ticks y lo suelta (el ataque sale al soltar).
func _hold_attack(input: PlayerInput, hold: int) -> void:
	input.end_tick()
	input.set_held(AttackController.BUTTON, true)
	for tick: int in hold:
		await stepped
		input.end_tick()
	input.set_held(AttackController.BUTTON, false)
	await stepped
	input.end_tick()


## Una bocanada: de quien, donde, cuando y hacia donde.
func _check_puff(
	label: String,
	puff: Dictionary,
	direction: Vector2,
	start_frame: int,
	row: Dictionary,
) -> void:
	var frame: int = puff["frame"]
	var at: Vector2 = puff["at"]
	var asked: Vector2 = puff["direction"]
	var drift: Vector2 = puff["drift"]
	var center: Vector2 = puff["center"]
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var last_tick: int = maxi(
		jab.startup_ticks + jab.active_ticks,
		strong.startup_ticks + strong.active_ticks,
	)
	if not _fist_by_frame.has(frame):
		_problems.append("%s: no se sabe donde estaba el puno en el tick de la bocanada" % label)
		return
	var fist_error: float = at.distance_to(_fist_by_frame[frame])
	var center_error: float = center.distance_to(_fist_by_frame[frame])
	var direction_error: float = rad_to_deg(absf(asked.angle_to(direction)))
	var drift_error: float = rad_to_deg(absf(drift.angle_to(direction)))
	var reach: float = puff["reach"]
	var striking: bool = puff["striking"]
	var offset: int = frame - start_frame
	row["tick"] = offset
	row["fist_error_px"] = snappedf(fist_error, 0.01)
	row["center_error_px"] = snappedf(center_error, 0.01)
	row["drift_error_deg"] = snappedf(drift_error, 0.1)
	row["drift_px_s"] = snappedf(drift.length(), 0.1)
	row["reach"] = snappedf(reach, 0.01)
	row["extended"] = striking
	_worst_fist_error = maxf(_worst_fist_error, maxf(fist_error, center_error))
	_worst_drift_error = maxf(_worst_drift_error, drift_error)
	_lowest_reach = minf(_lowest_reach, reach)
	if not striking:
		_fallback_puffs += 1
	_expect(
		fist_error <= MAX_FIST_ERROR and center_error <= MAX_FIST_ERROR,
		"%s: la bocanada sale a %.1f px del puno (sus particulas, a %.1f; max %.0f)"
		% [label, fist_error, center_error, MAX_FIST_ERROR],
	)
	_expect(
		direction_error <= MAX_DIRECTION_ERROR_DEG,
		"%s: la bocanada se pide a %.1f grados de donde va el ataque" % [label, direction_error],
	)
	_expect(
		drift_error <= MAX_DRIFT_ERROR_DEG and drift.length() > 1.0,
		"%s: el humo deriva a %.1f grados de donde va el ataque (max %.0f), a %.0f px/s"
		% [label, drift_error, MAX_DRIFT_ERROR_DEG, drift.length()],
	)
	# En el momento del golpe: con el hitbox encendido o justo al apagarse.
	_expect(
		start_frame >= 0 and offset >= jab.startup_ticks and offset <= last_tick + 1,
		"%s: la bocanada sale en el tick %d del ataque (golpea del %d al %d)"
		% [label, offset, jab.startup_ticks, last_tick],
	)


## Un jab en pleno salto, apuntando hacia abajo y adelante.
func _air_attack() -> void:
	var input: PlayerInput = _inputs[ATTACKER]
	input.end_tick()
	input.set_held(&"jump", true)
	await _wait(3)
	input.end_tick()
	input.set_held(&"jump", false)
	await _wait(12)
	_expect(not _attacker.is_grounded(), "el atacante no salto para el ataque en el aire")
	await _attack("air_315", _direction(315), 2, 1)
	await _wait(120)


## Un jab que le da al rival: tambien una sola bocanada.
func _hit_attack() -> void:
	var rival: Stickman = _spawner.get_stickman(RIVAL)
	if rival == null:
		_problems.append("no hay rival para el golpe")
		return
	rival.teleport(Vector2(_attacker.get_center().x + HIT_DISTANCE - rival.get_center().x, 0.0))
	rival.set_facing(-1)
	_attacker.set_facing(1)
	await _wait(60)
	var before: int = _proposals
	await _attack("hit", Vector2.ZERO, 2, 1)
	metrics["hit_proposals"] = _proposals - before
	_expect(_proposals - before == 1, "el jab al rival propuso %d golpes" % (_proposals - before))
	_park_rival()
	await _wait(240)


## Un ataque cortado por un golpe antes de pegar: cuenta como ataque y no echa humo.
func _cut_attack() -> void:
	var input: PlayerInput = _inputs[ATTACKER]
	var seq_before: int = _attacker.get_attack_seq()
	_puffs.clear()
	await _hold_attack(input, 2)
	await _wait(CUT_AFTER_TICKS)
	_expect(_attacker.is_attacking(), "el ataque que habia que cortar no estaba en curso")
	_attacker.apply_knockback(CUT_LAUNCH, 0.3)
	await _wait(SLOT_TICKS * 3)
	var attacks: int = _attacker.get_attack_seq() - seq_before
	_attacks += attacks
	_cut_attacks += attacks
	_rows.append({ "label": "cut", "attacks": attacks, "puffs": _puffs.size() })
	_expect(
		attacks == 1 and _puffs.is_empty(),
		"ataque cortado: %d ataques y %d bocanadas (se esperaban 1 y 0)" % [attacks, _puffs.size()],
	)


func _check_totals() -> void:
	metrics["attacks"] = _attacks
	metrics["cut_attacks"] = _cut_attacks
	metrics["puffs"] = _total_puffs
	metrics["rival_puffs"] = _rival_puffs
	metrics["rows"] = _rows
	metrics["worst_fist_error_px"] = snappedf(_worst_fist_error, 0.01)
	metrics["worst_drift_error_deg"] = snappedf(_worst_drift_error, 0.1)
	metrics["lowest_reach"] = snappedf(_lowest_reach, 0.01)
	metrics["puffs_at_end_of_strike"] = _fallback_puffs
	metrics["smoke_bursts"] = _particles.get_burst_count(FxParticles.KIND_SMOKE)
	metrics["auto_bursts"] = _rig.describe_auto()
	metrics["peak_live_particles"] = _particles.get_peak_live()
	metrics["dropped_particles"] = _particles.get_dropped_count()
	_expect(
		_total_puffs == _attacks - _cut_attacks,
		"%d bocanadas para %d ataques (%d cortados)" % [_total_puffs, _attacks, _cut_attacks],
	)
	_expect(
		_particles.get_burst_count(FxParticles.KIND_SMOKE) == _total_puffs
		and _rig.get_auto_count(FxRig.AUTO_ATTACK) == _total_puffs,
		"rafagas de humo: %d, y bocanadas avisadas: %d"
		% [_particles.get_burst_count(FxParticles.KIND_SMOKE), _total_puffs],
	)
	_expect(_rival_puffs == 0, "el rival, que no ataca, echo %d bocanadas" % _rival_puffs)
	_expect(
		FxParticles.MAX_PARTICLES == EXPECTED_PARTICLE_CAP,
		"el tope de particulas es %d (era %d)" % [FxParticles.MAX_PARTICLES, EXPECTED_PARTICLE_CAP],
	)
	_expect(_particles.get_dropped_count() == 0, "se descartaron particulas")

# --- En red ---


func _run_net() -> void:
	var start_ms: int = MatchState.start_time_ms
	while NetManager.now_ms() - start_ms < NET_FIRST_ATTACK_MS:
		await stepped
	if _role == "host":
		if _attacker == null:
			await _abort("el atacante no aparecio en el host")
		var input: PlayerInput = _inputs[ATTACKER]
		for index: int in NET_ATTACKS:
			input.aim = _net_directions[index]
			await _hold_attack(input, CLICK_TICKS if index < NET_ATTACKS - NET_FAST_ATTACKS else 2)
			var fast: bool = index >= NET_ATTACKS - NET_FAST_ATTACKS
			await _wait(NET_FAST_SLOT_TICKS if fast else SLOT_TICKS)
		metrics["attacks"] = _attacker.get_attack_seq()
		_expect(
			_attacker.get_attack_seq() == NET_ATTACKS,
			"el host disparo %d ataques (se esperaban %d)"
			% [_attacker.get_attack_seq(), NET_ATTACKS],
		)
	else:
		# Lo que tarda el host en dar todos sus golpes, y un poco mas.
		var slow: int = NET_ATTACKS - NET_FAST_ATTACKS
		var plan_ticks: int = (
			slow * (SLOT_TICKS + CLICK_TICKS + 1) + NET_FAST_ATTACKS * (NET_FAST_SLOT_TICKS + 3)
		)
		@warning_ignore("integer_division")
		var plan_ms: int = plan_ticks * 1000 / Engine.physics_ticks_per_second
		while NetManager.now_ms() - start_ms < NET_FIRST_ATTACK_MS + plan_ms + NET_END_MS:
			await stepped
	metrics["smoke_puffs"] = _total_puffs
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	_expect(
		_total_puffs == NET_ATTACKS,
		"%d bocanadas para %d ataques" % [_total_puffs, NET_ATTACKS],
	)
	_expect(_rival_puffs == 0, "el jugador que no ataca echo %d bocanadas" % _rival_puffs)
	if _role == "host":
		metrics["puff_unix_ms"] = _puff_unix
		await _wait_until(_no_peers, "que se vayan los clientes")
	else:
		metrics["puppet_puff_unix_ms"] = _puff_unix
		metrics["puppet_delay_ms"] = _puppet_delays
		metrics["puppet_direction_error_deg"] = _puppet_angles
		metrics["worst_fist_error_px"] = snappedf(_worst_fist_error, 0.01)
		await _wait(LINGER_TICKS)

# --- Cada bocanada ---


func _on_smoke(player_id: int, at: Vector2, direction: Vector2) -> void:
	if player_id != ATTACKER:
		_rival_puffs += 1
		return
	_total_puffs += 1
	_puff_unix.append(_unix_ms())
	_puffs.append(
		{
			"player_id": player_id,
			"frame": Engine.get_physics_frames(),
			"at": at,
			"direction": direction,
			"drift": _particles.get_last_burst_velocity(),
			"center": _particles.get_last_burst_center(),
			"reach": FxRig.get_arm_reach(_attacker) if _attacker != null else 0.0,
			"striking": (_attacker != null and _attacker.get_attack_controller().is_hitbox_active()),
		}
	)
	if SHOT_LABELS.has(_current_label) and not _is_headless():
		for delay: int in SHOT_DELAYS:
			_shots_pending["%s_t%02d" % [_current_label, delay]] = _tick + delay
	if _role == "client":
		_check_puppet_puff(at, direction)


## (Cliente) La bocanada del titere del atacante: en el puno de la pose que muestra y hacia donde
## iba el golpe numero `_total_puffs` del plan.
func _check_puppet_puff(at: Vector2, direction: Vector2) -> void:
	var shown: StickmanPuppet = _spawner.get_player_node(ATTACKER) as StickmanPuppet
	var driver: PuppetDriver = _relay.get_driver(ATTACKER)
	if shown == null or driver == null:
		_problems.append("el atacante no es un titere en el cliente")
		return
	_puppet_delays.append(driver.get_delay_ms())
	var fist_error: float = at.distance_to(
		FxRig.get_pose_fist(shown.get_pose(), shown.is_striking_far())
	)
	_worst_fist_error = maxf(_worst_fist_error, fist_error)
	_expect(
		fist_error <= MAX_FIST_ERROR,
		"la bocanada %d del titere sale a %.1f px de su puno" % [_total_puffs, fist_error],
	)
	if _total_puffs > _net_directions.size():
		return
	var wanted: Vector2 = _net_directions[_total_puffs - 1]
	var error: float = rad_to_deg(absf(direction.angle_to(wanted)))
	_puppet_angles.append(roundi(error))
	_expect(
		error <= MAX_PUPPET_DIRECTION_ERROR_DEG,
		"la bocanada %d del titere va a %.0f grados de donde iba el golpe (max %.0f)"
		% [_total_puffs, error, MAX_PUPPET_DIRECTION_ERROR_DEG],
	)


func _on_proposal(_proposal: HitProposal) -> void:
	_proposals += 1

# --- Capturas ---


## Guarda la captura del frame y un recorte ampliado alrededor del puno del atacante.
func _shoot(label: String) -> void:
	var fist: Vector2 = _attacker.get_fist_position()
	var to_pixels: Transform2D = get_viewport().get_final_transform() * get_viewport().get_canvas_transform()
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if get_viewport().use_hdr_2d:
		image = ShotImage.to_srgb8(image)
	else:
		image.convert(Image.FORMAT_RGB8)
	_save_image(image, "humo_%s" % label)
	var at: Vector2i = Vector2i(to_pixels * fist)
	@warning_ignore("integer_division")
	var corner: Vector2i = at - Vector2i(SHOT_CROP / 2, SHOT_CROP / 2)
	var region: Rect2i = Rect2i(corner, Vector2i(SHOT_CROP, SHOT_CROP)).intersection(
		Rect2i(Vector2i.ZERO, image.get_size())
	)
	if region.size.x < 8 or region.size.y < 8:
		return
	var crop: Image = image.get_region(region)
	crop.resize(region.size.x * SHOT_ZOOM, region.size.y * SHOT_ZOOM, Image.INTERPOLATE_NEAREST)
	_save_image(crop, "humo_%s_x%d" % [label, SHOT_ZOOM])


func _save_image(image: Image, shot_name: String) -> void:
	var folder: String = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(
		"shots/fx"
	)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("%s.png" % shot_name)
	var error: Error = image.save_png(path)
	if error != OK:
		_problems.append("no se pudo guardar %s (error %d)" % [path, error])
	metrics["shot_%s" % shot_name] = path

# --- Ayudas ---


## Direccion de un angulo matematico en grados: 90 = hacia arriba (Y de pantalla negativa).
func _direction(degrees: int) -> Vector2:
	return Vector2(cos(deg_to_rad(degrees)), -sin(deg_to_rad(degrees)))


## El rival, lejos del atacante: los ataques son al aire.
func _park_rival() -> void:
	var rival: Stickman = _spawner.get_stickman(RIVAL)
	if rival == null or _attacker == null:
		return
	var offset: float = _attacker.get_center().x + RIVAL_PARK_X - rival.get_center().x
	if absf(offset) > 1.0:
		rival.teleport(Vector2(offset, 0.0))


func _unix_ms() -> int:
	return int(fmod(Time.get_unix_time_from_system() * 1000.0, float(UNIX_WRAP_MS)))


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _is_playing() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _all_ready(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()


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


func _wait_until(condition: Callable, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= WAIT_TICKS:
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
	if _role != "local":
		NetManager.leave()
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))
