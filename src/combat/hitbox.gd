class_name Hitbox
extends Area2D
## Zona con la que golpea el ataque de un stickman. Solo existe en los stickmen simulados (el PC del
## atacante es el que detecta): capa `hitbox`, mascara `hurtbox`, y `monitoring` encendido solo en los
## ticks activos del ataque.
##
## Forma: una capsula que va, desde el centro del atacante a la altura del pecho, hasta `reach` px en
## la direccion del ataque (AttackData.reach), con medio grosor `hitbox_radius`. Sin direccion de
## apuntado va tumbada hacia donde mira el atacante; apuntando, se orienta hacia donde apunta (hacia
## arriba, en diagonal...). No sigue al puno: depende solo de donde esta el atacante y hacia donde
## ataca, asi que el alcance es el del dato y no cambia con lo que tarde el brazo en estirarse. Empieza en el propio atacante para que tambien alcance a un rival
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
## Lado hacia el que golpeaba la ultima vez que se coloco (+1 derecha, -1 izquierda).
var facing: int = 1
## Direccion (unitaria) en la que se coloco la ultima vez: el eje de la capsula.
var direction: Vector2 = Vector2.RIGHT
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
## pecho), `p_facing` el lado hacia el que golpea y `aim` la direccion del ataque. Sin `aim` (cero)
## va en horizontal hacia `p_facing`.
func place(origin: Vector2, p_facing: int, aim: Vector2 = Vector2.ZERO) -> void:
	facing = -1 if p_facing < 0 else 1
	_origin = origin
	if aim == Vector2.ZERO:
		direction = Vector2(facing, 0.0)
		rotation = 0.0
	else:
		direction = aim.normalized()
		# La capsula esta tumbada a lo largo del eje X del nodo: girar el nodo la orienta.
		rotation = direction.angle()
	global_position = origin + direction * (_reach * 0.5)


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
	var along: float = clampf((target - _origin).dot(direction), radius, _reach - radius)
	var on_axis: Vector2 = _origin + direction * along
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
