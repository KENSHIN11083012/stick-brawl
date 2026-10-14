class_name ReportText
extends RefCounted
## Lo que DecisionTracker ha calculado, en texto para el panel de analisis (AnalysisPanel): cuatro
## paginas, cada una con sus bloques de lineas de ancho fijo (se pintan con una fuente de paso
## fijo). Funciones puras: solo leen del tracker. Texto en espanol y sin tildes, como el resto de
## la interfaz.
##
##   pagina 0   cadenas de Markov: las acciones de cada jugador (un bloque por jugador)
##   pagina 1   cadena de Markov: la partida (estado y probabilidad de victoria; historial por KO)
##   pagina 2   teoria de juegos: matriz de pagos, dominadas, silla, mezclas; lo que jugaron
##   pagina 3   decision con incertidumbre: los criterios para cada finalista (un bloque cada uno)
##   pagina 4   director de armas: la ultima decision del host (DirectorText)

const PAGE_COUNT: int = 5
const PAGE_TITLES: PackedStringArray = [
	"CADENAS DE MARKOV: LAS ACCIONES DE CADA JUGADOR",
	"CADENA DE MARKOV: LA PARTIDA",
	"TEORIA DE JUEGOS: ATACAR / CUBRIRSE / ESPERAR",
	"DECISION CON INCERTIDUMBRE Y UTILIDAD",
	"DIRECTOR DE ARMAS: LA DECISION EN VIVO",
]
const PAGE_NOTES: PackedStringArray = [
	"Estado = lo que hace el jugador. Se anota cada cambio de accion y se estima P mientras juega.",
	"Estado = vidas de cada jugador. Un paso = un KO. Absorbente = queda uno solo con vidas.",
	"Juego de suma cero entre los dos finalistas. Pago = dano neto medio por cruce (puntos de %).",
	"Alternativas = lo que juega uno. Estados = lo que hace el rival. Pagos = la matriz del juego.",
	"Alternativas = arma x zona. Estados = como estara la partida. Pago = cuanto la mejora.",
]
const NO_DATA: String = "Aun no hay datos: juega una partida (F2 pasa de pagina)."
## Pasos de la prediccion "a n pasos" de la pagina de acciones.
const LOOK_AHEAD: int = 3
## Verbos para las columnas de la matriz del juego ("Luis ataca").
const RIVAL_VERBS: PackedStringArray = ["ataca", "se cubre", "espera"]
const CELL_WIDTH: int = 14
## Ancho maximo de una linea: dos bloques caben uno al lado del otro en el panel.
const MAX_LINE_CHARS: int = 70
## Letras del nombre de un jugador que caben en las tablas.
const NAME_CHARS: int = 10


## Los bloques de texto de una pagina. Sin partida, un solo bloque que lo dice.
static func build_page(tracker: DecisionTracker, page: int) -> PackedStringArray:
	if tracker == null or not tracker.has_match():
		return PackedStringArray([NO_DATA])
	match page:
		0:
			return _actions_page(tracker)
		1:
			return _match_page(tracker)
		2:
			return _game_page(tracker)
		3:
			return _advice_page(tracker)
		4:
			return DirectorText.build(tracker.director_decision)
	return PackedStringArray([NO_DATA])

# --- Pagina 0: acciones ---


static func _actions_page(tracker: DecisionTracker) -> PackedStringArray:
	var blocks: PackedStringArray = PackedStringArray()
	for player_id: int in tracker.get_participants():
		blocks.append("\n".join(build_actions_block(tracker, player_id)))
	return blocks


## El bloque de un jugador: prediccion, acierto, n pasos, a la larga y su matriz de transicion.
static func build_actions_block(tracker: DecisionTracker, player_id: int) -> PackedStringArray:
	var predictor: ActionPredictor = tracker.get_predictor(player_id)
	var lines: PackedStringArray = PackedStringArray()
	lines.append("%s (J%d)" % [tracker.get_player_label(player_id).to_upper(), player_id + 1])
	var matrix: Array[PackedFloat64Array] = predictor.get_matrix()
	if predictor.current == ActionStates.NO_ACTION:
		lines.append("ahora: (fuera del nivel)")
	elif predictor.prediction == ActionStates.NO_ACTION:
		lines.append(
			"ahora: %s -> siguiente: (sin datos aun)" % ActionStates.NAMES[predictor.current]
		)
	else:
		lines.append(
			"ahora: %s -> siguiente: %s (%s)"
			% [
				ActionStates.NAMES[predictor.current],
				ActionStates.NAMES[predictor.prediction],
				percent(matrix[predictor.current][predictor.prediction]),
			],
		)
	if predictor.predictions_made > 0:
		lines.append(
			"acierto: %d de %d (%s)   al azar seria 20 %%"
			% [
				predictor.predictions_right,
				predictor.predictions_made,
				percent(predictor.get_accuracy()),
			],
		)
	else:
		lines.append("acierto: aun sin predicciones puntuadas")
	var ahead: PackedFloat64Array = predictor.get_distribution_after(LOOK_AHEAD)
	if not ahead.is_empty():
		lines.append("en %d cambios: %s" % [LOOK_AHEAD, _action_shares(ahead)])
	var stationary: PackedFloat64Array = predictor.get_stationary()
	if not stationary.is_empty():
		lines.append("a la larga:   %s" % _action_shares(stationary))
	lines.append("P (de fila a columna, en %):         cambios vistos")
	var header: String = "     "
	for name: String in ActionStates.SHORT_NAMES:
		header += name.lpad(5)
	lines.append(header)
	var totals: PackedFloat64Array = predictor.get_row_totals()
	for row: int in ActionStates.COUNT:
		var line: String = ActionStates.SHORT_NAMES[row].rpad(5)
		for col: int in ActionStates.COUNT:
			line += ("%d" % roundi(matrix[row][col] * 100.0)).lpad(5)
		line += "   | %d" % roundi(totals[row])
		lines.append(line)
	return lines


static func _action_shares(distribution: PackedFloat64Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for action: int in mini(distribution.size(), ActionStates.COUNT):
		parts.append(
			"%s %d" % [ActionStates.SHORT_NAMES[action], roundi(distribution[action] * 100.0)]
		)
	return "  ".join(parts)

# --- Pagina 1: la partida ---


static func _match_page(tracker: DecisionTracker) -> PackedStringArray:
	var state: DecisionTracker.WinEntry = tracker.get_win_state()
	if state == null:
		return PackedStringArray(
			["Con un solo jugador no hay cadena: la partida no la gana nadie."]
		)
	return PackedStringArray(
		["\n".join(build_match_block(tracker, state)), "\n".join(build_history_block(tracker))]
	)


static func build_match_block(
	tracker: DecisionTracker,
	state: DecisionTracker.WinEntry,
) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append(
		"ESTADO ACTUAL".rpad(20) + "vidas".lpad(7) + "sig. KO".lpad(11) + "P(victoria)".lpad(14)
	)
	for player_id: int in state.players:
		var next: String = "-" if state.next_ko.is_empty() else percent(state.next_ko[player_id])
		lines.append(
			("  %s" % tracker.get_player_label(player_id)).rpad(20)
			+ str(state.lives[player_id]).lpad(7) + next.lpad(11)
			+ percent(state.probabilities[player_id], 1).lpad(14),
		)
	lines.append("")
	lines.append("KO decididos: %d" % state.ko_index)
	lines.append(
		"estados desde aqui: %d  (%d absorbentes, %d transitorios)"
		% [state.state_count, state.absorbing_count, state.state_count - state.absorbing_count],
	)
	lines.append("sig. KO = probabilidad de sufrir el siguiente KO (la transicion):")
	lines.append(
		"  peso de cada uno = %s + KO que lleva sufridos" % number(MatchChain.PRIOR_KOS, 0)
	)
	lines.append("P(victoria) = probabilidad de absorcion en \"solo queda el\":")
	lines.append("  metodo: %s" % state.method)
	if state.is_decided():
		lines.append("la ronda esta decidida")
	else:
		lines.append("KO que se espera que falten: %s" % number(state.expected_kos, 2))
	return lines


static func build_history_block(tracker: DecisionTracker) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("HISTORIAL (se recalcula en cada KO)")
	var header: String = "KO  cae".rpad(16) + "vidas".rpad(10)
	var state: DecisionTracker.WinEntry = tracker.get_win_state()
	for player_id: int in state.players:
		header += ("P(%s)" % tracker.get_player_label(player_id).left(6)).lpad(11)
	lines.append(header)
	for entry: DecisionTracker.WinEntry in tracker.win_history:
		var who: String = "(reparto)"
		if entry.observed:
			who = "(fin ronda)"
		elif entry.victim_id != DecisionTracker.NO_PLAYER:
			who = tracker.get_player_label(entry.victim_id)
		var lives: PackedStringArray = PackedStringArray()
		for player_id: int in entry.players:
			lives.append(str(entry.lives[player_id]))
		var line: String = ("%2d  %s" % [entry.ko_index, who.left(11)]).rpad(16) + "-" \
				.join(lives) \
				.rpad(10)
		for player_id: int in state.players:
			var value: float = entry.probabilities[player_id] if entry.players.has(player_id) else 0.0
			line += percent(value, 1).lpad(11)
		lines.append(line)
	return lines

# --- Pagina 2: el juego ---


static func _game_page(tracker: DecisionTracker) -> PackedStringArray:
	var report: GameReport.Report = tracker.get_report()
	if report == null or not report.valid:
		return PackedStringArray(["Hacen falta dos jugadores para plantear el juego."])
	var pair: Vector2i = tracker.get_finalists()
	var first: String = tracker.get_player_label(pair.x).left(NAME_CHARS)
	var second: String = tracker.get_player_label(pair.y).left(NAME_CHARS)
	return PackedStringArray(
		[
			"\n".join(build_game_block(report, first, second)),
			"\n".join(build_real_play_block(report, first, second)),
		]
	)


## La matriz de pagos y su solucion.
static func build_game_block(
	report: GameReport.Report,
	first: String,
	second: String,
) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("MATRIZ DE PAGOS: filas %s (gana), columnas %s (pierde)" % [first, second])
	var header: String = "".rpad(CELL_WIDTH)
	for strategy: int in GameReport.STRATEGIES:
		header += ("%s %s" % [second.left(6), RIVAL_VERBS[strategy]]).lpad(CELL_WIDTH + 2)
	lines.append(header)
	for row: int in GameReport.STRATEGIES:
		var line: String = (
			"%s: %s" % [first.left(4), ActionStates.STRATEGY_NAMES[row]]
		).rpad(CELL_WIDTH)
		for col: int in GameReport.STRATEGIES:
			var seen: int = roundi(report.cell_counts[row][col])
			var mark: String = "(%d)" % seen if seen > 0 else "*"
			line += ("%s %s" % [signed(report.matrix[row][col]), mark]).lpad(CELL_WIDTH + 2)
		lines.append(line)
	lines.append("(n) cruces vistos;  * sin datos: valor nominal del juego")
	lines.append(
		"cruces: %d    casillas con datos: %d de 9" % [report.crossings, report.observed_cells]
	)
	lines.append("")
	lines.append("DOMINADAS: %s" % _dominated_text(report.reduction, first, second))
	if report.reduction_weak.steps.size() > report.reduction.steps.size():
		lines.append("  (debil): %s" % _dominated_text(report.reduction_weak, first, second))
	if report.saddle.exists:
		var point: Vector2i = report.saddle.points[0]
		lines.append(
			"PUNTO DE SILLA: (%s, %s), valor %s"
			% [
				ActionStates.STRATEGY_NAMES[point.x],
				ActionStates.STRATEGY_NAMES[point.y],
				signed(report.saddle.value),
			],
		)
	else:
		lines.append(
			"PUNTO DE SILLA: no hay (maximin %s < minimax %s)"
			% [signed(report.saddle.maximin), signed(report.saddle.minimax)],
		)
	lines.append("MEZCLA OPTIMA")
	lines.append("  %s %s" % [first.left(8).rpad(9), _mix_text(report.solution.row_strategy)])
	lines.append("  %s %s" % [second.left(8).rpad(9), _mix_text(report.solution.col_strategy)])
	lines.append("VALOR DEL JUEGO: %s para %s" % [signed(report.solution.value), first])
	lines.append("  metodo: %s" % report.solution.method)
	return lines


## Lo que jugaron de verdad, frente a lo optimo.
static func build_real_play_block(
	report: GameReport.Report,
	first: String,
	second: String,
) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("LO QUE JUGARON DE VERDAD")
	if not report.has_data:
		lines.append("  aun no hay cruces: la matriz es toda nominal")
		return lines
	lines.append("  %s %s" % [first.left(8).rpad(9), _mix_text(report.mix_first)])
	lines.append("  %s %s" % [second.left(8).rpad(9), _mix_text(report.mix_second)])
	lines.append("")
	lines.append("pago esperado con esas mezclas (x A y): %s" % signed(report.value_real))
	lines.append("dano neto medio real por cruce:         %s" % signed(report.average_real))
	lines.append("")
	var value: float = report.solution.value
	lines.append(
		"%s se aseguraba %s (lo optimo: %s): cedia %s"
		% [
			first,
			signed(report.guarantee_first),
			signed(value),
			number(maxf(value - report.guarantee_first, 0.0), 2),
		],
	)
	lines.append(
		"%s dejaba ganar hasta %s (lo optimo: %s): cedia %s"
		% [
			second,
			signed(report.guarantee_second),
			signed(value),
			number(maxf(report.guarantee_second - value, 0.0), 2),
		],
	)
	lines.append("")
	lines.append("MEJOR RESPUESTA A LA MEZCLA REAL DEL OTRO")
	lines.append("  %s: %s" % [first, ActionStates.STRATEGY_NAMES[report.best_reply_first]])
	lines.append("  %s: %s" % [second, ActionStates.STRATEGY_NAMES[report.best_reply_second]])
	return lines


static func _dominated_text(
	reduction: ZeroSumGame.Reduction,
	first: String,
	second: String,
) -> String:
	if reduction.steps.is_empty():
		return "ninguna"
	var parts: PackedStringArray = PackedStringArray()
	for row: int in reduction.removed_rows:
		parts.append("%s %s" % [ActionStates.STRATEGY_NAMES[row], first.left(8)])
	for col: int in reduction.removed_cols:
		parts.append("%s %s" % [ActionStates.STRATEGY_NAMES[col], second.left(8)])
	return ", ".join(parts)


static func _mix_text(mix: PackedFloat64Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for strategy: int in mini(mix.size(), ActionStates.STRATEGY_COUNT):
		parts.append(
			"%s %s" % [ActionStates.STRATEGY_NAMES[strategy], percent(mix[strategy]).lpad(5)]
		)
	return "   ".join(parts)

# --- Pagina 3: la decision de cada uno ---


static func _advice_page(tracker: DecisionTracker) -> PackedStringArray:
	var report: GameReport.Report = tracker.get_report()
	if report == null or not report.valid:
		return PackedStringArray(["Hacen falta dos jugadores para plantear la decision."])
	var pair: Vector2i = tracker.get_finalists()
	var first: String = tracker.get_player_label(pair.x).left(NAME_CHARS)
	var second: String = tracker.get_player_label(pair.y).left(NAME_CHARS)
	return PackedStringArray(
		[
			"\n".join(build_advice_block(report.advice_first, first, second)),
			"\n".join(build_advice_block(report.advice_second, second, first)),
		]
	)


## La decision de `who` frente a `rival` con todos los criterios.
static func build_advice_block(
	advice: DecisionAdvice.Advice,
	who: String,
	rival: String,
) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var names: PackedStringArray = ActionStates.STRATEGY_NAMES
	lines.append("%s DECIDE sin saber que hara %s" % [who.to_upper(), rival])
	lines.append("a priori = la mezcla real de %s:" % rival)
	lines.append("  %s" % _mix_text(advice.prior))
	lines.append("criterio".rpad(22) + "elige".rpad(11) + "valor")
	for criterion: int in advice.choices.size():
		var choice: PayoffMatrix.Choice = advice.choices[criterion]
		var name: String = PayoffMatrix.CRITERION_NAMES[criterion].get_slice(" (", 0)
		if criterion == PayoffMatrix.Criterion.HURWICZ:
			name += " (alfa %s)" % number(DecisionAdvice.HURWICZ_ALPHA, 1)
		var note: String = ""
		if criterion == PayoffMatrix.Criterion.SAVAGE:
			note = "  (arrepentimiento)"
		elif criterion == PayoffMatrix.Criterion.MAXIMUM_LIKELIHOOD:
			note = "  (rival: %s)" % names[choice.state]
		var value: String = (
			number(choice.value, 2)
			if note.begins_with("  (arr")
			else signed(choice.value)
		)
		lines.append(name.rpad(22) + names[choice.best].rpad(11) + value + note)
	lines.append("")
	lines.append(
		"con informacion perfecta: %s   VEIP = %s"
		% [signed(advice.perfect.with_information), number(advice.perfect.value, 2)],
	)
	lines.append(
		"mirando su jugada anterior: %s   vale %s"
		% [signed(advice.experiment.with_information), number(advice.experiment.value, 2)],
	)
	for finding: int in advice.experiment.choices.size():
		var belief: PackedFloat64Array = advice.posterior.posterior[finding]
		lines.append(
			"  venia de %s (%s): %s [post. %s]"
			% [
				names[finding].rpad(8),
				percent(advice.posterior.marginal[finding]).lpad(4),
				names[advice.experiment.choices[finding]].rpad(8),
				_beliefs_text(belief),
			],
		)
	lines.append("arbol de decision: valor %s" % signed(advice.tree_value))
	if not advice.tree_path.is_empty():
		lines.append("  %s" % advice.tree_path[0])
	lines.append(
		"utilidad con aversion (R = %s): %s, equivalente cierto %s"
		% [
			number(DecisionAdvice.RISK_TOLERANCE, 0),
			names[advice.averse.best],
			signed(advice.averse.value),
		],
	)
	lines.append(
		"utilidad con propension (R = -%s): %s, equivalente cierto %s"
		% [
			number(DecisionAdvice.RISK_TOLERANCE, 0),
			names[advice.seeking.best],
			signed(advice.seeking.value),
		],
	)
	if advice.indifference.size() > 1:
		var middle: Vector2 = advice.indifference[advice.indifference.size() >> 1]
		lines.append(
			"indiferencia: %s seguro = loteria [%s, %s] con p = %s"
			% [signed(middle.x), signed(advice.worst), signed(advice.best), number(middle.y, 2)],
		)
	return lines


static func _beliefs_text(belief: PackedFloat64Array) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for value: float in belief:
		parts.append(str(roundi(value * 100.0)))
	return "%s %%" % " / ".join(parts)

# --- Numeros ---


## "64 %" (o "64.2 %" con `decimals`).
static func percent(share: float, decimals: int = 0) -> String:
	return "%s %%" % number(share * 100.0, decimals)


## Numero con signo y dos decimales: "+1.30", "-5.00", "0.00".
static func signed(value: float) -> String:
	var text: String = number(absf(value), 2)
	if text == "0.00":
		return text
	return ("+" if value > 0.0 else "-") + text


## Numero con `decimals` decimales exactos.
static func number(value: float, decimals: int) -> String:
	return ("%." + str(maxi(decimals, 0)) + "f") % value
