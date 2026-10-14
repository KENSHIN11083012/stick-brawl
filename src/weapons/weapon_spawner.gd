class_name WeaponSpawner
extends RefCounted
## Decide cuando cae un arma del cielo, cual y donde. Solo decide: logica pura con su propio azar
## (con semilla, para las pruebas); quien crea el arma y lo anuncia es WeaponAuthority, en el host.
##
## Cuando: la primera a los FIRST_DELAY_MS de empezar la ronda y despues un intento cada
## MIN_INTERVAL_MS a MAX_INTERVAL_MS (al azar), contados de intento a intento. Si al llegar un
## intento ya hay el maximo de armas sueltas, ese intento no suelta nada y se espera al siguiente.
## Cual: al azar entre las armas de ContentDB, segun su `spawn_weight`.
## Donde: en una x al azar sobre suelo (cualquier pieza del nivel, solida o atravesable, a mas de
## EDGE_MARGIN de sus bordes: nunca sobre un hueco), DROP_HEIGHT por encima de la pieza mas alta.

const FIRST_DELAY_MS: int = 8000
const MIN_INTERVAL_MS: int = 8000
const MAX_INTERVAL_MS: int = 12000
## Lo que se aleja de los bordes de cada pieza (px): media arma y algo mas, para que no quede
## colgando del canto.
const EDGE_MARGIN: float = 40.0
## Con un arma mas larga que eso, el margen es media arma mas esto (px).
const LONG_WEAPON_CLEARANCE: float = 10.0
## Altura sobre la pieza mas alta del nivel desde la que cae (px).
const DROP_HEIGHT: float = 450.0
## Margen con el techo de la zona de muerte (px): un arma nunca aparece fuera de ella.
const BLAST_TOP_MARGIN: float = 40.0
const NO_TIME: int = -1

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_ms: int = NO_TIME


func _init() -> void:
	_rng.randomize()


## Fija la semilla del azar (pruebas): con la misma semilla salen los mismos intervalos y sitios.
func set_seed(value: int) -> void:
	_rng.seed = value


## Empieza la cuenta de una ronda que comienza a la hora de red `start_ms`.
func start_round(start_ms: int) -> void:
	_next_ms = start_ms + FIRST_DELAY_MS


func stop() -> void:
	_next_ms = NO_TIME


## Hora de red del siguiente intento, o NO_TIME si no hay ronda en marcha.
func get_next_ms() -> int:
	return _next_ms


## El intento actual ya se atendio (soltara un arma o no): fija la hora del siguiente y la devuelve.
func advance() -> int:
	if _next_ms == NO_TIME:
		return NO_TIME
	_next_ms += _rng.randi_range(MIN_INTERVAL_MS, MAX_INTERVAL_MS)
	return _next_ms


## Fija la hora del siguiente intento sin tocar el azar (lo usa el director de armas, que decide el
## intervalo dentro de los 8 a 12 s en vez de sortearlo).
func set_next_ms(value: int) -> void:
	if _next_ms != NO_TIME:
		_next_ms = value


## Un numero en [0, 1) del azar con semilla de este spawner (el director de armas lo usa solo para
## desempatar y para no repetir el mismo punto exacto).
func roll() -> float:
	return _rng.randf()


## Un arma al azar entre las dadas, segun su peso; null si ninguna puede caer.
func pick_weapon(weapons: Array[WeaponData]) -> WeaponData:
	var total: float = 0.0
	for weapon: WeaponData in weapons:
		total += maxf(weapon.spawn_weight, 0.0)
	if total <= 0.0:
		return null
	var roll: float = _rng.randf() * total
	for weapon: WeaponData in weapons:
		var weight: float = maxf(weapon.spawn_weight, 0.0)
		if weight <= 0.0:
			continue
		if roll < weight:
			return weapon
		roll -= weight
	# Solo por redondeo: la ultima con peso.
	for index: int in range(weapons.size() - 1, -1, -1):
		if weapons[index].spawn_weight > 0.0:
			return weapons[index]
	return null


## Lo que debe separarse de los bordes de las piezas el punto del que cae esa arma: EDGE_MARGIN o,
## si es larga, media arma y un poco mas (cae tumbada: que no pise el canto de otra pieza).
static func get_drop_margin(weapon: WeaponData) -> float:
	return maxf(EDGE_MARGIN, weapon.body_size.x * 0.5 + LONG_WEAPON_CLEARANCE)


## Punto del que cae un arma en ese nivel, o Vector2.INF si el nivel no tiene suelo donde soltarla.
## `margin`: lo que se separa de los bordes de las piezas (ver get_drop_margin).
func pick_drop_position(level: Level, margin: float = EDGE_MARGIN) -> Vector2:
	return pick_drop_position_in(
		level.get_pieces(),
		level.blast_rect,
		margin,
		get_blocked_rects(level),
	)


## Lo que no cuenta como sitio para soltar un arma en ese nivel (como rectangulos: cuenta su ancho):
## las cajas rompibles y los tramos junto a una trampa que hace dano (get_hazard_cuts). Lo usan el
## sorteo de siempre y el director de armas.
static func get_blocked_rects(level: Level) -> Array[Rect2]:
	var blocked: Array[Rect2] = get_crate_rects(level)
	blocked.append_array(get_hazard_cuts(level.get_pieces(), get_harmful_rects(level)))
	return blocked


## Rectangulos de las trampas del nivel que hacen dano (HARMFUL_KINDS), segun sus HazardAnchor.
static func get_harmful_rects(level: Level) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for anchor: HazardAnchor in level.get_hazard_anchors():
		if HARMFUL_KINDS.has(anchor.kind):
			rects.append(anchor.get_rect())
	return rects


## Suelo (y de arriba) en el que se posaria un arma que cae en esa x: la pieza mas alta que la cubre,
## o INF si no hay ninguna.
static func get_landing_y(pieces: Array[Level.Piece], x: float) -> float:
	var landing: float = INF
	for piece: Level.Piece in pieces:
		if x >= piece.rect.position.x and x <= piece.rect.end.x:
			landing = minf(landing, piece.rect.position.y)
	return landing


## Tramos de x (como rectangulos, solo cuenta su ancho) donde un arma caeria junto a una trampa que
## hace dano: la trampa ocupa algo de los HAZARD_CLEARANCE px por encima del suelo donde se posaria.
## Se mira de HAZARD_STEP en HAZARD_STEP px a lo ancho de cada trampa.
static func get_hazard_cuts(pieces: Array[Level.Piece], hazards: Array[Rect2]) -> Array[Rect2]:
	var cuts: Array[Rect2] = []
	for rect: Rect2 in hazards:
		var x: float = rect.position.x
		while x <= rect.end.x:
			var landing: float = get_landing_y(pieces, x)
			if is_finite(landing):
				var band: Rect2 = Rect2(x, landing - HAZARD_CLEARANCE, 0.0, HAZARD_CLEARANCE)
				if rect.position.y <= band.end.y and rect.end.y >= band.position.y:
					cuts.append(Rect2(x - HAZARD_STEP * 0.5, band.position.y, HAZARD_STEP, 1.0))
			x += HAZARD_STEP
	return cuts


## Trampas que hacen dano: un arma no cae donde quien fuera a recogerla estaria dentro de una de
## ellas, es decir, si la trampa ocupa algo de los HAZARD_CLEARANCE px por encima del suelo donde se
## posaria el arma (pinchos o lava en ese suelo, la columna de un laser, una sierra, el barrido de un
## laser o de un pendulo, las paredes que aplastan). Ver get_hazard_cuts.
const HARMFUL_KINDS: Array[int] = [
	HazardAnchor.Kind.SPIKES,
	HazardAnchor.Kind.LAVA,
	HazardAnchor.Kind.LASER,
	HazardAnchor.Kind.SAW,
	HazardAnchor.Kind.SWEEP_LASER,
	HazardAnchor.Kind.PENDULUM,
	HazardAnchor.Kind.CRUSHER,
]
## Lo alto (px) que ocupa quien recoge un arma de pie: un poco mas que un stickman.
const HAZARD_CLEARANCE: float = 120.0
## Cada cuantos px se mira el suelo bajo una trampa.
const HAZARD_STEP: float = 8.0


## Sitios del nivel donde hay cajas rompibles (los que reserva su HazardAnchor, esten enteras o
## rotas). Un arma no cae sobre ellas: una caja es solida pero no es suelo del nivel, y el arma que
## se posa encima se queda congelada ahi (un arma quieta ya no se simula) aunque la caja se rompa.
static func get_crate_rects(level: Level) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for anchor: HazardAnchor in level.get_hazard_anchors():
		if anchor.kind == HazardAnchor.Kind.CRATES:
			rects.append(anchor.get_rect())
	return rects


## Lo mismo a partir de las piezas del nivel y de su zona de muerte. `blocked`: rectangulos sobre
## los que no debe caer (ni a menos de `margin` de sus lados).
func pick_drop_position_in(
	pieces: Array[Level.Piece],
	blast_rect: Rect2,
	margin: float = EDGE_MARGIN,
	blocked: Array[Rect2] = [],
) -> Vector2:
	var spans: Array[Vector2] = get_ground_spans(pieces, margin)
	for rect: Rect2 in blocked:
		spans = _cut(spans, rect.position.x - margin, rect.end.x + margin)
	var total: float = 0.0
	for span: Vector2 in spans:
		total += span.y - span.x
	if spans.is_empty():
		return Vector2.INF
	var roll: float = _rng.randf() * total
	var x: float = spans[-1].y
	for span: Vector2 in spans:
		var length: float = span.y - span.x
		if roll <= length:
			x = span.x + roll
			break
		roll -= length
	return Vector2(x, get_drop_y(pieces, blast_rect))


## Los tramos donde puede caer un arma: get_ground_spans sin los rectangulos `blocked` (cajas) ni
## `margin` px alrededor de ellos. Es lo mismo que mira pick_drop_position_in antes de sortear.
static func get_free_spans(
	pieces: Array[Level.Piece],
	margin: float,
	blocked: Array[Rect2],
) -> Array[Vector2]:
	var spans: Array[Vector2] = get_ground_spans(pieces, margin)
	for rect: Rect2 in blocked:
		spans = _cut(spans, rect.position.x - margin, rect.end.x + margin)
	return spans


## Altura desde la que caen las armas: DROP_HEIGHT por encima de la pieza mas alta, sin salirse de
## la zona de muerte.
static func get_drop_y(pieces: Array[Level.Piece], blast_rect: Rect2) -> float:
	var top: float = INF
	for piece: Level.Piece in pieces:
		top = minf(top, piece.rect.position.y)
	if not is_finite(top):
		top = blast_rect.get_center().y
	return maxf(top - DROP_HEIGHT, blast_rect.position.y + BLAST_TOP_MARGIN)


## Tramos de x (inicio en .x, fin en .y) donde puede caer un arma: con una pieza debajo y a mas de
## `margin` px de los bordes de TODAS las piezas (no solo de la que la recibe: un arma que roza al
## caer el canto de una plataforma mas alta sale despedida de lado). Ordenados y sin solaparse.
static func get_ground_spans(pieces: Array[Level.Piece], margin: float) -> Array[Vector2]:
	var raw: Array[Vector2] = []
	for piece: Level.Piece in pieces:
		var from: float = piece.rect.position.x + margin
		var to: float = piece.rect.end.x - margin
		if to > from:
			raw.append(Vector2(from, to))
	raw.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.x < b.x,
	)
	var spans: Array[Vector2] = []
	for span: Vector2 in raw:
		if not spans.is_empty() and span.x <= spans[-1].y:
			spans[-1] = Vector2(spans[-1].x, maxf(spans[-1].y, span.y))
		else:
			spans.append(span)
	for piece: Level.Piece in pieces:
		for edge: float in [piece.rect.position.x, piece.rect.end.x]:
			spans = _cut(spans, edge - margin, edge + margin)
	return spans


## Los tramos dados sin el trozo abierto (from, to).
static func _cut(spans: Array[Vector2], from: float, to: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for span: Vector2 in spans:
		if to <= span.x or from >= span.y:
			result.append(span)
			continue
		if from > span.x:
			result.append(Vector2(span.x, from))
		if to < span.y:
			result.append(Vector2(to, span.y))
	return result


## Verdadero si en esa x puede caer un arma: una pieza la cubre con `margin` px de sobra a cada
## lado y ningun borde de ninguna pieza queda a menos de `margin`.
static func is_over_ground(pieces: Array[Level.Piece], x: float, margin: float) -> bool:
	var covered: bool = false
	for piece: Level.Piece in pieces:
		if x >= piece.rect.position.x + margin and x <= piece.rect.end.x - margin:
			covered = true
		elif absf(x - piece.rect.position.x) < margin or absf(x - piece.rect.end.x) < margin:
			return false
	return covered
