class_name BayesPosterior
extends RefCounted
## Probabilidades a posteriori (teorema de Bayes) y arbol de probabilidad. Funciones puras.
##
## Datos:
##   prior[s]          P(estado s), a priori. Suma 1.
##   likelihood[s][f]  P(hallazgo f | estado s): una fila por estado, que suma 1.
## Resultado (arbol de probabilidad, de la raiz a las hojas: estado -> hallazgo):
##   joint[s][f]       P(estado s y hallazgo f) = prior[s] * likelihood[s][f]
##   marginal[f]       P(hallazgo f) = suma en s de joint[s][f]
##   posterior[f][s]   P(estado s | hallazgo f) = joint[s][f] / marginal[f]
## Un hallazgo imposible (marginal 0) no tiene a posteriori: su fila se rellena con el a priori y
## su indice queda en `impossible_findings`.
##
## Errores controlados: `valid` = false y `error` con el motivo (probabilidades que no suman 1,
## tamanos que no casan). Nada escribe en el log.


## Arbol de probabilidad completo: conjuntas, marginales de cada hallazgo y a posteriori.
static func compute(prior: PackedFloat64Array, likelihood: Array[PackedFloat64Array]) -> Result:
	var result: Result = Result.new()
	var problem: String = MatrixMath.distribution_error(prior)
	if not problem.is_empty():
		result.error = "a priori: %s" % problem
		return result
	problem = MatrixMath.shape_error(likelihood)
	if not problem.is_empty():
		result.error = "verosimilitudes: %s" % problem
		return result
	if likelihood.size() != prior.size():
		result.error = "hay %d estados a priori y %d filas de verosimilitudes" % [
			prior.size(),
			likelihood.size(),
		]
		return result
	for state: int in likelihood.size():
		problem = MatrixMath.distribution_error(likelihood[state])
		if not problem.is_empty():
			result.error = "verosimilitudes del estado %d: %s" % [state, problem]
			return result
	var states: int = prior.size()
	var findings: int = likelihood[0].size()
	result.joint = MatrixMath.make(states, findings)
	result.marginal.resize(findings)
	result.marginal.fill(0.0)
	for state: int in states:
		for finding: int in findings:
			var both: float = prior[state] * likelihood[state][finding]
			result.joint[state][finding] = both
			result.marginal[finding] += both
	result.posterior = MatrixMath.make(findings, states)
	for finding: int in findings:
		if result.marginal[finding] <= 0.0:
			result.impossible_findings.append(finding)
			result.posterior[finding] = prior.duplicate()
			continue
		for state: int in states:
			result.posterior[finding][state] = result.joint[state][finding] / result.marginal[
				finding
			]
	result.valid = true
	return result


## A posteriori para UN hallazgo ya observado. `finding_likelihood[s]` = P(ese hallazgo | estado s)
## (no tiene que sumar 1: son verosimilitudes de estados distintos). Vacio si los datos no valen o
## si el hallazgo es imposible con ese a priori.
static func update(
	prior: PackedFloat64Array,
	finding_likelihood: PackedFloat64Array,
) -> PackedFloat64Array:
	var result: PackedFloat64Array = PackedFloat64Array()
	if not MatrixMath.distribution_error(prior, finding_likelihood.size()).is_empty():
		return result
	var total: float = 0.0
	for state: int in prior.size():
		var chance: float = finding_likelihood[state]
		if is_nan(chance) or chance < 0.0 or chance > 1.0 + MatrixMath.PROBABILITY_TOLERANCE:
			return result
		total += prior[state] * chance
	if total <= 0.0:
		return result
	result.resize(prior.size())
	for state: int in prior.size():
		result[state] = prior[state] * finding_likelihood[state] / total
	return result


class Result:
	var valid: bool = false
	var error: String = ""
	## joint[estado][hallazgo].
	var joint: Array[PackedFloat64Array] = []
	## marginal[hallazgo].
	var marginal: PackedFloat64Array = PackedFloat64Array()
	## posterior[hallazgo][estado].
	var posterior: Array[PackedFloat64Array] = []
	## Hallazgos con probabilidad 0: su a posteriori no esta definida.
	var impossible_findings: PackedInt32Array = PackedInt32Array()
