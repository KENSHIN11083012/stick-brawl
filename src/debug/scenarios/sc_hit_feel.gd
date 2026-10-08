extends Scenario
## Lo que se ve y se oye al golpear (HitFeel), por el camino de verdad (Main, lobby, RoundFlow, nivel
## de prueba, CombatAuthority): un atacante guionizado pega a una victima y cada proceso cuenta lo
## que sale. El mismo guion corre en local y en red (un jugador por proceso).
##
##   sin argumentos de red   partida local con dos jugadores (KB1 y KB2)
##   --host / --join=...     en red, un jugador por proceso
##   --attacker=<id> --victim=<id>   quien pega y quien recibe (por defecto 0 y 1)
##   --seed=1 (o en red)     guion completo:
##       3 jabs (dano 5 %)             3 rafagas hit_light y 3 HIT_LIGHT; ni pausa ni sacudida
##       2 ataques al aire             nada (solo su silbido en el proceso del atacante)
##       3 golpes fuertes (13 %)       3 hit_heavy, 3 HIT_HEAVY, 3 pausas de victima y 3 de atacante
##                                     de 60-120 ms, 3 destellos y 3 sacudidas con tope
##       3 peticiones falsas           nada
##       1 jab a una victima invencible   solo el contacto adelantado en el proceso del atacante
##     Y en cada golpe fuerte, frame a frame: mientras la vista de la victima esta clavada, su
##     cuerpo (o la pose de su titere) sigue moviendose; al soltarse, la vista lo alcanza sin salto.
##   --seed=2                paseo para las capturas (con -Visual): un golpe fuerte de cerca y 4
##                           capturas (contacto, clavado, al soltarse, despues) en .out/shots/hitfeel/.
##                           El punto gris es donde esta de verdad la cadera de la victima.
##
## Todo va por la hora de red desde el inicio de la ronda. El guion es una corrutina que avanza un
## paso cada vez que el harness llama a step().

signal stepped
signal parked

const SEED_TOUR: int = 2
const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const HIT_DISTANCE: float = 57.0
const WHIFF_DISTANCE: float = 300.0
const ALIGN_LEAD_MS: int = 400
const PERCENT_LEAD_MS: int = 800
const TAP_TICKS: int = 2
const STRONG_HOLD_TICKS: int = 45
const JABS: int = 3
const FIRST_JAB_MS: int = 2000
const JAB_SPACING_MS: int = 1300
const WHIFFS: int = 2
const WHIFF_SPACING_MS: int = 900
## % de la victima antes de cada golpe fuerte (el host lo fija): salen a 390-580 px/s.
const HEAVY_PERCENTS: Array[float] = [45.0, 70.0, 95.0]
const HEAVY_SPACING_MS: int = 4200
const HEAVY_SETTLE_MS: int = 3600
const FORGE_SPACING_MS: int = 300
const INVINCIBLE_MS: int = 4000
const LINGER_TICKS: int = 240
## Lo que tiene que moverse el centro de la victima mientras su vista esta clavada (px), y lo que
## puede moverse lo dibujado en ese rato (px y rad).
const MIN_HOLD_TRAVEL: float = 20.0
const MAX_HOLD_DRIFT: float = 0.5
const MAX_HOLD_TURN: float = 0.01
## Frames, desde que se suelta, en los que la vista tiene que estar ya sobre la pose real.
const MAX_CATCH_UP_FRAMES: int = 6
const CAUGHT_UP_PX: float = 0.5
const HITSTOP_MIN_MS: float = 60.0
const HITSTOP_MAX_MS: float = 120.0
## Ticks, desde la propuesta, en los que el contacto tiene que haberse visto en el proceso del atacante.
const MAX_CONTACT_LATENCY_TICKS: int = 2
## Paseo: cuando cae el golpe y cuantos frames despues de soltarse va la ultima captura.
const TOUR_PERCENT: float = 95.0
const TOUR_HIT_MS: int = 2600
const TOUR_END_MS: int = 6000
const TOUR_AFTER_FRAMES: int = 8
const TOUR_VIEW_SIZE: Vector2 = Vector2(800.0, 450.0)

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _combat: CombatAuthority = null
var _feel: HitFeel = null
var _sfx: SfxPlayer = null
var _particles: FxParticles = null
var _role: String = "local"
var _attacker_id: int = 0
var _victim_id: int = 1
var _tick: int = 0
var _start_ms: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _release_tick: int = 0
var _attacker_x: float = -HIT_DISTANCE
var _strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
var _commit_log: PackedStringArray = PackedStringArray()
var _problems: PackedStringArray = PackedStringArray()
## Chispas pedidas hasta el principio de este tick, y hasta el ultimo golpe cerrado.
var _sparks_at_step: int = 0
var _sparks_at_commit: int = 0
var _sounds_at_commit: int = 0
var _contact_latency_ticks: Array[int] = []
var _late_contacts: Array[Vector2i] = []
## Pausas de la victima, medidas frame a frame.
var _watch: HoldWatch = null
var _holds: Array[Dictionary] = []
# Paseo: las capturas se guardan al final (convertir una tarda un segundo y pararia el juego).
var _tour_images: Dictionary[String, Image] = { }
var _tour_wait_frames: int = -1
var _marker: Polygon2D = null


## Una pausa de la victima vista desde fuera: lo dibujado frente a donde esta de verdad.
class HoldWatch:
	extends RefCounted

	var start_center: Vector2 = Vector2.ZERO
	var start_drawn: PackedFloat32Array = PackedFloat32Array()
	var start_msec: int = 0
	var held_frames: int = 0
	var drift: float = 0.0
	var turn: float = 0.0
	var released: bool = false
	var travel: float = 0.0
	var held_ms: int = 0
	var catch_frames: int = 0
	var worst_jump: float = 0.0
	var last_hip: Vector2 = Vector2.ZERO
	## Lo que se ha alejado el centro de verdad de donde quedo clavada la cadera dibujada.
	var body_travel: float = 0.0


func max_ticks() -> int:
	return 4800


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_feel = _main.get_node_or_null("HitFeel") as HitFeel
	_sfx = _main.get_node_or_null("SfxPlayer") as SfxPlayer
	var rig: FxRig = _main.get_node_or_null("FxRig") as FxRig
	if _feel == null or _sfx == null or rig == null:
		finish(false, "Main no tiene HitFeel, SfxPlayer o FxRig")
		return
	_particles = rig.get_particles()
	_particles.set_seed(seed_value)
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	# Despues de las vistas y de los conductores de los titeres: se mira lo que queda dibujado.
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
	_combat.hit_proposed.connect(_on_hit_proposed)
	_combat.hit_committed.connect(_on_hit_committed)
	_check_rules()
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	if _inputs.has(_attacker_id):
		var input: PlayerInput = _inputs[_attacker_id]
		input.end_tick()
		input.set_held(AttackController.BUTTON, tick < _release_tick)
	for late: Vector2i in _late_contacts.duplicate():
		if _feel.get_spark_count() > late.y:
			_contact_latency_ticks.append(Engine.get_physics_frames() - late.x)
			_late_contacts.erase(late)
	_sparks_at_step = _feel.get_spark_count()
	stepped.emit()


func _process(_delta: float) -> void:
	if is_done():
		return
	_watch_victim_hold()
	if _marker != null:
		_marker.position = _spawner.get_player_center(_victim_id)
	if _tour_wait_frames > 0:
		_tour_wait_frames -= 1
		if _tour_wait_frames == 0:
			_tour_shot("4_despues")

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
	_expect(not _sfx.knockback_sounds_enabled, "el apano de sonido de SfxPlayer sigue encendido")
	_place_all()
	if seed_value == SEED_TOUR and _role == "local":
		await _run_tour()
	else:
		await _run_full()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


func _run_full() -> void:
	var at_ms: int = FIRST_JAB_MS
	for index: int in JABS:
		await _hit_at(at_ms, TAP_TICKS)
		at_ms += JAB_SPACING_MS
	# Al aire: el atacante, lejos.
	_attacker_x = -WHIFF_DISTANCE
	for index: int in WHIFFS:
		await _hit_at(at_ms, TAP_TICKS)
		at_ms += WHIFF_SPACING_MS
	_attacker_x = -HIT_DISTANCE
	await _until_ms(at_ms)
	_check_after_light()
	at_ms += PERCENT_LEAD_MS
	for percent: float in HEAVY_PERCENTS:
		await _until_ms(at_ms - PERCENT_LEAD_MS)
		if _role != "client":
			MatchState.host_set_percent(_victim_id, percent)
		await _hit_at(at_ms, STRONG_HOLD_TICKS)
		at_ms += HEAVY_SPACING_MS
	at_ms += HEAVY_SETTLE_MS - HEAVY_SPACING_MS
	await _until_ms(at_ms)
	_check_after_heavy()
	# Peticiones falsas: el host las descarta y nadie ve nada.
	var before: String = _describe_all()
	var forgeries: Array[Callable] = [_forge_self, _forge_unknown_attack, _forge_duplicate]
	for forgery: Callable in forgeries:
		at_ms += FORGE_SPACING_MS
		await _until_ms(at_ms)
		if _owns(_attacker_id):
			forgery.call()
	at_ms += FORGE_SPACING_MS
	await _until_ms(at_ms)
	_expect(_describe_all() == before, "una peticion falsa tuvo efecto: %s" % _describe_all())
	# Golpe de verdad a una victima invencible: lo adelanta el atacante y el host lo descarta.
	if _role != "client":
		_combat.host_set_invincible_until(_victim_id, NetManager.now_ms() + INVINCIBLE_MS)
	at_ms += ALIGN_LEAD_MS + 400
	await _hit_at(at_ms, TAP_TICKS)
	at_ms += 1000
	await _until_ms(at_ms)
	_check_after_discarded(before)
	# La prediccion sin confirmar se olvida sola.
	await _wait(HitFeel.PREDICTION_TICKS)
	_expect(
		_feel.get_open_prediction_count() == 0,
		"quedan %d predicciones sin olvidar" % _feel.get_open_prediction_count(),
	)
	_record_final()


## Un golpe fuerte de cerca, con cuatro capturas.
func _run_tour() -> void:
	var help: CanvasItem = _main.get_node_or_null("UI/DebugOverlay") as CanvasItem
	if help != null:
		help.visible = false
	_marker = _make_marker()
	get_world_slot("Fx").add_child(_marker)
	# Al empezar la ronda los jugadores aun estan cayendo a su sitio: se encuadra ya asentados.
	await _until_ms(TOUR_HIT_MS - PERCENT_LEAD_MS)
	var center: Vector2 = Vector2(110.0, _spawner.get_player_center(_victim_id).y - 70.0)
	frame_camera(Rect2(center - TOUR_VIEW_SIZE * 0.5, TOUR_VIEW_SIZE))
	MatchState.host_set_percent(_victim_id, TOUR_PERCENT)
	await _hit_at(TOUR_HIT_MS, STRONG_HOLD_TICKS)
	await _until_ms(TOUR_END_MS)
	metrics["holds"] = _holds
	metrics["fx"] = _feel.describe()
	_expect(_holds.size() == 1, "se midieron %d pausas de la victima (1 esperada)" % _holds.size())
	if not _is_headless():
		_expect(
			_tour_images.size() == 4,
			"salieron %d capturas (4 esperadas)" % _tour_images.size(),
		)
		_save_tour_images()


## Recoloca a todos un poco antes y, a la hora `at_ms`, el proceso del atacante pulsa atacar
## `hold_ticks` ticks (2 = jab; 45 = golpe fuerte, que sale al soltar).
func _hit_at(at_ms: int, hold_ticks: int) -> void:
	await _until_ms(at_ms - ALIGN_LEAD_MS)
	_place_all()
	await _until_ms(at_ms)
	if _owns(_attacker_id):
		_inputs[_attacker_id].set_held(AttackController.BUTTON, true)
		_release_tick = _tick + hold_ticks + 1


## La victima en el centro de la plataforma y el atacante a su izquierda, cara a cara.
func _place_all() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var x: float = 0.0 if player_id == _victim_id else _attacker_x
		var offset: float = x - stickman.get_center().x
		if absf(offset) > 0.5:
			stickman.teleport(Vector2(offset, 0.0))
		stickman.set_facing(-1 if player_id == _victim_id else 1)

# --- Peticiones falsas (las envia el proceso del atacante, saltandose a CombatAuthority) ---


func _make_request() -> Protocol.HitRequest:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = _attacker_id
	request.attacker_life = _spawner.get_life_id(_attacker_id)
	request.victim_id = _victim_id
	request.victim_life = _spawner.get_life_id(_victim_id)
	request.attack_id = ContentDB.ATTACK_STRONG_PUNCH
	request.attack_seq = _spawner.get_stickman(_attacker_id).get_attack_seq() + 1
	request.hit_position = _spawner.get_player_center(_victim_id)
	request.facing = 1
	return request


func _forge_self() -> void:
	var request: Protocol.HitRequest = _make_request()
	request.victim_id = _attacker_id
	request.victim_life = request.attacker_life
	NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))


func _forge_unknown_attack() -> void:
	var request: Protocol.HitRequest = _make_request()
	request.attack_id = 99
	NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))


## El ultimo golpe de verdad, otra vez.
func _forge_duplicate() -> void:
	var request: Protocol.HitRequest = _make_request()
	request.attack_seq -= 1
	NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))

# --- Medidas ---


## Lo que tarda en verse el contacto en el proceso del atacante, en ticks desde la propuesta.
## HitFeel escucha la misma senal y se conecto antes: lo normal es que al llegar aqui el contacto ya
## este pedido (0 ticks). Si no, se mira en los ticks siguientes.
func _on_hit_proposed(_proposal: HitProposal) -> void:
	if _feel.get_spark_count() > _sparks_at_step:
		_contact_latency_ticks.append(0)
	else:
		_late_contacts.append(Vector2i(Engine.get_physics_frames(), _sparks_at_step))


## Cada golpe que se cierra como HIT ha dado exactamente una rafaga y un sonido de contacto en este
## proceso, lo haya adelantado o no.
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
	if commit.result != Protocol.HitResult.HIT:
		return
	var sparks: int = _feel.get_spark_count() - _sparks_at_commit
	var sounds: int = _feel.get_contact_sound_count() - _sounds_at_commit
	_sparks_at_commit = _feel.get_spark_count()
	_sounds_at_commit = _feel.get_contact_sound_count()
	_expect(
		sparks == 1 and sounds == 1,
		"el golpe %d dio %d rafagas y %d sonidos de contacto" % [commit.hit_id, sparks, sounds],
	)


## Un frame de la vista de la victima (simulada o titere): mientras esta clavada, cuanto se mueve
## lo dibujado y cuanto el centro de verdad; al soltarse, cuanto tarda en alcanzarlo y a saltos de
## cuanto.
func _watch_victim_hold() -> void:
	var node: Node2D = _spawner.get_player_node(_victim_id)
	var view: StickmanView = HitFeel.get_view(node)
	if view == null:
		_watch = null
		return
	var center: Vector2 = _spawner.get_player_center(_victim_id)
	var drawn: PackedFloat32Array = view.get_drawn_pose()
	if drawn.size() != StickmanView.POSE_FLOATS:
		return
	var hip: Vector2 = Vector2(drawn[Segment.Id.HIP * 3], drawn[Segment.Id.HIP * 3 + 1])
	if _watch == null:
		if not view.is_holding():
			return
		_watch = HoldWatch.new()
		_watch.start_center = center
		_watch.start_drawn = drawn.duplicate()
		_watch.start_msec = Time.get_ticks_msec()
		_tour_shot("1_contacto")
	if not _watch.released and view.is_holding():
		_watch.held_frames += 1
		for index: int in StickmanView.POSE_FLOATS:
			var change: float = absf(drawn[index] - _watch.start_drawn[index])
			if index % 3 == 2:
				_watch.turn = maxf(_watch.turn, change)
			else:
				_watch.drift = maxf(_watch.drift, change)
		if _watch.held_frames == 3:
			_tour_shot("2_clavado")
		_watch.last_hip = hip
		return
	if not _watch.released:
		_watch.released = true
		_watch.travel = center.distance_to(_watch.start_center)
		_watch.held_ms = Time.get_ticks_msec() - _watch.start_msec
		if CmdArgs.has_flag("tick-clock"):
			# Sin reloj de pared (la corrida va mas deprisa que el): lo que duran sus frames.
			_watch.held_ms = roundi(_watch.held_frames * 1000.0 / Engine.physics_ticks_per_second)
		_tour_shot("3_al_soltarse")
		_tour_wait_frames = TOUR_AFTER_FRAMES
	_watch.catch_frames += 1
	_watch.worst_jump = maxf(_watch.worst_jump, hip.distance_to(_watch.last_hip))
	_watch.last_hip = hip
	var held_hip: Vector2 = Vector2(
		_watch.start_drawn[Segment.Id.HIP * 3],
		_watch.start_drawn[Segment.Id.HIP * 3 + 1],
	)
	_watch.body_travel = maxf(_watch.body_travel, center.distance_to(held_hip))
	if _get_view_gap(node, drawn) <= CAUGHT_UP_PX:
		_holds.append(
			{
				"held_frames": _watch.held_frames,
				"held_ms": _watch.held_ms,
				"travel_px": snappedf(_watch.travel, 0.1),
				"drift_px": snappedf(_watch.drift, 0.001),
				"turn_rad": snappedf(_watch.turn, 0.0001),
				"catch_up_frames": _watch.catch_frames,
				"worst_jump_px": snappedf(_watch.worst_jump, 0.1),
				"body_travel_px": snappedf(_watch.body_travel, 0.1),
			},
		)
		_watch = null


## Lo mas que se aparta lo dibujado de la pose de verdad del nodo (px, sobre los centros de los
## 11 segmentos).
func _get_view_gap(node: Node2D, drawn: PackedFloat32Array) -> float:
	var pose: PackedFloat32Array = PackedFloat32Array()
	if node is Stickman:
		pose = (node as Stickman).get_pose()
	elif node is StickmanPuppet:
		pose = (node as StickmanPuppet).get_pose()
	if pose.size() != StickmanView.POSE_FLOATS:
		return INF
	var gap: float = 0.0
	for id: int in Segment.COUNT:
		var at: int = id * 3
		gap = maxf(gap, Vector2(drawn[at] - pose[at], drawn[at + 1] - pose[at + 1]).length())
	return gap


## Las reglas de HitFeel, de 0 a 40 % de dano: nada por debajo de 8, 60-120 ms desde 8, y ni la
## pausa ni la sacudida bajan al subir el dano.
func _check_rules() -> void:
	var last_seconds: float = 0.0
	var last_trauma: float = 0.0
	var table: PackedStringArray = PackedStringArray()
	for step_index: int in 81:
		var damage: float = step_index * 0.5
		var seconds: float = HitFeel.get_hitstop_seconds(damage)
		var trauma: float = HitFeel.get_trauma(damage)
		var heavy: bool = damage >= HitFeel.HEAVY_MIN_DAMAGE
		_expect(HitFeel.is_heavy(damage, false) == heavy, "dano %.1f: fuerte o flojo mal" % damage)
		if not heavy:
			_expect(seconds == 0.0 and trauma == 0.0, "dano %.1f: pausa o sacudida" % damage)
			continue
		var in_range: bool = (
			seconds * 1000.0 >= HITSTOP_MIN_MS - 0.001
			and seconds * 1000.0 <= HITSTOP_MAX_MS + 0.001
		)
		_expect(in_range, "dano %.1f: pausa de %.1f ms" % [damage, seconds * 1000.0])
		_expect(seconds >= last_seconds, "dano %.1f: la pausa baja" % damage)
		_expect(
			trauma >= last_trauma and trauma <= HitFeel.TRAUMA_MAX,
			"dano %.1f: sacudida" % damage,
		)
		last_seconds = seconds
		last_trauma = trauma
		if step_index % 8 == 0:
			table.append("%d%%:%dms/%.2f" % [roundi(damage), roundi(seconds * 1000.0), trauma])
	_expect(HitFeel.get_hitstop_seconds(_strong.damage, true) == 0.0, "un flinch tiene pausa")
	_expect(
		HitFeel.get_spark_kind(_strong.damage, true) == FxParticles.KIND_HIT_LIGHT,
		"un flinch echa chispas de golpe fuerte",
	)
	metrics["rule_table"] = " ".join(table)


## Tras los jabs y los ataques al aire: solo lo flojo.
func _check_after_light() -> void:
	metrics["fx_after_light"] = _describe_all()
	_expect(
		_commit_log.size() == JABS,
		"se cerraron %d jabs (%d esperados)" % [_commit_log.size(), JABS],
	)
	_expect(
		_feel.sparks_light == JABS and _feel.sounds_light == JABS,
		"%d jabs dieron %d rafagas y %d sonidos flojos"
		% [JABS, _feel.sparks_light, _feel.sounds_light],
	)
	_expect(
		_feel.sparks_heavy == 0 and _feel.sounds_heavy == 0,
		"un jab o un ataque al aire dio chispas o sonido de golpe fuerte",
	)
	var holds: int = _feel.victim_holds.size() + _feel.attacker_holds.size()
	_expect(
		holds == 0 and _feel.get_pending_hold_count() == 0 and _feel.flashes == 0,
		"sin golpes fuertes hubo %d pausas y %d destellos" % [holds, _feel.flashes],
	)
	_expect(
		_feel.trauma_adds.is_empty() and _feel.peak_trauma == 0.0,
		"sin golpes fuertes hubo sacudida",
	)
	_expect(_holds.is_empty() and _watch == null, "la vista de la victima se clavo con un jab")
	_check_whooshes(JABS + WHIFFS)


func _check_after_heavy() -> void:
	var heavies: int = HEAVY_PERCENTS.size()
	metrics["fx_counts"] = _feel.describe()
	metrics["fx_all"] = _describe_all()
	metrics["victim_holds_ms"] = _to_ms(_feel.victim_holds)
	metrics["attacker_holds_ms"] = _to_ms(_feel.attacker_holds)
	metrics["hold_damages"] = Array(_feel.hold_damages)
	metrics["trauma_adds"] = Array(_feel.trauma_adds)
	metrics["peak_trauma"] = snappedf(_feel.peak_trauma, 0.001)
	metrics["dropped_holds"] = _feel.dropped_holds
	metrics["holds"] = _holds
	_expect(
		_commit_log.size() == JABS + heavies,
		"se cerraron %d golpes (%d esperados): %s"
		% [_commit_log.size(), JABS + heavies, " ".join(_commit_log)],
	)
	_expect(
		_feel.sparks_light == JABS and _feel.sounds_light == JABS,
		"lo flojo cambio con los golpes fuertes: %s" % _feel.describe(),
	)
	_expect(
		_feel.sparks_heavy == heavies and _feel.sounds_heavy == heavies,
		"%d golpes fuertes dieron %d rafagas y %d sonidos"
		% [heavies, _feel.sparks_heavy, _feel.sounds_heavy],
	)
	_expect(
		_feel.victim_holds.size() == heavies and _feel.attacker_holds.size() == heavies,
		"pausas: %d de victima y %d de atacante (%d esperadas de cada)"
		% [_feel.victim_holds.size(), _feel.attacker_holds.size(), heavies],
	)
	_expect(_feel.flashes == heavies, "destellos: %d" % _feel.flashes)
	_expect(
		_feel.dropped_holds == 0 and _feel.get_pending_hold_count() == 0,
		"pausas perdidas %d, pendientes %d" % [_feel.dropped_holds, _feel.get_pending_hold_count()],
	)
	_check_durations(_feel.victim_holds, "victima")
	_check_durations(_feel.attacker_holds, "atacante")
	_expect(_feel.trauma_adds.size() == heavies, "sacudidas: %d" % _feel.trauma_adds.size())
	for added: float in _feel.trauma_adds:
		_expect(
			added > 0.0 and added <= HitFeel.TRAUMA_MAX + 0.0001,
			"un golpe sumo %.3f de sacudida (tope %.2f)" % [added, HitFeel.TRAUMA_MAX],
		)
	_expect(
		_feel.peak_trauma <= HitFeel.TRAUMA_MAX + 0.0001,
		"la camara llego a %.3f de sacudida (tope %.2f)" % [_feel.peak_trauma, HitFeel.TRAUMA_MAX],
	)
	_check_whooshes(JABS + WHIFFS + heavies)
	_check_requests()
	_check_measured_holds(heavies)
	_check_prediction(JABS + heavies)


## Las pausas pedidas: dentro de 60-120 ms y sin bajar al subir el dano.
func _check_durations(holds: PackedFloat32Array, who: String) -> void:
	var rows: Array[Vector2] = []
	for index: int in holds.size():
		var ms: float = holds[index] * 1000.0
		_expect(
			ms >= HITSTOP_MIN_MS - 0.001 and ms <= HITSTOP_MAX_MS + 0.001,
			"pausa de %s de %.1f ms (entre %.0f y %.0f)" % [who, ms, HITSTOP_MIN_MS, HITSTOP_MAX_MS],
		)
		if index < _feel.hold_damages.size():
			rows.append(Vector2(_feel.hold_damages[index], ms))
	rows.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.x < b.x,
	)
	for index: int in range(1, rows.size()):
		_expect(
			rows[index].y >= rows[index - 1].y - 0.001,
			"la pausa de %s baja al subir el dano" % who,
		)


## Lo medido frame a frame en la vista de la victima, en cada golpe fuerte.
func _check_measured_holds(heavies: int) -> void:
	_expect(
		_holds.size() == heavies and _watch == null,
		"se midieron %d pausas de la victima (%d esperadas)" % [_holds.size(), heavies],
	)
	var fixed_frames: bool = CmdArgs.has_flag("tick-clock")
	for index: int in _holds.size():
		var hold: Dictionary = _holds[index]
		var travel: float = hold["travel_px"]
		var drift: float = hold["drift_px"]
		var turn: float = hold["turn_rad"]
		var catch_frames: int = hold["catch_up_frames"]
		var jump: float = hold["worst_jump_px"]
		var body_travel: float = hold["body_travel_px"]
		var frames: int = hold["held_frames"]
		_expect(
			travel >= MIN_HOLD_TRAVEL,
			"pausa %d: el centro de la victima solo se movio %.1f px (min %.0f)"
			% [index, travel, MIN_HOLD_TRAVEL],
		)
		_expect(
			drift <= MAX_HOLD_DRIFT and turn <= MAX_HOLD_TURN,
			"pausa %d: lo dibujado se movio %.3f px y %.4f rad" % [index, drift, turn],
		)
		_expect(
			catch_frames <= MAX_CATCH_UP_FRAMES,
			"pausa %d: la vista tardo %d frames en alcanzar al cuerpo (max %d)"
			% [index, catch_frames, MAX_CATCH_UP_FRAMES],
		)
		# Ningun salto mayor que lo que el cuerpo se alejo de verdad de la pose clavada (si un
		# frame se atasca, la vista lo alcanza de una vez: justo esa distancia).
		_expect(
			jump <= body_travel + CAUGHT_UP_PX,
			"pausa %d: la vista dio un salto de %.1f px (el cuerpo recorrio %.1f)"
			% [index, jump, body_travel],
		)
		if fixed_frames and index < _feel.victim_holds.size():
			# A 120 frames por segundo justos: los frames que tocan, uno arriba o abajo.
			var wanted: float = _feel.victim_holds[index] * Engine.physics_ticks_per_second
			_expect(
				absf(frames - wanted) <= 1.0,
				"pausa %d: clavada %d frames (se pidieron %.1f)" % [index, frames, wanted],
			)


## En el proceso del atacante cada ataque silba una vez; en los demas, nada.
func _check_whooshes(attacks: int) -> void:
	var expected: int = attacks if _owns(_attacker_id) else 0
	_expect(
		_feel.whooshes == expected,
		"silbidos: %d (se esperaban %d)" % [_feel.whooshes, expected],
	)
	_expect(
		_sfx.get_request_count(SfxLibrary.PUNCH_WHOOSH) == expected,
		"SfxPlayer recibio %d silbidos" % _sfx.get_request_count(SfxLibrary.PUNCH_WHOOSH),
	)


## Lo que pidio HitFeel es lo que recibieron las particulas y SfxPlayer, y nadie mas pidio golpes.
func _check_requests() -> void:
	_expect(
		_particles.get_burst_count(FxParticles.KIND_HIT_LIGHT) == _feel.sparks_light
		and _particles.get_burst_count(FxParticles.KIND_HIT_HEAVY) == _feel.sparks_heavy,
		"rafagas de golpe: %s" % _particles.describe_bursts(),
	)
	_expect(
		_sfx.get_request_count(SfxLibrary.HIT_LIGHT) == _feel.sounds_light
		and _sfx.get_request_count(SfxLibrary.HIT_HEAVY) == _feel.sounds_heavy,
		"sonidos de golpe: %s" % _sfx.describe_requests(),
	)
	_expect(_particles.get_dropped_count() == 0, "se descartaron particulas")
	metrics["peak_live_particles"] = _particles.get_peak_live()


## El atacante adelanto todos sus golpes y ninguno se repitio al confirmarse; quien no ataca no
## adelanta nada. Y el contacto se vio enseguida.
func _check_prediction(hits: int) -> void:
	metrics["predicted"] = _feel.predicted
	metrics["deduped"] = _feel.deduped
	metrics["contact_latency_ticks"] = _contact_latency_ticks
	if not _owns(_attacker_id):
		_expect(
			_feel.predicted == 0 and _feel.deduped == 0,
			"un proceso que no ataca adelanto golpes",
		)
		return
	_expect(
		_feel.predicted == hits and _feel.deduped == hits,
		"adelantados %d y sin repetir %d (%d golpes)" % [_feel.predicted, _feel.deduped, hits],
	)
	_expect(
		_contact_latency_ticks.size() == hits and _late_contacts.is_empty(),
		"se midio el contacto de %d golpes (de %d)" % [_contact_latency_ticks.size(), hits],
	)
	for latency: int in _contact_latency_ticks:
		_expect(
			latency <= MAX_CONTACT_LATENCY_TICKS,
			"el contacto se vio %d ticks despues de la propuesta (max %d)"
			% [latency, MAX_CONTACT_LATENCY_TICKS],
		)


## Tras el jab a la victima invencible: el proceso del atacante vio el contacto adelantado y nada
## mas; los demas, nada.
func _check_after_discarded(before: String) -> void:
	metrics["fx_after_discarded"] = _describe_all()
	var hits: int = JABS + HEAVY_PERCENTS.size()
	_expect(_commit_log.size() == hits, "el golpe a la victima invencible se cerro")
	if _role != "client":
		metrics["discards"] = _combat.describe_discards()
		_expect(
			_combat.describe_discards() == "SELF:1 UNKNOWN_ATTACK:1 DUPLICATE_SEQ:1 INVINCIBLE:1",
			"descartes del host: '%s'" % _combat.describe_discards(),
		)
	if not _owns(_attacker_id):
		_expect(_describe_all() == before, "un golpe descartado se vio en otro proceso")
		return
	_expect(
		_feel.predicted == hits + 1 and _feel.deduped == hits,
		"tras el golpe descartado: adelantados %d, confirmados %d"
		% [_feel.predicted, _feel.deduped],
	)
	_expect(
		_feel.sparks_light == JABS + 1 and _feel.sounds_light == JABS + 1,
		"el golpe descartado no dio un contacto adelantado y solo uno: %s" % _feel.describe(),
	)
	_expect(
		_feel.sparks_heavy == HEAVY_PERCENTS.size()
		and _feel.victim_holds.size() == HEAVY_PERCENTS.size()
		and _feel.attacker_holds.size() == HEAVY_PERCENTS.size()
		and _feel.trauma_adds.size() == HEAVY_PERCENTS.size(),
		"el golpe descartado dio pausa, sacudida o chispas de golpe fuerte: %s" % _feel.describe(),
	)
	_expect(_feel.get_open_prediction_count() == 1, "la prediccion sin confirmar no esta apuntada")


func _record_final() -> void:
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(_commit_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["sfx_requests"] = _sfx.describe_requests()
	metrics["bursts"] = _particles.describe_bursts()
	metrics["whooshes"] = _feel.whooshes
	metrics["stale_hits"] = _feel.stale_hits
	var sim_on: bool = NetManager.is_online() and NetManager.get_net_sim().is_enabled()
	metrics["net_sim"] = NetManager.get_net_sim().describe() if sim_on else "apagado"


func _describe_all() -> String:
	return "%s silbidos %d adelantados %d" % [_feel.describe(), _feel.whooshes, _feel.predicted]


func _to_ms(seconds: PackedFloat32Array) -> Array[float]:
	var result: Array[float] = []
	for value: float in seconds:
		result.append(snappedf(value * 1000.0, 0.1))
	return result

# --- Capturas del paseo ---


## Punto gris: donde esta de verdad la cadera de la victima (lo dibujado puede ir por detras).
func _make_marker() -> Polygon2D:
	var points: PackedVector2Array = PackedVector2Array()
	for index: int in 12:
		points.append(Vector2.from_angle(TAU * index / 12.0) * 4.0)
	var marker: Polygon2D = Polygon2D.new()
	marker.name = "CentroReal"
	marker.polygon = points
	marker.color = Color(0.45, 0.47, 0.52)
	marker.z_index = 10
	return marker


## Guarda en memoria el frame que se esta dibujando (tal cual, sin convertir).
func _tour_shot(shot_name: String) -> void:
	if seed_value != SEED_TOUR or _is_headless():
		return
	await RenderingServer.frame_post_draw
	_tour_images[shot_name] = get_viewport().get_texture().get_image()


func _save_tour_images() -> void:
	var folder: String = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(
		"shots/hitfeel"
	)
	DirAccess.make_dir_recursive_absolute(folder)
	for shot_name: String in _tour_images:
		var image: Image = _tour_images[shot_name]
		if get_viewport().use_hdr_2d:
			image = ShotImage.to_srgb8(image)
		var path: String = folder.path_join("%s.png" % shot_name)
		if image.save_png(path) != OK:
			_problems.append("no se pudo guardar %s" % path)
		metrics["shot_%s" % shot_name] = path


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"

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
	metrics["problems"] = _problems.size()
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
