extends Scenario
## Golpes validados por el host, de punta a punta y por el camino de verdad (Main, lobby, RoundFlow,
## nivel de prueba, CombatAuthority). El mismo guion corre en local, en red 1+1 y en red 2+1: un
## jugador (el atacante) pega a otro (la victima) y todos los procesos deben acabar con el mismo % y
## los mismos golpes confirmados, en el mismo orden.
##
##   sin argumentos de red   partida local con dos jugadores (KB1 y KB2)
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto, 2 para "2 + 1"
##   --attacker=<id> --victim=<id>   quien pega y quien recibe (por defecto 0 y 1). Actua el
##                           proceso que simula a cada uno; los demas jugadores solo miran.
##   --plan=basic            5 jabs (% = 25.0 exacto), un golpe fuerte (lanza), y despues las
##                           peticiones falsas, una por motivo de descarte: ninguna cambia nada.
##   --plan=mute             el proceso de la victima no responde nunca al host (como colgado): el
##                           host da cada golpe por bueno a los 400 ms y la victima sale lanzada
##                           entonces. Despues, un golpe a una victima que el host hace reaparecer
##                           antes de cerrarlo: no cuenta (VOID). Y uno mas a la vida nueva.
##   --place-late=<ticks>    (prueba de regresion, en red) el proceso que NO es el host coloca a sus
##                           jugadores esos ticks tarde para la peticion "desde lejos" (la peticion sale
##                           a su hora de siempre).
##   --far-late=<ticks>      (prueba de regresion, en red) el proceso que NO es el host envia esos ticks
##                           tarde la peticion "desde lejos": llega cuando el host ya habria cerrado la
##                           ronda si no la esperase.
##   --phase-late=<ticks>    (prueba de regresion, en red) lo mismo con la peticion de "fuera de PLAYING".
## En local, sin --plan, las semillas 4 o mas corren el plan mute; las pares ponen al atacante a la
## derecha mirando a la izquierda.
##
## Todo va por la hora de red desde el inicio de la ronda (la misma en todos los procesos): a cada
## hora, cada proceso hace lo que le toca a SUS jugadores. Los stickmen se colocan en su sitio antes
## de cada golpe (la victima en el centro de la plataforma, el atacante a 57 px). El guion es una
## corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const UNIX_WRAP_MS: int = 100000000
const HIT_DISTANCE: float = 57.0
const BYSTANDER_DISTANCE: float = 160.0
## Para la peticion "desde demasiado lejos": victima y atacante a 1000 px, los dos sobre la plataforma.
const FAR_VICTIM_X: float = -450.0
const FAR_ATTACKER_X: float = 550.0
const JABS: int = 5
const FIRST_JAB_MS: int = 2500
const JAB_SPACING_MS: int = 2000
## Antes de cada golpe cada proceso recoloca a sus jugadores.
const ALIGN_LEAD_MS: int = 400
const TAP_TICKS: int = 2
const STRONG_HOLD_TICKS: int = 45
const STRONG_SETTLE_MS: int = 3600
const FORGE_SPACING_MS: int = 300
## Lo que se deja a los titeres para llegar a su sitio antes de la peticion "desde lejos".
const FAR_SETTLE_MS: int = 1000
const AFTER_HIT_MS: int = 1500
const LINGER_TICKS: int = 240
const LAUNCH_WINDOW_TICKS: int = 60
## Un golpe que lanza mueve a la victima al menos esto en LAUNCH_WINDOW_TICKS; un flinch, como mucho
## FLINCH_MAX_MOVE.
const MIN_LAUNCH_MOVE: float = 40.0
const FLINCH_MAX_MOVE: float = 20.0
const TIMEOUT_TOLERANCE_MS: int = 60
const MAX_STANDING_TILT: float = 0.3
const MAX_STANDING_HEIGHT_ERROR: float = 5.0
const REACTION_WAIT_MS: int = 1500
const RESULT_NAMES: PackedStringArray = ["?", "HIT", "PARRIED", "REFLECTED", "VOID"]

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _combat: CombatAuthority = null
var _role: String = "local"
var _plan: String = "basic"
var _attacker_id: int = 0
var _victim_id: int = 1
var _local_players: int = 1
var _side: int = 1
var _tick: int = 0
var _start_ms: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _release_tick: Dictionary[int, int] = { }
var _jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
var _strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)

var _commit_log: PackedStringArray = PackedStringArray()
var _hit_commits: int = 0
var _percent_changes: int = 0
## Hora de la maquina de cada propuesta y de cada lanzamiento aplicado: clave "atacante:ataque".
var _proposal_unix: Dictionary[String, int] = { }
var _applied_unix: Dictionary[String, int] = { }
## Lo mismo en ticks de este proceso (solo sirve cuando atacante y victima son de este proceso).
var _proposal_tick: Dictionary[String, int] = { }
var _applied_tick: Dictionary[String, int] = { }
var _last_proposal: HitProposal = null
var _forge_on_proposal: bool = false
var _watches: Array[LaunchWatch] = []
var _launches: Array[Dictionary] = []
var _standing_at_hit: Array[bool] = []
## Lo que tarda el atacante en VER reaccionar al titere de la victima, por golpe (ms).
var _reaction_ms: Array[int] = []
var _reaction_since_unix: int = -1
var _hits_expected: int = 0
var _forged_sent: PackedStringArray = PackedStringArray()
var _expected_discards: Dictionary[int, int] = { }
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 5400


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	# Despues de los conductores de los titeres: se mira la pose de este mismo frame.
	process_priority = 100
	_attacker_id = CmdArgs.get_int("attacker", 0)
	_victim_id = CmdArgs.get_int("victim", 1)
	_side = -1 if seed_value % 2 == 0 else 1
	var default_plan: String = "basic"
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
		_local_players = CmdArgs.get_int("local-players", 1) if _role == "host" else 1
	else:
		_main.start_local_game()
		_local_players = 2
		if seed_value >= 4:
			default_plan = "mute"
	_plan = CmdArgs.get_string("plan", default_plan)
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
	metrics["plan"] = _plan
	metrics["side"] = _side
	NetManager.session_ended.connect(_on_session_ended)
	_combat.hit_proposed.connect(_on_hit_proposed)
	_combat.hit_applied.connect(_on_hit_applied)
	_combat.hit_committed.connect(_on_hit_committed)
	MatchState.percent_changed.connect(_on_percent_changed)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	for player_id: int in _inputs:
		var input: PlayerInput = _inputs[player_id]
		var release_tick: int = _release_tick.get(player_id, 0)
		input.end_tick()
		input.set_held(AttackController.BUTTON, tick < release_tick)
	_step_watches()
	stepped.emit()


func _process(_delta: float) -> void:
	# Cuando ve el atacante que su golpe ha hecho efecto: el titere de la victima pasa a "aturdido".
	if _reaction_since_unix < 0:
		return
	var driver: PuppetDriver = _relay.get_driver(_victim_id)
	var waited: int = posmod(_unix_ms() - _reaction_since_unix, UNIX_WRAP_MS)
	if driver != null and driver.has_flag(RagdollCodec.Flag.HITSTUN):
		_reaction_ms.append(waited)
		_reaction_since_unix = -1
	elif driver == null or waited > REACTION_WAIT_MS:
		_reaction_ms.append(-1)
		_reaction_since_unix = -1

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	if _role != "client":
		_flow.round_end_ms = 6000
		var wanted: int = _local_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	if not (PlayerRegistry.is_joined(_attacker_id) and PlayerRegistry.is_joined(_victim_id)):
		await _abort("no existen el atacante %d y la victima %d" % [_attacker_id, _victim_id])
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	if _plan == "mute" and _owns(_victim_id):
		_combat.debug_never_answer = true
	_place_all()
	for index: int in JABS:
		await _hit_at(FIRST_JAB_MS + index * JAB_SPACING_MS, TAP_TICKS)
	var after_jabs_ms: int = FIRST_JAB_MS + JABS * JAB_SPACING_MS
	await _until_ms(after_jabs_ms - ALIGN_LEAD_MS - 100)
	_record_after_jabs()
	if _plan == "mute":
		await _run_mute_tail(after_jabs_ms)
	else:
		await _run_basic_tail(after_jabs_ms)
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


## Un golpe fuerte que lanza, y despues las peticiones falsas.
func _run_basic_tail(from_ms: int) -> void:
	await _hit_at(from_ms, STRONG_HOLD_TICKS)
	var at_ms: int = from_ms + STRONG_SETTLE_MS
	await _until_ms(at_ms)
	_expect_percent("tras el golpe fuerte", JABS * _jab.damage + _strong.damage)
	var forgeries: Array[Callable] = [
		_forge_not_owner,
		_forge_self,
		_forge_unknown_attack,
		_forge_victim_life,
		_forge_attacker_life,
		_forge_duplicate,
		_forge_malformed,
	]
	for forgery: Callable in forgeries:
		at_ms += FORGE_SPACING_MS
		await _until_ms(at_ms)
		if _owns(_attacker_id):
			forgery.call()
	# Demasiado rapido: un jab de verdad y, en cuanto lo detecta, otro "ataque" con el numero siguiente.
	at_ms += FORGE_SPACING_MS + ALIGN_LEAD_MS
	_forge_on_proposal = _owns(_attacker_id)
	_expected_discards[CombatAuthority.Discard.COOLDOWN] = 1
	await _hit_at(at_ms, TAP_TICKS)
	at_ms += AFTER_HIT_MS
	await _until_ms(at_ms)
	_forge_on_proposal = false
	var total: float = (JABS + 1) * _jab.damage + _strong.damage
	_expect_percent("tras el jab con peticion repetida", total)
	# Desde demasiado lejos: los dos a 1000 px, cuando el host ya los ve ahi.
	await _lag_by("place-late")
	_place_far()
	# FAR_SETTLE_MS desde que se coloca de verdad (no desde la hora del guion): un proceso que va tarde no
	# envia la peticion pegada a su colocacion, cuando el host aun no lo ve lejos.
	var placed_ms: int = NetManager.now_ms() - _start_ms
	at_ms += FAR_SETTLE_MS
	await _until_ms(maxi(at_ms, placed_ms + FAR_SETTLE_MS))
	if _owns(_attacker_id):
		await _lag_by("far-late")
		_forge_far()
	_expected_discards[CombatAuthority.Discard.DISTANCE] = 1
	# Fuera de PLAYING: el host cierra la ronda y llega otra peticion, por lo demas valida.
	at_ms += FORGE_SPACING_MS
	await _until_ms(at_ms)
	if _role != "client":
		# La peticion de lejos llega de otro proceso: el host no cierra la ronda hasta haberla rechazado (si
		# no, llegaria con la ronda cerrada y se descartaria por la fase, no por la distancia).
		await _wait_until(_distance_denial_seen, WAIT_TICKS, "el rechazo de la peticion de lejos")
		_expect(_flow.host_end_round(_attacker_id), "el host no pudo cerrar la ronda")
	await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el fin de ronda")
	_place_all()
	await _until_ms(at_ms + FAR_SETTLE_MS)
	if _owns(_attacker_id):
		await _lag_by("phase-late")
		_forge_valid("fuera de PLAYING")
	_expected_discards[CombatAuthority.Discard.PHASE] = 1
	await _until_ms(at_ms + FAR_SETTLE_MS + AFTER_HIT_MS)
	if _role != "client":
		# Lo mismo con la peticion de fuera de PLAYING: se espera a que el host la haya rechazado antes de
		# contar los descartes.
		await _wait_until(
			_phase_denial_seen,
			WAIT_TICKS,
			"el rechazo de la peticion de fuera de juego",
		)
	_expect_percent("al final", total)
	_hits_expected = JABS + 2


## Con el dueno de la victima mudo: un golpe a una victima que reaparece antes de cerrarse (VOID) y
## otro a la vida nueva.
func _run_mute_tail(from_ms: int) -> void:
	await _hit_at(from_ms, TAP_TICKS)
	if _role != "client":
		# En cuanto el host tiene el golpe a medias, hace reaparecer a la victima en su sitio.
		await _wait_until(_host_has_pending, WAIT_TICKS, "que el host acepte el golpe")
		_spawner.host_spawn_player(_victim_id, Vector2(_slot_x(_victim_id), -70.0))
	await _until_ms(from_ms + AFTER_HIT_MS)
	_expect_percent("tras el golpe a la vida anterior", 0.0)
	_expect(
		_spawner.get_life_id(_victim_id) == 1,
		"la victima deberia ir por la vida 1 y va por la %d" % _spawner.get_life_id(_victim_id),
	)
	_expect(
		not _commit_log.is_empty() and _commit_log[-1].contains(":VOID:"),
		"el golpe a la vida anterior no se cerro como VOID: %s" % " ".join(_commit_log),
	)
	await _hit_at(from_ms + JAB_SPACING_MS + AFTER_HIT_MS, TAP_TICKS)
	await _until_ms(from_ms + JAB_SPACING_MS + 2 * AFTER_HIT_MS)
	_expect_percent("tras el golpe a la vida nueva", _jab.damage)
	_hits_expected = JABS + 2
	if _role != "client":
		_expect(_flow.host_end_round(_attacker_id), "el host no pudo cerrar la ronda")
	await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el fin de ronda")


## Recoloca a todos un poco antes y, a la hora `at_ms`, el proceso del atacante pulsa atacar
## `hold_ticks` ticks (2 = jab; 45 = golpe fuerte, que sale al soltar).
func _hit_at(at_ms: int, hold_ticks: int) -> void:
	await _until_ms(at_ms - ALIGN_LEAD_MS)
	_place_all()
	await _until_ms(at_ms)
	if _owns(_victim_id):
		_standing_at_hit.append(_is_standing(_spawner.get_stickman(_victim_id)))
	if _owns(_attacker_id):
		_inputs[_attacker_id].set_held(AttackController.BUTTON, true)
		_release_tick[_attacker_id] = _tick + hold_ticks + 1

# --- Colocacion ---


## Sitio de cada jugador: la victima en el centro de la plataforma, el atacante a HIT_DISTANCE
## mirandola, y los demas apartados.
func _slot_x(player_id: int) -> float:
	if player_id == _victim_id:
		return 0.0
	if player_id == _attacker_id:
		return -_side * HIT_DISTANCE
	return _side * (BYSTANDER_DISTANCE + 60.0 * player_id)


func _place_all() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_place(player_id, _slot_x(player_id))


func _place_far() -> void:
	if _owns(_victim_id):
		_place(_victim_id, _side * FAR_VICTIM_X)
	if _owns(_attacker_id):
		_place(_attacker_id, _side * FAR_ATTACKER_X)


func _place(player_id: int, x: float) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		return
	var offset: float = x - stickman.get_center().x
	if absf(offset) > 0.5:
		stickman.teleport(Vector2(offset, 0.0))
	if player_id == _attacker_id:
		stickman.set_facing(_side)


func _is_standing(stickman: Stickman) -> bool:
	if stickman == null or not stickman.is_grounded():
		return false
	var height_error: float = absf(
		stickman.get_ground_distance() - SpawnManager.CONFIG.stand_height
	)
	var chest: Segment = stickman.segments[Segment.Id.CHEST]
	var tilt: float = absf(angle_difference(0.0, chest.global_rotation))
	return height_error < MAX_STANDING_HEIGHT_ERROR and tilt < MAX_STANDING_TILT

# --- Peticiones falsas (las envia el proceso del atacante, saltandose a CombatAuthority) ---


## Una peticion que el host aceptaria: el atacante de verdad contra la victima de verdad, con el
## numero de ataque que tocaria despues del ultimo de verdad.
func _make_request() -> Protocol.HitRequest:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = _attacker_id
	request.attacker_life = _spawner.get_life_id(_attacker_id)
	request.victim_id = _victim_id
	request.victim_life = _spawner.get_life_id(_victim_id)
	request.attack_id = ContentDB.ATTACK_JAB
	request.attack_seq = _spawner.get_stickman(_attacker_id).get_attack_seq() + 1
	request.hit_position = _spawner.get_player_center(_victim_id)
	request.facing = _side
	return request


func _send_forged(label: String, request: Protocol.HitRequest) -> void:
	_forged_sent.append(label)
	NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))


## El atacante es un jugador de OTRO proceso. En local todos son de este: no se puede falsificar.
func _forge_not_owner() -> void:
	for player_id: int in PlayerRegistry.get_player_ids():
		if not PlayerRegistry.is_local(player_id):
			var request: Protocol.HitRequest = _make_request()
			request.attacker_id = player_id
			request.attacker_life = _spawner.get_life_id(player_id)
			request.victim_id = _attacker_id
			request.victim_life = _spawner.get_life_id(_attacker_id)
			request.attack_seq = 1
			_send_forged("atacante ajeno", request)
			return


func _forge_self() -> void:
	var request: Protocol.HitRequest = _make_request()
	request.victim_id = _attacker_id
	request.victim_life = request.attacker_life
	_send_forged("a si mismo", request)


func _forge_unknown_attack() -> void:
	var request: Protocol.HitRequest = _make_request()
	request.attack_id = 99
	_send_forged("ataque desconocido", request)


func _forge_victim_life() -> void:
	var request: Protocol.HitRequest = _make_request()
	request.victim_life += 1
	_send_forged("otra vida de la victima", request)


func _forge_attacker_life() -> void:
	var request: Protocol.HitRequest = _make_request()
	request.attacker_life += 1
	_send_forged("otra vida del atacante", request)


## El ultimo golpe de verdad, otra vez.
func _forge_duplicate() -> void:
	var request: Protocol.HitRequest = _make_request()
	request.attack_seq = _last_proposal.attack_seq
	request.attack_id = _last_proposal.attack_id
	_send_forged("repetido", request)


func _forge_malformed() -> void:
	_forged_sent.append("malformado")
	NetManager.send_request(Protocol.Request.HIT, PackedByteArray([1, 2, 3]))


func _forge_far() -> void:
	_send_forged("desde 1000 px", _make_request())


func _forge_valid(label: String) -> void:
	_send_forged(label, _make_request())


## Lo que el host debe haber descartado: una peticion por motivo (las que este guion pudo enviar).
func _expected_discard_text() -> String:
	var expected: Dictionary[int, int] = _expected_discards.duplicate()
	for reason: int in [
		CombatAuthority.Discard.MALFORMED,
		CombatAuthority.Discard.SELF,
		CombatAuthority.Discard.UNKNOWN_ATTACK,
		CombatAuthority.Discard.ATTACKER_LIFE,
		CombatAuthority.Discard.VICTIM_LIFE,
		CombatAuthority.Discard.DUPLICATE_SEQ,
	]:
		expected[reason] = 1
	# El proceso del atacante solo puede suplantar a un jugador de otro proceso si hay alguno.
	if PlayerRegistry.get_owner_peer(_attacker_id) != 0:
		for player_id: int in PlayerRegistry.get_player_ids():
			var same_owner: bool = (
				PlayerRegistry.get_owner_peer(player_id)
				== PlayerRegistry.get_owner_peer(_attacker_id)
			)
			if not same_owner:
				expected[CombatAuthority.Discard.NOT_OWNER] = 1
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in CombatAuthority.Discard.size():
		if expected.get(reason, 0) > 0:
			parts.append("%s:%d" % [CombatAuthority.DISCARD_NAMES[reason], expected[reason]])
	return " ".join(parts)

# --- Medidas ---


func _on_hit_proposed(proposal: HitProposal) -> void:
	_last_proposal = proposal
	_proposal_unix[_key(proposal.attacker_id, proposal.attack_seq)] = _unix_ms()
	_proposal_tick[_key(proposal.attacker_id, proposal.attack_seq)] = _tick
	if _relay.get_driver(_victim_id) != null:
		_reaction_since_unix = _unix_ms()
	if _forge_on_proposal:
		# El "ataque siguiente", pegado a este: sale por la red justo detras de la peticion de verdad
		# (CombatAuthority la envia en este mismo tick, antes de que el guion vuelva a correr).
		_forge_on_proposal = false
		_send_cooldown_forgery.call_deferred(proposal.attack_seq + 1)


func _send_cooldown_forgery(attack_seq: int) -> void:
	var request: Protocol.HitRequest = _make_request()
	request.attack_seq = attack_seq
	_send_forged("demasiado rapido", request)


func _on_hit_applied(hit: Protocol.HitEvent) -> void:
	_applied_unix[_key(hit.attacker_id, hit.attack_seq)] = _unix_ms()
	_applied_tick[_key(hit.attacker_id, hit.attack_seq)] = _tick
	var watch: LaunchWatch = LaunchWatch.new()
	watch.hit = hit
	watch.start = _spawner.get_player_center(hit.victim_id)
	watch.life = hit.victim_life
	_watches.append(watch)


func _step_watches() -> void:
	for watch: LaunchWatch in _watches:
		if watch.ticks >= LAUNCH_WINDOW_TICKS:
			continue
		watch.ticks += 1
		if _spawner.get_life_id(watch.hit.victim_id) == watch.life:
			var center: Vector2 = _spawner.get_player_center(watch.hit.victim_id)
			watch.move = maxf(watch.move, center.distance_to(watch.start))
			watch.stunned = watch.stunned or _spawner.get_stickman(watch.hit.victim_id).is_stunned()
		if watch.ticks == LAUNCH_WINDOW_TICKS:
			_launches.append(
				{
					"hit": watch.hit.hit_id,
					"attack": watch.hit.attack_id,
					"flinch": watch.hit.flinch,
					"speed": snappedf(watch.hit.velocity.length(), 0.1),
					"move_px": snappedf(watch.move, 0.1),
					"stunned": watch.stunned,
				},
			)


func _on_hit_committed(commit: Protocol.HitCommit) -> void:
	_commit_log.append(
		"%d:%d>%d:%s:%d"
		% [
			commit.hit_id,
			commit.attacker_id,
			commit.victim_id,
			RESULT_NAMES[commit.result],
			commit.percent_tenths,
		],
	)
	if commit.result == Protocol.HitResult.HIT:
		_hit_commits += 1
		# El % ya es el del evento, y solo ha cambiado al confirmarse un golpe.
		_expect(
			MatchState.get_percent_tenths(commit.victim_id) == commit.percent_tenths,
			"tras confirmar el golpe %d el %% no es el del evento" % commit.hit_id,
		)


func _on_percent_changed(_player_id: int, _percent: float) -> void:
	_percent_changes += 1


func _record_after_jabs() -> void:
	metrics["percent_after_jabs"] = "%.1f" % MatchState.get_percent(_victim_id)
	_expect_percent("tras %d jabs" % JABS, JABS * _jab.damage)
	_expect(
		MatchState.get_percent_tenths(_victim_id) == JABS * Protocol.percent_to_tenths(_jab.damage),
		"tras los jabs el % no es exacto",
	)
	_expect(
		MatchState.get_percent_tenths(_attacker_id) == 0,
		"el atacante tiene %.1f %%" % MatchState.get_percent(_attacker_id),
	)
	# Lo minimo para jugar sin HUD: el % de cada jugador se lee en la ayuda de la partida.
	var overlay: DebugOverlay = _main.get_node_or_null("UI/DebugOverlay") as DebugOverlay
	var wanted: String = "J%d  %.1f %%" % [_victim_id + 1, JABS * _jab.damage]
	_expect(
		overlay != null and overlay.visible and overlay.build_text().contains(wanted),
		"la ayuda en pantalla no muestra '%s'" % wanted,
	)


func _expect_percent(moment: String, percent: float) -> void:
	_expect(
		MatchState.get_percent_tenths(_victim_id) == Protocol.percent_to_tenths(percent),
		"%s la victima esta al %.1f %% (se esperaba %.1f)"
		% [moment, MatchState.get_percent(_victim_id), percent],
	)


func _record_final() -> void:
	var sim_on: bool = NetManager.is_online() and NetManager.get_net_sim().is_enabled()
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(_commit_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["player_nodes"] = _spawner.describe()
	metrics["net_sim"] = NetManager.get_net_sim().describe() if sim_on else "apagado"
	metrics["proposal_unix_ms"] = _proposal_unix
	metrics["applied_unix_ms"] = _applied_unix
	metrics["launches"] = _launches
	metrics["reaction_ms"] = _reaction_ms
	metrics["victim_standing_at_hit"] = _standing_at_hit
	metrics["forged_sent"] = ", ".join(_forged_sent)
	metrics["proposals_seen"] = _combat.proposals_seen
	metrics["requests_sent"] = _combat.requests_sent
	metrics["hits_applied"] = _combat.hits_applied
	metrics["late_applies"] = _combat.late_applies
	_expect(
		_commit_log.size() == _hits_expected,
		"se cerraron %d golpes (se esperaban %d): %s"
		% [_commit_log.size(), _hits_expected, " ".join(_commit_log)],
	)
	# El % solo cambia al confirmarse un golpe (y al reaparecer, que lo deja en 0).
	_expect(
		_percent_changes == _hit_commits + _get_reset_count(),
		"el %% cambio %d veces con %d golpes confirmados" % [_percent_changes, _hit_commits],
	)
	if _owns(_attacker_id):
		_expect(
			_combat.proposals_seen == _hits_expected and _combat.requests_sent == _hits_expected,
			"el atacante propuso %d golpes y envio %d (se esperaban %d)"
			% [_combat.proposals_seen, _combat.requests_sent, _hits_expected],
		)
	else:
		_expect(_combat.proposals_seen == 0, "un proceso que no ataca propuso golpes")
	if _owns(_victim_id):
		_check_victim_side()
	else:
		_expect(_combat.hits_applied == 0, "un proceso sin la victima aplico golpes")
	if _role != "client":
		_check_host_side(sim_on)
	# Con atacante y victima en este proceso, de la propuesta al lanzamiento en ticks (en red lo
	# mide el lanzador cruzando las horas de los volcados).
	var latencies: Array[int] = []
	for key: String in _applied_tick:
		if _proposal_tick.has(key):
			latencies.append(_applied_tick[key] - _proposal_tick[key])
	metrics["local_hit_latency_ticks"] = latencies


## En el proceso que simula a la victima: cada golpe confirmado la lanzo una vez; los flinch no la
## mueven del sitio y el golpe fuerte si.
func _check_victim_side() -> void:
	var void_hits: int = 1 if _plan == "mute" else 0
	var applied_expected: int = _hits_expected - void_hits
	_expect(
		_combat.hits_applied == applied_expected,
		"la victima recibio %d lanzamientos (se esperaban %d)"
		% [_combat.hits_applied, applied_expected],
	)
	var late_expected: int = applied_expected if _plan == "mute" else 0
	_expect(
		_combat.late_applies == late_expected,
		"%d lanzamientos se aplicaron al confirmarse (se esperaban %d)"
		% [_combat.late_applies, late_expected],
	)
	_expect(_launches.size() == applied_expected, "no se midieron todos los lanzamientos")
	for standing: bool in _standing_at_hit:
		_expect(standing, "la victima no estaba de pie al recibir un golpe")
	var flinches: int = 0
	var strong_launches: int = 0
	for launch: Dictionary in _launches:
		var move: float = launch["move_px"]
		var is_flinch: bool = launch["flinch"]
		var stunned: bool = launch["stunned"]
		_expect(stunned, "el golpe %d no aturdio a la victima" % launch["hit"])
		if is_flinch:
			flinches += 1
			_expect(
				move <= FLINCH_MAX_MOVE,
				"un flinch movio a la victima %.1f px (max %.0f)" % [move, FLINCH_MAX_MOVE],
			)
		elif launch["attack"] == ContentDB.ATTACK_STRONG_PUNCH:
			strong_launches += 1
			_expect(
				move >= MIN_LAUNCH_MOVE,
				"el golpe fuerte movio a la victima %.1f px en %d ticks (min %.0f)"
				% [move, LAUNCH_WINDOW_TICKS, MIN_LAUNCH_MOVE],
			)
	# Los dos primeros jabs a alguien al 0 % no llegan a KB 30.
	_expect(flinches >= 2, "se esperaban al menos 2 flinch y hubo %d" % flinches)
	if _plan == "basic":
		_expect(strong_launches == 1, "no se midio el lanzamiento del golpe fuerte")


func _check_host_side(sim_on: bool) -> void:
	metrics["discards"] = _combat.describe_discards()
	metrics["hits_accepted"] = _combat.hits_accepted
	metrics["timeout_commits"] = _combat.timeout_commits
	metrics["ignored_answers"] = _combat.ignored_answers
	metrics["commit_delays_ms"] = Array(_combat.commit_delays_ms)
	_expect(
		_combat.hits_accepted == _hits_expected,
		"el host acepto %d golpes (se esperaban %d)" % [_combat.hits_accepted, _hits_expected],
	)
	_expect(_combat.get_pending_count() == 0, "quedan golpes sin cerrar en el host")
	if _plan == "mute":
		_expect(
			_combat.timeout_commits == _hits_expected,
			"%d golpes se cerraron por plazo (se esperaban %d)"
			% [_combat.timeout_commits, _hits_expected],
		)
		for delay_ms: int in _combat.commit_delays_ms:
			_expect(
				absi(delay_ms - CombatAuthority.RESULT_TIMEOUT_MS) <= TIMEOUT_TOLERANCE_MS,
				"un golpe sin respuesta se cerro a los %d ms (se esperaban %d +- %d)"
				% [delay_ms, CombatAuthority.RESULT_TIMEOUT_MS, TIMEOUT_TOLERANCE_MS],
			)
		_expect(_combat.get_total_discards() == 0, "el host descarto algo en el plan mute")
		return
	_expect(_combat.timeout_commits == 0, "el host cerro golpes por plazo con el dueno atento")
	_expect(_combat.ignored_answers == 0, "el host ignoro respuestas del dueno de la victima")
	var expected: String = _expected_discard_text()
	metrics["discards_expected"] = expected
	# Con mala red los mensajes fiables llegan todos y en orden: tambien debe coincidir, pero el
	# criterio exacto es el de la red limpia.
	if not sim_on or _combat.describe_discards() != expected:
		_expect(
			_combat.describe_discards() == expected,
			"descartes del host '%s' (se esperaba '%s')" % [_combat.describe_discards(), expected],
		)


func _get_reset_count() -> int:
	# En el plan mute la victima reaparece con el % a 25.0: ese paso a 0 tambien cuenta.
	return 1 if _plan == "mute" else 0


func _key(attacker_id: int, attack_seq: int) -> String:
	return "%d:%d" % [attacker_id, attack_seq]


## Hora de la maquina en ms, recortada: la misma en todos los procesos de este PC.
func _unix_ms() -> int:
	return posmod(int(Time.get_unix_time_from_system() * 1000.0), UNIX_WRAP_MS)

# --- Jugadores ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


## Mete a los jugadores de este proceso (KB1 y, si son dos, KB2) y los marca listos.
func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if _local_players >= 2:
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	await _wait_until(
		_own_players_are.bind(_local_players),
		WAIT_TICKS,
		"tener jugador en el registro",
	)
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _all_ready(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()


## (Host) Verdadero cuando ya se rechazo una peticion por la distancia.
func _distance_denial_seen() -> bool:
	return _combat.get_discard_count(CombatAuthority.Discard.DISTANCE) >= 1


## (Host) Verdadero cuando ya se rechazo una peticion por la fase de la partida.
func _phase_denial_seen() -> bool:
	return _combat.get_discard_count(CombatAuthority.Discard.PHASE) >= 1


## (Corrutina) Con el argumento de prueba de regresion que se diga (--place-late, --far-late,
## --phase-late), el proceso que NO es el host se queda atras esos ticks.
func _lag_by(argument: String) -> void:
	if not NetManager.is_host():
		await _wait(CmdArgs.get_int(argument, 0))


func _host_has_pending() -> bool:
	return _combat.get_pending_count() > 0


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

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


## Espera a que la hora de red llegue a `offset_ms` desde el inicio de la ronda.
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
				"tiempo agotado esperando %s: fase %s, registro '%s', nodos '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe(), _spawner.describe()],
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
	metrics["final_commit_log"] = " ".join(_commit_log)
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))


class LaunchWatch:
	var hit: Protocol.HitEvent = null
	var start: Vector2 = Vector2.ZERO
	var life: int = 0
	var ticks: int = 0
	var move: float = 0.0
	var stunned: bool = false
