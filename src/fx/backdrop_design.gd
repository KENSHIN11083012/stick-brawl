class_name BackdropDesign
extends RefCounted
## Fondo de un nivel, generado por codigo: sobrio y plano, azul marino oscuro con una vineta fuerte
## (algo mas claro y grisaceo en el centro, casi negro en los bordes). Nada de paisajes ni capas.
## Tambien da los colores con que se pintan las plataformas de ese nivel. Sin azar global: todo
## sale de una semilla fija por nivel, asi que el mismo `level_id` da siempre exactamente la misma
## geometria y los mismos colores (ver checksum()).
##
## Lo que cambia de un nivel a otro es poco a proposito: el matiz del fondo (gris azulado, azul,
## verde azulado, violeta, calido, verdoso) y, apenas, donde cae la zona clara de la vineta y lo
## ancha que es. Un id fuera de 0-5 reutiliza los seis matices por orden (id % 6), con otra vineta.
## Los mapas de datos (ids de un tema que no es el clasico) llevan el matiz de su TEMA
## (LevelTheme.CENTER y EDGE): todos los mapas de un tema comparten color y cada uno tiene su vineta.
##
## El fondo es oscuro en todas partes: los cuatro colores de jugador se ven sobre cualquier punto con
## un contraste de luminancia de 3:1 o mas (contrast_ratio, como WCAG). MAX_LUMINANCE es la
## luminancia relativa mas alta que cumple eso con el rojo, que es el color de jugador mas oscuro.
##
## La vineta es una malla de anillos en coordenadas normalizadas: x e y de -1 a 1 son los bordes de
## la pantalla (quien la dibuja la estira a su tamano, asi que en pantalla es una elipse).

const DESIGN_COUNT: int = 6
## Contraste minimo (luminancia, como WCAG) entre un color de jugador y el fondo.
const MIN_CONTRAST: float = 3.0
## Luminancia relativa maxima del fondo: con ella el rojo de jugador (0.245) da 3:1.
const MAX_LUMINANCE: float = 0.048
const SEEDS: Array[int] = [7001, 7013, 7027, 7039, 7057, 7069]
## Matiz de cada nivel: color del centro de la vineta y color de los bordes.
const CENTER: Array[Color] = [
	Color(0.180, 0.196, 0.227),
	Color(0.160, 0.190, 0.250),
	Color(0.150, 0.210, 0.230),
	Color(0.200, 0.180, 0.250),
	Color(0.220, 0.190, 0.200),
	Color(0.160, 0.210, 0.200),
]
const EDGE: Array[Color] = [
	Color(0.000, 0.020, 0.100),
	Color(0.000, 0.020, 0.130),
	Color(0.000, 0.050, 0.100),
	Color(0.040, 0.010, 0.110),
	Color(0.070, 0.020, 0.060),
	Color(0.000, 0.050, 0.070),
]
## Vineta: radio (normalizado) hasta el que el color es casi el del centro; entre que radios puede
## caer el final del paso al color del borde; cuanto mas alla se oscurece otro poco, y hasta donde
## llega la malla (la esquina mas lejana de la pantalla queda a 1.41 mas lo que se aparte el foco).
const VIGNETTE_INNER: float = 0.12
const VIGNETTE_OUTER_MIN: float = 1.0
const VIGNETTE_OUTER_MAX: float = 1.16
const VIGNETTE_FALLOFF: float = 0.42
const VIGNETTE_REACH: float = 1.8
const VIGNETTE_CORNER_SHADE: float = 0.45
const VIGNETTE_RINGS: int = 18
const VIGNETTE_SEGMENTS: int = 64
## Lo mas que se aparta del centro de la pantalla la zona clara (normalizado).
const FOCUS_RANGE: Vector2 = Vector2(0.16, 0.1)
## Plataformas: cuanto mas claras que el centro del fondo (0-1 hacia el blanco).
const PLATFORM_LIGHTEN: float = 0.14
const PLATFORM_EDGE_LIGHTEN: float = 0.24
const ONEWAY_LIGHTEN: float = 0.34

var level_id: int = 0
var center_color: Color = Color.BLACK
var edge_color: Color = Color.BLACK
var platform_fill: Color = Color.GRAY
var platform_edge: Color = Color.WHITE
var oneway_color: Color = Color.WHITE
## Centro de la zona clara, en coordenadas normalizadas (cero = centro de la pantalla).
var focus: Vector2 = Vector2.ZERO
## Radio normalizado al que el fondo llega al color del borde.
var outer: float = VIGNETTE_OUTER_MIN
var vignette: Layer = Layer.new()


## Triangulos con color por vertice, listos para dibujar.
class Layer:
	extends RefCounted

	var points: PackedVector2Array = PackedVector2Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()


	func get_triangle_count() -> int:
		@warning_ignore("integer_division")
		return indices.size() / 3


## Fondo del nivel `p_level_id`. Siempre el mismo para el mismo id.
static func build(p_level_id: int) -> BackdropDesign:
	var design: BackdropDesign = BackdropDesign.new()
	var slot: int = posmod(p_level_id, DESIGN_COUNT)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEEDS[slot] + 1000 * (p_level_id - slot)
	design.level_id = p_level_id
	design.center_color = CENTER[slot]
	design.edge_color = EDGE[slot]
	var theme: int = LevelTheme.get_of_level(p_level_id)
	if theme > LevelTheme.Id.CLASSIC:
		design.center_color = LevelTheme.get_center_color(theme)
		design.edge_color = LevelTheme.get_edge_color(theme)
	design.platform_fill = design.center_color.lightened(PLATFORM_LIGHTEN)
	design.platform_edge = design.center_color.lightened(PLATFORM_EDGE_LIGHTEN)
	design.oneway_color = design.center_color.lightened(ONEWAY_LIGHTEN)
	design.focus = Vector2(
		rng.randf_range(-FOCUS_RANGE.x, FOCUS_RANGE.x),
		rng.randf_range(-FOCUS_RANGE.y, FOCUS_RANGE.y),
	)
	design.outer = rng.randf_range(VIGNETTE_OUTER_MIN, VIGNETTE_OUTER_MAX)
	design._build_vignette()
	return design


## Color del fondo a una distancia normalizada del foco (0 = el foco, ~1 = el borde de la pantalla).
func color_at(radius: float) -> Color:
	var base: Color = center_color.lerp(edge_color, smoothstep(VIGNETTE_INNER, outer, radius))
	var corner: Color = edge_color.darkened(1.0 - VIGNETTE_CORNER_SHADE)
	return base.lerp(corner, smoothstep(outer, outer + VIGNETTE_FALLOFF, radius))


## Huella de todo lo generado (colores y geometria): igual entre dos corridas para el mismo nivel
## y distinta entre niveles.
func checksum() -> String:
	var numbers: PackedFloat32Array = PackedFloat32Array([focus.x, focus.y, outer])
	for color: Color in get_flat_colors():
		numbers.append_array(PackedFloat32Array([color.r, color.g, color.b, color.a]))
	for point: Vector2 in vignette.points:
		numbers.append_array(PackedFloat32Array([point.x, point.y]))
	for color: Color in vignette.colors:
		numbers.append_array(PackedFloat32Array([color.r, color.g, color.b, color.a]))
	for index: int in vignette.indices:
		numbers.append(float(index))
	var context: HashingContext = HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(numbers.to_byte_array())
	return context.finish().hex_encode().substr(0, 16)


## Colores planos del fondo y de las plataformas, en orden fijo.
func get_flat_colors() -> PackedColorArray:
	return PackedColorArray([center_color, edge_color, platform_fill, platform_edge, oneway_color])


## Colores sobre los que se puede ver a un jugador: todos los de la vineta (el mas claro es el del
## centro).
func get_backdrop_colors() -> PackedColorArray:
	var found: PackedColorArray = PackedColorArray([center_color, edge_color])
	for color: Color in vignette.colors:
		if not found.has(color):
			found.append(color)
	return found


func get_triangle_count() -> int:
	return vignette.get_triangle_count()


## Luminancia relativa (0-1) de un color sRGB, como la define WCAG. Lo que pase de 1 se recorta.
static func luminance(color: Color) -> float:
	var linear: Color = Color(
		clampf(color.r, 0.0, 1.0),
		clampf(color.g, 0.0, 1.0),
		clampf(color.b, 0.0, 1.0),
	).srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


## Contraste de luminancia entre dos colores, de 1 (iguales) a 21 (blanco sobre negro).
static func contrast_ratio(a: Color, b: Color) -> float:
	var first: float = luminance(a)
	var second: float = luminance(b)
	return (maxf(first, second) + 0.05) / (minf(first, second) + 0.05)


## Vineta: un abanico de anillos alrededor del foco; cada anillo lleva el color de su radio.
func _build_vignette() -> void:
	vignette.points.append(focus)
	vignette.colors.append(color_at(0.0))
	for ring: int in range(1, VIGNETTE_RINGS + 1):
		var radius: float = VIGNETTE_REACH * ring / VIGNETTE_RINGS
		var color: Color = color_at(radius)
		for segment: int in VIGNETTE_SEGMENTS:
			var around: Vector2 = Vector2.from_angle(TAU * segment / VIGNETTE_SEGMENTS)
			vignette.points.append(focus + around * radius)
			vignette.colors.append(color)
	for segment: int in VIGNETTE_SEGMENTS:
		var next: int = (segment + 1) % VIGNETTE_SEGMENTS
		vignette.indices.append_array(PackedInt32Array([0, 1 + segment, 1 + next]))
	for ring: int in range(1, VIGNETTE_RINGS):
		var inner: int = 1 + (ring - 1) * VIGNETTE_SEGMENTS
		var far: int = inner + VIGNETTE_SEGMENTS
		for segment: int in VIGNETTE_SEGMENTS:
			var next: int = (segment + 1) % VIGNETTE_SEGMENTS
			vignette.indices.append_array(
				PackedInt32Array(
					[
						inner + segment,
						far + segment,
						far + next,
						inner + segment,
						far + next,
						inner + next,
					]
				)
			)
