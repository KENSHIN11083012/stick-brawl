extends TrapScenario
## Plataforma fantasma (MechGhost), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de las mecanicas. Es la trampa 5: una plataforma
## atravesable de 220 x 48 (x de 510 a 730, parte de arriba en y = -174) con un ciclo de 5 s: firme
## 2.6 s, avisando (parpadea y aun sostiene) 0.9 s y desaparecida 1.5 s. Se va a los 3.5 s de cada
## ciclo y vuelve a los 5.
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 100 ms, firme / aviso / fuera segun la funcion (lo mismo en
##      todos los procesos), y que el choque de la plataforma va con ella.
##   A  el jugador de pie encima desde los 5.3 s: sigue de pie mientras esta firme y durante todo el
##      aviso; a los 8.5 s desaparece y cae; acaba de pie en el suelo de abajo.
##   B  vuelve con alguien dentro: se le sujeta con la cadera metida en el hueco de la plataforma
##      hasta despues de que reaparezca (a los 10 s). No lo expulsa: al soltarlo cae al suelo a
##      traves de ella y el cuerpo no se rompe. Antes se le aleja un momento, para que su stickman
##      no la tenga ya vista: lo avisa la propia plataforma.
##   C  con la plataforma firme, salta desde el suelo de debajo: la atraviesa y queda de pie encima.
## El otro jugador se queda en su sitio. Nadie recibe dano.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_GHOST: int = 5
const STAND_HEIGHT: float = 56.0
const TRACK_EVERY_MS: int = 100
const CYCLE_MS: int = 5000
const A_MS: int = 5300
const A_GONE_MS: int = 8500
const A_FLOOR_MS: int = 9500
const B_AWAY_MS: int = 9520
const B_INSIDE_MS: int = 9700
const B_BACK_MS: int = 10000
const B_RELEASE_MS: int = 10150
const B_FLOOR_MS: int = 11200
const C_MS: int = 11500
const C_END_MS: int = 13200
const END_MS: int = 13600
const FAR_X: float = -200.0
const FLOOR_HIP_Y: float = -56.0
const FLOOR_TOLERANCE: float = 12.0
## Lo que puede tardar en empezar a caer cuando desaparece (ms), y lo que puede tardar el choque en
## ir detras de la funcion (ms): algo mas en red, donde los ticks van con el reloj de la maquina.
const MAX_FALL_DELAY_MS: int = 80
const MAX_SOLID_LAG_MS: int = 30
const NET_SLACK_MS: int = 90

var _stats: Dictionary = { }
var _ghost: MechGhost = null
var _marks: PackedStringArray = PackedStringArray()
var _next_mark_ms: int = 0
var _worst_show_error: float = 0.0
## Lo mas que el choque ha ido por detras de lo que dice la funcion (ms seguidos sin coincidir).
var _lag_since_ms: int = -1
var _worst_lag_ms: int = 0
## Paso A: ticks sin pisarla mientras debia sostener, y cuando empezo a caer.
var _a_watching: bool = false
var _a_off_ticks: int = 0
var _a_fall_ms: int = -1
## Paso B: ticks de pie sobre la plataforma teniendo la cadera dentro de su hueco.
var _b_watching: bool = false
var _b_stood_inside: int = 0


func max_ticks() -> int:
	return 3000


func get_level_id() -> int:
	return LEVEL


## Captura: el jugador encima mientras la plataforma avisa (a los 2.6 s de ronda empieza a
## parpadear; con ventana, -ShotTick 760 mas o menos).
func run_shot() -> void:
	frame_camera(Rect2(240.0, -420.0, 760.0, 500.0))
	_ghost = get_trap(TRAP_GHOST) as MechGhost
	await until_ms(600)
	place(user_id, _get_top() - Vector2(0.0, STAND_HEIGHT))
	await until_ms(4200)


func on_tick() -> void:
	if _ghost == null:
		return
	var elapsed_ms: int = now_ms()
	while _next_mark_ms <= END_MS - 300 and _next_mark_ms <= elapsed_ms:
		_marks.append("%d:%s" % [_next_mark_ms, _ghost.describe_at(_next_mark_ms)])
		_next_mark_ms += TRACK_EVERY_MS
	_worst_show_error = maxf(_worst_show_error, _ghost.get_show_error())
	if _ghost.get_surface().is_solid() == _ghost.is_solid_at(elapsed_ms):
		_lag_since_ms = -1
	else:
		if _lag_since_ms < 0:
			_lag_since_ms = elapsed_ms
		_worst_lag_ms = maxi(_worst_lag_ms, elapsed_ms - _lag_since_ms)
	var stickman: Stickman = get_stickman(user_id)
	if stickman == null:
		return
	if _a_watching:
		var on_it: bool = stickman.get_ground_distance() <= STAND_HEIGHT + 12.0 \
				and absf(get_center(user_id).y - (_get_top().y - STAND_HEIGHT)) <= 12.0
		if elapsed_ms < A_GONE_MS and not on_it:
			_a_off_ticks += 1
		elif elapsed_ms >= A_GONE_MS and _a_fall_ms < 0 and not stickman.is_grounded():
			_a_fall_ms = elapsed_ms
	if _b_watching and stickman.is_grounded() and _ghost.zone.has_point(get_center(user_id)):
		_b_stood_inside += 1


func run_plan() -> void:
	_ghost = get_trap(TRAP_GHOST) as MechGhost
	if _ghost == null:
		await abort("el nivel no tiene la plataforma fantasma")
	var stickman: Stickman = get_stickman(user_id)
	var top: Vector2 = _get_top()
	# A: de pie encima; aguanta el aviso y cae cuando desaparece.
	await until_ms(A_MS)
	place(user_id, top - Vector2(0.0, STAND_HEIGHT))
	await wait(40)
	_a_watching = true
	await until_ms(A_FLOOR_MS)
	_a_watching = false
	if stickman != null:
		var slack: int = NET_SLACK_MS if role != "local" else 0
		var hip: Vector2 = get_center(user_id)
		_stat("a_off_ticks", _a_off_ticks)
		_stat("a_fall_delay_ms", _a_fall_ms - A_GONE_MS)
		_stat("a_end_hip", hip.snappedf(0.1))
		expect(_a_off_ticks == 0, "A: %d ticks sin pisarla mientras sostenia" % _a_off_ticks)
		expect(
			_a_fall_ms >= A_GONE_MS and _a_fall_ms - A_GONE_MS <= MAX_FALL_DELAY_MS + slack,
			"A: empezo a caer %d ms despues de desaparecer" % (_a_fall_ms - A_GONE_MS),
		)
		expect(
			stickman.is_grounded() and absf(hip.y - FLOOR_HIP_Y) <= FLOOR_TOLERANCE,
			"A: no acabo de pie en el suelo (cadera en %s)" % hip,
		)
	# B: reaparece con el jugador dentro.
	await until_ms(B_AWAY_MS)
	place(user_id, Vector2(FAR_X, FLOOR_HIP_Y))
	await until_ms(B_INSIDE_MS)
	var separation_before: float = peak_separation
	# Los primeros ticks aun cuenta como "en el suelo" de donde venia.
	await hold_at(user_id, _ghost.zone.get_center(), 4)
	_b_watching = true
	await hold_until_ms(user_id, _ghost.zone.get_center(), B_RELEASE_MS)
	await until_ms(B_FLOOR_MS)
	_b_watching = false
	if stickman != null:
		var hip: Vector2 = get_center(user_id)
		_stat("b_stood_inside_ticks", _b_stood_inside)
		_stat("b_end_hip", hip.snappedf(0.1))
		_stat("b_peak_separation_px", snappedf(maxf(peak_separation, separation_before), 0.01))
		expect(
			_b_stood_inside == 0,
			"B: %d ticks de pie con la cadera dentro de la plataforma" % _b_stood_inside,
		)
		expect(
			stickman.is_grounded() and absf(hip.y - FLOOR_HIP_Y) <= FLOOR_TOLERANCE,
			"B: no acabo de pie en el suelo (cadera en %s)" % hip,
		)
	# C: desde abajo, salta a traves de ella y queda encima.
	await until_ms(C_MS)
	place(user_id, Vector2(top.x, FLOOR_HIP_Y))
	await wait(50)
	await press(user_id, BUTTON_JUMP)
	await until_ms(C_END_MS)
	if stickman != null:
		var hip: Vector2 = get_center(user_id)
		_stat("c_end_hip", hip.snappedf(0.1))
		expect(
			stickman.is_grounded() and absf(hip.y - (top.y - STAND_HEIGHT)) <= FLOOR_TOLERANCE
			and stickman.get_ground_surface() == _ghost.get_surface(),
			"C: tras saltar no quedo de pie encima (cadera en %s)" % hip,
		)
	await until_ms(END_MS)


## Centro de la parte de arriba de la plataforma.
func _get_top() -> Vector2:
	return Vector2(_ghost.zone.get_center().x, _ghost.zone.position.y)


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	expect_sound_at_least(SfxTraps.GHOST_WARN, 1, "la plataforma al avisar")
	# Las marcas son muchas: se cruza su huella y se ensenan dos (firme y fuera).
	metrics["mech_marks"] = "%d:%08x" % [_marks.size(), " ".join(_marks).hash()]
	if _marks.size() > 40:
		metrics["mech_mark_first"] = _marks[0]
		metrics["mech_mark_last"] = _marks[40]
	metrics["mech_show_error_px"] = snappedf(_worst_show_error, 0.001)
	metrics["mech_solid_lag_ms"] = _worst_lag_ms
	var expected: int = (END_MS - 300) / TRACK_EVERY_MS + 1
	expect(_marks.size() == expected, "marcas: %d (%d)" % [_marks.size(), expected])
	expect(
		_worst_show_error <= MAX_SHOW_ERROR,
		"lo que se ve de la plataforma no es lo que dice su funcion",
	)
	var max_lag: int = MAX_SOLID_LAG_MS + (NET_SLACK_MS if role != "local" else 0)
	expect(
		_worst_lag_ms <= max_lag,
		"el choque de la plataforma llego a ir %d ms por detras de su funcion" % _worst_lag_ms,
	)
	expect(commit_log.is_empty(), "hubo golpes: %s" % " ".join(commit_log))
	expect(tenths_of(user_id) == 0 and tenths_of(rival_id) == 0, "alguien recibio dano")
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
