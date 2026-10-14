extends GutTest
## Aviso de carga (docs/ESTILO.md): el brazo que golpea brilla mientras se mantiene el boton, mas
## al llegar a la carga completa, tambien en los titeres (marca CHARGING del snapshot).

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const PLAYER: int = 0

var _stickman: Stickman
var _input: PlayerInput
var _glow: ChargeGlow


func before_each() -> void:
	_stickman = Stickman.create(CONFIG, PLAYER, Vector2.ZERO, Color.WHITE)
	_input = PlayerInput.new()
	_stickman.input = _input
	add_child_autofree(_stickman)
	_glow = ChargeGlow.attach(_stickman)

# --- Nivel ---


func test_level_goes_from_nothing_to_partial_to_full_at_the_charge() -> void:
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var charge: int = strong.charge_ticks
	assert_eq(charge, 36, "la carga completa son 0.30 s")
	assert_eq(ChargeGlow.level_at(0, charge), 0.0, "sin cargar no brilla")
	var early: float = ChargeGlow.level_at(1, charge)
	var late: float = ChargeGlow.level_at(charge - 1, charge)
	assert_gt(early, 0.0, "nada mas pulsar ya se ve")
	assert_lt(early, late, "sube con lo cargado")
	assert_lt(late, ChargeGlow.FULL, "antes de la carga completa no es pleno")
	assert_eq(ChargeGlow.level_at(charge, charge), ChargeGlow.FULL, "a 0.30 s, pleno")
	assert_eq(ChargeGlow.level_at(charge * 3, charge), ChargeGlow.FULL, "y se queda pleno")


func test_pulse_stays_between_half_and_the_level() -> void:
	for level: float in PackedFloat32Array([0.3, 0.6, 1.0]):
		for ms: int in range(0, 600, 7):
			var glow: float = ChargeGlow.glow_at(level, ms)
			assert_gte(glow, level * 0.5 - 0.0001, "nivel %.1f a %d ms" % [level, ms])
			assert_lte(glow, level + 0.0001, "nivel %.1f a %d ms" % [level, ms])
	assert_eq(ChargeGlow.glow_at(0.0, 123), 0.0)

# --- Stickman propio ---


func test_holding_the_button_lights_the_arm_and_releasing_puts_it_out() -> void:
	assert_not_null(_glow)
	assert_eq(_glow.get_level(), 0.0)
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(12)
	var partial: float = _glow.get_level()
	assert_gt(partial, 0.0, "cargando, brilla")
	assert_lt(partial, ChargeGlow.FULL, "aun no es pleno")
	await wait_physics_frames(36)
	assert_eq(_glow.get_level(), ChargeGlow.FULL, "con la carga completa, pleno")
	_input.set_held(AttackController.BUTTON, false)
	await wait_physics_frames(2)
	assert_eq(_glow.get_level(), 0.0, "al soltar (sale el golpe) se apaga")


func test_the_view_tints_and_widens_only_the_striking_arm() -> void:
	var view: StickmanView = _stickman.get_node("View") as StickmanView
	var upper: Line2D = view.get_node(NodePath(LimbPath.NAMES[LimbPath.Limb.ARM_NEAR])) as Line2D
	var far: Line2D = view.get_node(NodePath(LimbPath.NAMES[LimbPath.Limb.ARM_FAR])) as Line2D
	var thigh: Line2D = view.get_node(NodePath(LimbPath.NAMES[LimbPath.Limb.LEG_NEAR])) as Line2D
	var arm_color: Color = upper.default_color
	var arm_width: float = upper.width
	var thigh_color: Color = thigh.default_color
	var far_color: Color = far.default_color
	view.set_charge_glow(1.0)
	assert_eq(view.get_charge_glow(), 1.0)
	assert_ne(upper.default_color, arm_color, "el brazo cambia de color")
	assert_gt(upper.width, arm_width, "y engorda")
	assert_eq(thigh.default_color, thigh_color, "la pierna no")
	assert_eq(far.default_color, far_color, "el otro brazo no")
	# El brillo puede pasar al otro brazo: el primero se apaga.
	view.set_charge_glow(1.0, LimbPath.Limb.ARM_FAR)
	assert_eq(upper.default_color, arm_color, "el brazo cercano vuelve a su color")
	assert_ne(far.default_color, far_color, "el lejano brilla")
	view.set_charge_glow(1.0)
	view.set_charge_glow(0.0)
	assert_eq(upper.default_color, arm_color, "al apagar vuelve a su color")
	assert_almost_eq(upper.width, arm_width, 0.0001)

# --- Red ---


func test_the_snapshot_carries_the_charging_flag() -> void:
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(3)
	assert_true(_stickman.is_charging())
	var captured: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 1, 1000)
	assert_true(captured.has_flag(RagdollCodec.Flag.CHARGING), "cargando: la marca va")
	var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(RagdollCodec.encode(captured))
	assert_true(decoded.has_flag(RagdollCodec.Flag.CHARGING), "y sobrevive a la ida y vuelta")
	assert_eq(decoded.flags & 0xFF, captured.flags & 0xFF)
	_input.set_held(AttackController.BUTTON, false)
	await wait_physics_frames(2)
	var released: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 1, 1020)
	assert_false(released.has_flag(RagdollCodec.Flag.CHARGING), "soltado: la marca se apaga")
	assert_true(released.has_flag(RagdollCodec.Flag.ATTACKING), "y el golpe esta en curso")


func test_a_puppet_lights_up_with_the_flag_and_counts_how_long() -> void:
	var other: StickmanPuppet = StickmanPuppet.create(CONFIG, 1, Vector2(100.0, 0.0), Color.RED)
	add_child_autofree(other)
	var glow: ChargeGlow = ChargeGlow.attach(other)
	assert_not_null(glow)
	assert_false(other.is_charging())
	assert_eq(glow.get_level(), 0.0)
	other.set_flags(RagdollCodec.Flag.CHARGING)
	assert_true(other.is_charging())
	await wait_process_frames(3)
	assert_gt(other.get_charge_seconds(), 0.0, "cuenta cuanto lleva viendo la marca")
	assert_gt(glow.get_level(), 0.0, "y el brazo brilla")
	assert_gt(glow.get_lit_frames(), 0)
	other.set_flags(0)
	await wait_process_frames(2)
	assert_eq(other.get_charge_seconds(), 0.0, "sin marca, se reinicia")
	assert_eq(glow.get_level(), 0.0)
