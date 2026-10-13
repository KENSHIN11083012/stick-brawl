class_name DecisionAdvice
extends RefCounted
## La decision de UN jugador frente a un rival, vista como problema de teoria de la decision
## (unidades 1 y 2 del programa). Funciones puras; quien la monta con los datos de la partida es
## GameReport.
##
##   alternativas  las estrategias del jugador (atacar, cubrirse, esperar)
##   estados       lo que hace el rival en el cruce (atacar, cubrirse, esperar): el jugador no lo
##                 controla ni lo sabe de antemano
##   pagos         dano neto medio del jugador en cada combinacion (la matriz del juego, vista
##                 desde su lado)
##   a priori      la mezcla real del rival en la partida: P(rival ataque), P(se cubra), P(espere)
##
## Con eso se aplica, sobre los mismos datos:
##   - sin probabilidades (incertidumbre): Wald, Maximax, Hurwicz (alfa HURWICZ_ALPHA), Savage y
##     Laplace -> `choices[criterio]`;
##   - con el a priori: pago maximin, maxima posibilidad y regla de Bayes -> `choices`; valor
##     esperado de la informacion perfecta (saber que va a hacer el rival) -> `perfect`;
##   - con un experimento: mirar que hizo el rival en el cruce ANTERIOR. Las verosimilitudes
##     P(venia de f | ahora juega s) se estiman de la propia partida (cuentas de pares de cruces
##     seguidos, con suavizado de Laplace); BayesPosterior da el arbol de probabilidad y las a
##     posteriori P(ahora juega s | venia de f) -> `posterior`; el pago esperado decidiendo con cada
##     a posteriori y lo que vale esa informacion -> `experiment`;
##   - el mismo problema como arbol de decision (decidir si se mira o no; azar: que se ve;
##     decision: que jugar; azar: que hace el rival), evaluado hacia atras -> `tree_value` y
##     `tree_path`;
##   - con funcion de utilidad: la alternativa de mayor utilidad esperada para un jugador con
##     aversion al riesgo (R = RISK_TOLERANCE) y con propension (R negativo), con el equivalente
##     cierto de cada alternativa -> `averse` y `seeking`; y la curva de indiferencia entre el peor
##     y el mejor pago de la matriz -> `indifference`.
##
## Errores controlados: `valid` = false y `error` con el motivo.

const HURWICZ_ALPHA: float = 0.5
## Tolerancia al riesgo del jugador "con miedo", en puntos de % de dano (un jab son 5).
const RISK_TOLERANCE: float = 10.0
## Observaciones ficticias por casilla al estimar las verosimilitudes (Laplace).
const LIKELIHOOD_SMOOTHING: float = 1.0
const CURVE_STEPS: int = 8
const LABEL_ROOT: String = "informacion"
const LABEL_BLIND: String = "sin mirar"
const LABEL_LOOK: String = "mirar su jugada anterior"


## `payoffs[alternativa][estado]`, `prior[estado]` y `follows[antes][despues]` = veces que el rival
## jugo `despues` tras haber jugado `antes` en el cruce anterior. `names`: nombre de cada
## estrategia (vale para alternativas y estados).
static func analyze(
	payoffs: Array[PackedFloat64Array],
	prior: PackedFloat64Array,
	follows: Array[PackedFloat64Array],
	names: PackedStringArray,
) -> Advice:
	var advice: Advice = Advice.new()
	advice.error = MatrixMath.shape_error(payoffs)
	if advice.error.is_empty():
		advice.error = MatrixMath.distribution_error(prior, payoffs[0].size())
	if advice.error.is_empty() and payoffs.size() != payoffs[0].size():
		advice.error = "alternativas y estados deben ser las mismas estrategias"
	if advice.error.is_empty() and names.size() != payoffs.size():
		advice.error = "hay %d nombres y %d estrategias" % [names.size(), payoffs.size()]
	if advice.error.is_empty():
		advice.error = MatrixMath.shape_error(follows)
	if (
		advice.error.is_empty()
		and (follows.size() != payoffs.size() or follows[0].size() != payoffs.size())
	):
		advice.error = "la tabla de jugadas seguidas no casa con las estrategias"
	if not advice.error.is_empty():
		return advice
	advice.payoffs = MatrixMath.copy(payoffs)
	advice.prior = prior.duplicate()
	for criterion: int in PayoffMatrix.Criterion.size():
		advice.choices.append(
			PayoffMatrix.decide(criterion as PayoffMatrix.Criterion, payoffs, prior, HURWICZ_ALPHA),
		)
	advice.regrets = PayoffMatrix.regret_matrix(payoffs)
	advice.perfect = PayoffMatrix.perfect_information(payoffs, prior)
	advice.likelihood = estimate_likelihood(follows)
	advice.posterior = BayesPosterior.compute(prior, advice.likelihood)
	advice.experiment = PayoffMatrix.with_experiment(payoffs, prior, advice.likelihood)
	var root: DecisionTree.TreeNode = build_tree(payoffs, prior, advice.posterior, names)
	var evaluation: DecisionTree.Evaluation = DecisionTree.evaluate(root)
	advice.tree = root
	advice.tree_value = evaluation.value
	advice.tree_path = evaluation.path
	advice.averse = UtilityFunction.choose(payoffs, prior, RISK_TOLERANCE)
	advice.seeking = UtilityFunction.choose(payoffs, prior, -RISK_TOLERANCE)
	var worst: float = INF
	var best: float = -INF
	for row: PackedFloat64Array in payoffs:
		for value: float in row:
			worst = minf(worst, value)
			best = maxf(best, value)
	advice.worst = worst
	advice.best = best
	advice.indifference = UtilityFunction.indifference_curve(
		worst,
		best,
		CURVE_STEPS,
		RISK_TOLERANCE,
	)
	advice.valid = (
		advice.perfect.valid and advice.posterior.valid and advice.experiment.valid
		and evaluation.valid and advice.averse.valid and advice.seeking.valid
	)
	if not advice.valid:
		advice.error = "no se pudo completar el analisis"
	return advice


## Verosimilitudes P(venia de f | ahora juega s) a partir de `follows[f][s]`, con suavizado de
## Laplace: likelihood[s][f] = (follows[f][s] + 1) / (total de la columna s + n). Cada fila suma 1.
static func estimate_likelihood(follows: Array[PackedFloat64Array]) -> Array[PackedFloat64Array]:
	var size: int = follows.size()
	var likelihood: Array[PackedFloat64Array] = MatrixMath.make(size, size)
	for state: int in size:
		var total: float = 0.0
		for finding: int in size:
			total += follows[finding][state]
		for finding: int in size:
			likelihood[state][finding] = (
				(follows[finding][state] + LIKELIHOOD_SMOOTHING)
				/ (total + size * LIKELIHOOD_SMOOTHING)
			)
	return likelihood


## El arbol de decision del problema (ver la cabecera). Con `posterior` no valido solo lleva la
## rama de decidir sin mirar.
static func build_tree(
	payoffs: Array[PackedFloat64Array],
	prior: PackedFloat64Array,
	posterior: BayesPosterior.Result,
	names: PackedStringArray,
) -> DecisionTree.TreeNode:
	var blind: DecisionTree.TreeNode = _choose_node(LABEL_BLIND, payoffs, prior, names)
	if posterior == null or not posterior.valid:
		return DecisionTree.decision(LABEL_ROOT, [blind])
	var after: Array[DecisionTree.TreeNode] = []
	for finding: int in posterior.marginal.size():
		after.append(
			_choose_node(
				"venia de %s" % names[finding],
				payoffs,
				posterior.posterior[finding],
				names,
			),
		)
	var look: DecisionTree.TreeNode = DecisionTree.chance(LABEL_LOOK, after, posterior.marginal)
	return DecisionTree.decision(LABEL_ROOT, [blind, look])


## Nodo de decision "que jugar": una rama de azar por alternativa, con el rival jugando cada
## estado con probabilidad `beliefs`.
static func _choose_node(
	label: String,
	payoffs: Array[PackedFloat64Array],
	beliefs: PackedFloat64Array,
	names: PackedStringArray,
) -> DecisionTree.TreeNode:
	var options: Array[DecisionTree.TreeNode] = []
	for alternative: int in payoffs.size():
		var leaves: Array[DecisionTree.TreeNode] = []
		for state: int in payoffs[alternative].size():
			leaves.append(
				DecisionTree.terminal("rival %s" % names[state], payoffs[alternative][state]),
			)
		options.append(DecisionTree.chance(names[alternative], leaves, beliefs.duplicate()))
	return DecisionTree.decision(label, options)


class Advice:
	var valid: bool = false
	var error: String = ""
	var payoffs: Array[PackedFloat64Array] = []
	var prior: PackedFloat64Array = PackedFloat64Array()
	## Lo que elige cada criterio, en el orden de PayoffMatrix.Criterion.
	var choices: Array[PayoffMatrix.Choice] = []
	## Matriz de arrepentimiento (la de Savage).
	var regrets: Array[PackedFloat64Array] = []
	## Valor de la informacion perfecta (VEIP).
	var perfect: PayoffMatrix.Information = null
	## likelihood[estado][hallazgo] = P(venia de hallazgo | ahora juega estado).
	var likelihood: Array[PackedFloat64Array] = []
	## Arbol de probabilidad: conjuntas, marginales y a posteriori.
	var posterior: BayesPosterior.Result = null
	## Valor de mirar la jugada anterior del rival, y que se juega tras cada cosa que se ve.
	var experiment: PayoffMatrix.Information = null
	## El arbol de decision ya evaluado, su valor y su trayectoria optima.
	var tree: DecisionTree.TreeNode = null
	var tree_value: float = 0.0
	var tree_path: PackedStringArray = PackedStringArray()
	## Eleccion por utilidad esperada con aversion y con propension al riesgo (`scores` =
	## equivalente cierto de cada alternativa).
	var averse: PayoffMatrix.Choice = null
	var seeking: PayoffMatrix.Choice = null
	## Peor y mejor pago de la matriz, y la curva de indiferencia entre ellos (x = pago seguro, y =
	## probabilidad de indiferencia) del jugador con aversion.
	var worst: float = 0.0
	var best: float = 0.0
	var indifference: PackedVector2Array = PackedVector2Array()
