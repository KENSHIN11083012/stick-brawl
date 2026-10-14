extends Scenario
## Sonda del motor de fisicas (Rapier 2D) para las plataformas que se mueven: de que forma hay que
## mover un cuerpo para que lleve consigo lo que tiene encima. Una caja suelta (1 kg, friccion 1)
## posada sobre cada plataforma, que va y viene 240 px en 4 s (un coseno), primero en horizontal y
## luego en vertical. Se prueban cinco maneras de moverla:
##   anim_sync    AnimatableBody2D con sync_to_physics, poniendole la posicion en cada tick
##   anim_free    AnimatableBody2D sin sync_to_physics, igual
##   static_vel   StaticBody2D recolocado en cada tick, con constant_linear_velocity = su velocidad
##   static_tp    StaticBody2D recolocado en cada tick y nada mas (control: no deberia arrastrar)
##   frozen       RigidBody2D congelado en modo cinematico, recolocado en cada tick
## y una cinta: un cuerpo quieto con constant_linear_velocity (StaticBody2D y AnimatableBody2D).
##
## De cada una se anota cuanto se aparta la caja de su sitio sobre la plataforma (arrastre, px) y
## cuanto se separa o se hunde (px). Se EXIGE solo lo que usa el juego (lo que se mueve es un
## AnimatableBody2D con sync_to_physics; la cinta, un StaticBody2D con constant_linear_velocity): si
## otra version del motor deja de cumplirlo, las plataformas no valen.
##
## Medido con Rapier 2D 0.36.0 (arrastre en horizontal / separacion en vertical, px): anim_sync
## 0.03 / 0.03; anim_free y frozen 1.57 / 1.57 (el nodo va un tick por delante del motor); static_vel
## 13.7 / 8.9; static_tp, la caja se queda atras y se cae. Cinta: 120 px/s con StaticBody2D, 0 con
## AnimatableBody2D.

signal stepped

const KINDS: PackedStringArray = ["anim_sync", "anim_free", "static_vel", "static_tp", "frozen"]
const PLATFORM_SIZE: Vector2 = Vector2(220.0, 32.0)
const BOX_SIZE: float = 24.0
const SPACING: float = 620.0
const TRAVEL: float = 240.0
const PERIOD_TICKS: int = 480
const SETTLE_TICKS: int = 90
const STAGE_TICKS: int = 960
const BELT_SPEED: float = 120.0
const BELT_TICKS: int = 240
const MAX_DRAG: float = 3.0
const MAX_LIFT: float = 1.5
const MIN_BELT_RATIO: float = 0.9

var _bodies: Array[PhysicsBody2D] = []
var _homes: PackedVector2Array = PackedVector2Array()
var _boxes: Array[RigidBody2D] = []
var _axis: Vector2 = Vector2.ZERO
var _moving: bool = false
var _move_tick: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 2 * (SETTLE_TICKS + STAGE_TICKS) + SETTLE_TICKS + 2 * BELT_TICKS + 60


func setup() -> void:
	frame_camera(Rect2(-400.0, -500.0, SPACING * KINDS.size() + 600.0, 900.0))
	for index: int in KINDS.size():
		var home: Vector2 = Vector2(index * SPACING, 0.0)
		_homes.append(home)
		_bodies.append(_make_platform(KINDS[index], home))
	_run()


func step(_tick: int) -> void:
	if is_done():
		return
	if _moving:
		_move_tick += 1
		_move_platforms()
	stepped.emit()


func _run() -> void:
	await _wait(2)
	await _stage("h", Vector2.RIGHT)
	await _stage("v", Vector2.DOWN)
	await _belt()
	finish(_problems.is_empty(), "; ".join(_problems))


## Una etapa: cajas nuevas, se posan, y las plataformas van y vienen dos veces por `axis`.
func _stage(label: String, axis: Vector2) -> void:
	_axis = axis
	_move_tick = 0
	_reset_platforms()
	_drop_boxes()
	await _wait(SETTLE_TICKS)
	var rest: PackedVector2Array = PackedVector2Array()
	for index: int in KINDS.size():
		rest.append(_boxes[index].global_position - _bodies[index].global_position)
	var drag: PackedFloat32Array = PackedFloat32Array()
	var lift: PackedFloat32Array = PackedFloat32Array()
	drag.resize(KINDS.size())
	lift.resize(KINDS.size())
	_moving = true
	for tick: int in STAGE_TICKS:
		await stepped
		for index: int in KINDS.size():
			var offset: Vector2 = (
				_boxes[index].global_position - _bodies[index].global_position - rest[index]
			)
			drag[index] = maxf(drag[index], absf(offset.x))
			lift[index] = maxf(lift[index], absf(offset.y))
	_moving = false
	for index: int in KINDS.size():
		metrics["%s_%s_drag_px" % [label, KINDS[index]]] = snappedf(drag[index], 0.01)
		metrics["%s_%s_lift_px" % [label, KINDS[index]]] = snappedf(lift[index], 0.01)
	# Lo que usa el juego.
	_expect(
		drag[0] <= MAX_DRAG and lift[0] <= MAX_LIFT,
		"%s: sobre un AnimatableBody2D con sync_to_physics la caja se aparta %.1f px y se separa %.1f"
		% [label, drag[0], lift[0]],
	)


## La cinta: un cuerpo quieto con constant_linear_velocity. La caja debe acabar yendo a la velocidad
## de la cinta. Vale con un StaticBody2D (lo que usa el juego, y lo que se exige); con un
## AnimatableBody2D quieto no arrastra nada (solo se anota). La caja se despierta a mano: dormida
## sobre una cinta que se enciende no se entera (las del juego estan siempre encendidas).
func _belt() -> void:
	_reset_platforms()
	_drop_boxes()
	await _wait(SETTLE_TICKS)
	for index: int in [2, 0]:
		var belt: StaticBody2D = _bodies[index] as StaticBody2D
		var box: RigidBody2D = _boxes[index]
		var start_x: float = box.global_position.x
		belt.constant_linear_velocity = Vector2(BELT_SPEED, 0.0)
		box.sleeping = false
		var top_speed: float = 0.0
		for tick: int in BELT_TICKS:
			await stepped
			if box.global_position.x - start_x < PLATFORM_SIZE.x * 0.4:
				top_speed = maxf(top_speed, box.linear_velocity.x)
		belt.constant_linear_velocity = Vector2.ZERO
		var label: String = "belt_%s" % KINDS[index]
		metrics["%s_speed_px_s" % label] = snappedf(top_speed, 0.1)
		metrics["%s_travel_px" % label] = snappedf(box.global_position.x - start_x, 0.1)
		_expect(
			index != 2 or top_speed >= BELT_SPEED * MIN_BELT_RATIO,
			"cinta: la caja llega a %.0f px/s (la cinta va a %.0f)" % [top_speed, BELT_SPEED],
		)


func _move_platforms() -> void:
	var phase: float = TAU * _move_tick / PERIOD_TICKS
	var offset: Vector2 = _axis * TRAVEL * (0.5 - 0.5 * cos(phase))
	var speed: Vector2 = _axis * TRAVEL * 0.5 * sin(phase) * TAU / PERIOD_TICKS \
			* Engine.physics_ticks_per_second
	for index: int in KINDS.size():
		_bodies[index].global_position = _homes[index] + offset
		if KINDS[index] == "static_vel":
			(_bodies[index] as StaticBody2D).constant_linear_velocity = speed


func _reset_platforms() -> void:
	for index: int in KINDS.size():
		_bodies[index].global_position = _homes[index]
		if KINDS[index] == "static_vel":
			(_bodies[index] as StaticBody2D).constant_linear_velocity = Vector2.ZERO


func _drop_boxes() -> void:
	for box: RigidBody2D in _boxes:
		box.queue_free()
	_boxes.clear()
	for index: int in KINDS.size():
		var box: RigidBody2D = RigidBody2D.new()
		box.collision_layer = Layers.WEAPON_LOOSE
		box.collision_mask = Layers.WORLD_SOLID
		box.mass = 1.0
		var material: PhysicsMaterial = PhysicsMaterial.new()
		material.friction = 1.0
		box.physics_material_override = material
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = Vector2.ONE * BOX_SIZE
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		shape_node.shape = shape
		box.add_child(shape_node)
		box.position = _homes[index] + Vector2(0.0, -(PLATFORM_SIZE.y + BOX_SIZE) * 0.5 - 1.0)
		get_world_slot("Entities").add_child(box)
		_boxes.append(box)


func _make_platform(kind: String, home: Vector2) -> PhysicsBody2D:
	var body: PhysicsBody2D = null
	match kind:
		"anim_sync", "anim_free":
			var animatable: AnimatableBody2D = AnimatableBody2D.new()
			animatable.sync_to_physics = kind == "anim_sync"
			body = animatable
		"frozen":
			var rigid: RigidBody2D = RigidBody2D.new()
			rigid.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
			rigid.freeze = true
			body = rigid
		_:
			body = StaticBody2D.new()
	body.collision_layer = Layers.WORLD_SOLID
	body.collision_mask = 0
	var material: PhysicsMaterial = PhysicsMaterial.new()
	material.friction = 1.0
	if body is StaticBody2D:
		(body as StaticBody2D).physics_material_override = material
	else:
		(body as RigidBody2D).physics_material_override = material
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = PLATFORM_SIZE
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	body.add_child(shape_node)
	body.position = home
	get_world_slot("LevelSlot").add_child(body)
	return body


func _wait(ticks: int) -> void:
	for index: int in ticks:
		await stepped


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)
