class_name SfxSpectrum
extends RefCounted
## Mide un sonido sin oirlo: espectro con una FFT y de ahi el centroide (la "altura" media de lo que
## suena), cuanta energia cae en cada banda y cuanta fuera de la banda de la musica. Es para las
## pruebas y para la tabla de docs/TUNING.md; el juego no lo usa.
##
## La musica (MusicSynth) son senos puros: nada por encima de 2 kHz y casi todo entre 70 y 1500 Hz. Un
## efecto que se repite mucho deja la musica en paz si la mayor parte de su energia queda por encima
## de MUSIC_BAND_HIGH.

const LOW_BAND_HIGH: float = 200.0
const MUSIC_BAND_LOW: float = 70.0
const MUSIC_BAND_HIGH: float = 2000.0
## Potencia de dos minima de la FFT (el sonido se rellena de ceros hasta ella).
const MIN_FFT_SIZE: int = 1024


## Medidas de unas muestras (-1 a 1) a SfxSynth.SAMPLE_RATE:
##   duration_ms, peak, rms, centroid_hz,
##   low (energia por debajo de LOW_BAND_HIGH), mid (de ahi a MUSIC_BAND_HIGH) y high (por encima),
##   las tres como fraccion de la energia total (suman 1), y
##   outside_music (fraccion fuera de MUSIC_BAND_LOW..MUSIC_BAND_HIGH).
static func analyze(samples: PackedFloat32Array) -> Dictionary[StringName, float]:
	var result: Dictionary[StringName, float] = {
		&"duration_ms": float(samples.size()) * 1000.0 / float(SfxSynth.SAMPLE_RATE),
		&"peak": SfxSynth.get_peak(samples),
		&"rms": SfxSynth.get_rms(samples),
		&"centroid_hz": 0.0,
		&"low": 0.0,
		&"mid": 0.0,
		&"high": 0.0,
		&"outside_music": 0.0,
	}
	if samples.is_empty():
		return result
	var power: PackedFloat32Array = get_power_spectrum(samples)
	var bin_hz: float = float(SfxSynth.SAMPLE_RATE) / float(power.size() * 2)
	var total: float = 0.0
	var weighted: float = 0.0
	var low: float = 0.0
	var mid: float = 0.0
	var high: float = 0.0
	var outside: float = 0.0
	for index: int in range(1, power.size()):
		var hz: float = float(index) * bin_hz
		var energy: float = power[index]
		total += energy
		weighted += energy * hz
		if hz < LOW_BAND_HIGH:
			low += energy
		elif hz < MUSIC_BAND_HIGH:
			mid += energy
		else:
			high += energy
		if hz < MUSIC_BAND_LOW or hz >= MUSIC_BAND_HIGH:
			outside += energy
	if total <= 0.0:
		return result
	result[&"centroid_hz"] = weighted / total
	result[&"low"] = low / total
	result[&"mid"] = mid / total
	result[&"high"] = high / total
	result[&"outside_music"] = outside / total
	return result


## Potencia (modulo al cuadrado) de las frecuencias de 0 a SAMPLE_RATE / 2, en size / 2 + 1 casillas.
static func get_power_spectrum(samples: PackedFloat32Array) -> PackedFloat32Array:
	var size: int = MIN_FFT_SIZE
	while size < samples.size():
		size *= 2
	var real: PackedFloat32Array = PackedFloat32Array()
	var imag: PackedFloat32Array = PackedFloat32Array()
	real.resize(size)
	imag.resize(size)
	real.fill(0.0)
	imag.fill(0.0)
	for index: int in samples.size():
		real[index] = samples[index]
	_fft(real, imag)
	@warning_ignore("integer_division")
	var half: int = size / 2
	var power: PackedFloat32Array = PackedFloat32Array()
	power.resize(half + 1)
	for index: int in half + 1:
		power[index] = real[index] * real[index] + imag[index] * imag[index]
	return power


## Mezcla `count` copias de un sonido, una cada `interval_ms`, como si se disparara a ese ritmo, y
## devuelve la suma sin recortar: sirve para medir el pico de una racha (un arma automatica).
static func mix_repeated(
	samples: PackedFloat32Array,
	interval_ms: float,
	count: int,
) -> PackedFloat32Array:
	var step: int = SfxSynth.ms_to_samples(interval_ms)
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(step * maxi(count - 1, 0) + samples.size())
	mix.fill(0.0)
	for shot: int in count:
		var offset: int = shot * step
		for index: int in samples.size():
			mix[offset + index] += samples[index]
	return mix


## FFT en sitio (Cooley-Tukey, tamano potencia de dos).
static func _fft(real: PackedFloat32Array, imag: PackedFloat32Array) -> void:
	var size: int = real.size()
	var target: int = 0
	for index: int in range(1, size):
		var bit: int = size >> 1
		while target & bit:
			target ^= bit
			bit >>= 1
		target ^= bit
		if index < target:
			var temp_real: float = real[index]
			real[index] = real[target]
			real[target] = temp_real
			var temp_imag: float = imag[index]
			imag[index] = imag[target]
			imag[target] = temp_imag
	var length: int = 2
	while length <= size:
		var angle: float = -TAU / float(length)
		var step_real: float = cos(angle)
		var step_imag: float = sin(angle)
		@warning_ignore("integer_division")
		var half: int = length / 2
		for start: int in range(0, size, length):
			var turn_real: float = 1.0
			var turn_imag: float = 0.0
			for offset: int in half:
				var even: int = start + offset
				var odd: int = even + half
				var odd_real: float = real[odd] * turn_real - imag[odd] * turn_imag
				var odd_imag: float = real[odd] * turn_imag + imag[odd] * turn_real
				real[odd] = real[even] - odd_real
				imag[odd] = imag[even] - odd_imag
				real[even] += odd_real
				imag[even] += odd_imag
				var next_real: float = turn_real * step_real - turn_imag * step_imag
				turn_imag = turn_real * step_imag + turn_imag * step_real
				turn_real = next_real
		length *= 2
