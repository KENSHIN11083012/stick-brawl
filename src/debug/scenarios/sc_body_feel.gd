extends Scenario
## Cuerpo como el original (sub-fase P6a, docs/TUNING.md "Cuerpo como el original"): mide con numeros
## lo que se vio en el video de Stick Fight, en siete fases con un stickman nuevo en cada una:
##   0 idle         de pie sin tocar nada: recto e inmovil, como una estaca
##   1 run_jump     corre y salta sin soltar: en el aire el cuerpo gira con la inercia
##   2 jump         un salto en el sitio: al aterrizar la cadera cede hondo y tarda en volver
##   3 air_hit      un golpe fuerte en lo alto del salto: sigue girando hasta tocar suelo
##   4 punch        golpe fuerte en horizontal: todo el cuerpo se lanza hacia donde apunta
##   5 jab          un jab en horizontal: el cuerpo acompana
##   6 strong_hit   un golpe fuerte en el suelo: los musculos se sueltan del todo un rato
## Las semillas pares miran y van a la izquierda.

enum Phase {
	IDLE,
	RUN_JUMP,
	JUMP,
	AIR_HIT,
	PUNCH,
	JAB,
	STRONG_HIT,
	DONE,
}

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-3000.0, 0.0, 6000.0, 48.0)
const VIEW_RECT: Rect2 = Rect2(-700.0, -420.0, 1400.0, 560.0)
const SPAWN_HEIGHT: float = 70.0
const PHASE_NAMES: Array[String] = [
	"idle",
	"run_jump",
	"jump",
	"air_hit",
	"punch",
	"jab",
	"strong_hit",
]
const PHASE_TICKS: Array[int] = [800, 600, 480, 600, 420, 360, 420]
const SETTLE_TICKS: int = 180
const IDLE_WINDOW_TICKS: int = 600
const RUN_BEFORE_JUMP_TICKS: int = 90
const LAND_WINDOW_TICKS: int = 90
## La cadera "vuelve" cuando esta a menos de esto de su altura de pie.
const RECOVER_TOLERANCE: float = 2.0
## Golpe fuerte en lo alto del salto (gira del todo desde Stickman.knockback_spin_full_speed) que
## aturde poco: el giro tiene que seguir cuando ya ha vuelto la fuerza.
const AIR_HIT_LAUNCH: Vector2 = Vector2(950.0, -320.0)
const AIR_HIT_STUN: float = 0.2
const STRONG_LAUNCH: Vector2 = Vector2(700.0, -450.0)
const STRONG_STUN: float = 1.0
## Mantener el boton para el golpe fuerte (carga 36 ticks).
const CHARGE_HOLD_TICKS: int = 44
const STRIKE_WINDOW_TICKS: int = 40

# --- Umbrales (fijados antes de afinar; los de antes, en docs/TUNING.md) ---
# Antes de P6a: cadera 2.15 px en reposo, 24.5 grados en el salto corriendo, 17.1 px al aterrizar,
# 20 grados de giro tras el golpe en el aire, 47 grados en el golpe fuerte y 0 ticks de peso muerto.
# El aterrizaje y el golpe fuerte ya pasaban los umbrales del plan (12-18 px y 35 grados): se
# endurecen para que midan el cambio.
const MAX_IDLE_HIP_TRAVEL: float = 1.0
const MIN_RUN_JUMP_TILT: float = deg_to_rad(30.0)
const MIN_LAND_DIP: float = 22.0
const MAX_LAND_DIP: float = 32.0
const MAX_RECOVER_TICKS: int = 120
const MIN_AIR_HIT_SPIN: float = PI
const MIN_PUNCH_LEAN: float = deg_to_rad(65.0)
const MIN_DEAD_TICKS: int = 60
const PEAK_SEPARATION: float = 6.0

var _side: int = 1
var _stickman: Stickman = null
var _input: PlayerInput = null
var _script: ScriptInputProvider = null
var _phase: Phase = Phase.IDLE
var _phase_tick: int = 0
var _invalid: bool = false
var _peak_separation: float = 0.0
var _problems: PackedStringArray = PackedStringArray()

# Lo que mide la fase en curso (se reinicia en _begin_phase).
var _rest_hip_y: float = NAN
var _hip_min: float = INF
var _hip_max: float = -INF
var _arm_min: float = INF
var _arm_max: float = -INF
var _knee_sum: float = 0.0
var _samples: int = 0
var _was_airborne: bool = false
var _land_tick: int = -1
var _recover_tick: int = -1
var _deepest: float = 0.0
var _max_tilt: float = 0.0
var _spin: float = 0.0
var _last_chest: float = NAN
var _hit_tick: int = -1
var _dead_ticks: int = 0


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
	_begin_phase(Phase.IDLE)


func step(_tick: int) -> void:
	_phase_tick += 1
	_input.end_tick()
	_script.poll(_input, _phase_tick)
	_invalid = _invalid or _stickman.has_invalid_state()
	_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
	match _phase:
		Phase.IDLE:
			_step_idle()
		Phase.RUN_JUMP:
			_step_air_tilt()
		Phase.JUMP:
			_step_landing()
		Phase.AIR_HIT:
			_step_air_hit()
		Phase.PUNCH, Phase.JAB:
			_step_punch()
		Phase.STRONG_HIT:
			_step_strong_hit()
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
	_rest_hip_y = NAN
	_hip_min = INF
	_hip_max = -INF
	_arm_min = INF
	_arm_max = -INF
	_knee_sum = 0.0
	_samples = 0
	_was_airborne = false
	_land_tick = -1
	_recover_tick = -1
	_deepest = 0.0
	_max_tilt = 0.0
	_spin = 0.0
	_last_chest = NAN
	_hit_tick = -1
	_dead_ticks = 0
	_input = PlayerInput.new()
	_script = ScriptInputProvider.new()
	var x: float = 0.0
	if phase == Phase.RUN_JUMP:
		x = -_side * 300.0
	_stickman = spawn_stickman(CONFIG, Vector2(x, -SPAWN_HEIGHT))
	_stickman.name = "P0_B%d" % phase
	_stickman.input = _input
	_stickman.set_facing(_side)
	var side: Vector2 = Vector2(_side, 0.0)
	match phase:
		Phase.RUN_JUMP:
			_script.move(SETTLE_TICKS, side)
			_script.tap(SETTLE_TICKS + RUN_BEFORE_JUMP_TICKS, &"jump")
		Phase.JUMP, Phase.AIR_HIT:
			_script.tap(SETTLE_TICKS, &"jump")
		Phase.PUNCH:
			_script.aim(0, side)
			_script.tap(SETTLE_TICKS, &"attack", CHARGE_HOLD_TICKS)
		Phase.JAB:
			_script.aim(0, side)
			_script.tap(SETTLE_TICKS, &"attack")

# --- Fases ---


func _step_idle() -> void:
	var since: int = _phase_tick - SETTLE_TICKS
	if since < 0 or since >= IDLE_WINDOW_TICKS:
		return
	var hip: float = _hip_y()
	_hip_min = minf(_hip_min, hip)
	_hip_max = maxf(_hip_max, hip)
	var arm: float = _stickman.segments[Segment.Id.FOREARM_NEAR].global_rotation
	_arm_min = minf(_arm_min, arm)
	_arm_max = maxf(_arm_max, arm)
	_knee_sum += _knee_flex()
	_samples += 1


## Cuanto se inclina el pecho en el aire (salto corriendo).
func _step_air_tilt() -> void:
	if _phase_tick < SETTLE_TICKS:
		return
	if not _stickman.is_grounded():
		_was_airborne = true
		_max_tilt = maxf(_max_tilt, absf(_chest_tilt()))
	elif _was_airborne and _land_tick < 0:
		_land_tick = _phase_tick


## Cuanto baja la cadera al aterrizar y cuanto tarda en volver a su altura de pie.
func _step_landing() -> void:
	if _phase_tick == SETTLE_TICKS - 1:
		_rest_hip_y = _hip_y()
	if _phase_tick < SETTLE_TICKS:
		return
	if not _stickman.is_grounded():
		_was_airborne = true
		return
	if not _was_airborne:
		return
	if _land_tick < 0:
		_land_tick = _phase_tick
	var since: int = _phase_tick - _land_tick
	var dip: float = _hip_y() - _rest_hip_y
	if since <= LAND_WINDOW_TICKS:
		_deepest = maxf(_deepest, dip)
	if _recover_tick < 0 and since > 4 and _deepest > 0.0 and absf(dip) <= RECOVER_TOLERANCE:
		_recover_tick = _phase_tick


## Golpe flojo en lo alto del salto: cuanto gira el pecho hasta volver a tocar suelo.
func _step_air_hit() -> void:
	if _phase_tick < SETTLE_TICKS:
		return
	var grounded: bool = _stickman.is_grounded()
	if not grounded:
		_was_airborne = true
	if _hit_tick < 0:
		if _was_airborne and _stickman.get_velocity().y > -40.0:
			_hit_tick = _phase_tick
			_stickman.apply_knockback(
				Vector2(AIR_HIT_LAUNCH.x * _side, AIR_HIT_LAUNCH.y),
				AIR_HIT_STUN,
			)
			_last_chest = _chest_angle()
		return
	if _land_tick >= 0:
		return
	if grounded and _phase_tick - _hit_tick > 6:
		_land_tick = _phase_tick
		return
	var chest: float = _chest_angle()
	_spin += absf(angle_difference(_last_chest, chest))
	_last_chest = chest


## Lo que se inclina el pecho hacia donde golpea, desde que sale el golpe.
func _step_punch() -> void:
	var release: int = SETTLE_TICKS + (CHARGE_HOLD_TICKS if _phase == Phase.PUNCH else 1)
	if _phase_tick < release or _phase_tick > release + STRIKE_WINDOW_TICKS:
		return
	_max_tilt = maxf(_max_tilt, _chest_tilt() * _side)


func _step_strong_hit() -> void:
	if _phase_tick == SETTLE_TICKS:
		_stickman.apply_knockback(Vector2(STRONG_LAUNCH.x * _side, STRONG_LAUNCH.y), STRONG_STUN)
	if _phase_tick < SETTLE_TICKS:
		return
	if _stickman.get_effective_strength() <= 0.001 and _stickman.get_upright_strength() <= 0.001:
		_dead_ticks += 1


func _close_phase() -> void:
	var name: String = PHASE_NAMES[_phase]
	var row: Dictionary[String, Variant] = { }
	match _phase:
		Phase.IDLE:
			var travel: float = _hip_max - _hip_min
			row["hip_travel_px"] = snappedf(travel, 0.01)
			row["arm_travel_rad"] = snappedf(_arm_max - _arm_min, 0.001)
			row["knee_flex_rad"] = snappedf(_knee_sum / maxi(_samples, 1), 0.001)
			_expect(
				travel <= MAX_IDLE_HIP_TRAVEL,
				"idle: la cadera sube y baja %.2f px (max %.1f)" % [travel, MAX_IDLE_HIP_TRAVEL],
			)
		Phase.RUN_JUMP:
			row["max_tilt_deg"] = snappedf(rad_to_deg(_max_tilt), 0.1)
			_expect(_land_tick >= 0, "run_jump: no volvio a tocar suelo")
			_expect(
				_max_tilt >= MIN_RUN_JUMP_TILT,
				"run_jump: el pecho se inclina %.1f grados en el aire (min %.0f)"
				% [rad_to_deg(_max_tilt), rad_to_deg(MIN_RUN_JUMP_TILT)],
			)
		Phase.JUMP:
			var recover: int = _recover_tick - _land_tick if _recover_tick >= 0 else -1
			row["land_dip_px"] = snappedf(_deepest, 0.1)
			row["recover_ticks"] = recover
			_expect(_land_tick >= 0, "jump: no volvio a tocar suelo")
			_expect(
				_deepest >= MIN_LAND_DIP and _deepest <= MAX_LAND_DIP,
				"jump: la cadera baja %.1f px al aterrizar (entre %.0f y %.0f)"
				% [_deepest, MIN_LAND_DIP, MAX_LAND_DIP],
			)
			_expect(
				recover >= 0 and recover <= MAX_RECOVER_TICKS,
				"jump: vuelve a su altura en %d ticks (max %d)" % [recover, MAX_RECOVER_TICKS],
			)
		Phase.AIR_HIT:
			row["spin_deg"] = snappedf(rad_to_deg(_spin), 0.1)
			_expect(_hit_tick >= 0, "air_hit: no llego a lo alto del salto")
			_expect(
				_spin >= MIN_AIR_HIT_SPIN,
				"air_hit: el pecho gira %.0f grados hasta tocar suelo (min %.0f)"
				% [rad_to_deg(_spin), rad_to_deg(MIN_AIR_HIT_SPIN)],
			)
		Phase.PUNCH, Phase.JAB:
			row["lean_deg"] = snappedf(rad_to_deg(_max_tilt), 0.1)
			if _phase == Phase.PUNCH:
				_expect(
					_max_tilt >= MIN_PUNCH_LEAN,
					"punch: el pecho se inclina %.1f grados hacia el golpe (min %.0f)"
					% [rad_to_deg(_max_tilt), rad_to_deg(MIN_PUNCH_LEAN)],
				)
		Phase.STRONG_HIT:
			row["dead_ticks"] = _dead_ticks
			_expect(
				_dead_ticks >= MIN_DEAD_TICKS,
				"strong_hit: musculos sueltos del todo %d ticks (min %d)"
				% [_dead_ticks, MIN_DEAD_TICKS],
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


func _hip_y() -> float:
	return _stickman.segments[Segment.Id.HIP].global_position.y


## Angulo del pecho en el mundo (0 = derecho; positivo = la cabeza hacia la derecha).
func _chest_angle() -> float:
	return _stickman.segments[Segment.Id.CHEST].global_rotation


func _chest_tilt() -> float:
	return angle_difference(0.0, _chest_angle())


## Flexion media de las dos rodillas (rad).
func _knee_flex() -> float:
	var segs: Array[Segment] = _stickman.segments
	var near: float = absf(
		angle_difference(
			segs[Segment.Id.THIGH_NEAR].global_rotation,
			segs[Segment.Id.SHIN_NEAR].global_rotation,
		),
	)
	var far: float = absf(
		angle_difference(
			segs[Segment.Id.THIGH_FAR].global_rotation,
			segs[Segment.Id.SHIN_FAR].global_rotation,
		),
	)
	return (near + far) * 0.5
