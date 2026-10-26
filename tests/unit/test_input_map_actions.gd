extends GutTest
## Las acciones del teclado viven en el Input Map (project.godot, seccion [input]): existen todas,
## tienen las teclas por defecto de KeyboardInputProvider y el proveedor lee esas mismas teclas.
## Si alguien cambia una tecla en Project Settings > Input Map, este test avisa de que las
## constantes, la pantalla de controles y la documentacion ya no dicen lo mismo.

const LAYOUTS: Array[KeyboardInputProvider.Layout] = [
	KeyboardInputProvider.Layout.KB1,
	KeyboardInputProvider.Layout.KB2,
]


func _default_move_keys(layout: KeyboardInputProvider.Layout) -> Array[Key]:
	if layout == KeyboardInputProvider.Layout.KB1:
		return KeyboardInputProvider.KB1_MOVE_KEYS
	return KeyboardInputProvider.KB2_MOVE_KEYS


func _default_button_keys(layout: KeyboardInputProvider.Layout) -> Dictionary[StringName, Array]:
	if layout == KeyboardInputProvider.Layout.KB1:
		return KeyboardInputProvider.KB1_BUTTON_KEYS
	return KeyboardInputProvider.KB2_BUTTON_KEYS


func _all_names() -> Array[StringName]:
	var names: Array[StringName] = []
	names.append_array(KeyboardInputProvider.MOVE_ACTIONS)
	names.append_array(PlayerInput.BUTTONS)
	return names


func test_every_keyboard_action_is_declared_in_project_settings() -> void:
	for layout: KeyboardInputProvider.Layout in LAYOUTS:
		for name: StringName in _all_names():
			var action: StringName = KeyboardInputProvider.get_action_name(layout, name)
			assert_true(InputMap.has_action(action), "falta %s en el Input Map" % action)
			assert_true(
				ProjectSettings.has_setting("input/%s" % action),
				"%s no esta en project.godot" % action,
			)
			assert_false(
				InputMap.action_get_events(action).is_empty(),
				"%s no tiene ninguna tecla ni boton" % action,
			)


func test_action_names_follow_the_layout_prefix() -> void:
	var kb1: KeyboardInputProvider.Layout = KeyboardInputProvider.Layout.KB1
	var kb2: KeyboardInputProvider.Layout = KeyboardInputProvider.Layout.KB2
	assert_eq(KeyboardInputProvider.get_action_name(kb1, &"jump"), &"kb1_jump")
	assert_eq(KeyboardInputProvider.get_action_name(kb2, &"move_left"), &"kb2_move_left")


func test_move_actions_have_the_default_keys() -> void:
	for layout: KeyboardInputProvider.Layout in LAYOUTS:
		var defaults: Array[Key] = _default_move_keys(layout)
		for index: int in KeyboardInputProvider.MOVE_ACTIONS.size():
			var direction: StringName = KeyboardInputProvider.MOVE_ACTIONS[index]
			var keys: Array[Key] = KeyboardInputProvider.get_action_keys(layout, direction)
			assert_eq(keys, [defaults[index]] as Array[Key], String(direction))


func test_button_actions_have_the_default_keys_in_order() -> void:
	for layout: KeyboardInputProvider.Layout in LAYOUTS:
		var defaults: Dictionary[StringName, Array] = _default_button_keys(layout)
		for button: StringName in PlayerInput.BUTTONS:
			var keys: Array[Key] = KeyboardInputProvider.get_action_keys(layout, button)
			var expected: Array[Key] = []
			for key: Key in defaults[button]:
				expected.append(key)
			assert_eq(keys, expected, String(KeyboardInputProvider.get_action_name(layout, button)))


func test_mouse_buttons_are_only_on_kb1_attack_and_block() -> void:
	var kb1: KeyboardInputProvider.Layout = KeyboardInputProvider.Layout.KB1
	var kb2: KeyboardInputProvider.Layout = KeyboardInputProvider.Layout.KB2
	for button: StringName in PlayerInput.BUTTONS:
		var kb1_mouse: Array[MouseButton] = KeyboardInputProvider.get_action_mouse_buttons(
			kb1,
			button,
		)
		if KeyboardInputProvider.KB1_BUTTON_MOUSE.has(button):
			assert_eq(
				kb1_mouse,
				[KeyboardInputProvider.KB1_BUTTON_MOUSE[button]] as Array[MouseButton],
				String(button),
			)
		else:
			assert_true(kb1_mouse.is_empty(), String(button))
		assert_true(
			KeyboardInputProvider.get_action_mouse_buttons(kb2, button).is_empty(),
			"kb2 no usa el raton: %s" % button,
		)


func test_providers_read_the_input_map() -> void:
	var kb1: KeyboardInputProvider = KeyboardInputProvider.new(KeyboardInputProvider.Layout.KB1)
	var kb2: KeyboardInputProvider = KeyboardInputProvider.new(KeyboardInputProvider.Layout.KB2)
	assert_true(kb1.uses_mouse())
	assert_false(kb2.uses_mouse())


func test_the_two_layouts_never_share_a_key() -> void:
	var kb1_keys: Array[Key] = []
	for name: StringName in _all_names():
		kb1_keys.append_array(
			KeyboardInputProvider.get_action_keys(KeyboardInputProvider.Layout.KB1, name)
		)
	for name: StringName in _all_names():
		for key: Key in KeyboardInputProvider.get_action_keys(
			KeyboardInputProvider.Layout.KB2,
			name,
		):
			assert_false(kb1_keys.has(key), "tecla compartida en %s" % name)
