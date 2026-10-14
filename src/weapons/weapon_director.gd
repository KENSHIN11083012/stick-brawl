class_name WeaponDirector
extends RefCounted
## El director de armas: decide QUE arma suelta el host y DONDE aplicando la teoria de decisiones
## (docs/DECISIONES.md). Funciones puras: recibe lo que el host ve (DirectorSituation) y las armas
## que pueden caer, y devuelve una Decision con todo el calculo para poder ensenarlo. No lleva
## ninguna lista de armas: sirve para cualquier conjunto de WeaponData (WeaponProfile).
##
## El problema (DirectorModel tiene la formula de cada numero):
##   alternativas  cada pareja (arma, zona) con las zonas de DirectorZones: filas de la matriz
##   estados       igualada / domina uno x pelea de cerca / de lejos: 4 columnas
##   pagos         cuanto mejora la partida, como utilidad esperada (UtilityFunction, tolerancia R)
##   probabilidades a priori con la cadena de Markov de la partida y la de las acciones; a posteriori
##                 (Bayes) con "hubo golpes hace poco"
## El MODO elige el criterio con el que se decide sobre esa matriz (PayoffMatrix.decide):
##   Bayes (por defecto) y Posibilidad (maxima posibilidad) usan las probabilidades; Wald, Maximax,
##   Hurwicz (alfa), Savage y Laplace no. Azar no decide aqui: deja el sorteo de siempre (WeaponSpawner).
## Siempre se calculan TODOS los criterios, el pago esperado con informacion perfecta (PEIP) y su valor
## (VEIP), el equivalente cierto de la elegida y el arbol de decision de DirectorTree (cuando).

enum Mode {
	RANDOM,
	BAYES,
	WALD,
	MAXIMAX,
	HURWICZ,
	SAVAGE,
	LAPLACE,
	LIKELIHOOD,
}

const MODE_COUNT: int = 8
const MODE_NAMES: PackedStringArray = [
	"Azar",
	"Bayes",
	"Wald",
	"Maximax",
	"Hurwicz",
	"Savage",
	"Laplace",
	"Posibilidad",
]
const DEFAULT_MODE: Mode = Mode.BAYES
const DEFAULT_ALPHA: float = 0.5
## Tolerancia al riesgo R de la utilidad exponencial, en unidades de pago. Con 1.0 un pago de -0.5
## (le toca al que va ganando) pesa 0.65 en negativo y uno de +0.5 solo 0.39 en positivo: aversion
## moderada a ayudar al lider. 0 = neutral (la utilidad es el propio pago).
const DEFAULT_TOLERANCE: float = 1.0
## Una arma con menos peso que esto no cae nunca (como en el sorteo de siempre).
const MIN_WEIGHT: float = 0.0
## Los 7 criterios de PayoffMatrix, en el orden de PayoffMatrix.Criterion.
const CRITERION_COUNT: int = 7


## Lo que el anfitrion elige.
class Params:
	extends RefCounted

	var mode: int = WeaponDirector.DEFAULT_MODE
	var alpha: float = WeaponDirector.DEFAULT_ALPHA
	var tolerance: float = WeaponDirector.DEFAULT_TOLERANCE


## Todo el calculo de una decision, para decidir y para ensenarlo en el panel.
class Decision:
	extends RefCounted

	var valid: bool = false
	var error: String = ""
	var mode: int = WeaponDirector.DEFAULT_MODE
	var alpha: float = WeaponDirector.DEFAULT_ALPHA
	var tolerance: float = WeaponDirector.DEFAULT_TOLERANCE
	var situation: DirectorSituation = null
	## Hora de red de la decision y lo que costo calcularla (microsegundos).
	var time_ms: int = 0
	var usec: int = 0
	# Alternativas (filas): arma, zona, donde cae.
	var alt_weapon: PackedInt32Array = PackedInt32Array()
	var alt_zone: PackedInt32Array = PackedInt32Array()
	var alt_x: PackedFloat64Array = PackedFloat64Array()
	var alt_names: PackedStringArray = PackedStringArray()
	## Matriz de decision (utilidad esperada) y la misma con pago lineal.
	var utilities: Array[PackedFloat64Array] = []
	var raw: Array[PackedFloat64Array] = []
	var prior: PackedFloat64Array = PackedFloat64Array()
	var posterior: PackedFloat64Array = PackedFloat64Array()
	var hits_observed: bool = false
	## Lo que elige cada criterio (por PayoffMatrix.Criterion) y el indice que elige cada uno tras
	## desempatar.
	var choices: Array[PayoffMatrix.Choice] = []
	var picks: PackedInt32Array = PackedInt32Array()
	## La alternativa elegida por el modo.
	var best: int = -1
	var weapon_id: int = WeaponData.NO_ID
	var zone_kind: int = DirectorZones.Kind.CENTER
	var x: float = 0.0
	var landing_y: float = 0.0
	## Pagos de la elegida: utilidad esperada (Bayes), pago esperado lineal, equivalente cierto
	## y prima de riesgo (pago esperado - equivalente cierto).
	var expected_utility: float = 0.0
	var expected_payoff: float = 0.0
	var certainty_equivalent: float = 0.0
	var risk_premium: float = 0.0
	## Pago esperado sin informacion (Bayes), con informacion perfecta (PEIP) y su valor (VEIP).
	var eu_without: float = 0.0
	var peip: float = 0.0
	var veip: float = 0.0
	## Arbol de decision de la arma elegida.
	var tree: DirectorTree.Result = null
	## Esperar en vez de soltar ya (solo en los modos con probabilidades y con margen).
	var wait: bool = false
	## Las alternativas que entran en el arbol (la mejor zona de las mejores armas, y la elegida).
	var candidates: Array[DirectorTree.Candidate] = []


	## Nombre de la alternativa `index`: "Pistola / centro".
	func get_alt_label(index: int) -> String:
		return "%s / %s" % [alt_names[index], DirectorZones.NAMES[alt_zone[index]]]


	func get_chosen_label() -> String:
		return get_alt_label(best) if best >= 0 else "(ninguna)"


## Verdadero si el modo decide con probabilidades (Bayes y maxima posibilidad).
static func uses_probabilities(mode: int) -> bool:
	return mode == Mode.BAYES or mode == Mode.LIKELIHOOD or mode == Mode.RANDOM


## El criterio de PayoffMatrix que corresponde a un modo (Azar usa Bayes solo para el panel).
static func criterion_of(mode: int) -> PayoffMatrix.Criterion:
	match mode:
		Mode.WALD:
			return PayoffMatrix.Criterion.WALD
		Mode.MAXIMAX:
			return PayoffMatrix.Criterion.MAXIMAX
		Mode.HURWICZ:
			return PayoffMatrix.Criterion.HURWICZ
		Mode.SAVAGE:
			return PayoffMatrix.Criterion.SAVAGE
		Mode.LAPLACE:
			return PayoffMatrix.Criterion.LAPLACE
		Mode.LIKELIHOOD:
			return PayoffMatrix.Criterion.MAXIMUM_LIKELIHOOD
	return PayoffMatrix.Criterion.BAYES


## Nombre de un modo; "?" si no existe.
static func get_mode_name(mode: int) -> String:
	return MODE_NAMES[mode] if mode >= 0 and mode < MODE_NAMES.size() else "?"


## Modo a partir de su nombre ("bayes", "Wald"...) o de su numero; -1 si no es ninguno.
static func parse_mode(text: String) -> int:
	var clean: String = text.strip_edges()
	if clean.is_valid_int():
		var number: int = clean.to_int()
		return number if number >= 0 and number < MODE_COUNT else -1
	for index: int in MODE_COUNT:
		if MODE_NAMES[index].nocasecmp_to(clean) == 0:
			return index
	return -1


## Decide. `weapons` = las que pueden caer (las de peso 0 se ignoran). `roll` (opcional) da un numero
## en [0, 1) del azar con semilla del host: solo desempata entre alternativas con la misma puntuacion.
static func decide(
	situation: DirectorSituation,
	weapons: Array[WeaponData],
	params: Params,
	roll: Callable = Callable(),
) -> Decision:
	var started: int = Time.get_ticks_usec()
	var decision: Decision = Decision.new()
	decision.situation = situation
	decision.mode = params.mode
	decision.alpha = params.alpha
	decision.tolerance = params.tolerance
	var context: DirectorModel.Context = DirectorModel.Context.new(situation, params.tolerance)
	var zones_by_margin: Dictionary[float, Array] = { }
	var profiles: Array[WeaponProfile] = []
	for weapon: WeaponData in weapons:
		if weapon == null or weapon.spawn_weight <= MIN_WEIGHT:
			continue
		var profile: WeaponProfile = WeaponProfile.of(weapon)
		profiles.append(profile)
		if not zones_by_margin.has(profile.margin):
			var built: Array[DirectorZones.Zone] = DirectorZones.build(situation, profile.margin)
			zones_by_margin[profile.margin] = built
	decision.prior = DirectorModel.get_prior(situation)
	decision.hits_observed = situation.recent_hits
	decision.posterior = DirectorModel.get_posterior(decision.prior, situation.recent_hits)
	var owners: Array[WeaponProfile] = []
	var places: Array[DirectorZones.Zone] = []
	for profile: WeaponProfile in profiles:
		var zones: Array[DirectorZones.Zone] = []
		zones.assign(zones_by_margin[profile.margin])
		var taken: Array[DirectorZones.Zone] = []
		for zone: DirectorZones.Zone in zones:
			# Dos zonas que caen en el mismo punto son la misma alternativa: se cuenta una vez (la
			# primera), para que no salgan empates que no lo son.
			if _is_duplicate(zone, taken):
				continue
			taken.append(zone)
			owners.append(profile)
			places.append(zone)
			decision.alt_weapon.append(profile.weapon_id)
			decision.alt_zone.append(zone.kind)
			decision.alt_x.append(zone.x)
			decision.alt_names.append(profile.display_name)
			var utility_row: PackedFloat64Array = PackedFloat64Array()
			var raw_row: PackedFloat64Array = PackedFloat64Array()
			for state: int in DirectorModel.STATE_COUNT:
				var cell: Vector2 = DirectorModel.get_cell(context, profile, zone, state)
				utility_row.append(cell.x)
				raw_row.append(cell.y)
			decision.utilities.append(utility_row)
			decision.raw.append(raw_row)
	if decision.utilities.is_empty():
		decision.error = "no hay arma que pueda caer o el nivel no tiene suelo donde soltarla"
		decision.usec = Time.get_ticks_usec() - started
		return decision
	_choose(decision, roll)
	if not decision.valid:
		decision.usec = Time.get_ticks_usec() - started
		return decision
	_describe_choice(decision, context, owners[decision.best], places[decision.best])
	decision.candidates = _pick_candidates(decision, owners, places)
	decision.tree = DirectorTree.build(
		context,
		decision.candidates,
		decision.posterior,
		situation.slack_ms >= situation.wait_ms,
	)
	decision.wait = (
		decision.tree.evaluation.valid and decision.tree.wait and uses_probabilities(params.mode)
	)
	decision.usec = Time.get_ticks_usec() - started
	return decision


## Verdadero si otra zona de `taken` cae en el mismo punto (a menos de 1 px y sobre la misma pieza).
static func _is_duplicate(zone: DirectorZones.Zone, taken: Array[DirectorZones.Zone]) -> bool:
	for other: DirectorZones.Zone in taken:
		if absf(other.x - zone.x) < 1.0 and absf(other.landing_y - zone.landing_y) < 1.0:
			return true
	return false


## Decide sobre una matriz de utilidades ya hecha (pruebas): los siete criterios, la elegida por
## `mode` y la informacion perfecta. No monta alternativas ni arbol.
static func decide_matrix(
	utilities: Array[PackedFloat64Array],
	posterior: PackedFloat64Array,
	mode: int,
	alpha: float = DEFAULT_ALPHA,
	roll: Callable = Callable(),
) -> Decision:
	var decision: Decision = Decision.new()
	decision.mode = mode
	decision.alpha = alpha
	decision.utilities = utilities
	decision.posterior = posterior
	_choose(decision, roll)
	if not decision.valid:
		return decision
	var information: PayoffMatrix.Information = PayoffMatrix.perfect_information(
		utilities,
		posterior,
	)
	if information.valid:
		decision.eu_without = information.without_information
		decision.peip = information.with_information
		decision.veip = information.value
	return decision


## Los 7 criterios sobre la matriz de utilidades y la alternativa del modo. Tambien sirve con una
## matriz hecha a mano (pruebas): `decision.utilities` y `decision.posterior` ya puestos.
static func _choose(decision: Decision, roll: Callable) -> void:
	var mode_criterion: int = criterion_of(decision.mode)
	for criterion: int in CRITERION_COUNT:
		var choice: PayoffMatrix.Choice = PayoffMatrix.decide(
			criterion as PayoffMatrix.Criterion,
			decision.utilities,
			decision.posterior,
			decision.alpha,
		)
		if not choice.valid:
			decision.error = "%s: %s" % [PayoffMatrix.CRITERION_NAMES[criterion], choice.error]
			return
		decision.choices.append(choice)
		# El azar solo desempata el criterio que manda: los demas se ensenan con su primer empate.
		decision.picks.append(pick_tie(choice, roll if criterion == mode_criterion else Callable()))
	decision.best = decision.picks[mode_criterion]
	decision.valid = true


## Entre las alternativas empatadas de una eleccion, una con el azar del host; sin azar, la primera.
static func pick_tie(choice: PayoffMatrix.Choice, roll: Callable = Callable()) -> int:
	if choice.ties.size() <= 1 or not roll.is_valid():
		return choice.best
	var unit: float = roll.call()
	return choice.ties[clampi(floori(unit * choice.ties.size()), 0, choice.ties.size() - 1)]


## Las candidatas del arbol: la mejor zona de cada arma (por utilidad esperada con las a posteriori),
## las MAX_CANDIDATES mejores armas y, si no esta entre ellas, la que eligio el modo.
static func _pick_candidates(
	decision: Decision,
	owners: Array[WeaponProfile],
	places: Array[DirectorZones.Zone],
) -> Array[DirectorTree.Candidate]:
	var best_of: Dictionary[int, int] = { }
	var scores: PackedFloat64Array = PackedFloat64Array()
	for row: int in decision.utilities.size():
		var score: float = MatrixMath.dot(decision.utilities[row], decision.posterior)
		scores.append(score)
		var weapon: int = decision.alt_weapon[row]
		if not best_of.has(weapon) or score > scores[best_of[weapon]] + MatrixMath.EPSILON:
			best_of[weapon] = row
	var rows: Array[int] = []
	rows.assign(best_of.values())
	rows.sort_custom(
		func(a: int, b: int) -> bool:
			return scores[a] > scores[b] or (scores[a] == scores[b] and a < b),
	)
	if rows.size() > DirectorTree.MAX_CANDIDATES:
		rows.resize(DirectorTree.MAX_CANDIDATES)
	if not rows.has(decision.best):
		rows[rows.size() - 1] = decision.best
	var result: Array[DirectorTree.Candidate] = []
	for row: int in rows:
		result.append(
			DirectorTree.Candidate.new(owners[row], places[row], decision.get_alt_label(row))
		)
	return result


static func _describe_choice(
	decision: Decision,
	context: DirectorModel.Context,
	profile: WeaponProfile,
	zone: DirectorZones.Zone,
) -> void:
	decision.weapon_id = decision.alt_weapon[decision.best]
	decision.zone_kind = decision.alt_zone[decision.best]
	decision.x = decision.alt_x[decision.best]
	decision.landing_y = zone.landing_y
	var information: PayoffMatrix.Information = PayoffMatrix.perfect_information(
		decision.utilities,
		decision.posterior,
	)
	if information.valid:
		decision.eu_without = information.without_information
		decision.peip = information.with_information
		decision.veip = information.value
	decision.expected_utility = MatrixMath.dot(
		decision.utilities[decision.best],
		decision.posterior,
	)
	decision.expected_payoff = MatrixMath.dot(decision.raw[decision.best], decision.posterior)
	# Equivalente cierto de la loteria completa: cada (estado, quien la coge) con su probabilidad.
	var outcomes: PackedFloat64Array = PackedFloat64Array()
	var chances: PackedFloat64Array = PackedFloat64Array()
	for state: int in DirectorModel.STATE_COUNT:
		var pay: PackedFloat64Array = DirectorModel.get_outcomes(context, profile, zone, state)
		var first: PackedFloat64Array = DirectorModel.get_first(context, zone, state)
		for index: int in pay.size():
			outcomes.append(pay[index])
			chances.append(decision.posterior[state] * first[index])
	var equivalent: float = UtilityFunction.certainty_equivalent(
		outcomes,
		chances,
		decision.tolerance,
	)
	decision.certainty_equivalent = equivalent if is_finite(equivalent) else decision.expected_payoff
	decision.risk_premium = decision.expected_payoff - decision.certainty_equivalent
