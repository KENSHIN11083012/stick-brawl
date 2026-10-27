extends TrapScenario
## El laser del nivel 3 ("La torre"), por el camino de verdad, igual en local y en red (ver
## TrapScenario). Es la trampa 1: una columna de 48 px de ancho (x de -24 a 24) sobre la plataforma
## mas alta (la parte de arriba de la plataforma esta en y = -570), que cada 4 s de ronda pasa
## 2.2 s apagada, 0.8 s avisando y 1 s encendida: hay rayo de los 3 a los 4 s, de los 7 a los 8...
##
## Desde la sub-fase P7 el rayo MATA (antes, 10 % cada 0.25 s): el host decide el KO.
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 100 ms, como dice la funcion que esta el laser (apagado,
##      aviso o encendido; debe salir lo mismo en todos los procesos) y que el nodo ensena eso.
##   A  rayo de los 3 s: la victima sujeta a 46 px de la columna. No le hace nada.
##   B  sujeta dentro desde los 5 s. Apagado y avisando, nada (ni un aviso al host); en cuanto se
##      enciende (7 s), muere: un solo aviso y un KO por trampa.
##   C  a los 13 s (apagado), un aviso falso: el host lo descarta (INACTIVE) y no mata a nadie.
## El otro jugador se queda abajo: 0 % y todas sus vidas.

const LEVEL: int = LevelLoader.LEVEL_03
const TRAP_LASER: int = 1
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
const C_RESPAWN_MS: int = 11000
const C_FROM_MS: int = 12800
const C_FORGE_MS: int = 13000
const C_UNTIL_MS: int = 13300
const END_MS: int = 13800
## Lo que puede tardar el aviso desde que se enciende el rayo (ms); algo mas en red, donde los ticks
## van con el reloj de la maquina.
const FIRST_TOUCH_SLACK_MS: int = 20
const NET_SLACK_MS: int = 60

var _inside: Vector2 = Vector2.ZERO
var _outside: Vector2 = Vector2.ZERO


func max_ticks() -> int:
	return 3100


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_inside = Vector2(INSIDE_X * side, TOP_STAND_Y)
	_outside = Vector2(OUTSIDE_X * side, TOP_STAND_Y)


## Captura: el rayo a punto de encenderse con la victima dentro.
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
	expect(trap.is_lethal(), "el laser no es mortal")
	track(trap, TRACK_EVERY_MS, 0, END_MS - 300)
	await until_ms(SETUP_MS)
	place(user_id, _outside)
	place(rival_id, Vector2(FAR.x * side, FAR.y))
	# A: al lado de la columna durante un rayo entero.
	await until_ms(A_FROM_MS)
	await hold_until_ms(user_id, _outside, A_UNTIL_MS)
	expect(traps.touches_sent == 0, "A: al lado del rayo, %d avisos" % traps.touches_sent)
	expect(trap_kos.is_empty(), "A: al lado del rayo, %d KO" % trap_kos.size())
	# B: dentro desde antes de que se encienda: nada hasta el rayo, y entonces muere.
	await until_ms(B_FROM_MS)
	await hold_until_ms(user_id, _inside, B_BEAM_MS - 50)
	expect(traps.touches_sent == 0, "B: con el laser apagado, %d avisos" % traps.touches_sent)
	expect(trap_kos.is_empty(), "B: con el laser apagado, %d KO" % trap_kos.size())
	await lethal_touch(user_id, _inside, "B")
	metrics["b_kos"] = trap_kos.size()
	# C: un aviso con el laser apagado.
	await until_ms(C_RESPAWN_MS)
	await respawn(user_id, Vector2(_outside.x, TOP_STAND_Y - 14.0))
	await until_ms(C_FROM_MS)
	var sent_before: int = traps.touches_sent
	await hold_until_ms(user_id, _inside, C_FORGE_MS)
	forge_touch(user_id, user_id, TRAP_LASER)
	await hold_until_ms(user_id, _inside, C_UNTIL_MS)
	place(user_id, _outside)
	if owns(user_id):
		metrics["c_real_touches"] = traps.touches_sent - sent_before - 1
	await until_ms(END_MS)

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
	expect(trap_kos.size() == 1, "KO por el laser: %d (1)" % trap_kos.size())
	for entry: String in trap_kos:
		expect(entry.begins_with("%d:" % user_id), "KO por trampa de otro jugador: %s" % entry)
	expect(get_trap_hits() == 0, "el laser abrio %d golpes (no lanza: mata)" % get_trap_hits())
	expect(commit_log.is_empty(), "golpes: %s" % " ".join(commit_log))
	expect(
		MatchState.get_stocks(user_id) == Protocol.MAX_STOCKS - 1,
		"la victima perdio %d vidas (1)" % (Protocol.MAX_STOCKS - MatchState.get_stocks(user_id)),
	)
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	expect(MatchState.get_stocks(rival_id) == Protocol.MAX_STOCKS, "el otro jugador perdio vidas")
	if owns(user_id):
		_record_victim()
	if NetManager.is_host():
		expect(
			traps.describe_discards() == "INACTIVE:1",
			"el host descarto '%s' (INACTIVE:1)" % traps.describe_discards(),
		)
		expect(traps.ko_log.size() == 1, "KO de trampa decididos: %d" % traps.ko_log.size())


## El proceso que simula a la victima: cuando salio el aviso frente al ciclo del laser.
func _record_victim() -> void:
	var slack_ms: int = NET_SLACK_MS if role != "local" else 0
	metrics["b_touch_times_ms"] = touch_times_ms
	expect(touch_times_ms.size() == 1, "B: salieron %d avisos (1)" % touch_times_ms.size())
	if touch_times_ms.size() > 0:
		var late: int = touch_times_ms[0] - B_BEAM_MS
		metrics["b_first_touch_late_ms"] = late
		expect(
			late >= 0 and late <= FIRST_TOUCH_SLACK_MS + slack_ms,
			"el aviso salio %d ms despues de encenderse el rayo" % late,
		)
	expect(applied_launches.is_empty(), "el laser lanzo %d veces" % applied_launches.size())
	var forged_only: int = metrics.get("c_real_touches", -1)
	expect(forged_only == 0, "C: con el laser apagado salieron %d avisos de verdad" % forged_only)
