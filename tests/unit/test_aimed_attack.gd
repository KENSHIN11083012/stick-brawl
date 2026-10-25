extends GutTest
## Ataques apuntados: el hitbox orientado hacia donde se apunta, las poses del punetazo apuntado, las
## etapas del ataque (recoger y estirar) y lo que hace el stickman con PlayerInput.aim.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const ATTACKER: int = 0
const ORIGIN: Vector2 = Vector2(100.0, -80.0)
const SQRT_HALF: float = 0.70710678

var _stickman: Stickman
var _hitbox: Hitbox
var _input: PlayerInput
var _controller: AttackController
var _jab: AttackData
var _strong: AttackData


func before_each() -> void:
	_jab = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	_strong = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	_stickman = Stickman.create(CONFIG, ATTACKER, Vector2(100.0, -56.0), Color.WHITE)
	_input = PlayerInput.new()
	_stickman.input = _input
	add_child_autofree(_stickman)
	_hitbox = _stickman.get_hitbox()
	_controller = AttackController.new()
	_controller.setup(_jab, _strong)

# --- Hitbox ---


func test_hitbox_without_aim_is_the_horizontal_one() -> void:
	_hitbox.arm(_jab, 1)
	_hitbox.place(ORIGIN, -1)
	assert_eq(_hitbox.direction, Vector2.LEFT)
	assert_eq(_hitbox.rotation, 0.0)
	assert_almost_eq(_hitbox.global_position.x, ORIGIN.x - _jab.reach * 0.5, 0.001)
	assert_almost_eq(_hitbox.global_position.y, ORIGIN.y, 0.001)


func test_hitbox_points_where_it_is_aimed() -> void:
	_hitbox.arm(_jab, 1)
	for step: int in 8:
		var angle: float = step * PI / 4.0
		var aim: Vector2 = Vector2.from_angle(angle)
		_hitbox.place(ORIGIN, 1, aim * 3.0)
		assert_almost_eq(_hitbox.direction.x, aim.x, 0.0001, "la direccion se normaliza")
		assert_almost_eq(_hitbox.direction.y, aim.y, 0.0001)
		var center: Vector2 = ORIGIN + aim * _jab.reach * 0.5
		assert_almost_eq(_hitbox.global_position.x, center.x, 0.001)
		assert_almost_eq(_hitbox.global_position.y, center.y, 0.001)
		# El eje largo de la capsula (el eje X del nodo) va hacia donde se apunta.
		var axis: Vector2 = _hitbox.global_transform.x
		assert_almost_eq(axis.dot(aim), 1.0, 0.0001, "a %d grados" % (step * 45))


func test_aimed_contact_point_stays_on_the_aimed_capsule() -> void:
	_hitbox.arm(_jab, 1)
	var aim: Vector2 = Vector2(SQRT_HALF, -SQRT_HALF)
	_hitbox.place(ORIGIN, 1, aim)
	var radius: float = _hitbox.get_radius()
	# Un rival al final del alcance, sobre el eje.
	var tip: Vector2 = _hitbox.get_contact_point(ORIGIN + aim * 200.0)
	assert_almost_eq(tip.distance_to(ORIGIN + aim * _jab.reach), 0.0, 0.01)
	# Uno detras del atacante: el punto se queda en la tapa de la capsula, no detras del origen.
	var back: Vector2 = _hitbox.get_contact_point(ORIGIN - aim * 50.0)
	assert_almost_eq(back.distance_to(ORIGIN), 0.0, 0.01)
	# Uno a un lado: como mucho a un radio del eje.
	var side: Vector2 = Vector2(-aim.y, aim.x)
	var flank: Vector2 = _hitbox.get_contact_point(ORIGIN + aim * 30.0 + side * 100.0)
	assert_almost_eq((flank - ORIGIN).dot(aim), 30.0, 0.01)
	assert_almost_eq(absf((flank - ORIGIN).dot(side)), radius, 0.01)

# --- Poses ---


func test_aimed_punch_at_zero_pitch_is_the_plain_punch() -> void:
	var aimed: PackedFloat32Array = PoseLibrary.punch_aimed(0.0)
	var plain: PackedFloat32Array = PoseLibrary.attack_strike(PoseLibrary.AttackPose.PUNCH)
	for id: int in Segment.COUNT:
		assert_almost_eq(aimed[id], plain[id], 0.001, "segmento %d" % id)


func test_aimed_punch_line_follows_the_pitch() -> void:
	# La linea hombro-puno en el mundo: pecho + hombro + medio codo, desde la vertical hacia abajo.
	for pitch: float in [-45.0, 0.0, 45.0]:
		for bend: float in [0.0, PoseLibrary.PUNCH_CHAMBER_BEND]:
			var pose: PackedFloat32Array = PoseLibrary.punch_aimed(pitch, bend)
			var line: float = (
				pose[Segment.Id.CHEST] + pose[Segment.Id.UPPER_ARM_NEAR]
				+ pose[Segment.Id.FOREARM_NEAR] * 0.5
			)
			var lift: float = PoseLibrary.PUNCH_LINE_LIFT * cos(deg_to_rad(pitch))
			assert_almost_eq(line, 90.0 + pitch + lift, 0.01, "pitch %s codo %s" % [pitch, bend])


func test_aimed_punch_never_asks_for_more_than_the_shoulder_allows() -> void:
	for pitch: float in [-90.0, -60.0, 0.0, 60.0, 90.0]:
		for bend: float in [0.0, PoseLibrary.PUNCH_CHAMBER_BEND]:
			var pose: PackedFloat32Array = PoseLibrary.punch_aimed(pitch, bend)
			var shoulder: float = pose[Segment.Id.UPPER_ARM_NEAR]
			assert_between(
				shoulder,
				CONFIG.limit_min_deg[StickmanConfig.Joint.SHOULDER_NEAR],
				CONFIG.limit_max_deg[StickmanConfig.Joint.SHOULDER_NEAR],
				"hombro con pitch %s y codo %s" % [pitch, bend],
			)
			var elbow: float = pose[Segment.Id.FOREARM_NEAR]
			assert_between(
				elbow,
				CONFIG.limit_min_deg[StickmanConfig.Joint.ELBOW_NEAR],
				CONFIG.limit_max_deg[StickmanConfig.Joint.ELBOW_NEAR],
			)

# --- Etapas del ataque apuntado ---


func test_without_aim_the_stages_are_the_old_ones() -> void:
	_tick(true)
	assert_eq(
		_controller.get_pose_stage(),
		AttackController.PoseStage.NONE,
		"toque corto: sin pose",
	)
	assert_eq(_controller.get_arm_bend_degrees(), AttackController.NO_BEND)
	_tick(false)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.STRIKE)
	# Desde P6c, al golpear tambien lo lleva Stickman hacia donde mira (el cuerpo se tumba ~70 grados).
	assert_eq(
		_controller.get_arm_bend_degrees(),
		AttackController.STRIKE_BEND,
		"al golpear, el brazo lo lleva Stickman",
	)
	var scales: PackedFloat32Array = _controller.get_muscle_scales(CONFIG)
	assert_eq(scales[Segment.Id.UPPER_ARM_NEAR], 0.0, "y sus musculos se sueltan")


func test_aiming_chambers_the_arm_from_the_first_held_tick() -> void:
	_controller.aimed = true
	_tick(true)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.PREP)
	assert_eq(_controller.get_arm_bend_degrees(), PoseLibrary.PUNCH_CHAMBER_BEND)
	var scales: PackedFloat32Array = _controller.get_muscle_scales(CONFIG)
	assert_eq(
		scales[Segment.Id.UPPER_ARM_NEAR],
		0.0,
		"al brazo lo lleva Stickman: musculos sueltos",
	)
	assert_eq(scales[Segment.Id.FOREARM_NEAR], 0.0)
	assert_eq(scales[Segment.Id.CHEST], 1.0)


func test_aimed_attack_chambers_until_the_arm_is_ready() -> void:
	_controller.aimed = true
	_tick(true)
	_tick(false)
	assert_eq(_controller.phase, AttackController.Phase.STARTUP)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.CHAMBER)
	_tick(false)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.CHAMBER)
	_controller.arm_chambered = true
	_tick(false)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.STRIKE, "recogido: sale")
	assert_eq(_controller.get_arm_bend_degrees(), AttackController.STRIKE_BEND)
	_controller.arm_chambered = false
	_tick(false)
	assert_eq(
		_controller.get_pose_stage(),
		AttackController.PoseStage.STRIKE,
		"y ya no vuelve atras",
	)


func test_aimed_attack_strikes_at_the_latest_when_the_hitbox_turns_on() -> void:
	_controller.aimed = true
	_tick(true)
	_tick(false)
	for tick: int in _jab.startup_ticks:
		assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.CHAMBER)
		_tick(false)
	assert_true(_controller.is_hitbox_active())
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.STRIKE)


func test_an_arm_chambered_while_holding_strikes_on_release() -> void:
	_controller.aimed = true
	for tick: int in 10:
		_tick(true)
	_controller.arm_chambered = true
	_tick(false)
	assert_eq(_controller.phase, AttackController.Phase.STARTUP)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.STRIKE)


func test_aimed_attack_keeps_its_phases_and_cooldown() -> void:
	_controller.aimed = true
	_tick(true)
	_tick(false)
	var active: int = 0
	var total: int = 0
	while _controller.is_attacking():
		total += 1
		active += int(_controller.is_hitbox_active())
		_tick(false)
	assert_eq(active, _jab.active_ticks)
	assert_eq(total, _jab.get_total_ticks())

# --- Stickman ---


func test_stickman_without_aim_attacks_where_it_faces() -> void:
	_stickman.set_facing(-1)
	await _press_and_release()
	assert_true(_stickman.is_attacking())
	assert_eq(_stickman.get_attack_direction(), Vector2.LEFT)
	assert_eq(_stickman.get_attack_pitch_degrees(), 0.0)
	assert_eq(_stickman.facing, -1)


func test_stickman_attacks_where_it_aims_and_faces_that_side() -> void:
	_stickman.set_facing(1)
	_input.aim = Vector2(-3.0, -3.0)
	await _press_and_release()
	assert_true(_stickman.is_attacking())
	var direction: Vector2 = _stickman.get_attack_direction()
	assert_almost_eq(direction.x, -SQRT_HALF, 0.0001)
	assert_almost_eq(direction.y, -SQRT_HALF, 0.0001)
	assert_eq(_stickman.facing, -1, "mira al lado horizontal del apuntado")
	assert_almost_eq(_stickman.get_attack_pitch_degrees(), 45.0, 0.001)


func test_the_aim_is_locked_when_the_attack_starts() -> void:
	_input.aim = Vector2.RIGHT
	await _press_and_release()
	_input.aim = Vector2.LEFT
	await wait_physics_frames(3)
	assert_true(_stickman.is_attacking())
	assert_eq(_stickman.get_attack_direction(), Vector2.RIGHT, "el golpe ya salio hacia alli")
	assert_eq(_stickman.facing, 1)


func test_aiming_straight_up_keeps_the_side_it_faced() -> void:
	_stickman.set_facing(-1)
	_input.aim = Vector2.UP
	await _press_and_release()
	assert_eq(_stickman.facing, -1)
	assert_almost_eq(_stickman.get_attack_pitch_degrees(), 90.0, 0.001)
	_input.aim = Vector2.DOWN
	await wait_physics_frames(60)
	await _press_and_release()
	assert_eq(_stickman.facing, -1)
	assert_almost_eq(_stickman.get_attack_pitch_degrees(), -90.0, 0.001)


func test_the_proposal_faces_the_horizontal_side_of_the_aim() -> void:
	var proposals: Array[HitProposal] = []
	_stickman.hit_proposed.connect(
		func(proposal: HitProposal) -> void:
			proposals.append(proposal),
	)
	var victim: StickmanPuppet = StickmanPuppet.create(CONFIG, 1, Vector2(40.0, -56.0), Color.WHITE)
	add_child_autofree(victim)
	_stickman.set_facing(1)
	_input.aim = Vector2(-1.0, 0.0)
	await _press_and_release()
	await wait_physics_frames(_jab.startup_ticks + _jab.active_ticks + 2)
	assert_eq(proposals.size(), 1, "el rival esta a la izquierda, a 60 px")
	if proposals.size() == 1:
		assert_eq(proposals[0].facing, -1)
		assert_eq(proposals[0].victim_id, 1)


func test_aim_origin_is_at_chest_height_over_the_centre_of_mass() -> void:
	var origin: Vector2 = _stickman.get_aim_origin()
	assert_almost_eq(origin.x, _stickman.get_center_of_mass().x, 0.001)
	var chest_offset: float = CONFIG.get_center_offsets()[Segment.Id.CHEST].y
	assert_almost_eq(origin.y, _stickman.get_center().y + chest_offset, 0.001)


## Un tick del controlador suelto, con el boton pulsado o no.
func _tick(held: bool) -> void:
	_input.end_tick()
	_input.set_held(&"attack", held)
	_controller.update(_input, false)


## Pulsa atacar un tick y lo suelta en el stickman de verdad: al volver, el ataque acaba de empezar.
func _press_and_release() -> void:
	_input.end_tick()
	_input.set_held(&"attack", true)
	await wait_physics_frames(1)
	_input.end_tick()
	_input.set_held(&"attack", false)
	await wait_physics_frames(1)
