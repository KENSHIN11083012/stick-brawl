extends Scenario
## Capturas de las armas (para mirarlas con -Visual; sin ventana solo comprueba que la escena se
## monta). Partida local con dos jugadores de teclado (KB1 y KB2; ningun mando) en el nivel de
## prueba. El jugador 0 recibe un arma y hay otra posada en la plataforma alta de la derecha.
##   semilla 1   de cerca: el jugador con la pistola apuntando arriba a la derecha y, al fondo, la
##               pistola posada en la plataforma
##   semilla 2   de cerca: un disparo al otro jugador, con el trazo y el fogonazo congelados en su
##               primer frame (en el juego duran 80 y 50 ms)
##   semilla 3   lo mismo que la 1 con el encuadre de todo el nivel: como se lee a tamano de juego
##   semilla 4   de cerca: el jugador con la espada en alto y la lanza posada en la plataforma
##   semilla 5   de cerca: un lanzazo al otro jugador, a medio golpe; la espada en la plataforma
##   semilla 6   lo mismo que la 4 con el encuadre de todo el nivel
##   semilla 7   de cerca: un espadazo al otro jugador, a medio golpe; la lanza en la plataforma
## El escenario termina solo cuando la imagen esta lista; DebugHarness captura al terminar.

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const HOLDER_X: float = 120.0
const TARGET_X: float = 330.0
const FLOOR_HIP_Y: float = -56.0
const PLATFORM_WEAPON: Vector2 = Vector2(300.0, -200.0)
const HOLD_AIM: Vector2 = Vector2(0.72, -0.69)
const VIEW_HOLD: Rect2 = Rect2(-10.0, -300.0, 480.0, 270.0)
const VIEW_SHOT: Rect2 = Rect2(60.0, -230.0, 400.0, 225.0)
## Semilla 5: el otro jugador, al alcance de la lanza.
const THRUST_TARGET_X: float = 235.0
## Ticks desde el toque hasta que el lanzazo esta en sus ticks activos.
const THRUST_TICKS: int = 16
## Semilla 7: el otro jugador, al alcance de la espada, y los ticks hasta sus ticks activos.
const SLASH_TARGET_X: float = 200.0
const SLASH_TICKS: int = 17

var _main: Main = null
var _spawner: SpawnManager = null
var _weapons: WeaponAuthority = null
var _input: PlayerInput = PlayerInput.new()
var _fire_ticks: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 1500


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_weapons = _main.get_node("WeaponAuthority") as WeaponAuthority
	_main.start_local_game()
	_run()


func step(_tick: int) -> void:
	if is_done():
		return
	_input.end_tick()
	_input.set_held(WeaponAuthority.BUTTON_FIRE, _fire_ticks > 0)
	_fire_ticks = maxi(_fire_ticks - 1, 0)
	stepped.emit()


func _run() -> void:
	var join: DeviceJoin = _main.get_device_join()
	_expect(join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo unirse")
	_expect(join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo unirse")
	await _wait_until(_players_are.bind(2), "los dos jugadores en el registro")
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)
	await _wait_until(PlayerRegistry.are_all_ready, "los jugadores listos")
	_expect(_main.get_round_flow().host_start_match(), "no se pudo empezar la partida")
	await _wait_until(_is_playing, "que empiece la ronda")
	_weapons.auto_pickup_enabled = false
	_spawner.set_player_input(0, _input)
	_place(0, HOLDER_X)
	var other_x: float = -450.0
	if seed_value == 2:
		other_x = TARGET_X
	elif seed_value == 5:
		other_x = THRUST_TARGET_X
	elif seed_value == 7:
		other_x = SLASH_TARGET_X
	_place(1, other_x)
	if seed_value == 1 or seed_value == 4:
		frame_camera(VIEW_HOLD)
	elif seed_value == 2 or seed_value == 5 or seed_value == 7:
		frame_camera(VIEW_SHOT)
	await _wait(30)
	_weapons.host_spawn_weapon(_get_resting_kind(), PLATFORM_WEAPON)
	_weapons.host_spawn_weapon(_get_held_kind(), Vector2(HOLDER_X, -170.0))
	_input.aim = HOLD_AIM
	await _wait(70)
	_weapons.auto_pickup_enabled = true
	await _wait_until(_holder_is_armed, "que el jugador 0 recoja su arma")
	_weapons.auto_pickup_enabled = false
	await _wait(120)
	metrics["weapons"] = _weapons.describe()
	_expect(_weapons.get_held_view(0) != null, "el jugador 0 no lleva el arma a la vista")
	_expect(_weapons.get_loose_count() == 1, "no hay un arma posada: '%s'" % _weapons.describe())
	if seed_value == 2:
		# Dispara al otro jugador; se cierra en el tick siguiente para que la captura pille el trazo.
		var target: Vector2 = _spawner.get_player_center(1) + Vector2(0.0, -27.0)
		_input.aim = (target - _spawner.get_player_center(0)).normalized()
		await _wait(40)
		_input.aim = (target - _weapons.get_shot_origin(0, _input.aim)).normalized()
		_fire_ticks = 2
		await _wait(2)
		_expect(_weapons.shots_triggered == 1, "no salio el disparo")
		# El trazo dura 80 ms y la captura llega unos 40 ms despues: se congela como esta ahora (en
		# su primer frame) para poder mirarlo. Solo en esta captura.
		_weapons.get_shot_fx().set_process(false)
		metrics["tracers"] = _weapons.get_shot_fx().tracers_shown
	elif seed_value == 5:
		# Un lanzazo al otro jugador: la captura lo pilla con el brazo ya estirado.
		_place(1, THRUST_TARGET_X)
		_input.aim = (_spawner.get_player_center(1) - _spawner.get_stickman(0).get_aim_origin())
		await _wait(40)
		_fire_ticks = 2
		await _wait(THRUST_TICKS)
		_expect(_spawner.get_stickman(0).is_attacking(), "no salio el lanzazo")
		metrics["attack_id"] = _spawner.get_stickman(0).get_attack_id()
	elif seed_value == 7:
		# Un espadazo al otro jugador: la captura lo pilla con el brazo ya estirado.
		_place(1, SLASH_TARGET_X)
		_input.aim = (_spawner.get_player_center(1) - _spawner.get_stickman(0).get_aim_origin())
		await _wait(40)
		_fire_ticks = 2
		await _wait(SLASH_TICKS)
		_expect(_spawner.get_stickman(0).is_attacking(), "no salio el espadazo")
		metrics["attack_id"] = _spawner.get_stickman(0).get_attack_id()
	_close()


## El arma que recibe el jugador 0 y la que queda posada en la plataforma, segun la semilla.
func _get_held_kind() -> int:
	if seed_value == 4 or seed_value == 6 or seed_value == 7:
		return ContentDB.WEAPON_SWORD
	if seed_value == 5:
		return ContentDB.WEAPON_SPEAR
	return ContentDB.WEAPON_PISTOL


func _get_resting_kind() -> int:
	if seed_value == 4 or seed_value == 6 or seed_value == 7:
		return ContentDB.WEAPON_SPEAR
	if seed_value == 5:
		return ContentDB.WEAPON_SWORD
	return ContentDB.WEAPON_PISTOL


## Lleva a un jugador al suelo del nivel, de pie en esa x (aparecen repartidos, algunos en alto).
func _place(player_id: int, x: float) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman != null:
		stickman.teleport(Vector2(x, FLOOR_HIP_Y) - stickman.get_center())
		stickman.set_uniform_velocity(Vector2.ZERO)


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _is_playing() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING


func _holder_is_armed() -> bool:
	return _weapons.get_held_weapon_id(0) != WeaponMessages.NO_WEAPON


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= WAIT_TICKS:
			exit_code = EXIT_TIMEOUT
			_problems.append("tiempo agotado esperando %s" % what)
			_close()
			await parked
		await stepped
		waited += 1


func _close() -> void:
	if is_done():
		return
	finish(_problems.is_empty(), "; ".join(_problems))
