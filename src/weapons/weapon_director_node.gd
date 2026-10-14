class_name WeaponDirectorNode
extends Node
## El director de armas dentro del juego (nodo `Main/WeaponAuthority/WeaponDirectorNode`). Solo
## actua en el host: cuando WeaponAuthority llega a un intento de soltar un arma, aqui se mira la
## partida (DirectorSituation), se decide con WeaponDirector y se devuelve un Plan: soltar este arma
## en este sitio, esperar un poco o saltarse el intento. Quien crea el arma y la anuncia sigue siendo
## WeaponAuthority (el evento de aparicion ya lleva tipo y posicion: no viaja nada nuevo).
##
## El modo lo elige el anfitrion (Settings.WEAPON_DIRECTOR, en Opciones; por defecto Bayes):
##   --director=<modo>   fuerza el modo con su nombre o su numero (pruebas): azar, bayes, wald...
##   --scenario          sin --director, el modo es Azar: los escenarios de armas de antes cuentan con
##                       el sorteo de siempre y no cambian
##   --director-alpha=a  alfa de Hurwicz (0 a 1)        --director-risk=r  tolerancia al riesgo R
## En modo Azar este nodo no hace nada: WeaponAuthority sortea como siempre (WeaponSpawner).
##
## Cuando: los intentos siguen en la ventana de 8 a 12 s del intento anterior. Tras cada intento la
## siguiente ventana se abre a los 8 s (MIN_INTERVAL_MS) y se cierra a los 12 s; el arbol de
## DirectorTree decide, al abrirse, si suelta ya o espera WAIT_STEP_MS mas, mientras quepa dentro de
## la ventana. La primera arma de la ronda sale siempre a los 8 s.
##
## Lo que ve de la partida: posiciones, % y vidas de los jugadores en el nivel, la probabilidad de
## victoria de la cadena de Markov de la partida y la prediccion de acciones de la de cada jugador
## (DecisionTracker), si hubo golpes en los ultimos 4 s (por MatchState.percent_changed) y las armas
## sueltas. La ultima decision se deja en DecisionTracker.director_decision para el panel de F2.

enum Action {
	## Suelta `weapon_id` en `center`.
	DROP,
	## Aplaza el intento WAIT_STEP_MS (ya reprogramado).
	WAIT,
	## No suelta nada en este intento (maximo de armas, sin nivel o sin sitio).
	SKIP,
}

const ARG_MODE: String = "director"
const ARG_ALPHA: String = "director-alpha"
const ARG_RISK: String = "director-risk"
const NO_TIME: int = -1
const FAR_PAST_MS: int = -1000000

## Fuerza el modo (escenarios); -1 = el que diga la linea de comandos o Settings.
var mode_override: int = -1
var alpha_override: float = -1.0
var tolerance_override: float = -1.0
## Las armas entre las que elige (escenarios); vacia = todas las de ContentDB.
var weapon_pool: Array[WeaponData] = []
## La ultima decision tomada y cuantas se han tomado / aplazado / saltado en esta sesion.
var last_decision: WeaponDirector.Decision = null
var decisions_made: int = 0
var decisions_waited: int = 0
var decisions_skipped: int = 0
var decision_usec_total: int = 0
var decision_usec_max: int = 0

var _authority: WeaponAuthority = null
var _players: SpawnManager = null
var _last_kind: int = WeaponData.NO_ID
## Hora (de aparicion) hasta la que puede aplazarse el intento en curso, o NO_TIME en el primero.
var _deadline_ms: int = NO_TIME
var _last_hit_ms: int = FAR_PAST_MS
var _last_percents: PackedFloat64Array = PackedFloat64Array()


class Plan:
	extends RefCounted

	var action: Action = Action.SKIP
	var weapon_id: int = WeaponData.NO_ID
	var center: Vector2 = Vector2.INF
	var decision: WeaponDirector.Decision = null


static func create(authority: WeaponAuthority, players: SpawnManager) -> WeaponDirectorNode:
	var node: WeaponDirectorNode = WeaponDirectorNode.new()
	node.name = "WeaponDirectorNode"
	node._authority = authority
	node._players = players
	return node


func _ready() -> void:
	_last_percents.resize(Protocol.MAX_PLAYERS)
	_last_percents.fill(0.0)
	MatchState.percent_changed.connect(_on_percent_changed)
	MatchState.phase_changed.connect(_on_phase_changed)

# --- Lo que elige el anfitrion ---


## El modo en vigor (WeaponDirector.Mode).
func get_mode() -> int:
	if mode_override >= 0:
		return mode_override
	if CmdArgs.has_flag(ARG_MODE):
		var asked: int = WeaponDirector.parse_mode(CmdArgs.get_string(ARG_MODE))
		if asked >= 0:
			return asked
	if CmdArgs.has_flag("scenario"):
		return WeaponDirector.Mode.RANDOM
	return clampi(Settings.get_weapon_director(), 0, WeaponDirector.MODE_COUNT - 1)


func is_random() -> bool:
	return get_mode() == WeaponDirector.Mode.RANDOM


func get_params() -> WeaponDirector.Params:
	var params: WeaponDirector.Params = WeaponDirector.Params.new()
	params.mode = get_mode()
	params.alpha = alpha_override
	if params.alpha < 0.0:
		params.alpha = _arg_float(ARG_ALPHA, WeaponDirector.DEFAULT_ALPHA)
	params.alpha = clampf(params.alpha, 0.0, 1.0)
	params.tolerance = tolerance_override
	if params.tolerance < 0.0:
		params.tolerance = _arg_float(ARG_RISK, WeaponDirector.DEFAULT_TOLERANCE)
	return params

# --- El intento ---


## (Host) Atiende el intento que toca a la hora `due_ms` (la de aparicion): decide y devuelve el plan.
## `loose_full` = ya hay el maximo de armas sueltas. Deja programado el siguiente intento en el
## WeaponSpawner de WeaponAuthority.
func host_attempt(due_ms: int, level: Level, loose_full: bool) -> Plan:
	var plan: Plan = Plan.new()
	var spawner: WeaponSpawner = _authority.get_spawner()
	if level == null or loose_full:
		_finish_attempt(due_ms, spawner)
		decisions_skipped += 1
		return plan
	var slack: int = 0 if _deadline_ms == NO_TIME else maxi(_deadline_ms - due_ms, 0)
	var situation: DirectorSituation = build_situation(level, slack)
	var decision: WeaponDirector.Decision = WeaponDirector.decide(
		situation,
		ContentDB.get_weapons() if weapon_pool.is_empty() else weapon_pool,
		get_params(),
		spawner.roll,
	)
	decision.time_ms = due_ms
	plan.decision = decision
	last_decision = decision
	decisions_made += 1
	decision_usec_total += decision.usec
	decision_usec_max = maxi(decision_usec_max, decision.usec)
	var tracker: DecisionTracker = _get_tracker()
	if tracker != null:
		tracker.director_decision = decision
	if not decision.valid:
		_finish_attempt(due_ms, spawner)
		decisions_skipped += 1
		return plan
	if decision.wait:
		spawner.set_next_ms(due_ms + situation.wait_ms)
		decisions_waited += 1
		plan.action = Action.WAIT
		return plan
	var weapon: WeaponData = ContentDB.get_weapon(decision.weapon_id)
	var spans: Array[Vector2] = WeaponSpawner.get_free_spans(
		situation.pieces,
		WeaponSpawner.get_drop_margin(weapon),
		situation.blocked,
	)
	var x: float = DirectorZones.jitter(spans, decision.x, spawner.roll()) if not spans.is_empty() else decision.x
	plan.action = Action.DROP
	plan.weapon_id = decision.weapon_id
	plan.center = Vector2(x, WeaponSpawner.get_drop_y(situation.pieces, situation.blast_rect))
	_last_kind = decision.weapon_id
	_finish_attempt(due_ms, spawner)
	return plan


## Lo que el host ve ahora de la partida. `slack_ms` = cuanto se puede aplazar el intento.
func build_situation(level: Level, slack_ms: int) -> DirectorSituation:
	var situation: DirectorSituation = DirectorSituation.new()
	situation.pieces = level.get_pieces()
	situation.blast_rect = level.blast_rect
	situation.blocked = WeaponSpawner.get_blocked_rects(level)
	situation.slack_ms = slack_ms
	situation.last_kind = _last_kind
	var now_ms: int = NetManager.now_ms()
	situation.recent_hits = now_ms - _last_hit_ms <= DirectorSituation.RECENT_HITS_MS
	var tracker: DecisionTracker = _get_tracker()
	for player_id: int in _players.get_spawned_ids():
		if MatchState.get_in_match_mask() != 0 and MatchState.get_stocks(player_id) <= 0:
			continue
		var win: float = tracker.get_win_probability(player_id) if tracker != null else -1.0
		situation.add_player(
			player_id,
			_players.get_player_center(player_id),
			MatchState.get_percent(player_id),
			MatchState.get_stocks(player_id),
			win,
			DirectorSituation.DEFAULT_COMBAT,
			tracker.get_player_label(player_id) if tracker != null else "",
		)
		if tracker != null:
			_note_prediction(situation, tracker, situation.count() - 1, player_id)
	for weapon_id: int in _authority.get_weapon_ids():
		var state: int = _authority.get_weapon_state(weapon_id)
		var data: WeaponData = _authority.get_weapon_data(weapon_id)
		if data != null and state != WeaponAuthority.WeaponState.HELD:
			situation.loose_kinds.append(data.id)
	return situation

# --- Dentro ---


## Con la prediccion de Markov de las acciones de ese jugador: probabilidad de que dentro de unos
## cambios este peleando y su siguiente accion mas probable.
func _note_prediction(
	situation: DirectorSituation,
	tracker: DecisionTracker,
	index: int,
	player_id: int,
) -> void:
	var predictor: ActionPredictor = tracker.get_predictor(player_id)
	if predictor == null or predictor.current == ActionStates.NO_ACTION:
		return
	var ahead: PackedFloat64Array = predictor.get_distribution_after(
		DirectorSituation.COMBAT_LOOKAHEAD,
	)
	if ahead.size() == ActionStates.COUNT:
		situation.combat_forecast[index] = (
			ahead[ActionStates.Action.ATTACK] + ahead[ActionStates.Action.SHIELD]
			+ ahead[ActionStates.Action.STUNNED]
		)
	if predictor.prediction != ActionStates.NO_ACTION:
		situation.predicted_actions[index] = predictor.prediction
		situation.predicted_chances[index] = predictor.get_matrix()[predictor.current][
			predictor.prediction
		]


## Tras atender un intento: la ventana siguiente se abre a los 8 s y se cierra a los 12.
func _finish_attempt(due_ms: int, spawner: WeaponSpawner) -> void:
	_deadline_ms = due_ms + WeaponSpawner.MAX_INTERVAL_MS
	spawner.set_next_ms(due_ms + WeaponSpawner.MIN_INTERVAL_MS)


func _get_tracker() -> DecisionTracker:
	return get_node_or_null("../../DecisionTracker") as DecisionTracker


func _arg_float(key: String, fallback: float) -> float:
	var text: String = CmdArgs.get_string(key)
	return text.to_float() if text.is_valid_float() else fallback


func _on_percent_changed(player_id: int, percent: float) -> void:
	if player_id < 0 or player_id >= _last_percents.size():
		return
	if percent > _last_percents[player_id]:
		_last_hit_ms = NetManager.now_ms()
	_last_percents[player_id] = percent


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_deadline_ms = NO_TIME
		_last_kind = WeaponData.NO_ID
		_last_hit_ms = FAR_PAST_MS
		_last_percents.fill(0.0)
