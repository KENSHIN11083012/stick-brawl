extends GutTest
## Animacion del golpe (docs/ESTILO.md, "los golpes son muy simples"): preparacion, arco, seguimiento,
## brazo de compensacion, alternancia de brazo y piernas en el aire. Todo son numeros de AttackData;
## no cambia danos, alcances, tiempos ni cooldowns.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")

var _jab: AttackData
var _strong: AttackData
var _controller: AttackController
var _input: PlayerInput


func before_each() -> void:
	_jab = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	_strong = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	_controller = AttackController.new()
	_controller.setup(_jab, _strong)
	_input = PlayerInput.new()


func _tick(held: bool) -> void:
	_input.set_held(AttackController.BUTTON, held)
	_controller.update(_input, false)
	_input.end_tick()


func _hold(ticks: int) -> void:
	for tick: int in ticks:
		_tick(true)


func test_the_data_validates_and_the_style_is_in_the_data() -> void:
	assert_eq(_jab.validate().size(), 0)
	assert_eq(_strong.validate().size(), 0)
	assert_lt(
		_strong.windup_chest_degrees,
		_jab.windup_chest_degrees,
		"el cargado se echa mas atras",
	)
	assert_gt(_strong.swing_arc_degrees, 0.0, "el cargado sale desde arriba")
	assert_lt(_jab.swing_arc_degrees, 0.0, "el jab sale desde abajo: no es un cargado mas flojo")
	var bad: AttackData = _jab.duplicate() as AttackData
	bad.swing_arc_degrees = AttackData.MAX_ANIM_DEGREES + 1.0
	assert_eq(bad.validate().size(), 1, "un arco pasado de rosca no valida")


func test_the_style_does_not_change_damage_reach_or_timing() -> void:
	# Valores del plan (docs/TUNING.md, "Ataques sin arma").
	assert_eq(_jab.damage, 5.0)
	assert_eq(_jab.reach, 60.0)
	assert_eq(
		[_jab.startup_ticks, _jab.active_ticks, _jab.recovery_ticks, _jab.cooldown_ticks],
		[8, 6, 18, 36],
	)
	assert_eq(_strong.damage, 13.0)
	assert_eq(_strong.reach, 70.0)
	assert_eq(
		[_strong.charge_ticks, _strong.startup_ticks, _strong.active_ticks, _strong.cooldown_ticks],
		[36, 8, 8, 72],
	)


func test_charging_winds_up_more_the_more_it_is_held() -> void:
	_hold(6)
	var early_chest: float = _controller.get_chest_extra()
	var early_arc: float = _controller.get_arm_line_offset_degrees()
	_hold(24)
	var late_chest: float = _controller.get_chest_extra()
	var late_arc: float = _controller.get_arm_line_offset_degrees()
	_hold(10)
	assert_lt(late_chest, early_chest, "mas atras cuanto mas se carga")
	assert_almost_eq(
		_controller.get_chest_extra(),
		_strong.windup_chest_degrees,
		0.01,
		"carga entera",
	)
	assert_gt(late_arc, early_arc, "el brazo sube con la carga")
	assert_almost_eq(_controller.get_arm_line_offset_degrees(), _strong.swing_arc_degrees, 0.01)


func test_the_swing_lands_on_the_aim_line_when_the_hitbox_goes_active() -> void:
	_hold(40)
	_tick(false)
	assert_eq(_controller.phase, AttackController.Phase.STARTUP)
	assert_gt(
		absf(_controller.get_arm_line_offset_degrees()),
		1.0,
		"al soltar el brazo sigue arriba",
	)
	for tick: int in _strong.startup_ticks:
		_tick(false)
	assert_eq(_controller.phase, AttackController.Phase.ACTIVE)
	assert_eq(_controller.get_arm_line_offset_degrees(), 0.0, "activo: el brazo esta en la linea")
	assert_almost_eq(
		_controller.get_chest_extra(),
		_strong.strike_chest_degrees,
		0.01,
		"seguimiento",
	)


func test_the_swing_offset_never_grows_during_the_startup() -> void:
	_hold(40)
	_tick(false)
	var last: float = absf(_controller.get_arm_line_offset_degrees())
	for tick: int in _strong.startup_ticks:
		var now: float = absf(_controller.get_arm_line_offset_degrees())
		assert_lte(now, last + 0.0001, "el arco solo se deshace")
		last = now
		_tick(false)


func test_consecutive_attacks_alternate_arms() -> void:
	assert_false(_controller.is_striking_far(), "el primero, con el brazo cercano")
	_tick(true)
	_tick(false)
	var first_far: bool = _controller.is_striking_far()
	assert_false(first_far, "el golpe en curso lo da el brazo que se preparo")
	for tick: int in _jab.cooldown_ticks + 2:
		_tick(false)
	assert_eq(_controller.phase, AttackController.Phase.IDLE)
	assert_true(_controller.is_striking_far(), "al cargar el siguiente ya se ve el otro brazo")


func test_an_attack_without_alternation_keeps_its_arm() -> void:
	var still: AttackData = _jab.duplicate() as AttackData
	still.alternate_arms = false
	_controller.setup(still, _strong)
	var arms: Array[bool] = []
	for round: int in 3:
		_tick(true)
		_tick(false)
		arms.append(_controller.is_striking_far())
		for tick: int in still.cooldown_ticks + 2:
			_tick(false)
	assert_eq(arms, [false, false, false])


func test_the_pose_has_the_other_arm_behind_and_the_chest_winds_then_follows() -> void:
	var base: PackedFloat32Array = PoseLibrary.stand()
	_hold(40)
	_controller.aimed = true
	_controller.pitch_degrees = 0.0
	var charging: PackedFloat32Array = _controller.apply_pose(base, true)
	assert_lt(charging[Segment.Id.UPPER_ARM_FAR], 0.0, "la guardia queda atras")
	assert_lt(charging[Segment.Id.CHEST], 0.0, "y el pecho se echa atras al cargar")
	_tick(false)
	for tick: int in _strong.startup_ticks:
		_tick(false)
	var striking: PackedFloat32Array = _controller.apply_pose(base, true)
	assert_gt(
		striking[Segment.Id.CHEST],
		PoseLibrary.PUNCH_STRIKE[Segment.Id.CHEST],
		"el pecho se pasa",
	)
	# El brazo va respecto al pecho y "adelante" de los dos gira al reves: en el mundo, el brazo esta
	# a (brazo - pecho). Desde P6c el contrapeso suma la inclinacion de mas del pecho para no irse
	# hacia atras y arriba; en el mundo sigue yendose mas atras.
	assert_lt(
		striking[Segment.Id.UPPER_ARM_FAR] - striking[Segment.Id.CHEST],
		charging[Segment.Id.UPPER_ARM_FAR] - charging[Segment.Id.CHEST] + 0.001,
		"y el otro brazo se va mas atras",
	)


func test_swapping_arms_puts_the_striking_angles_on_the_far_arm() -> void:
	var pose: PackedFloat32Array = PackedFloat32Array(PoseLibrary.PUNCH_STRIKE)
	var swapped: PackedFloat32Array = PoseLibrary.swap_arms(pose)
	assert_eq(swapped[Segment.Id.UPPER_ARM_FAR], pose[Segment.Id.UPPER_ARM_NEAR])
	assert_eq(swapped[Segment.Id.FOREARM_FAR], pose[Segment.Id.FOREARM_NEAR])
	assert_eq(swapped[Segment.Id.UPPER_ARM_NEAR], pose[Segment.Id.UPPER_ARM_FAR])
	assert_eq(swapped[Segment.Id.CHEST], pose[Segment.Id.CHEST], "el resto no cambia")


func test_in_the_air_the_legs_follow_the_strike_and_on_the_ground_they_do_not() -> void:
	var base: PackedFloat32Array = PoseLibrary.fall()
	_tick(true)
	_tick(false)
	for tick: int in _jab.startup_ticks + 1:
		_tick(false)
	assert_eq(_controller.phase, AttackController.Phase.ACTIVE)
	var air: PackedFloat32Array = _controller.apply_pose(base, false, true)
	assert_gt(air[Segment.Id.THIGH_NEAR], base[Segment.Id.THIGH_NEAR], "el muslo de delante sube")
	assert_lt(air[Segment.Id.THIGH_FAR], base[Segment.Id.THIGH_FAR], "el de atras baja")
	var run: PackedFloat32Array = _controller.apply_pose(base, false, false)
	assert_eq(
		run[Segment.Id.THIGH_NEAR],
		base[Segment.Id.THIGH_NEAR],
		"corriendo, las piernas son suyas",
	)
	assert_eq(run[Segment.Id.THIGH_FAR], base[Segment.Id.THIGH_FAR])


func test_a_pose_tells_which_arm_strikes() -> void:
	# Poses reales de un atacante que alterna brazos: de ellas se deduce el brazo, como en un titere.
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = Layers.WORLD_SOLID
	floor_body.collision_mask = 0
	floor_body.position = Vector2(0.0, 24.0)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(4000.0, 48.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	floor_body.add_child(shape_node)
	add_child_autofree(floor_body)
	var stickman: Stickman = Stickman.create(
		CONFIG,
		0,
		Vector2(0.0, -CONFIG.stand_height),
		Color.WHITE,
	)
	var input: PlayerInput = PlayerInput.new()
	input.aim = Vector2(1.0, 0.0)
	stickman.input = input
	add_child_autofree(stickman)
	await wait_physics_frames(90)
	var seen: Array[bool] = []
	for round: int in 3:
		input.set_held(AttackController.BUTTON, true)
		await wait_physics_frames(14)
		var arm_far: bool = stickman.is_striking_far()
		seen.append(FxRig.is_pose_striking_far(stickman.get_pose(), false) == arm_far)
		input.set_held(AttackController.BUTTON, false)
		await wait_physics_frames(12)
		seen.append(FxRig.is_pose_striking_far(stickman.get_pose(), false) == arm_far)
		await wait_physics_frames(60)
	assert_eq(seen, [true, true, true, true, true, true], "la pose delata el brazo que golpea")


func test_a_puppet_follows_the_striking_arm_in_every_direction() -> void:
	# El brazo que golpea no viaja: el titere lo deduce de la pose y de la cuenta de ataques. Se
	# alimenta un titere con las poses y marcas de un atacante real, como hace PuppetDriver.
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = Layers.WORLD_SOLID
	floor_body.collision_mask = 0
	floor_body.position = Vector2(0.0, 24.0)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(4000.0, 48.0)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	floor_body.add_child(shape_node)
	add_child_autofree(floor_body)
	var stickman: Stickman = Stickman.create(
		CONFIG,
		0,
		Vector2(0.0, -CONFIG.stand_height),
		Color.WHITE,
	)
	var input: PlayerInput = PlayerInput.new()
	stickman.input = input
	add_child_autofree(stickman)
	var ghost: StickmanPuppet = StickmanPuppet.create(
		CONFIG,
		1,
		Vector2(500.0, -CONFIG.stand_height),
		Color.WHITE,
	)
	add_child_autofree(ghost)
	await wait_physics_frames(90)
	var wrong: PackedStringArray = PackedStringArray()
	for index: int in 10:
		var angle: float = deg_to_rad(index * 45.0)
		input.aim = Vector2(cos(angle), -sin(angle))
		var seq: int = stickman.get_attack_seq()
		input.set_held(AttackController.BUTTON, true)
		await wait_physics_frames(2)
		input.set_held(AttackController.BUTTON, false)
		var since: int = 0
		for tick: int in 60:
			await get_tree().physics_frame
			ghost.set_pose(stickman.get_pose())
			var snapshot: RagdollCodec.Snapshot = RagdollCodec.capture(stickman, 1, 1000)
			ghost.set_flags(snapshot.flags)
			if stickman.get_attack_seq() != seq:
				since += 1
			# De los 8 ticks de arranque en adelante (la bocanada sale a los 10), el titere acierta.
			if since >= 8 and stickman.is_attacking():
				if ghost.is_striking_far() != stickman.is_striking_far():
					wrong.append("%d grados, %d ticks" % [index * 45, since])
		await wait_physics_frames(30)
	assert_eq(wrong.size(), 0, "el titere se confunde de brazo: %s" % ", ".join(wrong))
