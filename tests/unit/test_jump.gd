extends GutTest

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")

var _jump: Jump
var _input: PlayerInput


func before_each() -> void:
	_jump = Jump.new()
	_input = PlayerInput.new()


func test_pressing_on_the_ground_jumps_once() -> void:
	assert_eq(_tick(true, true), Jump.Action.GROUND_JUMP)
	# El boton sigue pulsado y la deteccion de suelo tarda en apagarse: no debe repetir.
	for i: int in 6:
		assert_eq(_tick(true, false, true), Jump.Action.NONE, "tick %d tras el salto" % i)


func test_nothing_happens_without_pressing() -> void:
	for i: int in 30:
		assert_eq(_tick(true, false), Jump.Action.NONE)


func test_coyote_allows_a_ground_jump_shortly_after_leaving_a_ledge() -> void:
	_tick(true, false)
	for i: int in CONFIG.coyote_ticks - 1:
		_tick(false, false)
	assert_eq(_tick(false, true), Jump.Action.GROUND_JUMP, "dentro del margen")
	assert_eq(_jump.get_air_jumps_left(), CONFIG.air_jumps, "y conserva el salto aereo")


func test_after_the_coyote_window_the_press_is_an_air_jump() -> void:
	_tick(true, false)
	for i: int in CONFIG.coyote_ticks + 3:
		_tick(false, false)
	assert_eq(_tick(false, true), Jump.Action.AIR_JUMP)
	assert_eq(_jump.get_air_jumps_left(), CONFIG.air_jumps - 1)


func test_air_jumps_are_limited_per_flight_and_refill_on_landing() -> void:
	_tick(true, true)
	_fly(20)
	for i: int in CONFIG.air_jumps:
		assert_eq(_tick(false, true), Jump.Action.AIR_JUMP, "salto aereo %d" % (i + 1))
		_fly(3)
	assert_eq(_tick(false, true), Jump.Action.NONE, "ya no quedan")
	_fly(CONFIG.jump_buffer_ticks + 2)
	_tick(true, false)
	_tick(true, true)
	_fly(20)
	assert_eq(_tick(false, true), Jump.Action.AIR_JUMP, "tras aterrizar vuelve a tenerlo")


func test_buffered_press_jumps_on_landing() -> void:
	_spend_air_jumps()
	assert_eq(_tick(false, true), Jump.Action.NONE, "en el aire y sin saltos aereos")
	for i: int in CONFIG.jump_buffer_ticks - 2:
		assert_eq(_tick(false, false), Jump.Action.NONE)
	assert_eq(_tick(true, false), Jump.Action.GROUND_JUMP, "aterriza dentro del margen")


func test_buffered_press_expires() -> void:
	_spend_air_jumps()
	_tick(false, true)
	for i: int in CONFIG.jump_buffer_ticks + 2:
		_tick(false, false)
	assert_eq(_tick(true, false), Jump.Action.NONE, "aterriza demasiado tarde")


func test_down_plus_jump_drops_through_a_oneway_platform() -> void:
	_input.move = Vector2.DOWN
	assert_eq(_tick(true, true, false, true), Jump.Action.DROP)


func test_down_plus_jump_on_solid_ground_is_a_normal_jump() -> void:
	_input.move = Vector2.DOWN
	assert_eq(_tick(true, true, false, false), Jump.Action.GROUND_JUMP)


func test_no_coyote_jump_right_after_dropping() -> void:
	_input.move = Vector2.DOWN
	_tick(true, true, false, true)
	_input.move = Vector2.ZERO
	_fly(4)
	assert_eq(
		_tick(false, true),
		Jump.Action.AIR_JUMP,
		"tras bajar, la pulsacion es un salto aereo",
	)


## Avanza un tick. `press`: el boton pasa a pulsado en este tick. `hold`: sigue pulsado de antes.
func _tick(grounded: bool, press: bool, hold: bool = false, on_oneway: bool = false) -> Jump.Action:
	_input.end_tick()
	_input.set_held(&"jump", press or hold)
	return _jump.update(CONFIG, _input, grounded, on_oneway)


func _fly(ticks: int) -> void:
	for i: int in ticks:
		_tick(false, false)


## Salta y gasta todos los saltos aereos, dejando el boton suelto y el buffer vacio.
func _spend_air_jumps() -> void:
	_tick(true, true)
	_fly(20)
	for i: int in CONFIG.air_jumps:
		_tick(false, true)
		_fly(3)
	_fly(CONFIG.jump_buffer_ticks + 2)
