extends TrapScenario
## Plataforma movil y ascensor (MechPlatform), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de las mecanicas. La trampa 1 es una plataforma atravesable
## de 200 x 48 que va y viene 240 px en horizontal cada 4 s; la 2, otra igual que sube y baja 240
## px cada 5 s (el ascensor).
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 250 ms, donde dice la funcion que esta cada plataforma
##      (debe salir lo mismo en todos los procesos) y que el cuerpo esta justo ahi.
##   A  el jugador, quieto encima de la plataforma durante dos idas y vueltas: viaja con ella sin
##      resbalar (arrastre), sin despegarse y con la cadera a su altura. En los demas procesos su
##      titere se ve encima, ni adelantado ni atrasado, ni flotando ni hundido (desfase).
##   B  encima, corre a un lado y al otro y salta (dirigiendose en el aire, como haria un jugador):
##      avanza sobre la plataforma y vuelve a caer en ella.
##   C  lo mismo que A en el ascensor, dos subidas y bajadas.
##   D  salta en el ascensor mientras sube y mientras baja: cae otra vez encima.
## El otro jugador se queda en su sitio. Nadie recibe dano.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_SHUTTLE: int = 1
const TRAP_LIFT: int = 2
const STAND_HEIGHT: float = 56.0
## Donde se pone el jugador sobre la plataforma, desde su centro (px; al otro lado en semilla par).
const RIDE_OFFSET: float = 30.0
const TRACK_EVERY_MS: int = 250
const A_PLACE_MS: int = 1000
const A_FROM_MS: int = 2000
const A_UNTIL_MS: int = 10000
const B_UNTIL_MS: int = 15000
const C_PLACE_MS: int = 15200
const C_FROM_MS: int = 16200
const C_UNTIL_MS: int = 26200
const D_UNTIL_MS: int = 31000
const END_MS: int = 31500
const RUN_TICKS: int = 20
const RUN_REST_TICKS: int = 70
const JUMP_WATCH_TICKS: int = 260
const STEER_DEADZONE: float = 12.0
## Quieto encima: lo mas que puede apartarse de su sitio sobre la plataforma (px), lo mas que puede
## separarse la cadera de su altura (px) y cuantos ticks puede pasar sin suelo.
const MAX_DRAG: float = 6.0
const MAX_HEIGHT_ERROR: float = 6.0
const MAX_UNGROUNDED_TICKS: int = 0
## Lo que se ve en cada proceso (el stickman o su titere respecto a la plataforma dibujada): lo mas
## que puede bailar a lo largo de la ventana, y lo mas que puede apartarse de "de pie encima".
const MAX_SEEN_SPREAD: float = 8.0
const MAX_NET_SEEN_SPREAD: float = 14.0
const MAX_SEEN_HEIGHT_ERROR: float = 8.0
const MAX_NET_SEEN_HEIGHT_ERROR: float = 12.0
const MIN_RUN_ADVANCE: float = 25.0
const MIN_JUMP_RISE: float = 120.0

var _stats: Dictionary = { }
var _platforms: Array[MechPlatform] = []
var _marks: PackedStringArray = PackedStringArray()
var _next_mark_ms: int = 0
var _worst_show_error: float = 0.0
var _worst_show_age_ms: float = 0.0
## Ventana de medida en curso ("" = ninguna) y la plataforma sobre la que se mide.
var _window: String = ""
var _ridden: MechPlatform = null
var _rest: Vector2 = Vector2.INF
var _drag: float = 0.0
var _height_error: float = 0.0
var _ungrounded: int = 0
var _off_surface: int = 0
var _seen_min: Vector2 = Vector2.INF
var _seen_max: Vector2 = -Vector2.INF
var _ticks: int = 0
## Mientras salta: se dirige hacia el centro de la plataforma.
var _steering: bool = false


func max_ticks() -> int:
	return 5200


func get_level_id() -> int:
	return LEVEL


## Captura: el jugador sobre la plataforma a medio recorrido y el otro en el ascensor.
func run_shot() -> void:
	frame_camera(Rect2(-2180.0, -560.0, 1560.0, 880.0))
	var shuttle: MechPlatform = get_trap(TRAP_SHUTTLE) as MechPlatform
	var lift: MechPlatform = get_trap(TRAP_LIFT) as MechPlatform
	await wait(60)
	_put_on(user_id, shuttle)
	_put_on(rival_id, lift)
	await wait_tick(SHOT_ACTION_TICK + 200)


func on_tick() -> void:
	_watch_platforms()
	if _steering and owns(user_id) and _ridden != null:
		var offset: float = _get_body_center(_ridden).x - get_center(user_id).x
		inputs[user_id].move = Vector2(signf(offset) if absf(offset) > STEER_DEADZONE else 0.0, 0.0)
	if _window.is_empty() or _ridden == null:
		return
	_ticks += 1
	var seen: Vector2 = get_center(user_id) - _get_body_center(_ridden)
	_seen_min = _seen_min.min(seen)
	_seen_max = _seen_max.max(seen)
	var stickman: Stickman = get_stickman(user_id)
	if stickman == null:
		return
	if _rest == Vector2.INF:
		_rest = seen
	_drag = maxf(_drag, absf(seen.x - _rest.x))
	if not stickman.is_grounded():
		_ungrounded += 1
	else:
		_height_error = maxf(_height_error, absf(stickman.get_ground_distance() - STAND_HEIGHT))
	if stickman.get_ground_surface() != _ridden.get_surface():
		_off_surface += 1


func run_plan() -> void:
	var shuttle: MechPlatform = get_trap(TRAP_SHUTTLE) as MechPlatform
	var lift: MechPlatform = get_trap(TRAP_LIFT) as MechPlatform
	if shuttle == null or lift == null:
		await abort("el nivel no tiene las dos plataformas")
	_platforms = [shuttle, lift]
	# A: quieto en la plataforma que va y viene.
	await until_ms(A_PLACE_MS)
	_put_on(user_id, shuttle)
	await until_ms(A_FROM_MS)
	_open_window("a", shuttle)
	await until_ms(A_UNTIL_MS)
	_close_window()
	# B: corre y salta encima.
	await _run_on("b_run_right", shuttle, 1.0)
	await _run_on("b_run_left", shuttle, -1.0)
	await _jump_on("b_jump", shuttle)
	await until_ms(B_UNTIL_MS)
	# C: quieto en el ascensor.
	await until_ms(C_PLACE_MS)
	_put_on(user_id, lift)
	await until_ms(C_FROM_MS)
	_open_window("c", lift)
	await until_ms(C_UNTIL_MS)
	_close_window()
	# D: salta en el ascensor.
	await _jump_on("d_jump_1", lift)
	await wait(RUN_REST_TICKS)
	await _jump_on("d_jump_2", lift)
	await until_ms(D_UNTIL_MS)
	await until_ms(END_MS)


## Pone a un jugador de este proceso de pie sobre una plataforma, yendo a su velocidad.
func _put_on(player_id: int, platform: MechPlatform) -> void:
	var stickman: Stickman = get_stickman(player_id)
	if stickman == null:
		return
	var top: Vector2 = _get_body_center(platform) - Vector2(0.0, platform.zone.size.y * 0.5)
	place(player_id, top + Vector2(RIDE_OFFSET * side, -STAND_HEIGHT))
	stickman.set_uniform_velocity(platform.get_surface().linear_velocity)


func _get_body_center(platform: MechPlatform) -> Vector2:
	return platform.get_surface().get_body().global_position


func _open_window(label: String, platform: MechPlatform) -> void:
	_window = label
	_ridden = platform
	_rest = Vector2.INF
	_drag = 0.0
	_height_error = 0.0
	_ungrounded = 0
	_off_surface = 0
	_seen_min = Vector2.INF
	_seen_max = -Vector2.INF
	_ticks = 0


func _close_window() -> void:
	var label: String = _window
	_window = ""
	var spread: Vector2 = _seen_max - _seen_min
	var middle: Vector2 = (_seen_max + _seen_min) * 0.5
	# De pie encima: la cadera a media plataforma mas la altura de estar de pie sobre su centro.
	var wanted_y: float = -(_ridden.zone.size.y * 0.5 + STAND_HEIGHT)
	var high: float = maxf(absf(_seen_min.y - wanted_y), absf(_seen_max.y - wanted_y))
	_stat("%s_ticks" % label, _ticks)
	_stat("%s_seen_spread_x_px" % label, snappedf(spread.x, 0.01))
	_stat("%s_seen_spread_y_px" % label, snappedf(spread.y, 0.01))
	_stat("%s_seen_middle" % label, middle.snappedf(0.01))
	_stat("%s_seen_height_error_px" % label, snappedf(high, 0.01))
	var net: bool = role != "local"
	var max_spread: float = MAX_NET_SEEN_SPREAD if net else MAX_SEEN_SPREAD
	var max_high: float = MAX_NET_SEEN_HEIGHT_ERROR if net else MAX_SEEN_HEIGHT_ERROR
	expect(
		spread.x <= max_spread and spread.y <= max_spread,
		"%s: visto, el jugador baila %s px respecto a la plataforma" % [label, spread],
	)
	expect(
		high <= max_high,
		"%s: visto, la cadera queda a %.1f px de su altura sobre la plataforma" % [label, high],
	)
	if not owns(user_id):
		return
	_stat("%s_drag_px" % label, snappedf(_drag, 0.01))
	_stat("%s_height_error_px" % label, snappedf(_height_error, 0.01))
	_stat("%s_ungrounded_ticks" % label, _ungrounded)
	_stat("%s_off_surface_ticks" % label, _off_surface)
	expect(_drag <= MAX_DRAG, "%s: se aparta %.1f px de su sitio en la plataforma" % [label, _drag])
	expect(
		_height_error <= MAX_HEIGHT_ERROR,
		"%s: la cadera se separa %.1f px de su altura" % [label, _height_error],
	)
	expect(
		_ungrounded <= MAX_UNGROUNDED_TICKS and _off_surface <= MAX_UNGROUNDED_TICKS,
		"%s: %d ticks sin suelo y %d fuera de la plataforma" % [label, _ungrounded, _off_surface],
	)


## (Corrutina) Corre RUN_TICKS ticks hacia `direction` sobre la plataforma y para: debe avanzar
## sobre ella y seguir encima.
func _run_on(label: String, platform: MechPlatform, direction: float) -> void:
	_ridden = platform
	var stickman: Stickman = get_stickman(user_id)
	var before: float = get_center(user_id).x - _get_body_center(platform).x
	if stickman != null:
		inputs[user_id].move = Vector2(direction, 0.0)
	await wait(RUN_TICKS)
	if stickman != null:
		inputs[user_id].move = Vector2.ZERO
	await wait(RUN_REST_TICKS)
	if stickman == null:
		return
	var advance: float = (get_center(user_id).x - _get_body_center(platform).x - before) * direction
	_stat("%s_advance_px" % label, snappedf(advance, 0.1))
	expect(
		advance >= MIN_RUN_ADVANCE,
		"%s: corriendo avanza %.1f px sobre la plataforma" % [label, advance],
	)
	expect(
		stickman.is_grounded() and stickman.get_ground_surface() == platform.get_surface(),
		"%s: tras correr no sigue de pie en la plataforma" % label,
	)


## (Corrutina) Salta desde la plataforma, dirigiendose en el aire hacia su centro: debe subir y
## volver a caer en ella.
func _jump_on(label: String, platform: MechPlatform) -> void:
	_ridden = platform
	var stickman: Stickman = get_stickman(user_id)
	var surface: MechSurface = platform.get_surface()
	var start_gap: float = _get_body_center(platform).y - get_center(user_id).y
	var rise: float = 0.0
	var air_ticks: int = 0
	var landed_tick: int = -1
	_steering = true
	set_held(user_id, BUTTON_JUMP, true)
	for index: int in JUMP_WATCH_TICKS:
		await stepped
		if index == TAP_TICKS:
			set_held(user_id, BUTTON_JUMP, false)
		if stickman == null:
			continue
		rise = maxf(rise, _get_body_center(platform).y - get_center(user_id).y - start_gap)
		if not stickman.is_grounded():
			air_ticks += 1
		elif air_ticks > 0 and landed_tick < 0 and stickman.get_ground_surface() == surface:
			landed_tick = index
	_steering = false
	if stickman == null:
		return
	inputs[user_id].move = Vector2.ZERO
	_stat("%s_rise_px" % label, snappedf(rise, 0.1))
	_stat("%s_air_ticks" % label, air_ticks)
	_stat("%s_landed_tick" % label, landed_tick)
	expect(rise >= MIN_JUMP_RISE, "%s: el salto sube %.1f px sobre la plataforma" % [label, rise])
	expect(
		landed_tick >= 0 and stickman.is_grounded() and stickman.get_ground_surface() == surface,
		"%s: tras saltar no vuelve a quedar de pie en la plataforma" % label,
	)


## Cada tick: lo que dice la funcion de cada plataforma en las marcas, y que su cuerpo esta ahi.
func _watch_platforms() -> void:
	var elapsed_ms: int = now_ms()
	while not _platforms.is_empty() and _next_mark_ms <= END_MS - 500 \
			and _next_mark_ms <= elapsed_ms:
		for platform: MechPlatform in _platforms:
			_marks.append(
				"%d:%d:%s" % [_next_mark_ms, platform.trap_id, platform.describe_at(_next_mark_ms)],
			)
		_next_mark_ms += TRACK_EVERY_MS
	for platform: MechPlatform in _platforms:
		_worst_show_error = maxf(_worst_show_error, platform.get_show_error())
		_worst_show_age_ms = maxf(_worst_show_age_ms, absf(elapsed_ms - platform.shown_time_ms))


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	# Las marcas son muchas: se cruza su huella y se ensenan la primera y la ultima.
	metrics["mech_marks"] = "%d:%08x" % [_marks.size(), " ".join(_marks).hash()]
	if not _marks.is_empty():
		metrics["mech_mark_first"] = _marks[0]
		metrics["mech_mark_last"] = _marks[_marks.size() - 1]
	metrics["mech_show_error_px"] = snappedf(_worst_show_error, 0.001)
	metrics["mech_show_age_ms"] = snappedf(_worst_show_age_ms, 0.1)
	var expected: int = ((END_MS - 500) / TRACK_EVERY_MS + 1) * _platforms.size()
	expect(_marks.size() == expected, "marcas: %d (%d)" % [_marks.size(), expected])
	expect(
		_worst_show_error <= MAX_SHOW_ERROR,
		"el cuerpo de una plataforma se aparta %.3f px de su funcion" % _worst_show_error,
	)
	var max_age: int = MAX_SHOW_AGE_MS if role == "local" else MAX_NET_SHOW_AGE_MS
	expect(
		_worst_show_age_ms <= max_age,
		"una plataforma llego a ir %.0f ms fuera de hora" % _worst_show_age_ms,
	)
	expect(commit_log.is_empty(), "hubo golpes: %s" % " ".join(commit_log))
	expect(tenths_of(user_id) == 0 and tenths_of(rival_id) == 0, "alguien recibio dano")
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
