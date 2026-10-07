extends Scenario
## Plataformas atravesables con la regla del propio stickman y la entrada del jugador. En cada ciclo:
## de pie bajo la plataforma, salta y la atraviesa hacia arriba, queda de pie encima, y con
## abajo + salto se deja caer y vuelve al suelo. Las plataformas no usan one_way_collision: son
## solidas para el stickman solo cuando todo su cuerpo esta por encima.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-600.0, 0.0, 1200.0, 48.0)
const PLATFORM_RECT: Rect2 = Rect2(-200.0, -160.0, 400.0, 48.0)
const CYCLES: int = 7
const JUMP_TICK: int = 60
const ON_PLATFORM_CHECK_TICK: int = 230
const DOWN_TICK: int = 240
const DROP_TICK: int = 246
const RELEASE_TICK: int = 252
const CYCLE_TICKS: int = 420
const SPAWN_HEIGHT: float = 70.0
const PEAK_SEPARATION: float = 6.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stickman: Stickman = null
var _input: PlayerInput = null
var _cycle: int = -1
var _cycle_tick: int = 0
var _release_jump: bool = false
var _ground_jumps: int = 0
var _air_jumps: int = 0
var _drops: int = 0
var _landed: int = 0
var _dropped: int = 0
var _clean_cycles: int = 0
var _max_separation: float = 0.0
var _invalid: bool = false


func max_ticks() -> int:
	return CYCLES * CYCLE_TICKS + 1


func setup() -> void:
	frame_camera(Rect2(-700.0, -520.0, 1400.0, 640.0))
	add_static_box(FLOOR_RECT)
	add_static_box(PLATFORM_RECT, Layers.WORLD_ONEWAY)
	_rng.seed = seed_value
	_start_cycle()


func step(_tick: int) -> void:
	_input.end_tick()
	if _release_jump:
		_input.set_held(&"jump", false)
		_release_jump = false
	_cycle_tick += 1
	_invalid = _invalid or _stickman.has_invalid_state()
	_max_separation = maxf(_max_separation, _stickman.get_max_joint_separation())

	match _cycle_tick:
		JUMP_TICK:
			_tap_jump()
		ON_PLATFORM_CHECK_TICK:
			# De pie sobre la plataforma: con suelo, la cadera por encima de ella y reconocida como atravesable.
			var above: bool = _stickman.get_center().y < PLATFORM_RECT.position.y
			if _stickman.is_grounded() and above and _stickman.is_oneway_enabled():
				_landed += 1
		DOWN_TICK:
			_input.move = Vector2.DOWN
		DROP_TICK:
			_tap_jump()
		RELEASE_TICK:
			_input.move = Vector2.ZERO
		CYCLE_TICKS:
			# De vuelta en el suelo, por debajo de la plataforma.
			var below: bool = _stickman.get_center().y > PLATFORM_RECT.end.y
			if _stickman.is_grounded() and below:
				_dropped += 1
			if _ground_jumps == 1 and _air_jumps == 0 and _drops == 1:
				_clean_cycles += 1
			if _cycle + 1 < CYCLES:
				_start_cycle()
			else:
				_report()


func _start_cycle() -> void:
	if _stickman != null:
		_stickman.queue_free()
	_cycle += 1
	_cycle_tick = 0
	_release_jump = false
	_ground_jumps = 0
	_air_jumps = 0
	_drops = 0
	_input = PlayerInput.new()
	var start: Vector2 = Vector2(_rng.randf_range(-120.0, 120.0), -SPAWN_HEIGHT)
	_stickman = spawn_stickman(CONFIG, start)
	_stickman.name = "P0_L%d" % _cycle
	_stickman.input = _input
	_stickman.jumped.connect(_on_jumped)
	_stickman.dropped.connect(_on_dropped)


func _tap_jump() -> void:
	_input.set_held(&"jump", true)
	_release_jump = true


func _on_jumped(air: bool) -> void:
	if air:
		_air_jumps += 1
	else:
		_ground_jumps += 1


func _on_dropped() -> void:
	_drops += 1


func _report() -> void:
	metrics["cycles"] = CYCLES
	metrics["landed_on_platform"] = _landed
	metrics["dropped_through"] = _dropped
	metrics["clean_cycles"] = _clean_cycles
	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
	metrics["invalid_state"] = _invalid
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if _landed != CYCLES:
		problems.append("quedo de pie encima en %d de %d ciclos" % [_landed, CYCLES])
	if _dropped != CYCLES:
		problems.append("bajo al suelo en %d de %d ciclos" % [_dropped, CYCLES])
	if _clean_cycles != CYCLES:
		problems.append(
			"solo %d de %d ciclos con exactamente 1 salto y 1 bajada" % [_clean_cycles, CYCLES]
		)
	if _max_separation > PEAK_SEPARATION:
		problems.append("pico de separacion %.2f px" % _max_separation)
	finish(problems.is_empty(), "; ".join(problems))
