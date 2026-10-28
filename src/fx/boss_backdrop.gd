class_name BossBackdrop
extends RefCounted
## El paisaje de los mapas de los Jefes (sub-fase 10g, docs/ESTILO.md "Arte definitivo"): el salon que
## guarda el trono, en silueta:
##   - lejos, una columnata con arcos de medio punto y una cornisa corrida;
##   - en medio, una escalinata ancha en el centro, braseros con su llama y estandartes largos a los
##     lados;
##   - cerca y solo a los lados, columnas enormes con basa y capitel y lamparas de hierro colgando de
##     cadenas.
## Lo dibuja ThemeScenery (capas en pantalla, paralaje, colores y reglas comunes).

const SEED: int = 1061
## Suelo de cada capa, de la lejana a la cercana.
const GROUND_Y: Array[float] = [1000.0, 1040.0, 1085.0]
## Capa lejana: columnata (cada cuanto una columna, su grueso y su alto) y arcos.
const COLONNADE_EVERY: float = 170.0
const COLUMN_WIDTH: float = 30.0
const COLUMN_HEIGHT: float = 330.0
const ARCH_THICK: float = 22.0
const CORNICE: float = 18.0
## Capa media: escalinata, braseros y estandartes.
const STAIR_WIDTH: float = 1000.0
const STAIR_STEPS: int = 4
const STAIR_STEP: Vector2 = Vector2(60.0, 16.0)
const BRAZIER_COUNT: int = 4
const BRAZIER_HEIGHT: Vector2 = Vector2(110.0, 150.0)
const BANNER_COUNT: int = 4
const BANNER_SIZE: Vector2 = Vector2(70.0, 300.0)
const BANNER_SIDE_GAP: float = 520.0
## Capa cercana (solo a los lados): columnas grandes y lamparas.
const NEAR_SIDE_GAP: float = 680.0
const NEAR_COLUMN_COUNT: int = 4
const NEAR_COLUMN_WIDTH: Vector2 = Vector2(110.0, 140.0)
const LAMP_COUNT: int = 2
const LAMP_CHAIN: Vector2 = Vector2(160.0, 280.0)


## Las tres capas, de la lejana a la cercana. Siempre las mismas.
static func build_layers() -> Array[BackdropDesign.Layer]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var layers: Array[BackdropDesign.Layer] = []
	for index: int in ThemeScenery.LAYER_COUNT:
		var layer: BackdropDesign.Layer = BackdropDesign.Layer.new()
		var color: Color = ThemeScenery.layer_color(LevelTheme.Id.BOSS, index)
		ThemeScenery.add_flat_ground(layer, GROUND_Y[index], color)
		match index:
			0:
				_add_far(layer, color)
			1:
				_add_middle(layer, color, rng)
			_:
				_add_near(layer, color, rng)
		layers.append(layer)
	return layers


## Columnata: columnas iguales unidas por arcos y una cornisa por encima de todo.
static func _add_far(layer: BackdropDesign.Layer, color: Color) -> void:
	var base: float = GROUND_Y[0]
	var spring: float = base - COLUMN_HEIGHT
	var radius: float = (COLONNADE_EVERY - COLUMN_WIDTH) * 0.5
	var x: float = ThemeScenery.SPAN_LEFT
	while x <= ThemeScenery.SPAN_RIGHT:
		ThemeScenery.add_box(layer, x, base, COLUMN_WIDTH, COLUMN_HEIGHT, color)
		ThemeScenery.add_box(layer, x, base, COLUMN_WIDTH + 12.0, 12.0, color)
		ThemeScenery.add_box(layer, x, spring + 10.0, COLUMN_WIDTH + 14.0, 12.0, color)
		_add_arch(layer, Vector2(x + COLONNADE_EVERY * 0.5, spring), radius, ARCH_THICK, color)
		x += COLONNADE_EVERY
	var cornice: float = spring - radius - ARCH_THICK
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(ThemeScenery.SPAN_LEFT, cornice + 2.0),
				Vector2(ThemeScenery.SPAN_RIGHT, cornice + 2.0),
				Vector2(ThemeScenery.SPAN_RIGHT, cornice - CORNICE),
				Vector2(ThemeScenery.SPAN_LEFT, cornice - CORNICE),
			]
		),
		color,
	)


static func _add_middle(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[1]
	var middle: float = ThemeScenery.REFERENCE.x * 0.5
	for step: int in STAIR_STEPS:
		var width: float = STAIR_WIDTH - step * STAIR_STEP.x * 2.0
		ThemeScenery.add_box(
			layer,
			middle,
			base - step * STAIR_STEP.y + 1.0,
			width,
			STAIR_STEP.y + 1.0,
			color,
		)
	var placed: int = 0
	for x: float in ThemeScenery.spread(BRAZIER_COUNT + 2, rng):
		if absf(x - middle) < STAIR_WIDTH * 0.5 + 40.0 or placed >= BRAZIER_COUNT:
			continue
		_add_brazier(layer, x, base, rng.randf_range(BRAZIER_HEIGHT.x, BRAZIER_HEIGHT.y), color)
		placed += 1
	for x: float in ThemeScenery.spread_sides(BANNER_COUNT, BANNER_SIDE_GAP, rng):
		_add_banner(layer, x, ThemeScenery.TOP_CLEAR + 30.0, color)


static func _add_near(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[ThemeScenery.NEAR]
	for x: float in ThemeScenery.spread_sides(NEAR_COLUMN_COUNT, NEAR_SIDE_GAP, rng):
		var width: float = rng.randf_range(NEAR_COLUMN_WIDTH.x, NEAR_COLUMN_WIDTH.y)
		_add_column(layer, x, base, width, color)
	for x: float in ThemeScenery.spread_sides(LAMP_COUNT, NEAR_SIDE_GAP - 120.0, rng):
		var chain: float = rng.randf_range(LAMP_CHAIN.x, LAMP_CHAIN.y)
		_add_lamp(layer, x, ThemeScenery.TOP_CLEAR, chain, color)


## Arco de medio punto: una banda en semicirculo de `thick` de grueso que nace a la altura de `center`.
static func _add_arch(
	layer: BackdropDesign.Layer,
	center: Vector2,
	radius: float,
	thick: float,
	color: Color,
) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	var steps: int = 12
	for step: int in steps + 1:
		var angle: float = PI + PI * step / steps
		outline.append(center + Vector2(cos(angle), sin(angle)) * radius)
	for step: int in range(steps, -1, -1):
		var angle: float = PI + PI * step / steps
		outline.append(center + Vector2(cos(angle), sin(angle)) * (radius + thick))
	ThemeScenery.add_polygon(layer, outline, color)


## Columna grande: basa, fuste y capitel, hasta casi la franja de arriba.
static func _add_column(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	width: float,
	color: Color,
) -> void:
	var top: float = ThemeScenery.TOP_CLEAR + 4.0
	ThemeScenery.add_box(layer, x, base, width + 40.0, 26.0, color)
	ThemeScenery.add_box(layer, x, base - 24.0, width + 20.0, 18.0, color)
	ThemeScenery.add_box(layer, x, base - 40.0, width, base - 40.0 - top - 46.0, color)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - width * 0.5, top + 48.0),
				Vector2(x + width * 0.5, top + 48.0),
				Vector2(x + width * 0.5 + 24.0, top + 22.0),
				Vector2(x - width * 0.5 - 24.0, top + 22.0),
			]
		),
		color,
	)
	ThemeScenery.add_box(layer, x, top + 24.0, width + 60.0, 24.0, color)


## Brasero: pie de tres patas, cuenco y una llama en silueta.
static func _add_brazier(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	height: float,
	color: Color,
) -> void:
	var bowl: float = base - height
	ThemeScenery.add_bar(layer, Vector2(x - 26.0, base), Vector2(x - 6.0, bowl), 6.0, color)
	ThemeScenery.add_bar(layer, Vector2(x + 26.0, base), Vector2(x + 6.0, bowl), 6.0, color)
	ThemeScenery.add_bar(layer, Vector2(x, base), Vector2(x, bowl), 6.0, color)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - 40.0, bowl - 26.0),
				Vector2(x + 40.0, bowl - 26.0),
				Vector2(x + 18.0, bowl + 4.0),
				Vector2(x - 18.0, bowl + 4.0),
			]
		),
		color,
	)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - 30.0, bowl - 24.0),
				Vector2(x - 20.0, bowl - 58.0),
				Vector2(x - 8.0, bowl - 44.0),
				Vector2(x + 2.0, bowl - 84.0),
				Vector2(x + 12.0, bowl - 48.0),
				Vector2(x + 22.0, bowl - 64.0),
				Vector2(x + 30.0, bowl - 24.0),
			]
		),
		color,
	)


## Estandarte largo colgado de una barra, con la punta en V.
static func _add_banner(layer: BackdropDesign.Layer, x: float, top: float, color: Color) -> void:
	var half: float = BANNER_SIZE.x * 0.5
	var bottom: float = top + BANNER_SIZE.y
	ThemeScenery.add_bar(
		layer,
		Vector2(x - half - 12.0, top),
		Vector2(x + half + 12.0, top),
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
				Vector2(x, bottom - 30.0),
				Vector2(x - half, bottom),
			]
		),
		color,
	)


## Lampara de hierro: cadena desde arriba y un aro con velas.
static func _add_lamp(
	layer: BackdropDesign.Layer,
	x: float,
	top: float,
	chain: float,
	color: Color,
) -> void:
	var ring: float = top + chain
	ThemeScenery.add_bar(layer, Vector2(x, top), Vector2(x, ring), 4.0, color)
	ThemeScenery.add_bar(layer, Vector2(x, ring - 50.0), Vector2(x - 60.0, ring), 3.0, color)
	ThemeScenery.add_bar(layer, Vector2(x, ring - 50.0), Vector2(x + 60.0, ring), 3.0, color)
	ThemeScenery.add_box(layer, x, ring + 8.0, 130.0, 10.0, color)
	for candle: int in 5:
		var candle_x: float = x - 52.0 + candle * 26.0
		ThemeScenery.add_box(layer, candle_x, ring - 1.0, 7.0, 18.0, color)
		ThemeScenery.add_polygon(
			layer,
			PackedVector2Array(
				[
					Vector2(candle_x - 4.0, ring - 19.0),
					Vector2(candle_x + 4.0, ring - 19.0),
					Vector2(candle_x, ring - 31.0),
				]
			),
			color,
		)
