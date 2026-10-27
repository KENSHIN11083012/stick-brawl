extends GutTest
## El golpe con todo el cuerpo (sub-fase P6c), sin fisica: la inclinacion del pecho llega entera a mitad
## del arranque, el brazo que golpea lo lleva Stickman tambien sin apuntar, pecho, cadera y brazo de
## contrapeso van deprisa mientras dura el golpe, la pose de golpe abre las piernas en zancada y los
## datos del jab tumban el cuerpo. Lo que se ve de verdad lo mide sc_punch_body.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const MIN_JAB_STRIKE_CHEST: float = 40.0
const MAX_JAB_WINDUP_CHEST: float = 8.0
## Separacion de los muslos de la zancada (grados) y lo que se dobla la rodilla de delante.
const MIN_STRIDE_DEGREES: float = 60.0
const MIN_FRONT_KNEE: float = 20.0

var _controller: AttackController
var _input: PlayerInput
var _jab: AttackData


func before_each() -> void:
	_jab = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	_controller = AttackController.new()
	_controller.setup(_jab, ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH))
	_input = PlayerInput.new()


func _tick(held: bool) -> void:
	_input.end_tick()
	_input.set_held(&"attack", held)
	_controller.update(_input, false)


## Un toque de un tick: el jab sale en el tick de soltar.
func _jab_now() -> void:
	_tick(true)
	_tick(false)


func test_the_jab_tumbles_the_body() -> void:
	assert_gte(_jab.strike_chest_degrees, MIN_JAB_STRIKE_CHEST, "el jab tumba el pecho")
	assert_lte(absf(_jab.windup_chest_degrees), MAX_JAB_WINDUP_CHEST, "sin echarse atras antes")


func test_the_lean_is_whole_by_half_the_startup() -> void:
	_jab_now()
	var half: int = ceili(_jab.startup_ticks * AttackController.LEAN_RAMP_RATIO)
	var before: float = _controller.get_lean_blend()
	for tick: int in half:
		_tick(false)
		assert_gte(_controller.get_lean_blend(), before, "sube sin volver atras")
		before = _controller.get_lean_blend()
	assert_eq(_controller.get_lean_blend(), 1.0, "a mitad del arranque, entera")
	assert_lt(_controller.get_strike_blend(), 1.0, "el brazo aun no ha acabado de salir")
	assert_almost_eq(
		_controller.get_chest_extra(),
		_jab.strike_chest_degrees + _jab.windup_chest_degrees * _controller.get_windup(),
		0.001,
	)


func test_without_aim_stickman_drives_the_striking_arm_only_while_striking() -> void:
	_tick(true)
	assert_eq(_controller.get_arm_bend_degrees(), AttackController.NO_BEND, "pulsando, no")
	_tick(false)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.STRIKE)
	assert_eq(_controller.get_arm_bend_degrees(), AttackController.STRIKE_BEND, "golpeando, si")
	while _controller.get_pose_stage() == AttackController.PoseStage.STRIKE:
		_tick(false)
	assert_eq(_controller.get_arm_bend_degrees(), AttackController.NO_BEND, "despues, no")


func test_chest_and_hip_move_fast_while_striking() -> void:
	_jab_now()
	var scales: PackedFloat32Array = _controller.get_muscle_scales(CONFIG)
	assert_eq(scales.size(), Segment.COUNT)
	for id: int in PoseLibrary.LEAN_SEGMENTS:
		assert_eq(scales[id], CONFIG.attack_lean_speed, Segment.NAMES[id])
	var far: bool = _controller.is_striking_far()
	for id: int in PoseLibrary.get_striking_segments(PoseLibrary.AttackPose.PUNCH, far):
		assert_eq(scales[id], 0.0, "%s: lo lleva Stickman" % Segment.NAMES[id])
	for id: int in PoseLibrary.get_striking_segments(PoseLibrary.AttackPose.PUNCH, not far):
		assert_eq(scales[id], 1.0, "%s: el contrapeso, como siempre al golpear" % Segment.NAMES[id])
	for id: int in PoseLibrary.LEG_SEGMENTS:
		assert_eq(scales[id], 1.0, "%s: como siempre" % Segment.NAMES[id])


func test_charging_aimed_the_counter_arm_moves_fast() -> void:
	_controller.aimed = true
	for tick: int in 14:
		_tick(true)
	assert_eq(_controller.get_pose_stage(), AttackController.PoseStage.PREP)
	var scales: PackedFloat32Array = _controller.get_muscle_scales(CONFIG)
	var far: bool = _controller.is_striking_far()
	for id: int in PoseLibrary.get_striking_segments(PoseLibrary.AttackPose.PUNCH, not far):
		assert_eq(scales[id], CONFIG.attack_muscle_speed, "%s: contrapeso" % Segment.NAMES[id])


func test_the_counter_arm_stays_behind_however_much_the_chest_leans() -> void:
	_jab_now()
	for tick: int in _jab.startup_ticks:
		_tick(false)
	var pose: PackedFloat32Array = _controller.apply_pose(PoseLibrary.stand(), true)
	var far: bool = _controller.is_striking_far()
	var counter: int = Segment.Id.UPPER_ARM_NEAR if far else Segment.Id.UPPER_ARM_FAR
	var lean: float = pose[Segment.Id.CHEST] - PoseLibrary.PUNCH_STRIKE[Segment.Id.CHEST]
	assert_gt(lean, 0.0, "el pecho se tumba")
	# En el mundo el brazo esta a (brazo - pecho): con la inclinacion sumada, lo mismo que sin ella.
	assert_almost_eq(
		pose[counter] - pose[Segment.Id.CHEST],
		PoseLibrary.COUNTER_SHOULDER - _jab.counter_arm_degrees * PoseLibrary.COUNTER_STRIKE_RATIO
		- PoseLibrary.PUNCH_STRIKE[Segment.Id.CHEST],
		0.01,
	)


func test_the_strike_pose_opens_the_legs_in_a_stride() -> void:
	var strike: PackedFloat32Array = PoseLibrary.attack_strike(PoseLibrary.AttackPose.PUNCH)
	var front: float = strike[Segment.Id.THIGH_NEAR]
	var back: float = strike[Segment.Id.THIGH_FAR]
	assert_gt(front, 0.0, "la de delante, adelantada")
	assert_lt(back, 0.0, "la de atras, atrasada")
	assert_gte(front - back, MIN_STRIDE_DEGREES)
	assert_lte(strike[Segment.Id.SHIN_NEAR], -MIN_FRONT_KNEE, "la rodilla de delante, doblada")
	var with_legs: PackedFloat32Array = PoseLibrary.overlay_attack(
		PoseLibrary.stand(),
		strike,
		true,
	)
	assert_eq(with_legs[Segment.Id.THIGH_NEAR], front, "de pie y quieto, la zancada")
	var running: PackedFloat32Array = PoseLibrary.overlay_attack(
		PoseLibrary.run(1.0),
		strike,
		false,
	)
	assert_eq(
		running[Segment.Id.THIGH_NEAR],
		PoseLibrary.run(1.0)[Segment.Id.THIGH_NEAR],
		"corriendo, las piernas de correr",
	)


func test_the_lean_speed_is_checked() -> void:
	assert_true(CONFIG.validate().is_empty(), "la configuracion vale")
	var bad: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	bad.attack_lean_speed = 0.5
	assert_false(bad.validate().is_empty(), "por debajo de 1, no")
	bad.attack_lean_speed = StickmanConfig.MAX_ATTACK_MUSCLE_SPEED + 1.0
	assert_false(bad.validate().is_empty(), "por encima del tope, no")
