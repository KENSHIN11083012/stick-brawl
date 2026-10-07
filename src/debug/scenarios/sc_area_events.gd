extends Scenario
## Comprueba la deteccion de golpes que necesita el combate: un hitbox (Area2D que detecta) cruza a
## 1200 px/s un hurtbox (Area2D que solo se deja detectar) montado sobre un cuerpo dinamico y otro
## movido por script (como el de un titere remoto). Cada pasada debe dar exactamente 1 deteccion,
## el hurtbox no debe emitir nada y un rayo con collide_with_areas debe encontrarlo.

const PASSES_PER_TARGET: int = 20
const PASS_TICKS: int = 40
const HITBOX_SPEED: float = 1200.0
const TRAVEL_HALF: float = 200.0
const DYNAMIC_Y: float = -100.0
const SCRIPTED_Y: float = 100.0
const HITBOX_RADIUS: float = 10.0
const HURTBOX_SIZE: Vector2 = Vector2(20.0, 50.0)

var _hitbox: Area2D = null
var _dynamic_hurtbox: Area2D = null
var _scripted_hurtbox: Area2D = null
var _hits_this_pass: int = 0
var _exact_passes: Array[int] = [0, 0]
var _hurtbox_emissions: int = 0
var _direction: float = 1.0


func max_ticks() -> int:
	return PASSES_PER_TARGET * 2 * PASS_TICKS + 2


func setup() -> void:
	frame_camera(Rect2(-400.0, -300.0, 800.0, 600.0))
	var entities: Node = get_world_slot("Entities")

	var body: RigidBody2D = RigidBody2D.new()
	body.position = Vector2(0.0, DYNAMIC_Y)
	body.gravity_scale = 0.0
	body.can_sleep = false
	body.collision_layer = Layers.BODY_P2
	body.collision_mask = 0
	var capsule: CapsuleShape2D = CapsuleShape2D.new()
	capsule.radius = 6.0
	capsule.height = 40.0
	var body_shape: CollisionShape2D = CollisionShape2D.new()
	body_shape.shape = capsule
	body.add_child(body_shape)
	_dynamic_hurtbox = _make_hurtbox()
	body.add_child(_dynamic_hurtbox)
	entities.add_child(body)
	body.angular_velocity = 1.0

	_scripted_hurtbox = _make_hurtbox()
	_scripted_hurtbox.position = Vector2(0.0, SCRIPTED_Y)
	entities.add_child(_scripted_hurtbox)

	_hitbox = Area2D.new()
	_hitbox.collision_layer = Layers.HITBOX
	_hitbox.collision_mask = Layers.HURTBOX
	_hitbox.monitoring = true
	_hitbox.monitorable = false
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = HITBOX_RADIUS
	var hit_shape: CollisionShape2D = CollisionShape2D.new()
	hit_shape.shape = circle
	_hitbox.add_child(hit_shape)
	_hitbox.position = Vector2(-TRAVEL_HALF, DYNAMIC_Y)
	_hitbox.area_entered.connect(_on_hitbox_area_entered)
	entities.add_child(_hitbox)


func step(tick: int) -> void:
	# El hurtbox "de titere" se mueve por script cada tick, como hara puppet_driver.
	_scripted_hurtbox.position.x = 30.0 * sin(tick * 0.2)
	if tick == 1:
		return
	@warning_ignore("integer_division")
	var pass_index: int = (tick - 2) / PASS_TICKS
	var pass_tick: int = (tick - 2) % PASS_TICKS
	if pass_index >= PASSES_PER_TARGET * 2:
		_report()
		return
	@warning_ignore("integer_division")
	var target: int = pass_index / PASSES_PER_TARGET
	if pass_tick == 0:
		_hits_this_pass = 0
		_direction = 1.0 if pass_index % 2 == 0 else -1.0
		var y: float = DYNAMIC_Y if target == 0 else SCRIPTED_Y
		_hitbox.position = Vector2(-TRAVEL_HALF * _direction, y)
	else:
		_hitbox.position.x += _direction * HITBOX_SPEED / Engine.physics_ticks_per_second
	if pass_tick == PASS_TICKS - 1 and _hits_this_pass == 1:
		_exact_passes[target] += 1


func _report() -> void:
	var ray_hits: int = 0
	var space: PhysicsDirectSpaceState2D = _hitbox.get_world_2d().direct_space_state
	var hurtboxes: Array[Area2D] = [_dynamic_hurtbox, _scripted_hurtbox]
	for hurtbox: Area2D in hurtboxes:
		var y: float = hurtbox.global_position.y
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			Vector2(-TRAVEL_HALF, y),
			Vector2(TRAVEL_HALF, y),
			Layers.HURTBOX,
		)
		query.collide_with_areas = true
		query.collide_with_bodies = false
		var result: Dictionary = space.intersect_ray(query)
		if not result.is_empty() and result["collider"] == hurtbox:
			ray_hits += 1
	metrics["dynamic_exact_passes"] = _exact_passes[0]
	metrics["scripted_exact_passes"] = _exact_passes[1]
	metrics["passes_per_target"] = PASSES_PER_TARGET
	metrics["hurtbox_emissions"] = _hurtbox_emissions
	metrics["ray_hits"] = ray_hits
	var problems: PackedStringArray = PackedStringArray()
	if _exact_passes[0] != PASSES_PER_TARGET:
		problems.append(
			"hurtbox sobre cuerpo dinamico: %d de %d pasadas exactas"
			% [_exact_passes[0], PASSES_PER_TARGET]
		)
	if _exact_passes[1] != PASSES_PER_TARGET:
		problems.append(
			"hurtbox movido por script: %d de %d pasadas exactas"
			% [_exact_passes[1], PASSES_PER_TARGET]
		)
	if _hurtbox_emissions > 0:
		problems.append("el hurtbox emitio %d senales" % _hurtbox_emissions)
	if ray_hits != 2:
		problems.append("el rayo encontro %d de 2 hurtbox" % ray_hits)
	finish(problems.is_empty(), "; ".join(problems))


func _make_hurtbox() -> Area2D:
	var hurtbox: Area2D = Area2D.new()
	hurtbox.collision_layer = Layers.HURTBOX
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = HURTBOX_SIZE
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = rectangle
	hurtbox.add_child(shape)
	hurtbox.area_entered.connect(_on_hurtbox_area_entered)
	return hurtbox


func _on_hitbox_area_entered(_area: Area2D) -> void:
	_hits_this_pass += 1


func _on_hurtbox_area_entered(_area: Area2D) -> void:
	_hurtbox_emissions += 1
