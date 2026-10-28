class_name FactoryBackdrop
extends RefCounted
## El paisaje de los mapas de la Fabrica (sub-fase 10b, docs/ESTILO.md "Arte definitivo"), en silueta:
##   - lejos, una hilera de naves (tejado plano, a dos aguas o en diente de sierra) con chimeneas y
##     depositos de agua en alto;
##   - en medio, silos con cupula, engranajes medio enterrados y tramos de tuberia sobre pilares (mas
##     bajos en el centro);
##   - cerca y solo a los lados, torres de celosia (algunas con brazo de grua y gancho) y engranajes
##     grandes.
## Lo dibuja ThemeScenery (capas en pantalla, paralaje, colores y reglas comunes).

const SEED: int = 3511
## Suelo de cada capa, de la lejana a la cercana.
const GROUND_Y: Array[float] = [1000.0, 1040.0, 1085.0]
## Naves: ancho, alto y hueco entre una y otra; alto del tejado (dientes y dos aguas).
const HALL_WIDTH: Vector2 = Vector2(150.0, 300.0)
const HALL_HEIGHT: Vector2 = Vector2(130.0, 290.0)
const HALL_GAP: Vector2 = Vector2(0.0, 70.0)
const ROOF_HEIGHT: Vector2 = Vector2(26.0, 44.0)
const SAW_TEETH: Vector2i = Vector2i(3, 5)
## Chimeneas: cuantas, ancho y alto.
const CHIMNEY_COUNT: int = 9
const CHIMNEY_WIDTH: Vector2 = Vector2(26.0, 40.0)
const CHIMNEY_HEIGHT: Vector2 = Vector2(330.0, 560.0)
const CHIMNEY_CAP: float = 12.0
## Depositos de agua: cuantos, altura de las patas y tamano del deposito.
const TOWER_COUNT: int = 3
const TOWER_LEGS: Vector2 = Vector2(200.0, 290.0)
const TANK_SIZE: Vector2 = Vector2(96.0, 66.0)
## Capa media: silos, engranajes y tuberias.
const SILO_COUNT: int = 7
const SILO_WIDTH: Vector2 = Vector2(110.0, 170.0)
const SILO_HEIGHT: Vector2 = Vector2(200.0, 330.0)
const GEAR_COUNT: int = 4
const GEAR_RADIUS: Vector2 = Vector2(90.0, 150.0)
const GEAR_TEETH: Vector2i = Vector2i(10, 14)
const GEAR_INNER: float = 0.8
const PIPE_RUNS: int = 4
const PIPE_LENGTH: Vector2 = Vector2(400.0, 800.0)
const PIPE_HEIGHT: Vector2 = Vector2(110.0, 220.0)
const PIPE_WIDTH: float = 16.0
const PIPE_SUPPORT_EVERY: float = 180.0
const PIPE_FLANGE_EVERY: float = 120.0
const MID_CENTER_SCALE: float = 0.7
## Capa cercana (solo a los lados): torres de celosia y engranajes grandes.
const NEAR_SIDE_GAP: float = 640.0
const TRUSS_COUNT: int = 6
const TRUSS_WIDTH: Vector2 = Vector2(70.0, 100.0)
const TRUSS_HEIGHT: Vector2 = Vector2(520.0, 700.0)
const TRUSS_BEAM: float = 10.0
const TRUSS_BRACE: float = 5.0
const CRANE_ARM: Vector2 = Vector2(150.0, 220.0)
const CRANE_CHAIN: Vector2 = Vector2(120.0, 260.0)
const NEAR_GEAR_COUNT: int = 4
const NEAR_GEAR_RADIUS: Vector2 = Vector2(150.0, 210.0)


## Las tres capas, de la lejana a la cercana. Siempre las mismas.
static func build_layers() -> Array[BackdropDesign.Layer]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var layers: Array[BackdropDesign.Layer] = []
	for index: int in ThemeScenery.LAYER_COUNT:
		var layer: BackdropDesign.Layer = BackdropDesign.Layer.new()
		var color: Color = ThemeScenery.layer_color(LevelTheme.Id.FACTORY, index)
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
	for x: float in ThemeScenery.spread(CHIMNEY_COUNT, rng):
		_add_chimney(layer, x, base, color, rng)
	var left: float = ThemeScenery.SPAN_LEFT
	while left < ThemeScenery.SPAN_RIGHT:
		var width: float = rng.randf_range(HALL_WIDTH.x, HALL_WIDTH.y)
		_add_hall(layer, left, base, width, color, rng)
		left += width + rng.randf_range(HALL_GAP.x, HALL_GAP.y)
	for x: float in ThemeScenery.spread(TOWER_COUNT, rng):
		_add_water_tower(layer, x, base, color, rng)


static func _add_middle(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[1]
	for x: float in ThemeScenery.spread(PIPE_RUNS, rng):
		_add_pipe_run(layer, x, base, color, rng)
	for x: float in ThemeScenery.spread(SILO_COUNT, rng):
		var low: float = ThemeScenery.center_scale(x, MID_CENTER_SCALE)
		var width: float = rng.randf_range(SILO_WIDTH.x, SILO_WIDTH.y)
		var height: float = rng.randf_range(SILO_HEIGHT.x, SILO_HEIGHT.y) * low
		_add_silo(layer, x, base, width, height, color)
	for x: float in ThemeScenery.spread(GEAR_COUNT, rng):
		var radius: float = rng.randf_range(GEAR_RADIUS.x, GEAR_RADIUS.y)
		radius *= ThemeScenery.center_scale(x, MID_CENTER_SCALE)
		var teeth: int = rng.randi_range(GEAR_TEETH.x, GEAR_TEETH.y)
		_add_gear(layer, Vector2(x, base - radius * 0.45), radius, teeth, color)


static func _add_near(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[ThemeScenery.NEAR]
	for x: float in ThemeScenery.spread_sides(NEAR_GEAR_COUNT, NEAR_SIDE_GAP, rng):
		var radius: float = rng.randf_range(NEAR_GEAR_RADIUS.x, NEAR_GEAR_RADIUS.y)
		var teeth: int = rng.randi_range(GEAR_TEETH.x, GEAR_TEETH.y)
		_add_gear(layer, Vector2(x, base + radius * 0.3), radius, teeth, color)
	for x: float in ThemeScenery.spread_sides(TRUSS_COUNT, NEAR_SIDE_GAP, rng):
		_add_truss(layer, x, base, color, rng)


## Nave de `width` de ancho que empieza en `left`, con tejado plano, a dos aguas o en diente de sierra.
static func _add_hall(
	layer: BackdropDesign.Layer,
	left: float,
	base: float,
	width: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var right: float = left + width
	var top: float = base - rng.randf_range(HALL_HEIGHT.x, HALL_HEIGHT.y)
	var roof: float = rng.randf_range(ROOF_HEIGHT.x, ROOF_HEIGHT.y)
	var outline: PackedVector2Array = PackedVector2Array(
		[Vector2(left, base), Vector2(right, base), Vector2(right, top)]
	)
	match rng.randi_range(0, 2):
		0:
			pass
		1:
			outline.append(Vector2((left + right) * 0.5, top - roof))
		_:
			var teeth: int = rng.randi_range(SAW_TEETH.x, SAW_TEETH.y)
			var tooth: float = width / teeth
			for index: int in teeth:
				var tooth_right: float = right - tooth * index
				outline.append(Vector2(tooth_right, top - roof))
				outline.append(Vector2(tooth_right - tooth, top))
	outline.append(Vector2(left, top))
	ThemeScenery.add_polygon(layer, outline, color)


static func _add_chimney(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var width: float = rng.randf_range(CHIMNEY_WIDTH.x, CHIMNEY_WIDTH.y)
	var height: float = minf(
		rng.randf_range(CHIMNEY_HEIGHT.x, CHIMNEY_HEIGHT.y),
		base - ThemeScenery.TOP_CLEAR - CHIMNEY_CAP,
	)
	ThemeScenery.add_box(layer, x, base, width, height, color)
	ThemeScenery.add_box(layer, x, base - height + CHIMNEY_CAP, width + 10.0, CHIMNEY_CAP, color)
	ThemeScenery.add_box(layer, x, base - height * 0.55, width + 6.0, 8.0, color)


## Deposito de agua sobre cuatro patas (se ven dos) con tejado en punta.
static func _add_water_tower(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var legs: float = rng.randf_range(TOWER_LEGS.x, TOWER_LEGS.y)
	var half: float = TANK_SIZE.x * 0.5
	var tank_bottom: float = base - legs
	ThemeScenery.add_bar(
		layer,
		Vector2(x - half, base),
		Vector2(x - half + 14.0, tank_bottom),
		6.0,
		color,
	)
	ThemeScenery.add_bar(
		layer,
		Vector2(x + half, base),
		Vector2(x + half - 14.0, tank_bottom),
		6.0,
		color,
	)
	ThemeScenery.add_bar(
		layer,
		Vector2(x - half + 7.0, base - legs * 0.5),
		Vector2(x + half - 7.0, base - legs * 0.5),
		4.0,
		color,
	)
	ThemeScenery.add_box(layer, x, tank_bottom + 2.0, TANK_SIZE.x, TANK_SIZE.y, color)
	var roof: float = tank_bottom - TANK_SIZE.y + 2.0
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[Vector2(x - half - 6.0, roof), Vector2(x + half + 6.0, roof), Vector2(x, roof - 28.0)]
		),
		color,
	)


## Silo: cuerpo, cupula baja y una escalera por un lado.
static func _add_silo(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	width: float,
	height: float,
	color: Color,
) -> void:
	var half: float = width * 0.5
	var top: float = base - height
	ThemeScenery.add_box(layer, x, base, width, height, color)
	var dome: PackedVector2Array = PackedVector2Array()
	for step: int in 9:
		var angle: float = PI + PI * step / 8.0
		dome.append(Vector2(x, top) + Vector2(cos(angle) * half, sin(angle) * half * 0.45))
	ThemeScenery.add_polygon(layer, dome, color)
	ThemeScenery.add_bar(
		layer,
		Vector2(x + half + 8.0, base),
		Vector2(x + half + 8.0, top - 10.0),
		4.0,
		color,
	)


## Engranaje en silueta: un disco con `teeth` dientes.
static func _add_gear(
	layer: BackdropDesign.Layer,
	center: Vector2,
	radius: float,
	teeth: int,
	color: Color,
) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	var inner: float = radius * GEAR_INNER
	var step: float = TAU / teeth
	for tooth: int in teeth:
		var angle: float = step * tooth
		outline.append(center + Vector2.from_angle(angle) * inner)
		outline.append(center + Vector2.from_angle(angle + step * 0.15) * radius)
		outline.append(center + Vector2.from_angle(angle + step * 0.45) * radius)
		outline.append(center + Vector2.from_angle(angle + step * 0.6) * inner)
	ThemeScenery.add_polygon(layer, outline, color)


## Tramo de tuberia en alto sobre pilares, con bridas, que baja al suelo por un extremo.
static func _add_pipe_run(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var length: float = rng.randf_range(PIPE_LENGTH.x, PIPE_LENGTH.y)
	var height: float = rng.randf_range(PIPE_HEIGHT.x, PIPE_HEIGHT.y)
	height *= ThemeScenery.center_scale(x, MID_CENTER_SCALE)
	var y: float = base - height
	var left: float = x - length * 0.5
	var right: float = x + length * 0.5
	ThemeScenery.add_bar(layer, Vector2(left, y), Vector2(right, y), PIPE_WIDTH, color)
	ThemeScenery.add_bar(
		layer,
		Vector2(right - PIPE_WIDTH * 0.5, y),
		Vector2(right - PIPE_WIDTH * 0.5, base),
		PIPE_WIDTH,
		color,
	)
	var support: float = left + PIPE_SUPPORT_EVERY * 0.5
	while support < right - PIPE_WIDTH:
		ThemeScenery.add_bar(layer, Vector2(support, y), Vector2(support, base), 7.0, color)
		support += PIPE_SUPPORT_EVERY
	var flange: float = left + PIPE_FLANGE_EVERY * 0.5
	while flange < right - PIPE_WIDTH:
		ThemeScenery.add_box(layer, flange, y + PIPE_WIDTH, 10.0, PIPE_WIDTH * 2.0, color)
		flange += PIPE_FLANGE_EVERY


## Torre de celosia: dos largueros, aspas en cada tramo y una plataforma arriba; la mitad, con un
## brazo de grua hacia el centro y un gancho colgando.
static func _add_truss(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var width: float = rng.randf_range(TRUSS_WIDTH.x, TRUSS_WIDTH.y)
	var height: float = minf(
		rng.randf_range(TRUSS_HEIGHT.x, TRUSS_HEIGHT.y),
		base - ThemeScenery.TOP_CLEAR - TRUSS_BEAM,
	)
	var half: float = width * 0.5
	var top: float = base - height
	ThemeScenery.add_bar(layer, Vector2(x - half, base), Vector2(x - half, top), TRUSS_BEAM, color)
	ThemeScenery.add_bar(layer, Vector2(x + half, base), Vector2(x + half, top), TRUSS_BEAM, color)
	var bays: int = maxi(1, roundi(height / width))
	var bay: float = height / bays
	for index: int in bays:
		var low: float = base - bay * index
		var high: float = low - bay
		ThemeScenery.add_bar(
			layer,
			Vector2(x - half, low),
			Vector2(x + half, high),
			TRUSS_BRACE,
			color,
		)
		ThemeScenery.add_bar(
			layer,
			Vector2(x + half, low),
			Vector2(x - half, high),
			TRUSS_BRACE,
			color,
		)
		ThemeScenery.add_bar(
			layer,
			Vector2(x - half, high),
			Vector2(x + half, high),
			TRUSS_BRACE,
			color,
		)
	ThemeScenery.add_box(layer, x, top + TRUSS_BEAM, width + 24.0, TRUSS_BEAM, color)
	if rng.randf() < 0.5:
		return
	var toward: float = signf(ThemeScenery.REFERENCE.x * 0.5 - x)
	var arm: float = rng.randf_range(CRANE_ARM.x, CRANE_ARM.y)
	var tip: float = x + toward * (half + arm)
	ThemeScenery.add_bar(
		layer,
		Vector2(x, top + TRUSS_BEAM * 1.5),
		Vector2(tip, top + TRUSS_BEAM * 1.5),
		TRUSS_BEAM,
		color,
	)
	ThemeScenery.add_bar(layer, Vector2(x, top), Vector2(tip, top + TRUSS_BEAM), TRUSS_BRACE, color)
	var hook_x: float = tip - toward * 14.0
	var chain_end: float = top + TRUSS_BEAM * 2.0 + rng.randf_range(CRANE_CHAIN.x, CRANE_CHAIN.y)
	ThemeScenery.add_bar(
		layer,
		Vector2(hook_x, top + TRUSS_BEAM * 2.0),
		Vector2(hook_x, chain_end),
		3.0,
		color,
	)
	ThemeScenery.add_box(layer, hook_x, chain_end + 14.0, 20.0, 16.0, color)
	ThemeScenery.add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(hook_x - 3.0, chain_end + 14.0),
				Vector2(hook_x + 3.0, chain_end + 14.0),
				Vector2(hook_x + 11.0, chain_end + 30.0),
				Vector2(hook_x, chain_end + 40.0),
				Vector2(hook_x - 9.0, chain_end + 32.0),
				Vector2(hook_x - 4.0, chain_end + 30.0),
				Vector2(hook_x, chain_end + 33.0),
				Vector2(hook_x + 4.0, chain_end + 29.0),
			]
		),
		color,
	)
