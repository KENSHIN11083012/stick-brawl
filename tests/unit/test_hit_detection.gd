extends GutTest
## Hitbox y hurtbox: como estan montados en el stickman simulado y en el titere, y a quien avisa el
## hitbox. La deteccion de verdad (el motor de fisicas) la prueba el escenario `punch`.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const ATTACKER: int = 0
const VICTIM: int = 1

var _stickman: Stickman
var _victim: StickmanPuppet
var _hitbox: Hitbox
var _hits: Array[Hurtbox] = []
var _proposals: Array[HitProposal] = []


func before_each() -> void:
	_stickman = Stickman.create(CONFIG, ATTACKER, Vector2(100.0, -56.0), Color.WHITE)
	add_child_autofree(_stickman)
	_victim = StickmanPuppet.create(CONFIG, VICTIM, Vector2(160.0, -56.0), Color.WHITE)
	add_child_autofree(_victim)
	_hitbox = _stickman.get_hitbox()
	_hits.clear()
	_proposals.clear()
	_hitbox.victim_hit.connect(_on_victim_hit)
	_stickman.hit_proposed.connect(_on_hit_proposed)


func test_stickman_has_a_hurtbox_on_every_segment() -> void:
	var boxes: Array[Hurtbox] = _stickman.get_hurtboxes()
	assert_eq(boxes.size(), Segment.COUNT, "todo el cuerpo recibe golpes, brazos y piernas tambien")
	for index: int in boxes.size():
		var hurtbox: Hurtbox = boxes[index]
		assert_eq(hurtbox.segment_id, Hurtbox.SEGMENTS[index])
		assert_eq(hurtbox.get_parent(), _stickman.segments[hurtbox.segment_id], "sigue a su cuerpo")
		assert_eq(hurtbox.position, Vector2.ZERO)
		assert_eq(hurtbox.player_id, ATTACKER)
		assert_eq(hurtbox.collision_layer, Layers.HURTBOX, "capa hurtbox")
		assert_eq(hurtbox.collision_mask, 0, "solo se deja detectar")
		assert_false(hurtbox.monitoring)
		assert_true(hurtbox.monitorable, "nunca se desactiva")
		assert_true(hurtbox.is_targetable())


func test_hurtbox_shapes_match_the_body() -> void:
	var boxes: Array[Hurtbox] = _stickman.get_hurtboxes()
	var head: CircleShape2D = (boxes[0].get_node("Shape") as CollisionShape2D).shape as CircleShape2D
	assert_almost_eq(head.radius, CONFIG.radii[Segment.Id.HEAD], 0.001)
	var chest: CapsuleShape2D = (boxes[1].get_node("Shape") as CollisionShape2D).shape as CapsuleShape2D
	assert_almost_eq(chest.radius, CONFIG.radii[Segment.Id.CHEST], 0.001)
	assert_almost_eq(chest.height, CONFIG.capsule_heights[Segment.Id.CHEST], 0.001)
	var hip: CapsuleShape2D = (boxes[2].get_node("Shape") as CollisionShape2D).shape as CapsuleShape2D
	assert_almost_eq(hip.height, CONFIG.capsule_heights[Segment.Id.HIP], 0.001)
	for limb: int in [Segment.Id.FOREARM_NEAR, Segment.Id.SHIN_FAR]:
		var box: Hurtbox = boxes[Hurtbox.SEGMENTS.find(limb)]
		var shape: CapsuleShape2D = (box.get_node("Shape") as CollisionShape2D).shape as CapsuleShape2D
		assert_almost_eq(shape.radius, CONFIG.radii[limb], 0.001, Segment.NAMES[limb])
		assert_almost_eq(shape.height, CONFIG.capsule_heights[limb], 0.001, Segment.NAMES[limb])


func test_life_id_reaches_every_hurtbox() -> void:
	_stickman.life_id = 4
	_victim.life_id = 9
	for hurtbox: Hurtbox in _stickman.get_hurtboxes():
		assert_eq(hurtbox.life_id, 4)
	for hurtbox: Hurtbox in _victim.get_hurtboxes():
		assert_eq(hurtbox.life_id, 9)
		assert_eq(hurtbox.player_id, VICTIM)


func test_puppet_hurtboxes_are_placed_by_the_pose() -> void:
	var boxes: Array[Hurtbox] = _victim.get_hurtboxes()
	assert_eq(boxes.size(), Segment.COUNT, "el titere tambien, con la pose que llega por red")
	var centers: PackedVector2Array = CONFIG.get_center_offsets()
	for hurtbox: Hurtbox in boxes:
		var expected: Vector2 = Vector2(160.0, -56.0) + centers[hurtbox.segment_id]
		assert_almost_eq(hurtbox.global_position, expected, Vector2(0.001, 0.001), "al crearlo")
		assert_eq(hurtbox.collision_layer, Layers.HURTBOX)
		assert_eq(hurtbox.collision_mask, 0)
		assert_true(hurtbox.is_targetable())


func test_puppet_hurtboxes_follow_a_new_pose_on_the_next_physics_tick() -> void:
	var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(CONFIG, Vector2(400.0, -200.0))
	pose[Segment.Id.CHEST * 3 + 2] = 0.5
	_victim.set_pose(pose)
	await wait_physics_frames(2)
	var centers: PackedVector2Array = CONFIG.get_center_offsets()
	for hurtbox: Hurtbox in _victim.get_hurtboxes():
		var expected: Vector2 = Vector2(400.0, -200.0) + centers[hurtbox.segment_id]
		assert_almost_eq(hurtbox.global_position, expected, Vector2(0.001, 0.001))
	assert_almost_eq(_victim.get_hurtboxes()[1].global_rotation, 0.5, 0.0001, "el pecho, girado")
	assert_almost_eq(_victim.get_hurtboxes()[0].global_rotation, 0.0, 0.0001)

# --- Capsula baja (golpe a ras de suelo) ---


func test_low_capsule_only_with_an_almost_horizontal_attack() -> void:
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_JAB), 1)
	_hitbox.place(Vector2.ZERO, 1, Vector2.ZERO, 80.0)
	assert_true(_hitbox.is_low_active(), "sin apuntar (horizontal) se usa")
	_hitbox.place(Vector2.ZERO, -1, Vector2(-1.0, 0.4), 80.0)
	assert_true(_hitbox.is_low_active(), "un poco inclinado, tambien")
	_hitbox.place(Vector2.ZERO, 1, Vector2(1.0, 1.0), 80.0)
	assert_false(_hitbox.is_low_active(), "apuntando a 45 grados abajo ya alcanza: no hace falta")
	_hitbox.place(Vector2.ZERO, 1, Vector2(0.0, -1.0), 80.0)
	assert_false(_hitbox.is_low_active(), "apuntando arriba, no")
	_hitbox.place(Vector2.ZERO, 1, Vector2.ZERO, 0.0)
	assert_false(_hitbox.is_low_active(), "sin altura de tobillos, no")


func test_low_capsule_sits_straight_below_the_chest_one() -> void:
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_JAB), 1)
	_hitbox.place(Vector2(10.0, -60.0), 1, Vector2(1.0, 0.3), 80.0)
	var low: CollisionShape2D = _hitbox.get_node("LowShape") as CollisionShape2D
	var main: CollisionShape2D = _hitbox.get_node("Shape") as CollisionShape2D
	var offset: Vector2 = low.global_position - main.global_position
	assert_almost_eq(
		offset,
		Vector2(0.0, 80.0),
		Vector2(0.001, 0.001),
		"80 px mas abajo, en vertical",
	)


func test_contact_point_uses_the_closest_capsule() -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	_hitbox.arm(jab, 1)
	_hitbox.place(Vector2.ZERO, 1, Vector2.ZERO, 80.0)
	var on_floor: Vector2 = _hitbox.get_contact_point(Vector2(30.0, 85.0))
	assert_almost_eq(
		on_floor.y,
		80.0,
		jab.hitbox_radius + 0.001,
		"un rival tumbado: da la de abajo",
	)
	var at_chest: Vector2 = _hitbox.get_contact_point(Vector2(30.0, -2.0))
	assert_almost_eq(
		at_chest.y,
		0.0,
		jab.hitbox_radius + 0.001,
		"a la altura del pecho: la de arriba",
	)


func test_puppet_has_no_hitbox() -> void:
	assert_null(_victim.get_node_or_null("Hitbox"), "sus ataques los detecta su dueno")


func test_hitbox_only_detects_hurtboxes_and_starts_off() -> void:
	assert_eq(_hitbox.owner_player_id, ATTACKER)
	assert_eq(_hitbox.collision_layer, Layers.HITBOX)
	assert_eq(_hitbox.collision_mask, Layers.HURTBOX)
	assert_false(_hitbox.monitoring, "apagado hasta los ticks activos")
	assert_false(_hitbox.monitorable)
	assert_false(_hitbox.is_active())


func test_arming_sets_the_shape_from_the_attack() -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	for attack: AttackData in [jab, strong, jab]:
		_hitbox.arm(attack, 7)
		assert_eq(_hitbox.attack_id, attack.id)
		assert_eq(_hitbox.attack_seq, 7)
		assert_almost_eq(_hitbox.get_reach(), attack.reach, 0.001)
		assert_almost_eq(_hitbox.get_radius(), attack.hitbox_radius, 0.001, attack.display_name)
		var shape: CapsuleShape2D = (
			(_hitbox.get_node("Shape") as CollisionShape2D).shape as CapsuleShape2D
		)
		assert_almost_eq(shape.height, attack.reach, 0.001, attack.display_name)


func test_hitbox_spans_from_the_attacker_to_its_reach() -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	_hitbox.arm(jab, 1)
	_hitbox.place(Vector2(100.0, -77.0), 1)
	assert_almost_eq(_hitbox.global_position, Vector2(130.0, -77.0), Vector2(0.001, 0.001))
	assert_eq(_hitbox.facing, 1)
	_hitbox.place(Vector2(100.0, -77.0), -1)
	assert_almost_eq(_hitbox.global_position, Vector2(70.0, -77.0), Vector2(0.001, 0.001))
	assert_eq(_hitbox.facing, -1)
	assert_eq(_hitbox.scale, Vector2.ONE, "nunca escala negativa")


func test_contact_point_stays_inside_the_hitbox() -> void:
	var jab: AttackData = ContentDB.get_attack(ContentDB.ATTACK_JAB)
	_hitbox.arm(jab, 1)
	_hitbox.place(Vector2(100.0, -77.0), 1)
	var front: Vector2 = _hitbox.get_contact_point(Vector2(160.0, -77.0))
	assert_almost_eq(front, Vector2(160.0, -77.0), Vector2(0.001, 0.001), "justo en el alcance")
	var beyond: Vector2 = _hitbox.get_contact_point(Vector2(400.0, -77.0))
	assert_almost_eq(beyond.x, 160.0, 0.001, "nunca mas alla del alcance")
	var behind: Vector2 = _hitbox.get_contact_point(Vector2(0.0, -77.0))
	assert_almost_eq(behind.x, 100.0, 0.001, "nunca detras del atacante")
	var above: Vector2 = _hitbox.get_contact_point(Vector2(130.0, -300.0))
	assert_almost_eq(above, Vector2(130.0, -77.0 - jab.hitbox_radius), Vector2(0.001, 0.001))
	_hitbox.place(Vector2(100.0, -77.0), -1)
	var left: Vector2 = _hitbox.get_contact_point(Vector2(-400.0, -77.0))
	assert_almost_eq(left.x, 40.0, 0.001, "mirando a la izquierda, lo mismo al otro lado")


func test_one_report_per_victim_and_attack() -> void:
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_JAB), 1)
	for hurtbox: Hurtbox in _victim.get_hurtboxes():
		_hitbox.area_entered.emit(hurtbox)
	# El mismo hurtbox entra otra vez (salio y volvio a entrar dentro del mismo ataque).
	_hitbox.area_entered.emit(_victim.get_hurtboxes()[0])
	assert_eq(_hits.size(), 1, "tres hurtbox de la misma victima = un aviso")
	assert_eq(_hits[0].player_id, VICTIM)
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_JAB), 2)
	_hitbox.area_entered.emit(_victim.get_hurtboxes()[1])
	assert_eq(_hits.size(), 2, "con el ataque siguiente vuelve a avisar")


func test_own_hurtboxes_are_never_reported() -> void:
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_JAB), 1)
	for hurtbox: Hurtbox in _stickman.get_hurtboxes():
		_hitbox.area_entered.emit(hurtbox)
	assert_eq(_hits.size(), 0)
	assert_eq(_proposals.size(), 0)
	assert_eq(_hitbox.own_overlaps, Segment.COUNT, "se cuentan, pero se descartan")


func test_other_areas_are_ignored() -> void:
	var other: Area2D = Area2D.new()
	add_child_autofree(other)
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_JAB), 1)
	_hitbox.area_entered.emit(other)
	assert_eq(_hits.size(), 0)


func test_a_player_being_freed_is_not_reported() -> void:
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_JAB), 1)
	var hurtbox: Hurtbox = _victim.get_hurtboxes()[1]
	_victim.queue_free()
	assert_false(hurtbox.is_targetable())
	_hitbox.area_entered.emit(hurtbox)
	assert_eq(_hits.size(), 0)
	assert_eq(_proposals.size(), 0)


func test_a_player_out_of_the_tree_is_not_reported() -> void:
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_JAB), 1)
	var hurtbox: Hurtbox = _victim.get_hurtboxes()[1]
	# Asi saca SpawnManager a un jugador: fuera del arbol ya, liberado al final del frame.
	_victim.get_parent().remove_child(_victim)
	assert_false(hurtbox.is_targetable())
	_hitbox.area_entered.emit(hurtbox)
	assert_eq(_hits.size(), 0)
	add_child(_victim)


func test_proposal_carries_everything_the_host_needs() -> void:
	_stickman.life_id = 3
	_victim.life_id = 6
	_hitbox.arm(ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH), 41)
	_hitbox.place(Vector2(100.0, -77.0), 1)
	_hitbox.area_entered.emit(_victim.get_hurtboxes()[1])
	assert_eq(_proposals.size(), 1)
	var proposal: HitProposal = _proposals[0]
	assert_eq(proposal.attacker_id, ATTACKER)
	assert_eq(proposal.attacker_life, 3)
	assert_eq(proposal.victim_id, VICTIM)
	assert_eq(proposal.victim_life, 6)
	assert_eq(proposal.attack_id, ContentDB.ATTACK_STRONG_PUNCH)
	assert_eq(proposal.attack_seq, 41)
	assert_eq(proposal.facing, 1)
	assert_true(proposal.hit_position.is_finite())
	assert_between(proposal.hit_position.x, 100.0, 170.0, "entre el atacante y su alcance")
	assert_string_contains(proposal.describe(), "P0(L3) -> P1(L6)")


func test_puppet_shows_its_owners_stun_through_the_snapshot_flags() -> void:
	assert_false(_victim.is_stunned(), "sin datos, no esta aturdido")
	_victim.set_flags(RagdollCodec.Flag.HITSTUN | RagdollCodec.Flag.GROUNDED)
	assert_true(_victim.is_stunned())
	assert_true(_victim.has_flag(RagdollCodec.Flag.GROUNDED))
	assert_false(_victim.has_flag(RagdollCodec.Flag.ATTACKING))
	_victim.set_flags(RagdollCodec.Flag.GROUNDED)
	assert_false(_victim.is_stunned())


func test_puppet_driver_passes_the_flags_of_the_shown_snapshot() -> void:
	var driver: PuppetDriver = PuppetDriver.attach(_victim)
	_stickman.apply_knockback(Vector2(300.0, -200.0), 0.5)
	var now_ms: int = NetManager.now_ms()
	# Dos snapshots del stickman aturdido, anteriores a la hora que toca mostrar.
	for offset_ms: int in [400, 300]:
		driver.push(RagdollCodec.capture(_stickman, 0, now_ms - offset_ms))
	driver._process(0.0)
	assert_true(driver.has_flag(RagdollCodec.Flag.HITSTUN))
	assert_true(_victim.is_stunned(), "el titere se entera por la marca del snapshot")


func test_set_facing_turns_without_moving() -> void:
	_stickman.set_facing(-1)
	assert_eq(_stickman.facing, -1)
	_stickman.set_facing(5)
	assert_eq(_stickman.facing, 1)


func test_stickman_starts_without_attacking() -> void:
	assert_false(_stickman.is_attacking())
	assert_false(_stickman.is_charging())
	assert_eq(_stickman.get_attack_id(), AttackData.NO_ID)
	assert_eq(_stickman.get_attack_seq(), 0)
	var snapshot: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 0, 0)
	assert_false(snapshot.has_flag(RagdollCodec.Flag.ATTACKING))


func _on_victim_hit(hurtbox: Hurtbox) -> void:
	_hits.append(hurtbox)


func _on_hit_proposed(proposal: HitProposal) -> void:
	_proposals.append(proposal)
