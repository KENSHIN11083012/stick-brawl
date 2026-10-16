extends Scenario
## Recoger, soltar y lanzar armas, por el camino de verdad (Main, lobby, RoundFlow, WeaponAuthority,
## CombatAuthority). El mismo guion corre en local, en red 1+1 y en red 2+1: un jugador (el que
## lanza) y otro (la victima) hacen de todo con una pistola, y todos los procesos deben acabar con
## la misma tabla de armas, el mismo % y los mismos registros.
##
##   sin argumentos de red   partida local con tres jugadores (KB1, KB2 y un mando)
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto, 2 para "2 + 1"
##   --thrower=<id> --victim=<id>   quien lanza y quien recibe (por defecto 0 y 1). Actua el proceso
##                           que simula a cada uno; los demas jugadores solo miran, apartados.
##   --host-late=<ticks>     (prueba de regresion, en red) el host llega ese numero de ticks tarde a
##                           la hora en que se mide el arma en la mano del paso E (su dueno ya la ha
##                           lanzado).
##   --late=<ticks>          (prueba de regresion, en red) el proceso que NO es el host llega ese
##                           numero de ticks tarde a la hora en que el host quita el arma del paso A.
##   --contest-late=<ticks>  (prueba de regresion, en red) el proceso que NO es el host llega ese
##                           numero de ticks tarde a la hora en que los dos piden el arma del paso A:
##                           ya le ha llegado el WEAPON_PICKED del otro y aun asi debe pedirla.
## En local, las semillas pares ponen al que lanza a la derecha (todo espejado).
##
## Todo va por la hora de red desde el inicio de la ronda (la misma en todos los procesos). Las
## armas las pone el host donde hace falta (WeaponAuthority.host_spawn_weapon); recoger es
## automatico, asi que el guion solo lo deja encendido (auto_pickup_enabled) en los ratos en que
## quiere que alguien recoja algo. Pasos:
##   A  dos jugadores piden la misma arma a la vez: un solo dueno
##   B  el que lanza la recoge y se la lanza a la victima: +9.0 % y sale lanzada; con arma no da
##      punetazos (el boton de atacar es el gatillo: dispara al aire)
##   C  la recoge otra vez y la lanza a donde no hay nadie: no pasa nada y se puede recoger otra vez
##   D  la victima levanta el escudo hacia el arma lanzada: PARRIED, 0 %
##   E  ocho lanzamientos, uno por direccion: la velocidad inicial va hacia donde se apunta
##   F  corre y salta con el arma: no se le despega de la mano, ni en su PC ni en los titeres
##   G  el host hace reaparecer al que la lleva: el arma queda suelta donde estaba
##   H  peticiones falsas, una por motivo: descartadas y contadas, sin cambiar nada
##   I  (red) cada cliente acaba con un arma en la mano y se va: queda suelta donde estaba
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const LINGER_TICKS: int = 240
const UNIX_WRAP_MS: int = 100000000
const PAD_DEVICE: int = 0
const RESULT_NAMES: PackedStringArray = ["?", "HIT", "PARRIED", "REFLECTED", "VOID"]
## Altura a la que el host pone un arma para que caiga sobre un jugador (su centro, sobre el suelo).
const DROP_Y: float = -170.0
const THROW_DISTANCE: float = 230.0
const FAR_X: float = 560.0
## Donde reaparece el que lanza en el paso G: en el suelo, entre las dos plataformas altas.
const RESPAWN_X: float = -60.0
## Lo que se espera tras recolocar a un jugador antes de dejarle recoger: el host lo ve con retraso.
const SETTLE_MS: int = 350
## Apuntado del lanzamiento a la victima: casi horizontal, un poco hacia arriba.
const THROW_AIM: Vector2 = Vector2(1.0, -0.12)
const THROW_DAMAGE_TENTHS: int = 90
const MAX_DIRECTION_ERROR_DEGREES: float = 5.0
const DIRECTIONS: int = 8
const DIRECTION_SPACING_MS: int = 1900
## Lo mas que puede desviarse el arma en la mano de donde se apunta (grados).
const MAX_HELD_AIM_ERROR_DEGREES: float = 12.0
## Lo que se deja abierta la recogida al soltar un arma sobre un jugador.
const GIVE_WINDOW_MS: int = 1100
## Lo mas que puede separarse el arma de la mano de quien la lleva (px).
const MAX_GRIP_DISTANCE: float = 6.0
## La marca "con arma" de un titere puede tardar el retraso con que se dibuja mas esto (ms).
const ARMED_FLAG_SLACK_MS: int = 100
## Lo mas lejos de la mano de su dueno a que puede quedar un arma al desaparecer el (px).
const MAX_ORPHAN_DISTANCE: float = 60.0
const MIN_LAUNCH_MOVE: float = 8.0

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _role: String = "local"
var _thrower_id: int = 0
var _victim_id: int = 1
var _local_players: int = 1
var _side: int = 1
var _tick: int = 0
var _start_ms: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
## Boton -> tick hasta el que sigue pulsado, por jugador.
var _held_until: Dictionary[int, Dictionary] = { }
var _last_weapon_id: int = 0
## Armas que este proceso ha visto alguna vez sueltas y sin dueno (se mira cada tick).
var _seen_loose: Dictionary[int, bool] = { }
var _commit_log: PackedStringArray = PackedStringArray()
var _holder_log: PackedStringArray = PackedStringArray()
var _drop_log: PackedStringArray = PackedStringArray()
var _safe_log: PackedStringArray = PackedStringArray()
var _hits_applied: int = 0
var _victim_start: Vector2 = Vector2.INF
var _victim_move: float = 0.0
var _victim_stunned: bool = false
## Paso E: direccion pedida de cada lanzamiento y error (grados) de la velocidad con que salio.
var _wanted_direction: Vector2 = Vector2.ZERO
var _direction_errors: Array[float] = []
var _host_body_errors: Array[float] = []
## Paso E: lo que se desvia el arma en la mano de donde se apunta, justo antes de cada lanzamiento.
var _aim_errors: Array[float] = []
## (Solo se anota) Paso E: cuantos ms antes de la hora de medir dejo este proceso de ver el arma en la
## mano porque ya le habia llegado el lanzamiento (0 si la vio hasta esa hora).
var _aim_sample_early_ms: Array[int] = []
## Lo que tarda la marca "con arma" en verse en un titere tras recogerla, por recogida (ms).
var _armed_flag_ms: Array[int] = []
var _armed_since_unix: int = -1
var _armed_delay_ms: int = 0
var _held_view_missing: int = 0
## Paso F: mayor distancia vista entre la mano y la empunadura, y frames medidos.
var _grip_check: bool = false
var _grip_worst: float = 0.0
var _grip_frames: int = 0
var _moved_while_armed: float = 0.0
var _airborne_while_armed: int = 0
## Paso G e I: donde estaba la mano de cada jugador con arma al desaparecer, visto por el host.
var _last_hand: Dictionary[int, Vector2] = { }
var _client_hands: Dictionary[int, Vector2] = { }
var _orphan_distances: Array[float] = []
var _forged_sent: PackedStringArray = PackedStringArray()
var _table_before_forging: String = ""
var _life_log: PackedStringArray = PackedStringArray()
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6600


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_weapons = _main.get_node("WeaponAuthority") as WeaponAuthority
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	# Despues de los conductores de los titeres y de las armas: se mira lo de este mismo frame.
	process_priority = 100
	_thrower_id = CmdArgs.get_int("thrower", 0)
	_victim_id = CmdArgs.get_int("victim", 1)
	_side = -1 if seed_value % 2 == 0 else 1
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
		_local_players = CmdArgs.get_int("local-players", 1) if _role == "host" else 1
	else:
		_main.start_local_game()
		_local_players = 3
	if _role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif _role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	metrics["role"] = _role
	metrics["side"] = _side
	_weapons.auto_pickup_enabled = false
	NetManager.session_ended.connect(_on_session_ended)
	_combat.hit_applied.connect(_on_hit_applied)
	_combat.hit_committed.connect(_on_hit_committed)
	_weapons.weapon_announced.connect(_on_weapon_announced)
	_weapons.weapon_picked.connect(_on_weapon_picked)
	_weapons.weapon_dropped.connect(_on_weapon_dropped)
	_weapons.weapon_safe.connect(_on_weapon_safe)
	_spawner.player_spawned.connect(_on_player_spawned)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	for player_id: int in _inputs:
		var input: PlayerInput = _inputs[player_id]
		input.end_tick()
		var held: Dictionary = _held_until.get(player_id, { })
		for button: StringName in held:
			var until: int = held[button]
			input.set_held(button, tick < until)
	_watch_victim()
	if (
		_weapons.get_weapon_state(_last_weapon_id) == WeaponAuthority.WeaponState.LOOSE
		and _weapons.get_holder(_last_weapon_id) == WeaponAuthority.NO_PLAYER
	):
		_seen_loose[_last_weapon_id] = true
	stepped.emit()


func _process(_delta: float) -> void:
	if is_done():
		return
	_watch_armed_flag()
	if _grip_check:
		_watch_grip()

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	if _role != "client":
		_flow.round_end_ms = 1500
		_flow.match_end_ms = 1500
		var wanted: int = _local_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	if not (PlayerRegistry.is_joined(_thrower_id) and PlayerRegistry.is_joined(_victim_id)):
		await _abort("no existen el que lanza (%d) y la victima (%d)" % [_thrower_id, _victim_id])
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	var at_ms: int = await _step_contest(1000)
	at_ms = await _step_hit(at_ms)
	at_ms = await _step_miss(at_ms)
	at_ms = await _step_parry(at_ms)
	at_ms = await _step_directions(at_ms)
	at_ms = await _step_run_and_jump(at_ms)
	at_ms = await _step_respawn(at_ms)
	at_ms = await _step_forgeries(at_ms)
	at_ms = await _step_client_holders(at_ms)
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
		await _wait(60)
		_check_orphans_of_gone_peers()
	_close()


## A: los dos piden la misma arma a la vez. Un solo dueno en todos los procesos.
func _step_contest(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place(_thrower_id, -_side * 6.0)
	_place(_victim_id, _side * 6.0)
	_park_bystanders()
	_host_spawn_at(Vector2(0.0, DROP_Y))
	await _until_ms(from_ms + 2000)
	var weapon_id: int = _last_weapon_id
	if _role != "client":
		_expect(
			_weapons.get_weapon_state(weapon_id) == WeaponAuthority.WeaponState.LOOSE,
			"A: el arma no esta suelta antes de pedirla: '%s'" % _weapons.describe(),
		)
		_expect(_weapons.get_holder(weapon_id) == WeaponAuthority.NO_PLAYER, "A: ya tiene dueno")
	else:
		# En un cliente basta con haberla visto suelta y sin dueno antes, no a esta hora justa: el
		# host la pide a esta misma hora y, si el reloj de red de este proceso va unos ms por detras,
		# su WEAPON_PICKED ya ha llegado (visto: con dueno 2 de cada 6 veces con --late=6). Que no
		# cambio de manos antes lo comprueba el recuento de duenos de abajo.
		_expect(
			_seen_loose.has(weapon_id),
			"A: el arma no se vio suelta y sin dueno antes de pedirla: '%s'" % _weapons.describe(),
		)
	# Los dos jugadores piden el arma a la misma hora de red, cada uno su proceso. La peticion se envia
	# siempre (request_pickup), sin mirar antes si el proceso ya ve el arma con dueno: con la recogida
	# automatica, el que pierde solo la pide si todavia no le ha llegado el WEAPON_PICKED del otro
	# (margen de ~1 tick), y si le llegaba antes el host no descartaba nada (NOT_LOOSE:0).
	await _lag_behind_by("contest-late")
	for contender: int in [_thrower_id, _victim_id]:
		if _owns(contender):
			_weapons.request_pickup(contender, weapon_id)
	# Quien se la queda se mira en cuanto se ve (plazo: la hora +2700), no a esa hora justa: a esa
	# misma hora el host quita el arma, y a un proceso cuyo reloj de red vaya unos ms por detras
	# del del host el WEAPON_GONE le llega antes de mirar (tabla vacia, "ninguno de los dos").
	var holder: int = await _wait_holder(weapon_id, from_ms + 2700)
	await _until_ms(from_ms + 2700)
	await _lag_behind()
	_expect(
		holder == _thrower_id or holder == _victim_id,
		"A: el arma no la lleva ninguno de los dos: '%s'" % _weapons.describe(),
	)
	if _weapons.get_weapon_ids().has(weapon_id):
		# Mientras el arma siga aqui (en el host, siempre: aun no la ha quitado), la lleva el mismo.
		_expect(
			_weapons.get_holder(weapon_id) == holder,
			"A: el arma cambio de dueno antes de quitarla: '%s'" % _weapons.describe(),
		)
	var loser: int = _victim_id if holder == _thrower_id else _thrower_id
	_expect(
		_weapons.get_held_weapon_id(loser) == WeaponMessages.NO_WEAPON,
		"A: el otro jugador tambien lleva un arma",
	)
	_expect(_holder_log.size() == 1, "A: el arma cambio de manos %d veces" % _holder_log.size())
	metrics["contest_holder"] = holder
	if _role != "client":
		_expect(
			_weapons.get_discard_count(WeaponAuthority.Discard.NOT_LOOSE) == 1,
			"A: el host descarto '%s' (se esperaba NOT_LOOSE:1)" % _weapons.describe_discards(),
		)
		# Fuera: tambien se puede quitar un arma que alguien lleva en la mano.
		_weapons.host_remove_weapon(weapon_id)
	# La tabla se mira en cuanto el arma quitada deja de estar (plazo: la hora +3000), no a esa hora
	# justa: a esa misma hora el host anuncia el arma del paso B.
	await _wait_removed(weapon_id, from_ms + 3000)
	_expect(_weapons.get_weapon_ids().is_empty(), "A: el arma quitada sigue en la tabla")
	_expect_unarmed(holder, "A: tras quitarle el arma")
	await _until_ms(from_ms + 3000)
	return from_ms + 3000


## (Corrutina) Espera a que esa arma tenga dueno, como mucho hasta esa hora de la ronda (ms).
## Devuelve quien la lleva, o NO_PLAYER si a esa hora no la lleva nadie.
func _wait_holder(weapon_id: int, until_offset_ms: int) -> int:
	while (
		_weapons.get_holder(weapon_id) == WeaponAuthority.NO_PLAYER
		and NetManager.now_ms() - _start_ms < until_offset_ms
	):
		await stepped
	return _weapons.get_holder(weapon_id)


## (Corrutina) Espera a que esa arma deje de estar en la tabla, como mucho hasta esa hora de la
## ronda (ms).
func _wait_removed(weapon_id: int, until_offset_ms: int) -> void:
	while (
		_weapons.get_weapon_ids().has(weapon_id)
		and NetManager.now_ms() - _start_ms < until_offset_ms
	):
		await stepped


## (Corrutina) Con --late, el proceso que no es el host se queda atras esos ticks.
func _lag_behind() -> void:
	await _lag_behind_by("late")


## (Corrutina) Lo mismo con el argumento que se diga (--contest-late, ...).
func _lag_behind_by(argument: String) -> void:
	if not NetManager.is_host():
		await _wait(CmdArgs.get_int(argument, 0))


## B: el que lanza recoge un arma que le cae encima y se la lanza a la victima.
func _step_hit(from_ms: int) -> int:
	_place(_thrower_id, -_side * THROW_DISTANCE * 0.5)
	_place(_victim_id, _side * THROW_DISTANCE * 0.5)
	await _give_weapon_to(_thrower_id, from_ms, -_side * THROW_DISTANCE * 0.5)
	var weapon_id: int = _last_weapon_id
	await _until_ms(from_ms + 1500)
	_expect(_weapons.get_holder(weapon_id) == _thrower_id, "B: el que lanza no recogio el arma")
	_expect_armed(_thrower_id, "B")
	# Con un arma en la mano el boton de atacar no da punetazos: es el gatillo (6a3). Apunta al
	# aire para que ese disparo no de a nadie.
	var seq_before: int = _get_attack_seq(_thrower_id)
	_aim(_thrower_id, Vector2(-_side * 0.3, -1.0).normalized())
	_press(_thrower_id, AttackController.BUTTON, 3)
	await _until_ms(from_ms + 1800)
	if _owns(_thrower_id):
		var thrower: Stickman = _spawner.get_stickman(_thrower_id)
		_expect(
			thrower.get_attack_seq() == seq_before and not thrower.is_attacking(),
			"B: con un arma en la mano el boton de atacar dio un punetazo",
		)
	_place(_victim_id, _side * THROW_DISTANCE * 0.5)
	_aim(_thrower_id, Vector2(_side * THROW_AIM.x, THROW_AIM.y))
	if _owns(_victim_id):
		_victim_start = _spawner.get_player_center(_victim_id)
		_victim_move = 0.0
		_victim_stunned = false
	var percent_before: int = MatchState.get_percent_tenths(_victim_id)
	var commits_before: int = _commit_log.size()
	await _until_ms(from_ms + 2000)
	_press(_thrower_id, WeaponAuthority.BUTTON_THROW, 2)
	await _until_ms(from_ms + 3300)
	_expect(
		MatchState.get_percent_tenths(_victim_id) == percent_before + THROW_DAMAGE_TENTHS,
		"B: la victima esta al %.1f %% (se esperaba %.1f)"
		% [MatchState.get_percent(_victim_id), (percent_before + THROW_DAMAGE_TENTHS) / 10.0],
	)
	_expect(
		MatchState.get_percent_tenths(_thrower_id) == 0,
		"B: el que lanza tiene %.1f %%" % MatchState.get_percent(_thrower_id),
	)
	_expect(
		_commit_log.size() == commits_before + 1 and _commit_log[-1].contains(":HIT:"),
		"B: se esperaba un golpe HIT y hay: %s" % " ".join(_commit_log),
	)
	_expect(
		_weapons.get_weapon_state(weapon_id) == WeaponAuthority.WeaponState.LOOSE
		and _weapons.get_thrown_by(weapon_id) == WeaponAuthority.NO_PLAYER,
		"B: tras dar a la victima el arma no es un arma suelta normal: '%s'" % _weapons.describe(),
	)
	_expect(_safe_log.size() == 1 and _safe_log[-1].ends_with(":HIT"), "B: %s" % str(_safe_log))
	_expect_unarmed(_thrower_id, "B: tras lanzar")
	if _owns(_victim_id):
		_expect(_hits_applied == 1, "B: la victima recibio %d lanzamientos" % _hits_applied)
		_expect(
			_victim_stunned and _victim_move >= MIN_LAUNCH_MOVE,
			"B: la victima no salio lanzada (se movio %.1f px, aturdida: %s)"
			% [_victim_move, _victim_stunned],
		)
		metrics["thrown_hit_move_px"] = snappedf(_victim_move, 0.1)
	else:
		_expect(_hits_applied == 0, "B: un proceso sin la victima aplico un lanzamiento")
	_victim_start = Vector2.INF
	return from_ms + 3500


## C: la recoge otra vez y la lanza a donde no hay nadie. Despues se puede volver a recoger.
func _step_miss(from_ms: int) -> int:
	var weapon_id: int = _last_weapon_id
	await _until_ms(from_ms)
	_place(_victim_id, _side * 450.0)
	_place(_thrower_id, _get_weapon_x(weapon_id))
	await _open_pickup(from_ms + SETTLE_MS, from_ms + 1200)
	_expect(
		_weapons.get_holder(weapon_id) == _thrower_id,
		"C: el arma lanzada no se pudo recoger otra vez: '%s'" % _weapons.describe(),
	)
	# Hacia el lado contrario a la victima y hacia abajo: toca el suelo a unos 100 px.
	_aim(_thrower_id, Vector2(-_side * 1.0, 0.6))
	var percents_before: String = MatchState.describe_percents()
	var commits_before: int = _commit_log.size()
	await _until_ms(from_ms + 1400)
	_press(_thrower_id, WeaponAuthority.BUTTON_THROW, 2)
	await _until_ms(from_ms + 2000)
	# Sin arma vuelve a dar punetazos.
	var seq_before: int = _get_attack_seq(_thrower_id)
	_press(_thrower_id, AttackController.BUTTON, 3)
	await _until_ms(from_ms + 2700)
	if _owns(_thrower_id):
		_expect(
			_spawner.get_stickman(_thrower_id).get_attack_seq() == seq_before + 1,
			"C: sin arma, el boton de atacar no dio un punetazo",
		)
	_expect(_commit_log.size() == commits_before, "C: un arma que no da a nadie abrio un golpe")
	_expect(
		MatchState.describe_percents() == percents_before,
		"C: el %% cambio sin que el arma diera a nadie: %s" % MatchState.describe_percents(),
	)
	_expect(
		_weapons.get_weapon_state(weapon_id) == WeaponAuthority.WeaponState.LOOSE
		and _weapons.get_thrown_by(weapon_id) == WeaponAuthority.NO_PLAYER,
		"C: tras caer al suelo el arma no es un arma suelta normal: '%s'" % _weapons.describe(),
	)
	_expect(_safe_log.size() == 2 and _safe_log[-1].ends_with(":LANDED"), "C: %s" % str(_safe_log))
	_place(_thrower_id, _get_weapon_x(weapon_id))
	await _open_pickup(from_ms + 2700 + SETTLE_MS, from_ms + 3800)
	_expect(
		_weapons.get_holder(weapon_id) == _thrower_id,
		"C: el arma que no dio a nadie no se pudo recoger: '%s'" % _weapons.describe(),
	)
	return from_ms + 4000


## D: la victima levanta el escudo hacia el arma que le lanzan.
func _step_parry(from_ms: int) -> int:
	var weapon_id: int = _last_weapon_id
	await _until_ms(from_ms)
	_place(_thrower_id, -_side * THROW_DISTANCE * 0.5)
	_place(_victim_id, _side * THROW_DISTANCE * 0.5)
	_aim(_thrower_id, Vector2(_side * THROW_AIM.x, THROW_AIM.y))
	_aim(_victim_id, Vector2(-_side, 0.0))
	var percents_before: String = MatchState.describe_percents()
	var commits_before: int = _commit_log.size()
	await _until_ms(from_ms + 900)
	_press(_victim_id, ShieldController.BUTTON, 100)
	await _until_ms(from_ms + 1100)
	if _owns(_victim_id):
		_expect(_spawner.get_stickman(_victim_id).is_shield_up(), "D: el escudo no esta levantado")
	_press(_thrower_id, WeaponAuthority.BUTTON_THROW, 2)
	await _until_ms(from_ms + 2400)
	_expect(
		_commit_log.size() == commits_before + 1 and _commit_log[-1].contains(":PARRIED:"),
		"D: se esperaba un golpe PARRIED y hay: %s" % " ".join(_commit_log),
	)
	_expect(
		MatchState.describe_percents() == percents_before,
		"D: el %% cambio con el arma parada por el escudo: %s" % MatchState.describe_percents(),
	)
	_expect(
		_weapons.get_weapon_state(weapon_id) == WeaponAuthority.WeaponState.LOOSE
		and _weapons.get_thrown_by(weapon_id) == WeaponAuthority.NO_PLAYER,
		"D: tras el escudo el arma no es un arma suelta normal: '%s'" % _weapons.describe(),
	)
	if _owns(_victim_id):
		_expect(_hits_applied == 1, "D: el golpe parado se aplico a la victima")
	if _owns(_thrower_id):
		_expect(
			_spawner.get_stickman(_thrower_id).get_attack_lock_left() == 0,
			"D: al que lanza le castigaron como si le pararan un punetazo",
		)
	if _role != "client":
		_expect(
			_combat.host_get_parry_lock_until_ms(_thrower_id) == 0,
			"D: el host castiga al que lanza por un arma parada",
		)
	_aim(_victim_id, Vector2.ZERO)
	return from_ms + 2500


## E: un lanzamiento por direccion (cada 45 grados). La velocidad con que sale va hacia ahi.
func _step_directions(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place(_victim_id, -_side * FAR_X)
	_place(_thrower_id, 0.0)
	var percents_before: String = MatchState.describe_percents()
	for index: int in DIRECTIONS:
		var at_ms: int = from_ms + index * DIRECTION_SPACING_MS
		await _until_ms(at_ms)
		_host_remove_all()
		_place(_thrower_id, 0.0)
		await _give_weapon_to(_thrower_id, at_ms, 0.0)
		_expect(
			_weapons.get_held_weapon_id(_thrower_id) != WeaponMessages.NO_WEAPON,
			"E%d: el que lanza no tiene arma" % index,
		)
		_wanted_direction = Vector2.from_angle(-index * TAU / DIRECTIONS)
		_aim(_thrower_id, _wanted_direction)
		# El arma en la mano apunta ya hacia ahi, en el PC de su dueno y en los titeres.
		await _measure_held_aim(at_ms + 1450)
		_press(_thrower_id, WeaponAuthority.BUTTON_THROW, 2)
		await _until_ms(at_ms + 1750)
		_expect(
			_direction_errors.size() == index + 1,
			"E%d: se vieron %d lanzamientos" % [index, _direction_errors.size()],
		)
	_wanted_direction = Vector2.ZERO
	var at_end: int = from_ms + DIRECTIONS * DIRECTION_SPACING_MS
	await _until_ms(at_end)
	for error: float in _direction_errors:
		_expect(
			error <= MAX_DIRECTION_ERROR_DEGREES,
			"E: un arma salio a %.1f grados de donde se apuntaba (max %.0f)"
			% [error, MAX_DIRECTION_ERROR_DEGREES],
		)
	_expect(
		_aim_errors.size() == DIRECTIONS,
		"E: el arma en la mano se midio %d veces" % _aim_errors.size(),
	)
	for error: float in _aim_errors:
		_expect(
			error <= MAX_HELD_AIM_ERROR_DEGREES,
			"E: el arma en la mano apunta a %.1f grados de donde se apunta (max %.0f)"
			% [error, MAX_HELD_AIM_ERROR_DEGREES],
		)
	for error: float in _host_body_errors:
		_expect(
			error <= MAX_DIRECTION_ERROR_DEGREES,
			"E: el cuerpo del arma salio a %.1f grados de donde se apuntaba" % error,
		)
	_expect(
		MatchState.describe_percents() == percents_before,
		"E: el %% cambio durante los lanzamientos: %s" % MatchState.describe_percents(),
	)
	_host_remove_all()
	_aim(_thrower_id, Vector2.ZERO)
	return at_end + 300


## (Corrutina) Paso E: hacia donde apunta el arma en la mano del que lanza, tal como la ve este
## proceso, a la hora `until_ms` de la ronda. Se mira en cada tick hasta esa hora y vale la ultima
## vista. Si antes de esa hora el arma ya no esta en la mano, vale la de su ultimo tick en ella: el
## dueno la lanza a esa misma hora por su reloj, y si va unos ms por delante del de este proceso el
## lanzamiento llega antes de mirar (antes, el host no la media y salia "se midio 7 veces").
func _measure_held_aim(until_ms: int) -> void:
	var error: float = -1.0
	var late_left: int = _host_late_ticks()
	while true:
		var held: HeldWeapon = _weapons.get_held_view(_thrower_id)
		if held == null:
			_aim_sample_early_ms.append(maxi(until_ms - (NetManager.now_ms() - _start_ms), 0))
			break
		error = snappedf(rad_to_deg(absf(held.get_direction().angle_to(_wanted_direction))), 0.1)
		if NetManager.now_ms() - _start_ms >= until_ms:
			if late_left <= 0:
				_aim_sample_early_ms.append(0)
				break
			late_left -= 1
		await stepped
	if error >= 0.0:
		_aim_errors.append(error)


## Con --host-late, ticks que el host se queda atras al medir el arma en la mano (paso E); 0 en
## los demas procesos.
func _host_late_ticks() -> int:
	return CmdArgs.get_int("host-late", 0) if _role == "host" else 0


## F: corre y salta con el arma en la mano.
func _step_run_and_jump(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place(_thrower_id, 0.0)
	await _give_weapon_to(_thrower_id, from_ms, 0.0)
	await _until_ms(from_ms + 1100)
	_expect_armed(_thrower_id, "F")
	var start: Vector2 = _spawner.get_player_center(_thrower_id)
	_aim(_thrower_id, Vector2(_side, 0.0))
	_grip_check = true
	_move(_thrower_id, Vector2(_side, 0.0))
	await _until_ms(from_ms + 1500)
	_press(_thrower_id, &"jump", 4)
	await _until_ms(from_ms + 1750)
	_moved_while_armed = absf(_spawner.get_player_center(_thrower_id).x - start.x)
	_move(_thrower_id, Vector2(-_side, 0.0))
	await _until_ms(from_ms + 2300)
	_press(_thrower_id, &"jump", 4)
	await _until_ms(from_ms + 2800)
	_move(_thrower_id, Vector2.ZERO)
	await _until_ms(from_ms + 3300)
	_grip_check = false
	_expect(
		_grip_frames > 60,
		"F: solo se midieron %d frames con el arma en la mano" % _grip_frames,
	)
	_expect(
		_grip_worst <= MAX_GRIP_DISTANCE,
		"F: el arma se separo %.1f px de la mano (max %.0f)" % [_grip_worst, MAX_GRIP_DISTANCE],
	)
	_expect(
		_moved_while_armed > 60.0 and _airborne_while_armed > 10,
		"F: el que lleva el arma no corrio (%.0f px) o no salto (%d frames en el aire)"
		% [_moved_while_armed, _airborne_while_armed],
	)
	_expect_armed(_thrower_id, "F: tras correr y saltar")
	return from_ms + 3500


## G: el host hace reaparecer al que lleva el arma (lo que pasa en un KO): queda suelta donde estaba.
func _step_respawn(from_ms: int) -> int:
	var weapon_id: int = _last_weapon_id
	await _until_ms(from_ms)
	_aim(_thrower_id, Vector2.ZERO)
	var drops_before: int = _drop_log.size()
	if _role != "client":
		_last_hand[_thrower_id] = _weapons.get_hand_position(_thrower_id)
		_spawner.host_spawn_player(_thrower_id, Vector2(RESPAWN_X, -70.0))
	await _until_ms(from_ms + 1200)
	_expect(
		_drop_log.size() == drops_before + 1 and _drop_log[-1].contains(":suelta:"),
		"G: el arma no se solto al desaparecer su dueno: %s" % str(_drop_log),
	)
	_expect(
		_weapons.get_weapon_state(weapon_id) == WeaponAuthority.WeaponState.LOOSE
		and _weapons.get_thrown_by(weapon_id) == WeaponAuthority.NO_PLAYER,
		"G: el arma no quedo suelta: '%s'" % _weapons.describe(),
	)
	_expect_unarmed(_thrower_id, "G: tras reaparecer")
	_expect(_spawner.get_life_id(_thrower_id) == 1, "G: el que lanza no reaparecio")
	if _role != "client":
		_check_orphan(weapon_id, _thrower_id, "G")
	# El stickman nuevo necesita su entrada.
	if _owns(_thrower_id):
		_spawner.set_player_input(_thrower_id, _inputs[_thrower_id])
	return from_ms + 1500


## H: peticiones falsas, una por motivo de descarte. Ninguna cambia nada.
func _step_forgeries(from_ms: int) -> int:
	await _until_ms(from_ms)
	_host_remove_all()
	_place(_victim_id, -_side * FAR_X)
	# Un arma suelta lejos de todos y, despues, otra para el que lanza.
	_host_spawn_at(Vector2(_side * 300.0, DROP_Y))
	await _give_weapon_to(_thrower_id, from_ms + 100, RESPAWN_X)
	await _until_ms(from_ms + 1600)
	var held_id: int = _last_weapon_id
	var far_id: int = held_id - 1
	_expect(
		_weapons.get_holder(held_id) == _thrower_id
		and _weapons.get_weapon_state(far_id) == WeaponAuthority.WeaponState.LOOSE
		and far_id != held_id,
		"H: no estan las dos armas como hacen falta: '%s'" % _weapons.describe(),
	)
	_table_before_forging = _weapons.describe()
	var victim_life: int = _spawner.get_life_id(_victim_id)
	if _owns(_victim_id):
		_forge_pickup("recoger un arma que lleva otro", _victim_id, victim_life, held_id)
		_forge_pickup("recoger desde lejos", _victim_id, victim_life, far_id)
		_forge_throw("lanzar el arma de otro", _victim_id, victim_life, held_id, Vector2.RIGHT)
		_forge_pickup("recoger con otra vida", _victim_id, victim_life + 1, far_id)
		_forged_sent.append("malformada")
		NetManager.send_request(Protocol.Request.WEAPON_PICKUP, PackedByteArray([1, 2, 3]))
		for player_id: int in PlayerRegistry.get_player_ids():
			if not PlayerRegistry.is_local(player_id):
				_forge_pickup(
					"recoger para un jugador ajeno",
					player_id,
					_spawner.get_life_id(player_id),
					far_id,
				)
				break
	if _owns(_thrower_id):
		var thrower_life: int = _spawner.get_life_id(_thrower_id)
		_forge_pickup("recoger llevando ya un arma", _thrower_id, thrower_life, far_id)
		_forge_throw("lanzar sin direccion", _thrower_id, thrower_life, held_id, Vector2.ZERO)
	await _until_ms(from_ms + 2400)
	_expect(
		_weapons.describe() == _table_before_forging,
		"H: las peticiones falsas cambiaron la tabla: '%s' -> '%s'"
		% [_table_before_forging, _weapons.describe()],
	)
	if _role != "client":
		var expected: String = _expected_discards()
		metrics["discards"] = _weapons.describe_discards()
		metrics["discards_expected"] = expected
		_expect(
			_weapons.describe_discards() == expected,
			"H: descartes del host '%s' (se esperaba '%s')"
			% [_weapons.describe_discards(), expected],
		)
	return from_ms + 2500


## I (red): cada jugador de un cliente acaba con un arma en la mano; al irse su proceso, el host la
## suelta donde estaba.
func _step_client_holders(from_ms: int) -> int:
	await _until_ms(from_ms)
	if _role == "local":
		return from_ms
	_host_remove_all()
	if _role == "host":
		for player_id: int in PlayerRegistry.get_player_ids():
			if not PlayerRegistry.is_local(player_id):
				var center: Vector2 = _spawner.get_player_center(player_id)
				_weapons.host_spawn_weapon(ContentDB.WEAPON_PISTOL, Vector2(center.x, DROP_Y))
	await _open_pickup(from_ms + 100, from_ms + 1500)
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.get_owner_peer(player_id) != NetManager.HOST_PEER_ID:
			_expect(
				_weapons.get_held_weapon_id(player_id) != WeaponMessages.NO_WEAPON,
				"I: el jugador %d (de un cliente) no tiene arma: '%s'"
				% [player_id, _weapons.describe()],
			)
			if _role == "host":
				_client_hands[player_id] = _weapons.get_hand_position(player_id)
	return from_ms + 1600

# --- Lo que hace cada proceso con sus jugadores ---


## (Host) Pone un arma que aparecera con el centro ahi dentro de WeaponAuthority.SPAWN_LEAD_MS.
func _host_spawn_at(center: Vector2) -> void:
	if _role != "client":
		_weapons.host_spawn_weapon(ContentDB.WEAPON_PISTOL, center)


func _host_remove_all() -> void:
	if _role == "client":
		return
	for weapon_id: int in _weapons.get_weapon_ids():
		_weapons.host_remove_weapon(weapon_id)


## El host suelta un arma sobre ese jugador y se deja abierta la recogida GIVE_WINDOW_MS (aparece a
## los 400 ms y tarda unos 300 en llegarle). `from_ms`: la hora de red a la que el jugador ya esta
## en su sitio, `x`. (No se le pregunta al stickman: recien recolocado aun dice donde estaba.)
func _give_weapon_to(player_id: int, from_ms: int, x: float) -> void:
	await _until_ms(from_ms)
	_expect(PlayerRegistry.is_joined(player_id), "no existe el jugador %d" % player_id)
	_host_spawn_at(Vector2(x, DROP_Y))
	await _open_pickup(from_ms + 100, from_ms + GIVE_WINDOW_MS)


## Deja encendida la recogida automatica entre esas dos horas de red.
func _open_pickup(open_ms: int, close_ms: int) -> void:
	await _until_ms(open_ms)
	_weapons.auto_pickup_enabled = true
	await _until_ms(close_ms)
	_weapons.auto_pickup_enabled = false


func _park_bystanders() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if player_id != _thrower_id and player_id != _victim_id:
			_place(player_id, _side * FAR_X)


func _place(player_id: int, x: float) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		return
	var offset: float = x - stickman.get_center().x
	if absf(offset) > 0.5:
		stickman.teleport(Vector2(offset, 0.0))


func _aim(player_id: int, direction: Vector2) -> void:
	if _inputs.has(player_id):
		_inputs[player_id].aim = direction


func _move(player_id: int, direction: Vector2) -> void:
	if _inputs.has(player_id):
		_inputs[player_id].move = direction


## Pulsa un boton de un jugador de este proceso durante `ticks` ticks, desde el siguiente.
func _press(player_id: int, button: StringName, ticks: int) -> void:
	if not _inputs.has(player_id):
		return
	var held: Dictionary = _held_until.get_or_add(player_id, { })
	held[button] = _tick + 1 + ticks
	_inputs[player_id].set_held(button, true)


func _get_attack_seq(player_id: int) -> int:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	return stickman.get_attack_seq() if stickman != null else 0


## Donde esta (o se dibuja) el arma suelta en este proceso.
func _get_weapon_x(weapon_id: int) -> float:
	var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
	if node == null:
		return 0.0
	return node.get_center().x if node.is_simulated() else node.get_shown_center().x


func _forge_pickup(label: String, player_id: int, life_id: int, weapon_id: int) -> void:
	_forged_sent.append(label)
	NetManager.send_request(
		Protocol.Request.WEAPON_PICKUP,
		WeaponMessages.encode_pickup_request(player_id, life_id, weapon_id),
	)


func _forge_throw(
	label: String,
	player_id: int,
	life_id: int,
	weapon_id: int,
	direction: Vector2,
) -> void:
	_forged_sent.append(label)
	NetManager.send_request(
		Protocol.Request.WEAPON_THROW,
		WeaponMessages.encode_throw_request(player_id, life_id, weapon_id, direction),
	)


## Lo que el host debe haber descartado en toda la partida: el que perdio el arma del paso A y una
## peticion por motivo en el paso H.
func _expected_discards() -> String:
	var expected: Dictionary[int, int] = {
		WeaponAuthority.Discard.MALFORMED: 1,
		WeaponAuthority.Discard.PLAYER_LIFE: 1,
		WeaponAuthority.Discard.ALREADY_ARMED: 1,
		WeaponAuthority.Discard.NOT_LOOSE: 2,
		WeaponAuthority.Discard.DISTANCE: 1,
		WeaponAuthority.Discard.NOT_HOLDER: 1,
		WeaponAuthority.Discard.BAD_DIRECTION: 1,
	}
	# El proceso de la victima solo puede pedir para un jugador ajeno si hay algun otro proceso.
	var victim_peer: int = PlayerRegistry.get_owner_peer(_victim_id)
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.get_owner_peer(player_id) != victim_peer:
			expected[WeaponAuthority.Discard.NOT_OWNER] = 1
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in WeaponAuthority.Discard.size():
		if expected.get(reason, 0) > 0:
			parts.append("%s:%d" % [WeaponAuthority.DISCARD_NAMES[reason], expected[reason]])
	return " ".join(parts)

# --- Medidas ---


func _on_weapon_announced(weapon_id: int) -> void:
	_last_weapon_id = weapon_id


## Cada aparicion de un jugador en plena ronda (la del paso G es la unica esperada).
func _on_player_spawned(player_id: int, _node: Node2D) -> void:
	if MatchState.phase == MatchState.Phase.PLAYING:
		_life_log.append(
			"P%d_L%d@%d"
			% [player_id, _spawner.get_life_id(player_id), NetManager.now_ms() - _start_ms],
		)


func _on_weapon_picked(weapon_id: int, player_id: int) -> void:
	_holder_log.append("%d>P%d" % [weapon_id, player_id])
	# El arma se ve en la mano en el mismo instante, en todos los procesos.
	if _weapons.get_held_view(player_id) == null:
		_held_view_missing += 1
	var node: Node2D = _spawner.get_player_node(player_id)
	if node is StickmanPuppet and player_id == _thrower_id:
		_armed_since_unix = _unix_ms()
		_armed_delay_ms = _relay.get_driver(player_id).get_delay_ms()
	elif node is Stickman:
		_expect((node as Stickman).is_armed(), "el stickman que recoge un arma no queda armado")


func _on_weapon_dropped(weapon_id: int, player_id: int, thrown: bool) -> void:
	var at: Vector2 = _weapons.get_spawn_position(weapon_id)
	_drop_log.append(
		"%d<P%d:%s:%.1f,%.1f"
		% [weapon_id, player_id, "lanzada" if thrown else "suelta", at.x, at.y],
	)
	_armed_since_unix = -1
	if not thrown or _wanted_direction == Vector2.ZERO:
		return
	var velocity: Vector2 = _weapons.get_drop_velocity(weapon_id)
	_direction_errors.append(snappedf(rad_to_deg(absf(velocity.angle_to(_wanted_direction))), 0.01))
	var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
	if node != null and node.is_simulated():
		var body_velocity: Vector2 = node.get_linear_velocity()
		_host_body_errors.append(
			snappedf(rad_to_deg(absf(body_velocity.angle_to(_wanted_direction))), 0.01),
		)
		_expect(
			absf(body_velocity.length() - _weapons.get_weapon_data(weapon_id).throw_speed) < 1.0,
			"E: el arma sale a %.0f px/s" % body_velocity.length(),
		)


func _on_weapon_safe(weapon_id: int, reason: int) -> void:
	_safe_log.append("%d:%s" % [weapon_id, WeaponMessages.SafeReason.find_key(reason)])


func _on_hit_applied(_hit: Protocol.HitEvent) -> void:
	_hits_applied += 1


func _on_hit_committed(commit: Protocol.HitCommit) -> void:
	_commit_log.append(
		"%d:%d>%d:%s:%d"
		% [
			commit.hit_id,
			commit.attacker_id,
			commit.victim_id,
			RESULT_NAMES[commit.result],
			commit.percent_tenths,
		],
	)


## Paso B: lo que se mueve la victima y si queda aturdida, en el proceso que la simula.
func _watch_victim() -> void:
	if not _victim_start.is_finite():
		return
	var victim: Stickman = _spawner.get_stickman(_victim_id)
	if victim == null:
		return
	_victim_move = maxf(_victim_move, victim.get_center().distance_to(_victim_start))
	_victim_stunned = _victim_stunned or victim.is_stunned()


## Cuanto tarda un titere en ensenar la marca "con arma" desde que su dueno la recogio.
func _watch_armed_flag() -> void:
	if _armed_since_unix < 0:
		return
	var shown: StickmanPuppet = _spawner.get_player_node(_thrower_id) as StickmanPuppet
	if shown == null:
		_armed_since_unix = -1
		return
	var waited: int = posmod(_unix_ms() - _armed_since_unix, UNIX_WRAP_MS)
	if shown.has_flag(RagdollCodec.Flag.ARMED):
		_armed_flag_ms.append(waited)
		_armed_since_unix = -1
		_expect(
			waited <= _armed_delay_ms + ARMED_FLAG_SLACK_MS,
			"la marca 'con arma' tardo %d ms en verse en el titere (max %d + %d)"
			% [waited, _armed_delay_ms, ARMED_FLAG_SLACK_MS],
		)
	elif waited > 1000:
		_armed_flag_ms.append(-1)
		_armed_since_unix = -1
		_problems.append("la marca 'con arma' no llego a verse en el titere")


## Paso F: en cada frame, el arma dibujada esta en la mano de quien la lleva (su stickman o su titere).
func _watch_grip() -> void:
	var held: HeldWeapon = _weapons.get_held_view(_thrower_id)
	var node: Node2D = _spawner.get_player_node(_thrower_id)
	if held == null or node == null:
		return
	var pose: PackedFloat32Array = HeldWeapon.get_pose_of(node)
	var hand: Vector2 = HeldWeapon.get_hand(pose, SpawnManager.CONFIG)
	_grip_worst = maxf(_grip_worst, held.get_grip_position().distance_to(hand))
	_grip_worst = maxf(_grip_worst, held.get_view().global_position.distance_to(hand))
	_grip_frames += 1
	var grounded: bool = true
	if node is Stickman:
		grounded = (node as Stickman).is_grounded()
	else:
		grounded = (node as StickmanPuppet).has_flag(RagdollCodec.Flag.GROUNDED)
	if not grounded:
		_airborne_while_armed += 1


func _expect_armed(player_id: int, moment: String) -> void:
	_expect(
		_weapons.get_held_weapon_id(player_id) != WeaponMessages.NO_WEAPON
		and _weapons.get_held_view(player_id) != null,
		"%s: el jugador %d no lleva el arma a la vista" % [moment, player_id],
	)
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman != null:
		_expect(stickman.is_armed(), "%s: el stickman %d no esta armado" % [moment, player_id])


func _expect_unarmed(player_id: int, moment: String) -> void:
	_expect(
		_weapons.get_held_weapon_id(player_id) == WeaponMessages.NO_WEAPON
		and _weapons.get_held_view(player_id) == null,
		"%s: el jugador %d sigue con un arma" % [moment, player_id],
	)
	var node: Node2D = _spawner.get_player_node(player_id)
	if node != null:
		_expect(
			node.get_node_or_null("HeldWeapon") == null,
			"%s: queda el dibujo del arma" % moment,
		)
	var stickman: Stickman = node as Stickman
	if stickman != null:
		_expect(not stickman.is_armed(), "%s: el stickman %d sigue armado" % [moment, player_id])


## (Host) El arma que llevaba ese jugador quedo suelta cerca de donde estaba su mano.
func _check_orphan(weapon_id: int, player_id: int, moment: String) -> void:
	var hand: Vector2 = _last_hand.get(player_id, Vector2.INF)
	var at: Vector2 = _weapons.get_spawn_position(weapon_id)
	var distance: float = at.distance_to(hand)
	_orphan_distances.append(snappedf(distance, 0.1))
	_expect(
		distance <= MAX_ORPHAN_DISTANCE,
		"%s: el arma quedo a %.0f px de donde estaba la mano de su dueno (max %.0f)"
		% [moment, distance, MAX_ORPHAN_DISTANCE],
	)


## (Host, al final) Los clientes se fueron con un arma en la mano: cada una quedo suelta donde estaba.
func _check_orphans_of_gone_peers() -> void:
	_expect(not _client_hands.is_empty(), "I: ningun jugador de un cliente tenia arma al irse")
	for player_id: int in _client_hands:
		_expect(
			not PlayerRegistry.is_joined(player_id),
			"I: el jugador %d sigue en la partida" % player_id,
		)
		_last_hand[player_id] = _client_hands[player_id]
		var found: bool = false
		for weapon_id: int in _weapons.get_weapon_ids():
			if _weapons.get_weapon_state(weapon_id) != WeaponAuthority.WeaponState.LOOSE:
				continue
			if _weapons.get_spawn_position(weapon_id).distance_to(_client_hands[player_id]) <= 200.0:
				found = true
				_check_orphan(weapon_id, player_id, "I")
				break
		_expect(found, "I: el arma del jugador %d, que se fue, no quedo suelta" % player_id)
	_expect(
		_weapons.get_weapon_ids().size() >= 1,
		"I: tras irse los clientes no queda ningun arma: '%s'" % _weapons.describe(),
	)
	for weapon_id: int in _weapons.get_weapon_ids():
		_expect(
			_weapons.get_holder(weapon_id) == WeaponAuthority.NO_PLAYER,
			"I: un arma sigue en la mano de alguien que se fue: '%s'" % _weapons.describe(),
		)
	metrics["orphan_distance_px"] = _orphan_distances
	metrics["weapons_after_peers_left"] = _weapons.describe()


func _record_final() -> void:
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(_commit_log)
	metrics["holder_log"] = " ".join(_holder_log)
	metrics["drop_log"] = " ".join(_drop_log)
	metrics["safe_log"] = " ".join(_safe_log)
	metrics["weapons"] = "'%s'" % _weapons.describe()
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["direction_error_deg"] = _direction_errors
	metrics["held_aim_error_deg"] = _aim_errors
	metrics["held_aim_sample_early_ms"] = _aim_sample_early_ms
	metrics["armed_flag_ms"] = _armed_flag_ms
	metrics["grip_worst_px"] = snappedf(_grip_worst, 0.01)
	metrics["grip_frames"] = _grip_frames
	metrics["forged_sent"] = ", ".join(_forged_sent)
	metrics["pickups_requested"] = _weapons.pickups_requested
	metrics["throws_requested"] = _weapons.throws_requested
	metrics["orphan_distance_px"] = _orphan_distances
	metrics["ignored_events"] = _weapons.ignored_events
	metrics["life_log"] = " ".join(_life_log)
	_expect(
		_life_log.size() == 1,
		"aparecieron jugadores en plena ronda %d veces: %s"
		% [_life_log.size(), " ".join(_life_log)],
	)
	_expect(_held_view_missing == 0, "%d recogidas sin arma a la vista" % _held_view_missing)
	_expect(_weapons.ignored_events == 0, "%d eventos de armas no valian" % _weapons.ignored_events)
	_expect(
		_direction_errors.size() == DIRECTIONS,
		"se midieron %d lanzamientos por direccion" % _direction_errors.size(),
	)
	_expect(
		_commit_log.size() == 2,
		"se cerraron %d golpes (se esperaban 2): %s" % [_commit_log.size(), " ".join(_commit_log)],
	)
	if _role != "client":
		metrics["thrown_hits_opened"] = _weapons.thrown_hits_opened
		_expect(
			_weapons.thrown_hits_opened == 2,
			"el host abrio %d golpes" % _weapons.thrown_hits_opened,
		)
		_expect(_combat.get_total_discards() == 0, "CombatAuthority descarto algo")
	# En un proceso que ve al que lanza como titere, la marca "con arma" se midio en cada recogida.
	if not _owns(_thrower_id):
		_expect(_armed_flag_ms.size() >= DIRECTIONS, "la marca 'con arma' se midio pocas veces")

# --- Jugadores ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if _local_players >= 2:
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	if _local_players >= 3:
		_expect(
			_join.join_device(InputRouter.DeviceKind.PAD, PAD_DEVICE),
			"el mando no pudo pedir su jugador",
		)
	await _wait_until(
		_own_players_are.bind(_local_players),
		WAIT_TICKS,
		"tener jugador en el registro",
	)
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _all_ready(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()


## Hora de la maquina en ms, recortada: la misma en todos los procesos de este PC.
func _unix_ms() -> int:
	return posmod(int(Time.get_unix_time_from_system() * 1000.0), UNIX_WRAP_MS)

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


## Espera a que la hora de red llegue a `offset_ms` desde el inicio de la ronda.
func _until_ms(offset_ms: int) -> void:
	while NetManager.now_ms() - _start_ms < offset_ms:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s', armas '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe(), _weapons.describe()],
			)
		await stepped
		waited += 1


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
