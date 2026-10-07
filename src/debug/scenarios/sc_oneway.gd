extends Scenario
## Plataformas atravesables por mascara de colision (sin one_way_collision). En cada ciclo el
## stickman sube saltando a traves de la plataforma, queda apoyado encima y luego se deja caer.
## Regla que se prueba (la misma que usara el juego): la plataforma solo es solida para el stickman
## cuando TODO su cuerpo esta por encima de ella, y "bajar" la apaga durante 0.35 s.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-600.0, 0.0, 1200.0, 48.0)
const PLATFORM_RECT: Rect2 = Rect2(-200.0, -160.0, 400.0, 48.0)
const CYCLES: int = 7
const RISE_TICKS: int = 180
const DROP_TICKS: int = 180
const DROP_OFF_TICKS: int = 42
const START_HIP_Y: float = -60.0
const JUMP_SPEED: float = 700.0
## Holgura para no apagar la plataforma por la pequena penetracion de un cuerpo apoyado en ella.
const REST_TOLERANCE: float = 3.0
## Una vez solida, la plataforma solo se apaga si el cuerpo queda claramente por debajo de su parte superior
## (a 400 px/s un cuerpo penetra ~3 px en el tick del primer contacto, antes de que el motor lo corrija).
const RELEASE_DEPTH: float = 24.0
const PEAK_SEPARATION: float = 6.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stickman: Stickman = null
var _cycle: int = -1
var _cycle_tick: int = 0
var _landed: int = 0
var _dropped: int = 0
var _max_separation: float = 0.0
var _invalid: bool = false


func max_ticks() -> int:
	return CYCLES * (RISE_TICKS + DROP_TICKS) + 1


func setup() -> void:
	frame_camera(Rect2(-700.0, -520.0, 1400.0, 640.0))
	add_static_box(FLOOR_RECT)
	add_static_box(PLATFORM_RECT, Layers.WORLD_ONEWAY)
	_rng.seed = seed_value
	_start_cycle()


func step(_tick: int) -> void:
	_cycle_tick += 1
	_invalid = _invalid or _stickman.has_invalid_state()
	_max_separation = maxf(_max_separation, _stickman.get_max_joint_separation())

	var dropping: bool = _cycle_tick > RISE_TICKS and _cycle_tick <= RISE_TICKS + DROP_OFF_TICKS
	_stickman.set_oneway_enabled(_is_fully_above_platform() and not dropping)

	if _cycle_tick == RISE_TICKS and _all_centers(true):
		_landed += 1
	if _cycle_tick < RISE_TICKS + DROP_TICKS:
		return
	if _all_centers(false):
		_dropped += 1
	if _cycle + 1 < CYCLES:
		_start_cycle()
	else:
		_report()


func _start_cycle() -> void:
	if _stickman != null:
		_stickman.queue_free()
	_cycle += 1
	_cycle_tick = 0
	var start: Vector2 = Vector2(_rng.randf_range(-100.0, 100.0), START_HIP_Y)
	_stickman = spawn_stickman(CONFIG, start)
	_stickman.name = "P0_L%d" % _cycle
	_stickman.set_oneway_enabled(false)
	_stickman.set_uniform_velocity(Vector2(_rng.randf_range(-40.0, 40.0), -JUMP_SPEED))


## Todo el cuerpo por encima de la plataforma y sin subir: entonces la plataforma es solida para el.
func _is_fully_above_platform() -> bool:
	var depth: float = _stickman.get_bottom_y() - PLATFORM_RECT.position.y
	if _stickman.is_oneway_enabled():
		return depth <= RELEASE_DEPTH
	# Viniendo de abajo, espera a tener todo el cuerpo por encima y a dejar de subir.
	return depth <= REST_TOLERANCE and _stickman.get_velocity().y >= -20.0


## Verdadero si todos los centros estan encima de la plataforma (above) o debajo de ella sin
## atravesar el suelo (not above). Un centro dentro de la plataforma cuenta como atascado.
func _all_centers(above: bool) -> bool:
	for segment: Segment in _stickman.segments:
		var y: float = segment.global_position.y
		if above and y > PLATFORM_RECT.position.y:
			return false
		if not above and (y < PLATFORM_RECT.end.y or y > FLOOR_RECT.position.y + 1.0):
			return false
	return true


func _report() -> void:
	metrics["cycles"] = CYCLES
	metrics["landed_on_platform"] = _landed
	metrics["dropped_through"] = _dropped
	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
	metrics["invalid_state"] = _invalid
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if _landed != CYCLES:
		problems.append("quedo apoyado encima en %d de %d ciclos" % [_landed, CYCLES])
	if _dropped != CYCLES:
		problems.append(
			"atraveso hacia abajo sin atascarse en %d de %d ciclos" % [_dropped, CYCLES]
		)
	if _max_separation > PEAK_SEPARATION:
		problems.append("pico de separacion %.2f px" % _max_separation)
	finish(problems.is_empty(), "; ".join(problems))
