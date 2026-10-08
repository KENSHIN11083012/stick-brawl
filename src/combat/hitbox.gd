class_name Hitbox
extends Area2D
## Zona con la que golpea el ataque de un stickman. Solo existe en los stickmen simulados (el PC del
## atacante es el que detecta): capa `hitbox`, mascara `hurtbox`, y `monitoring` encendido solo en los
## ticks activos del ataque.
##
## Forma: una capsula tumbada que va, a la altura del pecho, desde el centro del atacante hasta `reach`
## px por delante (AttackData.reach), con medio grosor `hitbox_radius`. No sigue al puno: depende solo
## de donde esta el atacante y hacia donde mira, asi que el alcance es el del dato y no cambia con lo
## que tarde el brazo en estirarse. Empieza en el propio atacante para que tambien alcance a un rival
## que este encima de el (los cuerpos de jugadores distintos no chocan). "El centro del atacante" es,
## en horizontal, su centro de masas (lo decide Stickman al colocarlo).
##
## Avisa una sola vez por victima y ataque (victim_hit), aunque solapen varios hurtbox de esa victima
## o el solape dure varios ticks. Nunca avisa de los hurtbox de su dueno ni de un jugador que se esta
## liberando.

## Un hurtbox de otro jugador entro en el hitbox durante el ataque actual (una vez por victima).
signal victim_hit(hurtbox: Hurtbox)

## Jugador que ataca.
var owner_player_id: int = -1
## Ataque para el que esta preparado: id (ContentDB) y numero de ataque del atacante.
var attack_id: int = AttackData.NO_ID
var attack_seq: int = 0
## Hacia donde apuntaba la ultima vez que se coloco (+1 derecha, -1 izquierda).
var facing: int = 1
## Veces que solapo un hurtbox de su propio dueno y se descarto (para las pruebas).
var own_overlaps: int = 0

var _capsule: CapsuleShape2D = CapsuleShape2D.new()
var _origin: Vector2 = Vector2.ZERO
var _reach: float = 0.0
var _victims: Dictionary[int, bool] = { }


static func create(p_owner_player_id: int) -> Hitbox:
	var hitbox: Hitbox = Hitbox.new()
	hitbox.name = "Hitbox"
	hitbox.owner_player_id = p_owner_player_id
	hitbox.collision_layer = Layers.HITBOX
	hitbox.collision_mask = Layers.HURTBOX
	hitbox.monitoring = false
	hitbox.monitorable = false
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "Shape"
	shape_node.shape = hitbox._capsule
	# La capsula se crea de pie: girada un cuarto de vuelta queda tumbada. Es simetrica, asi que
	# vale igual mirando a un lado que al otro (nunca se usa escala negativa).
	shape_node.rotation = PI * 0.5
	hitbox.add_child(shape_node)
	hitbox.area_entered.connect(hitbox._on_area_entered)
	return hitbox


## Prepara el hitbox para un ataque nuevo: su forma y a quien ha golpeado ya (a nadie).
func arm(attack: AttackData, p_attack_seq: int) -> void:
	attack_id = attack.id
	attack_seq = p_attack_seq
	_victims.clear()
	_reach = attack.reach
	# El radio nunca puede pasar de media altura: al crecer se cambia antes la altura y al encoger, el radio.
	if attack.reach >= _capsule.height:
		_capsule.height = attack.reach
		_capsule.radius = attack.hitbox_radius
	else:
		_capsule.radius = attack.hitbox_radius
		_capsule.height = attack.reach


## Coloca el hitbox: `origin` es el punto del atacante del que sale (su centro, a la altura del
## pecho) y `p_facing` hacia donde mira.
func place(origin: Vector2, p_facing: int) -> void:
	facing = -1 if p_facing < 0 else 1
	_origin = origin
	global_position = origin + Vector2(facing * _reach * 0.5, 0.0)


## Enciende o apaga la deteccion. Solo actua al cambiar.
func set_active(active: bool) -> void:
	if monitoring != active:
		monitoring = active


func is_active() -> bool:
	return monitoring


func get_reach() -> float:
	return _reach


func get_radius() -> float:
	return _capsule.radius


## Punto del hitbox mas cercano a `target` (el centro del hurtbox golpeado): donde "da" el golpe.
func get_contact_point(target: Vector2) -> Vector2:
	var radius: float = _capsule.radius
	var near_x: float = _origin.x + facing * radius
	var far_x: float = _origin.x + facing * (_reach - radius)
	var on_axis: Vector2 = Vector2(
		clampf(target.x, minf(near_x, far_x), maxf(near_x, far_x)),
		_origin.y,
	)
	return on_axis + (target - on_axis).limit_length(radius)


func _on_area_entered(area: Area2D) -> void:
	var hurtbox: Hurtbox = area as Hurtbox
	if hurtbox == null:
		return
	if hurtbox.player_id == owner_player_id:
		own_overlaps += 1
		return
	if _victims.has(hurtbox.player_id) or not hurtbox.is_targetable():
		return
	_victims[hurtbox.player_id] = true
	victim_hit.emit(hurtbox)
