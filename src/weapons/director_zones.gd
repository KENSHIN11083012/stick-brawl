class_name DirectorZones
extends RefCounted
## Las zonas donde el director de armas puede soltar un arma, calculadas del nivel y de donde estan
## los jugadores (nada fijo por nivel). Parte de los tramos de suelo donde cae un arma
## (WeaponSpawner.get_free_spans: sobre una pieza, lejos de los bordes y de las cajas) y busca en
## ellos cinco puntos:
##   NEAR_LOSER   el tramo mas cercano al que va peor (menor probabilidad de victoria)
##   CENTER       el mas cercano al centro del nivel
##   HIGH         el que cae sobre la pieza mas alta
##   FAR          el que deja mas lejos al jugador mas cercano
##   NEAR_LEADER  el mas cercano al que va mejor (la mala opcion: sirve de contraste)
## Cada zona lleva donde cae (`x`), sobre que altura aterriza (`landing_y`) y, para cada jugador,
## cuanto tarda en llegar (`reach`, px) y la probabilidad de que sea el primero en cogerla (`first`).
##
## Quien llega primero: d_i = distancia del jugador i al punto de aterrizaje (cuesta mas subir que
## bajar: el desnivel hacia arriba cuenta 1.6 veces y el de bajada 0.4, medido desde los pies); P(i primero) =
## exp(-d_i / FIRST_SCALE) / suma de las de todos. Con dos jugadores es la logistica de la diferencia
## de distancias: 250 px de ventaja = 73 %.

enum Kind {
	NEAR_LOSER,
	CENTER,
	HIGH,
	FAR,
	NEAR_LEADER,
}

const COUNT: int = 5
const NAMES: PackedStringArray = [
	"cerca del que pierde",
	"centro",
	"zona alta",
	"lejos de todos",
	"cerca del lider",
]
const SHORT_NAMES: PackedStringArray = ["PIERDE", "CENTRO", "ALTA", "LEJOS", "LIDER"]
const FIRST_SCALE: float = 250.0
const CLIMB_WEIGHT: float = 1.6
## Del centro de la cadera de un jugador a sus pies (px): el desnivel se mide desde los pies.
const FEET_OFFSET: float = 56.0
const DROP_WEIGHT: float = 0.4
## El punto exacto se mueve como mucho esto a cada lado (sin salirse de su tramo) para no soltar
## siempre en el mismo pixel.
const JITTER_PX: float = 60.0


## Una zona: donde cae y quien llega antes.
class Zone:
	extends RefCounted

	var kind: int = Kind.CENTER
	var x: float = 0.0
	var landing_y: float = 0.0
	## Distancia de cada jugador (px) y probabilidad de que sea el primero; mismo orden que la
	## situacion.
	var reach: PackedFloat64Array = PackedFloat64Array()
	var first: PackedFloat64Array = PackedFloat64Array()
	## Distancia del jugador mas cercano (px); INF si no hay jugadores.
	var nearest_px: float = INF


	func get_label() -> String:
		return DirectorZones.NAMES[kind]


## Las cinco zonas para un arma que se separa `margin` px de los bordes. Vacio si el nivel no tiene
## suelo donde soltarla.
static func build(situation: DirectorSituation, margin: float) -> Array[Zone]:
	var zones: Array[Zone] = []
	var spans: Array[Vector2] = WeaponSpawner.get_free_spans(
		situation.pieces,
		margin,
		situation.blocked,
	)
	if spans.is_empty():
		return zones
	var center_x: float = (spans[0].x + spans[-1].y) * 0.5
	var loser: int = situation.get_loser()
	var leader: int = situation.get_leader()
	var loser_x: float = situation.positions[loser].x if loser >= 0 else center_x
	var leader_x: float = situation.positions[leader].x if leader >= 0 else center_x
	var xs: PackedFloat64Array = PackedFloat64Array(
		[
			nearest_x(spans, loser_x),
			nearest_x(spans, center_x),
			_highest_x(spans, situation.pieces, center_x),
			_farthest_x(spans, situation),
			nearest_x(spans, leader_x),
		],
	)
	for kind: int in COUNT:
		zones.append(_make(kind, xs[kind], situation))
	return zones


## El punto de los tramos mas cercano a `target`.
static func nearest_x(spans: Array[Vector2], target: float) -> float:
	var best: float = spans[0].x
	var best_gap: float = INF
	for span: Vector2 in spans:
		var x: float = clampf(target, span.x, span.y)
		var gap: float = absf(x - target)
		if gap < best_gap:
			best_gap = gap
			best = x
	return best


## Altura de la pieza sobre la que aterriza un arma que cae en `x`: la mas alta (menor y) de las
## que la cubren. INF si ninguna.
static func get_landing_y(pieces: Array[Level.Piece], x: float) -> float:
	var top: float = INF
	for piece: Level.Piece in pieces:
		if x >= piece.rect.position.x and x <= piece.rect.end.x:
			top = minf(top, piece.rect.position.y)
	return top


## El tramo con `x` dentro (o el mas cercano) y `x` movido hasta +-JITTER_PX; si el movimiento se sale
## del tramo, rebota hacia dentro (no se queda pegado al borde). `unit` es un numero en [0, 1) del
## azar con semilla.
static func jitter(spans: Array[Vector2], x: float, unit: float) -> float:
	var best: Vector2 = spans[0]
	var best_gap: float = INF
	for span: Vector2 in spans:
		var gap: float = maxf(maxf(span.x - x, x - span.y), 0.0)
		if gap < best_gap:
			best_gap = gap
			best = span
	var moved: float = x + (unit * 2.0 - 1.0) * JITTER_PX
	if moved < best.x:
		moved = best.x + (best.x - moved)
	elif moved > best.y:
		moved = best.y - (moved - best.y)
	return clampf(moved, best.x, best.y)


static func _make(kind: int, x: float, situation: DirectorSituation) -> Zone:
	var zone: Zone = Zone.new()
	zone.kind = kind
	zone.x = x
	zone.landing_y = get_landing_y(situation.pieces, x)
	if not is_finite(zone.landing_y):
		zone.landing_y = situation.blast_rect.get_center().y
	var landing: Vector2 = Vector2(x, zone.landing_y)
	var weights: PackedFloat64Array = PackedFloat64Array()
	var total: float = 0.0
	for position: Vector2 in situation.positions:
		var gap: float = position.y + FEET_OFFSET - landing.y
		var distance: float = Vector2(
			position.x - landing.x,
			maxf(gap, 0.0) * CLIMB_WEIGHT + minf(gap, 0.0) * DROP_WEIGHT,
		).length()
		zone.reach.append(distance)
		zone.nearest_px = minf(zone.nearest_px, distance)
		var weight: float = exp(-distance / FIRST_SCALE)
		weights.append(weight)
		total += weight
	for index: int in weights.size():
		zone.first.append(weights[index] / total if total > 0.0 else 1.0 / float(weights.size()))
	return zone


## Entre los puntos candidatos (extremos y mitad de cada tramo, y dos mas por tramo largo), el de
## la pieza mas alta; a igualdad, el mas cercano al centro.
static func _highest_x(spans: Array[Vector2], pieces: Array[Level.Piece], center_x: float) -> float:
	var best: float = nearest_x(spans, center_x)
	var best_y: float = INF
	for x: float in _candidates(spans):
		var y: float = get_landing_y(pieces, x)
		if (
			y < best_y - 0.5
			or (absf(y - best_y) <= 0.5 and absf(x - center_x) < absf(best - center_x))
		):
			best_y = y
			best = x
	return best


## El punto candidato que mas aleja al jugador mas cercano. Sin jugadores, el centro.
static func _farthest_x(spans: Array[Vector2], situation: DirectorSituation) -> float:
	var center_x: float = (spans[0].x + spans[-1].y) * 0.5
	if situation.count() == 0:
		return nearest_x(spans, center_x)
	var best: float = nearest_x(spans, center_x)
	var best_gap: float = -1.0
	for x: float in _candidates(spans):
		var gap: float = INF
		for position: Vector2 in situation.positions:
			gap = minf(gap, absf(position.x - x))
		if gap > best_gap:
			best_gap = gap
			best = x
	return best


static func _candidates(spans: Array[Vector2]) -> PackedFloat64Array:
	var xs: PackedFloat64Array = PackedFloat64Array()
	for span: Vector2 in spans:
		xs.append(span.x)
		xs.append(span.y)
		xs.append((span.x + span.y) * 0.5)
		if span.y - span.x > 400.0:
			xs.append(lerpf(span.x, span.y, 0.25))
			xs.append(lerpf(span.x, span.y, 0.75))
	return xs
