class_name DirectorModel
extends RefCounted
## El modelo de decision del director de armas (docs/DECISIONES.md, seccion 8): estados de la
## naturaleza, probabilidades a priori y a posteriori, y el pago de soltar un arma en una zona.
## Funciones puras. Todos los numeros del modelo estan aqui, con su porque.
##
## ESTADOS (lo que el director no controla): como estara la partida cuando el arma toque el suelo y
## alguien la coja. Dos preguntas de si/no que se cruzan, asi que son 4 estados excluyentes:
##   EVEN_CLOSE  igualada, pelea de cerca        EVEN_FAR  igualada, pelea de lejos
##   DOM_CLOSE   uno domina, pelea de cerca      DOM_FAR   uno domina, pelea de lejos
##
## A PRIORI (de lo que el host ve ahora):
##   D = (p_max - 1/n) / (1 - 1/n)       p_max = mayor probabilidad de victoria (cadena de Markov de
##                                       la partida, MatchChain): 0 si van igualados, 1 si esta decidida
##   K = riesgo de KO del que mas % lleva = 1 / (1 + e^(-(%-90)/30))     (no vale lo mismo un 20 % que
##                                       un 120 %: 0.09 frente a 0.73)
##   P(domina) = 0.10 + 0.55 D + 0.25 K, recortado a [0.05, 0.95]
##   cerca_pos = 1 / (1 + e^((d - 500)/150))   d = distancia media de cada jugador a su rival mas
##                                       cercano (px)
##   cerca_mk  = media, en los jugadores, de la probabilidad de que dentro de 3 cambios de accion este
##                                       peleando (cadena de Markov de sus acciones, ActionPredictor)
##   P(cerca) = 0.5 cerca_pos + 0.5 cerca_mk, recortado a [0.05, 0.95]
##   P(estado) = P(igualada | domina) x P(cerca | lejos)  (se suponen independientes)
## A POSTERIORI (Bayes, BayesPosterior.update): el hallazgo es "hubo golpes en los ultimos 4 s" y su
## verosimilitud P(golpes | estado) es de diseno: 0.75, 0.35, 0.85, 0.40 (se pelea mas de cerca, y el
## que domina presiona algo mas); si no hubo golpes se usa el complementario.
##
## PAGO ("cuanto mejora la partida"): equilibrio entre jugadores + accion - repeticion.
##   Si el jugador i coge el arma, en el estado s:
##     pi(i) = potencia x necesidad(s) x peso(i)  +  accion(s)  -  repeticion
##   peso(i) en [-1, 1]: +1 al que va peor, -1 al que va mejor, segun su probabilidad de victoria:
##       peso(i) = (media - p_i) / (0.5 x max(p_max - p_min, 0.4))
##   necesidad(s): 0.25 si esta igualada (da casi igual quien la coja); 0.5 + 0.5 K del que va peor si
##       domina uno (ayudar al que esta a punto de caer vale mas).
##   accion(s) = 0.8 x encaje x (0.4 + 0.6 potencia) x acceso(zona)
##       encaje = 1 - |alcance_norm del arma - alcance ideal|, con ideal 0.2 si es de cerca y 0.8 si
##       es de lejos; acceso = e^(-d_mas_cercano / 700) (un arma lejos de todos no se usa pronto).
##   repeticion = 0.15 si es el tipo del ultimo arma soltada + 0.25 por cada una igual que ya esta suelta.
##   Quien la coge: P(i) = L x primero(i) + (1 - L) / n, con primero(i) de DirectorZones (por distancia)
##   y L = 1 si la pelea es de lejos y 0.5 si es de cerca (peleando, la coge quien gane el cuerpo a cuerpo).
## La celda de la matriz es la UTILIDAD esperada de la alternativa en ese estado:
##   celda(a, s) = suma sobre i de P(i) x U(pi(i))      U = UtilityFunction (exponencial, R = tolerancia)
## y la "celda lineal" (`raw`) la misma cuenta con U(x) = x.

enum State {
	EVEN_CLOSE,
	EVEN_FAR,
	DOM_CLOSE,
	DOM_FAR,
}

const STATE_COUNT: int = 4
const STATE_NAMES: PackedStringArray = [
	"igualada y de cerca",
	"igualada y de lejos",
	"domina uno y de cerca",
	"domina uno y de lejos",
]
const STATE_SHORT: PackedStringArray = ["IG-CERCA", "IG-LEJOS", "DOM-CERC", "DOM-LEJO"]
const KO_RISK_CENTER: float = 90.0
const KO_RISK_WIDTH: float = 30.0
const DOMINATED_BASE: float = 0.10
const DOMINATED_BY_LEAD: float = 0.55
const DOMINATED_BY_KO: float = 0.25
const CLOSE_DISTANCE_PX: float = 500.0
const CLOSE_WIDTH_PX: float = 150.0
const CLOSE_BY_POSITION: float = 0.5
const PROBABILITY_MIN: float = 0.05
const PROBABILITY_MAX: float = 0.95
const NEED_EVEN: float = 0.25
const NEED_DOMINATED_BASE: float = 0.5
const NEED_DOMINATED_KO: float = 0.5
const STANDING_SPREAD_MIN: float = 0.4
const ACTION_WEIGHT: float = 0.8
const ACTION_POWER_BASE: float = 0.4
const ACCESS_SCALE_PX: float = 700.0
const FIGHT_FIRST_CLOSE: float = 0.5
const FIGHT_FIRST_FAR: float = 1.0
const IDEAL_RANGE_CLOSE: float = 0.2
const IDEAL_RANGE_FAR: float = 0.8
const PENALTY_LAST: float = 0.15
const PENALTY_LOOSE: float = 0.25
## P(hubo golpes recientes | estado), en el orden de State.
const HIT_LIKELIHOOD: PackedFloat64Array = [0.75, 0.35, 0.85, 0.40]
## Al esperar se ve como es la pelea (cerca o lejos) con esta fiabilidad.
const SEE_RELIABILITY: float = 0.85


## Todo lo que se calcula una vez por decision (no por celda).
class Context:
	extends RefCounted

	var situation: DirectorSituation = null
	var tolerance: float = 0.0
	var count: int = 0
	## Peso de cada jugador en [-1, 1] (+1 el que va peor).
	var weights: PackedFloat64Array = PackedFloat64Array()
	## Necesidad de equilibrar en cada estado.
	var needs: PackedFloat64Array = PackedFloat64Array()


	func _init(p_situation: DirectorSituation, p_tolerance: float) -> void:
		situation = p_situation
		tolerance = p_tolerance
		count = p_situation.count()
		weights = DirectorModel.get_standing_weights(p_situation)
		needs = DirectorModel.get_needs(p_situation)


## Riesgo de KO de un jugador con ese % (0 a 1): lo poco que vale un 20 % y lo mucho un 120 %.
static func ko_risk(percent: float) -> float:
	return 1.0 / (1.0 + exp(-(percent - KO_RISK_CENTER) / KO_RISK_WIDTH))


## (x = P(domina uno), y = P(pelea de cerca)): los dos factores del a priori.
static func get_state_factors(situation: DirectorSituation) -> Vector2:
	var count: int = situation.count()
	var dominated: float = DOMINATED_BASE
	var close: float = 0.5
	if count > 0:
		var shares: PackedFloat64Array = situation.get_win_shares()
		var top: float = 0.0
		var worst_ko: float = 0.0
		var combat: float = 0.0
		for index: int in count:
			top = maxf(top, shares[index])
			worst_ko = maxf(worst_ko, ko_risk(situation.percents[index]))
			combat += situation.combat_forecast[index]
		combat /= float(count)
		var lead: float = 0.0
		if count > 1:
			lead = clampf((top - 1.0 / float(count)) / (1.0 - 1.0 / float(count)), 0.0, 1.0)
		dominated = DOMINATED_BASE + DOMINATED_BY_LEAD * lead + DOMINATED_BY_KO * worst_ko
		if count > 1:
			var by_position: float = 1.0 / (
				1.0 + exp((_mean_rival_distance(situation) - CLOSE_DISTANCE_PX) / CLOSE_WIDTH_PX)
			)
			close = CLOSE_BY_POSITION * by_position + (1.0 - CLOSE_BY_POSITION) * combat
		else:
			close = combat
	return Vector2(
		clampf(dominated, PROBABILITY_MIN, PROBABILITY_MAX),
		clampf(close, PROBABILITY_MIN, PROBABILITY_MAX),
	)


## Probabilidad a priori de cada estado (suma 1).
static func get_prior(situation: DirectorSituation) -> PackedFloat64Array:
	var factors: Vector2 = get_state_factors(situation)
	var even: float = 1.0 - factors.x
	var lonely: float = 1.0 - factors.y
	return PackedFloat64Array(
		[even * factors.y, even * lonely, factors.x * factors.y, factors.x * lonely],
	)


## P(hallazgo | estado) del hallazgo "hubo golpes recientes" (o su contrario).
static func get_hit_likelihood(hits: bool) -> PackedFloat64Array:
	var result: PackedFloat64Array = PackedFloat64Array()
	for chance: float in HIT_LIKELIHOOD:
		result.append(chance if hits else 1.0 - chance)
	return result


## A posteriori (Bayes) del a priori con lo observado. Si no se puede (datos que no valen), el a priori.
static func get_posterior(prior: PackedFloat64Array, hits: bool) -> PackedFloat64Array:
	var updated: PackedFloat64Array = BayesPosterior.update(prior, get_hit_likelihood(hits))
	return updated if not updated.is_empty() else prior


## Peso de cada jugador en [-1, 1]: +1 el que va peor, -1 el que va mejor (ver la cabecera).
static func get_standing_weights(situation: DirectorSituation) -> PackedFloat64Array:
	var weights: PackedFloat64Array = PackedFloat64Array()
	var count: int = situation.count()
	if count == 0:
		return weights
	var shares: PackedFloat64Array = situation.get_win_shares()
	var low: float = 1.0
	var high: float = 0.0
	for share: float in shares:
		low = minf(low, share)
		high = maxf(high, share)
	var mean: float = 1.0 / float(count)
	var half_spread: float = 0.5 * maxf(high - low, STANDING_SPREAD_MIN)
	for share: float in shares:
		weights.append(clampf((mean - share) / half_spread, -1.0, 1.0))
	return weights


## Necesidad de equilibrar en cada estado (orden de State).
static func get_needs(situation: DirectorSituation) -> PackedFloat64Array:
	var loser: int = situation.get_loser()
	var risk: float = ko_risk(situation.percents[loser]) if loser >= 0 else 0.0
	var dominated: float = NEED_DOMINATED_BASE + NEED_DOMINATED_KO * risk
	return PackedFloat64Array([NEED_EVEN, NEED_EVEN, dominated, dominated])


static func is_close(state: int) -> bool:
	return state == State.EVEN_CLOSE or state == State.DOM_CLOSE


## P(que el jugador i coja el arma) en ese estado y esa zona; suma 1. Sin jugadores, un solo
## "nadie" con probabilidad 1.
static func get_first(context: Context, zone: DirectorZones.Zone, state: int) -> PackedFloat64Array:
	var result: PackedFloat64Array = PackedFloat64Array()
	if context.count == 0:
		result.append(1.0)
		return result
	var fight: float = FIGHT_FIRST_CLOSE if is_close(state) else FIGHT_FIRST_FAR
	for index: int in context.count:
		result.append(fight * zone.first[index] + (1.0 - fight) / float(context.count))
	return result


## Lo que aporta la accion: encaje del arma con la distancia de pelea, potencia y acceso a la zona.
static func get_action(profile: WeaponProfile, zone: DirectorZones.Zone, state: int) -> float:
	var ideal: float = IDEAL_RANGE_CLOSE if is_close(state) else IDEAL_RANGE_FAR
	var fit: float = 1.0 - absf(profile.range_norm - ideal)
	var access: float = (
		1.0
		if not is_finite(zone.nearest_px)
		else exp(-zone.nearest_px / ACCESS_SCALE_PX)
	)
	return ACTION_WEIGHT * fit * (ACTION_POWER_BASE + (1.0 - ACTION_POWER_BASE) * profile.power) * access


## Lo que resta repetir arma: el ultimo tipo soltado y los que ya estan sueltos.
static func get_penalty(weapon_id: int, situation: DirectorSituation) -> float:
	var penalty: float = 0.0
	if weapon_id == situation.last_kind:
		penalty += PENALTY_LAST
	for kind: int in situation.loose_kinds:
		if kind == weapon_id:
			penalty += PENALTY_LOOSE
	return penalty


## El pago de cada resultado posible: pi(i) para cada jugador i que pueda coger el arma. Sin
## jugadores, un solo resultado (el de "nadie").
static func get_outcomes(
	context: Context,
	profile: WeaponProfile,
	zone: DirectorZones.Zone,
	state: int,
) -> PackedFloat64Array:
	var outcomes: PackedFloat64Array = PackedFloat64Array()
	var shared: float = (
		get_action(profile, zone, state) - get_penalty(profile.weapon_id, context.situation)
	)
	if context.count == 0:
		outcomes.append(shared)
		return outcomes
	for index: int in context.count:
		outcomes.append(profile.power * context.needs[state] * context.weights[index] + shared)
	return outcomes


## (utilidad esperada, pago esperado lineal) de la alternativa en ese estado.
static func get_cell(
	context: Context,
	profile: WeaponProfile,
	zone: DirectorZones.Zone,
	state: int,
) -> Vector2:
	var outcomes: PackedFloat64Array = get_outcomes(context, profile, zone, state)
	var first: PackedFloat64Array = get_first(context, zone, state)
	var utility: float = 0.0
	var linear: float = 0.0
	for index: int in outcomes.size():
		utility += first[index] * UtilityFunction.utility(outcomes[index], context.tolerance)
		linear += first[index] * outcomes[index]
	return Vector2(utility, linear)


static func _mean_rival_distance(situation: DirectorSituation) -> float:
	var total: float = 0.0
	var count: int = situation.count()
	for index: int in count:
		var nearest: float = INF
		for other: int in count:
			if other != index:
				nearest = minf(
					nearest,
					situation.positions[index].distance_to(situation.positions[other]),
				)
		total += nearest
	return total / float(count)
