class_name ThemeScenery
extends Node2D
## Paisaje del fondo de cada tema (fase 10, docs/ESTILO.md "Arte definitivo"): tres capas de siluetas
## planas y oscuras (la lejana, la media y la cercana) que pinta la clase del tema (WoodsBackdrop,
## FactoryBackdrop...). Sin texturas y sin azar global: cada tema sale de una semilla fija, asi que su
## paisaje es siempre el mismo (ver checksum()).
##
## Va en Backdrop, encima de la vineta y por debajo del viaje de la corona (ThemeStory), pegado a la
## pantalla y escalado a su alto como ThemeStory: se dibuja en un lienzo de REFERENCE (1920 x 1080)
## que se centra en horizontal. Las capas se extienden mas alla de los lados (SPAN_LEFT, SPAN_RIGHT)
## para cubrir pantallas mas anchas y el desplazamiento de paralaje.
##
## Paralaje: cuando la camara se aparta de donde estaba al cargar el nivel, cada capa se desplaza un
## poco al lado contrario (las cercanas mas: PARALLAX), con tope en MAX_SHIFT. Se lee la posicion de la
## Camera2D, no su offset: la sacudida no mueve el paisaje.
##
## Reglas que cumple el paisaje de cada tema (las comprueban test_theme_art y el escenario theme_art):
##   - un color plano por capa (layer_color: el matiz del tema llevado hacia el del borde de la vineta
##     y oscurecido, mas cuanto mas cerca esta la capa); ninguno pasa de BackdropDesign.MAX_LUMINANCE,
##     asi que los cuatro colores de jugador siguen con contraste BackdropDesign.MIN_CONTRAST o mas;
##   - ningun punto sube por encima de TOP_CLEAR (arriba dibuja ThemeStory el momento del viaje);
##   - la capa cercana deja libre el centro (CENTER_FREE_HALF a cada lado) por encima de CENTER_FREE_Y:
##     ahi se juega.
## Un tema nuevo: su clase con build_layers() y una linea en has_scenery y en build_for.

const REFERENCE: Vector2 = Vector2(1920.0, 1080.0)
const LAYER_COUNT: int = 3
const NEAR: int = LAYER_COUNT - 1
const SPAN_LEFT: float = -1100.0
const SPAN_RIGHT: float = 3020.0
## Hasta donde baja la tierra de cada capa (por debajo del borde de la pantalla).
const BOTTOM_Y: float = 1300.0
## Color de cada capa: cuanto se acerca al color del borde de la vineta y cuanto se oscurece.
const LAYER_SHADE: Array[float] = [0.3, 0.55, 0.8]
const LAYER_DARKEN: Array[float] = [0.05, 0.2, 0.45]
const TOP_CLEAR: float = 340.0
const CENTER_FREE_HALF: float = 380.0
const CENTER_FREE_Y: float = 1000.0
## Paralaje por capa (fraccion del desplazamiento de la camara en pantalla) y su tope, en px del lienzo.
const PARALLAX: Array[float] = [0.05, 0.1, 0.18]
const MAX_SHIFT: float = 160.0
const CIRCLE_SEGMENTS: int = 14

var _theme: int = LevelTheme.Id.CLASSIC
var _built_theme: int = LevelTheme.NONE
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


## Tema del nivel (LevelTheme.Id): se ve el paisaje de ese tema, si lo tiene. Un tema sin paisaje (la
## sala, por ejemplo) suelta las capas: nada del ultimo paisaje se queda en memoria entre partidas.
func set_theme(theme: int) -> void:
	_theme = theme
	visible = has_scenery(theme)
	_anchored = false
	if not visible and _built_theme != LevelTheme.NONE:
		_built_theme = LevelTheme.NONE
		_layers = []
		for mesh: Backdrop.Mesh2D in _meshes:
			mesh.data = null
			mesh.queue_redraw()
	if visible and _built_theme != theme:
		_built_theme = theme
		_layers = build_for(theme)
		for index: int in LAYER_COUNT:
			_meshes[index].data = _layers[index]
			_meshes[index].queue_redraw()
	for mesh: Backdrop.Mesh2D in _meshes:
		mesh.position = Vector2.ZERO


func get_theme() -> int:
	return _theme


func get_layers() -> Array[BackdropDesign.Layer]:
	return _layers


func get_layer_offset(layer: int) -> float:
	return _meshes[layer].position.x


## Verdadero si ese tema tiene paisaje.
static func has_scenery(theme: int) -> bool:
	match theme:
		LevelTheme.Id.WOODS, LevelTheme.Id.FACTORY, LevelTheme.Id.CASTLE, LevelTheme.Id.LASER, LevelTheme \
				.Id \
				.LAVA, LevelTheme.Id.HALLOWEEN, LevelTheme.Id.BOSS:
			return true
	return false


## Las tres capas del paisaje del tema, de la lejana a la cercana (vacio si no tiene). Siempre las mismas.
static func build_for(theme: int) -> Array[BackdropDesign.Layer]:
	match theme:
		LevelTheme.Id.WOODS:
			return WoodsBackdrop.build_layers()
		LevelTheme.Id.FACTORY:
			return FactoryBackdrop.build_layers()
		LevelTheme.Id.CASTLE:
			return CastleBackdrop.build_layers()
		LevelTheme.Id.LASER:
			return LaserBackdrop.build_layers()
		LevelTheme.Id.LAVA:
			return LavaBackdrop.build_layers()
		LevelTheme.Id.HALLOWEEN:
			return HalloweenBackdrop.build_layers()
		LevelTheme.Id.BOSS:
			return BossBackdrop.build_layers()
	var none: Array[BackdropDesign.Layer] = []
	return none


## Color plano de la capa `layer` del paisaje del tema.
static func layer_color(theme: int, layer: int) -> Color:
	var center: Color = LevelTheme.get_center_color(theme)
	var edge: Color = LevelTheme.get_edge_color(theme)
	return center.lerp(edge, LAYER_SHADE[layer]).darkened(LAYER_DARKEN[layer])


## Colores de las tres capas del tema, de la lejana a la cercana.
static func colors_for(theme: int) -> PackedColorArray:
	var colors: PackedColorArray = PackedColorArray()
	for index: int in LAYER_COUNT:
		colors.append(layer_color(theme, index))
	return colors


## Desplazamiento (px del lienzo) de la capa `layer` cuando la camara se ha movido `screen_dx` px del
## lienzo desde donde estaba al cargar el nivel.
static func get_shift(layer: int, screen_dx: float) -> float:
	return clampf(-screen_dx * PARALLAX[layer], -MAX_SHIFT, MAX_SHIFT)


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


## Poligono relleno (se triangula); si no se puede triangular, no se anade nada.
static func add_polygon(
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


## Rectangulo de `width` de ancho centrado en `x`, desde `base` hacia arriba.
static func add_box(
	layer: BackdropDesign.Layer,
	x: float,
	base: float,
	width: float,
	height: float,
	color: Color,
) -> void:
	var half: float = width * 0.5
	add_polygon(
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


static func add_circle(
	layer: BackdropDesign.Layer,
	center: Vector2,
	radius: float,
	color: Color,
	segments: int = CIRCLE_SEGMENTS,
) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	for segment: int in segments:
		outline.append(center + Vector2.from_angle(TAU * segment / segments) * radius)
	add_polygon(layer, outline, color)


## Barra recta de `width` de grueso entre `from` y `to` (vigas, tirantes, cadenas).
static func add_bar(
	layer: BackdropDesign.Layer,
	from: Vector2,
	to: Vector2,
	width: float,
	color: Color,
) -> void:
	var side: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	add_polygon(layer, PackedVector2Array([from - side, to - side, to + side, from + side]), color)


## Tierra de la capa: la linea `top` (de izquierda a derecha) cerrada hasta BOTTOM_Y.
static func add_ground(layer: BackdropDesign.Layer, top: PackedVector2Array, color: Color) -> void:
	var outline: PackedVector2Array = top.duplicate()
	outline.append(Vector2(top[top.size() - 1].x, BOTTOM_Y))
	outline.append(Vector2(top[0].x, BOTTOM_Y))
	add_polygon(layer, outline, color)


## Suelo plano de toda la capa a la altura `y`.
static func add_flat_ground(layer: BackdropDesign.Layer, y: float, color: Color) -> void:
	add_ground(layer, PackedVector2Array([Vector2(SPAN_LEFT, y), Vector2(SPAN_RIGHT, y)]), color)


## Donde va cada pieza de una capa: `count` huecos iguales a lo ancho, con algo de holgura en cada uno.
static func spread(count: int, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var found: PackedFloat32Array = PackedFloat32Array()
	var width: float = SPAN_RIGHT - SPAN_LEFT
	for slot: int in count:
		found.append(SPAN_LEFT + width * (slot + rng.randf_range(0.1, 0.9)) / count)
	return found


## Como spread, pero solo a los lados (a `gap` o mas del centro): para la capa cercana.
static func spread_sides(count: int, gap: float, rng: RandomNumberGenerator) -> PackedFloat32Array:
	var found: PackedFloat32Array = PackedFloat32Array()
	var middle: float = REFERENCE.x * 0.5
	var left_room: float = middle - gap - SPAN_LEFT
	var right_room: float = SPAN_RIGHT - middle - gap
	@warning_ignore("integer_division")
	var half: int = count / 2
	for slot: int in half:
		found.append(SPAN_LEFT + left_room * (slot + rng.randf_range(0.2, 0.8)) / half)
	for slot: int in count - half:
		found.append(
			middle + gap + right_room * (slot + rng.randf_range(0.2, 0.8)) / (count - half)
		)
	return found


## Entre `low` en el centro del lienzo y 1 a un medio lienzo o mas: lo de la capa media baja en el centro.
static func center_scale(x: float, low: float) -> float:
	var away: float = clampf(absf(x - REFERENCE.x * 0.5) / (REFERENCE.x * 0.5), 0.0, 1.0)
	return lerpf(low, 1.0, away)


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
