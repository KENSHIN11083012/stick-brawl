class_name StickmanBuilder
extends RefCounted
## Construye por codigo los cuerpos y las articulaciones de un stickman a partir de su configuracion.
## Todo se crea como hijo directo de `root` y ANTES de que `root` entre al arbol: asi los cuerpos y los
## pivotes aparecen ya en su sitio y las articulaciones no dan un tiron inicial.


## Crea los 11 cuerpos como hijos de `root`, en orden de Segment.Id y en pose de pie.
static func build_segments(root: Node2D, config: StickmanConfig, player_id: int) -> Array[Segment]:
	var centers: PackedVector2Array = config.get_center_offsets()
	var segments: Array[Segment] = []
	for id: int in Segment.COUNT:
		var segment: Segment = Segment.new()
		segment.name = Segment.NAMES[id]
		segment.segment_id = id as Segment.Id
		segment.position = centers[id]
		segment.mass = config.masses[id]
		segment.inertia = config.get_inertia(id)
		segment.can_sleep = false
		segment.continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
		segment.angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
		segment.angular_damp = config.angular_damps[id]
		segment.max_linear_speed = config.max_linear_speed
		segment.max_angular_speed = config.max_angular_speed
		# Capa propia del jugador y mascara solo de mundo: sin auto-colision y sin chocar con otros jugadores.
		segment.collision_layer = Layers.body(player_id)
		segment.collision_mask = Layers.WORLD

		var material: PhysicsMaterial = PhysicsMaterial.new()
		material.friction = config.frictions[id]
		material.bounce = 0.0
		segment.physics_material_override = material

		var shape_node: CollisionShape2D = CollisionShape2D.new()
		shape_node.name = "Shape"
		shape_node.shape = _make_shape(config, id)
		segment.add_child(shape_node)

		root.add_child(segment)
		segments.append(segment)
	return segments


## Crea las 10 articulaciones como hijas de `root`, cada una en la posicion de su pivote.
## Sin limites angulares ni motor: en Godot Physics estan rotos y van por script.
static func build_joints(
	root: Node2D,
	config: StickmanConfig,
	segments: Array[Segment],
) -> Array[PinJoint2D]:
	var pivots: PackedVector2Array = config.get_pivot_offsets()
	var joints: Array[PinJoint2D] = []
	for index: int in StickmanConfig.JOINT_COUNT:
		var joint: PinJoint2D = PinJoint2D.new()
		joint.name = "Joint%s" % StickmanConfig.JOINT_NAMES[index]
		joint.position = pivots[index]
		joint.node_a = NodePath("../%s" % segments[StickmanConfig.JOINT_PARENT[index]].name)
		joint.node_b = NodePath("../%s" % segments[StickmanConfig.JOINT_CHILD[index]].name)
		joint.softness = 0.0
		root.add_child(joint)
		joints.append(joint)
	return joints


static func _make_shape(config: StickmanConfig, id: int) -> Shape2D:
	if id == Segment.Id.HEAD:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = config.radii[id]
		return circle
	var capsule: CapsuleShape2D = CapsuleShape2D.new()
	capsule.radius = config.radii[id]
	capsule.height = config.capsule_heights[id]
	return capsule
