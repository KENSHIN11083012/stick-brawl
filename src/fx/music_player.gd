class_name MusicPlayer
extends Node
## Pone la musica del juego (MusicSynth): un solo AudioStreamPlayer, siempre por el bus Music, de modo
## que el volumen de musica de Opciones (Settings) manda sobre todo. Nodo `Main/MusicPlayer`.
##
## Al arrancar manda a un hilo generar las pistas (tardan del orden de un segundo: el juego no se
## entera) y empieza a sonar en cuanto estan. Que suena lo decide la fase de la partida
## (`track_for_phase`): en la sala de entrada y en los resultados, LOBBY; durante la ronda, PLAY; en
## la carga, la cuenta atras y el cierre de ronda, nada (asi se oyen los pitidos y el "ya"). Los cambios
## son fundidos: sale la pista actual y entra la nueva, sin cortes.
##
## No toca el volumen de ningun bus: solo el de su propio reproductor para los fundidos.

## Ya estan generadas las pistas.
signal tracks_ready
## Cambio lo que suena (`track` vacio = nada). Se emite cuando empieza a sonar la nueva, no al pedirla.
signal track_changed(track: StringName)

const BUS: StringName = Settings.BUS_MUSIC
## Con --scenario no hay musica (las corridas son mudas y la generacion les quitaria CPU), salvo que se
## pida con --music.
const ARG_SCENARIO: String = "scenario"
const ARG_MUSIC: String = "music"
const NO_TRACK: StringName = &""
## Segundos que tarda en salir una pista y en entrar la siguiente.
const FADE_OUT_SECONDS: float = 0.8
const FADE_IN_SECONDS: float = 1.5
## Por debajo de este volumen lineal se da por silenciada.
const SILENT_LINEAR: float = 0.001
const SILENT_DB: float = -80.0

## Milisegundos que tardo el hilo en generar las pistas (0 hasta que acaba).
var _generation_ms: float = 0.0
var _voice: AudioStreamPlayer = null
var _streams: Dictionary[StringName, AudioStreamWAV] = { }
var _job: Job = null
var _task_id: int = -1
## Lo que debe sonar segun la fase, y lo que suena ahora.
var _wanted: StringName = NO_TRACK
var _current: StringName = NO_TRACK
## Volumen lineal del reproductor (el fundido) y a donde va.
var _gain: float = 0.0
var _target_gain: float = 0.0
var _deferred: bool = true


## Resultado de generar las pistas en un hilo. Solo lo toca el hilo hasta que acaba y despues
## solo el juego.
class Job:
	extends RefCounted
	var pcm: Dictionary[StringName, PackedByteArray] = { }
	var duration_usec: int = 0


	func run() -> void:
		var started: int = Time.get_ticks_usec()
		for track: StringName in MusicSynth.NAMES:
			pcm[track] = MusicSynth.render_pcm(track)
		duration_usec = Time.get_ticks_usec() - started


## Crea el nodo. `deferred` false: las pistas se generan en _ready, en el mismo hilo (pruebas).
static func create(deferred: bool = true) -> MusicPlayer:
	var player: MusicPlayer = MusicPlayer.new()
	player.name = "MusicPlayer"
	player._deferred = deferred
	return player


## Si el juego, arrancado con estos argumentos, debe tener musica.
static func is_wanted_by_args() -> bool:
	return not CmdArgs.has_flag(ARG_SCENARIO) or CmdArgs.has_flag(ARG_MUSIC)


## Pista que corresponde a una fase de la partida.
static func track_for_phase(phase: int) -> StringName:
	match phase:
		MatchState.Phase.LOBBY, MatchState.Phase.MATCH_END:
			return MusicSynth.LOBBY
		MatchState.Phase.PLAYING:
			return MusicSynth.PLAY
	return NO_TRACK


func _ready() -> void:
	_voice = AudioStreamPlayer.new()
	_voice.name = "Voice"
	_voice.bus = BUS
	_voice.volume_db = SILENT_DB
	add_child(_voice)
	MatchState.phase_changed.connect(_on_phase_changed)
	_wanted = track_for_phase(MatchState.phase)
	_job = Job.new()
	if _deferred:
		_task_id = WorkerThreadPool.add_task(_job.run, false, "MusicSynth")
	else:
		_job.run()
		_collect()


func _process(delta: float) -> void:
	if _task_id != -1 and WorkerThreadPool.is_task_completed(_task_id):
		_collect()
	step_fade(delta)


## Avanza el fundido y cambia de pista cuando toca. Lo llama _process; las pruebas, a mano.
func step_fade(delta: float) -> void:
	if _streams.is_empty():
		return
	if _wanted != _current:
		_gain = maxf(_gain - delta / FADE_OUT_SECONDS, 0.0)
		if _gain <= SILENT_LINEAR:
			_gain = 0.0
			_switch_to(_wanted)
	elif _current != NO_TRACK:
		_gain = minf(_gain + delta / FADE_IN_SECONDS, 1.0)
	_voice.volume_db = linear_to_db(_gain) if _gain > SILENT_LINEAR else SILENT_DB


## Espera a que acabe el hilo y deja las pistas listas (pruebas; el juego no espera nunca).
func wait_until_ready() -> void:
	_collect()


func is_ready() -> bool:
	return not _streams.is_empty()


## Pista que suena ahora (NO_TRACK = nada).
func get_current_track() -> StringName:
	return _current


## Pista que deberia sonar segun la fase.
func get_wanted_track() -> StringName:
	return _wanted


## Volumen lineal del fundido (0 a 1).
func get_gain() -> float:
	return _gain


func is_playing() -> bool:
	return _voice != null and _voice.playing


func get_voice() -> AudioStreamPlayer:
	return _voice


func get_bus_name() -> StringName:
	return _voice.bus


func get_stream(track: StringName) -> AudioStreamWAV:
	return _streams.get(track)


## Lo que tardo el hilo en generar las pistas, en ms (0 si aun no acabo).
func get_generation_ms() -> float:
	return _generation_ms


## Fija a mano lo que debe sonar (pruebas y escenas; en el juego lo manda la fase).
func request_track(track: StringName) -> void:
	_wanted = track


func _collect() -> void:
	if _task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1
	if _job == null:
		return
	for track: StringName in _job.pcm:
		_streams[track] = MusicSynth.make_stream(_job.pcm[track])
	_generation_ms = float(_job.duration_usec) / 1000.0
	_job = null
	tracks_ready.emit()


func _switch_to(track: StringName) -> void:
	_current = track
	if track == NO_TRACK or not _streams.has(track):
		_current = NO_TRACK
		_voice.stop()
	else:
		_voice.stream = _streams[track]
		_voice.play()
	track_changed.emit(_current)


func _on_phase_changed(phase: int, _previous: int) -> void:
	_wanted = track_for_phase(phase)
