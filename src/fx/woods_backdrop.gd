class_name WoodsBackdrop
extends RefCounted
## El paisaje de los mapas del Bosque (sub-fase 10a, docs/ESTILO.md "Arte definitivo"): tres capas de
## arboles en silueta (pinos y arboles de copa redonda) sobre una loma por capa. Lo dibuja ThemeScenery,
## que pone las capas en pantalla, el paralaje y las reglas comunes (colores, franja de arriba libre).
##
## Los arboles quedan abajo y a los lados: ninguno sube por encima de ThemeScenery.TOP_CLEAR y la capa
## cercana solo esta a los lados (NEAR_SIDE_GAP), lejos de donde se juega.

const SEED: int = 7103
## Arboles por capa (de la lejana a la cercana) y su alto (minimo, maximo) en px del lienzo.
const TREE_COUNT: Array[int] = [34, 20, 10]
const TREE_HEIGHT: Array[Vector2] = [
	Vector2(230.0, 380.0),
	Vector2(360.0, 540.0),
	Vector2(560.0, 720.0),
]
## Ancho de un arbol respecto a su alto.
const TREE_WIDTH: Array[float] = [0.34, 0.38, 0.42]
## Suelo de cada capa (donde nacen los arboles) y lo que sube y baja la loma.
const GROUND_Y: Array[float] = [1000.0, 1040.0, 1085.0]
const HILL_RISE: Array[float] = [36.0, 24.0, 14.0]
const HILL_STEP: float = 120.0
## Parte de pinos en cada capa (el resto, de copa redonda). Delante solo pinos: una copa redonda tan
## cerca es una mancha.
const PINE_SHARE: Array[float] = [0.6, 0.6, 1.0]
const PINE_TIERS: int = 3
const PINE_TIER_HEIGHT: float = 0.42
const PINE_TIER_NARROW: float = 0.22
const TRUNK_HEIGHT: float = 0.12
const TRUNK_WIDTH: float = 0.12
const ROUND_TRUNK_HEIGHT: float = 0.5
## La capa media es mas baja en el centro (factor alli) y la cercana no entra en el centro.
const MID_CENTER_SCALE: float = 0.7
const NEAR_SIDE_GAP: float = 620.0


## Las tres capas, de la lejana a la cercana. Siempre las mismas.
static func build_layers() -> Array[BackdropDesign.Layer]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var layers: Array[BackdropDesign.Layer] = []
	for index: int in ThemeScenery.LAYER_COUNT:
		var layer: BackdropDesign.Layer = BackdropDesign.Layer.new()
		var color: Color = ThemeScenery.layer_color(LevelTheme.Id.WOODS, index)
		_add_hill(layer, index, color)
		var places: PackedFloat32Array = (
			ThemeScenery.spread_sides(TREE_COUNT[index], NEAR_SIDE_GAP, rng)
			if index == ThemeScenery.NEAR
			else ThemeScenery.spread(TREE_COUNT[index], rng)
		)
		for x: float in places:
			_add_tree(layer, index, x, color, rng)
		layers.append(layer)
	return layers


## Altura del suelo de la capa en `x` (la loma): suave y la misma para el arbol y para la tierra.
static func _ground_at(layer: int, x: float) -> float:
	var wave: float = sin(x / 410.0 + layer * 1.7) * 0.6 + sin(x / 173.0 + layer * 0.9) * 0.4
	return GROUND_Y[layer] - HILL_RISE[layer] * (0.5 + 0.5 * wave)


static func _add_hill(layer: BackdropDesign.Layer, index: int, color: Color) -> void:
	var top: PackedVector2Array = PackedVector2Array()
	var x: float = ThemeScenery.SPAN_LEFT
	while x < ThemeScenery.SPAN_RIGHT:
		top.append(Vector2(x, _ground_at(index, x)))
		x += HILL_STEP
	top.append(Vector2(ThemeScenery.SPAN_RIGHT, _ground_at(index, ThemeScenery.SPAN_RIGHT)))
	ThemeScenery.add_ground(layer, top, color)


static func _add_tree(
	layer: BackdropDesign.Layer,
	index: int,
	x: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = _ground_at(index, x) + 6.0
	var size: Vector2 = TREE_HEIGHT[index]
	var height: float = rng.randf_range(size.x, size.y)
	if index == 1:
		height *= ThemeScenery.center_scale(x, MID_CENTER_SCALE)
	height = minf(height, base - ThemeScenery.TOP_CLEAR)
	var width: float = height * TREE_WIDTH[index] * rng.randf_range(0.85, 1.15)
	var pine: bool = rng.randf() < PINE_SHARE[index]
	if pine:
		_add_pine(layer, x, base, height, width, color)
	else:
		_add_round_tree(layer, x, base, height, width, color)


static func _add_pine(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	height: float,
	width: float,
	color: Color,
) -> void:
	var trunk: float = height * TRUNK_HEIGHT
	ThemeScenery.add_box(layer, x, base, width * TRUNK_WIDTH, trunk + 2.0, color)
	var tier_height: float = height * PINE_TIER_HEIGHT
	var climb: float = (height - trunk - tier_height) / (PINE_TIERS - 1)
	for tier: int in PINE_TIERS:
		var bottom: float = base - trunk - climb * tier
		var half: float = width * 0.5 * (1.0 - PINE_TIER_NARROW * tier)
		ThemeScenery.add_polygon(
			layer,
			PackedVector2Array(
				[
					Vector2(x - half, bottom),
					Vector2(x + half, bottom),
					Vector2(x, bottom - tier_height),
				]
			),
			color,
		)


static func _add_round_tree(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	height: float,
	width: float,
	color: Color,
) -> void:
	ThemeScenery.add_box(
		layer,
		x,
		base,
		width * TRUNK_WIDTH,
		height * ROUND_TRUNK_HEIGHT + 8.0,
		color,
	)
	var radius: float = width * 0.5
	# Copa: tres circulos; el de arriba toca el alto del arbol.
	var top_center: Vector2 = Vector2(x, base - height + radius)
	ThemeScenery.add_circle(layer, top_center, radius, color)
	ThemeScenery.add_circle(
		layer,
		top_center + Vector2(-radius * 0.6, radius * 0.45),
		radius * 0.72,
		color,
	)
	ThemeScenery.add_circle(
		layer,
		top_center + Vector2(radius * 0.6, radius * 0.4),
		radius * 0.76,
		color,
	)
