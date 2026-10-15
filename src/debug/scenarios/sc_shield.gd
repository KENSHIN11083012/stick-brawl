extends Scenario
## El escudo (bloquear) de punta a punta, por el camino de verdad (Main, lobby, RoundFlow, nivel de
## prueba, CombatAuthority), igual en local y en red:
##
##   sin argumentos de red   partida local con dos jugadores
##   --host / --join=...     en red, un jugador por proceso
##   --attacker=<id> --defender=<id>   quien pega y quien se defiende (por defecto 0 y 1)
##   --close-up              acerca la camara a los dos (para mirar el escudo en una captura)
##   --strong-late=<ticks>   (prueba de regresion) el atacante pulsa el golpe fuerte del paso 5 esos ticks tarde.
##   --stall-ms=<ms>         (prueba de regresion, en red) el proceso que NO maneja al que se defiende se
##                           queda parado esos ms justo antes de que el escudo del paso 6 se baje.
##
## Cada proceso maneja solo a sus jugadores, con entradas de guion, y todo va por la hora de red
## desde el inicio de la ronda (la misma en todos). El que se defiende esta en el centro de la
## plataforma y el atacante a 57 px, cara a cara: a su izquierda con semilla impar y a su derecha
## con semilla par (todo espejado). El guion:
##   1  escudo hacia el atacante. Jab: PARRIED. El atacante machaca el boton: su siguiente ataque
##      no sale hasta 0.5 s despues de enterarse (y a media espera envia una peticion de golpe
##      falsa: el host la descarta por PARRY_LOCKOUT). Ese segundo jab tambien da en el escudo. El
##      escudo, que sigue mantenido, se baja solo al segundo de pulsarlo. Pulsar otra vez durante
##      el cooldown no hace nada, ni seguir manteniendo cuando el cooldown acaba.
##   2  escudo otra vez. Golpe fuerte: PARRIED. Se suelta el escudo antes de tiempo y se machaca el
##      boton: no vuelve a levantarse hasta 1 s despues de soltarlo.
##   3  con ese escudo arriba, un jab; el que se defiende suelta el escudo justo antes: el golpe
##      llega 5 ticks despues de bajarse (en red, mas) y es un HIT normal.
##   4  el que se defiende ataca hacia el otro lado y pulsa bloquear a mitad del golpe: no se
##      levanta. Despues levanta el escudo hacia el otro lado (de espaldas al atacante) y pulsa
##      atacar: no ataca.
##   5  con ese escudo de espaldas, un jab del atacante: HIT (le llega por detras) y el escudo se
##      baja por el aturdimiento. Otro escudo de espaldas y un golpe fuerte: HIT, sale lanzado, y
##      aturdido no puede levantar el escudo por mucho que pulse.
##   6  un jab mas, y el que se defiende levanta el escudo cuando el golpe ya va de camino (5 ticks
##      despues de que el atacante pulse): PARRIED. En red, el atacante vio entrar ese golpe (a su
##      rival lo ve con retraso, todavia sin escudo): es lo esperado, la defensa se decide en la
##      pantalla del que se defiende.
## Lo que se comprueba en cada proceso: el % de todos tras cada golpe (lo decide el host: 0, 0, 0,
## 5, 10, 23 y 23 %), el mismo registro de golpes confirmados en todos (lo cruza run_net_pair.ps1), y
## segun el papel: quien se defiende, que un golpe bloqueado no lo mueve ni lo aturde y los tiempos
## del escudo; quien ataca, su castigo; quien ve al que se defiende como titere, que el escudo
## aparece y desaparece cuando toca y mira hacia donde debe.
## Con --net-sim (mala red) los golpes llegan mas tarde y alguno puede caer en otro momento del
## guion: ahi no se exige la lista exacta de resultados, sino que cada resultado sea el que vio el
## proceso del que se defiende (escudo arriba y atacante delante = PARRIED) y que todos acaben con
## el mismo registro. Se anota cuantas veces el atacante "vio" entrar un golpe que fue bloqueado.

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const HIT_DISTANCE: float = 57.0
const TICK_MS: float = 1000.0 / 120.0
const RESULT_NAMES: PackedStringArray = ["?", "HIT", "PARRIED", "REFLECTED", "VOID"]
## El guion, en ms de red desde el inicio de la ronda.
const PLACE_MS: Array[int] = [1500, 2600, 5150, 7150, 9350, 10650, 13300]
const R1_BLOCK_MS: int = 2900
const R1_JAB_MS: int = 2950
const R1_REPRESS_MS: int = 4300
const R1_CHECK_MS: int = 5100
const R2_BLOCK_MS: int = 5300
const R2_STRONG_MS: int = 5350
const R2_RELEASE_MS: int = 6000
const R3_JAB_MS: int = 7400
const R4_ATTACK_MS: int = 8700
const R4_SHIELD_MS: int = 9200
const R5_JAB_MS: int = 9500
const R5_CHECK_MS: int = 9950
const R5_SHIELD_MS: int = 10800
const R5_STRONG_MS: int = 10900
const R5_MASH_MS: int = 11450
const R6_JAB_MS: int = 13700
const R6_RELEASE_MS: int = 14200
const END_MS: int = 14600
## Ticks que dura un toque de atacar y lo que se mantiene para el golpe fuerte.
const TAP_TICKS: int = 2
const STRONG_HOLD_TICKS: int = 45
## En el paso 3: el que se defiende suelta el escudo estos ticks despues de que el atacante pulse.
## El jab sale al soltar (TAP_TICKS despues) y el golpe se decide 9 ticks mas tarde: 5 ticks despues
## de bajarse el escudo.
const R3_RELEASE_AFTER_TICKS: int = 6
const R3_EXPECTED_GAP_TICKS: int = 5
## En el paso 6: el que se defiende pulsa bloquear estos ticks despues de que el atacante pulse. El
## escudo protege 2 ticks despues y el golpe se decide 12 ticks despues de pulsar: llega justo.
const R6_BLOCK_AFTER_TICKS: int = 5
## Lo que el atacante espera, desde que se entera del bloqueo, para enviar la peticion falsa (ms):
## pasado el cooldown del jab (300 - 100 de tolerancia) y dentro de los 500 del castigo.
const FORGED_AFTER_MS: int = 300
const MASH_STUN_TICKS: int = 40
## Lo que se espera (con plazo) a ver llegar un golpe de red: el jab del paso 5 y el aturdimiento del fuerte.
const HIT_ARRIVAL_TICKS: int = 120
## (--stall-ms) Cuanto antes de bajar el escudo del paso 6 se queda parado el proceso que mira.
const STALL_BEFORE_MS: int = 50
const LINGER_TICKS: int = 240
## Limites.
const TIMING_TOLERANCE_TICKS: int = 2
const PARRY_WINDOW_TICKS: int = 60
const MAX_PARRY_MOVE: float = 15.0
const MAX_PUPPET_EXTRA_MS: float = 50.0
const MAX_PUPPET_DIRECTION_ERROR_DEG: float = 3.0
const PEAK_SEPARATION: float = 6.0
const EXPECTED_RESULTS: Array[int] = [
	Protocol.HitResult.PARRIED,
	Protocol.HitResult.PARRIED,
	Protocol.HitResult.PARRIED,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.PARRIED,
]
const EXPECTED_TENTHS: Array[int] = [0, 0, 0, 50, 100, 230, 230]

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _relay: RagdollRelay = null
var _combat: CombatAuthority = null
var _shield: ShieldData = ContentDB.get_shield()
var _role: String = "local"
## Mala red simulada: se relajan las comprobaciones que dependen de cuando llega cada golpe.
var _lag: bool = false
var _attacker_id: int = 0
var _defender_id: int = 1
## +1: el atacante a la izquierda del que se defiende, mirando a la derecha. -1: al reves.
var _side: int = 1
var _tick: int = 0
var _start_ms: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _attack_held: bool = false
var _attack_mash: bool = false
var _block_held: bool = false
var _block_mash: bool = false
## Machacando bloquear: en cuanto el escudo se levante, dejar el boton mantenido.
var _hold_when_raised: bool = true
var _defender_attack_held: bool = false
var _peak_separation: float = 0.0
var _invalid: bool = false
var _problems: PackedStringArray = PackedStringArray()

## Golpes confirmados, en todos los procesos: "numero:atacante>victima:RESULTADO:decimas".
var _commit_log: PackedStringArray = PackedStringArray()
var _commit_results: Array[int] = []
var _commit_tenths: Array[int] = []
var _commit_ticks: Array[int] = []
var _percent_changes: int = 0
## Numero de golpe -> numero de ataque del atacante (lo dice el evento HIT).
var _hit_attack_seq: Dictionary[int, int] = { }

## (Quien se defiende) Lo que vio su proceso al decidir cada golpe: numero de golpe -> [escudo
## arriba y atacante delante, ticks desde que se bajo el escudo (o -1)].
var _decisions: Dictionary[int, Array] = { }
var _raise_ticks: Array[int] = []
var _drop_ticks: Array[int] = []
var _parry_ticks: Array[int] = []
var _parry_start: Vector2 = Vector2.ZERO
var _parry_move: float = 0.0
var _parry_stunned_ticks: int = 0
var _stun_shield_ticks: int = 0
var _stun_presses: int = 0
var _cooldown_ticks: int = -1
var _shield_up_ticks: int = -1
var _drop_to_hit_ticks: int = -1

## (Quien ataca) Tick en que se entero del primer bloqueo y tick en que empezo su siguiente ataque.
var _lock_ticks: int = -1
var _last_seq: int = 0
var _attack_start_ticks: Array[int] = []
var _forged_sent: int = 0
## Numero de ataque -> el atacante veia el escudo levantado y de cara cuando propuso el golpe.
var _seen_shield: Dictionary[int, bool] = { }
var _seen_landing_but_parried: int = 0
var _seen_blocked_but_hit: int = 0

## (Quien ve al que se defiende como titere) Cada cambio de su escudo: [1 aparece / 0 desaparece,
## hora de red en que se vio, retraso de interpolacion en ese momento].
var _puppet_changes: Array[Array] = []
var _puppet_shielding: bool = false
var _puppet_direction_error: float = 0.0
var _puppet_view_mismatches: int = 0
var _puppet_shield_frames: int = 0


func max_ticks() -> int:
	return 4200


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	# Despues de los conductores de los titeres: se mira lo que muestran en este mismo frame.
	process_priority = 100
	_attacker_id = CmdArgs.get_int("attacker", 0)
	_defender_id = CmdArgs.get_int("defender", 1)
	_side = -1 if seed_value % 2 == 0 else 1
	metrics["side"] = _side
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
	else:
		_main.start_local_game()
	if _role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif _role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	_lag = CmdArgs.has_flag("net-sim")
	metrics["role"] = _role
	metrics["lag"] = _lag
	NetManager.session_ended.connect(_on_session_ended)
	_combat.hit_proposed.connect(_on_hit_proposed)
	_combat.hit_confirmed.connect(_on_hit_confirmed)
	_combat.hit_applied.connect(_on_hit_applied)
	_combat.hit_parried.connect(_on_hit_parried)
	_combat.hit_committed.connect(_on_hit_committed)
	MatchState.percent_changed.connect(_on_percent_changed)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	var mash_on: bool = tick % 2 == 0
	if _block_mash and _hold_when_raised and _is_defender_shielding():
		# Machacaba para volver a levantarlo y ya esta arriba: desde este tick se mantiene.
		_block_mash = false
		_block_held = true
	for player_id: int in _inputs:
		var input: PlayerInput = _inputs[player_id]
		input.end_tick()
		if player_id == _attacker_id:
			input.set_held(AttackController.BUTTON, _attack_held or (_attack_mash and mash_on))
		elif player_id == _defender_id:
			input.set_held(ShieldController.BUTTON, _block_held or (_block_mash and mash_on))
			input.set_held(AttackController.BUTTON, _defender_attack_held)
	_measure()
	stepped.emit()


func _process(_delta: float) -> void:
	if is_done() or _owns(_defender_id) or _start_ms == 0:
		return
	var shown: StickmanPuppet = _spawner.get_player_node(_defender_id) as StickmanPuppet
	var driver: PuppetDriver = _relay.get_driver(_defender_id)
	if shown == null or driver == null:
		return
	var shielding: bool = shown.is_shielding()
	if shown.get_shield_view().visible != shielding:
		_puppet_view_mismatches += 1
	if shielding != _puppet_shielding:
		_puppet_shielding = shielding
		_puppet_changes.append(
			[int(shielding), NetManager.now_ms() - _start_ms, driver.get_delay_ms()]
		)
	if shielding and NetManager.now_ms() - _start_ms < R4_ATTACK_MS:
		# En los pasos 1 a 3 el escudo mira hacia el atacante.
		_puppet_shield_frames += 1
		var error: float = rad_to_deg(
			absf(shown.get_shield_direction().angle_to(_toward_attacker()))
		)
		_puppet_direction_error = maxf(_puppet_direction_error, error)

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	var own_players: int = 1
	if _role == "local":
		own_players = 2
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	await _wait_until(_own_players_are.bind(own_players), WAIT_TICKS, "tener jugador")
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)
	if _role != "client":
		var wanted: int = own_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	if CmdArgs.has_flag("close-up"):
		# Para la captura: la camara fija, cerca de los dos.
		frame_camera(Rect2(-290.0, -230.0, 480.0, 270.0))
	# Cada aparicion deja el % en 0: lo que cuenta son los cambios desde que empieza la ronda.
	_percent_changes = 0
	if not (PlayerRegistry.is_joined(_attacker_id) and PlayerRegistry.is_joined(_defender_id)):
		await _abort("no existen el atacante %d y el defensor %d" % [_attacker_id, _defender_id])
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	if _owns(_defender_id):
		var defender: Stickman = _spawner.get_stickman(_defender_id)
		defender.shield_raised.connect(_on_shield_raised)
		defender.shield_dropped.connect(_on_shield_dropped)
		_run_defender()
	if _owns(_attacker_id):
		_last_seq = _spawner.get_stickman(_attacker_id).get_attack_seq()
		_run_attacker()
	for place_ms: int in PLACE_MS:
		await _until_ms(place_ms)
		_place_all()
	if CmdArgs.get_int("stall-ms", 0) > 0 and not _owns(_defender_id):
		# (--stall-ms, prueba de regresion) este proceso se queda parado justo antes del ultimo cambio del escudo.
		await _until_ms(R6_RELEASE_MS - STALL_BEFORE_MS)
		OS.delay_msec(CmdArgs.get_int("stall-ms", 0))
	await _until_ms(END_MS)
	# Los ultimos resultados llegan por red: se espera (con plazo) a tenerlos todos en lugar de contar a la
	# hora justa.
	await _wait_until(_results_settled, WAIT_TICKS, "los ultimos resultados del guion")
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


## Lo que hace el jugador que ataca (solo en el proceso que lo maneja).
func _run_attacker() -> void:
	var attacker: Stickman = _spawner.get_stickman(_attacker_id)
	# 1: un jab contra el escudo y, en cuanto se entera del bloqueo, a machacar el boton.
	await _until_ms(R1_JAB_MS)
	await _tap_attack()
	await _wait_until(_commits_are.bind(1), WAIT_TICKS, "el resultado del primer jab")
	var told_tick: int = _commit_ticks[0]
	var seq_before: int = attacker.get_attack_seq()
	_attack_mash = true
	await _wait(roundi(FORGED_AFTER_MS / TICK_MS))
	_send_forged_hit(attacker)
	await _wait_until(_attack_seq_passed.bind(seq_before), WAIT_TICKS, "el segundo jab")
	_attack_mash = false
	_lock_ticks = _attack_start_ticks[-1] - told_tick
	# 2: golpe fuerte contra el escudo.
	await _until_ms(R2_STRONG_MS)
	await _hold_attack(STRONG_HOLD_TICKS)
	# 3: un jab que llega con el escudo recien bajado.
	await _until_ms(R3_JAB_MS)
	await _tap_attack()
	# 5: un jab y un golpe fuerte por la espalda del escudo.
	await _until_ms(R5_JAB_MS)
	await _tap_attack()
	await _until_ms(R5_STRONG_MS)
	await _wait(CmdArgs.get_int("strong-late", 0))
	await _hold_attack(STRONG_HOLD_TICKS)
	# 6: un jab contra un escudo que se levanta cuando el golpe ya va de camino.
	await _until_ms(R6_JAB_MS)
	await _tap_attack()


## Lo que hace el jugador que se defiende (solo en el proceso que lo maneja).
func _run_defender() -> void:
	var defender: Stickman = _spawner.get_stickman(_defender_id)
	var input: PlayerInput = _inputs[_defender_id]
	# 1: escudo hacia el atacante, mantenido hasta que se agota solo.
	input.aim = _toward_attacker()
	await _until_ms(R1_BLOCK_MS)
	_block_held = true
	await _until_ms(R1_REPRESS_MS)
	_expect(_drop_ticks.size() == 1, "el escudo mantenido no se bajo solo")
	if _raise_ticks.size() >= 1 and _drop_ticks.size() >= 1:
		_shield_up_ticks = _drop_ticks[0] - _raise_ticks[0]
	# En pleno cooldown: soltar y volver a pulsar no hace nada, ni mantenerlo cuando acaba.
	_block_held = false
	await _wait(TAP_TICKS)
	_block_held = true
	await _until_ms(R1_CHECK_MS)
	_expect(
		_raise_ticks.size() == 1 and not defender.is_shielding(),
		"pulsar durante el cooldown levanto el escudo (%d veces levantado)" % _raise_ticks.size(),
	)
	_expect(defender.get_shield_cooldown_left() == 0, "el cooldown no habia acabado")
	_block_held = false
	# 2: escudo otra vez; se suelta antes de tiempo y se machaca el boton hasta que vuelve a subir.
	await _until_ms(R2_BLOCK_MS)
	_block_held = true
	await _until_ms(R2_RELEASE_MS)
	_expect(defender.is_shield_up(), "el segundo escudo no estaba arriba al soltarlo")
	_block_held = false
	await _wait_until(_drops_are.bind(2), WAIT_TICKS, "que el escudo se baje al soltarlo")
	var dropped_at: int = _drop_ticks[1]
	# Machacando: cada pulsacion es nueva. En cuanto se levanta, step() lo deja mantenido.
	_block_mash = true
	await _wait_until(_raises_are.bind(3), WAIT_TICKS, "que el escudo vuelva a levantarse")
	_cooldown_ticks = _raise_ticks[2] - dropped_at
	# 3: con ese escudo arriba, se suelta justo antes de que llegue el jab.
	await _until_ms(R3_JAB_MS)
	await _wait(R3_RELEASE_AFTER_TICKS)
	_expect(defender.is_shield_up(), "el tercer escudo no estaba arriba al soltarlo")
	_block_held = false
	# 4: atacar hacia el otro lado y pulsar bloquear a mitad del golpe: no se levanta. (El apuntado
	# se cambia con el escudo ya bajado: si no, el escudo miraria un tick hacia el otro lado.)
	await _until_ms(R4_ATTACK_MS)
	input.aim = -_toward_attacker()
	var raises_before: int = _raise_ticks.size()
	_defender_attack_held = true
	await _wait(TAP_TICKS)
	_defender_attack_held = false
	await _wait(3)
	_expect(defender.is_attacking(), "el que se defiende no esta atacando")
	_block_held = true
	await _wait(20)
	_expect(
		_raise_ticks.size() == raises_before and not defender.is_shielding(),
		"el escudo se levanto en mitad de un ataque",
	)
	_block_held = false
	# Escudo hacia el otro lado (de espaldas al atacante) y pulsar atacar: no ataca.
	await _until_ms(R4_SHIELD_MS)
	_block_held = true
	await _wait(10)
	_expect(defender.is_shield_up(), "tras intentar bloquear atacando, el escudo no se levanta")
	var seq_before: int = defender.get_attack_seq()
	_defender_attack_held = true
	await _wait(TAP_TICKS)
	_defender_attack_held = false
	await _wait(10)
	_expect(
		defender.get_attack_seq() == seq_before and not defender.is_attacking(),
		"con el escudo arriba empezo un ataque",
	)
	# Los golpes aplicados hasta aqui: el jab del paso 5 es el siguiente (sale 300 ms despues).
	var applied_before_jab: int = _combat.hits_applied
	# 5: el jab le llega por la espalda del escudo y lo aturde: el escudo se baja.
	await _until_ms(R5_CHECK_MS)
	# El jab llega por red (del proceso del atacante): se espera, con plazo, a que se le aplique a este
	# proceso en lugar de mirar a la hora justa, y entonces el escudo tiene que estar abajo.
	await _wait_until(
		_hits_applied_over.bind(applied_before_jab),
		HIT_ARRIVAL_TICKS,
		"que le llegue el jab del paso 5",
	)
	_expect(not defender.is_shielding(), "aturdido por el jab, el escudo sigue arriba")
	_block_held = false
	await _until_ms(R5_SHIELD_MS)
	_block_held = true
	await _until_ms(R5_MASH_MS)
	# Lanzado y aturdido por el golpe fuerte: machacar el boton no levanta el escudo.
	_block_held = false
	_hold_when_raised = false
	_block_mash = true
	await _wait(MASH_STUN_TICKS)
	# El golpe fuerte llega por red: se sigue machacando (con plazo) hasta haber pulsado estando aturdido,
	# en lugar de dejar de hacerlo a la hora en que lo esperaba.
	await _wait_until(
		_pressed_while_stunned,
		HIT_ARRIVAL_TICKS,
		"que el golpe fuerte aturda al que se defiende",
	)
	_block_mash = false
	# 6: escudo hacia el atacante, levantado con el golpe ya de camino.
	input.aim = _toward_attacker()
	await _until_ms(R6_JAB_MS)
	await _wait(R6_BLOCK_AFTER_TICKS)
	_block_held = true
	await _until_ms(R6_RELEASE_MS)
	_block_held = false


## El que se defiende en el centro de la plataforma y el atacante a HIT_DISTANCE, cara a cara.
func _place_all() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null or stickman.is_attacking():
			continue
		var x: float = 0.0 if player_id == _defender_id else -_side * HIT_DISTANCE
		var offset: float = x - stickman.get_center().x
		if absf(offset) > 0.5:
			stickman.teleport(Vector2(offset, 0.0))
		if player_id == _attacker_id:
			stickman.set_facing(_side)


func _tap_attack() -> void:
	_attack_held = true
	await _wait(TAP_TICKS)
	_attack_held = false


func _hold_attack(ticks: int) -> void:
	_attack_held = true
	await _wait(ticks)
	_attack_held = false


## Una peticion de golpe por lo demas valida (el ataque siguiente, las vidas buenas, a tiro), enviada
## sin pasar por CombatAuthority mientras dura el castigo: el host debe descartarla.
func _send_forged_hit(attacker: Stickman) -> void:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = _attacker_id
	request.attacker_life = _spawner.get_life_id(_attacker_id)
	request.victim_id = _defender_id
	request.victim_life = _spawner.get_life_id(_defender_id)
	request.attack_id = ContentDB.ATTACK_JAB
	request.attack_seq = attacker.get_attack_seq() + 1
	request.hit_position = _spawner.get_player_center(_defender_id)
	request.facing = _side
	_forged_sent += 1
	NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))

# --- Medidas ---


func _measure() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		_invalid = _invalid or stickman.has_invalid_state()
		_peak_separation = maxf(_peak_separation, stickman.get_max_joint_separation())
	if _owns(_attacker_id):
		var attacker: Stickman = _spawner.get_stickman(_attacker_id)
		if attacker != null and attacker.get_attack_seq() != _last_seq:
			_last_seq = attacker.get_attack_seq()
			# El ataque empezo en el tick anterior (este paso corre antes que los stickmen).
			_attack_start_ticks.append(_tick - 1)
	if not _owns(_defender_id):
		return
	var defender: Stickman = _spawner.get_stickman(_defender_id)
	if defender == null:
		return
	if defender.is_stunned() and defender.is_shielding():
		_stun_shield_ticks += 1
	if defender.is_stunned() and _block_mash and _inputs[_defender_id].just_pressed(&"block"):
		_stun_presses += 1
	# Durante 60 ticks tras cada golpe bloqueado: ni se mueve ni queda aturdido.
	if not _parry_ticks.is_empty() and _tick - _parry_ticks[-1] <= PARRY_WINDOW_TICKS:
		_parry_move = maxf(_parry_move, defender.get_center().distance_to(_parry_start))
		_parry_stunned_ticks += int(defender.is_stunned())


func _on_shield_raised() -> void:
	_raise_ticks.append(_tick)


func _on_shield_dropped() -> void:
	_drop_ticks.append(_tick)


## El proceso del atacante propone un golpe: se apunta si, tal como el lo ve, el escudo estaba
## levantado y de cara.
func _on_hit_proposed(proposal: HitProposal) -> void:
	if proposal.attacker_id != _attacker_id or proposal.victim_id != _defender_id:
		return
	var toward_attacker: Vector2 = (
		_spawner.get_player_center(_attacker_id) - _spawner.get_player_center(_defender_id)
	)
	var seen: bool = false
	var node: Node2D = _spawner.get_player_node(_defender_id)
	if node is Stickman:
		seen = (node as Stickman).is_shield_blocking(_spawner.get_player_center(_attacker_id))
	elif node is StickmanPuppet:
		var shown: StickmanPuppet = node as StickmanPuppet
		seen = (
			shown.is_shielding() and _shield.covers(shown.get_shield_direction(), toward_attacker)
		)
	_seen_shield[proposal.attack_seq] = seen


func _on_hit_confirmed(hit: Protocol.HitEvent) -> void:
	_hit_attack_seq[hit.hit_id] = hit.attack_seq


## (Quien se defiende) Su proceso bloqueo un golpe: desde aqui se mira que no lo mueva ni lo aturda.
func _on_hit_parried(hit: Protocol.HitEvent) -> void:
	_decisions[hit.hit_id] = [true, -1]
	_parry_ticks.append(_tick)
	_parry_start = _spawner.get_player_center(_defender_id)


## (Quien se defiende) Su proceso aplico un golpe: como estaba el escudo en ese momento.
func _on_hit_applied(hit: Protocol.HitEvent) -> void:
	var defender: Stickman = _spawner.get_stickman(_defender_id)
	var covered: bool = (
		defender != null
		and defender.is_shield_blocking(_spawner.get_player_center(hit.attacker_id))
	)
	var since_drop: int = -1
	if defender != null and not defender.is_shielding() and not _drop_ticks.is_empty():
		since_drop = _tick - _drop_ticks[-1]
	_decisions[hit.hit_id] = [covered, since_drop]
	if _drop_to_hit_ticks < 0 and _commit_log.size() == 3:
		_drop_to_hit_ticks = since_drop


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
	_commit_results.append(commit.result)
	_commit_tenths.append(commit.percent_tenths)
	_commit_ticks.append(_tick)
	# Lo que el atacante habia visto al proponer ese golpe, frente a lo que resulto.
	var attack_seq: int = _hit_attack_seq.get(commit.hit_id, 0)
	if _owns(_attacker_id) and _seen_shield.has(attack_seq):
		var seen: bool = _seen_shield[attack_seq]
		if commit.result == Protocol.HitResult.PARRIED and not seen:
			_seen_landing_but_parried += 1
		elif commit.result == Protocol.HitResult.HIT and seen:
			_seen_blocked_but_hit += 1


func _on_percent_changed(_player_id: int, _percent: float) -> void:
	_percent_changes += 1


func _record_final() -> void:
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(_commit_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["commits"] = _commit_log.size()
	metrics["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	_check_results()
	if _owns(_defender_id):
		_check_defender()
	if _owns(_attacker_id):
		_check_attacker()
	if not _owns(_defender_id):
		_check_viewer()
	if NetManager.is_host():
		_check_host()
	_expect(not _invalid, "estado no finito")
	_expect(_peak_separation <= PEAK_SEPARATION, "pico de separacion %.2f px" % _peak_separation)


## En todos los procesos: los resultados y el % que anuncio el host.
func _check_results() -> void:
	var hit_tenths: int = 0
	var parried: int = 0
	for index: int in _commit_results.size():
		if _commit_results[index] == Protocol.HitResult.PARRIED:
			parried += 1
			# Un golpe bloqueado deja el % como estaba.
			_expect(
				_commit_tenths[index] == hit_tenths,
				"el golpe %d, bloqueado, anuncia %d decimas (habia %d)"
				% [index + 1, _commit_tenths[index], hit_tenths],
			)
		elif _commit_results[index] == Protocol.HitResult.HIT:
			hit_tenths = _commit_tenths[index]
	metrics["parried"] = parried
	_expect(
		MatchState.get_percent_tenths(_defender_id) == hit_tenths,
		"el que se defiende acaba al %.1f %% y el ultimo golpe decia %.1f"
		% [MatchState.get_percent(_defender_id), hit_tenths / 10.0],
	)
	_expect(MatchState.get_percent_tenths(_attacker_id) == 0, "el atacante recibio dano")
	if _lag:
		# Con mala red no se exige la lista exacta: lo comprueba, golpe a golpe, quien se defiende.
		_expect(_commit_log.size() >= 6, "solo se cerraron %d golpes" % _commit_log.size())
		return
	_expect(
		_commit_results == EXPECTED_RESULTS,
		"resultados %s (se esperaba PARRIED x3, HIT x3 y PARRIED)" % " ".join(_commit_log),
	)
	_expect(
		_commit_tenths == EXPECTED_TENTHS,
		"el %% tras cada golpe fue %s (se esperaba %s)" % [_commit_tenths, EXPECTED_TENTHS],
	)
	# El % solo cambio con los tres golpes que entraron.
	_expect(_percent_changes == 3, "el %% cambio %d veces (3 esperadas)" % _percent_changes)


## El proceso que simula al que se defiende: lo que decidio en cada golpe, que los bloqueados no le
## hicieron nada, y los tiempos del escudo.
func _check_defender() -> void:
	metrics["shield_raises"] = _raise_ticks.size()
	metrics["shield_drops"] = _drop_ticks.size()
	metrics["shield_up_ticks"] = _shield_up_ticks
	metrics["cooldown_ticks"] = _cooldown_ticks
	metrics["drop_to_hit_ticks"] = _drop_to_hit_ticks
	metrics["parry_move_px"] = snappedf(_parry_move, 0.1)
	metrics["parry_stunned_ticks"] = _parry_stunned_ticks
	metrics["hits_parried_here"] = _combat.hits_parried
	metrics["hits_applied_here"] = _combat.hits_applied
	metrics["stun_shield_ticks"] = _stun_shield_ticks
	metrics["stun_presses"] = _stun_presses
	# Cada resultado es el que vio este proceso: escudo arriba y atacante delante = PARRIED.
	for index: int in _commit_log.size():
		var hit_id: int = int(_commit_log[index].get_slice(":", 0))
		if not _decisions.has(hit_id):
			_problems.append("este proceso no decidio el golpe %d" % hit_id)
			continue
		var covered: bool = _decisions[hit_id][0]
		var wanted: int = Protocol.HitResult.PARRIED if covered else Protocol.HitResult.HIT
		_expect(
			_commit_results[index] == wanted,
			"el golpe %d se cerro como %s y este proceso lo vio %s"
			% [hit_id, RESULT_NAMES[_commit_results[index]], RESULT_NAMES[wanted]],
		)
	_expect(
		_parry_move <= MAX_PARRY_MOVE,
		"un golpe bloqueado lo movio %.1f px en %d ticks (max %.0f)"
		% [_parry_move, PARRY_WINDOW_TICKS, MAX_PARRY_MOVE],
	)
	_expect(
		_parry_stunned_ticks == 0,
		"un golpe bloqueado lo aturdio %d ticks" % _parry_stunned_ticks,
	)
	_expect(
		absi(_shield_up_ticks - _shield.max_hold_ticks) <= TIMING_TOLERANCE_TICKS,
		"el escudo mantenido duro %d ticks (se agota a los %d)"
		% [_shield_up_ticks, _shield.max_hold_ticks],
	)
	_expect(
		absi(_cooldown_ticks - _shield.cooldown_ticks) <= TIMING_TOLERANCE_TICKS,
		"tras soltarlo volvio a levantarse a los %d ticks (cooldown %d)"
		% [_cooldown_ticks, _shield.cooldown_ticks],
	)
	_expect(_stun_shield_ticks == 0, "aturdido tuvo el escudo %d ticks" % _stun_shield_ticks)
	_expect(_stun_presses > 0, "no pulso bloquear estando aturdido: la prueba no prueba nada")
	if _lag:
		return
	_expect(
		_combat.hits_parried == 4 and _combat.hits_applied == 3,
		"este proceso bloqueo %d golpes y aplico %d (4 y 3 esperados)"
		% [_combat.hits_parried, _combat.hits_applied],
	)
	_expect(_raise_ticks.size() == 6, "el escudo se levanto %d veces (6)" % _raise_ticks.size())
	# El jab del paso 3 llega con el escudo recien bajado: 5 ticks en local, alguno mas en red.
	var late: int = _drop_to_hit_ticks - R3_EXPECTED_GAP_TICKS
	var late_max: int = 1 if _role == "local" else 30
	_expect(
		late >= -1 and late <= late_max,
		"el golpe del paso 3 llego %d ticks despues de bajarse el escudo (se buscaban %d)"
		% [_drop_to_hit_ticks, R3_EXPECTED_GAP_TICKS],
	)


## El proceso que maneja al atacante: su castigo.
func _check_attacker() -> void:
	metrics["lock_ticks"] = _lock_ticks
	metrics["lockouts_applied"] = _combat.lockouts_applied
	metrics["attacks_started"] = _attack_start_ticks.size()
	metrics["forged_sent"] = _forged_sent
	metrics["seen_landing_but_parried"] = _seen_landing_but_parried
	metrics["seen_blocked_but_hit"] = _seen_blocked_but_hit
	_expect(
		absi(_lock_ticks - _shield.attacker_lockout_ticks) <= TIMING_TOLERANCE_TICKS,
		"tras el bloqueo, el siguiente ataque salio a los %d ticks (castigo %d)"
		% [_lock_ticks, _shield.attacker_lockout_ticks],
	)
	_expect(_forged_sent == 1, "no se envio la peticion falsa")
	if not _lag:
		_expect(
			_combat.lockouts_applied == 4,
			"el atacante fue castigado %d veces (4)" % _combat.lockouts_applied,
		)
		_expect(
			_attack_start_ticks.size() == 7,
			"el atacante empezo %d ataques (7)" % _attack_start_ticks.size(),
		)


## Un proceso que ve al que se defiende como titere: el escudo aparece y desaparece poco despues
## de que su dueno lo levante o lo baje, y mira hacia donde debe.
func _check_viewer() -> void:
	if _role == "local":
		return
	# Los cuatro primeros cambios tienen hora conocida: se pulsa, se agota al segundo, se pulsa
	# otra vez y se suelta.
	var hold_ms: int = roundi(_shield.max_hold_ticks * TICK_MS)
	var scheduled: Array[int] = [R1_BLOCK_MS, R1_BLOCK_MS + hold_ms, R2_BLOCK_MS, R2_RELEASE_MS]
	var lateness: Array[float] = []
	var delays: Array[int] = []
	for index: int in mini(scheduled.size(), _puppet_changes.size()):
		var change: Array = _puppet_changes[index]
		var kind: int = change[0]
		var seen_ms: int = change[1]
		var delay_ms: int = change[2]
		var late_ms: float = seen_ms - scheduled[index]
		lateness.append(snappedf(late_ms, 0.1))
		delays.append(delay_ms)
		if kind != 1 - index % 2:
			_problems.append("el cambio %d del escudo del titere no es el que tocaba" % index)
		if not _lag:
			_expect(
				late_ms >= 0.0 and late_ms <= delay_ms + MAX_PUPPET_EXTRA_MS,
				"el cambio %d del escudo se vio %.0f ms despues (retraso %d ms + %.0f)"
				% [index, late_ms, delay_ms, MAX_PUPPET_EXTRA_MS],
			)
	metrics["puppet_shield_changes"] = _puppet_changes.size()
	metrics["puppet_late_ms"] = lateness
	metrics["puppet_delay_ms"] = delays
	metrics["puppet_direction_error_deg"] = snappedf(_puppet_direction_error, 0.01)
	metrics["puppet_shield_frames"] = _puppet_shield_frames
	metrics["puppet_view_mismatches"] = _puppet_view_mismatches
	_expect(
		_puppet_changes.size() >= scheduled.size(),
		"el escudo del titere cambio %d veces (al menos %d)"
		% [_puppet_changes.size(), scheduled.size()],
	)
	_expect(_puppet_shield_frames > 0, "el titere nunca enseno el escudo")
	_expect(
		_puppet_direction_error <= MAX_PUPPET_DIRECTION_ERROR_DEG,
		"el escudo del titere se desvia %.2f grados (max %.0f)"
		% [_puppet_direction_error, MAX_PUPPET_DIRECTION_ERROR_DEG],
	)
	_expect(
		_puppet_view_mismatches == 0,
		"el dibujo del escudo no coincidio con la marca en %d frames" % _puppet_view_mismatches,
	)
	if not _lag:
		_expect(
			_puppet_changes.size() == 12,
			"cambios del escudo: %d (12)" % _puppet_changes.size(),
		)


## El host: la peticion falsa enviada durante el castigo se descarto y se conto.
func _check_host() -> void:
	metrics["discards"] = _combat.describe_discards()
	metrics["hits_accepted"] = _combat.hits_accepted
	metrics["timeout_commits"] = _combat.timeout_commits
	metrics["ignored_answers"] = _combat.ignored_answers
	var locked: int = _combat.get_discard_count(CombatAuthority.Discard.PARRY_LOCKOUT)
	_expect(
		locked == 1 and _combat.get_total_discards() == 1,
		"el host descarto '%s' (se esperaba PARRY_LOCKOUT:1)" % _combat.describe_discards(),
	)
	_expect(
		_combat.timeout_commits == 0 and _combat.get_pending_count() == 0,
		"el host cerro %d golpes por plazo y dejo %d sin cerrar"
		% [_combat.timeout_commits, _combat.get_pending_count()],
	)

# --- Condiciones, avance y cierre ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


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


func _hits_applied_over(count: int) -> bool:
	return _combat.hits_applied > count


func _pressed_while_stunned() -> bool:
	return _stun_presses > 0


## Verdadero cuando este proceso ya tiene todo lo que luego se comprueba y que depende de otro proceso:
## los golpes cerrados, los castigos del atacante, los cambios del escudo del titere y (en el host) el
## ultimo golpe cerrado. Con mala red solo se exige lo mismo que luego se comprueba (6 golpes, 4 cambios).
func _results_settled() -> bool:
	if _commit_log.size() < (6 if _lag else EXPECTED_RESULTS.size()):
		return false
	if _owns(_attacker_id) and not _lag and _combat.lockouts_applied < 4:
		return false
	if not _owns(_defender_id) and _role != "local":
		if _puppet_changes.size() < (4 if _lag else 12):
			return false
	return not NetManager.is_host() or _combat.get_pending_count() == 0


func _commits_are(count: int) -> bool:
	return _commit_log.size() >= count


func _raises_are(count: int) -> bool:
	return _raise_ticks.size() >= count


func _drops_are(count: int) -> bool:
	return _drop_ticks.size() >= count


## Direccion desde el que se defiende hacia el atacante.
func _toward_attacker() -> Vector2:
	return Vector2(-_side, 0.0)


func _is_defender_shielding() -> bool:
	var defender: Stickman = _spawner.get_stickman(_defender_id)
	return defender != null and defender.is_shielding()


func _attack_seq_passed(seq: int) -> bool:
	return _attack_start_ticks.size() >= 2 and _last_seq != seq


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()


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
				"tiempo agotado esperando %s: fase %s, registro '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe()],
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
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
