class_name Balance
extends RefCounted
## Mantiene al stickman de pie con fuerzas externas "trampa", como hace Stick Fight: no se equilibra
## con torques realistas en los tobillos, sino que una fuerza sostiene el torso a su altura mientras
## haya suelo debajo. Tambien frena o empuja en horizontal hacia la velocidad pedida.
## Todo se multiplica por la fuerza de "mantenerse derecho" (la de los musculos en espacio mundo): con 0
## (aturdido por un lanzamiento, KO) el stickman se desploma.
##
## Todo va en el SISTEMA DE REFERENCIA DEL SUELO QUE PISA: si es una pieza del nivel que se mueve
## (MechSurface: plataforma movil o giratoria, ascensor, cinta), "quieto" es quieto respecto a ella.
## El freno horizontal persigue la velocidad del suelo mas la pedida, el amortiguador del sosten mide
## la velocidad vertical respecto al suelo, el ancla de reposo viaja con el suelo y lo que el suelo
## acelera se le suma al cuerpo. Sobre el suelo fijo de siempre nada cambia (velocidad del suelo 0).
## En un suelo muy inclinado (una plataforma giratoria) el freno se suelta y el cuerpo resbala
## cuesta abajo.

## Cuerpos que reciben la fuerza de sosten, repartida segun su masa.
const LIFT_SEGMENTS: Array[int] = [Segment.Id.HIP, Segment.Id.CHEST, Segment.Id.HEAD]
## Cuerpos que reciben la fuerza horizontal.
const DRIVE_SEGMENTS: Array[int] = [Segment.Id.HIP, Segment.Id.CHEST]
const NO_GROUND: float = INF
const ONEWAY_MATCH_TOLERANCE: float = 2.0
## Inclinacion del suelo (grados) a la que el cuerpo empieza a resbalar y a la que ya no se agarra
## nada: entre las dos, el freno se va soltando y la cuesta empuja.
const SLIDE_START_DEGREES: float = 28.0
const SLIDE_FULL_DEGREES: float = 46.0
## Tope de lo que se le suma al cuerpo por la aceleracion del suelo (px/s^2): una plataforma que
## se recoloca de golpe no lo lanza.
const MAX_GROUND_ACCELERATION: float = 2400.0

## Blandura de este tick (0 = normal, 1 = recien golpeado): afloja el freno horizontal de quien esta
## quieto (`soft_brake_scale`), para que un golpe lo haga ceder y volver en vez de clavarlo en el sitio.
var softness: float = 0.0
## Fuerza del control de velocidad horizontal en este tick. Negativa = la misma que la de sosten
## (`strength` de apply).
var brake_strength: float = -1.0
## Tope extra (px/s^2) del control de velocidad horizontal en este tick.
var drive_limit: float = INF
## Lo que sube (+) o baja (-) en este tick la altura a la que se sostiene la cadera (px): la
## respiracion y el aplastamiento al aterrizar de PoseMotion. La deteccion de suelo no lo usa.
var height_offset: float = 0.0

var _config: StickmanConfig = null
var _segments: Array[Segment] = []
var _total_mass: float = 0.0
var _gravity: float = 980.0
var _query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
var _grounded: bool = false
var _ground_distance: float = NO_GROUND
var _oneway_distance: float = NO_GROUND
## Donde se quedo parado (x del centro de masas), o NAN si no esta parado: ver _update_anchor.
var _anchor_x: float = NAN
var _anchor_skip_frame: int = -1
## Ticks que faltan para poder volver a echar el ancla tras soltarla (release_anchor).
var _anchor_wait: int = 0
## El suelo que pisa, si es una pieza que se mueve (null sobre suelo fijo o en el aire), a que
## velocidad va bajo la cadera (px/s), cuanto acelera (px/s^2) y cuanto se inclina (rad; positivo =
## cuesta abajo hacia la derecha).
var _surface: MechSurface = null
var _ground_velocity: Vector2 = Vector2.ZERO
var _ground_acceleration: Vector2 = Vector2.ZERO
var _ground_tilt: float = 0.0


func setup(config: StickmanConfig, segments: Array[Segment]) -> void:
	_config = config
	_segments = segments
	_total_mass = config.get_total_mass()
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	_gravity = gravity
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = config.ground_cast_radius
	_query.shape = circle
	_query.motion = Vector2(0.0, config.ground_cast_length)
	_query.collide_with_areas = false
	_query.collide_with_bodies = true


## Plataformas atravesables que ahora mismo NO son solidas para este stickman (sus cuerpos tienen
## una excepcion de colision con ellas): los barridos que miden el suelo las ignoran, igual que el
## cuerpo. Lo pone Stickman cada vez que cambia el estado de alguna.
func set_excluded(bodies: Array[RID]) -> void:
	_query.exclude = bodies


## Un tick de equilibrio. `target_speed_x`: velocidad horizontal pedida (px/s); 0 = quedarse quieto.
func apply(strength: float, target_speed_x: float) -> void:
	var hip: Segment = _segments[Segment.Id.HIP]
	_ground_distance = _measure(hip, hip.collision_mask, _config.ground_cast_length)
	_oneway_distance = _measure(hip, Layers.WORLD_ONEWAY, _config.oneway_probe_length)
	_grounded = update_grounded(_config, _grounded, _ground_distance)
	_update_ground_frame(hip)
	if strength <= 0.0:
		_anchor_x = NAN
		return
	var drive_strength: float = brake_strength if brake_strength >= 0.0 else strength
	if not _grounded:
		_anchor_x = NAN
		# En el aire solo se dirige si el jugador lo pide: sin entrada se conserva la inercia.
		if target_speed_x != 0.0:
			var steer: float = clampf(
				(target_speed_x - hip.linear_velocity.x) * _config.move_gain,
				-_config.move_accel_air,
				_config.move_accel_air,
			)
			_apply_shared(DRIVE_SEGMENTS, Vector2(_total_mass * steer * drive_strength, 0.0))
		return

	var lift: float = compute_lift(
		_config,
		_total_mass,
		_gravity,
		_ground_distance,
		_ground_velocity.y - hip.linear_velocity.y,
		height_offset,
	)
	# Lo que el suelo acelera hacia arriba o hacia abajo (un ascensor), el sosten lo acompana.
	if _ground_acceleration.y != 0.0:
		lift = clampf(
			lift - _total_mass * _ground_acceleration.y,
			0.0,
			_config.stand_max_weights * _total_mass * _gravity,
		)
	_apply_shared(LIFT_SEGMENTS, Vector2(0.0, -lift * strength))

	var acceleration: float = compute_drive(
		_config,
		_ground_velocity.x + target_speed_x,
		hip.linear_velocity.x,
	)
	acceleration = clampf(acceleration, -drive_limit, drive_limit)
	var grip: float = 1.0 - compute_slide(_ground_tilt)
	if target_speed_x == 0.0 and grip >= 1.0:
		acceleration += _update_anchor()
		# Solo el freno: en cuanto el jugador pide moverse, el empuje es el de siempre.
		acceleration *= lerpf(1.0, _config.soft_brake_scale, clampf(softness, 0.0, 1.0))
	else:
		_anchor_x = NAN
	if _surface != null:
		# Sobre una pieza que se mueve: el agarre que queda en cuesta, lo que el suelo acelera y lo
		# que tira la pendiente.
		acceleration = (
			(acceleration + _ground_acceleration.x) * grip
			+ compute_slope_pull(_gravity, _ground_tilt)
		)
	_apply_shared(DRIVE_SEGMENTS, Vector2(_total_mass * acceleration * drive_strength, 0.0))


func is_grounded() -> bool:
	return _grounded


## Velocidad (px/s) del suelo que pisa, bajo la cadera: (0, 0) en el aire y sobre suelo fijo.
func get_ground_velocity() -> Vector2:
	return _ground_velocity


## Inclinacion (rad) del suelo que pisa; positiva = cuesta abajo hacia la derecha. 0 en suelo fijo.
func get_ground_tilt() -> float:
	return _ground_tilt


## Pieza movil del nivel sobre la que esta de pie, o null.
func get_surface() -> MechSurface:
	return _surface if is_instance_valid(_surface) else null


## Distancia (px) de la cadera a la plataforma atravesable mas cercana que tiene debajo y que es
## solida para el stickman (las que esta atravesando no cuentan); INF si no hay ninguna al alcance.
func get_oneway_distance() -> float:
	return _oneway_distance


## Suelta el ancla de reposo; no se vuelve a echar hasta pasados `idle_anchor_delay_ticks` ticks de
## reposo, y nunca en este mismo tick. La llama Stickman al teletransportarse (si no, el ancla
## tiraria de el hacia donde estaba; y un teletransporte no mueve los nodos hasta el paso de fisica
## de ese tick) y mientras ataca (un golpe adelanta y atrasa el cuerpo unos px: con el ancla echada
## se quedaba meciendose y el golpe siguiente salia de otro sitio; medido en `punch`).
func release_anchor() -> void:
	_anchor_x = NAN
	_anchor_wait = _config.idle_anchor_delay_ticks
	_anchor_skip_frame = Engine.get_physics_frames()


## Verdadero si el suelo sobre el que esta de pie es una plataforma atravesable.
func is_on_oneway() -> bool:
	return _grounded and _oneway_distance <= _ground_distance + ONEWAY_MATCH_TOLERANCE


## Distancia (px) de la cadera al suelo que tiene debajo, o INF si no hay suelo al alcance.
func get_ground_distance() -> float:
	return _ground_distance


## Fuerza de sosten hacia arriba: compensa casi todo el peso y un resorte-amortiguador corrige la altura.
## Nunca tira hacia abajo y tiene tope. `height_offset`: px que se suman a `stand_height` en este
## tick (negativo = sostenerla mas abajo).
static func compute_lift(
	config: StickmanConfig,
	total_mass: float,
	gravity: float,
	height: float,
	upward_speed: float,
	height_offset: float = 0.0,
) -> float:
	var ws: float = TAU * config.stand_freq_hz
	var acceleration: float = config.stand_weight_support * gravity
	# Con la cadera muy por debajo de su altura (tumbado) el resorte solo ve `stand_max_rise_error`:
	# el cuerpo sube a velocidad limitada en vez de salir despedido.
	var missing: float = config.stand_height + height_offset - height
	acceleration += ws * ws * minf(missing, config.stand_max_rise_error)
	acceleration -= 2.0 * config.stand_zeta * ws * upward_speed
	return clampf(total_mass * acceleration, 0.0, config.stand_max_weights * total_mass * gravity)


## Cuanto resbala (0 = se agarra, 1 = nada lo sujeta) un cuerpo sobre un suelo inclinado `tilt` rad.
static func compute_slide(tilt: float) -> float:
	return smoothstep(deg_to_rad(SLIDE_START_DEGREES), deg_to_rad(SLIDE_FULL_DEGREES), absf(tilt))


## Aceleracion horizontal (px/s^2) con que una cuesta de `tilt` rad tira del cuerpo que resbala:
## la de un plano inclinado sin rozamiento, en proporcion a lo que resbala. Positiva = a la derecha.
static func compute_slope_pull(gravity: float, tilt: float) -> float:
	return compute_slide(tilt) * gravity * sin(tilt) * cos(tilt)


## Aceleracion horizontal (px/s^2) hacia la velocidad pedida, con tope.
static func compute_drive(config: StickmanConfig, target_speed: float, speed: float) -> float:
	var limit: float = config.move_accel_ground
	return clampf((target_speed - speed) * config.move_gain, -limit, limit)


## Deteccion de suelo con histeresis: entra con la cadera cerca de su altura y sale un poco mas arriba,
## para que un rebote pequeno no la apague y encienda cada tick.
static func update_grounded(config: StickmanConfig, was_grounded: bool, height: float) -> bool:
	var margin: float = config.ground_exit_margin if was_grounded else config.ground_enter_margin
	return height <= config.stand_height + margin


func _apply_shared(targets: Array[int], force: Vector2) -> void:
	var mass: float = 0.0
	for id: int in targets:
		mass += _segments[id].mass
	for id: int in targets:
		var segment: Segment = _segments[id]
		segment.apply_central_force(force * (segment.mass / mass))


## Mira si el suelo que pisa es una pieza que se mueve y, si lo es, a que velocidad va bajo la
## cadera, cuanto acelera y cuanto se inclina. Sin piezas moviles en el nivel no cuesta nada.
func _update_ground_frame(hip: Segment) -> void:
	# La pieza que pisaba puede haberse ido con su nivel.
	var previous: MechSurface = _surface if is_instance_valid(_surface) else null
	var previous_velocity: Vector2 = _ground_velocity
	_surface = null
	_ground_velocity = Vector2.ZERO
	_ground_acceleration = Vector2.ZERO
	_ground_tilt = 0.0
	if not _grounded or not MechSurface.has_any():
		return
	var foot: Vector2 = hip.global_position + Vector2(0.0, _ground_distance)
	_surface = MechSurface.find_at(foot)
	if _surface == null:
		return
	_ground_velocity = _surface.get_velocity_at(foot)
	var normal: Vector2 = _surface.get_normal_at(foot)
	# Una cara que mira hacia abajo no es suelo.
	if normal.y < 0.0:
		_ground_tilt = atan2(normal.x, -normal.y)
	if previous == _surface:
		var ticks: float = Engine.physics_ticks_per_second
		_ground_acceleration = (
			(_ground_velocity - previous_velocity) * ticks
		).limit_length(MAX_GROUND_ACCELERATION)


## Cuanto puede avanzar la cadera en horizontal hacia `direction` (+1 derecha, -1 izquierda) antes de
## que el suelo se acabe bajo ella, mirando hasta `max_distance` de `step` en `step` px (el mismo
## barrido del suelo, desplazado). Devuelve `max_distance` si el suelo no se acaba en ese tramo.
## Lo usa Stickman para frenar el impulso de un golpe en el borde de una plataforma.
func get_ground_run(direction: float, max_distance: float, step: float) -> float:
	var hip: Segment = _segments[Segment.Id.HIP]
	var reached: float = 0.0
	while reached < max_distance:
		var probe: float = minf(reached + step, max_distance)
		var offset: Vector2 = Vector2(signf(direction) * probe, 0.0)
		if _measure(hip, hip.collision_mask, _config.ground_cast_length, offset) == NO_GROUND:
			return reached
		reached = probe
	return max_distance


## Barre un circulo hacia abajo desde la cadera y devuelve la distancia de la cadera a lo primero que
## toca con esa mascara, o NO_GROUND. Las plataformas atravesables que no son solidas para el stickman
## (set_excluded) no cuentan: el barrido ve el mismo mundo con el que chocan sus cuerpos.
func _measure(hip: Segment, mask: int, length: float, offset: Vector2 = Vector2.ZERO) -> float:
	_query.transform = Transform2D(0.0, hip.global_position + offset)
	_query.collision_mask = mask
	_query.motion = Vector2(0.0, length)
	var result: PackedFloat32Array = hip.get_world_2d().direct_space_state.cast_motion(_query)
	if result.size() < 2 or result[1] >= 1.0:
		return NO_GROUND
	return result[1] * length + _config.ground_cast_radius


## Ancla de reposo: el freno horizontal es un control de VELOCIDAD y, parado, deja al stickman
## resbalando despacio (2 px/s medidos: las piernas, que van en espacio mundo, empujan el suelo).
## Con el jugador sin pedir moverse y el cuerpo ya por debajo de `idle_anchor_speed`, se recuerda
## donde esta y un resorte flojo lo devuelve ahi. El ancla nunca queda a mas de `idle_anchor_slack`
## px: si algo lo empuja mas lejos, el ancla va detras (no tira de el hacia donde estaba). Devuelve
## la aceleracion (px/s^2) de este tick; se suelta al moverse, al saltar o al quedar flojo.
## Se ancla el CENTRO DE MASAS, no la cadera: la cadera se adelanta y se atrasa unos px con cada
## cambio de pose (un punetazo, la respiracion) sin que el cuerpo se haya ido a ningun sitio, y un
## ancla en ella lo dejaba meciendose tras cada golpe (medido en `punch`).
func _update_anchor() -> float:
	var x: float = 0.0
	var speed: float = 0.0
	for segment: Segment in _segments:
		x += segment.global_position.x * segment.mass
		speed += segment.linear_velocity.x * segment.mass
	x /= _total_mass
	# El ancla va con el suelo: quieto es quieto respecto a lo que pisa.
	speed = speed / _total_mass - _ground_velocity.x
	if not is_nan(_anchor_x):
		_anchor_x += _ground_velocity.x / Engine.physics_ticks_per_second
	if is_nan(_anchor_x):
		if Engine.get_physics_frames() == _anchor_skip_frame:
			return 0.0
		if _anchor_wait > 0:
			_anchor_wait -= 1
			return 0.0
		if absf(speed) >= _config.idle_anchor_speed:
			return 0.0
		_anchor_x = x
	_anchor_x = clampf(_anchor_x, x - _config.idle_anchor_slack, x + _config.idle_anchor_slack)
	return compute_anchor(_config, x - _anchor_x)


## Aceleracion (px/s^2) del ancla de reposo con la cadera a `offset` px de ella: un resorte de
## `idle_anchor_freq_hz` que nunca ve mas de `idle_anchor_slack` px.
static func compute_anchor(config: StickmanConfig, offset: float) -> float:
	var wa: float = TAU * config.idle_anchor_freq_hz
	return -wa * wa * clampf(offset, -config.idle_anchor_slack, config.idle_anchor_slack)
