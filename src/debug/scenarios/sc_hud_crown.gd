extends Scenario
## HUD, nombres, resultado y corona, por el camino de verdad (Main, lobby, RoundFlow, MatchReferee).
## El mismo guion corre en local con 2, 3 y 4 jugadores, en red 1+1 (con el ganador en el host o en
## el cliente) y en red 2+1: todos los procesos deben ensenar los mismos nombres, el mismo HUD, el
## mismo ganador y la corona en el mismo jugador.
##
##   sin argumentos de red   partida local: semilla 1, 2 jugadores; 2, 3 jugadores; 3, 4 jugadores
##   --host / --join=...     lo mismo en red; cada cliente aporta un jugador
##   --local-players=<n>     (host) jugadores de este proceso: 1 por defecto, 2 para "2 + 1"
##   --winner=<id>           quien gana las partidas 1 y 3 (por defecto 1): los demas se caen
##   --expect-name=<id>:<nombre>   (todos) ese jugador entro con --name=<nombre> en su proceso
##
## En el lobby: nombres por defecto, uno con caracteres de control y otro de 40 letras (los dos los
## limpia el host y se ven igual en todos). Tres partidas, con vuelta al lobby entre ellas:
##   1. Dos vidas. El anfitrion reparte % distintos; los que no ganan pierden sus vidas en un orden
##      fijo. En cada cambio de MatchState el texto de cada panel del HUD debe decir lo que dice el
##      estado replicado. Al acabar: "GANADOR", el nombre y la corona; en el lobby, su hueco marcado.
##   2. Una vida y 6 s: nadie se cae. El ganador de la 1 lleva la corona puesta (y nadie mas): corre
##      y salta, y la corona no se le despega de la cabeza. Se agota el tiempo: reloj en 0:00,
##      "EMPATE", y la corona se queda sin dueno.
##   3. Una vida: vuelve a ganar el mismo y recupera la corona. Ya en el lobby deja la sesion (o
##      quita a su jugador): la corona desaparece en todos.
## Con ventana guarda capturas en .out/shots/hud/ (junto a la carpeta de --out).
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1800
const LOBBY_TICKS: int = 120
const ROUND_END_MS: int = 1000
const MATCH_END_MS: int = 2500
const BELOW_BLAST: float = 60.0
const TAP_TICKS: int = 3
const SLOT_XS: Array[float] = [-360.0, -120.0, 120.0, 360.0]
const NAME_CONTROL: String = "  Ka\tte\u0007 \n Li  "
const NAME_CONTROL_CLEAN: String = "Ka te Li"
const NAME_LONG: String = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmn"
const NAME_LONG_CLEAN: String = "ABCDEFGHIJKLMNOP"
const PERCENTS: Array[float] = [37.5, 120.0, 999.9, 64.0]
## Partida 1 (ms desde el inicio de la ronda).
const FIRST_STOCKS: int = 2
const FIRST_LIMIT_S: int = 90
const PLACE_MS: int = 800
const PERCENT_MS: int = 1200
const FIRST_THROW_MS: int = 1500
const TIMER_CHECK_MS: int = 2200
const LAYOUT_CHECK_MS: int = 2600
const SECOND_THROW_MS: int = 3300
const SHOT_HUD_MS: int = 4000
const THIRD_THROW_MS: int = 4300
const LAST_THROW_MS: int = 6300
## Partida 2.
const DRAW_LIMIT_S: int = 6
const RUN_FROM_MS: int = 1000
const JUMP_MS: int = 1400
const RUN_BACK_MS: int = 1900
const RUN_STOP_MS: int = 2500
const SAMPLE_FROM_MS: int = 900
const SAMPLE_TO_MS: int = 3200
const SHOT_CROWN_MS: int = 1650
## Partida 3.
const THIRD_LIMIT_S: int = 60
const ALL_OUT_MS: int = 1000
## Umbrales.
const MAX_CROWN_ERROR: float = 12.0
const MIN_CROWN_SAMPLES: int = 100
const MIN_RUN_MOVE: float = 150.0
const MIN_PUPPET_MOVE: float = 100.0
const MIN_JUMP_HEIGHT: float = 30.0
const CROWN_WAIT_TICKS: int = 240
const SHOT_SETTLE_TICKS: int = 50

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _referee: MatchReferee = null
var _hud: Hud = null
var _results: ResultsOverlay = null
var _lobby: Lobby = null
var _world: Node = null
var _role: String = "local"
var _winner_id: int = 1
var _local_players: int = 1
var _tick: int = 0
var _start_ms: int = 0
var _match_index: int = 0
var _leaving: bool = false
var _inputs: Dictionary[int, PlayerInput] = { }
var _release_tick: Dictionary[int, int] = { }
var _world_nodes_at_start: int = 0
var _lobby_returns: int = 0
var _seq_in_lobby: int = 0
var _phase_log: PackedStringArray = PackedStringArray()
var _hud_log: PackedStringArray = PackedStringArray()
var _hud_final: PackedStringArray = PackedStringArray()
var _hud_checks: int = 0
var _winners: PackedStringArray = PackedStringArray()
var _results_log: PackedStringArray = PackedStringArray()
var _crown_log: PackedStringArray = PackedStringArray()
var _first_names_seen: PackedStringArray = PackedStringArray()
var _timer_texts: PackedStringArray = PackedStringArray()
## Corona sobre la cabeza del ganador, medida en cada frame de la ventana de muestreo.
var _sampling: bool = false
var _crown_samples: int = 0
var _crown_max_error: float = 0.0
var _crown_start: Vector2 = Vector2.ZERO
var _crown_max_move: float = 0.0
var _crown_max_rise: float = 0.0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 9000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_referee = _main.get_referee()
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_world = _main.get_node("World")
	_world_nodes_at_start = _count_nodes(_world)
	# Despues de los conductores de los titeres y de la corona: se mira lo de este mismo frame.
	process_priority = 100
	_winner_id = CmdArgs.get_int("winner", 1)
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
		_local_players = CmdArgs.get_int("local-players", 1) if _role == "host" else 1
	else:
		_main.start_local_game()
		_local_players = clampi(seed_value + 1, 2, 4)
	if _role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif _role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	_hud = _main.get_hud()
	_results = _main.get_results()
	_lobby = _main.get_lobby()
	metrics["role"] = _role
	metrics["winner"] = _winner_id
	# Estas conexiones van despues de las del HUD (que ya esta en el arbol): cuando se llama a este
	# escenario el HUD ya se ha puesto al dia con el mismo cambio.
	NetManager.session_ended.connect(_on_session_ended)
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.rules_changed.connect(_check_hud)
	MatchState.stocks_changed.connect(_on_stocks_changed)
	MatchState.percent_changed.connect(_on_percent_changed)
	MatchState.crown_changed.connect(_on_crown_changed)
	PlayerRegistry.changed.connect(_on_registry_changed)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	for player_id: int in _inputs:
		var input: PlayerInput = _inputs[player_id]
		var release_tick: int = _release_tick.get(player_id, 0)
		input.end_tick()
		input.set_held(&"jump", tick < release_tick)
	stepped.emit()


func _process(_delta: float) -> void:
	if not _sampling:
		return
	var node: Node2D = _spawner.get_player_node(_winner_id)
	var crown: Crown = Crown.find(node)
	if crown == null:
		_problems.append("en plena ronda el ganador de antes se queda sin corona")
		_sampling = false
		return
	# Donde debe estar: encima de la cabeza de la pose que dibuja ahora su vista, calculado aqui aparte.
	var pose: PackedFloat32Array = (node.get_node("View") as StickmanView).get_drawn_pose()
	var at: int = Segment.Id.HEAD * 3
	var head: Vector2 = Vector2(pose[at], pose[at + 1])
	var lift: float = (
		SpawnManager.CONFIG.radii[Segment.Id.HEAD] * StickmanView.HEAD_SCALE + Crown.HEAD_GAP
	)
	var expected: Vector2 = head + Vector2.UP.rotated(pose[at + 2]) * lift
	_crown_samples += 1
	_crown_max_error = maxf(_crown_max_error, crown.global_position.distance_to(expected))
	var center: Vector2 = _spawner.get_player_center(_winner_id)
	if _crown_samples == 1:
		_crown_start = center
	_crown_max_move = maxf(_crown_max_move, absf(center.x - _crown_start.x))
	_crown_max_rise = maxf(_crown_max_rise, _crown_start.y - center.y)

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	await _check_names()
	if _role != "client":
		_flow.round_end_ms = ROUND_END_MS
		_flow.match_end_ms = MATCH_END_MS
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)
	await _begin_match(FIRST_STOCKS, FIRST_LIMIT_S)
	if not PlayerRegistry.is_joined(_winner_id):
		await _abort("no existe el jugador %d que debe ganar" % _winner_id)
	for player_id: int in PlayerRegistry.get_local_player_ids():
		_inputs[player_id] = PlayerInput.new()
		_spawner.set_player_input(player_id, _inputs[player_id])
	await _play_first_match()
	await _end_match(_winner_id, "lobby_corona")
	await _begin_match(1, DRAW_LIMIT_S)
	await _play_crowned_match()
	await _end_match(MatchState.NO_WINNER, "")
	await _begin_match(1, THIRD_LIMIT_S)
	await _play_third_match()
	await _end_match(_winner_id, "")
	await _winner_leaves()
	_close()


## En el lobby: nombres por defecto, el del proceso que entro con --name, y dos nombres raros que
## pide el primer jugador del host y que todos deben ver ya limpios.
func _check_names() -> void:
	var expected: int = _local_players + CmdArgs.get_int("expect-peers", 0)
	if _role == "client":
		expected = CmdArgs.get_int("players", 2)
	await _wait_until(_players_are.bind(expected), WAIT_TICKS, "todos los jugadores en el lobby")
	var named_id: int = -1
	var named: String = ""
	var wish: String = CmdArgs.get_string("expect-name")
	if wish.contains(":"):
		named_id = wish.get_slice(":", 0).to_int()
		named = wish.get_slice(":", 1)
		await _wait_until(_name_is.bind(named_id, named), WAIT_TICKS, "el nombre de --name")
	for player_id: int in PlayerRegistry.get_player_ids():
		if player_id == named_id or player_id == 0:
			continue
		_expect(
			PlayerRegistry.get_player_name(player_id) == "Jugador %d" % (player_id + 1),
			"el jugador %d se llama '%s'" % [player_id, PlayerRegistry.get_player_name(player_id)],
		)
	if _role != "client":
		_expect(
			PlayerRegistry.get_player_name(0) == "Jugador 1",
			"antes de ponerle nombre, el jugador 0 se llama '%s'"
			% PlayerRegistry.get_player_name(0),
		)
		PlayerRegistry.request_set_name(0, NAME_CONTROL)
		await _wait_until(_name_is.bind(0, NAME_CONTROL_CLEAN), WAIT_TICKS, "el nombre limpio")
		await _wait(30)
		PlayerRegistry.request_set_name(0, NAME_LONG)
	await _wait_until(_name_is.bind(0, NAME_LONG_CLEAN), WAIT_TICKS, "el nombre recortado")
	_expect(
		_first_names_seen.has(NAME_CONTROL_CLEAN) and _first_names_seen.has(NAME_LONG_CLEAN),
		"nombres vistos para el jugador 0: %s" % ", ".join(_first_names_seen),
	)
	for player_id: int in PlayerRegistry.get_player_ids():
		var shown: String = _lobby.describe_slot(player_id)
		_expect(
			shown.begins_with("%s | " % PlayerRegistry.get_player_name(player_id)),
			"el hueco %d del lobby dice '%s'" % [player_id, shown],
		)
	metrics["names"] = PlayerRegistry.describe_names()
	metrics["lobby_slots"] = _describe_lobby()


## Empieza la partida siguiente (el host, cuando todos estan listos) y espera a que empiece la ronda.
func _begin_match(stocks: int, time_limit_s: int) -> void:
	var wanted_index: int = _match_index + 1
	if _role != "client":
		var wanted: int = _local_players + CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_referee.stocks_per_player = stocks
		_referee.time_limit_s = time_limit_s
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida %d" % wanted_index)
	await _wait_until(_match_is.bind(wanted_index), WAIT_TICKS, "que empiece la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.COUNTDOWN), WAIT_TICKS, "la cuenta atras")
	_expect(_hud.is_visible_in_tree(), "en la cuenta atras no se ve el HUD")
	_expect(
		_hud.get_timer_text() == Hud.format_clock(time_limit_s * 1000),
		"en la cuenta atras el reloj dice '%s'" % _hud.get_timer_text(),
	)
	_check_crown_nodes("en la cuenta atras de la partida %d" % wanted_index)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms


## Espera el fin de la ronda y de la partida: ganador, HUD, resultado y corona. Vuelve al lobby.
func _end_match(expected_winner: int, lobby_shot: String) -> void:
	await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el fin de la ronda")
	_expect(
		MatchState.winner_id == expected_winner,
		"partida %d: la ronda la gana %d (se esperaba %d)"
		% [_match_index, MatchState.winner_id, expected_winner],
	)
	_expect(_hud.is_visible_in_tree(), "en el fin de ronda no se ve el HUD")
	_hud_final.append(_hud.describe())
	_timer_texts.append("m%d:%s" % [_match_index, _hud.get_timer_text()])
	await _wait_until(
		_is_phase.bind(MatchState.Phase.MATCH_END),
		WAIT_TICKS,
		"el fin de la partida",
	)
	_winners.append("m%d:w%d" % [_match_index, MatchState.winner_id])
	_results_log.append("m%d:%s" % [_match_index, _results.get_text()])
	_expect(not _hud.is_visible_in_tree(), "en el fin de partida sigue el HUD")
	_expect(_results.is_visible_in_tree(), "en el fin de partida no se ve el resultado")
	if expected_winner == MatchState.NO_WINNER:
		_expect(
			_results.get_text() == ResultsOverlay.TEXT_DRAW and not _results.is_crown_shown(),
			"el resultado dice '%s' (se esperaba EMPATE, sin corona)" % _results.get_text(),
		)
	else:
		var wanted: String = "%s | %s" % [
			ResultsOverlay.TEXT_WINNER,
			PlayerRegistry.get_player_name(expected_winner),
		]
		_expect(
			_results.get_text() == wanted and _results.is_crown_shown(),
			"el resultado dice '%s' (se esperaba '%s' con corona)" % [_results.get_text(), wanted],
		)
		_expect(
			_results
			.get_name_color()
			.is_equal_approx(StickmanView.boost(PlayerRegistry.get_color(expected_winner))),
			"el nombre del ganador no va en su color",
		)
	await _wait_until(
		_crown_is.bind(expected_winner),
		CROWN_WAIT_TICKS,
		"la corona tras la partida",
	)
	_check_crown_nodes("al acabar la partida %d" % _match_index)
	await _wait(SHOT_SETTLE_TICKS)
	_check_results_layout()
	if _match_index == 1:
		await _shoot("resultado")
	var seen: int = _lobby_returns
	await _wait_until(_lobby_returns_are.bind(seen + 1), WAIT_TICKS, "volver al lobby")
	_expect(not _results.is_visible_in_tree(), "en el lobby sigue el resultado")
	await _wait_until(_own_not_ready, WAIT_TICKS, "que mis jugadores dejen de estar listos")
	# El ultimo evento hasta aqui es el "nadie listo" del host: igual en todos los procesos.
	_seq_in_lobby = NetManager.get_last_event_seq()
	_check_lobby_crown(expected_winner)
	# Lo que se compara se anota aqui, recien llegados al lobby: mas tarde es una carrera con la marcha
	# del ganador, que cada proceso ve en un tick distinto de su propio guion.
	if _match_index == 3:
		_record_compare()
	await _wait(LOBBY_TICKS)
	if not lobby_shot.is_empty():
		await _shoot(lobby_shot)
	if _match_index < 3:
		for player_id: int in PlayerRegistry.get_local_player_ids():
			PlayerRegistry.request_set_ready(player_id, true)

# --- Partida 1: el HUD ---


func _play_first_match() -> void:
	await _until_ms(PLACE_MS)
	_place_all()
	await _until_ms(PERCENT_MS)
	if _role != "client":
		var ids: PackedInt32Array = PlayerRegistry.get_player_ids()
		for index: int in ids.size():
			MatchState.host_set_percent(ids[index], PERCENTS[index])
	var losers: PackedInt32Array = _losers()
	var throws: Array[Vector2i] = [Vector2i(FIRST_THROW_MS, losers[0])]
	if losers.size() >= 3:
		throws.append(Vector2i(FIRST_THROW_MS, losers[2]))
		throws.append(Vector2i(SECOND_THROW_MS, losers[2]))
	throws.append(Vector2i(THIRD_THROW_MS, losers[0]))
	if losers.size() >= 2:
		throws.append(Vector2i(THIRD_THROW_MS, losers[1]))
		throws.append(Vector2i(LAST_THROW_MS, losers[1]))
	var checked_timer: bool = false
	var checked_layout: bool = false
	var shot_taken: bool = false
	for throw: Vector2i in throws:
		if not checked_timer and throw.x > TIMER_CHECK_MS:
			checked_timer = true
			await _until_ms(TIMER_CHECK_MS)
			_check_timer(FIRST_LIMIT_S)
		if not checked_layout and throw.x > LAYOUT_CHECK_MS:
			checked_layout = true
			await _until_ms(LAYOUT_CHECK_MS)
			_check_layout()
		if not shot_taken and throw.x > SHOT_HUD_MS:
			shot_taken = true
			await _until_ms(SHOT_HUD_MS)
			await _shoot("hud_%d" % PlayerRegistry.get_player_count())
		await _until_ms(throw.x)
		# Quien toca tiene que estar en el nivel: si algo retraso el guion (guardar una captura
		# tarda), puede estar aun esperando para reaparecer.
		await _wait_until(
			_can_be_thrown.bind(throw.y),
			WAIT_TICKS,
			"que este en juego quien se cae",
		)
		if MatchState.phase == MatchState.Phase.PLAYING and _owns(throw.y):
			_throw_out(throw.y)


## Quienes pierden en las partidas 1 y 3: todos menos el ganador, por orden.
func _losers() -> PackedInt32Array:
	var losers: PackedInt32Array = PackedInt32Array()
	for player_id: int in PlayerRegistry.get_player_ids():
		if player_id != _winner_id:
			losers.append(player_id)
	return losers

# --- Partida 2: la corona puesta, y empate ---


func _play_crowned_match() -> void:
	var owner_of_winner: bool = _owns(_winner_id)
	await _until_ms(PLACE_MS - 300)
	_place_all()
	await _until_ms(SAMPLE_FROM_MS)
	_crown_samples = 0
	_crown_max_error = 0.0
	_crown_max_move = 0.0
	_crown_max_rise = 0.0
	_sampling = true
	var toward: float = 1.0 if _spawner.get_player_center(_winner_id).x < 0.0 else -1.0
	await _until_ms(RUN_FROM_MS)
	if owner_of_winner:
		_inputs[_winner_id].move = Vector2(toward, 0.0)
	await _until_ms(JUMP_MS)
	if owner_of_winner:
		_release_tick[_winner_id] = _tick + TAP_TICKS + 1
	await _until_ms(SHOT_CROWN_MS)
	_check_crown_nodes("corriendo en la partida 2")
	await _shoot("partida2_corona")
	await _until_ms(RUN_BACK_MS)
	if owner_of_winner:
		_inputs[_winner_id].move = Vector2(-toward, 0.0)
	await _until_ms(RUN_STOP_MS)
	if owner_of_winner:
		_inputs[_winner_id].move = Vector2.ZERO
	await _until_ms(SAMPLE_TO_MS)
	_sampling = false
	metrics["crown_samples"] = _crown_samples
	metrics["crown_max_error_px"] = snappedf(_crown_max_error, 0.01)
	metrics["crown_wearer_move_px"] = snappedf(_crown_max_move, 0.1)
	metrics["crown_wearer_rise_px"] = snappedf(_crown_max_rise, 0.1)
	_expect(
		_crown_samples >= MIN_CROWN_SAMPLES,
		"solo %d medidas de la corona (min %d)" % [_crown_samples, MIN_CROWN_SAMPLES],
	)
	_expect(
		_crown_max_error <= MAX_CROWN_ERROR,
		"la corona se separa %.1f px de su sitio sobre la cabeza (max %.0f)"
		% [_crown_max_error, MAX_CROWN_ERROR],
	)
	var min_move: float = MIN_RUN_MOVE if owner_of_winner else MIN_PUPPET_MOVE
	_expect(
		_crown_max_move >= min_move,
		"quien lleva la corona se movio %.0f px (min %.0f)" % [_crown_max_move, min_move],
	)
	_expect(
		_crown_max_rise >= MIN_JUMP_HEIGHT,
		"quien lleva la corona subio %.0f px al saltar (min %.0f)"
		% [_crown_max_rise, MIN_JUMP_HEIGHT],
	)
	# Se agota el tiempo: el reloj se queda en 0:00.
	await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el final por tiempo")
	_expect(
		_hud.get_timer_text() == "0:00" and MatchState.get_time_left_ms() == 0,
		"al agotarse el tiempo el reloj dice '%s'" % _hud.get_timer_text(),
	)

# --- Partida 3 y despedida del ganador ---


func _play_third_match() -> void:
	await _until_ms(ALL_OUT_MS)
	for player_id: int in _losers():
		if _owns(player_id):
			_throw_out(player_id)


## Con la corona puesta y ya en el lobby, el ganador se va: si es de un cliente, su proceso deja la
## sesion; si no, quita a su jugador. La corona se queda sin dueno en todos.
## Que el hueco lleva corona justo antes de irse solo lo mira el proceso del ganador, que es el que
## decide cuando se va: en los demas ese instante es una carrera con la marcha (ya vieron la corona
## en el lobby en _check_lobby_crown).
func _winner_leaves() -> void:
	if _owns(_winner_id):
		_expect(
			_lobby.is_slot_crowned(_winner_id),
			"antes de irse el ganador, su hueco no lleva corona",
		)
		if _role == "client":
			return
		PlayerRegistry.request_remove_player(_winner_id)
	await _wait_until(
		_crown_is.bind(MatchState.NO_WINNER),
		CROWN_WAIT_TICKS,
		"que la corona quede libre",
	)
	_expect(not PlayerRegistry.is_joined(_winner_id), "el ganador sigue en el registro")
	await _wait(10)
	for player_id: int in Protocol.MAX_PLAYERS:
		_expect(not _lobby.is_slot_crowned(player_id), "el hueco %d sigue con corona" % player_id)
	metrics["crown_after_leave"] = MatchState.crown_player_id
	metrics["crown_log_final"] = " ".join(_crown_log)
	if _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	elif _role == "client":
		await _wait(60)

# --- Comprobaciones ---


## El HUD dice lo que dice el estado replicado, en este mismo instante.
func _check_hud() -> void:
	_hud_checks += 1
	var wanted: PackedInt32Array = PackedInt32Array()
	for player_id: int in PlayerRegistry.get_player_ids():
		if MatchState.is_in_match(player_id):
			wanted.append(player_id)
	if _hud.get_panel_ids() != wanted:
		_problems.append("el HUD tiene paneles de %s y juegan %s" % [_hud.get_panel_ids(), wanted])
		return
	for player_id: int in wanted:
		var tail: String = "%.1f%%" % (MatchState.get_percent_tenths(player_id) / 10.0)
		if MatchState.is_eliminated(player_id):
			tail = "ELIMINADO"
		var expected: String = "%s | %d/%d | %s" % [
			PlayerRegistry.get_player_name(player_id),
			MatchState.get_stocks(player_id),
			MatchState.stocks_per_player,
			tail,
		]
		if _hud.get_player_text(player_id) != expected:
			_problems.append(
				"el panel de %d dice '%s' y el estado '%s'"
				% [player_id, _hud.get_player_text(player_id), expected],
			)
		if _hud.is_panel_dimmed(player_id) != MatchState.is_eliminated(player_id):
			_problems.append("el panel de %d no esta apagado cuando toca" % player_id)
		var icons: PackedByteArray = _hud.get_stock_icons(player_id)
		var alive: int = icons.count(1)
		if icons.size() != MatchState.stocks_per_player or alive != MatchState.get_stocks(player_id):
			_problems.append(
				"el panel de %d dibuja %d vidas de %d" % [player_id, alive, icons.size()]
			)
	var text: String = _hud.describe()
	if _hud_log.is_empty() or _hud_log[_hud_log.size() - 1] != text:
		_hud_log.append(text)


## El reloj ensena los segundos que quedan segun la hora de red (con 1 s de margen).
func _check_timer(limit_s: int) -> void:
	var left_ms: int = limit_s * 1000 - (NetManager.now_ms() - _start_ms)
	@warning_ignore("integer_division")
	var expected_s: int = (left_ms + 999) / 1000
	var parts: PackedStringArray = _hud.get_timer_text().split(":")
	var shown_s: int = -1000
	if parts.size() == 2:
		shown_s = parts[0].to_int() * 60 + parts[1].to_int()
	metrics["timer_shown_s"] = shown_s
	metrics["timer_expected_s"] = expected_s
	_expect(
		absi(shown_s - expected_s) <= 1,
		"el reloj dice '%s' y quedan %d s" % [_hud.get_timer_text(), expected_s],
	)


## Los paneles caben en pantalla, no se pisan, y las cifras caben hasta 999.9 %.
func _check_layout() -> void:
	var screen: Rect2 = get_viewport().get_visible_rect()
	var rects: Array[Rect2] = _hud.get_panel_rects()
	metrics["screen"] = "%dx%d" % [roundi(screen.size.x), roundi(screen.size.y)]
	metrics["panel_rects"] = str(rects)
	_expect(rects.size() == PlayerRegistry.get_player_count(), "hay %d paneles" % rects.size())
	for index: int in rects.size():
		_expect(
			screen.encloses(rects[index]),
			"el panel %d se sale de la pantalla: %s" % [index, rects[index]],
		)
		_expect(
			rects[index].position.y > screen.size.y * 0.7,
			"el panel %d no esta abajo: %s" % [index, rects[index]],
		)
		for other: int in range(index + 1, rects.size()):
			_expect(
				not rects[index].intersects(rects[other]),
				"los paneles %d y %d se pisan" % [index, other],
			)
	var timer: Rect2 = _hud.get_timer_rect()
	_expect(screen.encloses(timer), "el reloj se sale de la pantalla: %s" % timer)
	_expect(absf(timer.get_center().x - screen.get_center().x) <= 2.0, "el reloj no esta centrado")
	var help: Control = _main.get_node_or_null("UI/DebugOverlay") as Control
	if help != null and help.is_visible_in_tree():
		var help_rect: Rect2 = help.get_global_rect()
		_expect(not help_rect.intersects(timer), "el reloj pisa la ayuda de prueba")
		for rect: Rect2 in rects:
			_expect(not help_rect.intersects(rect), "un panel pisa la ayuda de prueba")
	var worst: Vector2 = Vector2.ZERO
	for player_id: int in _hud.get_panel_ids():
		var measure: Vector2 = _hud.measure_percent(player_id, "999.9%")
		if worst == Vector2.ZERO or measure.y - measure.x < worst.y - worst.x:
			worst = measure
		_expect(
			measure.x > 0.0 and measure.x <= measure.y,
			"'999.9%%' necesita %.0f px y el panel de %d tiene %.0f"
			% [measure.x, player_id, measure.y],
		)
	for player_id: int in _hud.get_panel_ids():
		# El salto de las cifras dura 0.2 s: mucho despues del ultimo cambio ya estan a su tamano.
		_expect(
			is_equal_approx(_hud.get_percent_scale(player_id), 1.0),
			"las cifras del jugador %d se quedan agrandadas" % player_id,
		)
	metrics["percent_width_needed_px"] = snappedf(worst.x, 0.1)
	metrics["percent_width_room_px"] = snappedf(worst.y, 0.1)
	metrics["title_font"] = UiTheme.get_title_font_name()


func _check_results_layout() -> void:
	var screen: Rect2 = get_viewport().get_visible_rect()
	for rect: Rect2 in _results.get_text_rects():
		_expect(screen.encloses(rect), "el resultado se sale de la pantalla: %s" % rect)


## La corona la lleva quien dice MatchState, y nadie mas, en los nodos de este proceso.
func _check_crown_nodes(moment: String) -> void:
	for player_id: int in _spawner.get_spawned_ids():
		var has_node: bool = Crown.find(_spawner.get_player_node(player_id)) != null
		_expect(
			has_node == MatchState.has_crown(player_id),
			"%s: el jugador %d %s corona (la lleva %d)"
			% [moment, player_id, "tiene" if has_node else "no tiene", MatchState.crown_player_id],
		)


func _check_lobby_crown(expected: int) -> void:
	_expect(
		MatchState.crown_player_id == expected,
		"en el lobby la corona la lleva %d (se esperaba %d)"
		% [MatchState.crown_player_id, expected],
	)
	for player_id: int in Protocol.MAX_PLAYERS:
		_expect(
			_lobby.is_slot_crowned(player_id) == (player_id == expected),
			"el hueco %d del lobby %s corona"
			% [player_id, "lleva" if player_id != expected else "no lleva"],
		)


func _describe_lobby() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in PlayerRegistry.get_player_ids():
		parts.append(_lobby.describe_slot(player_id).get_slice(" | ", 0))
	return " / ".join(parts)


## Lo que se compara entre procesos, anotado en el lobby tras la tercera partida.
func _record_compare() -> void:
	metrics["names_final"] = PlayerRegistry.describe_names()
	metrics["hud_log"] = " // ".join(_hud_log)
	metrics["hud_final"] = " // ".join(_hud_final)
	metrics["winners"] = " ".join(_winners)
	metrics["results_log"] = " // ".join(_results_log)
	metrics["crown_log"] = " ".join(_crown_log)
	metrics["phase_log"] = " > ".join(_phase_log)
	metrics["registry"] = PlayerRegistry.describe()
	metrics["last_event_seq"] = _seq_in_lobby
	metrics["hud_checks"] = _hud_checks
	metrics["hud_pops"] = _hud.get_pop_count()
	metrics["timer_texts"] = " ".join(_timer_texts)
	_expect(_hud_checks > 0, "el HUD no se comprobo ni una vez")
	var wanted_crowns: String = "%d -1 %d" % [_winner_id, _winner_id]
	_expect(
		" ".join(_crown_log) == wanted_crowns,
		"la corona paso por '%s' (se esperaba '%s')" % [" ".join(_crown_log), wanted_crowns],
	)


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total

# --- Senales ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	var entry: String = MatchState.describe()
	if phase == MatchState.Phase.ROUND_END or phase == MatchState.Phase.MATCH_END:
		entry += "/w%d" % MatchState.winner_id
	_phase_log.append(entry)
	_check_hud()
	if phase == MatchState.Phase.LOADING and MatchState.round_number == 1:
		_match_index += 1
	elif phase == MatchState.Phase.LOBBY:
		_lobby_returns += 1
		var nodes: int = _count_nodes(_world)
		_expect(
			nodes == _world_nodes_at_start,
			"en el lobby hay %d nodos bajo World (al arrancar, %d)" % [nodes, _world_nodes_at_start],
		)


func _on_stocks_changed(_player_id: int, _stocks: int) -> void:
	_check_hud()


## Con cada cambio de %, las cifras llevan el color de la curva y acaban de dar el salto.
func _on_percent_changed(player_id: int, percent: float) -> void:
	_check_hud()
	if not _hud.get_panel_ids().has(player_id) or MatchState.is_eliminated(player_id):
		return
	if not _hud.get_percent_color(player_id).is_equal_approx(Hud.percent_color(percent)):
		_problems.append("las cifras del jugador %d no llevan el color de su %%" % player_id)
	if _hud.get_percent_scale(player_id) <= 1.0:
		_problems.append("las cifras del jugador %d no saltan al cambiar" % player_id)


func _on_crown_changed(player_id: int) -> void:
	_crown_log.append(str(player_id))


func _on_registry_changed() -> void:
	if PlayerRegistry.is_joined(0):
		var first: String = PlayerRegistry.get_player_name(0)
		if not _first_names_seen.has(first):
			_first_names_seen.append(first)
	_check_hud()

# --- Colocacion y capturas ---


func _ground_spawn_y() -> float:
	return _main.get_level().get_spawn_points()[1].global_position.y


## Todos a la plataforma principal, repartidos.
func _place_all() -> void:
	var ids: PackedInt32Array = PlayerRegistry.get_player_ids()
	for index: int in ids.size():
		var stickman: Stickman = _spawner.get_stickman(ids[index])
		if stickman != null:
			stickman.teleport(Vector2(SLOT_XS[index], _ground_spawn_y()) - stickman.get_center())


func _throw_out(player_id: int) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		_problems.append("no hay stickman del jugador %d que sacar del nivel" % player_id)
		return
	var bottom: float = _main.get_level().blast_rect.end.y
	stickman.teleport(Vector2(0.0, bottom + BELOW_BLAST - stickman.get_center().y))


## Con ventana, guarda lo que se ve ahora en .out/shots/hud/<nombre>.png. Sin ventana no hace nada.
func _shoot(shot_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if get_viewport().use_hdr_2d:
		image = ShotImage.to_srgb8(image)
	var folder: String = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(
		"shots/hud",
	)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("%s.png" % shot_name)
	var error: Error = image.save_png(path)
	if error != OK:
		_problems.append("no se pudo guardar %s (error %d)" % [path, error])
	metrics["shot_%s" % shot_name] = path

# --- Jugadores y condiciones ---


func _owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	if _local_players >= 2:
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
	for pad: int in maxi(_local_players - 2, 0):
		_expect(
			_join.join_device(InputRouter.DeviceKind.PAD, pad),
			"un mando no pudo pedir su jugador",
		)
	await _wait_until(
		_own_players_are.bind(_local_players),
		WAIT_TICKS,
		"tener jugador en el registro",
	)


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _name_is(player_id: int, wanted: String) -> bool:
	return PlayerRegistry.get_player_name(player_id) == wanted


func _own_not_ready() -> bool:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if PlayerRegistry.is_ready(player_id):
			return false
	return true


func _all_ready(count: int) -> bool:
	return (
		MatchState.phase == MatchState.Phase.LOBBY
		and PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()
	)


func _match_is(index: int) -> bool:
	return _match_index >= index


func _lobby_returns_are(count: int) -> bool:
	return _lobby_returns >= count


func _can_be_thrown(player_id: int) -> bool:
	return (
		_spawner.get_player_node(player_id) != null or MatchState.phase != MatchState.Phase.PLAYING
	)


func _crown_is(player_id: int) -> bool:
	return MatchState.crown_player_id == player_id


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
	while NetManager.now_ms() < _start_ms + offset_ms:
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
				"tiempo agotado esperando %s: partida %d, fase %s, vidas '%s', corona %d, nombres '%s'"
				% [
					what,
					_match_index,
					MatchState.describe(),
					MatchState.describe_stocks(),
					MatchState.crown_player_id,
					PlayerRegistry.describe_names(),
				],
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
	metrics["final_hud_log"] = " // ".join(_hud_log)
	metrics["final_phase_log"] = " > ".join(_phase_log)
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		_problems.append("tras salir no quedo en modo local")
	finish(_problems.is_empty(), "; ".join(_problems))
