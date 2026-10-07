extends Scenario
## Deja caer un ragdoll flojo (fuerza muscular 0) sobre el nivel de prueba y comprueba que no se rompe:
## las articulaciones no se separan mas de lo acordado, no hay valores no finitos, sus cuerpos no chocan entre si
## y ninguno atraviesa el suelo. La semilla elige el punto de aparicion y el empujon inicial.

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const TICKS: int = 600
const DROP_HEIGHT: float = 150.0
const MAX_PUSH_SPEED: float = 50.0
const MAX_SPIN: float = 3.0
## Umbrales de separacion acordados con Erick el 2026-10-07 (ver docs/DECISIONS.md, ADR-003):
## el solver deja un error de 1-2 ticks en el impacto, que se corrige solo.
const PEAK_SEPARATION: float = 6.0
const SUSTAINED_SEPARATION: float = 3.0
const MAX_SUSTAINED_TICKS: int = 3
const REST_SEPARATION: float = 0.5
const FLOOR_TOLERANCE: float = 1.0
const REST_WINDOW_TICKS: int = 60

var _level: Level = null
var _stickman: Stickman = null
var _floor: Rect2 = Rect2()
var _max_separation: float = 0.0
var _worst_joint: int = -1
var _worst_tick: int = 0
var _sustained_run: int = 0
var _longest_sustained_run: int = 0
var _rest_separation: float = 0.0
var _max_speed: float = 0.0
var _rest_speed: float = 0.0
var _self_contacts: int = 0
var _below_floor: int = 0
var _invalid: bool = false


func max_ticks() -> int:
	return TICKS


func setup() -> void:
	var main: Node = get_tree().current_scene
	_level = LEVEL_SCENE.instantiate() as Level
	_level.name = "Level"
	main.get_node("World/LevelSlot").add_child(_level)
	(main.get_node("CameraRig") as FixedCamera).frame(_level.get_camera_rect())
	_floor = _find_floor()

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var points: Array[SpawnPoint] = _level.get_spawn_points()
	var point: SpawnPoint = points[(seed_value - 1) % points.size()]
	var start: Vector2 = point.global_position + Vector2(0.0, -DROP_HEIGHT)
	_stickman = Stickman.create(CONFIG, 0, start, Color(1.0, 0.85, 0.2))
	_stickman.name = "P0_L0"
	# Ragdoll flojo: sin fuerza muscular (los limites de articulacion siguen activos).
	_stickman.muscle_strength = 0.0
	for segment: Segment in _stickman.segments:
		# Solo para medir: avisa de con que cuerpos choca cada segmento.
		segment.contact_monitor = true
		segment.max_contacts_reported = 4
	main.get_node("World/Players").add_child(_stickman)
	var push: Vector2 = Vector2(rng.randf_range(-MAX_PUSH_SPEED, MAX_PUSH_SPEED), 0.0)
	for segment: Segment in _stickman.segments:
		segment.linear_velocity = push
		segment.angular_velocity = rng.randf_range(-MAX_SPIN, MAX_SPIN)
	metrics["spawn_index"] = point.index


func step(tick: int) -> void:
	_invalid = _invalid or _stickman.has_invalid_state()
	var separation: float = 0.0
	for joint: int in StickmanConfig.JOINT_COUNT:
		var gap: float = _stickman.get_joint_separation(joint)
		separation = maxf(separation, gap)
		if gap > _max_separation:
			_max_separation = gap
			_worst_joint = joint
			_worst_tick = tick
	_sustained_run = _sustained_run + 1 if separation > SUSTAINED_SEPARATION else 0
	_longest_sustained_run = maxi(_longest_sustained_run, _sustained_run)
	var speed: float = _stickman.get_max_segment_speed()
	_max_speed = maxf(_max_speed, speed)
	if tick > TICKS - REST_WINDOW_TICKS:
		_rest_speed = maxf(_rest_speed, speed)
		_rest_separation = maxf(_rest_separation, separation)
	for segment: Segment in _stickman.segments:
		for body: Node2D in segment.get_colliding_bodies():
			if body is Segment:
				_self_contacts += 1
		var center: Vector2 = segment.global_position
		var over_floor: bool = center.x > _floor.position.x and center.x < _floor.end.x
		if over_floor and center.y > _floor.position.y + FLOOR_TOLERANCE:
			_below_floor += 1
	if tick < TICKS:
		return

	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.001)
	metrics["worst_joint"] = String(StickmanConfig.JOINT_NAMES[_worst_joint]) if _worst_joint >= 0 else ""
	metrics["worst_tick"] = _worst_tick
	metrics["longest_run_over_3px_ticks"] = _longest_sustained_run
	metrics["rest_separation_px"] = snappedf(_rest_separation, 0.001)
	metrics["max_speed_px_s"] = snappedf(_max_speed, 0.1)
	metrics["rest_speed_px_s"] = snappedf(_rest_speed, 0.1)
	metrics["self_contacts"] = _self_contacts
	metrics["ticks_below_floor"] = _below_floor
	metrics["invalid_state"] = _invalid
	metrics["hip"] = str(_stickman.get_center().snappedf(0.1))
	var inside_level: bool = _level.blast_rect.has_point(_stickman.get_center())
	metrics["inside_blast_rect"] = inside_level
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if _max_separation > PEAK_SEPARATION:
		problems.append(
			"pico de separacion %.2f px (max %.1f)" % [_max_separation, PEAK_SEPARATION]
		)
	if _longest_sustained_run > MAX_SUSTAINED_TICKS:
		problems.append(
			"%d ticks seguidos por encima de %.1f px (max %d)"
			% [_longest_sustained_run, SUSTAINED_SEPARATION, MAX_SUSTAINED_TICKS]
		)
	if _rest_separation > REST_SEPARATION:
		problems.append(
			"separacion en reposo %.2f px (max %.1f)" % [_rest_separation, REST_SEPARATION]
		)
	if _self_contacts > 0:
		problems.append("%d contactos entre cuerpos propios" % _self_contacts)
	if _below_floor > 0:
		problems.append("%d muestras de un cuerpo bajo el suelo" % _below_floor)
	if not inside_level:
		problems.append("el ragdoll salio del nivel")
	finish(problems.is_empty(), "; ".join(problems))


## El suelo es el rectangulo solido mas bajo del nivel.
func _find_floor() -> Rect2:
	var lowest: Rect2 = Rect2()
	for rect: Rect2 in _level.get_world_rects():
		if lowest.size == Vector2.ZERO or rect.position.y > lowest.position.y:
			lowest = rect
	return lowest
