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

## Por debajo de esta velocidad vertical (px/s, negativa = hacia arriba) el stickman "esta subiendo".
const ONEWAY_RISING_SPEED: float = -20.0

var player_id: int = -1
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
var _drop_ticks_left: int = 0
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
	return stickman


func _ready() -> void:
	_view.set_pose(get_pose())


func _process(_delta: float) -> void:
	_view.set_pose(get_pose())


func _physics_process(delta: float) -> void:
	# Con entrada de jugador, la locomocion decide velocidad, orientacion y pose. Sin ella (titeres de
	# prueba, escenarios que fijan la pose a mano) se respetan los valores puestos desde fuera.
	if input != null:
		_apply_jump_action(_jump.update(_config, input, is_grounded(), _balance.is_on_oneway()))
		_locomotion.update(_config, input, is_grounded(), get_velocity(), delta)
		move_target_speed = _locomotion.target_speed
		facing = _locomotion.facing
		_target_pose = _locomotion.pose
	_update_oneway()
	# Orden fijo: limites, musculos y equilibrio.
	_limits.apply(facing)
	_muscles.apply(_target_pose, facing, muscle_strength)
	_balance.apply(muscle_strength, move_target_speed)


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
