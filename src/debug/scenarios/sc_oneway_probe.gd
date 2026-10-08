extends Scenario
## Sonda del motor de fisicas (Rapier 2D) para las plataformas atravesables "por plataforma". El
## stickman decide con cual de ellas choca poniendo o quitando una excepcion de colision
## (PhysicsBody2D.add_collision_exception_with) entre cada uno de sus cuerpos y la plataforma, y
## mide el suelo con consultas que excluyen las plataformas que no son solidas para el. Aqui se
## comprueba, con bolas sueltas, que el motor hace de verdad lo que eso necesita:
##   control    sin excepcion, la bola se queda encima de la plataforma
##   pass       con excepcion (puesta en la bola), la atraviesa sin frenarse y se posa en la de
##              debajo, con la que no tiene excepcion. Y aunque Rapier choca si CUALQUIERA de los
##              dos enmascara al otro, la excepcion manda
##   reverse    con la excepcion puesta en la plataforma (hacia la bola) en vez de en la bola:
##              solo se anota lo que pasa (el stickman la pone siempre en sus cuerpos)
##   add        posada encima, se le pone la excepcion: empieza a caer en <= MAX_EFFECT_TICKS
##   remove     cayendo con excepcion, se le quita REMOVE_LEAD_TICKS antes de tocar la plataforma:
##              se posa encima (quitarla surte efecto antes del contacto). Con 1 tick, se anota
##   overlap    se le quita con la bola DENTRO de la plataforma: solo se anota lo que pasa (el
##              stickman nunca lo hace: una plataforma solo vuelve a ser solida con todo el cuerpo
##              por encima)
##   queries    cast_motion con `exclude` no ve la plataforma excluida y si la siguiente;
##              intersect_shape con la capa world_oneway devuelve las plataformas como objetos
##   cost       lo que cuesta poner y quitar una excepcion (se anota; tope holgado)
## Si algo de esto deja de cumplirse (otra version del motor), la regla del stickman no vale.

signal stepped

const FLOOR_RECT: Rect2 = Rect2(-900.0, 400.0, 1800.0, 48.0)
const UPPER_RECT: Rect2 = Rect2(-800.0, 0.0, 1600.0, 48.0)
const LOWER_RECT: Rect2 = Rect2(-800.0, 180.0, 1600.0, 48.0)
const RADIUS: float = 10.0
const DROP_HEIGHT: float = 80.0
const SETTLE_TICKS: int = 150
const REST_TOLERANCE: float = 1.5
const MAX_EFFECT_TICKS: int = 2
const REMOVE_LEAD_TICKS: int = 2
const TOGGLES: int = 2000
const MAX_TOGGLE_USEC: float = 200.0
const QUERY_RADIUS: float = 6.0

var _upper: StaticBody2D = null
var _lower: StaticBody2D = null
var _next_x: float = -700.0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 1800


func setup() -> void:
	frame_camera(Rect2(-950.0, -300.0, 1900.0, 800.0))
	add_static_box(FLOOR_RECT)
	_upper = add_static_box(UPPER_RECT, Layers.WORLD_ONEWAY)
	_lower = add_static_box(LOWER_RECT, Layers.WORLD_ONEWAY)
	_run()


func step(_tick: int) -> void:
	if not is_done():
		stepped.emit()


func _run() -> void:
	await _wait(2)
	await _probe_control()
	await _probe_pass()
	await _probe_reverse()
	await _probe_add()
	await _probe_remove(REMOVE_LEAD_TICKS, true)
	await _probe_remove(1, false)
	await _probe_overlap()
	_probe_queries()
	_probe_cost()
	metrics["problems"] = _problems.size()
	finish(_problems.is_empty(), "; ".join(_problems))


## Sin excepcion: se queda encima de la plataforma de arriba.
func _probe_control() -> void:
	var ball: RigidBody2D = _make_ball()
	await _wait(SETTLE_TICKS)
	var error: float = _rest_error(ball, UPPER_RECT)
	metrics["control_rest_error_px"] = snappedf(error, 0.01)
	_expect(
		error <= REST_TOLERANCE,
		"control: la bola no se posa en la plataforma (%.1f px)" % error,
	)


## Con excepcion con la de arriba: la atraviesa sin frenarse y se posa en la de abajo.
func _probe_pass() -> void:
	var ball: RigidBody2D = _make_ball()
	ball.add_collision_exception_with(_upper)
	var listed: bool = ball.get_collision_exceptions().has(_upper)
	var slowed_ticks: int = 0
	var last_speed: float = 0.0
	for tick: int in SETTLE_TICKS:
		await stepped
		var inside: bool = (
			ball.global_position.y + RADIUS > UPPER_RECT.position.y
			and ball.global_position.y - RADIUS < UPPER_RECT.end.y
		)
		if inside and ball.linear_velocity.y < last_speed - 0.01:
			slowed_ticks += 1
		last_speed = ball.linear_velocity.y
	var error: float = _rest_error(ball, LOWER_RECT)
	metrics["pass_exception_listed"] = listed
	metrics["pass_slowed_ticks"] = slowed_ticks
	metrics["pass_rest_error_px"] = snappedf(error, 0.01)
	_expect(listed, "pass: la excepcion no aparece en get_collision_exceptions")
	_expect(slowed_ticks == 0, "pass: la bola se frena %d ticks al cruzar" % slowed_ticks)
	_expect(
		error <= REST_TOLERANCE,
		"pass: la bola no acaba posada en la plataforma de abajo (%.1f px)" % error,
	)


## La excepcion puesta en la plataforma, no en la bola: se anota donde acaba.
func _probe_reverse() -> void:
	var ball: RigidBody2D = _make_ball()
	_upper.add_collision_exception_with(ball)
	await _wait(SETTLE_TICKS)
	metrics["reverse_passes"] = _rest_error(ball, LOWER_RECT) <= REST_TOLERANCE
	metrics["reverse_stays"] = _rest_error(ball, UPPER_RECT) <= REST_TOLERANCE
	_upper.remove_collision_exception_with(ball)


## Posada encima, se le pone la excepcion: cuantos ticks tarda en empezar a caer.
func _probe_add() -> void:
	var ball: RigidBody2D = _make_ball()
	await _wait(SETTLE_TICKS)
	var rest_y: float = ball.global_position.y
	_expect(
		_rest_error(ball, UPPER_RECT) <= REST_TOLERANCE,
		"add: la bola no estaba posada antes de poner la excepcion",
	)
	ball.add_collision_exception_with(_upper)
	var effect_ticks: int = -1
	for tick: int in 30:
		await stepped
		if effect_ticks < 0 and ball.global_position.y > rest_y + 0.05:
			effect_ticks = tick + 1
	await _wait(SETTLE_TICKS)
	var error: float = _rest_error(ball, LOWER_RECT)
	metrics["add_effect_ticks"] = effect_ticks
	metrics["add_rest_error_px"] = snappedf(error, 0.01)
	_expect(
		effect_ticks >= 1 and effect_ticks <= MAX_EFFECT_TICKS,
		"add: la excepcion tarda %d ticks en surtir efecto (max %d)"
		% [effect_ticks, MAX_EFFECT_TICKS],
	)
	_expect(error <= REST_TOLERANCE, "add: la bola no acaba en la plataforma de abajo")


## Cayendo con excepcion, se le quita `lead` ticks antes de tocar la plataforma: se posa encima.
func _probe_remove(lead: int, required: bool) -> void:
	var ball: RigidBody2D = _make_ball()
	ball.add_collision_exception_with(_upper)
	var removed_gap: float = -1.0
	for tick: int in SETTLE_TICKS:
		await stepped
		if removed_gap >= 0.0:
			continue
		var gap: float = UPPER_RECT.position.y - (ball.global_position.y + RADIUS)
		var per_tick: float = ball.linear_velocity.y / Engine.physics_ticks_per_second
		if gap <= per_tick * lead:
			removed_gap = gap
			ball.remove_collision_exception_with(_upper)
	var error: float = _rest_error(ball, UPPER_RECT)
	metrics["remove_%d_gap_px" % lead] = snappedf(removed_gap, 0.01)
	metrics["remove_%d_lands" % lead] = error <= REST_TOLERANCE
	_expect(
		ball.get_collision_exceptions().is_empty(),
		"remove: la excepcion sigue en la lista tras quitarla",
	)
	if required:
		_expect(
			removed_gap >= 0.0 and error <= REST_TOLERANCE,
			"remove: quitada %d ticks antes del contacto (a %.1f px), la bola no se posa (%.1f px)"
			% [lead, removed_gap, error],
		)


## Se le quita la excepcion con la bola dentro de la plataforma: que hace el motor (solo se anota).
func _probe_overlap() -> void:
	var ball: RigidBody2D = _make_ball()
	ball.add_collision_exception_with(_upper)
	var removed: bool = false
	var peak_speed: float = 0.0
	for tick: int in SETTLE_TICKS * 2:
		await stepped
		if not removed and ball.global_position.y > UPPER_RECT.get_center().y:
			removed = true
			ball.remove_collision_exception_with(_upper)
		elif removed:
			peak_speed = maxf(peak_speed, ball.linear_velocity.length())
	var where: String = "en otro sitio"
	if _rest_error(ball, UPPER_RECT) <= REST_TOLERANCE:
		where = "encima de la plataforma"
	elif _rest_error(ball, LOWER_RECT) <= REST_TOLERANCE:
		where = "en la plataforma de abajo"
	elif UPPER_RECT.has_point(ball.global_position):
		where = "dentro de la plataforma"
	metrics["overlap_peak_speed"] = snappedf(peak_speed, 0.1)
	metrics["overlap_ends"] = where


## Las consultas con las que el stickman mide el suelo y encuentra las plataformas.
func _probe_queries() -> void:
	var space: PhysicsDirectSpaceState2D = _upper.get_world_2d().direct_space_state
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = QUERY_RADIUS
	var from: Vector2 = Vector2(600.0, -100.0)
	var length: float = 700.0
	var cast: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	cast.shape = circle
	cast.transform = Transform2D(0.0, from)
	cast.motion = Vector2(0.0, length)
	cast.collision_mask = Layers.WORLD
	cast.collide_with_areas = false
	var tops: Array[float] = [UPPER_RECT.position.y, LOWER_RECT.position.y, FLOOR_RECT.position.y]
	var excluded: Array[RID] = []
	var found: Array[float] = []
	for index: int in tops.size():
		cast.exclude = excluded.duplicate()
		var result: PackedFloat32Array = space.cast_motion(cast)
		var hit_y: float = from.y + result[1] * length + QUERY_RADIUS if result.size() >= 2 else INF
		found.append(snappedf(hit_y, 0.1))
		_expect(
			absf(hit_y - tops[index]) <= 1.0,
			"queries: excluyendo %d plataformas el barrido toca en y=%.1f (se esperaba %.1f)"
			% [index, hit_y, tops[index]],
		)
		excluded.append(_upper.get_rid() if index == 0 else _lower.get_rid())
	metrics["cast_hits_y"] = found
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(200.0, 600.0)
	var overlap: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	overlap.shape = box
	overlap.transform = Transform2D(0.0, Vector2(600.0, 150.0))
	overlap.collision_mask = Layers.WORLD_ONEWAY
	overlap.collide_with_areas = false
	var hits: Array[Dictionary] = space.intersect_shape(overlap, 8)
	var names: PackedStringArray = PackedStringArray()
	var seen_upper: bool = false
	var seen_lower: bool = false
	for hit: Dictionary in hits:
		var collider: Object = hit.get("collider")
		seen_upper = seen_upper or collider == _upper
		seen_lower = seen_lower or collider == _lower
		names.append(str(collider))
	metrics["overlap_hits"] = hits.size()
	_expect(
		hits.size() == 2 and seen_upper and seen_lower,
		"queries: intersect_shape con la capa atravesable devuelve %s" % ", ".join(names),
	)


## Lo que cuesta poner y quitar una excepcion (reloj de pared: se anota, con un tope holgado).
func _probe_cost() -> void:
	var ball: RigidBody2D = _make_ball()
	var start: int = Time.get_ticks_usec()
	for index: int in TOGGLES:
		ball.add_collision_exception_with(_upper)
		ball.remove_collision_exception_with(_upper)
	var per_call: float = float(Time.get_ticks_usec() - start) / (2.0 * TOGGLES)
	metrics["toggle_usec"] = snappedf(per_call, 0.01)
	_expect(
		per_call <= MAX_TOGGLE_USEC,
		"cost: poner o quitar una excepcion cuesta %.1f us (max %.0f)" % [per_call, MAX_TOGGLE_USEC],
	)


## Una bola como un cuerpo de stickman (capa de jugador, mascara de mundo), en su propia columna,
## DROP_HEIGHT px por encima de la plataforma de arriba.
func _make_ball() -> RigidBody2D:
	var ball: RigidBody2D = RigidBody2D.new()
	ball.collision_layer = Layers.BODY_P1
	ball.collision_mask = Layers.WORLD
	ball.can_sleep = false
	ball.continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	ball.position = Vector2(_next_x, UPPER_RECT.position.y - DROP_HEIGHT)
	_next_x += 120.0
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = RADIUS
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	ball.add_child(shape_node)
	get_world_slot("Entities").add_child(ball)
	return ball


## Lo que le falta a la bola para estar posada justo encima de `rect` (px).
func _rest_error(ball: RigidBody2D, rect: Rect2) -> float:
	return absf(ball.global_position.y + RADIUS - rect.position.y)


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped
