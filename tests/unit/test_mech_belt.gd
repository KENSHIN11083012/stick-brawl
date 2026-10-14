extends GutTest
## Cinta transportadora (MechConveyor y sus datos, MechBelt): lo que arrastra, lo que dice su
## superficie del suelo, y las marcas que corren por encima como funcion pura de la hora de la
## ronda. Que un stickman viaje con ella lo prueba el escenario mech_belt.

const ZONE: Rect2 = Rect2(40.0, -174.0, 320.0, 48.0)


func _make(speed: float) -> MechConveyor:
	var belt: MechBelt = MechBelt.new()
	belt.speed = speed
	var conveyor: MechConveyor = MechConveyor.new()
	conveyor.setup(1, HazardAnchor.Kind.CONVEYOR, ZONE, null)
	conveyor.configure(belt)
	return conveyor


func test_belt_data_validation() -> void:
	assert_eq(MechBelt.new().validate().size(), 0, "los valores por defecto valen")
	var still: MechBelt = MechBelt.new()
	still.speed = 0.0
	assert_gt(still.validate().size(), 0)
	var wild: MechBelt = MechBelt.new()
	wild.speed = -MechConveyor.MAX_SPEED - 1.0
	assert_gt(wild.validate().size(), 0)


func test_conveyor_is_a_still_body_that_drags() -> void:
	var conveyor: MechConveyor = _make(140.0)
	add_child_autofree(conveyor)
	assert_false(conveyor.hurts(), "no hace dano")
	var surface: MechSurface = conveyor.get_surface()
	var body: StaticBody2D = surface.get_body()
	assert_false(body is AnimatableBody2D, "quieta: un StaticBody2D (ver mech_probe)")
	assert_eq(body.constant_linear_velocity, Vector2(140.0, 0.0))
	assert_eq(body.collision_layer, Layers.WORLD_ONEWAY)
	assert_eq(body.collision_mask, 0)
	assert_true(body.is_in_group(Level.GROUP_NOT_GEOMETRY))
	assert_eq(body.global_position, ZONE.get_center())
	var top: Vector2 = Vector2(100.0, ZONE.position.y)
	assert_eq(MechSurface.find_at(top), surface)
	assert_eq(
		surface.get_velocity_at(top),
		Vector2(140.0, 0.0),
		"el suelo va a la velocidad de la cinta",
	)
	assert_eq(conveyor.get_reach_rect(), ZONE)


func test_a_belt_to_the_left_drags_left() -> void:
	var conveyor: MechConveyor = _make(-90.0)
	add_child_autofree(conveyor)
	assert_eq(conveyor.get_surface().get_body().constant_linear_velocity, Vector2(-90.0, 0.0))
	assert_eq(conveyor.get_surface().get_velocity_at(ZONE.get_center()), Vector2(-90.0, 0.0))


func test_marks_run_with_the_round_clock() -> void:
	var conveyor: MechConveyor = _make(140.0)
	autofree(conveyor)
	assert_eq(conveyor.get_mark_shift_at(0), 0.0)
	assert_almost_eq(conveyor.get_mark_shift_at(100), 14.0, 0.0001)
	assert_almost_eq(
		conveyor.get_mark_shift_at(1000),
		fposmod(140.0, MechConveyor.MARK_SPACING),
		0.0001,
	)
	for elapsed_ms: int in [-3000, -1, 0, 250, 777, 123456]:
		var shift: float = conveyor.get_mark_shift_at(elapsed_ms)
		assert_eq(shift, conveyor.get_mark_shift_at(elapsed_ms), "misma hora, mismo dibujo")
		assert_between(shift, 0.0, MechConveyor.MARK_SPACING)
		assert_eq(conveyor.describe_at(elapsed_ms), "%.2f" % shift)
	# Las marcas avanzan con la cinta: 2 s despues, 280 px mas (7 marcas justas: el mismo dibujo).
	assert_almost_eq(conveyor.get_mark_shift_at(2250), conveyor.get_mark_shift_at(250), 0.001)
