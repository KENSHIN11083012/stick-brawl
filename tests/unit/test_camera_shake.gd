extends GutTest
## Sacudida de camara por trauma (CameraShake).

const TICK: float = 1.0 / 120.0

var _shake: CameraShake = null


func before_each() -> void:
	_shake = CameraShake.new()


func test_without_trauma_there_is_no_offset() -> void:
	for i: int in 30:
		assert_eq(_shake.step(TICK), Vector2.ZERO)
	assert_eq(_shake.get_trauma(), 0.0)


func test_trauma_stays_between_zero_and_one() -> void:
	_shake.add_trauma(0.4)
	assert_almost_eq(_shake.get_trauma(), 0.4, 0.0001)
	_shake.add_trauma(5.0)
	assert_eq(_shake.get_trauma(), 1.0)
	_shake.add_trauma(-9.0)
	assert_eq(_shake.get_trauma(), 0.0)


func test_full_trauma_never_passes_the_maximum_and_ends_in_exact_zero() -> void:
	var ticks: int = roundi(_shake.decay_seconds / TICK)
	_shake.add_trauma(1.0)
	var peak: float = 0.0
	var last: Vector2 = Vector2.ONE
	for i: int in ticks:
		last = _shake.step(TICK)
		peak = maxf(peak, last.length())
		assert_lte(last.length(), _shake.max_offset + 0.0001, "tick %d" % i)
	assert_gt(peak, 0.2 * _shake.max_offset, "la sacudida se nota")
	assert_eq(last, Vector2.ZERO, "a los %d ticks ya no hay desplazamiento" % ticks)
	assert_eq(_shake.get_trauma(), 0.0)
	for i: int in 10:
		assert_eq(_shake.step(TICK), Vector2.ZERO, "y sigue en cero")


func test_decay_time_does_not_depend_on_the_step_size() -> void:
	_shake.add_trauma(1.0)
	var steps: int = 0
	while _shake.get_trauma() > 0.0 and steps < 1000:
		_shake.step(1.0 / 60.0)
		steps += 1
	assert_eq(steps, roundi(_shake.decay_seconds * 60.0))


func test_a_weak_hit_shakes_much_less_than_a_strong_one() -> void:
	var weak: CameraShake = CameraShake.new()
	weak.add_trauma(0.3)
	_shake.add_trauma(1.0)
	var weak_first: Vector2 = weak.step(TICK)
	var strong_first: Vector2 = _shake.step(TICK)
	assert_gt(strong_first.length(), 0.0)
	assert_lt(weak_first.length(), 0.15 * strong_first.length())


func test_intensity_zero_gives_no_offset_but_trauma_still_decays() -> void:
	_shake.intensity = 0.0
	_shake.add_trauma(1.0)
	for i: int in 60:
		assert_eq(_shake.step(TICK), Vector2.ZERO, "tick %d" % i)
	assert_eq(_shake.get_trauma(), 0.0)


func test_intensity_scales_the_offset_and_stays_between_zero_and_one() -> void:
	var half: CameraShake = CameraShake.new()
	half.intensity = 0.5
	half.add_trauma(1.0)
	_shake.add_trauma(1.0)
	var full_offset: Vector2 = _shake.step(TICK)
	var half_offset: Vector2 = half.step(TICK)
	assert_almost_eq(half_offset.x, full_offset.x * 0.5, 0.0001)
	assert_almost_eq(half_offset.y, full_offset.y * 0.5, 0.0001)
	half.intensity = 7.0
	assert_eq(half.intensity, 1.0)
	half.intensity = -3.0
	assert_eq(half.intensity, 0.0)


func test_same_seed_gives_the_same_shake() -> void:
	assert_eq(_record(11), _record(11))


func test_another_seed_gives_another_shake() -> void:
	assert_ne(_record(11), _record(12))


func test_clear_stops_the_shake() -> void:
	_shake.add_trauma(1.0)
	_shake.step(TICK)
	_shake.clear()
	assert_eq(_shake.step(TICK), Vector2.ZERO)
	assert_eq(_shake.get_trauma(), 0.0)


func _record(shake_seed: int) -> PackedVector2Array:
	var shake: CameraShake = CameraShake.new()
	shake.set_seed(shake_seed)
	shake.add_trauma(1.0)
	var offsets: PackedVector2Array = PackedVector2Array()
	for i: int in 60:
		offsets.append(shake.step(TICK))
	return offsets
