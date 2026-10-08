extends Scenario
## Recorre todos los niveles de LevelLoader, uno detras de otro y cargados por el propio LevelLoader.
## En cada nivel:
##   1 carga        queda un solo "Level" bajo World/LevelSlot, tarda poco y validate() no dice nada
##   2 de pie       4 stickmen en los 4 puntos de aparicion: de pie y derechos a los 240 ticks
##   3 recorrido    un stickman sale del punto 0 y pisa cada plataforma del nivel (30 ticks de pie
##                  en cada una) solo con correr, saltar, salto aereo y bajar (abajo + salto)
##   4 caida        corriendo hacia fuera desde la pieza mas a la izquierda y la mas a la derecha,
##                  el stickman sale de la zona de muerte: debajo no hay nada escondido
## Al final el mundo queda vacio y sin nodos huerfanos.
##
## El recorrido sigue una ruta escrita a mano por nivel (que plataforma va despues de cual); como
## llegar a cada una lo decide un piloto generico que solo mira la geometria: va hacia el tramo
## pisable mas cercano, salta al llegar al borde o al tener cerca una plataforma mas alta, usa el
## salto aereo si en lo alto del salto aun no esta por encima, y baja con abajo + salto.
##
## Semillas 1-3: todo, con el punto de aparicion movido unos pixeles. Semilla 10 + N: solo el nivel
## N, hasta quedar de pie, con las trampas previstas y las apariciones dibujadas (para la captura).

enum Phase {
	STAND,
	TRAVERSE,
	RUNOFF,
	CLOSING,
}

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const VISUAL_SEED_BASE: int = 10
const SPAWN_JITTER: float = 6.0
const STAND_TICKS: int = 240
const STAND_ON_TARGET_TICKS: int = 30
const LEG_TIMEOUT_TICKS: int = 720
const RUNOFF_SETTLE_TICKS: int = 60
const RUNOFF_TICKS: int = 600
const RUNOFF_INSET: float = 40.0
const CLOSING_TICKS: int = 6
const SPAWN_HEIGHT: float = 70.0

const MAX_HEIGHT_ERROR: float = 5.0
const MAX_CHEST_TILT: float = 0.15
const PEAK_SEPARATION: float = 6.0
const MAX_LOAD_MS: float = 50.0

# --- Piloto del recorrido ---
## Una pieza es "donde estoy de pie" si su parte de arriba coincide con el suelo que nota el stickman.
const SUPPORT_TOLERANCE_Y: float = 8.0
const SUPPORT_TOLERANCE_X: float = 14.0
## Un solido a menos de esta altura sobre una superficie tapa ese tramo: ahi no cabe nadie de pie.
const BLOCKING_HEIGHT: float = 130.0
const BLOCKING_MARGIN: float = 12.0
## Se apunta a un punto algo metido en el tramo, no a su borde.
const AIM_MARGIN: float = 60.0
const AIM_TOLERANCE: float = 12.0
const LEVEL_DIFFERENCE: float = 20.0
const EDGE_JUMP_DISTANCE: float = 30.0
## Un hueco hasta esta anchura hacia algo mas bajo se cruza sin saltar.
const WALK_OFF_GAP: float = 40.0
const JUMP_CLEARANCE: float = 30.0
const MIN_JUMP_REACH: float = 60.0
const MAX_JUMP_REACH: float = 220.0
const TAP_COOLDOWN_TICKS: int = 12
const AIR_JUMP_MAX_RISING_SPEED: float = 60.0
const AIR_JUMP_DEPTH: float = 16.0
const STUCK_SPEED: float = 40.0
const STUCK_TICKS: int = 30

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _loader: LevelLoader = null
var _slot: Node = null
var _players: Node = null
var _level_ids: Array[int] = []
var _level_index: int = -1
var _level: Level = null
var _pieces: Array[Level.Piece] = []
var _phase: Phase = Phase.STAND
var _phase_tick: int = 0
var _stickmen: Array[Stickman] = []
var _inputs: Array[PlayerInput] = []
var _lives: int = 0
var _orphans_at_start: int = 0
var _problems: PackedStringArray = PackedStringArray()
var _report: Dictionary = { }
var _invalid: bool = false
var _stand_separation: float = 0.0
var _max_separation: float = 0.0
var _stand_ok_tick: int = -1
var _total_load_ms: float = 0.0
# Recorrido.
var _route: PackedStringArray = PackedStringArray()
var _leg: int = 0
var _leg_tick: int = 0
var _stood_ticks: int = 0
var _leg_log: PackedStringArray = PackedStringArray()
## Lo que ha hecho el stickman en el tramo actual: una letra por salto (s), salto aereo (a) o bajada (b).
var _leg_moves: String = ""
var _slowest_leg: int = 0
var _visited: Dictionary[String, bool] = { }
var _ground_jumps: int = 0
var _air_jumps: int = 0
var _drops: int = 0
var _air_jump_used: bool = false
var _release_jump: bool = false
var _tap_cooldown: int = 0
var _stuck_ticks: int = 0
# Caida por los lados: tick en que cada stickman salio de la zona de muerte (-1 = aun dentro).
var _out_ticks: Array[int] = [-1, -1]


func max_ticks() -> int:
	if _is_visual_seed():
		return STAND_TICKS + 60
	var total: int = CLOSING_TICKS + 60
	for level_id: int in LevelLoader.get_level_count():
		total += STAND_TICKS + RUNOFF_SETTLE_TICKS + RUNOFF_TICKS + 4
		total += get_route(level_id).size() * LEG_TIMEOUT_TICKS
	return total


func setup() -> void:
	var main: Main = get_tree().current_scene as Main
	_loader = main.get_level_loader()
	_slot = get_world_slot("LevelSlot")
	_players = get_world_slot("Players")
	_rng.seed = seed_value
	_orphans_at_start = _count_orphans()
	if _is_visual_seed():
		_level_ids = [seed_value - VISUAL_SEED_BASE]
	else:
		for level_id: int in LevelLoader.get_level_count():
			_level_ids.append(level_id)
	if not LevelLoader.has_level(_level_ids[0]):
		finish(false, "la semilla %d pide un nivel que no existe" % seed_value)
		return
	_next_level()


func step(_tick: int) -> void:
	if is_done():
		return
	_phase_tick += 1
	for input: PlayerInput in _inputs:
		input.end_tick()
	if _release_jump:
		_inputs[0].set_held(&"jump", false)
		_release_jump = false
	for stickman: Stickman in _stickmen:
		if stickman != null:
			_invalid = _invalid or stickman.has_invalid_state()
			_max_separation = maxf(_max_separation, stickman.get_max_joint_separation())
	match _phase:
		Phase.STAND:
			_step_stand()
		Phase.TRAVERSE:
			_step_traverse()
		Phase.RUNOFF:
			_step_runoff()
		Phase.CLOSING:
			_step_closing()


## Orden en que el recorrido pisa las plataformas de un nivel (nombres de los cuerpos de su escena).
## La primera es la del punto de aparicion 0 y la ultima vuelve a ser esa: un paseo cerrado que pisa
## todas las plataformas demuestra que desde cualquiera se llega a cualquier otra, y por tanto desde
## cualquier punto de aparicion. Entre todas las rutas hay subidas de un salto, huecos, escalones
## solidos y bajadas a traves de plataformas.
static func get_route(level_id: int) -> PackedStringArray:
	match level_id:
		LevelLoader.LEVEL_TEST:
			return PackedStringArray(
				["PlatformLeft", "Floor", "PlatformRight", "Floor", "PlatformLeft"]
			)
		LevelLoader.LEVEL_01:
			return PackedStringArray(
				["PlatformLeft", "PlatformTop", "PlatformRight", "Floor", "PlatformLeft"]
			)
		LevelLoader.LEVEL_02:
			return PackedStringArray(
				[
					"UpperLeft",
					"IslandLeft",
					"Bridge",
					"IslandRight",
					"UpperRight",
					"IslandRight",
					"Bridge",
					"IslandLeft",
					"UpperLeft",
				]
			)
		LevelLoader.LEVEL_03:
			return PackedStringArray(
				[
					"Base",
					"Platform1",
					"Platform2Left",
					"WallLeft",
					"Platform2Left",
					"Platform3",
					"Platform4",
					"Platform3",
					"Platform2Right",
					"WallRight",
					"Base",
				]
			)
		LevelLoader.LEVEL_04:
			return PackedStringArray(
				[
					"Bridge",
					"EndLeft",
					"Bridge",
					"BlockLeft",
					"PlatformLeft",
					"Step1",
					"Step2",
					"PlatformRight",
					"Bridge",
					"BlockRight",
					"EndRight",
					"Bridge",
				]
			)
		LevelLoader.LEVEL_05:
			return PackedStringArray(
				[
					"IslandA",
					"IslandB",
					"IslandE",
					"PlatformF",
					"IslandC",
					"IslandD",
					"IslandC",
					"IslandB",
					"IslandA",
				]
			)
	return PackedStringArray()

# --- Carga ---


func _next_level() -> void:
	_free_stickmen()
	_level_index += 1
	if _level_index >= _level_ids.size():
		_loader.unload_level()
		_enter(Phase.CLOSING)
		return
	var level_id: int = _level_ids[_level_index]
	var loaded: bool = _loader.load_level(level_id)
	_level = _loader.get_level()
	_report = { }
	_stand_separation = 0.0
	_max_separation = 0.0
	_stand_ok_tick = -1
	if not loaded or _level == null:
		_fail("no se pudo cargar")
		_next_level()
		return
	_level.debug_draw_markers = _is_visual_seed()
	_pieces = _level.get_pieces()
	var load_ms: float = _loader.get_last_load_ms()
	_total_load_ms += load_ms
	_report["name"] = _level.display_name
	_report["load_ms"] = snappedf(load_ms, 0.01)
	_report["pieces"] = _pieces.size()
	_report["bounds"] = str(_level.get_bounds())
	_report["blast_rect"] = str(_level.blast_rect)
	if _slot.get_child_count() != 1 or _slot.get_child(0) != _level or _level.name != &"Level":
		_fail("tras cargar hay %d nodos en LevelSlot" % _slot.get_child_count())
	if _loader.get_level_id() != level_id:
		_fail("el cargador dice que el nivel es el %d" % _loader.get_level_id())
	if load_ms > MAX_LOAD_MS:
		_fail("cargar tardo %.1f ms (max %.0f)" % [load_ms, MAX_LOAD_MS])
	var level_problems: PackedStringArray = _level.validate()
	_report["validate_problems"] = Array(level_problems)
	if not level_problems.is_empty():
		_fail("no es valido: %s" % ", ".join(level_problems))
	for point: SpawnPoint in _level.get_spawn_points():
		_spawn(point.global_position + Vector2(_jitter(), 0.0), point.index, false)
	_enter(Phase.STAND)

# --- De pie en los 4 puntos de aparicion ---


func _step_stand() -> void:
	for stickman: Stickman in _stickmen:
		_stand_separation = maxf(_stand_separation, stickman.get_max_joint_separation())
	var standing: int = 0
	for stickman: Stickman in _stickmen:
		if _get_stand_problem(stickman).is_empty():
			standing += 1
	if _stand_ok_tick < 0 and standing == _stickmen.size():
		_stand_ok_tick = _phase_tick
	if _phase_tick < STAND_TICKS:
		return
	var height_error: float = 0.0
	var chest_tilt: float = 0.0
	for index: int in _stickmen.size():
		var stickman: Stickman = _stickmen[index]
		var problem: String = _get_stand_problem(stickman)
		if not problem.is_empty():
			_fail("el del punto %d %s a los %d ticks" % [index, problem, STAND_TICKS])
		if stickman.is_grounded():
			height_error = maxf(
				height_error,
				absf(stickman.get_ground_distance() - CONFIG.stand_height),
			)
		chest_tilt = maxf(chest_tilt, _get_chest_tilt(stickman))
	_report["stand_all_ok_tick"] = _stand_ok_tick
	_report["stand_height_error_px"] = snappedf(height_error, 0.01)
	_report["stand_chest_tilt_rad"] = snappedf(chest_tilt, 0.001)
	_report["stand_joint_separation_px"] = snappedf(_stand_separation, 0.01)
	if _stickmen.size() != Level.SPAWN_POINT_COUNT:
		_fail("aparecieron %d stickmen" % _stickmen.size())
	if _stand_separation > PEAK_SEPARATION:
		_fail("pico de separacion %.2f px al aparecer" % _stand_separation)
	if _is_visual_seed():
		_close_level()
		_finish_run()
		return
	_begin_traverse()


## Por que un stickman no esta "de pie y derecho"; "" si lo esta.
func _get_stand_problem(stickman: Stickman) -> String:
	if not stickman.is_grounded():
		return "no esta en el suelo"
	var height_error: float = absf(stickman.get_ground_distance() - CONFIG.stand_height)
	if height_error > MAX_HEIGHT_ERROR:
		return "tiene la cadera a %.1f px de su altura" % height_error
	var tilt: float = _get_chest_tilt(stickman)
	if tilt > MAX_CHEST_TILT:
		return "tiene el pecho inclinado %.2f rad" % tilt
	var center: Vector2 = stickman.get_center()
	for piece: Level.Piece in _pieces:
		if piece.rect.has_point(center):
			return "tiene la cadera dentro de '%s'" % piece.label
	return ""


func _get_chest_tilt(stickman: Stickman) -> float:
	return absf(angle_difference(0.0, stickman.segments[Segment.Id.CHEST].global_rotation))

# --- Recorrido por todas las plataformas ---


func _begin_traverse() -> void:
	_free_stickmen()
	_route = get_route(_level_ids[_level_index])
	_leg = 0
	_leg_tick = 0
	_stood_ticks = 0
	_leg_log.clear()
	_leg_moves = ""
	_slowest_leg = 0
	_visited.clear()
	_ground_jumps = 0
	_air_jumps = 0
	_drops = 0
	_air_jump_used = false
	_release_jump = false
	_tap_cooldown = 0
	_stuck_ticks = 0
	for label: String in _route:
		if _find_piece(label) < 0:
			_fail("la ruta nombra '%s', que no existe" % label)
			_begin_runoff()
			return
	var start: Vector2 = _level.get_spawn_points()[0].global_position
	var stickman: Stickman = _spawn(start + Vector2(_jitter(), 0.0), 0, true)
	stickman.jumped.connect(_on_jumped)
	stickman.dropped.connect(_on_dropped)
	_enter(Phase.TRAVERSE)


func _step_traverse() -> void:
	var stickman: Stickman = _stickmen[0]
	_leg_tick += 1
	_drive(stickman, _inputs[0], _find_piece(_route[_leg]))
	if not _level.blast_rect.has_point(stickman.get_center()):
		_fail("el recorrido se salio del nivel yendo a '%s'" % _route[_leg])
		_end_traverse()
		return
	if _stood_ticks >= STAND_ON_TARGET_TICKS:
		_visited[_route[_leg]] = true
		# Nombre:ticks, y con que se llego: s = saltos desde el suelo, a = saltos aereos, b = bajadas.
		_leg_log.append("%s:%d:%s" % [_route[_leg], _leg_tick, _leg_moves])
		_leg_moves = ""
		_slowest_leg = maxi(_slowest_leg, _leg_tick)
		_leg += 1
		_leg_tick = 0
		_stood_ticks = 0
		_stuck_ticks = 0
		if _leg >= _route.size():
			_end_traverse()
		return
	if _leg_tick > LEG_TIMEOUT_TICKS:
		var from: String = "el punto de aparicion 0" if _leg == 0 else "'%s'" % _route[_leg - 1]
		_fail(
			"no llego a '%s' desde %s en %d ticks (cadera en %s)"
			% [_route[_leg], from, LEG_TIMEOUT_TICKS, stickman.get_center().round()]
		)
		_end_traverse()


func _end_traverse() -> void:
	var missing: PackedStringArray = PackedStringArray()
	var has_oneway: bool = false
	for piece: Level.Piece in _pieces:
		has_oneway = has_oneway or piece.oneway
		if not _visited.has(piece.label):
			missing.append(piece.label)
	_report["route_legs"] = _route.size()
	_report["route_ticks"] = " ".join(_leg_log)
	_report["slowest_leg_ticks"] = _slowest_leg
	_report["platforms_visited"] = _visited.size()
	_report["ground_jumps"] = _ground_jumps
	_report["air_jumps"] = _air_jumps
	_report["drops"] = _drops
	# Cambios de estado de plataformas atravesables (cada uno, 11 llamadas al motor) en el recorrido.
	if not _stickmen.is_empty() and _stickmen[0] != null:
		_report["oneway_toggles"] = _stickmen[0].get_oneway_toggle_count()
	if not missing.is_empty():
		_fail("plataformas sin pisar: %s" % ", ".join(missing))
	if _route.is_empty() or _route[0] != _route[_route.size() - 1]:
		_fail("la ruta no vuelve a la plataforma de la que sale")
	if has_oneway and _drops == 0:
		_fail("el recorrido no bajo a traves de ninguna plataforma")
	_begin_runoff()


## Un tick del piloto: lleva al stickman hacia la pieza `target_index` y cuenta los ticks que lleva
## de pie sobre ella.
func _drive(stickman: Stickman, input: PlayerInput, target_index: int) -> void:
	var target: Level.Piece = _pieces[target_index]
	var hip: Vector2 = stickman.get_center()
	var velocity: Vector2 = stickman.get_velocity()
	var grounded: bool = stickman.is_grounded()
	var support: int = _find_support(stickman) if grounded else -1
	var span: Vector2 = _get_standable_span(target_index, hip.x)
	var margin: float = minf(AIM_MARGIN, maxf((span.y - span.x) * 0.5 - 10.0, 0.0))
	var aim: float = clampf(hip.x, span.x + margin, span.y - margin)
	var offset: float = aim - hip.x
	var top: float = target.rect.position.y
	input.move = Vector2.ZERO
	if _tap_cooldown > 0:
		_tap_cooldown -= 1
	if grounded:
		_air_jump_used = false

	if support == target_index:
		_stood_ticks += 1
		input.move.x = _steer(offset, velocity.x, true)
		return
	_stood_ticks = 0

	if not grounded:
		input.move.x = _steer(offset, velocity.x, false)
		# En lo alto del salto (o ya cayendo) con la cadera mas baja de lo que estaria de pie sobre
		# el objetivo: no llega, salto aereo. (Mirar los pies no vale: al aterrizar tocan antes de
		# que el stickman note el suelo, y saltaria otra vez.)
		var near_apex: bool = velocity.y >= -AIR_JUMP_MAX_RISING_SPEED
		var too_low: bool = hip.y + CONFIG.stand_height > top + AIR_JUMP_DEPTH
		if near_apex and too_low and not _air_jump_used:
			_tap_jump(input)
		return

	input.move.x = _steer(offset, velocity.x, true)
	if support < 0:
		return
	var base: Level.Piece = _pieces[support]
	var feet_y: float = hip.y + stickman.get_ground_distance()
	var higher: bool = top < feet_y - LEVEL_DIFFERENCE
	var lower: bool = top > feet_y + LEVEL_DIFFERENCE
	var in_span: bool = hip.x >= span.x and hip.x <= span.y
	if in_span and higher and target.oneway:
		# Justo debajo de una plataforma atravesable: saltar a traves.
		_tap_jump(input)
		return
	if in_span and lower and base.oneway and absf(offset) <= AIM_TOLERANCE:
		# Encima del objetivo, sobre una plataforma atravesable: bajar.
		input.move = Vector2.DOWN
		_tap_jump(input)
		return
	var direction: float = signf(offset)
	if direction == 0.0:
		return
	var span_gap: float = maxf(maxf(span.x - hip.x, hip.x - span.y), 0.0)
	var edge_gap: float = (
		base.rect.end.x - hip.x
		if direction > 0.0
		else hip.x
		- base \
				.rect \
				.position \
				.x
	)
	if higher and span_gap <= _get_jump_reach(feet_y - top):
		_tap_jump(input)
	elif edge_gap <= EDGE_JUMP_DISTANCE and (higher or span_gap - edge_gap > WALK_OFF_GAP):
		_tap_jump(input)
	elif absf(velocity.x) < STUCK_SPEED:
		# Empujando contra algo sin avanzar: saltarlo.
		_stuck_ticks += 1
		if _stuck_ticks >= STUCK_TICKS:
			_stuck_ticks = 0
			_tap_jump(input)
	else:
		_stuck_ticks = 0


## Entrada horizontal para llegar a `offset` px de aqui y parar alli. En el suelo, soltar ya frena;
## en el aire sin entrada se conserva la inercia, asi que se frena empujando al reves.
func _steer(offset: float, speed: float, grounded: bool) -> float:
	var acceleration: float = CONFIG.move_accel_ground if grounded else CONFIG.move_accel_air
	var stop_distance: float = speed * speed / (2.0 * acceleration)
	if grounded:
		stop_distance += absf(speed) / (2.0 * CONFIG.move_gain)
	var closing: bool = offset * speed > 0.0
	var arrived: bool = absf(offset) <= AIM_TOLERANCE
	if arrived or (closing and absf(offset) <= stop_distance + 6.0):
		if grounded or absf(speed) < STUCK_SPEED:
			return 0.0
		return -signf(speed)
	return signf(offset)


## Pulsa salto un tick (se suelta en el siguiente). No repite hasta pasado un momento: tras un salto
## el stickman sigue "en el suelo" 2 o 3 ticks.
func _tap_jump(input: PlayerInput) -> void:
	if _tap_cooldown > 0:
		return
	input.set_held(&"jump", true)
	_release_jump = true
	_tap_cooldown = TAP_COOLDOWN_TICKS


## Distancia horizontal (px) a la que hay que saltar, corriendo, para llegar a lo alto de un escalon
## de `rise` px con algo de margen cuando se alcanza su borde.
func _get_jump_reach(rise: float) -> float:
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var needed: float = rise + JUMP_CLEARANCE
	var discriminant: float = CONFIG.jump_speed * CONFIG.jump_speed - 2.0 * gravity * needed
	if discriminant <= 0.0:
		return MAX_JUMP_REACH
	var seconds: float = (CONFIG.jump_speed - sqrt(discriminant)) / gravity
	return clampf(seconds * CONFIG.run_speed + 20.0, MIN_JUMP_REACH, MAX_JUMP_REACH)


## Pieza sobre la que esta de pie el stickman, o -1.
func _find_support(stickman: Stickman) -> int:
	var hip: Vector2 = stickman.get_center()
	var ground_y: float = hip.y + stickman.get_ground_distance()
	var best: int = -1
	var best_error: float = SUPPORT_TOLERANCE_Y
	for index: int in _pieces.size():
		var rect: Rect2 = _pieces[index].rect
		if hip.x < rect.position.x - SUPPORT_TOLERANCE_X or hip.x > rect.end.x + SUPPORT_TOLERANCE_X:
			continue
		var error: float = absf(rect.position.y - ground_y)
		if error <= best_error:
			best = index
			best_error = error
	return best


## Tramo (x minima, x maxima) de la parte de arriba de una pieza donde cabe alguien de pie: se le
## quita lo que tapan los solidos que tiene encima. Si quedan varios tramos, el mas cercano a `near_x`.
func _get_standable_span(index: int, near_x: float) -> Vector2:
	var rect: Rect2 = _pieces[index].rect
	var spans: Array[Vector2] = [Vector2(rect.position.x, rect.end.x)]
	for other_index: int in _pieces.size():
		var other: Level.Piece = _pieces[other_index]
		if other_index == index or other.oneway:
			continue
		var above: bool = (
			other.rect.position.y < rect.position.y
			and other.rect.end.y > rect.position.y - BLOCKING_HEIGHT
		)
		if not above:
			continue
		var cut: Vector2 = Vector2(
			other.rect.position.x - BLOCKING_MARGIN,
			other.rect.end.x + BLOCKING_MARGIN,
		)
		var remaining: Array[Vector2] = []
		for span: Vector2 in spans:
			if cut.y <= span.x or cut.x >= span.y:
				remaining.append(span)
				continue
			if cut.x > span.x:
				remaining.append(Vector2(span.x, cut.x))
			if cut.y < span.y:
				remaining.append(Vector2(cut.y, span.y))
		spans = remaining
	var best: Vector2 = Vector2(rect.position.x, rect.end.x)
	var best_distance: float = INF
	for span: Vector2 in spans:
		var distance: float = maxf(maxf(span.x - near_x, near_x - span.y), 0.0)
		if distance < best_distance:
			best = span
			best_distance = distance
	return best


func _find_piece(label: String) -> int:
	for index: int in _pieces.size():
		if _pieces[index].label == label:
			return index
	return -1


func _on_jumped(air: bool) -> void:
	if air:
		_air_jumps += 1
		_air_jump_used = true
		_leg_moves += "a"
	else:
		_ground_jumps += 1
		_leg_moves += "s"


func _on_dropped() -> void:
	_drops += 1
	_leg_moves += "b"

# --- Caida por los dos lados ---


func _begin_runoff() -> void:
	_free_stickmen()
	_out_ticks = [-1, -1]
	var left: Level.Piece = _pieces[0]
	var right: Level.Piece = _pieces[0]
	for piece: Level.Piece in _pieces:
		var same_left: bool = is_equal_approx(piece.rect.position.x, left.rect.position.x)
		if piece.rect.position.x < left.rect.position.x \
				or (same_left and piece.rect.position.y < left.rect.position.y):
			left = piece
		var same_right: bool = is_equal_approx(piece.rect.end.x, right.rect.end.x)
		if piece.rect.end.x > right.rect.end.x \
				or (same_right and piece.rect.position.y < right.rect.position.y):
			right = piece
	var inset_left: float = minf(RUNOFF_INSET, left.rect.size.x * 0.5)
	var inset_right: float = minf(RUNOFF_INSET, right.rect.size.x * 0.5)
	_spawn(Vector2(left.rect.position.x + inset_left, left.rect.position.y - SPAWN_HEIGHT), 0, true)
	_spawn(Vector2(right.rect.end.x - inset_right, right.rect.position.y - SPAWN_HEIGHT), 1, true)
	_report["runoff_from"] = "%s / %s" % [left.label, right.label]
	_enter(Phase.RUNOFF)


func _step_runoff() -> void:
	var run_tick: int = _phase_tick - RUNOFF_SETTLE_TICKS
	for side: int in 2:
		if _out_ticks[side] >= 0:
			continue
		var stickman: Stickman = _stickmen[side]
		if run_tick == 0 and not stickman.is_grounded():
			_fail("antes de correr hacia fuera, el del lado %d no esta en el suelo" % side)
		if run_tick >= 0:
			_inputs[side].move = Vector2.LEFT if side == 0 else Vector2.RIGHT
		if not _level.blast_rect.has_point(stickman.get_center()):
			_out_ticks[side] = maxi(run_tick, 0)
			# Fuera ya no hace falta: se libera para que no siga cayendo sin fin.
			_inputs[side].move = Vector2.ZERO
			stickman.queue_free()
			_stickmen[side] = null
	var both_out: bool = _out_ticks[0] >= 0 and _out_ticks[1] >= 0
	if not both_out and run_tick < RUNOFF_TICKS:
		return
	_report["runoff_ticks_left"] = _out_ticks[0]
	_report["runoff_ticks_right"] = _out_ticks[1]
	for side: int in 2:
		if _out_ticks[side] < 0:
			_fail(
				"corriendo hacia %s no sale de la zona de muerte en %d ticks (cadera en %s)"
				% [
					"la izquierda" if side == 0 else "la derecha",
					RUNOFF_TICKS,
					_stickmen[side].get_center().round(),
				]
			)
	_close_level()
	_next_level()

# --- Cierre ---


func _close_level() -> void:
	_report["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
	if _max_separation > PEAK_SEPARATION:
		_fail("pico de separacion %.2f px" % _max_separation)
	metrics["level_%d" % _level_ids[_level_index]] = _report


func _step_closing() -> void:
	if _phase_tick < CLOSING_TICKS:
		return
	_finish_run()


func _finish_run() -> void:
	if not _is_visual_seed():
		var orphans: int = _count_orphans() - _orphans_at_start
		metrics["orphan_nodes"] = orphans
		metrics["level_slot_children"] = _slot.get_child_count()
		metrics["player_nodes"] = _players.get_child_count()
		if _slot.get_child_count() != 0 or _loader.get_level() != null:
			_problems.append("al final queda un nivel cargado")
		if _players.get_child_count() != 0:
			_problems.append("al final quedan %d stickmen" % _players.get_child_count())
		if orphans != 0:
			_problems.append("quedan %d nodos huerfanos" % orphans)
	metrics["levels"] = _level_ids.size()
	metrics["load_ms_total"] = snappedf(_total_load_ms, 0.01)
	metrics["invalid_state"] = _invalid
	if _invalid:
		_problems.append("estado no finito")
	finish(_problems.is_empty(), "; ".join(_problems))

# --- Ayudas ---


func _is_visual_seed() -> bool:
	return seed_value > VISUAL_SEED_BASE


func _enter(phase: Phase) -> void:
	_phase = phase
	_phase_tick = 0


func _jitter() -> float:
	return _rng.randf_range(-SPAWN_JITTER, SPAWN_JITTER)


func _spawn(hip_position: Vector2, player_id: int, with_input: bool) -> Stickman:
	var stickman: Stickman = spawn_stickman(CONFIG, hip_position, player_id)
	stickman.name = "P%d_L%d" % [player_id, _lives]
	_lives += 1
	if with_input:
		var input: PlayerInput = PlayerInput.new()
		stickman.input = input
		_inputs.append(input)
	_stickmen.append(stickman)
	return stickman


func _free_stickmen() -> void:
	for stickman: Stickman in _stickmen:
		if stickman != null:
			stickman.queue_free()
	_stickmen.clear()
	_inputs.clear()
	_release_jump = false


func _fail(message: String) -> void:
	var level_id: int = _level_ids[_level_index]
	_problems.append(
		"nivel %d (%s): %s" % [level_id, LevelLoader.get_level_name(level_id), message]
	)


func _count_orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
