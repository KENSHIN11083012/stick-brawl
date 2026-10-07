extends GutTest
## Los snapshots llegan cada ~33 ms; el buffer debe dar la pose de cualquier instante intermedio.

const NOW: int = 500000

var _buffer: SnapshotBuffer = null


func before_each() -> void:
	_buffer = SnapshotBuffer.new()


func test_empty_buffer_has_no_pose() -> void:
	assert_eq(_buffer.sample(NOW).state, SnapshotBuffer.State.EMPTY)
	assert_eq(_buffer.get_newest_time_ms(), -1)


func test_interpolates_position_between_two_snapshots() -> void:
	_buffer.push(_make(NOW, 100.0, 0.0), NOW)
	_buffer.push(_make(NOW + 40, 140.0, 0.0), NOW + 40)
	var sample: SnapshotBuffer.Sample = _buffer.sample(NOW + 10)
	assert_eq(sample.state, SnapshotBuffer.State.INTERPOLATED)
	assert_almost_eq(sample.pose[0], 110.0, 0.001, "un cuarto del camino")
	assert_almost_eq(_buffer.sample(NOW + 40).pose[0], 140.0, 0.001, "justo en el segundo")
	assert_eq(_buffer.sample(NOW + 40).state, SnapshotBuffer.State.INTERPOLATED)


func test_rotation_takes_the_short_way_round() -> void:
	_buffer.push(_make(NOW, 0.0, 3.0), NOW)
	_buffer.push(_make(NOW + 40, 0.0, -3.0), NOW + 40)
	var rotation: float = _buffer.sample(NOW + 20).pose[2]
	# De 3.0 a -3.0 rad el camino corto pasa por PI, no por 0.
	assert_almost_eq(absf(rotation), PI, 0.001)


func test_picks_the_right_pair_among_many() -> void:
	for index: int in 6:
		_buffer.push(_make(NOW + index * 33, index * 10.0, 0.0), NOW + index * 33)
	assert_almost_eq(_buffer.sample(NOW + 33 * 2).pose[0], 20.0, 0.001)
	assert_almost_eq(_buffer.sample(NOW + 33 * 3 + 11).pose[0], 33.333, 0.01)


func test_holds_last_pose_when_data_runs_out() -> void:
	_buffer.push(_make(NOW, 100.0, 0.0), NOW)
	_buffer.push(_make(NOW + 33, 133.0, 0.0), NOW + 33)
	var sample: SnapshotBuffer.Sample = _buffer.sample(NOW + 200)
	assert_eq(sample.state, SnapshotBuffer.State.HELD)
	assert_almost_eq(sample.pose[0], 133.0, 0.001, "no se inventa movimiento")


func test_before_the_first_snapshot_gives_the_first() -> void:
	_buffer.push(_make(NOW, 100.0, 0.0), NOW)
	var sample: SnapshotBuffer.Sample = _buffer.sample(NOW - 50)
	assert_eq(sample.state, SnapshotBuffer.State.EARLY)
	assert_almost_eq(sample.pose[0], 100.0, 0.001)


func test_old_and_repeated_snapshots_are_ignored() -> void:
	assert_true(_buffer.push(_make(NOW, 1.0, 0.0), NOW))
	assert_true(_buffer.push(_make(NOW + 33, 2.0, 0.0), NOW + 33))
	assert_false(_buffer.push(_make(NOW + 33, 3.0, 0.0), NOW + 40), "repetido")
	assert_false(_buffer.push(_make(NOW + 10, 4.0, 0.0), NOW + 40), "mas viejo que el ultimo")
	assert_eq(_buffer.size(), 2)


func test_keeps_only_the_most_recent() -> void:
	for index: int in SnapshotBuffer.CAPACITY + 5:
		_buffer.push(_make(NOW + index * 33, float(index), 0.0), NOW + index * 33)
	assert_eq(_buffer.size(), SnapshotBuffer.CAPACITY)
	assert_almost_eq(_buffer.sample(NOW - 1000).pose[0], 5.0, 0.001, "los 5 primeros se fueron")


func test_time_survives_the_16_bit_wrap() -> void:
	# 65500 y 65540 son las horas completas; por red viajan 65500 y 4.
	var before_wrap: int = 65500
	var after_wrap: int = 65540
	_buffer.push(_make(before_wrap, 0.0, 0.0), before_wrap + 5)
	_buffer.push(_make(after_wrap, 40.0, 0.0), after_wrap + 5)
	assert_eq(_buffer.get_newest_time_ms(), after_wrap)
	assert_almost_eq(_buffer.sample(65520).pose[0], 20.0, 0.001)


func test_receiver_clock_may_be_far_from_zero() -> void:
	# La hora de red del receptor lleva horas corriendo: los 16 bits se completan con ella.
	var now: int = 7 * 65536 + 1200
	_buffer.push(_make(now - 20, 0.0, 0.0), now)
	assert_eq(_buffer.get_newest_time_ms(), now - 20)


func test_does_not_interpolate_across_a_teleport() -> void:
	var before: RagdollCodec.Snapshot = _make(NOW, 100.0, 0.0)
	var after: RagdollCodec.Snapshot = _make(NOW + 40, 500.0, 0.0)
	after.teleport_seq = 1
	_buffer.push(before, NOW)
	_buffer.push(after, NOW + 40)
	assert_almost_eq(_buffer.sample(NOW + 30).pose[0], 100.0, 0.001, "espera en el origen")
	assert_almost_eq(_buffer.sample(NOW + 40).pose[0], 500.0, 0.001, "y salta al llegar la hora")


func test_flags_come_from_the_nearest_snapshot() -> void:
	var first: RagdollCodec.Snapshot = _make(NOW, 0.0, 0.0)
	first.flags = RagdollCodec.Flag.GROUNDED
	var second: RagdollCodec.Snapshot = _make(NOW + 40, 0.0, 0.0)
	second.flags = RagdollCodec.Flag.HITSTUN
	_buffer.push(first, NOW)
	_buffer.push(second, NOW + 40)
	assert_eq(_buffer.sample(NOW + 10).flags, RagdollCodec.Flag.GROUNDED)
	assert_eq(_buffer.sample(NOW + 30).flags, RagdollCodec.Flag.HITSTUN)


## Snapshot con todos los segmentos en (x, 0) y con la misma rotacion. `time_ms` es la hora completa:
## aqui se recorta a 16 bits, como al viajar por red.
func _make(time_ms: int, x: float, rotation: float) -> RagdollCodec.Snapshot:
	var snapshot: RagdollCodec.Snapshot = RagdollCodec.Snapshot.new()
	snapshot.valid = true
	snapshot.time_ms = time_ms & RagdollCodec.TIME_MASK
	snapshot.pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		snapshot.pose[id * 3] = x
		snapshot.pose[id * 3 + 1] = 0.0
		snapshot.pose[id * 3 + 2] = rotation
	return snapshot
