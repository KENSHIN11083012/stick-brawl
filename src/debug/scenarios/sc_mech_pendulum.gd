extends TrapScenario
## Bola de pinchos en pendulo (MechPendulum), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de las mecanicas. Es la trampa 9: cuelga de (-3200, -390)
## con una cadena de 296 px y una bola de radio 34 (abajo del todo, su centro queda en y = -94, a
## la altura del pecho de quien esta de pie). Va y viene 55 grados a cada lado cada 3.2 s: a la
## hora 0 de la ronda esta en el extremo derecho, a los 0.8 s pasa por abajo hacia la izquierda, a
## los 1.6 s esta en el extremo izquierdo y a los 2.4 s pasa por abajo hacia la derecha.
##
## Guion (ms de red desde el inicio de la ronda; con semilla par todo va al otro lado y medio
## periodo mas tarde, cuando la bola viene del otro extremo):
##   -  toda la ronda: en cada marca de 100 ms, donde dice la funcion que esta la bola (lo mismo en
##      todos los procesos) y que la bola dibujada esta justo ahi.
##   0  la victima de pie fuera del vaiven durante una oscilacion entera: nada.
##   A  de pie a 60 px del eje, del lado hacia el que viene la bola: +40.0 % exactos (P7; antes 20) y sale lanzada
##      hacia donde iba la bola, con los numeros de la trampa.
##   B  sujeta bajo el eje durante dos oscilaciones: nada hasta que llega la bola y un golpe por
##      pasada, cuatro en total (80.0 %); el aviso sale cuando la funcion dice que toca.
## El otro jugador se queda lejos y acaba en 0 %.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_PENDULUM: int = 9
const DAMAGE_TENTHS: int = 400
const TRACK_EVERY_MS: int = 100
const PIVOT_X: float = -3200.0
const OUTSIDE_OFFSET: float = 360.0
const A_OFFSET: float = 60.0
const SPAWN_HEIGHT: float = -70.0
const HALF_PERIOD_MS: int = 1600
const PERIOD_MS: int = 3200
const OUTSIDE_MS: int = 1000
const OUTSIDE_UNTIL_MS: int = 4400
const A_MS: int = 4900
const RESPAWN_AFTER_MS: int = 2200
const B_FROM_AFTER_MS: int = 4700
const B_PASSES: int = 4
const END_MS: int = 18600
const A_WAIT_TICKS: int = 170
const MAX_ANGLE_ERROR_DEG: float = 1.0
const MAX_SPEED_ERROR: float = 1.0
## Lo que puede tardar el aviso desde que la funcion dice que toca (ms): algo mas en red.
const FIRST_TOUCH_SLACK_MS: int = 20
const NET_SLACK_MS: int = 60

var _stats: Dictionary = { }
var _pendulum: MechPendulum = null
var _shift: int = 0
var _marks: PackedStringArray = PackedStringArray()
var _next_mark_ms: int = 0
var _worst_show_error: float = 0.0
var _watching: bool = false
var _first_pure_ms: int = -1


func max_ticks() -> int:
	return 3700


func get_level_id() -> int:
	return LEVEL


## Captura: la bola a medio vaiven (a los 0.5 s de ronda va bajando hacia el centro; con ventana,
## -ShotTick 480 mas o menos) y la victima fuera de su alcance.
func run_shot() -> void:
	frame_camera(Rect2(-3640.0, -500.0, 880.0, 590.0))
	await until_ms(-1200)
	place(user_id, Vector2(PIVOT_X + OUTSIDE_OFFSET, STAND_Y))
	await until_ms(3000)


func on_tick() -> void:
	if _pendulum == null:
		return
	var elapsed_ms: int = now_ms()
	while _next_mark_ms <= END_MS - 300 and _next_mark_ms <= elapsed_ms:
		_marks.append("%d:%s" % [_next_mark_ms, _pendulum.describe_at(_next_mark_ms)])
		_next_mark_ms += TRACK_EVERY_MS
	_worst_show_error = maxf(_worst_show_error, _pendulum.get_show_error())
	var victim: Stickman = get_stickman(user_id)
	if _watching and victim != null and _first_pure_ms < 0:
		if _pendulum.find_touch(victim.get_pose(), elapsed_ms) != Trap.NO_TOUCH:
			_first_pure_ms = elapsed_ms


func run_plan() -> void:
	_pendulum = get_trap(TRAP_PENDULUM) as MechPendulum
	if _pendulum == null:
		await abort("el nivel no tiene el pendulo")
	_shift = 0 if side > 0 else HALF_PERIOD_MS
	var outside: Vector2 = Vector2(PIVOT_X + OUTSIDE_OFFSET * side, STAND_Y)
	# 0: fuera del vaiven.
	await until_ms(OUTSIDE_MS)
	place(user_id, outside)
	place(rival_id, Vector2(PIVOT_X + 1045.0, STAND_Y))
	await until_ms(OUTSIDE_UNTIL_MS)
	expect(get_trap_hits() == 0, "fuera: %d golpes" % get_trap_hits())
	expect(traps.touches_sent == 0, "fuera: %d avisos" % traps.touches_sent)
	# A: la bola viene del otro lado y la lanza hacia fuera.
	var start: int = A_MS + _shift
	await until_ms(start)
	place(user_id, Vector2(PIVOT_X + A_OFFSET * side, STAND_Y))
	await wait_commits(1, "A", A_WAIT_TICKS)
	_stat("a_tenths", tenths_at_commit(1))
	await until_ms(start + RESPAWN_AFTER_MS)
	_stat("a_hits", commit_log.size())
	await respawn(user_id, Vector2(outside.x, SPAWN_HEIGHT))
	# B: sujeta bajo el eje durante dos oscilaciones (cuatro pasadas).
	await until_ms(start + B_FROM_AFTER_MS)
	var before_hits: int = commit_log.size()
	var before_touches: int = touch_times_ms.size()
	_first_pure_ms = -1
	_watching = true
	@warning_ignore("integer_division")
	var hold_ms: int = B_PASSES * PERIOD_MS / 2
	await hold_until_ms(user_id, Vector2(PIVOT_X, STAND_Y), start + B_FROM_AFTER_MS + hold_ms)
	_watching = false
	place(user_id, outside)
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
	expect_sound_at_least(SfxTraps.PENDULUM_WHOOSH, 1, "la bola al pasar cerca")
	# Las marcas son muchas: se cruza su huella y se ensenan dos (un extremo y abajo).
	metrics["mech_marks"] = "%d:%08x" % [_marks.size(), " ".join(_marks).hash()]
	if _marks.size() > 8:
		metrics["mech_mark_first"] = _marks[0]
		metrics["mech_mark_last"] = _marks[8]
	metrics["mech_show_error_px"] = snappedf(_worst_show_error, 0.001)
	var expected: int = (END_MS - 300) / TRACK_EVERY_MS + 1
	expect(_marks.size() == expected, "marcas: %d (%d)" % [_marks.size(), expected])
	expect(
		_worst_show_error <= MAX_SHOW_ERROR,
		"la bola dibujada se aparta %.3f px de su funcion" % _worst_show_error,
	)
	var a_hits: int = _stats.get("a_hits", 0)
	var a_tenths: int = _stats.get("a_tenths", -1)
	var b_hits: int = _stats.get("b_hits", 0)
	var b_tenths: int = _stats.get("b_tenths", -1)
	expect(
		a_hits == 1 and a_tenths == DAMAGE_TENTHS,
		"A: %d golpes y %d decimas" % [a_hits, a_tenths],
	)
	expect(
		b_hits == B_PASSES and b_tenths == B_PASSES * DAMAGE_TENTHS,
		"B: %d golpes en %d pasadas y %d decimas" % [b_hits, B_PASSES, b_tenths],
	)
	for result: int in commit_results:
		expect(result == Protocol.HitResult.HIT, "golpes: %s" % " ".join(commit_log))
	expect(get_trap_hits() == commit_log.size(), "golpes de trampa: %d" % get_trap_hits())
	for entry: String in traps.hit_log:
		expect(
			entry.begins_with("%d>%d:" % [TRAP_PENDULUM, user_id])
			and entry.ends_with(":%d" % DAMAGE_TENTHS),
			"golpe de trampa inesperado: %s" % entry,
		)
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	if owns(user_id):
		_record_launch()
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
		expect(traps.hits_refused == 0, "golpes de trampa sin abrir: %d" % traps.hits_refused)


## El lanzamiento del paso A: hacia fuera (hacia donde iba la bola), con los numeros de la trampa.
func _record_launch() -> void:
	if applied_launches.is_empty():
		expect(false, "la victima no salio lanzada")
		return
	var launch: Vector2 = applied_launches[0]
	var attack: AttackData = _pendulum.attack
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var wanted: Vector2 = Knockback.get_launch_velocity(
		attack.compute_knockback(attack.damage),
		attack.angle_degrees,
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
