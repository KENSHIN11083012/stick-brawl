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
## Golpe a ras de suelo: con un ataque casi horizontal (la direccion se inclina como mucho
## LOW_MAX_SLOPE), una segunda capsula igual, paralela y `low_drop` px mas abajo (a la altura de los
## tobillos del atacante), alcanza a un rival tumbado en el suelo, al que la capsula del pecho pasaria
## por encima. Apuntando claramente arriba o abajo no hace falta y se apaga.
##
## Avisa una sola vez por victima y ataque (victim_hit), aunque solapen varios hurtbox de esa victima
## o el solape dure varios ticks. Nunca avisa de los hurtbox de su dueno ni de un jugador que se esta
## liberando.

## Un hurtbox de otro jugador entro en el hitbox durante el ataque actual (una vez por victima).
signal victim_hit(hurtbox: Hurtbox)

## Inclinacion maxima (componente vertical de la direccion, de 0 a 1) con la que se usa la capsula
## baja: 0.5 = 30 grados sobre o bajo la horizontal.
const LOW_MAX_SLOPE: float = 0.5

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
var _low_capsule: CapsuleShape2D = CapsuleShape2D.new()
var _low_shape: CollisionShape2D = null
## Lo que baja la capsula baja respecto de la del pecho (px), y si esta en uso en esta colocacion.
var _low_drop: float = 0.0
var _low_active: bool = false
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
	hitbox._low_shape = CollisionShape2D.new()
	hitbox._low_shape.name = "LowShape"
	hitbox._low_shape.shape = hitbox._low_capsule
	hitbox._low_shape.rotation = PI * 0.5
	hitbox._low_shape.disabled = true
	hitbox.add_child(hitbox._low_shape)
	hitbox.area_entered.connect(hitbox._on_area_entered)
	return hitbox


## Prepara el hitbox para un ataque nuevo: su forma y a quien ha golpeado ya (a nadie).
func arm(attack: AttackData, p_attack_seq: int) -> void:
	attack_id = attack.id
	attack_seq = p_attack_seq
	_victims.clear()
	_reach = attack.reach
	# El radio nunca puede pasar de media altura: al crecer se cambia antes la altura y al encoger, el radio.
	for capsule: CapsuleShape2D in [_capsule, _low_capsule]:
		if attack.reach >= capsule.height:
			capsule.height = attack.reach
			capsule.radius = attack.hitbox_radius
		else:
			capsule.radius = attack.hitbox_radius
			capsule.height = attack.reach


## Coloca el hitbox: `origin` es el punto del atacante del que sale (su centro, a la altura del
## pecho), `p_facing` el lado hacia el que golpea y `aim` la direccion del ataque. Sin `aim` (cero)
## va en horizontal hacia `p_facing`. `low_drop`: cuanto mas abajo va la capsula baja (los tobillos
## del atacante); 0 = sin capsula baja.
func place(
	origin: Vector2,
	p_facing: int,
	aim: Vector2 = Vector2.ZERO,
	low_drop: float = 0.0,
) -> void:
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
	_low_drop = low_drop
	_low_active = low_drop > 0.0 and absf(direction.y) <= LOW_MAX_SLOPE
	# La capsula baja queda en vertical bajo la del pecho, gire como gire el nodo.
	_low_shape.position = Vector2(0.0, low_drop).rotated(-rotation)
	if _low_shape.disabled == _low_active:
		_low_shape.set_deferred(&"disabled", not _low_active)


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


## Verdadero si en la ultima colocacion se uso la capsula baja (golpe casi horizontal).
func is_low_active() -> bool:
	return _low_active


## Punto del hitbox mas cercano a `target` (el centro del hurtbox golpeado): donde "da" el golpe.
## Con la capsula baja en uso, el de la que este mas cerca.
func get_contact_point(target: Vector2) -> Vector2:
	var point: Vector2 = _contact_on(_origin, target)
	if _low_active:
		var low: Vector2 = _contact_on(_origin + Vector2(0.0, _low_drop), target)
		if low.distance_squared_to(target) < point.distance_squared_to(target):
			point = low
	return point


func _contact_on(start: Vector2, target: Vector2) -> Vector2:
	var radius: float = _capsule.radius
	var along: float = clampf((target - start).dot(direction), radius, _reach - radius)
	var on_axis: Vector2 = start + direction * along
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
