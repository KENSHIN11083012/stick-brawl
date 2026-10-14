class_name SfxSynth
extends RefCounted
## Sintetizador de efectos de sonido: funciones puras que convierten una receta en un
## AudioStreamWAV corto (16 bits, mono). No hay ningun archivo de sonido en el proyecto: todo sale
## de aqui, al arrancar.
##
## Una receta (Recipe) es una mezcla de capas (Layer). Cada capa es un oscilador (seno, cuadrada,
## sierra, triangular o ruido) con un barrido de tono exponencial, vibrato opcional, un filtro paso
## bajo opcional y otro paso alto opcional (los dos con barrido; juntos dejan una banda) y una
## envolvente: ataque, caida (potencia de lo que falta) y un final corto. La mezcla se normaliza al pico de la receta y lleva un fundido de entrada y otro
## de salida, para que no haga "clic" ni sature.
##
## Determinista: la misma receta con la misma semilla da exactamente las mismas muestras. La
## semilla solo cambia el resultado si alguna capa usa ruido.

enum Wave {
	SINE,
	SQUARE,
	SAW,
	TRIANGLE,
	## Ruido retenido: cambia de valor `freq` veces por segundo (cerca de la frecuencia de muestreo
	## es ruido blanco; mas abajo, cada vez mas grave y aspero).
	NOISE,
}

const SAMPLE_RATE: int = 22050
## Pico mas alto que puede tener un sonido (1.0 = fondo de escala).
const MAX_PEAK: float = 0.9
## Fundidos de los extremos, cubicos: al cabo de 1 ms la entrada va por (1/3)^3 = 3.7 % y a 1 ms del
## final la salida va por (1/5)^3 = 0.8 %.
const FADE_IN_MS: float = 3.0
const FADE_OUT_MS: float = 5.0
const INT16_MAX: float = 32767.0


## Convierte una receta en un sonido listo para reproducir.
static func render(recipe: Recipe, seed_value: int = 1) -> AudioStreamWAV:
	return to_stream(render_samples(recipe, seed_value))


## Muestras de una receta, entre -pico y +pico. Una receta sin capas da un sonido vacio.
static func render_samples(recipe: Recipe, seed_value: int = 1) -> PackedFloat32Array:
	var mix: PackedFloat32Array = PackedFloat32Array()
	var total: int = ms_to_samples(recipe.get_duration_ms())
	if total <= 0:
		return mix
	mix.resize(total)
	mix.fill(0.0)
	for index: int in recipe.layers.size():
		_add_layer(mix, recipe.layers[index], seed_value * 7919 + index * 104729 + 17)
	_apply_edge_fades(mix)
	_normalize(mix, clampf(recipe.peak, 0.0, MAX_PEAK))
	return mix


## Muestras (-1 a 1) a un AudioStreamWAV de 16 bits, mono, a SAMPLE_RATE.
static func to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for index: int in samples.size():
		data.encode_s16(index * 2, roundi(clampf(samples[index], -1.0, 1.0) * INT16_MAX))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream


## Muestras (-1 a 1) de un sonido hecho con to_stream (para medirlo en las pruebas).
static func get_samples(stream: AudioStreamWAV) -> PackedFloat32Array:
	var samples: PackedFloat32Array = PackedFloat32Array()
	if stream == null or stream.format != AudioStreamWAV.FORMAT_16_BITS or stream.stereo:
		return samples
	var data: PackedByteArray = stream.data
	@warning_ignore("integer_division")
	var count: int = data.size() / 2
	samples.resize(count)
	for index: int in count:
		samples[index] = float(data.decode_s16(index * 2)) / INT16_MAX
	return samples


static func ms_to_samples(milliseconds: float) -> int:
	return maxi(0, roundi(milliseconds * float(SAMPLE_RATE) / 1000.0))


## Valor absoluto mas alto de `samples` entre los indices `from` (incluido) y `to` (excluido).
static func get_peak(samples: PackedFloat32Array, from: int = 0, to: int = -1) -> float:
	var end: int = samples.size() if to < 0 else mini(to, samples.size())
	var peak: float = 0.0
	for index: int in range(maxi(from, 0), end):
		peak = maxf(peak, absf(samples[index]))
	return peak


## Valor eficaz (RMS) de `samples`.
static func get_rms(samples: PackedFloat32Array) -> float:
	if samples.is_empty():
		return 0.0
	var sum: float = 0.0
	for value: float in samples:
		sum += value * value
	return sqrt(sum / float(samples.size()))


## Suma una capa a la mezcla.
static func _add_layer(mix: PackedFloat32Array, layer: Layer, seed_value: int) -> void:
	var offset: int = ms_to_samples(layer.delay_ms)
	var count: int = mini(ms_to_samples(layer.duration_ms), mix.size() - offset)
	if count <= 0 or layer.gain == 0.0:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var inv_rate: float = 1.0 / float(SAMPLE_RATE)
	var freq: float = maxf(layer.freq_from, 1.0)
	var freq_ratio: float = pow(maxf(layer.freq_to, 1.0) / freq, 1.0 / float(count))
	var filtered: bool = layer.cutoff_from > 0.0
	var cutoff: float = maxf(layer.cutoff_from, 1.0)
	var cutoff_to: float = layer.cutoff_to if layer.cutoff_to > 0.0 else layer.cutoff_from
	var cutoff_ratio: float = pow(maxf(cutoff_to, 1.0) / cutoff, 1.0 / float(count))
	var high_passed: bool = layer.highpass_from > 0.0
	var high_cutoff: float = maxf(layer.highpass_from, 1.0)
	var high_to: float = layer.highpass_to if layer.highpass_to > 0.0 else layer.highpass_from
	var high_ratio: float = pow(maxf(high_to, 1.0) / high_cutoff, 1.0 / float(count))
	var attack: float = maxf(float(ms_to_samples(layer.attack_ms)), 1.0)
	var release: float = maxf(float(ms_to_samples(layer.release_ms)), 1.0)
	var vibrato: bool = layer.vibrato_hz > 0.0 and layer.vibrato_depth > 0.0
	var vibrato_step: float = TAU * layer.vibrato_hz * inv_rate
	var wave: Wave = layer.wave
	var duty: float = clampf(layer.duty, 0.05, 0.95)
	var decay: float = layer.decay
	var inv_count: float = 1.0 / float(count)
	var phase: float = 0.0
	var held: float = rng.randf_range(-1.0, 1.0)
	var low: float = 0.0
	var high_low: float = 0.0
	for index: int in count:
		var step: float = freq * inv_rate
		if vibrato:
			step *= 1.0 + layer.vibrato_depth * sin(vibrato_step * float(index))
		phase += step
		var wrapped: bool = phase >= 1.0
		if wrapped:
			phase -= floorf(phase)
		var value: float = 0.0
		match wave:
			Wave.SINE:
				value = sin(TAU * phase)
			Wave.SQUARE:
				value = 1.0 if phase < duty else -1.0
			Wave.SAW:
				value = 2.0 * phase - 1.0
			Wave.TRIANGLE:
				value = 4.0 * absf(phase - 0.5) - 1.0
			Wave.NOISE:
				if wrapped:
					held = rng.randf_range(-1.0, 1.0)
				value = held
		if filtered:
			# Paso bajo de un polo.
			var amount: float = TAU * cutoff * inv_rate
			low += (value - low) * amount / (amount + 1.0)
			value = low
			cutoff *= cutoff_ratio
		if high_passed:
			# Paso alto de un polo: lo que el paso bajo de la misma frecuencia deja fuera.
			var high_amount: float = TAU * high_cutoff * inv_rate
			high_low += (value - high_low) * high_amount / (high_amount + 1.0)
			value -= high_low
			high_cutoff *= high_ratio
		var left: float = 1.0 - float(index) * inv_count
		var envelope: float = minf(float(index) / attack, 1.0) * minf(
			float(count - index) / release,
			1.0,
		)
		if decay == 1.0:
			envelope *= left
		elif decay == 2.0:
			envelope *= left * left
		elif decay != 0.0:
			envelope *= pow(left, decay)
		mix[offset + index] += value * envelope * layer.gain
		freq *= freq_ratio


## Fundido cubico de entrada y de salida sobre la mezcla entera.
static func _apply_edge_fades(mix: PackedFloat32Array) -> void:
	@warning_ignore("integer_division")
	var half: int = mix.size() / 2
	var fade_in: int = mini(ms_to_samples(FADE_IN_MS), half)
	for index: int in fade_in:
		var gain: float = float(index) / float(fade_in)
		mix[index] *= gain * gain * gain
	var fade_out: int = mini(ms_to_samples(FADE_OUT_MS), half)
	for index: int in fade_out:
		var gain: float = float(index) / float(fade_out)
		mix[mix.size() - 1 - index] *= gain * gain * gain


## Escala la mezcla para que su pico sea `peak`. Una mezcla en silencio se queda como esta.
static func _normalize(mix: PackedFloat32Array, peak: float) -> void:
	var current: float = get_peak(mix)
	if current <= 0.000001:
		return
	var scale: float = peak / current
	for index: int in mix.size():
		mix[index] *= scale


## Una capa de una receta. Tiempos en ms, frecuencias en Hz.
class Layer:
	extends RefCounted
	var wave: Wave = Wave.SINE
	## Cuando empieza la capa dentro del sonido.
	var delay_ms: float = 0.0
	var duration_ms: float = 100.0
	## El tono va de `freq_from` a `freq_to` (barrido exponencial).
	var freq_from: float = 440.0
	var freq_to: float = 440.0
	## Peso de la capa en la mezcla (la mezcla se normaliza despues).
	var gain: float = 1.0
	var attack_ms: float = 2.0
	var release_ms: float = 8.0
	## Caida: la envolvente se multiplica por (lo que falta)^decay. 0 = sostenida, 1 = lineal,
	## 2 o mas = percusiva.
	var decay: float = 1.0
	## Parte del ciclo en alto de la onda cuadrada.
	var duty: float = 0.5
	## Paso bajo de `cutoff_from` a `cutoff_to` Hz; 0 = sin filtro.
	var cutoff_from: float = 0.0
	var cutoff_to: float = 0.0
	## Paso alto de `highpass_from` a `highpass_to` Hz; 0 = sin filtro.
	var highpass_from: float = 0.0
	var highpass_to: float = 0.0
	var vibrato_hz: float = 0.0
	## Cuanto se desvia el tono con el vibrato (0.05 = 5 %).
	var vibrato_depth: float = 0.0


## Una receta: capas y pico final.
class Recipe:
	extends RefCounted
	var layers: Array[Layer] = []
	## Pico del sonido ya normalizado (nunca mas de MAX_PEAK).
	var peak: float = 0.8


	## Anade una capa y la devuelve, para ajustar lo que no va en los argumentos.
	func add(
		wave: Wave,
		delay_ms: float,
		duration_ms: float,
		freq_from: float,
		freq_to: float,
		gain: float = 1.0,
		decay: float = 1.0,
	) -> Layer:
		var layer: Layer = Layer.new()
		layer.wave = wave
		layer.delay_ms = delay_ms
		layer.duration_ms = duration_ms
		layer.freq_from = freq_from
		layer.freq_to = freq_to
		layer.gain = gain
		layer.decay = decay
		layers.append(layer)
		return layer


	## Duracion del sonido: hasta que acaba la ultima capa.
	func get_duration_ms() -> float:
		var duration: float = 0.0
		for layer: Layer in layers:
			duration = maxf(duration, layer.delay_ms + layer.duration_ms)
		return duration
