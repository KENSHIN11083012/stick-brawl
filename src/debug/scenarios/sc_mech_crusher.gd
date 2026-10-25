extends TrapScenario
## Paredes que aplastan (MechCrusher), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de las mecanicas. Son la trampa 6: dos bloques de 90 x 160
## sobre el suelo, a los lados de x = 1420. Abiertas, sus caras de dentro estan a 170 px del centro;
## cerradas, a 60 (queda un hueco de 120). Ciclo de 4.55 s: abiertas 2 s, aviso 0.8 s, se cierran
## en 0.35 s, cerradas 0.5 s y se abren en 0.9 s. Empiezan a cerrarse a los 2.8 s de cada ciclo.
##
## Desde la sub-fase P7 MATAN a quien pillan (antes, 30 %), y antes de cerrarse avisan: los dientes
## parpadean en rojo y tiemblan, y el hueco se marca en rojo.
##
## Guion (ms de red desde el inicio de la ronda):
##   -  toda la ronda: en cada marca de 50 ms, el estado y el hueco que dice la funcion (lo mismo en
##      todos los procesos), y que los bloques estan justo ahi. Los dientes tiemblan solo avisando.
##   0  la victima de pie fuera, junto a la pared izquierda, durante un cierre entero: nada.
##   A  de pie en el centro: al cerrarse, muere (KO por trampa). Un aviso con las paredes abiertas
##      se descarta (INACTIVE).
##   B  de pie junto a la cara de dentro de una pared: la pared la empuja hacia el centro y muere.
## El otro jugador se queda lejos: 0 % y todas sus vidas.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde a cada cierre de paso. Las medidas no pueden depender de eso.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_CRUSHER: int = 6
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
const END_MS: int = 14400
const KOS: int = 2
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
## Ticks en que los dientes tiemblan con las paredes avisando, y fuera del aviso.
var _shake_ticks: int = 0
var _shake_outside: int = 0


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
	var teeth: Node2D = _crusher.get_surfaces()[0].get_body().get_node_or_null("Teeth") as Node2D
	if teeth != null and absf(teeth.position.x) > 0.01:
		if _crusher.get_state_at(_crusher.shown_ms) == MechCrusher.State.WARNING:
			_shake_ticks += 1
		else:
			_shake_outside += 1
	var victim: Stickman = get_stickman(user_id)
	if _watching and victim != null and _first_pure_ms < 0:
		if _crusher.find_touch(victim.get_pose(), elapsed_ms) != Trap.NO_TOUCH:
			_first_pure_ms = elapsed_ms


func run_plan() -> void:
	_crusher = get_trap(TRAP_CRUSHER) as MechCrusher
	if _crusher == null:
		await abort("el nivel no tiene las paredes")
	expect(_crusher.is_lethal(), "las paredes no son mortales")
	expect(
		_crusher.crush.warning_ms >= MechCrusher.MIN_WARNING_MS,
		"avisan %d ms antes de cerrarse" % _crusher.crush.warning_ms,
	)
	# 0: fuera, junto a la pared, durante un cierre entero.
	await until_ms(OUTSIDE_MS)
	place(user_id, Vector2(OUTSIDE_X, STAND_Y))
	place(rival_id, Vector2(CENTER_X - 900.0, STAND_Y))
	await until_ms(OUTSIDE_UNTIL_MS)
	expect(traps.touches_sent == 0, "fuera: %d avisos" % traps.touches_sent)
	expect(trap_kos.is_empty(), "fuera: %d KO" % trap_kos.size())
	# A: de pie en el centro. Antes, un aviso falso con las paredes abiertas.
	await until_ms(A_MS)
	place(user_id, Vector2(CENTER_X, STAND_Y))
	forge_touch(user_id, user_id, TRAP_CRUSHER)
	_first_pure_ms = -1
	_watching = true
	await lethal_touch(user_id, Vector2(CENTER_X, STAND_Y), "A")
	_watching = false
	await _lag_behind()
	if owns(user_id):
		_stat("a_first_pure_ms", _first_pure_ms)
		_check_first_touch("A", 0)
	await until_ms(A_END_MS)
	await respawn(user_id, Vector2(OUTSIDE_X, SPAWN_HEIGHT))
	# B: junto a la cara de dentro de la pared izquierda: la pared la empuja y muere.
	await until_ms(B_MS)
	var kos_before: int = trap_kos.size()
	place(user_id, Vector2(CENTER_X + B_OFFSET, STAND_Y))
	var pushed: float = 0.0
	while trap_kos.size() == kos_before and now_ms() < B_END_MS:
		var victim: Stickman = get_stickman(user_id)
		if victim != null:
			pushed = maxf(pushed, victim.get_center().x - (CENTER_X + B_OFFSET))
		await stepped
	expect(trap_kos.size() > kos_before, "B: la pared no la mato")
	await until_ms(B_END_MS)
	await _lag_behind()
	_stat("b_peak_separation_px", snappedf(peak_separation, 0.01))
	if owns(user_id):
		_stat("b_pushed_px", snappedf(pushed, 0.1))
		expect(pushed >= MIN_PUSHED, "B: la pared solo la empujo %.1f px" % pushed)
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
	metrics["shake_ticks"] = _shake_ticks
	expect(_shake_ticks > 0, "los dientes no tiemblan avisando")
	expect(_shake_outside == 0, "los dientes tiemblan %d ticks sin avisar" % _shake_outside)
	expect(trap_kos.size() == KOS, "KO por las paredes: %d (%d)" % [trap_kos.size(), KOS])
	for entry: String in trap_kos:
		expect(entry.begins_with("%d:" % user_id), "KO por trampa de otro jugador: %s" % entry)
	expect(get_trap_hits() == 0, "las paredes abrieron %d golpes (matan)" % get_trap_hits())
	expect(commit_log.is_empty(), "golpes: %s" % " ".join(commit_log))
	expect(
		MatchState.get_stocks(user_id) == Protocol.MAX_STOCKS - KOS,
		"la victima perdio %d vidas (%d)"
		% [Protocol.MAX_STOCKS - MatchState.get_stocks(user_id), KOS],
	)
	expect(MatchState.get_stocks(rival_id) == Protocol.MAX_STOCKS, "el otro jugador perdio vidas")
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	if owns(user_id):
		expect(
			applied_launches.is_empty(),
			"las paredes lanzaron %d veces" % applied_launches.size(),
		)
	if NetManager.is_host():
		# El unico descarte: el aviso falso con las paredes abiertas.
		expect(
			traps.describe_discards() == "INACTIVE:1",
			"el host descarto '%s'" % traps.describe_discards(),
		)
		expect(traps.ko_log.size() == KOS, "KO de trampa decididos: %d" % traps.ko_log.size())
