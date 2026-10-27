class_name FxParticles
extends MultiMeshInstance2D
## Todas las particulas del juego en un solo nodo (`World/Fx/Particles`), dibujadas de una vez con
## un MultiMesh. Solo adorno: es local, no viaja por la red y no toca la fisica.
##
## API: burst(tipo, posicion, color, direccion). Tipos (KINDS) y cuantas particulas echa cada uno:
##   dust        4   polvo al saltar y al aterrizar: bocanadas pequenas, casi transparentes, 0.3 s
##   smoke       5   humo blanco de un ataque, en el puno: una bocanada blanda y corta que se abre
##                   en abanico estrecho hacia `direccion` y sube un poco
##   spawn       8   aparicion de un jugador: anillo pequeno en su color, 0.3 s
##   hit_light   5   chispas de un golpe flojo, hacia `direccion`
##   hit_heavy  13   12 chispas y un fogonazo: golpe fuerte
##   ko         30   28 chispas y 2 fogonazos en el color del jugador: el unico estallido grande
##   trail       2   estela de una habilidad: dos rayas finas del color del jugador, a lo largo de
##                   `direccion`, que se quedan atras y se apagan en 0.2 s
##   blink       7   un anillo pequeno de 6 puntos del color del jugador y un fogonazo flojo:
##                   donde desaparece y donde aparece quien se teletransporta
##   splat       7   manchas ovaladas del color del golpeado (sub-fase P6b, como el original):
##                   salen hacia donde va el golpe, caen con gravedad y se apagan en 1-1.4 s
## Lo de cada dia (saltar, aterrizar, atacar) es discreto a proposito; lo grande queda para golpes y KO,
## que son raros. Un tipo desconocido no emite nada y se cuenta aparte.
##
## Tope: MAX_PARTICLES vivas a la vez (caben 4 KO a la vez y aun sobra). Si una rafaga no cabe
## entera, sale lo que quepa y el resto se descarta (get_dropped_count). No hay un nodo por rafaga:
## no se crea ni se libera nada, asi que el numero de nodos bajo World/Fx no cambia nunca.
##
## El azar sale de un generador propio: set_seed() lo hace reproducible (pruebas).

const MAX_PARTICLES: int = 160
## Particulas de cada tipo de rafaga.
const DUST_COUNT: int = 4
const SMOKE_COUNT: int = 5
const SPAWN_COUNT: int = 8
const HIT_LIGHT_SPARKS: int = 5
const HIT_HEAVY_SPARKS: int = 12
const HIT_HEAVY_FLASHES: int = 1
const KO_SPARKS: int = 28
const KO_FLASHES: int = 2
const TRAIL_COUNT: int = 2
const TRAIL_ALPHA: float = 0.5
const BLINK_POINTS: int = 6
const SPLAT_COUNT: int = 7
## Lo que viven las manchas (s): entre una y otra.
const SPLAT_MIN_LIFE: float = 1.0
const SPLAT_MAX_LIFE: float = 1.4
const SPLAT_GRAVITY: float = 900.0
const BLINK_FLASHES: int = 1
const DUST_ALPHA: float = 0.3
const SMOKE_ALPHA: float = 0.5
## Medio abanico (rad) en el que se abre el humo alrededor de su direccion, y lo que baila cada
## bocanada dentro de el.
const SMOKE_FAN: float = 0.45
const SMOKE_FAN_JITTER: float = 0.08
const COLOR_SMOKE: Color = Color(0.95, 0.96, 1.0)
const KIND_DUST: StringName = &"dust"
const KIND_SMOKE: StringName = &"smoke"
const KIND_SPAWN: StringName = &"spawn"
const KIND_HIT_LIGHT: StringName = &"hit_light"
const KIND_HIT_HEAVY: StringName = &"hit_heavy"
const KIND_KO: StringName = &"ko"
const KIND_TRAIL: StringName = &"trail"
const KIND_BLINK: StringName = &"blink"
const KIND_SPLAT: StringName = &"splat"
const KINDS: Array[StringName] = [
	KIND_DUST,
	KIND_SMOKE,
	KIND_SPAWN,
	KIND_HIT_LIGHT,
	KIND_HIT_HEAVY,
	KIND_KO,
	KIND_TRAIL,
	KIND_BLINK,
	KIND_SPLAT,
]
const TEXTURE_SIZE: int = 32
const COLOR_DUST: Color = Color(0.78, 0.78, 0.84)
## Las chispas pasan de 1.0 para que el glow las recoja.
const SPARK_BOOST: float = 1.9
const COLOR_BOOST: float = 1.5
## Un delta mayor que esto (un tiron) se recorta: las particulas no dan saltos.
const MAX_STEP_SECONDS: float = 0.05

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _live: int = 0
var _peak_live: int = 0
var _emitted: int = 0
var _dropped: int = 0
var _unknown_bursts: int = 0
var _bursts: Dictionary[StringName, int] = { }
## De la ultima rafaga que emitio algo: donde nacieron sus particulas y con que velocidad (medias).
var _last_burst_center: Vector2 = Vector2.ZERO
var _last_burst_velocity: Vector2 = Vector2.ZERO
## Hay algo dibujado que aun no se ha borrado del MultiMesh.
var _uploaded: int = 0
# Una entrada por particula viva (0 .. _live - 1).
var _positions: PackedVector2Array = PackedVector2Array()
var _velocities: PackedVector2Array = PackedVector2Array()
var _colors: PackedColorArray = PackedColorArray()
## Segundos vividos y segundos que dura.
var _ages: PackedFloat32Array = PackedFloat32Array()
var _spans: PackedFloat32Array = PackedFloat32Array()
## Tamano (px) al nacer y al morir.
var _sizes_from: PackedFloat32Array = PackedFloat32Array()
var _sizes_to: PackedFloat32Array = PackedFloat32Array()
var _gravities: PackedFloat32Array = PackedFloat32Array()
var _drags: PackedFloat32Array = PackedFloat32Array()
## Cuanto se estira a lo largo de su velocidad (0 = redonda), en segundos de recorrido.
var _stretches: PackedFloat32Array = PackedFloat32Array()


func _init() -> void:
	name = "Particles"
	_rng.randomize()
	_positions.resize(MAX_PARTICLES)
	_velocities.resize(MAX_PARTICLES)
	_colors.resize(MAX_PARTICLES)
	_ages.resize(MAX_PARTICLES)
	_spans.resize(MAX_PARTICLES)
	_sizes_from.resize(MAX_PARTICLES)
	_sizes_to.resize(MAX_PARTICLES)
	_gravities.resize(MAX_PARTICLES)
	_drags.resize(MAX_PARTICLES)
	_stretches.resize(MAX_PARTICLES)
	for kind: StringName in KINDS:
		_bursts[kind] = 0
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE
	var mesh: MultiMesh = MultiMesh.new()
	mesh.transform_format = MultiMesh.TRANSFORM_2D
	mesh.use_colors = true
	mesh.mesh = quad
	mesh.instance_count = MAX_PARTICLES
	mesh.visible_instance_count = 0
	# Sin esto el motor tendria que recalcular la caja de todas las instancias en cada frame.
	mesh.custom_aabb = AABB(Vector3(-20000.0, -20000.0, -1.0), Vector3(40000.0, 40000.0, 2.0))
	multimesh = mesh
	texture = make_texture()


func _process(delta: float) -> void:
	if _live == 0 and _uploaded == 0:
		return
	step(delta)
	_upload()


## Emite una rafaga. `direction`: hacia donde va el golpe o el movimiento (cero = hacia todos lados
## o, para el polvo, hacia arriba). Devuelve cuantas particulas salieron.
func burst(kind: StringName, at: Vector2, color: Color, direction: Vector2 = Vector2.ZERO) -> int:
	if not _bursts.has(kind) or not at.is_finite():
		_unknown_bursts += 1
		return 0
	_bursts[kind] += 1
	var before: int = _live
	var aim: Vector2 = direction.normalized() if direction.is_finite() else Vector2.ZERO
	match kind:
		KIND_DUST:
			_emit_dust(at, color, aim)
		KIND_SMOKE:
			_emit_smoke(at, aim)
		KIND_SPAWN:
			_emit_spawn(at, color)
		KIND_HIT_LIGHT:
			_emit_sparks(at, color, aim, HIT_LIGHT_SPARKS, 220.0, 420.0, 0.22)
		KIND_HIT_HEAVY:
			_emit_sparks(at, color, aim, HIT_HEAVY_SPARKS, 320.0, 700.0, 0.36)
			_emit_flash(at, HIT_HEAVY_FLASHES, 18.0)
		KIND_KO:
			_emit_ko(at, color, aim)
		KIND_TRAIL:
			_emit_trail(at, color, aim)
		KIND_BLINK:
			_emit_blink(at, color)
		KIND_SPLAT:
			_emit_splat(at, color, aim)
	_peak_live = maxi(_peak_live, _live)
	if _live > before:
		var center: Vector2 = Vector2.ZERO
		var velocity: Vector2 = Vector2.ZERO
		for index: int in range(before, _live):
			center += _positions[index]
			velocity += _velocities[index]
		_last_burst_center = center / (_live - before)
		_last_burst_velocity = velocity / (_live - before)
	return _live - before


## Avanza todas las particulas `delta` segundos y retira las que se acaban.
func step(delta: float) -> void:
	var dt: float = clampf(delta, 0.0, MAX_STEP_SECONDS)
	var index: int = 0
	while index < _live:
		var age: float = _ages[index] + dt
		if age >= _spans[index]:
			# La ultima ocupa su sitio; se vuelve a mirar este mismo indice.
			_live -= 1
			_copy(_live, index)
			continue
		_ages[index] = age
		var velocity: Vector2 = _velocities[index]
		velocity.y += _gravities[index] * dt
		velocity *= maxf(1.0 - _drags[index] * dt, 0.0)
		_velocities[index] = velocity
		_positions[index] += velocity * dt
		index += 1


## Quita todas las particulas.
func clear() -> void:
	_live = 0
	_upload()


## Semilla del azar de las particulas (para pruebas reproducibles).
func set_seed(value: int) -> void:
	_rng.seed = value


func get_live_count() -> int:
	return _live


## El maximo de particulas vivas a la vez desde que arranco.
func get_peak_live() -> int:
	return _peak_live


func get_emitted_count() -> int:
	return _emitted


## Particulas que no salieron porque ya habia MAX_PARTICLES.
func get_dropped_count() -> int:
	return _dropped


## Rafagas pedidas de un tipo (0 si el tipo no existe).
func get_burst_count(kind: StringName) -> int:
	return _bursts.get(kind, 0)


func get_total_bursts() -> int:
	var total: int = 0
	for kind: StringName in _bursts:
		total += _bursts[kind]
	return total


## Rafagas pedidas con un tipo que no existe o una posicion no finita.
func get_unknown_burst_count() -> int:
	return _unknown_bursts


## Todas las rafagas en una linea: "dust=3 spawn=1 ..." (pruebas).
func describe_bursts() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for kind: StringName in KINDS:
		parts.append("%s=%d" % [kind, _bursts[kind]])
	return " ".join(parts)


## Posicion de una particula viva (pruebas).
func get_particle_position(index: int) -> Vector2:
	return _positions[index] if index >= 0 and index < _live else Vector2.INF


## Punto medio en el que nacieron las particulas de la ultima rafaga que emitio algo (pruebas).
func get_last_burst_center() -> Vector2:
	return _last_burst_center


## Velocidad media (px/s) con la que salieron las particulas de esa rafaga: hacia donde se va.
func get_last_burst_velocity() -> Vector2:
	return _last_burst_velocity


## Disco blanco de borde suave, generado por codigo: la forma de todas las particulas.
static func make_texture() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.62, 1.0])
	gradient.colors = PackedColorArray(
		[Color(1.0, 1.0, 1.0, 1.0), Color(1.0, 1.0, 1.0, 0.9), Color(1.0, 1.0, 1.0, 0.0)]
	)
	var disc: GradientTexture2D = GradientTexture2D.new()
	disc.gradient = gradient
	disc.width = TEXTURE_SIZE
	disc.height = TEXTURE_SIZE
	disc.fill = GradientTexture2D.FILL_RADIAL
	disc.fill_from = Vector2(0.5, 0.5)
	disc.fill_to = Vector2(1.0, 0.5)
	return disc


## Color con los canales multiplicados (puede pasar de 1: HDR) y el alfa que se diga.
static func boosted(color: Color, factor: float, alpha: float = 1.0) -> Color:
	return Color(color.r * factor, color.g * factor, color.b * factor, alpha)

# --- Recetas ---


## Polvo: unas pocas bocanadas grises, pequenas y casi transparentes, que se abren a los lados.
func _emit_dust(at: Vector2, color: Color, aim: Vector2) -> void:
	var tint: Color = Color(COLOR_DUST.lerp(color, 0.2), DUST_ALPHA)
	var base: Vector2 = aim if aim != Vector2.ZERO else Vector2.UP
	for index: int in DUST_COUNT:
		# Mitad hacia cada lado, con algo de la direccion pedida.
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var push: Vector2 = Vector2(side * _rng.randf_range(0.5, 1.0), -_rng.randf_range(0.05, 0.3))
		var velocity: Vector2 = (push + base * 0.3) * _rng.randf_range(35.0, 90.0)
		var size: float = _rng.randf_range(4.0, 7.0)
		_add(
			at + Vector2(_rng.randf_range(-4.0, 4.0), _rng.randf_range(-2.0, 0.0)),
			velocity,
			tint,
			_rng.randf_range(0.18, 0.3),
			size,
			size * 1.7,
			-40.0,
			4.0,
			0.0,
		)


## Humo: unas pocas bocanadas blancas y blandas que nacen juntas, se hinchan y se van enseguida. Se
## abren en un abanico estrecho y simetrico alrededor de `aim` (asi el conjunto deriva hacia donde
## va el golpe, no hacia un lado) y suben un poco, como humo. Sin direccion se abren en redondo.
## Siempre blanco: el color pedido no cuenta.
func _emit_smoke(at: Vector2, aim: Vector2) -> void:
	var turn: float = _rng.randf() * TAU
	for index: int in SMOKE_COUNT:
		# De -1 a 1 a lo ancho del abanico; las del centro van mas deprisa que las de los lados.
		var side: float = 2.0 * index / (SMOKE_COUNT - 1) - 1.0
		var angle: float = turn + TAU * index / SMOKE_COUNT
		var speed: float = _rng.randf_range(20.0, 40.0)
		if aim != Vector2.ZERO:
			var jitter: float = _rng.randf_range(-SMOKE_FAN_JITTER, SMOKE_FAN_JITTER)
			angle = aim.angle() + side * SMOKE_FAN + jitter
			speed = _rng.randf_range(65.0, 110.0) * (1.0 - 0.35 * absf(side))
		var size: float = _rng.randf_range(8.0, 12.0)
		_add(
			at + Vector2(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-2.0, 2.0)),
			Vector2.from_angle(angle) * speed,
			Color(COLOR_SMOKE, SMOKE_ALPHA),
			_rng.randf_range(0.24, 0.32),
			size,
			size * 2.2,
			-60.0,
			4.5,
			0.0,
		)


## Aparicion: un anillo pequeno que se abre, en el color del jugador.
func _emit_spawn(at: Vector2, color: Color) -> void:
	var bright: Color = boosted(color, COLOR_BOOST, 0.85)
	var turn: float = _rng.randf() * TAU
	for index: int in SPAWN_COUNT:
		var angle: float = turn + TAU * index / SPAWN_COUNT
		_add(
			at,
			Vector2.from_angle(angle) * _rng.randf_range(150.0, 190.0),
			bright,
			_rng.randf_range(0.24, 0.32),
			5.0,
			1.5,
			0.0,
			5.0,
			0.01,
		)


## Chispas alargadas: en abanico hacia `aim`, o en todas direcciones si no hay direccion.
func _emit_sparks(
	at: Vector2,
	color: Color,
	aim: Vector2,
	count: int,
	speed_min: float,
	speed_max: float,
	max_life: float,
) -> void:
	var hot: Color = boosted(color.lerp(Color.WHITE, 0.35), SPARK_BOOST)
	for index: int in count:
		var angle: float = _rng.randf() * TAU
		if aim != Vector2.ZERO:
			angle = aim.angle() + _rng.randf_range(-0.75, 0.75)
		_add(
			at,
			Vector2.from_angle(angle) * _rng.randf_range(speed_min, speed_max),
			hot,
			_rng.randf_range(max_life * 0.5, max_life),
			_rng.randf_range(3.0, 4.5),
			1.5,
			700.0,
			2.5,
			0.04,
		)


## Fogonazo: discos blancos que se apagan enseguida.
func _emit_flash(at: Vector2, count: int, size: float) -> void:
	for index: int in count:
		_add(
			at + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-6.0, 6.0)),
			Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(10.0, 50.0),
			Color(1.5, 1.5, 1.5, 0.7),
			_rng.randf_range(0.07, 0.12),
			size,
			size * 1.6,
			0.0,
			0.0,
			0.0,
		)


## KO: el unico estallido grande, en el color del jugador y cargado hacia `aim`.
func _emit_ko(at: Vector2, color: Color, aim: Vector2) -> void:
	var bright: Color = boosted(color, COLOR_BOOST)
	for index: int in KO_SPARKS:
		var angle: float = _rng.randf() * TAU
		var speed: float = _rng.randf_range(220.0, 760.0)
		var velocity: Vector2 = Vector2.from_angle(angle) * speed + aim * speed * 0.6
		var shade: Color = bright if index % 3 != 0 else boosted(Color.WHITE, COLOR_BOOST)
		_add(
			at,
			velocity,
			shade,
			_rng.randf_range(0.4, 0.8),
			_rng.randf_range(5.0, 9.0),
			2.0,
			520.0,
			1.8,
			0.014,
		)
	_emit_flash(at, KO_FLASHES, 26.0)


## Manchas: ovaladas (estiradas a lo largo de su velocidad), del color del golpeado y sin brillo de
## mas, en abanico hacia donde va el golpe y algo hacia arriba; caen con gravedad.
func _emit_splat(at: Vector2, color: Color, aim: Vector2) -> void:
	var base: Vector2 = aim if aim != Vector2.ZERO else Vector2.UP
	var tint: Color = Color(color, 1.0)
	for index: int in SPLAT_COUNT:
		var angle: float = base.angle() + _rng.randf_range(-0.9, 0.9)
		var velocity: Vector2 = Vector2.from_angle(angle) * _rng.randf_range(150.0, 420.0)
		velocity.y -= _rng.randf_range(60.0, 160.0)
		var size: float = _rng.randf_range(5.0, 8.0)
		_add(
			at,
			velocity,
			tint,
			_rng.randf_range(SPLAT_MIN_LIFE, SPLAT_MAX_LIFE),
			size,
			size * 0.5,
			SPLAT_GRAVITY,
			0.6,
			0.03,
		)


## Color de una particula viva (pruebas).
func get_particle_color(index: int) -> Color:
	return _colors[index] if index >= 0 and index < _live else Color(0.0, 0.0, 0.0, 0.0)


## Estela: un par de rayas finas del color del jugador, a lo largo de `aim` (hacia atras de quien
## se mueve), repartidas a la altura del torso. Se apagan enseguida.
func _emit_trail(at: Vector2, color: Color, aim: Vector2) -> void:
	var tint: Color = boosted(color, COLOR_BOOST, TRAIL_ALPHA)
	var along: Vector2 = aim if aim != Vector2.ZERO else Vector2.LEFT
	for index: int in TRAIL_COUNT:
		_add(
			at + Vector2(_rng.randf_range(-6.0, 6.0), _rng.randf_range(-26.0, 30.0)),
			along * _rng.randf_range(160.0, 260.0),
			tint,
			_rng.randf_range(0.14, 0.2),
			3.5,
			1.5,
			0.0,
			6.0,
			0.09,
		)


## Blink: un anillo pequeno de puntos del color del jugador que se abre despacio, y un fogonazo
## flojo y corto en el centro.
func _emit_blink(at: Vector2, color: Color) -> void:
	var bright: Color = boosted(color, COLOR_BOOST, 0.8)
	var turn: float = _rng.randf() * TAU
	for index: int in BLINK_POINTS:
		var angle: float = turn + TAU * index / BLINK_POINTS
		_add(
			at + Vector2.from_angle(angle) * 10.0,
			Vector2.from_angle(angle) * _rng.randf_range(70.0, 100.0),
			bright,
			_rng.randf_range(0.18, 0.24),
			4.5,
			1.5,
			0.0,
			5.0,
			0.0,
		)
	for index: int in BLINK_FLASHES:
		_add(at, Vector2.ZERO, Color(1.3, 1.3, 1.3, 0.4), 0.1, 16.0, 30.0, 0.0, 0.0, 0.0)


func _add(
	at: Vector2,
	velocity: Vector2,
	color: Color,
	span: float,
	size_from: float,
	size_to: float,
	gravity: float,
	drag: float,
	stretch: float,
) -> void:
	if _live >= MAX_PARTICLES:
		_dropped += 1
		return
	var index: int = _live
	_live += 1
	_emitted += 1
	_positions[index] = at
	_velocities[index] = velocity
	_colors[index] = color
	_ages[index] = 0.0
	_spans[index] = maxf(span, 0.01)
	_sizes_from[index] = size_from
	_sizes_to[index] = size_to
	_gravities[index] = gravity
	_drags[index] = drag
	_stretches[index] = stretch


func _copy(from: int, to: int) -> void:
	if from == to:
		return
	_positions[to] = _positions[from]
	_velocities[to] = _velocities[from]
	_colors[to] = _colors[from]
	_ages[to] = _ages[from]
	_spans[to] = _spans[from]
	_sizes_from[to] = _sizes_from[from]
	_sizes_to[to] = _sizes_to[from]
	_gravities[to] = _gravities[from]
	_drags[to] = _drags[from]
	_stretches[to] = _stretches[from]


## Pasa las particulas vivas al MultiMesh: sitio, tamano, giro y color de cada una.
func _upload() -> void:
	var mesh: MultiMesh = multimesh
	for index: int in _live:
		var life: float = _ages[index] / _spans[index]
		var size: float = lerpf(_sizes_from[index], _sizes_to[index], life)
		var velocity: Vector2 = _velocities[index]
		var length: float = size + velocity.length() * _stretches[index]
		var angle: float = velocity.angle() if _stretches[index] > 0.0 else 0.0
		mesh.set_instance_transform_2d(
			index,
			Transform2D(angle, Vector2(length, size), 0.0, _positions[index]),
		)
		var color: Color = _colors[index]
		# Se apaga en el ultimo 60 % de su vida.
		color.a *= clampf((1.0 - life) / 0.6, 0.0, 1.0)
		mesh.set_instance_color(index, color)
	mesh.visible_instance_count = _live
	_uploaded = _live
