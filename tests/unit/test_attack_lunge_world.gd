extends GutTest
## El impulso del golpe en el mundo: en el aire se recorta lo que va hacia arriba (decision de Erick,
## 2026-10-13: el golpe cargado no debe sustituir al doble salto) y lo demas queda intacto, y sobre
## una plataforma que se mueve el freno de borde y el impulso van en el sistema de la plataforma.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_TOP: float = 0.0
const SETTLE_TICKS: int = 120
const TICK: float = 1.0 / 120.0
## Margen (px) que se le pide al apice del cargado hacia arriba por debajo del doble salto.
const MIN_UPWARD_MARGIN: float = 60.0
## Lo mas que puede subir un jab dado hacia arriba en el apice del salto (medido sin recorte: +31 px).
const MAX_JAB_RISE: float = 35.0
const PLATFORM_SIZE: Vector2 = Vector2(400.0, 32.0)
const EDGE_MARGIN: float = 40.0
const PLATFORM_SPEED: float = 100.0

var _stickman: Stickman
## Todo lo de una medida cuelga de aqui: se tira entero al acabarla (sin tocar los nodos de GUT).
var _world: Node2D
var _input: PlayerInput


func _new_world() -> void:
	if _world != null:
		_world.queue_free()
		await wait_physics_frames(2)
	_world = Node2D.new()
	add_child_autofree(_world)


func _make_floor() -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = Layers.WORLD_SOLID
	body.collision_mask = 0
	body.position = Vector2(0.0, FLOOR_TOP + 24.0)
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(6000.0, 48.0)
	var node: CollisionShape2D = CollisionShape2D.new()
	node.shape = shape
	body.add_child(node)
	_world.add_child(body)


func _make_stickman(hip: Vector2) -> void:
	_stickman = Stickman.create(CONFIG, 0, hip, Color.WHITE)
	_input = PlayerInput.new()
	_stickman.input = _input
	_world.add_child(_stickman)


func _tick() -> void:
	await get_tree().physics_frame

# --- En el aire ---


## Salta, y con `mode` ataca o vuelve a saltar; devuelve cuanto sube la cadera como mucho (px).
func _apex(mode: String, aim: Vector2) -> float:
	await _new_world()
	_make_floor()
	_make_stickman(Vector2(0.0, FLOOR_TOP - CONFIG.stand_height))
	await wait_physics_frames(SETTLE_TICKS)
	var y0: float = _stickman.get_center().y
	_input.aim = aim
	_input.set_held(&"jump", true)
	await _tick()
	_input.set_held(&"jump", false)
	var miny: float = y0
	var triggered: bool = false
	var release_at: int = -1
	for t: int in 300:
		var vy: float = _stickman.get_velocity().y
		match mode:
			"jab_at_apex":
				if t > 6 and vy > -20.0 and not triggered:
					triggered = true
					_input.set_held(AttackController.BUTTON, true)
					release_at = t + 2
			"strong_from_takeoff":
				if t == 2:
					_input.set_held(AttackController.BUTTON, true)
					release_at = t + 38
			"airjump_at_apex":
				if t > 6 and vy > -20.0 and not triggered:
					triggered = true
					_input.set_held(&"jump", true)
					release_at = t + 1
		if t == release_at:
			_input.set_held(AttackController.BUTTON, false)
			_input.set_held(&"jump", false)
		miny = minf(miny, _stickman.get_center().y)
		await _tick()
	return y0 - miny


func test_the_charged_punch_upward_no_longer_replaces_the_air_jump() -> void:
	var up: Vector2 = Vector2(0.0, -1.0)
	var air_jump: float = await _apex("airjump_at_apex", up)
	var strong: float = await _apex("strong_from_takeoff", up)
	assert_lt(
		strong,
		air_jump - MIN_UPWARD_MARGIN,
		"cargado hacia arriba %.0f px, doble salto %.0f px" % [strong, air_jump],
	)


func test_a_jab_upward_at_the_apex_adds_little() -> void:
	var up: Vector2 = Vector2(0.0, -1.0)
	var plain: float = await _apex("jump_only", up)
	var jab: float = await _apex("jab_at_apex", up)
	assert_lte(jab - plain, MAX_JAB_RISE, "el jab suma %.0f px al salto" % (jab - plain))


func test_in_the_air_only_the_upward_part_of_the_lunge_is_cut() -> void:
	await _new_world()
	_make_stickman(Vector2(0.0, -2000.0))
	await wait_physics_frames(4)
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	var diagonal: float = sqrt(0.5)
	# Hacia arriba y delante: lo horizontal entero, lo vertical recortado.
	_input.aim = Vector2(diagonal, -diagonal)
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(strong.charge_ticks + 2)
	_input.set_held(AttackController.BUTTON, false)
	await wait_physics_frames(2)
	var lunge: Vector2 = _stickman.get_last_lunge()
	assert_almost_eq(lunge.x, strong.lunge_speed * diagonal, 0.5, "lo horizontal, entero")
	assert_almost_eq(
		lunge.y,
		-strong.lunge_speed * diagonal * Stickman.LUNGE_AIR_UP_SCALE,
		0.5,
		"lo que va hacia arriba, recortado",
	)
	# Hacia abajo y delante: nada cambia.
	await wait_physics_frames(strong.cooldown_ticks)
	_input.aim = Vector2(diagonal, diagonal)
	_input.set_held(AttackController.BUTTON, true)
	await wait_physics_frames(strong.charge_ticks + 2)
	_input.set_held(AttackController.BUTTON, false)
	await wait_physics_frames(2)
	lunge = _stickman.get_last_lunge()
	assert_almost_eq(lunge.x, strong.lunge_speed * diagonal, 0.5)
	assert_almost_eq(lunge.y, strong.lunge_speed * diagonal, 0.5, "hacia abajo, entero")

# --- Sobre una plataforma que se mueve ---


## Una plataforma de PLATFORM_SIZE con su borde derecho en x = `edge`, que va a `speed` px/s en
## horizontal. Devuelve su superficie; el movimiento lo da _drive.
func _make_platform(edge: float) -> MechSurface:
	var surface: MechSurface = MechSurface.create(PLATFORM_SIZE, false, true)
	var body: StaticBody2D = surface.get_body()
	body.position = Vector2(edge - PLATFORM_SIZE.x * 0.5, FLOOR_TOP + PLATFORM_SIZE.y * 0.5)
	_world.add_child(body)
	return surface


func _drive(surface: MechSurface, speed: float, ticks: int) -> void:
	var body: StaticBody2D = surface.get_body()
	surface.linear_velocity = Vector2(speed, 0.0)
	for t: int in ticks:
		body.position.x += speed * TICK
		await _tick()


## Golpe (de `hold` ticks) con la cadera a EDGE_MARGIN del borde derecho de una plataforma que va a
## `speed`; devuelve [cuanto avanzo la cadera respecto a la plataforma, cuanto le queda al borde].
func _strike_on_platform(speed: float, hold: int) -> Array[float]:
	await _new_world()
	var surface: MechSurface = _make_platform(0.0)
	var body: StaticBody2D = surface.get_body()
	_make_stickman(Vector2(-EDGE_MARGIN, FLOOR_TOP - CONFIG.stand_height))
	_stickman.set_facing(1)
	await wait_physics_frames(SETTLE_TICKS)
	# Un rato ya en marcha, para que el cuerpo vaya con ella.
	await _drive(surface, speed, 240)
	var edge_of: float = body.position.x + PLATFORM_SIZE.x * 0.5
	var start: float = _stickman.get_center().x - body.position.x
	_input.set_held(AttackController.BUTTON, true)
	var held: int = 0
	while held < hold * 2:
		await _drive(surface, speed, 1)
		held += 1
	_input.set_held(AttackController.BUTTON, false)
	await _drive(surface, speed, 220)
	edge_of = body.position.x + PLATFORM_SIZE.x * 0.5
	var advance: float = _stickman.get_center().x - body.position.x - start
	var left: float = edge_of - _stickman.get_center().x
	gut.p(
		"plataforma a %.0f px/s, golpe de %d ticks: avanza %.1f px y queda %.1f px de borde"
		% [speed, hold, advance, left]
	)
	assert_true(_stickman.is_grounded(), "sigue sobre la plataforma (v = %.0f)" % speed)
	return [advance, left]


func test_edge_brake_keeps_a_jab_on_a_platform_that_moves_either_way() -> void:
	for speed: float in [PLATFORM_SPEED, -PLATFORM_SPEED]:
		var result: Array[float] = await _strike_on_platform(speed, 1)
		assert_gt(
			result[1],
			0.0,
			"jab con la plataforma a %.0f px/s: queda %.1f px" % [speed, result[1]],
		)


func test_edge_brake_keeps_a_charged_punch_on_a_platform_that_moves_either_way() -> void:
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	for speed: float in [PLATFORM_SPEED, -PLATFORM_SPEED]:
		var result: Array[float] = await _strike_on_platform(speed, strong.charge_ticks + 2)
		assert_gt(
			result[1],
			0.0,
			"fuerte con la plataforma a %.0f px/s: queda %.1f px" % [speed, result[1]],
		)


func test_the_lunge_adds_to_the_ground_speed_without_being_deflected() -> void:
	# Lejos del borde (el borde queda a 300 px), el avance respecto a la plataforma es el de siempre.
	var results: Array[float] = []
	for speed: float in [0.0, PLATFORM_SPEED, -PLATFORM_SPEED]:
		await _new_world()
		var surface: MechSurface = _make_platform(300.0)
		var body: StaticBody2D = surface.get_body()
		_make_stickman(Vector2(0.0, FLOOR_TOP - CONFIG.stand_height))
		_stickman.set_facing(1)
		await wait_physics_frames(SETTLE_TICKS)
		await _drive(surface, speed, 240)
		var start: float = _stickman.get_center().x - body.position.x
		_input.set_held(AttackController.BUTTON, true)
		await _drive(surface, speed, 4)
		_input.set_held(AttackController.BUTTON, false)
		await _drive(surface, speed, 220)
		results.append(_stickman.get_center().x - body.position.x - start)
	gut.p("avance respecto a la plataforma (0, +100, -100 px/s): %s" % [results])
	assert_gt(results[0], 20.0, "sobre suelo quieto avanza")
	for index: int in [1, 2]:
		assert_almost_eq(results[index], results[0], 12.0, "el impulso no sale desviado")
