class_name DecisionTracker
extends Node
## Aplica la teoria de decisiones a la partida que se esta jugando. Nodo `Main/DecisionTracker` (lo
## crea Main); solo OBSERVA: no cambia nada del juego ni envia nada por la red. Todo sale de lo que
## cada proceso ya tiene: los jugadores que ve en el nivel (suyos o titeres), los eventos de golpe
## (HIT y HIT_COMMIT) y el estado de la partida (MatchState: fases, vidas y KO).
##
## Lo que lleva, por partida (se reinicia al empezar la siguiente y se conserva en el lobby, para
## poder mirarlo despues):
##   1. Un ActionPredictor por jugador: la cadena de Markov de sus acciones (ActionStates), estimada
##      mientras juega, con su prediccion de la accion siguiente y cuantas acierta.
##   2. La probabilidad de victoria de cada jugador (MatchChain: la partida por vidas como cadena
##      absorbente), recalculada en cada KO, con el historial KO a KO. Sale de MatchState, que es
##      igual en todos los procesos: el historial coincide en el host y en los clientes.
##   3. Un EncounterLog por pareja de jugadores: los cruces atacar / cubrirse / esperar y su dano
##      neto. Con el, get_report() monta el informe de teoria de juegos (GameReport) de los dos
##      finalistas.
## Lo que se ve de un jugador de otro PC llega con el retraso de su titere: las cadenas de acciones
## y los cruces pueden diferir un poco de un proceso a otro; las probabilidades de victoria, no.
##
## Coste: un vistazo por jugador y por pareja en cada tick de fisica, solo con la ronda en marcha
## (unas pocas comparaciones); la cadena de la partida se resuelve solo en cada KO. Las matrices, la
## solucion del juego y los textos se calculan cuando alguien los pide (el panel, al estar abierto).

## Ticks sobre los que se mide la velocidad horizontal de un jugador (0.1 s): la pose de un titere
## cambia una vez por frame dibujado, no por tick.
const SPEED_WINDOW_TICKS: int = 12
const NO_PLAYER: int = -1
const METHOD_OBSERVED: String = "resultado de la ronda"

## Si es valido, `node_source.call(player_id)` da el nodo del jugador en vez del SpawnManager (pruebas).
var node_source: Callable = Callable()
## Mide lo que cuesta el tick de este nodo (para comprobar que no pesa).
var profile_enabled: bool = false
var profile_usec: int = 0
var profile_ticks: int = 0

## Historial de la probabilidad de victoria en la ronda en curso (o en la ultima): una entrada al
## repartirse las vidas y otra por cada KO.
var win_history: Array[WinEntry] = []
## La ultima decision del director de armas (la escribe WeaponDirectorNode, solo en el host): lo que
## ensena la pagina 5 del panel de F2. null si el director aun no ha decidido nada.
var director_decision: WeaponDirector.Decision = null

var _spawner: SpawnManager = null
var _predictors: Array[ActionPredictor] = []
## Un EncounterLog por pareja: clave = menor * MAX_PLAYERS + mayor.
var _logs: Dictionary[int, EncounterLog] = { }
## A que pareja va cada golpe aceptado que espera confirmacion.
var _hit_pairs: Dictionary[int, int] = { }
var _participants: PackedInt32Array = PackedInt32Array()
var _names: PackedStringArray = PackedStringArray()
var _present: Array[bool] = []
var _actions: PackedInt32Array = PackedInt32Array()
var _centers: PackedVector2Array = PackedVector2Array()
## Ultimas posiciones x de cada jugador (anillo de SPEED_WINDOW_TICKS) y cuantas hay.
var _x_rings: Array[PackedFloat32Array] = []
var _x_counts: PackedInt32Array = PackedInt32Array()
var _tick: int = 0
var _active: bool = false
var _matches: int = 0
## Jugadores eliminados (sin vidas), en el orden en que cayeron.
var _eliminated: PackedInt32Array = PackedInt32Array()
var _report: GameReport.Report = null
var _report_stamp: int = -1
var _report_pair: Vector2i = Vector2i(NO_PLAYER, NO_PLAYER)


static func create(spawner: SpawnManager) -> DecisionTracker:
	var tracker: DecisionTracker = DecisionTracker.new()
	tracker.name = "DecisionTracker"
	tracker._spawner = spawner
	return tracker


func _init() -> void:
	for _player: int in Protocol.MAX_PLAYERS:
		_predictors.append(ActionPredictor.new())
		_present.append(false)
		var ring: PackedFloat32Array = PackedFloat32Array()
		ring.resize(SPEED_WINDOW_TICKS)
		_x_rings.append(ring)
	_names.resize(Protocol.MAX_PLAYERS)
	_actions.resize(Protocol.MAX_PLAYERS)
	_actions.fill(ActionStates.NO_ACTION)
	_centers.resize(Protocol.MAX_PLAYERS)
	_x_counts.resize(Protocol.MAX_PLAYERS)


func _ready() -> void:
	MatchState.phase_changed.connect(_on_phase_changed)
	MatchState.rules_changed.connect(_on_rules_changed)
	MatchState.player_ko.connect(_on_player_ko)
	PlayerRegistry.changed.connect(_remember_names)
	var combat: CombatAuthority = get_node_or_null("../CombatAuthority") as CombatAuthority
	if combat != null:
		combat.hit_confirmed.connect(on_hit)
		combat.hit_committed.connect(on_commit)
	_active = MatchState.phase == MatchState.Phase.PLAYING


func _physics_process(_delta: float) -> void:
	if not _active:
		return
	if not profile_enabled:
		step_tick()
		return
	var before: int = Time.get_ticks_usec()
	step_tick()
	profile_usec += Time.get_ticks_usec() - before
	profile_ticks += 1


## Un tick de observacion: que hace cada jugador y como va cada pareja. Lo llama este nodo en cada
## tick de fisica con la ronda en marcha.
func step_tick() -> void:
	_tick += 1
	for player_id: int in _participants:
		_observe_player(player_id)
	for first_index: int in _participants.size():
		for second_index: int in range(first_index + 1, _participants.size()):
			_step_pair(_participants[first_index], _participants[second_index])

# --- Consultas ---


## Hay datos de alguna partida (en curso o ya terminada).
func has_match() -> bool:
	return _matches > 0 and not _participants.is_empty()


## La ronda esta en marcha (se esta observando).
func is_observing() -> bool:
	return _active


## Jugadores de la partida, en orden de player_id.
func get_participants() -> PackedInt32Array:
	return _participants.duplicate()


func get_player_label(player_id: int) -> String:
	if player_id < 0 or player_id >= _names.size() or _names[player_id].is_empty():
		return "J%d" % (player_id + 1)
	return _names[player_id]


func get_predictor(player_id: int) -> ActionPredictor:
	if player_id < 0 or player_id >= _predictors.size():
		return null
	return _predictors[player_id]


## Lo que se ve hacer al jugador en este tick (ActionStates.Action), o NO_ACTION si no esta.
func get_action(player_id: int) -> int:
	if player_id < 0 or player_id >= _actions.size():
		return ActionStates.NO_ACTION
	return _actions[player_id]


## Acierto del predictor sumando a todos los jugadores (0 a 1), o -1 si no se ha puntuado nada.
func get_accuracy() -> float:
	var made: int = 0
	var right: int = 0
	for player_id: int in _participants:
		made += _predictors[player_id].predictions_made
		right += _predictors[player_id].predictions_right
	return float(right) / made if made > 0 else -1.0


## La ultima entrada del historial (el estado actual de la cadena de la partida), o null.
func get_win_state() -> WinEntry:
	return null if win_history.is_empty() else win_history[win_history.size() - 1]


## Probabilidad de victoria de un jugador ahora (0 a 1), o -1 si no hay cadena.
func get_win_probability(player_id: int) -> float:
	var state: WinEntry = get_win_state()
	if state == null or player_id < 0 or player_id >= state.probabilities.size():
		return -1.0
	return state.probabilities[player_id]


## La entrada anterior a la ultima: lo que se estimaba antes del ultimo KO. null si no la hay.
func get_win_state_before_last() -> WinEntry:
	return null if win_history.size() < 2 else win_history[win_history.size() - 2]


## El historial en una linea, igual en todos los procesos si estan de acuerdo:
## "k0:0.500000/0.500000 k1v1:0.820800/0.179200".
func describe_win_history() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for entry: WinEntry in win_history:
		var values: PackedStringArray = PackedStringArray()
		for player_id: int in entry.players:
			values.append("%.6f" % entry.probabilities[player_id])
		var label: String = "k%d" % entry.ko_index
		if entry.victim_id != NO_PLAYER:
			label += "v%d" % entry.victim_id
		if entry.observed:
			label += "fin"
		parts.append("%s:%s" % [label, "/".join(values)])
	return " ".join(parts)


## La linea sobria para la pantalla de resultados: lo que se estimaba antes del ultimo KO, o "" si
## no hay nada que decir (una partida sin KO, o de un solo jugador).
func get_results_line() -> String:
	var before: WinEntry = get_win_state_before_last()
	var last: WinEntry = get_win_state()
	if before == null or last == null or last.victim_id == NO_PLAYER or not last.is_decided():
		return ""
	var parts: PackedStringArray = PackedStringArray()
	for player_id: int in before.players:
		parts.append(
			"%s %d %%"
			% [get_player_label(player_id), roundi(before.probabilities[player_id] * 100.0)],
		)
	return "probabilidad de victoria antes del ultimo KO:  %s" % "   ".join(parts)


## Los cruces de una pareja (en cualquier orden), o null si no hay.
func get_log(first_id: int, second_id: int) -> EncounterLog:
	return _logs.get(_pair_key(mini(first_id, second_id), maxi(first_id, second_id)))


## Los dos finalistas (menor player_id primero), o (NO_PLAYER, NO_PLAYER) si no hay dos jugadores.
## Con dos jugadores son ellos. Con mas: el ganador y el ultimo eliminado; mientras la ronda no
## esta decidida, los dos con mas probabilidad de ganar.
func get_finalists() -> Vector2i:
	if _participants.size() < 2:
		return Vector2i(NO_PLAYER, NO_PLAYER)
	if _participants.size() == 2:
		return Vector2i(_participants[0], _participants[1])
	var state: WinEntry = get_win_state()
	# Los dos con mas probabilidad de ganar (a igualdad, el de menor player_id).
	var first: int = NO_PLAYER
	var second: int = NO_PLAYER
	for player_id: int in _participants:
		if first == NO_PLAYER or _is_likelier(state, player_id, first):
			second = first
			first = player_id
		elif second == NO_PLAYER or _is_likelier(state, player_id, second):
			second = player_id
	if state != null and state.probabilities[first] >= 1.0 - MatrixMath.PROBABILITY_TOLERANCE:
		# Decidida: el rival del ganador es el ultimo que cayo.
		for index: int in range(_eliminated.size() - 1, -1, -1):
			if _eliminated[index] != first:
				second = _eliminated[index]
				break
	return Vector2i(mini(first, second), maxi(first, second))


## Verdadero si `player_id` tiene estrictamente mas probabilidad de ganar que `other`.
func _is_likelier(state: WinEntry, player_id: int, other: int) -> bool:
	if state == null:
		return false
	return state.probabilities[player_id] > state.probabilities[other] + MatrixMath.EPSILON


## El informe de teoria de juegos de los dos finalistas, con los datos de este instante. null si no
## hay dos jugadores. Se guarda mientras no cambien los datos.
func get_report() -> GameReport.Report:
	var pair: Vector2i = get_finalists()
	if pair.x == NO_PLAYER:
		return null
	var pair_log: EncounterLog = get_log(pair.x, pair.y)
	if pair_log == null:
		return null
	var stamp: int = pair_log.encounters.size() * 1000003 + _count_hits(pair_log)
	if _report != null and _report_pair == pair and _report_stamp == stamp:
		return _report
	_report = GameReport.build(
		pair_log.get_counts(),
		pair_log.get_sums(),
		get_nominal_matrix(),
		pair_log.get_follows(true),
		pair_log.get_follows(false),
	)
	_report_pair = pair
	_report_stamp = stamp
	return _report


## La matriz nominal del juego, con los numeros de los datos (el jab y el escudo).
static func get_nominal_matrix() -> Array[PackedFloat64Array]:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var shield: ShieldData = ContentDB.get_shield()
	return GameReport.nominal_matrix(
		jab.damage,
		shield.attacker_lockout_ticks >= jab.startup_ticks,
		shield.cooldown_ticks >= jab.startup_ticks,
	)


## Microsegundos por tick que cuesta observar (media), o 0 si no se ha medido.
func get_profile_usec_per_tick() -> float:
	return float(profile_usec) / profile_ticks if profile_ticks > 0 else 0.0

# --- Golpes (los avisa CombatAuthority en todos los procesos) ---


## El host acepto un golpe (evento HIT).
func on_hit(hit: Protocol.HitEvent) -> void:
	if not _active or hit == null or hit.attacker_id < 0 or hit.attacker_id == hit.victim_id:
		return
	var first: int = mini(hit.attacker_id, hit.victim_id)
	var second: int = maxi(hit.attacker_id, hit.victim_id)
	var pair_log: EncounterLog = _logs.get(_pair_key(first, second))
	if pair_log == null:
		return
	pair_log.add_hit(
		_tick,
		hit.hit_id,
		hit.attacker_id == first,
		Protocol.tenths_to_percent(hit.damage_tenths),
	)
	_hit_pairs[hit.hit_id] = _pair_key(first, second)


## Llego el resultado de un golpe (HIT_COMMIT). Vale aunque la ronda acabe de terminar.
func on_commit(commit: Protocol.HitCommit) -> void:
	if commit == null or not _hit_pairs.has(commit.hit_id):
		return
	var pair_log: EncounterLog = _logs.get(_hit_pairs[commit.hit_id])
	_hit_pairs.erase(commit.hit_id)
	if pair_log != null:
		pair_log.add_commit(
			commit.hit_id,
			commit.result == Protocol.HitResult.HIT,
			commit.result == Protocol.HitResult.PARRIED,
		)

# --- Observacion ---


func _observe_player(player_id: int) -> void:
	var node: Node2D = _get_node_of(player_id)
	if node == null:
		if _present[player_id]:
			_forget_presence(player_id)
		return
	var center: Vector2 = _center_of(node)
	var action: int = ActionStates.observe(node, _measure_speed(player_id, center.x))
	_present[player_id] = action != ActionStates.NO_ACTION
	_actions[player_id] = action
	_centers[player_id] = center
	_predictors[player_id].observe(action)


## El jugador ya no esta en el nivel: lo siguiente que haga no continua lo ultimo.
func _forget_presence(player_id: int) -> void:
	_present[player_id] = false
	_actions[player_id] = ActionStates.NO_ACTION
	_x_counts[player_id] = 0
	_predictors[player_id].break_sequence()


func _step_pair(first: int, second: int) -> void:
	var pair_log: EncounterLog = _logs.get(_pair_key(first, second))
	if pair_log == null:
		return
	var both: bool = _present[first] and _present[second]
	var engaged: bool = (
		both and _centers[first].distance_to(_centers[second]) <= EncounterLog.ENGAGE_DISTANCE
	)
	pair_log.step(
		_tick,
		engaged,
		both and _actions[first] != ActionStates.Action.STUNNED,
		both and _actions[second] != ActionStates.Action.STUNNED,
		ActionStates.to_strategy(_actions[first]),
		ActionStates.to_strategy(_actions[second]),
	)


## Velocidad horizontal (px/s) con las ultimas SPEED_WINDOW_TICKS posiciones.
func _measure_speed(player_id: int, x: float) -> float:
	var count: int = _x_counts[player_id]
	var slot: int = count % SPEED_WINDOW_TICKS
	var speed: float = 0.0
	if count > 0:
		# La mas antigua: la que se va a pisar (si el anillo esta lleno) o la primera.
		var oldest_slot: int = slot if count >= SPEED_WINDOW_TICKS else 0
		var oldest: float = _x_rings[player_id][oldest_slot]
		var span: int = mini(count, SPEED_WINDOW_TICKS)
		speed = (x - oldest) * Engine.physics_ticks_per_second / span
	_x_rings[player_id][slot] = x
	_x_counts[player_id] = count + 1
	return speed


func _get_node_of(player_id: int) -> Node2D:
	if node_source.is_valid():
		return node_source.call(player_id)
	return _spawner.get_player_node(player_id) if _spawner != null else null


func _center_of(node: Node2D) -> Vector2:
	var stickman: Stickman = node as Stickman
	if stickman != null:
		return stickman.get_center()
	var copy: StickmanPuppet = node as StickmanPuppet
	return copy.get_center() if copy != null else node.global_position

# --- Partida ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	match phase:
		MatchState.Phase.LOADING:
			if MatchState.round_number <= 1:
				_start_match()
			else:
				_start_round()
		MatchState.Phase.PLAYING:
			_active = true
		MatchState.Phase.ROUND_END, MatchState.Phase.MATCH_END:
			_end_round()
		MatchState.Phase.LOBBY:
			# Los datos se quedan: el panel los ensena en el lobby hasta la partida siguiente.
			_end_round()


## Empieza una partida: todo lo aprendido en la anterior se olvida.
func _start_match() -> void:
	_matches += 1
	_tick = 0
	_logs.clear()
	_hit_pairs.clear()
	_participants = PackedInt32Array()
	_report = null
	director_decision = null
	for player_id: int in Protocol.MAX_PLAYERS:
		_predictors[player_id].reset()
		_names[player_id] = ""
	_start_round()


## Empieza una ronda: las vidas se reparten de nuevo y con ellas la cadena de la partida.
func _start_round() -> void:
	_active = false
	win_history.clear()
	_eliminated = PackedInt32Array()
	for player_id: int in Protocol.MAX_PLAYERS:
		_forget_presence(player_id)


func _end_round() -> void:
	if not _active:
		return
	_active = false
	for player_id: int in Protocol.MAX_PLAYERS:
		_forget_presence(player_id)
	for pair_log: EncounterLog in _logs.values():
		pair_log.finish()
	_note_observed_winner()


## Llego el estado entero de vidas y reloj: quien juega y con cuantas vidas.
func _on_rules_changed() -> void:
	var mask: int = MatchState.get_in_match_mask()
	if mask == 0 or MatchState.phase == MatchState.Phase.LOBBY:
		return
	for player_id: int in Protocol.MAX_PLAYERS:
		if mask & (1 << player_id) == 0 or _participants.has(player_id):
			continue
		_participants.append(player_id)
	_participants.sort()
	for first_index: int in _participants.size():
		for second_index: int in range(first_index + 1, _participants.size()):
			var first: int = _participants[first_index]
			var second: int = _participants[second_index]
			if not _logs.has(_pair_key(first, second)):
				_logs[_pair_key(first, second)] = EncounterLog.new(first, second)
	_remember_names()
	_refresh_win(NO_PLAYER)


func _on_player_ko(ko: Protocol.KoEvent) -> void:
	if ko.victim_id >= 0 and ko.victim_id < Protocol.MAX_PLAYERS:
		_forget_presence(ko.victim_id)
		if ko.stocks_left <= 0 and not _eliminated.has(ko.victim_id):
			_eliminated.append(ko.victim_id)
	_refresh_win(ko.victim_id)


## Resuelve la cadena de la partida con las vidas de MatchState y, si el estado es nuevo, lo anota.
func _refresh_win(victim_id: int) -> void:
	var mask: int = MatchState.get_in_match_mask()
	var lives: PackedInt32Array = PackedInt32Array()
	var suffered: PackedInt32Array = PackedInt32Array()
	var players: PackedInt32Array = PackedInt32Array()
	for player_id: int in Protocol.MAX_PLAYERS:
		var playing: bool = mask & (1 << player_id) != 0
		var stocks: int = MatchState.get_stocks(player_id) if playing else 0
		lives.append(stocks)
		suffered.append(maxi(MatchState.stocks_per_player - stocks, 0) if playing else 0)
		if playing:
			players.append(player_id)
	if players.size() < 2:
		# Una partida de un solo jugador (pruebas) no la gana nadie: no hay cadena.
		return
	var last: WinEntry = get_win_state()
	if last != null and last.lives == lives and last.players == players:
		return
	var result: MatchChain.Result = MatchChain.win_probabilities(
		lives,
		MatchChain.make_weights(suffered),
	)
	if not result.valid:
		return
	var entry: WinEntry = WinEntry.new()
	entry.ko_index = MatchState.ko_count
	entry.victim_id = victim_id
	entry.players = players
	entry.lives = lives
	entry.probabilities = result.probabilities
	entry.next_ko = result.next_ko
	entry.expected_kos = result.expected_kos
	entry.state_count = result.state_count
	entry.absorbing_count = result.absorbing_count
	entry.method = result.method
	win_history.append(entry)


## Al cerrarse la ronda: si la gano alguien sin que la cadena llegara a su estado absorbente (por
## tiempo, o porque el rival se fue), se anota el resultado tal como fue.
func _note_observed_winner() -> void:
	var winner: int = MatchState.winner_id
	var last: WinEntry = get_win_state()
	if last == null or winner < 0 or winner >= Protocol.MAX_PLAYERS or not last.players.has(winner):
		return
	if last.probabilities[winner] >= 1.0 - MatrixMath.PROBABILITY_TOLERANCE:
		return
	var entry: WinEntry = WinEntry.new()
	entry.ko_index = last.ko_index
	entry.observed = true
	entry.players = last.players
	entry.lives = last.lives
	entry.probabilities.resize(Protocol.MAX_PLAYERS)
	entry.probabilities.fill(0.0)
	entry.probabilities[winner] = 1.0
	entry.next_ko = last.next_ko
	entry.state_count = last.state_count
	entry.absorbing_count = last.absorbing_count
	entry.method = METHOD_OBSERVED
	win_history.append(entry)


## Los nombres se guardan mientras los jugadores estan: al acabar la partida alguno puede haberse ido.
func _remember_names() -> void:
	for player_id: int in _participants:
		if PlayerRegistry.is_joined(player_id):
			_names[player_id] = PlayerRegistry.get_player_name(player_id)


func _count_hits(pair_log: EncounterLog) -> int:
	var total: int = 0
	for encounter: EncounterLog.Encounter in pair_log.encounters:
		total += encounter.hits + encounter.blocks
	return total


func _pair_key(first: int, second: int) -> int:
	return first * Protocol.MAX_PLAYERS + second


## El estado de la cadena de la partida en un momento: las vidas y lo que sale de ellas.
class WinEntry:
	## KO decididos hasta ese momento en la ronda.
	var ko_index: int = 0
	## Quien sufrio el KO que llevo a este estado (NO_PLAYER en el reparto inicial).
	var victim_id: int = -1
	## No lo dio la cadena: es el resultado de la ronda (acabo por tiempo o se fue el rival).
	var observed: bool = false
	## Jugadores de la ronda, y vidas y probabilidad de victoria de cada player_id (0 a 3).
	var players: PackedInt32Array = PackedInt32Array()
	var lives: PackedInt32Array = PackedInt32Array()
	var probabilities: PackedFloat64Array = PackedFloat64Array()
	## Probabilidad de que el siguiente KO lo sufra cada uno, y KO que se espera que falten.
	var next_ko: PackedFloat64Array = PackedFloat64Array()
	var expected_kos: float = 0.0
	## Estados de la cadena desde aqui, cuantos absorbentes, y como se resolvio.
	var state_count: int = 0
	var absorbing_count: int = 0
	var method: String = ""


	## La ronda ya esta decidida en este estado: alguien tiene probabilidad 1.
	func is_decided() -> bool:
		for value: float in probabilities:
			if value >= 1.0 - MatrixMath.PROBABILITY_TOLERANCE:
				return true
		return false
