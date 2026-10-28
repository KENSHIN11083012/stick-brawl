class_name CastleBackdrop
extends RefCounted
## El paisaje de los mapas del Castillo (sub-fase 10c, docs/ESTILO.md "Arte definitivo"), en silueta:
##   - lejos, sobre unas colinas, murallas almenadas con torres redondas de tejado conico y bandera, y
##     alguna torre del homenaje cuadrada;
##   - en medio, una muralla almenada que recorre toda la capa (mas baja en el centro) con torres
##     cuadradas;
##   - cerca y solo a los lados, torres grandes con almenas y estandartes colgando hacia dentro.
## Lo dibuja ThemeScenery (capas en pantalla, paralaje, colores y reglas comunes).

const SEED: int = 4409
## Suelo de cada capa (de la lejana a la cercana) y lo que sube y baja la colina.
const GROUND_Y: Array[float] = [1000.0, 1040.0, 1085.0]
const HILL_RISE: Array[float] = [40.0, 18.0, 0.0]
const HILL_STEP: float = 120.0
## Almenas: ancho de cada merlon, hueco entre dos y alto.
const MERLON: Vector3 = Vector3(16.0, 12.0, 14.0)
## Capa lejana: tramos de muralla, torres redondas y torres del homenaje.
const FAR_WALL_HEIGHT: Vector2 = Vector2(80.0, 130.0)
const ROUND_TOWER_COUNT: int = 11
const ROUND_TOWER_WIDTH: Vector2 = Vector2(46.0, 76.0)
const ROUND_TOWER_HEIGHT: Vector2 = Vector2(170.0, 300.0)
const CONE_HEIGHT: float = 0.9
const FLAG_POLE: float = 34.0
const KEEP_COUNT: int = 3
const KEEP_WIDTH: Vector2 = Vector2(110.0, 150.0)
const KEEP_HEIGHT: Vector2 = Vector2(280.0, 380.0)
## Capa media: muralla continua y torres cuadradas, mas bajas en el centro.
const MID_WALL_HEIGHT: float = 150.0
const MID_TOWER_COUNT: int = 6
const MID_TOWER_WIDTH: Vector2 = Vector2(110.0, 160.0)
const MID_TOWER_HEIGHT: Vector2 = Vector2(280.0, 420.0)
const MID_CENTER_SCALE: float = 0.65
## Capa cercana (solo a los lados): torres grandes con estandarte.
const NEAR_SIDE_GAP: float = 660.0
const NEAR_TOWER_COUNT: int = 4
const NEAR_TOWER_WIDTH: Vector2 = Vector2(170.0, 230.0)
const NEAR_TOWER_HEIGHT: Vector2 = Vector2(540.0, 700.0)
const BANNER_SIZE: Vector2 = Vector2(56.0, 190.0)
const BANNER_NOTCH: float = 26.0


## Las tres capas, de la lejana a la cercana. Siempre las mismas.
static func build_layers() -> Array[BackdropDesign.Layer]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var layers: Array[BackdropDesign.Layer] = []
	for index: int in ThemeScenery.LAYER_COUNT:
		var layer: BackdropDesign.Layer = BackdropDesign.Layer.new()
		var color: Color = ThemeScenery.layer_color(LevelTheme.Id.CASTLE, index)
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
	var wave: float = sin(x / 520.0 + layer * 2.1) * 0.7 + sin(x / 230.0 + layer * 0.6) * 0.3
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
	# Muralla a tramos, con huecos.
	var left: float = ThemeScenery.SPAN_LEFT
	while left < ThemeScenery.SPAN_RIGHT:
		var length: float = rng.randf_range(260.0, 620.0)
		var height: float = rng.randf_range(FAR_WALL_HEIGHT.x, FAR_WALL_HEIGHT.y)
		var base: float = maxf(_ground_at(0, left), _ground_at(0, left + length)) + 8.0
		_add_wall(layer, left, left + length, base, height, color)
		left += length + rng.randf_range(60.0, 260.0)
	for x: float in ThemeScenery.spread(KEEP_COUNT, rng):
		var width: float = rng.randf_range(KEEP_WIDTH.x, KEEP_WIDTH.y)
		var height: float = rng.randf_range(KEEP_HEIGHT.x, KEEP_HEIGHT.y)
		_add_square_tower(layer, x, _ground_at(0, x) + 8.0, width, height, color)
	for x: float in ThemeScenery.spread(ROUND_TOWER_COUNT, rng):
		var width: float = rng.randf_range(ROUND_TOWER_WIDTH.x, ROUND_TOWER_WIDTH.y)
		var height: float = rng.randf_range(ROUND_TOWER_HEIGHT.x, ROUND_TOWER_HEIGHT.y)
		_add_round_tower(layer, x, _ground_at(0, x) + 8.0, width, height, color)


static func _add_middle(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[1] + 4.0
	# Muralla continua: tramos cortos para que baje poco a poco hacia el centro.
	var left: float = ThemeScenery.SPAN_LEFT
	while left < ThemeScenery.SPAN_RIGHT:
		var right: float = left + 160.0
		var height: float = MID_WALL_HEIGHT * ThemeScenery.center_scale(
			left + 80.0,
			MID_CENTER_SCALE,
		)
		_add_wall(layer, left, right, base, height, color)
		left = right
	for x: float in ThemeScenery.spread(MID_TOWER_COUNT, rng):
		var low: float = ThemeScenery.center_scale(x, MID_CENTER_SCALE)
		var width: float = rng.randf_range(MID_TOWER_WIDTH.x, MID_TOWER_WIDTH.y)
		var height: float = rng.randf_range(MID_TOWER_HEIGHT.x, MID_TOWER_HEIGHT.y) * low
		_add_square_tower(layer, x, base, width, height, color)


static func _add_near(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[ThemeScenery.NEAR] + 4.0
	for x: float in ThemeScenery.spread_sides(NEAR_TOWER_COUNT, NEAR_SIDE_GAP, rng):
		var width: float = rng.randf_range(NEAR_TOWER_WIDTH.x, NEAR_TOWER_WIDTH.y)
		var height: float = minf(
			rng.randf_range(NEAR_TOWER_HEIGHT.x, NEAR_TOWER_HEIGHT.y),
			base - ThemeScenery.TOP_CLEAR - MERLON.z - 8.0,
		)
		_add_square_tower(layer, x, base, width, height, color)
		# El estandarte cuelga por fuera de la torre (si no, no se veria: es del mismo color), de un
		# brazo hacia el centro.
		var toward: float = signf(ThemeScenery.REFERENCE.x * 0.5 - x)
		var banner_x: float = x + toward * (width * 0.5 + 12.0 + BANNER_SIZE.x * 0.5)
		var banner_top: float = base - height + 70.0
		ThemeScenery.add_bar(
			layer,
			Vector2(x, banner_top),
			Vector2(banner_x + toward * BANNER_SIZE.x * 0.5, banner_top),
			8.0,
			color,
		)
		_add_banner(layer, banner_x, banner_top, color)


## Tramo de muralla de `left` a `right` con almenas arriba.
static func _add_wall(
	layer: BackdropDesign.Layer,
	left: float,
	right: float,
	base: float,
	height: float,
	color: Color,
) -> void:
	var top: float = base - height
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[Vector2(left, base), Vector2(right, base), Vector2(right, top), Vector2(left, top)]
		),
		color,
	)
	_add_merlons(layer, left, right, top, color)


## Merlones a lo largo de `top`, de `left` a `right`.
static func _add_merlons(
	layer: BackdropDesign.Layer,
	left: float,
	right: float,
	top: float,
	color: Color,
) -> void:
	var x: float = left
	while x + MERLON.x <= right + 0.5:
		ThemeScenery.add_box(layer, x + MERLON.x * 0.5, top + 0.5, MERLON.x, MERLON.z + 0.5, color)
		x += MERLON.x + MERLON.y


## Torre cuadrada con un cuerpo algo mas ancho arriba (el adarve) y almenas.
static func _add_square_tower(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	width: float,
	height: float,
	color: Color,
) -> void:
	var top: float = base - height
	ThemeScenery.add_box(layer, x, base, width, height, color)
	var crown: float = width + 16.0
	ThemeScenery.add_box(layer, x, top + 18.0, crown, 22.0, color)
	_add_merlons(layer, x - crown * 0.5, x + crown * 0.5, top - 4.0, color)


## Torre redonda (de lejos, un rectangulo) con tejado conico, mastil y bandera.
static func _add_round_tower(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	width: float,
	height: float,
	color: Color,
) -> void:
	var cone: float = width * CONE_HEIGHT
	height = minf(height, base - ThemeScenery.TOP_CLEAR - cone - FLAG_POLE)
	var top: float = base - height
	ThemeScenery.add_box(layer, x, base, width, height, color)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - width * 0.5 - 8.0, top + 1.0),
				Vector2(x + width * 0.5 + 8.0, top + 1.0),
				Vector2(x, top - cone),
			]
		),
		color,
	)
	var peak: float = top - cone
	ThemeScenery.add_bar(layer, Vector2(x, peak + 4.0), Vector2(x, peak - FLAG_POLE), 3.0, color)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x + 1.0, peak - FLAG_POLE),
				Vector2(x + 26.0, peak - FLAG_POLE + 7.0),
				Vector2(x + 1.0, peak - FLAG_POLE + 14.0),
			]
		),
		color,
	)


## Estandarte colgando de una barra, con la punta en V abajo.
static func _add_banner(layer: BackdropDesign.Layer, x: float, top: float, color: Color) -> void:
	var half: float = BANNER_SIZE.x * 0.5
	var bottom: float = top + BANNER_SIZE.y
	ThemeScenery.add_bar(
		layer,
		Vector2(x - half - 10.0, top),
		Vector2(x + half + 10.0, top),
		6.0,
		color,
	)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - half, top),
				Vector2(x + half, top),
				Vector2(x + half, bottom),
				Vector2(x, bottom - BANNER_NOTCH),
				Vector2(x - half, bottom),
			]
		),
		color,
	)
