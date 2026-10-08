extends GutTest
## DeviceJoin en partida local, donde este proceso hace de host: dispositivos simulados que pulsan
## unirse y salir, un mando que se desconecta y un host sin hueco. Los jugadores de otros PCs se
## simulan dando de alta en el registro jugadores de otro peer.

const HOST: int = 1
const REMOTE: int = 77
const PAD_A: int = 6
const PAD_B: int = 7
const PAD_C: int = 8
const KEYS: Array[Key] = [
	KEY_SPACE,
	KEY_F,
	KEY_ENTER,
	KEY_KP_ENTER,
	KEY_ESCAPE,
	KEY_BACKSPACE,
	KEY_W,
	KEY_D,
	KEY_A,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_F5,
]

var _router: InputRouter = null
var _join: DeviceJoin = null
var _refused: PackedStringArray = PackedStringArray()
var _starts: int = 0
var _backs: PackedStringArray = PackedStringArray()


func before_each() -> void:
	PlayerRegistry.host_clear()
	_router = InputRouter.new()
	add_child_autofree(_router)
	_router.set_physics_process(false)
	_join = DeviceJoin.new()
	_join.router = _router
	add_child_autofree(_join)
	# Los ticks los marca cada test.
	_join.set_physics_process(false)
	_join.join_enabled = true
	_join.join_refused.connect(_on_refused)
	_join.start_pressed.connect(_on_start)
	_join.back_pressed.connect(_on_back)
	_refused.clear()
	_starts = 0
	_backs.clear()


func after_each() -> void:
	for key: Key in KEYS:
		DebugInput.simulate_key(key, false)
	for pad: int in [PAD_A, PAD_B, PAD_C]:
		DebugInput.release_joy(pad)
	NetManager.mode = NetManager.Mode.OFFLINE
	PlayerRegistry.host_clear()


func test_pressing_join_adds_a_player_bound_to_that_device() -> void:
	_tap_pad(PAD_A, JOY_BUTTON_A)
	assert_eq(PlayerRegistry.get_player_count(), 0, "se atiende en el tick, no al llegar el boton")
	_join.process_tick()
	assert_eq(PlayerRegistry.describe(), "0:p1/0/c0 1:- 2:- 3:-")
	assert_eq(_router.describe(), "0:PAD6 1:- 2:- 3:-")
	assert_eq(_router.get_input(0).player_id, 0)
	assert_false(_join.is_pending(0), "en local la respuesta es inmediata")


func test_each_device_has_its_join_buttons() -> void:
	# F fue tecla de unirse de KB1 hasta que paso a ser "lanzar": ya no une.
	_tap_key(KEY_F)
	_join.process_tick()
	assert_eq(_router.describe(), "0:- 1:- 2:- 3:-")
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:- 2:- 3:-")
	_tap_key(KEY_KP_ENTER)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:- 3:-")
	_tap_pad(PAD_B, JOY_BUTTON_START)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:PAD7 3:-")
	# Teclas y botones que no son de unirse no meten a nadie.
	_tap_key(KEY_D)
	_tap_pad(PAD_A, JOY_BUTTON_X)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 3)


func test_space_and_enter_also_join() -> void:
	_tap_key(KEY_ENTER)
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB2 1:KB1 2:- 3:-", "en el orden en que pulsaron")


func test_four_devices_get_player_ids_in_press_order_and_unique_colors() -> void:
	_tap_pad(PAD_B, JOY_BUTTON_A)
	_join.process_tick()
	_tap_key(KEY_ENTER)
	_join.process_tick()
	_tap_key(KEY_SPACE)
	_tap_pad(PAD_A, JOY_BUTTON_START)
	_join.process_tick()
	assert_eq(_router.describe(), "0:PAD7 1:KB2 2:KB1 3:PAD6")
	assert_eq(PlayerRegistry.describe(), "0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3")
	for local_index: int in InputRouter.MAX_LOCAL_PLAYERS:
		assert_eq(_router.get_input(local_index).player_id, local_index)


func test_join_is_ignored_while_join_mode_is_off() -> void:
	_join.join_enabled = false
	_tap_key(KEY_SPACE)
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	_join.join_enabled = true
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 0, "lo pulsado con el modo apagado no se guarda")
	assert_eq(_router.describe(), "0:- 1:- 2:- 3:-")


func test_pressing_join_twice_creates_one_player() -> void:
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_tap_pad(PAD_A, JOY_BUTTON_A)
	DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_START, true)
	_join.process_tick()
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 1)
	assert_eq(_router.describe(), "0:PAD6 1:- 2:- 3:-")
	# Las dos teclas de unirse de un teclado, a la vez.
	DebugInput.simulate_key(KEY_ENTER, true)
	DebugInput.simulate_key(KEY_KP_ENTER, true)
	_join.process_tick()
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 2)


func test_join_button_does_not_fire_as_a_jump() -> void:
	DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_A, true)
	_join.process_tick()
	var jumped: bool = false
	for tick: int in range(1, 6):
		_router.poll_tick(tick)
		jumped = jumped or _router.get_input(0).is_held(&"jump")
	assert_false(jumped, "A sigue pulsado desde que se unio: no cuenta")
	DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_A, false)
	_router.poll_tick(6)
	DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_A, true)
	_router.poll_tick(7)
	assert_true(_router.get_input(0).just_pressed(&"jump"), "la siguiente pulsacion ya salta")
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 1, "y no crea otro jugador")


func test_fifth_local_device_is_refused_and_stays_unassigned() -> void:
	_join_four()
	_tap_pad(PAD_C, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(" ".join(_refused), "PAD8")
	assert_eq(_router.find_device(InputRouter.DeviceKind.PAD, PAD_C), InputRouter.NO_INDEX)
	assert_eq(PlayerRegistry.describe(), "0:p1/0/c0 1:p1/1/c1 2:p1/2/c2 3:p1/3/c3")


func test_refused_device_joins_after_someone_leaves_and_gets_the_freed_slot() -> void:
	_join_four()
	_tap_pad(PAD_C, JOY_BUTTON_A)
	_join.process_tick()
	# KB2 (jugador 1) se va.
	_tap_key(KEY_BACKSPACE)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:- 2:PAD6 3:PAD7")
	assert_false(PlayerRegistry.is_joined(1))
	_tap_pad(PAD_C, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:PAD8 2:PAD6 3:PAD7")
	assert_eq(PlayerRegistry.find_player(HOST, 1), 1, "le toca el player_id que quedo libre")
	assert_eq(PlayerRegistry.get_color_id(1), 1, "y su color")
	assert_eq(_refused.size(), 1)


func test_host_without_room_denies_and_the_device_can_retry_later() -> void:
	# Tres jugadores de otro PC y uno de aqui: la tabla del host esta llena.
	for local_index: int in 3:
		PlayerRegistry.host_add_player(REMOTE, local_index, 0)
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 4)
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(" ".join(_refused), "PAD6", "el host no tiene hueco")
	assert_eq(_router.describe(), "0:KB1 1:- 2:- 3:-", "el mando vuelve a estar libre")
	assert_false(_join.is_pending(1))
	# Se va uno de los de fuera: ahora si.
	PlayerRegistry.host_remove_player(1)
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:PAD6 2:- 3:-")
	assert_eq(PlayerRegistry.find_player(HOST, 1), 1)
	assert_eq(_refused.size(), 1)


func test_leave_keys_remove_the_player_and_free_the_device() -> void:
	_join_four()
	_tap_key(KEY_ESCAPE)
	_join.process_tick()
	assert_eq(_router.describe(), "0:- 1:KB2 2:PAD6 3:PAD7")
	_tap_pad(PAD_A, JOY_BUTTON_BACK)
	_join.process_tick()
	assert_eq(_router.describe(), "0:- 1:KB2 2:- 3:PAD7")
	assert_eq(PlayerRegistry.describe(), "0:- 1:p1/1/c1 2:- 3:p1/3/c3")
	# El que salio puede volver: ocupa el primer hueco.
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:- 3:PAD7")


func test_leave_button_of_an_unassigned_device_does_nothing() -> void:
	_tap_key(KEY_SPACE)
	_join.process_tick()
	_tap_key(KEY_BACKSPACE)
	_tap_pad(PAD_A, JOY_BUTTON_BACK)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 1)


func test_holding_b_for_half_a_second_leaves() -> void:
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	# Un bloqueo corto no saca a nadie.
	DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_B, true)
	for tick: int in DeviceJoin.LEAVE_HOLD_TICKS - 1:
		_join.process_tick()
	DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_B, false)
	_join.process_tick()
	assert_true(PlayerRegistry.is_joined(0), "59 ticks no bastan")
	# Y la cuenta empieza de cero cada vez.
	DebugInput.simulate_joy_button(PAD_A, JOY_BUTTON_B, true)
	for tick: int in DeviceJoin.LEAVE_HOLD_TICKS - 1:
		_join.process_tick()
	assert_true(PlayerRegistry.is_joined(0))
	_join.process_tick()
	assert_false(PlayerRegistry.is_joined(0), "al tick 60 sale")
	assert_eq(_router.describe(), "0:- 1:- 2:- 3:-")


func test_pad_disconnect_frees_only_its_slot() -> void:
	_join_four()
	DebugInput.simulate_joy_connection(PAD_A, false)
	assert_true(PlayerRegistry.is_joined(2), "se atiende en el tick")
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:- 3:PAD7")
	assert_eq(PlayerRegistry.describe(), "0:p1/0/c0 1:p1/1/c1 2:- 3:p1/3/c3")
	# Reconectado, puede volver a unirse.
	DebugInput.simulate_joy_connection(PAD_A, true)
	_join.process_tick()
	assert_eq(PlayerRegistry.get_player_count(), 3, "conectarse no une a nadie")
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:PAD6 3:PAD7")


func test_pad_disconnect_counts_even_with_join_mode_off() -> void:
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_tap_key(KEY_SPACE)
	_join.process_tick()
	_join.join_enabled = false
	DebugInput.simulate_joy_connection(PAD_A, false)
	_tap_key(KEY_ESCAPE)
	_join.process_tick()
	assert_eq(_router.describe(), "0:- 1:KB1 2:- 3:-", "el mando sale; Esc con el modo apagado no")


func test_disconnect_of_an_unassigned_pad_changes_nothing() -> void:
	_tap_key(KEY_SPACE)
	_join.process_tick()
	DebugInput.simulate_joy_connection(PAD_B, false)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:- 2:- 3:-")
	assert_eq(PlayerRegistry.get_player_count(), 1)


func test_player_removed_by_the_host_frees_its_device() -> void:
	_join_four()
	PlayerRegistry.host_remove_player(3)
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:PAD6 3:-")
	PlayerRegistry.host_clear()
	assert_eq(_router.describe(), "0:- 1:- 2:- 3:-")


func test_join_device_skips_local_indexes_already_in_the_registry() -> void:
	# Un jugador local sin dispositivo (lo puso un guion) ocupa el indice local 0.
	PlayerRegistry.host_add_player(HOST, 0, 0)
	assert_true(_join.join_device(InputRouter.DeviceKind.KB1))
	assert_eq(_router.describe(), "0:- 1:KB1 2:- 3:-")
	assert_eq(_router.get_input(1).player_id, 1)
	assert_false(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 ya esta dentro")
	assert_eq(_refused.size(), 0)


func test_join_device_works_with_join_mode_off() -> void:
	_join.join_enabled = false
	assert_true(_join.join_device(InputRouter.DeviceKind.KB1))
	assert_eq(PlayerRegistry.describe(), "0:p1/0/c0 1:- 2:- 3:-")


func test_nobody_can_join_while_still_connecting() -> void:
	NetManager.mode = NetManager.Mode.CONNECTING
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_false(_join.join_device(InputRouter.DeviceKind.PAD, PAD_A))
	assert_eq(_router.describe(), "0:- 1:- 2:- 3:-", "nadie queda enlazado esperando para siempre")
	NetManager.mode = NetManager.Mode.OFFLINE
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:- 2:- 3:-")


func test_leave_device_removes_the_player_of_that_device() -> void:
	_join_four()
	_join.leave_device(InputRouter.DeviceKind.KB2)
	assert_eq(_router.describe(), "0:KB1 1:- 2:PAD6 3:PAD7")
	_join.leave_device(InputRouter.DeviceKind.PAD, PAD_C)
	assert_eq(PlayerRegistry.get_player_count(), 3)


func test_join_button_of_a_joined_device_toggles_ready() -> void:
	_tap_key(KEY_SPACE)
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(PlayerRegistry.describe_ready(), "0:no 1:no", "unirse no es estar listo")
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_eq(PlayerRegistry.describe_ready(), "0:si 1:no", "solo el suyo")
	_tap_pad(PAD_A, JOY_BUTTON_START)
	_join.process_tick()
	assert_eq(PlayerRegistry.describe_ready(), "0:si 1:si")
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_eq(PlayerRegistry.describe_ready(), "0:no 1:si", "pulsar otra vez lo desmarca")
	assert_eq(PlayerRegistry.get_player_count(), 2)


func test_ready_is_not_toggled_while_join_mode_is_off() -> void:
	_tap_key(KEY_SPACE)
	_join.process_tick()
	_join.join_enabled = false
	_tap_key(KEY_SPACE)
	_join.process_tick()
	assert_false(PlayerRegistry.is_ready(0))


func test_left_and_right_cycle_to_the_next_free_color() -> void:
	_tap_key(KEY_SPACE)
	_tap_key(KEY_ENTER)
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_join.process_tick()
	_poll_and_tick()
	assert_eq(PlayerRegistry.describe_colors(), "0:c0 1:c1 2:c2")
	# KB1 empuja a la derecha: el 1 y el 2 estan cogidos, le toca el 3.
	DebugInput.simulate_key(KEY_D, true)
	_poll_and_tick()
	assert_eq(PlayerRegistry.describe_colors(), "0:c3 1:c1 2:c2")
	# Mantenerlo no sigue cambiando.
	_poll_and_tick()
	_poll_and_tick()
	assert_eq(PlayerRegistry.describe_colors(), "0:c3 1:c1 2:c2")
	DebugInput.simulate_key(KEY_D, false)
	_poll_and_tick()
	# KB2 empuja a la izquierda: desde el 1, el 0 quedo libre.
	DebugInput.simulate_key(KEY_LEFT, true)
	_poll_and_tick()
	DebugInput.simulate_key(KEY_LEFT, false)
	_poll_and_tick()
	assert_eq(PlayerRegistry.describe_colors(), "0:c3 1:c0 2:c2")
	# El mando, con el stick: desde el 2 hacia la derecha el 3 esta cogido y el 0 tambien: el 1.
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, 1.0)
	_poll_and_tick()
	DebugInput.simulate_joy_axis(PAD_A, JOY_AXIS_LEFT_X, 0.0)
	_poll_and_tick()
	assert_eq(PlayerRegistry.describe_colors(), "0:c3 1:c0 2:c1")
	assert_eq(_colors_in_use(), 3, "nunca dos iguales")


func test_color_does_not_change_while_join_mode_is_off_or_with_four_players() -> void:
	_join_four()
	_poll_and_tick()
	DebugInput.simulate_key(KEY_D, true)
	_poll_and_tick()
	DebugInput.simulate_key(KEY_D, false)
	_poll_and_tick()
	assert_eq(PlayerRegistry.describe_colors(), "0:c0 1:c1 2:c2 3:c3", "no hay color libre")
	_join.leave_device(InputRouter.DeviceKind.PAD, PAD_B)
	_join.join_enabled = false
	DebugInput.simulate_key(KEY_D, true)
	_poll_and_tick()
	DebugInput.simulate_key(KEY_D, false)
	_poll_and_tick()
	assert_eq(PlayerRegistry.describe_colors(), "0:c0 1:c1 2:c2", "fuera del lobby no se cambia")


func test_a_direction_already_held_when_joining_does_not_change_the_color() -> void:
	DebugInput.simulate_key(KEY_D, true)
	_tap_key(KEY_SPACE)
	_join.process_tick()
	_poll_and_tick()
	_poll_and_tick()
	assert_eq(PlayerRegistry.get_color_id(0), 0)


func test_start_buttons_ask_to_start() -> void:
	_tap_key(KEY_F5)
	assert_eq(_starts, 0, "se atiende en el tick")
	_join.process_tick()
	assert_eq(_starts, 1)
	_tap_pad(PAD_A, JOY_BUTTON_Y)
	_join.process_tick()
	assert_eq(_starts, 2, "tambien la Y de un mando, aunque no maneje a nadie")
	_join.join_enabled = false
	_tap_key(KEY_F5)
	_join.process_tick()
	assert_eq(_starts, 2, "solo en el lobby")
	assert_eq(PlayerRegistry.get_player_count(), 0)


func test_leave_button_without_a_player_asks_to_go_back() -> void:
	_tap_key(KEY_ESCAPE)
	_join.process_tick()
	assert_eq(" ".join(_backs), "KB1")
	_tap_key(KEY_SPACE)
	_join.process_tick()
	_tap_key(KEY_ESCAPE)
	_join.process_tick()
	assert_eq(" ".join(_backs), "KB1", "con jugador, salir es dar de baja al jugador")
	assert_eq(PlayerRegistry.get_player_count(), 0)
	_tap_pad(PAD_A, JOY_BUTTON_BACK)
	_join.process_tick()
	assert_eq(" ".join(_backs), "KB1 PAD6")

# --- Ayudas ---


## Un tick completo: el router lee los dispositivos y DeviceJoin atiende lo pulsado.
func _poll_and_tick() -> void:
	_router.poll_tick(0)
	_join.process_tick()


func _colors_in_use() -> int:
	var seen: Dictionary[int, bool] = { }
	for player_id: int in PlayerRegistry.get_player_ids():
		seen[PlayerRegistry.get_color_id(player_id)] = true
	return seen.size()


func _on_start() -> void:
	_starts += 1


func _on_back(kind: InputRouter.DeviceKind, device_id: int) -> void:
	_backs.append(InputRouter.device_name(kind, device_id))


## KB1, KB2, mando A y mando B, en ese orden: jugadores 0 a 3.
func _join_four() -> void:
	_tap_key(KEY_SPACE)
	_tap_key(KEY_ENTER)
	_tap_pad(PAD_A, JOY_BUTTON_A)
	_tap_pad(PAD_B, JOY_BUTTON_A)
	_join.process_tick()
	assert_eq(_router.describe(), "0:KB1 1:KB2 2:PAD6 3:PAD7", "los cuatro dentro")


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key_tap(key)


func _tap_pad(device: int, button: JoyButton) -> void:
	DebugInput.simulate_joy_button_tap(device, button)


func _on_refused(kind: InputRouter.DeviceKind, device_id: int) -> void:
	_refused.append(InputRouter.device_name(kind, device_id))
