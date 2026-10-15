extends Scenario
## Las armas con las reglas de partida (KO, vidas, reaparicion e invencibilidad), por el camino de
## verdad (Main, lobby, RoundFlow, MatchReferee, WeaponAuthority, CombatAuthority). El mismo guion
## corre en local y en red 1+1, con el que pierde las vidas en el host o en el cliente.
##
##   sin argumentos de red   partida local con dos jugadores (KB1 y KB2)
##   --host / --join=...     lo mismo en red; el cliente aporta el segundo jugador
##   --holder=<id> --shooter=<id>   quien pierde las vidas con un arma en la mano y quien le
##                           dispara (por defecto 0 y 1). Actua el proceso que simula a cada uno.
##   --settle-ms=<n>         lo que se espera tras recolocar a alguien antes de dispararle
##
## Una partida a 2 vidas. Pasos:
##   A  el que pierde (H) lleva una espada y el otro (S) una pistola. H sale de la zona de muerte:
##      KO de verdad. La espada deja de estar en su mano en todos los procesos (queda suelta donde
##      estaba, fuera del nivel, y desaparece por estar fuera); H reaparece sin arma.
##   B  H es invencible 2 s: S le dispara (la bala sale y gasta municion, pero 0 %) y despues le
##      lanza la pistola (pasa de largo, 0 %). Ningun golpe se abre.
##   C  acabada la invencibilidad, S recoge otra pistola y le dispara: +6.0 %.
##   D  H recoge una lanza y sale otra vez: se queda sin vidas y eliminado. La lanza no queda en
##      la mano de nadie y la ronda termina con S de ganador.
## Los pasos B y C van por la hora de red a la que acaba la invencibilidad (la fija el host y es la
## misma en todos los procesos). El guion es una corrutina que avanza con cada step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1800
const LINGER_TICKS: int = 240
const RESULT_NAMES: PackedStringArray = ["?", "HIT", "PARRIED", "REFLECTED", "VOID"]
const STOCKS: int = 2
const TIME_LIMIT_S: int = 120
const DROP_Y: float = -170.0
const GIVE_WINDOW_MS: int = 1100
## Lo que se espera, tras cerrar la ventana de recogida, a ver quien se quedo el arma (1 s).
const GIVE_CONFIRM_TICKS: int = 120
const FLOOR_HIP_Y: float = -56.0
const HOLDER_X: float = -150.0
const SHOOTER_X: float = 150.0
## Paso B: S, a 230 px de H (desde ahi dispara y lanza).
const NEAR_X: float = 80.0
const BELOW_BLAST: float = 60.0
const CHEST_OFFSET: Vector2 = Vector2(0.0, -27.0)
const DEFAULT_SETTLE_MS: int = 150
const SHOT_TENTHS: int = 60
const PISTOL_AMMO: int = 15
## Paso B, en ms antes de que acabe la invencibilidad (dura 2000 desde que reaparece): se les
## coloca, S dispara pasado el margen, lanza la pistola 400 ms despues y se comprueba al final.
const PLACE_BEFORE_END_MS: int = 1800
const THROW_AFTER_SHOT_MS: int = 400
## Lo que puede separarse un titere del sitio donde se coloco para darlo por llegado (px).
const IN_PLACE_PX: float = 8.0
## Lo que se espera, ya visto el titere en su sitio, antes de disparar (100 ms).
const IN_PLACE_MARGIN_TICKS: int = 12
const CHECK_BEFORE_END_MS: int = 150

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _referee: MatchReferee = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _role: String = "local"
var _holder_id: int = 0
var _shooter_id: int = 1
var _local_players: int = 1
var _settle_ms: int = DEFAULT_SETTLE_MS
var _tick: int = 0
var _start_ms: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _held_until: Dictionary[int, Dictionary] = { }
var _last_weapon_id: int = 0
var _commit_log: PackedStringArray = PackedStringArray()
var _holder_log: PackedStringArray = PackedStringArray()
var _drop_log: PackedStringArray = PackedStringArray()
var _gone_log: PackedStringArray = PackedStringArray()
var _safe_log: PackedStringArray = PackedStringArray()
var _ko_log: PackedStringArray = PackedStringArray()
var _shot_log: PackedStringArray = PackedStringArray()
var _kos_seen: int = 0
var _shots: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_weapons = _main.get_node("WeaponAuthority") as WeaponAuthority
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_referee = _main.get_referee()
	process_priority = 100
	_holder_id = CmdArgs.get_int("holder", 0)
	_shooter_id = CmdArgs.get_int("shooter", 1)
	_settle_ms = CmdArgs.get_int("settle-ms", DEFAULT_SETTLE_MS)
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
		_local_players = 1
	else:
		_main.start_local_game()
		_local_players = 2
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
	_weapons.auto_pickup_enabled = false
	NetManager.session_ended.connect(_on_session_ended)
	MatchState.player_ko.connect(_on_player_ko)
	_combat.hit_committed.connect(_on_hit_committed)
	_weapons.weapon_announced.connect(_on_weapon_announced)
	_weapons.weapon_picked.connect(_on_weapon_picked)
	_weapons.weapon_dropped.connect(_on_weapon_dropped)
	_weapons.weapon_gone.connect(_on_weapon_gone)
	_weapons.weapon_safe.connect(_on_weapon_safe)
	_weapons.shot_fired.connect(_on_shot_fired)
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
	stepped.emit()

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
		_referee.stocks_per_player = STOCKS
		_referee.time_limit_s = TIME_LIMIT_S
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	if not (PlayerRegistry.is_joined(_holder_id) and PlayerRegistry.is_joined(_shooter_id)):
		await _abort("no existen los jugadores %d y %d" % [_holder_id, _shooter_id])
	_take_inputs()
	await _step_ko_with_weapon()
	await _step_invincible()
	await _step_after_invincible()
	await _step_eliminated_with_weapon()
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vaya el cliente")
	_close()


## A: un KO de verdad con un arma en la mano.
func _step_ko_with_weapon() -> void:
	await _until_ms(1000)
	_place(_holder_id, HOLDER_X)
	_place(_shooter_id, SHOOTER_X)
	await _give(ContentDB.WEAPON_SWORD, HOLDER_X, 1000)
	var sword_id: int = _last_weapon_id
	_expect(_weapons.get_holder(sword_id) == _holder_id, "A: H no lleva la espada")
	await _give(ContentDB.WEAPON_PISTOL, SHOOTER_X, 2400)
	var pistol_id: int = _last_weapon_id
	_expect(_weapons.get_holder(pistol_id) == _shooter_id, "A: S no lleva la pistola")
	_expect(_weapons.get_holder(sword_id) == _holder_id, "A: H ya no lleva la espada")
	await _until_ms(4000)
	var life_before: int = _spawner.get_life_id(_holder_id)
	if _owns(_holder_id):
		_throw_out(_holder_id)
	await _wait_until(_kos_are.bind(1), WAIT_TICKS, "el primer KO")
	await _wait_until(_is_unarmed.bind(_holder_id), 240, "que la espada deje la mano de H")
	_expect(
		_drop_log.size() == 1 and _drop_log[0] == "%d<P%d:suelta" % [sword_id, _holder_id],
		"A: la espada no se solto al morir H: %s" % " ".join(_drop_log),
	)
	_expect(_weapons.get_holder(pistol_id) == _shooter_id, "A: el KO de H le quito la pistola a S")
	# Queda suelta donde el host vio por ultima vez la mano de H. Si eso ya era fuera de la zona de
	# muerte, el host la quita enseguida por estar fuera; si no, se queda en el nivel. Las dos
	# cosas valen (depende de si el aviso de KO llega antes que la ultima posicion de H).
	await _wait_until(_is_spawned.bind(_holder_id), WAIT_TICKS, "que reaparezca H")
	metrics["sword_after_ko"] = "fuera" if _is_gone(sword_id) else "suelta en el nivel"
	_expect(
		_is_gone(sword_id) or _weapons.get_holder(sword_id) == WeaponAuthority.NO_PLAYER,
		"A: la espada sigue en la mano de alguien: '%s'" % _weapons.describe(),
	)
	_expect(
		_spawner.get_life_id(_holder_id) == (life_before + 1) % 256,
		"A: H no esta en una vida nueva",
	)
	_expect_unarmed(_holder_id, "A: al reaparecer")
	_expect(MatchState.get_stocks(_holder_id) == STOCKS - 1, "A: a H no le queda 1 vida")


## B: contra un jugador invencible, ni la bala ni el arma lanzada cuentan.
func _step_invincible() -> void:
	var pistol_id: int = _last_weapon_id
	await _wait_until(_has_invincibility.bind(_holder_id), WAIT_TICKS, "el aviso de invencibilidad")
	var until_ms: int = MatchState.get_invincible_until_ms(_holder_id)
	var refused_before: int = _combat.host_hits_refused
	await _until_net(until_ms - PLACE_BEFORE_END_MS)
	_place(_holder_id, HOLDER_X)
	_place(_shooter_id, NEAR_X)
	var shot_ms: int = until_ms - PLACE_BEFORE_END_MS + _settle_ms + 100
	await _until_net(shot_ms)
	# El titere del otro proceso tarda 130-150 ms en llegar a su sitio: se espera a verlo alli (con plazo) en
	# lugar de contar con que habra llegado a esa hora. Y un rato mas (IN_PLACE_MARGIN_TICKS): el host ve
	# al tirador con el mismo retraso con que este proceso ve al otro, no antes.
	await _wait_until(_players_in_place, WAIT_TICKS, "que los titeres lleguen a su sitio")
	await _wait(IN_PLACE_MARGIN_TICKS)
	_expect(
		MatchState.is_invincible(_holder_id, NetManager.now_ms()),
		"B: H ya no es invencible al dispararle",
	)
	var fired_ms: int = NetManager.now_ms()
	_shoot_at_holder()
	await _until_net(fired_ms + THROW_AFTER_SHOT_MS)
	_expect(_shots == 1, "B: se anunciaron %d disparos (1)" % _shots)
	_expect(
		_weapons.get_ammo(pistol_id) == PISTOL_AMMO - 1,
		"B: a la pistola le quedan %d balas" % _weapons.get_ammo(pistol_id),
	)
	_expect(
		_shot_log.size() == 1 and _shot_log[0].ends_with(">%d" % _holder_id),
		"B: el disparo no iba a H: %s" % " ".join(_shot_log),
	)
	# Y la pistola, lanzada: pasa de largo.
	if _owns(_shooter_id):
		var target: Vector2 = _spawner.get_player_center(_holder_id) + CHEST_OFFSET
		_aim(_shooter_id, (target - _weapons.get_hand_position(_shooter_id)).normalized())
		_press(_shooter_id, WeaponAuthority.BUTTON_THROW, 2)
	await _until_net(until_ms - CHECK_BEFORE_END_MS)
	_expect(_commit_log.is_empty(), "B: se cerro algun golpe: %s" % " ".join(_commit_log))
	_expect(
		MatchState.get_percent_tenths(_holder_id) == 0,
		"B: H, invencible, esta al %.1f %%" % MatchState.get_percent(_holder_id),
	)
	_expect(
		_drop_log.size() == 2 and _drop_log[1] == "%d<P%d:lanzada" % [pistol_id, _shooter_id],
		"B: la pistola no salio lanzada: %s" % " ".join(_drop_log),
	)
	if _role != "client":
		metrics["hits_refused_while_invincible"] = _combat.host_hits_refused - refused_before
		_expect(
			_combat.host_hits_refused - refused_before >= 2,
			"B: el host rechazo %d golpes (el disparo y el arma lanzada)"
			% (_combat.host_hits_refused - refused_before),
		)
		_expect(_weapons.thrown_hits_opened == 0, "B: el arma lanzada abrio un golpe")
		_expect(_weapons.shot_hits_opened == 0, "B: el disparo abrio un golpe")
	metrics["invincible_until_offset_ms"] = until_ms - _start_ms


## C: acabada la invencibilidad, un disparo vuelve a contar.
func _step_after_invincible() -> void:
	var until_ms: int = MatchState.get_invincible_until_ms(_holder_id)
	await _until_net(until_ms + 200)
	_host_remove_all()
	_place(_holder_id, HOLDER_X)
	_place(_shooter_id, SHOOTER_X)
	await _give(ContentDB.WEAPON_PISTOL, SHOOTER_X, until_ms + 300 - _start_ms)
	_expect(_weapons.get_holder(_last_weapon_id) == _shooter_id, "C: S no lleva la pistola nueva")
	_place(_holder_id, HOLDER_X)
	_place(_shooter_id, SHOOTER_X)
	await _until_net(until_ms + 1700 + _settle_ms)
	_expect(not MatchState.is_invincible(_holder_id, NetManager.now_ms()), "C: H sigue invencible")
	_shoot_at_holder()
	await _until_net(until_ms + 2500 + _settle_ms)
	_expect(
		MatchState.get_percent_tenths(_holder_id) == SHOT_TENTHS,
		"C: H esta al %.1f %% (se esperaba 6.0)" % MatchState.get_percent(_holder_id),
	)
	_expect(
		_commit_log.size() == 1
		and _commit_log[0].contains("%d>%d:HIT:%d" % [_shooter_id, _holder_id, SHOT_TENTHS]),
		"C: se esperaba un HIT de 6.0 %%: %s" % " ".join(_commit_log),
	)


## D: H se queda sin vidas con una lanza en la mano.
func _step_eliminated_with_weapon() -> void:
	var from_ms: int = MatchState.get_invincible_until_ms(_holder_id) + 2700 + _settle_ms - _start_ms
	_place(_holder_id, HOLDER_X)
	_place(_shooter_id, SHOOTER_X)
	await _give(ContentDB.WEAPON_SPEAR, HOLDER_X, from_ms)
	var spear_id: int = _last_weapon_id
	_expect(_weapons.get_holder(spear_id) == _holder_id, "D: H no lleva la lanza")
	var drops_before: int = _drop_log.size()
	await _until_ms(from_ms + 1500)
	if _owns(_holder_id):
		_throw_out(_holder_id)
	await _wait_until(_kos_are.bind(2), WAIT_TICKS, "el segundo KO")
	await _wait_until(_is_unarmed.bind(_holder_id), 240, "que la lanza deje la mano de H")
	_expect(
		_drop_log.size() == drops_before + 1
		and _drop_log[-1] == "%d<P%d:suelta" % [spear_id, _holder_id],
		"D: la lanza no se solto al quedar eliminado H: %s" % " ".join(_drop_log),
	)
	_expect(MatchState.get_stocks(_holder_id) == 0, "D: a H le quedan vidas")
	await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el fin de la ronda")
	_expect(
		MatchState.winner_id == _shooter_id,
		"D: la ronda la gana %d (se esperaba %d)" % [MatchState.winner_id, _shooter_id],
	)
	_expect(_spawner.get_player_node(_holder_id) == null, "D: H, eliminado, sigue en el nivel")
	for weapon_id: int in _weapons.get_weapon_ids():
		_expect(
			_weapons.get_holder(weapon_id) != _holder_id,
			"D: un arma sigue en la mano de H: '%s'" % _weapons.describe(),
		)
	metrics["weapons_at_round_end"] = "'%s'" % _weapons.describe()
	metrics["stocks"] = MatchState.describe_stocks()
	metrics["winner"] = MatchState.winner_id
	await _wait_until(_is_phase.bind(MatchState.Phase.LOBBY), WAIT_TICKS, "volver al lobby")
	metrics["weapons_in_lobby"] = "'%s'" % _weapons.describe()
	_expect(_weapons.get_weapon_ids().is_empty(), "D: quedan armas en el lobby")

# --- Lo que hace cada proceso con sus jugadores ---


func _take_inputs() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])


## Lleva a un jugador de este proceso al suelo del nivel, de pie en esa x y parado.
func _place(player_id: int, x: float) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		return
	var offset: Vector2 = Vector2(x, FLOOR_HIP_Y) - stickman.get_center()
	if offset.length() > 0.5:
		stickman.teleport(offset)
		stickman.set_uniform_velocity(Vector2.ZERO)


## Deja a un jugador de este proceso por debajo de la zona de muerte.
func _throw_out(player_id: int) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		_problems.append("no hay stickman del jugador %d que sacar del nivel" % player_id)
		return
	var bottom: float = _main.get_level().blast_rect.end.y
	stickman.teleport(Vector2(0.0, bottom + BELOW_BLAST - stickman.get_center().y))


func _aim(player_id: int, direction: Vector2) -> void:
	if _inputs.has(player_id):
		_inputs[player_id].aim = direction


func _press(player_id: int, button: StringName, ticks: int) -> void:
	if not _inputs.has(player_id):
		return
	var held: Dictionary = _held_until.get_or_add(player_id, { })
	held[button] = _tick + 1 + ticks
	_inputs[player_id].set_held(button, true)


## (Proceso de S) Apunta al pecho de H tal como lo ve ahora y aprieta el gatillo.
## Verdadero cuando el jugador de otro proceso que interviene en el paso B esta en el sitio donde lo
## coloco su proceso (H en HOLDER_X, S en NEAR_X), a menos de IN_PLACE_PX.
func _players_in_place() -> bool:
	for pair: Array in [[_holder_id, HOLDER_X], [_shooter_id, NEAR_X]]:
		var player_id: int = pair[0]
		if _owns(player_id):
			continue
		var wanted_x: float = pair[1]
		if absf(_spawner.get_player_center(player_id).x - wanted_x) > IN_PLACE_PX:
			return false
	return true


func _shoot_at_holder() -> void:
	if not _owns(_shooter_id):
		return
	var target: Vector2 = _spawner.get_player_center(_holder_id) + CHEST_OFFSET
	var aim: Vector2 = (target - _spawner.get_player_center(_shooter_id)).normalized()
	for pass_index: int in 4:
		var origin: Vector2 = _weapons.get_shot_origin(_shooter_id, aim)
		if origin.is_finite():
			aim = (target - origin).normalized()
	_aim(_shooter_id, aim)
	_press(_shooter_id, WeaponAuthority.BUTTON_FIRE, 2)


## El host suelta un arma de esa clase sobre esa x a la hora `from_ms` de la ronda y se abre la
## recogida un rato. Acaba en from_ms + 1300.
func _give(kind: int, x: float, from_ms: int) -> void:
	await _until_ms(from_ms)
	if _role != "client":
		_weapons.host_spawn_weapon(kind, Vector2(x, DROP_Y))
	await _until_ms(from_ms + 100)
	await _lag_give()
	_weapons.auto_pickup_enabled = true
	await _until_ms(from_ms + GIVE_WINDOW_MS)
	_weapons.auto_pickup_enabled = false
	# La confirmacion del host (WEAPON_PICKED) llega despues de pedirla: se espera a verla (con plazo) en
	# lugar de mirar a la hora justa en que se cierra la ventana (con mala red llegaba despues).
	await _wait_until(_last_weapon_has_holder, GIVE_CONFIRM_TICKS, "que alguien recoja el arma")
	await _until_ms(from_ms + 1300)


## Verdadero cuando el ultimo arma anunciada ya tiene dueno en este proceso.
func _last_weapon_has_holder() -> bool:
	return _weapons.get_holder(_last_weapon_id) != WeaponAuthority.NO_PLAYER


## (Corrutina) Con --give-late=<ticks> (prueba de regresion), el proceso que NO es el host abre la
## recogida esos ticks mas tarde: pide el arma casi al final de la ventana y su confirmacion llega
## despues de la hora en que acaba.
func _lag_give() -> void:
	if not NetManager.is_host():
		await _wait(CmdArgs.get_int("give-late", 0))


func _host_remove_all() -> void:
	if _role == "client":
		return
	for weapon_id: int in _weapons.get_weapon_ids():
		_weapons.host_remove_weapon(weapon_id)

# --- Medidas ---


func _on_weapon_announced(weapon_id: int) -> void:
	_last_weapon_id = weapon_id


func _on_weapon_picked(weapon_id: int, player_id: int) -> void:
	_holder_log.append("%d>P%d" % [weapon_id, player_id])


func _on_weapon_dropped(weapon_id: int, player_id: int, thrown: bool) -> void:
	_drop_log.append("%d<P%d:%s" % [weapon_id, player_id, "lanzada" if thrown else "suelta"])


func _on_weapon_gone(weapon_id: int, reason: int) -> void:
	# Las que quita el guion a proposito no cuentan.
	if reason != WeaponMessages.GoneReason.REMOVED:
		_gone_log.append("%d:%d" % [weapon_id, reason])


func _on_weapon_safe(weapon_id: int, reason: int) -> void:
	_safe_log.append("%d:%s" % [weapon_id, WeaponMessages.SafeReason.find_key(reason)])


func _on_shot_fired(shot: WeaponMessages.Shot) -> void:
	_shots += 1
	_shot_log.append(
		"%d:P%d>%s"
		% [
			shot.weapon_id,
			shot.player_id,
			"-" if shot.victim_id == WeaponMessages.NO_PLAYER else str(shot.victim_id),
		],
	)


func _on_player_ko(ko: Protocol.KoEvent) -> void:
	_kos_seen += 1
	_ko_log.append("P%d:%d" % [ko.victim_id, ko.stocks_left])


func _on_player_spawned(player_id: int, _node: Node2D) -> void:
	# El stickman nuevo de un jugador de este proceso necesita su entrada.
	if _inputs.has(player_id) and MatchState.phase == MatchState.Phase.PLAYING:
		_spawner.set_player_input.call_deferred(player_id, _inputs[player_id])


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


func _record_final() -> void:
	metrics["commit_log"] = " ".join(_commit_log)
	metrics["holder_log"] = " ".join(_holder_log)
	metrics["drop_log"] = " ".join(_drop_log)
	metrics["gone_log"] = " ".join(_gone_log) if not _gone_log.is_empty() else "-"
	metrics["safe_log"] = " ".join(_safe_log)
	metrics["shot_log"] = " ".join(_shot_log)
	metrics["ko_log"] = " ".join(_ko_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["ignored_events"] = _weapons.ignored_events
	_expect(_weapons.ignored_events == 0, "%d eventos de armas no valian" % _weapons.ignored_events)
	_expect(_ko_log.size() == 2, "se vieron %d KO (2): %s" % [_ko_log.size(), " ".join(_ko_log)])
	if _role != "client":
		metrics["weapon_discards"] = _weapons.describe_discards()
		_expect(_combat.get_total_discards() == 0, "CombatAuthority descarto algo")

# --- Jugadores ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if _local_players >= 2:
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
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


func _kos_are(count: int) -> bool:
	return _kos_seen >= count


func _is_spawned(player_id: int) -> bool:
	return _spawner.get_player_node(player_id) != null


func _is_unarmed(player_id: int) -> bool:
	return _weapons.get_held_weapon_id(player_id) == WeaponMessages.NO_WEAPON


func _is_gone(weapon_id: int) -> bool:
	return not _weapons.get_weapon_ids().has(weapon_id)


func _has_invincibility(player_id: int) -> bool:
	return (
		MatchState.get_invincible_life(player_id) == _spawner.get_life_id(player_id)
		and MatchState.get_invincible_until_ms(player_id) > 0
	)


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


## Espera a que la hora de red llegue a `offset_ms` desde el inicio de la ronda.
func _until_ms(offset_ms: int) -> void:
	await _until_net(_start_ms + offset_ms)


func _until_net(time_ms: int) -> void:
	while NetManager.now_ms() < time_ms:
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
				"tiempo agotado esperando %s: fase %s, vidas '%s', armas '%s'"
				% [what, MatchState.describe(), MatchState.describe_stocks(), _weapons.describe()],
			)
		await stepped
		waited += 1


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
