extends TrapScenario
## La sierra del nivel 2 ("Dos islas"), por el camino de verdad, igual en local y en red (ver
## TrapScenario). Es la trampa 1: un disco de radio 48 que sube y baja por el hueco entre las dos
## islas (x = 0), del centro en y = -20 (hora 0 de la ronda, y cada 4 s) a y = 190 (a los 2 s), y
## gira una vuelta cada 0.9 s. Todo sale del reloj de la ronda.
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 250 ms, donde dice la funcion que esta la sierra (debe
##      salir lo mismo en todos los procesos) y que el nodo ensena justo eso.
##   0  la victima de pie en la isla, a 300 px: no pasa nada.
##   C  a los 3.7 s, sujeta junto a la sierra cuando llega arriba: +14.0 % exactos y sale a 45
##      grados hacia su lado.
##   A  de 8.3 a 11.7 s, sujeta abajo en el hueco (cadera en y = 250): la sierra solo llega alli a
##      mitad de cada vaiven. No recibe nada hasta que llega, un golpe cada 0.5 s mientras esta, y
##      nada cuando se va.
## El otro jugador se queda en su isla y acaba en 0 %.

const LEVEL: int = LevelLoader.LEVEL_02
const TRAP_SAW: int = 1
const DAMAGE_TENTHS: int = 140
const ISLAND_X: float = 300.0
const FAR_X: float = -600.0
const SPAWN_HEIGHT: float = -70.0
## Junto a la sierra cuando esta arriba, y abajo en el hueco.
const TOP_SPOT: Vector2 = Vector2(40.0, 10.0)
const LOW_SPOT: Vector2 = Vector2(30.0, 250.0)
const TRACK_EVERY_MS: int = 250
const OUTSIDE_MS: int = 1000
const OUTSIDE_WATCH_TICKS: int = 90
const C_MS: int = 3700
const C_RESPAWN_MS: int = 5000
const A_FROM_MS: int = 8300
const A_UNTIL_MS: int = 11700
const END_MS: int = 12300
const MAX_ANGLE_ERROR_DEG: float = 1.0
const MAX_SPEED_ERROR: float = 1.0
## Lo que puede tardar el aviso desde que la funcion dice que toca (ms), y la holgura de un
## cooldown (ms): algo mas en red, donde los ticks van con el reloj de la maquina.
const FIRST_TOUCH_SLACK_MS: int = 20
const COOLDOWN_SLACK_MS: int = 20
const NET_SLACK_MS: int = 60
## Entre que horas del vaiven (ms, de 0 a 4000) puede llegar y marcharse la sierra de LOW_SPOT: en
## la mitad de abajo del recorrido, y lo mismo antes que despues del punto mas bajo (a los 2000 ms).
const ARRIVE_PHASE: Vector2i = Vector2i(1000, 1900)
const LEAVE_PHASE: Vector2i = Vector2i(2100, 3000)
const BOTTOM_PHASE_MS: int = 2000
const MAX_PHASE_SKEW_MS: int = 30

var _top_spot: Vector2 = Vector2.ZERO
var _low_spot: Vector2 = Vector2.ZERO
var _stats: Dictionary = { }
## (Quien simula a la victima, paso A) Primer y ultimo instante en que la funcion dice que toca.
var _a_watching: bool = false
var _a_first_pure_ms: int = -1
var _a_last_pure_ms: int = -1
var _a_first_touch_index: int = 0


func max_ticks() -> int:
	return 2900


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_top_spot = Vector2(TOP_SPOT.x * side, TOP_SPOT.y)
	_low_spot = Vector2(LOW_SPOT.x * side, LOW_SPOT.y)


## Captura: la sierra arriba, cortando a la victima.
func run_shot() -> void:
	frame_camera(Rect2(-640.0, -400.0, 1280.0, 720.0))
	await wait(60)
	place(rival_id, Vector2(-ISLAND_X * side, STAND_Y))
	place(user_id, Vector2(ISLAND_X * side, STAND_Y))
	await wait_tick(SHOT_ACTION_TICK)
	# Pegada a la sierra, este donde este en ese momento.
	var trap: Trap = get_trap(TRAP_SAW)
	if trap != null:
		place(user_id, trap.get_center_at(now_ms()) + Vector2(44.0 * side, 0.0))
	await wait(200)


func on_tick() -> void:
	if not _a_watching:
		return
	var victim: Stickman = get_stickman(user_id)
	var trap: Trap = get_trap(TRAP_SAW)
	if victim == null or trap == null:
		return
	var elapsed_ms: int = now_ms()
	if trap.find_touch(victim.get_pose(), elapsed_ms) != Trap.NO_TOUCH:
		if _a_first_pure_ms < 0:
			_a_first_pure_ms = elapsed_ms
		_a_last_pure_ms = elapsed_ms


func run_plan() -> void:
	var trap: TrapSaw = get_trap(TRAP_SAW) as TrapSaw
	if trap == null:
		await abort("el nivel no tiene la sierra")
	metrics["trap_zone"] = trap.zone
	track(trap, TRACK_EVERY_MS, 0, END_MS - 300)
	# 0: en la isla.
	await until_ms(OUTSIDE_MS)
	place(user_id, Vector2(ISLAND_X * side, STAND_Y))
	place(rival_id, Vector2(FAR_X * side, STAND_Y))
	await wait(OUTSIDE_WATCH_TICKS)
	expect(get_trap_hits() == 0, "en la isla: %d golpes" % get_trap_hits())
	expect(traps.touches_sent == 0, "en la isla: %d avisos" % traps.touches_sent)
	# C: junto a la sierra cuando llega arriba.
	await until_ms(C_MS)
	var waited: int = 0
	while commit_log.size() < 1 and waited < HIT_WAIT_TICKS:
		place(user_id, _top_spot)
		await stepped
		waited += 1
	expect(commit_log.size() == 1, "C: %d golpes (1)" % commit_log.size())
	_stat("c_tenths", tenths_of(user_id))
	await wait(30)
	await until_ms(C_RESPAWN_MS)
	await respawn(user_id, Vector2(ISLAND_X * side, SPAWN_HEIGHT))
	# A: abajo en el hueco, esperando a que pase.
	await until_ms(A_FROM_MS)
	_a_first_touch_index = touch_times_ms.size()
	_a_watching = true
	await hold_until_ms(user_id, _low_spot, A_UNTIL_MS)
	_a_watching = false
	place(user_id, Vector2(ISLAND_X * side, STAND_Y))
	await wait(HIT_WAIT_TICKS)
	_stat("a_hits", commit_log.size() - 1)
	_stat("a_tenths", tenths_of(user_id))
	await until_ms(END_MS)


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	expect(
		traps.get_traps().size() == 1,
		"el nivel 2 tiene %d trampas (1)" % traps.get_traps().size(),
	)
	var expected_marks: int = (END_MS - 300) / TRACK_EVERY_MS + 1
	expect(
		track_points.size() == expected_marks,
		"marcas de la sierra: %d (%d)" % [track_points.size(), expected_marks],
	)
	# Todos los golpes son de la sierra a la victima, HIT, y cada uno suma 14.0 %.
	var c_tenths: int = _stats.get("c_tenths", -1)
	expect(c_tenths == DAMAGE_TENTHS, "C: la victima quedo con %.1f %%" % (c_tenths / TENTHS))
	var a_hits: int = _stats.get("a_hits", 0)
	var a_tenths: int = _stats.get("a_tenths", -1)
	expect(a_hits >= 2, "A: %d golpes mientras pasaba la sierra (2 o mas)" % a_hits)
	expect(
		a_tenths == a_hits * DAMAGE_TENTHS,
		"A: %d golpes y %.1f %%" % [a_hits, a_tenths / TENTHS],
	)
	for result: int in commit_results:
		expect(result == Protocol.HitResult.HIT, "golpes: %s" % " ".join(commit_log))
	expect(get_trap_hits() == commit_log.size(), "golpes de trampa: %d" % get_trap_hits())
	for entry: String in traps.hit_log:
		expect(
			entry.begins_with("%d>%d:" % [TRAP_SAW, user_id])
			and entry.ends_with(":%d" % DAMAGE_TENTHS),
			"golpe de trampa inesperado: %s" % entry,
		)
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	if owns(user_id):
		_record_victim()
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
		expect(traps.hits_refused == 0, "golpes de trampa sin abrir: %d" % traps.hits_refused)


## El proceso que simula a la victima: el lanzamiento y cuando salio cada aviso frente a cuando
## dice la funcion del reloj que la sierra estaba alli.
func _record_victim() -> void:
	var trap: Trap = get_trap(TRAP_SAW)
	var slack_ms: int = NET_SLACK_MS if role != "local" else 0
	if applied_launches.size() > 0 and trap != null:
		var launch: Vector2 = applied_launches[0]
		var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
		var wanted: Vector2 = Knockback.get_launch_velocity(
			trap.attack.compute_knockback(trap.attack.damage),
			trap.attack.angle_degrees,
			side,
			SpawnManager.CONFIG.max_launch_speed,
			gravity,
		)
		metrics["launch"] = launch
		metrics["launch_speed"] = snappedf(launch.length(), 0.1)
		expect(
			absf(rad_to_deg(launch.angle_to(wanted))) <= MAX_ANGLE_ERROR_DEG
			and absf(launch.length() - wanted.length()) <= MAX_SPEED_ERROR,
			"lanzamiento %s (se esperaba %s)" % [launch, wanted],
		)
	else:
		expect(false, "la victima no salio lanzada")
	var period: int = TrapSaw.TRAVEL_PERIOD_MS
	metrics["a_first_pure_ms"] = _a_first_pure_ms
	metrics["a_last_pure_ms"] = _a_last_pure_ms
	var arrive: int = posmod(_a_first_pure_ms, period)
	var leave: int = posmod(_a_last_pure_ms, period)
	expect(
		_a_first_pure_ms >= 0 and arrive >= ARRIVE_PHASE.x and arrive <= ARRIVE_PHASE.y
		and leave >= LEAVE_PHASE.x and leave <= LEAVE_PHASE.y,
		"la sierra llego abajo a los %d ms del vaiven y se fue a los %d" % [arrive, leave],
	)
	metrics["a_arrive_phase_ms"] = arrive
	metrics["a_leave_phase_ms"] = leave
	expect(
		absi((arrive + leave) / 2 - BOTTOM_PHASE_MS) <= MAX_PHASE_SKEW_MS + slack_ms,
		"la sierra no paso centrada en su punto mas bajo: de %d a %d ms" % [arrive, leave],
	)
	var times: PackedInt32Array = touch_times_ms.slice(_a_first_touch_index)
	metrics["a_touch_times_ms"] = times
	if times.is_empty():
		expect(false, "A: no salio ningun aviso")
		return
	# Los avisos se apuntan un tick despues de salir.
	var first_late: int = times[0] - _a_first_pure_ms
	metrics["a_first_touch_late_ms"] = first_late
	expect(
		first_late >= 0 and first_late <= FIRST_TOUCH_SLACK_MS + slack_ms,
		"el primer aviso salio %d ms despues de llegar la sierra" % first_late,
	)
	var cooldown_ms: int = trap.get_cooldown_ms()
	for index: int in range(1, times.size()):
		var gap: int = times[index] - times[index - 1]
		expect(
			gap >= cooldown_ms and gap <= cooldown_ms + COOLDOWN_SLACK_MS + slack_ms,
			"dos avisos seguidos a %d ms (cooldown %d)" % [gap, cooldown_ms],
		)
	var last: int = times[times.size() - 1]
	expect(
		last <= _a_last_pure_ms + FIRST_TOUCH_SLACK_MS + slack_ms,
		"un aviso a los %d ms, con la sierra ya fuera (%d)" % [last, _a_last_pure_ms],
	)
	# Cuando se fue no quedaba ningun aviso por salir: habia pasado menos de un cooldown.
	expect(
		_a_last_pure_ms - last < cooldown_ms + COOLDOWN_SLACK_MS + slack_ms,
		"la sierra siguio alli %d ms tras el ultimo aviso" % (_a_last_pure_ms - last),
	)
