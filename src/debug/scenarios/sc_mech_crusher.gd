extends TrapScenario
## Paredes que aplastan (MechCrusher), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de las mecanicas. Son la trampa 6: dos bloques de 90 x 160
## sobre el suelo, a los lados de x = 1420. Abiertas, sus caras de dentro estan a 170 px del centro;
## cerradas, a 60 (queda un hueco de 120). Ciclo de 4.55 s: abiertas 2 s, aviso 0.8 s, se cierran
## en 0.35 s, cerradas 0.5 s y se abren en 0.9 s. Empiezan a cerrarse a los 2.8 s de cada ciclo.
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 50 ms, el estado y el hueco que dice la funcion (lo mismo en
##      todos los procesos), y que los bloques estan justo ahi.
##   0  la victima de pie fuera, junto a la pared izquierda, durante un cierre entero: nada.
##   A  de pie en el centro: al cerrarse, +30.0 % exactos, sale lanzada hacia arriba (80 grados) y
##      un solo golpe en todo el cierre. Un aviso con las paredes abiertas se descarta.
##   B  de pie junto a la cara de dentro de una pared: la pared la empuja hacia el centro y recibe
##      el golpe; el cuerpo no se rompe.
##   C  sujeta en el centro durante dos cierres: un golpe por cierre (60.0 %).
## El otro jugador se queda lejos y acaba en 0 %.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde a cada cierre de paso, como si se hubiera atascado un momento:
##                    para entonces el host ya ha hecho reaparecer a la victima (% a 0). Las medidas
##                    no pueden depender de eso: el % de cada golpe se apunta al confirmarse.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_CRUSHER: int = 6
const DAMAGE_TENTHS: int = 300
const CENTER_X: float = 1420.0
const TRACK_EVERY_MS: int = 50
const CYCLE_MS: int = 4550
const CLOSE_AT_MS: int = 2800
const OUTSIDE_X: float = 1100.0
const SPAWN_HEIGHT: float = -70.0
const OUTSIDE_MS: int = 1000
const OUTSIDE_UNTIL_MS: int = 4400
const A_MS: int = 5200
const A_END_MS: int = 8400
const B_MS: int = 10000
const B_END_MS: int = 13000
## Junto a la cara de dentro de la pared izquierda (abierta, en x = 1250).
const B_OFFSET: float = -140.0
const C_FROM_MS: int = 14400
const C_UNTIL_MS: int = 21600
const END_MS: int = 22600
const MAX_ANGLE_ERROR_DEG: float = 1.0
const MAX_SPEED_ERROR: float = 1.0
const MIN_PUSHED: float = 40.0
## Lo que puede tardar el aviso desde que la funcion dice que toca (ms): algo mas en red.
const FIRST_TOUCH_SLACK_MS: int = 20
const NET_SLACK_MS: int = 60

var _stats: Dictionary = { }
var _crusher: MechCrusher = null
var _marks: PackedStringArray = PackedStringArray()
var _next_mark_ms: int = 0
var _worst_show_error: float = 0.0
var _worst_show_age_ms: float = 0.0
## (Quien simula a la victima) Primer instante de cada paso en que la funcion dice que toca.
var _watching: bool = false
var _first_pure_ms: int = -1


func max_ticks() -> int:
	return 4200


func get_level_id() -> int:
	return LEVEL


## Captura: las paredes cerrandose sobre la victima (empiezan a los 2.8 s de ronda; con ventana,
## -ShotTick 780 mas o menos).
func run_shot() -> void:
	frame_camera(Rect2(1010.0, -470.0, 820.0, 560.0))
	await until_ms(1500)
	place(user_id, Vector2(CENTER_X, STAND_Y))
	await until_ms(4200)


func on_tick() -> void:
	if _crusher == null:
		return
	var elapsed_ms: int = now_ms()
	while _next_mark_ms <= END_MS - 300 and _next_mark_ms <= elapsed_ms:
		_marks.append("%d:%s" % [_next_mark_ms, _crusher.describe_at(_next_mark_ms)])
		_next_mark_ms += TRACK_EVERY_MS
	_worst_show_error = maxf(_worst_show_error, _crusher.get_show_error())
	_worst_show_age_ms = maxf(_worst_show_age_ms, absf(elapsed_ms - _crusher.shown_time_ms))
	var victim: Stickman = get_stickman(user_id)
	if _watching and victim != null and _first_pure_ms < 0:
		if _crusher.find_touch(victim.get_pose(), elapsed_ms) != Trap.NO_TOUCH:
			_first_pure_ms = elapsed_ms


func run_plan() -> void:
	_crusher = get_trap(TRAP_CRUSHER) as MechCrusher
	if _crusher == null:
		await abort("el nivel no tiene las paredes")
	# 0: fuera, junto a la pared, durante un cierre entero.
	await until_ms(OUTSIDE_MS)
	place(user_id, Vector2(OUTSIDE_X, STAND_Y))
	place(rival_id, Vector2(CENTER_X - 900.0, STAND_Y))
	await until_ms(OUTSIDE_UNTIL_MS)
	expect(get_trap_hits() == 0, "fuera: %d golpes" % get_trap_hits())
	expect(traps.touches_sent == 0, "fuera: %d avisos" % traps.touches_sent)
	# A: de pie en el centro. Antes, un aviso falso con las paredes abiertas.
	await until_ms(A_MS)
	place(user_id, Vector2(CENTER_X, STAND_Y))
	forge_touch(user_id, user_id, TRAP_CRUSHER)
	_first_pure_ms = -1
	_watching = true
	await until_ms(A_END_MS)
	await _lag_behind()
	_watching = false
	_stat("a_hits", commit_log.size())
	_stat("a_peak_separation_px", snappedf(peak_separation, 0.01))
	# El % tras el golpe, apuntado al confirmarse: aqui el host ya puede haberla hecho reaparecer.
	_stat("a_tenths", tenths_at_commit(1))
	if owns(user_id):
		_stat("a_first_pure_ms", _first_pure_ms)
		_check_first_touch("A", 0)
	await respawn(user_id, Vector2(OUTSIDE_X, SPAWN_HEIGHT))
	# B: junto a la cara de dentro de la pared izquierda.
	await until_ms(B_MS)
	var before_hits: int = commit_log.size()
	place(user_id, Vector2(CENTER_X + B_OFFSET, STAND_Y))
	var pushed: float = 0.0
	while commit_log.size() == before_hits and now_ms() < B_END_MS:
		pushed = maxf(pushed, get_center(user_id).x - (CENTER_X + B_OFFSET))
		await stepped
	await until_ms(B_END_MS)
	await _lag_behind()
	_stat("b_hits", commit_log.size() - before_hits)
	_stat("b_peak_separation_px", snappedf(peak_separation, 0.01))
	_stat("b_tenths", tenths_at_commit(before_hits + 1))
	if owns(user_id):
		_stat("b_pushed_px", snappedf(pushed, 0.1))
		expect(pushed >= MIN_PUSHED, "B: la pared solo la empujo %.1f px" % pushed)
	await respawn(user_id, Vector2(OUTSIDE_X, SPAWN_HEIGHT))
	# C: sujeta en el centro durante dos cierres.
	await until_ms(C_FROM_MS)
	before_hits = commit_log.size()
	await hold_until_ms(user_id, Vector2(CENTER_X, STAND_Y), C_UNTIL_MS)
	place(user_id, Vector2(OUTSIDE_X, STAND_Y))
	await wait(HIT_WAIT_TICKS)
	_stat("c_hits", commit_log.size() - before_hits)
	_stat("c_peak_separation_px", snappedf(peak_separation, 0.01))
	_stat("c_tenths", tenths_of(user_id))
	await until_ms(END_MS)


## (Corrutina) Con --late, el proceso que no es el host se queda atras esos ticks.
func _lag_behind() -> void:
	if not NetManager.is_host():
		await wait(CmdArgs.get_int("late", 0))


## El primer aviso del paso salio cuando la funcion dijo que tocaba (los avisos se apuntan un tick
## despues de salir).
func _check_first_touch(label: String, touch_index: int) -> void:
	if touch_times_ms.size() <= touch_index or _first_pure_ms < 0:
		expect(false, "%s: no salio ningun aviso" % label)
		return
	var slack_ms: int = FIRST_TOUCH_SLACK_MS + (NET_SLACK_MS if role != "local" else 0)
	var late: int = touch_times_ms[touch_index] - _first_pure_ms
	_stat("%s_first_touch_late_ms" % label.to_lower(), late)
	expect(
		late >= 0 and late <= slack_ms,
		"%s: el aviso salio %d ms despues de tocar" % [label, late],
	)
	# Toca cuando el hueco baja de crush_gap, cerrandose: a los 2.8 s de ciclo y antes de cerrarse.
	var phase: int = posmod(_first_pure_ms, CYCLE_MS)
	_stat("%s_first_pure_phase_ms" % label.to_lower(), phase)
	expect(
		phase >= CLOSE_AT_MS and phase <= CLOSE_AT_MS + _crusher.crush.close_ms,
		"%s: toca a los %d ms del ciclo" % [label, phase],
	)


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	expect_sound_at_least(SfxTraps.CRUSH, 1, "las paredes al cerrarse")
	# Las marcas son muchas: se cruza su huella y se ensenan dos (abiertas y cerradas).
	metrics["mech_marks"] = "%d:%08x" % [_marks.size(), " ".join(_marks).hash()]
	if _marks.size() > 64:
		metrics["mech_mark_first"] = _marks[0]
		metrics["mech_mark_last"] = _marks[64]
	metrics["mech_show_error_px"] = snappedf(_worst_show_error, 0.001)
	metrics["mech_show_age_ms"] = snappedf(_worst_show_age_ms, 0.1)
	var expected: int = (END_MS - 300) / TRACK_EVERY_MS + 1
	expect(_marks.size() == expected, "marcas: %d (%d)" % [_marks.size(), expected])
	expect(
		_worst_show_error <= MAX_SHOW_ERROR,
		"los bloques se apartan %.3f px de su funcion" % _worst_show_error,
	)
	var max_age: int = MAX_SHOW_AGE_MS if role == "local" else MAX_NET_SHOW_AGE_MS
	expect(
		_worst_show_age_ms <= max_age,
		"las paredes llegaron a ir %.0f ms fuera de hora" % _worst_show_age_ms,
	)
	# Un golpe en A, uno en B y uno por cierre en C; cada uno suma 30.0 %.
	var a_hits: int = _stats.get("a_hits", 0)
	var b_hits: int = _stats.get("b_hits", 0)
	var c_hits: int = _stats.get("c_hits", 0)
	var a_tenths: int = _stats.get("a_tenths", -1)
	var b_tenths: int = _stats.get("b_tenths", -1)
	var c_tenths: int = _stats.get("c_tenths", -1)
	expect(
		a_hits == 1 and a_tenths == DAMAGE_TENTHS,
		"A: %d golpes y %d decimas" % [a_hits, a_tenths],
	)
	expect(
		b_hits == 1 and b_tenths == DAMAGE_TENTHS,
		"B: %d golpes y %d decimas" % [b_hits, b_tenths],
	)
	expect(
		c_hits == 2 and c_tenths == 2 * DAMAGE_TENTHS,
		"C: %d golpes en dos cierres y %d decimas" % [c_hits, c_tenths],
	)
	for result: int in commit_results:
		expect(result == Protocol.HitResult.HIT, "golpes: %s" % " ".join(commit_log))
	expect(get_trap_hits() == commit_log.size(), "golpes de trampa: %d" % get_trap_hits())
	for entry: String in traps.hit_log:
		expect(
			entry.begins_with("%d>%d:" % [TRAP_CRUSHER, user_id])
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
		# El unico descarte: el aviso falso con las paredes abiertas.
		expect(
			traps.describe_discards() == "INACTIVE:1",
			"el host descarto '%s'" % traps.describe_discards(),
		)
		expect(traps.hits_refused == 0, "golpes de trampa sin abrir: %d" % traps.hits_refused)


## El primer lanzamiento (paso A, en el centro): hacia arriba, con los numeros de la trampa.
func _record_launch() -> void:
	if applied_launches.is_empty():
		expect(false, "la victima no salio lanzada")
		return
	var launch: Vector2 = applied_launches[0]
	var attack: AttackData = _crusher.attack
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var wanted: Vector2 = Knockback.get_launch_velocity(
		attack.compute_knockback(attack.damage),
		attack.angle_degrees,
		signi(roundi(launch.x)) if absf(launch.x) > 1.0 else 1,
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
