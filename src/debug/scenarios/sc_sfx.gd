extends Scenario
## Efectos de sonido en una partida local de principio a fin, con teclas simuladas. Sin salida de
## audio (--headless) no se oye nada: se comprueba QUE se pide y CUANDO, con los contadores de
## SfxPlayer. Como suenan lo juzga una persona (play.cmd --sfx-demo).
##   - los 16 sonidos de SfxLibrary y los de las armas (SfxGuns) y de las trampas (SfxTraps) existen,
##     con su formato, su duracion, sin saturar y sin clic, y generar los 16 de SfxLibrary al arrancar
##     tardo menos de 500 ms (los de armas y trampas tienen su propio tope);
##   - menu y opciones: mover el foco, aceptar, cambiar un valor y volver suenan una vez cada uno;
##   - lobby: entrar, cambiar de color y marcarse listo;
##   - cuenta atras: 3 pitidos a -3 s, -2 s y -1 s de la hora de inicio comun y "ya" en ella;
##   - en la ronda: 1 salto = 1 `jump`, 1 salto aereo = 1 `air_jump`, 1 aterrizaje = 1 `land`, un
##     golpe de prueba (la tecla K, que no es un golpe de combate) = ningun sonido de golpe (los
##     golpes los anuncia HitFeel: ver el escenario hit_feel), reaparecer = 1 `ko` + 1 `respawn`,
##     cerrar la ronda = 1 `round_end`;
##   - el ajuste de volumen de efectos mueve el bus SFX y a 0 lo silencia; un sonido con posicion
##     sale por el bus de su lado;
##   - una rafaga de 50 peticiones en un tick: ningun error y nunca mas voces sonando que las que hay.
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const KEY_TICKS: int = 4
const GAP_TICKS: int = 6
const REACT_TICKS: int = 20
const WAIT_TICKS: int = 900
const SETTLE_TICKS: int = 150
const AIR_JUMP_AFTER_TICKS: int = 30
const LAND_WAIT_TICKS: int = 300
const BURST: int = 50
const MAX_RENDER_MS: float = 500.0
const MAX_EXTRA_RENDER_MS: float = 1500.0
## Un tick de fisica son 8.33 ms: +/- 2 ticks. Vale sin ventana, con el reloj por ticks.
const TIMING_TOLERANCE_MS: int = 17
## Con ventana (-Visual) el reloj es el de la maquina y los ticks llegan de dos en dos, una vez por
## frame: el margen es de 3 frames a 60 Hz. Esa corrida es para oir y para probar el audio de
## verdad; la medida fina es la de sin ventana.
const TIMING_TOLERANCE_WINDOW_MS: int = 50
const COUNTDOWN_OFFSETS_MS: Array[int] = [-3000, -2000, -1000]
const MIN_RMS: float = 0.03
const EDGE_FRACTION: float = 0.05
const HALF_DB: float = -6.0
const HALF_DB_TOLERANCE: float = 1.0
const DOWNS_TO_OPTIONS: int = 3

var _main: Main = null
var _sfx: SfxPlayer = null
var _tick: int = 0
## Cada peticion de sonido: nombre, tick y ms respecto a la hora de inicio de la ronda.
var _log_names: PackedStringArray = PackedStringArray()
var _log_ticks: PackedInt32Array = PackedInt32Array()
var _log_offsets_ms: PackedInt32Array = PackedInt32Array()
var _max_playing: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 4000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_sfx = _main.get_node_or_null("SfxPlayer") as SfxPlayer
	if _sfx == null:
		finish(false, "Main no tiene SfxPlayer")
		return
	_sfx.requested.connect(_on_requested)
	_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	_max_playing = maxi(_max_playing, _sfx.get_playing_count())
	stepped.emit()


func _run() -> void:
	_check_library()
	await _menu_and_options()
	await _lobby()
	await _countdown()
	await _round()
	_check_volume_and_pan()
	await _burst()
	metrics["requests"] = _sfx.describe_requests()
	metrics["total_requests"] = _sfx.get_total_requests()
	metrics["unknown_requests"] = _sfx.get_unknown_request_count()
	metrics["stolen_voices"] = _sfx.get_stolen_count()
	metrics["max_playing"] = _max_playing
	metrics["problems"] = _problems.size()
	_expect(_sfx.get_unknown_request_count() == 0, "se pidio un sonido que no existe")
	finish(_problems.is_empty(), "; ".join(_problems))

# --- Partes ---


## Los 16 sonidos, medidos, y lo que tardo en generarse la libreria al arrancar.
func _check_library() -> void:
	metrics["render_ms_at_startup"] = snappedf(_sfx.get_render_ms(), 0.1)
	_expect(
		_sfx.get_render_ms() < MAX_RENDER_MS,
		"generar los sonidos tardo %.0f ms (max %.0f)" % [_sfx.get_render_ms(), MAX_RENDER_MS],
	)
	metrics["extra_render_ms_at_startup"] = snappedf(_sfx.get_extra_render_ms(), 0.1)
	_expect(
		_sfx.get_extra_render_ms() < MAX_EXTRA_RENDER_MS,
		"generar los sonidos de armas y trampas tardo %.0f ms (max %.0f)"
		% [_sfx.get_extra_render_ms(), MAX_EXTRA_RENDER_MS],
	)
	var edge: int = SfxSynth.ms_to_samples(1.0)
	var table: PackedStringArray = PackedStringArray()
	var checked: Array[StringName] = SfxLibrary.NAMES.duplicate()
	checked.append_array(SfxGuns.NAMES)
	checked.append_array(SfxTraps.NAMES)
	for sound: StringName in checked:
		var stream: AudioStreamWAV = _sfx.get_stream(sound)
		if stream == null:
			_problems.append("falta el sonido %s" % sound)
			continue
		var samples: PackedFloat32Array = SfxSynth.get_samples(stream)
		var length_ms: float = stream.get_length() * 1000.0
		var peak: float = SfxSynth.get_peak(samples)
		var rms: float = SfxSynth.get_rms(samples)
		var head: float = SfxSynth.get_peak(samples, 0, edge)
		var tail: float = SfxSynth.get_peak(samples, samples.size() - edge)
		table.append("%s %dms pico %.2f rms %.2f" % [sound, roundi(length_ms), peak, rms])
		_expect(stream.mix_rate == SfxSynth.SAMPLE_RATE, "%s: frecuencia de muestreo" % sound)
		_expect(
			length_ms >= SfxLibrary.MIN_DURATION_MS and length_ms <= SfxLibrary.MAX_DURATION_MS,
			"%s dura %.0f ms" % [sound, length_ms],
		)
		_expect(rms > MIN_RMS, "%s esta en silencio (rms %.3f)" % [sound, rms])
		_expect(peak <= SfxSynth.MAX_PEAK, "%s satura (pico %.3f)" % [sound, peak])
		_expect(
			head < EDGE_FRACTION * peak and tail < EDGE_FRACTION * peak,
			"%s empieza o termina con un salto" % sound,
		)
	metrics["sounds"] = table.size()
	metrics["sound_table"] = " | ".join(table)
	_expect(
		table.size() == 16 + SfxGuns.NAMES.size() + SfxTraps.NAMES.size(),
		"hay %d sonidos" % table.size(),
	)
	for bus_name: StringName in SfxPlayer.PAN_BUSES:
		_expect(AudioServer.get_bus_index(bus_name) >= 0, "no existe el bus %s" % bus_name)


## Menu: abajo, arriba y hasta "Opciones"; dentro, un cambio de valor; Esc; y elegir "Jugar".
func _menu_and_options() -> void:
	_main.open_menu()
	await _wait(REACT_TICKS)
	var menu: MainMenu = _main.get_menu()
	_expect_counts("al abrir el menu", { })
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_UP)
	_expect_counts("abajo y arriba en el menu", { SfxLibrary.UI_MOVE: 2 })
	for index: int in DOWNS_TO_OPTIONS:
		await _tap_key(KEY_DOWN)
	_expect(menu.get_focused_text() == "Opciones", "el foco esta en '%s'" % menu.get_focused_text())
	await _tap_key(KEY_ENTER)
	await _wait(REACT_TICKS)
	_expect(menu.get_options().is_open(), "no se abrieron las opciones")
	# Abrir las opciones mueve el foco a su primera fila, pero eso no es "moverse": no suena.
	_expect_counts("al entrar en opciones", { SfxLibrary.UI_MOVE: 5, SfxLibrary.UI_ACCEPT: 1 })
	await _tap_key(KEY_LEFT)
	_expect(Settings.get_master_volume() == 75, "izquierda no cambio el volumen general")
	_expect_counts("al cambiar un valor", { SfxLibrary.UI_MOVE: 6, SfxLibrary.UI_ACCEPT: 1 })
	await _tap_key(KEY_RIGHT)
	await _tap_key(KEY_RIGHT)
	await _tap_key(KEY_RIGHT)
	await _tap_key(KEY_RIGHT)
	await _tap_key(KEY_RIGHT)
	_expect(Settings.get_master_volume() == 100, "derecha no subio el volumen general al tope")
	await _tap_key(KEY_RIGHT)
	# En el tope el valor no cambia: tampoco suena.
	_expect_counts("en el tope", { SfxLibrary.UI_MOVE: 11, SfxLibrary.UI_ACCEPT: 1 })
	await _tap_key(KEY_ESCAPE)
	_expect(not menu.get_options().is_open(), "Esc no cerro las opciones")
	_expect_counts(
		"al volver de opciones",
		{ SfxLibrary.UI_MOVE: 11, SfxLibrary.UI_ACCEPT: 1, SfxLibrary.UI_BACK: 1 },
	)
	for index: int in DOWNS_TO_OPTIONS:
		await _tap_key(KEY_UP)
	_expect(menu.get_focused_text() == "Jugar en este PC", "el foco no volvio arriba")
	await _tap_key(KEY_ENTER)
	await _wait_until(_main.is_in_session, "que se abra la partida local")
	_expect_counts(
		"al elegir Jugar",
		{ SfxLibrary.UI_MOVE: 14, SfxLibrary.UI_ACCEPT: 2, SfxLibrary.UI_BACK: 1 },
	)


## Lobby: KB1 entra (Espacio), elige el nivel de prueba (W: arriba desde "Aleatorio"; lo que se mide en la
## ronda es de ese nivel, y elegir nivel no suena), cambia de color (D) y se marca listo (Espacio).
func _lobby() -> void:
	await _tap_key(KEY_SPACE)
	await _wait_until(_players_are.bind(1), "que entre KB1")
	await _wait(GAP_TICKS)
	await _tap_key(KEY_W)
	await _wait_until(_level_is_test, "que el lobby ensene el nivel de prueba")
	var color_before: int = PlayerRegistry.get_color_id(0)
	await _tap_key(KEY_D)
	await _wait(REACT_TICKS)
	_expect(PlayerRegistry.get_color_id(0) != color_before, "D no cambio el color")
	await _tap_key(KEY_SPACE)
	await _wait_until(PlayerRegistry.are_all_ready, "que KB1 este listo")
	_expect_counts(
		"en el lobby",
		{ SfxLibrary.UI_MOVE: 15, SfxLibrary.UI_ACCEPT: 4, SfxLibrary.UI_BACK: 1 },
	)


## Empieza la partida (F5 con 1 jugador) y mira cuando suenan los pitidos y el "ya".
func _countdown() -> void:
	_main.get_round_flow().min_players = 1
	await _tap_key(KEY_F5)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), "que empiece la ronda")
	var tick_clock: bool = CmdArgs.has_flag("tick-clock")
	var tolerance: int = TIMING_TOLERANCE_MS if tick_clock else TIMING_TOLERANCE_WINDOW_MS
	metrics["timing_tolerance_ms"] = tolerance
	var offsets: PackedInt32Array = _offsets_of(SfxLibrary.COUNTDOWN_BEEP)
	metrics["beep_offsets_ms"] = offsets
	metrics["go_offsets_ms"] = _offsets_of(SfxLibrary.GO)
	metrics["beep_ticks"] = _ticks_of(SfxLibrary.COUNTDOWN_BEEP)
	metrics["go_ticks"] = _ticks_of(SfxLibrary.GO)
	_expect(offsets.size() == COUNTDOWN_OFFSETS_MS.size(), "hubo %d pitidos" % offsets.size())
	for index: int in mini(offsets.size(), COUNTDOWN_OFFSETS_MS.size()):
		_expect(
			absi(offsets[index] - COUNTDOWN_OFFSETS_MS[index]) <= tolerance,
			"el pitido %d sono a %d ms del inicio (se esperaba %d)"
			% [index + 1, offsets[index], COUNTDOWN_OFFSETS_MS[index]],
		)
	var go: PackedInt32Array = _offsets_of(SfxLibrary.GO)
	_expect(go.size() == 1, "'ya' sono %d veces" % go.size())
	if go.size() == 1:
		_expect(absi(go[0]) <= tolerance, "'ya' sono a %d ms del inicio" % go[0])
	var beep_ticks: PackedInt32Array = _ticks_of(SfxLibrary.COUNTDOWN_BEEP)
	var go_ticks: PackedInt32Array = _ticks_of(SfxLibrary.GO)
	if tick_clock and beep_ticks.size() == 3 and go_ticks.size() == 1:
		# Con el reloj por ticks cada segundo son 120 ticks justos. ("Ya" sale apuntado un tick
		# antes de lo que es: MatchState cambia de fase antes de que el harness cuente el tick.)
		for index: int in 3:
			var expected_tick: int = go_ticks[0] - (3 - index) * Engine.physics_ticks_per_second
			_expect(
				absi(beep_ticks[index] - expected_tick) <= 2,
				"el pitido %d sono en el tick %d (se esperaba %d)"
				% [index + 1, beep_ticks[index], expected_tick],
			)
	_expect_counts(
		"tras la cuenta atras",
		{
			SfxLibrary.UI_MOVE: 15,
			SfxLibrary.UI_ACCEPT: 4,
			SfxLibrary.UI_BACK: 1,
			SfxLibrary.COUNTDOWN_BEEP: 3,
			SfxLibrary.GO: 1,
		},
	)


## La ronda: salto, salto aereo, aterrizaje, golpe de prueba, reaparecer y cerrar la ronda.
func _round() -> void:
	await _wait(SETTLE_TICKS)
	var player: Stickman = _main.get_player()
	if player == null:
		await _abort("no hay jugador en la ronda")
	_expect(player.is_grounded(), "el jugador no esta en el suelo antes de saltar")
	var base: Dictionary[StringName, int] = _counts()
	await _tap_key(KEY_W)
	_expect_delta("un salto", base, { SfxLibrary.JUMP: 1 })
	await _wait(AIR_JUMP_AFTER_TICKS)
	_expect(not player.is_grounded(), "el jugador ya esta en el suelo antes del salto aereo")
	await _tap_key(KEY_W)
	_expect_delta("un salto aereo", base, { SfxLibrary.JUMP: 1, SfxLibrary.AIR_JUMP: 1 })
	await _wait(LAND_WAIT_TICKS)
	_expect(player.is_grounded(), "el jugador no ha vuelto al suelo")
	_expect_delta(
		"al aterrizar",
		base,
		{ SfxLibrary.JUMP: 1, SfxLibrary.AIR_JUMP: 1, SfxLibrary.LAND: 1 },
	)
	metrics["land_ticks_after_jump"] = _ticks_of(SfxLibrary.LAND)
	# Golpe de prueba (K): lanza a 1030 px/s, pero no es un golpe de combate y no suena a golpe (el
	# apano de SfxPlayer lo apaga HitFeel, que es quien anuncia los golpes). Sus aterrizajes no se
	# cuentan (rodando por el suelo puede haber uno, varios o ninguno).
	base = _counts()
	_expect(not _sfx.knockback_sounds_enabled, "el apano de sonido de SfxPlayer sigue encendido")
	await _tap_key(KEY_K)
	_expect(player.is_stunned(), "K no lanzo al jugador")
	await _wait(LAND_WAIT_TICKS)
	metrics["lands_after_knockback"] = _delta(base, SfxLibrary.LAND)
	_expect(_delta(base, SfxLibrary.HIT_HEAVY) == 0, "el golpe de prueba sono a golpe fuerte")
	_expect(_delta(base, SfxLibrary.HIT_LIGHT) == 0, "el golpe de prueba sono a golpe flojo")
	# El golpe de prueba lo saca del nivel: pierde una vida y reaparece 1.5 s despues (4f). Se espera
	# a que vuelva a estar en juego y asentado antes de probar la tecla R.
	await _wait_until(_has_player, "que el jugador vuelva a estar en juego")
	await _wait(SETTLE_TICKS)
	player = _main.get_player()
	# Reaparecer (R): el jugador desaparece (KO) y aparece otro.
	base = _counts()
	await _tap_key(KEY_R)
	await _wait(REACT_TICKS)
	_expect(_main.get_player() != player, "R no creo un jugador nuevo")
	_expect(_delta(base, SfxLibrary.KO) == 1, "reaparecer no sono a KO una vez")
	_expect(_delta(base, SfxLibrary.RESPAWN) == 1, "reaparecer no sono una vez")
	await _wait(SETTLE_TICKS)
	metrics["lands_after_respawn"] = _delta(base, SfxLibrary.LAND)
	_expect(_delta(base, SfxLibrary.LAND) == 0, "aparecer sono a aterrizaje")
	# Cerrar la ronda (F6).
	base = _counts()
	await _tap_key(KEY_F6)
	await _wait_until(_is_phase.bind(MatchState.Phase.ROUND_END), "que se cierre la ronda")
	_expect_delta("al cerrar la ronda", base, { SfxLibrary.ROUND_END: 1 })
	metrics["requests_before_burst"] = _sfx.describe_requests()


## El ajuste de efectos manda sobre el bus SFX, y la posicion elige el bus de panorama.
func _check_volume_and_pan() -> void:
	var bus: int = AudioServer.get_bus_index(Settings.BUS_SFX)
	var db_at_100: float = AudioServer.get_bus_volume_db(bus)
	Settings.set_value(Settings.SFX_VOLUME, 50)
	var db_at_50: float = AudioServer.get_bus_volume_db(bus)
	Settings.set_value(Settings.SFX_VOLUME, 0)
	var muted_at_0: bool = AudioServer.is_bus_mute(bus)
	Settings.set_value(Settings.SFX_VOLUME, 100)
	metrics["sfx_db_at_100"] = snappedf(db_at_100, 0.001)
	metrics["sfx_db_at_50"] = snappedf(db_at_50, 0.001)
	metrics["sfx_muted_at_0"] = muted_at_0
	_expect(absf(db_at_100) < 0.01, "efectos a 100: %.2f dB" % db_at_100)
	_expect(absf(db_at_50 - HALF_DB) <= HALF_DB_TOLERANCE, "efectos a 50: %.2f dB" % db_at_50)
	_expect(muted_at_0, "efectos a 0: el bus no esta silenciado")
	_expect(not AudioServer.is_bus_mute(bus), "al volver a 100 el bus sigue silenciado")
	for bus_name: StringName in SfxPlayer.PAN_BUSES:
		if bus_name != Settings.BUS_SFX:
			var pan_bus: int = AudioServer.get_bus_index(bus_name)
			_expect(
				pan_bus >= 0 and AudioServer.get_bus_send(pan_bus) == Settings.BUS_SFX,
				"el bus %s no sale por SFX" % bus_name,
			)
	var view: Rect2 = get_viewport().get_visible_rect()
	var to_world: Transform2D = get_viewport().get_canvas_transform().affine_inverse()
	_sfx.play(SfxLibrary.LAND, (to_world * Vector2(view.size.x * 0.02, 0.0)).x)
	metrics["bus_far_left"] = _sfx.get_last_bus()
	_expect(_sfx.get_last_bus() == &"SFX_L2", "a la izquierda sale por %s" % _sfx.get_last_bus())
	_sfx.play(SfxLibrary.LAND, (to_world * Vector2(view.size.x * 0.98, 0.0)).x)
	metrics["bus_far_right"] = _sfx.get_last_bus()
	_expect(_sfx.get_last_bus() == &"SFX_R2", "a la derecha sale por %s" % _sfx.get_last_bus())
	_sfx.play(SfxLibrary.LAND)
	_expect(_sfx.get_last_bus() == Settings.BUS_SFX, "sin posicion no sale por el centro")


## 50 peticiones en el mismo tick.
func _burst() -> void:
	await _wait(GAP_TICKS)
	var total_before: int = _sfx.get_total_requests()
	var worst: int = 0
	for index: int in BURST:
		_sfx.play(SfxLibrary.NAMES[index % SfxLibrary.NAMES.size()], float(index) * 30.0 - 700.0)
		worst = maxi(worst, _sfx.get_playing_count())
	metrics["burst_requests"] = _sfx.get_total_requests() - total_before
	metrics["burst_max_playing"] = worst
	metrics["burst_playing_after"] = _sfx.get_playing_count()
	_expect(_sfx.get_total_requests() == total_before + BURST, "la rafaga no conto 50 peticiones")
	_expect(worst <= SfxPlayer.POOL_SIZE, "en la rafaga sonaron %d voces a la vez" % worst)
	_expect(worst == SfxPlayer.POOL_SIZE, "la rafaga no lleno las %d voces" % SfxPlayer.POOL_SIZE)
	await _wait(REACT_TICKS)
	_expect(
		_max_playing <= SfxPlayer.POOL_SIZE,
		"llegaron a sonar %d voces a la vez" % _max_playing,
	)

# --- Contadores ---


func _counts() -> Dictionary[StringName, int]:
	var counts: Dictionary[StringName, int] = { }
	for sound: StringName in SfxLibrary.NAMES:
		counts[sound] = _sfx.get_request_count(sound)
	return counts


func _delta(base: Dictionary[StringName, int], sound: StringName) -> int:
	return _sfx.get_request_count(sound) - base[sound]


## Los contadores son exactamente `expected`; lo que no aparece debe estar a 0.
func _expect_counts(moment: String, expected: Dictionary) -> void:
	for sound: StringName in SfxLibrary.NAMES:
		var wanted: int = expected.get(sound, 0)
		if _sfx.get_request_count(sound) != wanted:
			_problems.append(
				"%s: %s sono %d veces (se esperaba %d)"
				% [moment, sound, _sfx.get_request_count(sound), wanted],
			)


## Desde `base`, los contadores subieron exactamente lo que dice `expected` y nada mas.
func _expect_delta(moment: String, base: Dictionary[StringName, int], expected: Dictionary) -> void:
	for sound: StringName in SfxLibrary.NAMES:
		var wanted: int = expected.get(sound, 0)
		if _delta(base, sound) != wanted:
			_problems.append(
				"%s: %s sono %d veces mas (se esperaba %d)"
				% [moment, sound, _delta(base, sound), wanted],
			)


func _offsets_of(sound: StringName) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for index: int in _log_names.size():
		if _log_names[index] == String(sound):
			# La hora de inicio se conoce al entrar en la cuenta atras; los pitidos son posteriores.
			found.append(_log_offsets_ms[index])
	return found


func _ticks_of(sound: StringName) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for index: int in _log_names.size():
		if _log_names[index] == String(sound):
			found.append(_log_ticks[index])
	return found


func _on_requested(sound: StringName) -> void:
	_log_names.append(String(sound))
	_log_ticks.append(_tick)
	_log_offsets_ms.append(NetManager.now_ms() - MatchState.start_time_ms)

# --- Entrada, avance y cierre ---


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _has_player() -> bool:
	return _main.get_player() != null


func _level_is_test() -> bool:
	return _main.get_lobby_options().level_choice == LevelLoader.LEVEL_TEST


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= WAIT_TICKS:
			await _abort(
				"tiempo agotado esperando %s: fase %s, registro '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe()],
			)
		await stepped
		waited += 1


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	metrics["requests"] = _sfx.describe_requests()
	finish(false, "; ".join(_problems))
	await parked
