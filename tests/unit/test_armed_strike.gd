extends GutTest
## Armas y golpe juntos. Con un arma en la mano: el arma va siempre en el brazo cercano (los brazos
## no se alternan), no hay carga que ensenar (ni brillo ni marca CHARGING), disparar no impulsa al
## tirador, y la espada y la lanza si se lanzan hacia donde se apunta, como un golpe.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_THICKNESS: float = 48.0
const SETTLE_TICKS: int = 90

var _stickman: Stickman
var _input: PlayerInput


func before_each() -> void:
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.collision_layer = Layers.WORLD_SOLID
	floor_body.collision_mask = 0
	floor_body.position = Vector2(0.0, FLOOR_THICKNESS * 0.5)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(6000.0, FLOOR_THICKNESS)
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	floor_body.add_child(shape_node)
	add_child_autofree(floor_body)
	_stickman = Stickman.create(CONFIG, 0, Vector2(0.0, -CONFIG.stand_height), Color.WHITE)
	_input = PlayerInput.new()
	_stickman.input = _input
	add_child_autofree(_stickman)


func test_weapon_attacks_lunge_by_data_and_never_alternate_arms() -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	for attack_id: int in [ContentDB.ATTACK_SWORD, ContentDB.ATTACK_SPEAR]:
		var attack: AttackData = ContentDB.get_attack(attack_id)
		assert_eq(attack.validate().size(), 0, "%s valida" % attack.display_name)
		assert_false(attack.alternate_arms, "%s: el arma no cambia de brazo" % attack.display_name)
		assert_gt(attack.lunge_speed, 0.0, "%s se impulsa" % attack.display_name)
		assert_lte(
			attack.lunge_speed,
			jab.lunge_speed,
			"%s no se impulsa mas que un jab" % attack.display_name,
		)


func test_with_a_weapon_the_striking_arm_is_always_the_near_one() -> void:
	await wait_physics_frames(SETTLE_TICKS)
	# Un jab: el siguiente punetazo tocaria con el brazo lejano.
	await _tap()
	await _until_idle()
	assert_true(_stickman.is_striking_far(), "tras un jab, el siguiente es del brazo lejano")
	# Coge la espada: el arma va en el brazo cercano, y el puno es el de ese brazo.
	_stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SWORD))
	assert_false(_stickman.is_striking_far(), "con arma, el brazo cercano")
	assert_almost_eq(_stickman.get_fist_position(), _near_fist(), Vector2(0.01, 0.01))
	# Dos espadazos seguidos: los dos con el brazo cercano.
	for index: int in 2:
		var seq: int = _stickman.get_attack_seq()
		await _tap()
		assert_eq(_stickman.get_attack_seq(), seq + 1, "sale el espadazo %d" % (index + 1))
		assert_eq(_stickman.get_attack_id(), ContentDB.ATTACK_SWORD)
		assert_false(
			_stickman.is_striking_far(),
			"el espadazo %d, con el brazo cercano" % (index + 1),
		)
		assert_almost_eq(_stickman.get_fist_position(), _near_fist(), Vector2(0.01, 0.01))
		await _until_idle()
		assert_false(_stickman.is_striking_far(), "y el siguiente tambien")
	# La suelta: el primer punetazo vuelve a ser del brazo cercano.
	_stickman.set_held_weapon(null)
	assert_false(_stickman.is_striking_far(), "sin arma se empieza por el brazo cercano")


func test_picking_a_gun_resets_the_arm_too() -> void:
	await wait_physics_frames(SETTLE_TICKS)
	await _tap()
	await _until_idle()
	assert_true(_stickman.is_striking_far())
	_stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_PISTOL))
	assert_false(_stickman.is_striking_far())
	assert_almost_eq(_stickman.get_fist_position(), _near_fist(), Vector2(0.01, 0.01))
	assert_false(
		_stickman.get_attack_controller().is_striking_far(),
		"la cuenta queda en el cercano",
	)


func test_a_weapon_is_not_charged_no_glow_and_no_flag() -> void:
	var glow: ChargeGlow = ChargeGlow.attach(_stickman)
	await wait_physics_frames(SETTLE_TICKS)
	# Sin arma, mantener el boton carga: brillo y marca.
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(3)
	assert_true(_stickman.is_charging_punch())
	assert_gt(glow.get_level(), 0.0, "sin arma el brazo brilla al cargar")
	assert_true(RagdollCodec.capture(_stickman, 1, 0).has_flag(RagdollCodec.Flag.CHARGING))
	_input.set_held(AttackController.BUTTON, false)
	await _until_idle()
	# Con la espada, mantener el boton solo recoge el brazo: ni brillo ni marca.
	_stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SWORD))
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(3)
	assert_true(_stickman.is_charging(), "el boton sigue mantenido")
	assert_false(_stickman.is_charging_punch(), "pero un arma no se carga")
	assert_eq(glow.get_level(), 0.0, "con arma no hay brillo de carga")
	var captured: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 1, 0)
	assert_true(captured.has_flag(RagdollCodec.Flag.ARMED))
	assert_false(captured.has_flag(RagdollCodec.Flag.CHARGING), "ARMED y CHARGING nunca van juntas")
	_input.set_held(AttackController.BUTTON, false)


func test_a_sword_slash_lunges_and_a_gunshot_does_not() -> void:
	await wait_physics_frames(SETTLE_TICKS)
	_stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_PISTOL))
	_input.aim = Vector2.RIGHT
	await _tap()
	assert_eq(_stickman.get_attack_seq(), 0, "con un arma de fuego el boton no da ningun golpe")
	assert_eq(_stickman.get_last_lunge(), Vector2.ZERO, "disparar no impulsa como un golpe")
	_stickman.set_held_weapon(ContentDB.get_weapon(ContentDB.WEAPON_SWORD))
	var start_x: float = _stickman.get_center().x
	await _tap()
	assert_eq(_stickman.get_attack_id(), ContentDB.ATTACK_SWORD)
	assert_gt(_stickman.get_last_lunge().x, 0.0, "el espadazo se lanza hacia donde se apunta")
	assert_eq(_stickman.get_last_lunge().y, 0.0, "de pie, sin componente vertical")
	await wait_physics_frames(20)
	assert_gt(_stickman.get_center().x, start_x + 4.0, "y el cuerpo avanza")


func test_a_puppet_with_a_weapon_strikes_with_the_near_arm() -> void:
	var other: StickmanPuppet = StickmanPuppet.create(CONFIG, 1, Vector2(300.0, 0.0), Color.RED)
	add_child_autofree(other)
	# Sin arma, al acabar un ataque toca el otro brazo.
	other.set_flags(RagdollCodec.Flag.ATTACKING)
	other.set_flags(0)
	assert_true(other.is_striking_far(), "sin arma la cuenta alterna")
	# Con la marca ARMED el brazo es el cercano, ataque o no, y no se cuenta nada.
	other.set_flags(RagdollCodec.Flag.ARMED)
	assert_false(other.is_striking_far(), "con arma, el brazo cercano")
	other.set_flags(RagdollCodec.Flag.ARMED | RagdollCodec.Flag.ATTACKING)
	assert_false(other.is_striking_far())
	other.set_flags(RagdollCodec.Flag.ARMED)
	assert_false(other.is_striking_far(), "el espadazo no cambia de brazo")
	other.set_flags(0)
	assert_false(other.is_striking_far(), "al soltarla empieza por el cercano, como su dueno")


func _near_fist() -> Vector2:
	var half: float = CONFIG.bone_lengths[Segment.Id.FOREARM_NEAR] * 0.5
	return _stickman.segments[Segment.Id.FOREARM_NEAR].to_global(Vector2(0.0, half))


## Un toque del boton de atacar: espera a que el ataque (si lo hay) este en marcha.
func _tap() -> void:
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(2)
	_input.set_held(AttackController.BUTTON, false)
	await wait_physics_frames(2)


## Espera a que termine el ataque en curso y su cooldown.
func _until_idle() -> void:
	for tick: int in 200:
		if not _stickman.is_attacking() and not _stickman.is_charging():
			break
		await wait_physics_frames(1)
	await wait_physics_frames(80)
