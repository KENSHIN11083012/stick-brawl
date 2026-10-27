class_name WoodsBackdrop
extends Node2D
## El bosque del fondo en los mapas del Bosque (sub-fase 10a, docs/ESTILO.md "Arte definitivo"): tres
## capas de arboles en silueta (pinos y arboles de copa redonda), planas y oscuras, sobre una loma por
## capa. Sin texturas y sin azar global: sale de una semilla fija, asi que el bosque es siempre el
## mismo (ver checksum()).
##
## Va en Backdrop, encima de la vineta y por debajo del viaje de la corona (ThemeStory), pegado a la
## pantalla y escalado a su alto como ThemeStory: se dibuja en un lienzo de REFERENCE (1920 x 1080)
## que se centra en horizontal. Las capas se extienden mas alla de los lados (SPAN_LEFT, SPAN_RIGHT)
## para cubrir pantallas mas anchas y el desplazamiento de paralaje.
##
## Paralaje: cuando la camara se aparta de donde estaba al cargar el nivel, cada capa se desplaza un
## poco al lado contrario (las cercanas mas: PARALLAX), con tope en MAX_SHIFT. Se lee la posicion de la
## Camera2D, no su offset: la sacudida no mueve el bosque.
##
## Colores: el matiz del tema (LevelTheme) llevado hacia el del borde de la vineta y oscurecido, mas
## cuanto mas cerca esta la capa. Ninguno pasa de BackdropDesign.MAX_LUMINANCE, asi que los cuatro
## colores de jugador siguen con contraste BackdropDesign.MIN_CONTRAST o mas. Los arboles quedan abajo
## y a los lados: ningun punto sube por encima de TOP_CLEAR (arriba dibuja ThemeStory el hoyo de la
## corona) y la capa cercana solo esta a los lados (NEAR_SIDE_GAP), lejos de donde se juega.

const REFERENCE: Vector2 = Vector2(1920.0, 1080.0)
const SEED: int = 7103
const LAYER_COUNT: int = 3
const SPAN_LEFT: float = -1100.0
const SPAN_RIGHT: float = 3020.0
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
const BOTTOM_Y: float = 1300.0
## Color de cada capa: cuanto se acerca al color del borde de la vineta y cuanto se oscurece.
const LAYER_SHADE: Array[float] = [0.3, 0.55, 0.8]
const LAYER_DARKEN: Array[float] = [0.05, 0.2, 0.45]
## Parte de pinos en cada capa (el resto, de copa redonda). Delante solo pinos: una copa redonda tan
## cerca es una mancha.
const PINE_SHARE: Array[float] = [0.6, 0.6, 1.0]
const PINE_TIERS: int = 3
const PINE_TIER_HEIGHT: float = 0.42
const PINE_TIER_NARROW: float = 0.22
const TRUNK_HEIGHT: float = 0.12
const TRUNK_WIDTH: float = 0.12
const ROUND_TRUNK_HEIGHT: float = 0.5
const CROWN_SEGMENTS: int = 14
## La capa media es mas baja en el centro (factor alli) y la cercana no entra en el centro.
const MID_CENTER_SCALE: float = 0.7
const NEAR_SIDE_GAP: float = 620.0
const TOP_CLEAR: float = 340.0
## Paralaje por capa (fraccion del desplazamiento de la camara en pantalla) y su tope, en px del lienzo.
const PARALLAX: Array[float] = [0.05, 0.1, 0.18]
const MAX_SHIFT: float = 160.0

var _theme: int = LevelTheme.Id.CLASSIC
var _layers: Array[BackdropDesign.Layer] = []
var _meshes: Array[Backdrop.Mesh2D] = []
var _screen: Vector2 = Vector2.ZERO
var _anchored: bool = false
var _anchor_x: float = 0.0


func _init() -> void:
	visible = false
	for index: int in LAYER_COUNT:
		var mesh: Backdrop.Mesh2D = Backdrop.Mesh2D.new()
		mesh.name = "Layer%d" % index
		add_child(mesh)
		_meshes.append(mesh)


func _process(_delta: float) -> void:
	if not visible:
		return
	var screen: Vector2 = get_viewport_rect().size
	if screen != _screen:
		_screen = screen
		_place()
	_follow_camera()


## Tema del nivel (LevelTheme.Id): el bosque solo se ve con el del Bosque.
func set_theme(theme: int) -> void:
	_theme = theme
	visible = shows(theme)
	_anchored = false
	if visible and _layers.is_empty():
		_layers = build_layers()
		for index: int in LAYER_COUNT:
			_meshes[index].data = _layers[index]
			_meshes[index].queue_redraw()
	for mesh: Backdrop.Mesh2D in _meshes:
		mesh.position = Vector2.ZERO


func get_theme() -> int:
	return _theme


## Verdadero si con ese tema se dibuja el bosque.
static func shows(theme: int) -> bool:
	return theme == LevelTheme.Id.WOODS


## Desplazamiento (px del lienzo) de la capa `layer` cuando la camara se ha movido `screen_dx` px del
## lienzo desde donde estaba al cargar el nivel.
static func get_shift(layer: int, screen_dx: float) -> float:
	return clampf(-screen_dx * PARALLAX[layer], -MAX_SHIFT, MAX_SHIFT)


## Las tres capas, de la lejana a la cercana. Siempre las mismas.
static func build_layers() -> Array[BackdropDesign.Layer]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var layers: Array[BackdropDesign.Layer] = []
	for index: int in LAYER_COUNT:
		var layer: BackdropDesign.Layer = BackdropDesign.Layer.new()
		var color: Color = get_layer_color(index)
		_add_hill(layer, index, color)
		for x: float in _tree_positions(index, rng):
			_add_tree(layer, index, x, color, rng)
		layers.append(layer)
	return layers


## Color plano de la capa `layer`.
static func get_layer_color(layer: int) -> Color:
	var center: Color = LevelTheme.get_center_color(LevelTheme.Id.WOODS)
	var edge: Color = LevelTheme.get_edge_color(LevelTheme.Id.WOODS)
	return center.lerp(edge, LAYER_SHADE[layer]).darkened(LAYER_DARKEN[layer])


## Colores de las tres capas, de la lejana a la cercana.
static func get_colors() -> PackedColorArray:
	var colors: PackedColorArray = PackedColorArray()
	for index: int in LAYER_COUNT:
		colors.append(get_layer_color(index))
	return colors


## Huella de la geometria y los colores: igual entre dos corridas.
static func checksum(layers: Array[BackdropDesign.Layer]) -> String:
	var numbers: PackedFloat32Array = PackedFloat32Array()
	for layer: BackdropDesign.Layer in layers:
		for point: Vector2 in layer.points:
			numbers.append_array(PackedFloat32Array([point.x, point.y]))
		for color: Color in layer.colors:
			numbers.append_array(PackedFloat32Array([color.r, color.g, color.b, color.a]))
		for index: int in layer.indices:
			numbers.append(float(index))
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(numbers.to_byte_array())
	return context.finish().hex_encode().substr(0, 16)


func get_layers() -> Array[BackdropDesign.Layer]:
	return _layers


func get_layer_offset(layer: int) -> float:
	return _meshes[layer].position.x


func _place() -> void:
	var factor: float = _screen.y / REFERENCE.y
	scale = Vector2.ONE * factor
	position = Vector2((_screen.x - REFERENCE.x * factor) * 0.5, 0.0)


func _follow_camera() -> void:
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera == null or scale.x <= 0.0:
		return
	var x: float = camera.global_position.x
	if not _anchored:
		_anchored = true
		_anchor_x = x
	var screen_dx: float = (x - _anchor_x) * camera.zoom.x / scale.x
	for index: int in LAYER_COUNT:
		_meshes[index].position.x = get_shift(index, screen_dx)


## Donde nace cada arbol de la capa: repartidos con algo de holgura; la capa cercana, solo a los lados.
static func _tree_positions(layer: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var found: PackedFloat32Array = PackedFloat32Array()
	var count: int = TREE_COUNT[layer]
	if layer == LAYER_COUNT - 1:
		var middle: float = REFERENCE.x * 0.5
		var left_room: float = middle - NEAR_SIDE_GAP - SPAN_LEFT
		var right_room: float = SPAN_RIGHT - middle - NEAR_SIDE_GAP
		@warning_ignore("integer_division")
		var half: int = count / 2
		for slot: int in half:
			found.append(SPAN_LEFT + left_room * (slot + rng.randf_range(0.2, 0.8)) / half)
		for slot: int in count - half:
			found.append(
				middle + NEAR_SIDE_GAP
				+ right_room * (slot + rng.randf_range(0.2, 0.8)) / (count - half)
			)
		return found
	var width: float = SPAN_RIGHT - SPAN_LEFT
	for slot: int in count:
		found.append(SPAN_LEFT + width * (slot + rng.randf_range(0.1, 0.9)) / count)
	return found


## Altura del suelo de la capa en `x` (la loma): suave y la misma para el arbol y para la tierra.
static func _ground_at(layer: int, x: float) -> float:
	var wave: float = sin(x / 410.0 + layer * 1.7) * 0.6 + sin(x / 173.0 + layer * 0.9) * 0.4
	return GROUND_Y[layer] - HILL_RISE[layer] * (0.5 + 0.5 * wave)


static func _add_hill(layer: BackdropDesign.Layer, index: int, color: Color) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	var x: float = SPAN_LEFT
	while x < SPAN_RIGHT:
		outline.append(Vector2(x, _ground_at(index, x)))
		x += HILL_STEP
	outline.append(Vector2(SPAN_RIGHT, _ground_at(index, SPAN_RIGHT)))
	outline.append(Vector2(SPAN_RIGHT, BOTTOM_Y))
	outline.append(Vector2(SPAN_LEFT, BOTTOM_Y))
	_add_polygon(layer, outline, color)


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
		var away: float = clampf(absf(x - REFERENCE.x * 0.5) / (REFERENCE.x * 0.5), 0.0, 1.0)
		height *= lerpf(MID_CENTER_SCALE, 1.0, away)
	height = minf(height, base - TOP_CLEAR)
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
	_add_box(layer, x, base, width * TRUNK_WIDTH, trunk + 2.0, color)
	var tier_height: float = height * PINE_TIER_HEIGHT
	var climb: float = (height - trunk - tier_height) / (PINE_TIERS - 1)
	for tier: int in PINE_TIERS:
		var bottom: float = base - trunk - climb * tier
		var half: float = width * 0.5 * (1.0 - PINE_TIER_NARROW * tier)
		_add_polygon(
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
	_add_box(layer, x, base, width * TRUNK_WIDTH, height * ROUND_TRUNK_HEIGHT + 8.0, color)
	var radius: float = width * 0.5
	# Copa: tres circulos; el de arriba toca el alto del arbol.
	var top_center: Vector2 = Vector2(x, base - height + radius)
	_add_circle(layer, top_center, radius, color)
	_add_circle(layer, top_center + Vector2(-radius * 0.6, radius * 0.45), radius * 0.72, color)
	_add_circle(layer, top_center + Vector2(radius * 0.6, radius * 0.4), radius * 0.76, color)


## Rectangulo de `width` de ancho centrado en `x`, desde `base` hacia arriba.
static func _add_box(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	width: float,
	height: float,
	color: Color,
) -> void:
	var half: float = width * 0.5
	_add_polygon(
		layer,
		PackedVector2Array(
			[
				Vector2(x - half, base),
				Vector2(x + half, base),
				Vector2(x + half, base - height),
				Vector2(x - half, base - height),
			]
		),
		color,
	)


static func _add_circle(
	layer: BackdropDesign.Layer,
	center: Vector2,
	radius: float,
	color: Color,
) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	for segment: int in CROWN_SEGMENTS:
		outline.append(center + Vector2.from_angle(TAU * segment / CROWN_SEGMENTS) * radius)
	_add_polygon(layer, outline, color)


static func _add_polygon(
	layer: BackdropDesign.Layer,
	outline: PackedVector2Array,
	color: Color,
) -> void:
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	if triangles.is_empty():
		return
	var first: int = layer.points.size()
	layer.points.append_array(outline)
	for _point: Vector2 in outline:
		layer.colors.append(color)
	for corner: int in triangles:
		layer.indices.append(first + corner)
