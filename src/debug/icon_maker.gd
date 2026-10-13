class_name IconMaker
extends RefCounted
## Dibuja el icono de la aplicacion por codigo, con el aspecto de los stickmen del juego (ver
## docs/ESTILO.md): un azulejo de esquinas redondeadas con el fondo azul marino y la vineta de los
## niveles (BackdropDesign), y encima un stickman fino y plano, rojo, lanzando un punetazo, con un
## resplandor suave, la corona del ganador y unas rayitas de impacto. Debajo, una plataforma. No hay
## ninguna imagen de partida: cada pixel sale de distancias a segmentos y circulos (con un pixel de
## borde suave), asi que la misma llamada da siempre la misma imagen.
##
## Lo usa el escenario `app_icon` (`tools\run_scene.ps1 -Scenario app_icon -Extra 'save-to-project'`),
## que guarda el PNG que versiona el proyecto (`res://icon.png`, el de `config/icon`).
##
## Todas las medidas estan en una rejilla de 256 x 256 y se escalan al tamano pedido.

const GRID: float = 256.0
const DEFAULT_SIZE: int = 256
## Figura: color del jugador (el rojo de PlayerRegistry, llevado a su tono mas vivo como en el juego).
const FIGURE_COLOR: Color = Color(0.95, 0.3, 0.25)
## Azulejo: margen al borde, radio de las esquinas y donde esta el foco de la vineta.
const TILE_MARGIN: float = 6.0
const TILE_RADIUS: float = 46.0
const VIGNETTE_FOCUS: Vector2 = Vector2(128.0, 112.0)
const VIGNETTE_REACH: float = 165.0
## Grosor de los huesos, radio de la cabeza y de los puntos de las articulaciones (la rejilla de 256).
const BONE_WIDTH: float = 13.0
const HEAD_RADIUS: float = 21.0
const HEAD_CENTER: Vector2 = Vector2(121.0, 68.0)
## Resplandor: cuanto de intenso y a cuantos pixeles de la figura se reduce a 1/e.
const GLOW_STRENGTH: float = 0.3
const GLOW_FALLOFF: float = 17.0
## Plataforma bajo los pies.
const FLOOR_Y: float = 237.0
const FLOOR_HALF_WIDTH: float = 3.0
const FLOOR_X: Vector2 = Vector2(26.0, 230.0)
const FLOOR_COLOR: Color = Color(0.5, 0.56, 0.68)
const FLOOR_ALPHA: float = 0.5
## Rayitas de impacto junto al punetazo: pares de puntos (inicio, fin).
const SPARK_WIDTH: float = 5.0
const SPARK_ALPHA: float = 0.55
const SPARKS: PackedVector2Array = [
	Vector2(215.0, 84.0),
	Vector2(228.0, 72.0),
	Vector2(219.0, 99.0),
	Vector2(236.0, 99.0),
	Vector2(215.0, 114.0),
	Vector2(228.0, 126.0),
]
## Corona sobre la cabeza: ancho, inclinacion (radianes) y hueco con la cabeza.
const CROWN_SIZE: Vector2 = Vector2(36.0, 22.0)
const CROWN_TILT: float = 0.14
const CROWN_GAP: float = 2.0
## Huesos del lado lejano (van por detras y un poco mas oscuros): pares de puntos de cada segmento.
const FAR_BONES: PackedVector2Array = [
	Vector2(116.0, 108.0),
	Vector2(88.0, 124.0),
	Vector2(88.0, 124.0),
	Vector2(100.0, 96.0),
	Vector2(105.0, 157.0),
	Vector2(80.0, 192.0),
	Vector2(80.0, 192.0),
	Vector2(47.0, 221.0),
]
## Huesos del lado cercano y el torso: pares de puntos.
const NEAR_BONES: PackedVector2Array = [
	Vector2(119.0, 91.0),
	Vector2(105.0, 157.0),
	Vector2(105.0, 157.0),
	Vector2(141.0, 183.0),
	Vector2(141.0, 183.0),
	Vector2(146.0, 225.0),
	Vector2(118.0, 108.0),
	Vector2(157.0, 110.0),
	Vector2(157.0, 110.0),
	Vector2(197.0, 99.0),
]
const FAR_DARKEN: float = 0.08
const BACKGROUND_CENTER: Color = Color(0.18, 0.196, 0.227)
const BACKGROUND_EDGE: Color = Color(0.0, 0.02, 0.1)


## El icono de `size` x `size` pixeles (RGBA8).
static func make(size: int = DEFAULT_SIZE) -> Image:
	var image: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var scale: float = float(size) / GRID
	var figure: Color = StickmanView.boost(FIGURE_COLOR)
	var far_color: Color = figure.darkened(FAR_DARKEN)
	var crown_origin: Vector2 = (
		HEAD_CENTER + Vector2(0.0, -(HEAD_RADIUS + CROWN_GAP)).rotated(CROWN_TILT)
	) * scale
	var crown_size: Vector2 = CROWN_SIZE * scale
	var crown_points: PackedVector2Array = Crown.make_points(crown_size)
	var crown_band: float = crown_size.y * Crown.BAND_FRACTION
	var crown_box: Rect2 = Rect2(
		crown_origin - Vector2.ONE * crown_size.x,
		Vector2.ONE * crown_size.x * 2.0,
	)
	for y: int in size:
		for x: int in size:
			var point: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			var grid_point: Vector2 = point / scale
			var tile: float = _tile_alpha(point, scale)
			if tile <= 0.0:
				image.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			var color: Color = _background(grid_point)
			# Plataforma.
			var floor_distance: float = _segment_distance(
				grid_point,
				Vector2(FLOOR_X.x, FLOOR_Y),
				Vector2(FLOOR_X.y, FLOOR_Y),
			)
			color = color.lerp(
				FLOOR_COLOR,
				FLOOR_ALPHA * _coverage(floor_distance - FLOOR_HALF_WIDTH, scale),
			)
			# Resplandor y figura.
			var far_distance: float = _bones_distance(grid_point, FAR_BONES) - BONE_WIDTH * 0.5
			var near_distance: float = minf(
				_bones_distance(grid_point, NEAR_BONES) - BONE_WIDTH * 0.5,
				grid_point.distance_to(HEAD_CENTER) - HEAD_RADIUS,
			)
			var nearest: float = minf(far_distance, near_distance)
			var glow: float = GLOW_STRENGTH * exp(-maxf(nearest, 0.0) / GLOW_FALLOFF)
			color = color.lerp(figure, glow * (1.0 - _coverage(nearest, scale)))
			color = color.lerp(far_color, _coverage(far_distance, scale))
			color = color.lerp(figure, _coverage(near_distance, scale))
			# Rayitas de impacto.
			for spark: int in range(0, SPARKS.size(), 2):
				var spark_distance: float = (
					_segment_distance(grid_point, SPARKS[spark], SPARKS[spark + 1])
					- SPARK_WIDTH * 0.5
				)
				color = color.lerp(Color.WHITE, SPARK_ALPHA * _coverage(spark_distance, scale))
			# Corona: en su propio sistema de coordenadas (base en el origen, hacia arriba).
			if crown_box.has_point(point):
				var shade: float = _crown_coverage(
					(point - crown_origin).rotated(-CROWN_TILT),
					crown_points,
					crown_size,
					crown_band,
				)
				if shade > 0.0:
					var crown_color: Color = Crown.COLOR
					var local: Vector2 = (point - crown_origin).rotated(-CROWN_TILT)
					if local.y > -crown_band:
						crown_color = Crown.COLOR_BAND
					color = color.lerp(crown_color, shade)
			color.a = tile
			image.set_pixel(x, y, color)
	return image


## Cobertura (0-1) de un borde suave de un pixel de ancho, dada la distancia con signo a la forma
## en la rejilla de 256 (negativa = dentro).
static func _coverage(distance_grid: float, scale: float) -> float:
	return clampf(0.5 - distance_grid * scale, 0.0, 1.0)


static func _tile_alpha(point: Vector2, scale: float) -> float:
	var half: float = GRID * 0.5 * scale
	var radius: float = TILE_RADIUS * scale
	var inner: Vector2 = Vector2.ONE * (half - TILE_MARGIN * scale - radius)
	var offset: Vector2 = (point - Vector2.ONE * half).abs() - inner
	var distance: float = offset.max(Vector2.ZERO).length() + minf(maxf(offset.x, offset.y), 0.0) - radius
	return clampf(0.5 - distance, 0.0, 1.0)


static func _background(grid_point: Vector2) -> Color:
	var t: float = clampf(grid_point.distance_to(VIGNETTE_FOCUS) / VIGNETTE_REACH, 0.0, 1.0)
	return BACKGROUND_CENTER.lerp(BACKGROUND_EDGE, t * t * (3.0 - 2.0 * t))


static func _segment_distance(point: Vector2, from: Vector2, to: Vector2) -> float:
	var along: Vector2 = to - from
	var weight: float = clampf((point - from).dot(along) / along.length_squared(), 0.0, 1.0)
	return point.distance_to(from + along * weight)


## Distancia al hueso mas cercano de una lista de pares de puntos.
static func _bones_distance(point: Vector2, bones: PackedVector2Array) -> float:
	var nearest: float = INF
	for bone: int in range(0, bones.size(), 2):
		nearest = minf(nearest, _segment_distance(point, bones[bone], bones[bone + 1]))
	return nearest


## Cobertura de la corona en un punto de su sistema de coordenadas, con un borde suave de un pixel:
## se toman 3 x 3 muestras alrededor del pixel.
static func _crown_coverage(
	local: Vector2,
	points: PackedVector2Array,
	size: Vector2,
	band: float,
) -> float:
	var inside: int = 0
	for offset_y: int in range(-1, 2):
		for offset_x: int in range(-1, 2):
			var sample: Vector2 = local + Vector2(float(offset_x), float(offset_y)) * 0.34
			if Geometry2D.is_point_in_polygon(sample, points):
				inside += 1
			elif absf(sample.x) <= size.x * 0.5 and sample.y <= 0.0 and sample.y >= -band:
				inside += 1
	return float(inside) / 9.0
