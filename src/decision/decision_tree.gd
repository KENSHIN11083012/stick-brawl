class_name DecisionTree
extends RefCounted
## Arbol de decision: nodos de decision (cuadrados), de azar (circulos) y terminales (pagos), con
## evaluacion hacia atras (de las hojas a la raiz) y trayectoria optima. Funciones puras: los nodos
## son datos (TreeNode), no nodos de la escena.
##
## Como se monta (de las hojas a la raiz):
##   DecisionTree.terminal("vender", 90.0)
##   DecisionTree.chance("perforar", [hoja_petroleo, hoja_seco], [0.25, 0.75])
##   DecisionTree.decision("explotacion", [nodo_perforar, nodo_vender])
## La etiqueta de un nodo es el nombre de la RAMA que lleva a el desde su padre (la de la raiz, el
## nombre del arbol). `gains[i]` (opcional) es lo que se gana al tomar la rama i, ademas de lo que
## valga lo que cuelga de ella: un coste es una ganancia negativa (el sondeo cuesta 30 -> -30).
##
## evaluate(raiz) rellena en cada nodo:
##   terminal   value = su pago
##   azar       value = suma de P(rama) * (ganancia de la rama + valor del hijo)
##   decision   value = el mayor de (ganancia de la rama + valor del hijo); best = esa rama (la
##              primera si empatan) y ties = todas las empatadas
## y devuelve el valor de la raiz y la trayectoria optima: una linea por cada decision que se
## alcanza siguiendo siempre la mejor rama, "nodo -> rama elegida" (tras un nodo de azar se siguen
## todas sus ramas, porque no se elige cual ocurre).
##
## Errores controlados: `valid` = false y `error` con el motivo (un nodo sin ramas, probabilidades
## que no suman 1, tamanos que no casan). Nada escribe en el log.

enum Kind {
	DECISION,
	CHANCE,
	TERMINAL,
}

## Mas hondo que esto no es un arbol hecho a proposito: se corta (protege de un ciclo).
const MAX_DEPTH: int = 64


static func terminal(label: String, payoff: float) -> TreeNode:
	var node: TreeNode = TreeNode.new()
	node.kind = Kind.TERMINAL
	node.label = label
	node.payoff = payoff
	return node


static func decision(
	label: String,
	children: Array[TreeNode],
	gains: PackedFloat64Array = PackedFloat64Array(),
) -> TreeNode:
	var node: TreeNode = TreeNode.new()
	node.kind = Kind.DECISION
	node.label = label
	node.children = children
	node.gains = gains
	return node


static func chance(
	label: String,
	children: Array[TreeNode],
	probabilities: PackedFloat64Array,
	gains: PackedFloat64Array = PackedFloat64Array(),
) -> TreeNode:
	var node: TreeNode = TreeNode.new()
	node.kind = Kind.CHANCE
	node.label = label
	node.children = children
	node.probabilities = probabilities
	node.gains = gains
	return node


## Evaluacion hacia atras de todo el arbol que cuelga de `root`.
static func evaluate(root: TreeNode) -> Evaluation:
	var result: Evaluation = Evaluation.new()
	if root == null:
		result.error = "no hay arbol"
		return result
	result.error = _roll_back(root, 0)
	if not result.error.is_empty():
		return result
	result.valid = true
	result.value = root.value
	_collect_path(root, result.path, 0)
	return result


## El arbol en texto, una linea por nodo y sangrado por nivel, con el valor de cada nodo si ya se
## evaluo: "[D] explotacion = 100" / "(A) perforar = 100" / "petroleo p=0.25 -> 700". La rama
## elegida en cada decision lleva un asterisco.
static func describe(root: TreeNode) -> String:
	var lines: PackedStringArray = PackedStringArray()
	if root != null:
		_describe(root, lines, 0, "", false)
	return "\n".join(lines)


static func _roll_back(node: TreeNode, depth: int) -> String:
	if depth > MAX_DEPTH:
		return "el arbol tiene mas de %d niveles" % MAX_DEPTH
	node.best = -1
	node.ties = PackedInt32Array()
	if node.kind == Kind.TERMINAL:
		if is_nan(node.payoff) or is_inf(node.payoff):
			return "el pago de '%s' no es un numero" % node.label
		node.value = node.payoff
		return ""
	if node.children.is_empty():
		return "el nodo '%s' no tiene ramas" % node.label
	if not node.gains.is_empty() and node.gains.size() != node.children.size():
		return "el nodo '%s' tiene %d ramas y %d ganancias" % [
			node.label,
			node.children.size(),
			node.gains.size(),
		]
	if node.kind == Kind.CHANCE:
		var problem: String = MatrixMath.distribution_error(
			node.probabilities,
			node.children.size(),
		)
		if not problem.is_empty():
			return "nodo de azar '%s': %s" % [node.label, problem]
	var totals: PackedFloat64Array = PackedFloat64Array()
	for index: int in node.children.size():
		var child: TreeNode = node.children[index]
		if child == null:
			return "el nodo '%s' tiene una rama vacia" % node.label
		var problem: String = _roll_back(child, depth + 1)
		if not problem.is_empty():
			return problem
		var gain: float = 0.0 if node.gains.is_empty() else node.gains[index]
		totals.append(gain + child.value)
	if node.kind == Kind.CHANCE:
		node.value = MatrixMath.dot(node.probabilities, totals)
	else:
		node.best = MatrixMath.argmax(totals)
		node.value = totals[node.best]
		node.ties = MatrixMath.indices_equal_to(totals, node.value)
	return ""


static func _collect_path(node: TreeNode, path: PackedStringArray, depth: int) -> void:
	if depth > MAX_DEPTH or node.kind == Kind.TERMINAL:
		return
	if node.kind == Kind.DECISION:
		var chosen: TreeNode = node.children[node.best]
		path.append("%s -> %s" % [node.label, chosen.label])
		_collect_path(chosen, path, depth + 1)
		return
	for index: int in node.children.size():
		# Una rama que no puede ocurrir no forma parte de la trayectoria.
		if node.probabilities[index] > 0.0:
			_collect_path(node.children[index], path, depth + 1)


static func _describe(
	node: TreeNode,
	lines: PackedStringArray,
	depth: int,
	prefix: String,
	chosen: bool,
) -> void:
	if depth > MAX_DEPTH:
		return
	var indent: String = "  ".repeat(depth)
	var mark: String = "* " if chosen else ""
	match node.kind:
		Kind.TERMINAL:
			lines.append(
				"%s%s%s%s -> %s" % [indent, mark, prefix, node.label, _number(node.payoff)]
			)
		Kind.DECISION:
			lines.append(
				"%s%s%s[D] %s = %s" % [indent, mark, prefix, node.label, _number(node.value)]
			)
		Kind.CHANCE:
			lines.append(
				"%s%s%s(A) %s = %s" % [indent, mark, prefix, node.label, _number(node.value)]
			)
	for index: int in node.children.size():
		var child: TreeNode = node.children[index]
		if child == null:
			continue
		var child_prefix: String = ""
		if node.kind == Kind.CHANCE and index < node.probabilities.size():
			child_prefix = "p=%s " % _number(node.probabilities[index])
		_describe(
			child,
			lines,
			depth + 1,
			child_prefix,
			node.kind == Kind.DECISION and index == node.best,
		)


static func _number(value: float) -> String:
	return String.num(value, 3)


class TreeNode:
	var kind: DecisionTree.Kind = DecisionTree.Kind.TERMINAL
	## Nombre de la rama que lleva a este nodo (en la raiz, el nombre del arbol).
	var label: String = ""
	## Solo terminal: el pago.
	var payoff: float = 0.0
	var children: Array[TreeNode] = []
	## Solo azar: P(cada rama). Suma 1.
	var probabilities: PackedFloat64Array = PackedFloat64Array()
	## Ganancia (o coste, en negativo) de tomar cada rama. Vacio = ninguna.
	var gains: PackedFloat64Array = PackedFloat64Array()
	## Lo que rellena evaluate(): valor del nodo, mejor rama (decision) y ramas empatadas.
	var value: float = 0.0
	var best: int = -1
	var ties: PackedInt32Array = PackedInt32Array()


class Evaluation:
	var valid: bool = false
	var error: String = ""
	## Valor esperado de la raiz siguiendo la politica optima.
	var value: float = 0.0
	## Trayectoria optima: "nodo de decision -> rama elegida", en el orden en que se alcanzan.
	var path: PackedStringArray = PackedStringArray()
