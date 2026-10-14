extends TrapScenario
## Cinta transportadora (MechConveyor), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de las mecanicas. Es la trampa 4: una plataforma
## atravesable de 320 x 48 (x de 40 a 360, parte de arriba en y = -174) que arrastra a 140 px/s
## hacia la derecha.
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 250 ms, lo que han avanzado las marcas de la cinta (sale del
##      reloj de la ronda: lo mismo en todos los procesos).
##   A  el jugador, puesto quieto en el extremo izquierdo: la cinta se lo lleva a su velocidad (el
##      suelo bajo sus pies va a 140 px/s y el va con el), sin despegarse, hasta que se sale por el
##      extremo derecho y acaba de pie en el suelo de abajo. En los demas procesos su titere se ve
##      viajar a la misma velocidad.
##   B  puesto en el centro, corre en contra: avanza a su velocidad de carrera menos la de la cinta.
##   C  puesto en el extremo izquierdo, corre a favor: a su velocidad de carrera mas la de la cinta.
## El otro jugador se queda en su sitio. Nadie recibe dano.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_BELT: int = 4
const STAND_HEIGHT: float = 56.0
const TRACK_EVERY_MS: int = 250
const END_INSET: float = 36.0
const A_MS: int = 1000
## Ventana en la que se mide la velocidad a la que lo lleva la cinta (ya asentado, aun encima).
const A_FROM_MS: int = 1500
const A_UNTIL_MS: int = 2400
const A_FLOOR_MS: int = 4500
const B_MS: int = 5000
const C_MS: int = 7000
const END_MS: int = 9000
const RUN_SETTLE_TICKS: int = 20
## Corriendo: ticks de arranque (a 2800 px/s^2 tarda 18 en llegar a 420 px/s) y de medida.
const RUN_START_TICKS: int = 24
const RUN_WINDOW_TICKS: int = 16
const RUN_REST_TICKS: int = 90
const TICKS_PER_SECOND: float = 120.0
## Lo que puede apartarse la velocidad medida de la esperada (parte de ella).
const SPEED_TOLERANCE: float = 0.15
const NET_SPEED_TOLERANCE: float = 0.25
const MAX_OFF_TICKS: int = 0
const FLOOR_HIP_Y: float = -56.0
const FLOOR_TOLERANCE: float = 12.0

var _stats: Dictionary = { }
var _belt: MechConveyor = null
var _marks: PackedStringArray = PackedStringArray()
var _next_mark_ms: int = 0
var _worst_show_error: float = 0.0
## Ventana A: donde estaba el jugador (visto) al abrirse y al cerrarse, y a que horas.
var _a_open: bool = false
var _a_first_x: float = NAN
var _a_first_ms: int = 0
var _a_last_x: float = 0.0
var _a_last_ms: int = 0
var _a_off_ticks: int = 0
var _a_ground_speed: float = 0.0


func max_ticks() -> int:
	return 2400


func get_level_id() -> int:
	return LEVEL


## Captura: el jugador a media cinta, llevado por ella.
func run_shot() -> void:
	frame_camera(Rect2(-180.0, -420.0, 760.0, 500.0))
	_belt = get_trap(TRAP_BELT) as MechConveyor
	await wait_tick(SHOT_ACTION_TICK)
	_put_at(_belt.zone.position.x + END_INSET)
	await wait(260)


func on_tick() -> void:
	if _belt == null:
		return
	var elapsed_ms: int = now_ms()
	while _next_mark_ms <= END_MS - 500 and _next_mark_ms <= elapsed_ms:
		_marks.append("%d:%s" % [_next_mark_ms, _belt.describe_at(_next_mark_ms)])
		_next_mark_ms += TRACK_EVERY_MS
	_worst_show_error = maxf(_worst_show_error, _belt.get_show_error())
	if not _a_open:
		return
	var x: float = get_center(user_id).x
	if is_nan(_a_first_x):
		_a_first_x = x
		_a_first_ms = elapsed_ms
	_a_last_x = x
	_a_last_ms = elapsed_ms
	var stickman: Stickman = get_stickman(user_id)
	if stickman == null:
		return
	if stickman.get_ground_surface() != _belt.get_surface():
		_a_off_ticks += 1
	_a_ground_speed = maxf(_a_ground_speed, stickman.get_ground_velocity().x)


func run_plan() -> void:
	_belt = get_trap(TRAP_BELT) as MechConveyor
	if _belt == null:
		await abort("el nivel no tiene la cinta")
	var speed: float = _belt.belt.speed
	var run_speed: float = SpawnManager.CONFIG.run_speed
	var left: float = _belt.zone.position.x + END_INSET
	var stickman: Stickman = get_stickman(user_id)
	# A: quieto, la cinta se lo lleva y lo deja caer por el extremo.
	await until_ms(A_MS)
	_put_at(left)
	await until_ms(A_FROM_MS)
	_a_open = true
	await until_ms(A_UNTIL_MS)
	_a_open = false
	var seen_speed: float = (_a_last_x - _a_first_x) * 1000.0 / maxi(_a_last_ms - _a_first_ms, 1)
	_stat("a_seen_speed_px_s", snappedf(seen_speed, 0.1))
	var tolerance: float = NET_SPEED_TOLERANCE if role != "local" else SPEED_TOLERANCE
	expect(
		absf(seen_speed - speed) <= absf(speed) * tolerance,
		"A: visto, la cinta lo lleva a %.1f px/s (va a %.1f)" % [seen_speed, speed],
	)
	if stickman != null:
		_stat("a_off_ticks", _a_off_ticks)
		_stat("a_ground_speed_px_s", snappedf(_a_ground_speed, 0.1))
		expect(_a_off_ticks <= MAX_OFF_TICKS, "A: %d ticks sin pisar la cinta" % _a_off_ticks)
		expect(
			is_equal_approx(_a_ground_speed, speed),
			"A: Balance dice que el suelo va a %.1f px/s" % _a_ground_speed,
		)
	await until_ms(A_FLOOR_MS)
	if stickman != null:
		var hip: Vector2 = get_center(user_id)
		_stat("a_end_hip", hip.snappedf(0.1))
		expect(
			hip.x > _belt.zone.end.x and stickman.is_grounded()
			and stickman.get_ground_surface() == null
			and absf(hip.y - FLOOR_HIP_Y) <= FLOOR_TOLERANCE,
			"A: no acabo de pie en el suelo pasada la cinta (cadera en %s)" % hip,
		)
	# B: corre en contra desde el centro.
	await until_ms(B_MS)
	_put_at(_belt.zone.get_center().x)
	await wait(RUN_SETTLE_TICKS)
	var against: float = await _measure_run(-1.0)
	if stickman != null:
		_stat("b_speed_px_s", snappedf(against, 0.1))
		expect(
			absf(against - (speed - run_speed)) <= run_speed * SPEED_TOLERANCE,
			"B: corriendo en contra va a %.1f px/s (%.1f)" % [against, speed - run_speed],
		)
	# C: corre a favor desde el extremo izquierdo.
	await until_ms(C_MS)
	_put_at(left)
	await wait(RUN_SETTLE_TICKS)
	var along: float = await _measure_run(1.0)
	if stickman != null:
		_stat("c_speed_px_s", snappedf(along, 0.1))
		expect(
			absf(along - (speed + run_speed)) <= run_speed * SPEED_TOLERANCE,
			"C: corriendo a favor va a %.1f px/s (%.1f)" % [along, speed + run_speed],
		)
	await until_ms(END_MS)


## Pone al jugador de pie sobre la cinta en esa x, ya a la velocidad de la cinta.
func _put_at(x: float) -> void:
	var stickman: Stickman = get_stickman(user_id)
	if stickman == null:
		return
	place(user_id, Vector2(x, _belt.zone.position.y - STAND_HEIGHT))
	stickman.set_uniform_velocity(Vector2(_belt.belt.speed, 0.0))


## (Corrutina) Corre hacia `direction`: tras RUN_START_TICKS ticks de arranque mide la velocidad media (px/s)
## durante RUN_WINDOW_TICKS ticks, y para. En los procesos que no manejan al jugador devuelve 0.
func _measure_run(direction: float) -> float:
	var stickman: Stickman = get_stickman(user_id)
	if stickman != null:
		inputs[user_id].move = Vector2(direction, 0.0)
	await wait(RUN_START_TICKS)
	var from: float = get_center(user_id).x
	var on_belt: bool = stickman != null and stickman.get_ground_surface() == _belt.get_surface()
	await wait(RUN_WINDOW_TICKS)
	var speed: float = (get_center(user_id).x - from) * TICKS_PER_SECOND / RUN_WINDOW_TICKS
	if stickman != null:
		on_belt = on_belt and stickman.get_ground_surface() == _belt.get_surface()
		expect(on_belt, "corriendo %+.0f se sale de la cinta antes de acabar la medida" % direction)
		inputs[user_id].move = Vector2.ZERO
	await wait(RUN_REST_TICKS)
	return speed if stickman != null else 0.0


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	# Las marcas son muchas: se cruza su huella y se ensenan dos.
	metrics["mech_marks"] = "%d:%08x" % [_marks.size(), " ".join(_marks).hash()]
	if _marks.size() > 5:
		metrics["mech_mark_first"] = _marks[1]
		metrics["mech_mark_last"] = _marks[5]
	metrics["mech_show_error_px"] = snappedf(_worst_show_error, 0.001)
	var expected: int = (END_MS - 500) / TRACK_EVERY_MS + 1
	expect(_marks.size() == expected, "marcas: %d (%d)" % [_marks.size(), expected])
	expect(
		_worst_show_error <= MAX_SHOW_ERROR,
		"las marcas de la cinta se apartan %.3f px de su funcion" % _worst_show_error,
	)
	expect(commit_log.is_empty(), "hubo golpes: %s" % " ".join(commit_log))
	expect(tenths_of(user_id) == 0 and tenths_of(rival_id) == 0, "alguien recibio dano")
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
