extends Scenario
## Punetazos sin arma: quien detecta, cuantas veces y a quien. Un stickman atacante, manejado por un
## guion de entrada (el mismo camino que el teclado), golpea a un rival en varias situaciones:
##   near          rival simulado a 60 px, de frente: 10 jabs = 10 propuestas, una por ataque
##   beyond        rival a 110 px (alcance del jab + 50, con su impulso): 0 propuestas
##   far           rival a 300 px: 10 jabs = 0 propuestas
##   away          rival a 60 px pero a la espalda: 0 propuestas
##   strong        mantener 0.33 s y soltar a 70 px: 1 propuesta del golpe fuerte
##   cooldown      machacando el boton: los ataques salen cada `cooldown_ticks`, ni antes ni dobles
##   puppet_near   el rival es un titere (solo pose, sin cuerpos) a 60 px: igual que uno simulado
##   puppet_far    titere a 300 px: 0 propuestas
##   solo          corre, salta, ataca sin parar y recibe un golpe: nunca se propone a si mismo
##   wiring        dos jugadores de verdad (registro + SpawnManager) con la partida en PLAYING: el
##                 jab recorre la cadena entera de CombatAuthority (peticion, validacion del host,
##                 respuesta y confirmacion), lanza y aturde a la victima, que estaba al 100 %, y le
##                 sube el % en lo que hace de dano el jab
## Hasta `solo` los stickmen los crea el escenario y nadie aplica los golpes: solo se cuentan las
## propuestas. Un stickman recien aparecido tarda unos 5 s en asentarse (se desplaza ~12 px), y cada
## jab lanza al atacante hacia el rival (lunge_speed: ~36 px el jab, ~74 el fuerte): por eso se
## espera al principio y, antes de cada pulsacion, se recoloca al rival a la distancia exacta.
## Las semillas cambian la posicion, el
## empujon con el que aparecen, lo que dura cada toque y lo que se espera entre toques; las pares,
## ademas, el lado (atacante a la derecha mirando a la izquierda).

enum Stage {
	SETTLE,
	NEAR,
	BEYOND,
	FAR,
	AWAY,
	STRONG,
	COOLDOWN,
	PUPPET_NEAR,
	PUPPET_FAR,
	SOLO,
	WIRING,
}

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const STAGE_NAMES: Array[String] = [
	"settle",
	"near",
	"beyond",
	"far",
	"away",
	"strong",
	"cooldown",
	"puppet_near",
	"puppet_far",
	"solo",
	"wiring",
]
const FLOOR_RECT: Rect2 = Rect2(-2400.0, 0.0, 4800.0, 48.0)
const VIEW_SIZE: Vector2 = Vector2(640.0, 360.0)
const SPAWN_HEIGHT: float = 70.0
const ATTACKER_ID: int = 0
const VICTIM_ID: int = 1
const VICTIM_LIFE: int = 5
const DUMMY_ID: int = 2
const DUMMY_LIFE: int = 7
const ATTACKER_COLOR: Color = Color(1.0, 0.85, 0.2)
const VICTIM_COLOR: Color = Color(0.95, 0.3, 0.3)
const DUMMY_COLOR: Color = Color(0.3, 0.6, 1.0)

## Lo que tarda en asentarse un stickman recien aparecido (medido: deja de desplazarse a los ~600 ticks).
const SETTLE_TICKS: int = 600
const NEAR_DISTANCE: float = 60.0
## El jab (alcance 60) conecta hasta ~68 px entre caderas sin impulso: el dato mas el radio del cuerpo
## del rival y lo que se adelanta el centro de masas del atacante al estirar el brazo. Con el impulso
## del golpe (AttackData.lunge_speed) llega a ~88 px; el fuerte, a ~116. BEYOND esta a 110 px (margen
## 50; era 20 con 80 px): lo subio Erick el 2026-10-13, ver docs/ESTILO.md.
const BEYOND_MARGIN: float = 50.0
const FAR_DISTANCE: float = 300.0
const STRONG_DISTANCE: float = 70.0
const PARK_DISTANCE: float = 1200.0
const DUMMY_PARK: Vector2 = Vector2(0.0, -3000.0)
const PRESSES: int = 10
const SHORT_PRESSES: int = 3
## Tick de la fase en que va la primera pulsacion, y cada cuanto las siguientes: PRESS_SPACING mas
## un extra al azar (siempre mas que el cooldown del jab, 36 ticks).
const FIRST_PRESS: int = 30
const PRESS_SPACING: int = 48
const MAX_EXTRA_SPACING: int = 8
## Un toque dura entre 1 y MAX_TAP_TICKS ticks.
const MAX_TAP_TICKS: int = 5
const WIRING_TAP_TICKS: int = 2
## Empujon lateral al aparecer (px/s), distinto en cada semilla.
const MAX_SPAWN_PUSH: float = 80.0
## El rival se recoloca estos ticks antes de cada pulsacion. Eran 8: desde P6a el golpe inclina mas
## el cuerpo y el atacante sigue volviendo de la inclinacion del golpe anterior (su centro se mueve
## ~2 px en esos 8 ticks), asi que se recoloca mas cerca de la pulsacion. Desde P6c cada jab tumba el
## cuerpo unos 70 grados y en 3 ticks el atacante aun se movia 1.5-1.9 px: se recoloca el tick antes
## de la pulsacion (OK de Erick, 2026-10-25; en el mismo tick la recolocacion aun no se ha aplicado).
const ALIGN_LEAD: int = 1
const STRONG_HOLD_TICKS: int = 40
const MAX_EXTRA_HOLD_TICKS: int = 20
const REST_TICKS: int = 90
## Vaiven del titere, como el de una pose que llega por red.
const DUMMY_SWAY: float = 1.0
const MAX_PRESS_DISTANCE_ERROR: float = 1.5
const IMPACT_TOLERANCE: float = 3.0
## Lo que debe adelantarse el puno, como minimo, mientras el hitbox detecta: el golpe se tiene que ver
## llegar. Medido (4c, desde la cadera): 42-44 px el primer jab y 33-35 los siguientes (el brazo aun
## esta volviendo del anterior); el brazo estirado del todo llega a 48. Sin acelerar el brazo
## (attack_muscle_speed = 1) se queda en 24 px el primer jab y en 13-15 los siguientes, y falla.
## Desde P6c se mide desde el HOMBRO del brazo que golpea (lo que se estira el brazo): cada jab tumba
## el cuerpo unos 70 grados y la cadera se mueve con el, asi que desde ella ya no media el brazo
## (OK de Erick, 2026-10-25). El brazo de 40 px estirado llega a ~40.
const MIN_FIST_REACH: float = 27.0

## Los limites de sc_stand.
const MAX_HEIGHT_ERROR: float = 5.0
const MAX_CHEST_TILT: float = 0.15
const PEAK_SEPARATION: float = 6.0
const COOLDOWN_TOLERANCE: int = 1
const MIN_COOLDOWN_INTERVALS: int = 4
const MIN_SOLO_ATTACKS: int = 5
const SOLO_KNOCK_TICK: int = 250
const SOLO_HITSTUN_SECONDS: float = 0.5
const SOLO_KNOCKBACK: Vector2 = Vector2(600.0, -400.0)
const WIRING_WARMUP: int = 120
const WIRING_MIN_MOVE: float = 40.0
const WIRING_WINDOW_TICKS: int = 60
## % de la victima antes del jab de `wiring`: con el, el jab lanza (al 0 % solo seria un flinch).
## Era 50 con los numeros del plan (95 px en 60 ticks); con el lanzamiento afinado en 4e un jab al
## 50 % mueve 33 px, y al 100 %, 62: el minimo de 40 px no se toca.
const WIRING_VICTIM_PERCENT: float = 100.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _spawner: SpawnManager = null
var _authority: CombatAuthority = null
var _jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
var _strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
## +1: atacante a la izquierda mirando a la derecha. -1: al reves.
var _side: int = 1
var _base_x: float = 0.0

var _stage: Stage = Stage.SETTLE
var _stage_tick: int = 0
var _stage_length: int = 0
var _attacker: Stickman = null
var _attacker_input: PlayerInput = null
var _victim_input: PlayerInput = null
var _script: ScriptInputProvider = ScriptInputProvider.new()
var _victim: Stickman = null
var _dummy: StickmanPuppet = null
var _dummy_home: Vector2 = DUMMY_PARK
var _dummy_sway_phase: float = 0.0
## Rival de la fase: el titere o el stickman simulado, y a que distancia del atacante se coloca.
var _use_dummy: bool = false
var _distance: float = NEAR_DISTANCE
var _press_ticks: Array[int] = []

var _proposals: Array[HitProposal] = []
var _victim_proposals: int = 0
var _self_proposals: int = 0
var _bad_proposals: PackedStringArray = PackedStringArray()
## Tick de la fase en que se vio empezar cada ataque, y que ataque era.
var _start_ticks: Array[int] = []
var _start_ids: Array[int] = []
var _last_seq: int = 0
## Ticks con el hitbox detectando, por numero de ataque.
var _monitor_ticks: Dictionary[int, int] = { }
## Lo mas adelantado que estuvo el puno con el hitbox detectando, por numero de ataque.
var _fist_reach: Dictionary[int, float] = { }
## Distancia al rival en el tick de cada pulsacion.
var _press_distances: Array[float] = []
## Veces que el hitbox del atacante toco sus propios hurtbox (y los descarto): al empezar la fase y
## en total.
var _own_overlaps_base: int = 0
var _own_overlaps_total: int = 0
var _ungrounded_ticks: int = 0
var _peak_separation: float = 0.0
var _invalid: bool = false
var _starts_while_stunned: int = 0
var _attacking_ticks: int = 0
## Tick (del escenario) en que empezo el primer ataque: para saber cuando hacer la captura.
var _first_attack_tick: int = -1
var _tick: int = 0
var _attack_flag_mismatches: int = 0

var _wiring_hit_tick: int = -1
var _wiring_victim_start: Vector2 = Vector2.ZERO
var _wiring_hit_distance: float = 0.0
var _wiring_stunned: bool = false
var _wiring_move: float = 0.0
var _wiring_knockbacks: int = 0
var _wiring_requested: bool = false

var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6600


func setup() -> void:
	_spawner = get_tree().current_scene.get_node("SpawnManager") as SpawnManager
	_authority = get_tree().current_scene.get_node("CombatAuthority") as CombatAuthority
	add_static_box(FLOOR_RECT)
	_rng.seed = seed_value
	_side = -1 if seed_value % 2 == 0 else 1
	_base_x = _rng.randf_range(-150.0, 150.0)
	_dummy_sway_phase = _rng.randf_range(0.0, TAU)
	var center: Vector2 = Vector2(_base_x + _side * NEAR_DISTANCE * 0.5, -90.0)
	frame_camera(Rect2(center - VIEW_SIZE * 0.5, VIEW_SIZE))
	metrics["side"] = _side
	metrics["base_x"] = snappedf(_base_x, 0.01)
	_spawn_cast()
	_begin(Stage.SETTLE)


func step(tick: int) -> void:
	if is_done():
		return
	_tick = tick
	_stage_tick += 1
	if _stage == Stage.WIRING and not _step_wiring_setup():
		return
	# En `cooldown` se machaca el boton sin pulsaciones contadas: como cada golpe lanza al atacante hacia
	# el rival (lunge_speed), se recoloca al rival a la distancia de la fase mientras el atacante no
	# golpea, para que cada jab siga saliendo a la distancia de siempre.
	var keep_distance: bool = _stage == Stage.COOLDOWN and not _attacker.is_attacking()
	if _stage_tick == 1 or _press_ticks.has(_stage_tick + ALIGN_LEAD) or keep_distance:
		_align_rival()
	_attacker_input.end_tick()
	_script.poll(_attacker_input, _stage_tick)
	_victim_input.end_tick()
	_measure()
	if _dummy != null:
		# Como hara PuppetDriver: la pose del titere cambia un poco en cada tick.
		var sway: Vector2 = Vector2(DUMMY_SWAY * sin(_dummy_sway_phase + _stage_tick * 0.2), 0.0)
		_dummy.set_pose(StickmanPuppet.make_standing_pose(CONFIG, _dummy_home + sway))
	if _stage == Stage.SOLO and _stage_tick == SOLO_KNOCK_TICK:
		_attacker.apply_knockback(
			Vector2(-_side * SOLO_KNOCKBACK.x, SOLO_KNOCKBACK.y),
			SOLO_HITSTUN_SECONDS,
			_attacker.get_center(),
		)
	if _stage == Stage.WIRING:
		_measure_wiring()
	if _stage_tick < _stage_length:
		return
	_close_stage()
	if _stage == Stage.WIRING:
		_finish()
	else:
		_begin((_stage + 1) as Stage)

# --- Preparacion ---


## El atacante, un rival simulado delante de el y un titere aparcado lejos. Duran hasta `solo`.
func _spawn_cast() -> void:
	var players: Node = get_world_slot("Players")
	_attacker = Stickman.create(
		CONFIG,
		ATTACKER_ID,
		Vector2(_base_x, -SPAWN_HEIGHT),
		ATTACKER_COLOR,
	)
	_attacker.name = "Attacker"
	_attacker_input = PlayerInput.new()
	_attacker.input = _attacker_input
	_attacker.set_facing(_side)
	players.add_child(_attacker)
	_watch_attacker()
	var victim_hip: Vector2 = Vector2(_base_x + _side * NEAR_DISTANCE, -SPAWN_HEIGHT)
	_victim = Stickman.create(CONFIG, VICTIM_ID, victim_hip, VICTIM_COLOR)
	_victim.name = "Victim"
	_victim.life_id = VICTIM_LIFE
	_victim_input = PlayerInput.new()
	_victim.input = _victim_input
	_victim.set_facing(-_side)
	players.add_child(_victim)
	_victim.hit_proposed.connect(_on_victim_proposal)
	_attacker.set_uniform_velocity(Vector2(_rng.randf_range(-MAX_SPAWN_PUSH, MAX_SPAWN_PUSH), 0.0))
	_victim.set_uniform_velocity(Vector2(_rng.randf_range(-MAX_SPAWN_PUSH, MAX_SPAWN_PUSH), 0.0))
	_dummy = StickmanPuppet.create(CONFIG, DUMMY_ID, DUMMY_PARK, DUMMY_COLOR)
	_dummy.name = "Dummy"
	_dummy.life_id = DUMMY_LIFE
	players.add_child(_dummy)


func _watch_attacker() -> void:
	_attacker.hit_proposed.connect(_on_attacker_proposal)
	_last_seq = _attacker.get_attack_seq()


func _begin(stage: Stage) -> void:
	_stage = stage
	_stage_tick = 0
	_script = ScriptInputProvider.new()
	_press_ticks.clear()
	_proposals.clear()
	_victim_proposals = 0
	_bad_proposals.clear()
	_start_ticks.clear()
	_start_ids.clear()
	_monitor_ticks.clear()
	_fist_reach.clear()
	_press_distances.clear()
	_ungrounded_ticks = 0
	_starts_while_stunned = 0
	_use_dummy = false
	match stage:
		Stage.SETTLE:
			_distance = NEAR_DISTANCE
			_stage_length = SETTLE_TICKS
		Stage.NEAR:
			_distance = NEAR_DISTANCE
			_script_presses(PRESSES)
		Stage.BEYOND:
			_distance = _jab.reach + BEYOND_MARGIN
			_script_presses(SHORT_PRESSES)
		Stage.FAR:
			_distance = FAR_DISTANCE
			_script_presses(PRESSES)
		Stage.AWAY:
			_distance = NEAR_DISTANCE
			# De espaldas al rival.
			_attacker.set_facing(-_side)
			_script_presses(SHORT_PRESSES)
		Stage.STRONG:
			_distance = STRONG_DISTANCE
			_attacker.set_facing(_side)
			var hold: int = STRONG_HOLD_TICKS + _rng.randi_range(0, MAX_EXTRA_HOLD_TICKS)
			_press_ticks.append(FIRST_PRESS)
			_script.press(FIRST_PRESS, AttackController.BUTTON)
			_script.release(FIRST_PRESS + hold, AttackController.BUTTON)
			_stage_length = FIRST_PRESS + hold + REST_TICKS
		Stage.COOLDOWN:
			_distance = NEAR_DISTANCE
			_script_cooldown()
		Stage.PUPPET_NEAR:
			_use_dummy = true
			_distance = NEAR_DISTANCE
			_script_presses(PRESSES)
		Stage.PUPPET_FAR:
			_use_dummy = true
			_distance = FAR_DISTANCE
			_script_presses(PRESSES)
		Stage.SOLO:
			_distance = PARK_DISTANCE
			_script_solo()
		Stage.WIRING:
			# Los de antes se van; los jugadores de verdad aparecen unos ticks despues.
			for node: Node in [_attacker, _victim, _dummy]:
				node.queue_free()
			_attacker = null
			_victim = null
			_dummy = null
			_script.tap(WIRING_WARMUP + 40, AttackController.BUTTON, WIRING_TAP_TICKS)
			_stage_length = WIRING_WARMUP + 40 + 160
	_own_overlaps_base = _attacker.get_hitbox().own_overlaps if _attacker != null else 0


## Pone al rival de la fase a su distancia exacta por delante del atacante (y aparca al otro).
func _align_rival() -> void:
	if _stage == Stage.WIRING:
		return
	var attacker_x: float = _attacker.get_center().x
	var rival_x: float = attacker_x + _side * _distance
	var victim_x: float = attacker_x + _side * PARK_DISTANCE if _use_dummy else rival_x
	_victim.teleport(Vector2(victim_x - _victim.get_center().x, 0.0))
	# El titere, de pie como uno de verdad: la cadera a su altura sobre el suelo.
	var standing_hip: Vector2 = Vector2(rival_x, FLOOR_RECT.position.y - CONFIG.stand_height)
	_dummy_home = standing_hip if _use_dummy else DUMMY_PARK


## `count` toques de ataque, cada uno de 1 a 5 ticks y separados mas que el cooldown del jab.
func _script_presses(count: int) -> void:
	var tick: int = FIRST_PRESS
	for index: int in count:
		_press_ticks.append(tick)
		_script.tap(tick, AttackController.BUTTON, _rng.randi_range(1, MAX_TAP_TICKS))
		tick += PRESS_SPACING + _rng.randi_range(0, MAX_EXTRA_SPACING)
	_stage_length = tick + REST_TICKS


## Un jab; tres toques dentro de su cooldown; despues, machacar el boton (pulsar un tick, soltar el
## siguiente) durante 5 cooldowns; una pausa; un golpe fuerte; y machacar otra vez hasta pasado su
## cooldown.
func _script_cooldown() -> void:
	var first: int = FIRST_PRESS
	_script.tap(first, AttackController.BUTTON, 2)
	for offset: int in [10, 20, 28]:
		_script.tap(first + offset, AttackController.BUTTON, 1)
	var mash_end: int = first + 33 + 5 * _jab.cooldown_ticks
	_script_mash(first + 33, mash_end)
	var strong_press: int = mash_end + 2 * _jab.cooldown_ticks
	var strong_release: int = strong_press + STRONG_HOLD_TICKS
	_script.press(strong_press, AttackController.BUTTON)
	_script.release(strong_release, AttackController.BUTTON)
	_script_mash(strong_release + 4, strong_release + _strong.cooldown_ticks + 20)
	_stage_length = strong_release + _strong.cooldown_ticks + 20 + REST_TICKS


func _script_mash(from_tick: int, to_tick: int) -> void:
	var tick: int = from_tick
	while tick < to_tick:
		_script.tap(tick, AttackController.BUTTON, 1)
		tick += 2


## Corre hacia delante, vuelve, salta dos veces y ataca sin parar; a mitad recibe un golpe.
func _script_solo() -> void:
	var forward: Vector2 = Vector2(_side, 0.0)
	_script.move(FIRST_PRESS, forward).move(FIRST_PRESS + 80, Vector2.ZERO)
	_script.move(FIRST_PRESS + 100, -forward).move(FIRST_PRESS + 180, Vector2.ZERO)
	_script.tap(FIRST_PRESS + 40, &"jump", 4).tap(FIRST_PRESS + 140, &"jump", 4)
	_script.move(SOLO_KNOCK_TICK + 120, forward).move(SOLO_KNOCK_TICK + 200, Vector2.ZERO)
	var tick: int = FIRST_PRESS
	while tick < SOLO_KNOCK_TICK + 260:
		_script.tap(tick, AttackController.BUTTON, 1)
		tick += 3
	_stage_length = SOLO_KNOCK_TICK + 260 + REST_TICKS

# --- Medidas de cada tick ---


func _measure() -> void:
	_invalid = _invalid or _attacker.has_invalid_state() or _victim.has_invalid_state()
	_peak_separation = maxf(_peak_separation, _attacker.get_max_joint_separation())
	_peak_separation = maxf(_peak_separation, _victim.get_max_joint_separation())
	var seq: int = _attacker.get_attack_seq()
	if seq != _last_seq:
		_last_seq = seq
		if _first_attack_tick < 0:
			_first_attack_tick = _tick
		_start_ticks.append(_stage_tick)
		_start_ids.append(_attacker.get_attack_id())
		if _attacker.is_stunned():
			_starts_while_stunned += 1
	var hitbox: Hitbox = _attacker.get_hitbox()
	if hitbox.monitoring:
		_monitor_ticks[hitbox.attack_seq] = _monitor_ticks.get(hitbox.attack_seq, 0) + 1
		# El puno del brazo que golpea (los toques alternan de brazo).
		var fist: Vector2 = _attacker.get_fist_position()
		var forward: float = (fist.x - _attacker.get_shoulder_position().x) * _attacker.facing
		var best: float = -INF
		if _fist_reach.has(hitbox.attack_seq):
			best = _fist_reach[hitbox.attack_seq]
		_fist_reach[hitbox.attack_seq] = maxf(best, forward)
	if _attacker.is_attacking():
		_attacking_ticks += 1
	# La marca de "atacando" del snapshot debe decir lo mismo que el stickman.
	var snapshot: RagdollCodec.Snapshot = RagdollCodec.capture(_attacker, 0, 0)
	if snapshot.has_flag(RagdollCodec.Flag.ATTACKING) != _attacker.is_attacking():
		_attack_flag_mismatches += 1
	if _press_ticks.has(_stage_tick):
		_press_distances.append(_get_rival_distance())
	if _stage != Stage.SETTLE and not _attacker.is_grounded():
		_ungrounded_ticks += 1


## Distancia entre el centro del atacante y el de su rival de la fase, con signo: positiva si el
## rival esta del lado en que se le coloco.
func _get_rival_distance() -> float:
	var rival_x: float = _victim.get_center().x
	if _use_dummy and _dummy != null:
		rival_x = _dummy.get_center().x
	return (rival_x - _attacker.get_center().x) * _side


func _on_attacker_proposal(proposal: HitProposal) -> void:
	_proposals.append(proposal)
	_check_proposal(proposal, _attacker)


func _on_victim_proposal(proposal: HitProposal) -> void:
	_victim_proposals += 1
	_check_proposal(proposal, _victim)


## Lo que debe cumplir cualquier propuesta, venga de quien venga.
func _check_proposal(proposal: HitProposal, from: Stickman) -> void:
	if proposal.attacker_id == proposal.victim_id:
		_self_proposals += 1
	if proposal.attacker_id != from.player_id or proposal.attacker_life != from.life_id:
		_bad_proposals.append("atacante equivocado: %s" % proposal.describe())
	if proposal.attack_seq != from.get_attack_seq() or proposal.attack_seq <= 0:
		_bad_proposals.append("numero de ataque equivocado: %s" % proposal.describe())
	if proposal.attack_id != from.get_attack_id():
		_bad_proposals.append("no es el ataque en curso: %s" % proposal.describe())
	if proposal.facing != from.facing:
		_bad_proposals.append("orientacion equivocada: %s" % proposal.describe())
	# El golpe da por delante del atacante y dentro del alcance del ataque, nunca detras. El hitbox
	# se coloco un tick antes: de ahi la holgura.
	var attack: AttackData = ContentDB.get_attack(proposal.attack_id)
	var along: float = (proposal.hit_position.x - from.get_center_of_mass().x) * from.facing
	var in_reach: bool = (
		attack != null and along >= -IMPACT_TOLERANCE and along <= attack.reach + IMPACT_TOLERANCE
	)
	if not proposal.hit_position.is_finite() or not in_reach:
		_bad_proposals.append("punto de impacto fuera de sitio: %s" % proposal.describe())

# --- Cierre de cada fase ---


func _close_stage() -> void:
	var label: String = STAGE_NAMES[_stage]
	if _stage == Stage.SETTLE:
		return
	var monitor_counts: Array[int] = []
	monitor_counts.assign(_monitor_ticks.values())
	var own_overlaps: int = _attacker.get_hitbox().own_overlaps - _own_overlaps_base
	_own_overlaps_total += own_overlaps
	var report: Dictionary = {
		"proposals": _proposals.size(),
		"attacks": _start_ticks.size(),
		"attack_ids": _start_ids.duplicate(),
		"monitor_ticks": monitor_counts,
		"victim_proposals": _victim_proposals,
		"ungrounded_ticks": _ungrounded_ticks,
		"own_overlaps": own_overlaps,
	}
	if not _fist_reach.is_empty():
		var shortest: float = INF
		var longest: float = -INF
		for seq: int in _fist_reach:
			shortest = minf(shortest, _fist_reach[seq])
			longest = maxf(longest, _fist_reach[seq])
		report["fist_reach_min_px"] = snappedf(shortest, 0.1)
		report["fist_reach_max_px"] = snappedf(longest, 0.1)
	if not _press_distances.is_empty():
		var nearest: float = INF
		var farthest: float = -INF
		for distance: float in _press_distances:
			nearest = minf(nearest, distance)
			farthest = maxf(farthest, distance)
		report["press_distance_min_px"] = snappedf(nearest, 0.01)
		report["press_distance_max_px"] = snappedf(farthest, 0.01)
	for problem: String in _bad_proposals:
		_problems.append("%s: %s" % [label, problem])
	if _victim_proposals > 0:
		_problems.append(
			"%s: el rival, que no ataca, propuso %d golpes" % [label, _victim_proposals]
		)
	match _stage:
		Stage.NEAR, Stage.PUPPET_NEAR:
			_expect_press_distance(label, PRESSES)
			_expect_attacks(label, PRESSES, ContentDB.ATTACK_JAB, _jab.active_ticks)
			_expect_one_proposal_per_attack(label, PRESSES, ContentDB.ATTACK_JAB)
			_expect_standing(label, report)
		Stage.BEYOND, Stage.AWAY:
			_expect_press_distance(label, SHORT_PRESSES)
			_expect_attacks(label, SHORT_PRESSES, ContentDB.ATTACK_JAB, _jab.active_ticks)
			_expect_no_proposals(label)
		Stage.FAR, Stage.PUPPET_FAR:
			_expect_press_distance(label, PRESSES)
			_expect_attacks(label, PRESSES, ContentDB.ATTACK_JAB, _jab.active_ticks)
			_expect_no_proposals(label)
		Stage.STRONG:
			_expect_press_distance(label, 1)
			_expect_attacks(label, 1, ContentDB.ATTACK_STRONG_PUNCH, _strong.active_ticks)
			_expect_one_proposal_per_attack(label, 1, ContentDB.ATTACK_STRONG_PUNCH)
			_expect_standing(label, report)
		Stage.COOLDOWN:
			_close_cooldown(label, report)
		Stage.SOLO:
			_close_solo(label, report)
		Stage.WIRING:
			_close_wiring(label, report)
	metrics[label] = report


## Cada pulsacion se hizo con el rival a la distancia de la fase.
func _expect_press_distance(label: String, count: int) -> void:
	if _press_distances.size() != count:
		_problems.append(
			"%s: se midieron %d pulsaciones de %d" % [label, _press_distances.size(), count]
		)
	var tolerance: float = MAX_PRESS_DISTANCE_ERROR + (DUMMY_SWAY if _use_dummy else 0.0)
	for distance: float in _press_distances:
		if absf(distance - _distance) > tolerance:
			_problems.append(
				"%s: una pulsacion se hizo a %.1f px (debia ser a %.0f)"
				% [label, distance, _distance]
			)


## Empezaron `count` ataques, todos el mismo, y cada uno tuvo el hitbox detectando sus ticks activos.
func _expect_attacks(label: String, count: int, attack_id: int, active_ticks: int) -> void:
	if _start_ticks.size() != count:
		_problems.append(
			"%s: empezaron %d ataques (se esperaban %d)" % [label, _start_ticks.size(), count]
		)
	for id: int in _start_ids:
		if id != attack_id:
			_problems.append("%s: salio el ataque %d (se esperaba el %d)" % [label, id, attack_id])
	if _monitor_ticks.size() != count:
		_problems.append(
			"%s: el hitbox se activo en %d ataques (se esperaban %d)"
			% [label, _monitor_ticks.size(), count]
		)
	for seq: int in _monitor_ticks:
		if _monitor_ticks[seq] != active_ticks:
			_problems.append(
				"%s: en el ataque %d el hitbox detecto %d ticks (se esperaban %d)"
				% [label, seq, _monitor_ticks[seq], active_ticks]
			)
		# De pie y quieto, el brazo tiene que llegar estirado a los ticks activos.
		var reach: float = _fist_reach[seq] if _fist_reach.has(seq) else 0.0
		if reach < MIN_FIST_REACH:
			_problems.append(
				"%s: en el ataque %d el puno solo se adelanto %.1f px con el hitbox activo (min %.0f)"
				% [label, seq, reach, MIN_FIST_REACH]
			)


## Exactamente una propuesta por ataque, todas contra el rival de la fase y con sus datos.
func _expect_one_proposal_per_attack(label: String, count: int, attack_id: int) -> void:
	if _proposals.size() != count:
		_problems.append("%s: %d propuestas (se esperaban %d)" % [label, _proposals.size(), count])
	var rival_id: int = DUMMY_ID if _use_dummy else VICTIM_ID
	var rival_life: int = DUMMY_LIFE if _use_dummy else VICTIM_LIFE
	var seen: Dictionary[int, bool] = { }
	for proposal: HitProposal in _proposals:
		if seen.has(proposal.attack_seq):
			_problems.append("%s: dos propuestas del ataque %d" % [label, proposal.attack_seq])
		seen[proposal.attack_seq] = true
		if proposal.victim_id != rival_id or proposal.victim_life != rival_life:
			_problems.append("%s: victima equivocada: %s" % [label, proposal.describe()])
		if attack_id != AttackData.NO_ID and proposal.attack_id != attack_id:
			_problems.append("%s: ataque equivocado: %s" % [label, proposal.describe()])


func _expect_no_proposals(label: String) -> void:
	if not _proposals.is_empty():
		_problems.append(
			"%s: %d propuestas (se esperaba ninguna); la primera: %s"
			% [label, _proposals.size(), _proposals[0].describe()]
		)


## El atacante sigue de pie: nunca perdio el suelo y acaba con la cadera a su altura y el pecho vertical.
func _expect_standing(label: String, report: Dictionary) -> void:
	var height_error: float = absf(_attacker.get_ground_distance() - CONFIG.stand_height)
	var chest: Segment = _attacker.segments[Segment.Id.CHEST]
	var tilt: float = absf(angle_difference(0.0, chest.global_rotation))
	report["final_height_error_px"] = snappedf(height_error, 0.01)
	report["final_chest_tilt_rad"] = snappedf(tilt, 0.001)
	report["final_grounded"] = _attacker.is_grounded()
	if not _attacker.is_grounded():
		_problems.append("%s: el atacante no acaba en el suelo" % label)
	elif height_error > MAX_HEIGHT_ERROR:
		_problems.append(
			"%s: cadera a %.1f px de su altura (max %.0f)" % [label, height_error, MAX_HEIGHT_ERROR]
		)
	if tilt > MAX_CHEST_TILT:
		_problems.append("%s: pecho inclinado %.2f rad (max %.2f)" % [label, tilt, MAX_CHEST_TILT])
	if _ungrounded_ticks > 0:
		_problems.append("%s: %d ticks sin suelo mientras golpeaba" % [label, _ungrounded_ticks])


func _close_cooldown(label: String, report: Dictionary) -> void:
	_expect_one_proposal_per_attack(label, _start_ticks.size(), AttackData.NO_ID)
	for index: int in mini(_proposals.size(), _start_ids.size()):
		if _proposals[index].attack_id != _start_ids[index]:
			_problems.append("%s: la propuesta %d no es del ataque que salio" % [label, index])
	var strong_index: int = _start_ids.find(ContentDB.ATTACK_STRONG_PUNCH)
	var intervals: Array[int] = []
	for index: int in range(1, _start_ticks.size()):
		intervals.append(_start_ticks[index] - _start_ticks[index - 1])
	report["start_intervals_ticks"] = intervals
	var strong_count: int = _start_ids.count(ContentDB.ATTACK_STRONG_PUNCH)
	if strong_count != 1 or strong_index < MIN_COOLDOWN_INTERVALS + 1:
		_problems.append(
			"%s: se esperaba un golpe fuerte tras varios jabs: %s" % [label, _start_ids]
		)
		return
	if strong_index != _start_ids.size() - 2:
		_problems.append(
			"%s: tras el golpe fuerte debia salir un solo jab: %s" % [label, _start_ids]
		)
		return
	# Jabs encadenados machacando el boton: uno cada cooldown del jab, ni antes ni despues.
	var jab_intervals: Array[int] = intervals.slice(0, strong_index - 1)
	report["jab_cooldown_measured_ticks"] = jab_intervals
	for interval: int in jab_intervals:
		if absi(interval - _jab.cooldown_ticks) > COOLDOWN_TOLERANCE:
			_problems.append(
				"%s: entre dos jabs pasaron %d ticks (cooldown %d)"
				% [label, interval, _jab.cooldown_ticks]
			)
	# El primer ataque tras el golpe fuerte sale cuando acaba el cooldown del golpe fuerte.
	var after_strong: int = intervals[strong_index]
	report["strong_cooldown_measured_ticks"] = after_strong
	if absi(after_strong - _strong.cooldown_ticks) > COOLDOWN_TOLERANCE:
		_problems.append(
			"%s: tras el golpe fuerte el siguiente ataque tardo %d ticks (cooldown %d)"
			% [label, after_strong, _strong.cooldown_ticks]
		)
	var counts: Array[int] = []
	counts.assign(_monitor_ticks.values())
	for index: int in _start_ids.size():
		var expected: int = _jab.active_ticks
		if _start_ids[index] == ContentDB.ATTACK_STRONG_PUNCH:
			expected = _strong.active_ticks
		if index >= counts.size() or counts[index] != expected:
			_problems.append(
				"%s: el hitbox del ataque %d no detecto %d ticks" % [label, index, expected]
			)


func _close_solo(label: String, report: Dictionary) -> void:
	_expect_no_proposals(label)
	report["starts_while_stunned"] = _starts_while_stunned
	if _start_ticks.size() < MIN_SOLO_ATTACKS:
		_problems.append("%s: solo empezaron %d ataques" % [label, _start_ticks.size()])
	if _starts_while_stunned > 0:
		_problems.append(
			"%s: %d ataques empezaron estando aturdido" % [label, _starts_while_stunned]
		)
	# Mientras duro el aturdimiento no pudo empezar ningun ataque.
	var stun_ticks: int = roundi(SOLO_HITSTUN_SECONDS * Engine.physics_ticks_per_second)
	for tick: int in _start_ticks:
		if tick > SOLO_KNOCK_TICK and tick <= SOLO_KNOCK_TICK + stun_ticks:
			_problems.append("%s: un ataque empezo en el tick %d, aturdido" % [label, tick])
	if _ungrounded_ticks == 0:
		_problems.append(
			"%s: el atacante no salto ni salio despedido: la prueba no prueba nada" % label
		)


func _finish() -> void:
	metrics["self_proposals"] = _self_proposals
	metrics["own_overlaps_ignored"] = _own_overlaps_total
	metrics["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	metrics["invalid_state"] = _invalid
	metrics["attacking_ticks"] = _attacking_ticks
	metrics["first_attack_seen_tick"] = _first_attack_tick
	metrics["attack_flag_mismatches"] = _attack_flag_mismatches
	if _self_proposals > 0:
		_problems.append("%d propuestas de un jugador contra si mismo" % _self_proposals)
	if _own_overlaps_total == 0:
		_problems.append(
			"el hitbox nunca toco los hurtbox de su dueno: no se probo que los descarta"
		)
	if _invalid:
		_problems.append("estado no finito")
	if _peak_separation > PEAK_SEPARATION:
		_problems.append("pico de separacion %.2f px" % _peak_separation)
	if _attack_flag_mismatches > 0 or _attacking_ticks == 0:
		_problems.append(
			"la marca 'atacando' del snapshot no sigue al stickman (%d ticks distintos)"
			% _attack_flag_mismatches
		)
	finish(_problems.is_empty(), "; ".join(_problems))

# --- Cableado temporal: jugadores de verdad ---


## Da de alta a dos jugadores locales y los hace aparecer por SpawnManager. Devuelve true cuando ya
## estan en juego.
func _step_wiring_setup() -> bool:
	if _attacker != null:
		return true
	if not _wiring_requested:
		_wiring_requested = true
		PlayerRegistry.request_add_player(0, 0)
		PlayerRegistry.request_add_player(1, 0)
		return false
	if not (PlayerRegistry.is_joined(ATTACKER_ID) and PlayerRegistry.is_joined(VICTIM_ID)):
		return false
	_attacker_input = PlayerInput.new()
	_victim_input = PlayerInput.new()
	_spawner.set_player_input(ATTACKER_ID, _attacker_input)
	_spawner.set_player_input(VICTIM_ID, _victim_input)
	_spawner.host_spawn_player(ATTACKER_ID, Vector2(_base_x, -SPAWN_HEIGHT))
	# La victima aparece dos veces: asi su vida no es la 0 y se ve que la propuesta lleva la buena.
	for life: int in 2:
		_spawner.host_spawn_player(
			VICTIM_ID,
			Vector2(_base_x + _side * NEAR_DISTANCE, -SPAWN_HEIGHT),
		)
	# El host solo acepta golpes con la partida en juego. Y cada aparicion deja el % en 0: se fija
	# despues de aparecer.
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)
	MatchState.host_set_percent(VICTIM_ID, WIRING_VICTIM_PERCENT)
	_attacker = _spawner.get_stickman(ATTACKER_ID)
	_victim = _spawner.get_stickman(VICTIM_ID)
	if _attacker == null or _victim == null:
		_problems.append("wiring: los jugadores no aparecieron")
		_finish()
		return false
	_attacker.set_facing(_side)
	_victim.set_facing(-_side)
	_victim.hit_proposed.connect(_on_victim_proposal)
	_victim.knocked_back.connect(_on_wiring_knocked_back)
	_watch_attacker()
	# La fase cuenta desde que aparecen.
	_stage_tick = 0
	return false


func _on_wiring_knocked_back(_launch: Vector2) -> void:
	_wiring_knockbacks += 1


func _measure_wiring() -> void:
	if _wiring_hit_tick < 0:
		if _proposals.is_empty():
			_wiring_victim_start = _victim.get_center()
			_wiring_hit_distance = _get_rival_distance()
			return
		_wiring_hit_tick = _stage_tick
	var since: int = _stage_tick - _wiring_hit_tick
	if since <= WIRING_WINDOW_TICKS:
		_wiring_stunned = _wiring_stunned or _victim.is_stunned()
		_wiring_move = (_victim.get_center().x - _wiring_victim_start.x) * _side


func _close_wiring(label: String, report: Dictionary) -> void:
	report["hit_distance_px"] = snappedf(_wiring_hit_distance, 0.01)
	report["victim_move_px"] = snappedf(_wiring_move, 0.1)
	report["victim_stunned"] = _wiring_stunned
	report["knockbacks"] = _wiring_knockbacks
	report["authority_proposals"] = _authority.proposals_seen
	report["authority_accepted"] = _authority.hits_accepted
	report["authority_applied"] = _authority.hits_applied
	report["authority_discards"] = _authority.describe_discards()
	report["victim_percent"] = MatchState.get_percent(VICTIM_ID)
	report["attacker_percent"] = MatchState.get_percent(ATTACKER_ID)
	report["victim_life"] = _spawner.get_life_id(VICTIM_ID)
	if _spawner.get_life_id(VICTIM_ID) != 1 or _victim.life_id != 1:
		_problems.append("%s: la victima deberia ir por la vida 1" % label)
	if _proposals.size() != 1 or _proposals[0].attack_id != ContentDB.ATTACK_JAB:
		_problems.append(
			"%s: se esperaba 1 propuesta de jab y hubo %d" % [label, _proposals.size()]
		)
		return
	var proposal: HitProposal = _proposals[0]
	if proposal.victim_id != VICTIM_ID or proposal.victim_life != _spawner.get_life_id(VICTIM_ID):
		_problems.append("%s: victima equivocada: %s" % [label, proposal.describe()])
	if (
		_authority.proposals_seen != 1 or _authority.hits_accepted != 1
		or _authority.hits_applied != 1
	):
		_problems.append(
			"%s: CombatAuthority vio %d propuestas, acepto %d y aplico %d (se esperaba 1, 1 y 1)"
			% [label, _authority.proposals_seen, _authority.hits_accepted, _authority.hits_applied]
		)
	if _authority.get_total_discards() != 0 or _authority.get_pending_count() != 0:
		_problems.append(
			"%s: el host descarto '%s' y dejo %d golpes sin cerrar"
			% [label, _authority.describe_discards(), _authority.get_pending_count()]
		)
	# El % solo cambia al confirmarse el golpe, y solo el de la victima: el que tenia + el dano del jab.
	var expected_tenths: int = Protocol.percent_to_tenths(WIRING_VICTIM_PERCENT + _jab.damage)
	if MatchState.get_percent_tenths(VICTIM_ID) != expected_tenths:
		_problems.append(
			"%s: la victima acaba al %.1f %% (se esperaba %.1f)"
			% [label, MatchState.get_percent(VICTIM_ID), expected_tenths / 10.0]
		)
	if MatchState.get_percent_tenths(ATTACKER_ID) != 0:
		_problems.append(
			"%s: el atacante acaba al %.1f %%" % [label, MatchState.get_percent(ATTACKER_ID)]
		)
	if _wiring_knockbacks != 1:
		_problems.append("%s: la victima recibio %d lanzamientos" % [label, _wiring_knockbacks])
	if not _wiring_stunned:
		_problems.append("%s: la victima no quedo aturdida" % label)
	if _wiring_move < WIRING_MIN_MOVE:
		_problems.append(
			"%s: la victima se movio %.1f px en %d ticks (min %.0f)"
			% [label, _wiring_move, WIRING_WINDOW_TICKS, WIRING_MIN_MOVE]
		)
