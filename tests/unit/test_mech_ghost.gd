extends GutTest
## Plataforma fantasma (MechGhost y sus datos, MechBlink): el ciclo firme / aviso / fuera es funcion
## pura de la hora de la ronda (periodo y fase), y el choque y el dibujo van con el. Que quien esta
## encima caiga y que no expulse a quien esta dentro lo prueba el escenario mech_ghost.

const ZONE: Rect2 = Rect2(510.0, -174.0, 220.0, 48.0)


func _make(phase_ms: int = 0) -> MechGhost:
	var blink: MechBlink = MechBlink.new()
	blink.phase_ms = phase_ms
	var ghost: MechGhost = MechGhost.new()
	ghost.setup(1, HazardAnchor.Kind.GHOST, ZONE, null)
	ghost.configure(blink)
	return ghost


func test_blink_data_validation() -> void:
	var blink: MechBlink = MechBlink.new()
	assert_eq(blink.validate().size(), 0, "los valores por defecto valen")
	assert_eq(blink.get_cycle_ms(), 5000)
	blink.warning_ms = 100
	assert_gt(blink.validate().size(), 0, "avisa demasiado poco")
	blink.warning_ms = 900
	blink.gone_ms = 0
	assert_gt(blink.validate().size(), 0)


func test_cycle_is_a_pure_function_of_the_round_clock() -> void:
	var ghost: MechGhost = _make()
	autofree(ghost)
	assert_eq(ghost.get_state_at(0), MechGhost.State.SOLID)
	assert_eq(ghost.get_state_at(2599), MechGhost.State.SOLID)
	assert_eq(ghost.get_state_at(2600), MechGhost.State.WARNING)
	assert_eq(ghost.get_state_at(3499), MechGhost.State.WARNING)
	assert_eq(ghost.get_state_at(3500), MechGhost.State.GONE)
	assert_eq(ghost.get_state_at(4999), MechGhost.State.GONE)
	assert_eq(ghost.get_state_at(5000), MechGhost.State.SOLID)
	assert_eq(ghost.get_state_at(-1), MechGhost.State.GONE, "la cuenta atras sigue el ciclo")
	assert_eq(ghost.get_state_at(-1501), MechGhost.State.WARNING)
	for elapsed_ms: int in range(-6000, 16000, 137):
		assert_eq(ghost.get_state_at(elapsed_ms), ghost.get_state_at(elapsed_ms + 5000))
		assert_eq(ghost.get_state_at(elapsed_ms), ghost.get_state_at(elapsed_ms), "misma hora")
		assert_eq(
			ghost.is_solid_at(elapsed_ms),
			ghost.get_state_at(elapsed_ms) != MechGhost.State.GONE,
		)
	assert_eq(ghost.describe_at(100), "solid")
	assert_eq(ghost.describe_at(3000), "warning")
	assert_eq(ghost.describe_at(4000), "gone")
	assert_false(ghost.hurts(), "no hace dano")


func test_phase_shifts_the_cycle() -> void:
	var ghost: MechGhost = _make(2500)
	autofree(ghost)
	assert_eq(ghost.get_state_at(2500), MechGhost.State.SOLID)
	assert_eq(ghost.get_state_at(2499), MechGhost.State.GONE)
	assert_eq(ghost.get_state_at(2500 + 3500), MechGhost.State.GONE)
	# Con medio ciclo de diferencia, dos fantasmas nunca faltan a la vez.
	var other: MechGhost = _make(0)
	autofree(other)
	for elapsed_ms: int in range(0, 10000, 50):
		assert_true(
			ghost.is_solid_at(elapsed_ms) or other.is_solid_at(elapsed_ms),
			"a los %d ms faltan las dos" % elapsed_ms,
		)


func test_it_warns_by_blinking_before_it_goes() -> void:
	var ghost: MechGhost = _make()
	autofree(ghost)
	assert_eq(ghost.get_fade_at(1000), 1.0)
	assert_eq(ghost.get_fade_at(4000), MechGhost.GONE_FADE)
	assert_eq(ghost.get_fade_at(2600), 1.0, "el aviso empieza encendido")
	assert_eq(ghost.get_fade_at(2600 + MechGhost.BLINK_MS / 2), MechGhost.BLINK_FADE)
	assert_eq(ghost.get_fade_at(2600 + MechGhost.BLINK_MS), 1.0)
	var changes: int = 0
	var last: float = 1.0
	for elapsed_ms: int in range(2600, 3500, 10):
		var fade: float = ghost.get_fade_at(elapsed_ms)
		if fade != last:
			changes += 1
		last = fade
	assert_gte(changes, 8, "parpadea varias veces durante el aviso")
	assert_eq(ghost.get_ms_to_gone(0), 3500)
	assert_eq(ghost.get_ms_to_gone(3400), 100)
	assert_eq(ghost.get_ms_to_gone(3600), 0)


func test_body_is_a_oneway_platform_that_stops_colliding_when_gone() -> void:
	var ghost: MechGhost = _make()
	add_child_autofree(ghost)
	# Aqui el choque se enciende y se apaga a mano, no con el reloj.
	ghost.set_physics_process(false)
	var surface: MechSurface = ghost.get_surface()
	var body: StaticBody2D = surface.get_body()
	assert_eq(
		body.collision_layer,
		Layers.WORLD_ONEWAY,
		"atravesable: no expulsa a quien esta dentro",
	)
	assert_eq(body.collision_mask, 0)
	assert_true(body.is_in_group(Level.GROUP_NOT_GEOMETRY))
	surface.set_solid(false)
	await wait_physics_frames(2)
	assert_false(surface.is_solid())
	assert_null(MechSurface.find_at(ZONE.get_center()), "apagada no es suelo de nadie")
	surface.set_solid(true)
	await wait_physics_frames(2)
	assert_true(surface.is_solid())
	assert_eq(MechSurface.find_at(ZONE.get_center()), surface)
