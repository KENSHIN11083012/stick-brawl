class_name ProjectileAuthority
extends Node
## Los proyectiles de los lanzadores y sus explosiones, de punta a punta (nodo hijo de
## WeaponAuthority, que lo crea). El host es el dueno de la verdad; en partida local este proceso
## es su propio host y corre el mismo codigo.
##
## Disparar: con el boton de atacar y un lanzador en la mano, el proceso del tirador pide el disparo
## (peticion WEAPON_LAUNCH: de donde sale y hacia donde). El host comprueba dueno, municion,
## cadencia y origen (WeaponAuthority.host_accept_launch), resta una municion y lo anuncia
## (PROJECTILE_FIRED, con la municion absoluta, el origen, la velocidad y la hora de red a la que
## sale). TODOS los procesos, el host incluido, crean el proyectil al aplicar ese evento.
##
## Volar: un proyectil no tiene cuerpo ni estado que viaje tick a tick. Su camino es una cadena
## de tramos (ProjectilePath) y cada proceso sabe donde esta a cualquier hora de red con una
## formula. En cada tick, cada proceso da los pasos del tramo que ya han vencido, y en cada paso
## mira si toca el mundo:
##   - el host decide: si rebota, anuncia el tramo nuevo (PROJECTILE_BOUNCE); si se pega,
##     PROJECTILE_STUCK; si explota (o se sale del nivel), PROJECTILE_END. Ademas el mira si toca a
##     un jugador (los demas procesos no: cada uno ve a los jugadores en un sitio algo distinto);
##   - los demas hacen la misma cuenta por adelantado, para no dibujar el proyectil atravesando una
##     pared mientras llega el aviso: los pasos son fijos y la geometria la misma, asi que les sale
##     el mismo rebote. Cuando llega el tramo del host lo comparan con el suyo (se mide:
##     `prediction_error_max_px`) y, si difiere, se quedan con el del host. Lo que para ellos seria
##     una explosion solo lo deja quieto en el punto de choque hasta que el host la anuncia.
##
## Explotar: el host, al anunciar un PROJECTILE_END de los que explotan, abre un golpe por cada
## jugador dentro del radio y a la vista (Explosion), tambien a quien disparo, con
## CombatAuthority.host_open_hit: el dano, el lanzamiento, el escudo, la invencibilidad, el % y las
## vidas son los de cualquier golpe (origen EXPLOSION; el punto de impacto es el centro). A quien
## disparo se le abre sin atacante: nadie se acredita su propio KO. Las cajas rompibles dentro del
## radio pierden aguante (evento TRAP_STATE, el de siempre).
##
## Pegado (propulsor): el proyectil que se pega a un jugador lo empuja hacia donde iba hasta que
## explota. El empuje lo aplica el proceso que simula a ese jugador, mientras dura (las horas van
## en el evento); varios se suman. Si el jugador desaparece, el proyectil tambien.
##
## Nada se decide dentro del reparto de un evento: lo que hace el host sale de su
## _physics_process (o de una peticion).

## Un jugador de este proceso acaba de apretar el gatillo de un lanzador.
signal launch_requested(player_id: int, shot_seq: int)
## Llego un proyectil lanzado (en todos los procesos).
signal projectile_fired(fired: ProjectileMessages.Fired)
## Llego un tramo nuevo de un proyectil (un rebote).
signal projectile_bounced(bounce: ProjectileMessages.Bounce)
## Un proyectil se quedo pegado.
signal projectile_stuck(stuck: ProjectileMessages.Stuck)
## Un proyectil dejo de existir (si el motivo es de los que explotan, ahi esta la explosion).
signal projectile_ended(end: ProjectileMessages.End)
## (Host) Una explosion alcanzo a un jugador. `hit_id`: el golpe abierto, o 0 si no se abrio
## (invencible, fuera de PLAYING).
signal explosion_reached(
	projectile_id: int,
	player_id: int,
	distance: float,
	damage_tenths: int,
	hit_id: int,
)

## Pasos que da un proyectil en un tick como mucho (si se quedo atras, se pone al dia en varios).
const MAX_STEPS_PER_TICK: int = 96
## (No host) Lo que un proyectil espera quieto, en el punto donde aqui choco, a que el host diga
## que paso con el (ms). Pasado ese tiempo sigue solo lo que diga el host.
const PREDICTION_WAIT_MS: int = 500
## Un tramo calculado aqui es "el mismo" que el del host si su origen se aparta menos que esto (px)
## y su hora menos que PREDICTION_SAME_MS.
const PREDICTION_SAME_PX: float = 0.5
const PREDICTION_SAME_MS: int = 1
const NO_PLAYER: int = -1
const LAUNCH_SOUND: StringName = SfxLibrary.PISTOL_SHOT
const EXPLOSION_SOUND: StringName = SfxLibrary.HIT_HEAVY
const BOUNCE_SOUND: StringName = SfxLibrary.LAND
const BOUNCE_VOLUME_DB: float = -10.0
## Por debajo de esta velocidad (px/s) un rebote no suena.
const BOUNCE_SOUND_SPEED: float = 150.0
const SMALL_BLAST_RADIUS: float = 100.0
const SMALL_BLAST_VOLUME_DB: float = -8.0

## Peticiones de disparo enviadas por este proceso.
var launches_requested: int = 0
## Proyectiles, tramos, pegados y finales anunciados por el host que llegaron a este proceso, y
## cuantos de esos finales eran explosiones.
var fired_seen: int = 0
var bounces_seen: int = 0
var stuck_seen: int = 0
var ends_seen: int = 0
var explosions_seen: int = 0
## Eventos de proyectiles que no valian (bytes rotos, proyectil o tipo desconocidos).
var ignored_events: int = 0
## (Host) Golpes de explosion abiertos, y jugadores dentro del radio a los que no se abrio golpe
## (invencibles, fuera de PLAYING) o a los que tapaba el mundo.
var blast_hits_opened: int = 0
var blast_hits_refused: int = 0
var blast_victims_blocked: int = 0
## (Host) Cajas rompibles a las que una explosion quito aguante.
var crates_damaged: int = 0
## (No host) Tramos calculados aqui antes de que llegara el del host, cuantos coincidieron con el
## del host y cuantos hubo que corregir; y lo mas que se aparto uno calculado aqui del anunciado.
var predicted_legs: int = 0
var predictions_confirmed: int = 0
var predictions_corrected: int = 0
var prediction_error_max_px: float = 0.0
var prediction_error_max_ms: int = 0
## Lo que se anuncio, en texto y en orden (igual en todos los procesos):
##   disparos   "proyectil:tipo:Pjugador:municion"
##   tramos     "proyectil:indice:x:y:ms desde el disparo" (con "r" si rueda)
##   finales    "proyectil:motivo:x:y:ms desde el disparo"
##   pegados    "proyectil:Pjugador:ms desde el disparo:ms que dura"
var fired_log: PackedStringArray = PackedStringArray()
var bounce_log: PackedStringArray = PackedStringArray()
var end_log: PackedStringArray = PackedStringArray()
var stuck_log: PackedStringArray = PackedStringArray()
## (Host) A quien alcanzo cada explosion: "proyectil>Pjugador:distancia:decimas" (con ":x" si el
## golpe no se abrio).
var blast_log: PackedStringArray = PackedStringArray()
## Solo para pruebas: guarda donde se dibuja cada proyectil en cada frame para medir, cuando
## acaba, cuanto se aparto de la trayectoria que anuncio el host a la misma hora de red.
var trace_enabled: bool = false
## Lo medido con `trace_enabled` (px): cada muestra es un proyectil en un frame.
var path_errors: PackedFloat32Array = PackedFloat32Array()
## Lo mas lejos que estaba dibujado un proyectil de donde el host dijo que acabo (o que se pego),
## al llegar el aviso (px): lo que "se pasa" mientras viaja el aviso.
var end_overshoot_max_px: float = 0.0

var _weapons: WeaponAuthority = null
var _players: SpawnManager = null
var _combat: CombatAuthority = null
var _loader: LevelLoader = null
var _entities: Node2D = null
var _fx: ProjectileFx = null
var _projectiles: Dictionary[int, Projectile] = { }
var _next_id: int = 1
var _gravity: float = 980.0


## Crea el nodo. Hay que colgarlo de WeaponAuthority.
static func create(
	weapons: WeaponAuthority,
	players: SpawnManager,
	combat: CombatAuthority,
	loader: LevelLoader,
	entities: Node,
) -> ProjectileAuthority:
	var authority: ProjectileAuthority = ProjectileAuthority.new()
	authority.name = "ProjectileAuthority"
	authority._weapons = weapons
	authority._players = players
	authority._combat = combat
	authority._loader = loader
	authority._entities = entities as Node2D
	return authority


func _ready() -> void:
	_gravity = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	_fx = ProjectileFx.create()
	add_child(_fx)
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(delta: float) -> void:
	if _projectiles.is_empty():
		return
	var now_ms: int = NetManager.now_ms()
	var host: bool = NetManager.is_host()
	var space: PhysicsDirectSpaceState2D = _entities.get_world_2d().direct_space_state
	for projectile_id: int in get_projectile_ids():
		var projectile: Projectile = _projectiles.get(projectile_id)
		if projectile == null:
			continue
		if projectile.stuck != null:
			_step_stuck(projectile, now_ms, host, delta)
		else:
			_advance(projectile, now_ms, host, space)


func _process(_delta: float) -> void:
	var sprites: Array[ProjectileFx.Sprite] = []
	if _projectiles.is_empty():
		_fx.set_sprites(sprites)
		return
	var now_ms: int = NetManager.now_ms()
	var space: PhysicsDirectSpaceState2D = _entities.get_world_2d().direct_space_state
	for projectile_id: int in get_projectile_ids():
		var projectile: Projectile = _projectiles[projectile_id]
		_place(projectile, now_ms, space)
		if trace_enabled and projectile.stuck == null:
			projectile.trace_ms.append(mini(now_ms, projectile.end_ms))
			projectile.trace_points.append(projectile.drawn)
		var sprite: ProjectileFx.Sprite = ProjectileFx.Sprite.new()
		sprite.position = projectile.drawn
		sprite.direction = projectile.heading
		sprite.look = projectile.shell.look
		sprite.radius = projectile.shell.radius
		sprite.color = projectile.shell.color
		sprites.append(sprite)
	_fx.set_sprites(sprites)

# --- Consultas ---


## Numeros de los proyectiles que existen en este proceso, ordenados.
func get_projectile_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array(_projectiles.keys())
	ids.sort()
	return ids


func get_projectile_count() -> int:
	return _projectiles.size()


func has_projectile(projectile_id: int) -> bool:
	return _projectiles.has(projectile_id)


## Donde se esta dibujando ese proyectil en este proceso; Vector2.INF si no existe.
func get_drawn_position(projectile_id: int) -> Vector2:
	var projectile: Projectile = _projectiles.get(projectile_id)
	return projectile.drawn if projectile != null else Vector2.INF


## Tramos de la trayectoria de ese proyectil que conoce este proceso (0 si no existe).
func get_leg_count(projectile_id: int) -> int:
	var projectile: Projectile = _projectiles.get(projectile_id)
	return projectile.legs.size() if projectile != null else 0


## Jugador al que va pegado ese proyectil, o NO_PLAYER.
func get_carrier(projectile_id: int) -> int:
	var projectile: Projectile = _projectiles.get(projectile_id)
	if projectile == null or projectile.stuck == null:
		return NO_PLAYER
	return projectile.stuck.player_id


## Proyectiles pegados ahora mismo a ese jugador.
func get_stuck_count(player_id: int) -> int:
	var count: int = 0
	for projectile: Projectile in _projectiles.values():
		if projectile.stuck != null and projectile.stuck.player_id == player_id:
			count += 1
	return count


## El nodo que dibuja los proyectiles y las explosiones.
func get_fx() -> ProjectileFx:
	return _fx


## Lo medido con `trace_enabled`, en texto: "n=120 media=0.02 p95=0.10 max=1.31" (px).
func describe_path_error() -> String:
	if path_errors.is_empty():
		return "n=0"
	var sorted: PackedFloat32Array = path_errors.duplicate()
	sorted.sort()
	var total: float = 0.0
	for error: float in sorted:
		total += error
	var p95: float = sorted[mini(floori(sorted.size() * 0.95), sorted.size() - 1)]
	return "n=%d media=%.2f p95=%.2f max=%.2f" % [
		sorted.size(),
		total / sorted.size(),
		p95,
		sorted[-1],
	]


func get_path_error_max() -> float:
	var worst: float = 0.0
	for error: float in path_errors:
		worst = maxf(worst, error)
	return worst

# --- Lo que puede pedir el host ---


## (Host) Lanza un proyectil del arma de tipo `kind` sin que nadie lo dispare (pruebas, reglas):
## sale de `origin` con esa velocidad, a la hora de red de ahora. `owner_id`: a quien se le
## cuenta (o NO_PLAYER). Devuelve su numero, o 0 si no se pudo.
func host_launch(kind: int, owner_id: int, origin: Vector2, velocity: Vector2) -> int:
	var weapon: WeaponData = ContentDB.get_weapon(kind)
	var valid: bool = (
		NetManager.is_host() and weapon != null and weapon.projectile != null
		and origin.is_finite() and velocity.is_finite()
	)
	if not valid:
		return ProjectileMessages.NO_PROJECTILE
	var fired: ProjectileMessages.Fired = ProjectileMessages.Fired.new()
	fired.projectile_id = _take_id()
	fired.kind = weapon.id
	fired.player_id = owner_id
	fired.origin = origin
	fired.velocity = velocity
	fired.time_ms = NetManager.now_ms()
	NetManager.broadcast_event(
		Protocol.Event.PROJECTILE_FIRED,
		ProjectileMessages.encode_fired(fired),
	)
	return fired.projectile_id


## (Host) Hace explotar ahi mismo el proyectil de un arma de tipo `kind`, sin que haya volado
## (pruebas). Devuelve el numero con el que se anuncia, o 0 si no se pudo.
func host_explode_at(kind: int, owner_id: int, center: Vector2) -> int:
	var weapon: WeaponData = ContentDB.get_weapon(kind)
	var valid: bool = (
		NetManager.is_host() and weapon != null and weapon.projectile != null and center.is_finite()
	)
	if not valid:
		return ProjectileMessages.NO_PROJECTILE
	var projectile_id: int = _take_id()
	_host_broadcast_end(
		projectile_id,
		weapon,
		owner_id,
		ProjectileMessages.EndReason.FUSE,
		center,
		NetManager.now_ms(),
		Vector2.ZERO,
	)
	return projectile_id


## (Host) Quita todos los proyectiles, sin explosion.
func host_remove_all() -> void:
	if not NetManager.is_host():
		return
	for projectile_id: int in get_projectile_ids():
		var projectile: Projectile = _projectiles.get(projectile_id)
		if projectile != null:
			_host_end(
				projectile,
				ProjectileMessages.EndReason.REMOVED,
				projectile.drawn,
				NetManager.now_ms(),
				Vector2.ZERO,
			)

# --- El proceso del tirador ---


## Pide al host lanzar el proyectil del arma `weapon_id`, que lleva un jugador de este proceso,
## desde `origin` hacia `direction`. La respuesta llega como PROJECTILE_FIRED.
func request_launch(
	player_id: int,
	weapon_id: int,
	shot_seq: int,
	origin: Vector2,
	direction: Vector2,
) -> void:
	var launch: ProjectileMessages.Launch = ProjectileMessages.Launch.new()
	launch.player_id = player_id
	launch.life_id = _players.get_life_id(player_id)
	launch.weapon_id = weapon_id
	launch.shot_seq = shot_seq
	launch.origin = origin
	launch.direction = direction
	launches_requested += 1
	launch_requested.emit(player_id, shot_seq)
	NetManager.send_request(
		Protocol.Request.WEAPON_LAUNCH,
		ProjectileMessages.encode_launch_request(launch),
	)

# --- Host: la peticion de disparo ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.WEAPON_LAUNCH:
		return
	var launch: ProjectileMessages.Launch = ProjectileMessages.decode_launch_request(data)
	# WeaponAuthority valida, cuenta el descarte si no vale y dice la municion que queda.
	var ammo: int = _weapons.host_accept_launch(sender, launch)
	if ammo < 0:
		return
	var weapon: WeaponData = _weapons.get_weapon_data(launch.weapon_id)
	var fired: ProjectileMessages.Fired = ProjectileMessages.Fired.new()
	fired.projectile_id = _take_id()
	fired.weapon_id = launch.weapon_id
	fired.kind = weapon.id
	fired.player_id = launch.player_id
	fired.shot_seq = launch.shot_seq
	fired.ammo = ammo
	fired.origin = launch.origin
	fired.velocity = launch.direction.normalized() * weapon.projectile.speed
	fired.time_ms = NetManager.now_ms()
	NetManager.broadcast_event(
		Protocol.Event.PROJECTILE_FIRED,
		ProjectileMessages.encode_fired(fired),
	)


func _take_id() -> int:
	var projectile_id: int = _next_id
	_next_id = _next_id % ProjectileMessages.MAX_PROJECTILE_ID + 1
	return projectile_id

# --- Todos: el vuelo ---


## Da los pasos de la trayectoria que ya han vencido a la hora de red `now_ms`.
func _advance(
	projectile: Projectile,
	now_ms: int,
	host: bool,
	space: PhysicsDirectSpaceState2D,
) -> void:
	if projectile.frozen:
		# (No host) Aqui ya choco: espera a lo que diga el host.
		if now_ms - projectile.frozen_since_ms <= PREDICTION_WAIT_MS:
			return
		projectile.frozen = false
		projectile.predicting = false
	var limit_ms: int = mini(now_ms, projectile.end_ms)
	for guard: int in MAX_STEPS_PER_TICK:
		var leg: ProjectilePath.Leg = projectile.legs[-1]
		var due: int = ProjectilePath.get_steps_due(leg, limit_ms)
		if projectile.steps_done >= due:
			break
		if not host and not projectile.predicting:
			projectile.steps_done = due
			break
		var step: ProjectilePath.Step = ProjectilePath.advance_step(
			space,
			leg,
			projectile.steps_done,
			projectile.shell,
			_gravity,
		)
		if host:
			if _host_step(projectile, leg, step, space):
				return
		elif _mirror_step(projectile, step, now_ms):
			return
	if now_ms < projectile.end_ms or projectile.stuck != null:
		return
	# Se le acabo la mecha: explota donde esta a esa hora (sin atravesar nada en el ultimo trozo).
	var last: ProjectilePath.Leg = projectile.legs[-1]
	var from: Vector2 = ProjectilePath.get_position(
		last,
		ProjectilePath.get_step_seconds(projectile.steps_done),
	)
	var at: Vector2 = ProjectilePath.get_position_at_ms(last, projectile.end_ms)
	var contact: ProjectilePath.Contact = ProjectilePath.cast_world(
		space,
		from,
		at,
		projectile.shell.radius,
	)
	if contact != null:
		at = contact.center
	if host:
		_host_end(
			projectile,
			ProjectileMessages.EndReason.FUSE,
			at,
			projectile.end_ms,
			ProjectilePath.get_velocity(last, (projectile.end_ms - last.start_ms) / 1000.0),
		)
	else:
		_freeze(projectile, at, now_ms)


## (Host) Lo que pasa en un paso: tocar a un jugador, tocar el mundo o salirse del nivel. Devuelve
## verdadero si el proyectil ya no vuela (acabo o se pego).
func _host_step(
	projectile: Projectile,
	leg: ProjectilePath.Leg,
	step: ProjectilePath.Step,
	space: PhysicsDirectSpaceState2D,
) -> bool:
	var shell: ProjectileData = projectile.shell
	var travel: Vector2 = step.to - step.from
	# Que parte del paso llega a recorrer (entero, o hasta donde toco el mundo).
	var reach: float = step.contact.fraction if step.contact != null else 1.0
	if shell.hits_players:
		var touch: ProjectilePath.PlayerContact = ProjectilePath.cast_players(
			space,
			step.from,
			step.to,
			_get_owner_rids(projectile),
		)
		if touch != null:
			var seconds: float = (
				(float(projectile.steps_done) + touch.fraction * reach)
				/ ProjectilePath.STEPS_PER_SECOND
			)
			var touch_ms: int = leg.start_ms + floori(seconds * 1000.0)
			if shell.contact == ProjectileData.Contact.STICK:
				_host_stick(projectile, touch.hurtbox, touch.point, travel, touch_ms)
			else:
				_host_end(
					projectile,
					ProjectileMessages.EndReason.PLAYER,
					touch.point,
					touch_ms,
					travel,
				)
			return true
	if step.contact != null and shell.contact == ProjectileData.Contact.EXPLODE:
		_host_end(
			projectile,
			ProjectileMessages.EndReason.WORLD,
			step.contact.point + step.contact.normal * shell.radius,
			step.contact_ms,
			travel,
		)
		return true
	if step.contact != null and shell.contact == ProjectileData.Contact.STICK:
		_host_stick(projectile, null, step.contact.center, travel, step.contact_ms)
		return true
	if step.next != null and projectile.legs.size() < ProjectilePath.MAX_LEGS:
		var bounce: ProjectileMessages.Bounce = ProjectileMessages.Bounce.new()
		bounce.projectile_id = projectile.id
		bounce.index = projectile.legs.size()
		bounce.resting = step.next.resting
		bounce.origin = step.next.origin
		bounce.velocity = step.next.velocity
		bounce.time_ms = step.next.start_ms
		# Al aplicarlo (aqui mismo) el proyectil pasa al tramo nuevo.
		NetManager.broadcast_event(
			Protocol.Event.PROJECTILE_BOUNCE,
			ProjectileMessages.encode_bounce(bounce),
		)
		return false
	projectile.steps_done += 1
	var level: Level = _loader.get_level() if _loader != null else null
	if level != null and not level.blast_rect.has_point(step.to):
		_host_end(
			projectile,
			ProjectileMessages.EndReason.OUT_OF_BOUNDS,
			step.to,
			NetManager.now_ms(),
			travel,
		)
		return true
	return false


## (No host) El mismo paso, calculado aqui por adelantado. Devuelve verdadero si el proyectil se
## queda quieto esperando al host.
func _mirror_step(projectile: Projectile, step: ProjectilePath.Step, now_ms: int) -> bool:
	if step.contact != null and projectile.shell.contact != ProjectileData.Contact.BOUNCE:
		_freeze(projectile, step.to, now_ms)
		return true
	if step.next != null and projectile.legs.size() < ProjectilePath.MAX_LEGS:
		projectile.legs.append(step.next)
		projectile.steps_done = 0
		predicted_legs += 1
		return false
	projectile.steps_done += 1
	return false


func _freeze(projectile: Projectile, at: Vector2, now_ms: int) -> void:
	projectile.frozen = true
	projectile.frozen_at = at
	projectile.frozen_since_ms = now_ms


## Los hurtbox de quien disparo: su propio proyectil no le toca (la explosion si).
func _get_owner_rids(projectile: Projectile) -> Array[RID]:
	var node: Node2D = _players.get_player_node(projectile.owner_id)
	if node == null:
		var none: Array[RID] = []
		return none
	return Hitscan.get_hurtbox_rids(node)


## Donde se dibuja el proyectil a la hora de red `now_ms`: en su trayectoria, sin pasar de lo que
## este proceso ya ha comprobado contra el mundo mas el trozo que cabe hasta ahora.
func _place(projectile: Projectile, now_ms: int, space: PhysicsDirectSpaceState2D) -> void:
	if projectile.stuck != null:
		projectile.drawn = _get_stuck_position(projectile)
		projectile.heading = projectile.stuck.direction
		return
	if projectile.frozen:
		projectile.drawn = projectile.frozen_at
		return
	var leg: ProjectilePath.Leg = projectile.legs[-1]
	var shown_ms: int = clampi(now_ms, leg.start_ms, projectile.end_ms)
	var at: Vector2 = ProjectilePath.get_position_at_ms(leg, shown_ms)
	var checked: Vector2 = ProjectilePath.get_position(
		leg,
		ProjectilePath.get_step_seconds(projectile.steps_done),
	)
	if projectile.predicting or NetManager.is_host():
		var contact: ProjectilePath.Contact = ProjectilePath.cast_world(
			space,
			checked,
			at,
			projectile.shell.radius,
		)
		if contact != null:
			at = contact.center
	projectile.drawn = at
	var speed: Vector2 = ProjectilePath.get_velocity(leg, (shown_ms - leg.start_ms) / 1000.0)
	if speed.length_squared() > 1.0:
		projectile.heading = speed.normalized()

# --- Host: pegarse, acabar y explotar ---


## (Host) Anuncia que el proyectil se queda pegado: a un jugador (`hurtbox`) o, con null, al mundo.
func _host_stick(
	projectile: Projectile,
	hurtbox: Hurtbox,
	at: Vector2,
	travel: Vector2,
	time_ms: int,
) -> void:
	var stuck: ProjectileMessages.Stuck = ProjectileMessages.Stuck.new()
	stuck.projectile_id = projectile.id
	if hurtbox != null:
		stuck.player_id = hurtbox.player_id
		stuck.life_id = hurtbox.life_id
	stuck.position = at
	stuck.direction = travel.normalized() if travel.length_squared() > 0.0001 else Vector2.UP
	stuck.time_ms = time_ms
	stuck.until_ms = time_ms + projectile.shell.get_push_ms()
	NetManager.broadcast_event(
		Protocol.Event.PROJECTILE_STUCK,
		ProjectileMessages.encode_stuck(stuck),
	)


## Un tick de un proyectil pegado: empuja a quien lo lleva (si lo simula este proceso) y, en el
## host, explota a su hora o desaparece con su jugador.
func _step_stuck(projectile: Projectile, now_ms: int, host: bool, delta: float) -> void:
	var stuck: ProjectileMessages.Stuck = projectile.stuck
	var carried: bool = stuck.player_id != NO_PLAYER
	var alive: bool = carried and _players.get_life_id(stuck.player_id) == stuck.life_id
	if alive and now_ms < stuck.until_ms:
		var stickman: Stickman = _players.get_stickman(stuck.player_id)
		if stickman != null:
			var push: Vector2 = stuck.direction * (projectile.shell.push_acceleration * delta)
			for segment: Segment in stickman.segments:
				segment.linear_velocity += push
	if not host:
		return
	if carried and not alive:
		_host_end(
			projectile,
			ProjectileMessages.EndReason.CARRIER_GONE,
			projectile.drawn,
			now_ms,
			Vector2.ZERO,
		)
	elif now_ms >= stuck.until_ms:
		_host_end(
			projectile,
			ProjectileMessages.EndReason.STUCK_TIMEOUT,
			_get_stuck_position(projectile),
			stuck.until_ms,
			stuck.direction,
		)


## Donde esta ahora un proyectil pegado: donde se clavo o, si va en un jugador, a la misma
## distancia de su centro que cuando se le pego.
func _get_stuck_position(projectile: Projectile) -> Vector2:
	var stuck: ProjectileMessages.Stuck = projectile.stuck
	if stuck.player_id == NO_PLAYER or _players.get_player_node(stuck.player_id) == null:
		return stuck.position
	return _players.get_player_center(stuck.player_id) + projectile.stuck_offset


## (Host) Acaba con un proyectil y, si el motivo es de los que explotan, lo hace explotar ahi.
func _host_end(
	projectile: Projectile,
	reason: int,
	at: Vector2,
	time_ms: int,
	travel: Vector2,
) -> void:
	_host_broadcast_end(
		projectile.id,
		projectile.data,
		projectile.owner_id,
		reason,
		at,
		time_ms,
		travel,
	)


func _host_broadcast_end(
	projectile_id: int,
	weapon: WeaponData,
	owner_id: int,
	reason: int,
	at: Vector2,
	time_ms: int,
	travel: Vector2,
) -> void:
	var end: ProjectileMessages.End = ProjectileMessages.End.new()
	end.projectile_id = projectile_id
	end.kind = weapon.id
	end.reason = reason
	end.position = at
	end.time_ms = time_ms
	NetManager.broadcast_event(Protocol.Event.PROJECTILE_END, ProjectileMessages.encode_end(end))
	if ProjectileMessages.is_explosion(reason):
		_host_detonate(projectile_id, weapon, owner_id, at, travel)


## (Host) La explosion: un golpe por cada jugador dentro del radio y a la vista, y las cajas.
func _host_detonate(
	projectile_id: int,
	weapon: WeaponData,
	owner_id: int,
	center: Vector2,
	travel: Vector2,
) -> void:
	var space: PhysicsDirectSpaceState2D = _entities.get_world_2d().direct_space_state
	var spawned: PackedInt32Array = _players.get_spawned_ids()
	spawned.sort()
	for player_id: int in spawned:
		var points: PackedVector2Array = Explosion.get_body_points(
			HeldWeapon.get_pose_of(_players.get_player_node(player_id)),
		)
		if points.is_empty():
			continue
		var point: Vector2 = Explosion.find_nearest_visible(space, center, points)
		if not point.is_finite():
			var hidden: Vector2 = Explosion.find_nearest_visible(null, center, points)
			if Explosion.resolve(weapon, center, hidden, travel).reaches:
				blast_victims_blocked += 1
			continue
		var blast: Explosion.Blast = Explosion.resolve(weapon, center, point, travel)
		if not blast.reaches:
			continue
		var spec: CombatAuthority.HitSpec = CombatAuthority.HitSpec.new()
		# A quien disparo se le abre sin atacante (host_open_hit no abre golpes a uno mismo).
		spec.attacker_id = NO_PLAYER if player_id == owner_id else owner_id
		spec.victim_id = player_id
		spec.victim_life = _players.get_life_id(player_id)
		spec.source = Protocol.HitSource.EXPLOSION
		spec.source_id = weapon.id
		spec.seq = projectile_id
		spec.facing = blast.facing
		spec.hit_position = center
		spec.damage = blast.damage
		spec.base_knockback = blast.base_knockback
		spec.knockback_growth = blast.knockback_growth
		spec.angle_degrees = blast.angle_degrees
		var hit_id: int = _combat.host_open_hit(spec)
		if hit_id > 0:
			blast_hits_opened += 1
		else:
			blast_hits_refused += 1
		blast_log.append(
			"%d>P%d:%d:%d%s"
			% [
				projectile_id,
				player_id,
				roundi(blast.distance),
				blast.damage_tenths,
				"" if hit_id > 0 else ":x",
			],
		)
		explosion_reached.emit(
			projectile_id,
			player_id,
			blast.distance,
			blast.damage_tenths,
			hit_id,
		)
	_host_damage_crates(weapon, owner_id, center)


## (Host) Las cajas rompibles dentro del radio pierden aguante, con el evento de siempre.
func _host_damage_crates(weapon: WeaponData, owner_id: int, center: Vector2) -> void:
	var shell: ProjectileData = weapon.projectile
	var traps: TrapAuthority = get_node_or_null("../../TrapAuthority") as TrapAuthority
	if traps == null or traps.get_crates() == null or shell.crate_damage <= 0.0:
		return
	if MatchState.phase != MatchState.Phase.PLAYING:
		return
	for crate: TrapCrate in traps.get_crates().get_crates():
		if crate.is_broken() or Level.get_point_gap(center, crate.zone) > shell.blast_radius:
			continue
		crates_damaged += 1
		NetManager.broadcast_event(
			Protocol.Event.TRAP_STATE,
			CrateAuthority.encode_state(
				crate.trap_id,
				crate.get_toughness_after(shell.crate_damage),
				owner_id,
			),
		)

# --- Todos: eventos del host ---


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	match kind:
		Protocol.Event.PROJECTILE_FIRED:
			_apply_fired(ProjectileMessages.decode_fired(data))
		Protocol.Event.PROJECTILE_BOUNCE:
			_apply_bounce(ProjectileMessages.decode_bounce(data))
		Protocol.Event.PROJECTILE_STUCK:
			_apply_stuck(ProjectileMessages.decode_stuck(data))
		Protocol.Event.PROJECTILE_END:
			_apply_end(ProjectileMessages.decode_end(data))


func _apply_fired(fired: ProjectileMessages.Fired) -> void:
	var weapon: WeaponData = ContentDB.get_weapon(fired.kind) if fired.valid else null
	if weapon == null or weapon.projectile == null or _projectiles.has(fired.projectile_id):
		ignored_events += 1
		return
	var projectile: Projectile = Projectile.new()
	projectile.id = fired.projectile_id
	projectile.data = weapon
	projectile.shell = weapon.projectile
	projectile.owner_id = fired.player_id
	projectile.fired_ms = fired.time_ms
	projectile.end_ms = fired.time_ms + weapon.projectile.get_fuse_ms()
	projectile.legs.append(
		ProjectilePath.make_leg(
			fired.origin,
			fired.velocity,
			weapon.projectile.get_gravity(_gravity),
			fired.time_ms,
		),
	)
	projectile.drawn = fired.origin
	if fired.velocity.length_squared() > 1.0:
		projectile.heading = fired.velocity.normalized()
	_projectiles[fired.projectile_id] = projectile
	if fired.weapon_id != WeaponMessages.NO_WEAPON:
		_weapons.apply_launch_ammo(fired.weapon_id, fired.ammo)
	fired_seen += 1
	fired_log.append(
		"%d:%d:P%d:%d" % [fired.projectile_id, fired.kind, fired.player_id, fired.ammo]
	)
	_play_sound(LAUNCH_SOUND, fired.origin.x)
	projectile_fired.emit(fired)


func _apply_bounce(bounce: ProjectileMessages.Bounce) -> void:
	var projectile: Projectile = _projectiles.get(bounce.projectile_id) if bounce.valid else null
	if projectile == null or bounce.index > projectile.legs.size() or projectile.stuck != null:
		ignored_events += 1
		return
	var leg: ProjectilePath.Leg = ProjectilePath.make_leg(
		bounce.origin,
		bounce.velocity,
		projectile.shell.get_gravity(_gravity),
		bounce.time_ms,
		bounce.resting,
	)
	if bounce.index < projectile.legs.size():
		# Este proceso ya lo habia calculado: se mide cuanto se aparto y manda el del host.
		var mine: ProjectilePath.Leg = projectile.legs[bounce.index]
		var error_px: float = mine.origin.distance_to(leg.origin)
		var error_ms: int = absi(mine.start_ms - leg.start_ms)
		prediction_error_max_px = maxf(prediction_error_max_px, error_px)
		prediction_error_max_ms = maxi(prediction_error_max_ms, error_ms)
		var same: bool = (
			error_px <= PREDICTION_SAME_PX and error_ms <= PREDICTION_SAME_MS
			and mine.resting == leg.resting
			and mine.velocity.distance_to(leg.velocity) <= PREDICTION_SAME_PX
		)
		if same:
			predictions_confirmed += 1
		else:
			predictions_corrected += 1
			projectile.legs.resize(bounce.index)
			projectile.legs.append(leg)
			projectile.steps_done = 0
			projectile.frozen = false
	else:
		projectile.legs.append(leg)
		projectile.steps_done = 0
		projectile.frozen = false
	projectile.confirmed = bounce.index + 1
	bounces_seen += 1
	bounce_log.append(
		"%d:%d%s:%.1f:%.1f:%d"
		% [
			bounce.projectile_id,
			bounce.index,
			"r" if bounce.resting else "",
			bounce.origin.x,
			bounce.origin.y,
			bounce.time_ms - projectile.fired_ms,
		],
	)
	if bounce.velocity.length() >= BOUNCE_SOUND_SPEED:
		_play_sound(BOUNCE_SOUND, bounce.origin.x, BOUNCE_VOLUME_DB)
	projectile_bounced.emit(bounce)


func _apply_stuck(stuck: ProjectileMessages.Stuck) -> void:
	var projectile: Projectile = _projectiles.get(stuck.projectile_id) if stuck.valid else null
	if projectile == null or projectile.stuck != null:
		ignored_events += 1
		return
	# Lo que "se paso" este proceso mientras viajaba el aviso, y hasta cuando cuenta su trayectoria.
	_place(projectile, NetManager.now_ms(), _entities.get_world_2d().direct_space_state)
	end_overshoot_max_px = maxf(end_overshoot_max_px, projectile.drawn.distance_to(stuck.position))
	projectile.flight_end_ms = stuck.time_ms
	projectile.stuck = stuck
	projectile.frozen = false
	projectile.end_ms = stuck.until_ms
	if stuck.player_id != NO_PLAYER and _players.get_player_node(stuck.player_id) != null:
		projectile.stuck_offset = stuck.position - _players.get_player_center(stuck.player_id)
	projectile.drawn = stuck.position
	stuck_seen += 1
	stuck_log.append(
		"%d:P%d:%d:%d"
		% [
			stuck.projectile_id,
			stuck.player_id,
			stuck.time_ms - projectile.fired_ms,
			stuck.until_ms - stuck.time_ms,
		],
	)
	projectile_stuck.emit(stuck)


func _apply_end(end: ProjectileMessages.End) -> void:
	var weapon: WeaponData = ContentDB.get_weapon(end.kind) if end.valid else null
	if weapon == null or weapon.projectile == null:
		ignored_events += 1
		return
	var fired_ms: int = end.time_ms
	var projectile: Projectile = _projectiles.get(end.projectile_id)
	if projectile != null:
		fired_ms = projectile.fired_ms
		_measure(projectile, end)
		_projectiles.erase(end.projectile_id)
	ends_seen += 1
	end_log.append(
		"%d:%d:%.1f:%.1f:%d"
		% [end.projectile_id, end.reason, end.position.x, end.position.y, end.time_ms - fired_ms],
	)
	if ProjectileMessages.is_explosion(end.reason):
		explosions_seen += 1
		var radius: float = weapon.projectile.blast_radius
		_fx.show_explosion(end.position, radius)
		var volume: float = SMALL_BLAST_VOLUME_DB if radius < SMALL_BLAST_RADIUS else 0.0
		_play_sound(EXPLOSION_SOUND, end.position.x, volume)
	projectile_ended.emit(end)


## Lo que se aparto lo dibujado de la trayectoria que el host anuncio (ver `trace_enabled`).
func _measure(projectile: Projectile, end: ProjectileMessages.End) -> void:
	if projectile.stuck == null:
		end_overshoot_max_px = maxf(
			end_overshoot_max_px,
			projectile.drawn.distance_to(end.position),
		)
	if not trace_enabled:
		return
	# Solo cuentan los tramos que el host llego a anunciar.
	var chain: Array[ProjectilePath.Leg] = []
	for index: int in mini(projectile.confirmed, projectile.legs.size()):
		chain.append(projectile.legs[index])
	# Hasta que acabo de volar: su final o, si se pego, la hora a la que el host dice que se pego.
	var until_ms: int = end.time_ms
	if projectile.flight_end_ms >= 0:
		until_ms = mini(until_ms, projectile.flight_end_ms)
	for index: int in projectile.trace_ms.size():
		var time_ms: int = projectile.trace_ms[index]
		if time_ms > until_ms:
			break
		var truth: Vector2 = ProjectilePath.get_chain_position(chain, time_ms)
		path_errors.append(truth.distance_to(projectile.trace_points[index]))


func _play_sound(sound: StringName, world_x: float, volume_db: float = 0.0) -> void:
	var sfx: SfxPlayer = get_node_or_null("../../SfxPlayer") as SfxPlayer
	if sfx != null:
		sfx.play(sound, world_x, volume_db)

# --- Limpieza ---


## Quita todos los proyectiles de este proceso, sin eventos (cada proceso lo hace por su cuenta).
func _clear() -> void:
	_projectiles.clear()
	if _fx != null:
		_fx.clear()


## Al cargar una ronda y al volver al lobby el mundo se vacia.
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_clear()


func _on_session_changed(_what: Variant) -> void:
	_clear()
	_next_id = 1
	launches_requested = 0
	fired_seen = 0
	bounces_seen = 0
	stuck_seen = 0
	ends_seen = 0
	explosions_seen = 0
	ignored_events = 0
	blast_hits_opened = 0
	blast_hits_refused = 0
	blast_victims_blocked = 0
	crates_damaged = 0
	predicted_legs = 0
	predictions_confirmed = 0
	predictions_corrected = 0
	prediction_error_max_px = 0.0
	prediction_error_max_ms = 0
	end_overshoot_max_px = 0.0
	fired_log.clear()
	bounce_log.clear()
	end_log.clear()
	stuck_log.clear()
	blast_log.clear()
	path_errors.clear()


## Lo que este proceso sabe de un proyectil.
class Projectile:
	extends RefCounted

	var id: int = 0
	## El arma que lo dispara (su tipo) y los numeros de su proyectil.
	var data: WeaponData = null
	var shell: ProjectileData = null
	## Quien lo disparo, o NO_PLAYER.
	var owner_id: int = NO_PLAYER
	## Hora de red a la que salio y a la que explota por su cuenta.
	var fired_ms: int = 0
	var end_ms: int = 0
	## Su trayectoria: los tramos que conoce este proceso. Los `confirmed` primeros los anuncio el
	## host; los demas se calcularon aqui por adelantado.
	var legs: Array[ProjectilePath.Leg] = []
	var confirmed: int = 1
	## Pasos del ultimo tramo que este proceso ya ha dado.
	var steps_done: int = 0
	## (No host) Este proceso calcula sus choques por adelantado.
	var predicting: bool = true
	## (No host) Aqui ya choco con algo que lo hace explotar o pegarse: espera quieto al host.
	var frozen: bool = false
	var frozen_at: Vector2 = Vector2.ZERO
	var frozen_since_ms: int = 0
	## Si esta pegado: a que y hasta cuando; y a que distancia del centro de su jugador.
	var stuck: ProjectileMessages.Stuck = null
	var stuck_offset: Vector2 = Vector2.ZERO
	## Hora de red a la que dejo de volar por pegarse (-1 = no se ha pegado).
	var flight_end_ms: int = -1
	## Donde se dibuja y hacia donde mira.
	var drawn: Vector2 = Vector2.ZERO
	var heading: Vector2 = Vector2.RIGHT
	## (Pruebas) Hora de red y sitio de cada frame en que se dibujo.
	var trace_ms: PackedInt64Array = PackedInt64Array()
	var trace_points: PackedVector2Array = PackedVector2Array()
