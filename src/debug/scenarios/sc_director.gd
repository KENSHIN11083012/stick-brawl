extends Scenario
## El director de armas (docs/DECISIONES.md, seccion 8) por el camino de verdad: Main, lobby, RoundFlow,
## MatchReferee, DecisionTracker, WeaponAuthority y WeaponDirectorNode, en el nivel 1 (con cajas
## rompibles). Una partida local de dos rondas (42 s y 11 s) con los jugadores quietos y la partida
## claramente desequilibrada: J1 con 1 vida y 140 %, J2 con 3 vidas y 10 %, anunciado por el host al
## empezar la ronda.
##
##   semilla 1        modo Azar: tiene que dar EXACTAMENTE lo de siempre. Se emula el sorteo antiguo
##                    (WeaponSpawner con la misma semilla: intervalo, arma, x) y las tres primeras armas
##                    anunciadas coinciden en hora, tipo y x; el director no llega a tomar ninguna decision
##   semillas 2 a 8   Bayes, Wald, Maximax, Hurwicz, Savage, Laplace y Posibilidad, eligiendo entre las
##                    seis armas con las que se hizo la cuenta a mano (EXPECTED)
##   semillas 12 a 18 los mismos siete modos eligiendo entre TODAS las armas del juego: no hay cuenta a
##                    mano, pero si todo lo demas (los criterios recalculados, el arma anunciada, las
##                    horas, las cajas y el coste de cada decision)
##   semillas 101-103 capturas de la pagina del director en el panel de F2 (Bayes, Wald, Azar)
##   --host / --join  lo mismo en red (modo Bayes por --director); cada proceso aporta un jugador
##
## Que se comprueba con un modo del director:
##   - la primera decision es valida y la elegida es la que sale de aplicar su criterio a la matriz que
##     la propia decision ensena (se recalculan los siete criterios con PayoffMatrix y tienen que coincidir);
##   - lo elegido es lo que se calculo a mano para esta situacion (EXPECTED: arma y zona por modo);
##   - el arma anunciada es la decidida y cae a menos de JITTER_PX de la x decidida;
##   - la primera arma de cada ronda se anuncia a los 8 s exactos; entre dos armas seguidas pasan entre
##     8 y 12 s (si no se salto un intento); nunca hay mas de 3 sueltas;
##   - nunca cae sobre una caja ni sobre un hueco;
##   - el coste de cada decision se mide en microsegundos y cabe en MAX_DECISION_USEC;
##   - el registro de apariciones (hora, numero, tipo, x) es identico en todos los procesos (lo compara
##     tools\run_net_pair.ps1) y no se rechaza ninguna peticion.

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const LEVEL: int = LevelLoader.LEVEL_01
const ROUND_ONE_MS: int = 42000
const ROUND_TWO_MS: int = 11000
const SHORT_PAUSE_MS: int = 1500
const LINGER_TICKS: int = 240
const SETTLE_LOBBY_TICKS: int = 90
const FIRST_SPAWN_MS: int = 8000
const MAX_APPEAR_ERROR_MS: int = 100
const MIN_SPAWNS_ROUND_ONE: int = 3
const SHOT_SEED: int = 101
const SHOT_TICKS: int = 30
## Lo que tarda como mucho una decision (us). Una decision cada 8 a 12 s: esto es un tick de fisica y medio.
const MAX_DECISION_USEC: int = 12000
## Partida desequilibrada: vidas y % de J1 (el que pierde) y de J2.
const LOSER_STOCKS: int = 1
const LEADER_STOCKS: int = 3
const LOSER_PERCENT: float = 140.0
const LEADER_PERCENT: float = 10.0
## Modo por semilla (la semilla 1 es Azar).
const MODE_BY_SEED: Dictionary[int, int] = {
	1: WeaponDirector.Mode.RANDOM,
	2: WeaponDirector.Mode.BAYES,
	3: WeaponDirector.Mode.WALD,
	4: WeaponDirector.Mode.MAXIMAX,
	5: WeaponDirector.Mode.HURWICZ,
	6: WeaponDirector.Mode.SAVAGE,
	7: WeaponDirector.Mode.LAPLACE,
	8: WeaponDirector.Mode.LIKELIHOOD,
	12: WeaponDirector.Mode.BAYES,
	13: WeaponDirector.Mode.WALD,
	14: WeaponDirector.Mode.MAXIMAX,
	15: WeaponDirector.Mode.HURWICZ,
	16: WeaponDirector.Mode.SAVAGE,
	17: WeaponDirector.Mode.LAPLACE,
	18: WeaponDirector.Mode.LIKELIHOOD,
	101: WeaponDirector.Mode.BAYES,
	102: WeaponDirector.Mode.WALD,
	103: WeaponDirector.Mode.RANDOM,
}
## Lo calculado aparte (las formulas de DirectorModel en otro lenguaje, con los numeros de esta situacion:
## J1 en (-99.9, -55.1), 140 %, victoria 0.037; J2 en (320.5, -213.3), 10 %, 0.963; pelea de Markov 0.504;
## nivel 1; las seis armas del juego; R = 1): (id de arma, zona) que elige cada modo. Escopeta = 5,
## Sniper = 6, zona 3 = lejos de todos. A priori (0.098, 0.082, 0.446, 0.374), a posteriori (0.067, 0.145,
## 0.181, 0.608), VEIP 0.0376. Wald, Hurwicz, Savage, Laplace y Bayes eligen la escopeta; Maximax y
## Posibilidad, el sniper (su mejor pago es mas alto, el peor es peor).
## Esa cuenta vale para esas seis armas: las semillas de EXPECTED eligen solo entre ellas (HAND_POOL).
const HAND_POOL: Array[int] = [
	ContentDB.WEAPON_PISTOL,
	ContentDB.WEAPON_SWORD,
	ContentDB.WEAPON_SPEAR,
	ContentDB.WEAPON_UZI,
	ContentDB.WEAPON_SHOTGUN,
	ContentDB.WEAPON_SNIPER,
]
const EXPECTED: Dictionary[int, Vector2i] = {
	2: Vector2i(5, 3),
	3: Vector2i(5, 3),
	4: Vector2i(6, 3),
	5: Vector2i(5, 3),
	6: Vector2i(5, 3),
	7: Vector2i(5, 3),
	8: Vector2i(6, 3),
	101: Vector2i(5, 3),
	102: Vector2i(5, 3),
}

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _loader: LevelLoader = null
var _weapons: WeaponAuthority = null
var _director: WeaponDirectorNode = null
var _tracker: DecisionTracker = null
var _panel: AnalysisPanel = null
var _world: Node = null
var _entities: Node = null
var _role: String = "local"
var _tick: int = 0
var _leaving: bool = false
var _start_ms: int = 0
var _world_nodes_at_start: int = 0
var _mode: int = WeaponDirector.Mode.BAYES
var _spawn_log: PackedStringArray = PackedStringArray()
var _rest_log: PackedStringArray = PackedStringArray()
var _gone_log: PackedStringArray = PackedStringArray()
## (hora de aparicion, tipo, x) de cada arma anunciada, de la ronda en curso.
var _announced: Array[Vector3] = []
var _announced_all: Array[Vector3] = []
var _max_loose_seen: int = 0
var _seen_ids: Dictionary[int, bool] = { }
var _skips_seen: int = 0
var _unbalanced: bool = false
var _rest_positions: Dictionary[int, Vector2] = { }
var _decision_checked: int = 0
var _first_decision: WeaponDirector.Decision = null
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 9000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_weapons = _main.get_node("WeaponAuthority") as WeaponAuthority
	_director = _weapons.get_director()
	_tracker = _main.get_decision()
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_loader = _main.get_level_loader()
	_world = _main.get_node("World")
	_entities = _world.get_node("Entities")
	_world_nodes_at_start = _count_nodes(_world)
	process_priority = 100
	_weapons.spawning_enabled = true
	_weapons.auto_pickup_enabled = false
	_weapons.get_spawner().set_seed(seed_value * 7919 + 13)
	if not CmdArgs.has_flag("director"):
		_director.mode_override = MODE_BY_SEED.get(seed_value, WeaponDirector.Mode.BAYES)
	_mode = _director.get_mode()
	if EXPECTED.has(seed_value):
		for weapon_id: int in HAND_POOL:
			_director.weapon_pool.append(ContentDB.get_weapon(weapon_id))
	metrics["pool"] = (
		_director.weapon_pool.size()
		if not _director.weapon_pool.is_empty()
		else ContentDB.get_weapons().size()
	)
	_weapons.weapon_announced.connect(_on_weapon_announced)
	_weapons.weapon_rested.connect(_on_weapon_rested)
	_weapons.weapon_gone.connect(_on_weapon_gone)
	NetManager.session_ended.connect(_on_session_ended)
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
	metrics["role"] = _role
	metrics["mode"] = WeaponDirector.get_mode_name(_mode)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	_check_tick()
	stepped.emit()


func _process(_delta: float) -> void:
	if is_done():
		return
	_max_loose_seen = maxi(_max_loose_seen, _weapons.get_loose_count())
	if _weapons.get_loose_count() > WeaponAuthority.MAX_LOOSE:
		_expect_once("mas de %d armas sueltas a la vez" % WeaponAuthority.MAX_LOOSE)

# --- Guion ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	if _role != "client":
		_flow.rounds_per_match = 2
		_flow.round_end_ms = SHORT_PAUSE_MS
		_flow.match_end_ms = SHORT_PAUSE_MS
		var wanted: int = PlayerRegistry.get_local_player_ids().size()
		wanted += CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_expect(_flow.host_start_match(LEVEL), "el host no pudo empezar la partida")
	await _play_round(1, ROUND_ONE_MS)
	if is_done():
		return
	_check_round_one()
	await _play_round(2, ROUND_TWO_MS)
	await _wait_until(_is_phase.bind(MatchState.Phase.LOBBY), WAIT_TICKS, "volver al lobby")
	await _wait(SETTLE_LOBBY_TICKS)
	_expect(
		_weapons.get_weapon_ids().is_empty() and _entities.get_child_count() == 0,
		"en el lobby quedan armas",
	)
	_expect(
		_count_nodes(_world) == _world_nodes_at_start,
		"bajo World hay %d nodos (al arrancar, %d)" % [_count_nodes(_world), _world_nodes_at_start],
	)
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


func _play_round(round_number: int, length_ms: int) -> void:
	await _wait_until(_is_round_playing.bind(round_number), WAIT_TICKS * 2, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	_announced.clear()
	if _role != "client":
		_unbalance()
	if seed_value >= SHOT_SEED:
		await _shoot()
		return
	while NetManager.now_ms() - _start_ms < length_ms:
		if MatchState.phase != MatchState.Phase.PLAYING:
			await _abort("la ronda %d se acabo antes de tiempo" % round_number)
		await stepped
	_expect(not _announced.is_empty(), "en la ronda %d no se anuncio ningun arma" % round_number)
	if not _announced.is_empty():
		_expect(
			int(_announced[0].x) == FIRST_SPAWN_MS,
			"la primera arma de la ronda %d se anuncio para los %d ms (se esperaban %d)"
			% [round_number, int(_announced[0].x), FIRST_SPAWN_MS],
		)
	if _role != "client":
		_expect(_flow.host_end_round(), "el host no pudo cerrar la ronda %d" % round_number)
	await _wait_until(_is_not_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "el fin de ronda")


## (Host) La partida desequilibrada: J1 con una vida y 140 %, J2 con tres vidas y 10 %. Lo anuncia por
## los canales de siempre, asi que todos los procesos lo ven igual.
func _unbalance() -> void:
	var state: Protocol.MatchStocks = Protocol.MatchStocks.new()
	state.valid = true
	state.in_match_mask = MatchState.get_in_match_mask()
	state.stocks_per_player = MatchState.stocks_per_player
	state.time_limit_s = roundi(float(MatchState.time_limit_ms) / 1000.0)
	var ids: PackedInt32Array = PlayerRegistry.get_player_ids()
	for index: int in ids.size():
		state.stocks[ids[index]] = LOSER_STOCKS if index == 0 else LEADER_STOCKS
	MatchState.host_announce_stocks(state)
	for index: int in ids.size():
		MatchState.host_set_percent(ids[index], LOSER_PERCENT if index == 0 else LEADER_PERCENT)
	_unbalanced = true


func _check_tick() -> void:
	var loose: int = _weapons.get_loose_count()
	_max_loose_seen = maxi(_max_loose_seen, loose)
	if loose > WeaponAuthority.MAX_LOOSE:
		_expect_once("mas de %d armas sueltas a la vez" % WeaponAuthority.MAX_LOOSE)
	if not NetManager.is_host():
		return
	# Con el maximo de sueltas un intento no suelta nada: el host quita la mas vieja ya quieta.
	if _weapons.spawns_skipped > _skips_seen:
		_skips_seen = _weapons.spawns_skipped
		for weapon_id: int in _weapons.get_weapon_ids():
			var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
			if node != null and node.is_resting():
				_weapons.host_remove_weapon(weapon_id)
				break
	_check_new_decision()


## (Host, con director) Cada decision nueva se comprueba una vez.
func _check_new_decision() -> void:
	if _mode == WeaponDirector.Mode.RANDOM:
		_expect(_director.decisions_made == 0, "en modo Azar el director tomo una decision")
		return
	if _director.decisions_made <= _decision_checked:
		return
	_decision_checked = _director.decisions_made
	var decision: WeaponDirector.Decision = _director.last_decision
	if _first_decision == null:
		_first_decision = decision
		_check_first_decision(decision)
	_expect(decision.valid, "una decision no valida: %s" % decision.error)
	_expect(
		decision.usec <= MAX_DECISION_USEC,
		"una decision tardo %d us (max %d)" % [decision.usec, MAX_DECISION_USEC],
	)


## La primera decision de la partida, con la partida desequilibrada ya anunciada.
func _check_first_decision(decision: WeaponDirector.Decision) -> void:
	_expect(decision.valid, "la primera decision no vale: %s" % decision.error)
	if not decision.valid:
		return
	var situation: DirectorSituation = decision.situation
	_expect(situation.count() == 2, "la situacion lleva %d jugadores" % situation.count())
	_expect(
		_unbalanced and situation.win_probs[0] < situation.win_probs[1],
		"J1 no figura como el que va perdiendo: %s" % str(situation.win_probs),
	)
	_expect(decision.mode == _mode, "la decision es del modo %d" % decision.mode)
	# Los siete criterios, recalculados aqui con PayoffMatrix sobre la matriz que ensena la decision.
	for criterion: int in WeaponDirector.CRITERION_COUNT:
		var again: PayoffMatrix.Choice = PayoffMatrix.decide(
			criterion as PayoffMatrix.Criterion,
			decision.utilities,
			decision.posterior,
			decision.alpha,
		)
		_expect(
			again.valid and again.ties.has(decision.picks[criterion]),
			"%s: la decision elige la fila %d y el recalculo %s"
			% [PayoffMatrix.CRITERION_NAMES[criterion], decision.picks[criterion], str(again.ties)],
		)
	_expect(
		decision.best == decision.picks[WeaponDirector.criterion_of(_mode)],
		"la alternativa elegida no es la de su criterio",
	)
	var total: float = 0.0
	for chance: float in decision.posterior:
		total += chance
	_expect(absf(total - 1.0) < 0.000001, "las a posteriori suman %s" % total)
	_expect(decision.veip >= 0.0, "VEIP negativo: %s" % decision.veip)
	if EXPECTED.has(seed_value):
		var expected: Vector2i = EXPECTED[seed_value]
		_expect(
			decision.weapon_id == expected.x and decision.zone_kind == expected.y,
			"el modo %s elige %s y se calculo a mano %d / %d"
			% [
				WeaponDirector.get_mode_name(_mode),
				decision.get_chosen_label(),
				expected.x,
				expected.y,
			],
		)
	metrics["first_pieces"] = _describe_pieces(situation)
	metrics["first_zones"] = _describe_zones(situation)
	if seed_value == 2:
		_expect(
			absf(decision.veip - 0.0376) < 0.001,
			"VEIP %.4f (se calculo aparte 0.0376)" % decision.veip,
		)
		_expect(
			absf(decision.posterior[3] - 0.6075) < 0.001
			and absf(decision.prior[2] - 0.4458) < 0.001,
			"a priori / a posteriori distintas de lo calculado aparte: %s / %s"
			% [str(decision.prior), str(decision.posterior)],
		)
	metrics["first_choice"] = decision.get_chosen_label()
	metrics["first_x"] = snappedf(decision.x, 0.01)
	metrics["first_picks"] = _describe_picks(decision)
	metrics["first_situation"] = _describe_situation(situation)
	metrics["first_prior"] = _describe_vector(decision.prior)
	metrics["first_posterior"] = _describe_vector(decision.posterior)
	metrics["first_veip"] = snappedf(decision.veip, 0.0001)
	metrics["first_certainty_equivalent"] = snappedf(decision.certainty_equivalent, 0.0001)
	metrics["first_tree_path"] = " | ".join(decision.tree.evaluation.path)


func _check_round_one() -> void:
	_expect(
		_announced_all.size() >= MIN_SPAWNS_ROUND_ONE,
		"en la primera ronda cayeron %d armas (se esperaban al menos %d)"
		% [_announced_all.size(), MIN_SPAWNS_ROUND_ONE],
	)
	# Las tres primeras armas van una detras de otra, sin intento saltado de por medio.
	for index: int in range(1, mini(MIN_SPAWNS_ROUND_ONE, _announced_all.size())):
		var gap: int = int(_announced_all[index].x - _announced_all[index - 1].x)
		_expect(
			gap >= WeaponSpawner.MIN_INTERVAL_MS and gap <= WeaponSpawner.MAX_INTERVAL_MS,
			"dos armas aparecen con %d ms de diferencia (debe estar entre %d y %d)"
			% [gap, WeaponSpawner.MIN_INTERVAL_MS, WeaponSpawner.MAX_INTERVAL_MS],
		)
	if _mode == WeaponDirector.Mode.RANDOM:
		# Solo donde se sortea (local o anfitrion); un cliente solo ve lo que cae.
		if _role != "client":
			_check_random_matches_the_old_draw()
	elif NetManager.is_host():
		_expect(_director.decisions_made >= 1, "el director no decidio nada")
		metrics["decisions"] = _director.decisions_made
		metrics["decisions_waited"] = _director.decisions_waited
		metrics["decision_usec_max"] = _director.decision_usec_max
		metrics["decision_usec_avg"] = roundi(
			float(_director.decision_usec_total) / float(maxi(_director.decisions_made, 1))
		)

# --- Modo Azar: lo de siempre ---


## Emula el sorteo de antes (WeaponSpawner con la misma semilla) y lo compara con lo que cayo.
func _check_random_matches_the_old_draw() -> void:
	var level: Level = _loader.get_level()
	if level == null:
		_problems.append("no hay nivel para emular el sorteo")
		return
	var old: WeaponSpawner = WeaponSpawner.new()
	old.set_seed(seed_value * 7919 + 13)
	old.start_round(0)
	var emulated: PackedStringArray = PackedStringArray()
	var due: int = old.get_next_ms()
	for index: int in MIN_SPAWNS_ROUND_ONE:
		old.advance()
		var weapon: WeaponData = old.pick_weapon(ContentDB.get_weapons())
		var center: Vector2 = old.pick_drop_position(level, WeaponSpawner.get_drop_margin(weapon))
		emulated.append("%d:%d:%.1f" % [due, weapon.id, center.x])
		due = old.get_next_ms()
	var real: PackedStringArray = PackedStringArray()
	for index: int in mini(MIN_SPAWNS_ROUND_ONE, _announced_all.size()):
		var item: Vector3 = _announced_all[index]
		real.append("%d:%d:%.1f" % [int(item.x), int(item.y), item.z])
	metrics["old_draw"] = " ".join(emulated)
	metrics["real_draw"] = " ".join(real)
	_expect(
		emulated == real,
		"el sorteo de siempre daba '%s' y cayo '%s'" % [" ".join(emulated), " ".join(real)],
	)
	_expect(_weapons.get_director().decisions_made == 0, "el director decidio en modo Azar")

# --- Senales de WeaponAuthority ---


func _on_weapon_announced(weapon_id: int) -> void:
	var weapon: WeaponData = _weapons.get_weapon_data(weapon_id)
	var offset: int = _weapons.get_appear_ms(weapon_id) - MatchState.start_time_ms
	var spawn_x: float = _weapons.get_spawn_position(weapon_id).x
	_spawn_log.append(
		"r%d:%d:%d:%d:%.2f" % [MatchState.round_number, offset, weapon_id, weapon.id, spawn_x]
	)
	_announced.append(Vector3(offset, weapon.id, spawn_x))
	if MatchState.round_number == 1:
		_announced_all.append(Vector3(offset, weapon.id, spawn_x))
	_expect(not _seen_ids.has(weapon_id), "el numero de arma %d se repite" % weapon_id)
	_seen_ids[weapon_id] = true
	var level: Level = _loader.get_level()
	if level == null:
		_problems.append("se anuncio el arma %d sin nivel cargado" % weapon_id)
		return
	var margin: float = WeaponSpawner.get_drop_margin(weapon)
	_expect(
		WeaponSpawner.is_over_ground(level.get_pieces(), spawn_x, WeaponSpawner.EDGE_MARGIN - 0.01),
		"el arma %d cae en x = %.1f, donde no hay suelo" % [weapon_id, spawn_x],
	)
	for rect: Rect2 in WeaponSpawner.get_crate_rects(level):
		_expect(
			spawn_x < rect.position.x - margin + 0.01 or spawn_x > rect.end.x + margin - 0.01,
			"el arma %d (x = %.1f) cae sobre una caja o a menos de %.0f px de ella"
			% [weapon_id, spawn_x, margin],
		)
	if _mode != WeaponDirector.Mode.RANDOM and NetManager.is_host():
		# El arma que se anuncia es la que acaba de decidir el director.
		var decided: WeaponDirector.Decision = _director.last_decision
		_expect(
			decided != null and weapon.id == decided.weapon_id,
			"se anuncio el arma %d y el director habia decidido otra" % weapon.id,
		)
		if decided != null:
			_expect(
				absf(spawn_x - decided.x) <= DirectorZones.JITTER_PX + 0.5,
				"x = %.1f; el director decidio %.1f (mas/menos %.0f)"
				% [spawn_x, decided.x, DirectorZones.JITTER_PX],
			)


func _on_weapon_rested(weapon_id: int) -> void:
	var rest: WeaponMessages.Rest = _weapons.get_rest(weapon_id)
	if rest == null:
		return
	_rest_positions[weapon_id] = rest.position
	_rest_log.append(
		"%d:%.2f,%.2f,%.3f" % [weapon_id, rest.position.x, rest.position.y, rest.rotation]
	)


func _on_weapon_gone(weapon_id: int, reason: int) -> void:
	_gone_log.append("%d:%d" % [weapon_id, reason])

# --- Medidas finales ---


func _record_final() -> void:
	metrics["spawn_log"] = " ".join(_spawn_log)
	metrics["rest_log"] = " ".join(_rest_log)
	metrics["gone_log"] = " ".join(_gone_log)
	metrics["weapons_in_lobby"] = "'%s'" % _weapons.describe()
	metrics["registry"] = PlayerRegistry.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["world_nodes"] = _count_nodes(_world)
	metrics["max_loose_seen"] = _max_loose_seen
	metrics["ignored_events"] = _weapons.ignored_events
	metrics["rejected_requests"] = NetManager.get_rejected_request_count()
	_expect(_weapons.ignored_events == 0, "%d eventos de armas no valian" % _weapons.ignored_events)
	_expect(
		NetManager.get_rejected_request_count() == 0,
		"peticiones rechazadas: %d" % NetManager.get_rejected_request_count(),
	)
	_expect(
		_max_loose_seen <= WeaponAuthority.MAX_LOOSE,
		"mas de %d armas sueltas" % WeaponAuthority.MAX_LOOSE,
	)
	if NetManager.is_host() and _mode != WeaponDirector.Mode.RANDOM:
		_expect(
			_director.decision_usec_max <= MAX_DECISION_USEC,
			"decision lenta: %d us" % _director.decision_usec_max,
		)


func _describe_picks(decision: WeaponDirector.Decision) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for criterion: int in WeaponDirector.CRITERION_COUNT:
		parts.append(
			"%s=%s"
			% [
				PayoffMatrix.CRITERION_NAMES[criterion].get_slice(" ", 0),
				decision.get_alt_label(decision.picks[criterion]),
			],
		)
	return "; ".join(parts)


func _describe_situation(situation: DirectorSituation) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for index: int in situation.count():
		parts.append(
			"%d@(%.1f,%.1f) %.1f%% v%d p=%.4f c=%.4f"
			% [
				situation.player_ids[index],
				situation.positions[index].x,
				situation.positions[index].y,
				situation.percents[index],
				situation.stocks[index],
				situation.win_probs[index],
				situation.combat_forecast[index],
			],
		)
	parts.append("hits=%s" % situation.recent_hits)
	return " | ".join(parts)


func _describe_pieces(situation: DirectorSituation) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for piece: Level.Piece in situation.pieces:
		parts.append(
			"%s[%.0f..%.0f,%.0f..%.0f]%s"
			% [
				piece.label,
				piece.rect.position.x,
				piece.rect.end.x,
				piece.rect.position.y,
				piece.rect.end.y,
				"o" if piece.oneway else "",
			],
		)
	return " ".join(parts)


func _describe_zones(situation: DirectorSituation) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for zone: DirectorZones.Zone in DirectorZones.build(situation, WeaponSpawner.EDGE_MARGIN):
		parts.append(
			"%s@%.1f,%.1f" % [DirectorZones.SHORT_NAMES[zone.kind], zone.x, zone.landing_y]
		)
	return " ".join(parts)


func _describe_vector(values: PackedFloat64Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: float in values:
		parts.append("%.4f" % value)
	return " ".join(parts)

# --- Capturas ---


## Semillas 101 a 103: se espera a la primera decision (o a los 10 s, en Azar), se abre la pagina del
## director del panel y se termina sin salir: la captura del harness coge lo que hay en pantalla.
func _shoot() -> void:
	var waited: int = 0
	while waited < WAIT_TICKS * 2:
		if _mode == WeaponDirector.Mode.RANDOM:
			if NetManager.now_ms() - _start_ms > FIRST_SPAWN_MS + 1500:
				break
		elif _director.decisions_made >= 1:
			break
		await stepped
		waited += 1
	await _wait(60)
	# El panel se crea al montar la interfaz de la partida: no existe todavia en setup().
	_panel = _main.get_analysis()
	if _panel == null:
		await _abort("no hay panel de analisis")
	_panel.open_page(4)
	await _wait(SHOT_TICKS)
	_expect(
		_panel.is_open() and _panel.get_page() == 4,
		"el panel no esta en la pagina del director",
	)
	_expect(
		_panel.get_text().contains(ReportText.PAGE_TITLES[4]),
		"la pagina del director no lleva su titulo",
	)
	if _mode != WeaponDirector.Mode.RANDOM:
		_expect(_panel.get_text().contains("MATRIZ DE PAGOS"), "la pagina no ensena la matriz")
	_leaving = true
	finish(_problems.is_empty(), "; ".join(_problems))

# --- Jugadores y esperas ---


func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	var own: int = 1
	if _role == "local":
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
		own = 2
	await _wait_until(_own_players_are.bind(own), WAIT_TICKS, "tener jugador en el registro")
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _all_ready(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()


func _is_round_playing(round_number: int) -> bool:
	return (
		MatchState.phase == MatchState.Phase.PLAYING and MatchState.round_number == round_number
	)


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_not_phase(phase: int) -> bool:
	return MatchState.phase != phase


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _expect_once(problem: String) -> void:
	if not _problems.has(problem):
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()


func _wait(ticks: int) -> void:
	for tick: int in ticks:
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
				"tiempo agotado esperando %s: fase %s, armas '%s'"
				% [what, MatchState.describe(), _weapons.describe()],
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
