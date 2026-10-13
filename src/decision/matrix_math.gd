class_name MatrixMath
extends RefCounted
## Algebra minima para la biblioteca de decision (src/decision/). Funciones puras: sin nodos, sin
## estado y sin azar. Una matriz es una lista de filas (Array[PackedFloat64Array]); un vector, un
## PackedFloat64Array. Los numeros son de 64 bits.
##
## Errores controlados: ninguna funcion escribe en el log ni se cae. Las que pueden fallar devuelven
## una matriz o un vector VACIO (dimensiones que no casan, sistema singular), o un texto con el
## motivo ("" = todo bien) en las que comprueban datos (shape_error, distribution_error).

## Por debajo de esto un pivote se da por cero (sistema singular).
const SINGULAR_EPSILON: float = 1.0e-12
## Holgura al comparar dos puntuaciones (empates) y al comprobar signos.
const EPSILON: float = 1.0e-9
## Lo que puede desviarse de 1 la suma de una distribucion de probabilidad.
const PROBABILITY_TOLERANCE: float = 1.0e-6


## Matriz de `row_count` x `col_count` rellena con `fill`.
static func make(row_count: int, col_count: int, fill: float = 0.0) -> Array[PackedFloat64Array]:
	var result: Array[PackedFloat64Array] = []
	for _row: int in maxi(row_count, 0):
		var line: PackedFloat64Array = PackedFloat64Array()
		line.resize(maxi(col_count, 0))
		line.fill(fill)
		result.append(line)
	return result


## Matriz a partir de una lista de listas de numeros: from_rows([[1, 2], [3, 4]]).
static func from_rows(rows: Array) -> Array[PackedFloat64Array]:
	var result: Array[PackedFloat64Array] = []
	for row: Array in rows:
		var line: PackedFloat64Array = PackedFloat64Array()
		for item: Variant in row:
			var number: float = item
			line.append(number)
		result.append(line)
	return result


static func copy(matrix: Array[PackedFloat64Array]) -> Array[PackedFloat64Array]:
	var result: Array[PackedFloat64Array] = []
	for row: PackedFloat64Array in matrix:
		result.append(row.duplicate())
	return result


static func identity(size: int) -> Array[PackedFloat64Array]:
	var result: Array[PackedFloat64Array] = make(size, size)
	for index: int in size:
		result[index][index] = 1.0
	return result


static func row_count(matrix: Array[PackedFloat64Array]) -> int:
	return matrix.size()


static func col_count(matrix: Array[PackedFloat64Array]) -> int:
	return 0 if matrix.is_empty() else matrix[0].size()


## Por que `matrix` no vale como matriz ("" si vale): vacia, con filas de distinto largo o con
## numeros que no son finitos.
static func shape_error(matrix: Array[PackedFloat64Array]) -> String:
	if matrix.is_empty() or matrix[0].is_empty():
		return "la matriz esta vacia"
	var width: int = matrix[0].size()
	for index: int in matrix.size():
		if matrix[index].size() != width:
			return "la fila %d tiene %d columnas y la primera %d" % [
				index,
				matrix[index].size(),
				width,
			]
		for value: float in matrix[index]:
			if is_nan(value) or is_inf(value):
				return "la fila %d tiene un numero que no es finito" % index
	return ""


## Por que `probabilities` no es una distribucion ("" si lo es): tamano distinto de `size` (si se
## pide), algun valor negativo o no finito, o suma distinta de 1 (con PROBABILITY_TOLERANCE).
static func distribution_error(probabilities: PackedFloat64Array, size: int = -1) -> String:
	if probabilities.is_empty():
		return "no hay probabilidades"
	if size >= 0 and probabilities.size() != size:
		return "hay %d probabilidades y hacen falta %d" % [probabilities.size(), size]
	var total: float = 0.0
	for value: float in probabilities:
		if is_nan(value) or is_inf(value):
			return "hay una probabilidad que no es un numero"
		if value < -EPSILON:
			return "hay una probabilidad negativa (%s)" % value
		total += value
	if absf(total - 1.0) > PROBABILITY_TOLERANCE:
		return "las probabilidades suman %s y deben sumar 1" % String.num(total, 6)
	return ""


static func transpose(matrix: Array[PackedFloat64Array]) -> Array[PackedFloat64Array]:
	var result: Array[PackedFloat64Array] = make(col_count(matrix), row_count(matrix))
	for row: int in row_count(matrix):
		for col: int in col_count(matrix):
			result[col][row] = matrix[row][col]
	return result


## A x B. Vacia si las columnas de A no son las filas de B.
static func multiply(
	a: Array[PackedFloat64Array],
	b: Array[PackedFloat64Array],
) -> Array[PackedFloat64Array]:
	if not shape_error(a).is_empty() or not shape_error(b).is_empty():
		return []
	if col_count(a) != row_count(b):
		return []
	var result: Array[PackedFloat64Array] = make(row_count(a), col_count(b))
	for row: int in row_count(a):
		for inner: int in col_count(a):
			var factor: float = a[row][inner]
			if factor == 0.0:
				continue
			for col: int in col_count(b):
				result[row][col] += factor * b[inner][col]
	return result


## A elevada a `exponent` (>= 0; A^0 = identidad), por cuadrados sucesivos. Vacia si A no es
## cuadrada o el exponente es negativo.
static func power(matrix: Array[PackedFloat64Array], exponent: int) -> Array[PackedFloat64Array]:
	if not shape_error(matrix).is_empty() or row_count(matrix) != col_count(matrix) or exponent < 0:
		return []
	var result: Array[PackedFloat64Array] = identity(row_count(matrix))
	var base: Array[PackedFloat64Array] = copy(matrix)
	var left: int = exponent
	while left > 0:
		if left & 1 == 1:
			result = multiply(result, base)
		left >>= 1
		if left > 0:
			base = multiply(base, base)
	return result


## A x v (v como columna). Vacio si no casan.
static func mul_vector(
	matrix: Array[PackedFloat64Array],
	vector: PackedFloat64Array,
) -> PackedFloat64Array:
	var result: PackedFloat64Array = PackedFloat64Array()
	if not shape_error(matrix).is_empty() or col_count(matrix) != vector.size():
		return result
	result.resize(row_count(matrix))
	for row: int in row_count(matrix):
		result[row] = dot(matrix[row], vector)
	return result


## v x A (v como fila). Vacio si no casan.
static func vector_mul(
	vector: PackedFloat64Array,
	matrix: Array[PackedFloat64Array],
) -> PackedFloat64Array:
	var result: PackedFloat64Array = PackedFloat64Array()
	if not shape_error(matrix).is_empty() or row_count(matrix) != vector.size():
		return result
	result.resize(col_count(matrix))
	result.fill(0.0)
	for row: int in row_count(matrix):
		var factor: float = vector[row]
		if factor == 0.0:
			continue
		for col: int in col_count(matrix):
			result[col] += factor * matrix[row][col]
	return result


## Producto escalar. 0 si los tamanos no casan.
static func dot(a: PackedFloat64Array, b: PackedFloat64Array) -> float:
	if a.size() != b.size():
		return 0.0
	var total: float = 0.0
	for index: int in a.size():
		total += a[index] * b[index]
	return total


static func sum(vector: PackedFloat64Array) -> float:
	var total: float = 0.0
	for value: float in vector:
		total += value
	return total


## Resuelve A x = b por eliminacion de Gauss con pivote parcial. Vacio si A no es cuadrada, b no
## casa o el sistema es singular.
static func solve(
	matrix: Array[PackedFloat64Array],
	right: PackedFloat64Array,
) -> PackedFloat64Array:
	var size: int = row_count(matrix)
	if not shape_error(matrix).is_empty() or col_count(matrix) != size or right.size() != size:
		return PackedFloat64Array()
	var work: Array[PackedFloat64Array] = copy(matrix)
	var values: PackedFloat64Array = right.duplicate()
	for col: int in size:
		var pivot: int = col
		for row: int in range(col + 1, size):
			if absf(work[row][col]) > absf(work[pivot][col]):
				pivot = row
		if absf(work[pivot][col]) < SINGULAR_EPSILON:
			return PackedFloat64Array()
		if pivot != col:
			var swap_row: PackedFloat64Array = work[col]
			work[col] = work[pivot]
			work[pivot] = swap_row
			var swap_value: float = values[col]
			values[col] = values[pivot]
			values[pivot] = swap_value
		for row: int in range(col + 1, size):
			var factor: float = work[row][col] / work[col][col]
			if factor == 0.0:
				continue
			for inner: int in range(col, size):
				work[row][inner] -= factor * work[col][inner]
			values[row] -= factor * values[col]
	var result: PackedFloat64Array = PackedFloat64Array()
	result.resize(size)
	for row: int in range(size - 1, -1, -1):
		var total: float = values[row]
		for inner: int in range(row + 1, size):
			total -= work[row][inner] * result[inner]
		result[row] = total / work[row][row]
	return result


## Inversa de A por Gauss-Jordan con pivote parcial (se reduce [A | I] hasta dejar [I | A^-1]).
## Vacia si A no es cuadrada o es singular.
static func inverse(matrix: Array[PackedFloat64Array]) -> Array[PackedFloat64Array]:
	var size: int = row_count(matrix)
	if not shape_error(matrix).is_empty() or col_count(matrix) != size:
		return []
	var work: Array[PackedFloat64Array] = copy(matrix)
	var result: Array[PackedFloat64Array] = identity(size)
	for col: int in size:
		var pivot: int = col
		for row: int in range(col + 1, size):
			if absf(work[row][col]) > absf(work[pivot][col]):
				pivot = row
		if absf(work[pivot][col]) < SINGULAR_EPSILON:
			return []
		if pivot != col:
			var swap_work: PackedFloat64Array = work[col]
			work[col] = work[pivot]
			work[pivot] = swap_work
			var swap_result: PackedFloat64Array = result[col]
			result[col] = result[pivot]
			result[pivot] = swap_result
		var scale: float = 1.0 / work[col][col]
		for inner: int in size:
			work[col][inner] *= scale
			result[col][inner] *= scale
		for row: int in size:
			if row == col:
				continue
			var factor: float = work[row][col]
			if factor == 0.0:
				continue
			for inner: int in size:
				work[row][inner] -= factor * work[col][inner]
				result[row][inner] -= factor * result[col][inner]
	return result


## Indice del mayor valor (el primero si hay empate); -1 si el vector esta vacio.
static func argmax(vector: PackedFloat64Array) -> int:
	var best: int = -1
	for index: int in vector.size():
		if best < 0 or vector[index] > vector[best] + EPSILON:
			best = index
	return best


## Indice del menor valor (el primero si hay empate); -1 si el vector esta vacio.
static func argmin(vector: PackedFloat64Array) -> int:
	var best: int = -1
	for index: int in vector.size():
		if best < 0 or vector[index] < vector[best] - EPSILON:
			best = index
	return best


## Todos los indices cuyo valor iguala a `target` (con EPSILON): los empatados.
static func indices_equal_to(vector: PackedFloat64Array, target: float) -> PackedInt32Array:
	var result: PackedInt32Array = PackedInt32Array()
	for index: int in vector.size():
		if absf(vector[index] - target) <= EPSILON:
			result.append(index)
	return result


## Verdadero si las dos matrices tienen la misma forma y cada par de numeros difiere en `tolerance`
## como mucho.
static func is_equal_approx_matrix(
	a: Array[PackedFloat64Array],
	b: Array[PackedFloat64Array],
	tolerance: float = 1.0e-9,
) -> bool:
	if row_count(a) != row_count(b):
		return false
	for row: int in row_count(a):
		if a[row].size() != b[row].size():
			return false
		for col: int in a[row].size():
			if absf(a[row][col] - b[row][col]) > tolerance:
				return false
	return true
