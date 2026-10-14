class_name StickmanPuppet
extends Node2D
## Stickman de un jugador que simula OTRO proceso: no tiene cuerpos fisicos ni articulaciones, solo
## la vista, que se mueve con las poses que llegan por red (PuppetDriver), y tres hurtbox (cabeza,
## pecho y cadera) colocados con esa misma pose, para que los ataques de los jugadores de este PC lo
## puedan detectar. No tiene hitbox: sus ataques los detecta su dueno.
## Si su dueno tiene el escudo levantado (marca BLOCKING del snapshot y su direccion), lo dibuja con
## el mismo ShieldView que el stickman simulado. El tiempo que le queda no viaja: el titere lo
## estima contando lo que lleva viendolo levantado.
##
## Los hurtbox se colocan en el tick de fisica, no al llegar la pose (que llega una vez por frame
## dibujado): la deteccion ocurre en el paso de fisica, asi que moverlos mas a menudo no sirve (a
## 240 fps serian dos colocaciones por tick) y la pose no cambia entre frames.

var player_id: int = -1
## Vida del jugador a la que pertenece este nodo (la pone SpawnManager). Sus hurtbox la llevan.
var life_id: int = 0:
	set = set_life_id

var _view: StickmanView = null
var _pose: PackedFloat32Array = PackedFloat32Array()
## Marcas del snapshot que se esta mostrando (RagdollCodec.Flag): en suelo, aturdido, atacando...
var _flags: int = 0
var _hurtboxes: Array[Hurtbox] = []
var _hurtboxes_dirty: bool = false
var _shield_view: ShieldView = null
## Direccion del escudo tal como viene en el snapshot (0-255: ver RagdollCodec.pack_direction).
var _shield_byte: int = 0
## Segundos que lleva viendose el escudo levantado (para apagarlo poco a poco).
var _shield_seconds: float = 0.0
## Cuanto mas adelante tiene que llevar el puno un brazo que el otro para fiarse de la pose.
const ARM_SURE_PX: float = 20.0
## Poses seguidas que tienen que contradecir la cuenta de brazos para cambiarla.
const ARM_VOTES: int = 8
## Brazo que da (o dara) el ataque que se ve y si habia un ataque o carga a la vista en el ultimo
## snapshot (ver is_striking_far).
var _far_arm: bool = false
var _was_attack_active: bool = false
var _arm_votes: int = 0
## Segundos que lleva viendose la marca CHARGING (el brillo del brazo sube con ellos).
var _charge_seconds: float = 0.0


## Crea un titere de pie con la cadera en `hip_position`. Hay que anadirlo al arbol despues.
static func create(
	config: StickmanConfig,
	p_player_id: int,
	hip_position: Vector2,
	color: Color,
) -> StickmanPuppet:
	var result: StickmanPuppet = StickmanPuppet.new()
	result.player_id = p_player_id
	result.position = hip_position
	result._view = StickmanView.new()
	result._view.name = "View"
	result._view.setup(config, color)
	result.add_child(result._view)
	# Como la vista, los hurtbox trabajan en coordenadas globales: su contenedor no hereda la
	# posicion del titere.
	var boxes: Node2D = Node2D.new()
	boxes.name = "Hurtboxes"
	boxes.top_level = true
	result.add_child(boxes)
	result._hurtboxes = Hurtbox.create_set(config, p_player_id, result)
	for hurtbox: Hurtbox in result._hurtboxes:
		boxes.add_child(hurtbox)
	result._shield_view = ShieldView.create(color)
	result.add_child(result._shield_view)
	result.set_pose(make_standing_pose(config, hip_position))
	result._place_hurtboxes()
	return result


func _physics_process(_delta: float) -> void:
	if _hurtboxes_dirty:
		_place_hurtboxes()


func _process(delta: float) -> void:
	_shield_seconds = _shield_seconds + delta if is_shielding() else 0.0
	_charge_seconds = _charge_seconds + delta if is_charging() else 0.0
	_refresh_shield_view()


func set_pose(pose: PackedFloat32Array) -> void:
	if pose.size() != StickmanView.POSE_FLOATS:
		return
	_pose = pose
	_view.set_pose(pose)
	_hurtboxes_dirty = true
	_vote_striking_arm()


func get_pose() -> PackedFloat32Array:
	return _pose


## Pose que se esta DIBUJANDO: la de get_pose(), salvo mientras la vista la tiene clavada por un golpe
## (StickmanView.hold_for) o vuelve de ahi. Lo que va pegado al dibujo (el arma en la mano) se coloca
## con esta: si no, mientras la figura esta clavada el arma seguiria al cuerpo de verdad y se saldria
## de la mano (con el impulso del golpe, decenas de px).
func get_drawn_pose() -> PackedFloat32Array:
	if _view != null and _view.is_catching_up():
		var drawn: PackedFloat32Array = _view.get_drawn_pose()
		if drawn.size() == StickmanView.POSE_FLOATS:
			return drawn
	return get_pose()


## Marcas (RagdollCodec.Flag) de la pose que se muestra. Las pone PuppetDriver con cada pose.
func set_flags(flags: int) -> void:
	_flags = flags
	if has_flag(RagdollCodec.Flag.ARMED):
		# Con un arma en la mano el brazo que golpea es siempre el cercano (el del arma), y al
		# soltarla su dueno empieza otra vez por ese brazo (Stickman.set_held_weapon).
		_far_arm = false
		_arm_votes = 0
		_was_attack_active = false
		return
	# Un ataque (o su carga) acaba de terminar: el siguiente lo da el otro brazo.
	var active: bool = has_flag(RagdollCodec.Flag.ATTACKING | RagdollCodec.Flag.CHARGING)
	if _was_attack_active and not active and _attacks_alternate():
		_far_arm = not _far_arm
	_was_attack_active = active


## Compara la cuenta con lo que dice la pose (FxRig.get_pose_arm_lead): mientras la pose, con claridad
## (ARM_SURE_PX), dice otro brazo ARM_VOTES poses seguidas con la marca de ataque o carga puesta, se
## cambia. Una pose a medio swing puede decir cualquier cosa un momento: un solo voto no cambia nada.
func _vote_striking_arm() -> void:
	if has_flag(RagdollCodec.Flag.ARMED):
		return
	if not has_flag(RagdollCodec.Flag.ATTACKING | RagdollCodec.Flag.CHARGING):
		_arm_votes = 0
		return
	var lead: float = FxRig.get_pose_arm_lead(_pose, has_flag(RagdollCodec.Flag.FACING_LEFT))
	if absf(lead) < ARM_SURE_PX or (lead > 0.0) == _far_arm:
		_arm_votes = 0
		return
	_arm_votes += 1
	if _arm_votes >= ARM_VOTES:
		_far_arm = lead > 0.0
		_arm_votes = 0


## Si los ataques de toque alternan de brazo (AttackData.alternate_arms del jab).
static func _attacks_alternate() -> bool:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	return jab != null and jab.alternate_arms


func has_flag(flag: int) -> bool:
	return _flags & flag != 0


## Verdadero mientras su dueno lo tiene aturdido (lanzado o encogido por un golpe): lo mismo que
## Stickman.is_stunned(), visto con el retraso con el que se dibuja el titere.
func is_stunned() -> bool:
	return has_flag(RagdollCodec.Flag.HITSTUN)


## Verdadero mientras su dueno tiene el escudo a la vista (levantandose o levantado), con el retraso
## con el que se dibuja el titere.
func is_shielding() -> bool:
	return has_flag(RagdollCodec.Flag.BLOCKING)


## Verdadero mientras su dueno mantiene el boton de atacar sin golpe en curso (marca CHARGING).
func is_charging() -> bool:
	return has_flag(RagdollCodec.Flag.CHARGING)


## Verdadero si el brazo que golpea (o que carga) es el lejano. No viaja en el snapshot: se sigue la
## cuenta (los ataques alternan de brazo y cada vez que uno acaba, al apagarse la marca ATTACKING o
## CHARGING, toca el otro) y la pose la corrige: ver _vote_striking_arm.
func is_striking_far() -> bool:
	return _far_arm


## Segundos que lleva viendose cargar (0 si no carga). Es una estimacion local: cuanto lleva
## cargando no viaja en el snapshot.
func get_charge_seconds() -> float:
	return _charge_seconds if is_charging() else 0.0


## Direccion del escudo del snapshot que se muestra (0-255). La pone PuppetDriver despues de la pose
## y de las marcas: con ella el dibujo del escudo queda al dia en ese mismo frame.
func set_shield_direction_byte(value: int) -> void:
	_shield_byte = value & 0xFF
	_refresh_shield_view()


## Hacia donde mira el escudo de su dueno (unitaria).
func get_shield_direction() -> Vector2:
	return RagdollCodec.unpack_direction(_shield_byte)


func get_shield_view() -> ShieldView:
	return _shield_view


## Los tres hurtbox (cabeza, pecho, cadera), en el orden de Hurtbox.SEGMENTS.
func get_hurtboxes() -> Array[Hurtbox]:
	return _hurtboxes


func set_life_id(value: int) -> void:
	life_id = value
	for hurtbox: Hurtbox in _hurtboxes:
		hurtbox.life_id = value


## Lleva cada hurtbox a donde la ultima pose pone su segmento.
func _place_hurtboxes() -> void:
	_hurtboxes_dirty = false
	for hurtbox: Hurtbox in _hurtboxes:
		var at: int = hurtbox.segment_id * 3
		hurtbox.position = Vector2(_pose[at], _pose[at + 1])
		hurtbox.rotation = _pose[at + 2]


## Pone el dibujo del escudo como dice el ultimo snapshot mostrado: centrado en el pecho.
func _refresh_shield_view() -> void:
	var chest: int = Segment.Id.CHEST * 3
	var max_seconds: float = ContentDB.get_shield().get_max_hold_seconds()
	var left: float = 1.0 - _shield_seconds / max_seconds if max_seconds > 0.0 else 1.0
	_shield_view.show_state(
		is_shielding(),
		Vector2(_pose[chest], _pose[chest + 1]),
		get_shield_direction(),
		left,
	)


## Posicion del personaje: el centro de la cadera en la ultima pose recibida.
func get_center() -> Vector2:
	return Vector2(_pose[Segment.Id.HIP * 3], _pose[Segment.Id.HIP * 3 + 1])


## Pose de pie (33 numeros: x, y, rotacion por segmento) con la cadera en `hip_position`.
static func make_standing_pose(config: StickmanConfig, hip_position: Vector2) -> PackedFloat32Array:
	var centers: PackedVector2Array = config.get_center_offsets()
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		pose[id * 3] = hip_position.x + centers[id].x
		pose[id * 3 + 1] = hip_position.y + centers[id].y
		pose[id * 3 + 2] = 0.0
	return pose
