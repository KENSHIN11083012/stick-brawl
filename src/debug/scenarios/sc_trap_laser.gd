extends TrapScenario
## El laser del nivel 3 ("La torre"), por el camino de verdad, igual en local y en red (ver
## TrapScenario). Es la trampa 1: una columna de 48 px de ancho (x de -24 a 24) sobre la plataforma
## mas alta (la parte de arriba de la plataforma esta en y = -570), que cada 4 s de ronda pasa
## 2.2 s apagada, 0.8 s avisando y 1 s encendida: hay rayo de los 3 a los 4 s, de los 7 a los 8...
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 100 ms, como dice la funcion que esta el laser (apagado,
##      aviso o encendido; debe salir lo mismo en todos los procesos) y que el nodo ensena eso.
##   A  rayo de los 3 s: la victima sujeta a 46 px de la columna. No le hace nada.
##   B  rayo de los 7 s: sujeta dentro desde los 5 s. Apagado y avisando, nada (ni un aviso al
##      host); al encenderse, un golpe cada 0.25 s: cuatro en total, +10.0 % exactos cada uno.
##   C  rayo de los 11 s: de pie dentro, sin sujetar: +10.0 % y sale empujada hacia su lado.
##   D  a los 13 s (apagado), un aviso falso: el host lo descarta (INACTIVE).
## El otro jugador se queda abajo y acaba en 0 %.

const LEVEL: int = LevelLoader.LEVEL_03
const TRAP_LASER: int = 1
const DAMAGE_TENTHS: int = 100
## Altura de la cadera de quien esta de pie en la plataforma mas alta.
const TOP_STAND_Y: float = -626.0
const INSIDE_X: float = 10.0
const OUTSIDE_X: float = 70.0
const FAR: Vector2 = Vector2(-200.0, -56.0)
const TRACK_EVERY_MS: int = 100
const SETUP_MS: int = 1000
const A_FROM_MS: int = 2000
const A_UNTIL_MS: int = 4200
const B_FROM_MS: int = 5000
const B_BEAM_MS: int = 7000
const B_UNTIL_MS: int = 8400
const B_HITS: int = 4
const C_RESPAWN_MS: int = 9600
const C_PLACE_MS: int = 10900
const C_BEAM_MS: int = 11000
const C_UNTIL_MS: int = 12400
const D_FROM_MS: int = 12800
const D_FORGE_MS: int = 13000
const D_UNTIL_MS: int = 13300
const END_MS: int = 13800
const MAX_ANGLE_ERROR_DEG: float = 1.0
const MAX_SPEED_ERROR: float = 1.0
## Lo que puede tardar el primer aviso desde que se enciende el rayo, y la holgura de un cooldown
## (ms); algo mas en red, donde los ticks van con el reloj de la maquina.
const FIRST_TOUCH_SLACK_MS: int = 20
const COOLDOWN_SLACK_MS: int = 20
const NET_SLACK_MS: int = 60

var _inside: Vector2 = Vector2.ZERO
var _outside: Vector2 = Vector2.ZERO
var _stats: Dictionary = { }


func max_ticks() -> int:
	return 3100


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_inside = Vector2(INSIDE_X * side, TOP_STAND_Y)
	_outside = Vector2(OUTSIDE_X * side, TOP_STAND_Y)


## Captura: el rayo encendido con la victima dentro.
func run_shot() -> void:
	frame_camera(Rect2(-640.0, -980.0, 1280.0, 720.0))
	await wait(60)
	place(rival_id, Vector2(-OUTSIDE_X * side, TOP_STAND_Y))
	place(user_id, _outside)
	await until_ms(TrapLaser.OFF_MS + TrapLaser.WARNING_MS - 100)
	metrics["shot_hold_tick"] = tick
	await hold_until_ms(user_id, _inside, TrapLaser.CYCLE_MS - 300)
	await wait(60)


func run_plan() -> void:
	var trap: TrapLaser = get_trap(TRAP_LASER) as TrapLaser
	if trap == null:
		await abort("el nivel no tiene el laser")
	metrics["trap_zone"] = trap.zone
	track(trap, TRACK_EVERY_MS, 0, END_MS - 300)
	await until_ms(SETUP_MS)
	place(user_id, _outside)
	place(rival_id, Vector2(FAR.x * side, FAR.y))
	# A: al lado de la columna durante un rayo entero.
	await until_ms(A_FROM_MS)
	await hold_until_ms(user_id, _outside, A_UNTIL_MS)
	expect(get_trap_hits() == 0, "A: al lado del rayo, %d golpes" % get_trap_hits())
	expect(traps.touches_sent == 0, "A: al lado del rayo, %d avisos" % traps.touches_sent)
	# B: dentro desde antes de que se encienda.
	await until_ms(B_FROM_MS)
	await hold_until_ms(user_id, _inside, B_BEAM_MS - 50)
	expect(get_trap_hits() == 0, "B: con el laser apagado o avisando, %d golpes" % get_trap_hits())
	expect(traps.touches_sent == 0, "B: con el laser apagado, %d avisos" % traps.touches_sent)
	await hold_until_ms(user_id, _inside, B_UNTIL_MS)
	place(user_id, _outside)
	await wait_commits(B_HITS, "B")
	await wait(30)
	_stat("b_hits", commit_log.size())
	_stat("b_tenths", tenths_of(user_id))
	# C: de pie dentro, sin sujetar.
	await until_ms(C_RESPAWN_MS)
	await respawn(user_id, Vector2(_outside.x, TOP_STAND_Y - 14.0))
	await until_ms(C_PLACE_MS)
	place(user_id, _inside)
	await until_ms(C_UNTIL_MS)
	_stat("c_hits", commit_log.size() - B_HITS)
	_stat("c_tenths", tenths_of(user_id))
	var victim: Stickman = get_stickman(user_id)
	if victim != null:
		_stat("c_end_x", snappedf(victim.get_center().x * side, 0.1))
	# D: un aviso con el laser apagado.
	await until_ms(D_FROM_MS)
	var sent_before: int = traps.touches_sent
	var hits_before: int = commit_log.size()
	await hold_until_ms(user_id, _inside, D_FORGE_MS)
	forge_touch(user_id, user_id, TRAP_LASER)
	await hold_until_ms(user_id, _inside, D_UNTIL_MS)
	place(user_id, _outside)
	if owns(user_id):
		_stat("d_real_touches", traps.touches_sent - sent_before - 1)
	await until_ms(END_MS)
	expect(commit_log.size() == hits_before, "D: golpe con el laser apagado")


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	expect_sound_at_least(SfxTraps.LASER_ON, 1, "cada rayo que se enciende")
	expect(
		traps.get_traps().size() == 1,
		"el nivel 3 tiene %d trampas (1)" % traps.get_traps().size(),
	)
	var expected_marks: int = (END_MS - 300) / TRACK_EVERY_MS + 1
	expect(
		track_points.size() == expected_marks,
		"marcas del laser: %d (%d)" % [track_points.size(), expected_marks],
	)
	var b_hits: int = _stats.get("b_hits", -1)
	var b_tenths: int = _stats.get("b_tenths", -1)
	expect(
		b_hits == B_HITS and b_tenths == B_HITS * DAMAGE_TENTHS,
		"B: %d golpes y %.1f %% (%d y %.1f)"
		% [b_hits, b_tenths / TENTHS, B_HITS, B_HITS * DAMAGE_TENTHS / TENTHS],
	)
	for index: int in mini(commit_log.size(), B_HITS):
		var tenths: int = int(commit_log[index].get_slice(":", 3))
		expect(
			tenths == (index + 1) * DAMAGE_TENTHS,
			"el golpe %d deja a la victima con %.1f %%" % [index, tenths / TENTHS],
		)
	# C: el primer golpe del rayo sobre una vida nueva son 10.0 % exactos. Sin sujetarla, el empujon
	# la saca de la columna: lo normal es un solo golpe.
	var c_hits: int = _stats.get("c_hits", 0)
	var c_tenths: int = _stats.get("c_tenths", -1)
	expect(c_hits >= 1, "C: el rayo no le dio")
	expect(
		c_tenths == c_hits * DAMAGE_TENTHS,
		"C: %d golpes y %.1f %%" % [c_hits, c_tenths / TENTHS],
	)
	if commit_log.size() > B_HITS:
		var first: int = int(commit_log[B_HITS].get_slice(":", 3))
		expect(first == DAMAGE_TENTHS, "C: el primer golpe deja %.1f %%" % (first / TENTHS))
	for result: int in commit_results:
		expect(result == Protocol.HitResult.HIT, "golpes: %s" % " ".join(commit_log))
	expect(get_trap_hits() == commit_log.size(), "golpes de trampa: %d" % get_trap_hits())
	for entry: String in traps.hit_log:
		expect(
			entry.begins_with("%d>%d:" % [TRAP_LASER, user_id])
			and entry.ends_with(":%d" % DAMAGE_TENTHS),
			"golpe de trampa inesperado: %s" % entry,
		)
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	if owns(user_id):
		_record_victim(c_hits)
	if NetManager.is_host():
		expect(
			traps.describe_discards() == "INACTIVE:1",
			"el host descarto '%s' (INACTIVE:1)" % traps.describe_discards(),
		)
		expect(traps.hits_refused == 0, "golpes de trampa sin abrir: %d" % traps.hits_refused)


## El proceso que simula a la victima: cuando salio cada aviso frente al ciclo del laser, y hacia
## donde la empujo el rayo del paso C.
func _record_victim(c_hits: int) -> void:
	var trap: Trap = get_trap(TRAP_LASER)
	var slack_ms: int = NET_SLACK_MS if role != "local" else 0
	var cooldown_ms: int = trap.get_cooldown_ms()
	expect(cooldown_ms == 250, "cooldown del laser: %d ms" % cooldown_ms)
	# Los cuatro primeros avisos son los del paso B.
	var times: PackedInt32Array = touch_times_ms.slice(0, B_HITS)
	metrics["b_touch_times_ms"] = times
	expect(times.size() == B_HITS, "B: salieron %d avisos (%d)" % [times.size(), B_HITS])
	if times.size() > 0:
		var late: int = times[0] - B_BEAM_MS
		metrics["b_first_touch_late_ms"] = late
		expect(
			late >= 0 and late <= FIRST_TOUCH_SLACK_MS + slack_ms,
			"el primer aviso salio %d ms despues de encenderse el rayo" % late,
		)
	for index: int in range(1, times.size()):
		var gap: int = times[index] - times[index - 1]
		expect(
			gap >= cooldown_ms and gap <= cooldown_ms + COOLDOWN_SLACK_MS + slack_ms,
			"dos avisos seguidos a %d ms (cooldown %d)" % [gap, cooldown_ms],
		)
	for time_ms: int in touch_times_ms:
		# Ninguno fuera de un rayo (se apuntan hasta un tick despues de acabar).
		var phase: int = posmod(time_ms, TrapLaser.CYCLE_MS)
		expect(
			phase >= TrapLaser.OFF_MS + TrapLaser.WARNING_MS
			or phase <= FIRST_TOUCH_SLACK_MS + slack_ms,
			"un aviso a los %d ms, con el laser apagado" % time_ms,
		)
	var forged_only: int = _stats.get("d_real_touches", -1)
	expect(forged_only == 0, "D: con el laser apagado salieron %d avisos de verdad" % forged_only)
	if applied_launches.size() > B_HITS and trap != null:
		var launch: Vector2 = applied_launches[B_HITS]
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
		expect(false, "C: la victima no salio lanzada")
	var end_x: float = _stats.get("c_end_x", 0.0)
	expect(
		end_x > INSIDE_X + 20.0,
		"C: tras %d golpes la victima acaba a %.1f px del eje de la columna" % [c_hits, end_x],
	)
