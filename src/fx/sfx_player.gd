class_name SfxPlayer
extends Node
## Reproduce los efectos de sonido (SfxLibrary) y decide cuando suenan los que ya se pueden
## deducir de lo que hay. Nodo `Main/SfxPlayer`. Al arrancar genera todos los sonidos.
##
## API: play(nombre, x del mundo). Hasta POOL_SIZE sonidos a la vez; si no queda voz libre, corta la
## mas antigua. Un mismo sonido ocupa como mucho MAX_SAME_SOUND voces: el siguiente corta al suyo
## mas antiguo, asi que una minigun o un laser no se comen las voces de los golpes. Cada sonido sale con un tono un poco distinto cada vez y, si se da la x, mas a la
## izquierda o a la derecha segun donde caiga en pantalla. Todo va al bus SFX (los buses de
## panorama SFX_L2, SFX_L1, SFX_R1 y SFX_R2 se crean aqui y salen por SFX), asi que el volumen de
## efectos de Settings manda sobre todo.
##
## Lo que suena solo, sin que nadie llame a play:
##   - jump / air_jump: la senal `jumped` de cada stickman simulado en este proceso;
##   - hit_light / hit_heavy: su senal `knocked_back`, segun la velocidad de lanzamiento. Es un
##     apano para cuando nadie avisa de cada golpe: en el juego lo apaga HitFeel al arrancar
##     (`knockback_sounds_enabled = false`), que es quien llama a play con HIT_LIGHT / HIT_HEAVY /
##     PUNCH_WHOOSH. Con el apagado, un knockback que no venga de un golpe (la tecla K) no suena;
##   - land: un stickman simulado que vuelve a tocar suelo tras un rato en el aire;
##   - respawn / ko: un jugador (simulado o titere) aparece o desaparece en plena ronda;
##   - countdown_beep x3, go y round_end: las fases de MatchState, con su hora de inicio comun;
##   - ui_move / ui_accept / ui_back: el foco de Godot (menu y opciones) y, en el lobby, el
##     registro de jugadores (entrar, color, listo, salir).
## Los titeres de otros jugadores no avisan de saltos ni de golpes: de ellos solo suenan
## reaparicion y KO.
## Con --sfx-demo reproduce todos los sonidos en bucle con su nombre en pantalla (para oirlos).
## Otras piezas del juego pueden traer sus propios sonidos con register_sound (las habilidades):
## se reproducen y se cuentan igual, y entran en la demostracion detras de los de SfxLibrary. Los de
## las armas (SfxGuns) y los de las trampas y mecanicas (SfxTraps) se dan de alta aqui mismo al
## arrancar, justo despues de los de SfxLibrary.

## Se pidio un sonido que existe (suene o no: sin salida de audio tambien cuenta).
signal requested(sound: StringName)

const POOL_SIZE: int = 12
## Voces que ocupa como mucho un mismo sonido a la vez (una racha de disparos automaticos).
const MAX_SAME_SOUND: int = 3
## Variacion de tono de cada reproduccion: +/- 4 %.
const PITCH_SPREAD: float = 0.04
## Sonidos que siempre salen con el mismo tono.
const FIXED_PITCH: Array[StringName] = [
	SfxLibrary.COUNTDOWN_BEEP,
	SfxLibrary.GO,
	SfxLibrary.ROUND_END,
]
## Buses de panorama, de izquierda a derecha, y su posicion (-1 izquierda, 1 derecha). El del
## centro es el propio SFX.
const PAN_BUSES: Array[StringName] = [&"SFX_L2", &"SFX_L1", Settings.BUS_SFX, &"SFX_R1", &"SFX_R2"]
const PAN_VALUES: Array[float] = [-0.6, -0.3, 0.0, 0.3, 0.6]
## Un lanzamiento a esta velocidad (px/s) o mas suena a golpe fuerte.
const HEAVY_LAUNCH_SPEED: float = 500.0
## Aterrizaje: ticks minimos en el aire, velocidad minima de caida (px/s) y ticks entre dos.
const LAND_MIN_AIR_TICKS: int = 12
const LAND_MIN_FALL_SPEED: float = 150.0
const LAND_COOLDOWN_TICKS: int = 24
const COUNTDOWN_BEEPS: int = 3
## Acciones que mueven el foco por un menu.
const NAV_ACTIONS: Array[StringName] = [
	&"ui_up",
	&"ui_down",
	&"ui_left",
	&"ui_right",
	&"ui_focus_next",
	&"ui_focus_prev",
]
const DEMO_STEP_SECONDS: float = 1.1
const DEMO_FONT_SIZE: int = 56
const ARG_DEMO: String = "sfx-demo"

## Los golpes de prueba (y cualquier knockback) suenan a golpe. Ver la cabecera.
var knockback_sounds_enabled: bool = true

var _spawn_manager: SpawnManager = null
var _streams: Dictionary[StringName, AudioStreamWAV] = { }
var _voices: Array[AudioStreamPlayer] = []
## Orden en que empezo a sonar cada voz (0 = nunca).
var _voice_serials: PackedInt64Array = PackedInt64Array()
## Que sonido tiene cada voz.
var _voice_sounds: Array[StringName] = []
var _serial: int = 0
var _last_bus: StringName = &""
var _requests: Dictionary[StringName, int] = { }
var _unknown_requests: int = 0
var _stolen_voices: int = 0
var _render_ms: float = 0.0
var _extra_render_ms: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Stickmen simulados aqui, por jugador, y lo que hace falta para detectar su aterrizaje.
var _stickmen: Dictionary[int, Stickman] = { }
var _air_ticks: Dictionary[int, int] = { }
var _fall_speed: Dictionary[int, float] = { }
var _land_wait: Dictionary[int, int] = { }
## Ultima x conocida de cada jugador en el mundo (para situar su KO).
var _last_x: Dictionary[int, float] = { }
var _countdown_second: int = 0
## Color y "listo" de cada jugador la ultima vez que cambio el registro.
var _lobby_colors: Dictionary[int, int] = { }
var _lobby_ready: Dictionary[int, bool] = { }
var _nav_pending: bool = false
var _nav_focus_before: Control = null
## Frame en el que un cambio de la pantalla de opciones ya sono: el "aceptar" del mismo boton no.
var _quiet_accept_frame: int = -1
## Sonidos anadidos con register_sound, en el orden en que llegaron.
var _extra_names: Array[StringName] = []
var _demo_label: Label = null
var _demo_index: int = -1
var _demo_time: float = 0.0


## Crea el nodo. `spawn_manager`: de donde salen las apariciones (null = sin sonidos de jugador).
static func create(spawn_manager: SpawnManager) -> SfxPlayer:
	var player: SfxPlayer = SfxPlayer.new()
	player.name = "SfxPlayer"
	player._spawn_manager = spawn_manager
	return player


func _ready() -> void:
	var started_usec: int = Time.get_ticks_usec()
	_streams = SfxLibrary.render_all()
	_render_ms = float(Time.get_ticks_usec() - started_usec) / 1000.0
	started_usec = Time.get_ticks_usec()
	_rng.randomize()
	for sound: StringName in SfxLibrary.NAMES:
		_requests[sound] = 0
	SfxGuns.register_all(self)
	SfxTraps.register_all(self)
	_extra_render_ms = float(Time.get_ticks_usec() - started_usec) / 1000.0
	ensure_pan_buses()
	_voice_serials.resize(POOL_SIZE)
	_voice_sounds.resize(POOL_SIZE)
	_voice_sounds.fill(&"")
	for index: int in POOL_SIZE:
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.name = "Voice%d" % index
		voice.bus = Settings.BUS_SFX
		add_child(voice)
		_voices.append(voice)
	if _spawn_manager != null:
		_spawn_manager.player_spawned.connect(_on_player_spawned)
		_spawn_manager.player_despawned.connect(_on_player_despawned)
	MatchState.phase_changed.connect(_on_phase_changed)
	PlayerRegistry.player_added.connect(_on_player_added)
	PlayerRegistry.player_removed.connect(_on_player_removed)
	PlayerRegistry.changed.connect(_on_registry_changed)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	if CmdArgs.has_flag(ARG_DEMO):
		start_demo()


func _process(delta: float) -> void:
	_nav_pending = false
	if _demo_label == null:
		return
	_demo_time += delta
	if _demo_time >= DEMO_STEP_SECONDS:
		_demo_time = 0.0
		advance_demo()


func _physics_process(_delta: float) -> void:
	_step_countdown()
	_step_landings()


func _input(event: InputEvent) -> void:
	# Una tecla o un boton de moverse por un menu: si a continuacion cambia el foco, suena.
	if event is InputEventMouseMotion:
		return
	for action: StringName in NAV_ACTIONS:
		if event.is_action_pressed(action, true):
			_nav_pending = true
			_nav_focus_before = get_viewport().gui_get_focus_owner()
			return


## Pide un sonido de SfxLibrary (o uno dado de alta). `world_x`: donde ocurre en el mundo (NAN = en
## el centro). `volume_db`: cuanto mas bajo que su volumen normal (0 = el suyo; negativo = mas flojo).
## `delay_s`: empieza a sonar pasado ese tiempo (la peticion se cuenta ya). Un nombre desconocido se
## cuenta aparte y no suena.
func play(
	sound: StringName,
	world_x: float = NAN,
	volume_db: float = 0.0,
	delay_s: float = 0.0,
) -> void:
	var stream: AudioStreamWAV = _streams.get(sound)
	if stream == null:
		_unknown_requests += 1
		return
	_requests[sound] += 1
	requested.emit(sound)
	if delay_s > 0.0 and is_inside_tree():
		get_tree().create_timer(delay_s).timeout.connect(
			_start_voice.bind(sound, stream, world_x, volume_db),
		)
		return
	_start_voice(sound, stream, world_x, volume_db)


## Saca el sonido por una voz.
func _start_voice(
	sound: StringName,
	stream: AudioStreamWAV,
	world_x: float,
	volume_db: float,
) -> void:
	var index: int = _pick_voice(sound)
	var voice: AudioStreamPlayer = _voices[index]
	_serial += 1
	_voice_serials[index] = _serial
	_voice_sounds[index] = sound
	voice.stream = stream
	voice.volume_db = minf(volume_db, 0.0)
	voice.pitch_scale = 1.0
	if not FIXED_PITCH.has(sound):
		voice.pitch_scale = 1.0 + _rng.randf_range(-PITCH_SPREAD, PITCH_SPREAD)
	_last_bus = bus_for_pan(get_pan(world_x))
	voice.bus = _last_bus
	voice.play()


func has_sound(sound: StringName) -> bool:
	return _streams.has(sound)


## Anade un sonido que no esta en SfxLibrary: lo genera con su receta y desde entonces se pide por
## su nombre como cualquier otro. Devuelve false, sin cambiar nada, si el nombre ya existe o la
## receta no da sonido.
func register_sound(
	sound: StringName,
	recipe: SfxSynth.Recipe,
	seed_value: int = SfxLibrary.DEFAULT_SEED,
) -> bool:
	if _streams.has(sound) or recipe == null or recipe.get_duration_ms() <= 0.0:
		return false
	_streams[sound] = SfxSynth.render(recipe, seed_value)
	_requests[sound] = 0
	_extra_names.append(sound)
	return true


## Todos los sonidos que se pueden pedir: los de SfxLibrary y, detras, los anadidos.
func get_sound_names() -> Array[StringName]:
	var names: Array[StringName] = SfxLibrary.NAMES.duplicate()
	names.append_array(_extra_names)
	return names


## El sonido ya generado, o null si el nombre no existe.
func get_stream(sound: StringName) -> AudioStreamWAV:
	return _streams.get(sound)


## Veces que se ha pedido un sonido desde que arranco (0 si el nombre no existe).
func get_request_count(sound: StringName) -> int:
	return _requests.get(sound, 0)


## Cuantas veces se han pedido, entre todos, los sonidos de esa lista.
func count_requests(sounds: Array[StringName]) -> int:
	var total: int = 0
	for sound: StringName in sounds:
		total += _requests.get(sound, 0)
	return total


func get_total_requests() -> int:
	var total: int = 0
	for sound: StringName in _requests:
		total += _requests[sound]
	return total


## Peticiones con un nombre que no existe.
func get_unknown_request_count() -> int:
	return _unknown_requests


## Voces que estan sonando ahora (nunca mas de POOL_SIZE).
func get_playing_count() -> int:
	var count: int = 0
	for voice: AudioStreamPlayer in _voices:
		if voice.playing:
			count += 1
	return count


## Veces que hubo que cortar un sonido para que sonara otro.
func get_stolen_count() -> int:
	return _stolen_voices


## Lo que tardo en generarse la libreria entera al arrancar (ms).
func get_render_ms() -> float:
	return _render_ms


## Lo que tardo, ademas, en generarse los sonidos de las armas y de las trampas (ms).
func get_extra_render_ms() -> float:
	return _extra_render_ms


## Bus por el que salio el ultimo sonido pedido ("" si aun no hubo ninguno).
func get_last_bus() -> StringName:
	return _last_bus


## Todas las peticiones en una linea: "jump=1 air_jump=0 ..." (pruebas).
func describe_requests() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for sound: StringName in SfxLibrary.NAMES:
		parts.append("%s=%d" % [sound, _requests[sound]])
	return " ".join(parts)


## Panorama (-0.6 a 0.6) de una x del mundo segun donde cae en pantalla; NAN = centro.
func get_pan(world_x: float) -> float:
	if is_nan(world_x) or not is_inside_tree():
		return 0.0
	var viewport: Viewport = get_viewport()
	var width: float = viewport.get_visible_rect().size.x
	if width <= 0.0:
		return 0.0
	var screen_x: float = (viewport.get_canvas_transform() * Vector2(world_x, 0.0)).x
	return pan_from_fraction(screen_x / width)


## Panorama de una posicion en pantalla: 0 = borde izquierdo, 0.5 = centro, 1 = borde derecho.
static func pan_from_fraction(fraction: float) -> float:
	var extreme: float = PAN_VALUES[PAN_VALUES.size() - 1]
	return clampf((fraction * 2.0 - 1.0) * extreme, -extreme, extreme)


## Bus de panorama mas cercano a `pan`.
static func bus_for_pan(pan: float) -> StringName:
	var best: int = 0
	for index: int in PAN_VALUES.size():
		if absf(PAN_VALUES[index] - pan) < absf(PAN_VALUES[best] - pan):
			best = index
	return PAN_BUSES[best]


## Crea los buses de panorama que falten: cada uno con un AudioEffectPanner y salida a SFX (o a
## Master si el proyecto no tuviera bus SFX).
static func ensure_pan_buses() -> void:
	var has_sfx: bool = AudioServer.get_bus_index(Settings.BUS_SFX) >= 0
	for index: int in PAN_BUSES.size():
		var bus_name: StringName = PAN_BUSES[index]
		if bus_name == Settings.BUS_SFX or AudioServer.get_bus_index(bus_name) >= 0:
			continue
		var bus: int = AudioServer.bus_count
		AudioServer.add_bus(bus)
		AudioServer.set_bus_name(bus, bus_name)
		AudioServer.set_bus_send(bus, Settings.BUS_SFX if has_sfx else Settings.BUS_MASTER)
		var panner: AudioEffectPanner = AudioEffectPanner.new()
		panner.pan = PAN_VALUES[index]
		AudioServer.add_bus_effect(bus, panner)


## Empieza la demostracion: un cartel en pantalla y, cada DEMO_STEP_SECONDS, el sonido siguiente.
func start_demo() -> void:
	if _demo_label != null:
		return
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "SfxDemo"
	layer.layer = 100
	add_child(layer)
	_demo_label = Label.new()
	_demo_label.name = "Label"
	_demo_label.position = Vector2(60.0, 40.0)
	_demo_label.add_theme_font_size_override("font_size", DEMO_FONT_SIZE)
	_demo_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	_demo_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_demo_label.add_theme_constant_override("outline_size", 12)
	_demo_label.text = "SFX: ..."
	layer.add_child(_demo_label)
	_demo_index = -1
	# El primero suena en el primer frame.
	_demo_time = DEMO_STEP_SECONDS


## Reproduce el sonido siguiente de la demostracion y lo anuncia en el cartel.
func advance_demo() -> void:
	if _demo_label == null:
		return
	var names: Array[StringName] = get_sound_names()
	_demo_index = (_demo_index + 1) % names.size()
	var sound: StringName = names[_demo_index]
	_demo_label.text = "SFX %d/%d: %s  (%d ms)" % [
		_demo_index + 1,
		names.size(),
		sound,
		roundi(get_stream(sound).get_length() * 1000.0),
	]
	play(sound)


func get_demo_text() -> String:
	return _demo_label.text if _demo_label != null else ""


## Voz para `sound`: si ya ocupa MAX_SAME_SOUND, la mas antigua de las suyas (se corta); si no, una
## libre o, si todas suenan, la que empezo antes (se corta).
func _pick_voice(sound: StringName) -> int:
	var free: int = -1
	var oldest: int = -1
	var oldest_same: int = -1
	var same: int = 0
	for index: int in POOL_SIZE:
		if not _voices[index].playing:
			if free < 0:
				free = index
			continue
		if oldest < 0 or _voice_serials[index] < _voice_serials[oldest]:
			oldest = index
		if _voice_sounds[index] == sound:
			same += 1
			if oldest_same < 0 or _voice_serials[index] < _voice_serials[oldest_same]:
				oldest_same = index
	if same >= MAX_SAME_SOUND:
		_stolen_voices += 1
		_voices[oldest_same].stop()
		return oldest_same
	if free >= 0:
		return free
	_stolen_voices += 1
	_voices[oldest].stop()
	return oldest


## Pitidos de la cuenta atras: uno al entrar en cada uno de los ultimos COUNTDOWN_BEEPS segundos
## antes de la hora de inicio (a -3 s, -2 s y -1 s).
func _step_countdown() -> void:
	if MatchState.phase != MatchState.Phase.COUNTDOWN:
		_countdown_second = 0
		return
	var second: int = ceili(float(MatchState.get_countdown_left_ms()) / 1000.0)
	if second == _countdown_second:
		return
	_countdown_second = second
	if second >= 1 and second <= COUNTDOWN_BEEPS:
		play(SfxLibrary.COUNTDOWN_BEEP)


## Aterrizajes de los stickmen simulados aqui, y la ultima x de cada uno.
func _step_landings() -> void:
	for player_id: int in _stickmen:
		var stickman: Stickman = _stickmen[player_id]
		var center_x: float = stickman.get_center().x
		_last_x[player_id] = center_x
		if _land_wait[player_id] > 0:
			_land_wait[player_id] -= 1
		if not stickman.is_grounded():
			_air_ticks[player_id] += 1
			_fall_speed[player_id] = stickman.get_velocity().y
			continue
		var landed: bool = (
			_air_ticks[player_id] >= LAND_MIN_AIR_TICKS
			and _fall_speed[player_id] >= LAND_MIN_FALL_SPEED and _land_wait[player_id] == 0
		)
		_air_ticks[player_id] = 0
		_fall_speed[player_id] = 0.0
		if landed:
			_land_wait[player_id] = LAND_COOLDOWN_TICKS
			play(SfxLibrary.LAND, center_x)


func _is_playing_phase() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	_stickmen.erase(player_id)
	var stickman: Stickman = node as Stickman
	if stickman != null:
		_stickmen[player_id] = stickman
		_air_ticks[player_id] = 0
		_fall_speed[player_id] = 0.0
		# Recien aparecido cae un poco hasta asentarse: eso no es un aterrizaje.
		_land_wait[player_id] = LAND_COOLDOWN_TICKS
		stickman.jumped.connect(_on_jumped.bind(stickman))
		stickman.knocked_back.connect(_on_knocked_back.bind(stickman))
		# Al salir del arbol (lo quite quien lo quite) deja de seguirse: nunca queda uno liberado.
		stickman.tree_exiting.connect(_on_stickman_exiting.bind(player_id, stickman))
	_last_x[player_id] = _spawn_manager.get_player_center(player_id).x
	# Las apariciones del principio de la ronda (en la cuenta atras) no suenan.
	if _is_playing_phase():
		play(SfxLibrary.RESPAWN, _last_x[player_id])


func _on_stickman_exiting(player_id: int, stickman: Stickman) -> void:
	if _stickmen.get(player_id) == stickman:
		_stickmen.erase(player_id)


func _on_player_despawned(player_id: int) -> void:
	var last_x: float = _last_x.get(player_id, NAN)
	_last_x.erase(player_id)
	if _is_playing_phase():
		play(SfxLibrary.KO, last_x)


func _on_jumped(air: bool, stickman: Stickman) -> void:
	play(SfxLibrary.AIR_JUMP if air else SfxLibrary.JUMP, stickman.get_center().x)


func _on_knocked_back(launch: Vector2, stickman: Stickman) -> void:
	if not knockback_sounds_enabled:
		return
	var heavy: bool = launch.length() >= HEAVY_LAUNCH_SPEED
	play(SfxLibrary.HIT_HEAVY if heavy else SfxLibrary.HIT_LIGHT, stickman.get_center().x)


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.PLAYING:
		play(SfxLibrary.GO)
	elif phase == MatchState.Phase.ROUND_END:
		play(SfxLibrary.ROUND_END)


## Lobby: alguien entra.
func _on_player_added(player_id: int) -> void:
	_lobby_colors[player_id] = PlayerRegistry.get_color_id(player_id)
	_lobby_ready[player_id] = PlayerRegistry.is_ready(player_id)
	if MatchState.is_in_lobby():
		play(SfxLibrary.UI_ACCEPT)


## Lobby: alguien sale.
func _on_player_removed(player_id: int) -> void:
	_lobby_colors.erase(player_id)
	_lobby_ready.erase(player_id)
	if MatchState.is_in_lobby():
		play(SfxLibrary.UI_BACK)


## Lobby: alguien cambia de color (suena a moverse) o se marca listo (suena a aceptar). Dejar de
## estar listo no suena: al volver de una partida les pasa a todos a la vez.
func _on_registry_changed() -> void:
	for player_id: int in PlayerRegistry.get_player_ids():
		if not _lobby_colors.has(player_id):
			continue
		var color: int = PlayerRegistry.get_color_id(player_id)
		var ready: bool = PlayerRegistry.is_ready(player_id)
		var color_changed: bool = color != _lobby_colors[player_id]
		var got_ready: bool = ready and not _lobby_ready[player_id]
		_lobby_colors[player_id] = color
		_lobby_ready[player_id] = ready
		if not MatchState.is_in_lobby():
			continue
		if color_changed:
			play(SfxLibrary.UI_MOVE)
		if got_ready:
			play(SfxLibrary.UI_ACCEPT)


## El foco de Godot paso a otro control. Si fue por una tecla de moverse, suena. De paso se
## enganchan el boton (su `pressed` suena a aceptar) y la pantalla de opciones que lo contenga.
func _on_focus_changed(control: Control) -> void:
	if control == null:
		return
	var button: BaseButton = control as BaseButton
	if button != null and not button.pressed.is_connected(_on_ui_button_pressed):
		button.pressed.connect(_on_ui_button_pressed)
	var options: Options = _find_options(control)
	if options != null and not options.value_changed.is_connected(_on_option_changed):
		options.value_changed.connect(_on_option_changed)
		options.closed.connect(_on_options_closed)
	if _nav_pending and control != _nav_focus_before:
		_nav_pending = false
		play(SfxLibrary.UI_MOVE)


func _find_options(control: Control) -> Options:
	var node: Node = control
	while node != null:
		if node is Options:
			return node as Options
		node = node.get_parent()
	return null


func _on_ui_button_pressed() -> void:
	if Engine.get_process_frames() != _quiet_accept_frame:
		play(SfxLibrary.UI_ACCEPT)


func _on_option_changed(_key: StringName) -> void:
	_quiet_accept_frame = Engine.get_process_frames()
	play(SfxLibrary.UI_MOVE)


func _on_options_closed() -> void:
	_quiet_accept_frame = Engine.get_process_frames()
	play(SfxLibrary.UI_BACK)
