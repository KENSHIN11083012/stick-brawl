extends Scenario
## Knockback y aturdimiento sobre el ragdoll, por la cadena de golpes de verdad y en el nivel de
## prueba (Main, RoundFlow, CombatAuthority). Dos jugadores locales: un atacante guionizado pega a
## una victima colocada de pie en el CENTRO de la plataforma, una vez por caso, con el % de la
## victima fijado antes (MatchState.host_set_percent):
##   golpe fuerte, victima sin tocar nada    % = 0, 20 ... 200 y, de 10 en 10, de 80 a 170
##   jab, victima sin tocar nada             % = 0, 5, 10, 50, 100, 150 y 195
##   victima machacando el mando             golpe fuerte al 60 %, jab al 0 % (flinch) y jab al 100 %
##   victima en movimiento                   jab al 0 % (flinch) a una victima que viene resbalando
##                                           hacia el atacante: debe seguir con la velocidad que traia
## De cada caso se mide lo que recorre la victima, cuanto sube, cuanto dura aturdida, si la entrada
## tuvo algun efecto mientras lo estaba, si se levanta, y si el golpe la mata.
##
## KO, definido: la victima no toca el mando y el golpe, el solo, se lleva su centro (la cadera) fuera
## de la zona de muerte del nivel. Lo contrario es que acabe otra vez de pie en el nivel. Todo caso
## termina en una de las dos cosas. El KO es "directo" si ninguna parte de su cuerpo volvio a tocar
## el nivel antes de salir, e "indirecto" si toco algo y salio despues (resbalando o rebotando en la
## plataforma, o rozando una de las plataformas altas): las dos cuentan como KO, y la tabla dice
## cual fue. Una victima que salio de la zona vuelve a aparecer sola (lo pide Main, como en una
## partida) y el caso siguiente la recoloca.
##
## "Lo recorrido": distancia horizontal desde donde recibio el golpe hasta que vuelve a tocar la
## plataforma en la que estaba (aterriza) o, si no vuelve a tocarla, hasta que sale de la zona.
##
## "Empieza a matar" (lo que se compara con el objetivo de 90-160 %): el % mas bajo desde el que
## TODOS los casos probados matan. Tambien se anota el primer % con algun KO y el primer KO directo.
##
## Las semillas cambian el lado (las pares, el atacante a la derecha), unos px la distancia del golpe
## y el sitio de la victima, y lo que se espera entre casos.

signal stepped
signal parked

enum Mode {
	PASSIVE,
	MASHING,
	MOVING,
}

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const STRONG_PERCENTS: Array[int] = [
	0,
	20,
	40,
	60,
	80,
	90,
	100,
	110,
	120,
	130,
	140,
	150,
	160,
	170,
	180,
	200,
]
## Los del barrido "de 20 en 20" con el que se comprueba que la distancia crece.
const SWEEP_STEP: int = 20
const JAB_PERCENTS: Array[int] = [0, 5, 10, 50, 100, 150, 195]
const HIT_DISTANCE: float = 57.0
const MAX_DISTANCE_JITTER: float = 2.0
const MAX_CENTER_JITTER: float = 3.0
## Ticks seguidos de pie antes de dar el golpe (y un extra al azar).
const SETTLE_TICKS: int = 120
const MAX_EXTRA_SETTLE_TICKS: int = 20
const TAP_TICKS: int = 2
const STRONG_HOLD_TICKS: int = 45
const HIT_WAIT_TICKS: int = 240
const CASE_TIMEOUT_TICKS: int = 1500
const MAX_GET_UP_TICKS: int = 360
const MAX_STANDING_TILT: float = 0.3
const MAX_STANDING_HEIGHT_ERROR: float = 5.0
const MAX_STANDING_SPEED: float = 30.0
const PEAK_SEPARATION: float = 6.0
const GEOMETRY_TOLERANCE: float = 1.0
## Lo cerca del suelo (px) que debe estar el punto mas bajo del cuerpo para contar como apoyado.
const TOUCH_TOLERANCE: float = 1.5
## Con el punto mas bajo del cuerpo a mas de esto del suelo, la victima "ha despegado".
const AIRBORNE_CLEARANCE: float = 4.0
## Un suelo al menos esto por encima de la plataforma principal es "otra plataforma".
const HIGHER_SURFACE_MIN: float = 20.0
const MAX_STUN_TICK_ERROR: int = 2
## Dos vecinos del barrido: el de mas % recorre al menos esto de lo que recorre el de menos.
const MONOTONIC_SLACK: float = 0.95
## Golpe fuerte: no mata al 80 % o menos, mata al 170 % o mas, y empieza a matar en el % de
## docs/TUNING.md, con un paso de 10 de margen entre semillas.
const KO_NEVER_UP_TO: int = 80
const KO_ALWAYS_FROM: int = 170
const KO_MIN_THRESHOLD: int = 90
const KO_MAX_THRESHOLD: int = 160
const KO_EXPECTED_THRESHOLD: int = 120
const KO_THRESHOLD_SLACK: int = 10
## Un golpe que lanza deja a la victima con la velocidad del golpe: al tick siguiente su centro de
## masas lleva al menos esta parte.
const MIN_LAUNCH_SPEED_RATIO: float = 0.9
## A partir de este KB el jab ya desplaza claramente mas que un flinch. Justo por encima de KB 30
## lanza a poco mas de 100 px/s y mueve casi lo mismo que el tope de un flinch.
const CLEAR_LAUNCH_KB: float = 35.0
## Victima en movimiento: velocidad (px/s, hacia el atacante) que se le da estos ticks despues de
## pulsar el jab, justo antes de que conecte. Un flinch debe dejarle al menos MIN_KEPT_SPEED_RATIO de
## la que traia en el tick del golpe (por el camino del lanzamiento se quedaria con el 20 %).
const MOVING_SPEED: float = 300.0
const MOVING_PUSH_TICKS: int = 8
const MIN_KEPT_SPEED_RATIO: float = 0.6
## Flinch: la victima no se mueve del sitio ni pierde la vertical (los limites de sc_stand).
const FLINCH_WINDOW_TICKS: int = 60
const FLINCH_MAX_MOVE: float = 20.0
const FLINCH_MAX_TILT: float = 0.15
const FLINCH_MAX_HEIGHT_ERROR: float = 5.0

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _combat: CombatAuthority = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _attacker_id: int = 0
var _victim_id: int = 1
var _side: int = 1
var _tick: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _release_tick: int = 0
var _mash_from_tick: int = -1
var _floor_rects: Array[Rect2] = []
## La plataforma principal: la geometria solida que hay bajo el centro del nivel.
var _platform: Rect2 = Rect2()
var _blast: Rect2 = Rect2()
var _applied: Protocol.HitEvent = null
var _jumps: int = 0
var _strong_rows: Array[Dictionary] = []
var _jab_rows: Array[Dictionary] = []
var _mash_rows: Array[Dictionary] = []
var _moving_rows: Array[Dictionary] = []
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 30000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_rng.seed = seed_value
	_side = -1 if seed_value % 2 == 0 else 1
	metrics["side"] = _side
	metrics["launch_factor"] = Knockback.LAUNCH_FACTOR
	_main.start_local_game()
	NetManager.session_ended.connect(_on_session_ended)
	_combat.hit_applied.connect(_on_hit_applied)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	if _inputs.has(_attacker_id):
		var attacker_input: PlayerInput = _inputs[_attacker_id]
		attacker_input.end_tick()
		attacker_input.set_held(AttackController.BUTTON, tick < _release_tick)
	if _inputs.has(_victim_id):
		var victim_input: PlayerInput = _inputs[_victim_id]
		victim_input.end_tick()
		var mashing: bool = _mash_from_tick >= 0 and tick >= _mash_from_tick
		# Machacar: correr hacia el atacante y, en ticks alternos, saltar y atacar.
		victim_input.move = Vector2(-_side, 0.0) if mashing else Vector2.ZERO
		var pressed: bool = mashing and (tick - _mash_from_tick) % 2 == 0
		victim_input.set_held(&"jump", pressed)
		victim_input.set_held(AttackController.BUTTON, pressed)
	stepped.emit()

# --- Guion ---


func _run() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	await _wait_until(_players_are.bind(2), WAIT_TICKS, "tener los dos jugadores")
	for player_id: int in PlayerRegistry.get_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)
	# El barrido da mas KO que vidas tiene una partida normal: aqui la victima no se queda sin ellas.
	_main.get_referee().stocks_per_player = Protocol.MAX_STOCKS
	_main.get_referee().time_limit_s = 0
	_expect(_flow.host_start_match(), "no se pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	var level: Level = _main.get_level()
	_blast = level.blast_rect
	for body: Node in level.find_children("*", "StaticBody2D", true, false):
		var solid: StaticBody2D = body as StaticBody2D
		if solid.collision_layer & Layers.WORLD_SOLID != 0:
			for child: Node in solid.get_children():
				var shape_node: CollisionShape2D = child as CollisionShape2D
				if shape_node != null:
					var size: Vector2 = (shape_node.shape as RectangleShape2D).size
					_floor_rects.append(Rect2(shape_node.global_position - size * 0.5, size))
	for rect: Rect2 in _floor_rects:
		if rect.position.x <= 0.0 and rect.end.x >= 0.0:
			_platform = rect
	if _platform.size == Vector2.ZERO:
		await _abort("el nivel no tiene plataforma bajo su centro")
	for player_id: int in PlayerRegistry.get_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	for percent: int in STRONG_PERCENTS:
		_strong_rows.append(await _run_case(ContentDB.ATTACK_STRONG_PUNCH, percent, Mode.PASSIVE))
	for percent: int in JAB_PERCENTS:
		_jab_rows.append(await _run_case(ContentDB.ATTACK_JAB, percent, Mode.PASSIVE))
	_mash_rows.append(await _run_case(ContentDB.ATTACK_STRONG_PUNCH, 60, Mode.MASHING))
	_mash_rows.append(await _run_case(ContentDB.ATTACK_JAB, 0, Mode.MASHING))
	_mash_rows.append(await _run_case(ContentDB.ATTACK_JAB, 100, Mode.MASHING))
	_moving_rows.append(await _run_case(ContentDB.ATTACK_JAB, 0, Mode.MOVING))
	_check_strong()
	_check_jab()
	_check_mashing()
	_check_moving()
	metrics["strong"] = _strong_rows
	metrics["jab"] = _jab_rows
	metrics["mashing"] = _mash_rows
	metrics["moving"] = _moving_rows
	metrics["strong_table"] = _format_table(_strong_rows)
	metrics["jab_table"] = _format_table(_jab_rows)
	_close()


## Un golpe a la victima con ese % y lo que pasa despues. Devuelve la fila de medidas.
func _run_case(attack_id: int, percent: int, mode: Mode) -> Dictionary:
	var attack: AttackData = ContentDB.get_attack(attack_id)
	var suffix: String = ""
	if mode == Mode.MASHING:
		suffix = " machacando"
	elif mode == Mode.MOVING:
		suffix = " en movimiento"
	var label: String = "%s al %d %%%s" % [attack.display_name, percent, suffix]
	var center_x: float = _rng.randf_range(-MAX_CENTER_JITTER, MAX_CENTER_JITTER)
	var distance: float = HIT_DISTANCE + _rng.randf_range(-MAX_DISTANCE_JITTER, MAX_DISTANCE_JITTER)
	var settle: int = SETTLE_TICKS + _rng.randi_range(0, MAX_EXTRA_SETTLE_TICKS)
	await _prepare(center_x, distance, settle, label)
	var victim: Stickman = _spawner.get_stickman(_victim_id)
	var life: int = _spawner.get_life_id(_victim_id)
	if not victim.jumped.is_connected(_on_victim_jumped):
		victim.jumped.connect(_on_victim_jumped)
	MatchState.host_set_percent(_victim_id, float(percent))
	_applied = null
	_jumps = 0
	var hold: int = TAP_TICKS if attack_id == ContentDB.ATTACK_JAB else STRONG_HOLD_TICKS
	_inputs[_attacker_id].set_held(AttackController.BUTTON, true)
	_release_tick = _tick + hold + 1
	var waited: int = 0
	var speed_before: float = 0.0
	while _applied == null:
		# La velocidad que trae la victima en el tick en que le llega el golpe.
		speed_before = victim.get_velocity().x
		await stepped
		waited += 1
		if mode == Mode.MOVING and waited == MOVING_PUSH_TICKS:
			victim.set_uniform_velocity(Vector2(-_side * MOVING_SPEED, 0.0))
		if waited > HIT_WAIT_TICKS:
			await _abort("%s: el golpe no llego a la victima" % label)
	var hit: Protocol.HitEvent = _applied
	var start: Vector2 = victim.get_center()
	var attack_seq_before: int = victim.get_attack_seq()
	var facing_before: int = victim.facing
	if mode == Mode.MASHING:
		_mash_from_tick = _tick + 1
	var row: Dictionary = {
		"attack": attack_id,
		"percent": percent,
		"kb": snappedf(attack.compute_knockback(percent + attack.damage), 0.1),
		"speed": snappedf(hit.velocity.length(), 0.1),
		"flinch": hit.flinch,
		"hitstun_ticks": hit.hitstun_ticks,
	}
	var ticks: int = 0
	var stun_ticks: int = 0
	var stun_end_tick: int = -1
	var control_tick: int = -1
	var left_ground: bool = false
	var airborne: bool = false
	var touched_other: bool = false
	var land_tick: int = -1
	var land_distance: float = 0.0
	var max_distance: float = 0.0
	var peak_height: float = 0.0
	var peak_separation: float = 0.0
	var peak_speed: float = 0.0
	var window_move: float = 0.0
	var window_tilt: float = 0.0
	var window_ungrounded: int = 0
	var tunnelled: int = 0
	var invalid: bool = false
	var input_effects: int = 0
	var ko: bool = false
	var get_up_ticks: int = -1
	var speed_after: float = 0.0
	# El tick en que se aplica el golpe ya cuenta como aturdido.
	while true:
		if _spawner.get_life_id(_victim_id) != life:
			# El arbitro ya le quito la vida: salio de la zona en el tick anterior.
			ko = true
			break
		var center: Vector2 = victim.get_center()
		var travelled: float = absf(center.x - start.x)
		max_distance = maxf(max_distance, travelled)
		if land_tick < 0:
			# Lo que sube en el vuelo (despues de aterrizar ya no cuenta).
			peak_height = maxf(peak_height, start.y - center.y)
		peak_separation = maxf(peak_separation, victim.get_max_joint_separation())
		peak_speed = maxf(peak_speed, victim.get_max_segment_speed())
		invalid = invalid or victim.has_invalid_state()
		tunnelled += _count_tunnelled(victim)
		if not _blast.has_point(center):
			ko = true
			break
		var chest: Segment = victim.segments[Segment.Id.CHEST]
		var tilt: float = absf(angle_difference(0.0, chest.global_rotation))
		if ticks == 0:
			speed_after = victim.get_velocity().length()
			row["speed_x_before"] = snappedf(speed_before, 0.1)
			row["speed_x_after"] = snappedf(victim.get_velocity().x, 0.1)
		if ticks < FLINCH_WINDOW_TICKS:
			window_move = maxf(window_move, center.distance_to(start))
			window_tilt = maxf(window_tilt, tilt)
			if not victim.is_grounded():
				window_ungrounded += 1
		if ticks == FLINCH_WINDOW_TICKS:
			row["height_error_at_window_end"] = snappedf(
				absf(victim.get_ground_distance() - SpawnManager.CONFIG.stand_height),
				0.1,
			)
		if victim.is_stunned():
			stun_ticks += 1
			# Aturdida, la entrada no cuenta: ni velocidad pedida, ni giro, ni salto, ni ataque.
			var moved_by_input: bool = (
				victim.move_target_speed != 0.0 or victim.facing != facing_before
				or victim.get_attack_seq() != attack_seq_before or victim.is_charging()
			)
			if moved_by_input or _jumps > 0:
				input_effects += 1
		elif stun_end_tick < 0:
			stun_end_tick = ticks
		if stun_end_tick >= 0 and control_tick < 0 and victim.move_target_speed != 0.0:
			control_tick = ticks
		if not victim.is_grounded():
			left_ground = true
		var on_platform: bool = _is_on_platform(victim)
		if not on_platform:
			airborne = true
		# Aterriza: vuelve a tocar la plataforma de la que salio. Si llego a separarse de ella, el
		# primer tick en que alguna parte del cuerpo la toca; si el golpe no la levanto, en cuanto
		# deja de subir.
		var landed: bool = on_platform and (airborne or victim.get_velocity().y >= 0.0)
		if landed and land_tick < 0 and ticks > 0:
			land_tick = ticks
			land_distance = travelled
		# Lo demas que toque por el camino (una plataforma alta) se anota aparte.
		if _is_on_higher_surface(victim):
			touched_other = true
		var up: bool = land_tick >= 0 and stun_end_tick >= 0 and _is_standing(victim)
		if up and get_up_ticks < 0:
			get_up_ticks = ticks - maxi(land_tick, stun_end_tick)
		# Un caso sin entrada termina cuando la victima esta otra vez de pie (y, para poder juzgar
		# un flinch, no antes de que pase su ventana).
		if mode != Mode.MASHING and get_up_ticks >= 0 and ticks > FLINCH_WINDOW_TICKS:
			break
		if mode == Mode.MASHING and stun_end_tick >= 0 and ticks > stun_end_tick + 30:
			break
		if ticks > CASE_TIMEOUT_TICKS:
			_problems.append("%s: ni sale del nivel ni se levanta" % label)
			break
		await stepped
		ticks += 1
	_mash_from_tick = -1
	row["ko"] = ko
	# Directo: salio del nivel sin que ninguna parte del cuerpo volviera a tocar el suelo.
	var touched_level: bool = land_tick >= 0 or touched_other
	row["direct"] = ko and not touched_level
	row["touched_other"] = touched_other
	row["outcome"] = "se levanta"
	if ko:
		row["outcome"] = "KO indirecto" if touched_level else "KO directo"
		if touched_other and land_tick < 0:
			row["outcome"] = "KO indirecto (roza una plataforma alta)"
	row["ticks"] = ticks
	row["launch_speed_seen"] = snappedf(speed_after, 0.1)
	# Lo recorrido hasta aterrizar o, si no llego a aterrizar, hasta salir de la zona de muerte.
	row["distance"] = snappedf(land_distance if land_tick >= 0 else max_distance, 0.1)
	row["max_distance"] = snappedf(max_distance, 0.1)
	row["peak_height"] = snappedf(peak_height, 0.1)
	row["stun_ticks"] = stun_ticks
	row["left_ground"] = left_ground
	row["land_tick"] = land_tick
	row["get_up_ticks"] = get_up_ticks
	row["control_tick"] = control_tick
	row["input_effects"] = input_effects
	row["jumps"] = _jumps
	row["window_move"] = snappedf(window_move, 0.1)
	row["window_tilt"] = snappedf(window_tilt, 0.001)
	row["window_ungrounded"] = window_ungrounded
	row["peak_separation"] = snappedf(peak_separation, 0.01)
	row["peak_speed"] = snappedf(peak_speed, 1.0)
	# Sanidad fisica, en todos los casos.
	if invalid:
		_problems.append("%s: estado no finito" % label)
	if peak_separation > PEAK_SEPARATION:
		_problems.append("%s: pico de separacion %.2f px" % [label, peak_separation])
	if tunnelled > 0:
		_problems.append("%s: %d muestras dentro de la plataforma" % [label, tunnelled])
	if peak_speed > SpawnManager.CONFIG.max_linear_speed + 1.0:
		_problems.append("%s: un cuerpo llego a %.0f px/s" % [label, peak_speed])
	# El aturdimiento dura lo que dice el golpe (si no salio del nivel antes de acabarlo).
	if stun_end_tick >= 0 and absi(stun_ticks - hit.hitstun_ticks) > MAX_STUN_TICK_ERROR:
		_problems.append(
			"%s: aturdida %d ticks (el golpe decia %d)" % [label, stun_ticks, hit.hitstun_ticks]
		)
	if input_effects > 0:
		_problems.append(
			"%s: la entrada tuvo efecto en %d ticks de aturdimiento" % [label, input_effects]
		)
	if mode != Mode.MASHING and not ko and (get_up_ticks < 0 or get_up_ticks > MAX_GET_UP_TICKS):
		_problems.append(
			"%s: tarda %d ticks en levantarse (max %d)" % [label, get_up_ticks, MAX_GET_UP_TICKS]
		)
	return row


## Deja a los dos de pie y quietos en su sitio: la victima en el centro de la plataforma (mas
## `center_x`) y el atacante a `distance`, mirandola.
func _prepare(center_x: float, distance: float, settle_ticks: int, label: String) -> void:
	var steady: int = 0
	var waited: int = 0
	while steady < settle_ticks:
		await stepped
		waited += 1
		if waited > CASE_TIMEOUT_TICKS:
			await _abort("%s: los jugadores no llegan a estar de pie en su sitio" % label)
		var victim: Stickman = _spawner.get_stickman(_victim_id)
		var attacker: Stickman = _spawner.get_stickman(_attacker_id)
		if victim == null or attacker == null:
			# Tras un KO la victima tarda 1.5 s en reaparecer.
			steady = 0
			continue
		if MatchState.is_invincible(_victim_id, NetManager.now_ms()):
			# Recien reaparecida es invencible 2 s: un golpe ahora no contaria.
			steady = 0
			continue
		if not _is_standing(victim) or not _is_standing(attacker):
			# Primero se levantan donde esten; se recolocan cuando ya estan de pie.
			steady = 0
			continue
		if steady == 0 or steady == settle_ticks - 8:
			# Cara a cara: el golpe llega de frente y la victima sale hacia atras.
			_place(victim, center_x)
			_place(attacker, center_x - _side * distance)
			attacker.set_facing(_side)
			victim.set_facing(-_side)
		steady += 1


func _place(stickman: Stickman, x: float) -> void:
	var offset: float = x - stickman.get_center().x
	if absf(offset) > 0.25:
		stickman.teleport(Vector2(offset, 0.0))


func _is_standing(stickman: Stickman) -> bool:
	if not stickman.is_grounded() or stickman.is_stunned():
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


## Verdadero si alguna parte del cuerpo toca la plataforma principal: la cadera esta sobre ella (en
## horizontal) y el punto mas bajo del cuerpo llega a su superficie.
func _is_on_platform(stickman: Stickman) -> bool:
	var center: Vector2 = stickman.get_center()
	if center.x < _platform.position.x or center.x > _platform.end.x:
		return false
	return stickman.get_bottom_y() >= _platform.position.y - TOUCH_TOLERANCE


## Verdadero si el cuerpo esta apoyado en un suelo mas alto que la plataforma principal (una de las
## plataformas atravesables, que solo son solidas para quien esta entero por encima).
func _is_on_higher_surface(stickman: Stickman) -> bool:
	var ground_distance: float = stickman.get_ground_distance()
	if not is_finite(ground_distance):
		return false
	var surface_y: float = stickman.get_center().y + ground_distance
	if surface_y > _platform.position.y - HIGHER_SURFACE_MIN:
		return false
	return surface_y - stickman.get_bottom_y() <= AIRBORNE_CLEARANCE


## Cuerpos de la victima cuyo centro esta dentro de la geometria solida del nivel.
func _count_tunnelled(stickman: Stickman) -> int:
	var inside: int = 0
	for segment: Segment in stickman.segments:
		for rect: Rect2 in _floor_rects:
			if rect.grow(-GEOMETRY_TOLERANCE).has_point(segment.global_position):
				inside += 1
	return inside

# --- Comprobaciones ---


func _check_strong() -> void:
	# Barrido de 20 en 20: lo recorrido hasta aterrizar o salir del nivel no baja al subir el %.
	var previous: float = -1.0
	var previous_percent: int = -1
	var first_ko: int = -1
	var first_direct: int = -1
	var last_survivor: int = -1
	var highest: int = 0
	for row: Dictionary in _strong_rows:
		var percent: int = row["percent"]
		var distance: float = row["distance"]
		var ko: bool = row["ko"]
		var direct: bool = row["direct"]
		var flinch: bool = row["flinch"]
		highest = maxi(highest, percent)
		if percent % SWEEP_STEP == 0:
			if previous >= 0.0 and distance < previous * MONOTONIC_SLACK:
				_problems.append(
					"golpe fuerte: al %d %% recorre %.0f px y al %d %% recorria %.0f"
					% [percent, distance, previous_percent, previous]
				)
			previous = distance
			previous_percent = percent
		if ko and first_ko < 0:
			first_ko = percent
		if direct and first_direct < 0:
			first_direct = percent
		if not ko:
			last_survivor = maxi(last_survivor, percent)
		if ko and percent <= KO_NEVER_UP_TO:
			_problems.append(
				"golpe fuerte: mata al %d %% (no debe hasta pasar del %d)"
				% [percent, KO_NEVER_UP_TO]
			)
		if not ko and percent >= KO_ALWAYS_FROM:
			_problems.append(
				"golpe fuerte: no mata al %d %% (debe desde el %d)" % [percent, KO_ALWAYS_FROM]
			)
		if flinch:
			_problems.append("golpe fuerte: al %d %% sale como flinch" % percent)
		_check_launch_speed("golpe fuerte al %d %%" % percent, row)
	# Empieza a matar: el primer % probado por encima del ultimo que sobrevive.
	var threshold: int = -1
	for row: Dictionary in _strong_rows:
		var percent: int = row["percent"]
		if percent > last_survivor and (threshold < 0 or percent < threshold):
			threshold = percent
	metrics["strong_ko_threshold"] = threshold
	metrics["strong_first_ko"] = first_ko
	metrics["strong_first_direct_ko"] = first_direct
	metrics["strong_last_survivor"] = last_survivor
	if last_survivor >= highest or threshold < KO_MIN_THRESHOLD or threshold > KO_MAX_THRESHOLD:
		_problems.append(
			"golpe fuerte: empieza a matar al %d %% (debe ser entre %d y %d)"
			% [threshold, KO_MIN_THRESHOLD, KO_MAX_THRESHOLD]
		)
	if absi(threshold - KO_EXPECTED_THRESHOLD) > KO_THRESHOLD_SLACK:
		_problems.append(
			"golpe fuerte: empieza a matar al %d %% (lo afinado es %d +- %d)"
			% [threshold, KO_EXPECTED_THRESHOLD, KO_THRESHOLD_SLACK]
		)
	if first_ko < KO_MIN_THRESHOLD:
		_problems.append(
			"golpe fuerte: ya hay un KO al %d %% (no debe haber ninguno por debajo del %d)"
			% [first_ko, KO_MIN_THRESHOLD]
		)


func _check_jab() -> void:
	var flinches: int = 0
	var clear_launches: int = 0
	var flinch_move: float = 0.0
	for row: Dictionary in _jab_rows:
		var percent: int = row["percent"]
		var kb: float = row["kb"]
		var flinch: bool = row["flinch"]
		var move: float = row["window_move"]
		var ko: bool = row["ko"]
		var label: String = "jab al %d %%" % percent
		if ko:
			_problems.append("%s: mata" % label)
		if flinch != Knockback.is_flinch(kb):
			_problems.append("%s (KB %.1f): el flinch no es el de la formula" % [label, kb])
		if flinch:
			flinches += 1
			flinch_move = maxf(flinch_move, move)
			_check_flinch_row(label, row)
			continue
		# Por encima de KB 30 lanza: la victima sale con la velocidad del golpe.
		_check_launch_speed(label, row)
		if kb >= CLEAR_LAUNCH_KB:
			clear_launches += 1
			if move <= FLINCH_MAX_MOVE:
				_problems.append(
					"%s (KB %.1f): deberia lanzar y solo mueve %.1f px" % [label, kb, move]
				)
		elif move <= flinch_move:
			_problems.append(
				"%s (KB %.1f): mueve %.1f px, no mas que un flinch (%.1f)"
				% [label, kb, move, flinch_move]
			)
	if flinches < 2 or clear_launches < 2:
		_problems.append(
			"jab: %d flinch y %d lanzamientos claros: no se probaron las dos cosas"
			% [flinches, clear_launches]
		)


## Un golpe que lanza deja a la victima, al tick siguiente, con la velocidad que decia el golpe.
func _check_launch_speed(label: String, row: Dictionary) -> void:
	var wanted: float = row["speed"]
	var seen: float = row["launch_speed_seen"]
	if seen < wanted * MIN_LAUNCH_SPEED_RATIO:
		_problems.append(
			"%s: tras el golpe la victima va a %.0f px/s (el golpe decia %.0f)"
			% [label, seen, wanted]
		)


## Un flinch no lanza: la victima no se mueve del sitio, no despega, no pierde la vertical y queda
## aturdida el minimo.
func _check_flinch_row(label: String, row: Dictionary) -> void:
	var move: float = row["window_move"]
	var tilt: float = row["window_tilt"]
	var ungrounded: int = row["window_ungrounded"]
	var stun: int = row["stun_ticks"]
	var height_error: float = row.get("height_error_at_window_end", INF)
	var minimum: int = roundi(Knockback.HITSTUN_MIN * Engine.physics_ticks_per_second)
	if move > FLINCH_MAX_MOVE:
		_problems.append(
			"%s: un flinch mueve a la victima %.1f px (max %.0f)" % [label, move, FLINCH_MAX_MOVE]
		)
	if tilt > FLINCH_MAX_TILT:
		_problems.append(
			"%s: en un flinch el pecho se inclina %.3f rad (max %.2f)"
			% [label, tilt, FLINCH_MAX_TILT]
		)
	if ungrounded > 0:
		_problems.append(
			"%s: en un flinch la victima pierde el suelo %d ticks" % [label, ungrounded]
		)
	if height_error > FLINCH_MAX_HEIGHT_ERROR:
		_problems.append(
			"%s: tras un flinch la cadera queda a %.1f px de su altura" % [label, height_error]
		)
	if absi(stun - minimum) > MAX_STUN_TICK_ERROR:
		_problems.append(
			"%s: un flinch aturde %d ticks (el minimo son %d)" % [label, stun, minimum]
		)
	var speed: float = row["speed"]
	if speed != 0.0:
		_problems.append("%s: un flinch lleva velocidad de lanzamiento" % label)


## Con la victima machacando el mando: nada tiene efecto mientras dura el aturdimiento y el control
## vuelve justo al acabar.
func _check_mashing() -> void:
	for row: Dictionary in _mash_rows:
		var label: String = "machacando (ataque %d al %d %%)" % [row["attack"], row["percent"]]
		var control_tick: int = row["control_tick"]
		var hitstun: int = row["hitstun_ticks"]
		var ko: bool = row["ko"]
		if ko:
			_problems.append("%s: la victima salio del nivel" % label)
		elif control_tick < 0 or absi(control_tick - hitstun) > MAX_STUN_TICK_ERROR:
			_problems.append(
				"%s: el control vuelve a los %d ticks (el aturdimiento son %d)"
				% [label, control_tick, hitstun]
			)


## Un flinch a una victima que se mueve no le cambia la velocidad: sigue con la que traia (un tick
## despues, casi toda), no se para en seco ni sale despedida.
func _check_moving() -> void:
	for row: Dictionary in _moving_rows:
		var label: String = "en movimiento (ataque %d al %d %%)" % [row["attack"], row["percent"]]
		var before: float = row["speed_x_before"]
		var after: float = row["speed_x_after"]
		var flinch: bool = row["flinch"]
		var stun: int = row["stun_ticks"]
		var hitstun: int = row["hitstun_ticks"]
		if not flinch:
			_problems.append("%s: no fue un flinch" % label)
		if absf(before) < MOVING_SPEED * 0.3:
			_problems.append(
				"%s: la victima iba a %.0f px/s al recibir el golpe: la prueba no prueba nada"
				% [label, before]
			)
		elif after / before < MIN_KEPT_SPEED_RATIO:
			_problems.append(
				"%s: iba a %.0f px/s y el flinch la deja a %.0f (debe conservar al menos el %.0f %%)"
				% [label, before, after, MIN_KEPT_SPEED_RATIO * 100.0]
			)
		if absi(stun - hitstun) > MAX_STUN_TICK_ERROR:
			_problems.append("%s: aturdida %d ticks (el golpe decia %d)" % [label, stun, hitstun])


## La tabla en texto, una fila por caso (para el informe y docs/TUNING.md).
func _format_table(rows: Array[Dictionary]) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for row: Dictionary in rows:
		lines.append(
			"%d%%: KB %.1f, %.0f px/s, %.0f px, sube %.0f px, %s, aturdida %d ticks"
			% [
				row["percent"],
				row["kb"],
				row["speed"],
				row["distance"],
				row["peak_height"],
				row["outcome"],
				row["hitstun_ticks"],
			]
		)
	return " | ".join(lines)

# --- Senales, condiciones y cierre ---


func _on_hit_applied(hit: Protocol.HitEvent) -> void:
	if hit.victim_id == _victim_id:
		_applied = hit


func _on_victim_jumped(_air: bool) -> void:
	_jumps += 1


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort("tiempo agotado esperando %s" % what)
		await stepped
		waited += 1


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	metrics["strong"] = _strong_rows
	metrics["jab"] = _jab_rows
	metrics["mashing"] = _mash_rows
	metrics["moving"] = _moving_rows
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
