class_name StickmanPuppet
extends Node2D
## Stickman de un jugador que simula OTRO proceso: no tiene cuerpos fisicos ni articulaciones, solo
## la vista, que se mueve con las poses que llegan por red (PuppetDriver), y tres hurtbox (cabeza,
## pecho y cadera) colocados con esa misma pose, para que los ataques de los jugadores de este PC lo
## puedan detectar. No tiene hitbox: sus ataques los detecta su dueno.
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
	result.set_pose(make_standing_pose(config, hip_position))
	result._place_hurtboxes()
	return result


func _physics_process(_delta: float) -> void:
	if _hurtboxes_dirty:
		_place_hurtboxes()


func set_pose(pose: PackedFloat32Array) -> void:
	if pose.size() != StickmanView.POSE_FLOATS:
		return
	_pose = pose
	_view.set_pose(pose)
	_hurtboxes_dirty = true


func get_pose() -> PackedFloat32Array:
	return _pose


## Marcas (RagdollCodec.Flag) de la pose que se muestra. Las pone PuppetDriver con cada pose.
func set_flags(flags: int) -> void:
	_flags = flags


func has_flag(flag: int) -> bool:
	return _flags & flag != 0


## Verdadero mientras su dueno lo tiene aturdido (lanzado o encogido por un golpe): lo mismo que
## Stickman.is_stunned(), visto con el retraso con el que se dibuja el titere.
func is_stunned() -> bool:
	return has_flag(RagdollCodec.Flag.HITSTUN)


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
