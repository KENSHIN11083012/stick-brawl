class_name MusicSynth
extends RefCounted
## Sintetizador de la musica: dos bucles cortos hechos solo con funciones matematicas, sin ningun
## archivo de audio, sin azar y sin ruido. La misma llamada da siempre los mismos bytes.
##
##   LOBBY   la sala de entrada, los resultados: La menor, 60 pulsos por minuto, 4 compases (16 s).
##           Un colchon de tres notas que cambia de acorde una vez por compas (Am, F, C, G, con cada
##           nota moviendose como mucho un tono), un bajo largo y unas pocas notas sueltas, agudas y
##           suaves, que caen sobre el acorde.
##   PLAY    la ronda: Re menor, 90 pulsos por minuto, 8 compases (21.3 s). El mismo colchon mas
##           bajo (Dm, Bb, F, C, dos compases cada uno), un bajo corto de tres golpes por compas, un
##           latido grave en los pulsos 1 y 3 y un arpegio lento, una nota por pulso.
##
## Todo es senos puros, algunos con un segundo armonico, a 11025 Hz: no hay nada por encima de 2 kHz,
## que es donde estan los golpes y los saltos de los efectos, y asi la musica no los tapa. Los picos
## son bajos a proposito (la musica es fondo) y los volumenes de Opciones mandan sobre el bus Music.
##
## Los bucles son periodicos: una nota que se pasa del final se escribe de nuevo desde el principio
## (la cola de la ultima nota suena bajo la primera), asi que la union no tiene clic. Los dos
## duran un numero exacto de pulsos y cada pulso, un numero entero de muestras.
##
## Generarlos tarda del orden de un segundo (GDScript): MusicPlayer lo hace en un hilo, no en el
## arranque. Las funciones son estaticas y no tocan nada del arbol, asi que valen en cualquier hilo.

const SAMPLE_RATE: int = 11025
const INT16_MAX: float = 32767.0
const LOBBY: StringName = &"lobby"
const PLAY: StringName = &"play"
## Todas las pistas, en orden fijo.
const NAMES: Array[StringName] = [LOBBY, PLAY]
## Pico de cada pista ya normalizada. Muy por debajo de 1.0: es fondo, y los efectos van a 0.3-0.9.
const PEAK_LOBBY: float = 0.26
const PEAK_PLAY: float = 0.3

const LOBBY_BPM: int = 60
const LOBBY_BEATS: int = 16
const PLAY_BPM: int = 90
const PLAY_BEATS: int = 32
const BEATS_PER_BAR: int = 4
const LOBBY_CHORD_COUNT: int = 4
const PLAY_CHORD_COUNT: int = 4

## Acordes del colchon: 3 notas MIDI por acorde, en orden. En LOBBY uno por compas; en PLAY, uno
## cada dos. Cada nota se mueve como mucho un tono hasta la del acorde siguiente, y el ultimo vuelve
## al primero.
const LOBBY_CHORDS: PackedInt32Array = [57, 60, 64, 57, 60, 65, 55, 60, 64, 55, 59, 62]
const LOBBY_ROOTS: PackedInt32Array = [45, 41, 48, 43]
## Notas sueltas de LOBBY: pulso (desde el inicio del bucle), nota MIDI y fuerza, de tres en tres.
const LOBBY_MELODY: PackedFloat32Array = [
	0.0,
	76.0,
	1.0,
	1.5,
	72.0,
	0.8,
	3.0,
	69.0,
	0.7,
	5.0,
	72.0,
	0.9,
	6.5,
	69.0,
	0.7,
	8.0,
	76.0,
	1.0,
	10.0,
	79.0,
	0.8,
	11.0,
	76.0,
	0.7,
	12.5,
	74.0,
	0.8,
	14.0,
	71.0,
	0.8,
	15.0,
	67.0,
	0.6,
]
const PLAY_CHORDS: PackedInt32Array = [57, 62, 65, 58, 62, 65, 57, 60, 65, 55, 60, 64]
const PLAY_ROOTS: PackedInt32Array = [38, 46, 41, 48]
## Croma (mitad de pulso) de cada compas en la que suena el bajo corto: 3 + 3 + 2.
const PLAY_BASS_SLOTS: PackedInt32Array = [0, 3, 6]
## Pulsos de cada compas en los que late el bombo.
const PLAY_THUMP_BEATS: PackedInt32Array = [0, 2]
## Nota del acorde (0-2) que toca el arpegio en cada uno de los 8 pulsos de un acorde.
const PLAY_ARP: PackedInt32Array = [0, 1, 2, 1, 2, 1, 0, 1]

## El segundo oscilador del colchon va un poco desafinado (cada nota "respira", ~0.7 Hz en La 220).
const PAD_DETUNE: float = 1.003
const PAD_DETUNE_GAIN: float = 0.7
const PAD_GAIN: float = 0.2
const BASS_GAIN: float = 0.5
const MELODY_GAIN: float = 0.3
const PLAY_BASS_GAIN: float = 0.45
const THUMP_GAIN: float = 0.55
const ARP_GAIN: float = 0.17


## Notas de una pista, normalizadas a su pico, en el rango -1..1. Nombre desconocido: vacio.
static func render_samples(track: StringName) -> PackedFloat32Array:
	var builder: Builder = Builder.new()
	match track:
		LOBBY:
			builder.setup(LOBBY_BPM, LOBBY_BEATS)
			_build_lobby(builder)
			return builder.finish(PEAK_LOBBY)
		PLAY:
			builder.setup(PLAY_BPM, PLAY_BEATS)
			_build_play(builder)
			return builder.finish(PEAK_PLAY)
	return PackedFloat32Array()


## Muestras de 16 bits (little endian, mono) de una pista, listas para un AudioStreamWAV.
static func render_pcm(track: StringName) -> PackedByteArray:
	return to_pcm(render_samples(track))


## Una pista como sonido en bucle. Nombre desconocido: null.
static func render(track: StringName) -> AudioStreamWAV:
	var samples: PackedFloat32Array = render_samples(track)
	if samples.is_empty():
		return null
	return make_stream(to_pcm(samples))


static func to_pcm(samples: PackedFloat32Array) -> PackedByteArray:
	var data: PackedByteArray = PackedByteArray()
	data.resize(samples.size() * 2)
	for index: int in samples.size():
		data.encode_s16(index * 2, roundi(clampf(samples[index], -1.0, 1.0) * INT16_MAX))
	return data


## Sonido de 16 bits, mono, que da vueltas sobre toda su longitud.
static func make_stream(pcm: PackedByteArray) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	@warning_ignore("integer_division")
	stream.loop_end = pcm.size() / 2
	return stream


static func has_track(track: StringName) -> bool:
	return NAMES.has(track)


## Muestras que dura el bucle de una pista (0 si no existe).
static func get_loop_samples(track: StringName) -> int:
	match track:
		LOBBY:
			return samples_per_beat(LOBBY_BPM) * LOBBY_BEATS
		PLAY:
			return samples_per_beat(PLAY_BPM) * PLAY_BEATS
	return 0


static func get_loop_seconds(track: StringName) -> float:
	return float(get_loop_samples(track)) / float(SAMPLE_RATE)


static func samples_per_beat(bpm: int) -> int:
	return roundi(float(SAMPLE_RATE) * 60.0 / float(bpm))


static func midi_to_hz(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


## Valor eficaz de las diferencias entre muestras seguidas: lo "abrupto" que es una pista de por si.
static func get_step_rms(samples: PackedFloat32Array) -> float:
	if samples.size() < 2:
		return 0.0
	var sum: float = 0.0
	for index: int in samples.size() - 1:
		var step: float = samples[index + 1] - samples[index]
		sum += step * step
	return sqrt(sum / float(samples.size() - 1))


## Salto entre la ultima muestra del bucle y la primera, que es lo que se oye al dar la vuelta.
static func get_join_step(samples: PackedFloat32Array) -> float:
	if samples.size() < 2:
		return 0.0
	return absf(samples[0] - samples[samples.size() - 1])


## Curvatura (segunda diferencia) mas alta de la pista dentro de ella: lo mas "picudo" que tiene.
static func get_max_curvature(samples: PackedFloat32Array) -> float:
	var worst: float = 0.0
	for index: int in range(1, samples.size() - 1):
		worst = maxf(worst, absf(samples[index + 1] - 2.0 * samples[index] + samples[index - 1]))
	return worst


## Curvatura en los dos puntos de la union (al dar la vuelta). Un clic en la union la dispara muy
## por encima de la maxima del resto de la pista; una union continua queda dentro.
static func get_join_curvature(samples: PackedFloat32Array) -> float:
	var count: int = samples.size()
	if count < 3:
		return 0.0
	return maxf(
		absf(samples[count - 2] - 2.0 * samples[count - 1] + samples[0]),
		absf(samples[count - 1] - 2.0 * samples[0] + samples[1]),
	)


static func _build_lobby(builder: Builder) -> void:
	var beat: int = builder.beat
	for chord: int in LOBBY_CHORD_COUNT:
		var start: float = float(chord * BEATS_PER_BAR)
		for tone: int in 3:
			var note: PackedFloat32Array = builder.sustained(
				LOBBY_CHORDS[chord * 3 + tone],
				5 * beat,
				beat,
				beat,
				0.0,
				PAD_DETUNE_GAIN,
			)
			builder.add(note, start, PAD_GAIN)
		var bass: PackedFloat32Array = builder.sustained(
			LOBBY_ROOTS[chord],
			BEATS_PER_BAR * beat,
			roundi(float(beat) * 0.2),
			roundi(float(beat) * 0.5),
			0.35,
			0.0,
		)
		builder.add(bass, start, BASS_GAIN)
	for at: int in range(0, LOBBY_MELODY.size(), 3):
		var bell: PackedFloat32Array = builder.pluck(
			roundi(LOBBY_MELODY[at + 1]),
			3 * beat,
			0.9,
			0.2,
		)
		builder.add(bell, LOBBY_MELODY[at], MELODY_GAIN * LOBBY_MELODY[at + 2])


static func _build_play(builder: Builder) -> void:
	var beat: int = builder.beat
	var chord_beats: int = 2 * BEATS_PER_BAR
	for chord: int in PLAY_CHORD_COUNT:
		var start: float = float(chord * chord_beats)
		for tone: int in 3:
			var note: PackedFloat32Array = builder.sustained(
				PLAY_CHORDS[chord * 3 + tone],
				(chord_beats + 1) * beat,
				beat,
				beat,
				0.0,
				PAD_DETUNE_GAIN,
			)
			builder.add(note, start, PAD_GAIN)
			var arp_note: PackedFloat32Array = builder.pluck(
				PLAY_CHORDS[chord * 3 + tone] + 12,
				beat * 2,
				0.35,
				0.2,
			)
			for step: int in chord_beats:
				if PLAY_ARP[step] == tone:
					builder.add(arp_note, start + float(step), ARP_GAIN)
		var root: PackedFloat32Array = builder.pluck(PLAY_ROOTS[chord], beat, 0.14, 0.4)
		var thump: PackedFloat32Array = builder.thump(roundi(float(beat) * 0.25))
		for bar: int in 2:
			var bar_start: float = start + float(bar * BEATS_PER_BAR)
			for slot: int in PLAY_BASS_SLOTS:
				builder.add(root, bar_start + float(slot) * 0.5, PLAY_BASS_GAIN)
			for thump_beat: int in PLAY_THUMP_BEATS:
				builder.add(thump, bar_start + float(thump_beat), THUMP_GAIN)


## La mezcla de una pista y los buffers de notas que ya se han hecho (una nota igual se calcula
## una sola vez).
class Builder:
	extends RefCounted
	## Muestras por pulso.
	var beat: int = 0
	var mix: PackedFloat32Array = PackedFloat32Array()
	var _cache: Dictionary[Vector3i, PackedFloat32Array] = { }


	func setup(bpm: int, beats: int) -> void:
		beat = MusicSynth.samples_per_beat(bpm)
		mix.resize(beat * beats)
		mix.fill(0.0)


	## Suma una nota a la mezcla a partir del pulso `at_beats`. Si se pasa del final, el resto
	## sigue desde el principio.
	func add(note: PackedFloat32Array, at_beats: float, gain: float) -> void:
		var size: int = mix.size()
		var index: int = roundi(at_beats * float(beat)) % size
		for sample: int in note.size():
			mix[index] += note[sample] * gain
			index += 1
			if index == size:
				index = 0


	## Normaliza al pico dado y devuelve las muestras.
	func finish(peak: float) -> PackedFloat32Array:
		var current: float = 0.0
		for value: float in mix:
			current = maxf(current, absf(value))
		if current > 0.000001:
			var scale: float = peak / current
			for index: int in mix.size():
				mix[index] *= scale
		return mix


	## Nota mantenida: seno con subida y bajada en coseno, mas un segundo armonico (`harmonic`) y
	## una copia desafinada (`detune_gain`) si se piden.
	func sustained(
		midi: int,
		length: int,
		attack: int,
		release: int,
		harmonic: float,
		detune_gain: float,
	) -> PackedFloat32Array:
		var key: Vector3i = Vector3i(
			midi,
			length,
			hash([&"sustained", attack, release, harmonic, detune_gain]) & 0x7fffffff,
		)
		if _cache.has(key):
			return _cache[key]
		var out: PackedFloat32Array = PackedFloat32Array()
		out.resize(length)
		var step: float = TAU * MusicSynth.midi_to_hz(float(midi)) / float(MusicSynth.SAMPLE_RATE)
		var detuned: float = step * MusicSynth.PAD_DETUNE
		var rise: float = PI / float(maxi(attack, 1))
		var fall: float = PI / float(maxi(release, 1))
		var fall_from: int = length - release
		for index: int in length:
			var phase: float = float(index)
			var envelope: float = 1.0
			if index < attack:
				envelope = 0.5 - 0.5 * cos(rise * phase)
			elif index >= fall_from:
				envelope = 0.5 + 0.5 * cos(fall * float(index - fall_from))
			var value: float = sin(step * phase)
			if harmonic > 0.0:
				value += harmonic * sin(2.0 * step * phase)
			if detune_gain > 0.0:
				value += detune_gain * sin(detuned * phase)
			out[index] = value * envelope
		_cache[key] = out
		return out


	## Nota pulsada: ataque de 6 ms y caida exponencial de constante `tau` segundos; un segundo
	## armonico de fuerza `harmonic`. Acaba en cero.
	func pluck(midi: int, length: int, tau: float, harmonic: float) -> PackedFloat32Array:
		var key: Vector3i = Vector3i(midi, length, hash([&"pluck", tau, harmonic]) & 0x7fffffff)
		if _cache.has(key):
			return _cache[key]
		var out: PackedFloat32Array = PackedFloat32Array()
		out.resize(length)
		var step: float = TAU * MusicSynth.midi_to_hz(float(midi)) / float(MusicSynth.SAMPLE_RATE)
		var attack: int = maxi(roundi(0.006 * float(MusicSynth.SAMPLE_RATE)), 1)
		var release: int = maxi(roundi(float(length) * 0.1), 1)
		var fall_from: int = length - release
		var fall: float = PI / float(release)
		var decay: float = exp(-1.0 / (tau * float(MusicSynth.SAMPLE_RATE)))
		var level: float = 1.0
		for index: int in length:
			var phase: float = float(index)
			var envelope: float = level
			if index < attack:
				envelope *= float(index) / float(attack)
			elif index >= fall_from:
				envelope *= 0.5 + 0.5 * cos(fall * float(index - fall_from))
			out[index] = (sin(step * phase) + harmonic * sin(2.0 * step * phase)) * envelope
			level *= decay
		_cache[key] = out
		return out


	## Latido: seno que baja de 110 a 45 Hz en `length` muestras, con caida exponencial.
	func thump(length: int) -> PackedFloat32Array:
		var key: Vector3i = Vector3i(0, length, hash([&"thump"]) & 0x7fffffff)
		if _cache.has(key):
			return _cache[key]
		var out: PackedFloat32Array = PackedFloat32Array()
		out.resize(length)
		var freq: float = 110.0
		var ratio: float = pow(45.0 / 110.0, 1.0 / float(length))
		var attack: int = maxi(roundi(0.003 * float(MusicSynth.SAMPLE_RATE)), 1)
		var release: int = maxi(roundi(float(length) * 0.2), 1)
		var fall_from: int = length - release
		var fall: float = PI / float(release)
		var decay: float = exp(-5.0 / float(length))
		var level: float = 1.0
		var phase: float = 0.0
		for index: int in length:
			var envelope: float = level
			if index < attack:
				envelope *= float(index) / float(attack)
			elif index >= fall_from:
				envelope *= 0.5 + 0.5 * cos(fall * float(index - fall_from))
			out[index] = sin(phase) * envelope
			phase += TAU * freq / float(MusicSynth.SAMPLE_RATE)
			freq *= ratio
			level *= decay
		_cache[key] = out
		return out
