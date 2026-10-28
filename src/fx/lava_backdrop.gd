class_name LavaBackdrop
extends RefCounted
## El paisaje de los mapas de la Lava (sub-fase 10e, docs/ESTILO.md "Arte definitivo"), en silueta:
##   - lejos, una cordillera con volcanes de crater abierto y columnas de humo que suben de ellos;
##   - en medio, agujas de roca, penascos y algun arco de roca (mas bajos en el centro);
##   - cerca y solo a los lados, grupos de columnas de basalto de alturas escalonadas.
## Lo dibuja ThemeScenery (capas en pantalla, paralaje, colores y reglas comunes).

const SEED: int = 8117
## Suelo de cada capa, de la lejana a la cercana.
const GROUND_Y: Array[float] = [1000.0, 1040.0, 1085.0]
## Capa lejana: cordillera (paso y alto de los picos), volcanes y humo.
const RIDGE_STEP: Vector2 = Vector2(70.0, 160.0)
const RIDGE_HEIGHT: Vector2 = Vector2(60.0, 190.0)
const VOLCANO_COUNT: int = 4
const VOLCANO_HEIGHT: Vector2 = Vector2(300.0, 430.0)
const VOLCANO_SLOPE: float = 1.25
const CRATER: Vector2 = Vector2(70.0, 26.0)
const SMOKE_PUFFS: int = 6
const SMOKE_RADIUS: Vector2 = Vector2(22.0, 46.0)
## Capa media: agujas, penascos y arcos.
const SPIRE_COUNT: int = 9
const SPIRE_HEIGHT: Vector2 = Vector2(170.0, 360.0)
const SPIRE_WIDTH: Vector2 = Vector2(50.0, 90.0)
const BOULDER_COUNT: int = 8
const ARCH_COUNT: int = 2
const MID_CENTER_SCALE: float = 0.6
## Capa cercana (solo a los lados): columnas de basalto.
const NEAR_SIDE_GAP: float = 620.0
const CLUSTER_COUNT: int = 4
const COLUMN_COUNT: Vector2i = Vector2i(4, 7)
const COLUMN_WIDTH: Vector2 = Vector2(34.0, 52.0)
const COLUMN_HEIGHT: Vector2 = Vector2(220.0, 620.0)


## Las tres capas, de la lejana a la cercana. Siempre las mismas.
static func build_layers() -> Array[BackdropDesign.Layer]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var layers: Array[BackdropDesign.Layer] = []
	for index: int in ThemeScenery.LAYER_COUNT:
		var layer: BackdropDesign.Layer = BackdropDesign.Layer.new()
		var color: Color = ThemeScenery.layer_color(LevelTheme.Id.LAVA, index)
		ThemeScenery.add_flat_ground(layer, GROUND_Y[index], color)
		match index:
			0:
				_add_far(layer, color, rng)
			1:
				_add_middle(layer, color, rng)
			_:
				_add_near(layer, color, rng)
		layers.append(layer)
	return layers


static func _add_far(layer: BackdropDesign.Layer, color: Color, rng: RandomNumberGenerator) -> void:
	var base: float = GROUND_Y[0]
	# Cordillera: una linea de picos de lado a lado.
	var ridge: PackedVector2Array = PackedVector2Array(
		[Vector2(ThemeScenery.SPAN_LEFT, base - 40.0)]
	)
	var x: float = ThemeScenery.SPAN_LEFT
	while x < ThemeScenery.SPAN_RIGHT:
		x = minf(x + rng.randf_range(RIDGE_STEP.x, RIDGE_STEP.y), ThemeScenery.SPAN_RIGHT)
		ridge.append(Vector2(x, base - rng.randf_range(RIDGE_HEIGHT.x, RIDGE_HEIGHT.y)))
	ThemeScenery.add_ground(layer, ridge, color)
	for volcano_x: float in ThemeScenery.spread(VOLCANO_COUNT, rng):
		_add_volcano(layer, volcano_x, base, color, rng)


static func _add_middle(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[1] + 6.0
	for x: float in ThemeScenery.spread(ARCH_COUNT, rng):
		_add_arch(layer, x, base, color, rng)
	for x: float in ThemeScenery.spread(SPIRE_COUNT, rng):
		var low: float = ThemeScenery.center_scale(x, MID_CENTER_SCALE)
		var height: float = rng.randf_range(SPIRE_HEIGHT.x, SPIRE_HEIGHT.y) * low
		var width: float = rng.randf_range(SPIRE_WIDTH.x, SPIRE_WIDTH.y)
		_add_spire(layer, x, base, width, height, color, rng)
	for x: float in ThemeScenery.spread(BOULDER_COUNT, rng):
		var radius: float = rng.randf_range(30.0, 70.0)
		_add_rock(layer, Vector2(x, base - radius * 0.4), radius, color, rng)


static func _add_near(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[ThemeScenery.NEAR] + 6.0
	for x: float in ThemeScenery.spread_sides(CLUSTER_COUNT, NEAR_SIDE_GAP, rng):
		_add_columns(layer, x, base, color, rng)


## Volcan de crater abierto con una columna de humo que sube y se va a un lado.
static func _add_volcano(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var height: float = rng.randf_range(VOLCANO_HEIGHT.x, VOLCANO_HEIGHT.y)
	var half: float = height * VOLCANO_SLOPE
	var top: float = base - height
	var rim: float = CRATER.x * 0.5
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - half, base),
				Vector2(x + half, base),
				Vector2(x + rim, top),
				Vector2(x + rim * 0.35, top + CRATER.y),
				Vector2(x - rim * 0.35, top + CRATER.y),
				Vector2(x - rim, top),
			]
		),
		color,
	)
	var drift: float = 1.0 if rng.randf() < 0.5 else -1.0
	var center: Vector2 = Vector2(x, top + 6.0)
	for puff: int in SMOKE_PUFFS:
		var t: float = float(puff) / (SMOKE_PUFFS - 1)
		var radius: float = lerpf(SMOKE_RADIUS.x, SMOKE_RADIUS.y, t)
		center += Vector2(drift * rng.randf_range(4.0, 22.0), -radius * 0.9)
		if center.y - radius < ThemeScenery.TOP_CLEAR:
			break
		ThemeScenery.add_circle(layer, center, radius, color)


## Aguja de roca: un perfil irregular que se estrecha hacia arriba.
static func _add_spire(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	width: float,
	height: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var steps: int = 6
	var right: PackedVector2Array = PackedVector2Array()
	var left: PackedVector2Array = PackedVector2Array()
	for step: int in steps:
		var t: float = float(step) / steps
		var half: float = width * 0.5 * (1.0 - t * 0.85)
		var y: float = base - height * t
		right.append(Vector2(x + half + rng.randf_range(-6.0, 6.0), y))
		left.append(Vector2(x - half + rng.randf_range(-6.0, 6.0), y))
	var outline: PackedVector2Array = right
	outline.append(Vector2(x + rng.randf_range(-8.0, 8.0), base - height))
	left.reverse()
	outline.append_array(left)
	ThemeScenery.add_polygon(layer, outline, color)


## Penasco: un poligono irregular casi redondo.
static func _add_rock(
	layer: BackdropDesign.Layer,
	center: Vector2,
	radius: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	var corners: int = 9
	for corner: int in corners:
		var angle: float = TAU * corner / corners
		var reach: float = radius * rng.randf_range(0.75, 1.0)
		outline.append(center + Vector2(cos(angle) * reach * 1.3, sin(angle) * reach))
	ThemeScenery.add_polygon(layer, outline, color)


## Arco de roca: una banda en semicirculo sobre dos patas.
static func _add_arch(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var span: float = rng.randf_range(160.0, 240.0)
	var thick: float = rng.randf_range(34.0, 50.0)
	var legs: float = rng.randf_range(60.0, 120.0)
	var center: Vector2 = Vector2(x, base - legs)
	var outer: float = span * 0.5 + thick
	var inner: float = span * 0.5
	var outline: PackedVector2Array = PackedVector2Array(
		[Vector2(x - outer, base), Vector2(x - inner, base)]
	)
	for step: int in 13:
		var angle: float = PI + PI * step / 12.0
		outline.append(center + Vector2(cos(angle), sin(angle)) * inner)
	outline.append(Vector2(x + inner, base))
	outline.append(Vector2(x + outer, base))
	for step: int in range(12, -1, -1):
		var angle: float = PI + PI * step / 12.0
		var wobble: float = 1.0 + 0.06 * sin(step * 2.3)
		outline.append(center + Vector2(cos(angle), sin(angle)) * outer * wobble)
	ThemeScenery.add_polygon(layer, outline, color)


## Grupo de columnas de basalto pegadas, de alturas escalonadas y con la cara de arriba inclinada.
static func _add_columns(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var count: int = rng.randi_range(COLUMN_COUNT.x, COLUMN_COUNT.y)
	var widths: PackedFloat32Array = PackedFloat32Array()
	var total: float = 0.0
	for column: int in count:
		widths.append(rng.randf_range(COLUMN_WIDTH.x, COLUMN_WIDTH.y))
		total += widths[column]
	var left: float = x - total * 0.5
	var peak: int = rng.randi_range(0, count - 1)
	for column: int in count:
		var width: float = widths[column]
		var rise: float = 1.0 - absf(column - peak) / float(count)
		var height: float = minf(
			lerpf(COLUMN_HEIGHT.x, COLUMN_HEIGHT.y, rise) * rng.randf_range(0.85, 1.0),
			base - ThemeScenery.TOP_CLEAR - 20.0,
		)
		var top: float = base - height
		var slant: float = rng.randf_range(-14.0, 14.0)
		ThemeScenery.add_polygon(
			layer,
			PackedVector2Array(
				[
					Vector2(left + 1.0, base),
					Vector2(left + width - 1.0, base),
					Vector2(left + width - 1.0, top + slant),
					Vector2(left + width * 0.5, top - 6.0),
					Vector2(left + 1.0, top - slant),
				]
			),
			color,
		)
		left += width
