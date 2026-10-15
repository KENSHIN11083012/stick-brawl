extends TrapScenario
## Cajas fisicas (MechBoxes + BoxAuthority), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de la segunda tanda (201). Las cajas del nivel, por numero:
##   0-5    una pila de 6 cajas de 64 px en x = -2200 ("quieta")
##   6-9    una torre de 4 en x = -1800
##   10     una caja alta de 96 x 192 en x = -1400 (el apoyo) y, encima, 11: una de 96 x 64
##   12-51  un campo de 8 x 5 cajas de x = -1100 a -588 (40 cajas)
##
## Guion (ms de red desde el inicio de la ronda). Cada paso espera a algo que se ve (que las cajas
## esten quietas en este proceso), nunca lee en un instante fijo lo que cambia por red:
##   A  el host despierta la pila quieta sin empujarla: no tiembla (la de arriba se mueve menos de
##      MAX_QUIET_DRIFT px) y se vuelve a congelar sola.
##   B  quien pega (--user) da un golpe fuerte a la torre desde un lado: el host lo acepta y la torre
##      se derrumba (la caja de arriba acaba al menos una caja mas abajo).
##   C  quien pega se sube a la caja 11; el host quita su apoyo (la 10): la caja cae 192 px y el
##      jugador cae con ella, de pie encima, sin separarse.
##   D  el host hace explotar un cohete en medio del campo de 40 cajas: salen volando y se derrumba.
##      Se mide lo que cuesta cada tick mientras se mueven.
##   E  se espera a que todo este quieto: todos los procesos deben tener la misma lista de reposos
##      (pose exacta de cada caja al quedarse quieta), las mismas cajas quitadas y cada caja donde
##      dice su ultimo reposo.
## Nadie recibe dano: las cajas no hacen dano y los jugadores estan lejos de la explosion.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde a cada paso.

const LEVEL: int = LevelLoader.LEVEL_MECH2
const QUIET_FIRST: int = 0
const QUIET_COUNT: int = 6
const TOWER_FIRST: int = 6
const TOWER_COUNT: int = 4
const SUPPORT_BOX: int = 10
const RIDER_BOX: int = 11
const FIELD_FIRST: int = 12
const FIELD_COUNT: int = 40
const BOX_SIDE: float = 64.0
const ROCKET_KIND: int = 20
const BUTTON_ATTACK: StringName = &"attack"
## Ticks con el boton pulsado para el golpe fuerte (carga de 36).
const STRONG_HOLD_TICKS: int = 45
const TOWER_X: float = -1800.0
## Cadera de quien pega: a esta distancia del borde de la torre.
const PUNCH_GAP: float = 38.0
const RIDER_X: float = -1400.0
const RIDER_TOP_Y: float = -256.0
const STAND_HEIGHT: float = 56.0
const FIELD_CENTER: Vector2 = Vector2(-844.0, -160.0)
## Donde esperan los jugadores cuando no hacen nada: lejos de todo.
const PARK_X: float = 500.0
const RIVAL_X: float = 800.0
const A_WAKE_MS: int = 1500
const A_END_MS: int = 4200
const B_MS: int = 4500
const B_STRIKE_MS: int = 5200
const B_END_MS: int = 10000
const C_MS: int = 10300
const C_DROP_MS: int = 11300
const C_END_MS: int = 13500
const D_MS: int = 14000
const D_COST_MS: int = 3000
const E_WAIT_TICKS: int = 1500
## A: lo mas que se mueve la caja de arriba de la pila despertada (px) y lo que puede tardar en
## volver a estar quieta (ms).
const MAX_QUIET_DRIFT: float = 2.0
## B: la caja de arriba de la torre acaba al menos esto mas abajo (px), y cuantas cajas de la torre
## se apartan mas de media caja de donde estaban.
const MIN_TOWER_DROP: float = 60.0
const MIN_TOWER_MOVED: int = 2
## C: lo que tiene que bajar el jugador con la caja (px) y lo mas que puede separarse su cadera de
## su altura sobre la caja mientras cae (px; quien lo ve de otro proceso, con mas holgura). Medido en
## local: 22 px, al posarse la caja en el suelo (las piernas encajan el golpe).
const MIN_RIDE_DROP: float = 150.0
const MAX_RIDE_ERROR: float = 30.0
## Lo mismo con el que va subido simulado en un cliente (la caja que ve es la del host con retraso):
## medido, 45-46 px y 54-56 ticks sin pisarla al final de la caida (el jugador llega al suelo un
## poco despues que la caja). Problema conocido, ver docs/STATUS.md.
const MAX_CLIENT_RIDE_ERROR: float = 60.0
const MAX_SEEN_RIDE_ERROR: float = 60.0
## D: cajas del campo que se apartan mas de una caja de donde estaban, y cuantas llegan a estar
## despiertas a la vez.
const MIN_FIELD_MOVED: int = 10
const MIN_AWAKE_PEAK: int = 20
## D: coste medio por tick con las cajas moviendose (ms): el trabajo de BoxAuthority y el tick de
## fisica entero (todo el juego).
const MAX_BOX_STEP_MS: float = 1.0
const MAX_PHYSICS_STEP_MS: float = 6.0
## E: lo mas que se aparta una caja de su ultimo reposo anunciado (px).
const MAX_REST_ERROR: float = 0.5
const SHOT_VIEW: Rect2 = Rect2(-2400.0, -760.0, 2000.0, 900.0)

var _boxes: BoxAuthority = null
var _stats: Dictionary = { }
## A: la pila quieta.
var _quiet_watch: bool = false
var _quiet_drift: float = 0.0
## C: el jugador subido.
var _ride_watch: bool = false
var _ride_min: float = INF
var _ride_max: float = -INF
## (Solo se anota) a que hora de la ronda se vio la mayor separacion, y cuanto habia bajado la caja.
var _ride_max_ms: int = 0
var _ride_max_box_drop: float = 0.0
var _ride_off_ticks: int = 0
var _ride_ticks: int = 0
## D: el coste.
var _cost_watch: bool = false
var _cost_ticks: int = 0
var _cost_box_usec: int = 0
var _cost_box_peak_usec: int = 0
var _cost_physics_s: float = 0.0
var _base_ticks: int = 0
var _base_physics_s: float = 0.0
## Reloj de pared entre un tick y el siguiente (us): lo que cuesta un tick de todo el juego.
var _last_tick_usec: int = 0
var _cost_wall_usec: int = 0
var _base_wall_usec: int = 0


func max_ticks() -> int:
	return 3600


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_boxes = traps.get_boxes()


## Captura: la torre recien golpeada cayendo y el campo de cajas volando tras la explosion.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	await wait(60)
	place(rival_id, Vector2(RIVAL_X, STAND_Y))
	place(user_id, Vector2(TOWER_X - BOX_SIDE * 0.5 - PUNCH_GAP, STAND_Y))
	set_aim(user_id, Vector2(1.0, 0.0))
	await wait_tick(SHOT_ACTION_TICK - 80)
	await press(user_id, BUTTON_ATTACK, STRONG_HOLD_TICKS)
	if NetManager.is_host():
		weapons_projectiles().host_explode_at(ROCKET_KIND, -1, FIELD_CENTER)
	await wait(200)


func weapons_projectiles() -> ProjectileAuthority:
	return (main_node.get_node("WeaponAuthority") as WeaponAuthority).get_projectiles()


func on_tick() -> void:
	if _boxes == null or _boxes.get_box_count() == 0:
		return
	if _quiet_watch:
		var top: MechBoxes.Box = _boxes.get_box(QUIET_FIRST + QUIET_COUNT - 1)
		_quiet_drift = maxf(_quiet_drift, top.last_xf.origin.distance_to(top.home.get_center()))
	if _ride_watch:
		_watch_ride()
	var physics_s: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var usec: int = Time.get_ticks_usec()
	var wall: int = usec - _last_tick_usec if _last_tick_usec > 0 else 0
	_last_tick_usec = usec
	if _cost_watch:
		_cost_ticks += 1
		_cost_box_usec += _boxes.step_usec
		_cost_box_peak_usec = maxi(_cost_box_peak_usec, _boxes.step_usec)
		_cost_physics_s += physics_s
		_cost_wall_usec += wall
	elif now_ms() > C_END_MS and now_ms() < D_MS:
		_base_ticks += 1
		_base_physics_s += physics_s
		_base_wall_usec += wall


func _watch_ride() -> void:
	var box: MechBoxes.Box = _boxes.get_box(RIDER_BOX)
	if box.gone:
		return
	_ride_ticks += 1
	var top_y: float = box.last_xf.origin.y - box.size.y * 0.5
	var seen: float = top_y - get_center(user_id).y
	_ride_min = minf(_ride_min, seen)
	if seen > _ride_max:
		_ride_max = seen
		_ride_max_ms = now_ms() - C_DROP_MS
		_ride_max_box_drop = box.last_xf.origin.y - box.home.get_center().y
	var stickman: Stickman = get_stickman(user_id)
	if stickman != null and stickman.get_ground_surface() != box.surface:
		_ride_off_ticks += 1


func run_plan() -> void:
	if _boxes.get_box_count() != FIELD_FIRST + FIELD_COUNT:
		await abort(
			"el nivel tiene %d cajas (%d)" % [_boxes.get_box_count(), FIELD_FIRST + FIELD_COUNT]
		)
	place(user_id, Vector2(PARK_X, STAND_Y))
	place(rival_id, Vector2(RIVAL_X, STAND_Y))
	await _step_a()
	await _step_b()
	await _step_c()
	await _step_d()
	await _step_e()


## A: la pila despertada no tiembla y se vuelve a congelar.
func _step_a() -> void:
	await until_ms(A_WAKE_MS)
	await _lag_behind()
	# Solo en el host: lo decide el, y un cliente (que llega tarde, con --late) ya puede estar viendo
	# lo que viene despues.
	if NetManager.is_host():
		expect(_boxes.are_all_resting(), "A: antes de empezar hay cajas moviendose")
	_quiet_watch = true
	if NetManager.is_host():
		for box_id: int in range(QUIET_FIRST, QUIET_FIRST + QUIET_COUNT):
			_boxes.host_wake_box(box_id)
	await until_ms(A_WAKE_MS + 200)
	await wait_until(_are_resting.bind(QUIET_FIRST, QUIET_COUNT), WAIT_TICKS, "A: la pila quieta")
	_quiet_watch = false
	_stat("a_rest_ms", now_ms() - A_WAKE_MS)
	_stat("a_top_drift_px", snappedf(_quiet_drift, 0.01))
	expect(
		_quiet_drift <= MAX_QUIET_DRIFT,
		"A: la caja de arriba de la pila se movio %.2f px" % _quiet_drift,
	)
	expect(now_ms() <= A_END_MS, "A: la pila tardo hasta %d ms en volver a estar quieta" % now_ms())


## B: un golpe fuerte derriba la torre.
func _step_b() -> void:
	await until_ms(B_MS)
	await _lag_behind()
	var punch_x: float = TOWER_X - side * (BOX_SIDE * 0.5 + PUNCH_GAP)
	place(user_id, Vector2(punch_x, STAND_Y))
	set_aim(user_id, Vector2(side, 0.0))
	var top_home: Vector2 = _boxes.get_box(TOWER_FIRST + TOWER_COUNT - 1).home.get_center()
	await until_ms(B_STRIKE_MS)
	await press(user_id, BUTTON_ATTACK, STRONG_HOLD_TICKS)
	# Lo que se ve: que la caja de arriba de la torre ya tiene un reposo anunciado (se movio y paro) y
	# que todas estan quietas en este proceso. Con mala red el golpe tarda en volver.
	var top_id: int = TOWER_FIRST + TOWER_COUNT - 1
	await wait_until(_boxes.has_rested.bind(top_id), WAIT_TICKS, "B: que la torre se mueva y pare")
	await wait_until(_are_resting.bind(TOWER_FIRST, TOWER_COUNT), WAIT_TICKS, "B: la torre quieta")
	place(user_id, Vector2(PARK_X, STAND_Y))
	var moved: int = _count_moved(TOWER_FIRST, TOWER_COUNT, BOX_SIDE * 0.5)
	var top: MechBoxes.Box = _boxes.get_box(TOWER_FIRST + TOWER_COUNT - 1)
	var drop: float = top.last_xf.origin.y - top_home.y if not top.gone else INF
	_stat("b_rest_ms", now_ms() - B_STRIKE_MS)
	_stat("b_moved", moved)
	_stat("b_top_drop_px", snappedf(drop, 0.1) if is_finite(drop) else -1.0)
	expect(moved >= MIN_TOWER_MOVED, "B: solo %d cajas de la torre se movieron" % moved)
	expect(drop >= MIN_TOWER_DROP, "B: la caja de arriba bajo %.1f px" % drop)
	if NetManager.is_host():
		_stat("b_strikes_accepted", _boxes.strikes_accepted)
		expect(
			_boxes.strikes_accepted == 1,
			"B: el host acepto %d golpes" % _boxes.strikes_accepted,
		)
	if owns(user_id):
		expect(_boxes.strikes_sent == 1, "B: salieron %d avisos de golpe" % _boxes.strikes_sent)
	await until_ms(B_END_MS)


## C: el jugador subido a una caja cae con ella.
func _step_c() -> void:
	await until_ms(C_MS)
	await _lag_behind()
	var start_y: float = RIDER_TOP_Y - STAND_HEIGHT
	place(user_id, Vector2(RIDER_X, start_y))
	await until_ms(C_DROP_MS - 100)
	var hip_before: float = get_center(user_id).y
	_ride_watch = true
	if NetManager.is_host():
		_boxes.host_remove_box(SUPPORT_BOX)
	await wait_until(_is_gone.bind(SUPPORT_BOX), WAIT_TICKS, "C: que se quite el apoyo")
	await wait_until(_boxes.has_rested.bind(RIDER_BOX), WAIT_TICKS, "C: que la caja caiga y pare")
	await wait_until(_are_resting.bind(RIDER_BOX, 1), WAIT_TICKS, "C: la caja de arriba quieta")
	await wait(30)
	_ride_watch = false
	var drop: float = get_center(user_id).y - hip_before
	_stat("c_drop_px", snappedf(drop, 0.1))
	_stat("c_seen_min_px", snappedf(_ride_min, 0.1))
	_stat("c_seen_max_px", snappedf(_ride_max, 0.1))
	_stat("c_seen_max_at_ms", _ride_max_ms)
	_stat("c_seen_max_box_drop_px", snappedf(_ride_max_box_drop, 0.1))
	_stat("c_off_ticks", _ride_off_ticks)
	_stat("c_ride_ticks", _ride_ticks)
	expect(drop >= MIN_RIDE_DROP, "C: el jugador bajo %.1f px con la caja" % drop)
	var worst: float = maxf(absf(_ride_min - STAND_HEIGHT), absf(_ride_max - STAND_HEIGHT))
	# Solo en el proceso que simula al que va subido. En el otro el titere va con su retraso y la caja
	# con el suyo (en el host, ninguno; en un cliente, el de las cajas): mientras cae, uno de los dos
	# va por delante (medido: hasta 179 px en el host con el jugador en el cliente). Solo se anota.
	if owns(user_id):
		var ride_limit: float = MAX_CLIENT_RIDE_ERROR if role == "client" else MAX_RIDE_ERROR
		expect(
			worst <= ride_limit,
			"C: cayendo, la cadera se separo hasta %.1f px de su altura sobre la caja" % worst,
		)
	elif role == "local":
		expect(worst <= MAX_SEEN_RIDE_ERROR, "C: visto, la cadera se separo %.1f px" % worst)
	if owns(user_id):
		var stickman: Stickman = get_stickman(user_id)
		var box: MechBoxes.Box = _boxes.get_box(RIDER_BOX)
		expect(
			stickman != null and stickman.get_ground_surface() == box.surface,
			"C: al acabar no esta de pie sobre la caja",
		)
	await until_ms(C_END_MS)
	place(user_id, Vector2(PARK_X, STAND_Y))


## D: una explosion derriba el campo de cajas; se mide el coste.
func _step_d() -> void:
	await until_ms(D_MS)
	await _lag_behind()
	if NetManager.is_host():
		expect(
			_boxes.are_all_resting(),
			"D: antes de la explosion se mueven %s" % _describe_moving(),
		)
	_cost_watch = true
	if NetManager.is_host():
		weapons_projectiles().host_explode_at(ROCKET_KIND, -1, FIELD_CENTER)
	await until_ms(D_MS + D_COST_MS)
	_cost_watch = false


## E: todo quieto; lo que debe salir igual en todos los procesos.
func _step_e() -> void:
	await wait_until(_boxes.are_all_resting, E_WAIT_TICKS, "E: que todas las cajas esten quietas")
	await wait(30)
	var moved: int = _count_moved(FIELD_FIRST, FIELD_COUNT, BOX_SIDE)
	_stat("d_field_moved", moved)
	_stat("d_awake_peak", _boxes.awake_peak)
	expect(moved >= MIN_FIELD_MOVED, "D: solo %d cajas del campo se movieron" % moved)
	if NetManager.is_host():
		expect(
			_boxes.awake_peak >= MIN_AWAKE_PEAK,
			"D: como mucho hubo %d cajas despiertas" % _boxes.awake_peak,
		)


## Las cajas que no estan quietas en este proceso, "numero(despierta/sin reposo)".
func _describe_moving() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for box_id: int in _boxes.get_box_count():
		var box: MechBoxes.Box = _boxes.get_box(box_id)
		if not box.gone and not box.resting:
			parts.append("%d(rest_ms=%d)" % [box_id, box.rest_ms])
	return " ".join(parts)


func _lag_behind() -> void:
	if not NetManager.is_host():
		await wait(CmdArgs.get_int("late", 0))


func _are_resting(first: int, count: int) -> bool:
	for box_id: int in range(first, first + count):
		if not _boxes.is_box_resting(box_id):
			return false
	return true


func _is_gone(box_id: int) -> bool:
	return _boxes.get_box(box_id).gone


## Cajas de ese tramo que acaban a mas de `distance` px de donde empezaron (o que ya no existen).
func _count_moved(first: int, count: int, distance: float) -> int:
	var moved: int = 0
	for box_id: int in range(first, first + count):
		var box: MechBoxes.Box = _boxes.get_box(box_id)
		if box.gone or box.last_xf.origin.distance_to(box.home.get_center()) > distance:
			moved += 1
	return moved


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	metrics["box_rest_log"] = " ".join(_boxes.rest_log)
	metrics["box_rests"] = _boxes.rest_log.size()
	metrics["box_gone_log"] = " ".join(_boxes.gone_log)
	metrics["boxes_final"] = _describe_rounded()
	var rest_error: float = _boxes.get_rest_error()
	metrics["box_rest_error_px"] = snappedf(rest_error, 0.0001)
	expect(
		rest_error <= MAX_REST_ERROR,
		"E: una caja quedo a %.3f px de su ultimo reposo anunciado" % rest_error,
	)
	expect(_boxes.gone_log.has(str(SUPPORT_BOX)), "E: el apoyo no se quito")
	if _cost_ticks > 0:
		var box_ms: float = _cost_box_usec / 1000.0 / _cost_ticks
		var physics_ms: float = _cost_physics_s * 1000.0 / _cost_ticks
		_stat("d_box_step_ms", snappedf(box_ms, 0.001))
		_stat("d_box_step_peak_ms", snappedf(_cost_box_peak_usec / 1000.0, 0.001))
		_stat("d_physics_step_ms", snappedf(physics_ms, 0.001))
		_stat("d_wall_tick_ms", snappedf(_cost_wall_usec / 1000.0 / _cost_ticks, 0.001))
		if _base_ticks > 0:
			_stat("d_base_physics_step_ms", snappedf(_base_physics_s * 1000.0 / _base_ticks, 0.001))
			_stat("d_base_wall_tick_ms", snappedf(_base_wall_usec / 1000.0 / _base_ticks, 0.001))
		expect(box_ms <= MAX_BOX_STEP_MS, "D: BoxAuthority gasta %.3f ms por tick" % box_ms)
		expect(physics_ms <= MAX_PHYSICS_STEP_MS, "D: el tick de fisica gasta %.3f ms" % physics_ms)
	metrics["box_state_packets_sent"] = _boxes.state_packets_sent
	metrics["box_state_entries_sent"] = _boxes.state_entries_sent
	metrics["box_state_packets_received"] = _boxes.state_packets_received
	metrics["box_state_malformed"] = _boxes.state_packets_malformed
	expect(commit_log.is_empty(), "hubo golpes: %s" % " ".join(commit_log))
	expect(tenths_of(user_id) == 0 and tenths_of(rival_id) == 0, "alguien recibio dano")
	if NetManager.is_host():
		metrics["box_wakes"] = _boxes.wakes
		metrics["box_pushes"] = _boxes.pushes
		metrics["box_discards"] = _boxes.describe_discards()
		expect(
			_boxes.describe_discards() == "",
			"el host descarto '%s'" % _boxes.describe_discards(),
		)


## La pose de cada caja en px y grados enteros: igual en todos los procesos con todo quieto.
func _describe_rounded() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for box_id: int in _boxes.get_box_count():
		var box: MechBoxes.Box = _boxes.get_box(box_id)
		if box.gone:
			parts.append("-")
			continue
		parts.append(
			"%d,%d,%d"
			% [
				roundi(box.last_xf.origin.x),
				roundi(box.last_xf.origin.y),
				roundi(rad_to_deg(box.last_xf.get_rotation())),
			],
		)
	return ";".join(parts)
