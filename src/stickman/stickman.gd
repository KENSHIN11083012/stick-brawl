class_name Stickman
extends Node2D
## Un stickman simulado por fisicas: 11 cuerpos y 10 articulaciones, hijos directos de este nodo.
##
## Este nodo NO se mueve nunca despues de crearse (en Godot 4.7 mover un ancestro de un RigidBody2D
## lo congela o le da tirones). Su `position` es solo donde aparecio: para saber donde esta el
## personaje hay que usar get_center(). Reaparecer = liberar este nodo y crear otro.

## Emitida al saltar; `air` es verdadero si fue un salto aereo.
signal jumped(air: bool)
## Emitida al dejarse caer a traves de una plataforma atravesable.
signal dropped
## Emitida al recibir un knockback, con la velocidad de lanzamiento ya recortada al tope.
signal knocked_back(launch: Vector2)
## Emitida al recibir un golpe que no lanza (flinch): hacia donde empuja (+1 derecha, -1 izquierda).
signal flinched(direction: int)
## Emitida cuando un ataque de este stickman toca a otro jugador: como mucho una vez por ataque y
## victima. Es una propuesta: no hace dano ni lanza a nadie (eso lo decide el host, sub-fase 4d).
signal hit_proposed(proposal: HitProposal)

## Por debajo de esta velocidad vertical (px/s, negativa = hacia arriba) el stickman "esta subiendo".
const ONEWAY_RISING_SPEED: float = -20.0
## Cuerpos que un flinch empuja hacia atras (y la cadera, hacia delante, lo que haga falta para que
## el conjunto no se desplace): el golpe se nota arriba y el personaje no se mueve del sitio.
const FLINCH_SEGMENTS: Array[int] = [Segment.Id.CHEST, Segment.Id.HEAD]

var player_id: int = -1
## Vida del jugador a la que pertenece este nodo (la pone SpawnManager). Sus hurtbox la llevan.
var life_id: int = 0:
	set = set_life_id
var segments: Array[Segment] = []
var joints: Array[PinJoint2D] = []
## Hacia donde mira: +1 derecha, -1 izquierda. Voltear espeja la pose objetivo; los cuerpos no se tocan.
var facing: int = 1
## Fuerza de los musculos: 1 = normal, 0 = ragdoll flojo (hitstun, KO). Los limites no dependen de ella.
var muscle_strength: float = 1.0
## Velocidad horizontal pedida (px/s) mientras hay suelo; 0 = quedarse quieto.
var move_target_speed: float = 0.0
## Entrada del jugador que lo controla, o null si nadie lo controla. Es lo unico que lee de fuera.
var input: PlayerInput = null

var _config: StickmanConfig = null
var _view: StickmanView = null
var _muscles: Muscles = null
var _limits: JointLimits = null
var _balance: Balance = null
var _locomotion: Locomotion = Locomotion.new()
var _jump: Jump = Jump.new()
var _attack: AttackController = AttackController.new()
var _hitbox: Hitbox = null
var _hurtboxes: Array[Hurtbox] = []
## De donde sale el hitbox respecto al centro de la cadera: a la altura del pecho.
var _hitbox_offset: Vector2 = Vector2.ZERO
var _drop_ticks_left: int = 0
var _hitstun_ticks_left: int = 0
var _recover_ticks_left: int = 0
var _target_pose: PackedFloat32Array = PoseLibrary.stand()
var _total_mass: float = 0.0
## Pivote de cada articulacion en coordenadas locales del padre y del hijo, para medir su separacion.
var _anchors_parent: PackedVector2Array = PackedVector2Array()
var _anchors_child: PackedVector2Array = PackedVector2Array()


## Crea un stickman de pie con la cadera en `hip_position`. Hay que anadirlo al arbol despues.
static func create(
	config: StickmanConfig,
	p_player_id: int,
	hip_position: Vector2,
	color: Color,
) -> Stickman:
	var stickman: Stickman = Stickman.new()
	stickman.player_id = p_player_id
	stickman.position = hip_position
	stickman._config = config
	stickman._total_mass = config.get_total_mass()
	stickman.segments = StickmanBuilder.build_segments(stickman, config, p_player_id)
	stickman.joints = StickmanBuilder.build_joints(stickman, config, stickman.segments)
	stickman._store_anchors()
	stickman._muscles = Muscles.new()
	stickman._muscles.setup(config, stickman.segments)
	stickman._limits = JointLimits.new()
	stickman._limits.setup(config, stickman.segments, stickman._muscles)
	stickman._balance = Balance.new()
	stickman._balance.setup(config, stickman.segments)

	stickman._view = StickmanView.new()
	stickman._view.name = "View"
	stickman._view.setup(config, color)
	stickman.add_child(stickman._view)
	stickman._build_combat(config)
	return stickman


func _ready() -> void:
	_view.set_pose(get_pose())


func _process(_delta: float) -> void:
	_view.set_pose(get_pose())


func _physics_process(delta: float) -> void:
	# Con entrada de jugador, la locomocion decide velocidad, orientacion y pose. Sin ella (titeres de
	# prueba, escenarios que fijan la pose a mano) se respetan los valores puestos desde fuera.
	var stunned: bool = _hitstun_ticks_left > 0
	var standing_still: bool = false
	if stunned:
		# Aturdido: la entrada del jugador se ignora por completo (tampoco se guarda en el buffer de salto).
		move_target_speed = 0.0
		_target_pose = PoseLibrary.stand()
	elif input != null:
		_apply_jump_action(_jump.update(_config, input, is_grounded(), _balance.is_on_oneway()))
		_locomotion.update(_config, input, is_grounded(), get_velocity(), delta)
		move_target_speed = _locomotion.target_speed
		facing = _locomotion.facing
		_target_pose = _locomotion.pose
		standing_still = is_grounded() and move_target_speed == 0.0
	_update_attack(stunned, standing_still)
	_update_oneway()
	# Orden fijo: limites, musculos y equilibrio.
	var strength: float = get_effective_strength()
	_limits.apply(facing)
	_muscles.apply(_target_pose, facing, strength, _attack.get_muscle_scales(_config))
	_balance.apply(strength, move_target_speed)
	if stunned:
		_hitstun_ticks_left -= 1
		if _hitstun_ticks_left == 0:
			_recover_ticks_left = _config.hitstun_recover_ticks
	elif _recover_ticks_left > 0:
		_recover_ticks_left -= 1


## Lanza al stickman (knockback) y lo deja aturdido `hitstun_seconds`.
## Todos los cuerpos salen con la misma velocidad, asi las articulaciones no se estiran y el resultado
## depende solo del golpe: `velocity` (recortada al tope) mas una pequena parte de la que ya llevaba.
## El cuerpo mas cercano a `hit_point` recibe un extra y el torso un giro, para que se note donde dio.
func apply_knockback(
	velocity: Vector2,
	hitstun_seconds: float,
	hit_point: Vector2 = Vector2.INF,
) -> void:
	var launch: Vector2 = velocity.limit_length(_config.max_launch_speed)
	# Un golpe hacia abajo a alguien que esta en el suelo rebota hacia arriba, amortiguado (como en Smash).
	# Lanzar un cuerpo contra el suelo que ya pisa lo hunde en el y el motor lo expulsa con mas velocidad
	# de la que traia (medido en 1i: salia a 2310 px/s hacia arriba).
	if launch.y > 0.0 and is_grounded():
		launch.y = -launch.y * _config.knockback_ground_bounce
	var base: Vector2 = launch + get_velocity() * _config.knockback_carry
	var spin: float = _config.knockback_spin * (1.0 if launch.x >= 0.0 else -1.0)
	for segment: Segment in segments:
		segment.linear_velocity = base
		segment.angular_velocity = 0.0
	segments[Segment.Id.CHEST].angular_velocity = spin
	segments[Segment.Id.HIP].angular_velocity = spin
	if hit_point.is_finite():
		get_nearest_segment(hit_point).linear_velocity += launch * _config.knockback_hit_bonus
	_hitstun_ticks_left = maxi(roundi(hitstun_seconds * Engine.physics_ticks_per_second), 0)
	_recover_ticks_left = 0
	knocked_back.emit(launch)


## Golpe flojo ("flinch", KB por debajo de Knockback.FLINCH_KB): no lanza. El stickman conserva la
## velocidad que llevaba (ni se frena ni sale despedido) y el torso no gira como en un lanzamiento.
## Solo se dobla un momento: el pecho y la cabeza reciben un empujon corto hacia `direction` (+1
## derecha, -1 izquierda: hacia donde miraba el atacante) y la cadera el contrario, repartido por
## masa para que el centro de masas no se mueva. Queda aturdido `hitstun_seconds` (el minimo). Un
## flinch no acorta un aturdimiento mas largo que ya estuviera en curso.
func apply_flinch(direction: int, hitstun_seconds: float) -> void:
	var side: int = -1 if direction < 0 else 1
	var push: Vector2 = Vector2(side * _config.flinch_recoil_speed, 0.0)
	var pushed_mass: float = 0.0
	for id: int in FLINCH_SEGMENTS:
		segments[id].linear_velocity += push
		pushed_mass += segments[id].mass
	var hip: Segment = segments[Segment.Id.HIP]
	hip.linear_velocity -= push * (pushed_mass / hip.mass)
	var ticks: int = maxi(roundi(hitstun_seconds * Engine.physics_ticks_per_second), 0)
	_hitstun_ticks_left = maxi(_hitstun_ticks_left, ticks)
	_recover_ticks_left = 0
	flinched.emit(side)


func is_stunned() -> bool:
	return _hitstun_ticks_left > 0


## Ticks de aturdimiento que le quedan (0 = no esta aturdido).
func get_hitstun_ticks_left() -> int:
	return _hitstun_ticks_left


## Verdadero durante todo un ataque: preparacion, golpe y recuperacion (no mientras solo se carga).
func is_attacking() -> bool:
	return _attack.is_attacking()


## Verdadero mientras mantiene el boton de atacar sin ningun ataque en curso.
func is_charging() -> bool:
	return _attack.is_charging()


## Id (ContentDB) del ataque en curso, o AttackData.NO_ID si no hay ninguno.
func get_attack_id() -> int:
	return _attack.get_attack_id()


## Numero del ultimo ataque que disparo (sube 1 con cada uno; 0 = aun ninguno).
func get_attack_seq() -> int:
	return _attack.attack_seq


func get_attack_controller() -> AttackController:
	return _attack


func get_hitbox() -> Hitbox:
	return _hitbox


## Los tres hurtbox (cabeza, pecho, cadera), en el orden de Hurtbox.SEGMENTS.
func get_hurtboxes() -> Array[Hurtbox]:
	return _hurtboxes


func set_life_id(value: int) -> void:
	life_id = value
	for hurtbox: Hurtbox in _hurtboxes:
		hurtbox.life_id = value


## Hace que mire a un lado (+1 derecha, -1 izquierda) sin moverse. Con un jugador al mando vale
## hasta que mueva el mando hacia el otro lado.
func set_facing(direction: int) -> void:
	facing = -1 if direction < 0 else 1
	_locomotion.facing = facing


## Un tick del ataque: lee el boton, enciende o apaga el hitbox y pone la pose de ataque sobre la de
## la locomocion. `standing_still`: de pie y sin moverse (entonces el ataque tambien coloca las piernas).
func _update_attack(stunned: bool, standing_still: bool) -> void:
	var previous_seq: int = _attack.attack_seq
	_attack.update(input, stunned)
	if _attack.attack_seq != previous_seq:
		_hitbox.arm(_attack.get_attack(), _attack.attack_seq)
	var active: bool = _attack.is_hitbox_active()
	if active:
		_hitbox.place(_get_hitbox_origin(), facing)
	_hitbox.set_active(active)
	if not stunned:
		_target_pose = _attack.apply_pose(_target_pose, standing_still)


## De donde sale el hitbox: en horizontal, del centro de masas; en vertical, de la altura del pecho.
## No se usa la cadera en horizontal porque retrocede varios px cuando el brazo sale disparado hacia
## delante (el cuerpo compensa), y el alcance del ataque se acortaria justo al golpear. El centro de
## masas no se mueve por eso; de pie y quieto queda a menos de 2 px de la cadera.
func _get_hitbox_origin() -> Vector2:
	return Vector2(get_center_of_mass().x, get_center().y + _hitbox_offset.y)


func _on_victim_hit(hurtbox: Hurtbox) -> void:
	var proposal: HitProposal = HitProposal.new()
	proposal.attacker_id = player_id
	proposal.attacker_life = life_id
	proposal.victim_id = hurtbox.player_id
	proposal.victim_life = hurtbox.life_id
	proposal.attack_id = _hitbox.attack_id
	proposal.attack_seq = _hitbox.attack_seq
	proposal.hit_position = _hitbox.get_contact_point(hurtbox.global_position)
	proposal.facing = _hitbox.facing
	hit_proposed.emit(proposal)


## Hurtbox sobre la cabeza, el pecho y la cadera (siguen a sus cuerpos), el hitbox y los ataques sin arma.
func _build_combat(config: StickmanConfig) -> void:
	_hurtboxes = Hurtbox.create_set(config, player_id, self)
	for hurtbox: Hurtbox in _hurtboxes:
		hurtbox.life_id = life_id
		segments[hurtbox.segment_id].add_child(hurtbox)
	_hitbox = Hitbox.create(player_id)
	add_child(_hitbox)
	_hitbox.victim_hit.connect(_on_victim_hit)
	_hitbox_offset = Vector2(0.0, config.get_center_offsets()[Segment.Id.CHEST].y)
	_attack.setup(
		ContentDB.get_attack(ContentDB.ATTACK_JAB),
		ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH),
	)


## Fuerza muscular que se aplica de verdad en este tick: la base, reducida por el aturdimiento.
func get_effective_strength() -> float:
	return compute_strength(_config, muscle_strength, _hitstun_ticks_left, _recover_ticks_left)


## Aturdido: fuerza minima. Al terminar, sube en rampa lineal hasta la base durante `hitstun_recover_ticks`.
static func compute_strength(
	config: StickmanConfig,
	base: float,
	hitstun_ticks_left: int,
	recover_ticks_left: int,
) -> float:
	var stunned: float = minf(base, config.hitstun_strength)
	if hitstun_ticks_left > 0:
		return stunned
	if recover_ticks_left <= 0 or config.hitstun_recover_ticks <= 0:
		return base
	var progress: float = 1.0 - float(recover_ticks_left) / config.hitstun_recover_ticks
	return lerpf(stunned, base, progress)


## Segmento cuyo centro esta mas cerca de un punto del mundo.
func get_nearest_segment(point: Vector2) -> Segment:
	var nearest: Segment = segments[0]
	for segment: Segment in segments:
		if segment.global_position.distance_squared_to(point) < nearest \
				.global_position \
				.distance_squared_to(point):
			nearest = segment
	return nearest


func _apply_jump_action(action: Jump.Action) -> void:
	match action:
		Jump.Action.GROUND_JUMP:
			_set_vertical_speed(-_config.jump_speed)
			jumped.emit(false)
		Jump.Action.AIR_JUMP:
			_set_vertical_speed(-_config.air_jump_speed)
			jumped.emit(true)
		Jump.Action.DROP:
			_drop_ticks_left = _config.drop_ticks
			dropped.emit()


## Fija la velocidad vertical de los 11 cuerpos a la vez (conservando la horizontal de cada uno):
## todos salen igual y las articulaciones no se estiran.
func _set_vertical_speed(speed_y: float) -> void:
	for segment: Segment in segments:
		segment.linear_velocity = Vector2(segment.linear_velocity.x, speed_y)


## Plataformas atravesables: una plataforma solo es solida para el stickman cuando todo su cuerpo esta
## por encima de ella. Asi se sube saltando a traves, se camina por debajo sin chocar y, al pedir
## "bajar", se suelta durante un momento. Usa la plataforma mas cercana bajo la cadera.
func _update_oneway() -> void:
	if _drop_ticks_left > 0:
		_drop_ticks_left -= 1
		set_oneway_enabled(false)
		return
	var distance: float = _balance.get_oneway_distance()
	if distance == Balance.NO_GROUND:
		set_oneway_enabled(false)
		return
	# Cuanto queda el punto mas bajo del cuerpo por debajo de la parte superior de la plataforma.
	var depth: float = get_bottom_y() - (get_center().y + distance)
	if is_oneway_enabled():
		set_oneway_enabled(depth <= _config.oneway_release_depth)
	else:
		var rising: bool = get_velocity().y < ONEWAY_RISING_SPEED
		set_oneway_enabled(depth <= _config.oneway_rest_tolerance and not rising)


## Verdadero si hay suelo bajo la cadera a la altura de estar de pie.
func is_grounded() -> bool:
	return _balance.is_grounded()


## Distancia (px) de la cadera al suelo que tiene debajo, o INF si no hay suelo al alcance.
func get_ground_distance() -> float:
	return _balance.get_ground_distance()


## Fija la pose objetivo (11 angulos de PoseLibrary). Los musculos tiran hacia ella en cada tick.
func set_target_pose(pose: PackedFloat32Array) -> void:
	if pose.size() != Segment.COUNT:
		push_error("Stickman: la pose necesita %d angulos" % Segment.COUNT)
		return
	_target_pose = pose


## Activa o desactiva la colision con las plataformas atravesables (capa world_oneway) en todos los
## cuerpos. No se usa one_way_collision: un ragdoll de 11 cuerpos quedaria a horcajadas.
func set_oneway_enabled(enabled: bool) -> void:
	# Solo al cambiar: reasignar la mascara en cada tick hace que Godot Physics rehaga los contactos.
	if enabled == is_oneway_enabled():
		return
	var mask: int = Layers.WORLD if enabled else Layers.WORLD_SOLID
	for segment: Segment in segments:
		segment.collision_mask = mask


func is_oneway_enabled() -> bool:
	return (segments[Segment.Id.HIP].collision_mask & Layers.WORLD_ONEWAY) != 0


## Desplaza los 11 cuerpos a la vez sin cambiar sus velocidades (Blink). La raiz no se mueve: se
## escribe el transform de cada cuerpo en el servidor de fisicas, todos en el mismo tick, para que
## las articulaciones no vean un estiron. Llamar desde _physics_process.
func teleport(offset: Vector2) -> void:
	for segment: Segment in segments:
		var moved: Transform2D = segment.global_transform.translated(offset)
		PhysicsServer2D.body_set_state(
			segment.get_rid(),
			PhysicsServer2D.BODY_STATE_TRANSFORM,
			moved,
		)


## Coordenada Y global del punto mas bajo del cuerpo (Y crece hacia abajo), contando la forma de
## colision de cada segmento en su orientacion actual.
func get_bottom_y() -> float:
	var bottom: float = -INF
	for id: int in Segment.COUNT:
		var segment: Segment = segments[id]
		var radius: float = _config.radii[id]
		var reach: float = radius
		if id != Segment.Id.HEAD:
			# Una capsula es un segmento de largo (altura - 2 radios) engordado un radio.
			var half_core: float = _config.capsule_heights[id] * 0.5 - radius
			reach += absf(cos(segment.global_rotation)) * half_core
		bottom = maxf(bottom, segment.global_position.y + reach)
	return bottom


## Fija la misma velocidad lineal en todos los cuerpos: el ragdoll se traslada rigido y las
## articulaciones no se estiran.
func set_uniform_velocity(velocity: Vector2) -> void:
	for segment: Segment in segments:
		segment.linear_velocity = velocity


## Error angular medio (rad) entre la pose actual y la objetivo.
func get_pose_error() -> float:
	return _muscles.get_mean_error(_target_pose, facing)


## Mayor exceso (rad) de una articulacion fuera de su rango permitido.
func get_max_limit_excess() -> float:
	return _limits.get_max_excess(facing)


## Velocidad angular media (rad/s, en valor absoluto) de los segmentos.
func get_mean_angular_speed() -> float:
	var total: float = 0.0
	for segment: Segment in segments:
		total += absf(segment.angular_velocity)
	return total / segments.size()


## Posicion del personaje: el centro de la cadera.
func get_center() -> Vector2:
	return segments[Segment.Id.HIP].global_position


## Centro de masas de los 11 cuerpos. No cambia porque el stickman mueva un brazo o una pierna.
func get_center_of_mass() -> Vector2:
	var weighted: Vector2 = Vector2.ZERO
	for segment: Segment in segments:
		weighted += segment.global_position * segment.mass
	return weighted / _total_mass


## Velocidad del centro de masas.
func get_velocity() -> Vector2:
	var momentum: Vector2 = Vector2.ZERO
	for segment: Segment in segments:
		momentum += segment.linear_velocity * segment.mass
	return momentum / _total_mass


## Pose actual: x, y y rotacion global de cada segmento, en orden de Segment.Id.
func get_pose() -> PackedFloat32Array:
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		var segment: Segment = segments[id]
		pose[id * 3] = segment.global_position.x
		pose[id * 3 + 1] = segment.global_position.y
		pose[id * 3 + 2] = segment.global_rotation
	return pose


## Distancia (px) entre los dos lados de la articulacion que mas se ha separado. 0 = ragdoll intacto.
func get_max_joint_separation() -> float:
	var worst: float = 0.0
	for index: int in StickmanConfig.JOINT_COUNT:
		worst = maxf(worst, get_joint_separation(index))
	return worst


## Distancia (px) entre los dos lados de una articulacion (indice de StickmanConfig.Joint).
func get_joint_separation(index: int) -> float:
	var parent: Segment = segments[StickmanConfig.JOINT_PARENT[index]]
	var child: Segment = segments[StickmanConfig.JOINT_CHILD[index]]
	return parent.to_global(_anchors_parent[index]).distance_to(
		child.to_global(_anchors_child[index])
	)


## Velocidad lineal mas alta entre todos los segmentos.
func get_max_segment_speed() -> float:
	var fastest: float = 0.0
	for segment: Segment in segments:
		fastest = maxf(fastest, segment.linear_velocity.length())
	return fastest


## Verdadero si algun cuerpo tiene posicion, rotacion o velocidad no finita (NaN o infinito).
func has_invalid_state() -> bool:
	for segment: Segment in segments:
		var position_ok: bool = (
			segment.global_position.is_finite() and is_finite(segment.global_rotation)
		)
		var velocity_ok: bool = (
			segment.linear_velocity.is_finite() and is_finite(segment.angular_velocity)
		)
		if not (position_ok and velocity_ok):
			return true
	return false


func _store_anchors() -> void:
	var centers: PackedVector2Array = _config.get_center_offsets()
	var pivots: PackedVector2Array = _config.get_pivot_offsets()
	_anchors_parent.resize(StickmanConfig.JOINT_COUNT)
	_anchors_child.resize(StickmanConfig.JOINT_COUNT)
	for index: int in StickmanConfig.JOINT_COUNT:
		# De pie todos los cuerpos tienen rotacion 0: el ancla local es la diferencia de posiciones.
		_anchors_parent[index] = pivots[index] - centers[StickmanConfig.JOINT_PARENT[index]]
		_anchors_child[index] = pivots[index] - centers[StickmanConfig.JOINT_CHILD[index]]
