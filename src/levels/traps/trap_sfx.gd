class_name TrapSfx
extends Node
## Lo que se oye de las trampas y mecanicas que cambian con el reloj, sin que nadie lo avise: cada
## proceso mira, en cada tick de la ronda, en que punto del ciclo esta cada una (son funciones puras
## de la hora de la ronda, las mismas en todos los procesos) y suena una sola vez en el instante en
## que cambia. Nada suena en bucle. Hijo de TrapAuthority (`Main/TrapAuthority/TrapSfx`).
##
##   laser (TrapLaser)             se enciende                         zumbido corto, LASER_ON
##   paredes (MechCrusher)         acaban de cerrarse                  golpe sordo, CRUSH
##   plataforma (MechGhost)        empieza a avisar (va a irse)        aviso suave, GHOST_WARN
##   pendulo (MechPendulum)        la bola pasa por abajo con un       silbido bajo, PENDULUM_WHOOSH
##                                 jugador a menos de WHOOSH_NEAR_PX
##   guardian (MechBoss)           pasa a la fase 2 o a la 3 (P8a)     rugido, BOSS_ROAR
##
## Solo suena lo que esta cerca de algun jugador (get_distance_db): un mapa con muchos laseres o
## paredes no suena entero a la vez.
##
## Los golpes a jugadores no son de aqui: HitFeel les pone el sonido de su trampa (SfxTraps.
## get_hit_sound) y CrateAuthority el de las cajas. No viaja nada por la red.
##
## `observe` es la regla pura (una trampa, una hora, donde estan los jugadores) y la usan las pruebas;
## el nodo solo la llama en cada tick y pide el sonido.

## Un jugador a menos de esto (px) de la bola del pendulo oye su silbido.
const WHOOSH_NEAR_PX: float = 320.0
## Lo que suena una mecanica segun lo lejos que esta del jugador mas cercano (px): entera hasta
## HEARD_FULL_PX, bajando en linea recta hasta HEARD_FAR_DB a HEARD_FAR_PX y callada pasado ese punto.
## Asi un mapa con muchos laseres o paredes no suena entero a la vez: solo lo que hay cerca.
const HEARD_FULL_PX: float = 500.0
const HEARD_FAR_PX: float = 1500.0
const HEARD_FAR_DB: float = -15.0

var _authority: TrapAuthority = null
var _spawner: SpawnManager = null
## Ultimo estado visto de cada trampa (por numero de trampa); -1 = ninguno aun.
var _last_state: Dictionary[int, int] = { }


static func create(authority: TrapAuthority, spawner: SpawnManager) -> TrapSfx:
	var node: TrapSfx = TrapSfx.new()
	node.name = "TrapSfx"
	node._authority = authority
	node._spawner = spawner
	return node


func _physics_process(_delta: float) -> void:
	if MatchState.phase != MatchState.Phase.PLAYING:
		_last_state.clear()
		return
	var sfx: SfxPlayer = get_node_or_null("../../SfxPlayer") as SfxPlayer
	if sfx == null or _authority == null:
		return
	var elapsed_ms: int = Trap.get_elapsed_ms()
	var centers: PackedVector2Array = _get_player_centers()
	for trap: Trap in _authority.get_traps():
		var sound: StringName = observe(trap, elapsed_ms, centers)
		if sound == &"":
			continue
		var center: Vector2 = trap.zone.get_center()
		var near_db: float = get_distance_db(get_nearest_distance(center, centers))
		if is_finite(near_db):
			sfx.play(sound, center.x, get_volume_db(sound) + near_db)


## Que sonido toca ahora para esa trampa a esa hora de la ronda (o "" si ninguno). Recuerda el estado
## en que la vio: la primera vez solo lo apunta, no suena.
func observe(trap: Trap, elapsed_ms: int, player_centers: PackedVector2Array) -> StringName:
	var state: int = -1
	var sound: StringName = &""
	if trap is TrapLaser:
		state = TrapLaser.get_state_at(elapsed_ms)
		if state == TrapLaser.State.ON:
			sound = SfxTraps.LASER_ON
	elif trap is MechCrusher:
		state = (trap as MechCrusher).get_state_at(float(elapsed_ms))
		if state == MechCrusher.State.HELD:
			sound = SfxTraps.CRUSH
	elif trap is MechGhost:
		state = (trap as MechGhost).get_state_at(elapsed_ms)
		if state == MechGhost.State.WARNING:
			sound = SfxTraps.GHOST_WARN
	elif trap is MechPendulum:
		var pendulum: MechPendulum = trap as MechPendulum
		# 0 = a la izquierda del punto bajo, 1 = a la derecha: suena al cruzar.
		state = 1 if pendulum.get_angle_at(float(elapsed_ms)) > 0.0 else 0
		if _is_someone_near(pendulum.get_ball_at(float(elapsed_ms)), player_centers):
			sound = SfxTraps.PENDULUM_WHOOSH
	elif trap is MechBoss:
		state = (trap as MechBoss).get_stage_at(elapsed_ms)
		if state > 0:
			sound = SfxTraps.BOSS_ROAR
	else:
		return &""
	var before: int = _last_state.get(trap.trap_id, -1)
	_last_state[trap.trap_id] = state
	if before < 0 or before == state:
		return &""
	return sound


## Cuanto se baja (dB) cada uno de estos sonidos.
static func get_volume_db(sound: StringName) -> float:
	match sound:
		SfxTraps.LASER_ON:
			return SfxTraps.LASER_ON_VOLUME_DB
		SfxTraps.CRUSH:
			return SfxTraps.CRUSH_VOLUME_DB
		SfxTraps.GHOST_WARN:
			return SfxTraps.GHOST_VOLUME_DB
		SfxTraps.PENDULUM_WHOOSH:
			return SfxTraps.WHOOSH_VOLUME_DB
		SfxTraps.BOSS_ROAR:
			return SfxTraps.ROAR_VOLUME_DB
	return 0.0


## Cuanto se baja (dB) un sonido a esa distancia (px) del jugador mas cercano; -INF si no se oye.
static func get_distance_db(distance: float) -> float:
	if distance <= HEARD_FULL_PX:
		return 0.0
	if distance >= HEARD_FAR_PX:
		return -INF
	return lerpf(0.0, HEARD_FAR_DB, (distance - HEARD_FULL_PX) / (HEARD_FAR_PX - HEARD_FULL_PX))


## Distancia (px) de un punto al jugador mas cercano; INF si no hay ninguno.
static func get_nearest_distance(point: Vector2, centers: PackedVector2Array) -> float:
	var best: float = INF
	for center: Vector2 in centers:
		best = minf(best, center.distance_to(point))
	return best


static func _is_someone_near(point: Vector2, centers: PackedVector2Array) -> bool:
	for center: Vector2 in centers:
		if center.distance_to(point) <= WHOOSH_NEAR_PX:
			return true
	return false


func _get_player_centers() -> PackedVector2Array:
	var centers: PackedVector2Array = PackedVector2Array()
	if _spawner == null:
		return centers
	for player_id: int in _spawner.get_spawned_ids():
		centers.append(_spawner.get_player_center(player_id))
	return centers
