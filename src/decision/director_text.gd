class_name DirectorText
extends RefCounted
## La pagina "Director de armas" del panel de analisis (F2): la ULTIMA decision del director
## (WeaponDirector.Decision) en dos bloques de texto de paso fijo, para explicarla delante de alguien.
##
##   bloque izquierdo   la situacion, los estados con su a priori y su a posteriori, y la matriz de pagos
##                      (alternativas x estados) con la fila que elige cada criterio
##   bloque derecho     lo que elige cada criterio, el pago con informacion perfecta (PEIP, VEIP), la
##                      utilidad y su equivalente cierto, y el arbol de decision con su trayectoria optima
## Funciones puras: solo leen la decision. Texto en espanol y sin tildes.

## Filas de la matriz que se ensenan como mucho (las mejores por Bayes mas las que elige cada criterio).
const MAX_MATRIX_ROWS: int = 9
const ALT_WIDTH: int = 17
const CRITERION_WIDTH: int = 21
const CELL: int = 7
## Letra con la que se marca, en la matriz, lo que elige cada criterio (orden de PayoffMatrix.Criterion).
const CRITERION_LETTERS: PackedStringArray = ["W", "X", "H", "S", "L", "P", "B"]
const CRITERION_LABELS: PackedStringArray = [
	"Wald (pago maximo)",
	"Maximax",
	"Hurwicz",
	"Savage",
	"Laplace",
	"Max. posibilidad",
	"Bayes",
]
## Orden en que se listan los criterios: los de Unidad 2 (sin probabilidades), luego los de Unidad 1.
const LIST_ORDER: Array[int] = [
	PayoffMatrix.Criterion.WALD,
	PayoffMatrix.Criterion.MAXIMAX,
	PayoffMatrix.Criterion.HURWICZ,
	PayoffMatrix.Criterion.SAVAGE,
	PayoffMatrix.Criterion.LAPLACE,
	PayoffMatrix.Criterion.MAXIMUM_LIKELIHOOD,
	PayoffMatrix.Criterion.BAYES,
]


## Los dos bloques de la pagina.
static func build(decision: WeaponDirector.Decision) -> PackedStringArray:
	if decision == null:
		return PackedStringArray([build_waiting()])
	if not decision.valid:
		return PackedStringArray(["EL DIRECTOR NO PUDO DECIDIR\n%s" % decision.error])
	return PackedStringArray(["\n".join(build_left(decision)), "\n".join(build_right(decision))])


## Lo que se ve mientras no hay decision.
static func build_waiting() -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("EL DIRECTOR DE ARMAS AUN NO HA DECIDIDO NADA")
	lines.append("")
	lines.append(
		"Modo elegido en Opciones: %s"
		% WeaponDirector.get_mode_name(Settings.get_weapon_director())
	)
	lines.append("(Opciones > Director de armas; vale en el anfitrion)")
	lines.append("")
	lines.append("- La primera arma de la ronda cae a los 8 s; despues, cada 8 a 12 s.")
	lines.append("- Decide solo el anfitrion: en un cliente esta pagina queda vacia.")
	lines.append("- En modo Azar el arma y el sitio se sortean como siempre: no hay")
	lines.append("  decision que ensenar.")
	lines.append("- Prueba: tools\\run_scene.ps1 -Scenario director -Seed 101 -Visual")
	return "\n".join(lines)


## Situacion, estados y matriz.
static func build_left(decision: WeaponDirector.Decision) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var situation: DirectorSituation = decision.situation
	var seconds: String = ""
	if decision.time_ms > 0 and MatchState.start_time_ms > 0:
		seconds = ", a los %s s" % ReportText.number(
			float(decision.time_ms - MatchState.start_time_ms) / 1000.0,
			1,
		)
	lines.append(
		"ULTIMA DECISION  modo %s%s" % [WeaponDirector.get_mode_name(decision.mode), seconds],
	)
	if situation != null:
		for index: int in situation.count():
			lines.append(_player_line(situation, index))
	lines.append("")
	lines.append(
		("ESTADOS (golpes recientes: %s)" % ("si" if decision.hits_observed else "no")).rpad(33)
		+ "a priori".lpad(9) + "a posteriori".lpad(14)
	)
	for state: int in DirectorModel.STATE_COUNT:
		lines.append(
			("  " + DirectorModel.STATE_NAMES[state]).rpad(33)
			+ ReportText.percent(decision.prior[state]).lpad(9)
			+ ReportText.percent(decision.posterior[state]).lpad(14)
		)
	lines.append("")
	lines.append_array(_matrix_lines(decision))
	return lines


## Criterios, informacion perfecta, utilidad y arbol.
static func build_right(decision: WeaponDirector.Decision) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	lines.append("CRITERIO".rpad(CRITERION_WIDTH) + "ELIGE".rpad(ALT_WIDTH + 2) + "PUNTUACION")
	var mode_criterion: int = WeaponDirector.criterion_of(decision.mode)
	for criterion: int in LIST_ORDER:
		var choice: PayoffMatrix.Choice = decision.choices[criterion]
		var label: String = CRITERION_LABELS[criterion]
		if criterion == PayoffMatrix.Criterion.HURWICZ:
			label += " a=%s" % ReportText.number(decision.alpha, 2)
		var mark: String = "> " if criterion == mode_criterion and decision.mode != 0 else "  "
		var note: String = ""
		if criterion == PayoffMatrix.Criterion.SAVAGE:
			note = " (arrepent.)"
		elif criterion == PayoffMatrix.Criterion.MAXIMUM_LIKELIHOOD:
			note = " (%s)" % DirectorModel.STATE_SHORT[choice.state]
		lines.append(
			(mark + label).rpad(CRITERION_WIDTH)
			+ _short_label(decision, decision.picks[criterion]).rpad(ALT_WIDTH + 2)
			+ ReportText.number(choice.value, 3) + note
		)
	lines.append("")
	lines.append("sin informacion (Bayes):       %s" % ReportText.number(decision.eu_without, 3))
	lines.append(
		"con informacion perfecta PEIP: %s   VEIP = %s"
		% [ReportText.number(decision.peip, 3), ReportText.number(decision.veip, 3)]
	)
	lines.append(
		"UTILIDAD U(x) = R(1 - e^(-x/R)), R = %s" % ReportText.number(decision.tolerance, 2)
	)
	lines.append(
		"  elegida: pago esperado %s, equivalente cierto %s"
		% [
			ReportText.signed(decision.expected_payoff),
			ReportText.signed(decision.certainty_equivalent),
		]
	)
	lines.append(
		"  prima de riesgo %s, utilidad esperada %s"
		% [
			ReportText.number(decision.risk_premium, 3),
			ReportText.signed(decision.expected_utility),
		]
	)
	lines.append("")
	lines.append_array(_tree_lines(decision))
	return lines

# --- Dentro ---


static func _player_line(situation: DirectorSituation, index: int) -> String:
	var line: String = "J%d %s %dv %s dano, gana %s" % [
		situation.player_ids[index] + 1,
		situation.names[index].left(6).rpad(6),
		situation.stocks[index],
		ReportText.percent(situation.percents[index] / 100.0).lpad(5),
		ReportText.percent(situation.get_win_shares()[index]).lpad(5),
	]
	if situation.predicted_actions[index] != ActionStates.NO_ACTION:
		line += ", luego %s %s" % [
			ActionStates.NAMES[situation.predicted_actions[index]],
			ReportText.percent(situation.predicted_chances[index]),
		]
	line += " pelea %s" % ReportText.percent(situation.combat_forecast[index])
	return line


static func _short_label(decision: WeaponDirector.Decision, row: int) -> String:
	return (
		"%s/%s"
		% [decision.alt_names[row].left(9), DirectorZones.SHORT_NAMES[decision.alt_zone[row]]]
	)


## La matriz: las mejores por Bayes y las que elige cada criterio, con la letra del criterio.
static func _matrix_lines(decision: WeaponDirector.Decision) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var scores: PackedFloat64Array = decision.choices[PayoffMatrix.Criterion.BAYES].scores
	var shown: Array[int] = []
	for criterion: int in LIST_ORDER:
		if not shown.has(decision.picks[criterion]):
			shown.append(decision.picks[criterion])
	var ranked: Array[int] = []
	for row: int in scores.size():
		ranked.append(row)
	ranked.sort_custom(
		func(a: int, b: int) -> bool:
			return scores[a] > scores[b] or (scores[a] == scores[b] and a < b),
	)
	for row: int in ranked:
		if shown.size() >= MAX_MATRIX_ROWS:
			break
		if not shown.has(row):
			shown.append(row)
	shown.sort_custom(
		func(a: int, b: int) -> bool:
			return scores[a] > scores[b] or (scores[a] == scores[b] and a < b),
	)
	lines.append(
		"MATRIZ DE PAGOS (utilidad), %d de %d alternativas" % [shown.size(), scores.size()]
	)
	var header: String = "".rpad(ALT_WIDTH + 2)
	for state: int in DirectorModel.STATE_COUNT:
		header += DirectorModel.STATE_SHORT[state].left(CELL - 1).lpad(CELL)
	header += "Bayes".lpad(CELL) + " elige"
	lines.append(header)
	for row: int in shown:
		var mark: String = "> " if row == decision.best else "  "
		var line: String = (mark + _short_label(decision, row)).rpad(ALT_WIDTH + 2)
		for state: int in DirectorModel.STATE_COUNT:
			line += ReportText.number(decision.utilities[row][state], 2).lpad(CELL)
		line += ReportText.number(scores[row], 2).lpad(CELL)
		line += " " + _letters_of(decision, row)
		lines.append(line)
	return lines


static func _letters_of(decision: WeaponDirector.Decision, row: int) -> String:
	var letters: String = ""
	for criterion: int in LIST_ORDER:
		if decision.picks[criterion] == row:
			letters += CRITERION_LETTERS[criterion]
	return letters


## El arbol de decision: valor de cada rama de "cuando" y la trayectoria optima.
static func _tree_lines(decision: WeaponDirector.Decision) -> PackedStringArray:
	var lines: PackedStringArray = PackedStringArray()
	var tree: DirectorTree.Result = decision.tree
	lines.append("ARBOL DE DECISION  [D] cuando > que y donde > (A) estado > (A) quien")
	if tree == null or not tree.evaluation.valid:
		lines.append("  (sin arbol)")
		return lines
	lines.append(
		"  raiz = %s    ya = %s%s"
		% [
			ReportText.number(tree.evaluation.value, 3),
			ReportText.number(tree.value_now, 3),
			"   esperar = %s" % ReportText.number(tree.value_wait, 3) if tree.can_wait else "",
		]
	)
	if tree.can_wait:
		lines.append(
			"  esperar ve la pelea: vale %s %s coste %s"
			% [
				ReportText.number(tree.information_value, 3),
				">" if tree.information_value > DirectorTree.WAIT_COST else "<=",
				ReportText.number(DirectorTree.WAIT_COST, 2),
			]
		)
	else:
		lines.append("  sin margen para esperar (la ventana de 8 a 12 s ya se cierra)")
	lines.append("TRAYECTORIA OPTIMA")
	for step: String in tree.evaluation.path:
		lines.append("  " + step)
	if not WeaponDirector.uses_probabilities(decision.mode):
		lines.append("  (modo sin probabilidades: no espera, suelta ya)")
	if decision.wait:
		lines.append("  => APLAZA el intento 2 s")
	else:
		lines.append(
			"  => suelta %s en x = %s"
			% [decision.get_chosen_label(), ReportText.number(decision.x, 0)]
		)
	lines.append(
		"calculo: %d us, %d candidatas en el arbol" % [decision.usec, decision.candidates.size()]
	)
	return lines
