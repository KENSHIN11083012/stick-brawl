extends Scenario
## Pausa el juego 1 s con un stickman en plena caida y lo reanuda. Durante la pausa nada debe moverse,
## y al reanudar el stickman debe seguir con la misma velocidad y con las articulaciones intactas.

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const START: Vector2 = Vector2(0.0, -600.0)
const PAUSE_AT_TICK: int = 60
const PAUSE_TICKS: int = 120
const AFTER_TICKS: int = 300
const RESUME_WINDOW_TICKS: int = 30

const MAX_DRIFT: float = 0.01
const MAX_RESUME_SEPARATION: float = 1.0
const MIN_SPEED_RATIO: float = 0.95
const MAX_SPEED_RATIO: float = 1.10

var _stickman: Stickman = null
var _pose_at_pause: PackedFloat32Array = PackedFloat32Array()
var _speed_at_pause: float = 0.0
var _speed_after_resume: float = 0.0
var _max_drift: float = 0.0
var _resume_separation: float = 0.0
var _invalid: bool = false


func max_ticks() -> int:
	return PAUSE_AT_TICK + PAUSE_TICKS + AFTER_TICKS


func setup() -> void:
	var level: Level = add_level(LEVEL_SCENE)
	frame_camera(level.get_camera_rect().grow_individual(0.0, 300.0, 0.0, 0.0))
	_stickman = spawn_stickman(CONFIG, START)
	_stickman.name = "P0_L0"


func step(tick: int) -> void:
	_invalid = _invalid or _stickman.has_invalid_state()
	var resume_tick: int = PAUSE_AT_TICK + PAUSE_TICKS
	if tick == PAUSE_AT_TICK:
		_pose_at_pause = _stickman.get_pose()
		_speed_at_pause = _stickman.get_velocity().length()
		get_tree().paused = true
	elif tick > PAUSE_AT_TICK and tick < resume_tick:
		_max_drift = maxf(_max_drift, _pose_distance(_pose_at_pause, _stickman.get_pose()))
	elif tick == resume_tick:
		_max_drift = maxf(_max_drift, _pose_distance(_pose_at_pause, _stickman.get_pose()))
		get_tree().paused = false
	elif tick == resume_tick + 2:
		_speed_after_resume = _stickman.get_velocity().length()
	if tick > resume_tick and tick <= resume_tick + RESUME_WINDOW_TICKS:
		_resume_separation = maxf(_resume_separation, _stickman.get_max_joint_separation())
	if tick < max_ticks():
		return

	var speed_ratio: float = _speed_after_resume / maxf(_speed_at_pause, 1.0)
	var landed: bool = (
		_stickman.get_center().y > -120.0 and _stickman.get_velocity().length() < 60.0
	)
	metrics["max_drift_while_paused_px"] = snappedf(_max_drift, 0.0001)
	metrics["speed_at_pause_px_s"] = snappedf(_speed_at_pause, 0.1)
	metrics["speed_after_resume_px_s"] = snappedf(_speed_after_resume, 0.1)
	metrics["resume_separation_px"] = snappedf(_resume_separation, 0.01)
	metrics["landed_after_resume"] = landed
	metrics["invalid_state"] = _invalid
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if _max_drift > MAX_DRIFT:
		problems.append("se movio %.3f px durante la pausa" % _max_drift)
	if speed_ratio < MIN_SPEED_RATIO or speed_ratio > MAX_SPEED_RATIO:
		problems.append(
			"al reanudar va al %.0f %% de la velocidad que llevaba" % (speed_ratio * 100.0)
		)
	if _resume_separation > MAX_RESUME_SEPARATION:
		problems.append("articulaciones a %.2f px al reanudar" % _resume_separation)
	if not landed:
		problems.append("tras reanudar no siguio simulando hasta el suelo")
	finish(problems.is_empty(), "; ".join(problems))


## Mayor diferencia de posicion (px) entre dos poses.
func _pose_distance(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var worst: float = 0.0
	for id: int in Segment.COUNT:
		var delta: Vector2 = Vector2(a[id * 3] - b[id * 3], a[id * 3 + 1] - b[id * 3 + 1])
		worst = maxf(worst, delta.length())
	return worst
