extends Scenario
## La espada y la lanza, por el camino de verdad (Main, lobby, RoundFlow, WeaponAuthority,
## CombatAuthority). El mismo guion corre en local, en red 1+1, en red 2+1 y con mala red: un
## jugador (el atacante) golpea a otro (la victima) con cada arma, y todos los procesos deben
## acabar con el mismo % y los mismos registros.
##
##   sin argumentos de red   partida local con tres jugadores (KB1, KB2 y un mando)
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto, 2 para "2 + 1"
##   --attacker=<id> --victim=<id>   quien golpea y quien recibe (por defecto 0 y 1)
##   --settle-ms=<n>         lo que se espera tras recolocar a alguien antes de golpearle (150 por
##                           defecto; con mala red hace falta mas: al rival se le ve mas tarde)
##   --reach-distance=<n>    solo para medir: la distancia de la prueba de alcance (pasos A y C) en
##                           vez de REACH_DISTANCE. El gate usa la constante.
## En local, las semillas pares ponen al atacante a la derecha (todo espejado).
##
## Todo va por la hora de red desde el inicio de la ronda. Pasos:
##   0  sin arma, peticiones falsas de espadazo y de lanzazo: descartadas; el punetazo de siempre
##      suma 5.0 %
##   A  espada a 125 px de la victima (de pie): no llega (alcance 90)
##   B  la victima levanta el escudo: el espadazo queda PARRIED y castigan al atacante
##   C  lanza a los mismos 125 px: llega (alcance 140) y suma 8.0 % exacto
##   D  lanza la lanza a la victima: +9.0 %
##   E  con la espada en la mano, peticiones falsas de punetazo y de lanzazo: descartadas; el
##      espadazo suma 12.0 % exacto
##   F  lanza la espada a la victima: +14.0 %
##   G  otra vez sin arma, el boton de atacar vuelve a dar el punetazo
## Tras un golpe que la lanza, a la victima se la recoloca y se le apunta a donde este (de pie o
## aun en el suelo): el guion no depende de lo que tarde en levantarse.
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const LINGER_TICKS: int = 240
const PAD_DEVICE: int = 0
const RESULT_NAMES: PackedStringArray = ["?", "HIT", "PARRIED", "REFLECTED", "VOID"]
const DROP_Y: float = -170.0
const GIVE_WINDOW_MS: int = 1100
## Lo que se espera, tras cerrar la ventana de recogida, a ver quien se quedo el arma (1 s).
const GIVE_CONFIRM_TICKS: int = 120
## Cadera de un jugador de pie en el suelo del nivel de prueba.
const FLOOR_HIP_Y: float = -56.0
const FAR_X: float = 560.0
## Separacion entre los dos para golpear, para la prueba de alcance, para lanzar y para el punetazo.
const HIT_DISTANCE: float = 40.0
const REACH_DISTANCE: float = 125.0
const THROW_DISTANCE: float = 230.0
const PUNCH_DISTANCE: float = 50.0
## Un arma lanzada cae esto por el camino (px): se apunta ese poco por encima.
const THROW_RISE: float = 30.0
const DEFAULT_SETTLE_MS: int = 150
const MAX_STANDING_ERROR: float = 8.0
const SWORD_TENTHS: int = 120
const SPEAR_TENTHS: int = 80
const SWORD_THROWN_TENTHS: int = 140
const SPEAR_THROWN_TENTHS: int = 90
const JAB_TENTHS: int = 50

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _combat: CombatAuthority = null
var _weapons: WeaponAuthority = null
var _role: String = "local"
var _attacker_id: int = 0
var _victim_id: int = 1
var _local_players: int = 1
var _side: int = 1
var _settle_ms: int = DEFAULT_SETTLE_MS
## Distancia de la prueba de alcance (--reach-distance la cambia solo para medir; el gate usa la constante).
var _reach_distance: float = REACH_DISTANCE
var _tick: int = 0
var _start_ms: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _held_until: Dictionary[int, Dictionary] = { }
var _last_weapon_id: int = 0
var _commit_log: PackedStringArray = PackedStringArray()
var _holder_log: PackedStringArray = PackedStringArray()
var _safe_log: PackedStringArray = PackedStringArray()
## Ataque que dio el atacante en cada golpe del guion (id de ContentDB), visto por su proceso.
var _attack_ids: Array[int] = []
var _hits_applied: int = 0
var _expected_tenths: int = 0
var _expected_commits: int = 0
var _forged_sent: PackedStringArray = PackedStringArray()
var _forged_expected: int = 0
var _standing_errors: Array[float] = []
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
	process_priority = 100
	_attacker_id = CmdArgs.get_int("attacker", 0)
	_victim_id = CmdArgs.get_int("victim", 1)
	_settle_ms = CmdArgs.get_int("settle-ms", DEFAULT_SETTLE_MS)
	_reach_distance = float(CmdArgs.get_int("reach-distance", roundi(REACH_DISTANCE)))
	metrics["reach_distance"] = _reach_distance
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
	_weapons.weapon_safe.connect(_on_weapon_safe)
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
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	if not (PlayerRegistry.is_joined(_attacker_id) and PlayerRegistry.is_joined(_victim_id)):
		await _abort("no existen el atacante (%d) y la victima (%d)" % [_attacker_id, _victim_id])
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
		if player_id != _attacker_id and player_id != _victim_id:
			_place(player_id, Vector2(_side * FAR_X, FLOOR_HIP_Y))
	var at_ms: int = await _step_unarmed(1000)
	at_ms = await _step_sword_reach(at_ms)
	at_ms = await _step_sword_parry(at_ms)
	at_ms = await _step_spear_reach(at_ms)
	at_ms = await _step_throw(at_ms, "D", SPEAR_THROWN_TENTHS)
	at_ms = await _step_sword_hit(at_ms)
	at_ms = await _step_throw(at_ms, "F", SWORD_THROWN_TENTHS)
	at_ms = await _step_punch_again(at_ms)
	await _until_ms(at_ms + 300)
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


## 0: sin arma no valen los ataques de las armas; el punetazo de siempre suma 5.0 %.
func _step_unarmed(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place_pair(PUNCH_DISTANCE)
	await _until_ms(from_ms + 300)
	if _owns(_attacker_id):
		_forge("espadazo sin espada", _attacker_id, _victim_id, ContentDB.ATTACK_SWORD)
	if _owns(_victim_id):
		_forge("lanzazo sin lanza", _victim_id, _attacker_id, ContentDB.ATTACK_SPEAR)
	_forged_expected += 2
	await _attack_at(from_ms + 500, "0", PUNCH_DISTANCE)
	_expected_tenths += JAB_TENTHS
	_expected_commits += 1
	await _until_ms(from_ms + 1300 + _settle_ms)
	_expect_totals("0: el punetazo sin arma")
	_expect_last_hit("0")
	return from_ms + 1500 + _settle_ms


## A: con la espada, a 125 px, el golpe no llega.
func _step_sword_reach(from_ms: int) -> int:
	await _give_weapon(ContentDB.WEAPON_SWORD, from_ms, _reach_distance)
	_expect_holding("A", ContentDB.WEAPON_SWORD)
	_check_victim_standing("A")
	var seq_before: int = _get_attack_seq()
	await _attack_at(from_ms + 1300, "A", _reach_distance)
	await _until_ms(from_ms + 2100 + _settle_ms)
	_expect_totals("A: el espadazo a %.0f px" % _reach_distance)
	if _owns(_attacker_id):
		_expect(_get_attack_seq() == seq_before + 1, "A: el atacante no llego a dar el espadazo")
	return from_ms + 2200 + _settle_ms


## B: la victima levanta el escudo hacia el atacante y el espadazo queda parado.
func _step_sword_parry(from_ms: int) -> int:
	await _until_ms(from_ms)
	_place_pair(HIT_DISTANCE)
	_aim(_victim_id, Vector2(-_side, 0.0))
	await _until_ms(from_ms + 300 + _settle_ms)
	_press(_victim_id, ShieldController.BUTTON, 110)
	await _until_ms(from_ms + 500 + _settle_ms)
	if _owns(_victim_id):
		_expect(_spawner.get_stickman(_victim_id).is_shield_up(), "B: el escudo no esta levantado")
	_strike("B")
	_expected_commits += 1
	await _until_ms(from_ms + 1500 + _settle_ms)
	_expect_totals("B: el espadazo contra el escudo")
	_expect(
		_commit_log.size() > 0
		and _commit_log[-1].contains("%d>%d:PARRIED:" % [_attacker_id, _victim_id]),
		"B: se esperaba un golpe PARRIED y hay: %s" % " ".join(_commit_log),
	)
	if _role != "client":
		_expect(
			_combat.host_get_parry_lock_until_ms(_attacker_id) != 0,
			"B: el host no castigo al atacante por el espadazo parado",
		)
	_aim(_victim_id, Vector2.ZERO)
	return from_ms + 2200 + _settle_ms


## C: con la lanza, a los mismos 125 px, el golpe llega: 8.0 % exacto.
func _step_spear_reach(from_ms: int) -> int:
	await _give_weapon(ContentDB.WEAPON_SPEAR, from_ms, _reach_distance)
	_expect_holding("C", ContentDB.WEAPON_SPEAR)
	_check_victim_standing("C")
	await _attack_at(from_ms + 1300, "C", _reach_distance)
	_expected_tenths += SPEAR_TENTHS
	_expected_commits += 1
	await _until_ms(from_ms + 2100 + _settle_ms)
	_expect_totals("C: el lanzazo a %.0f px" % _reach_distance)
	_expect_last_hit("C")
	return from_ms + 2200 + _settle_ms


## D y F: lanza el arma que lleva a la victima, a 230 px.
func _step_throw(from_ms: int, label: String, tenths: int) -> int:
	var weapon_id: int = _last_weapon_id
	await _until_ms(from_ms + 1200)
	_place_pair(THROW_DISTANCE)
	await _until_ms(from_ms + 1200 + _settle_ms + 200)
	_expect(
		_weapons.get_holder(weapon_id) == _attacker_id,
		"%s: el atacante no lleva el arma" % label,
	)
	if _owns(_attacker_id):
		var target: Vector2 = _spawner.get_player_center(_victim_id) + Vector2(0.0, -THROW_RISE)
		_aim(_attacker_id, (target - _weapons.get_hand_position(_attacker_id)).normalized())
		_press(_attacker_id, WeaponAuthority.BUTTON_THROW, 2)
	_expected_tenths += tenths
	_expected_commits += 1
	await _until_ms(from_ms + 2300 + _settle_ms)
	_expect_totals("%s: el arma lanzada" % label)
	_expect_last_hit(label)
	_expect(
		_weapons.get_weapon_state(weapon_id) == WeaponAuthority.WeaponState.LOOSE
		and _weapons.get_thrown_by(weapon_id) == WeaponAuthority.NO_PLAYER,
		"%s: tras dar a la victima el arma no es un arma suelta normal: '%s'"
		% [label, _weapons.describe()],
	)
	_expect(
		_safe_log.size() > 0 and _safe_log[-1] == "%d:HIT" % weapon_id,
		"%s: el arma lanzada no acabo en HIT: %s" % [label, str(_safe_log)],
	)
	return from_ms + 2500 + _settle_ms


## E: con la espada solo vale el espadazo, que suma 12.0 % exacto.
func _step_sword_hit(from_ms: int) -> int:
	await _give_weapon(ContentDB.WEAPON_SWORD, from_ms, REACH_DISTANCE)
	_expect_holding("E", ContentDB.WEAPON_SWORD)
	if _owns(_attacker_id):
		_forge("punetazo con la espada en la mano", _attacker_id, _victim_id, ContentDB.ATTACK_JAB)
		_forge("lanzazo con la espada en la mano", _attacker_id, _victim_id, ContentDB.ATTACK_SPEAR)
	_forged_expected += 2
	await _attack_at(from_ms + 1500, "E", HIT_DISTANCE)
	_expected_tenths += SWORD_TENTHS
	_expected_commits += 1
	await _until_ms(from_ms + 2300 + _settle_ms)
	_expect_totals("E: el espadazo")
	_expect_last_hit("E")
	return from_ms + 2400 + _settle_ms


## G: otra vez sin arma, el boton de atacar vuelve a dar el punetazo (al aire).
func _step_punch_again(from_ms: int) -> int:
	await _until_ms(from_ms + 300)
	_expect(
		_weapons.get_held_weapon_id(_attacker_id) == WeaponMessages.NO_WEAPON,
		"G: el atacante sigue con un arma",
	)
	if _owns(_attacker_id):
		_expect(not _spawner.get_stickman(_attacker_id).is_armed(), "G: el stickman sigue armado")
		_aim(_attacker_id, Vector2(-_side * 0.3, -1.0).normalized())
		_press(_attacker_id, AttackController.BUTTON, 3)
		_watch_attack("G")
	await _until_ms(from_ms + 1000)
	_expect_totals("G: el punetazo al aire")
	return from_ms + 1100

# --- Lo que hace cada proceso con sus jugadores ---


func _attacker_at(distance: float) -> Vector2:
	return Vector2(-_side * distance * 0.5, FLOOR_HIP_Y)


func _victim_at(distance: float) -> Vector2:
	return Vector2(_side * distance * 0.5, FLOOR_HIP_Y)


## Los dos en el suelo, a `distance` px, cada uno en su lado.
func _place_pair(distance: float) -> void:
	_place(_attacker_id, _attacker_at(distance))
	_place(_victim_id, _victim_at(distance))


## Lleva a un jugador de este proceso a ese sitio (su cadera), parado.
func _place(player_id: int, at: Vector2) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		return
	var offset: Vector2 = at - stickman.get_center()
	if offset.length() > 0.5:
		stickman.teleport(offset)
		stickman.set_uniform_velocity(Vector2.ZERO)


func _aim(player_id: int, direction: Vector2) -> void:
	if _inputs.has(player_id):
		_inputs[player_id].aim = direction


func _press(player_id: int, button: StringName, ticks: int) -> void:
	if not _inputs.has(player_id):
		return
	var held: Dictionary = _held_until.get_or_add(player_id, { })
	held[button] = _tick + 1 + ticks
	_inputs[player_id].set_held(button, true)


## El host quita las armas que haya, suelta una de esa clase sobre el atacante (con los dos ya a
## `distance` px: lo bastante lejos para que la victima no la toque) y se abre la recogida un rato.
## Acaba en from_ms + 1300.
func _give_weapon(kind: int, from_ms: int, distance: float) -> void:
	await _until_ms(from_ms)
	_place_pair(distance)
	if _role != "client":
		for weapon_id: int in _weapons.get_weapon_ids():
			_weapons.host_remove_weapon(weapon_id)
		_weapons.host_spawn_weapon(kind, Vector2(_attacker_at(distance).x, DROP_Y))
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


## A la hora `at_ms` pone a los dos a `distance` px y, pasado el margen, el atacante golpea.
func _attack_at(at_ms: int, label: String, distance: float) -> void:
	await _until_ms(at_ms)
	_place_pair(distance)
	await _until_ms(at_ms + _settle_ms)
	_strike(label)


## (Proceso del atacante) Apunta a la victima tal como la ve ahora y da un toque al boton de atacar.
func _strike(label: String) -> void:
	if not _owns(_attacker_id):
		return
	var attacker: Stickman = _spawner.get_stickman(_attacker_id)
	var target: Vector2 = _spawner.get_player_center(_victim_id)
	_aim(_attacker_id, (target - attacker.get_aim_origin()).normalized())
	_press(_attacker_id, AttackController.BUTTON, 3)
	_watch_attack(label)


## (Proceso del atacante) Apunta que ataque sale de ese toque.
func _watch_attack(label: String) -> void:
	await _wait(9)
	var attacker: Stickman = _spawner.get_stickman(_attacker_id)
	if attacker == null or not attacker.is_attacking():
		_problems.append("%s: el atacante no esta atacando tras el toque" % label)
		return
	_attack_ids.append(attacker.get_attack_id())


func _get_attack_seq() -> int:
	var stickman: Stickman = _spawner.get_stickman(_attacker_id)
	return stickman.get_attack_seq() if stickman != null else 0


## Una peticion de golpe que el host aceptaria si ese jugador pudiera dar ese ataque.
func _forge(label: String, attacker_id: int, victim_id: int, attack_id: int) -> void:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = attacker_id
	request.attacker_life = _spawner.get_life_id(attacker_id)
	request.victim_id = victim_id
	request.victim_life = _spawner.get_life_id(victim_id)
	request.attack_id = attack_id
	request.attack_seq = _spawner.get_stickman(attacker_id).get_attack_seq() + 1
	request.hit_position = _spawner.get_player_center(victim_id)
	request.facing = _side
	_forged_sent.append(label)
	NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))

# --- Medidas ---


func _on_weapon_announced(weapon_id: int) -> void:
	_last_weapon_id = weapon_id


func _on_weapon_picked(weapon_id: int, player_id: int) -> void:
	_holder_log.append("%d>P%d" % [weapon_id, player_id])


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


## El atacante lleva esa arma, a la vista y sin numero de municion; su stickman da el ataque del arma.
func _expect_holding(moment: String, kind: int) -> void:
	var weapon_id: int = _weapons.get_held_weapon_id(_attacker_id)
	var data: WeaponData = _weapons.get_weapon_data(weapon_id)
	_expect(
		weapon_id == _last_weapon_id and data != null and data.id == kind,
		"%s: el atacante no lleva el arma %d: '%s'" % [moment, kind, _weapons.describe()],
	)
	var held: HeldWeapon = _weapons.get_held_view(_attacker_id)
	_expect(held != null, "%s: el arma no se ve en la mano" % moment)
	_expect(
		AmmoHud.get_ammo_text(_weapons, _attacker_id) == "",
		"%s: un arma sin municion ensena un numero" % moment,
	)
	var stickman: Stickman = _spawner.get_stickman(_attacker_id)
	if stickman != null:
		_expect(stickman.is_armed(), "%s: el stickman no esta armado" % moment)


## (Proceso de la victima) Esta de pie y quieta: la prueba de alcance mide contra un rival de pie.
func _check_victim_standing(moment: String) -> void:
	var victim: Stickman = _spawner.get_stickman(_victim_id)
	if victim == null:
		return
	var error: float = absf(victim.get_center().y - FLOOR_HIP_Y)
	_standing_errors.append(snappedf(error, 0.1))
	_expect(
		error <= MAX_STANDING_ERROR and not victim.is_stunned(),
		"%s: la victima no esta de pie (cadera a %.1f px de su altura)" % [moment, error],
	)


## El % de los dos y el numero de golpes cerrados son los que lleva la cuenta del guion.
func _expect_totals(moment: String) -> void:
	_expect(
		MatchState.get_percent_tenths(_victim_id) == _expected_tenths,
		"%s: la victima esta al %.1f %% (se esperaba %.1f)"
		% [moment, MatchState.get_percent(_victim_id), _expected_tenths / 10.0],
	)
	_expect(
		MatchState.get_percent_tenths(_attacker_id) == 0,
		"%s: el atacante tiene %.1f %%" % [moment, MatchState.get_percent(_attacker_id)],
	)
	_expect(
		_commit_log.size() == _expected_commits,
		"%s: hay %d golpes cerrados (se esperaban %d): %s"
		% [moment, _commit_log.size(), _expected_commits, " ".join(_commit_log)],
	)


func _expect_last_hit(moment: String) -> void:
	_expect(
		_commit_log.size() > 0
		and _commit_log[-1].contains("%d>%d:HIT:%d" % [_attacker_id, _victim_id, _expected_tenths]),
		"%s: el ultimo golpe no es un HIT que deja a la victima al %.1f %%: %s"
		% [moment, _expected_tenths / 10.0, " ".join(_commit_log)],
	)


func _record_final() -> void:
	var sim_on: bool = NetManager.is_online() and NetManager.get_net_sim().is_enabled()
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(_commit_log)
	metrics["holder_log"] = " ".join(_holder_log)
	metrics["safe_log"] = " ".join(_safe_log)
	metrics["weapons"] = "'%s'" % _weapons.describe()
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["net_sim"] = NetManager.get_net_sim().describe() if sim_on else "apagado"
	metrics["attack_ids"] = _attack_ids
	metrics["forged_sent"] = ", ".join(_forged_sent)
	metrics["standing_error_px"] = _standing_errors
	metrics["ignored_events"] = _weapons.ignored_events
	_expect(_weapons.ignored_events == 0, "%d eventos de armas no valian" % _weapons.ignored_events)
	_expect(
		_holder_log.size() == 3,
		"el atacante recogio %d armas (se esperaban 3): %s"
		% [_holder_log.size(), " ".join(_holder_log)],
	)
	if _owns(_attacker_id):
		var expected: Array[int] = [
			ContentDB.ATTACK_JAB,
			ContentDB.ATTACK_SWORD,
			ContentDB.ATTACK_SWORD,
			ContentDB.ATTACK_SPEAR,
			ContentDB.ATTACK_SWORD,
			ContentDB.ATTACK_JAB,
		]
		_expect(
			_attack_ids == expected,
			"los ataques que salieron son %s (se esperaba %s)" % [_attack_ids, expected],
		)
	if _owns(_victim_id):
		_expect(_hits_applied == 5, "la victima reacciono a %d golpes (5)" % _hits_applied)
	if _role != "client":
		var wanted: String = "WRONG_WEAPON:%d" % _forged_expected
		metrics["combat_discards"] = _combat.describe_discards()
		metrics["weapon_discards"] = _weapons.describe_discards()
		metrics["thrown_hits_opened"] = _weapons.thrown_hits_opened
		_expect(
			_combat.describe_discards() == wanted,
			"CombatAuthority descarto '%s' (se esperaba '%s')"
			% [_combat.describe_discards(), wanted],
		)
		_expect(
			_weapons.describe_discards() == "",
			"WeaponAuthority descarto '%s'" % _weapons.describe_discards(),
		)
		_expect(
			_weapons.thrown_hits_opened == 2,
			"el host abrio %d golpes de arma lanzada" % _weapons.thrown_hits_opened,
		)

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

# --- Avance y cierre ---


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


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
