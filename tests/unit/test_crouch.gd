extends GutTest
## Agacharse con abajo (sub-fase P9), sin fisica: cuando se agacha la locomocion (en el suelo, sin moverse
## y con el mando hacia abajo pasado `crouch_threshold`), que la pose agachada cabe en los limites de las
## articulaciones y baja el cuerpo, y los numeros de la configuracion. Lo de verdad lo mide sc_crouch_body.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const RIGHT: int = 1

var _locomotion: Locomotion = null
var _input: PlayerInput = null


func before_each() -> void:
	_locomotion = Locomotion.new()
	_input = PlayerInput.new()


func _update(move: Vector2, grounded: bool = true, ticks: int = CONFIG.crouch_delay_ticks) -> void:
	_input.move = move
	for tick: int in ticks:
		_locomotion.update(CONFIG, _input, grounded, Vector2.ZERO, 1.0 / 120.0)


func test_a_quick_down_does_not_crouch() -> void:
	_update(Vector2(0.0, 1.0), true, CONFIG.crouch_delay_ticks - 1)
	assert_false(_locomotion.crouching, "abajo un momento (abajo + salto), no")
	_update(Vector2(0.0, 1.0), true, 1)
	assert_true(_locomotion.crouching, "mantenido, si")


func test_down_while_standing_still_crouches() -> void:
	_update(Vector2(0.0, 1.0))
	assert_true(_locomotion.crouching, "abajo, de pie y quieto: agachado")
	assert_eq(_locomotion.pose, PoseLibrary.crouch())
	assert_eq(_locomotion.target_speed, 0.0, "agachado no se mueve")


func test_it_does_not_crouch_running_in_the_air_or_with_a_light_push() -> void:
	_update(Vector2(1.0, 1.0))
	assert_false(_locomotion.crouching, "corriendo, no")
	_update(Vector2(0.0, 1.0), false)
	assert_false(_locomotion.crouching, "en el aire, no")
	_update(Vector2(0.0, CONFIG.crouch_threshold * 0.5))
	assert_false(_locomotion.crouching, "un roce del mando, no")
	_update(Vector2(0.0, -1.0))
	assert_false(_locomotion.crouching, "arriba, no")


func test_the_crouch_pose_fits_the_joints_and_lowers_the_body() -> void:
	var crouch: PackedFloat32Array = PoseLibrary.crouch()
	for joint: int in StickmanConfig.JOINT_COUNT:
		var child: int = StickmanConfig.JOINT_CHILD[joint]
		var parent: int = StickmanConfig.JOINT_PARENT[joint]
		var relative: float = CONFIG.to_godot_angle(child, crouch[child], RIGHT)
		if CONFIG.muscle_spaces[child] == Muscles.Space.WORLD:
			relative -= CONFIG.to_godot_angle(parent, crouch[parent], RIGHT)
		var limits: Vector2 = CONFIG.get_limit_range(joint, RIGHT)
		assert_between(
			relative,
			limits.x - 0.0001,
			limits.y + 0.0001,
			"agachado: %s" % StickmanConfig.JOINT_NAMES[joint],
		)
	assert_gt(crouch[Segment.Id.CHEST], 30.0, "el torso adelante")
	assert_gt(crouch[Segment.Id.THIGH_NEAR], 40.0, "las rodillas arriba")


func test_the_crouch_numbers_are_checked() -> void:
	assert_true(CONFIG.validate().is_empty())
	assert_between(CONFIG.crouch_threshold, 0.2, 0.9)
	assert_between(CONFIG.crouch_drop, 10.0, 40.0)
	var bad: StickmanConfig = CONFIG.duplicate() as StickmanConfig
	bad.crouch_drop = 80.0
	assert_false(bad.validate().is_empty(), "una caida exagerada no vale")
