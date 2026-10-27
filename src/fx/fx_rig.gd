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
##     simulado aqui) y al aterrizar (mirando su suelo en cada tick). Girar, frenar y el salto
##     aereo no echan nada, y no hay ninguna emision continua;
##   - corriendo por el suelo (sub-fase P6d, como en el original), una bocanada pequena de polvo
##     hacia atras cada RUN_DUST_STEP_PX px recorridos a RUN_DUST_MIN_SPEED px/s o mas: un rastro
##     a pasos, no un chorro. Tambien en los titeres (su marca GROUNDED y lo que se mueven);
##   - una bocanada pequena de humo blanco en el puno que golpea, en el momento del golpe y hacia
##     donde va: una por ataque, de en el aire o no. En un stickman simulado aqui sale con el
##     hitbox encendido, en cuanto el brazo esta estirado (ver _step_attack); en un titere, unos
##     ticks despues de que su marca ATTACKING se encienda, en el puno de la pose que muestra (ver
##     _step_puppet_attack). Un ataque que se corta antes de golpear no echa nada. Avisa con
##     `attack_smoke_emitted`;
##   - un anillo pequeno cuando un jugador (simulado o titere) reaparece en plena ronda;
##   - la media luna blanca del golpe mientras sale (StrikeTrail, sub-fase P6b): en un stickman
##     de este PC, con su hitbox encendido; en un titere, en la ventana de golpe que se deduce de
##     su marca ATTACKING (PUPPET_STRIKE_FROM_TICKS a PUPPET_STRIKE_TO_TICKS).
## Golpes y KO los pide quien lleve el combate, con burst (hit_light, hit_heavy, ko). Mientras eso
## no exista se pueden encender dos apanos, apagados por defecto: `knockback_bursts_enabled`
## (chispas en cada `knocked_back`) y `ko_bursts_enabled` (estallido cuando un jugador desaparece
## en plena ronda).
##
## El glow sigue al ajuste Settings.GLOW; --no-glow lo apaga al arrancar (para medir lo que cuesta).

## Salio la bocanada de humo del ataque de un jugador: donde (el puno) y hacia donde (unitaria).
signal attack_smoke_emitted(player_id: int, at: Vector2, direction: Vector2)

## Lo que el puno del brazo lejano tiene que ir mas adelante que el del cercano para dar por hecho que
## es el lejano el que golpea (is_pose_striking_far).
const FAR_ARM_MARGIN: float = 8.0
const ARG_NO_GLOW: String = "no-glow"
const OVERLAY_LAYER: int = 2
## Ultima capa de canvas que entra en el glow: el fondo (-10), el mundo (0), la interfaz (1) y la
## cuenta atras (2). Lo que vaya por encima se dibuja despues, sin glow.
const GLOW_MAX_LAYER: int = OVERLAY_LAYER
## A partir de que valor (lineal) de su canal mas fuerte empieza a resplandecer algo, y cuanto.
const GLOW_THRESHOLD: float = 0.5
const GLOW_INTENSITY: float = 0.7
## Humo de ataque: sale cuando, con el hitbox encendido, el puno ya esta a esta parte del largo del
## brazo por delante del hombro, en la direccion del golpe (1 = brazo recto hacia donde se ataca).
## Medido (`attack_smoke`): un clic apuntado llega al primer tick de golpe con 0.71-1.0; el golpe
## sin apuntar no pasa de ~0.8 (el brazo va algo por encima de la horizontal).
const SMOKE_MIN_REACH: float = 0.7
## Humo de ataque de un titere: ticks desde que se enciende su marca ATTACKING hasta la bocanada. La
## marca cambia a mitad de camino entre dos snapshots (cada 4 ticks), asi que se enciende entre 2
## ticks antes y 2 despues de que el ataque empezara de verdad: con 10, el humo sale entre el tick
## 8 y el 12 del ataque, dentro de los ticks de golpe de los dos ataques sin arma (8-13 y 8-15).
const PUPPET_SMOKE_DELAY_TICKS: int = 10
## Ventana de golpe de un titere para su estela: de estos ticks desde que se enciende su marca
## ATTACKING a estos otros (los ticks de golpe de los ataques sin arma van del 8 al 15).
const PUPPET_STRIKE_FROM_TICKS: int = 8
const PUPPET_STRIKE_TO_TICKS: int = 15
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
const AUTO_RUN: StringName = &"run"
const AUTO_REASONS: Array[StringName] = [
	AUTO_JUMP,
	AUTO_LAND,
	AUTO_ATTACK,
	AUTO_SPAWN,
	AUTO_HIT,
	AUTO_KO,
	AUTO_RUN,
]
## Polvo al correr (P6d): una bocanada cada RUN_DUST_STEP_PX px recorridos por el suelo a
## RUN_DUST_MIN_SPEED px/s o mas (a toda velocidad, unas 4 por segundo), hacia atras y algo arriba.
const RUN_DUST_MIN_SPEED: float = 250.0
const RUN_DUST_STEP_PX: float = 100.0
const RUN_DUST_KICK: Vector2 = Vector2(-1.0, -0.4)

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
var _strike_trail: StrikeTrail = null
var _overlay: CountdownOverlay = null
var _glow_forced_off: bool = false
## Stickmen simulados aqui, por jugador, y lo que hace falta para ver aterrizajes y frenazos.
var _stickmen: Dictionary[int, Stickman] = { }
var _trackers: Dictionary[int, Tracker] = { }
## Titeres (jugadores que simula otro PC), por jugador, y lo que se recuerda de su ataque.
var _puppets: Dictionary[int, StickmanPuppet] = { }
var _puppet_trackers: Dictionary[int, PuppetTracker] = { }
var _colors: Dictionary[int, Color] = { }
## Rafagas que salieron solas, por motivo (AUTO_*).
var _auto_counts: Dictionary[StringName, int] = { }
## Ultimo sitio y ultima velocidad conocidos de cada jugador (para situar su KO).
var _last_centers: Dictionary[int, Vector2] = { }
var _last_velocities: Dictionary[int, Vector2] = { }


## Lo que lleva recorrido corriendo por el suelo desde la ultima bocanada de polvo (px).
class RunDust:
	extends RefCounted

	var distance: float = 0.0


## Lo que se recuerda de un stickman entre ticks.
class Tracker:
	extends RefCounted

	var run: RunDust = RunDust.new()
	var air_ticks: int = 0
	var fall_speed: float = 0.0
	var land_wait: int = 0
	## Ultimo numero de ataque que ya echo su humo (o que se dio por perdido) y si en el tick
	## anterior tenia el hitbox encendido.
	var smoked_seq: int = 0
	var was_striking: bool = false


## Lo que se recuerda de un titere entre ticks.
class PuppetTracker:
	extends RefCounted

	var run: RunDust = RunDust.new()
	var was_attacking: bool = false
	## Ticks desde que se encendio su marca ATTACKING (-1 = apagada).
	var attack_ticks: int = -1
	## Ticks que faltan para el humo del ataque que se esta viendo (0 = ninguno pendiente).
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
	_strike_trail = StrikeTrail.create()
	var fx_root: Node = get_node_or_null("../World/Fx")
	if fx_root != null:
		fx_root.add_child(_particles)
		fx_root.add_child(_strike_trail)
	else:
		add_child(_particles)
		add_child(_strike_trail)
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
	# De los titeres: donde estan y hacia donde van (para situar su KO) y si acaban de atacar.
	for player_id: int in _puppets:
		_step_puppet_attack(player_id, _puppets[player_id], _puppet_trackers[player_id])
		var shown: StickmanPuppet = _puppets[player_id]
		var center: Vector2 = shown.get_center()
		var before: Vector2 = _last_centers.get(player_id, center)
		var velocity: Vector2 = Vector2.ZERO
		if delta > 0.0:
			velocity = (center - before) / delta
			_last_velocities[player_id] = velocity
		_last_centers[player_id] = center
		_step_run_dust(
			player_id,
			_puppet_trackers[player_id].run,
			shown.has_flag(RagdollCodec.Flag.GROUNDED),
			velocity.x,
			center + Vector2(0.0, FEET_FALLBACK),
			delta,
		)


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


func get_strike_trail() -> StrikeTrail:
	return _strike_trail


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
	_step_attack(player_id, stickman, tracker)
	if tracker.land_wait > 0:
		tracker.land_wait -= 1
	if not stickman.is_grounded():
		tracker.air_ticks += 1
		tracker.fall_speed = velocity.y
		tracker.run.distance = 0.0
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
	_step_run_dust(
		player_id,
		tracker.run,
		true,
		velocity.x,
		get_feet(stickman),
		1.0 / Engine.physics_ticks_per_second,
	)


## Polvo al correr (P6d): suma lo recorrido por el suelo a RUN_DUST_MIN_SPEED px/s o mas y, cada
## RUN_DUST_STEP_PX px, una bocanada en los pies hacia atras. En el aire la cuenta vuelve a 0; mas
## despacio no suma (asi quieto no sale nada).
func _step_run_dust(
	player_id: int,
	run: RunDust,
	grounded: bool,
	speed_x: float,
	feet: Vector2,
	delta: float,
) -> void:
	if not grounded:
		run.distance = 0.0
		return
	if absf(speed_x) < RUN_DUST_MIN_SPEED:
		return
	run.distance += absf(speed_x) * delta
	if run.distance < RUN_DUST_STEP_PX:
		return
	run.distance -= RUN_DUST_STEP_PX
	var kick: Vector2 = Vector2(RUN_DUST_KICK.x * signf(speed_x), RUN_DUST_KICK.y).normalized()
	_auto(AUTO_RUN, FxParticles.KIND_DUST, feet, _color_of(player_id), kick)


## Humo de ataque de un stickman simulado aqui: una bocanada por ataque, en el puno que golpea y
## hacia donde va el golpe (tambien apuntando a cualquier angulo). Sale en el momento del golpe:
## con el hitbox encendido, en el primer tick en que el brazo esta estirado (SMOKE_MIN_REACH); si
## los ticks de golpe se acaban sin que llegue a estirarse (un toque muy corto apuntando hacia
## arriba, o un angulo al que el hombro no llega), sale entonces, donde este el puno. Un ataque que
## se corta antes de golpear o a medio golpe (aturdido) no echa nada.
func _step_attack(player_id: int, stickman: Stickman, tracker: Tracker) -> void:
	var seq: int = stickman.get_attack_seq()
	var striking: bool = stickman.get_attack_controller().is_hitbox_active()
	_strike_trail.track(
		player_id,
		stickman.get_fist_position(),
		stickman.get_shoulder_position(),
		striking and stickman.is_attacking(),
	)
	var was_striking: bool = tracker.was_striking
	tracker.was_striking = striking
	if seq == tracker.smoked_seq:
		return
	var extended: bool = striking and get_arm_reach(stickman) >= SMOKE_MIN_REACH
	var ran_out: bool = was_striking and not striking
	if extended or (ran_out and stickman.is_attacking()):
		tracker.smoked_seq = seq
		_attack_smoke(player_id, stickman.get_fist_position(), stickman.get_attack_direction())
	elif ran_out:
		# Se corto a medio golpe: ese ataque ya no echa humo.
		tracker.smoked_seq = seq


## Humo de ataque de un titere. De el solo se sabe lo que trae el snapshot: la pose y la marca
## ATTACKING (todo el ataque). Cuando la marca se enciende, PUPPET_SMOKE_DELAY_TICKS despues sale
## la bocanada en el puno de la pose que se esta mostrando, hacia donde apunta el brazo (del hombro
## al puno: apuntar no viaja, pero el brazo estirado si). Si la marca se apaga antes (ataque
## cortado), no sale.
func _step_puppet_attack(player_id: int, shown: StickmanPuppet, tracker: PuppetTracker) -> void:
	var attacking: bool = shown.has_flag(RagdollCodec.Flag.ATTACKING)
	var started: bool = attacking and not tracker.was_attacking
	tracker.was_attacking = attacking
	tracker.attack_ticks = tracker.attack_ticks + 1 if attacking else -1
	var window: bool = (
		tracker.attack_ticks >= PUPPET_STRIKE_FROM_TICKS
		and tracker.attack_ticks <= PUPPET_STRIKE_TO_TICKS
	)
	var shown_pose: PackedFloat32Array = shown.get_pose()
	var shown_far: bool = shown.is_striking_far()
	_strike_trail.track(
		player_id,
		get_pose_fist(shown_pose, shown_far),
		get_pose_shoulder(shown_pose, shown_far),
		window,
	)
	if started:
		tracker.smoke_wait = PUPPET_SMOKE_DELAY_TICKS
		return
	if not attacking:
		tracker.smoke_wait = 0
		return
	if tracker.smoke_wait <= 0:
		return
	tracker.smoke_wait -= 1
	if tracker.smoke_wait == 0:
		var pose: PackedFloat32Array = shown.get_pose()
		var far: bool = shown.is_striking_far()
		var fist: Vector2 = get_pose_fist(pose, far)
		_attack_smoke(player_id, fist, (fist - get_pose_shoulder(pose, far)).normalized())


## Lo estirado que esta el brazo que golpea hacia donde va el ataque: lo que el puno se adelanta al
## hombro en esa direccion, como parte del largo del brazo (1 = recto hacia alli; 0 o menos =
## recogido o hacia otro lado).
static func get_arm_reach(stickman: Stickman) -> float:
	var lengths: PackedFloat32Array = SpawnManager.CONFIG.bone_lengths
	var arm: float = lengths[Segment.Id.UPPER_ARM_NEAR] + lengths[Segment.Id.FOREARM_NEAR]
	var span: Vector2 = stickman.get_fist_position() - stickman.get_shoulder_position()
	return span.dot(stickman.get_attack_direction()) / arm


## El puno que golpea (la punta de su antebrazo; cercano salvo con `far`) en una pose de 33 numeros.
static func get_pose_fist(pose: PackedFloat32Array, far: bool = false) -> Vector2:
	return _pose_bone_end(pose, Segment.Id.FOREARM_FAR if far else Segment.Id.FOREARM_NEAR, 1.0)


## El hombro del brazo que golpea (el extremo de arriba de su brazo) en una pose.
static func get_pose_shoulder(pose: PackedFloat32Array, far: bool = false) -> Vector2:
	return _pose_bone_end(
		pose,
		Segment.Id.UPPER_ARM_FAR if far else Segment.Id.UPPER_ARM_NEAR,
		-1.0,
	)


## Cuanto mas adelante lleva el puno el brazo lejano que el cercano en una pose de ataque o de carga
## (px; positivo = el lejano). Es lo que delata el brazo que golpea, que no viaja en el snapshot: el
## que golpea, o esta recogido para hacerlo, lleva el puno por delante de su hombro y el de
## compensacion va siempre detras (ver PoseLibrary.apply_counter_arm). `facing_left`: mira a la
## izquierda.
static func get_pose_arm_lead(pose: PackedFloat32Array, facing_left: bool) -> float:
	var sign_x: float = -1.0 if facing_left else 1.0
	var near: float = (get_pose_fist(pose, false) - get_pose_shoulder(pose, false)).x * sign_x
	var far: float = (get_pose_fist(pose, true) - get_pose_shoulder(pose, true)).x * sign_x
	return far - near


## Cual de los dos brazos golpea en una pose de un ataque (verdadero = el lejano), si la pose lo dice
## con FAR_ARM_MARGIN px de diferencia; si no, el cercano.
static func is_pose_striking_far(pose: PackedFloat32Array, facing_left: bool) -> bool:
	return get_pose_arm_lead(pose, facing_left) > FAR_ARM_MARGIN


## Extremo de un hueso en una pose: `side` +1 el de abajo (con rotacion 0), -1 el de arriba.
static func _pose_bone_end(pose: PackedFloat32Array, id: int, side: float) -> Vector2:
	var half: float = SpawnManager.CONFIG.bone_lengths[id] * 0.5
	var center: Vector2 = Vector2(pose[id * 3], pose[id * 3 + 1])
	return center + Vector2(0.0, side * half).rotated(pose[id * 3 + 2])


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


## La bocanada de humo de un ataque: siempre blanca, sea del color que sea el jugador.
func _attack_smoke(player_id: int, at: Vector2, direction: Vector2) -> void:
	_auto(AUTO_ATTACK, FxParticles.KIND_SMOKE, at, Color.WHITE, direction)
	attack_smoke_emitted.emit(player_id, at, direction)


func _color_of(player_id: int) -> Color:
	var color: Color = _colors.get(player_id, Color.WHITE)
	return color


func _is_playing_phase() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	_stickmen.erase(player_id)
	_trackers.erase(player_id)
	_puppets.erase(player_id)
	_puppet_trackers.erase(player_id)
	var other: StickmanPuppet = node as StickmanPuppet
	if other != null:
		_puppets[player_id] = other
		var puppet_tracker: PuppetTracker = PuppetTracker.new()
		# Si aparece ya atacando, ese ataque no cuenta: no se sabe cuando empezo.
		puppet_tracker.was_attacking = other.has_flag(RagdollCodec.Flag.ATTACKING)
		_puppet_trackers[player_id] = puppet_tracker
		other.tree_exiting.connect(_on_puppet_exiting.bind(player_id, other))
	var color: Color = PlayerRegistry.get_color(player_id)
	_colors[player_id] = color
	var stickman: Stickman = node as Stickman
	if stickman != null:
		var tracker: Tracker = Tracker.new()
		# Recien aparecido cae un poco hasta asentarse: eso no es un aterrizaje.
		tracker.land_wait = LAND_COOLDOWN_TICKS
		tracker.smoked_seq = stickman.get_attack_seq()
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
		_puppet_trackers.erase(player_id)


func _on_player_despawned(player_id: int) -> void:
	var known: bool = _last_centers.has(player_id)
	var center: Vector2 = _last_centers.get(player_id, Vector2.ZERO)
	var velocity: Vector2 = _last_velocities.get(player_id, Vector2.ZERO)
	_last_centers.erase(player_id)
	_last_velocities.erase(player_id)
	_strike_trail.forget(player_id)
	if known and ko_bursts_enabled and _is_playing_phase():
		_auto(
			AUTO_KO,
			FxParticles.KIND_KO,
			clamp_to_view(center),
			_color_of(player_id),
			# Hacia dentro: de donde venia, que es lo que se alcanza a ver desde la pantalla.
			-velocity,
		)
		_particles.burst(
			FxParticles.KIND_SPLAT,
			clamp_to_view(center),
			_color_of(player_id),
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
