class_name LooseWeapon
extends Node2D
## Un arma suelta en el mundo. Hay dos maneras de tenerla, y este nodo es las dos:
##   - en el host (y en la partida local) la mueve la fisica: un RigidBody2D en la capa
##     weapon_loose que solo choca con el mundo (ni con jugadores ni con otras armas);
##   - en los demas procesos no hay cuerpo: se dibuja donde estaba el del host hace un momento,
##     mezclando las posiciones que llegan por red (Track), igual que los titeres de los jugadores
##     (con una diferencia: si falta un paquete en plena caida, se sigue la caida; ver Track).
## Este nodo no se mueve nunca (como el de un stickman): lo que se mueve es el cuerpo, y el dibujo
## (WeaponView, en coordenadas globales) lo sigue. Su posicion es el centro de la caja del arma.
##
## Recogerla: lleva una zona (PickupArea) que el sensor de un jugador puede tocar; en el host cuelga
## del cuerpo y en los demas procesos se coloca en cada tick donde se dibuja el arma.
## Lanzada (`thrown_by`): mientras lo esta, en el host un sensor detecta los hurtbox que toca
## (host_pop_touches) para que WeaponAuthority abra el golpe, y nadie puede recogerla.
##
## Quieta: cuando lleva REST_TICKS ticks seguidos casi sin moverse, el host la congela (ya no
## tiembla ni gasta fisica) y avisa a todos de donde quedo; desde ahi no viaja mas estado de ella.

## Por debajo de esta velocidad (px/s) y de este giro (rad/s) cuenta como quieta.
const REST_SPEED: float = 5.0
const REST_SPIN: float = 0.3
## Ticks seguidos casi sin moverse para darla por quieta (0.2 s).
const REST_TICKS: int = 24
## Cambio brusco de velocidad en un tick (px/s), descontada la gravedad: un choque. El host envia
## entonces su posicion sin esperar al siguiente turno, para que quien la mezcla no corte la esquina.
const KINK_SPEED: float = 150.0
const FRICTION: float = 0.9
const BOUNCE: float = 0.05
const ANGULAR_DAMP: float = 3.0
## Freno (1/s) desde su primer choque: un arma lanzada a 900 px/s no debe resbalar medio nivel.
## En el aire, antes de tocar nada, no tiene freno: vuela como un proyectil.
const GROUND_DAMP: float = 3.0
## Lo que crece la caja del arma para detectar a quien toca cuando va lanzada (px por lado).
const THROWN_SENSOR_GROW: float = 4.0
## Al dar a alguien, un arma lanzada pierde casi toda su velocidad y rebota un poco hacia atras.
const BOUNCE_BACK: float = 0.25
const BOUNCE_UP_SPEED: float = 140.0
const NO_PLAYER: int = -1

var weapon_id: int = 0
var data: WeaponData = null
## Jugador que la lanzo mientras va lanzada (hace dano y no se puede recoger), o NO_PLAYER.
var thrown_by: int = NO_PLAYER

var _body: RigidBody2D = null
var _pickup: PickupArea = null
## (Host) Detecta los hurtbox que toca mientras va lanzada, y los que ha tocado desde la ultima vez
## que se pregunto.
var _thrown_sensor: Area2D = null
var _touches: Array[Hurtbox] = []
var _view: WeaponView = null
var _track: Track = null
var _center: Vector2 = Vector2.ZERO
var _angle: float = 0.0
var _resting: bool = false
var _still_ticks: int = 0
var _last_velocity: Vector2 = Vector2.ZERO
var _kink: bool = false
## Ticks de fisica desde que existe y tick en el que choco con algo por primera vez (-1 = aun no).
var _age_ticks: int = 0
var _first_contact_tick: int = -1
var _rest_tick: int = -1


## (Host) Arma simulada: aparece con el centro en `center`, girada `angle` y con esas velocidades.
static func create_simulated(
	p_weapon_id: int,
	weapon: WeaponData,
	center: Vector2,
	angle: float,
	linear_velocity: Vector2,
	angular_velocity: float,
) -> LooseWeapon:
	var loose: LooseWeapon = _create_base(p_weapon_id, weapon, center, angle)
	var body: RigidBody2D = RigidBody2D.new()
	body.name = "Body"
	body.position = center
	body.rotation = angle
	body.mass = weapon.body_mass
	body.collision_layer = Layers.WEAPON_LOOSE
	body.collision_mask = Layers.WORLD
	body.can_sleep = false
	body.continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	body.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	body.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	body.angular_damp = ANGULAR_DAMP
	body.linear_velocity = linear_velocity
	body.angular_velocity = angular_velocity
	var material: PhysicsMaterial = PhysicsMaterial.new()
	material.friction = FRICTION
	material.bounce = BOUNCE
	body.physics_material_override = material
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = weapon.body_size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "Shape"
	shape_node.shape = box
	body.add_child(shape_node)
	loose.add_child(body)
	loose._body = body
	loose._last_velocity = linear_velocity
	# La zona de recogida y el sensor de arma lanzada se mueven con el cuerpo.
	loose.remove_child(loose._pickup)
	body.add_child(loose._pickup)
	loose._pickup.position = Vector2.ZERO
	var sensor: Area2D = Area2D.new()
	sensor.name = "ThrownSensor"
	sensor.collision_layer = 0
	sensor.collision_mask = Layers.HURTBOX
	sensor.monitoring = false
	sensor.monitorable = false
	var sensor_box: RectangleShape2D = RectangleShape2D.new()
	sensor_box.size = weapon.body_size + Vector2.ONE * (2.0 * THROWN_SENSOR_GROW)
	var sensor_shape: CollisionShape2D = CollisionShape2D.new()
	sensor_shape.name = "Shape"
	sensor_shape.shape = sensor_box
	sensor.add_child(sensor_shape)
	sensor.area_entered.connect(loose._on_thrown_sensor_area_entered)
	body.add_child(sensor)
	loose._thrown_sensor = sensor
	return loose


## (No host) Arma dibujada con lo que llega por red: a la hora de red `time_ms` estaba en `center`.
static func create_mirrored(
	p_weapon_id: int,
	weapon: WeaponData,
	time_ms: int,
	center: Vector2,
	angle: float,
) -> LooseWeapon:
	var loose: LooseWeapon = _create_base(p_weapon_id, weapon, center, angle)
	loose._track = Track.new()
	loose._track.push(time_ms, center, angle)
	return loose


static func _create_base(
	p_weapon_id: int,
	weapon: WeaponData,
	center: Vector2,
	angle: float,
) -> LooseWeapon:
	var loose: LooseWeapon = LooseWeapon.new()
	loose.name = "Weapon%d" % p_weapon_id
	loose.weapon_id = p_weapon_id
	loose.data = weapon
	loose._center = center
	loose._angle = angle
	loose._view = WeaponView.create(weapon)
	loose.add_child(loose._view)
	loose._pickup = PickupArea.create(p_weapon_id)
	loose._pickup.position = center
	loose.add_child(loose._pickup)
	loose._place_view()
	return loose


func _process(_delta: float) -> void:
	if _body != null:
		_center = _body.global_position
		_angle = _body.global_rotation
		_place_view()


func _physics_process(_delta: float) -> void:
	# Sin cuerpo, la zona de recogida va donde se dibuja el arma (una vez por tick: la deteccion
	# ocurre en el paso de fisica, como con los hurtbox de los titeres).
	if _body == null and _pickup.position != _center:
		_pickup.position = _center


## Verdadero si este proceso la simula (tiene cuerpo).
func is_simulated() -> bool:
	return _body != null


## Centro de la caja del arma: en el host, el del cuerpo en este tick; si no, el que se dibuja.
func get_center() -> Vector2:
	return _body.global_position if _body != null else _center


func get_angle() -> float:
	return _body.global_rotation if _body != null else _angle


## Donde se esta dibujando (el centro de su caja).
func get_shown_center() -> Vector2:
	return _center


func get_shown_angle() -> float:
	return _angle


func get_linear_velocity() -> Vector2:
	return _body.linear_velocity if _body != null else Vector2.ZERO


func get_angular_velocity() -> float:
	return _body.angular_velocity if _body != null else 0.0


func get_view() -> WeaponView:
	return _view


## Verdadero cuando ya se quedo quieta (en el host: congelada; si no: ya llego el aviso).
func is_resting() -> bool:
	return _resting


## Ticks de fisica que lleva existiendo aqui.
func get_age_ticks() -> int:
	return _age_ticks


## (Host) Tick de su vida en el que choco con el mundo por primera vez, o -1 si aun no.
func get_first_contact_tick() -> int:
	return _first_contact_tick


## (Host) Tick de su vida en el que se congelo, o -1 si aun se mueve.
func get_rest_tick() -> int:
	return _rest_tick

# --- Host ---


## (Host) Un tick: mira si acaba de chocar y cuanto lleva quieta. Llamar en cada tick de fisica.
func host_step(delta: float) -> void:
	_age_ticks += 1
	if _body == null or _resting:
		return
	var velocity: Vector2 = _body.linear_velocity
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var expected: Vector2 = _last_velocity + Vector2(0.0, gravity * _body.gravity_scale * delta)
	if (velocity - expected).length() > KINK_SPEED:
		_kink = true
		if _first_contact_tick < 0:
			_first_contact_tick = _age_ticks
			_body.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
			_body.linear_damp = GROUND_DAMP
	_last_velocity = velocity
	# En caida libre la gravedad suma 8 px/s por tick: nadie pasa REST_TICKS ticks tan despacio
	# sin estar apoyado en algo.
	var still: bool = velocity.length() < REST_SPEED and absf(_body.angular_velocity) < REST_SPIN
	_still_ticks = _still_ticks + 1 if still else 0


## (Host) Verdadero si ya lleva quieta lo bastante para congelarla.
func host_wants_rest() -> bool:
	return _body != null and not _resting and _still_ticks >= REST_TICKS


## (Host) La congela donde esta: desde ahora no se mueve.
func host_freeze() -> void:
	if _body == null or _resting:
		return
	_resting = true
	_rest_tick = _age_ticks
	_body.linear_velocity = Vector2.ZERO
	_body.angular_velocity = 0.0
	_body.freeze = true
	_center = _body.global_position
	_angle = _body.global_rotation
	_place_view()


## (Host, segunda tanda) Una bala empuja el arma: si estaba quieta la despierta, y le suma esa
## velocidad. Desde ahora vuelve a simularse, a enviarse su estado y, al pararse, a congelarse.
func host_wake(velocity: Vector2) -> void:
	if _body == null:
		return
	if _resting:
		_resting = false
		_still_ticks = 0
		_rest_tick = -1
		_body.freeze = false
	_body.linear_velocity += velocity
	_last_velocity = _body.linear_velocity
	# Es un cambio brusco: que viaje ya.
	_kink = true


## (Host) La marca como lanzada por ese jugador (su sensor empieza a detectar) o, con NO_PLAYER,
## como un arma suelta cualquiera.
func host_set_thrown(player_id: int) -> void:
	thrown_by = player_id
	_touches.clear()
	if _thrown_sensor != null and _thrown_sensor.monitoring != (player_id != NO_PLAYER):
		_thrown_sensor.monitoring = player_id != NO_PLAYER


## (Host) Hurtbox que el arma lanzada ha tocado desde la ultima llamada, en el orden en que los toco.
func host_pop_touches() -> Array[Hurtbox]:
	var touched: Array[Hurtbox] = _touches.duplicate()
	_touches.clear()
	return touched


## (Host) El arma lanzada acaba de dar a alguien: pierde casi toda su velocidad y rebota hacia atras.
func host_bounce_back() -> void:
	if _body == null or _resting:
		return
	var velocity: Vector2 = _body.linear_velocity
	_body.linear_velocity = Vector2(-velocity.x * BOUNCE_BACK, -BOUNCE_UP_SPEED)
	_body.angular_velocity = -_body.angular_velocity * BOUNCE_BACK
	_last_velocity = _body.linear_velocity
	# Es un cambio brusco: que viaje ya.
	_kink = true


func _on_thrown_sensor_area_entered(area: Area2D) -> void:
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox != null and thrown_by != NO_PLAYER:
		_touches.append(hurtbox)


## (Host) Verdadero una vez por choque: toca enviar su posicion ya.
func host_pop_kink() -> bool:
	var kink: bool = _kink
	_kink = false
	return kink

# --- Demas procesos ---


## (No host) Llego su posicion a la hora de red `time_ms`. `contact`: en ese instante acababa de
## chocar con algo (su velocidad anterior ya no vale para adelantar su movimiento).
func push_state(time_ms: int, center: Vector2, angle: float, contact: bool = false) -> void:
	if _track != null:
		_track.push(time_ms, center, angle, contact)


## (No host) El host dice que a la hora `time_ms` se quedo quieta ahi: es su ultima posicion.
func push_rest(time_ms: int, center: Vector2, angle: float) -> void:
	if _track == null:
		return
	_track.finish(time_ms, center, angle)


## (No host) El host la despierta: la posicion definitiva anterior deja de valer y se espera el estado.
func reopen() -> void:
	if _track != null:
		_track.reopen()
	_resting = false


## (No host) Dibuja el arma donde estaba a la hora de red `render_ms`. Devuelve false si a esa
## hora aun no hay datos posteriores (se mantiene la ultima posicion conocida).
func show_at(render_ms: int) -> bool:
	if _track == null:
		return true
	var sample: Sample = _track.sample(render_ms)
	if sample.extrapolated:
		_stop_at_world(sample)
	_center = sample.center
	_angle = sample.angle
	_resting = sample.final
	_place_view()
	return not sample.held


## Una posicion adelantada (faltaba un paquete) no atraviesa el mundo: si entre la ultima posicion
## conocida y la adelantada hay suelo o pared, el arma se queda apoyada ahi. Es lo que le pasara al
## cuerpo del host, y evita que un paquete perdido justo al aterrizar la dibuje hundida en el suelo.
func _stop_at_world(sample: Sample) -> void:
	if not is_inside_tree() or sample.anchor.is_equal_approx(sample.center):
		return
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		sample.anchor,
		sample.center,
		Layers.WORLD,
	)
	var found: Dictionary = get_world_2d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		return
	var point: Vector2 = found["position"]
	var back: Vector2 = (sample.anchor - sample.center).normalized()
	sample.center = point + back * minf(data.body_size.x, data.body_size.y) * 0.5


## (No host) Hora de red de la ultima posicion recibida.
func get_newest_time_ms() -> int:
	return _track.get_newest_time_ms() if _track != null else -1


func _place_view() -> void:
	# La empunadura (origen del dibujo) queda a -body_center del centro de la caja.
	_view.place(_center - data.body_center.rotated(_angle), _angle)


## Posiciones recibidas de un arma, por hora de red. Se muestra la de hace un momento, mezclando
## las dos que la rodean.
## Entre dos posiciones, mientras el arma vuela libre, no va en linea recta: sigue su caida y se
## queda en la segunda en cuanto llega (ver _follow_fall).
## Si faltan datos (se perdio un paquete) y el arma aun no ha tocado nada, se sigue su caida un
## momento: su velocidad sale de las dos ultimas posiciones y la gravedad es la del juego, asi que
## mientras no choque con nada el resultado es el mismo que tendra el host. Como mucho
## EXTRAPOLATE_MAX_MS; mas alla, o si ya choco alguna vez (desde entonces rueda, resbala o esta
## apoyada: la gravedad sola ya no dice donde estara), se queda donde estaba. Y nunca a traves del
## mundo: LooseWeapon corta la posicion adelantada en el primer suelo o pared.
class Track:
	extends RefCounted

	const CAPACITY: int = 24
	## Lo mas que se adelanta el movimiento de un arma sin datos nuevos (ms): algo mas que un
	## intervalo de envio, lo que tarda en llegar el paquete siguiente al perdido.
	const EXTRAPOLATE_MAX_MS: int = 100
	## Las dos ultimas posiciones deben estar como mucho asi de separadas (ms) para fiarse de ellas.
	const EXTRAPOLATE_MAX_GAP_MS: int = 150
	## Lo mas que la posicion siguiente puede apartarse de la caida libre para seguirla (px).
	const FALL_MAX_OFF: float = 16.0

	var _times: PackedInt64Array = PackedInt64Array()
	var _centers: PackedVector2Array = PackedVector2Array()
	var _angles: PackedFloat32Array = PackedFloat32Array()
	## 1 si esa posicion era un choque.
	var _contacts: PackedByteArray = PackedByteArray()
	## Ya llego alguna posicion de choque: el arma dejo de volar libre.
	var _touched: bool = false
	## Alguna posicion de choque salio ya del historial (por antigua).
	var _contact_dropped: bool = false
	## Hora de la posicion definitiva (el arma se quedo quieta), o -1.
	var _final_ms: int = -1


	func push(time_ms: int, center: Vector2, angle: float, contact: bool = false) -> void:
		if _final_ms >= 0 and time_ms >= _final_ms:
			return
		_insert(time_ms, center, angle, contact)


	## Posicion definitiva: lo que hubiera despues de esa hora ya no vale.
	func finish(time_ms: int, center: Vector2, angle: float) -> void:
		while not _times.is_empty() and _times[-1] >= time_ms:
			_remove_at(_times.size() - 1)
		_final_ms = time_ms
		_insert(time_ms, center, angle, true)


	## Deja de ser definitiva la ultima posicion: el arma vuelve a moverse.
	func reopen() -> void:
		_final_ms = -1


	func get_newest_time_ms() -> int:
		return _times[-1] if not _times.is_empty() else -1


	func size() -> int:
		return _times.size()


	func sample(render_ms: int) -> Sample:
		var result: Sample = Sample.new()
		var last: int = _times.size() - 1
		if last < 0:
			result.held = true
			return result
		if render_ms >= _times[last]:
			result.center = _centers[last]
			result.angle = _angles[last]
			result.final = _final_ms >= 0
			result.held = render_ms > _times[last] and _final_ms < 0
			if result.held:
				_extrapolate(result, render_ms - _times[last])
			return result
		if render_ms <= _times[0]:
			result.center = _centers[0]
			result.angle = _angles[0]
			return result
		var index: int = last - 1
		while _times[index] > render_ms:
			index -= 1
		var span: float = float(_times[index + 1] - _times[index])
		var weight: float = float(render_ms - _times[index]) / span if span > 0.0 else 1.0
		result.center = _centers[index].lerp(_centers[index + 1], weight)
		result.angle = lerp_angle(_angles[index], _angles[index + 1], weight)
		_follow_fall(result, index, render_ms)
		return result


	## Sigue la caida de un arma `ahead_ms` mas alla de su ultima posicion, si se puede (ver la
	## cabecera). `result` ya trae la ultima posicion.
	func _extrapolate(result: Sample, ahead_ms: int) -> void:
		var last: int = _times.size() - 1
		if last < 1 or ahead_ms > EXTRAPOLATE_MAX_MS or _touched:
			return
		var velocity: Vector2 = _get_velocity_at(last)
		if not velocity.is_finite():
			return
		var gap: float = (_times[last] - _times[last - 1]) / 1000.0
		var ahead: float = ahead_ms / 1000.0
		result.anchor = result.center
		result.center = _fall_from(_centers[last], velocity, ahead)
		var spin: float = angle_difference(_angles[last - 1], _angles[last]) / gap
		result.angle += spin * ahead
		result.extrapolated = true


	## Entre dos posiciones recibidas, si en la primera el arma aun volaba libre: en vez de ir en
	## linea recta y a velocidad constante hasta la siguiente, sigue su caida de verdad (la misma
	## cuenta que _extrapolate) y se queda en la siguiente en cuanto llega a ella. Asi, cuando se
	## pierde justo el paquete del choque, el arma dibujada llega al suelo a la vez que la del
	## host y no cuando llega el paquete siguiente (medido: hasta 27 px de retraso). Solo si la
	## posicion siguiente esta sobre esa caida; si no (reboto hacia otro lado), vale la recta.
	func _follow_fall(result: Sample, index: int, render_ms: int) -> void:
		if index < 1 or _is_touched_at(index):
			return
		var velocity: Vector2 = _get_velocity_at(index)
		if not velocity.is_finite():
			return
		var from: Vector2 = _centers[index]
		var to: Vector2 = _centers[index + 1]
		var whole: float = (_times[index + 1] - _times[index]) / 1000.0
		var chord: Vector2 = _fall_from(from, velocity, whole) - from
		var length: float = chord.length()
		if length < 1.0:
			return
		var along: Vector2 = chord / length
		var reach: float = (to - from).dot(along)
		var off: float = absf((to - from).cross(along))
		if off > FALL_MAX_OFF or reach < 0.0 or reach > length + FALL_MAX_OFF:
			return
		var point: Vector2 = _fall_from(from, velocity, (render_ms - _times[index]) / 1000.0)
		if (point - from).dot(along) >= reach:
			result.center = to
			result.angle = _angles[index + 1]
		else:
			result.center = point


	## Velocidad del arma en la posicion `index` (px/s), sacada del tramo anterior; Vector2.INF si
	## no hay tramo anterior o es demasiado largo para fiarse.
	func _get_velocity_at(index: int) -> Vector2:
		if index < 1:
			return Vector2.INF
		var gap_ms: int = _times[index] - _times[index - 1]
		if gap_ms <= 0 or gap_ms > EXTRAPOLATE_MAX_GAP_MS:
			return Vector2.INF
		var gap: float = gap_ms / 1000.0
		var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
		# La velocidad media del tramo es la de su centro: medio tramo de gravedad despues esta la
		# del final.
		var velocity: Vector2 = (_centers[index] - _centers[index - 1]) / gap
		velocity.y += 0.5 * gravity * gap
		return velocity


	## Donde esta `seconds` despues un arma que cae libre desde `from` con esa velocidad.
	func _fall_from(from: Vector2, velocity: Vector2, seconds: float) -> Vector2:
		var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
		return from + velocity * seconds + Vector2(0.0, 0.5 * gravity * seconds * seconds)


	## Verdadero si en la posicion `index`, o en alguna anterior, el arma ya habia chocado.
	func _is_touched_at(index: int) -> bool:
		for at: int in index + 1:
			if _contacts[at] != 0:
				return true
		return _contact_dropped


	func _insert(time_ms: int, center: Vector2, angle: float, contact: bool) -> void:
		_touched = _touched or contact
		var at: int = _times.size()
		while at > 0 and _times[at - 1] > time_ms:
			at -= 1
		if at > 0 and _times[at - 1] == time_ms:
			_centers[at - 1] = center
			_angles[at - 1] = angle
			_contacts[at - 1] = 1 if contact else 0
			return
		_times.insert(at, time_ms)
		_centers.insert(at, center)
		_angles.insert(at, angle)
		_contacts.insert(at, 1 if contact else 0)
		if _times.size() > CAPACITY:
			_remove_at(0)


	func _remove_at(index: int) -> void:
		_contact_dropped = _contact_dropped or _contacts[index] != 0
		_times.remove_at(index)
		_centers.remove_at(index)
		_angles.remove_at(index)
		_contacts.remove_at(index)


class Sample:
	extends RefCounted

	var center: Vector2 = Vector2.ZERO
	var angle: float = 0.0
	## Es la posicion definitiva: el arma esta quieta.
	var final: bool = false
	## Faltan datos posteriores a la hora pedida.
	var held: bool = false
	## Faltan datos y la posicion es la de seguir su caida desde la ultima conocida (`anchor`).
	var extrapolated: bool = false
	var anchor: Vector2 = Vector2.ZERO
