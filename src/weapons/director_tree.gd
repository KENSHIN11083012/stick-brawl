class_name DirectorTree
extends RefCounted
## El arbol de decision del director de armas, evaluado hacia atras con DecisionTree. Decide CUANDO
## (dentro de los 8 a 12 s que ya existen) y confirma QUE y DONDE entre las MAX_CANDIDATES mejores
## alternativas (cada una, un arma en su mejor zona):
##
##   [D] cuando
##    |- ya ------------------------------------[D] que y donde (una rama por candidata)
##    |                                           (A) estado de la partida (a posteriori)
##    |                                             (A) quien la coge primero (por distancia)
##    |                                               -> pago = utilidad del resultado
##    '- esperar WAIT_COST (solo si queda margen)
##         (A) lo que se ve tras esperar (cerca / lejos): experimento con fiabilidad 85 %
##            [D] que y donde ... (con las a posteriori de lo visto)
##              (A) estado ... (A) quien la coge ... -> pago
##
## "Ya" vale lo mismo que la regla de Bayes (la mejor candidata por utilidad esperada). "Esperar"
## cuesta WAIT_COST de tempo pero deja ver como es la pelea antes de elegir arma y zona (con pelea de
## cerca conviene una espada; de lejos, un fusil): se espera solo si ese valor de la informacion
## (el VEE del programa) supera el coste. Sin margen (la primera arma sale a los
## 8 s fijos; el resto, mientras no pasen 12 s desde la anterior) el arbol solo tiene "ya".

## Lo que cuesta esperar una espera, en unidades de pago.
const WAIT_COST: float = 0.05
const LABEL_ROOT: String = "cuando"
const LABEL_NOW: String = "ya"
const LABEL_WAIT: String = "esperar"
const LABEL_WHERE: String = "que y donde"
## Alternativas que entran en el arbol: la mejor zona de cada arma, las mejores armas.
const MAX_CANDIDATES: int = 6
const LABEL_STATE: String = "estado"
const LABEL_WHO: String = "quien la coge"
const LABEL_SEE: String = "se ve"
const SEEN_NAMES: PackedStringArray = ["pelea de cerca", "pelea de lejos"]


## Una alternativa del arbol: un arma en una zona.
class Candidate:
	extends RefCounted

	var profile: WeaponProfile = null
	var zone: DirectorZones.Zone = null
	var label: String = ""


	func _init(p_profile: WeaponProfile, p_zone: DirectorZones.Zone, p_label: String) -> void:
		profile = p_profile
		zone = p_zone
		label = p_label


class Result:
	extends RefCounted

	var root: DecisionTree.TreeNode = null
	var evaluation: DecisionTree.Evaluation = null
	## El mejor plan es esperar.
	var wait: bool = false
	## Valor de soltar ya y valor de esperar (coste incluido); el de esperar es NAN sin margen.
	var value_now: float = 0.0
	var value_wait: float = NAN
	var can_wait: bool = false
	## Valor de la informacion que da esperar (sin contar el coste).
	var information_value: float = 0.0


## Monta y evalua el arbol para esas candidatas con las probabilidades a posteriori `posterior` de
## los estados.
static func build(
	context: DirectorModel.Context,
	candidates: Array[Candidate],
	posterior: PackedFloat64Array,
	can_wait: bool,
) -> Result:
	var result: Result = Result.new()
	result.can_wait = can_wait
	var branches: Array[DecisionTree.TreeNode] = [_where(context, candidates, posterior, LABEL_NOW)]
	var gains: PackedFloat64Array = PackedFloat64Array([0.0])
	if can_wait:
		branches.append(_wait(context, candidates, posterior))
		gains.append(-WAIT_COST)
	result.root = DecisionTree.decision(LABEL_ROOT, branches, gains)
	result.evaluation = DecisionTree.evaluate(result.root)
	if not result.evaluation.valid:
		return result
	result.value_now = branches[0].value
	if can_wait:
		result.value_wait = branches[1].value + gains[1]
		result.information_value = branches[1].value - branches[0].value
	result.wait = result.root.best == 1
	return result


## Decision "que y donde": una rama por candidata.
static func _where(
	context: DirectorModel.Context,
	candidates: Array[Candidate],
	posterior: PackedFloat64Array,
	label: String,
) -> DecisionTree.TreeNode:
	var children: Array[DecisionTree.TreeNode] = []
	for candidate: Candidate in candidates:
		children.append(_state(context, candidate, posterior))
	return DecisionTree.decision(label, children)


## Azar "estado de la partida" para una candidata.
static func _state(
	context: DirectorModel.Context,
	candidate: Candidate,
	posterior: PackedFloat64Array,
) -> DecisionTree.TreeNode:
	var children: Array[DecisionTree.TreeNode] = []
	for state: int in DirectorModel.STATE_COUNT:
		children.append(_who(context, candidate, state))
	return DecisionTree.chance(candidate.label, children, posterior)


## Azar "quien la coge primero" para una candidata y un estado; las hojas son los pagos.
static func _who(
	context: DirectorModel.Context,
	candidate: Candidate,
	state: int,
) -> DecisionTree.TreeNode:
	var outcomes: PackedFloat64Array = DirectorModel.get_outcomes(
		context,
		candidate.profile,
		candidate.zone,
		state,
	)
	var first: PackedFloat64Array = DirectorModel.get_first(context, candidate.zone, state)
	var leaves: Array[DecisionTree.TreeNode] = []
	for index: int in outcomes.size():
		var who: String = context.situation.names[index] if context.count > 0 else "nadie"
		leaves.append(
			DecisionTree.terminal(who, UtilityFunction.utility(outcomes[index], context.tolerance))
		)
	return DecisionTree.chance(DirectorModel.STATE_SHORT[state], leaves, first)


## Rama "esperar": azar sobre lo que se ve y, tras cada hallazgo, la decision "donde" con las a
## posteriori de lo visto.
static func _wait(
	context: DirectorModel.Context,
	candidates: Array[Candidate],
	posterior: PackedFloat64Array,
) -> DecisionTree.TreeNode:
	var seen: BayesPosterior.Result = BayesPosterior.compute(posterior, get_see_likelihood())
	var children: Array[DecisionTree.TreeNode] = []
	for finding: int in seen.marginal.size():
		children.append(_where(context, candidates, seen.posterior[finding], SEEN_NAMES[finding]))
	return DecisionTree.chance(LABEL_WAIT, children, seen.marginal)


## P(lo que se ve tras esperar | estado): columnas "cerca" y "lejos".
static func get_see_likelihood() -> Array[PackedFloat64Array]:
	var rows: Array[PackedFloat64Array] = []
	for state: int in DirectorModel.STATE_COUNT:
		var close: float = (
			DirectorModel.SEE_RELIABILITY
			if DirectorModel.is_close(state)
			else 1.0 - DirectorModel.SEE_RELIABILITY
		)
		rows.append(PackedFloat64Array([close, 1.0 - close]))
	return rows
