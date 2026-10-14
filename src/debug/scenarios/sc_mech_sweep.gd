extends TrapScenario
## Laser de barrido (MechSweepLaser), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de las mecanicas. Es la trampa 8: el emisor esta en (-2600,
## -360) y el rayo, de 350 px, va y viene 40 grados a cada lado de la vertical cada 5 s. A la hora 0
## de la ronda apunta recto hacia abajo y va hacia la derecha; vuelve a pasar por el centro, hacia
## la izquierda, a los 2.5 s.
##
## Guion (ms de red desde el inicio de la ronda; con semilla par todo va al otro lado y 2.5 s mas
## tarde, cuando el rayo barre hacia la izquierda):
##   -  toda la ronda: en cada marca de 100 ms, el angulo que dice la funcion (lo mismo en todos los
##      procesos) y que el rayo dibujado es justo ese.
##   0  la victima de pie fuera del barrido durante casi un vaiven: nada.
##   A  de pie a 120 px del eje: el rayo la alcanza yendo hacia fuera (+10.0 % exactos, empujada
##      hacia fuera, con los numeros de la trampa) y, puesta otra vez alli, al volver (otro +10.0 %,
##      empujada hacia dentro: el rayo empuja hacia donde barre).
##   B  sujeta bajo el emisor durante dos pasadas: nada hasta que llega el rayo y un golpe por
##      pasada (20.0 %); el aviso sale cuando la funcion dice que toca.
## El otro jugador se queda lejos y acaba en 0 %.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_SWEEP: int = 8
const DAMAGE_TENTHS: int = 100
const TRACK_EVERY_MS: int = 100
const PIVOT_X: float = -2600.0
const OUTSIDE_OFFSET: float = 330.0
const A_OFFSET: float = 120.0
const SPAWN_HEIGHT: float = -70.0
const HALF_PERIOD_MS: int = 2500
const OUTSIDE_MS: int = 1000
const OUTSIDE_UNTIL_MS: int = 4800
const A1_MS: int = 5000
const A2_AFTER_MS: int = 1500
const RESPAWN_AFTER_MS: int = 3300
const B_FROM_AFTER_MS: int = 4200
const B_UNTIL_AFTER_MS: int = 8000
const END_MS: int = 16200
const A_WAIT_TICKS: int = 170
const MAX_ANGLE_ERROR_DEG: float = 1.0
const MAX_SPEED_ERROR: float = 1.0
## Lo que puede tardar el aviso desde que la funcion dice que toca (ms): algo mas en red.
const FIRST_TOUCH_SLACK_MS: int = 20
const NET_SLACK_MS: int = 60

var _stats: Dictionary = { }
var _laser: MechSweepLaser = null
var _shift: int = 0
var _marks: PackedStringArray = PackedStringArray()
var _next_mark_ms: int = 0
var _worst_show_error: float = 0.0
var _watching: bool = false
var _first_pure_ms: int = -1


func max_ticks() -> int:
	return 3400


func get_level_id() -> int:
	return LEVEL


## Captura: el rayo a medio barrido (a los 0.6 s de ronda va por los 27 grados; con ventana,
## -ShotTick 490 mas o menos) y la victima fuera de su alcance.
func run_shot() -> void:
	frame_camera(Rect2(-3030.0, -470.0, 860.0, 560.0))
	await until_ms(-1200)
	place(user_id, Vector2(PIVOT_X - 290.0, STAND_Y))
	await until_ms(3000)


func on_tick() -> void:
	if _laser == null:
		return
	var elapsed_ms: int = now_ms()
	while _next_mark_ms <= END_MS - 300 and _next_mark_ms <= elapsed_ms:
		_marks.append("%d:%s" % [_next_mark_ms, _laser.describe_at(_next_mark_ms)])
		_next_mark_ms += TRACK_EVERY_MS
	_worst_show_error = maxf(_worst_show_error, _laser.get_show_error())
	var victim: Stickman = get_stickman(user_id)
	if _watching and victim != null and _first_pure_ms < 0:
		if _laser.find_touch(victim.get_pose(), elapsed_ms) != Trap.NO_TOUCH:
			_first_pure_ms = elapsed_ms


func run_plan() -> void:
	_laser = get_trap(TRAP_SWEEP) as MechSweepLaser
	if _laser == null:
		await abort("el nivel no tiene el laser de barrido")
	_shift = 0 if side > 0 else HALF_PERIOD_MS
	var a_spot: Vector2 = Vector2(PIVOT_X + A_OFFSET * side, STAND_Y)
	# 0: fuera del barrido.
	await until_ms(OUTSIDE_MS)
	place(user_id, Vector2(PIVOT_X + OUTSIDE_OFFSET * side, STAND_Y))
	place(rival_id, Vector2(PIVOT_X + 1100.0, STAND_Y))
	await until_ms(OUTSIDE_UNTIL_MS)
	expect(get_trap_hits() == 0, "fuera: %d golpes" % get_trap_hits())
	expect(traps.touches_sent == 0, "fuera: %d avisos" % traps.touches_sent)
	# A: el rayo la alcanza yendo hacia fuera, y otra vez al volver.
	var start: int = A1_MS + _shift
	await until_ms(start)
	place(user_id, a_spot)
	await wait_commits(1, "A (ida)", A_WAIT_TICKS)
	_stat("a_out_tenths", tenths_at_commit(1))
	await until_ms(start + A2_AFTER_MS)
	place(user_id, a_spot)
	await wait_commits(2, "A (vuelta)", A_WAIT_TICKS)
	_stat("a_back_tenths", tenths_at_commit(2))
	# Sale lanzada hacia dentro, por delante del rayo, que la alcanzaria otra vez: se la aparta.
	await wait(30)
	place(user_id, Vector2(PIVOT_X + OUTSIDE_OFFSET * side, STAND_Y))
	_stat("a_hits", commit_log.size())
	await until_ms(start + RESPAWN_AFTER_MS)
	await respawn(user_id, Vector2(PIVOT_X + OUTSIDE_OFFSET * side, SPAWN_HEIGHT))
	# B: sujeta bajo el emisor durante dos pasadas.
	await until_ms(start + B_FROM_AFTER_MS)
	var before_hits: int = commit_log.size()
	var before_touches: int = touch_times_ms.size()
	_first_pure_ms = -1
	_watching = true
	await hold_until_ms(user_id, Vector2(PIVOT_X, STAND_Y), start + B_UNTIL_AFTER_MS)
	_watching = false
	place(user_id, Vector2(PIVOT_X + OUTSIDE_OFFSET * side, STAND_Y))
	await wait(HIT_WAIT_TICKS)
	_stat("b_hits", commit_log.size() - before_hits)
	_stat("b_tenths", tenths_of(user_id))
	if owns(user_id):
		_stat("b_first_pure_ms", _first_pure_ms)
		if touch_times_ms.size() > before_touches and _first_pure_ms >= 0:
			# Los avisos se apuntan un tick despues de salir.
			var late: int = touch_times_ms[before_touches] - _first_pure_ms
			var slack: int = FIRST_TOUCH_SLACK_MS + (NET_SLACK_MS if role != "local" else 0)
			_stat("b_first_touch_late_ms", late)
			expect(late >= 0 and late <= slack, "B: el aviso salio %d ms despues de tocar" % late)
		else:
			expect(false, "B: no salio ningun aviso")
	await until_ms(END_MS)


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	# Las marcas son muchas: se cruza su huella y se ensenan dos (centro y extremo).
	metrics["mech_marks"] = "%d:%08x" % [_marks.size(), " ".join(_marks).hash()]
	if _marks.size() > 13:
		metrics["mech_mark_first"] = _marks[0]
		metrics["mech_mark_last"] = _marks[13]
	metrics["mech_show_error_px"] = snappedf(_worst_show_error, 0.001)
	var expected: int = (END_MS - 300) / TRACK_EVERY_MS + 1
	expect(_marks.size() == expected, "marcas: %d (%d)" % [_marks.size(), expected])
	expect(
		_worst_show_error <= MAX_SHOW_ERROR,
		"el rayo dibujado se aparta %.3f px de su funcion" % _worst_show_error,
	)
	var a_out: int = _stats.get("a_out_tenths", -1)
	var a_back: int = _stats.get("a_back_tenths", -1)
	var b_hits: int = _stats.get("b_hits", 0)
	var b_tenths: int = _stats.get("b_tenths", -1)
	var a_hits: int = _stats.get("a_hits", 0)
	expect(a_hits == 2, "A: %d golpes (uno a la ida y uno a la vuelta)" % a_hits)
	expect(a_out == DAMAGE_TENTHS, "A (ida): quedo con %d decimas" % a_out)
	expect(a_back == 2 * DAMAGE_TENTHS, "A (vuelta): quedo con %d decimas" % a_back)
	expect(
		b_hits == 2 and b_tenths == 2 * DAMAGE_TENTHS,
		"B: %d golpes en dos pasadas y %d decimas" % [b_hits, b_tenths],
	)
	for result: int in commit_results:
		expect(result == Protocol.HitResult.HIT, "golpes: %s" % " ".join(commit_log))
	expect(get_trap_hits() == commit_log.size(), "golpes de trampa: %d" % get_trap_hits())
	for entry: String in traps.hit_log:
		expect(
			entry.begins_with("%d>%d:" % [TRAP_SWEEP, user_id])
			and entry.ends_with(":%d" % DAMAGE_TENTHS),
			"golpe de trampa inesperado: %s" % entry,
		)
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	if owns(user_id):
		_record_launches()
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
		expect(traps.hits_refused == 0, "golpes de trampa sin abrir: %d" % traps.hits_refused)


## Los dos lanzamientos del paso A: el primero hacia fuera (el rayo iba hacia fuera) y el segundo
## hacia dentro (volvia), los dos con los numeros de la trampa.
func _record_launches() -> void:
	if applied_launches.size() < 2:
		expect(false, "la victima salio lanzada %d veces en A (2)" % applied_launches.size())
		return
	var attack: AttackData = _laser.attack
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var percents: Array[float] = [attack.damage, 2.0 * attack.damage]
	var sides: Array[int] = [side, -side]
	var launches: PackedVector2Array = PackedVector2Array()
	for index: int in 2:
		var launch: Vector2 = applied_launches[index]
		var wanted: Vector2 = Knockback.get_launch_velocity(
			attack.compute_knockback(percents[index]),
			attack.angle_degrees,
			sides[index],
			SpawnManager.CONFIG.max_launch_speed,
			gravity,
		)
		launches.append(launch)
		expect(
			absf(rad_to_deg(launch.angle_to(wanted))) <= MAX_ANGLE_ERROR_DEG
			and absf(launch.length() - wanted.length()) <= MAX_SPEED_ERROR,
			"lanzamiento %d: %s (se esperaba %s)" % [index + 1, launch, wanted],
		)
	metrics["launches"] = launches
	metrics["launch_speed"] = snappedf(launches[0].length(), 0.1)
