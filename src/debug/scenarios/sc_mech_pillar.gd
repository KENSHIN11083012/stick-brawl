extends TrapScenario
## Pilar que se hunde (MechPillar), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de las mecanicas. Es la trampa 7: un bloque solido de 110 x
## 200 sobre el suelo en x = 1900 (parte de arriba en y = -200). Con alguien encima baja a 70 px/s
## hasta 140 px; sin nadie, sube a 50 px/s. Tarda 150 ms en empezar a bajar y 400 ms en empezar a
## subir. Lo decide el host (evento MECH_STATE): es la unica pieza que no sale solo del reloj.
##
## Guion (ms de red desde el inicio de la ronda):
##   0  nadie encima: no se mueve y no hay cambios.
##   A  el jugador se pone encima al segundo 1: el host anuncia que baja, y baja con el encima (sin
##      despegarse, la cadera a su altura) hasta el fondo; alli se queda. En los demas procesos su
##      titere se ve encima, ni flotando ni hundido.
##   B  el jugador se va al suelo a los 4.5 s: el host anuncia que sube y a los 3.2 s esta arriba.
##   C  a medio subir (a los 6 s) el jugador vuelve a ponerse encima: baja otra vez desde donde
##      estaba, sin saltos.
##   D  se va otra vez y el pilar acaba arriba del todo.
## Todos los procesos deben acabar con la misma lista de cambios y, con ella, la misma posicion del
## pilar en cada marca de 250 ms. El otro jugador se queda en su sitio. Nadie recibe dano.

const LEVEL: int = LevelLoader.LEVEL_MECH
const TRAP_PILLAR: int = 7
const STAND_HEIGHT: float = 56.0
const TRACK_EVERY_MS: int = 250
const AWAY_X: float = 1760.0
const A_MS: int = 1000
const A_RIDE_FROM_MS: int = 1600
const A_BOTTOM_MS: int = 3700
const B_MS: int = 4500
const C_MS: int = 6000
const D_MS: int = 7600
const END_MS: int = 12000
const EXPECTED_CHANGES: int = 4
## Lo que puede tardar el host en anunciar un cambio, ademas del retardo del pilar (ms): en local,
## un par de ticks; en red, ademas, el retraso con que ve al titere.
const MAX_REACTION_MS: int = 60
const NET_REACTION_MS: int = 400
## Encima mientras baja: lo mas que puede separarse la cadera de su altura (px) y cuantos ticks
## puede pasar sin pisarlo.
const MAX_HEIGHT_ERROR: float = 6.0
const MAX_OFF_TICKS: int = 0
const MAX_SEEN_HEIGHT_ERROR: float = 8.0
const MAX_NET_SEEN_HEIGHT_ERROR: float = 14.0
## Lo mas que el cuerpo puede apartarse de su funcion (px): en red un cambio llega unos ms tarde y
## el cuerpo recorre la diferencia.
const MAX_BODY_ERROR: float = 0.5
const MAX_NET_BODY_ERROR: float = 12.0
const DEPTH_TOLERANCE: float = 1.0

var _stats: Dictionary = { }
var _pillar: MechPillar = null
var _pillars: PillarAuthority = null
var _worst_show_error: float = 0.0
var _worst_step: float = 0.0
var _last_body_depth: float = 0.0
## Ventana A: el jugador encima mientras baja.
var _riding: bool = false
var _height_error: float = 0.0
var _off_ticks: int = 0
var _seen_min: float = INF
var _seen_max: float = -INF


func max_ticks() -> int:
	return 2800


func get_level_id() -> int:
	return LEVEL


## Captura: el jugador encima del pilar a medio hundir.
func run_shot() -> void:
	frame_camera(Rect2(1500.0, -470.0, 800.0, 560.0))
	_pillar = get_trap(TRAP_PILLAR) as MechPillar
	await until_ms(1000)
	place(user_id, _get_top() - Vector2(0.0, STAND_HEIGHT))
	await until_ms(4000)


func on_tick() -> void:
	if _pillar == null:
		return
	_worst_show_error = maxf(_worst_show_error, _pillar.get_show_error())
	_worst_step = maxf(_worst_step, absf(_pillar.get_body_depth() - _last_body_depth))
	_last_body_depth = _pillar.get_body_depth()
	if not _riding:
		return
	# La cadera sobre la parte de arriba del pilar, tal como se ve en este proceso.
	var seen: float = _get_top().y - get_center(user_id).y
	_seen_min = minf(_seen_min, seen)
	_seen_max = maxf(_seen_max, seen)
	var stickman: Stickman = get_stickman(user_id)
	if stickman == null:
		return
	if stickman.get_ground_surface() != _pillar.get_surface():
		_off_ticks += 1
	else:
		_height_error = maxf(_height_error, absf(stickman.get_ground_distance() - STAND_HEIGHT))


func run_plan() -> void:
	_pillar = get_trap(TRAP_PILLAR) as MechPillar
	_pillars = traps.get_pillars()
	if _pillar == null:
		await abort("el nivel no tiene el pilar")
	var sink: MechSink = _pillar.sink
	# 0: nadie encima.
	await until_ms(A_MS)
	expect(_pillars.state_log.is_empty(), "sin nadie encima ya hay cambios: %s" % _log())
	expect(_pillar.get_body_depth() == 0.0, "sin nadie encima esta hundido")
	# A: encima; baja con el hasta el fondo.
	place(user_id, _get_top() - Vector2(0.0, STAND_HEIGHT))
	await until_ms(A_RIDE_FROM_MS)
	_riding = true
	await until_ms(A_BOTTOM_MS)
	_riding = false
	_check_change("a", 0, true, A_MS, sink.load_delay_ms)
	_stat("a_depth_px", snappedf(_pillar.get_body_depth(), 0.1))
	expect(
		absf(_pillar.get_body_depth() - sink.sink_depth) <= DEPTH_TOLERANCE,
		"A: a los %d ms esta hundido %.1f px (%.0f)"
		% [A_BOTTOM_MS, _pillar.get_body_depth(), sink.sink_depth],
	)
	_close_ride()
	# B: se va; sube.
	await until_ms(B_MS)
	place(user_id, Vector2(AWAY_X, STAND_Y))
	# C: a medio subir vuelve a ponerse encima.
	await until_ms(C_MS)
	_check_change("b", 1, false, B_MS, sink.release_delay_ms)
	var depth_c: float = _pillar.get_body_depth()
	_stat("c_depth_before_px", snappedf(depth_c, 0.1))
	expect(
		depth_c > 20.0 and depth_c < sink.sink_depth - 20.0,
		"C: a los %d ms deberia ir a medio subir y esta hundido %.1f px" % [C_MS, depth_c],
	)
	place(user_id, _get_top() - Vector2(0.0, STAND_HEIGHT))
	# D: se va otra vez y acaba arriba.
	await until_ms(D_MS)
	_check_change("c", 2, true, C_MS, sink.load_delay_ms)
	_stat("d_depth_before_px", snappedf(_pillar.get_body_depth(), 0.1))
	expect(_pillar.get_body_depth() > depth_c, "C: con alguien encima no volvio a bajar")
	place(user_id, Vector2(AWAY_X, STAND_Y))
	await until_ms(END_MS)
	_check_change("d", 3, false, D_MS, sink.release_delay_ms)
	_stat("end_depth_px", snappedf(_pillar.get_body_depth(), 0.1))
	expect(_pillar.get_body_depth() <= DEPTH_TOLERANCE, "D: no acabo arriba del todo")


## Centro de la parte de arriba del pilar, donde esta su cuerpo ahora.
func _get_top() -> Vector2:
	return _pillar.get_surface().get_body().global_position \
			- Vector2(0.0, _pillar.zone.size.y * 0.5)


func _log() -> String:
	return " ".join(_pillars.state_log)


## El cambio numero `index` de la lista: su sentido y que el host lo anuncio a tiempo (lo que se
## hizo a los `action_ms`, mas el retardo del pilar, mas lo que tarda en verlo).
func _check_change(label: String, index: int, loaded: bool, action_ms: int, delay_ms: int) -> void:
	if _pillars.state_log.size() <= index:
		expect(false, "%s: falta el cambio %d: %s" % [label.to_upper(), index + 1, _log()])
		return
	var entry: String = _pillars.state_log[index]
	var at_ms: int = int(entry.get_slice("@", 1))
	var late: int = at_ms - action_ms - delay_ms
	_stat("%s_change_late_ms" % label, late)
	var limit: int = MAX_REACTION_MS + (NET_REACTION_MS if role != "local" else 0)
	expect(
		entry.begins_with("%d:%d:" % [TRAP_PILLAR, int(loaded)]),
		"%s: cambio inesperado %s" % [label.to_upper(), entry],
	)
	expect(
		late >= 0 and late <= limit,
		"%s: el host anuncio el cambio %d ms despues de lo debido" % [label.to_upper(), late],
	)


func _close_ride() -> void:
	var middle: float = (_seen_min + _seen_max) * 0.5
	var high: float = maxf(absf(_seen_min - STAND_HEIGHT), absf(_seen_max - STAND_HEIGHT))
	_stat("a_seen_hip_height_px", snappedf(middle, 0.1))
	_stat("a_seen_height_error_px", snappedf(high, 0.01))
	var max_high: float = MAX_SEEN_HEIGHT_ERROR
	if role != "local":
		max_high = MAX_NET_SEEN_HEIGHT_ERROR
	expect(
		high <= max_high,
		"A: visto, la cadera queda a %.1f px de su altura sobre el pilar" % high,
	)
	if not owns(user_id):
		return
	_stat("a_height_error_px", snappedf(_height_error, 0.01))
	_stat("a_off_ticks", _off_ticks)
	expect(
		_height_error <= MAX_HEIGHT_ERROR,
		"A: bajando, la cadera se separa %.1f px de su altura" % _height_error,
	)
	expect(_off_ticks <= MAX_OFF_TICKS, "A: %d ticks sin pisar el pilar" % _off_ticks)


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	metrics["pillar_log"] = _log()
	metrics["pillar_changes"] = _pillars.state_log.size()
	# Con la lista de cambios completa, donde estaba el pilar en cada marca: igual en todos.
	var marks: PackedStringArray = PackedStringArray()
	for mark_ms: int in range(0, END_MS, TRACK_EVERY_MS):
		marks.append("%d:%s" % [mark_ms, _pillar.describe_at(mark_ms)])
	metrics["mech_marks"] = "%d:%08x" % [marks.size(), " ".join(marks).hash()]
	metrics["mech_mark_first"] = marks[8]
	metrics["mech_mark_last"] = marks[20]
	metrics["mech_show_error_px"] = snappedf(_worst_show_error, 0.001)
	metrics["mech_worst_step_px"] = snappedf(_worst_step, 0.001)
	expect(
		_pillars.state_log.size() == EXPECTED_CHANGES,
		"cambios del pilar: %d (%d): %s" % [_pillars.state_log.size(), EXPECTED_CHANGES, _log()],
	)
	var max_error: float = MAX_NET_BODY_ERROR if role != "local" else MAX_BODY_ERROR
	expect(
		_worst_show_error <= max_error,
		"el cuerpo del pilar se aparta %.2f px de su funcion" % _worst_show_error,
	)
	# Nunca salta: en un tick no recorre mas de lo que da su velocidad maxima.
	var max_step: float = _pillar.get_max_body_speed() / Engine.physics_ticks_per_second
	expect(
		_worst_step <= max_step + 0.001,
		"el pilar llego a moverse %.2f px en un tick (maximo %.2f)" % [_worst_step, max_step],
	)
	expect(commit_log.is_empty(), "hubo golpes: %s" % " ".join(commit_log))
	expect(tenths_of(user_id) == 0 and tenths_of(rival_id) == 0, "alguien recibio dano")
	if NetManager.is_host():
		metrics["pillar_changes_sent"] = _pillars.changes_sent
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
