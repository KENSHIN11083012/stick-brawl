class_name MatchChain
extends RefCounted
## La partida por vidas como cadena de Markov absorbente, y de ahi la probabilidad de victoria de
## cada jugador. Funciones puras: no leen nodos ni la hora.
##
## Estado de la cadena: las vidas que le quedan a cada jugador, (v0, v1, ...). Un paso = un KO:
## quien lo sufre pierde una vida. Los estados en los que queda UN solo jugador con vidas son
## absorbentes (gano ese); todos los demas son transitorios (las vidas solo bajan: no se vuelve a
## un estado ya visitado).
##
## Probabilidades de transicion. Desde un estado con varios jugadores vivos, el siguiente KO lo
## sufre el jugador i con probabilidad
##   q_i = peso_i / (suma de los pesos de los vivos)        peso_i = PRIOR_KOS + KO sufridos por i
## Es el estimador por conteos con suavizado aditivo (el de MarkovChain.estimate): al empezar,
## todos pesan PRIOR_KOS y la partida esta igualada (el a priori); cada KO que sufre un jugador sube
## su peso, es decir, la probabilidad estimada de que el siguiente KO tambien sea suyo. Con
## PRIOR_KOS = 2 hacen falta varios KO para mover mucho la estimacion: un solo KO en un 1 contra 1
## deja el siguiente en 3/5 contra 2/5.
##
## Probabilidad de victoria = probabilidad de acabar absorbido en "solo queda el jugador i",
## saliendo del estado actual. Dos caminos, que dan lo mismo:
##   - cadena pequena (hasta MAX_DENSE_STATES estados): se monta la matriz de transicion entera y
##     se usa MarkovChain.absorption(): matriz fundamental N = (I - Q)^-1 y B = N R;
##   - cadena grande: analisis del primer paso, b(s) = suma de q_i * b(s con una vida menos para i),
##     que es el mismo sistema (I - Q) B = R; como las vidas solo bajan es triangular y se resuelve
##     por sustitucion, estado a estado, sin invertir nada.
## Tambien sale el numero esperado de KO que faltan (t = N 1, o t(s) = 1 + suma de q_i * t(...)).
##
## Lo que entra (vidas y KO sufridos) esta en MatchState igual en todos los procesos, y la cuenta es
## determinista: host y clientes obtienen los mismos numeros sin que viaje nada.
##
## Limite del modelo: no sabe del reloj. Si la ronda acaba por tiempo, la gana quien digan las
## reglas (mas vidas, menos %) y la cadena no llega a un estado absorbente.

## KO ficticios que se le suponen a cada jugador antes de empezar (el a priori).
const PRIOR_KOS: float = 2.0
## Hasta este numero de estados se usa la matriz entera (MarkovChain.absorption).
const MAX_DENSE_STATES: int = 32
## Con mas estados que estos no se calcula (99 vidas por 4 jugadores serian cien millones).
const MAX_STATES: int = 20000
const METHOD_ABSORBED: String = "estado absorbente"
const METHOD_FUNDAMENTAL: String = "matriz fundamental N = (I - Q)^-1"
const METHOD_FIRST_STEP: String = "analisis del primer paso"


## Peso de cada jugador: PRIOR_KOS + los KO que lleva sufridos.
static func make_weights(
	kos_suffered: PackedInt32Array,
	prior: float = PRIOR_KOS,
) -> PackedFloat64Array:
	var weights: PackedFloat64Array = PackedFloat64Array()
	for count: int in kos_suffered:
		weights.append(prior + maxi(count, 0))
	return weights


## Probabilidad de que el siguiente KO lo sufra cada jugador (0 para los que no tienen vidas).
## Vacia si los datos no valen o no hay nadie con vidas.
static func next_ko_distribution(
	lives: PackedInt32Array,
	weights: PackedFloat64Array,
) -> PackedFloat64Array:
	var result: PackedFloat64Array = PackedFloat64Array()
	if not _data_error(lives, weights).is_empty():
		return result
	var total: float = 0.0
	for player: int in lives.size():
		if lives[player] > 0:
			total += weights[player]
	if total <= 0.0:
		return result
	result.resize(lives.size())
	for player: int in lives.size():
		result[player] = weights[player] / total if lives[player] > 0 else 0.0
	return result


## Probabilidad de victoria de cada jugador desde el estado `lives`, con los pesos `weights` (uno
## por jugador, positivos). `max_dense`: hasta cuantos estados se usa la matriz entera.
static func win_probabilities(
	lives: PackedInt32Array,
	weights: PackedFloat64Array,
	max_dense: int = MAX_DENSE_STATES,
) -> Result:
	var result: Result = Result.new()
	result.error = _data_error(lives, weights)
	if not result.error.is_empty():
		return result
	var alive: int = 0
	var state_count: int = 1
	for player: int in lives.size():
		if lives[player] > 0:
			alive += 1
		state_count *= lives[player] + 1
		if state_count > MAX_STATES:
			result.error = "la cadena tiene mas de %d estados" % MAX_STATES
			return result
	if alive == 0:
		result.error = "no queda nadie con vidas"
		return result
	result.probabilities.resize(lives.size())
	result.probabilities.fill(0.0)
	result.next_ko = next_ko_distribution(lives, weights)
	if alive == 1:
		# Ya absorbido: gano el que queda.
		for player: int in lives.size():
			if lives[player] > 0:
				result.probabilities[player] = 1.0
		result.valid = true
		result.state_count = 1
		result.absorbing_count = 1
		result.method = METHOD_ABSORBED
		return result
	if state_count <= max_dense:
		_solve_dense(lives, weights, result)
	else:
		_solve_first_step(lives, weights, result)
	return result


## La cadena entera que se alcanza desde `lives`: sus estados (las vidas de cada jugador en cada
## uno; el primero es el de partida) y su matriz de transicion. Vacia si los datos no valen o hay
## mas de `max_states` estados.
static func build(
	lives: PackedInt32Array,
	weights: PackedFloat64Array,
	max_states: int = MAX_DENSE_STATES,
) -> Chain:
	var chain: Chain = Chain.new()
	if not _data_error(lives, weights).is_empty():
		return chain
	var index_of: Dictionary[int, int] = { _encode(lives, lives): 0 }
	chain.states.append(lives.duplicate())
	var head: int = 0
	# Los pasos (de, a, probabilidad), para volcarlos a la matriz cuando se sepa cuantos estados hay.
	var link_from: PackedInt32Array = PackedInt32Array()
	var link_to: PackedInt32Array = PackedInt32Array()
	var link_share: PackedFloat64Array = PackedFloat64Array()
	while head < chain.states.size():
		var state: PackedInt32Array = chain.states[head]
		var shares: PackedFloat64Array = next_ko_distribution(state, weights)
		if _count_alive(state) <= 1 or shares.is_empty():
			# Absorbente: se queda en si mismo.
			link_from.append(head)
			link_to.append(head)
			link_share.append(1.0)
			head += 1
			continue
		for player: int in state.size():
			if state[player] <= 0:
				continue
			var next: PackedInt32Array = state.duplicate()
			next[player] -= 1
			var code: int = _encode(next, lives)
			if not index_of.has(code):
				if chain.states.size() >= max_states:
					chain.states.clear()
					return chain
				index_of[code] = chain.states.size()
				chain.states.append(next)
			link_from.append(head)
			link_to.append(index_of[code])
			link_share.append(shares[player])
		head += 1
	chain.matrix = MatrixMath.make(chain.states.size(), chain.states.size())
	for link: int in link_from.size():
		chain.matrix[link_from[link]][link_to[link]] = link_share[link]
	return chain


## Camino 1: la matriz entera y MarkovChain.absorption().
static func _solve_dense(
	lives: PackedInt32Array,
	weights: PackedFloat64Array,
	result: Result,
) -> void:
	var chain: Chain = build(lives, weights, MAX_STATES)
	if chain.matrix.is_empty():
		result.error = "no se pudo montar la cadena"
		return
	var analysis: MarkovChain.Absorption = MarkovChain.absorption(chain.matrix)
	if not analysis.valid:
		result.error = analysis.error
		return
	for target: int in analysis.absorbing:
		var winner: int = _find_winner(chain.states[target])
		if winner >= 0:
			result.probabilities[winner] += analysis.get_probability(0, target)
	result.valid = true
	result.state_count = chain.states.size()
	result.absorbing_count = analysis.absorbing.size()
	result.expected_kos = analysis.expected_steps[analysis.transient.find(0)]
	result.method = METHOD_FUNDAMENTAL


## Camino 2: analisis del primer paso, en orden creciente de codigo de estado (quitar una vida da
## siempre un codigo menor: cuando se llega a un estado, los que le siguen ya estan resueltos).
static func _solve_first_step(
	lives: PackedInt32Array,
	weights: PackedFloat64Array,
	result: Result,
) -> void:
	var players: int = lives.size()
	var radix: PackedInt32Array = PackedInt32Array()
	var total: int = 1
	for player: int in players:
		radix.append(total)
		total *= lives[player] + 1
	# wins[codigo * players + jugador] y steps[codigo].
	var wins: PackedFloat64Array = PackedFloat64Array()
	wins.resize(total * players)
	wins.fill(0.0)
	var steps: PackedFloat64Array = PackedFloat64Array()
	steps.resize(total)
	steps.fill(0.0)
	var state: PackedInt32Array = PackedInt32Array()
	state.resize(players)
	var reachable: int = 0
	var absorbing: int = 0
	for code: int in total:
		var rest: int = code
		var alive: int = 0
		var weight_total: float = 0.0
		for player: int in players:
			state[player] = rest % (lives[player] + 1)
			@warning_ignore("integer_division")
			rest = rest / (lives[player] + 1)
			if state[player] > 0:
				alive += 1
				weight_total += weights[player]
		if alive == 0:
			# No se alcanza nunca: el ultimo KO deja siempre a uno en pie.
			continue
		reachable += 1
		if alive == 1:
			absorbing += 1
			wins[code * players + _find_winner(state)] = 1.0
			continue
		var expected: float = 1.0
		for player: int in players:
			if state[player] <= 0:
				continue
			var share: float = weights[player] / weight_total
			var next: int = code - radix[player]
			expected += share * steps[next]
			for other: int in players:
				wins[code * players + other] += share * wins[next * players + other]
		steps[code] = expected
	var start: int = total - 1
	for player: int in players:
		result.probabilities[player] = wins[start * players + player]
	result.valid = true
	result.state_count = reachable
	result.absorbing_count = absorbing
	result.expected_kos = steps[start]
	result.method = METHOD_FIRST_STEP


static func _data_error(lives: PackedInt32Array, weights: PackedFloat64Array) -> String:
	if lives.is_empty():
		return "no hay jugadores"
	if weights.size() != lives.size():
		return "hay %d jugadores y %d pesos" % [lives.size(), weights.size()]
	for player: int in lives.size():
		if lives[player] < 0:
			return "el jugador %d tiene vidas negativas" % player
		if is_nan(weights[player]) or is_inf(weights[player]) or weights[player] <= 0.0:
			return "el peso del jugador %d no es positivo" % player
	return ""


static func _count_alive(state: PackedInt32Array) -> int:
	var alive: int = 0
	for value: int in state:
		if value > 0:
			alive += 1
	return alive


## El unico jugador con vidas de un estado absorbente, o -1.
static func _find_winner(state: PackedInt32Array) -> int:
	var winner: int = -1
	for player: int in state.size():
		if state[player] > 0:
			if winner >= 0:
				return -1
			winner = player
	return winner


## Un numero por estado: las vidas en base (vidas iniciales + 1) de cada jugador.
static func _encode(state: PackedInt32Array, start: PackedInt32Array) -> int:
	var code: int = 0
	var scale: int = 1
	for player: int in state.size():
		code += state[player] * scale
		scale *= start[player] + 1
	return code


class Result:
	var valid: bool = false
	var error: String = ""
	## Probabilidad de ganar de cada jugador (suma 1).
	var probabilities: PackedFloat64Array = PackedFloat64Array()
	## Probabilidad de que el siguiente KO lo sufra cada jugador.
	var next_ko: PackedFloat64Array = PackedFloat64Array()
	## KO que se espera que falten hasta que quede uno.
	var expected_kos: float = 0.0
	## Estados de la cadena que se alcanzan desde el actual, y cuantos de ellos son absorbentes.
	var state_count: int = 0
	var absorbing_count: int = 0
	## Por que camino se calculo (METHOD_*).
	var method: String = ""


class Chain:
	## Vidas de cada jugador en cada estado; el primero es el de partida.
	var states: Array[PackedInt32Array] = []
	var matrix: Array[PackedFloat64Array] = []
