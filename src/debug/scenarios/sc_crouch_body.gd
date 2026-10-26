extends Scenario
## Agacharse con abajo (sub-fase P9): de pie y sin moverse, con el mando hacia abajo el stickman se agacha
## (rodillas dobladas, torso adelante, guardia) y lo alto de su cuerpo baja tanto que el tajo alto de la
## Armadura (a 90 px del suelo, 26 de grueso) le pasa por encima. Dos fases, con un stickman nuevo en cada una:
##   0 crouch   de pie, abajo durante HOLD_TICKS y suelta: la cadera baja deprisa, nada del cuerpo pasa de
##              MAX_TOP_PX, no deja el suelo ni se va del sitio, y al soltar vuelve a su altura
##   1 drop     sobre una plataforma atravesable, abajo + salto: la atraviesa (lo de siempre sigue igual)
## Las semillas pares miran a la izquierda.

enum Phase {
	CROUCH,
	DROP,
	DONE,
}

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-3000.0, 0.0, 6000.0, 48.0)
const ONEWAY_RECT: Rect2 = Rect2(-300.0, -200.0, 600.0, 24.0)
const VIEW_RECT: Rect2 = Rect2(-700.0, -420.0, 1400.0, 560.0)
const SPAWN_HEIGHT: float = 70.0
const PHASE_TICKS: Array[int] = [600, 420]
const PHASE_NAMES: Array[String] = ["crouch", "drop"]
const SETTLE_TICKS: int = 180
const HOLD_TICKS: int = 240
## Desde aqui (ticks agachado) se mira lo alto del cuerpo y si se mueve.
const STEADY_FROM_TICKS: int = 40
const DROP_TICKS_LIMIT: int = 120

# --- Umbrales ---
## Bajar 18 px cayendo libre ya cuesta 23 ticks (0.5 g t^2): el plan decia 20, mal calculado; 30 (0.25 s).
const MIN_HIP_DROP: float = 18.0
const MAX_DROP_TICKS: int = 30
## Lo mas alto del cuerpo agachado (px sobre el suelo): el tajo alto de la Armadura va de 77 a 103.
const MAX_TOP_PX: float = 70.0
const MAX_DRIFT: float = 3.0
const MAX_HEIGHT_ERROR: float = 3.0
const MAX_STAND_TICKS: int = 40
const PEAK_SEPARATION: float = 6.0

var _side: int = 1
var _stickman: Stickman = null
var _input: PlayerInput = null
var _script: ScriptInputProvider = null
var _phase: Phase = Phase.CROUCH
var _phase_tick: int = 0
var _invalid: bool = false
var _peak_separation: float = 0.0
var _problems: PackedStringArray = PackedStringArray()
var _rest_hip_y: float = NAN
var _drop_tick: int = -1
var _max_top: float = -INF
var _x_min: float = INF
var _x_max: float = -INF
var _airborne: int = 0
var _stand_tick: int = -1
var _below_tick: int = -1


func max_ticks() -> int:
	return PHASE_TICKS[0] + PHASE_TICKS[1] + 1


func setup() -> void:
	frame_camera(VIEW_RECT)
	add_static_box(FLOOR_RECT)
	add_static_box(
		Rect2(ONEWAY_RECT.position + Vector2(3000.0, 0.0), ONEWAY_RECT.size),
		Layers.WORLD_ONEWAY,
	)
	_side = -1 if seed_value % 2 == 0 else 1
	metrics["side"] = _side
	_begin_phase(Phase.CROUCH)


func _begin_phase(phase: Phase) -> void:
	if _stickman != null:
		_stickman.queue_free()
	_phase = phase
	_phase_tick = 0
	_input = PlayerInput.new()
	_script = ScriptInputProvider.new()
	var spawn: Vector2 = Vector2(0.0, -SPAWN_HEIGHT)
	if phase == Phase.DROP:
		spawn = Vector2(3000.0, ONEWAY_RECT.position.y - SPAWN_HEIGHT)
	_stickman = spawn_stickman(CONFIG, spawn)
	_stickman.name = "P0_K%d" % phase
	_stickman.input = _input
	_stickman.set_facing(_side)
	match phase:
		Phase.CROUCH:
			_script.move(SETTLE_TICKS, Vector2(0.0, 1.0))
			_script.move(SETTLE_TICKS + HOLD_TICKS, Vector2.ZERO)
		Phase.DROP:
			_script.move(SETTLE_TICKS, Vector2(0.0, 1.0))
			_script.tap(SETTLE_TICKS + 10, &"jump", 4)
			_script.move(SETTLE_TICKS + 30, Vector2.ZERO)


func step(_tick: int) -> void:
	_phase_tick += 1
	_input.end_tick()
	_script.poll(_input, _phase_tick)
	_invalid = _invalid or _stickman.has_invalid_state()
	_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
	if _phase == Phase.CROUCH:
		_step_crouch()
	else:
		_step_drop()
	if _phase_tick < PHASE_TICKS[_phase]:
		return
	_close_phase()
	if _phase + 1 == Phase.DONE:
		_finish()
		return
	_begin_phase((_phase + 1) as Phase)


func _step_crouch() -> void:
	if _phase_tick == SETTLE_TICKS - 1:
		_rest_hip_y = _hip_y()
	var since: int = _phase_tick - SETTLE_TICKS
	if since < 0:
		return
	if since < HOLD_TICKS:
		# Se agacha pasados crouch_delay_ticks con abajo: desde ahi se cuenta.
		if _drop_tick < 0 and _hip_y() - _rest_hip_y >= MIN_HIP_DROP:
			_drop_tick = since - CONFIG.crouch_delay_ticks
		if since >= STEADY_FROM_TICKS:
			_max_top = maxf(_max_top, _top_height())
			var x: float = _stickman.get_center_of_mass().x
			_x_min = minf(_x_min, x)
			_x_max = maxf(_x_max, x)
			if not _stickman.is_grounded():
				_airborne += 1
		return
	var after: int = since - HOLD_TICKS
	if _stand_tick < 0 and after > 2 and absf(_hip_y() - _rest_hip_y) <= MAX_HEIGHT_ERROR:
		_stand_tick = after


func _step_drop() -> void:
	if _below_tick < 0 and _hip_y() > ONEWAY_RECT.end.y + 20.0:
		_below_tick = _phase_tick - SETTLE_TICKS


func _close_phase() -> void:
	var row: Dictionary[String, Variant] = { }
	if _phase == Phase.CROUCH:
		row["drop_tick"] = _drop_tick
		row["max_top_px"] = snappedf(_max_top, 0.1)
		row["drift_px"] = snappedf(_x_max - _x_min, 0.01)
		row["airborne_ticks"] = _airborne
		row["stand_ticks"] = _stand_tick
		_expect(
			_drop_tick >= 0 and _drop_tick <= MAX_DROP_TICKS,
			"crouch: la cadera baja %.0f px en el tick %d (max %d)"
			% [MIN_HIP_DROP, _drop_tick, MAX_DROP_TICKS],
		)
		_expect(
			_max_top <= MAX_TOP_PX,
			"crouch: lo alto del cuerpo llega a %.1f px del suelo (max %.0f)"
			% [_max_top, MAX_TOP_PX],
		)
		_expect(
			_x_max - _x_min <= MAX_DRIFT,
			"crouch: se mueve %.2f px agachado (max %.0f)" % [_x_max - _x_min, MAX_DRIFT],
		)
		_expect(_airborne == 0, "crouch: %d ticks sin suelo agachado" % _airborne)
		_expect(
			_stand_tick >= 0 and _stand_tick <= MAX_STAND_TICKS,
			"crouch: vuelve a su altura en %d ticks (max %d)" % [_stand_tick, MAX_STAND_TICKS],
		)
	else:
		row["below_tick"] = _below_tick
		_expect(
			_below_tick >= 0 and _below_tick <= DROP_TICKS_LIMIT,
			"drop: no atraveso la plataforma con abajo + salto (tick %d)" % _below_tick,
		)
	row["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	_expect(
		_peak_separation <= PEAK_SEPARATION,
		"%s: articulaciones separadas %.2f px" % [PHASE_NAMES[_phase], _peak_separation],
	)
	metrics[PHASE_NAMES[_phase]] = row


func _finish() -> void:
	_expect(not _invalid, "estado fisico invalido (NaN o velocidades fuera de rango)")
	finish(_problems.is_empty(), "; ".join(_problems))


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _hip_y() -> float:
	return _stickman.segments[Segment.Id.HIP].global_position.y


## Lo mas alto del cuerpo (px sobre el suelo, y = 0): los dos extremos de cada hueso.
func _top_height() -> float:
	var top: float = -INF
	for id: int in Segment.COUNT:
		var segment: Segment = _stickman.segments[id]
		var half: float = CONFIG.bone_lengths[id] * 0.5
		for end: float in [-half, half]:
			top = maxf(top, -segment.to_global(Vector2(0.0, end)).y)
	return top
