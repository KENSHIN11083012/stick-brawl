extends TrapScenario
## Plataforma giratoria (MechPlatform con giro), por el camino de verdad, igual en local y en red
## (ver TrapScenario), en el nivel de prueba de las mecanicas. Es la trampa 3: una plataforma solida
## de 260 x 48 que gira sobre su centro, una vuelta cada 8 s. Esta plana cada 4 s (a las horas
## multiplo de 4000 ms); 622 ms despues se inclina 28 grados (ahi empieza a resbalar quien este
## encima) y a los 1022 ms, 46 (ya no se agarra nada).
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 250 ms, donde dice la funcion que esta (centro y giro; lo
##      mismo en todos los procesos) y que el cuerpo esta justo ahi.
##   A  el jugador, puesto en el centro medio segundo antes de que quede plana: mientras la
##      inclinacion es pequena (de -22 a 22 grados) sigue de pie en su sitio, girando con ella. En
##      los demas procesos su titere se ve encima.
##   B  sigue alli sin tocar nada: al inclinarse mas resbala cuesta abajo, se cae de la plataforma y
##      acaba de pie en el suelo de abajo, sin que el cuerpo se rompa.
##   C  puesto cerca de la punta que sube cuando queda plana: el suelo bajo sus pies se mueve (lo
##      dice Balance) y sigue de pie mientras la inclinacion es pequena.
##   D  de pie en el centro con la plataforma plana, salta: vuelve a caer en ella.
## El otro jugador se queda en su sitio. Nadie recibe dano.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_SPINNER: int = 3
const STAND_HEIGHT: float = 56.0
const TRACK_EVERY_MS: int = 250
const FLAT_EVERY_MS: int = 4000
## Media ventana "de inclinacion pequena" alrededor de cada hora plana (ms): +-22.5 grados.
const GENTLE_MS: int = 500
const A_FLAT_MS: int = 4000
## Cuando ya tiene que haber resbalado (60 grados) y cuando tiene que estar en el suelo.
const B_SLID_MS: int = 5350
const B_FLOOR_MS: int = 8300
const C_FLAT_MS: int = 12000
const C_OFFSET: float = 90.0
const D_FLAT_MS: int = 16000
const END_MS: int = 18500
const D_JUMP_WATCH_TICKS: int = 200
## De pie con poca inclinacion: lo mas que puede moverse sobre la plataforma (px, a lo largo de
## ella) y cuantos ticks puede pasar sin pisarla.
const MAX_GENTLE_SLIP: float = 10.0
const MAX_OFF_TICKS: int = 0
const MAX_SEEN_SLIP: float = 14.0
const MAX_NET_SEEN_SLIP: float = 22.0
const MIN_SLID: float = 30.0
const MIN_GROUND_SPEED: float = 40.0
const FLOOR_HIP_Y: float = -56.0
const FLOOR_TOLERANCE: float = 12.0
const FOOT_REACH: float = 110.0
const SETTLE_TICKS: int = 4
## Lo que se espera, tras colocar al jugador, para empezar a medir lo que se ve de el (ms).
const SEEN_DELAY_MS: int = 350

var _stats: Dictionary = { }
var _spinner: MechPlatform = null
var _marks: PackedStringArray = PackedStringArray()
var _next_mark_ms: int = 0
var _worst_show_error: float = 0.0
var _worst_show_age_ms: float = 0.0
var _window: String = ""
var _rest: Vector2 = Vector2.INF
var _slip: float = 0.0
var _off_ticks: int = 0
var _seen_min: Vector2 = Vector2.INF
var _seen_max: Vector2 = -Vector2.INF
var _peak_ground_speed: float = 0.0
var _seen_from_ms: int = 0


func max_ticks() -> int:
	return 3700


func get_level_id() -> int:
	return LEVEL


## Captura: el jugador sobre la plataforma ya inclinada, a punto de resbalar (se sube medio segundo
## antes de que quede plana, a los 4 s de ronda; con ventana, a los 4.45 s va por los 20 grados:
## -ShotTick 935 mas o menos).
func run_shot() -> void:
	frame_camera(Rect2(-1020.0, -560.0, 840.0, 620.0))
	_spinner = get_trap(TRAP_SPINNER) as MechPlatform
	await until_ms(A_FLAT_MS - GENTLE_MS)
	_put_on(0.0)
	await until_ms(B_FLOOR_MS)


func on_tick() -> void:
	if _spinner == null:
		return
	_watch_spinner()
	if _window.is_empty():
		return
	var seen: Vector2 = _get_foot_local()
	# Lo que se ve cuenta un poco despues de colocarlo: su titere llega con retraso.
	if now_ms() >= _seen_from_ms:
		_seen_min = _seen_min.min(seen)
		_seen_max = _seen_max.max(seen)
	var stickman: Stickman = get_stickman(user_id)
	if stickman == null:
		return
	if _rest == Vector2.INF:
		_rest = seen
	_slip = maxf(_slip, absf(seen.x - _rest.x))
	if stickman.get_ground_surface() != _spinner.get_surface():
		_off_ticks += 1
	_peak_ground_speed = maxf(_peak_ground_speed, stickman.get_ground_velocity().length())


func run_plan() -> void:
	_spinner = get_trap(TRAP_SPINNER) as MechPlatform
	if _spinner == null or not _spinner.path.spins():
		await abort("el nivel no tiene la plataforma giratoria")
	# A: en el centro mientras la inclinacion es pequena.
	await until_ms(A_FLAT_MS - GENTLE_MS)
	_put_on(0.0)
	await wait(SETTLE_TICKS)
	_open_window("a")
	await until_ms(A_FLAT_MS + GENTLE_MS)
	_close_window()
	# B: sin tocar nada, resbala y se cae.
	var slid_from: float = _get_foot_local().x
	await until_ms(B_SLID_MS)
	var stickman: Stickman = get_stickman(user_id)
	if stickman != null:
		var slid: float = absf(_get_foot_local().x - slid_from)
		var gone: bool = stickman.get_ground_surface() != _spinner.get_surface()
		_stat("b_slid_px", snappedf(slid, 0.1))
		_stat("b_gone_at_60", gone)
		expect(
			slid >= MIN_SLID or gone,
			"B: con 60 grados solo ha resbalado %.1f px y sigue encima" % slid,
		)
	await until_ms(B_FLOOR_MS)
	if stickman != null:
		var hip: Vector2 = get_center(user_id)
		_stat("b_end_hip", hip.snappedf(0.1))
		expect(
			stickman.is_grounded() and stickman.get_ground_surface() == null
			and absf(hip.y - FLOOR_HIP_Y) <= FLOOR_TOLERANCE,
			"B: no acabo de pie en el suelo (cadera en %s)" % hip,
		)
	# C: cerca de la punta, con poca inclinacion.
	await until_ms(C_FLAT_MS - GENTLE_MS)
	_put_on(C_OFFSET * side)
	await wait(SETTLE_TICKS)
	_open_window("c")
	await until_ms(C_FLAT_MS + GENTLE_MS)
	_close_window()
	if stickman != null:
		expect(
			_peak_ground_speed >= MIN_GROUND_SPEED,
			"C: el suelo bajo los pies llego a %.1f px/s" % _peak_ground_speed,
		)
	# D: salta en el centro con la plataforma plana.
	await until_ms(D_FLAT_MS - GENTLE_MS)
	_put_on(0.0)
	await until_ms(D_FLAT_MS - GENTLE_MS / 2)
	await _jump()
	await until_ms(END_MS)


## Pone al jugador de pie sobre la cara de arriba de la plataforma, a `along` px de su centro (a lo
## largo de ella), con la velocidad del suelo en ese punto.
func _put_on(along: float) -> void:
	var stickman: Stickman = get_stickman(user_id)
	if stickman == null:
		return
	var xf: Transform2D = _spinner.get_surface().get_body().global_transform
	# La cara que mira hacia arriba ahora (cada media vuelta es la otra).
	var up: float = -1.0 if xf.y.y > 0.0 else 1.0
	var foot: Vector2 = xf * Vector2(along, up * _spinner.zone.size.y * 0.5)
	place(user_id, foot - Vector2(0.0, STAND_HEIGHT))
	stickman.set_uniform_velocity(_spinner.get_surface().get_velocity_at(foot))


## Donde pisa el jugador (el punto de la plataforma que tiene bajo la cadera; sin plataforma debajo,
## la cadera) en las coordenadas de la plataforma: x a lo largo, y a traves, con la cara de arriba
## siempre en y negativa. Vale igual para un stickman que para su titere.
func _get_foot_local() -> Vector2:
	var xf: Transform2D = _spinner.get_surface().get_body().global_transform
	var hip: Vector2 = get_center(user_id)
	var drop: float = MechSurface.ray_drop(xf, _spinner.zone.size, hip, FOOT_REACH)
	var foot: Vector2 = hip + Vector2(0.0, drop if drop != MechSurface.NO_HIT else 0.0)
	var local: Vector2 = xf.affine_inverse() * foot
	return local if xf.y.y > 0.0 else -local


func _open_window(label: String) -> void:
	_window = label
	_rest = Vector2.INF
	_slip = 0.0
	_off_ticks = 0
	_seen_min = Vector2.INF
	_seen_max = -Vector2.INF
	_peak_ground_speed = 0.0
	_seen_from_ms = now_ms() + SEEN_DELAY_MS


func _close_window() -> void:
	var label: String = _window
	_window = ""
	var spread: Vector2 = _seen_max - _seen_min
	_stat("%s_seen_slip_px" % label, snappedf(spread.x, 0.01))
	_stat("%s_seen_lift_px" % label, snappedf(spread.y, 0.01))
	var max_seen: float = MAX_NET_SEEN_SLIP if role != "local" else MAX_SEEN_SLIP
	expect(
		spread.x <= max_seen,
		"%s: visto, el jugador se mueve %.1f px sobre la plataforma" % [label, spread.x],
	)
	if not owns(user_id):
		return
	_stat("%s_slip_px" % label, snappedf(_slip, 0.01))
	_stat("%s_off_ticks" % label, _off_ticks)
	_stat("%s_ground_speed_px_s" % label, snappedf(_peak_ground_speed, 0.1))
	expect(
		_slip <= MAX_GENTLE_SLIP,
		"%s: con poca inclinacion se mueve %.1f px sobre la plataforma" % [label, _slip],
	)
	expect(
		_off_ticks <= MAX_OFF_TICKS,
		"%s: %d ticks sin pisar la plataforma" % [label, _off_ticks],
	)


## (Corrutina) Salta y debe volver a caer en la plataforma.
func _jump() -> void:
	var stickman: Stickman = get_stickman(user_id)
	var surface: MechSurface = _spinner.get_surface()
	var air_ticks: int = 0
	var landed_tick: int = -1
	set_held(user_id, BUTTON_JUMP, true)
	for index: int in D_JUMP_WATCH_TICKS:
		await stepped
		if index == TAP_TICKS:
			set_held(user_id, BUTTON_JUMP, false)
		if stickman == null:
			continue
		if not stickman.is_grounded():
			air_ticks += 1
		elif air_ticks > 0 and landed_tick < 0 and stickman.get_ground_surface() == surface:
			landed_tick = index
	if stickman == null:
		return
	_stat("d_air_ticks", air_ticks)
	_stat("d_landed_tick", landed_tick)
	expect(landed_tick >= 0, "D: tras saltar no vuelve a caer en la plataforma")


func _watch_spinner() -> void:
	var elapsed_ms: int = now_ms()
	while _next_mark_ms <= END_MS - 500 and _next_mark_ms <= elapsed_ms:
		_marks.append("%d:%s" % [_next_mark_ms, _spinner.describe_at(_next_mark_ms)])
		_next_mark_ms += TRACK_EVERY_MS
	_worst_show_error = maxf(_worst_show_error, _spinner.get_show_error())
	_worst_show_age_ms = maxf(_worst_show_age_ms, absf(elapsed_ms - _spinner.shown_time_ms))


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	# Las marcas son muchas: se cruza su huella y se ensenan dos.
	metrics["mech_marks"] = "%d:%08x" % [_marks.size(), " ".join(_marks).hash()]
	if _marks.size() > 9:
		metrics["mech_mark_first"] = _marks[0]
		metrics["mech_mark_last"] = _marks[9]
	metrics["mech_show_error_px"] = snappedf(_worst_show_error, 0.001)
	metrics["mech_show_age_ms"] = snappedf(_worst_show_age_ms, 0.1)
	var expected: int = (END_MS - 500) / TRACK_EVERY_MS + 1
	expect(_marks.size() == expected, "marcas: %d (%d)" % [_marks.size(), expected])
	expect(
		_worst_show_error <= MAX_SHOW_ERROR,
		"el cuerpo de la plataforma se aparta %.3f px de su funcion" % _worst_show_error,
	)
	var max_age: int = MAX_SHOW_AGE_MS if role == "local" else MAX_NET_SHOW_AGE_MS
	expect(
		_worst_show_age_ms <= max_age,
		"la plataforma llego a ir %.0f ms fuera de hora" % _worst_show_age_ms,
	)
	expect(commit_log.is_empty(), "hubo golpes: %s" % " ".join(commit_log))
	expect(tenths_of(user_id) == 0 and tenths_of(rival_id) == 0, "alguien recibio dano")
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
