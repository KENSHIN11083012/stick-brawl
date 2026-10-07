extends Scenario
## Espejo del codec: un stickman simulado corre, salta y recibe un golpe; en cada tick su estado se
## empaqueta en 74 bytes, se desempaqueta y se le pone a un titere dibujado justo encima. Mide cuanto
## se aleja la pose reconstruida de la real y que las marcas (en suelo, mirando a la izquierda,
## aturdido) viajan bien. Todavia no hay red: es lo que vera el otro PC si no se pierde nada.

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const FLOOR_RECT: Rect2 = Rect2(-1200.0, 0.0, 2400.0, 48.0)
const VIEW: Rect2 = Rect2(-640.0, -560.0, 1280.0, 720.0)
const START_HIP: Vector2 = Vector2(-300.0, -70.0)
## El titere se dibuja esta distancia por encima del stickman para poder compararlos a la vista.
const MIRROR_OFFSET: Vector2 = Vector2(0.0, -260.0)
const MIRROR_COLOR: Color = Color(0.3, 0.6, 1.0)
const RUN_RIGHT_TICK: int = 60
const JUMP_TICK: int = 150
const STOP_TICK: int = 240
const RUN_LEFT_TICK: int = 300
const SECOND_JUMP_TICK: int = 360
const AIR_JUMP_TICK: int = 390
const SECOND_STOP_TICK: int = 480
const KNOCK_TICK: int = 520
const END_TICK: int = 700
const KNOCKBACK: Vector2 = Vector2(600.0, -500.0)
const HITSTUN_SECONDS: float = 0.4
const TICK_MS: float = 1000.0 / 120.0

const MAX_POSITION_ERROR: float = 0.125
const MAX_ROTATION_ERROR: float = 0.0001

var _stickman: Stickman = null
var _mirror: StickmanPuppet = null
var _input: PlayerInput = PlayerInput.new()
var _script: ScriptInputProvider = ScriptInputProvider.new()
var _worst_position: float = 0.0
var _worst_rotation: float = 0.0
var _wrong_size: int = 0
var _invalid: int = 0
var _header_mismatches: int = 0
var _flag_mismatches: int = 0
var _flag_ticks: Dictionary[int, int] = { }
var _max_time_step: int = 0
var _last_time_ms: int = -1
var _last_full_time_ms: int = -1


func max_ticks() -> int:
	return END_TICK


func setup() -> void:
	frame_camera(VIEW)
	add_static_box(FLOOR_RECT)
	_stickman = spawn_stickman(CONFIG, START_HIP, 2)
	_stickman.name = "P2_L7"
	_stickman.input = _input
	_mirror = StickmanPuppet.create(CONFIG, 2, START_HIP + MIRROR_OFFSET, MIRROR_COLOR)
	_mirror.name = "Mirror"
	get_world_slot("Players").add_child(_mirror)
	_script.move(RUN_RIGHT_TICK, Vector2.RIGHT).move(STOP_TICK, Vector2.ZERO)
	_script.move(RUN_LEFT_TICK, Vector2.LEFT).move(SECOND_STOP_TICK, Vector2.ZERO)
	_script.tap(JUMP_TICK, &"jump", 4).tap(SECOND_JUMP_TICK, &"jump", 4).tap(
		AIR_JUMP_TICK,
		&"jump",
		4,
	)
	for flag: int in [
		RagdollCodec.Flag.GROUNDED,
		RagdollCodec.Flag.FACING_LEFT,
		RagdollCodec.Flag.HITSTUN,
	]:
		_flag_ticks[flag] = 0


func step(tick: int) -> void:
	_input.end_tick()
	_script.poll(_input, tick)
	if tick == KNOCK_TICK:
		_stickman.apply_knockback(KNOCKBACK, HITSTUN_SECONDS, _stickman.get_center())

	# Hora de red de mentira que da la vuelta a los 16 bits a mitad de la prueba.
	var time_ms: int = 63000 + roundi(tick * TICK_MS)
	var sent: RagdollCodec.Snapshot = RagdollCodec.capture(_stickman, 7, time_ms)
	var data: PackedByteArray = RagdollCodec.encode(sent)
	if data.size() != RagdollCodec.SIZE:
		_wrong_size += 1
	var received: RagdollCodec.Snapshot = RagdollCodec.decode(data)
	if not received.valid:
		_invalid += 1
		return
	_measure(sent, received, time_ms)
	_show(received.pose)
	if tick == END_TICK:
		_report()


func _measure(sent: RagdollCodec.Snapshot, received: RagdollCodec.Snapshot, time_ms: int) -> void:
	for id: int in Segment.COUNT:
		for axis: int in 2:
			var error: float = absf(received.pose[id * 3 + axis] - sent.pose[id * 3 + axis])
			_worst_position = maxf(_worst_position, error)
		var turn: float = angle_difference(sent.pose[id * 3 + 2], received.pose[id * 3 + 2])
		_worst_rotation = maxf(_worst_rotation, absf(turn))
	if received.player_id != 2 or received.life_id != 7:
		_header_mismatches += 1
	if _last_time_ms >= 0:
		# Entre dos ticks seguidos pasan 8 o 9 ms, tambien cuando la hora de 16 bits da la vuelta.
		var time_step: int = RagdollCodec.time_diff_ms(received.time_ms, _last_time_ms)
		_max_time_step = maxi(_max_time_step, absi(time_step))
		if time_step != time_ms - _last_full_time_ms:
			_header_mismatches += 1
	_last_time_ms = received.time_ms
	_last_full_time_ms = time_ms
	var expected: Dictionary[int, bool] = {
		RagdollCodec.Flag.GROUNDED: _stickman.is_grounded(),
		RagdollCodec.Flag.FACING_LEFT: _stickman.facing < 0,
		RagdollCodec.Flag.HITSTUN: _stickman.is_stunned(),
	}
	for flag: int in expected:
		if received.has_flag(flag) != expected[flag]:
			_flag_mismatches += 1
		if received.has_flag(flag):
			_flag_ticks[flag] += 1


## Pone al titere la pose recibida, desplazada para que no tape al stickman.
func _show(pose: PackedFloat32Array) -> void:
	var shifted: PackedFloat32Array = pose.duplicate()
	for id: int in Segment.COUNT:
		shifted[id * 3] += MIRROR_OFFSET.x
		shifted[id * 3 + 1] += MIRROR_OFFSET.y
	_mirror.set_pose(shifted)


func _report() -> void:
	var mirror_gap: Vector2 = _mirror.get_center() - _stickman.get_center() - MIRROR_OFFSET
	metrics["worst_position_error_px"] = snappedf(_worst_position, 0.0001)
	metrics["worst_rotation_error_rad"] = snappedf(_worst_rotation, 0.000001)
	metrics["snapshot_bytes"] = RagdollCodec.SIZE
	metrics["wrong_size"] = _wrong_size
	metrics["invalid"] = _invalid
	metrics["header_mismatches"] = _header_mismatches
	metrics["flag_mismatches"] = _flag_mismatches
	metrics["ticks_grounded"] = _flag_ticks[RagdollCodec.Flag.GROUNDED]
	metrics["ticks_facing_left"] = _flag_ticks[RagdollCodec.Flag.FACING_LEFT]
	metrics["ticks_hitstun"] = _flag_ticks[RagdollCodec.Flag.HITSTUN]
	metrics["max_time_step_ms"] = _max_time_step
	metrics["mirror_gap_px"] = snappedf(mirror_gap.length(), 0.001)
	var problems: PackedStringArray = PackedStringArray()
	if _worst_position > MAX_POSITION_ERROR:
		problems.append(
			"error de posicion %.4f px (max %.3f)" % [_worst_position, MAX_POSITION_ERROR]
		)
	if _worst_rotation > MAX_ROTATION_ERROR:
		problems.append(
			"error de rotacion %.6f rad (max %.4f)" % [_worst_rotation, MAX_ROTATION_ERROR]
		)
	if _wrong_size > 0 or _invalid > 0:
		problems.append("%d snapshots de otro tamano, %d invalidos" % [_wrong_size, _invalid])
	if _header_mismatches > 0:
		problems.append("%d cabeceras distintas de lo enviado" % _header_mismatches)
	if _flag_mismatches > 0:
		problems.append("%d marcas distintas del estado real" % _flag_mismatches)
	# La prueba solo vale si cada marca estuvo encendida y apagada en algun momento.
	for flag: int in _flag_ticks:
		if _flag_ticks[flag] == 0 or _flag_ticks[flag] == END_TICK:
			problems.append("la marca %d no cambio en toda la prueba" % flag)
	if mirror_gap.length() > 2.0 * MAX_POSITION_ERROR:
		problems.append("el titere esta a %.3f px de donde toca" % mirror_gap.length())
	finish(problems.is_empty(), "; ".join(problems))
