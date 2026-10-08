class_name FxRig
extends Node
## Todo lo que es solo adorno visual, en un nodo (`Main/FxRig`) que Main crea al arrancar:
##   Glow              WorldEnvironment con fondo "canvas": lo claro (jugadores, textos blancos)
##                     tiene un resplandor suave. Entran el fondo, el mundo y la interfaz (capas de
##                     canvas hasta GLOW_MAX_LAYER); lo oscuro y lo medio no cambian.
##   Backdrop          el fondo del nivel (una vineta plana y oscura), por detras del mundo.
##   World/Fx/Particles   las particulas (FxParticles), el unico nodo que este cuelga bajo World.
##   Overlay           capa propia con la cuenta atras (CountdownOverlay).
## Nada de esto viaja por la red ni toca la fisica: solo lee.
##
## API para el resto del juego (ver FxParticles.KINDS):
##   FxRig.spawn_burst(tipo, posicion, color, direccion)   desde cualquier sitio, sin buscar el
##                                                         nodo; si no hay FxRig no hace nada
##   burst(tipo, posicion, color, direccion)               lo mismo, con el nodo en la mano
##
## Lo que sale solo, sin que nadie llame a burst (como SfxPlayer con los sonidos), y es poco a
## proposito:
##   - una bocanada pequena de polvo al saltar desde el suelo (senal `jumped` de cada stickman
##     simulado aqui) y al aterrizar (mirando su suelo en cada tick). Correr, girar, frenar y el
##     salto aereo no echan nada, y no hay ninguna emision continua;
##   - una bocanada pequena de humo blanco en el puno cuando un stickman simulado aqui ataca
##     (mirando en cada tick si cambia su `get_attack_seq()`; sale SMOKE_DELAY_TICKS despues, con
##     el brazo ya estirado);
##   - un anillo pequeno cuando un jugador (simulado o titere) reaparece en plena ronda.
## Golpes y KO los pide quien lleve el combate, con burst (hit_light, hit_heavy, ko). Mientras eso
## no exista se pueden encender dos apanos, apagados por defecto: `knockback_bursts_enabled`
## (chispas en cada `knocked_back`) y `ko_bursts_enabled` (estallido cuando un jugador desaparece
## en plena ronda).
##
## El glow sigue al ajuste Settings.GLOW; --no-glow lo apaga al arrancar (para medir lo que cuesta).

const ARG_NO_GLOW: String = "no-glow"
const OVERLAY_LAYER: int = 2
## Ultima capa de canvas que entra en el glow: el fondo (-10), el mundo (0), la interfaz (1) y la
## cuenta atras (2). Lo que vaya por encima se dibuja despues, sin glow.
const GLOW_MAX_LAYER: int = OVERLAY_LAYER
## A partir de que valor (lineal) de su canal mas fuerte empieza a resplandecer algo, y cuanto.
const GLOW_THRESHOLD: float = 0.5
const GLOW_INTENSITY: float = 0.7
## Ticks entre que se dispara un ataque y sale el humo: lo que tarda el brazo en estirarse.
const SMOKE_DELAY_TICKS: int = 6
## Un lanzamiento a esta velocidad (px/s) o mas echa chispas de golpe fuerte.
const HEAVY_LAUNCH_SPEED: float = 500.0
## Aterrizaje: ticks minimos en el aire, velocidad minima de caida (px/s) y ticks entre dos.
const LAND_MIN_AIR_TICKS: int = 12
const LAND_MIN_FALL_SPEED: float = 150.0
const LAND_COOLDOWN_TICKS: int = 24
## Margen (px del mundo) con el borde de la pantalla al meter dentro un estallido de KO.
const KO_VIEW_MARGIN: float = 40.0
## Altura de la cadera sobre los pies si el stickman no nota suelo debajo.
const FEET_FALLBACK: float = 56.0
## Motivos de las rafagas que salen solas (ver get_auto_count).
const AUTO_JUMP: StringName = &"jump"
const AUTO_LAND: StringName = &"land"
const AUTO_ATTACK: StringName = &"attack"
const AUTO_SPAWN: StringName = &"spawn"
const AUTO_HIT: StringName = &"hit"
const AUTO_KO: StringName = &"ko"
const AUTO_REASONS: Array[StringName] = [
	AUTO_JUMP,
	AUTO_LAND,
	AUTO_ATTACK,
	AUTO_SPAWN,
	AUTO_HIT,
	AUTO_KO,
]

## El FxRig que esta en el arbol (el de Main), o null.
static var _current: FxRig = null

## Apanos, apagados por defecto: chispas en cada knockback y estallido en cada desaparicion en
## plena ronda (ver la cabecera). Quien pida golpes y KO con burst los deja apagados.
var knockback_bursts_enabled: bool = false
var ko_bursts_enabled: bool = false

var _spawn_manager: SpawnManager = null
var _level_loader: LevelLoader = null
var _glow: WorldEnvironment = null
var _backdrop: Backdrop = null
var _particles: FxParticles = null
var _overlay: CountdownOverlay = null
var _glow_forced_off: bool = false
## Stickmen simulados aqui, por jugador, y lo que hace falta para ver aterrizajes y frenazos.
var _stickmen: Dictionary[int, Stickman] = { }
var _trackers: Dictionary[int, Tracker] = { }
## Titeres (jugadores que simula otro PC), por jugador.
var _puppets: Dictionary[int, StickmanPuppet] = { }
var _colors: Dictionary[int, Color] = { }
## Rafagas que salieron solas, por motivo (AUTO_*).
var _auto_counts: Dictionary[StringName, int] = { }
## Ultimo sitio y ultima velocidad conocidos de cada jugador (para situar su KO).
var _last_centers: Dictionary[int, Vector2] = { }
var _last_velocities: Dictionary[int, Vector2] = { }


## Lo que se recuerda de un stickman entre ticks.
class Tracker:
	extends RefCounted

	var air_ticks: int = 0
	var fall_speed: float = 0.0
	var land_wait: int = 0
	## Ultimo numero de ataque visto y ticks que faltan para el humo del que esta en curso.
	var attack_seq: int = 0
	var smoke_wait: int = 0


## Crea el nodo. `spawn_manager`: de donde salen las apariciones; `level_loader`: de donde sale el
## nivel de cada ronda. Con null no hay efectos de jugador o no hay fondo.
static func create(spawn_manager: SpawnManager, level_loader: LevelLoader) -> FxRig:
	var rig: FxRig = FxRig.new()
	rig.name = "FxRig"
	rig._spawn_manager = spawn_manager
	rig._level_loader = level_loader
	return rig


## Emite una rafaga en el FxRig del juego. Sin FxRig (pruebas de otras piezas) devuelve 0.
static func spawn_burst(
	kind: StringName,
	at: Vector2,
	color: Color,
	direction: Vector2 = Vector2.ZERO,
) -> int:
	if _current == null:
		return 0
	return _current.burst(kind, at, color, direction)


## El FxRig del juego, o null si no hay ninguno en el arbol.
static func get_current() -> FxRig:
	return _current


func _enter_tree() -> void:
	_current = self


func _exit_tree() -> void:
	if _current == self:
		_current = null


func _ready() -> void:
	_glow_forced_off = CmdArgs.has_flag(ARG_NO_GLOW)
	_glow = WorldEnvironment.new()
	_glow.name = "Glow"
	_glow.environment = make_environment()
	add_child(_glow)
	_backdrop = Backdrop.new()
	add_child(_backdrop)
	_particles = FxParticles.new()
	var fx_root: Node = get_node_or_null("../World/Fx")
	if fx_root != null:
		fx_root.add_child(_particles)
	else:
		add_child(_particles)
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Overlay"
	layer.layer = OVERLAY_LAYER
	add_child(layer)
	_overlay = CountdownOverlay.new()
	layer.add_child(_overlay)
	if _spawn_manager != null:
		_spawn_manager.player_spawned.connect(_on_player_spawned)
		_spawn_manager.player_despawned.connect(_on_player_despawned)
	if _level_loader != null:
		_level_loader.level_loaded.connect(_on_level_loaded)
		_level_loader.level_unloaded.connect(_on_level_unloaded)
	Settings.events.changed.connect(_on_setting_changed)
	_apply_glow()


func _physics_process(delta: float) -> void:
	for player_id: int in _stickmen:
		_step_stickman(player_id, _stickmen[player_id], _trackers[player_id])
	# De los titeres solo hace falta saber donde estan y hacia donde van, para situar su KO.
	for player_id: int in _puppets:
		var center: Vector2 = _puppets[player_id].get_center()
		var before: Vector2 = _last_centers.get(player_id, center)
		if delta > 0.0:
			_last_velocities[player_id] = (center - before) / delta
		_last_centers[player_id] = center


## Emite una rafaga de particulas (ver FxParticles.KINDS). Devuelve cuantas salieron.
func burst(kind: StringName, at: Vector2, color: Color, direction: Vector2 = Vector2.ZERO) -> int:
	return _particles.burst(kind, at, color, direction)


## Rafagas que salieron solas por un motivo (AUTO_*): saltos, aterrizajes, frenazos...
func get_auto_count(reason: StringName) -> int:
	return _auto_counts.get(reason, 0)


## Todas las rafagas automaticas en una linea: "jump=3 land=2 ..." (pruebas).
func describe_auto() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: StringName in AUTO_REASONS:
		parts.append("%s=%d" % [reason, get_auto_count(reason)])
	return " ".join(parts)


func get_particles() -> FxParticles:
	return _particles


func get_backdrop() -> Backdrop:
	return _backdrop


func get_overlay() -> CountdownOverlay:
	return _overlay


func get_environment() -> Environment:
	return _glow.environment


## El glow esta encendido ahora mismo (ajuste del jugador y --no-glow).
func is_glow_enabled() -> bool:
	return _glow.environment.glow_enabled


## Entorno del glow en 2D: el fondo es el propio canvas (capas hasta GLOW_MAX_LAYER: fondo, mundo
## e interfaz). Resplandece, poco, lo que es claro de verdad (a partir de un canal en ~0.74 sRGB,
## y del todo a partir de blanco): los jugadores y los textos blancos. El fondo y las plataformas
## quedan muy por debajo y no cambian.
static func make_environment() -> Environment:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_CANVAS
	environment.background_canvas_max_layer = GLOW_MAX_LAYER
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.glow_enabled = true
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.glow_hdr_threshold = GLOW_THRESHOLD
	environment.glow_hdr_scale = 1.0
	environment.glow_bloom = 0.0
	environment.glow_intensity = GLOW_INTENSITY
	environment.glow_strength = 1.0
	# Halo corto y medio: los niveles finos dan el contorno y los medios el resplandor.
	environment.set_glow_level(0, 0.0)
	environment.set_glow_level(1, 0.6)
	environment.set_glow_level(2, 1.0)
	environment.set_glow_level(3, 0.7)
	environment.set_glow_level(4, 0.3)
	environment.set_glow_level(5, 0.0)
	environment.set_glow_level(6, 0.0)
	return environment


func _apply_glow() -> void:
	_glow.environment.glow_enabled = Settings.is_glow_enabled() and not _glow_forced_off


## Un tick de un stickman simulado: donde esta, si acaba de atacar y si acaba de aterrizar.
func _step_stickman(player_id: int, stickman: Stickman, tracker: Tracker) -> void:
	var velocity: Vector2 = stickman.get_velocity()
	_last_centers[player_id] = stickman.get_center()
	_last_velocities[player_id] = velocity
	_step_attack(stickman, tracker)
	if tracker.land_wait > 0:
		tracker.land_wait -= 1
	if not stickman.is_grounded():
		tracker.air_ticks += 1
		tracker.fall_speed = velocity.y
		return
	var landed: bool = (
		tracker.air_ticks >= LAND_MIN_AIR_TICKS
		and tracker.fall_speed >= LAND_MIN_FALL_SPEED and tracker.land_wait == 0
	)
	tracker.air_ticks = 0
	tracker.fall_speed = 0.0
	if landed:
		tracker.land_wait = LAND_COOLDOWN_TICKS
		_auto(AUTO_LAND, FxParticles.KIND_DUST, get_feet(stickman), _color_of(player_id))


## Humo de ataque: cuando el stickman dispara un ataque nuevo, un poco despues (con el brazo ya
## estirado) sale una bocanada en su puno, hacia donde mira. Si el ataque se corto, no sale.
func _step_attack(stickman: Stickman, tracker: Tracker) -> void:
	var seq: int = stickman.get_attack_seq()
	if seq != tracker.attack_seq:
		tracker.attack_seq = seq
		tracker.smoke_wait = SMOKE_DELAY_TICKS
		return
	if tracker.smoke_wait <= 0:
		return
	tracker.smoke_wait -= 1
	if tracker.smoke_wait == 0 and stickman.is_attacking():
		_auto(
			AUTO_ATTACK,
			FxParticles.KIND_SMOKE,
			get_fist(stickman),
			Color.WHITE,
			Vector2(float(stickman.facing), 0.0),
		)


## El puno con el que pega un stickman: el extremo de abajo de su antebrazo cercano.
static func get_fist(stickman: Stickman) -> Vector2:
	var forearm: Segment = stickman.segments[Segment.Id.FOREARM_NEAR]
	var half: float = SpawnManager.CONFIG.bone_lengths[Segment.Id.FOREARM_NEAR] * 0.5
	return forearm.global_position + Vector2(0.0, half).rotated(forearm.global_rotation)


## Centro de la cadera de un nodo de jugador (Stickman o StickmanPuppet); cero si no es ninguno.
static func get_node_center(node: Node2D) -> Vector2:
	if node is Stickman:
		return (node as Stickman).get_center()
	if node is StickmanPuppet:
		return (node as StickmanPuppet).get_center()
	return Vector2.ZERO


## Donde pisa un stickman: bajo la cadera, a la altura del suelo que nota (o de pie si no lo nota).
static func get_feet(stickman: Stickman) -> Vector2:
	var distance: float = stickman.get_ground_distance()
	if not is_finite(distance) or distance > 2.0 * FEET_FALLBACK:
		distance = FEET_FALLBACK
	return stickman.get_center() + Vector2(0.0, distance)


## El punto del mundo mas cercano a `point` que se ve en pantalla (con un margen): un KO ocurre
## fuera de la zona de muerte, casi siempre fuera de la vista, y su estallido debe verse.
func clamp_to_view(point: Vector2) -> Vector2:
	if not is_inside_tree():
		return point
	var viewport: Viewport = get_viewport()
	var to_world: Transform2D = viewport.get_canvas_transform().affine_inverse()
	var view: Rect2 = (to_world * viewport.get_visible_rect()).abs().grow(-KO_VIEW_MARGIN)
	if not view.has_area():
		return point
	return point.clamp(view.position, view.end)


## Rafaga que sale sola: la emite y la apunta en su motivo.
func _auto(
	reason: StringName,
	kind: StringName,
	at: Vector2,
	color: Color,
	direction: Vector2 = Vector2.ZERO,
) -> void:
	_auto_counts[reason] = get_auto_count(reason) + 1
	_particles.burst(kind, at, color, direction)


func _color_of(player_id: int) -> Color:
	var color: Color = _colors.get(player_id, Color.WHITE)
	return color


func _is_playing_phase() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	_stickmen.erase(player_id)
	_trackers.erase(player_id)
	_puppets.erase(player_id)
	var other: StickmanPuppet = node as StickmanPuppet
	if other != null:
		_puppets[player_id] = other
		other.tree_exiting.connect(_on_puppet_exiting.bind(player_id, other))
	var color: Color = PlayerRegistry.get_color(player_id)
	_colors[player_id] = color
	var stickman: Stickman = node as Stickman
	if stickman != null:
		var tracker: Tracker = Tracker.new()
		# Recien aparecido cae un poco hasta asentarse: eso no es un aterrizaje.
		tracker.land_wait = LAND_COOLDOWN_TICKS
		tracker.attack_seq = stickman.get_attack_seq()
		_stickmen[player_id] = stickman
		_trackers[player_id] = tracker
		stickman.jumped.connect(_on_jumped.bind(player_id, stickman))
		stickman.knocked_back.connect(_on_knocked_back.bind(player_id, stickman))
		# Al salir del arbol (lo quite quien lo quite) deja de seguirse: nunca queda uno liberado.
		stickman.tree_exiting.connect(_on_stickman_exiting.bind(player_id, stickman))
	var center: Vector2 = get_node_center(node)
	_last_centers[player_id] = center
	_last_velocities[player_id] = Vector2.ZERO
	# Las apariciones del principio de la ronda (en la cuenta atras) no llevan anillo.
	if _is_playing_phase():
		_auto(AUTO_SPAWN, FxParticles.KIND_SPAWN, center, color)


func _on_stickman_exiting(player_id: int, stickman: Stickman) -> void:
	if _stickmen.get(player_id) == stickman:
		_stickmen.erase(player_id)
		_trackers.erase(player_id)


func _on_puppet_exiting(player_id: int, other: StickmanPuppet) -> void:
	if _puppets.get(player_id) == other:
		_puppets.erase(player_id)


func _on_player_despawned(player_id: int) -> void:
	var known: bool = _last_centers.has(player_id)
	var center: Vector2 = _last_centers.get(player_id, Vector2.ZERO)
	var velocity: Vector2 = _last_velocities.get(player_id, Vector2.ZERO)
	_last_centers.erase(player_id)
	_last_velocities.erase(player_id)
	if known and ko_bursts_enabled and _is_playing_phase():
		_auto(
			AUTO_KO,
			FxParticles.KIND_KO,
			clamp_to_view(center),
			_color_of(player_id),
			# Hacia dentro: de donde venia, que es lo que se alcanza a ver desde la pantalla.
			-velocity,
		)


func _on_jumped(air: bool, player_id: int, stickman: Stickman) -> void:
	# El salto aereo no levanta nada: en el aire no hay suelo.
	if not air:
		_auto(AUTO_JUMP, FxParticles.KIND_DUST, get_feet(stickman), _color_of(player_id))


func _on_knocked_back(launch: Vector2, player_id: int, stickman: Stickman) -> void:
	if not knockback_bursts_enabled:
		return
	var heavy: bool = launch.length() >= HEAVY_LAUNCH_SPEED
	_auto(
		AUTO_HIT,
		FxParticles.KIND_HIT_HEAVY if heavy else FxParticles.KIND_HIT_LIGHT,
		stickman.get_center() + Vector2(0.0, -20.0),
		_color_of(player_id),
		launch,
	)


## Nivel recien cargado: su fondo y sus colores de plataforma.
func _on_level_loaded(level_id: int) -> void:
	var level: Level = _level_loader.get_level()
	if level == null:
		return
	var design: BackdropDesign = BackdropDesign.build(level_id)
	_backdrop.show_design(design)
	level.set_look(design.platform_fill, design.platform_edge, design.oneway_color)


func _on_level_unloaded() -> void:
	_backdrop.clear()
	_particles.clear()


func _on_setting_changed(key: StringName) -> void:
	if key == Settings.GLOW or key == &"":
		_apply_glow()
