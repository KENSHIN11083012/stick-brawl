class_name LaserBackdrop
extends RefCounted
## El paisaje de los mapas del Laser (sub-fase 10d, docs/ESTILO.md "Arte definitivo"): el laboratorio que
## intento analizar la corona, en silueta:
##   - lejos, edificios del complejo con cupulas de observatorio, torres de refrigeracion y mastiles
##     con antenas parabolicas;
##   - en medio, bobinas de Tesla, tanques de cristal en forma de capsula y tubos (mas bajos en el
##     centro);
##   - cerca y solo a los lados, armarios de servidores con mazos de cables colgando y brazos roboticos
##     que apuntan hacia el centro.
## Lo dibuja ThemeScenery (capas en pantalla, paralaje, colores y reglas comunes).

const SEED: int = 6203
## Suelo de cada capa, de la lejana a la cercana.
const GROUND_Y: Array[float] = [1000.0, 1040.0, 1085.0]
## Capa lejana: bloques, cupulas, torres de refrigeracion y antenas.
const BLOCK_WIDTH: Vector2 = Vector2(130.0, 260.0)
const BLOCK_HEIGHT: Vector2 = Vector2(90.0, 210.0)
const BLOCK_GAP: Vector2 = Vector2(20.0, 120.0)
const DOME_SHARE: float = 0.35
const COOLER_COUNT: int = 4
const COOLER_WIDTH: Vector2 = Vector2(120.0, 170.0)
const COOLER_HEIGHT: Vector2 = Vector2(200.0, 290.0)
const MAST_COUNT: int = 6
const MAST_HEIGHT: Vector2 = Vector2(300.0, 520.0)
const DISH_RADIUS: Vector2 = Vector2(28.0, 46.0)
## Capa media: bobinas, capsulas y tubos.
const COIL_COUNT: int = 4
const COIL_HEIGHT: Vector2 = Vector2(260.0, 380.0)
const COIL_RINGS: int = 7
const CAPSULE_COUNT: int = 6
const CAPSULE_WIDTH: Vector2 = Vector2(80.0, 120.0)
const CAPSULE_HEIGHT: Vector2 = Vector2(170.0, 260.0)
const TUBE_COUNT: int = 5
const MID_CENTER_SCALE: float = 0.65
## Capa cercana (solo a los lados): armarios y brazos.
const NEAR_SIDE_GAP: float = 640.0
const RACK_COUNT: int = 4
const RACK_WIDTH: Vector2 = Vector2(120.0, 170.0)
const RACK_HEIGHT: Vector2 = Vector2(440.0, 600.0)
const CABLE_COUNT: Vector2i = Vector2i(2, 4)
const ARM_COUNT: int = 2
const ARM_SEGMENT: Vector2 = Vector2(150.0, 190.0)
const ARM_WIDTH: float = 22.0


## Las tres capas, de la lejana a la cercana. Siempre las mismas.
static func build_layers() -> Array[BackdropDesign.Layer]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var layers: Array[BackdropDesign.Layer] = []
	for index: int in ThemeScenery.LAYER_COUNT:
		var layer: BackdropDesign.Layer = BackdropDesign.Layer.new()
		var color: Color = ThemeScenery.layer_color(LevelTheme.Id.LASER, index)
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
	for x: float in ThemeScenery.spread(MAST_COUNT, rng):
		_add_mast(layer, x, base, color, rng)
	for x: float in ThemeScenery.spread(COOLER_COUNT, rng):
		_add_cooler(layer, x, base, color, rng)
	var left: float = ThemeScenery.SPAN_LEFT
	while left < ThemeScenery.SPAN_RIGHT:
		var width: float = rng.randf_range(BLOCK_WIDTH.x, BLOCK_WIDTH.y)
		var height: float = rng.randf_range(BLOCK_HEIGHT.x, BLOCK_HEIGHT.y)
		var x: float = left + width * 0.5
		ThemeScenery.add_box(layer, x, base, width, height, color)
		if rng.randf() < DOME_SHARE:
			_add_dome(layer, x, base - height, width * 0.4, color)
		else:
			ThemeScenery.add_box(
				layer,
				x - width * 0.2,
				base - height + 1.0,
				width * 0.3,
				18.0,
				color,
			)
		left += width + rng.randf_range(BLOCK_GAP.x, BLOCK_GAP.y)


static func _add_middle(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[1]
	for x: float in ThemeScenery.spread(TUBE_COUNT, rng):
		_add_tube(layer, x, base, color, rng)
	for x: float in ThemeScenery.spread(CAPSULE_COUNT, rng):
		var low: float = ThemeScenery.center_scale(x, MID_CENTER_SCALE)
		var width: float = rng.randf_range(CAPSULE_WIDTH.x, CAPSULE_WIDTH.y)
		var height: float = rng.randf_range(CAPSULE_HEIGHT.x, CAPSULE_HEIGHT.y) * low
		_add_capsule(layer, x, base, width, height, color)
	for x: float in ThemeScenery.spread(COIL_COUNT, rng):
		var height: float = rng.randf_range(COIL_HEIGHT.x, COIL_HEIGHT.y)
		height *= ThemeScenery.center_scale(x, MID_CENTER_SCALE)
		_add_coil(layer, x, base, height, color)


static func _add_near(
	layer: BackdropDesign.Layer,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var base: float = GROUND_Y[ThemeScenery.NEAR]
	for x: float in ThemeScenery.spread_sides(RACK_COUNT, NEAR_SIDE_GAP, rng):
		_add_rack(layer, x, base, color, rng)
	for x: float in ThemeScenery.spread_sides(ARM_COUNT, NEAR_SIDE_GAP + 60.0, rng):
		_add_arm(layer, x, base, color, rng)


## Cupula de observatorio (media elipse) sobre `top`, con la ranura del telescopio de pie.
static func _add_dome(
	layer: BackdropDesign.Layer,
	x: float,
	top: float,
	radius: float,
	color: Color,
) -> void:
	var dome: PackedVector2Array = PackedVector2Array()
	for step: int in 11:
		var angle: float = PI + PI * step / 10.0
		dome.append(
			Vector2(x, top + 1.0) + Vector2(cos(angle) * radius, sin(angle) * radius * 0.85)
		)
	ThemeScenery.add_polygon(layer, dome, color)
	ThemeScenery.add_bar(
		layer,
		Vector2(x + radius * 0.2, top - radius * 0.5),
		Vector2(x + radius * 0.75, top - radius * 1.15),
		8.0,
		color,
	)


## Torre de refrigeracion: base ancha, cintura y boca algo mas ancha.
static func _add_cooler(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var half: float = rng.randf_range(COOLER_WIDTH.x, COOLER_WIDTH.y) * 0.5
	var height: float = rng.randf_range(COOLER_HEIGHT.x, COOLER_HEIGHT.y)
	var outline: PackedVector2Array = PackedVector2Array()
	var steps: int = 8
	for step: int in steps + 1:
		var t: float = float(step) / steps
		outline.append(Vector2(x + half * _waist(t), base - height * t))
	for step: int in range(steps, -1, -1):
		var t: float = float(step) / steps
		outline.append(Vector2(x - half * _waist(t), base - height * t))
	ThemeScenery.add_polygon(layer, outline, color)


## Ancho relativo de la torre de refrigeracion a la altura `t` (0 abajo, 1 arriba).
static func _waist(t: float) -> float:
	return 0.62 + 0.38 * pow(absf(t - 0.7) / 0.7, 1.6)


## Mastil con tirantes y una o dos antenas parabolicas.
static func _add_mast(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var height: float = minf(
		rng.randf_range(MAST_HEIGHT.x, MAST_HEIGHT.y),
		base - ThemeScenery.TOP_CLEAR - 30.0,
	)
	var top: float = base - height
	ThemeScenery.add_bar(layer, Vector2(x, base), Vector2(x, top), 6.0, color)
	ThemeScenery.add_bar(
		layer,
		Vector2(x - height * 0.22, base),
		Vector2(x, top + height * 0.3),
		2.0,
		color,
	)
	ThemeScenery.add_bar(
		layer,
		Vector2(x + height * 0.22, base),
		Vector2(x, top + height * 0.3),
		2.0,
		color,
	)
	var dishes: int = rng.randi_range(1, 2)
	for dish: int in dishes:
		var radius: float = rng.randf_range(DISH_RADIUS.x, DISH_RADIUS.y)
		var center: Vector2 = Vector2(x, top + 30.0 + dish * height * 0.3)
		var facing: float = -1.0 if dish % 2 == 0 else 1.0
		_add_dish(layer, center, radius, facing, color)


## Antena parabolica: un cuenco inclinado hacia arriba y a un lado, con su soporte y el receptor.
static func _add_dish(
	layer: BackdropDesign.Layer,
	center: Vector2,
	radius: float,
	facing: float,
	color: Color,
) -> void:
	var tilt: float = -PI * 0.25 * facing
	var bowl: PackedVector2Array = PackedVector2Array()
	for step: int in 9:
		var angle: float = PI * step / 8.0
		var point: Vector2 = Vector2(cos(angle) * radius, sin(angle) * radius * 0.45)
		bowl.append(center + point.rotated(tilt))
	ThemeScenery.add_polygon(layer, bowl, color)
	var axis: Vector2 = Vector2(0.0, -1.0).rotated(tilt)
	ThemeScenery.add_bar(layer, center, center + axis * radius * 0.9, 3.0, color)
	ThemeScenery.add_bar(
		layer,
		center,
		center + Vector2(-facing * radius * 0.5, radius * 0.6),
		5.0,
		color,
	)


## Bobina de Tesla: pie, columna de anillos que se estrecha y un toroide arriba.
static func _add_coil(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	height: float,
	color: Color,
) -> void:
	ThemeScenery.add_box(layer, x, base, 90.0, 24.0, color)
	var column: float = height - 70.0
	ThemeScenery.add_box(layer, x, base - 22.0, 22.0, column, color)
	for ring: int in COIL_RINGS:
		var y: float = base - 34.0 - column * ring / COIL_RINGS
		ThemeScenery.add_box(layer, x, y, 52.0 - ring * 3.0, 8.0, color)
	var top: float = base - 22.0 - column
	ThemeScenery.add_polygon(
		layer,
		_ellipse(Vector2(x, top - 14.0), Vector2(62.0, 22.0), 16),
		color,
	)
	ThemeScenery.add_bar(layer, Vector2(x, top - 30.0), Vector2(x, top - 52.0), 4.0, color)


## Tanque de cristal en forma de capsula sobre un pie, con una tapa y un tubo que sale de arriba.
static func _add_capsule(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	width: float,
	height: float,
	color: Color,
) -> void:
	var half: float = width * 0.5
	ThemeScenery.add_box(layer, x, base, width + 24.0, 28.0, color)
	var body_bottom: float = base - 26.0
	var body_top: float = body_bottom - height + half
	ThemeScenery.add_box(layer, x, body_bottom, width, body_bottom - body_top, color)
	ThemeScenery.add_circle(layer, Vector2(x, body_top), half, color, 16)
	ThemeScenery.add_box(layer, x, body_top - half + 6.0, width * 0.5, 16.0, color)
	ThemeScenery.add_bar(
		layer,
		Vector2(x, body_top - half - 8.0),
		Vector2(x, body_top - half - 48.0),
		10.0,
		color,
	)


## Tubo que sube del suelo, gira en horizontal y vuelve a bajar.
static func _add_tube(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var low: float = ThemeScenery.center_scale(x, MID_CENTER_SCALE)
	var height: float = rng.randf_range(120.0, 230.0) * low
	var length: float = rng.randf_range(180.0, 420.0)
	var top: float = base - height
	var width: float = 14.0
	ThemeScenery.add_bar(layer, Vector2(x, base), Vector2(x, top), width, color)
	ThemeScenery.add_bar(
		layer,
		Vector2(x - width * 0.5, top),
		Vector2(x + length + width * 0.5, top),
		width,
		color,
	)
	ThemeScenery.add_bar(layer, Vector2(x + length, top), Vector2(x + length, base), width, color)
	ThemeScenery.add_box(layer, x + length * 0.5, top + 14.0, 30.0, 28.0, color)


## Armario de servidores con patas, un remate y mazos de cables que cuelgan hacia un lado.
static func _add_rack(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var width: float = rng.randf_range(RACK_WIDTH.x, RACK_WIDTH.y)
	var height: float = minf(
		rng.randf_range(RACK_HEIGHT.x, RACK_HEIGHT.y),
		base - ThemeScenery.TOP_CLEAR - 20.0,
	)
	var bottom: float = base - 14.0
	ThemeScenery.add_box(layer, x - width * 0.4, base, 12.0, 16.0, color)
	ThemeScenery.add_box(layer, x + width * 0.4, base, 12.0, 16.0, color)
	ThemeScenery.add_box(layer, x, bottom, width, height, color)
	var top: float = bottom - height
	ThemeScenery.add_box(layer, x, top + 2.0, width + 14.0, 14.0, color)
	var toward: float = signf(ThemeScenery.REFERENCE.x * 0.5 - x)
	var cables: int = rng.randi_range(CABLE_COUNT.x, CABLE_COUNT.y)
	for cable: int in cables:
		var start: Vector2 = Vector2(x + toward * (width * 0.5 - 10.0 - cable * 12.0), top - 4.0)
		var sag: float = rng.randf_range(60.0, 180.0)
		var reach: float = rng.randf_range(50.0, 120.0)
		var end: Vector2 = start + Vector2(toward * reach, 0.0)
		var points: PackedVector2Array = PackedVector2Array()
		for step: int in 9:
			var t: float = step / 8.0
			points.append(start.lerp(end, t) + Vector2(0.0, sag * 4.0 * t * (1.0 - t)))
		for step: int in points.size() - 1:
			ThemeScenery.add_bar(layer, points[step], points[step + 1], 4.0, color)


## Brazo robotico: pie, dos tramos con codo y una pinza, apuntando hacia el centro.
static func _add_arm(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	color: Color,
	rng: RandomNumberGenerator,
) -> void:
	var toward: float = signf(ThemeScenery.REFERENCE.x * 0.5 - x)
	ThemeScenery.add_box(layer, x, base, 110.0, 30.0, color)
	ThemeScenery.add_circle(layer, Vector2(x, base - 34.0), 26.0, color)
	var shoulder: Vector2 = Vector2(x, base - 34.0)
	var first: float = rng.randf_range(ARM_SEGMENT.x, ARM_SEGMENT.y)
	var second: float = rng.randf_range(ARM_SEGMENT.x, ARM_SEGMENT.y) * 0.8
	var elbow: Vector2 = shoulder + Vector2(toward * 0.35, -1.0).normalized() * first
	var wrist: Vector2 = elbow + Vector2(toward * 1.0, 0.45).normalized() * second
	ThemeScenery.add_bar(layer, shoulder, elbow, ARM_WIDTH, color)
	ThemeScenery.add_circle(layer, elbow, ARM_WIDTH * 0.8, color)
	ThemeScenery.add_bar(layer, elbow, wrist, ARM_WIDTH * 0.8, color)
	ThemeScenery.add_circle(layer, wrist, ARM_WIDTH * 0.6, color)
	var forward: Vector2 = (wrist - elbow).normalized()
	var up: Vector2 = forward.orthogonal()
	ThemeScenery.add_bar(layer, wrist, wrist + forward * 30.0 + up * 14.0, 6.0, color)
	ThemeScenery.add_bar(layer, wrist, wrist + forward * 30.0 - up * 14.0, 6.0, color)


static func _ellipse(center: Vector2, radius: Vector2, segments: int) -> PackedVector2Array:
	var outline: PackedVector2Array = PackedVector2Array()
	for segment: int in segments:
		var angle: float = TAU * segment / segments
		outline.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	return outline
