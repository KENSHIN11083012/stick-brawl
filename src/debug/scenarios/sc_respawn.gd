extends Scenario
## Reaparece un stickman 50 veces seguidas (liberar + crear, cada 0.5 s), que es como se hace el
## respawn en el juego. Comprueba que no aparece con un tiron, que no quedan nodos colgando y que
## el coste por tick no crece.

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const CYCLES: int = 50
const CYCLE_TICKS: int = 60
const SPAWN_WINDOW_TICKS: int = 10
const SAMPLE_TICK: int = 30
const EARLY_CYCLES: Vector2i = Vector2i(5, 14)
const LATE_CYCLES: Vector2i = Vector2i(40, 49)

const MAX_SPAWN_SPEED: float = 300.0
const PEAK_SEPARATION: float = 6.0
const MAX_COST_RATIO: float = 2.0

var _level: Level = null
var _stickman: Stickman = null
var _cycle: int = -1
var _cycle_tick: int = 0
var _max_spawn_speed: float = 0.0
var _max_separation: float = 0.0
var _invalid: bool = false
var _nodes_early: int = -1
var _nodes_late: int = -1
var _last_usec: int = 0
var _early_usec: int = 0
var _late_usec: int = 0


func max_ticks() -> int:
	return CYCLES * CYCLE_TICKS + 1


func setup() -> void:
	_level = add_level(LEVEL_SCENE)
	_respawn()
	_last_usec = Time.get_ticks_usec()


func step(_tick: int) -> void:
	var now: int = Time.get_ticks_usec()
	var elapsed: int = now - _last_usec
	_last_usec = now
	if _cycle >= EARLY_CYCLES.x and _cycle <= EARLY_CYCLES.y:
		_early_usec += elapsed
	elif _cycle >= LATE_CYCLES.x and _cycle <= LATE_CYCLES.y:
		_late_usec += elapsed

	_cycle_tick += 1
	_invalid = _invalid or _stickman.has_invalid_state()
	_max_separation = maxf(_max_separation, _stickman.get_max_joint_separation())
	if _cycle_tick <= SPAWN_WINDOW_TICKS:
		_max_spawn_speed = maxf(_max_spawn_speed, _stickman.get_max_segment_speed())
	if _cycle_tick == SAMPLE_TICK:
		if _cycle == EARLY_CYCLES.x:
			_nodes_early = get_tree().get_node_count()
		elif _cycle == LATE_CYCLES.y:
			_nodes_late = get_tree().get_node_count()
	if _cycle_tick < CYCLE_TICKS:
		return
	if _cycle + 1 < CYCLES:
		_respawn()
	else:
		_report()


func _respawn() -> void:
	if _stickman != null:
		_stickman.queue_free()
	_cycle += 1
	_cycle_tick = 0
	var points: Array[SpawnPoint] = _level.get_spawn_points()
	var point: SpawnPoint = points[(_cycle + seed_value) % points.size()]
	_stickman = spawn_stickman(CONFIG, point.global_position)
	_stickman.name = "P0_L%d" % _cycle


func _report() -> void:
	var cost_ratio: float = float(_late_usec) / maxf(float(_early_usec), 1.0)
	metrics["cycles"] = CYCLES
	metrics["max_spawn_speed_px_s"] = snappedf(_max_spawn_speed, 0.1)
	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
	metrics["nodes_early"] = _nodes_early
	metrics["nodes_late"] = _nodes_late
	metrics["cost_ratio_late_vs_early"] = snappedf(cost_ratio, 0.01)
	metrics["usec_per_tick_late"] = snappedf(float(_late_usec) / (10.0 * CYCLE_TICKS), 0.1)
	metrics["invalid_state"] = _invalid
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if _max_spawn_speed > MAX_SPAWN_SPEED:
		problems.append(
			"tiron al aparecer: %.0f px/s (max %.0f)" % [_max_spawn_speed, MAX_SPAWN_SPEED]
		)
	if _max_separation > PEAK_SEPARATION:
		problems.append("pico de separacion %.2f px" % _max_separation)
	if _nodes_early != _nodes_late:
		problems.append("el numero de nodos paso de %d a %d" % [_nodes_early, _nodes_late])
	if cost_ratio > MAX_COST_RATIO:
		problems.append("el coste por tick crecio x%.2f" % cost_ratio)
	finish(problems.is_empty(), "; ".join(problems))
