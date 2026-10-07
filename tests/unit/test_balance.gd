extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const MASS: float = 11.8
const GRAVITY: float = 980.0


func test_lift_at_target_height_supports_most_of_the_weight() -> void:
	var lift: float = Balance.compute_lift(CONFIG, MASS, GRAVITY, CONFIG.stand_height, 0.0)
	assert_almost_eq(lift, CONFIG.stand_weight_support * MASS * GRAVITY, 0.01)


func test_lift_grows_when_the_hip_sinks() -> void:
	var at_height: float = Balance.compute_lift(CONFIG, MASS, GRAVITY, CONFIG.stand_height, 0.0)
	var sunk: float = Balance.compute_lift(CONFIG, MASS, GRAVITY, CONFIG.stand_height - 5.0, 0.0)
	assert_gt(sunk, at_height)


func test_lift_never_pulls_down() -> void:
	var too_high: float = Balance.compute_lift(
		CONFIG,
		MASS,
		GRAVITY,
		CONFIG.stand_height + 40.0,
		0.0,
	)
	var rising_fast: float = Balance.compute_lift(CONFIG, MASS, GRAVITY, CONFIG.stand_height, 900.0)
	assert_eq(too_high, 0.0, "muy por encima de su altura")
	assert_eq(rising_fast, 0.0, "subiendo rapido")


func test_lift_is_capped() -> void:
	var crushed: float = Balance.compute_lift(CONFIG, MASS, GRAVITY, 0.0, -2000.0)
	assert_almost_eq(crushed, CONFIG.stand_max_weights * MASS * GRAVITY, 0.01)


func test_equilibrium_sag_is_under_one_pixel() -> void:
	# En reposo el resorte pone el peso que no cubre el sosten fijo: hundimiento = (1 - soporte) * g / ws^2.
	var ws: float = TAU * CONFIG.stand_freq_hz
	var sag: float = (1.0 - CONFIG.stand_weight_support) * GRAVITY / (ws * ws)
	assert_lt(sag, 1.0)
	var lift: float = Balance.compute_lift(CONFIG, MASS, GRAVITY, CONFIG.stand_height - sag, 0.0)
	assert_almost_eq(lift, MASS * GRAVITY, 0.5, "a esa altura la fuerza iguala al peso")


func test_drive_brakes_towards_zero_and_is_capped() -> void:
	assert_lt(Balance.compute_drive(CONFIG, 0.0, 100.0), 0.0, "frena si va hacia la derecha")
	assert_gt(Balance.compute_drive(CONFIG, 0.0, -100.0), 0.0, "frena si va hacia la izquierda")
	assert_eq(Balance.compute_drive(CONFIG, 0.0, 0.0), 0.0)
	assert_eq(Balance.compute_drive(CONFIG, 0.0, 5000.0), -CONFIG.move_accel_ground)
	assert_eq(Balance.compute_drive(CONFIG, 420.0, 0.0), CONFIG.move_accel_ground)


func test_grounded_has_hysteresis() -> void:
	var enter: float = CONFIG.stand_height + CONFIG.ground_enter_margin
	var exit: float = CONFIG.stand_height + CONFIG.ground_exit_margin
	assert_true(Balance.update_grounded(CONFIG, false, enter - 0.1), "entra cerca de su altura")
	assert_false(
		Balance.update_grounded(CONFIG, false, enter + 0.1),
		"no entra entre los dos margenes",
	)
	assert_true(Balance.update_grounded(CONFIG, true, enter + 0.1), "pero si ya estaba, sigue")
	assert_false(
		Balance.update_grounded(CONFIG, true, exit + 0.1),
		"sale por encima del margen de salida",
	)
	assert_false(Balance.update_grounded(CONFIG, true, Balance.NO_GROUND), "sin suelo al alcance")
