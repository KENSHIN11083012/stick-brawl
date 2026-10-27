extends Scenario
## Acabado visual (glow, fondos, particulas, cuenta atras) en una partida local de 4 jugadores, por
## el camino de verdad: registro, RoundFlow, LevelLoader y SpawnManager. Los jugadores los lleva un
## piloto simple (corre, gira, para y salta al azar con semilla). La semilla elige que se hace:
##   --seed=1       todo lo que se puede comprobar sin pantalla, en el nivel 1:
##                  - fondos: el mismo nivel da dos veces la misma huella y los 6 niveles, 6 distintas;
##                  - cuenta atras: "3", "2", "1" y el aviso de salida, cada uno a su hora; al cerrar
##                    la ronda, "FIN DE RONDA"; el texto no recibe raton ni foco ni pisa la ayuda;
##                  - un minuto de juego TAL CUAL (correr, girar, parar, saltar, atacar, reaparecer
##                    y dos golpes de prueba), sin pedir ninguna rafaga: solo sale una bocanada de
##                    polvo por cada salto desde el suelo y por cada aterrizaje, un anillo por cada
##                    reaparicion (tantos como los sonidos que SfxPlayer saca por lo mismo), una
##                    bocanada de humo blanco por cada ataque y, por cada golpe que los pilotos
##                    conecten, una rafaga de chispas y un sonido de contacto (HitFeel); correr,
##                    girar, frenar, el salto aereo y los golpes de prueba (que no son golpes de
##                    combate) no echan nada, y nunca hay mas de MAX_DEFAULT_LIVE particulas vivas;
##                  - despues, una PRUEBA DE CARGA que no es el juego (lo dice un cartel): rafagas
##                    pedidas cada 4 ticks y tres avalanchas que llenan el tope. Nunca hay mas
##                    particulas vivas que FxParticles.MAX_PARTICLES ni mas nodos bajo World/Fx que
##                    al empezar, y 5 s despues de parar no queda ninguna particula;
##                  - al volver al lobby no queda fondo ni particulas.
##   --seed=2       paseo corto para las capturas (con -Visual): cuenta atras, aviso de salida, 12 s
##                  de juego tal cual con una captura de accion (el polvo de un salto o de un
##                  aterrizaje) y otra del humo de un ataque, y "FIN DE RONDA". Sin prueba de carga.
##   --seed=20+N    el nivel N con los 4 jugadores de pie, para la captura. Con -Visual mide en la
##                  imagen el contraste entre el pecho de cada jugador y el fondo que tiene a los
##                  lados (luminancia, como WCAG): minimo BackdropDesign.MIN_CONTRAST.
##   --level=N      con --seed=20 (captura) o --seed=30 (rendimiento), el nivel N en lugar del de la
##                  semilla: sirve para los mapas de datos (ids 10+), como los del Bosque (sub-fase 10a).
##   --seed=30      rendimiento, solo con -Visual: el nivel mas grande, 4 jugadores moviendose y,
##                  como prueba de carga (con su cartel), rafagas pedidas cada pocos ticks durante
##                  PERF_TICKS; tiempo entre frames (sin vsync, que si no manda la pantalla) con
##                  p95 < 8.3 ms y ningun frame > 33 ms. Con -Extra 'no-glow' se mide sin glow.
## Las capturas propias van a .out/shots/fx/ (junto a la carpeta de --out).
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const SEED_TOUR: int = 2
const SEED_STILL_BASE: int = 20
const SEED_PERF: int = 30
const PLAYERS: int = 4
const FULL_LEVEL: int = LevelLoader.LEVEL_01
## El nivel mas ancho (el puente): el que mas pantalla y mas zoom pide.
const PERF_LEVEL: int = LevelLoader.LEVEL_04
const WAIT_TICKS: int = 1500
const SETTLE_TICKS: int = 150
const STILL_SETTLE_TICKS: int = 260
const MINUTE_TICKS: int = 7200
const TOUR_TICKS: int = 1440
const IDLE_TICKS: int = 600
## Juego tal cual: cuando reaparece alguien y cuando caen los dos golpes de prueba.
const RESPAWN_TICKS: Array[int] = [700, 3000, 4500]
const HEAVY_HIT_TICK: int = 2000
const LIGHT_HIT_TICK: int = 2400
const HEAVY_LAUNCH: Vector2 = Vector2(700.0, -400.0)
const LIGHT_LAUNCH: Vector2 = Vector2(260.0, -160.0)
## La captura de accion: pasado este tick, en cuanto haya una bocanada de polvo recien salida.
const ACTION_MIN_TICK: int = 300
const ACTION_DELAY_TICKS: int = 4
## Lo mas que puede haber a la vez jugando tal cual: los 4 jugadores con el polvo de un salto, el
## de un aterrizaje y el humo de un ataque aun en el aire (4 + 4 + 5 particulas cada uno) y un
## anillo (8), con algo de margen.
const MAX_DEFAULT_LIVE: int = 64
## Ataques que pueden quedarse sin humo: los que se cortan antes de golpear (un golpe, una caida).
const MAX_ATTACKS_WITHOUT_SMOKE: int = 4
## Prueba de carga: lo que dura, cada cuanto se pide una rafaga y cuando caen las avalanchas.
const STRESS_TICKS: int = 600
const STRESS_BURST_EVERY_TICKS: int = 4
const FLOOD_TICKS: Array[int] = [100, 300, 500]
const FLOOD_BURSTS: int = 40
const STRESS_TEXT: String = "PRUEBA DE CARGA: rafagas artificiales (asi no se ve el juego)"
const EDGE_MARGIN: float = 170.0
## Ticks en los que el texto de la cuenta atras puede ir un paso por detras (se pinta una vez por
## frame, despues del tick que lo cambia).
const MAX_COUNTDOWN_LAG_TICKS: int = 12
## Ticks desde que empieza la ronda hasta la captura del aviso de salida.
const GO_SHOT_TICKS: int = 24
const PERF_WARMUP_TICKS: int = 240
const PERF_TICKS: int = 2640
const PERF_BURST_EVERY_TICKS: int = 6
const PERF_MAX_P95_MS: float = 8.3
const PERF_MAX_FRAME_MS: float = 33.0
## Donde se mira el fondo alrededor del pecho, en pixeles de la captura.
const RING_X: Array[int] = [-36, -26, 26, 36]
const RING_Y: Array[int] = [-8, 8]
## El pixel del pecho debe parecerse al color del jugador (si no, no se esta mirando al jugador).
const MAX_CHEST_COLOR_ERROR: float = 0.2

var _main: Main = null
var _rig: FxRig = null
var _sfx: SfxPlayer = null
var _feel: HitFeel = null
var _combat: CombatAuthority = null
var _spawner: SpawnManager = null
var _particles: FxParticles = null
var _overlay: CountdownOverlay = null
var _fx_root: Node = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pilots: Array[Pilot] = []
var _directions: PackedInt32Array = [1, -1, 1, -1]
var _plan_ticks: PackedInt32Array = [0, 0, 0, 0]
var _jump_wait: PackedInt32Array = [40, 70, 100, 130]
var _jump_hold: PackedInt32Array = [0, 0, 0, 0]
var _attack_wait: PackedInt32Array = [160, 220, 280, 340]
var _attack_hold: PackedInt32Array = [0, 0, 0, 0]
## Ataques disparados, contados por el guion: ultimo numero de ataque visto de cada stickman.
var _attacks_seen: int = 0
var _smokes_seen: int = 0
var _attack_seqs: Dictionary[int, int] = { }
var _piloting: bool = false
var _bounds: Rect2 = Rect2()
var _tick: int = 0
var _problems: PackedStringArray = PackedStringArray()
## Rafagas pedidas por el guion, por tipo.
var _manual: Dictionary[StringName, int] = { }
# Vigilancia del tope y de los nodos, en cada tick de juego y de la prueba de carga.
var _watching: bool = false
var _action_shot_tick: int = -1
var _attack_shot_tick: int = -1
var _banner: CanvasLayer = null
var _fx_baseline: int = 0
var _max_live: int = 0
var _max_fx_children: int = 0
var _over_cap_ticks: int = 0
# Cuenta atras.
var _countdown_mismatch_ticks: int = 0
var _countdown_ticks: int = 0
var _overlay_overlap_ticks: int = 0
var _countdown_shot_taken: bool = false
# Rendimiento.
var _perf_recording: bool = false
var _last_frame_usec: int = 0
var _frames_usec: PackedInt32Array = PackedInt32Array()
var _render_cpu_ms: float = 0.0
var _render_gpu_ms: float = 0.0
var _process_ms: float = 0.0
var _physics_ms: float = 0.0
var _perf_live_sum: int = 0


## Entrada de un jugador que decide el guion en cada tick.
class Pilot:
	extends InputProvider

	var move: Vector2 = Vector2.ZERO
	var jump: bool = false
	var attack: bool = false


	func poll(into: PlayerInput, _poll_tick: int) -> void:
		into.move = move
		into.set_held(&"jump", jump)
		into.set_held(&"attack", attack)


func max_ticks() -> int:
	if _is_still_seed():
		return 1200
	if seed_value == SEED_PERF:
		return 4200
	if seed_value == SEED_TOUR:
		return 3600
	return 10800


func setup() -> void:
	_main = get_tree().current_scene as Main
	_rig = _main.get_node_or_null("FxRig") as FxRig
	_sfx = _main.get_node_or_null("SfxPlayer") as SfxPlayer
	_feel = _main.get_node_or_null("HitFeel") as HitFeel
	_combat = _main.get_node("CombatAuthority") as CombatAuthority
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_fx_root = get_world_slot("Fx")
	if _rig == null or _sfx == null or _feel == null:
		finish(false, "Main no tiene FxRig, SfxPlayer o HitFeel")
		return
	_particles = _rig.get_particles()
	_overlay = _rig.get_overlay()
	# Como en el juego: la camara sigue al grupo durante la partida (bajo --scenario no lo hace sola).
	(_main.get_node("CameraRig") as CameraRig).auto_group = true
	_rng.seed = seed_value
	_particles.set_seed(seed_value)
	for kind: StringName in FxParticles.KINDS:
		_manual[kind] = 0
	metrics["glow_enabled"] = _rig.is_glow_enabled()
	metrics["particle_cap"] = FxParticles.MAX_PARTICLES
	if _is_still_seed():
		_run_still(CmdArgs.get_int("level", seed_value - SEED_STILL_BASE))
	elif seed_value == SEED_PERF:
		_run_perf()
	elif seed_value == SEED_TOUR:
		_run_tour()
	else:
		_run_full()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	_count_attacks()
	if _piloting:
		_drive_pilots()
	if _watching:
		var live: int = _particles.get_live_count()
		_max_live = maxi(_max_live, live)
		_max_fx_children = maxi(_max_fx_children, _fx_root.get_child_count())
		if live > FxParticles.MAX_PARTICLES:
			_over_cap_ticks += 1
	if MatchState.phase == MatchState.Phase.COUNTDOWN:
		_watch_countdown()
	if _overlaps_help():
		_overlay_overlap_ticks += 1
	stepped.emit()


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	if _perf_recording:
		_frames_usec.append(now - _last_frame_usec)
		var viewport: RID = get_viewport().get_viewport_rid()
		_render_cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(viewport)
		_render_gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		_process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_physics_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		_perf_live_sum += _particles.get_live_count()
	_last_frame_usec = now

# --- Guiones ---


func _run_full() -> void:
	_check_backdrops()
	await _start_match(FULL_LEVEL)
	await _countdown()
	await _play(MINUTE_TICKS)
	_check_default_play()
	await _stress()
	await _idle()
	await _round_end()
	await _back_to_lobby()
	_close()


func _run_tour() -> void:
	await _start_match(FULL_LEVEL)
	await _countdown()
	await _play(TOUR_TICKS)
	_check_default_play()
	await _round_end()
	_close()


func _run_still(level_id: int) -> void:
	if not LevelLoader.has_level(level_id):
		await _abort("la semilla %d pide un nivel que no existe" % seed_value)
	await _start_match(level_id)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), "que empiece la ronda")
	# La captura es del arte: sin la ayuda de prueba encima.
	var help: CanvasItem = _main.get_node_or_null("UI/DebugOverlay") as CanvasItem
	if help != null:
		help.visible = false
	await _wait(STILL_SETTLE_TICKS)
	for player_id: int in PLAYERS:
		var stickman: Stickman = _spawner.get_stickman(player_id)
		_expect(
			stickman != null and stickman.is_grounded(),
			"el jugador %d no esta de pie" % player_id,
		)
	_expect(_overlay.get_shown_text().is_empty(), "queda texto de la cuenta atras en la captura")
	metrics["level_id"] = level_id
	metrics["level_name"] = LevelLoader.get_level_name(level_id)
	metrics["backdrop_checksum"] = _rig.get_backdrop().get_design().checksum()
	if _is_headless():
		metrics["contrast"] = "sin pantalla no se mide"
	else:
		var image: Image = await _grab()
		_measure_contrast(image)
		_save_image(image, "nivel_%d" % level_id)
	_close()


func _run_perf() -> void:
	if _is_headless():
		await _abort("el rendimiento solo se mide con -Visual (sin pantalla no se dibuja nada)")
	var level_id: int = CmdArgs.get_int("level", PERF_LEVEL)
	metrics["level_id"] = level_id
	await _start_match(level_id)
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), "que empiece la ronda")
	# Con vsync cada frame dura lo que diga la pantalla: se quita para medir lo que cuesta.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	_show_banner(STRESS_TEXT)
	_piloting = true
	for tick: int in PERF_WARMUP_TICKS:
		_perf_burst(tick)
		await stepped
	_perf_recording = true
	for tick: int in PERF_TICKS:
		_perf_burst(tick)
		await stepped
	_perf_recording = false
	_piloting = false
	_report_perf()
	_close()

# --- Partes del guion completo ---


## El mismo nivel da siempre el mismo fondo y cada nivel, uno distinto.
func _check_backdrops() -> void:
	var sums: PackedStringArray = PackedStringArray()
	var triangles: PackedInt32Array = PackedInt32Array()
	for level_id: int in LevelLoader.get_level_count():
		var first: BackdropDesign = BackdropDesign.build(level_id)
		var second: BackdropDesign = BackdropDesign.build(level_id)
		_expect(
			first.checksum() == second.checksum(),
			"el fondo del nivel %d no sale igual dos veces" % level_id,
		)
		_expect(
			not sums.has(first.checksum()),
			"el fondo del nivel %d repite el de otro" % level_id,
		)
		sums.append(first.checksum())
		triangles.append(first.get_triangle_count())
		for color: Color in first.get_backdrop_colors():
			for player_color: Color in PlayerRegistry.COLORS:
				var contrast: float = BackdropDesign.contrast_ratio(player_color, color)
				if contrast < BackdropDesign.MIN_CONTRAST:
					_problems.append(
						"nivel %d: contraste %.2f entre %s y %s"
						% [level_id, contrast, player_color.to_html(false), color.to_html(false)]
					)
	metrics["backdrop_checksums"] = " ".join(sums)
	metrics["backdrop_triangles"] = triangles
	_expect(sums.size() == BackdropDesign.DESIGN_COUNT, "hay %d fondos" % sums.size())


## Sesion local con 4 jugadores (cada uno con su piloto), todos listos, y a jugar en `level_id`.
func _start_match(level_id: int) -> void:
	_main.start_local_game()
	var router: InputRouter = _main.get_router()
	for local_index: int in PLAYERS:
		var pilot: Pilot = Pilot.new()
		_pilots.append(pilot)
		if not router.bind_script(local_index, pilot):
			await _abort("no se pudo enlazar el piloto %d" % local_index)
		PlayerRegistry.request_add_player(local_index)
	await _wait_until(_players_are.bind(PLAYERS), "que entren los 4 jugadores")
	for player_id: int in PLAYERS:
		PlayerRegistry.request_set_ready(player_id, true)
	await _wait_until(PlayerRegistry.are_all_ready, "que esten todos listos")
	_fx_baseline = _fx_root.get_child_count()
	metrics["fx_children_baseline"] = _fx_baseline
	_expect(_particles.get_parent() == _fx_root, "las particulas no cuelgan de World/Fx")
	_expect(not _rig.get_backdrop().visible, "hay fondo en el lobby")
	if not _main.get_round_flow().host_start_match(level_id):
		await _abort("no se pudo empezar la partida")
	await _wait_until(_is_phase.bind(MatchState.Phase.COUNTDOWN), "la cuenta atras")
	var level: Level = _main.get_level()
	var design: BackdropDesign = _rig.get_backdrop().get_design()
	_bounds = level.get_bounds()
	_expect(_rig.get_backdrop().visible, "con el nivel cargado no se ve el fondo")
	_expect(
		design != null and design.level_id == level_id,
		"el fondo no es el del nivel %d" % level_id,
	)
	var colors: PackedStringArray = PackedStringArray()
	for player_id: int in PLAYERS:
		colors.append(str(PlayerRegistry.get_color_id(player_id)))
	metrics["player_colors"] = " ".join(colors)
	_expect(" ".join(colors) == "0 1 2 3", "los jugadores no tienen los 4 colores por orden")


## La cuenta atras se vigila tick a tick en step(); aqui, lo que se vio al acabar.
func _countdown() -> void:
	_expect(_overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "la cuenta atras recibe el raton")
	_expect(_overlay.focus_mode == Control.FOCUS_NONE, "la cuenta atras puede tener el foco")
	await _wait_until(_is_phase.bind(MatchState.Phase.PLAYING), "que empiece la ronda")
	await _wait(6)
	var history: String = " ".join(_overlay.get_history())
	metrics["countdown_history"] = history
	metrics["countdown_ticks"] = _countdown_ticks
	metrics["countdown_mismatch_ticks"] = _countdown_mismatch_ticks
	_expect(
		history == "3 2 1 %s" % CountdownOverlay.TEXT_GO,
		"la cuenta atras mostro '%s'" % history,
	)
	_expect(
		_overlay.get_shown_text() == CountdownOverlay.TEXT_GO,
		"al empezar se ve '%s'" % _overlay.get_shown_text(),
	)
	_expect(
		_countdown_mismatch_ticks <= MAX_COUNTDOWN_LAG_TICKS,
		"el numero no era el de la hora en %d ticks" % _countdown_mismatch_ticks,
	)
	var go_ticks: int = roundi(CountdownOverlay.GO_SECONDS * Engine.physics_ticks_per_second)
	await _wait(GO_SHOT_TICKS)
	if not _is_headless():
		_save_image(await _grab(), "ya")
	await _wait(go_ticks - GO_SHOT_TICKS + 12)
	_expect(_overlay.get_shown_text().is_empty(), "el aviso de salida no se quita")
	await _wait(SETTLE_TICKS)


## Juego tal cual durante `ticks`: los pilotos se mueven, alguien reaparece de vez en cuando y caen
## dos golpes de prueba. El guion no pide ninguna rafaga: todo lo que salga, sale solo.
func _play(ticks: int) -> void:
	metrics["nodes_before_play"] = _count_nodes(_main)
	_piloting = true
	_watching = true
	for tick: int in ticks:
		if RESPAWN_TICKS.has(tick):
			_spawner.request_respawn(1 + RESPAWN_TICKS.find(tick))
		if tick == HEAVY_HIT_TICK:
			_test_hit(0, HEAVY_LAUNCH)
		if tick == LIGHT_HIT_TICK:
			_test_hit(0, LIGHT_LAUNCH)
		var wanted: bool = tick >= ACTION_MIN_TICK and _action_shot_tick < 0 and not _is_headless()
		if wanted and _particles.get_live_count() >= FxParticles.DUST_COUNT:
			_action_shot_tick = tick + ACTION_DELAY_TICKS
		if tick == _action_shot_tick:
			metrics["action_shot_live_particles"] = _particles.get_live_count()
			_save_image(await _grab(), "accion")
		# Y otra del humo de un ataque, recien salido.
		var smokes: int = _particles.get_burst_count(FxParticles.KIND_SMOKE)
		var pending: bool = _attack_shot_tick < 0 and _action_shot_tick >= 0 and not _is_headless()
		if pending and tick > _action_shot_tick and smokes > _smokes_seen:
			_attack_shot_tick = tick + ACTION_DELAY_TICKS
		_smokes_seen = smokes
		if tick == _attack_shot_tick:
			_save_image(await _grab(), "ataque")
		await stepped
	_piloting = false
	_watching = false
	for pilot: Pilot in _pilots:
		pilot.move = Vector2.ZERO
		pilot.jump = false
		pilot.attack = false
	# El humo del ultimo ataque sale al golpear, unos ticks despues de dispararse.
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	await _wait(jab.startup_ticks + jab.active_ticks + 2)


## Lo que salio solo jugando tal cual: una bocanada por salto desde el suelo y por aterrizaje y un
## anillo por reaparicion, contados contra los sonidos que SfxPlayer saca por lo mismo; una bocanada
## de humo por ataque; y una rafaga de chispas y un sonido por cada golpe que acepto el host. Nada mas.
func _check_default_play() -> void:
	metrics["auto_bursts"] = _rig.describe_auto()
	metrics["default_bursts"] = _particles.describe_bursts()
	metrics["default_emitted_particles"] = _particles.get_emitted_count()
	metrics["default_peak_live"] = _max_live
	metrics["sfx_requests"] = _sfx.describe_requests()
	var jumps: int = _sfx.get_request_count(SfxLibrary.JUMP)
	var air_jumps: int = _sfx.get_request_count(SfxLibrary.AIR_JUMP)
	var lands: int = _sfx.get_request_count(SfxLibrary.LAND)
	var respawns: int = _sfx.get_request_count(SfxLibrary.RESPAWN)
	var light_hits: int = _feel.sparks_light
	var heavy_hits: int = _feel.sparks_heavy
	metrics["hit_feel"] = _feel.describe()
	metrics["hits_accepted"] = _combat.hits_accepted
	metrics["whooshes"] = _feel.whooshes
	_expect_auto(FxRig.AUTO_JUMP, jumps, "saltos desde el suelo")
	_expect_auto(FxRig.AUTO_LAND, lands, "aterrizajes")
	_expect_auto(FxRig.AUTO_SPAWN, respawns, "reapariciones")
	var smokes: int = _rig.get_auto_count(FxRig.AUTO_ATTACK)
	# Polvo al correr (P6d): sale solo, a pasos; se cuenta aparte y entra en el polvo.
	var runs: int = _rig.get_auto_count(FxRig.AUTO_RUN)
	metrics["run_dust"] = runs
	_expect(runs >= 1, "corriendo no salio nada de polvo")
	metrics["attacks_seen"] = _attacks_seen
	_expect(_attacks_seen >= 3, "solo hubo %d ataques" % _attacks_seen)
	_expect(
		smokes <= _attacks_seen and _attacks_seen - smokes <= MAX_ATTACKS_WITHOUT_SMOKE,
		"humo: %d bocanadas para %d ataques" % [smokes, _attacks_seen],
	)
	_expect_auto(FxRig.AUTO_HIT, 0, "golpes (apano apagado)")
	_expect_auto(FxRig.AUTO_KO, 0, "desapariciones (apano apagado)")
	_expect(
		jumps >= 3 and lands >= 3,
		"casi no hubo saltos (%d) ni aterrizajes (%d)" % [jumps, lands],
	)
	_expect(air_jumps >= 1, "no hubo ningun salto aereo con el que comprobar que no echa polvo")
	_expect(respawns >= 1, "no reaparecio nadie")
	# Golpes: lo que pidio HitFeel es un contacto por golpe aceptado, y es lo unico que suena o echa
	# chispas de golpe (los dos golpes de prueba no pasan por el combate: nada).
	_expect(
		light_hits + heavy_hits == _combat.hits_accepted - _feel.stale_hits,
		"golpes: %d rafagas de chispas para %d golpes aceptados"
		% [light_hits + heavy_hits, _combat.hits_accepted],
	)
	_expect(
		_sfx.get_request_count(SfxLibrary.HIT_LIGHT) == light_hits
		and _sfx.get_request_count(SfxLibrary.HIT_HEAVY) == heavy_hits,
		"golpes: sonidos %s para %d flojos y %d fuertes"
		% [_sfx.describe_requests(), light_hits, heavy_hits],
	)
	_expect(
		_particles.get_burst_count(FxParticles.KIND_HIT_LIGHT) == light_hits
		and _particles.get_burst_count(FxParticles.KIND_HIT_HEAVY) == heavy_hits,
		"golpes: rafagas %s para %d flojos y %d fuertes"
		% [_particles.describe_bursts(), light_hits, heavy_hits],
	)
	_expect(
		_feel.victim_holds.size() == heavy_hits and _feel.trauma_adds.size() == heavy_hits,
		"golpes fuertes: %d, con %d pausas de victima y %d sacudidas"
		% [heavy_hits, _feel.victim_holds.size(), _feel.trauma_adds.size()],
	)
	_expect(
		_feel.whooshes == _attacks_seen
		and _sfx.get_request_count(SfxLibrary.PUNCH_WHOOSH) == _attacks_seen,
		"silbidos: %d para %d ataques" % [_feel.whooshes, _attacks_seen],
	)
	_expect(
		_particles.get_burst_count(FxParticles.KIND_DUST) == jumps + lands + runs,
		"polvo: %d rafagas para %d saltos, %d aterrizajes y %d pasos corriendo"
		% [_particles.get_burst_count(FxParticles.KIND_DUST), jumps, lands, runs],
	)
	_expect(
		_particles.get_burst_count(FxParticles.KIND_SPAWN) == respawns,
		"anillos: %d para %d reapariciones"
		% [_particles.get_burst_count(FxParticles.KIND_SPAWN), respawns],
	)
	_expect(
		_particles.get_burst_count(FxParticles.KIND_SMOKE) == smokes,
		"humo: %d rafagas para %d ataques con humo"
		% [_particles.get_burst_count(FxParticles.KIND_SMOKE), smokes],
	)
	# Manchas del color de la victima (P6b): una rafaga por golpe flojo y dos por golpe fuerte.
	var splats: int = light_hits + 2 * heavy_hits
	_expect(
		_particles.get_burst_count(FxParticles.KIND_SPLAT) == splats,
		"manchas: %d rafagas para %d golpes flojos y %d fuertes"
		% [_particles.get_burst_count(FxParticles.KIND_SPLAT), light_hits, heavy_hits],
	)
	_expect(
		_particles.get_total_bursts()
		== (jumps + lands + runs + respawns + smokes + light_hits + heavy_hits + splats),
		"jugando tal cual salieron %d rafagas (%s)"
		% [_particles.get_total_bursts(), _particles.describe_bursts()],
	)
	var expected: int = (
		(jumps + lands + runs) * FxParticles.DUST_COUNT + respawns * FxParticles.SPAWN_COUNT
		+ smokes * FxParticles.SMOKE_COUNT + light_hits * FxParticles.HIT_LIGHT_SPARKS
		+ heavy_hits * (FxParticles.HIT_HEAVY_SPARKS + FxParticles.HIT_HEAVY_FLASHES)
		+ splats * FxParticles.SPLAT_COUNT
	)
	_expect(
		_particles.get_emitted_count() == expected and _particles.get_dropped_count() == 0,
		"salieron %d particulas (se esperaban %d) y se descartaron %d"
		% [_particles.get_emitted_count(), expected, _particles.get_dropped_count()],
	)
	_expect(
		_max_live <= MAX_DEFAULT_LIVE,
		"jugando tal cual llego a haber %d particulas a la vez (maximo %d)"
		% [_max_live, MAX_DEFAULT_LIVE],
	)
	_expect(_max_fx_children == _fx_baseline, "bajo World/Fx hubo %d nodos" % _max_fx_children)


## Prueba de carga (no es el juego, y lo dice en pantalla): rafagas de todos los tipos cada pocos
## ticks y tres avalanchas. El tope se llena y nunca se pasa.
func _stress() -> void:
	_show_banner(STRESS_TEXT)
	var emitted_before: int = _particles.get_emitted_count()
	_max_live = 0
	_watching = true
	for tick: int in STRESS_TICKS:
		if tick % STRESS_BURST_EVERY_TICKS == 0:
			@warning_ignore("integer_division")
			_manual_burst(tick / STRESS_BURST_EVERY_TICKS)
		if FLOOD_TICKS.has(tick):
			for index: int in FLOOD_BURSTS:
				_manual_burst(index)
		await stepped
	_hide_banner()
	metrics["stress_max_live"] = _max_live
	metrics["stress_peak_live"] = _particles.get_peak_live()
	metrics["stress_dropped_particles"] = _particles.get_dropped_count()
	metrics["stress_emitted_particles"] = _particles.get_emitted_count() - emitted_before
	metrics["stress_bursts"] = _particles.describe_bursts()
	metrics["over_cap_ticks"] = _over_cap_ticks
	_expect(_over_cap_ticks == 0, "%d ticks con mas particulas que el tope" % _over_cap_ticks)
	_expect(
		_particles.get_peak_live() == FxParticles.MAX_PARTICLES,
		"las avalanchas no llenaron el tope justo (maximo %d)" % _particles.get_peak_live(),
	)
	_expect(_particles.get_dropped_count() > 0, "ninguna particula se descarto al llenar el tope")
	_expect(_particles.get_unknown_burst_count() == 0, "se pidio un tipo de rafaga que no existe")
	var manual: int = 0
	for kind: StringName in _manual:
		manual += _manual[kind]
	metrics["stress_requested_bursts"] = manual


## 5 s sin pedir nada: no queda ninguna particula ni ningun nodo de mas.
func _idle() -> void:
	await _wait(IDLE_TICKS)
	_watching = false
	metrics["live_after_idle"] = _particles.get_live_count()
	metrics["fx_children_after_idle"] = _fx_root.get_child_count()
	metrics["max_fx_children"] = _max_fx_children
	metrics["nodes_after_idle"] = _count_nodes(_main)
	_expect(_particles.get_live_count() == 0, "quedan %d particulas" % _particles.get_live_count())
	_expect(
		_fx_root.get_child_count() == _fx_baseline and _max_fx_children == _fx_baseline,
		"bajo World/Fx hubo hasta %d nodos y quedan %d (al empezar, %d)"
		% [_max_fx_children, _fx_root.get_child_count(), _fx_baseline],
	)
	# Un tipo desconocido no emite y no rompe nada.
	var emitted: int = _rig.burst(&"no_existe", Vector2.ZERO, Color.WHITE)
	_expect(emitted == 0 and _particles.get_live_count() == 0, "un tipo desconocido emitio algo")
	_expect(_particles.get_unknown_burst_count() == 1, "el tipo desconocido no se conto aparte")


## Cierra la ronda: "FIN DE RONDA", sin pisar la ayuda en ningun momento.
func _round_end() -> void:
	if not _main.get_round_flow().host_end_round(0):
		await _abort("no se pudo cerrar la ronda")
	await _wait(30)
	metrics["round_end_text"] = _overlay.get_shown_text()
	_expect(
		_overlay.get_shown_text() == CountdownOverlay.TEXT_ROUND_END,
		"al cerrar la ronda se ve '%s'" % _overlay.get_shown_text(),
	)
	if not _is_headless():
		_save_image(await _grab(), "fin_de_ronda")
	metrics["overlay_overlap_ticks"] = _overlay_overlap_ticks
	_expect(
		_overlay_overlap_ticks == 0,
		"el texto piso la ayuda en %d ticks" % _overlay_overlap_ticks,
	)


## De vuelta al lobby no queda nada: ni texto, ni fondo, ni particulas.
func _back_to_lobby() -> void:
	_rig.burst(FxParticles.KIND_KO, _bounds.get_center(), Color.WHITE)
	await _wait_until(_is_phase.bind(MatchState.Phase.LOBBY), "la vuelta al lobby")
	await _wait(6)
	metrics["live_in_lobby"] = _particles.get_live_count()
	_expect(_overlay.get_shown_text().is_empty(), "en el lobby queda texto en pantalla")
	_expect(not _rig.get_backdrop().visible, "en el lobby queda el fondo")
	_expect(_particles.get_live_count() == 0, "en el lobby quedan particulas")
	_expect(
		_fx_root.get_child_count() == _fx_baseline,
		"en el lobby hay nodos de mas bajo World/Fx",
	)

# --- Piloto y rafagas ---


## Un tick de los 4 pilotos: cada poco cambian de plan (girar, parar o seguir) y saltan; cerca del
## borde del nivel se dan la vuelta.
func _drive_pilots() -> void:
	for index: int in PLAYERS:
		var pilot: Pilot = _pilots[index]
		var stickman: Stickman = _spawner.get_stickman(index)
		pilot.jump = false
		if stickman == null:
			pilot.move = Vector2.ZERO
			pilot.attack = false
			continue
		_plan_ticks[index] -= 1
		if _plan_ticks[index] <= 0:
			_plan_ticks[index] = _rng.randi_range(40, 150)
			var roll: float = _rng.randf()
			if _directions[index] == 0:
				_directions[index] = 1 if _rng.randf() < 0.5 else -1
			elif roll < 0.6:
				_directions[index] = -_directions[index]
			elif roll < 0.8:
				_directions[index] = 0
		var x: float = stickman.get_center().x
		if x > _bounds.end.x - EDGE_MARGIN:
			_directions[index] = -1
		elif x < _bounds.position.x + EDGE_MARGIN:
			_directions[index] = 1
		pilot.move = Vector2(float(_directions[index]), 0.0)
		_jump_wait[index] -= 1
		if _jump_wait[index] <= 0:
			_jump_wait[index] = _rng.randi_range(45, 170)
			_jump_hold[index] = 2
		if _jump_hold[index] > 0:
			_jump_hold[index] -= 1
			pilot.jump = true
		# Un toque de atacar de vez en cuando (el jab sale al soltar).
		pilot.attack = false
		_attack_wait[index] -= 1
		if _attack_wait[index] <= 0:
			_attack_wait[index] = _rng.randi_range(150, 420)
			_attack_hold[index] = 3
		if _attack_hold[index] > 0:
			_attack_hold[index] -= 1
			pilot.attack = true


## Cuenta los ataques que dispara cada stickman (cada vez que sube su numero de ataque).
func _count_attacks() -> void:
	for player_id: int in PLAYERS:
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var key: int = stickman.get_instance_id()
		var seq: int = stickman.get_attack_seq()
		if seq != _attack_seqs.get(key, 0):
			_attacks_seen += 1
			_attack_seqs[key] = seq


## Rafaga pedida por el guion: los tipos por turno, cerca de un jugador.
func _manual_burst(turn: int) -> void:
	var kind: StringName = FxParticles.KINDS[turn % FxParticles.KINDS.size()]
	var player_id: int = turn % PLAYERS
	var at: Vector2 = _spawner.get_player_center(player_id)
	if at == Vector2.ZERO:
		at = _bounds.get_center() + Vector2(0.0, -100.0)
	var direction: Vector2 = Vector2.from_angle(_rng.randf() * TAU) if turn % 2 == 0 else Vector2.ZERO
	_manual[kind] += 1
	_rig.burst(kind, at + Vector2(0.0, -20.0), PlayerRegistry.get_color(player_id), direction)


func _perf_burst(tick: int) -> void:
	if tick % PERF_BURST_EVERY_TICKS == 0:
		@warning_ignore("integer_division")
		_manual_burst(tick / PERF_BURST_EVERY_TICKS)


## Golpe de prueba a un jugador (como la tecla K): las chispas salen solas.
func _test_hit(player_id: int, launch: Vector2) -> void:
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman == null:
		_problems.append("el jugador %d no esta para el golpe de prueba" % player_id)
		return
	stickman.apply_knockback(launch, 0.4, stickman.get_center())


## Cartel de "esto es una prueba": lo que se ve mientras esta puesto no es el juego.
func _show_banner(text: String) -> void:
	_hide_banner()
	_banner = CanvasLayer.new()
	_banner.name = "TestBanner"
	_banner.layer = 50
	var label: Label = Label.new()
	label.text = text
	label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	label.offset_bottom = -40.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 34)
	label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 10)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.add_child(label)
	add_child(_banner)


func _hide_banner() -> void:
	if _banner != null:
		_banner.queue_free()
		_banner = null

# --- Cuenta atras ---


## Un tick de cuenta atras: el numero en pantalla es el de la hora, y (con ventana) la captura.
func _watch_countdown() -> void:
	_countdown_ticks += 1
	var left_ms: int = MatchState.get_countdown_left_ms()
	if _overlay.get_shown_text() != CountdownOverlay.countdown_text(left_ms):
		_countdown_mismatch_ticks += 1
	var wanted: bool = left_ms <= 1750 and left_ms > 1100 and _overlay.get_shown_text() == "2"
	if wanted and not _countdown_shot_taken and not _is_headless() and seed_value < SEED_STILL_BASE:
		_countdown_shot_taken = true
		_shoot("cuenta_atras")


## El texto grande pisa ahora mismo la ayuda de prueba.
func _overlaps_help() -> bool:
	var rect: Rect2 = _overlay.get_text_rect()
	if not rect.has_area():
		return false
	var help: Control = _main.get_node_or_null("UI/DebugOverlay") as Control
	if help == null or not help.is_visible_in_tree():
		return false
	return rect.intersects(help.get_global_rect())

# --- Capturas y contraste ---


func _shoot(shot_name: String) -> void:
	_save_image(await _grab(), shot_name)


## La imagen del frame que se esta dibujando, ya en sRGB. Con HDR 2D el viewport guarda color
## lineal; se convierte con ShotImage, que no deja los tonos oscuros a franjas (la captura del
## harness, que pasa antes por 8 bits, si).
func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if get_viewport().use_hdr_2d:
		return ShotImage.to_srgb8(image)
	image.convert(Image.FORMAT_RGB8)
	return image


func _save_image(image: Image, shot_name: String) -> void:
	var folder: String = CmdArgs.get_string("out").get_base_dir().get_base_dir().path_join(
		"shots/fx"
	)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("%s.png" % shot_name)
	var error: Error = image.save_png(path)
	if error != OK:
		_problems.append("no se pudo guardar %s (error %d)" % [path, error])
	metrics["shot_%s" % shot_name] = path


## Contraste de cada jugador con el fondo que tiene a los lados del pecho, medido en la captura.
func _measure_contrast(image: Image) -> void:
	var to_pixels: Transform2D = get_viewport().get_final_transform() * get_viewport().get_canvas_transform()
	var table: PackedStringArray = PackedStringArray()
	var lowest: float = INF
	for player_id: int in PLAYERS:
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var chest: Vector2 = to_pixels * stickman.segments[Segment.Id.CHEST].global_position
		var at: Vector2i = Vector2i(roundi(chest.x), roundi(chest.y))
		var bounds: Rect2i = Rect2i(40, 12, image.get_width() - 80, image.get_height() - 24)
		if not bounds.has_point(at):
			_problems.append(
				"el pecho del jugador %d cae fuera de la captura: %s" % [player_id, at]
			)
			continue
		var body: Color = image.get_pixelv(at)
		var expected: Color = StickmanView.boost(PlayerRegistry.get_color(player_id))
		var error: float = maxf(
			maxf(absf(body.r - minf(expected.r, 1.0)), absf(body.g - minf(expected.g, 1.0))),
			absf(body.b - minf(expected.b, 1.0)),
		)
		if error > MAX_CHEST_COLOR_ERROR:
			_problems.append(
				"jugador %d: en su pecho hay %s y se esperaba %s"
				% [player_id, body.to_html(false), expected.to_html(false)]
			)
		var ratios: PackedFloat32Array = PackedFloat32Array()
		var around: Array[Color] = []
		for dx: int in RING_X:
			for dy: int in RING_Y:
				var sample: Color = image.get_pixel(at.x + dx, at.y + dy)
				around.append(sample)
				ratios.append(BackdropDesign.contrast_ratio(body, sample))
		ratios.sort()
		# Mediana: un detalle de pocos pixeles (una estrella, una ventana) no decide.
		var median: float = (ratios[ratios.size() / 2 - 1] + ratios[ratios.size() / 2]) * 0.5
		lowest = minf(lowest, median)
		around.sort_custom(
			func(a: Color, b: Color) -> bool:
				return BackdropDesign.luminance(a) < BackdropDesign.luminance(b),
		)
		table.append(
			"P%d %s sobre %s: mediana %.2f, minimo %.2f"
			% [
				player_id,
				body.to_html(false),
				around[around.size() / 2].to_html(false),
				median,
				ratios[0],
			]
		)
		if median < BackdropDesign.MIN_CONTRAST:
			_problems.append(
				"jugador %d: contraste %.2f con el fondo (minimo %.1f)"
				% [player_id, median, BackdropDesign.MIN_CONTRAST]
			)
	metrics["contrast"] = " | ".join(table)
	metrics["contrast_lowest_median"] = snappedf(lowest, 0.01)
	_expect(table.size() == PLAYERS, "solo se midieron %d jugadores" % table.size())

# --- Rendimiento ---


func _report_perf() -> void:
	var count: int = _frames_usec.size()
	if count < 100:
		_problems.append("solo se midieron %d frames" % count)
		return
	var sorted: PackedInt32Array = _frames_usec.duplicate()
	sorted.sort()
	var total: float = 0.0
	var slow: int = 0
	for sample: int in _frames_usec:
		total += sample
		if sample > PERF_MAX_FRAME_MS * 1000.0:
			slow += 1
	var mean_ms: float = total / count / 1000.0
	var p50_ms: float = sorted[int(count * 0.5)] / 1000.0
	var p95_ms: float = sorted[int(count * 0.95)] / 1000.0
	var p99_ms: float = sorted[int(count * 0.99)] / 1000.0
	var max_ms: float = sorted[count - 1] / 1000.0
	metrics["frames"] = count
	metrics["seconds"] = snappedf(total / 1000000.0, 0.01)
	metrics["frame_mean_ms"] = snappedf(mean_ms, 0.001)
	metrics["frame_p50_ms"] = snappedf(p50_ms, 0.001)
	metrics["frame_p95_ms"] = snappedf(p95_ms, 0.001)
	metrics["frame_p99_ms"] = snappedf(p99_ms, 0.001)
	metrics["frame_max_ms"] = snappedf(max_ms, 0.001)
	metrics["frames_over_33ms"] = slow
	metrics["render_cpu_mean_ms"] = snappedf(_render_cpu_ms / count, 0.001)
	metrics["render_gpu_mean_ms"] = snappedf(_render_gpu_ms / count, 0.001)
	metrics["process_mean_ms"] = snappedf(_process_ms / count, 0.001)
	metrics["physics_tick_mean_ms"] = snappedf(_physics_ms / count, 0.001)
	metrics["live_particles_mean"] = snappedf(float(_perf_live_sum) / count, 0.1)
	metrics["peak_live_particles"] = _particles.get_peak_live()
	metrics["window"] = str(DisplayServer.window_get_size())
	metrics["adapter"] = RenderingServer.get_video_adapter_name()
	metrics["bursts"] = _particles.describe_bursts()
	metrics["auto_bursts"] = _rig.describe_auto()
	if p95_ms >= PERF_MAX_P95_MS:
		_problems.append("p95 de %.2f ms por frame (maximo %.1f)" % [p95_ms, PERF_MAX_P95_MS])
	if slow > 0:
		_problems.append(
			"%d frames de mas de %.0f ms (el peor, %.1f ms)" % [slow, PERF_MAX_FRAME_MS, max_ms]
		)

# --- Ayudas ---


func _is_still_seed() -> bool:
	return seed_value >= SEED_STILL_BASE and seed_value < SEED_PERF


func _is_headless() -> bool:
	return DisplayServer.get_name() == "headless"


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _expect_auto(reason: StringName, expected: int, what: String) -> void:
	if _rig.get_auto_count(reason) != expected:
		_problems.append(
			"%s: %d rafagas y %d sonidos" % [what, _rig.get_auto_count(reason), expected]
		)


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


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


func _close() -> void:
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked
