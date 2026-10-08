extends Scenario
## Camara de grupo (CameraRig) sobre el nivel de prueba, por pasos:
##   SPAWNS    4 stickmen en los 4 puntos de aparicion, con la camara mirando a otro lado: en 180
##             ticks todos a la vista con 80 px de margen, y siguen asi 240 ticks mas
##   CORNERS   4 titeres en las esquinas de la zona de camara del nivel: los 8 a la vista
##   ALONE     desaparecen todos menos un stickman: zoom 1.1 y el jugador en el centro
##   TELEPORT  ese stickman salta 600 px: la camara lo sigue suave, sin tirones ni pasarse
##   DOLL      un titere en su lugar se encuadra igual; pegado al borde del nivel la vista se para en
##             los limites; fuera de los limites deja de contar y se vuelve al encuadre fijo
##   FAR       dos titeres tan lejos que no caben ni a 0.45: zoom 0.45 y centro en el punto medio,
##             recortado a los limites
##   SHAKE     sacudida: nunca pasa del maximo, acaba en cero exacto, con intensidad 0 no hay, la
##             misma semilla da la misma, y solo cambia `offset` (nunca la posicion de la camara)
##   MATCH     una partida rapida de verdad: el modo grupo se enciende solo en la cuenta atras y se
##             apaga al volver al lobby, donde queda el encuadre fijo de siempre
## Durante todo el escenario: zoom del modo grupo en [0.45, 1.1], la vista dentro de los limites,
## lo que se dibuja (transform del canvas) igual a lo que dice CameraRig.get_view_rect(), y World y
## sus hijos con el transform identidad.
## Captura: -Visual -ShotTick 300 (los 4 stickmen encuadrados).

enum Step {
	SPAWNS,
	CORNERS,
	ALONE,
	TELEPORT,
	DOLL,
	FAR,
	SHAKE,
	MATCH,
	DONE,
}

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const COLORS: Array[Color] = [
	Color(1.0, 0.85, 0.2),
	Color(0.95, 0.3, 0.3),
	Color(0.35, 0.85, 0.4),
	Color(0.35, 0.6, 1.0),
]
const WORLD_NODES: PackedStringArray = [
	"World",
	"World/LevelSlot",
	"World/Players",
	"World/Entities",
	"World/Fx",
]

## Donde mira la camara al empezar: dentro de los limites, pero con dos stickmen fuera de la vista.
const START_RECT: Rect2 = Rect2(260.0, 165.0, 480.0, 270.0)
const VIEW_MARGIN: float = 80.0
const FRAME_TICKS: int = 180
const SPAWNS_HOLD_TICKS: int = 240
const CORNERS_HOLD_TICKS: int = 120
const SETTLE_TICKS: int = 180
const QUIET_TICKS: int = 60
const ZOOM_TOLERANCE: float = 0.02
const ALONE_MAX_OFFSET: float = 40.0
const POSITION_TOLERANCE: float = 2.0
const JITTER_MAX: float = 2.0

const TELEPORT: Vector2 = Vector2(600.0, 0.0)
const TELEPORT_TICKS: int = 240
const TELEPORT_MAX_STEP: float = 60.0
const TELEPORT_SETTLE_TICKS: int = 120
const TELEPORT_SETTLED_STEP: float = 1.0
const TELEPORT_MAX_OVERSHOOT: float = 20.0

const DOLL_AWAY: Vector2 = Vector2(-500.0, 150.0)
const DOLL_BACK_TICK: int = 180
const DOLL_EDGE_TICK: int = 360
const DOLL_OUT_TICK: int = 540
const DOLL_END_TICK: int = 720
## Dentro de la zona de muerte del nivel, cerca de su esquina de abajo a la derecha.
const DOLL_EDGE: Vector2 = Vector2(1200.0, 600.0)
## Fuera de los limites: ya no esta en juego.
const DOLL_OUT: Vector2 = Vector2(1200.0, 2000.0)

const FAR_LIMITS: Rect2 = Rect2(-4000.0, -3000.0, 8000.0, 6000.0)
## Cada titere a esta distancia del punto medio: 3000 px entre los dos.
const FAR_APART: Vector2 = Vector2(0.0, 1500.0)
## 5000 px entre los dos.
const FAR_WIDE_APART: Vector2 = Vector2(0.0, 2500.0)
const FAR_SHIFT: Vector2 = Vector2(3500.0, 0.0)
const FAR_CASE_TICKS: int = 300
const FAR_ZOOM_TOLERANCE: float = 0.001
const FAR_CENTER_TOLERANCE: float = 60.0

const SHAKE_SLOT_TICKS: int = 70
const SHAKE_MIN_PEAK: float = 2.0
const SHAKE_GROUP_DRIFT: float = 0.05

const MATCH_START_WAIT_TICKS: int = 700
const MATCH_PLAY_TICKS: int = 180
const MATCH_LOBBY_WAIT_TICKS: int = 120

var _main: Main = null
var _rig: CameraRig = null
var _level: Level = null
var _screen: Vector2 = Vector2.ZERO
var _stickmen: Array[Stickman] = []
var _dolls: Array[StickmanPuppet] = []
var _problems: PackedStringArray = PackedStringArray()
var _step: Step = Step.SPAWNS
var _step_start: int = 0
## Lo que se movio el centro de la camara en el ultimo tick.
var _move: float = 0.0
var _previous_position: Vector2 = Vector2.ZERO

var _zoom_low: float = INF
var _zoom_high: float = -INF
var _view_error: float = 0.0
var _limit_breaks: int = 0
var _world_moves: int = 0

var _last_outside: int = 0
var _hold_margin: float = INF
var _jitter: float = 0.0
var _spawns_zoom: float = 0.0
var _far_zoom_low: float = INF
var _far_zoom_high: float = -INF

var _teleport_from: Vector2 = Vector2.ZERO
var _teleport_max_step: float = 0.0
var _teleport_last_fast: int = 0
var _teleport_max_x: float = -INF

var _reference_center: Vector2 = Vector2.ZERO
var _reference_zoom: float = 0.0
var _reference_hip: Vector2 = Vector2.ZERO

var _shake_ticks: int = 0
var _shake_run_a: PackedVector2Array = PackedVector2Array()
var _shake_run_b: PackedVector2Array = PackedVector2Array()
var _shake_peak: float = 0.0
var _shake_over_max: int = 0
var _shake_mismatch: float = 0.0
var _shake_drift: float = 0.0
var _shake_late: int = 0
var _shake_muted_moves: int = 0
var _shake_fixed_moves: int = 0
var _shake_fixed_peak: float = 0.0
var _shake_position: Vector2 = Vector2.ZERO
var _shake_global_position: Vector2 = Vector2.ZERO
var _shake_zoom: Vector2 = Vector2.ONE

var _match_mismatches: int = 0
var _match_group_in_countdown: bool = false
var _match_play_start: int = -1
var _match_left_at: int = -1
var _match_camera_rect: Rect2 = Rect2()


func max_ticks() -> int:
	return 4200


func setup() -> void:
	_main = get_tree().current_scene as Main
	_rig = _main.get_node("CameraRig") as CameraRig
	_screen = get_viewport().get_visible_rect().size
	_shake_ticks = roundi(_rig.get_shake().decay_seconds * Engine.physics_ticks_per_second)
	_level = add_level(LEVEL_SCENE)
	_rig.frame_level(_level)
	frame_camera(START_RECT)
	var points: Array[SpawnPoint] = _level.get_spawn_points()
	for i: int in 4:
		var stickman: Stickman = Stickman.create(CONFIG, i, points[i].global_position, COLORS[i])
		stickman.name = "P%d_L0" % i
		get_world_slot("Players").add_child(stickman)
		_stickmen.append(stickman)
	_rig.set_shake_seed(seed_value)
	_rig.group_enabled = true
	# En modo grupo frame() ya no mueve la camara: solo dice que se ve cuando no hay nadie.
	frame_camera(_level.get_camera_rect())
	_previous_position = _rig.position
	metrics["screen"] = str(_screen)
	metrics["limits"] = str(_rig.get_limits())


func step(tick: int) -> void:
	_watch()
	var t: int = tick - _step_start
	match _step:
		Step.SPAWNS:
			_step_spawns(tick, t)
		Step.CORNERS:
			_step_corners(tick, t)
		Step.ALONE:
			_step_alone(tick, t)
		Step.TELEPORT:
			_step_teleport(tick, t)
		Step.DOLL:
			_step_doll(tick, t)
		Step.FAR:
			_step_far(tick, t)
		Step.SHAKE:
			_step_shake(tick, t)
		Step.MATCH:
			_step_match(t)


## Comprobaciones de todos los ticks.
func _watch() -> void:
	_move = _rig.position.distance_to(_previous_position)
	_previous_position = _rig.position
	for path: String in WORLD_NODES:
		var node: Node2D = _main.get_node(path) as Node2D
		if node.transform != Transform2D.IDENTITY or node.global_transform != Transform2D.IDENTITY:
			_world_moves += 1
	var drawn: Rect2 = _get_drawn_rect()
	var view: Rect2 = _rig.get_view_rect()
	_view_error = maxf(_view_error, drawn.position.distance_to(view.position))
	_view_error = maxf(_view_error, drawn.end.distance_to(view.end))
	if not _rig.group_enabled:
		return
	_zoom_low = minf(_zoom_low, _rig.zoom.x)
	_zoom_high = maxf(_zoom_high, _rig.zoom.x)
	var limits: Rect2 = _rig.get_limits()
	# La sacudida mueve la imagen, no la camara: los limites se miran sin ella.
	var still: Rect2 = CameraFraming.view_rect(_rig.position, _rig.zoom.x, _screen)
	if limits.has_area() and not limits.grow(0.5).encloses(still):
		_limit_breaks += 1


## Trozo de mundo que se esta dibujando, sacado del transform real del canvas.
func _get_drawn_rect() -> Rect2:
	var viewport: Viewport = get_viewport()
	return viewport.get_canvas_transform().affine_inverse() * viewport.get_visible_rect()


## Distancia de `point` al borde mas cercano de `view` (negativa si esta fuera).
func _margin_in(point: Vector2, view: Rect2) -> float:
	return minf(
		minf(point.x - view.position.x, view.end.x - point.x),
		minf(point.y - view.position.y, view.end.y - point.y),
	)


## El menor margen de todos los jugadores (stickmen y titeres) en lo que se dibuja.
func _get_min_margin() -> float:
	var drawn: Rect2 = _get_drawn_rect()
	var lowest: float = INF
	for stickman: Stickman in _stickmen:
		lowest = minf(lowest, _margin_in(stickman.get_center(), drawn))
	for doll: StickmanPuppet in _dolls:
		lowest = minf(lowest, _margin_in(doll.get_center(), drawn))
	return lowest


func _count_inside() -> int:
	var drawn: Rect2 = _get_drawn_rect()
	var inside: int = 0
	for stickman: Stickman in _stickmen:
		if _margin_in(stickman.get_center(), drawn) >= VIEW_MARGIN:
			inside += 1
	return inside


func _next_step(tick: int) -> void:
	_step = (int(_step) + 1) as Step
	_step_start = tick
	_last_outside = 0
	_hold_margin = INF
	_jitter = 0.0


func _fail(problem: String) -> void:
	_problems.append(problem)


func _add_doll(hip: Vector2, color: Color) -> StickmanPuppet:
	var doll: StickmanPuppet = StickmanPuppet.create(CONFIG, _dolls.size(), Vector2.ZERO, color)
	doll.name = "Doll%d" % _dolls.size()
	get_world_slot("Players").add_child(doll)
	_move_doll(doll, hip)
	_dolls.append(doll)
	return doll


func _move_doll(doll: StickmanPuppet, hip: Vector2) -> void:
	doll.set_pose(StickmanPuppet.make_standing_pose(CONFIG, hip))


## Como SpawnManager: fuera del arbol ya, y liberado al final del frame.
func _despawn(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()


## Sigue el margen de todos los jugadores: deben estar dentro desde el tick FRAME_TICKS.
func _track_framing(t: int) -> void:
	var margin: float = _get_min_margin()
	if margin < VIEW_MARGIN:
		_last_outside = t
	if t >= FRAME_TICKS:
		_hold_margin = minf(_hold_margin, margin)


func _step_spawns(tick: int, t: int) -> void:
	if t == 1:
		metrics["spawns_inside_at_start"] = _count_inside()
		if _count_inside() == 4:
			_fail("SPAWNS: los 4 ya estaban a la vista al empezar (la prueba no prueba nada)")
	_track_framing(t)
	if t > FRAME_TICKS + SPAWNS_HOLD_TICKS - QUIET_TICKS:
		_jitter = maxf(_jitter, _move)
	if t < FRAME_TICKS + SPAWNS_HOLD_TICKS:
		return
	metrics["spawns_last_outside_tick"] = _last_outside
	metrics["spawns_hold_min_margin_px"] = snappedf(_hold_margin, 0.1)
	_spawns_zoom = _rig.zoom.x
	metrics["spawns_zoom"] = snappedf(_spawns_zoom, 0.0001)
	metrics["spawns_jitter_px_tick"] = snappedf(_jitter, 0.001)
	if _last_outside >= FRAME_TICKS:
		_fail(
			"SPAWNS: en el tick %d aun hay un stickman a menos de %d px del borde"
			% [_last_outside, VIEW_MARGIN]
		)
	if _jitter >= JITTER_MAX:
		_fail("SPAWNS: la camara tiembla %.2f px/tick con los 4 quietos" % _jitter)
	_next_step(tick)
	var rect: Rect2 = _level.get_camera_rect()
	_add_doll(rect.position, COLORS[0])
	_add_doll(Vector2(rect.end.x, rect.position.y), COLORS[1])
	_add_doll(Vector2(rect.position.x, rect.end.y), COLORS[2])
	_add_doll(rect.end, COLORS[3])


func _step_corners(tick: int, t: int) -> void:
	_track_framing(t)
	if t < FRAME_TICKS + CORNERS_HOLD_TICKS:
		return
	var rect: Rect2 = _level.get_camera_rect()
	var framing: CameraFraming = CameraFraming.new()
	var box: Vector2 = rect.size + Vector2(
		2.0 * framing.margin_side,
		framing.margin_top + framing.margin_bottom,
	)
	# El zoom con el que caben los 8 con sus margenes, salvo que con el la vista fuera mas grande
	# que los limites del nivel (pasa en la pantalla cuadrada de las corridas sin ventana).
	var expected_zoom: float = clampf(
		maxf(
			CameraFraming.fit_zoom(box, _screen),
			CameraFraming.cover_zoom(_rig.get_limits().size, _screen),
		),
		CameraRig.ZOOM_MIN,
		CameraRig.ZOOM_MAX,
	)
	metrics["corners_last_outside_tick"] = _last_outside
	metrics["corners_hold_min_margin_px"] = snappedf(_hold_margin, 0.1)
	metrics["corners_zoom"] = snappedf(_rig.zoom.x, 0.0001)
	metrics["corners_expected_zoom"] = snappedf(expected_zoom, 0.0001)
	metrics["corners_tracked"] = _rig.get_tracked_count()
	if _last_outside >= FRAME_TICKS:
		_fail("CORNERS: en el tick %d aun hay alguien fuera del margen" % _last_outside)
	if absf(_rig.zoom.x - expected_zoom) > ZOOM_TOLERANCE:
		_fail("CORNERS: zoom %.3f, se esperaba %.3f" % [_rig.zoom.x, expected_zoom])
	if _rig.get_tracked_count() != 8:
		_fail("CORNERS: cuentan %d jugadores, no 8" % _rig.get_tracked_count())
	if _rig.zoom.x > _spawns_zoom - 0.05:
		_fail("CORNERS: el zoom no se abre al llegar los titeres (%.3f)" % _rig.zoom.x)
	_next_step(tick)
	for doll: StickmanPuppet in _dolls:
		_despawn(doll)
	_dolls.clear()
	_despawn(_stickmen[1])
	_despawn(_stickmen[2])
	# Este aun esta en el arbol hasta el final del frame: tampoco debe contar.
	_stickmen[3].queue_free()
	_stickmen.resize(1)


func _step_alone(tick: int, t: int) -> void:
	if t == 1:
		metrics["alone_tracked_after_despawn"] = _rig.get_tracked_count()
		if _rig.get_tracked_count() != 1:
			_fail("ALONE: un tick despues de desaparecer 7 cuentan %d" % _rig.get_tracked_count())
	if t < SETTLE_TICKS:
		return
	var framing: CameraFraming = CameraFraming.new()
	var from_view_center: Vector2 = _stickmen[0].get_center() - _get_drawn_rect().get_center()
	# La vista se centra en la caja con margenes, que por arriba es mas grande que por abajo.
	var expected: Vector2 = Vector2(0.0, (framing.margin_top - framing.margin_bottom) * 0.5)
	metrics["alone_zoom"] = snappedf(_rig.zoom.x, 0.0001)
	metrics["alone_player_from_view_center"] = str(from_view_center.snappedf(0.1))
	if absf(_rig.zoom.x - CameraRig.ZOOM_MAX) > ZOOM_TOLERANCE:
		_fail("ALONE: zoom %.3f con un jugador solo" % _rig.zoom.x)
	if from_view_center.length() > ALONE_MAX_OFFSET:
		_fail("ALONE: el jugador esta a %.1f px del centro" % from_view_center.length())
	if from_view_center.distance_to(expected) > POSITION_TOLERANCE:
		_fail(
			"ALONE: jugador en %s respecto al centro, se esperaba %s" % [from_view_center, expected]
		)
	_next_step(tick)
	_teleport_from = _rig.position
	_stickmen[0].teleport(TELEPORT)


func _step_teleport(tick: int, t: int) -> void:
	_teleport_max_step = maxf(_teleport_max_step, _move)
	_teleport_max_x = maxf(_teleport_max_x, _rig.position.x)
	if _move >= TELEPORT_SETTLED_STEP:
		_teleport_last_fast = t
	if t < TELEPORT_TICKS:
		return
	var travel: float = _rig.position.x - _teleport_from.x
	var overshoot: float = _teleport_max_x - _rig.position.x
	metrics["teleport_camera_travel_px"] = snappedf(travel, 0.1)
	metrics["teleport_max_step_px"] = snappedf(_teleport_max_step, 0.01)
	metrics["teleport_settle_tick"] = _teleport_last_fast
	metrics["teleport_overshoot_px"] = snappedf(overshoot, 0.01)
	if absf(travel - TELEPORT.x) > 30.0:
		_fail("TELEPORT: la camara recorrio %.0f px tras un salto de %.0f" % [travel, TELEPORT.x])
	if _teleport_max_step > TELEPORT_MAX_STEP:
		_fail("TELEPORT: la camara se movio %.1f px en un tick" % _teleport_max_step)
	if _teleport_last_fast > TELEPORT_SETTLE_TICKS:
		_fail("TELEPORT: en el tick %d aun se mueve a 1 px/tick o mas" % _teleport_last_fast)
	if overshoot > TELEPORT_MAX_OVERSHOOT:
		_fail("TELEPORT: la camara se pasa %.1f px" % overshoot)
	_next_step(tick)
	_reference_center = _rig.position
	_reference_zoom = _rig.zoom.x
	_reference_hip = _stickmen[0].get_center()
	_despawn(_stickmen[0])
	_stickmen.clear()
	_add_doll(_reference_hip + DOLL_AWAY, COLORS[0])


func _step_doll(tick: int, t: int) -> void:
	var half_view: Vector2 = _screen / CameraRig.ZOOM_MAX * 0.5
	if t == DOLL_BACK_TICK:
		var away: float = _rig.position.distance_to(_reference_center)
		metrics["doll_camera_followed_px"] = snappedf(away, 0.1)
		if absf(away - DOLL_AWAY.length()) > POSITION_TOLERANCE:
			_fail("DOLL: la camara siguio %.0f px a un titere a %.0f" % [away, DOLL_AWAY.length()])
		_move_doll(_dolls[0], _reference_hip)
	elif t == DOLL_EDGE_TICK:
		var error: float = _rig.position.distance_to(_reference_center)
		metrics["doll_vs_stickman_center_px"] = snappedf(error, 0.001)
		metrics["doll_vs_stickman_zoom"] = snappedf(absf(_rig.zoom.x - _reference_zoom), 0.00001)
		if error > POSITION_TOLERANCE or absf(_rig.zoom.x - _reference_zoom) > 0.005:
			_fail("DOLL: el titere no se encuadra como el stickman (%.2f px)" % error)
		_move_doll(_dolls[0], DOLL_EDGE)
	elif t == DOLL_OUT_TICK:
		# Pegado al borde manda el limite: la vista llega hasta el y el jugador queda descentrado.
		var expected: Vector2 = _rig.get_limits().end - half_view
		var error: float = _rig.position.distance_to(expected)
		metrics["edge_view_center"] = str(_rig.position.snappedf(0.1))
		metrics["edge_expected_center"] = str(expected.snappedf(0.1))
		metrics["edge_player_from_view_center"] = str((DOLL_EDGE - _rig.position).snappedf(0.1))
		metrics["edge_player_margin_px"] = snappedf(_get_min_margin(), 0.1)
		if error > POSITION_TOLERANCE:
			_fail(
				"DOLL: junto al borde el centro es %s, se esperaba %s" % [_rig.position, expected]
			)
		if _get_min_margin() < VIEW_MARGIN:
			_fail("DOLL: junto al borde el jugador queda a %.0f px del borde" % _get_min_margin())
		_move_doll(_dolls[0], DOLL_OUT)
	elif t == DOLL_OUT_TICK + 1:
		metrics["out_of_limits_tracked"] = _rig.get_tracked_count()
		if _rig.get_tracked_count() != 0:
			_fail("DOLL: un jugador fuera de los limites sigue contando")
	elif t == DOLL_END_TICK:
		var expected: Vector2 = _level.get_camera_rect().get_center()
		metrics["nobody_view_center"] = str(_rig.position.snappedf(0.1))
		metrics["nobody_zoom"] = snappedf(_rig.zoom.x, 0.0001)
		if _rig.position.distance_to(expected) > POSITION_TOLERANCE:
			_fail("DOLL: sin jugadores el centro es %s, no %s" % [_rig.position, expected])
		if absf(_rig.zoom.x - CameraRig.ZOOM_MAX) > 0.005:
			_fail("DOLL: sin jugadores el zoom es %.3f" % _rig.zoom.x)
		_next_step(tick)
		_rig.set_limits(FAR_LIMITS)
		_move_doll(_dolls[0], -FAR_APART)
		_add_doll(FAR_APART, COLORS[1])


## Tres casos de FAR_CASE_TICKS cada uno, con dos titeres: a 3000 px, a 5000 px (no caben a 0.45
## en ninguna pantalla) y esos mismos corridos hasta que el punto medio se sale de los limites.
func _step_far(tick: int, t: int) -> void:
	var part: int = floori(float(t - 1) / FAR_CASE_TICKS)
	var part_t: int = t - part * FAR_CASE_TICKS
	if part_t > FAR_CASE_TICKS - QUIET_TICKS:
		_jitter = maxf(_jitter, _move)
		_far_zoom_low = minf(_far_zoom_low, _rig.zoom.x)
		_far_zoom_high = maxf(_far_zoom_high, _rig.zoom.x)
	if part_t < FAR_CASE_TICKS:
		return
	var framing: CameraFraming = CameraFraming.new()
	var apart: Vector2 = FAR_APART if part == 0 else FAR_WIDE_APART
	var midpoint: Vector2 = FAR_SHIFT if part == 2 else Vector2.ZERO
	var box: Rect2 = framing.box_of(PackedVector2Array([midpoint - apart, midpoint + apart]))
	# A 3000 px el zoom depende de la pantalla: 0.45 en 16:9 (no caben), algo mas en la pantalla
	# cuadrada de las corridas sin ventana (si caben). A 5000 px, 0.45 en las dos.
	var expected_zoom: float = clampf(
		CameraFraming.fit_zoom(box.size, _screen),
		CameraRig.ZOOM_MIN,
		CameraRig.ZOOM_MAX,
	)
	var half_view: Vector2 = _screen / expected_zoom * 0.5
	var expected: Vector2 = Vector2(minf(midpoint.x, FAR_LIMITS.end.x - half_view.x), midpoint.y)
	var label: String = "far%d" % part
	metrics[label + "_apart_px"] = 2.0 * apart.length()
	metrics[label + "_expected_zoom"] = snappedf(expected_zoom, 0.00001)
	metrics[label + "_zoom_min"] = snappedf(_far_zoom_low, 0.00001)
	metrics[label + "_zoom_max"] = snappedf(_far_zoom_high, 0.00001)
	metrics[label + "_view_center"] = str(_rig.position.snappedf(0.1))
	metrics[label + "_expected_center"] = str(expected.snappedf(0.1))
	metrics[label + "_center_error_px"] = snappedf(_rig.position.distance_to(expected), 0.1)
	metrics[label + "_jitter_px_tick"] = snappedf(_jitter, 0.001)
	if part > 0 and expected_zoom != CameraRig.ZOOM_MIN:
		_fail(
			"FAR %d: a %.0f px caben en pantalla (la prueba no prueba nada)" % [part, 2.0 * apart.y]
		)
	if (
		absf(_far_zoom_low - expected_zoom) > FAR_ZOOM_TOLERANCE
		or absf(_far_zoom_high - expected_zoom) > FAR_ZOOM_TOLERANCE
	):
		_fail(
			"FAR %d: el zoom va de %.4f a %.4f, no %.4f"
			% [part, _far_zoom_low, _far_zoom_high, expected_zoom]
		)
	if _rig.position.distance_to(expected) > FAR_CENTER_TOLERANCE:
		_fail("FAR %d: el centro %s no es el punto medio %s" % [part, _rig.position, expected])
	if part == 2 and absf(_rig.position.x - expected.x) > POSITION_TOLERANCE:
		_fail("FAR 2: la vista no llega justo al limite (x %.1f)" % _rig.position.x)
	if _jitter >= JITTER_MAX:
		_fail("FAR %d: la camara tiembla %.2f px/tick ya asentada" % [part, _jitter])
	_jitter = 0.0
	_far_zoom_low = INF
	_far_zoom_high = -INF
	if part == 0:
		_move_doll(_dolls[0], -FAR_WIDE_APART)
		_move_doll(_dolls[1], FAR_WIDE_APART)
	elif part == 1:
		_move_doll(_dolls[0], FAR_SHIFT - FAR_WIDE_APART)
		_move_doll(_dolls[1], FAR_SHIFT + FAR_WIDE_APART)
	else:
		_next_step(tick)
		_start_shake(1.0)


func _start_shake(intensity: float) -> void:
	_rig.set_shake_seed(seed_value)
	_rig.shake_intensity = intensity
	_shake_position = _rig.position
	_shake_global_position = _rig.global_position
	_shake_zoom = _rig.zoom
	_rig.add_trauma(1.0)


## Cuatro sacudidas de trauma 1.0, una cada SHAKE_SLOT_TICKS: dos iguales en modo grupo, una con
## intensidad 0 y una en modo fijo.
func _step_shake(tick: int, t: int) -> void:
	var slot: int = floori(float(t - 1) / SHAKE_SLOT_TICKS)
	var slot_t: int = t - slot * SHAKE_SLOT_TICKS
	var shake_px: Vector2 = _rig.get_shake_offset_px()
	var drawn_px: float = _rig.offset.length() * _rig.zoom.x
	_shake_mismatch = maxf(_shake_mismatch, (_rig.offset * _rig.zoom.x).distance_to(shake_px))
	if drawn_px > _rig.get_shake().max_offset + 0.001:
		_shake_over_max += 1
	if slot_t >= _shake_ticks and (_rig.offset != Vector2.ZERO or _rig.get_trauma() != 0.0):
		_shake_late += 1
	if slot < 2:
		_shake_peak = maxf(_shake_peak, drawn_px)
		_shake_drift = maxf(_shake_drift, _rig.position.distance_to(_shake_position))
		if slot_t <= _shake_ticks and slot == 0:
			_shake_run_a.append(shake_px)
		elif slot_t <= _shake_ticks:
			_shake_run_b.append(shake_px)
	elif slot == 2:
		if _rig.offset != Vector2.ZERO:
			_shake_muted_moves += 1
	else:
		_shake_fixed_peak = maxf(_shake_fixed_peak, drawn_px)
		var moved: bool = (
			_rig.position != _shake_position
			or _rig.global_position != _shake_global_position or _rig.zoom != _shake_zoom
		)
		if moved:
			_shake_fixed_moves += 1
	if slot_t < SHAKE_SLOT_TICKS:
		return
	if slot == 0:
		_start_shake(1.0)
	elif slot == 1:
		_start_shake(0.0)
	elif slot == 2:
		_rig.group_enabled = false
		_start_shake(1.0)
	else:
		_report_shake()
		_next_step(tick)
		_start_match()


func _report_shake() -> void:
	var checksum: float = 0.0
	for offset_px: Vector2 in _shake_run_a:
		checksum += absf(offset_px.x) + absf(offset_px.y)
	metrics["shake_max_px"] = _rig.get_shake().max_offset
	metrics["shake_decay_ticks"] = _shake_ticks
	metrics["shake_peak_px"] = snappedf(_shake_peak, 0.01)
	metrics["shake_fixed_mode_peak_px"] = snappedf(_shake_fixed_peak, 0.01)
	metrics["shake_checksum"] = snappedf(checksum, 0.001)
	metrics["shake_group_position_drift_px"] = snappedf(_shake_drift, 0.0001)
	metrics["shake_same_seed_same_shake"] = _shake_run_a == _shake_run_b
	if _shake_over_max > 0:
		_fail("SHAKE: %d ticks por encima del maximo" % _shake_over_max)
	if _shake_late > 0:
		_fail("SHAKE: %d ticks con sacudida pasado su tiempo" % _shake_late)
	if _shake_peak < SHAKE_MIN_PEAK or _shake_fixed_peak < SHAKE_MIN_PEAK:
		_fail("SHAKE: no se nota (pico %.2f y %.2f px)" % [_shake_peak, _shake_fixed_peak])
	if _shake_mismatch > 0.001:
		_fail("SHAKE: offset no es la sacudida / zoom (%.4f px)" % _shake_mismatch)
	if _shake_run_a.size() != _shake_ticks or _shake_run_a != _shake_run_b:
		_fail("SHAKE: la misma semilla no da la misma sacudida")
	if _shake_muted_moves > 0:
		_fail("SHAKE: con intensidad 0 hay offset en %d ticks" % _shake_muted_moves)
	if _shake_drift > SHAKE_GROUP_DRIFT:
		_fail("SHAKE: la posicion de la camara cambio %.3f px (modo grupo)" % _shake_drift)
	if _shake_fixed_moves > 0:
		_fail("SHAKE: la camara fija se movio en %d ticks" % _shake_fixed_moves)


## Deja el mundo vacio y arranca la partida rapida local, con el modo grupo siguiendo a la fase.
func _start_match() -> void:
	for doll: StickmanPuppet in _dolls:
		_despawn(doll)
	_dolls.clear()
	_despawn(_level)
	_level = null
	_rig.shake_intensity = 1.0
	_rig.auto_group = true
	_main.enable_quick()
	_main.start_local_game()


func _step_match(t: int) -> void:
	var phase: int = MatchState.phase
	if _rig.group_enabled != CameraRig.wants_group(phase):
		_match_mismatches += 1
	if phase == MatchState.Phase.COUNTDOWN and _rig.group_enabled:
		_match_group_in_countdown = true
	if _match_play_start < 0:
		if phase == MatchState.Phase.PLAYING and _main.get_player() != null:
			_match_play_start = t
		elif t > MATCH_START_WAIT_TICKS:
			_fail("MATCH: la ronda no empezo (fase %s)" % MatchState.get_phase_name())
			_finish()
		return
	if _match_left_at < 0:
		if t < _match_play_start + MATCH_PLAY_TICKS:
			return
		var level: Level = _main.get_level()
		var margin: float = _margin_in(_main.get_player().get_center(), _get_drawn_rect())
		_match_camera_rect = level.get_camera_rect()
		metrics["match_player_margin_px"] = snappedf(margin, 0.1)
		metrics["match_zoom"] = snappedf(_rig.zoom.x, 0.0001)
		if margin < VIEW_MARGIN:
			_fail("MATCH: el jugador esta a %.0f px del borde" % margin)
		if _rig.get_limits() != level.blast_rect.grow(CameraRig.LIMIT_MARGIN):
			_fail("MATCH: los limites %s no son los del nivel" % _rig.get_limits())
		_match_left_at = t
		_main.leave_to_menu()
		return
	if phase != MatchState.Phase.LOBBY:
		if t > _match_left_at + MATCH_LOBBY_WAIT_TICKS:
			_fail("MATCH: no se volvio al lobby (fase %s)" % MatchState.get_phase_name())
			_finish()
		return
	var fit: float = minf(
		_screen.x / _match_camera_rect.size.x,
		_screen.y / _match_camera_rect.size.y,
	)
	var fixed_again: bool = (
		not _rig.group_enabled and _rig.position == _match_camera_rect.get_center()
		and _rig.zoom == Vector2(fit, fit) and _rig.offset == Vector2.ZERO
	)
	metrics["match_group_in_countdown"] = _match_group_in_countdown
	metrics["match_phase_mismatch_ticks"] = _match_mismatches
	metrics["match_fixed_frame_in_lobby"] = fixed_again
	if not _match_group_in_countdown:
		_fail("MATCH: el modo grupo no se encendio en la cuenta atras")
	if _match_mismatches > 0:
		_fail("MATCH: %d ticks con el modo grupo distinto del que pide la fase" % _match_mismatches)
	if not fixed_again:
		_fail(
			"MATCH: en el lobby la camara no vuelve al encuadre fijo (pos %s, zoom %s)"
			% [_rig.position, _rig.zoom]
		)
	_finish()


func _finish() -> void:
	_step = Step.DONE
	metrics["zoom_min_seen"] = snappedf(_zoom_low, 0.00001)
	metrics["zoom_max_seen"] = snappedf(_zoom_high, 0.00001)
	metrics["view_math_error_px"] = snappedf(_view_error, 0.0001)
	metrics["view_outside_limits_ticks"] = _limit_breaks
	metrics["world_transform_changes"] = _world_moves
	if _zoom_low < CameraRig.ZOOM_MIN - 0.00001 or _zoom_high > CameraRig.ZOOM_MAX + 0.00001:
		_fail("el zoom del modo grupo salio de rango: %.4f a %.4f" % [_zoom_low, _zoom_high])
	if _view_error > 0.5:
		_fail("lo que se dibuja no es lo que dice get_view_rect (%.2f px)" % _view_error)
	if _limit_breaks > 0:
		_fail("la vista salio de los limites en %d ticks" % _limit_breaks)
	if _world_moves > 0:
		_fail("World o uno de sus hijos cambio de transform (%d veces)" % _world_moves)
	finish(_problems.is_empty(), "; ".join(_problems))
