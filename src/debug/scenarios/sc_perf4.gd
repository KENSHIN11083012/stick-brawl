extends Scenario
## Coste por tick con la carga maxima prevista: 4 stickmen con musculos activos y 12 cuerpos sueltos
## (armas), 30 s de simulacion. Se mide con el reloj de pared entre ticks consecutivos: en headless
## con --fixed-fps el bucle corre sin esperar, asi que esa diferencia es el coste de un tick completo
## (fisica + scripts). El presupuesto de un tick a 120 Hz son 8.33 ms.

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const TICKS: int = 3600
const WARMUP_TICKS: int = 120
const STIR_EVERY_TICKS: int = 240
const LOOSE_BODIES: int = 12

const MAX_MEAN_MS: float = 1.5
const MAX_P99_MS: float = 4.0
const PEAK_SEPARATION: float = 6.0

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _stickmen: Array[Stickman] = []
var _samples_usec: PackedInt32Array = PackedInt32Array()
var _last_usec: int = 0
var _max_separation: float = 0.0
var _invalid: bool = false


func max_ticks() -> int:
	return TICKS


func setup() -> void:
	var level: Level = add_level(LEVEL_SCENE)
	_rng.seed = seed_value
	var points: Array[SpawnPoint] = level.get_spawn_points()
	for player_id: int in Layers.MAX_PLAYERS:
		var stickman: Stickman = spawn_stickman(
			CONFIG,
			points[player_id].global_position,
			player_id,
		)
		stickman.name = "P%d_L0" % player_id
		_stickmen.append(stickman)
	var entities: Node = get_world_slot("Entities")
	for index: int in LOOSE_BODIES:
		var body: RigidBody2D = RigidBody2D.new()
		body.name = "W%d" % index
		body.position = Vector2(-440.0 + 80.0 * index, -300.0 - 20.0 * (index % 3))
		body.can_sleep = false
		body.collision_layer = Layers.WEAPON_LOOSE
		body.collision_mask = Layers.WORLD
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = Vector2(36.0, 12.0)
		var shape_node: CollisionShape2D = CollisionShape2D.new()
		shape_node.shape = shape
		body.add_child(shape_node)
		entities.add_child(body)
	_last_usec = Time.get_ticks_usec()


func step(tick: int) -> void:
	var now: int = Time.get_ticks_usec()
	if tick > WARMUP_TICKS:
		_samples_usec.append(now - _last_usec)
	_last_usec = now

	for stickman: Stickman in _stickmen:
		_invalid = _invalid or stickman.has_invalid_state()
		_max_separation = maxf(_max_separation, stickman.get_max_joint_separation())
	# Cada 2 s un empujon a cada stickman para que la escena no se quede quieta.
	if tick % STIR_EVERY_TICKS == 0:
		for stickman: Stickman in _stickmen:
			var push: Vector2 = Vector2(
				_rng.randf_range(-400.0, 400.0),
				_rng.randf_range(-500.0, -200.0),
			)
			stickman.set_uniform_velocity(push)
	if tick < TICKS:
		return

	_samples_usec.sort()
	var total: float = 0.0
	for sample: int in _samples_usec:
		total += sample
	var mean_ms: float = total / _samples_usec.size() / 1000.0
	var p99_ms: float = _samples_usec[int(_samples_usec.size() * 0.99)] / 1000.0
	var max_ms: float = _samples_usec[_samples_usec.size() - 1] / 1000.0
	metrics["mean_ms_per_tick"] = snappedf(mean_ms, 0.001)
	metrics["p99_ms_per_tick"] = snappedf(p99_ms, 0.001)
	metrics["max_ms_per_tick"] = snappedf(max_ms, 0.001)
	metrics["samples"] = _samples_usec.size()
	metrics["max_joint_separation_px"] = snappedf(_max_separation, 0.01)
	metrics["invalid_state"] = _invalid
	# Cambios de estado de plataformas atravesables de los 4 stickmen (cada uno, 11 llamadas al motor).
	var toggles: int = 0
	for stickman: Stickman in _stickmen:
		toggles += stickman.get_oneway_toggle_count()
	metrics["oneway_toggles"] = toggles
	metrics["oneway_toggles_per_second"] = snappedf(
		float(toggles) * Engine.physics_ticks_per_second / TICKS,
		0.01,
	)
	var problems: PackedStringArray = PackedStringArray()
	if _invalid:
		problems.append("estado no finito")
	if mean_ms > MAX_MEAN_MS:
		problems.append("media %.2f ms por tick (max %.1f)" % [mean_ms, MAX_MEAN_MS])
	if p99_ms > MAX_P99_MS:
		problems.append("p99 %.2f ms por tick (max %.1f)" % [p99_ms, MAX_P99_MS])
	if _max_separation > PEAK_SEPARATION:
		problems.append("pico de separacion %.2f px" % _max_separation)
	finish(problems.is_empty(), "; ".join(problems))
