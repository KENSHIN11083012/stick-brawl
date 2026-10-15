extends Scenario
## Partida rapida, arrancada por Main igual que con play.cmd, host.cmd y join.cmd con --quick
## (Main.start_from_args lee --host / --join; el teclado KB1 de cada proceso entra solo y la partida
## empieza sin esperar en el lobby) y manejada con teclas simuladas. Nada de lo que aparece lo crea
## el escenario: lo hace el camino normal del juego. El guion empieza cuando termina la cuenta atras.
## Corre de varias formas:
##   sin argumentos de red   partida local: correr, salirse del nivel, golpe de prueba, tecla R
##   --host                  lo mismo en el host, con el jugador de un cliente como titere
##   --join=...              lo mismo en el cliente: su jugador se sale del nivel y reaparece
##                           pidiendoselo al host; ademas envia dos peticiones que el host rechaza
##   --wait-kill             (host) lo van a matar: juega sin terminar nunca
##   --expect-end=host_closed      (cliente) va a caer el host: vuelve al menu, que dice por que, y
##                           desde el menu ("Jugar en este PC") sigue en una partida local
##   --deaf                  (host) no hostea: es un "nadie escucha" para el caso siguiente
##   --expect-end=connect_failed   (cliente) no hay host: debe rendirse en MAX_CONNECT_FAIL_MS,
##                           volver al menu con el motivo y poder seguir en una partida local
## Al final, el registro y los nodos de jugador deben ser iguales en host y cliente: lo compara
## tools\run_net_pair.ps1. Cada reaparicion sube la vida del jugador, y la vida va en el nombre del
## nodo: host P0_L1 (una tecla R) y cliente P1_L2 (una caida y una tecla R).

enum Stage {
	GATHER,
	STAND,
	RUN,
	FORGE,
	FALL_OUT,
	KNOCK,
	RESPAWN_KEY,
	FINAL,
	HOLD,
	WAIT_LEAVE,
	WAIT_KILL,
	WAIT_LOSS,
	AFTER_LOSS,
	LOCAL_RUN,
}

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const LOSS_WAIT_TICKS: int = 2400
const SETTLE_TICKS: int = 120
const RUN_TICKS: int = 90
const KEY_HOLD_TICKS: int = 4
const KNOCK_TICKS: int = 10
const FORGE_WAIT_TICKS: int = 30
const HOLD_TICKS: int = 90
## El cliente mide mas tarde que el host y se va despues: asi el host mide con el dentro.
const CLIENT_HOLD_TICKS: int = 300
const FALLBACK_TICKS: int = 150
const MIN_RUN_DISTANCE: float = 100.0
## Los puntos de aparicion del nivel de prueba estan a 200 px o mas unos de otros.
const MIN_SPAWN_GAP: float = 150.0
## Cuanto por debajo de la zona de muerte se deja al jugador para que "se caiga del nivel".
const FALL_BELOW: float = 150.0
const MAX_HOST_LOSS_MS: int = 10000
const MAX_CONNECT_FAIL_MS: int = 10000
const NEVER_MS: int = -1

var _main: Main = null
var _spawner: SpawnManager = null
var _relay: RagdollRelay = null
var _role: String = "local"
var _expect_end: String = ""
var _plan: Array[Stage] = []
var _index: int = 0
var _stage_tick: int = 0
var _entered: bool = false
var _tick: int = 0
var _expected_players: int = 1
var _run_key: Key = KEY_D
var _run_start_x: float = 0.0
var _life_before: int = 0
var _waited_since: int = 0
var _new_life_tick: int = -1
var _denied: int = 0
var _expected_denied: int = 0
## (--denied-late) Tick en que se cuenta cada rechazo retrasado.
var _denied_due: Array[int] = []
var _peers_left: int = 0
var _end_reason: String = ""
var _leaving: bool = false
var _packets_sent_at_loss: int = 0
var _last_host_state_ms: int = NEVER_MS
var _started_ms: int = 0
## Ultimo tick en el que la partida local de despues de perder la sesion aun no habia empezado.
var _local_wait_tick: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return WAIT_TICKS * 2 + LOSS_WAIT_TICKS


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	PlayerRegistry.request_denied.connect(_on_request_denied)
	NetManager.peer_left.connect(
		func(_peer: int) -> void:
			_peers_left += 1,
	)
	NetManager.state_received.connect(
		func(sender: int, _data: PackedByteArray) -> void:
			if sender == NetManager.HOST_PEER_ID:
				_last_host_state_ms = Time.get_ticks_msec(),
	)
	NetManager.session_ended.connect(_on_session_ended)
	_expect_end = CmdArgs.get_string("expect-end")
	if CmdArgs.has_flag("deaf"):
		# No arranca nada: solo avisa al lanzador para que lance al cliente contra un puerto vacio.
		metrics["role"] = "deaf"
		if write_ready_file():
			finish(true)
		return
	_started_ms = Time.get_ticks_msec()
	# El mismo arranque que sin escenario con --quick: Main decide con --host / --join / nada.
	_main.enable_quick()
	_main.start_from_args()
	if CmdArgs.has_flag("host"):
		_role = "host"
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
		metrics["notice_at_start"] = _main.get_notice()
		if not _main.get_notice().contains("Hosteando"):
			_problems.append("el host no avisa de que hostea: '%s'" % _main.get_notice())
	elif CmdArgs.has_flag("join"):
		_role = "client"
		if NetManager.mode != NetManager.Mode.CONNECTING:
			finish(false, "Main no empezo a conectarse")
			return
	metrics["role"] = _role
	_expected_players = 1 if _role == "local" else 2
	_plan = _make_plan()


func step(tick: int) -> void:
	_tick = tick
	while not _denied_due.is_empty() and _denied_due[0] <= tick:
		_denied_due.pop_front()
		_denied += 1
	if is_done() or _plan.is_empty():
		return
	var first: bool = not _entered
	_entered = true
	var held: int = tick - _stage_tick
	match _plan[_index]:
		Stage.GATHER:
			_step_gather(held)
		Stage.STAND:
			if held >= SETTLE_TICKS:
				_expect_standing("antes de empezar")
				_next()
		Stage.RUN, Stage.LOCAL_RUN:
			_step_run(first, held)
		Stage.FORGE:
			_step_forge(first, held)
		Stage.FALL_OUT:
			_step_new_life(first, held, false)
		Stage.KNOCK:
			_step_knock(first, held)
		Stage.RESPAWN_KEY:
			_step_new_life(first, held, true)
		Stage.FINAL:
			if _lives_as_expected():
				_next()
			elif held > WAIT_TICKS:
				_time_out("nodos '%s'" % _spawner.describe())
		Stage.HOLD:
			_step_hold(held)
		Stage.WAIT_LEAVE:
			if _peers_left >= 1:
				_record_after_leave()
				_close()
			elif held > WAIT_TICKS:
				_time_out("el cliente no se fue")
		Stage.WAIT_KILL:
			pass
		Stage.WAIT_LOSS:
			if held > LOSS_WAIT_TICKS:
				_time_out("la sesion no termino (se esperaba '%s')" % _expect_end)
		Stage.AFTER_LOSS:
			# Main volvio al menu con el motivo. Desde ahi se elige "Jugar en este PC" (Enter sobre
			# la opcion con el foco) y, como es partida rapida, la sesion local empieza sola: hay
			# que esperar a que pase su cuenta atras.
			if first:
				_check_menu_after_loss()
				DebugInput.simulate_key(KEY_ENTER, true)
			elif held == KEY_HOLD_TICKS:
				DebugInput.simulate_key(KEY_ENTER, false)
			if MatchState.phase != MatchState.Phase.PLAYING:
				_local_wait_tick = tick
				if held > WAIT_TICKS:
					_time_out("la partida local no empezo tras perder la sesion")
			elif tick - _local_wait_tick >= FALLBACK_TICKS:
				_check_local_after_loss()
				_next()


## Lo que hace cada papel, en orden.
func _make_plan() -> Array[Stage]:
	if CmdArgs.has_flag("wait-kill"):
		return [Stage.GATHER, Stage.WAIT_KILL]
	if _role == "client" and _expect_end == String(NetManager.REASON_CONNECT_FAILED):
		return [Stage.WAIT_LOSS, Stage.AFTER_LOSS, Stage.LOCAL_RUN]
	if _role == "client" and not _expect_end.is_empty():
		return [Stage.GATHER, Stage.STAND, Stage.WAIT_LOSS, Stage.AFTER_LOSS, Stage.LOCAL_RUN]
	if _role == "host":
		return [
			Stage.GATHER,
			Stage.STAND,
			Stage.RUN,
			Stage.KNOCK,
			Stage.RESPAWN_KEY,
			Stage.FINAL,
			Stage.HOLD,
			Stage.WAIT_LEAVE,
		]
	# Cliente y partida local. Una peticion con una vida que no es la actual se rechaza siempre; el
	# cliente pide ademas reaparecer al jugador del host, que no es suyo.
	_expected_denied = 2 if _role == "client" else 1
	return [
		Stage.GATHER,
		Stage.STAND,
		Stage.RUN,
		Stage.FORGE,
		Stage.FALL_OUT,
		Stage.KNOCK,
		Stage.RESPAWN_KEY,
		Stage.FINAL,
		Stage.HOLD,
	]

# --- Pasos ---


## Todos los jugadores en juego, puestos por Main: el propio simulado aqui y los demas como titeres
## que ya reciben snapshots. Cada uno en un punto de aparicion distinto. Quien despues va a jugar
## espera ademas a que empiece la ronda; el cliente que solo espera a perder al host, no (al host lo
## matan a los pocos segundos).
## Un rechazo del host. Con --denied-late=<ticks> (prueba de regresion, cliente) este proceso se entera
## de cada rechazo esos ticks mas tarde: la respuesta del host tarda mas de lo que se esperaba a ciegas.
func _on_request_denied(_kind: int) -> void:
	var late: int = CmdArgs.get_int("denied-late", 0) if _role == "client" else 0
	if late > 0:
		_denied_due.append(_tick + late)
	else:
		_denied += 1


func _step_gather(held: int) -> void:
	var ready: bool = (
		_main.get_player() != null and _spawner.get_spawned_ids().size() == _expected_players
		and _all_puppets_have_data()
	)
	var only_waits_loss: bool = _role == "client" and not _expect_end.is_empty()
	if not only_waits_loss and MatchState.phase != MatchState.Phase.PLAYING:
		ready = false
	if not ready:
		if held > WAIT_TICKS:
			_time_out(
				(
					"registro '%s', nodos '%s', aviso '%s'"
					% [PlayerRegistry.describe(), _spawner.describe(), _main.get_notice()]
				),
			)
		return
	var own_id: int = _main.get_local_player_id()
	if _role == "client":
		metrics["notice_at_start"] = _main.get_notice()
		if not _main.get_notice().contains("Conectado"):
			_problems.append("el cliente no avisa de que conecto: '%s'" % _main.get_notice())
	for other_id: int in _spawner.get_spawned_ids():
		if other_id == own_id:
			continue
		var gap: float = _spawner.get_player_center(own_id).distance_to(
			_spawner.get_player_center(other_id),
		)
		metrics["spawn_gap_px"] = snappedf(gap, 0.1)
		if gap < MIN_SPAWN_GAP:
			_problems.append("dos jugadores aparecieron a %.0f px uno de otro" % gap)
	_next()


## Tecla de mover hacia el centro del nivel (para no salirse por el borde) durante RUN_TICKS.
func _step_run(first: bool, held: int) -> void:
	var player: Stickman = _main.get_player()
	if player == null:
		_fail_now("no hay jugador propio para correr")
		return
	if first:
		_run_start_x = player.get_center().x
		_run_key = KEY_A if _run_start_x > 0.0 else KEY_D
		DebugInput.simulate_key(_run_key, true)
	elif held >= RUN_TICKS:
		DebugInput.simulate_key(_run_key, false)
		var distance: float = absf(player.get_center().x - _run_start_x)
		metrics["run_distance_px"] = snappedf(distance, 0.1)
		if distance < MIN_RUN_DISTANCE:
			_problems.append(
				"con la tecla de mover recorre %.0f px (min %.0f)" % [distance, MIN_RUN_DISTANCE],
			)
		_next()


## Dos peticiones de reaparicion que el host (o la partida local) no debe atender: una con una vida
## que no es la actual y, en el cliente, otra para el jugador del host.
func _step_forge(first: bool, held: int) -> void:
	var own_id: int = _main.get_local_player_id()
	if first:
		_life_before = _spawner.get_life_id(own_id)
		NetManager.send_request(
			Protocol.Request.RESPAWN,
			Protocol.encode_player_ref(own_id, _life_before + 7),
		)
		if _role == "client":
			NetManager.send_request(
				Protocol.Request.RESPAWN,
				Protocol.encode_player_ref(0, _spawner.get_life_id(0)),
			)
	elif held >= FORGE_WAIT_TICKS and (_denied >= _expected_denied or held >= WAIT_TICKS):
		# Pasados los 30 ticks de siempre se sigue esperando (con plazo) a que lleguen los rechazos: la
		# respuesta del host puede tardar mas que eso.
		metrics["denied"] = _denied
		if _denied != _expected_denied:
			_problems.append(
				"%d peticiones rechazadas (se esperaban %d)" % [_denied, _expected_denied],
			)
		if _spawner.get_life_id(own_id) != _life_before:
			_problems.append("una peticion con la vida equivocada hizo reaparecer al jugador")
		_next()


## El jugador propio consigue otra vida: porque se sale del nivel (se le deja por debajo de la zona
## de muerte y Main lo nota) o por la tecla R. En los dos casos Main se lo pide al host.
func _step_new_life(first: bool, held: int, with_key: bool) -> void:
	var own_id: int = _main.get_local_player_id()
	var player: Stickman = _main.get_player()
	if first:
		if player == null:
			_fail_now("no hay jugador propio que reaparezca")
			return
		_life_before = _spawner.get_life_id(own_id)
		_new_life_tick = -1
		if with_key:
			DebugInput.simulate_key(DebugInput.KEY_RESPAWN, true)
		else:
			var bottom: float = _main.get_level().blast_rect.end.y
			player.teleport(Vector2(0.0, bottom + FALL_BELOW - player.get_center().y))
		return
	if with_key and held == KEY_HOLD_TICKS:
		DebugInput.simulate_key(DebugInput.KEY_RESPAWN, false)
	if _new_life_tick < 0:
		if player != null and _spawner.get_life_id(own_id) == _life_before + 1:
			_new_life_tick = held
			var key: String = "respawn_key_wait_ticks" if with_key else "respawn_wait_ticks"
			metrics[key] = held
		elif held > WAIT_TICKS:
			_time_out("el jugador propio no reaparecio (vida %d)" % _spawner.get_life_id(own_id))
	elif held >= _new_life_tick + SETTLE_TICKS and held > KEY_HOLD_TICKS:
		_expect_standing("tras reaparecer")
		if not _main.get_level().blast_rect.has_point(player.get_center()):
			_problems.append("tras reaparecer sigue fuera del nivel")
		_next()


## Tecla K: golpe de prueba sobre el jugador propio, que queda aturdido.
func _step_knock(first: bool, held: int) -> void:
	if first:
		DebugInput.simulate_key(DebugInput.KEY_KNOCKBACK, true)
	elif held == KEY_HOLD_TICKS:
		DebugInput.simulate_key(DebugInput.KEY_KNOCKBACK, false)
		var player: Stickman = _main.get_player()
		metrics["stunned_after_knock"] = player != null and player.is_stunned()
		if player == null or not player.is_stunned():
			_problems.append("la tecla K no aturde al jugador propio")
	elif held >= KNOCK_TICKS:
		_next()


func _step_hold(held: int) -> void:
	var wait: int = HOLD_TICKS
	if _role == "client":
		wait = CLIENT_HOLD_TICKS
	if held < wait:
		return
	_record_final()
	if _role == "host":
		_next()
	else:
		_close()

# --- Comprobaciones ---


## Vida que debe tener cada jugador al final: el del host pulsa R una vez; el de un cliente (y el de
## la partida local) se cae una vez y pulsa R otra.
func _lives_as_expected() -> bool:
	if _spawner.get_spawned_ids().size() != _expected_players or _main.get_player() == null:
		return false
	for player_id: int in PlayerRegistry.get_player_ids():
		var host_owned: bool = PlayerRegistry.get_owner_peer(player_id) == NetManager.HOST_PEER_ID
		var expected: int = 1 if host_owned and _role != "local" else 2
		if _spawner.get_life_id(player_id) != expected:
			return false
	return _all_puppets_have_data()


## Estado final, antes de que nadie se vaya: es lo que se compara entre procesos.
func _record_final() -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["lives_spawned"] = _main.get_lives_spawned()
	metrics["rejected_respawns"] = _spawner.get_rejected_respawn_count()
	_expect_standing("al final")
	if not _lives_as_expected():
		_problems.append("al final los nodos son '%s'" % _spawner.describe())
	var floor_delay: int = roundi(InterpDelay.MIN_DELAY_MS)
	for player_id: int in PlayerRegistry.get_player_ids():
		var node: Node2D = _spawner.get_player_node(player_id)
		var is_local: bool = PlayerRegistry.is_local(player_id)
		if node == null or (node is Stickman) != is_local:
			_problems.append("el jugador %d no esta o no es del tipo que toca" % player_id)
			continue
		if not _main.get_level().blast_rect.has_point(_spawner.get_player_center(player_id)):
			_problems.append("el jugador %d esta fuera del nivel" % player_id)
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver != null and driver.get_delay_ms() != floor_delay:
			_problems.append(
				"el titere %d va con %d ms de retraso en red local"
				% [player_id, driver.get_delay_ms()],
			)
	if _role == "local":
		if _relay.packets_sent > 0 or _relay.packets_received > 0:
			_problems.append("en local no debe haber envios")
		if NetManager.get_sent_bytes_total() != 0:
			_problems.append("en local se enviaron bytes por red")
		if NetManager.mode != NetManager.Mode.OFFLINE:
			_problems.append("la partida local no esta en modo local")
	elif _role == "host":
		# Las dos peticiones falsas del cliente, y ninguna mas.
		if _spawner.get_rejected_respawn_count() != 2:
			_problems.append(
				"el host rechazo %d reapariciones (2 esperadas)"
				% _spawner.get_rejected_respawn_count(),
			)


## (Host) El cliente ya se fue: solo debe seguir el jugador propio, y se sigue hosteando.
func _record_after_leave() -> void:
	metrics["registry_after_leave"] = PlayerRegistry.describe()
	metrics["player_nodes_after_leave"] = _spawner.describe()
	if PlayerRegistry.get_player_count() != 1 or _spawner.get_spawned_ids().size() != 1:
		_problems.append("al irse el cliente quedan los nodos '%s'" % _spawner.describe())
	if NetManager.mode != NetManager.Mode.HOSTING:
		_problems.append("al irse el cliente el host dejo de hostear")


## (Cliente) La sesion termino sin que este proceso lo pidiera. Main escucha esta senal antes: si
## era lo esperado, aqui ya debe haber avisado y vuelto a pedir su jugador, ahora en local.
func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_end_reason = String(reason)
	metrics["end_reason"] = _end_reason
	if _plan.is_empty() or _plan[_index] != Stage.WAIT_LOSS:
		_problems.append("la sesion termino cuando no tocaba: %s" % _end_reason)
		_close()
		return
	if _end_reason != _expect_end:
		_problems.append(
			"la sesion termino con '%s' (se esperaba '%s')" % [_end_reason, _expect_end]
		)
	var notice_word: String = "anfitrion"
	if _expect_end == String(NetManager.REASON_CONNECT_FAILED):
		# Nunca hubo host: lo que se mide es cuanto se tarda en dejar de intentarlo.
		notice_word = "No se pudo conectar"
		var waited: int = Time.get_ticks_msec() - _started_ms
		metrics["connect_fail_ms"] = waited
		if waited > MAX_CONNECT_FAIL_MS:
			_problems.append(
				"se tardo %d ms en dejar de conectar (max %d)" % [waited, MAX_CONNECT_FAIL_MS],
			)
	else:
		var elapsed: int = NEVER_MS
		if _last_host_state_ms != NEVER_MS:
			elapsed = Time.get_ticks_msec() - _last_host_state_ms
		metrics["host_loss_detect_ms"] = elapsed
		if elapsed == NEVER_MS:
			_problems.append("el host no habia enviado ningun snapshot")
		elif elapsed > MAX_HOST_LOSS_MS:
			_problems.append(
				"se tardo %d ms en dar al host por perdido (max %d)" % [elapsed, MAX_HOST_LOSS_MS],
			)
	metrics["notice"] = _main.get_notice()
	if not _main.get_notice().contains(notice_word):
		_problems.append("el aviso en pantalla no es el esperado: '%s'" % _main.get_notice())
	_packets_sent_at_loss = _relay.packets_sent
	_next()


## (Cliente, recien perdida la sesion) Se esta en el menu, que dice por que termino; sin sesion, sin
## jugadores y sin mundo, y con el foco en la primera opcion.
func _check_menu_after_loss() -> void:
	var menu: MainMenu = _main.get_menu()
	var word: String = "anfitrion"
	if _expect_end == String(NetManager.REASON_CONNECT_FAILED):
		word = "No se pudo conectar"
	metrics["menu_reason"] = menu.get_reason() if menu != null else ""
	if menu == null or not menu.visible or not menu.get_reason().contains(word):
		_problems.append("tras perder la sesion el menu no muestra el motivo")
	elif menu.get_focused_text() != "Jugar en este PC":
		_problems.append("el menu no tiene el foco en la primera opcion")
	if _main.is_in_session() or NetManager.mode != NetManager.Mode.OFFLINE:
		_problems.append("tras perder la sesion sigue habiendo sesion")
	if PlayerRegistry.get_player_count() != 0 or not _spawner.get_spawned_ids().is_empty():
		_problems.append(
			"tras perder la sesion queda el registro '%s' y los nodos '%s'"
			% [PlayerRegistry.describe(), _spawner.describe()],
		)
	if _main.get_level() != null or MatchState.phase != MatchState.Phase.LOBBY:
		_problems.append("tras perder la sesion sigue habiendo nivel")


## (Cliente, despues) Desde el menu se abrio una partida local: un solo jugador, el propio,
## simulado aqui, y nada mas sale por red.
func _check_local_after_loss() -> void:
	metrics["registry"] = PlayerRegistry.describe()
	metrics["player_nodes"] = _spawner.describe()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("sin host no se volvio al modo local")
	if PlayerRegistry.get_player_count() != 1 or _spawner.get_spawned_ids().size() != 1:
		_problems.append(
			(
				"sin host deberia quedar solo el jugador propio: registro '%s', nodos '%s'"
				% [PlayerRegistry.describe(), _spawner.describe()]
			),
		)
	if _main.get_player() == null:
		_problems.append("sin host no hay jugador propio")
	else:
		_expect_standing("en local, tras perder al host")
	if _relay.packets_sent != _packets_sent_at_loss or NetManager.get_sent_bytes_total() != 0:
		_problems.append("en local se siguio enviando por red")


func _expect_standing(moment: String) -> void:
	var player: Stickman = _main.get_player()
	if player == null or not player.is_grounded():
		_problems.append("el jugador propio no esta de pie (%s)" % moment)


func _all_puppets_have_data() -> bool:
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.is_local(player_id):
			continue
		var driver: PuppetDriver = _relay.get_driver(player_id)
		if driver == null or driver.snapshots_applied == 0:
			return false
	return true

# --- Avance y cierre ---


func _next() -> void:
	_index += 1
	_stage_tick = _tick
	_entered = false
	if _index >= _plan.size():
		_close()


func _fail_now(detail: String) -> void:
	_problems.append(detail)
	_close()


func _close() -> void:
	_leaving = true
	for key: Key in [KEY_A, KEY_D, DebugInput.KEY_RESPAWN, DebugInput.KEY_KNOCKBACK]:
		DebugInput.simulate_key(key, false)
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))


func _time_out(detail: String) -> void:
	exit_code = EXIT_TIMEOUT
	var stage: String = Stage.keys()[_plan[mini(_index, _plan.size() - 1)]]
	_problems.append("tiempo agotado en el paso %s: %s" % [stage, detail])
	_close()
