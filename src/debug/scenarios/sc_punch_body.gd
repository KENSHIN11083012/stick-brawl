extends Scenario
## El golpe con todo el cuerpo (sub-fase P6c, docs/TUNING.md "El golpe con todo el cuerpo"): en el video
## de Stick Fight cada punetazo, tambien el flojo, tumba el cuerpo hacia el golpe (unos 70 grados en
## 0.13 s), abre las piernas y vuelve derecho en unos 0.3 s. Cinco fases, cada una con un stickman nuevo:
##   0 jab_aimed     un jab apuntando en horizontal (como con el raton)
##   1 jab_plain     un jab sin apuntar (el golpe de 4c, como con el mando sin apuntar)
##   2 strong        un golpe fuerte apuntando en horizontal
##   3 burst         BURST_JABS jabs seguidos, tan rapido como deja el cooldown: nunca deja el suelo
##                   y al final esta de pie y derecho
## En cada golpe se mide, desde el tick en que sale (se suelta el boton): la inclinacion maxima del
## pecho hacia el golpe, el tick en que pasa del minimo (solo se exige en los jabs: el fuerte sale de
## la carga, echado atras), la inclinacion LEAN_BACK_TICKS despues de acabar el golpe y la separacion
## maxima de los pies mientras golpea.
## Las semillas pares miran y golpean a la izquierda.

enum Phase {
	JAB_AIMED,
	JAB_PLAIN,
	STRONG,
	BURST,
	DONE,
}

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const JAB: AttackData = preload("res://data/attacks/jab.tres")
const STRONG_PUNCH: AttackData = preload("res://data/attacks/strong_punch.tres")
const FLOOR_RECT: Rect2 = Rect2(-3000.0, 0.0, 6000.0, 48.0)
const VIEW_RECT: Rect2 = Rect2(-700.0, -420.0, 1400.0, 560.0)
const SPAWN_HEIGHT: float = 70.0
const PHASE_NAMES: Array[String] = ["jab_aimed", "jab_plain", "strong", "burst"]
const PHASE_TICKS: Array[int] = [300, 300, 360, 900]
const SETTLE_TICKS: int = 180
## Mantener el boton para el golpe fuerte (carga 36 ticks).
const CHARGE_HOLD_TICKS: int = 44
## Rafaga: un jab cada BURST_SLOT_TICKS (el cooldown del jab es 36).
const BURST_JABS: int = 10
const BURST_SLOT_TICKS: int = 37
## Tras el ultimo jab de la rafaga: cuanto se espera para mirar si esta de pie.
const BURST_SETTLE_TICKS: int = 60
const MAX_BURST_END_TILT: float = deg_to_rad(15.0)
## Mientras dura la rafaga el pecho nunca pasa de esto (seria caerse).
const MAX_BURST_TILT: float = deg_to_rad(100.0)

# --- Umbrales (fijados antes de afinar; los de antes de P6c, en docs/TUNING.md) ---
# Original (video, 15 fps): ~70 grados en 2 fotogramas (0.133 s = 16 ticks), derecho en ~0.3 s, pies
# separados ~la mitad de la altura. El plan decia 12 ticks (0.1 s), mal redondeado; con musculos mas
# rapidos la cadera se levantaba del suelo en `punch`. Erick aprobo 16 el 2026-10-25.
const MIN_JAB_LEAN: float = deg_to_rad(55.0)
const MAX_TICKS_TO_LEAN: int = 16
const MIN_STRONG_LEAN: float = deg_to_rad(75.0)
const MAX_LEAN_AFTER: float = deg_to_rad(15.0)
const LEAN_BACK_TICKS: int = 36
## Separacion de los pies, como parte de la altura del stickman de pie (pies a coronilla).
const MIN_FEET_RATIO: float = 0.35
const PEAK_SEPARATION: float = 6.0

var _side: int = 1
var _stickman: Stickman = null
var _input: PlayerInput = null
var _script: ScriptInputProvider = null
var _phase: Phase = Phase.JAB_AIMED
var _phase_tick: int = 0
var _invalid: bool = false
var _peak_separation: float = 0.0
var _problems: PackedStringArray = PackedStringArray()
var _height: float = 0.0

# Lo que mide la fase en curso (se reinicia en _begin_phase).
var _release_ticks: PackedInt32Array = PackedInt32Array()
var _max_lean: float = 0.0
var _lean_tick: int = -1
var _lean_after: float = NAN
var _max_feet: float = 0.0
var _burst_max_tilt: float = 0.0
var _burst_end_tilt: float = NAN
var _burst_end_grounded: bool = false
var _air_ticks: int = 0
var _rest_hip_y: float = 0.0
var _hip_rise: float = 0.0


func max_ticks() -> int:
	var total: int = 0
	for ticks: int in PHASE_TICKS:
		total += ticks
	return total + 1


func setup() -> void:
	frame_camera(VIEW_RECT)
	add_static_box(FLOOR_RECT)
	_side = -1 if seed_value % 2 == 0 else 1
	metrics["side"] = _side
	_begin_phase(Phase.JAB_AIMED)


func step(_tick: int) -> void:
	_phase_tick += 1
	_input.end_tick()
	_script.poll(_input, _phase_tick)
	_invalid = _invalid or _stickman.has_invalid_state()
	_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
	if _phase_tick == SETTLE_TICKS - 1:
		_height = _stickman_height()
		_rest_hip_y = _stickman.get_center().y
	if _phase_tick >= SETTLE_TICKS:
		_hip_rise = maxf(_hip_rise, _rest_hip_y - _stickman.get_center().y)
	if _phase == Phase.BURST:
		_step_burst()
	else:
		_step_strike()
	if _phase_tick < PHASE_TICKS[_phase]:
		return
	_close_phase()
	if _phase + 1 == Phase.DONE:
		_finish()
		return
	_begin_phase((_phase + 1) as Phase)


func _begin_phase(phase: Phase) -> void:
	if _stickman != null:
		_stickman.queue_free()
	_phase = phase
	_phase_tick = 0
	_release_ticks = PackedInt32Array()
	_max_lean = 0.0
	_lean_tick = -1
	_lean_after = NAN
	_max_feet = 0.0
	_burst_max_tilt = 0.0
	_burst_end_tilt = NAN
	_burst_end_grounded = false
	_input = PlayerInput.new()
	_script = ScriptInputProvider.new()
	_stickman = spawn_stickman(CONFIG, Vector2(0.0, -SPAWN_HEIGHT))
	_stickman.name = "P0_C%d" % phase
	_stickman.input = _input
	_stickman.set_facing(_side)
	var side: Vector2 = Vector2(_side, 0.0)
	match phase:
		Phase.JAB_AIMED:
			_script.aim(0, side)
			_tap(SETTLE_TICKS, 1)
		Phase.JAB_PLAIN:
			_tap(SETTLE_TICKS, 1)
		Phase.STRONG:
			_script.aim(0, side)
			_tap(SETTLE_TICKS, CHARGE_HOLD_TICKS)
		Phase.BURST:
			_script.aim(0, side)
			for index: int in BURST_JABS:
				_tap(SETTLE_TICKS + index * BURST_SLOT_TICKS, 1)


## Pulsa atacar en `tick` y lo suelta `held` ticks despues: el golpe sale al soltar.
func _tap(tick: int, held: int) -> void:
	_script.tap(tick, &"attack", held)
	_release_ticks.append(tick + held)

# --- Fases ---


## Un golpe: inclinacion, cuando pasa del minimo, la de despues y los pies.
func _step_strike() -> void:
	if _release_ticks.is_empty():
		return
	var release: int = _release_ticks[0]
	var attack: AttackData = STRONG_PUNCH if _phase == Phase.STRONG else JAB
	var end: int = release + attack.get_total_ticks()
	var since: int = _phase_tick - release
	if since < 0:
		return
	var lean: float = _lean()
	if _phase_tick <= end:
		_max_lean = maxf(_max_lean, lean)
		_max_feet = maxf(_max_feet, _feet_gap())
		if _lean_tick < 0 and lean >= _min_lean():
			_lean_tick = since
	if _phase_tick == end + LEAN_BACK_TICKS:
		_lean_after = absf(_tilt())


## La rafaga: nunca se cae y al final esta de pie y derecho.
func _step_burst() -> void:
	if _phase_tick < _release_ticks[0]:
		return
	var last: int = _release_ticks[_release_ticks.size() - 1]
	var end: int = last + JAB.get_total_ticks()
	if _phase_tick <= end:
		_burst_max_tilt = maxf(_burst_max_tilt, absf(_tilt()))
		if not _stickman.is_grounded():
			_air_ticks += 1
		_max_lean = maxf(_max_lean, _lean())
	if _phase_tick == end + BURST_SETTLE_TICKS:
		_burst_end_tilt = absf(_tilt())
		_burst_end_grounded = _stickman.is_grounded()


func _min_lean() -> float:
	return MIN_STRONG_LEAN if _phase == Phase.STRONG else MIN_JAB_LEAN


func _close_phase() -> void:
	var name: String = PHASE_NAMES[_phase]
	var row: Dictionary[String, Variant] = { }
	row["lean_deg"] = snappedf(rad_to_deg(_max_lean), 0.1)
	row["hip_rise_px"] = snappedf(_hip_rise, 0.1)
	_hip_rise = 0.0
	if _phase == Phase.BURST:
		row["max_tilt_deg"] = snappedf(rad_to_deg(_burst_max_tilt), 0.1)
		row["end_tilt_deg"] = snappedf(rad_to_deg(_burst_end_tilt), 0.1)
		row["end_grounded"] = _burst_end_grounded
		row["air_ticks"] = _air_ticks
		_expect(_air_ticks == 0, "burst: %d ticks sin suelo mientras golpeaba" % _air_ticks)
		_expect(
			_burst_max_tilt <= MAX_BURST_TILT,
			"burst: el pecho llega a %.0f grados (se cae; max %.0f)"
			% [rad_to_deg(_burst_max_tilt), rad_to_deg(MAX_BURST_TILT)],
		)
		_expect(
			_burst_end_grounded and _burst_end_tilt <= MAX_BURST_END_TILT,
			(
				"burst: %d ticks despues no esta de pie y derecho (suelo %s, %.0f grados)"
				% [BURST_SETTLE_TICKS, _burst_end_grounded, rad_to_deg(_burst_end_tilt)]
			),
		)
	else:
		var feet_ratio: float = _max_feet / maxf(_height, 1.0)
		row["lean_tick"] = _lean_tick
		row["lean_after_deg"] = snappedf(rad_to_deg(_lean_after), 0.1)
		row["feet_px"] = snappedf(_max_feet, 0.1)
		row["feet_ratio"] = snappedf(feet_ratio, 0.01)
		row["height_px"] = snappedf(_height, 0.1)
		_expect(
			_max_lean >= _min_lean(),
			"%s: el pecho se inclina %.1f grados hacia el golpe (min %.0f)"
			% [name, rad_to_deg(_max_lean), rad_to_deg(_min_lean())],
		)
		# Lo deprisa que se tumba, solo en los jabs: el golpe fuerte sale de la carga, echado atras.
		if _phase != Phase.STRONG:
			_expect(
				_lean_tick >= 0 and _lean_tick <= MAX_TICKS_TO_LEAN,
				"%s: pasa de %.0f grados en el tick %d del golpe (max %d)"
				% [name, rad_to_deg(_min_lean()), _lean_tick, MAX_TICKS_TO_LEAN],
			)
		_expect(
			_lean_after <= MAX_LEAN_AFTER,
			"%s: %d ticks despues del golpe sigue a %.1f grados (max %.0f)"
			% [name, LEAN_BACK_TICKS, rad_to_deg(_lean_after), rad_to_deg(MAX_LEAN_AFTER)],
		)
		_expect(
			feet_ratio >= MIN_FEET_RATIO,
			"%s: los pies se separan %.0f px, %.2f de la altura (min %.2f)"
			% [name, _max_feet, feet_ratio, MIN_FEET_RATIO],
		)
	row["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	_expect(
		_peak_separation <= PEAK_SEPARATION,
		"%s: articulaciones separadas %.2f px (max %.0f)"
		% [name, _peak_separation, PEAK_SEPARATION],
	)
	metrics[name] = row


func _finish() -> void:
	_expect(not _invalid, "estado fisico invalido (NaN o velocidades fuera de rango)")
	finish(_problems.is_empty(), "; ".join(_problems))


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


## Angulo del pecho respecto a la vertical (0 = derecho; positivo = la cabeza hacia la derecha).
func _tilt() -> float:
	return angle_difference(0.0, _stickman.segments[Segment.Id.CHEST].global_rotation)


## Lo que se inclina el pecho hacia donde golpea.
func _lean() -> float:
	return _tilt() * _side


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
