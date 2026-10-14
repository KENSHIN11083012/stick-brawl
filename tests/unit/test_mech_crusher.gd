extends GutTest
## Paredes que aplastan (MechCrusher y sus datos, MechCrush): el hueco entre las dos caras es
## funcion pura de la hora de la ronda (periodo y fase), cuando hacen dano y a quien, y los numeros
## de su golpe. Que empujen y lancen de verdad lo prueba el escenario mech_crusher.

const ZONE: Rect2 = Rect2(1160.0, -160.0, 520.0, 160.0)
const CYCLE_MS: int = 4550


func _make(phase_ms: int = 0) -> MechCrusher:
	var crush: MechCrush = MechCrush.new()
	crush.phase_ms = phase_ms
	var crusher: MechCrusher = MechCrusher.new()
	crusher.setup(
		1,
		HazardAnchor.Kind.CRUSHER,
		ZONE,
		TrapAuthority.ATTACKS[HazardAnchor.Kind.CRUSHER],
	)
	crusher.configure(crush)
	return crusher


func _standing(hip: Vector2) -> PackedFloat32Array:
	return StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, hip)


func test_crush_data_validation() -> void:
	var crush: MechCrush = MechCrush.new()
	assert_eq(crush.validate().size(), 0, "los valores por defecto valen")
	assert_eq(crush.get_cycle_ms(), CYCLE_MS)
	crush.closed_gap = 40.0
	assert_gt(crush.validate().size(), 0, "cerradas estrujarian a quien este dentro")
	crush.closed_gap = 120.0
	crush.crush_gap = 100.0
	assert_gt(crush.validate().size(), 0, "nunca harian dano")
	crush.crush_gap = 150.0
	crush.warning_ms = 100
	assert_gt(crush.validate().size(), 0, "avisan demasiado poco")


func test_attack_numbers_are_registered() -> void:
	var attack: AttackData = TrapAuthority.ATTACKS[HazardAnchor.Kind.CRUSHER]
	assert_eq(attack.id, TrapAuthority.ATTACK_CRUSHER)
	assert_eq(attack.id, 44)
	assert_eq(attack.damage, 30.0)
	assert_eq(attack.validate().size(), 0)
	assert_true(TrapAuthority.is_trap_attack(44))
	assert_eq(TrapAuthority.validate_attacks().size(), 0)
	assert_false(Knockback.is_flinch(attack.compute_knockback(attack.damage)), "al 0 % lanza")


func test_gap_is_a_pure_function_of_the_round_clock() -> void:
	var crusher: MechCrusher = _make()
	autofree(crusher)
	assert_eq(crusher.get_open_half_gap(), 170.0)
	assert_eq(crusher.get_half_gap_at(0.0), 170.0, "a la hora 0, abiertas")
	assert_eq(crusher.get_state_at(0.0), MechCrusher.State.OPEN)
	assert_eq(crusher.get_state_at(2000.0), MechCrusher.State.WARNING)
	assert_eq(crusher.get_half_gap_at(2799.0), 170.0, "avisando siguen abiertas")
	assert_eq(crusher.get_state_at(2800.0), MechCrusher.State.CLOSING)
	assert_eq(crusher.get_state_at(3150.0), MechCrusher.State.HELD)
	assert_eq(crusher.get_half_gap_at(3150.0), 60.0, "cerradas dejan 120 px")
	assert_eq(crusher.get_half_gap_at(3649.0), 60.0)
	assert_eq(crusher.get_state_at(3650.0), MechCrusher.State.REOPENING)
	assert_almost_eq(crusher.get_half_gap_at(4100.0), 115.0, 0.001, "a media apertura")
	var last: float = 170.0
	for time_ms: int in range(2800, 3151, 10):
		var half_gap: float = crusher.get_half_gap_at(time_ms)
		assert_lte(half_gap, last, "cerrandose el hueco no crece")
		assert_between(half_gap, 60.0, 170.0)
		last = half_gap
	for time_ms: int in range(-5000, 12000, 173):
		assert_eq(crusher.get_half_gap_at(time_ms), crusher.get_half_gap_at(time_ms), "misma hora")
		assert_almost_eq(
			crusher.get_half_gap_at(time_ms),
			crusher.get_half_gap_at(time_ms + CYCLE_MS),
			0.001,
			"se repite cada ciclo (%d)" % time_ms,
		)
		assert_eq(crusher.describe_at(time_ms), crusher.describe_at(time_ms + CYCLE_MS))
	assert_eq(crusher.describe_at(0), "open,170.00")
	assert_eq(crusher.describe_at(3200), "held,60.00")
	assert_eq(crusher.get_reach_rect(), ZONE)


func test_phase_shifts_the_cycle() -> void:
	var crusher: MechCrusher = _make(1000)
	autofree(crusher)
	assert_eq(crusher.get_state_at(1000.0), MechCrusher.State.OPEN)
	assert_eq(crusher.get_state_at(3800.0), MechCrusher.State.CLOSING)
	assert_eq(crusher.get_state_at(999.0), MechCrusher.State.REOPENING)


func test_it_warns_before_closing_and_hurts_only_when_narrow() -> void:
	var crusher: MechCrusher = _make()
	autofree(crusher)
	assert_true(crusher.hurts())
	assert_true(crusher.is_warning_lit_at(2000))
	assert_false(crusher.is_warning_lit_at(2000 + MechCrusher.BLINK_MS / 2))
	assert_false(crusher.is_warning_lit_at(1000))
	assert_false(crusher.is_active_at(0), "abiertas no hacen dano")
	assert_false(crusher.is_active_at(2500), "avisando no hacen dano")
	assert_false(crusher.is_active_at(2800), "al empezar a cerrarse el hueco aun es ancho")
	assert_true(crusher.is_active_at(3149))
	assert_true(crusher.is_active_at(3400), "cerradas")
	assert_false(crusher.is_active_at(3700), "abriendose ya no")
	var first: int = -1
	for time_ms: int in range(2800, 3151):
		if crusher.is_active_at(time_ms):
			first = time_ms
			break
	assert_gt(first, 2800)
	assert_lte(2.0 * crusher.get_half_gap_at(first), 150.0)
	assert_gt(2.0 * crusher.get_half_gap_at(first - 1), 150.0)


func test_only_who_is_between_the_walls_is_touched() -> void:
	var crusher: MechCrusher = _make()
	autofree(crusher)
	var center: Vector2 = Vector2(ZONE.get_center().x, -56.0)
	assert_ne(crusher.find_touch(_standing(center), 3300), Trap.NO_TOUCH, "en el centro, cerradas")
	assert_eq(crusher.find_touch(_standing(center), 1000), Trap.NO_TOUCH, "abiertas")
	assert_eq(crusher.find_touch(_standing(center), 2500), Trap.NO_TOUCH, "avisando")
	var outside: Vector2 = Vector2(ZONE.position.x - 60.0, -56.0)
	assert_eq(crusher.find_touch(_standing(outside), 3300), Trap.NO_TOUCH, "fuera")
	var above: Vector2 = Vector2(ZONE.get_center().x, -330.0)
	assert_eq(crusher.find_touch(_standing(above), 3300), Trap.NO_TOUCH, "por encima")
	# De donde viene el golpe: la pared mas cercana, a la altura de la cadera; empuja al centro.
	var left_of_center: Vector2 = center + Vector2(-20.0, 0.0)
	assert_eq(
		crusher.get_source_point(left_of_center, 3300),
		Vector2(ZONE.get_center().x - 60.0, -56.0),
	)
	assert_eq(crusher.get_push_side(left_of_center, 3300), 1)
	assert_eq(crusher.get_push_side(center + Vector2(20.0, 0.0), 3300), -1)
	assert_true(crusher.is_within_reach(center, 3300, 0.0))
	assert_false(crusher.is_within_reach(center + Vector2(900.0, 0.0), 3300, 0.0))


func test_blocks_are_solid_bodies_that_follow_the_function() -> void:
	var crusher: MechCrusher = _make()
	add_child_autofree(crusher)
	var surfaces: Array[MechSurface] = crusher.get_surfaces()
	assert_eq(surfaces.size(), 2)
	for surface: MechSurface in surfaces:
		var body: StaticBody2D = surface.get_body()
		assert_true(body is AnimatableBody2D, "cinematico: empuja a quien encuentra")
		assert_eq(body.collision_layer, Layers.WORLD_SOLID)
		assert_eq(body.collision_mask, 0)
		assert_true(body.is_in_group(Level.GROUP_NOT_GEOMETRY))
		assert_eq(surface.size, Vector2(90.0, 160.0))
	assert_almost_eq(crusher.get_show_error(), 0.0, 0.001)
	var left: Transform2D = crusher.get_surface_transform_at(surfaces[MechCrusher.LEFT], 3300.0)
	var right: Transform2D = crusher.get_surface_transform_at(surfaces[MechCrusher.RIGHT], 3300.0)
	assert_almost_eq(left.origin.x, ZONE.get_center().x - 60.0 - 45.0, 0.001)
	assert_almost_eq(right.origin.x, ZONE.get_center().x + 60.0 + 45.0, 0.001)
	assert_almost_eq(left.origin.y, ZONE.get_center().y, 0.001)
