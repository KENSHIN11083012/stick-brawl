class_name ZeroSumGame
extends RefCounted
## Juego de dos personas y suma cero con matriz de pagos pequena. `payoffs[f][c]` es lo que GANA el
## jugador de las filas (y pierde el de las columnas) cuando el primero juega la estrategia `f` y el
## segundo la `c`. El de las filas maximiza; el de las columnas minimiza. Funciones puras.
##
##   eliminate_dominated()   estrategias dominadas, eliminadas una a una hasta que no queda ninguna
##   find_saddle()           punto de silla: estrategias puras optimas (maximin = minimax)
##   solve_2x2()             estrategia mixta optima de un juego 2 x 2, con la formula cerrada
##   solve()                 solucion general de un juego m x n pequeno: mezclas optimas y valor
##   expected_payoff()       pago esperado con dos mezclas cualesquiera (x A y)
##   row_guarantee() / col_guarantee()   lo que asegura una mezcla contra la mejor respuesta
##
## Como resuelve solve() un juego m x n (y por que asi):
##   1. Si hay punto de silla, esa es la solucion (estrategias puras).
##   2. Si no, enumera las submatrices cuadradas (teorema de Shapley y Snow, 1950: todo juego
##      matricial tiene una solucion optima "basica" apoyada en una submatriz cuadrada M no singular
##      con   v = 1 / (1' M^-1 1),   x = v * 1' M^-1,   y = v * M^-1 1).  Para cada submatriz resuelve
##      esos dos sistemas lineales, descarta las que dan probabilidades negativas y se queda con la
##      primera que cumple la condicion de optimalidad en el juego ENTERO:
##          min_c (x A)_c >= v   y   max_f (A y)_f <= v
##      Esa condicion es el certificado: si x asegura al menos v y y no deja pasar de v, v es el
##      valor del juego y las dos mezclas son optimas (teorema minimax). Antes se suma una constante
##      a todos los pagos para que el valor sea positivo (no cambia las mezclas) y al final se resta.
##   Es exacto salvo redondeo, no necesita un resolvedor de programacion lineal y con matrices
##   pequenas es inmediato: un juego 3 x 3 tiene 19 submatrices cuadradas y uno 4 x 4, 69. Por eso
##   se limita a MAX_STRATEGIES estrategias por jugador. En un 2 x 2 sin punto de silla la unica
##   submatriz que vale es la propia matriz y el resultado coincide con solve_2x2().
##
## Errores controlados: `valid` = false y `error` con el motivo. Nada escribe en el log.

## Con mas estrategias por jugador la enumeracion deja de ser inmediata (6 x 6: 923 submatrices).
const MAX_STRATEGIES: int = 6
## Holgura del certificado de optimalidad y de los signos.
const TOLERANCE: float = 1.0e-7


## Punto de silla: una casilla que es a la vez el minimo de su fila y el maximo de su columna.
## Existe si y solo si el maximin de las filas es igual al minimax de las columnas.
static func find_saddle(payoffs: Array[PackedFloat64Array]) -> Saddle:
	var result: Saddle = Saddle.new()
	result.error = MatrixMath.shape_error(payoffs)
	if not result.error.is_empty():
		return result
	result.valid = true
	for row: PackedFloat64Array in payoffs:
		result.row_minima.append(_min(row))
	result.col_maxima = _column_maxima(payoffs)
	result.maximin_row = MatrixMath.argmax(result.row_minima)
	result.minimax_col = MatrixMath.argmin(result.col_maxima)
	result.maximin = result.row_minima[result.maximin_row]
	result.minimax = result.col_maxima[result.minimax_col]
	result.exists = absf(result.maximin - result.minimax) <= MatrixMath.EPSILON
	if not result.exists:
		return result
	result.value = result.maximin
	for row: int in payoffs.size():
		for col: int in payoffs[row].size():
			var value: float = payoffs[row][col]
			if (
				absf(value - result.row_minima[row]) <= MatrixMath.EPSILON
				and absf(value - result.col_maxima[col]) <= MatrixMath.EPSILON
				and absf(value - result.value) <= MatrixMath.EPSILON
			):
				result.points.append(Vector2i(row, col))
	return result


## Elimina estrategias dominadas hasta que no queda ninguna. Una fila esta dominada por otra que
## paga al menos lo mismo en todas las columnas; una columna, por otra que paga como mucho lo mismo
## en todas las filas (el de las columnas quiere pagar poco). `strict` = true exige que sea mejor en
## TODAS (dominacion estricta); false acepta igualdades con al menos una mejora (debil). Dos
## estrategias identicas no se dominan. En cada pasada se quita una sola (primero filas) y se
## vuelve a mirar: quitar una fila puede dejar dominada a una columna que antes no lo estaba.
static func eliminate_dominated(
	payoffs: Array[PackedFloat64Array],
	strict: bool = true,
) -> Reduction:
	var result: Reduction = Reduction.new()
	result.error = MatrixMath.shape_error(payoffs)
	if not result.error.is_empty():
		return result
	result.valid = true
	for row: int in payoffs.size():
		result.rows.append(row)
	for col: int in payoffs[0].size():
		result.cols.append(col)
	var changed: bool = true
	while changed:
		changed = false
		var found: Vector2i = _find_dominated_row(payoffs, result.rows, result.cols, strict)
		if found.x >= 0:
			result.steps.append("fila %d dominada por fila %d" % [found.x, found.y])
			result.removed_rows.append(found.x)
			result.rows.remove_at(result.rows.find(found.x))
			changed = true
			continue
		found = _find_dominated_col(payoffs, result.rows, result.cols, strict)
		if found.x >= 0:
			result.steps.append("columna %d dominada por columna %d" % [found.x, found.y])
			result.removed_cols.append(found.x)
			result.cols.remove_at(result.cols.find(found.x))
			changed = true
	result.matrix = _submatrix(payoffs, result.rows, result.cols)
	return result


## Juego 2 x 2 [[a, b], [c, d]]. Con punto de silla, estrategias puras. Sin el, las mezclas que
## dejan al rival indiferente entre sus dos estrategias:
##   D = a - b - c + d     p(fila 0) = (d - c) / D     q(columna 0) = (d - b) / D
##   valor = (a d - b c) / D
static func solve_2x2(payoffs: Array[PackedFloat64Array]) -> Solution:
	var problem: String = MatrixMath.shape_error(payoffs)
	if problem.is_empty() and (payoffs.size() != 2 or payoffs[0].size() != 2):
		problem = "la matriz no es 2 x 2"
	if not problem.is_empty():
		return _fail(problem)
	var saddle: Saddle = find_saddle(payoffs)
	if saddle.exists:
		return _pure_solution(payoffs, saddle)
	var a: float = payoffs[0][0]
	var b: float = payoffs[0][1]
	var c: float = payoffs[1][0]
	var d: float = payoffs[1][1]
	var denominator: float = a - b - c + d
	var solution: Solution = Solution.new()
	solution.valid = true
	solution.method = "formula 2 x 2"
	var p: float = (d - c) / denominator
	var q: float = (d - b) / denominator
	solution.row_strategy = PackedFloat64Array([p, 1.0 - p])
	solution.col_strategy = PackedFloat64Array([q, 1.0 - q])
	solution.value = (a * d - b * c) / denominator
	return solution


## Solucion de un juego m x n pequeno: ver la cabecera.
static func solve(payoffs: Array[PackedFloat64Array]) -> Solution:
	var problem: String = MatrixMath.shape_error(payoffs)
	if not problem.is_empty():
		return _fail(problem)
	var row_total: int = payoffs.size()
	var col_total: int = payoffs[0].size()
	if row_total > MAX_STRATEGIES or col_total > MAX_STRATEGIES:
		return _fail(
			"el juego es de %d x %d y el maximo es %d" % [row_total, col_total, MAX_STRATEGIES]
		)
	var saddle: Saddle = find_saddle(payoffs)
	if saddle.exists:
		return _pure_solution(payoffs, saddle)
	# Con todos los pagos positivos el valor es positivo y las formulas de Shapley-Snow valen.
	var lowest: float = INF
	for row: PackedFloat64Array in payoffs:
		lowest = minf(lowest, _min(row))
	var shift: float = 1.0 - lowest if lowest < 1.0 else 0.0
	var shifted: Array[PackedFloat64Array] = MatrixMath.copy(payoffs)
	for row: int in row_total:
		for col: int in col_total:
			shifted[row][col] += shift
	var row_sets: Array[PackedInt32Array] = _subsets_by_size(row_total)
	var col_sets: Array[PackedInt32Array] = _subsets_by_size(col_total)
	for rows: PackedInt32Array in row_sets:
		for cols: PackedInt32Array in col_sets:
			if rows.size() != cols.size() or rows.size() < 2:
				# Las de 1 x 1 son puntos de silla, ya descartados.
				continue
			var solution: Solution = _try_kernel(shifted, rows, cols)
			if solution != null:
				solution.value -= shift
				return solution
	return _fail("no se encontro solucion (no deberia ocurrir)")


## Pago esperado del jugador de las filas con las mezclas `row_mix` y `col_mix` (x A y). NAN si
## los tamanos no casan.
static func expected_payoff(
	payoffs: Array[PackedFloat64Array],
	row_mix: PackedFloat64Array,
	col_mix: PackedFloat64Array,
) -> float:
	var by_col: PackedFloat64Array = MatrixMath.vector_mul(row_mix, payoffs)
	if by_col.is_empty() or by_col.size() != col_mix.size():
		return NAN
	return MatrixMath.dot(by_col, col_mix)


## Lo que la mezcla `row_mix` asegura al jugador de las filas juegue lo que juegue el otro: el peor
## de sus pagos esperados columna a columna. NAN si los tamanos no casan.
static func row_guarantee(payoffs: Array[PackedFloat64Array], row_mix: PackedFloat64Array) -> float:
	var by_col: PackedFloat64Array = MatrixMath.vector_mul(row_mix, payoffs)
	return NAN if by_col.is_empty() else _min(by_col)


## Lo mas que la mezcla `col_mix` deja ganar al jugador de las filas. NAN si los tamanos no casan.
static func col_guarantee(payoffs: Array[PackedFloat64Array], col_mix: PackedFloat64Array) -> float:
	var by_row: PackedFloat64Array = MatrixMath.mul_vector(payoffs, col_mix)
	return NAN if by_row.is_empty() else _max(by_row)


## Intenta la submatriz (rows x cols) de `game` (pagos ya positivos). Devuelve la solucion si sus
## mezclas son probabilidades y pasan el certificado de optimalidad en el juego entero; si no, null.
static func _try_kernel(
	game: Array[PackedFloat64Array],
	rows: PackedInt32Array,
	cols: PackedInt32Array,
) -> Solution:
	var kernel: Array[PackedFloat64Array] = _submatrix(game, rows, cols)
	var ones: PackedFloat64Array = PackedFloat64Array()
	ones.resize(rows.size())
	ones.fill(1.0)
	# M y' = 1 (mezcla de las columnas) y M' x' = 1 (mezcla de las filas), sin normalizar.
	var col_raw: PackedFloat64Array = MatrixMath.solve(kernel, ones)
	var row_raw: PackedFloat64Array = MatrixMath.solve(MatrixMath.transpose(kernel), ones)
	if col_raw.is_empty() or row_raw.is_empty():
		return null
	var total: float = MatrixMath.sum(col_raw)
	if total <= MatrixMath.SINGULAR_EPSILON:
		return null
	var value: float = 1.0 / total
	var solution: Solution = Solution.new()
	solution.row_strategy.resize(game.size())
	solution.row_strategy.fill(0.0)
	solution.col_strategy.resize(game[0].size())
	solution.col_strategy.fill(0.0)
	for index: int in rows.size():
		var row_share: float = row_raw[index] * value
		var col_share: float = col_raw[index] * value
		if row_share < -TOLERANCE or col_share < -TOLERANCE:
			return null
		solution.row_strategy[rows[index]] = maxf(row_share, 0.0)
		solution.col_strategy[cols[index]] = maxf(col_share, 0.0)
	_normalize(solution.row_strategy)
	_normalize(solution.col_strategy)
	# Certificado: x asegura al menos v y y no deja pasar de v, en el juego entero.
	var scale: float = maxf(1.0, absf(value))
	if row_guarantee(game, solution.row_strategy) < value - TOLERANCE * scale:
		return null
	if col_guarantee(game, solution.col_strategy) > value + TOLERANCE * scale:
		return null
	solution.valid = true
	solution.value = value
	solution.method = "submatriz %d x %d (Shapley-Snow)" % [rows.size(), rows.size()]
	solution.support_rows = rows
	solution.support_cols = cols
	return solution


static func _pure_solution(payoffs: Array[PackedFloat64Array], saddle: Saddle) -> Solution:
	var solution: Solution = Solution.new()
	solution.valid = true
	solution.pure = true
	solution.method = "punto de silla"
	solution.value = saddle.value
	solution.row_strategy.resize(payoffs.size())
	solution.row_strategy.fill(0.0)
	solution.col_strategy.resize(payoffs[0].size())
	solution.col_strategy.fill(0.0)
	var point: Vector2i = saddle.points[0]
	solution.row_strategy[point.x] = 1.0
	solution.col_strategy[point.y] = 1.0
	solution.support_rows = PackedInt32Array([point.x])
	solution.support_cols = PackedInt32Array([point.y])
	return solution


static func _fail(problem: String) -> Solution:
	var solution: Solution = Solution.new()
	solution.error = problem
	return solution


## (fila dominada, fila que la domina) entre las que quedan, o (-1, -1).
static func _find_dominated_row(
	payoffs: Array[PackedFloat64Array],
	rows: PackedInt32Array,
	cols: PackedInt32Array,
	strict: bool,
) -> Vector2i:
	for weak: int in rows:
		for strong: int in rows:
			if weak == strong:
				continue
			var all_better: bool = true
			var some_better: bool = false
			for col: int in cols:
				var gap: float = payoffs[strong][col] - payoffs[weak][col]
				if gap > MatrixMath.EPSILON:
					some_better = true
				elif gap < -MatrixMath.EPSILON or strict:
					all_better = false
					break
			if all_better and some_better:
				return Vector2i(weak, strong)
	return Vector2i(-1, -1)


## (columna dominada, columna que la domina) entre las que quedan, o (-1, -1).
static func _find_dominated_col(
	payoffs: Array[PackedFloat64Array],
	rows: PackedInt32Array,
	cols: PackedInt32Array,
	strict: bool,
) -> Vector2i:
	for weak: int in cols:
		for strong: int in cols:
			if weak == strong:
				continue
			var all_better: bool = true
			var some_better: bool = false
			for row: int in rows:
				# Mejor para el de las columnas = paga menos.
				var gap: float = payoffs[row][weak] - payoffs[row][strong]
				if gap > MatrixMath.EPSILON:
					some_better = true
				elif gap < -MatrixMath.EPSILON or strict:
					all_better = false
					break
			if all_better and some_better:
				return Vector2i(weak, strong)
	return Vector2i(-1, -1)


static func _submatrix(
	payoffs: Array[PackedFloat64Array],
	rows: PackedInt32Array,
	cols: PackedInt32Array,
) -> Array[PackedFloat64Array]:
	var result: Array[PackedFloat64Array] = []
	for row: int in rows:
		var line: PackedFloat64Array = PackedFloat64Array()
		for col: int in cols:
			line.append(payoffs[row][col])
		result.append(line)
	return result


## Todos los subconjuntos no vacios de {0 .. count-1}, de menor a mayor tamano.
static func _subsets_by_size(count: int) -> Array[PackedInt32Array]:
	var result: Array[PackedInt32Array] = []
	for size: int in range(1, count + 1):
		for mask: int in range(1, 1 << count):
			var members: PackedInt32Array = PackedInt32Array()
			for index: int in count:
				if mask & (1 << index) != 0:
					members.append(index)
			if members.size() == size:
				result.append(members)
	return result


## Reparte el redondeo: que la mezcla sume 1 exacto.
static func _normalize(mix: PackedFloat64Array) -> void:
	var total: float = MatrixMath.sum(mix)
	if total <= 0.0:
		return
	for index: int in mix.size():
		mix[index] /= total


static func _column_maxima(payoffs: Array[PackedFloat64Array]) -> PackedFloat64Array:
	var best: PackedFloat64Array = payoffs[0].duplicate()
	for row: PackedFloat64Array in payoffs:
		for col: int in row.size():
			best[col] = maxf(best[col], row[col])
	return best


static func _min(values: PackedFloat64Array) -> float:
	var result: float = values[0]
	for value: float in values:
		result = minf(result, value)
	return result


static func _max(values: PackedFloat64Array) -> float:
	var result: float = values[0]
	for value: float in values:
		result = maxf(result, value)
	return result


class Saddle:
	var valid: bool = false
	var error: String = ""
	## Hay punto de silla (estrategias puras optimas).
	var exists: bool = false
	## Valor del juego si hay punto de silla.
	var value: float = 0.0
	## Las casillas (fila, columna) que son punto de silla.
	var points: Array[Vector2i] = []
	## Minimo de cada fila y maximo de cada columna.
	var row_minima: PackedFloat64Array = PackedFloat64Array()
	var col_maxima: PackedFloat64Array = PackedFloat64Array()
	## Valor maximin (lo que se asegura el de las filas con una estrategia pura) y su fila; valor
	## minimax (lo que como mucho pierde el de las columnas con una pura) y su columna.
	var maximin: float = 0.0
	var maximin_row: int = -1
	var minimax: float = 0.0
	var minimax_col: int = -1


class Reduction:
	var valid: bool = false
	var error: String = ""
	## Filas y columnas que quedan (indices de la matriz original, en orden).
	var rows: PackedInt32Array = PackedInt32Array()
	var cols: PackedInt32Array = PackedInt32Array()
	## Las eliminadas, en el orden en que se quitaron.
	var removed_rows: PackedInt32Array = PackedInt32Array()
	var removed_cols: PackedInt32Array = PackedInt32Array()
	## Cada eliminacion en texto: "fila 2 dominada por fila 0".
	var steps: PackedStringArray = PackedStringArray()
	## La matriz que queda.
	var matrix: Array[PackedFloat64Array] = []


class Solution:
	var valid: bool = false
	var error: String = ""
	## Valor del juego (lo que gana de media el de las filas si los dos juegan bien).
	var value: float = 0.0
	## Mezcla optima de cada jugador: una probabilidad por estrategia de la matriz original.
	var row_strategy: PackedFloat64Array = PackedFloat64Array()
	var col_strategy: PackedFloat64Array = PackedFloat64Array()
	## La solucion es de estrategias puras (punto de silla).
	var pure: bool = false
	## Como se obtuvo: "punto de silla", "formula 2 x 2" o "submatriz k x k (Shapley-Snow)".
	var method: String = ""
	## Estrategias que entran en la mezcla (las de la submatriz).
	var support_rows: PackedInt32Array = PackedInt32Array()
	var support_cols: PackedInt32Array = PackedInt32Array()
