class_name HalloweenBackdrop
extends RefCounted
## El paisaje de los mapas de Halloween (sub-fase 10f, docs/ESTILO.md "Arte definitivo"), en silueta:
##   - lejos, sobre unas colinas, una iglesia con campanario y cruz, casas de tejado torcido y arboles
##     secos pequenos;
##   - en medio, un cementerio: lapidas (redondas y en cruz, algo torcidas), una verja de lanzas que
##     recorre la capa (mas baja en el centro) y arboles secos;
##   - cerca y solo a los lados, arboles secos grandes con las ramas hacia el centro y una farola torcida
##     con su farol.
## Lo dibuja ThemeScenery (capas en pantalla, paralaje, colores y reglas comunes).

const SEED: int = 9311
## Suelo de cada capa (de la lejana a la cercana) y lo que sube y baja la colina.
const GROUND_Y: Array[float] = [1000.0, 1040.0, 1085.0]
const HILL_RISE: Array[float] = [70.0, 22.0, 10.0]
const HILL_STEP: float = 110.0
## Capa lejana: casas, la iglesia y arbolillos.
const HOUSE_COUNT: int = 9
const HOUSE_WIDTH: Vector2 = Vector2(70.0, 120.0)
const HOUSE_HEIGHT: Vector2 = Vector2(60.0, 110.0)
const CHURCH_HEIGHT: float = 140.0
const STEEPLE_HEIGHT: float = 230.0
const FAR_TREE_COUNT: int = 12
## Capa media: lapidas, verja y arboles.
const STONE_COUNT: int = 26
const STONE_SIZE: Vector2 = Vector2(28.0, 54.0)
const STONE_TILT: float = 0.22
const FENCE_HEIGHT: float = 120.0
const FENCE_EVERY: float = 26.0
const MID_TREE_COUNT: int = 4
const MID_CENTER_SCALE: float = 0.6
## Capa cercana (solo a los lados): arboles grandes y farolas.
const NEAR_SIDE_GAP: float = 640.0
const NEAR_TREE_COUNT: int = 4
const NEAR_TREE_HEIGHT: Vector2 = Vector2(380.0, 500.0)
const LAMP_COUNT: int = 2
## Ramas: cuantos niveles, cuanto se acorta y adelgaza cada uno y cuanto se abren.
const BRANCH_DEPTH: int = 4
const BRANCH_SHRINK: float = 0.68
const BRANCH_THIN: float = 0.62
const BRANCH_SPREAD: Vector2 = Vector2(0.35, 0.75)
## Ninguna rama se tumba mas que esto (radianes desde la vertical): asi no cuelgan ni llegan al centro.
const BRANCH_MAX_ANGLE: float = 1.25


## Las tres capas, de la lejana a la cercana. Siempre las mismas.
static func build_layers() -> Array[BackdropDesign.Layer]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var layers: Array[BackdropDesign.Layer] = []
	for index: int in ThemeScenery.LAYER_COUNT:
		var layer: BackdropDesign.Layer = BackdropDesign.Layer.new()
		var color: Color = ThemeScenery.layer_color(LevelTheme.Id.HALLOWEEN, index)
		_add_hill(layer, index, color)
		match index:
			0:
				_add_far(layer, color, rng)
			1:
				_add_middle(layer, color, rng)
			_:
				_add_near(layer, color, rng)
		layers.append(layer)
	return layers


static func _ground_at(layer: int, x: float) -> float:
	var wave: float = sin(x / 480.0 + layer * 1.3) * 0.65 + sin(x / 190.0 + layer * 2.2) * 0.35
	return GROUND_Y[layer] - HILL_RISE[layer] * (0.5 + 0.5 * wave)


static func _add_hill(layer: BackdropDesign.Layer, index: int, color: Color) -> void:
	var top: PackedVector2Array = PackedVector2Array()
	var x: float = ThemeScenery.SPAN_LEFT
	while x < ThemeScenery.SPAN_RIGHT:
		top.append(Vector2(x, _ground_at(index, x)))
		x += HILL_STEP
	top.append(Vector2(ThemeScenery.SPAN_RIGHT, _ground_at(index, ThemeScenery.SPAN_RIGHT)))
	ThemeScenery.add_ground(layer, top, color)


static func _add_far(layer: BackdropDesign.Layer, color: Color, rng: RandomNumberGenerator) -> void:
	for x: float in ThemeScenery.spread(FAR_TREE_COUNT, rng):
		var height: float = rng.randf_range(90.0, 170.0)
		_add_dead_tree(layer, Vector2(x, _ground_at(0, x) + 4.0), height, 8.0, 3, color, rng)
	for x: float in ThemeScenery.spread(HOUSE_COUNT, rng):
		_add_house(layer, x, _ground_at(0, x) + 6.0, color, rng)
	# La iglesia, a un lado del centro.
	var church_x: float = ThemeScenery.REFERENCE.x * 0.5 + 520.0
	_add_church(layer, church_x, _ground_at(0, church_x) + 6.0, color)


static func _add_middle(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	_add_fence(layer, color)
	for x: float in ThemeScenery.spread(MID_TREE_COUNT, rng):
		var height: float = rng.randf_range(230.0, 330.0) * ThemeScenery.center_scale(
			x,
			MID_CENTER_SCALE,
		)
		_add_dead_tree(
			layer,
			Vector2(x, _ground_at(1, x) + 6.0),
			height,
			16.0,
			BRANCH_DEPTH,
			color,
			rng,
		)
	for x: float in ThemeScenery.spread(STONE_COUNT, rng):
		_add_tombstone(layer, x, _ground_at(1, x) + 6.0, color, rng)


static func _add_near(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	for x: float in ThemeScenery.spread_sides(NEAR_TREE_COUNT, NEAR_SIDE_GAP + 80.0, rng):
		var height: float = minf(
			rng.randf_range(NEAR_TREE_HEIGHT.x, NEAR_TREE_HEIGHT.y),
			_ground_at(ThemeScenery.NEAR, x) - ThemeScenery.TOP_CLEAR - 60.0,
		)
		_add_dead_tree(
			layer,
			Vector2(x, _ground_at(ThemeScenery.NEAR, x) + 6.0),
			height,
			34.0,
			BRANCH_DEPTH,
			color,
			rng,
		)
	for x: float in ThemeScenery.spread_sides(LAMP_COUNT, NEAR_SIDE_GAP, rng):
		_add_lamp(layer, x, _ground_at(ThemeScenery.NEAR, x) + 6.0, color)


## Arbol seco: un tronco que se estrecha y ramas que se parten en dos, cada vez mas finas.
static func _add_dead_tree(
	layer: BackdropDesign.Layer,
	root: Vector2,
	height: float,
	width: float,
	depth: int,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var trunk: float = height * 0.45
	var lean: float = rng.randf_range(-0.12, 0.12)
	var top: Vector2 = root + Vector2(sin(lean), -cos(lean)) * trunk
	_add_taper(layer, root, top, width, width * BRANCH_THIN, color)
	_add_branch(layer, top, lean - 0.35, trunk * 0.75, width * BRANCH_THIN, depth, color, rng)
	_add_branch(layer, top, lean + 0.4, trunk * 0.7, width * BRANCH_THIN, depth, color, rng)


static func _add_branch(
	layer: BackdropDesign.Layer,
	from: Vector2,
	angle: float,
	length: float,
	width: float,
	depth: int,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	angle = clampf(angle, -BRANCH_MAX_ANGLE, BRANCH_MAX_ANGLE)
	var to: Vector2 = from + Vector2(sin(angle), -cos(angle)) * length
	to.y = maxf(to.y, ThemeScenery.TOP_CLEAR + 4.0)
	var end_width: float = maxf(width * BRANCH_THIN, 1.5)
	_add_taper(layer, from, to, maxf(width, 2.0), end_width, color)
	if depth <= 1:
		return
	var left: float = angle - rng.randf_range(BRANCH_SPREAD.x, BRANCH_SPREAD.y)
	var right: float = angle + rng.randf_range(BRANCH_SPREAD.x, BRANCH_SPREAD.y)
	_add_branch(layer, to, left, length * BRANCH_SHRINK, end_width, depth - 1, color, rng)
	_add_branch(layer, to, right, length * BRANCH_SHRINK, end_width, depth - 1, color, rng)


## Tramo que pasa de `from_width` a `to_width` de grueso.
static func _add_taper(
	layer: BackdropDesign.Layer,
	from: Vector2,
	to: Vector2,
	from_width: float,
	to_width: float,
	color: Color,
) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal()
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				from - side * from_width * 0.5,
				to - side * to_width * 0.5,
				to + side * to_width * 0.5,
				from + side * from_width * 0.5,
			]
		),
		color,
	)


## Casa con el tejado a dos aguas algo torcido y una chimenea.
static func _add_house(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var half: float = rng.randf_range(HOUSE_WIDTH.x, HOUSE_WIDTH.y) * 0.5
	var top: float = base - rng.randf_range(HOUSE_HEIGHT.x, HOUSE_HEIGHT.y)
	var peak: Vector2 = Vector2(
		x + rng.randf_range(-half * 0.3, half * 0.3),
		top - half * rng.randf_range(0.6, 0.9),
	)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - half, base),
				Vector2(x + half, base),
				Vector2(x + half, top),
				Vector2(x + half + 8.0, top + 4.0),
				peak,
				Vector2(x - half - 8.0, top + 2.0),
				Vector2(x - half, top),
			]
		),
		color,
	)
	ThemeScenery.add_box(layer, x + half * 0.5, top, 12.0, half * 0.7, color)


## Iglesia: nave con tejado, campanario con chapitel y una cruz arriba.
static func _add_church(layer: BackdropDesign.Layer, x: float, base: float, color: Color) -> void:
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - 40.0, base),
				Vector2(x + 190.0, base),
				Vector2(x + 190.0, base - CHURCH_HEIGHT * 0.6),
				Vector2(x + 75.0, base - CHURCH_HEIGHT),
				Vector2(x - 40.0, base - CHURCH_HEIGHT * 0.6),
			]
		),
		color,
	)
	var tower_top: float = base - STEEPLE_HEIGHT
	ThemeScenery.add_box(layer, x - 40.0, base, 70.0, STEEPLE_HEIGHT, color)
	var spire: float = tower_top - 90.0
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[Vector2(x - 82.0, tower_top), Vector2(x + 2.0, tower_top), Vector2(x - 40.0, spire)]
		),
		color,
	)
	ThemeScenery.add_bar(
		layer,
		Vector2(x - 40.0, spire + 2.0),
		Vector2(x - 40.0, spire - 36.0),
		5.0,
		color,
	)
	ThemeScenery.add_bar(
		layer,
		Vector2(x - 52.0, spire - 24.0),
		Vector2(x - 28.0, spire - 24.0),
		5.0,
		color,
	)


## Lapida, redonda o en cruz, algo torcida.
static func _add_tombstone(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var width: float = STONE_SIZE.x * rng.randf_range(0.8, 1.3)
	var height: float = STONE_SIZE.y * rng.randf_range(0.8, 1.3)
	var tilt: float = rng.randf_range(-STONE_TILT, STONE_TILT)
	var root: Vector2 = Vector2(x, base)
	var outline: PackedVector2Array = PackedVector2Array()
	if rng.randf() < 0.3:
		var arm: float = width * 0.9
		var post: float = width * 0.32
		outline = PackedVector2Array(
			[
				Vector2(-post, 0.0),
				Vector2(post, 0.0),
				Vector2(post, -height * 0.62),
				Vector2(arm, -height * 0.62),
				Vector2(arm, -height * 0.78),
				Vector2(post, -height * 0.78),
				Vector2(post, -height * 1.2),
				Vector2(-post, -height * 1.2),
				Vector2(-post, -height * 0.78),
				Vector2(-arm, -height * 0.78),
				Vector2(-arm, -height * 0.62),
				Vector2(-post, -height * 0.62),
			]
		)
	else:
		var half: float = width * 0.5
		outline.append(Vector2(-half, 0.0))
		outline.append(Vector2(half, 0.0))
		for step: int in 9:
			var angle: float = PI * step / 8.0
			outline.append(Vector2(cos(angle) * half, -height + half - sin(angle) * half))
	var placed: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in outline:
		placed.append(root + point.rotated(tilt))
	ThemeScenery.add_polygon(layer, placed, color)


## Verja de lanzas a lo largo de toda la capa media, mas baja en el centro.
static func _add_fence(layer: BackdropDesign.Layer, color: Color) -> void:
	var x: float = ThemeScenery.SPAN_LEFT
	while x < ThemeScenery.SPAN_RIGHT:
		var base: float = _ground_at(1, x) + 6.0
		var height: float = FENCE_HEIGHT * ThemeScenery.center_scale(x, MID_CENTER_SCALE)
		ThemeScenery.add_bar(layer, Vector2(x, base), Vector2(x, base - height), 4.0, color)
		ThemeScenery.add_polygon(
			layer,
			PackedVector2Array(
				[
					Vector2(x - 5.0, base - height + 2.0),
					Vector2(x + 5.0, base - height + 2.0),
					Vector2(x, base - height - 12.0),
				]
			),
			color,
		)
		var next: float = x + FENCE_EVERY
		var next_base: float = _ground_at(1, next) + 6.0
		var next_height: float = FENCE_HEIGHT * ThemeScenery.center_scale(next, MID_CENTER_SCALE)
		for rail: float in [0.25, 0.85]:
			ThemeScenery.add_bar(
				layer,
				Vector2(x, base - height * rail),
				Vector2(next, next_base - next_height * rail),
				4.0,
				color,
			)
		x = next


## Farola torcida con un brazo y un farol colgando.
static func _add_lamp(layer: BackdropDesign.Layer, x: float, base: float, color: Color) -> void:
	var toward: float = signf(ThemeScenery.REFERENCE.x * 0.5 - x)
	var top: Vector2 = Vector2(x + toward * 18.0, base - 380.0)
	ThemeScenery.add_box(layer, x, base, 30.0, 26.0, color)
	ThemeScenery.add_bar(layer, Vector2(x, base - 20.0), top, 9.0, color)
	var tip: Vector2 = top + Vector2(toward * 70.0, 10.0)
	ThemeScenery.add_bar(layer, top, tip, 6.0, color)
	ThemeScenery.add_bar(layer, tip, tip + Vector2(0.0, 22.0), 3.0, color)
	var lantern: Vector2 = tip + Vector2(0.0, 22.0)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				lantern + Vector2(-12.0, 0.0),
				lantern + Vector2(12.0, 0.0),
				lantern + Vector2(9.0, 34.0),
				lantern + Vector2(-9.0, 34.0),
			]
		),
		color,
	)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				lantern + Vector2(-15.0, 2.0),
				lantern + Vector2(15.0, 2.0),
				lantern + Vector2(0.0, -12.0),
			]
		),
		color,
	)
