extends Scenario
## Dos plataformas atravesables una sobre otra, en la misma columna, con la regla del stickman
## (cada plataforma se decide por separado) y la entrada del jugador. Las plataformas miden lo que
## las de los niveles (48 px de grosor) y sus partes de arriba estan a SPACINGS px: 150 (menos de
## lo que Level.validate() admite: de pie en la de abajo, la cabeza queda dentro de la de arriba),
## 180 (el minimo de validate), 220 y 300. Debajo de las dos hay un suelo solido. Para cada una:
##   drop     de pie en la de arriba, abajo + salto: la suelta, cae sobre la de abajo y queda de
##            pie y quieto en ella poco despues de lo que tarda en caer esa altura
##            (STAND_SLACK_TICKS sobre la caida libre); pico de separacion de articulaciones <= 6
##            px; no queda ningun cuerpo colgado en la de arriba: todos los centros acaban por
##            debajo de su parte de abajo (donde cabe con holgura: desde 180) como mucho
##            CLEAR_SLACK_TICKS despues de lo que tarda en caer esa altura en caida libre, y en los
##            ticks siguientes ninguno vuelve a asomar; la de arriba no vuelve a ser solida.
##            Los tiempos van contra la caida libre porque caer es lo que mas tarda: la cabeza
##            necesita 66 ticks para bajar los 150 px que la separan de la parte de abajo de una
##            plataforma de 48 px, y los pies 94 para bajar 300 px. Se anota tambien si se cumplen
##            los plazos fijos de 60 (despejar) y 120 ticks (de pie).
##   under    de pie y andando por la de abajo: la de arriba no es solida ni un tick, la cadera
##            sigue a su altura y ninguna plataforma cambia de estado (0 cambios de excepcion)
##   jump     salto recto hacia arriba desde la de abajo (con salto aereo si un salto no llega):
##            cruza la de arriba sin que nada lo frene, todo el cuerpo pasa por encima y queda de
##            pie SOBRE ella
##   launch   2 lanzamientos (ragdoll flojo) desde el suelo, hacia arriba y en angulo: cruza las
##            dos sin que ninguna lo frene, pasa entero por encima de la de arriba y cae sobre lo
##            que tenga debajo (la de arriba, la de abajo o el suelo) sin quedarse encajado: nunca
##            esta casi parado (< STILL_SPEED px/s) sin estar en el suelo
## Con las 3 semillas son 24 lanzamientos. Se anota cuantas veces cambia de estado una plataforma
## (cada cambio son 11 llamadas al motor) por segundo de juego.

signal stepped

const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const SPACINGS: Array[float] = [150.0, 180.0, 220.0, 300.0]
const THICKNESS: float = 48.0
const PLATFORM_WIDTH: float = 760.0
const LOWER_TOP: float = 0.0
const FLOOR_RECT: Rect2 = Rect2(-1700.0, 420.0, 3400.0, 48.0)
const SPAWN_HEIGHT: float = 70.0
const SETTLE_TICKS: int = 180
const DOWN_LEAD_TICKS: int = 6
const DROP_WATCH_TICKS: int = 240
const HANG_WATCH_TICKS: int = 90
const UNDER_TICKS: int = 240
const JUMP_WATCH_TICKS: int = 360
## Un salto desde el suelo sube los pies 217 px: de ahi para arriba hace falta el salto aereo.
const SINGLE_JUMP_REACH: float = 190.0
const AIR_JUMP_TICK: int = 70
const LAUNCHES: int = 2
const LAUNCH_WATCH_TICKS: int = 720
const LAUNCH_HITSTUN: float = 0.6
## Limites.
## Ticks, sobre lo que tarda la caida libre, para quedar de pie y quieto (el aterrizaje encoge el
## cuerpo y tarda en recuperarse) y para que todos los cuerpos hayan pasado la plataforma de arriba.
const STAND_SLACK_TICKS: int = 48
const CLEAR_SLACK_TICKS: int = 12
## Plazos fijos que solo se anotan (ver la cabecera).
const NOTED_STAND_TICKS: int = 120
const NOTED_CLEAR_TICKS: int = 60
## "Cabe debajo" de la plataforma de arriba: de pie en la de abajo, el centro de la cabeza queda al
## menos esto por debajo de la parte de abajo de la de arriba.
const FIT_MARGIN: float = 8.0
const PEAK_SEPARATION: float = 6.0
const STAND_TOLERANCE: float = 5.0
const STANDING_SPEED: float = 30.0
const MAX_HEIGHT_ERROR: float = 5.0
const STILL_SPEED: float = 5.0
## Un cuerpo que choca con algo al subir cambia de velocidad de golpe; la gravedad son 8 px/s por tick.
const MAX_CROSSING_JOLT: float = 60.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stickman: Stickman = null
var _input: PlayerInput = null
var _upper: StaticBody2D = null
var _lower: StaticBody2D = null
var _upper_rect: Rect2 = Rect2()
var _lower_rect: Rect2 = Rect2()
var _drops: int = 0
var _ground_jumps: int = 0
var _air_jumps: int = 0
var _toggles: int = 0
var _play_ticks: int = 0
var _under_toggles: int = 0
var _launches: int = 0
var _landings: Dictionary[String, int] = { "arriba": 0, "abajo": 0, "suelo": 0 }
var _peak_separation: float = 0.0
var _launch_peak_separation: float = 0.0
var _invalid: bool = false
var _rows: Array[Dictionary] = []
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 14400


func setup() -> void:
	frame_camera(Rect2(-1000.0, -900.0, 2000.0, 1450.0))
	add_static_box(FLOOR_RECT)
	_rng.seed = seed_value
	_run()


func step(_tick: int) -> void:
	if is_done():
		return
	if _input != null:
		_input.end_tick()
	if _stickman != null and is_instance_valid(_stickman) and _stickman.is_inside_tree():
		_invalid = _invalid or _stickman.has_invalid_state()
		_play_ticks += 1
	stepped.emit()


func _run() -> void:
	await _wait(2)
	for spacing: float in SPACINGS:
		_build(spacing)
		var row: Dictionary = { "spacing": spacing }
		await _wait(2)
		await _check_drop(spacing, row)
		await _check_under(spacing, row)
		await _check_jump(spacing, row)
		_remove_stickman()
		for index: int in LAUNCHES:
			await _check_launch(spacing, index, row)
			_remove_stickman()
		_rows.append(row)
		_upper.queue_free()
		_lower.queue_free()
		await _wait(3)
	_report()

# --- Fases ---


## De pie en la de arriba, abajo + salto: cae a la de abajo y no queda nada colgado.
func _check_drop(spacing: float, row: Dictionary) -> void:
	var where: String = "drop a %d px" % spacing
	_spawn(Vector2(_rng.randf_range(-150.0, 150.0), _upper_rect.position.y - SPAWN_HEIGHT))
	await _wait(SETTLE_TICKS)
	_expect(_is_standing_on(_upper_rect), "%s: no empieza de pie en la de arriba" % where)
	_expect(
		_stickman.is_oneway_solid(_upper) and _stickman.is_oneway_solid(_lower),
		"%s: de pie arriba, las dos plataformas deben ser solidas" % where,
	)
	var toggles_before: int = _stickman.get_oneway_toggle_count()
	_input.move = Vector2.DOWN
	await _wait(DOWN_LEAD_TICKS)
	# La altura desde la que cae el cuerpo que esta mas arriba, hasta la parte de abajo de la plataforma.
	var fall: float = _upper_rect.end.y - _get_highest_center()
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var free_fall_ticks: int = ceili(sqrt(2.0 * fall / gravity) * Engine.physics_ticks_per_second)
	var landing_ticks: int = ceili(sqrt(2.0 * spacing / gravity) * Engine.physics_ticks_per_second)
	var drops_before: int = _drops
	var jumps_before: int = _ground_jumps + _air_jumps
	_input.set_held(&"jump", true)
	var stand_tick: int = -1
	var clear_tick: int = -1
	var upper_solid_ticks: int = 0
	for tick: int in DROP_WATCH_TICKS:
		await stepped
		if tick == 0:
			_input.set_held(&"jump", false)
		if tick == DOWN_LEAD_TICKS:
			_input.move = Vector2.ZERO
		_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
		if tick > 2 and _stickman.is_oneway_solid(_upper):
			upper_solid_ticks += 1
		if clear_tick < 0 and _get_highest_center() > _upper_rect.end.y:
			clear_tick = tick
		if stand_tick < 0 and _is_standing_on(_lower_rect):
			stand_tick = tick
	# Y despues: nada vuelve a asomar por la de arriba.
	var fits: bool = spacing >= THICKNESS + _get_standing_reach() + FIT_MARGIN
	var limit_y: float = _upper_rect.end.y if fits else _upper_rect.position.y
	var highest: float = INF
	for tick: int in HANG_WATCH_TICKS:
		await stepped
		highest = minf(highest, _get_highest_center())
		_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
	row["drop_stand_tick"] = stand_tick
	row["drop_clear_tick"] = clear_tick
	row["drop_free_fall_ticks"] = free_fall_ticks
	row["drop_landing_free_fall_ticks"] = landing_ticks
	row["drop_stands_within_%d" % NOTED_STAND_TICKS] = (
		stand_tick >= 0 and stand_tick <= NOTED_STAND_TICKS
	)
	row["drop_clears_within_%d" % NOTED_CLEAR_TICKS] = (
		clear_tick >= 0 and clear_tick <= NOTED_CLEAR_TICKS
	)
	row["drop_fits_below"] = fits
	row["drop_highest_below_upper_bottom_px"] = snappedf(highest - _upper_rect.end.y, 0.1)
	row["drop_toggles"] = _stickman.get_oneway_toggle_count() - toggles_before
	_expect(
		_drops - drops_before == 1 and _ground_jumps + _air_jumps == jumps_before,
		"%s: abajo + salto no fue exactamente una bajada" % where,
	)
	_expect(
		stand_tick >= 0 and stand_tick <= landing_ticks + STAND_SLACK_TICKS,
		"%s: queda de pie en la de abajo en el tick %d (caida libre: %d; max +%d)"
		% [where, stand_tick, landing_ticks, STAND_SLACK_TICKS],
	)
	_expect(
		upper_solid_ticks == 0,
		"%s: la de arriba fue solida %d ticks mientras bajaba" % [where, upper_solid_ticks],
	)
	if fits:
		_expect(
			clear_tick >= 0 and clear_tick <= free_fall_ticks + CLEAR_SLACK_TICKS,
			"%s: todos los cuerpos por debajo de la de arriba en el tick %d (caida libre: %d; max +%d)"
			% [where, clear_tick, free_fall_ticks, CLEAR_SLACK_TICKS],
		)
	_expect(
		highest > limit_y,
		"%s: un cuerpo queda %.1f px por encima de donde debia (colgado en la de arriba)"
		% [where, limit_y - highest],
	)
	_expect(
		_is_standing_on(_lower_rect) and _stickman.is_oneway_solid(_lower)
		and not _stickman.is_oneway_solid(_upper),
		"%s: no acaba de pie en la de abajo con la de arriba atravesable" % where,
	)


## De pie y andando por la de abajo: la de arriba nunca es solida y nada cambia de estado.
func _check_under(spacing: float, row: Dictionary) -> void:
	var where: String = "under a %d px" % spacing
	var toggles_before: int = _stickman.get_oneway_toggle_count()
	var solid_ticks: int = 0
	var ungrounded_ticks: int = 0
	var height_error: float = 0.0
	for tick: int in UNDER_TICKS:
		@warning_ignore("integer_division")
		var part: int = tick / 60
		_input.move = Vector2(1.0 if part == 0 or part == 3 else -1.0, 0.0)
		await stepped
		if _stickman.is_oneway_solid(_upper):
			solid_ticks += 1
		if not _stickman.is_grounded():
			ungrounded_ticks += 1
		else:
			height_error = maxf(
				height_error,
				absf(_stickman.get_ground_distance() - CONFIG.stand_height),
			)
		_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
	_input.move = Vector2.ZERO
	await _wait(90)
	var toggles: int = _stickman.get_oneway_toggle_count() - toggles_before
	_under_toggles += toggles
	row["under_upper_solid_ticks"] = solid_ticks
	row["under_height_error_px"] = snappedf(height_error, 0.1)
	row["under_toggles"] = toggles
	_expect(
		solid_ticks == 0,
		"%s: la de arriba fue solida %d ticks desde abajo" % [where, solid_ticks],
	)
	_expect(ungrounded_ticks == 0, "%s: %d ticks sin suelo andando" % [where, ungrounded_ticks])
	_expect(
		height_error <= MAX_HEIGHT_ERROR,
		"%s: la cadera se aparta %.1f px de su altura (max %.0f)"
		% [where, height_error, MAX_HEIGHT_ERROR],
	)
	_expect(toggles == 0, "%s: %d cambios de estado de plataformas andando" % [where, toggles])
	_expect(_is_standing_on(_lower_rect), "%s: no sigue de pie en la de abajo" % where)


## Salto recto hacia arriba desde la de abajo: cruza la de arriba y queda de pie sobre ella.
func _check_jump(spacing: float, row: Dictionary) -> void:
	var where: String = "jump a %d px" % spacing
	var with_air_jump: bool = spacing > SINGLE_JUMP_REACH
	var ground_before: int = _ground_jumps
	var air_before: int = _air_jumps
	_input.set_held(&"jump", true)
	var apex_bottom: float = INF
	var cleared: bool = false
	var stalled_ticks: int = 0
	var stand_tick: int = -1
	var last_speed: float = 0.0
	var worst_jolt: float = 0.0
	for tick: int in JUMP_WATCH_TICKS:
		await stepped
		_input.set_held(&"jump", with_air_jump and tick == AIR_JUMP_TICK)
		var bottom: float = _stickman.get_bottom_y()
		var speed: float = _stickman.get_velocity().y
		apex_bottom = minf(apex_bottom, bottom)
		cleared = cleared or bottom < _upper_rect.position.y
		if not cleared and tick > 3:
			# Aun cruzando: debe seguir subiendo, y sin frenazos.
			if speed > -STILL_SPEED:
				stalled_ticks += 1
			worst_jolt = maxf(worst_jolt, speed - last_speed)
		last_speed = speed
		_peak_separation = maxf(_peak_separation, _stickman.get_max_joint_separation())
		if stand_tick < 0 and cleared and _is_standing_on(_upper_rect):
			stand_tick = tick
	row["jump_apex_above_upper_px"] = snappedf(_upper_rect.position.y - apex_bottom, 0.1)
	row["jump_stand_tick"] = stand_tick
	row["jump_worst_jolt"] = snappedf(worst_jolt, 0.1)
	_expect(
		_ground_jumps - ground_before == 1 and _air_jumps - air_before == int(with_air_jump),
		"%s: %d saltos desde el suelo y %d aereos"
		% [where, _ground_jumps - ground_before, _air_jumps - air_before],
	)
	_expect(
		cleared and stalled_ticks == 0 and worst_jolt <= MAX_CROSSING_JOLT,
		"%s: la de arriba lo frena (pasa entero: %s, ticks parado: %d, frenazo: %.0f px/s)"
		% [where, cleared, stalled_ticks, worst_jolt],
	)
	_expect(
		stand_tick >= 0 and _is_standing_on(_upper_rect) and _stickman.is_oneway_solid(_upper),
		"%s: no queda de pie sobre la de arriba" % where,
	)


## Un lanzamiento desde el suelo, hacia arriba y en angulo, con el cuerpo flojo.
func _check_launch(spacing: float, index: int, row: Dictionary) -> void:
	var where: String = "launch %d a %d px" % [index, spacing]
	_spawn(Vector2(_rng.randf_range(-200.0, 200.0), FLOOR_RECT.position.y - SPAWN_HEIGHT))
	await _wait(SETTLE_TICKS)
	_expect(_stickman.is_grounded(), "%s: no empieza de pie en el suelo" % where)
	var side: float = -1.0 if _rng.randf() < 0.5 else 1.0
	var launch: Vector2 = Vector2(
		side * _rng.randf_range(60.0, 220.0),
		-_rng.randf_range(1350.0, 1600.0),
	)
	_stickman.apply_knockback(launch, LAUNCH_HITSTUN)
	_launches += 1
	var apex_bottom: float = INF
	var wedged_ticks: int = 0
	var worst_jolt: float = 0.0
	var last_speed: float = launch.y
	var rising: bool = true
	var separation: float = 0.0
	for tick: int in LAUNCH_WATCH_TICKS:
		await stepped
		var bottom: float = _stickman.get_bottom_y()
		var velocity: Vector2 = _stickman.get_velocity()
		apex_bottom = minf(apex_bottom, bottom)
		rising = rising and velocity.y < 0.0
		if rising and tick > 1 and bottom > _upper_rect.position.y:
			# Subiendo, con algo del cuerpo aun por debajo de la de arriba: nada debe frenarlo.
			worst_jolt = maxf(worst_jolt, velocity.y - last_speed)
		last_speed = velocity.y
		if tick > 5 and velocity.length() < STILL_SPEED and not _stickman.is_grounded():
			wedged_ticks += 1
		separation = maxf(separation, _stickman.get_max_joint_separation())
	_launch_peak_separation = maxf(_launch_peak_separation, separation)
	var landed: String = _get_landing()
	if _landings.has(landed):
		_landings[landed] += 1
	row["launch_%d" % index] = (
		"%s, sube %d px sobre la de arriba, frenazo %.0f, separacion %.2f"
		% [landed, roundi(_upper_rect.position.y - apex_bottom), worst_jolt, separation]
	)
	_expect(
		apex_bottom < _upper_rect.position.y and worst_jolt <= MAX_CROSSING_JOLT,
		"%s: no cruza las dos hacia arriba (llega a %.0f px de la de arriba, frenazo %.0f px/s)"
		% [where, _upper_rect.position.y - apex_bottom, worst_jolt],
	)
	_expect(wedged_ticks == 0, "%s: %d ticks parado sin estar en el suelo" % [where, wedged_ticks])
	_expect(
		_landings.has(landed) and _stickman.is_grounded()
		and _stickman.get_velocity().length() < STANDING_SPEED,
		"%s: no acaba posado sobre una plataforma o el suelo (%s)" % [where, landed],
	)
	_expect(
		separation <= PEAK_SEPARATION,
		"%s: pico de separacion %.2f px (max %.0f)" % [where, separation, PEAK_SEPARATION],
	)

# --- Ayudas ---


func _build(spacing: float) -> void:
	_lower_rect = Rect2(-PLATFORM_WIDTH * 0.5, LOWER_TOP, PLATFORM_WIDTH, THICKNESS)
	_upper_rect = Rect2(-PLATFORM_WIDTH * 0.5, LOWER_TOP - spacing, PLATFORM_WIDTH, THICKNESS)
	_lower = add_static_box(_lower_rect, Layers.WORLD_ONEWAY)
	_upper = add_static_box(_upper_rect, Layers.WORLD_ONEWAY)


func _spawn(hip: Vector2) -> void:
	_input = PlayerInput.new()
	_stickman = spawn_stickman(CONFIG, hip)
	_stickman.input = _input
	_stickman.jumped.connect(_on_jumped)
	_stickman.dropped.connect(_on_dropped)


func _remove_stickman() -> void:
	if _stickman == null:
		return
	_toggles += _stickman.get_oneway_toggle_count()
	_stickman.queue_free()
	_stickman = null
	_input = null


## De pie sobre una pieza: con suelo, la cadera a su altura, los pies en su parte de arriba y quieto.
func _is_standing_on(rect: Rect2) -> bool:
	if not _stickman.is_grounded():
		return false
	var feet_error: float = absf(_stickman.get_bottom_y() - rect.position.y)
	var height_error: float = absf(_stickman.get_ground_distance() - CONFIG.stand_height)
	return (
		feet_error <= STAND_TOLERANCE and height_error <= STAND_TOLERANCE
		and _stickman.get_velocity().length() < STANDING_SPEED
	)


## Coordenada Y del centro del cuerpo que esta mas arriba.
func _get_highest_center() -> float:
	var highest: float = INF
	for segment: Segment in _stickman.segments:
		highest = minf(highest, segment.global_position.y)
	return highest


## De pie, lo que hay de los pies al centro del cuerpo mas alto (la cabeza).
func _get_standing_reach() -> float:
	return CONFIG.stand_height - CONFIG.get_center_offsets()[Segment.Id.HEAD].y


## Sobre que quedo posado el stickman: por donde tiene el punto mas bajo del cuerpo.
func _get_landing() -> String:
	var bottom: float = _stickman.get_bottom_y()
	if absf(bottom - _upper_rect.position.y) <= STAND_TOLERANCE:
		return "arriba"
	if absf(bottom - _lower_rect.position.y) <= STAND_TOLERANCE:
		return "abajo"
	if absf(bottom - FLOOR_RECT.position.y) <= STAND_TOLERANCE:
		return "suelo"
	return "otro sitio (y = %.0f)" % bottom


func _on_jumped(air: bool) -> void:
	if air:
		_air_jumps += 1
	else:
		_ground_jumps += 1


func _on_dropped() -> void:
	_drops += 1


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _report() -> void:
	var seconds: float = float(_play_ticks) / Engine.physics_ticks_per_second
	metrics["rows"] = _rows
	metrics["launches"] = _launches
	metrics["landings"] = _landings
	metrics["peak_separation_px"] = snappedf(_peak_separation, 0.01)
	metrics["launch_peak_separation_px"] = snappedf(_launch_peak_separation, 0.01)
	metrics["oneway_toggles"] = _toggles
	metrics["play_seconds"] = snappedf(seconds, 0.1)
	metrics["oneway_toggles_per_second"] = snappedf(_toggles / maxf(seconds, 1.0), 0.01)
	metrics["under_toggles"] = _under_toggles
	metrics["invalid_state"] = _invalid
	_expect(not _invalid, "estado no finito")
	_expect(
		_peak_separation <= PEAK_SEPARATION,
		"pico de separacion %.2f px (max %.0f)" % [_peak_separation, PEAK_SEPARATION],
	)
	_expect(_launches == SPACINGS.size() * LAUNCHES, "se hicieron %d lanzamientos" % _launches)
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))
