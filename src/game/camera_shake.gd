class_name CameraShake
extends RefCounted
## Sacudida de camara por "trauma": cada golpe suma trauma (0..1), el trauma baja solo a ritmo
## constante y la sacudida es trauma al cuadrado (un golpe flojo casi no se nota, uno fuerte si).
## Aqui solo se calcula el desplazamiento, en pixeles de pantalla; quien lo aplica es CameraRig, y
## solo en Camera2D.offset.
## El vaiven sale de un ruido con semilla: con la misma semilla y las mismas llamadas, la misma
## sacudida.

const MAX_OFFSET_PX: float = 28.0
const DECAY_SECONDS: float = 0.5
const FREQUENCY_HZ: float = 22.0
const DEFAULT_SEED: int = 1
## Por debajo de esto el trauma se da por terminado (evita restos de redondeo).
const TRAUMA_EPSILON: float = 0.000001
## Fila del ruido que lee cada eje (lejos una de otra para que no se parezcan).
const NOISE_ROW_X: float = 3.3
const NOISE_ROW_Y: float = 71.7

## Lo mas que se aparta la imagen (modulo del desplazamiento), en pixeles de pantalla.
var max_offset: float = MAX_OFFSET_PX
## Segundos que tarda un trauma de 1.0 en llegar a cero.
var decay_seconds: float = DECAY_SECONDS
## Vaivenes por segundo, mas o menos.
var frequency: float = FREQUENCY_HZ
## Escala elegida por el jugador (opciones): 0 = sin sacudida, 1 = entera.
var intensity: float = 1.0:
	set(value):
		intensity = clampf(value, 0.0, 1.0)

var _trauma: float = 0.0
var _time: float = 0.0
var _noise: FastNoiseLite = FastNoiseLite.new()


func _init() -> void:
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	_noise.frequency = 1.0
	_noise.seed = DEFAULT_SEED


## Cambia la semilla del vaiven y lo pone al principio.
func set_seed(shake_seed: int) -> void:
	_noise.seed = shake_seed
	_time = 0.0


## Suma trauma (un golpe). El total se queda en 0..1.
func add_trauma(amount: float) -> void:
	_trauma = clampf(_trauma + amount, 0.0, 1.0)


func get_trauma() -> float:
	return _trauma


## Quita la sacudida de golpe.
func clear() -> void:
	_trauma = 0.0


## Avanza `delta` segundos y devuelve el desplazamiento de este instante, en pixeles de pantalla.
## Sin trauma (o con intensidad 0) devuelve exactamente cero.
func step(delta: float) -> Vector2:
	if _trauma <= 0.0:
		return Vector2.ZERO
	_trauma -= delta / maxf(decay_seconds, 0.001)
	if _trauma < TRAUMA_EPSILON:
		_trauma = 0.0
		return Vector2.ZERO
	_time += delta
	if intensity <= 0.0:
		return Vector2.ZERO
	var along: float = _time * frequency
	var direction: Vector2 = Vector2(
		_noise.get_noise_2d(along, NOISE_ROW_X),
		_noise.get_noise_2d(along, NOISE_ROW_Y),
	)
	# El ruido va de -1 a 1 por eje: sin recortar, la diagonal pasaria del maximo.
	return direction.limit_length(1.0) * (max_offset * _trauma * _trauma * intensity)
