extends GutTest

var _input: PlayerInput


func before_each() -> void:
	_input = PlayerInput.new()


func test_just_pressed_lasts_exactly_one_tick() -> void:
	_input.set_held(&"jump", true)
	assert_true(_input.just_pressed(&"jump"), "tick en que se pulsa")
	assert_true(_input.is_held(&"jump"))
	_input.end_tick()
	assert_false(_input.just_pressed(&"jump"), "tick siguiente con el boton mantenido")
	assert_true(_input.is_held(&"jump"), "sigue mantenido")


func test_just_released_lasts_exactly_one_tick() -> void:
	_input.set_held(&"attack", true)
	_input.end_tick()
	_input.set_held(&"attack", false)
	assert_true(_input.just_released(&"attack"), "tick en que se suelta")
	_input.end_tick()
	assert_false(_input.just_released(&"attack"), "tick siguiente")


func test_buttons_are_independent() -> void:
	_input.set_held(&"block", true)
	assert_false(_input.is_held(&"jump"))
	assert_false(_input.just_pressed(&"ability"))
	assert_true(_input.just_pressed(&"block"))


func test_clear_resets_everything_without_release_events() -> void:
	_input.move = Vector2(1.0, -1.0)
	_input.aim = Vector2.LEFT
	_input.set_held(&"jump", true)
	_input.set_held(&"throw", true)
	_input.end_tick()
	_input.clear()
	assert_eq(_input.move, Vector2.ZERO)
	assert_eq(_input.aim, Vector2.ZERO)
	assert_eq(_input.to_bits(), 0)
	for button: StringName in PlayerInput.BUTTONS:
		assert_false(_input.is_held(button), "%s suelto" % button)
		assert_false(_input.just_released(button), "%s sin evento de soltar" % button)


func test_bits_round_trip_for_every_combination() -> void:
	var combinations: int = 1 << PlayerInput.BUTTONS.size()
	for bits: int in combinations:
		var source: PlayerInput = PlayerInput.new()
		for index: int in PlayerInput.BUTTONS.size():
			source.set_held(PlayerInput.BUTTONS[index], (bits & (1 << index)) != 0)
		assert_eq(source.to_bits(), bits, "empaqueta %d" % bits)
		var copy: PlayerInput = PlayerInput.new()
		copy.set_bits(source.to_bits())
		for button: StringName in PlayerInput.BUTTONS:
			assert_eq(
				copy.is_held(button),
				source.is_held(button),
				"%s con bits %d" % [button, bits],
			)


func test_set_bits_ignores_bits_beyond_known_buttons() -> void:
	_input.set_bits(0xFF)
	assert_eq(_input.to_bits(), (1 << PlayerInput.BUTTONS.size()) - 1)


func test_script_provider_applies_events_at_their_tick() -> void:
	var provider: ScriptInputProvider = ScriptInputProvider.new()
	provider.move(3, Vector2.RIGHT).tap(5, &"jump").move(8, Vector2.ZERO)
	var pressed_ticks: Array[int] = []
	var move_x_by_tick: Dictionary[int, float] = { }
	for tick: int in range(1, 11):
		provider.poll(_input, tick)
		if _input.just_pressed(&"jump"):
			pressed_ticks.append(tick)
		move_x_by_tick[tick] = _input.move.x
		_input.end_tick()
	assert_eq(pressed_ticks.size(), 1, "el toque dispara 'recien pulsado' en un solo tick")
	assert_eq(pressed_ticks[0], 5)
	assert_eq(move_x_by_tick[2], 0.0, "antes del evento")
	assert_eq(move_x_by_tick[3], 1.0, "en el tick del evento")
	assert_eq(move_x_by_tick[7], 1.0, "el estado persiste")
	assert_eq(move_x_by_tick[8], 0.0, "hasta el siguiente evento")
	assert_false(_input.is_held(&"jump"), "el toque suelta al tick siguiente")
	assert_eq(provider.last_tick(), 8)


func test_script_provider_holds_button_for_requested_ticks() -> void:
	var provider: ScriptInputProvider = ScriptInputProvider.new()
	provider.tap(2, &"attack", 36)
	var held_ticks: int = 0
	var released_at: int = -1
	for tick: int in range(1, 50):
		provider.poll(_input, tick)
		if _input.is_held(&"attack"):
			held_ticks += 1
		if _input.just_released(&"attack"):
			released_at = tick
		_input.end_tick()
	assert_eq(held_ticks, 36)
	assert_eq(released_at, 38)


func test_script_provider_accepts_events_added_out_of_order() -> void:
	var provider: ScriptInputProvider = ScriptInputProvider.new()
	provider.move(6, Vector2.LEFT).move(2, Vector2.RIGHT)
	provider.poll(_input, 2)
	assert_eq(_input.move, Vector2.RIGHT)
	provider.poll(_input, 6)
	assert_eq(_input.move, Vector2.LEFT)


func test_script_provider_catches_up_when_ticks_are_skipped() -> void:
	var provider: ScriptInputProvider = ScriptInputProvider.new()
	provider.press(2, &"block").move(3, Vector2.DOWN)
	provider.poll(_input, 10)
	assert_true(_input.is_held(&"block"))
	assert_eq(_input.move, Vector2.DOWN)
