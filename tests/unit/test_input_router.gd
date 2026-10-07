extends GutTest
## InputRouter: que dispositivo maneja a cada jugador local, que player_id le toca segun el registro
## y la lectura de todos los dispositivos una vez por tick.

const HOST: int = 1
const REMOTE: int = 77
const PAD_A: int = 6
const PAD_B: int = 7

var _router: InputRouter = null
var _tick: int = 0


func before_each() -> void:
	PlayerRegistry.host_clear()
	_router = InputRouter.new()
	add_child_autofree(_router)
	_router.set_physics_process(false)
	_tick = 0


func after_each() -> void:
	for key: Key in [KEY_W, KEY_UP, KEY_D, KEY_SPACE]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_A)
	DebugInput.release_joy(PAD_B)
	PlayerRegistry.host_clear()


func test_starts_with_nobody_bound() -> void:
	assert_eq(_router.describe(), "0:- 1:- 2:- 3:-")
	assert_eq(_router.get_free_index(), 0)
	assert_null(_router.get_input(0))
	assert_eq(_router.get_device_kind(0), InputRouter.DeviceKind.NONE)


func test_binds_two_keyboards_and_two_pads() -> void:
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.KB1))
	assert_true(_router.bind_device(1, InputRouter.DeviceKind.KB2))
	assert_true(_router.bind_device(2, InputRouter.DeviceKind.PAD, PAD_A))
	assert_true(_router.bind_device(3, InputRouter.DeviceKind.PAD, PAD_B))
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:PAD6 3:PAD7")
	assert_eq(_router.get_free_index(), InputRouter.NO_INDEX)
	assert_eq(_router.find_device(InputRouter.DeviceKind.PAD, PAD_B), 3)
	assert_eq(_router.get_device_kind(2), InputRouter.DeviceKind.PAD)
	assert_eq(_router.get_device_id(2), PAD_A)
	var inputs: Array[PlayerInput] = []
	for local_index: int in InputRouter.MAX_LOCAL_PLAYERS:
		assert_false(inputs.has(_router.get_input(local_index)), "cada jugador tiene su entrada")
		inputs.append(_router.get_input(local_index))


func test_a_device_drives_only_one_player() -> void:
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.KB1))
	assert_false(_router.bind_device(1, InputRouter.DeviceKind.KB1), "KB1 ya esta en uso")
	assert_true(_router.bind_device(1, InputRouter.DeviceKind.PAD, PAD_A))
	assert_false(
		_router.bind_device(2, InputRouter.DeviceKind.PAD, PAD_A),
		"ese mando ya esta en uso",
	)
	assert_true(_router.bind_device(2, InputRouter.DeviceKind.PAD, PAD_B), "otro mando si")
	assert_eq(_router.describe(), "0:KB1 1:PAD6 2:PAD7 3:-")


func test_rejects_taken_and_invalid_indexes() -> void:
	assert_true(_router.bind_device(1, InputRouter.DeviceKind.KB1))
	assert_false(_router.bind_device(1, InputRouter.DeviceKind.KB2), "indice ocupado")
	assert_false(_router.bind_device(-1, InputRouter.DeviceKind.KB2))
	assert_false(_router.bind_device(InputRouter.MAX_LOCAL_PLAYERS, InputRouter.DeviceKind.KB2))
	assert_false(_router.bind_device(2, InputRouter.DeviceKind.NONE))
	assert_false(
		_router.bind_device(2, InputRouter.DeviceKind.SCRIPT),
		"un guion va por bind_script",
	)
	assert_eq(_router.describe(), "0:- 1:KB1 2:- 3:-")


func test_at_most_two_keyboard_players() -> void:
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.KB1))
	assert_true(_router.bind_device(1, InputRouter.DeviceKind.KB2))
	assert_false(_router.bind_device(2, InputRouter.DeviceKind.KB1))
	assert_false(_router.bind_device(2, InputRouter.DeviceKind.KB2))
	assert_eq(_router.get_bound_indexes().size(), 2)


func test_unbind_frees_the_index_and_the_device() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_router.bind_device(1, InputRouter.DeviceKind.PAD, PAD_A)
	_router.unbind(0)
	assert_false(_router.is_bound(0))
	assert_eq(_router.get_free_index(), 0)
	assert_eq(_router.find_device(InputRouter.DeviceKind.KB1), InputRouter.NO_INDEX)
	assert_true(_router.bind_device(0, InputRouter.DeviceKind.KB1), "KB1 vuelve a estar libre")
	_router.unbind_all()
	assert_eq(_router.describe(), "0:- 1:- 2:- 3:-")


func test_each_jump_press_is_just_pressed_for_one_tick_on_its_own_player_only() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_router.bind_device(1, InputRouter.DeviceKind.KB2)
	_router.bind_device(2, InputRouter.DeviceKind.PAD, PAD_A)
	_router.bind_device(3, InputRouter.DeviceKind.PAD, PAD_B)
	# Cada dispositivo pulsa saltar en un tick distinto y lo mantiene 5 ticks.
	var press_at: PackedInt32Array = [2, 9, 16, 23]
	var pressed_ticks: Array[Array] = [[], [], [], []]
	for tick: int in range(1, 32):
		for device: int in InputRouter.MAX_LOCAL_PLAYERS:
			if tick == press_at[device]:
				_set_jump(device, true)
			elif tick == press_at[device] + 5:
				_set_jump(device, false)
		_router.poll_tick(tick)
		for local_index: int in InputRouter.MAX_LOCAL_PLAYERS:
			if _router.get_input(local_index).just_pressed(&"jump"):
				pressed_ticks[local_index].append(tick)
	for local_index: int in InputRouter.MAX_LOCAL_PLAYERS:
		assert_eq(pressed_ticks[local_index], [press_at[local_index]], "jugador %d" % local_index)


func test_unbound_devices_reach_nobody() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	DebugInput.simulate_key(KEY_UP, true)
	DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_A, true)
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, 1.0)
	_router.poll_tick(1)
	assert_eq(_router.get_input(0).to_bits(), 0)
	assert_eq(_router.get_input(0).move, Vector2.ZERO)


func test_script_binding_follows_its_script_by_tick() -> void:
	var provider: ScriptInputProvider = ScriptInputProvider.new()
	provider.move(2, Vector2.RIGHT).tap(3, &"attack")
	assert_true(_router.bind_script(1, provider))
	assert_false(_router.bind_script(1, ScriptInputProvider.new()), "indice ocupado")
	assert_false(_router.bind_script(2, null))
	assert_eq(_router.describe(), "0:- 1:SCRIPT 2:- 3:-")
	_router.poll_tick(1)
	assert_eq(_router.get_input(1).move, Vector2.ZERO)
	_router.poll_tick(2)
	assert_eq(_router.get_input(1).move, Vector2.RIGHT)
	_router.poll_tick(3)
	assert_true(_router.get_input(1).just_pressed(&"attack"))
	_router.poll_tick(4)
	assert_false(_router.get_input(1).is_held(&"attack"))


func test_player_id_comes_from_the_registry_by_local_index() -> void:
	_router.bind_device(0, InputRouter.DeviceKind.KB1)
	_router.bind_device(2, InputRouter.DeviceKind.PAD, PAD_A)
	assert_eq(
		_router.get_input(2).player_id,
		PlayerRegistry.NO_PLAYER,
		"aun no esta en el registro",
	)
	# Un jugador de otro PC ocupa el player_id 0: el indice local 2 de este PC sera el player_id 1.
	assert_eq(PlayerRegistry.host_add_player(REMOTE, 0, 0), 0)
	assert_eq(PlayerRegistry.host_add_player(HOST, 2, 0), 1)
	assert_eq(PlayerRegistry.host_add_player(HOST, 0, 0), 2)
	assert_eq(_router.get_input(2).player_id, 1)
	assert_eq(_router.get_input(0).player_id, 2)
	assert_same(_router.get_player_input(1), _router.get_input(2))
	assert_same(_router.get_player_input(2), _router.get_input(0))
	assert_null(_router.get_player_input(0), "el jugador de otro PC no tiene entrada aqui")
	assert_null(_router.get_player_input(3), "hueco vacio")
	PlayerRegistry.host_remove_player(1)
	assert_eq(_router.get_input(2).player_id, PlayerRegistry.NO_PLAYER, "al salir del registro")
	assert_true(_router.is_bound(2), "el enlace con el dispositivo sigue")


func test_local_player_without_device_has_no_input() -> void:
	assert_eq(PlayerRegistry.host_add_player(HOST, 1, 0), 0)
	assert_null(_router.get_player_input(0))


func test_binding_after_joining_takes_the_player_id_at_once() -> void:
	assert_eq(PlayerRegistry.host_add_player(HOST, 3, 0), 0)
	_router.bind_device(3, InputRouter.DeviceKind.KB2)
	assert_eq(_router.get_input(3).player_id, 0)


func test_reset_player_uses_the_registry() -> void:
	_router.bind_device(1, InputRouter.DeviceKind.KB1)
	PlayerRegistry.host_add_player(HOST, 1, 0)
	DebugInput.simulate_key(KEY_D, true)
	DebugInput.simulate_key(KEY_SPACE, true)
	_router.poll_tick(1)
	assert_true(_router.get_input(1).is_held(&"jump"))
	_router.reset_player(0)
	assert_eq(_router.get_input(1).to_bits(), 0)
	_router.poll_tick(2)
	assert_false(_router.get_input(1).is_held(&"jump"), "no cuenta hasta soltarlo")


func test_remembers_the_device_of_keyboard_events() -> void:
	assert_eq(_router.get_keyboard_device(), InputRouter.NO_DEVICE)
	DebugInput.simulate_key(KEY_D, true)
	assert_eq(_router.get_keyboard_device(), InputEvent.DEVICE_ID_KEYBOARD, "16 en Godot 4.7")


func _set_jump(device: int, pressed: bool) -> void:
	match device:
		0:
			DebugInput.simulate_key(KEY_W, pressed)
		1:
			DebugInput.simulate_key(KEY_UP, pressed)
		2:
			DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_A, pressed)
		3:
			DebugInput.simulate_joy_button(PAD_B, JOY_BUTTON_A, pressed)
