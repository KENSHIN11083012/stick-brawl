extends Scenario
## Correr como el original (sub-fase P6d, docs/TUNING.md "Correr como el original"): en el video de Stick
## Fight el muneco corre muy inclinado hacia delante (30-45 grados), con zancadas largas (los pies a mas
## de la mitad de su altura) y los brazos abiertos. Un stickman corre a fondo RUN_TICKS ticks por un suelo
## largo y suelta el mando. Se mide, mientras corre (desde MEASURE_FROM_TICKS): la inclinacion media y
## la maxima del pecho hacia donde corre, la separacion maxima de los pies y la parte de los ticks en
## que pisa el suelo; al soltar, cuanto tarda en quedarse parado y derecho. El polvo lo mide
## test_run_body (hace falta FxRig). Las semillas pares corren a la izquierda.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-6000.0, 0.0, 12000.0, 48.0)
const VIEW_RECT: Rect2 = Rect2(-700.0, -420.0, 1400.0, 560.0)
const SPAWN_HEIGHT: float = 70.0
const SETTLE_TICKS: int = 180
const RUN_TICKS: int = 360
const MEASURE_FROM_TICKS: int = 60
const STOP_WINDOW_TICKS: int = 240
## Parado y derecho: casi sin velocidad, en el suelo y con el pecho a menos de esto.
const STOPPED_SPEED: float = 30.0
const UPRIGHT_TILT: float = deg_to_rad(15.0)

# --- Umbrales (fijados antes de afinar; los de antes, en docs/TUNING.md) ---
const MIN_MEAN_LEAN: float = deg_to_rad(30.0)
const MIN_FEET_RATIO: float = 0.5
const MIN_GROUNDED_RATIO: float = 0.95
const MAX_STOP_TICKS: int = 90
const PEAK_SEPARATION: float = 6.0

var _side: int = 1
var _stickman: Stickman = null
var _input: PlayerInput = null
var _script: ScriptInputProvider = null
var _tick: int = 0
var _invalid: bool = false
var _peak_separation: float = 0.0
var _problems: PackedStringArray = PackedStringArray()
var _height: float = 0.0
var _lean_sum: float = 0.0
var _max_lean: float = 0.0
var _samples: int = 0
var _grounded: int = 0
var _max_feet: float = 0.0
var _max_speed: float = 0.0
var _stop_tick: int = -1


func max_ticks() -> int:
	return SETTLE_TICKS + RUN_TICKS + STOP_WINDOW_TICKS + 1


func setup() -> void:
	frame_camera(VIEW_RECT)
	add_static_box(FLOOR_RECT)
	_side = -1 if seed_value % 2 == 0 else 1
	metrics["side"] = _side
	_input = PlayerInput.new()
	_script = ScriptInputProvider.new()
	_stickman = spawn_stickman(CONFIG, Vector2(0.0, -SPAWN_HEIGHT))
	_stickman.name = "P0_R"
	_stickman.input = _input
	_stickman.set_facing(_side)
	_script.move(SETTLE_TICKS, Vector2(_side, 0.0))
	_script.move(SETTLE_TICKS + RUN_TICKS, Vector2.ZERO)


func step(_p_tick: int) -> void:
	_tick += 1
	_input.end_tick()
	_script.poll(_input, _tick)
	_invalid = _invalid or _stickman.has_invalid_state()
	_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
	if _tick == SETTLE_TICKS - 1:
		_height = _stickman_height()
	var running: int = _tick - SETTLE_TICKS
	if running >= MEASURE_FROM_TICKS and running < RUN_TICKS:
		var lean: float = _tilt() * _side
		_lean_sum += lean
		_max_lean = maxf(_max_lean, lean)
		_samples += 1
		if _stickman.is_grounded():
			_grounded += 1
		_max_feet = maxf(_max_feet, _feet_gap())
		_max_speed = maxf(_max_speed, absf(_stickman.get_velocity().x))
	var stopping: int = running - RUN_TICKS
	if stopping >= 0 and _stop_tick < 0 and _is_stopped():
		_stop_tick = stopping
	if _tick >= max_ticks() - 1:
		_finish()


func _is_stopped() -> bool:
	return (
		_stickman.is_grounded() and absf(_stickman.get_velocity().x) <= STOPPED_SPEED
		and absf(_tilt()) <= UPRIGHT_TILT
	)


func _finish() -> void:
	var mean: float = _lean_sum / maxf(float(_samples), 1.0)
	var feet_ratio: float = _max_feet / maxf(_height, 1.0)
	var grounded_ratio: float = float(_grounded) / maxf(float(_samples), 1.0)
	metrics["mean_lean_deg"] = snappedf(rad_to_deg(mean), 0.1)
	metrics["max_lean_deg"] = snappedf(rad_to_deg(_max_lean), 0.1)
	metrics["feet_px"] = snappedf(_max_feet, 0.1)
	metrics["feet_ratio"] = snappedf(feet_ratio, 0.01)
	metrics["height_px"] = snappedf(_height, 0.1)
	metrics["grounded_ratio"] = snappedf(grounded_ratio, 0.001)
	metrics["max_speed_px_s"] = snappedf(_max_speed, 0.1)
	metrics["stop_ticks"] = _stop_tick
	metrics["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	_expect(
		mean >= MIN_MEAN_LEAN,
		"el pecho se inclina %.1f grados de media corriendo (min %.0f)"
		% [rad_to_deg(mean), rad_to_deg(MIN_MEAN_LEAN)],
	)
	_expect(
		feet_ratio >= MIN_FEET_RATIO,
		"los pies se separan %.0f px, %.2f de la altura (min %.2f)"
		% [_max_feet, feet_ratio, MIN_FEET_RATIO],
	)
	_expect(
		grounded_ratio >= MIN_GROUNDED_RATIO,
		"pisa el suelo el %.1f %% de los ticks (min %.0f %%)"
		% [grounded_ratio * 100.0, MIN_GROUNDED_RATIO * 100.0],
	)
	_expect(
		_stop_tick >= 0 and _stop_tick <= MAX_STOP_TICKS,
		"tarda %d ticks en quedarse parado y derecho (max %d)" % [_stop_tick, MAX_STOP_TICKS],
	)
	_expect(
		_peak_separation <= PEAK_SEPARATION,
		"articulaciones separadas %.2f px (max %.0f)" % [_peak_separation, PEAK_SEPARATION],
	)
	_expect(not _invalid, "estado fisico invalido (NaN o velocidades fuera de rango)")
	finish(_problems.is_empty(), "; ".join(_problems))


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


## Angulo del pecho respecto a la vertical (0 = derecho; positivo = la cabeza hacia la derecha).
func _tilt() -> float:
	return angle_difference(0.0, _stickman.segments[Segment.Id.CHEST].global_rotation)


## Donde acaba un pie: la punta de abajo de su pantorrilla.
func _foot(shin_id: int) -> Vector2:
	var shin: Segment = _stickman.segments[shin_id]
	return shin.to_global(Vector2(0.0, CONFIG.bone_lengths[shin_id] * 0.5))


## Distancia en horizontal entre los dos pies.
func _feet_gap() -> float:
	return absf(_foot(Segment.Id.SHIN_NEAR).x - _foot(Segment.Id.SHIN_FAR).x)


## Altura del stickman de pie: de los pies a lo alto de la cabeza.
func _stickman_height() -> float:
	var head: Segment = _stickman.segments[Segment.Id.HEAD]
	var top: float = head.to_global(Vector2(0.0, -CONFIG.bone_lengths[Segment.Id.HEAD] * 0.5)).y
	var feet: float = maxf(_foot(Segment.Id.SHIN_NEAR).y, _foot(Segment.Id.SHIN_FAR).y)
	return feet - top
