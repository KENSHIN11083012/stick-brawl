extends GutTest
## La maquina de estados del escudo (ShieldController) y sus numeros (ShieldData): cuando se
## levanta, cuanto dura, cuando se baja y el cooldown.

var _controller: ShieldController
var _input: PlayerInput
var _data: ShieldData


func before_each() -> void:
	_data = ContentDB.get_shield()
	_controller = ShieldController.new()
	_controller.setup(_data)
	_input = PlayerInput.new()

# --- Datos ---


func test_shield_numbers_are_the_documented_defaults() -> void:
	assert_eq(_data.raise_ticks, 2)
	assert_eq(_data.max_hold_ticks, 120, "1.0 s")
	assert_eq(_data.cooldown_ticks, 120, "1.0 s")
	assert_eq(_data.attacker_lockout_ticks, 60, "0.5 s (plan 5.4)")
	assert_eq(_data.get_attacker_lockout_ms(), 500)
	assert_almost_eq(_data.cover_degrees, 100.0, 0.001)
	assert_eq(_data.validate().size(), 0)
	assert_eq(ContentDB.validate().size(), 0, "ContentDB tambien lo comprueba")


func test_a_shield_file_with_missing_numbers_does_not_validate() -> void:
	var empty: ShieldData = ShieldData.new()
	assert_gt(empty.validate().size(), 0, "todo a cero no es un escudo")
	var odd: ShieldData = ShieldData.new()
	odd.raise_ticks = 10
	odd.max_hold_ticks = 5
	odd.cooldown_ticks = -1
	odd.attacker_lockout_ticks = 99999
	odd.cover_degrees = 200.0
	assert_eq(odd.validate().size(), 4)


func test_cover_is_an_arc_on_each_side_of_the_direction() -> void:
	assert_true(_data.covers(Vector2.RIGHT, Vector2(50.0, 0.0)), "de frente")
	assert_true(_data.covers(Vector2.RIGHT, Vector2(0.0, -50.0)), "a 90 grados")
	assert_true(_data.covers(Vector2.RIGHT, Vector2.from_angle(deg_to_rad(99.0))), "a 99")
	assert_false(_data.covers(Vector2.RIGHT, Vector2.from_angle(deg_to_rad(101.0))), "a 101")
	assert_false(_data.covers(Vector2.RIGHT, Vector2.from_angle(deg_to_rad(-101.0))))
	assert_false(_data.covers(Vector2.RIGHT, Vector2(-50.0, 0.0)), "por la espalda")
	assert_true(_data.covers(Vector2.UP, Vector2(-3.0, -40.0)), "escudo hacia arriba")
	assert_true(_data.covers(Vector2.RIGHT, Vector2.ZERO), "encima: no hay 'detras'")

# --- Levantar ---


func test_starts_down_and_nothing_happens_without_pressing() -> void:
	_idle(50)
	assert_eq(_controller.state, ShieldController.State.DOWN)
	assert_false(_controller.is_active())
	assert_false(_controller.is_up())
	assert_eq(_controller.raise_count, 0)
	assert_eq(_controller.get_time_left_ratio(), 0.0)


func test_pressing_raises_it_and_it_protects_after_the_raise_ticks() -> void:
	_tick(true)
	assert_eq(_controller.state, ShieldController.State.RAISING, "ya se ve")
	assert_true(_controller.is_active())
	assert_false(_controller.is_up(), "aun no protege")
	_tick(true)
	assert_false(_controller.is_up(), "1 tick: todavia no")
	_tick(true)
	assert_true(_controller.is_up(), "a los 2 ticks protege")
	assert_eq(_controller.raise_count, 1)


func test_it_stays_up_while_held_and_drops_on_release() -> void:
	_hold(50)
	assert_true(_controller.is_up())
	_tick(false)
	assert_false(_controller.is_active(), "al soltar se baja en ese tick")
	assert_eq(_controller.drop_count, 1)
	assert_eq(_controller.get_cooldown_left(), _data.cooldown_ticks)


func test_it_drops_by_itself_at_max_hold() -> void:
	var active_ticks: int = 0
	for tick: int in 300:
		_tick(true)
		active_ticks += int(_controller.is_active())
	assert_eq(active_ticks, _data.max_hold_ticks, "levantado 120 ticks, contando el de pulsar")
	assert_eq(_controller.raise_count, 1, "seguir manteniendo no lo levanta otra vez")
	assert_eq(_controller.drop_count, 1)


func test_time_left_goes_from_one_to_zero() -> void:
	_tick(true)
	assert_almost_eq(_controller.get_time_left_ratio(), 1.0, 0.001)
	_hold(59)
	assert_almost_eq(_controller.get_time_left_ratio(), 1.0 - 59.0 / 120.0, 0.001)
	_hold(60)
	assert_almost_eq(_controller.get_time_left_ratio(), 1.0 - 119.0 / 120.0, 0.001)
	_tick(true)
	assert_eq(_controller.get_time_left_ratio(), 0.0, "agotado y bajado")

# --- Cooldown ---


func test_cooldown_counts_from_the_drop() -> void:
	_hold(10)
	_tick(false)
	# Machacando el boton (cada pulsacion es nueva): no se levanta hasta 120 ticks despues de bajarse.
	var ticks: int = 0
	while not _controller.is_active() and ticks < 500:
		ticks += 1
		_tick(ticks % 2 == 1)
	assert_between(ticks, _data.cooldown_ticks, _data.cooldown_ticks + 1)
	assert_eq(_controller.raise_count, 2)


func test_cooldown_also_follows_a_shield_that_ran_out() -> void:
	_hold(_data.max_hold_ticks + 1)
	assert_false(_controller.is_active())
	assert_eq(_controller.get_cooldown_left(), _data.cooldown_ticks, "empezo al agotarse")
	_tick(false)
	var ticks: int = 1
	while not _controller.is_active() and ticks < 500:
		ticks += 1
		_tick(ticks % 2 == 0)
	assert_between(ticks, _data.cooldown_ticks, _data.cooldown_ticks + 1)


func test_a_press_during_cooldown_is_not_saved_for_later() -> void:
	_hold(10)
	_tick(false)
	_idle(20)
	# Pulsa en pleno cooldown y lo mantiene hasta mucho despues de que acabe.
	_hold(_data.cooldown_ticks + 100)
	assert_false(_controller.is_active(), "mantenerlo no lo levanta al acabar el cooldown")
	assert_eq(_controller.get_cooldown_left(), 0)
	_tick(false)
	_tick(true)
	assert_true(_controller.is_active(), "hay que volver a pulsar")

# --- Bloqueado (aturdido o atacando) ---


func test_cannot_raise_while_blocked() -> void:
	for tick: int in 10:
		_tick(tick % 2 == 0, true)
	assert_false(_controller.is_active())
	assert_eq(_controller.raise_count, 0)
	assert_eq(_controller.get_cooldown_left(), 0, "no levantarlo no gasta cooldown")


func test_a_press_made_while_blocked_does_not_raise_it_afterwards() -> void:
	_tick(true, true)
	_tick(true, true)
	_hold(10)
	assert_false(_controller.is_active(), "la pulsacion fue con el escudo bloqueado")
	_tick(false)
	_tick(true)
	assert_true(_controller.is_active())


func test_being_blocked_drops_it_and_starts_the_cooldown() -> void:
	_hold(20)
	assert_true(_controller.is_up())
	_tick(true, true)
	assert_false(_controller.is_active(), "aturdido: se baja")
	assert_eq(_controller.drop_count, 1)
	assert_eq(_controller.get_cooldown_left(), _data.cooldown_ticks)


func test_no_input_does_nothing() -> void:
	_controller.update(null, false)
	assert_false(_controller.is_active())
	_hold(5)
	_controller.update(null, false)
	assert_false(_controller.is_active(), "sin nadie al mando, el boton esta suelto")


func test_drop_on_a_lowered_shield_does_nothing() -> void:
	_controller.drop()
	assert_eq(_controller.drop_count, 0)
	assert_eq(_controller.get_cooldown_left(), 0)


## Un tick con el boton de bloquear pulsado o suelto.
func _tick(held: bool, blocked: bool = false) -> void:
	_input.end_tick()
	_input.set_held(&"block", held)
	_controller.update(_input, blocked)


func _hold(ticks: int) -> void:
	for tick: int in ticks:
		_tick(true)


func _idle(ticks: int) -> void:
	for tick: int in ticks:
		_tick(false)
