extends Scenario
## Apuntar con el raton y golpear hacia donde se apunta, por el camino completo: eventos sinteticos
## de raton -> Input -> InputRouter -> PlayerInput -> Stickman. Una partida de Main con tres
## jugadores de este PC (KB1, KB2 y un mando) en el nivel de prueba; el de KB1 es el que ataca.
##   buttons     clic izquierdo = atacar, clic derecho = bloquear, F = lanzar, Q = habilidad; cada
##               clic es "recien pulsado" 1 tick exacto, tambien el que baja y sube entre dos ticks
##   directions  un titere (solo pose y hurtbox) a 60 px del atacante en 8 direcciones (0, 45...
##               315 grados; 90 = arriba). Apuntando a el y haciendo clic: 1 propuesta exacta;
##               apuntando al lado contrario: 0. El hitbox va hacia donde se apunta y el puno
##               recorre esa misma linea. Con un clic normal (unos 8 ticks) y con el mas corto
##               posible (baja y sube en el mismo tick).
##   camera      con la camara de grupo encendida (zoom distinto de 1 y centro lejos del origen),
##               el apuntado sigue yendo hacia el punto del MUNDO que hay bajo el cursor, y un clic
##               sobre el titere sigue siendo 1 propuesta
##   menu        con el menu de la partida abierto, un clic no ataca; al cerrarlo con el boton aun
##               pulsado, tampoco; el clic siguiente si
## Y en todo momento: los jugadores de KB2 y del mando no atacan nunca ni cambian su apuntado por
## mucho que se mueva y se pulse el raton.
##
## Como se coloca el titere: su cadera a 60 px de la cadera del atacante en la direccion que toca
## (igual que en `punch`, donde eran 60 px en horizontal), recolocado justo antes de cada clic. El
## atacante esta de pie en la plataforma, simulado de verdad; el titere no tiene cuerpos, asi que
## puede estar encima, en diagonal o debajo (dentro del suelo) sin que nada lo empuje. El cursor se
## pone sobre el pecho del titere, que queda a 60 px del punto desde el que apunta el atacante (el
## centro de su torso), en esa misma direccion.
## Las semillas cambian la duracion del clic normal (7 a 9 ticks), lo que se espera entre clics y
## el vaiven del titere.

signal stepped

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const ATTACKER: int = 0
const KB2_PLAYER: int = 1
const PAD_PLAYER: int = 2
const PAD_DEVICE: int = 0
const DUMMY_ID: int = 3
const DUMMY_LIFE: int = 7
const DUMMY_COLOR: Color = Color(0.3, 0.6, 1.0)
const DUMMY_PARK: Vector2 = Vector2(0.0, -3000.0)
const DIRECTIONS: int = 8
const TARGET_DISTANCE: float = 60.0
## Donde se pone el titere para el clic "al lado contrario". A 60 px, con todo el cuerpo recibiendo golpes
## (P4), sus piernas atraviesan al atacante cuando esta encima de el y el golpe hacia abajo las toca de
## verdad: el caso solo prueba que el golpe no va hacia atras si el titere esta entero fuera.
const OPPOSITE_DISTANCE: float = 160.0
const WAIT_TICKS: int = 1200
## Lo que tarda en asentarse un stickman recien aparecido (medido en `punch`).
const SETTLE_TICKS: int = 600
## Ticks entre un clic y el siguiente: mas que el cooldown del jab (36) y que su duracion (32).
const SLOT_TICKS: int = 66
const MAX_EXTRA_SLOT: int = 6
## El titere se recoloca y el raton se mueve estos ticks antes del clic.
const ALIGN_LEAD: int = 4
const CLICK_TICKS: int = 8
const DUMMY_SWAY: float = 1.0
const SIDE_DEADZONE: float = 0.05
## Limites.
const MAX_AIM_ERROR_DEG: float = 3.0
const MAX_FIST_ERROR_DEG: float = 25.0
## Lo mismo que MIN_FIST_REACH en `punch`: lo que se adelanta el puno con el hitbox activo.
const MIN_FIST_REACH: float = 27.0
## Con el hitbox activo el puno ya esta casi tan lejos como llegara.
const MIN_REACH_RATIO: float = 0.85
const MAX_HEIGHT_ERROR: float = 5.0
const MAX_CHEST_TILT: float = 0.15
const PEAK_SEPARATION: float = 6.0
const MIN_ZOOM_CHANGE: float = 0.05
const MIN_CAMERA_OFFSET: float = 100.0
const CAMERA_SETTLE_TICKS: int = 240
const CORNER: Vector2 = Vector2(60.0, 60.0)

var _main: Main = null
var _spawner: SpawnManager = null
var _router: InputRouter = null
var _camera: CameraRig = null
var _menu: MatchMenu = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _attacker: Stickman = null
var _dummy: StickmanPuppet = null
var _dummy_home: Vector2 = DUMMY_PARK
var _sway_phase: float = 0.0
var _tick: int = 0
var _proposals: Array[HitProposal] = []
var _peak_separation: float = 0.0
var _invalid: bool = false
var _ungrounded_ticks: int = 0
var _watch_ground: bool = false
## Ataques empezados por los jugadores que no usan el raton, y veces que cambio su apuntado.
var _other_attacks: int = 0
var _other_aim_changes: int = 0
var _other_button_ticks: int = 0
var _other_aims: Dictionary[int, Vector2] = { }
var _others_armed: bool = false
## El cursor sigue, tick a tick, al punto que esta hacia `_aim_direction` desde el atacante.
var _aim_tracking: bool = false
var _aim_direction: Vector2 = Vector2.RIGHT
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6200


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_router = _main.get_router()
	_camera = _main.get_node("CameraRig") as CameraRig
	_rng.seed = seed_value
	_sway_phase = _rng.randf_range(0.0, TAU)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	_watch()
	stepped.emit()


func _run() -> void:
	await _start_match()
	await _prime_other_aims()
	await _wait(SETTLE_TICKS)
	_arm_others()
	await _check_buttons()
	await _check_directions(CLICK_TICKS + _rng.randi_range(-1, 1), true, "click")
	await _check_directions(0, false, "tap")
	_check_standing()
	await _check_camera()
	# Con el menu abierto la entrada de todos queda vacia (tambien el apuntado): eso no es del raton.
	_others_armed = false
	await _check_menu()
	_close()

# --- Arranque ---


## Sesion local con tres jugadores (KB1, KB2 y un mando) y la partida empezada en el nivel de prueba.
func _start_match() -> void:
	_main.start_local_game()
	var join: DeviceJoin = _main.get_device_join()
	_expect(join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo unirse")
	_expect(join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo unirse")
	_expect(join.join_device(InputRouter.DeviceKind.PAD, PAD_DEVICE), "el mando no pudo unirse")
	await _wait(2)
	for player_id: int in [ATTACKER, KB2_PLAYER, PAD_PLAYER]:
		PlayerRegistry.request_set_ready(player_id, true)
	# Sin habilidades (opcion del lobby): aqui la tecla de habilidad se pulsa solo para ver que llega
	# a la entrada de su jugador, y un blink de verdad moveria al atacante de su sitio.
	_main.get_lobby_options().request_set_abilities_enabled(false)
	_expect(
		_main.get_round_flow().host_start_match(LevelLoader.LEVEL_TEST),
		"no se pudo empezar la partida",
	)
	await _wait_until(_is_playing, WAIT_TICKS, "que empiece la ronda")
	_menu = _main.get_match_menu()
	_attacker = _spawner.get_stickman(ATTACKER)
	if _attacker == null:
		_problems.append("el jugador de KB1 no aparecio")
		_close()
		return
	_attacker.hit_proposed.connect(_on_proposal)
	_dummy = StickmanPuppet.create(CONFIG, DUMMY_ID, DUMMY_PARK, DUMMY_COLOR)
	_dummy.name = "Dummy"
	_dummy.life_id = DUMMY_LIFE
	get_world_slot("Players").add_child(_dummy)
	metrics["bindings"] = _router.describe()
	metrics["registry"] = PlayerRegistry.describe()


func _is_playing() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING


## KB2 y el mando apuntan cada uno a un sitio antes de empezar (KB2 con un toque de flecha, el mando
## con el stick derecho): asi "su apuntado no cambia" se comprueba contra algo que no es cero.
func _prime_other_aims() -> void:
	DebugInput.simulate_key(KEY_LEFT, true)
	DebugInput.simulate_joy_axis(PAD_DEVICE, JOY_AXIS_RIGHT_Y, -1.0)
	await _wait(3)
	DebugInput.simulate_key(KEY_LEFT, false)
	DebugInput.simulate_joy_axis(PAD_DEVICE, JOY_AXIS_RIGHT_Y, 0.0)

# --- Botones ---


## Los botones del raton y las teclas nuevas, leidos en la entrada del jugador de KB1.
func _check_buttons() -> void:
	var input: PlayerInput = _router.get_input(0)
	var report: Dictionary = { }
	for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var name: StringName = &"attack" if button == MOUSE_BUTTON_LEFT else &"block"
		var other: StringName = &"block" if button == MOUSE_BUTTON_LEFT else &"attack"
		# Mantenido 6 ticks.
		DebugInput.simulate_mouse_button(get_viewport(), CORNER, button, true)
		var held: Vector3i = await _count_button(input, name, other, 6)
		DebugInput.simulate_mouse_button(get_viewport(), CORNER, button, false)
		var after: Vector3i = await _count_button(input, name, other, 4)
		report["%s_hold" % name] = [held.x, held.y, after.y]
		_expect(
			held.x == 1 and held.y == 6 and held.z == 0 and after.x == 0 and after.y == 0,
			"%s mantenido 6 ticks: recien pulsado %d, pulsado %d, el otro %d; despues %d"
			% [name, held.x, held.y, held.z, after.y],
		)
		await _wait(40)
		# Clic que baja y sube entre dos ticks.
		DebugInput.simulate_mouse_click(get_viewport(), CORNER, button)
		var quick: Vector3i = await _count_button(input, name, other, 6)
		report["%s_tap" % name] = [quick.x, quick.y]
		_expect(
			quick.x == 1 and quick.y == 1 and quick.z == 0,
			"%s de un toque: recien pulsado %d ticks, pulsado %d, el otro %d"
			% [name, quick.x, quick.y, quick.z],
		)
		await _wait(40)
	for key: Key in [KEY_F, KEY_Q]:
		var name: StringName = &"throw" if key == KEY_F else &"ability"
		DebugInput.simulate_key(key, true)
		var held: Vector3i = await _count_button(input, name, &"attack", 5)
		DebugInput.simulate_key(key, false)
		await _wait(3)
		report["%s_key" % name] = [held.x, held.y]
		_expect(
			held.x == 1 and held.y == 5 and held.z == 0 and not input.is_held(name),
			"%s con su tecla: recien pulsado %d, pulsado %d, atacar %d"
			% [name, held.x, held.y, held.z],
		)
	_expect(_router.has_mouse(), "tras los clics el router no sabe donde esta el raton")
	metrics["buttons"] = report
	# Los clics de atacar de esta fase fueron jabs al aire: que no hayan tocado a nadie.
	_expect(_proposals.is_empty(), "un clic al aire propuso %d golpes" % _proposals.size())
	metrics["attacks_in_buttons"] = _attacker.get_attack_seq()
	_expect(
		_attacker.get_attack_seq() == 2,
		"dos clics izquierdos = %d ataques (se esperaban 2)" % _attacker.get_attack_seq(),
	)
	await _wait(60)


## Durante `ticks` ticks: en cuantos `name` fue "recien pulsado" (x), en cuantos estuvo pulsado (y)
## y en cuantos lo estuvo `other` (z). El escenario corre antes que InputRouter en cada tick: lo que
## ve aqui es la entrada del tick anterior, por eso se espera uno antes de contar.
func _count_button(input: PlayerInput, name: StringName, other: StringName, ticks: int) -> Vector3i:
	var counts: Vector3i = Vector3i.ZERO
	for tick: int in ticks:
		await stepped
		counts.x += int(input.just_pressed(name))
		counts.y += int(input.is_held(name))
		counts.z += int(input.is_held(other))
	return counts

# --- Las 8 direcciones ---


## Un clic hacia el titere en cada una de las 8 direcciones (y, con `with_opposite`, otro hacia el
## lado contrario). `hold_ticks`: lo que dura el clic; 0 = baja y sube en el mismo tick.
func _check_directions(hold_ticks: int, with_opposite: bool, label: String) -> void:
	_watch_ground = true
	var rows: Array[Dictionary] = []
	for step_index: int in DIRECTIONS:
		# Angulo matematico: 90 = hacia arriba (Y de pantalla negativa).
		var angle: float = deg_to_rad(step_index * 360.0 / DIRECTIONS)
		var direction: Vector2 = Vector2(cos(angle), -sin(angle))
		var facing_before: int = _attacker.facing
		var row: Dictionary = await _click_at_dummy(direction, direction, hold_ticks)
		row["degrees"] = roundi(rad_to_deg(angle))
		rows.append(row)
		var where: String = "%s a %d grados" % [label, row["degrees"]]
		_expect_hit(row, direction, facing_before, where)
		_expect_fist(row, direction, hold_ticks > 0, where)
		if with_opposite:
			var away: Dictionary = await _click_at_dummy(
				direction,
				-direction,
				hold_ticks,
				OPPOSITE_DISTANCE,
			)
			row["opposite_proposals"] = away["proposals"]
			_expect(
				_i(away, "proposals") == 0 and _i(away, "attacks") == 1,
				"%s, apuntando al lado contrario: %d propuestas y %d ataques (se esperaban 0 y 1)"
				% [where, away["proposals"], away["attacks"]],
			)
	_watch_ground = false
	_dummy_home = DUMMY_PARK
	metrics[label] = rows
	metrics["%s_hold_ticks" % label] = hold_ticks


## Coloca el titere a 60 px del atacante hacia `toward`, apunta el raton a 60 px hacia `aim` y hace
## clic. Devuelve lo medido en ese ataque.
func _click_at_dummy(
	toward: Vector2,
	aim: Vector2,
	hold_ticks: int,
	distance: float = TARGET_DISTANCE,
) -> Dictionary:
	var seq_before: int = _attacker.get_attack_seq()
	_proposals.clear()
	_place_dummy(toward, distance)
	# El cursor sigue al punto del mundo en cada tick (ver _watch): si la camara se mueve, tambien.
	_aim_direction = aim
	_aim_tracking = true
	_aim_mouse(aim)
	await _wait(ALIGN_LEAD)
	_place_dummy(toward, distance)
	var dummy_offset: Vector2 = _dummy.get_center() - _attacker.get_center()
	if hold_ticks <= 0:
		DebugInput.simulate_mouse_click(get_viewport(), _aim_mouse(aim), MOUSE_BUTTON_LEFT)
	else:
		DebugInput.simulate_mouse_button(get_viewport(), _aim_mouse(aim), MOUSE_BUTTON_LEFT, true)
		await _wait(hold_ticks)
		DebugInput.simulate_mouse_button(get_viewport(), _aim_mouse(aim), MOUSE_BUTTON_LEFT, false)
	# El ataque sale al soltar: se sigue al puno hasta que acaba la pose de golpe.
	var fist: Array[Vector2] = []
	var stages: Array[int] = []
	var active: Array[bool] = []
	var hitbox_error: float = 0.0
	var active_ticks: int = 0
	var slot: int = SLOT_TICKS + _rng.randi_range(0, MAX_EXTRA_SLOT)
	for tick: int in slot:
		await stepped
		if _attacker.get_attack_seq() == seq_before or not _attacker.is_attacking():
			continue
		fist.append(_attacker.get_fist_position() - _attacker.get_aim_origin())
		stages.append(_attacker.get_attack_controller().get_pose_stage())
		var monitoring: bool = _attacker.get_hitbox().monitoring
		active.append(monitoring)
		if monitoring:
			active_ticks += 1
			var error: float = rad_to_deg(absf(_attacker.get_hitbox().direction.angle_to(aim)))
			hitbox_error = maxf(hitbox_error, error)
	var row: Dictionary = {
		"attacks": _attacker.get_attack_seq() - seq_before,
		"proposals": _proposals.size(),
		"active_ticks": active_ticks,
		"hitbox_error_deg": snappedf(hitbox_error, 0.01),
		"target_distance_px": snappedf(dummy_offset.length(), 0.1),
		"facing": _attacker.facing,
	}
	if not _proposals.is_empty():
		row["victim"] = _proposals[0].victim_id
		row["victim_life"] = _proposals[0].victim_life
		row["proposal_facing"] = _proposals[0].facing
		row["attack_id"] = _proposals[0].attack_id
	_aim_tracking = false
	_measure_fist(row, fist, stages, active, aim)
	return row


## Del recorrido del puno (relativo al punto desde el que se apunta): hacia donde fue.
##   thrust   desde el tick en que el brazo empieza a estirarse hasta donde mas lejos llega
##   whole    desde el tick en que empieza el ataque hasta donde mas lejos llega
func _measure_fist(
	row: Dictionary,
	fist: Array[Vector2],
	stages: Array[int],
	active: Array[bool],
	aim: Vector2,
) -> void:
	if fist.is_empty():
		return
	var peak: int = 0
	var reach_active: float = -INF
	for index: int in fist.size():
		if stages[index] == AttackController.PoseStage.NONE:
			break
		if fist[index].dot(aim) > fist[peak].dot(aim):
			peak = index
		if active[index]:
			reach_active = maxf(reach_active, fist[index].dot(aim))
	var thrust_start: int = maxi(stages.find(AttackController.PoseStage.STRIKE), 0)
	var thrust: Vector2 = fist[peak] - fist[thrust_start]
	var whole: Vector2 = fist[peak] - fist[0]
	row["thrust_start_tick"] = thrust_start
	row["peak_tick"] = peak
	row["thrust_error_deg"] = snappedf(rad_to_deg(absf(thrust.angle_to(aim))), 0.1)
	row["thrust_px"] = snappedf(thrust.length(), 0.1)
	row["whole_error_deg"] = snappedf(rad_to_deg(absf(whole.angle_to(aim))), 0.1)
	row["whole_px"] = snappedf(whole.length(), 0.1)
	row["peak_reach_px"] = snappedf(fist[peak].dot(aim), 0.1)
	row["active_reach_px"] = snappedf(reach_active, 0.1)


## Un clic hacia el titere: un ataque, una propuesta contra el, y el hitbox hacia donde se apunta.
func _expect_hit(row: Dictionary, direction: Vector2, facing_before: int, where: String) -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	_expect(
		absf(_f(row, "target_distance_px") - TARGET_DISTANCE) <= DUMMY_SWAY + 0.5,
		"%s: el titere estaba a %s px (debia ser a %.0f)"
		% [where, row["target_distance_px"], TARGET_DISTANCE],
	)
	_expect(
		_i(row, "attacks") == 1 and _i(row, "active_ticks") == jab.active_ticks,
		"%s: %d ataques y %d ticks de hitbox (se esperaban 1 y %d)"
		% [where, row["attacks"], row["active_ticks"], jab.active_ticks],
	)
	if _i(row, "proposals") != 1:
		_problems.append("%s: %d propuestas (se esperaba 1)" % [where, row["proposals"]])
		return
	_expect(
		_i(row, "victim") == DUMMY_ID and _i(row, "victim_life") == DUMMY_LIFE
		and _i(row, "attack_id") == ContentDB.ATTACK_JAB,
		"%s: la propuesta no es un jab contra el titere" % where,
	)
	_expect(
		_f(row, "hitbox_error_deg") <= MAX_AIM_ERROR_DEG,
		"%s: el hitbox va a %s grados de donde se apunto (max %.0f)"
		% [where, row["hitbox_error_deg"], MAX_AIM_ERROR_DEG],
	)
	# Mira al lado horizontal del apuntado; recto hacia arriba o hacia abajo, a donde miraba.
	var side: int = facing_before
	if absf(direction.x) > SIDE_DEADZONE:
		side = 1 if direction.x > 0.0 else -1
	_expect(
		_i(row, "facing") == side and _i(row, "proposal_facing") == side,
		"%s: mira a %d y la propuesta dice %d (se esperaba %d)"
		% [where, row["facing"], row["proposal_facing"], side],
	)


## El puno va hacia donde se apunta. Con un clic normal el brazo sale ya recogido: se exige en las 8
## direcciones. Con el toque mas corto no siempre le da tiempo a recogerse antes de que se encienda
## el hitbox (`strict` = false): se anota lo medido y solo se exige donde se recogio a tiempo.
func _expect_fist(row: Dictionary, direction: Vector2, strict: bool, where: String) -> void:
	if not row.has("thrust_error_deg"):
		_problems.append("%s: no se pudo seguir al puno" % where)
		return
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var chambered: bool = _i(row, "thrust_start_tick") < jab.startup_ticks
	row["chambered_in_time"] = chambered
	if strict or chambered:
		_expect(
			_f(row, "thrust_error_deg") <= MAX_FIST_ERROR_DEG,
			"%s: el puno se desvia %s grados de donde se apunta (max %.0f)"
			% [where, row["thrust_error_deg"], MAX_FIST_ERROR_DEG],
		)
	_expect(
		_f(row, "active_reach_px") >= MIN_REACH_RATIO * _f(row, "peak_reach_px"),
		"%s: con el hitbox activo el puno llega a %s px de %s"
		% [where, row["active_reach_px"], row["peak_reach_px"]],
	)
	if absf(direction.y) < SIDE_DEADZONE:
		_expect(
			_f(row, "active_reach_px") >= MIN_FIST_REACH,
			"%s: el puno solo se adelanta %s px con el hitbox activo (min %.0f)"
			% [where, row["active_reach_px"], MIN_FIST_REACH],
		)


## El atacante sigue de pie despues de 32 punetazos en todas direcciones.
func _check_standing() -> void:
	var height_error: float = absf(_attacker.get_ground_distance() - CONFIG.stand_height)
	var chest: Segment = _attacker.segments[Segment.Id.CHEST]
	var tilt: float = absf(angle_difference(0.0, chest.global_rotation))
	metrics["final_height_error_px"] = snappedf(height_error, 0.01)
	metrics["final_chest_tilt_rad"] = snappedf(tilt, 0.001)
	metrics["ungrounded_ticks"] = _ungrounded_ticks
	_expect(_attacker.is_grounded(), "el atacante no acaba en el suelo")
	_expect(
		height_error <= MAX_HEIGHT_ERROR,
		"cadera a %.1f px de su altura (max %.0f)" % [height_error, MAX_HEIGHT_ERROR],
	)
	_expect(tilt <= MAX_CHEST_TILT, "pecho inclinado %.2f rad (max %.2f)" % [tilt, MAX_CHEST_TILT])
	_expect(_ungrounded_ticks == 0, "%d ticks sin suelo mientras golpeaba" % _ungrounded_ticks)

# --- Camara ---


## Con la camara de grupo (zoom y centro distintos de los de la camara fija), el cursor sigue
## apuntando al punto del mundo que tiene debajo.
func _check_camera() -> void:
	# El titere, lejos a un lado: asi el grupo no queda centrado en el origen.
	_dummy_home = _attacker.get_center() + Vector2(-700.0, -260.0)
	metrics["fixed_camera_zoom"] = snappedf(_camera.zoom.x, 0.001)
	_camera.group_enabled = true
	await _wait(CAMERA_SETTLE_TICKS)
	var zoom: float = _camera.zoom.x
	metrics["camera_zoom"] = snappedf(zoom, 0.001)
	metrics["camera_center"] = [
		snappedf(_camera.position.x, 0.1),
		snappedf(_camera.position.y, 0.1),
	]
	_expect(
		absf(zoom - 1.0) >= MIN_ZOOM_CHANGE,
		"la camara de grupo tiene zoom %.3f: la prueba no prueba nada" % zoom,
	)
	_expect(
		_camera.position.length() >= MIN_CAMERA_OFFSET,
		"la camara de grupo esta a %.0f px del origen: la prueba no prueba nada"
		% _camera.position.length(),
	)
	var input: PlayerInput = _router.get_input(0)
	var errors: Array[float] = []
	var worst: float = 0.0
	for step_index: int in DIRECTIONS:
		var angle: float = deg_to_rad(step_index * 360.0 / DIRECTIONS)
		var direction: Vector2 = Vector2(cos(angle), -sin(angle))
		var world_point: Vector2 = _attacker.get_aim_origin() + direction * 150.0
		DebugInput.simulate_mouse_move(
			get_viewport(),
			DebugInput.world_to_screen(get_viewport(), world_point),
		)
		# InputRouter lee en este mismo tick, despues del escenario; se mira en el siguiente.
		await stepped
		var error: float = rad_to_deg(absf(input.aim.angle_to(direction)))
		errors.append(snappedf(error, 0.01))
		worst = maxf(worst, error)
	metrics["camera_aim_errors_deg"] = errors
	_expect(
		worst <= MAX_AIM_ERROR_DEG,
		"con la camara de grupo el apuntado se desvia %.2f grados (max %.0f)"
		% [worst, MAX_AIM_ERROR_DEG],
	)
	# Y lo mismo golpeando: el titere a 60 px, dos direcciones.
	var rows: Array[Dictionary] = []
	for degrees: int in [0, 135]:
		var direction: Vector2 = Vector2(cos(deg_to_rad(degrees)), -sin(deg_to_rad(degrees)))
		var facing_before: int = _attacker.facing
		var row: Dictionary = await _click_at_dummy(direction, direction, CLICK_TICKS)
		row["degrees"] = degrees
		rows.append(row)
		_expect_hit(row, direction, facing_before, "con la camara de grupo, a %d grados" % degrees)
	metrics["camera_hits"] = rows
	_dummy_home = DUMMY_PARK
	_camera.group_enabled = false
	await _wait(30)

# --- Menu de la partida ---


## Un clic con el menu abierto no es del juego, ni al cerrarlo con el boton todavia pulsado.
func _check_menu() -> void:
	var input: PlayerInput = _router.get_input(0)
	var seq_before: int = _attacker.get_attack_seq()
	DebugInput.simulate_key_tap(KEY_ESCAPE)
	await _wait(3)
	_expect(_menu.is_open() and _router.suspended, "Esc no abrio el menu de la partida")
	var leaked: int = 0
	DebugInput.simulate_mouse_click(get_viewport(), CORNER, MOUSE_BUTTON_LEFT)
	leaked += await _count_leak(input, 10)
	DebugInput.simulate_mouse_button(get_viewport(), CORNER, MOUSE_BUTTON_LEFT, true)
	DebugInput.simulate_mouse_button(get_viewport(), CORNER, MOUSE_BUTTON_RIGHT, true)
	leaked += await _count_leak(input, 10)
	_expect(_menu.is_open(), "un clic fuera de los botones cerro el menu")
	DebugInput.simulate_key_tap(KEY_ESCAPE)
	await _wait(3)
	_expect(not _menu.is_open() and not _router.suspended, "Esc no cerro el menu de la partida")
	# Cerrado, con los dos botones del raton todavia pulsados.
	leaked += await _count_leak(input, 40)
	DebugInput.simulate_mouse_button(get_viewport(), CORNER, MOUSE_BUTTON_LEFT, false)
	DebugInput.simulate_mouse_button(get_viewport(), CORNER, MOUSE_BUTTON_RIGHT, false)
	leaked += await _count_leak(input, 40)
	metrics["menu_leak_ticks"] = leaked
	metrics["menu_attacks"] = _attacker.get_attack_seq() - seq_before
	_expect(leaked == 0, "un clic del menu conto %d ticks en el juego" % leaked)
	_expect(
		_attacker.get_attack_seq() == seq_before,
		"un clic del menu disparo %d ataques" % (_attacker.get_attack_seq() - seq_before),
	)
	# El clic siguiente ya es del juego.
	DebugInput.simulate_mouse_click(get_viewport(), CORNER, MOUSE_BUTTON_LEFT)
	await _wait(20)
	metrics["attacks_after_menu"] = _attacker.get_attack_seq() - seq_before
	_expect(
		_attacker.get_attack_seq() == seq_before + 1,
		"tras cerrar el menu, un clic dio %d ataques (se esperaba 1)"
		% (_attacker.get_attack_seq() - seq_before),
	)
	await _wait(60)


## Ticks, de los `ticks` siguientes, en los que el jugador de KB1 tuvo algun boton pulsado.
func _count_leak(input: PlayerInput, ticks: int) -> int:
	var leaked: int = 0
	for tick: int in ticks:
		await stepped
		if input.to_bits() != 0 or input.just_released(&"attack"):
			leaked += 1
	return leaked

# --- Cada tick ---


func _watch() -> void:
	if _attacker == null or not is_instance_valid(_attacker):
		return
	if _dummy != null:
		# Como hara PuppetDriver: la pose del titere cambia un poco en cada tick.
		var sway: Vector2 = Vector2(DUMMY_SWAY * sin(_sway_phase + _tick * 0.2), 0.0)
		_dummy.set_pose(StickmanPuppet.make_standing_pose(CONFIG, _dummy_home + sway))
	if _aim_tracking:
		_aim_mouse(_aim_direction)
	_invalid = _invalid or _attacker.has_invalid_state()
	_peak_separation = maxf(_peak_separation, _attacker.get_max_joint_separation())
	if _watch_ground and not _attacker.is_grounded():
		_ungrounded_ticks += 1
	if not _others_armed:
		return
	for player_id: int in [KB2_PLAYER, PAD_PLAYER]:
		var stickman: Stickman = _spawner.get_stickman(player_id)
		var input: PlayerInput = _router.get_player_input(player_id)
		if stickman == null or input == null:
			continue
		_other_attacks += int(stickman.is_attacking() or stickman.is_charging())
		_other_button_ticks += int(input.to_bits() != 0)
		if input.aim != _other_aims[player_id]:
			_other_aim_changes += 1


## Desde aqui se vigila a los jugadores que no usan el raton: su apuntado es el que tengan ahora.
func _arm_others() -> void:
	for player_id: int in [KB2_PLAYER, PAD_PLAYER]:
		var input: PlayerInput = _router.get_player_input(player_id)
		_other_aims[player_id] = input.aim if input != null else Vector2.ZERO
		_expect(
			_other_aims[player_id] != Vector2.ZERO,
			"el jugador %d no apunta a nada" % player_id,
		)
	metrics["other_aims"] = "%s %s" % [_other_aims[KB2_PLAYER], _other_aims[PAD_PLAYER]]
	_others_armed = true


func _on_proposal(proposal: HitProposal) -> void:
	_proposals.append(proposal)


## Deja al titere de pie con la cadera a TARGET_DISTANCE de la del atacante, hacia `direction`.
func _place_dummy(direction: Vector2, distance: float = TARGET_DISTANCE) -> void:
	_dummy_home = _attacker.get_center() + direction * distance
	_dummy.set_pose(StickmanPuppet.make_standing_pose(CONFIG, _dummy_home))


## Lleva el cursor al punto que esta a TARGET_DISTANCE del centro del torso del atacante, hacia
## `direction`. Devuelve donde quedo, en pantalla.
func _aim_mouse(direction: Vector2) -> Vector2:
	var world_point: Vector2 = _attacker.get_aim_origin() + direction * TARGET_DISTANCE
	var screen_point: Vector2 = DebugInput.world_to_screen(get_viewport(), world_point)
	DebugInput.simulate_mouse_move(get_viewport(), screen_point)
	return screen_point

# --- Utilidades ---


## Un numero de una fila de medidas (los diccionarios de medidas no tienen tipo).
func _f(row: Dictionary, key: String) -> float:
	var value: float = row[key]
	return value


func _i(row: Dictionary, key: String) -> int:
	var value: int = row[key]
	return value


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	for tick: int in timeout_ticks:
		if condition.call():
			return
		await stepped
	_problems.append("no llego %s en %d ticks" % [what, timeout_ticks])


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _close() -> void:
	if is_done():
		return
	DebugInput.release_mouse(get_viewport(), CORNER)
	DebugInput.release_joy(PAD_DEVICE)
	for key: Key in [KEY_F, KEY_Q, KEY_ESCAPE, KEY_LEFT]:
		DebugInput.simulate_key(key, false)
	metrics["other_attack_ticks"] = _other_attacks
	metrics["other_button_ticks"] = _other_button_ticks
	metrics["other_aim_changes"] = _other_aim_changes
	metrics["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	metrics["invalid_state"] = _invalid
	metrics["attacker_attacks"] = _attacker.get_attack_seq() if is_instance_valid(_attacker) else -1
	metrics["lives"] = _spawner.describe()
	_expect(
		_other_attacks == 0 and _other_button_ticks == 0,
		"los jugadores de KB2 y del mando atacaron %d ticks y tuvieron botones %d ticks"
		% [_other_attacks, _other_button_ticks],
	)
	_expect(
		_other_aim_changes == 0,
		"el apuntado de KB2 o del mando cambio %d veces con el raton" % _other_aim_changes,
	)
	_expect(not _invalid, "estado no finito")
	_expect(
		_peak_separation <= PEAK_SEPARATION,
		"pico de separacion de articulaciones %.2f px (max %.0f)"
		% [_peak_separation, PEAK_SEPARATION],
	)
	_expect(
		_spawner.describe() == "P0_L0 P1_L0 P2_L0",
		"alguien reaparecio durante la prueba: %s" % _spawner.describe(),
	)
	finish(_problems.is_empty(), "; ".join(_problems))
