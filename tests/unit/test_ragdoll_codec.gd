extends GutTest

const MAX_POSITION_ERROR: float = 0.125
const MAX_ROTATION_ERROR: float = 0.0001


func test_snapshot_is_exactly_74_bytes() -> void:
	assert_eq(RagdollCodec.encode(_make_snapshot(1)).size(), 74)
	assert_eq(RagdollCodec.SIZE, 74)


func test_header_round_trip() -> void:
	var snapshot: RagdollCodec.Snapshot = _make_snapshot(1)
	snapshot.player_id = 3
	snapshot.life_id = 251
	snapshot.time_ms = 65000
	snapshot.flags = RagdollCodec.Flag.GROUNDED | RagdollCodec.Flag.HITSTUN
	snapshot.teleport_seq = 9
	snapshot.hit_ack = 200
	snapshot.shield_direction = 131
	var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(RagdollCodec.encode(snapshot))
	assert_true(decoded.valid)
	assert_eq(decoded.player_id, 3)
	assert_eq(decoded.life_id, 251)
	assert_eq(decoded.time_ms, 65000)
	assert_true(decoded.has_flag(RagdollCodec.Flag.GROUNDED))
	assert_true(decoded.has_flag(RagdollCodec.Flag.HITSTUN))
	assert_false(decoded.has_flag(RagdollCodec.Flag.FACING_LEFT))
	assert_eq(decoded.teleport_seq, 9)
	assert_eq(decoded.hit_ack, 200)
	assert_eq(decoded.shield_direction, 131, "byte 7: direccion del escudo")
	assert_false(decoded.has_flag(RagdollCodec.Flag.BLOCKING))


func test_pose_round_trip_error_stays_within_limits() -> void:
	var worst_position: float = 0.0
	var worst_rotation: float = 0.0
	for seed_value: int in 200:
		var snapshot: RagdollCodec.Snapshot = _make_snapshot(seed_value)
		var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(RagdollCodec.encode(snapshot))
		for id: int in Segment.COUNT:
			for axis: int in 2:
				var error: float = absf(decoded.pose[id * 3 + axis] - snapshot.pose[id * 3 + axis])
				worst_position = maxf(worst_position, error)
			var turn: float = angle_difference(snapshot.pose[id * 3 + 2], decoded.pose[id * 3 + 2])
			worst_rotation = maxf(worst_rotation, absf(turn))
	assert_lte(worst_position, MAX_POSITION_ERROR, "px por eje")
	assert_gt(worst_position, 0.05, "la prueba debe ejercitar el redondeo")
	assert_lte(worst_rotation, MAX_ROTATION_ERROR, "rad")


func test_positions_out_of_range_saturate_without_wrapping() -> void:
	var snapshot: RagdollCodec.Snapshot = _make_snapshot(1)
	snapshot.pose[0] = 20000.0
	snapshot.pose[1] = -20000.0
	snapshot.pose[3] = 8191.0
	snapshot.pose[4] = -8191.0
	var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(RagdollCodec.encode(snapshot))
	assert_almost_eq(
		decoded.pose[0],
		RagdollCodec.MAX_POSITION,
		0.001,
		"se queda en el borde positivo",
	)
	assert_almost_eq(decoded.pose[1], -8192.0, 0.001, "se queda en el borde negativo")
	assert_almost_eq(decoded.pose[3], 8191.0, 0.001, "el rango prometido cabe exacto")
	assert_almost_eq(decoded.pose[4], -8191.0, 0.001)


func test_rotation_wraps_to_the_same_angle() -> void:
	var snapshot: RagdollCodec.Snapshot = _make_snapshot(1)
	var angles: Array[float] = [0.0, 3.0, -3.0, PI, -PI, 7.5, -20.0, TAU * 3.0 + 0.25]
	for index: int in angles.size():
		snapshot.pose[index * 3 + 2] = angles[index]
	var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(RagdollCodec.encode(snapshot))
	for index: int in angles.size():
		var turn: float = angle_difference(angles[index], decoded.pose[index * 3 + 2])
		assert_lte(absf(turn), MAX_ROTATION_ERROR, "angulo %.2f" % angles[index])


func test_not_finite_values_become_zero() -> void:
	var snapshot: RagdollCodec.Snapshot = _make_snapshot(1)
	snapshot.pose[0] = NAN
	snapshot.pose[1] = INF
	snapshot.pose[2] = NAN
	var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(RagdollCodec.encode(snapshot))
	assert_eq(decoded.pose[0], 0.0)
	assert_eq(decoded.pose[1], 0.0)
	assert_eq(decoded.pose[2], 0.0)


func test_bad_data_is_rejected() -> void:
	var good: PackedByteArray = RagdollCodec.encode(_make_snapshot(1))
	assert_false(RagdollCodec.decode(PackedByteArray()).valid, "vacio")
	assert_false(RagdollCodec.decode(good.slice(0, 73)).valid, "un byte de menos")
	assert_false(RagdollCodec.decode(good, 1).valid, "no cabe desde ese punto")
	assert_false(RagdollCodec.decode(good, -1).valid, "punto de inicio negativo")
	var bad_player: PackedByteArray = good.duplicate()
	bad_player.encode_u8(0, Protocol.MAX_PLAYERS)
	assert_false(RagdollCodec.decode(bad_player).valid, "player_id fuera de rango")


func test_decodes_several_snapshots_from_one_packet() -> void:
	var first: RagdollCodec.Snapshot = _make_snapshot(4)
	var second: RagdollCodec.Snapshot = _make_snapshot(5)
	second.player_id = 2
	var packet: PackedByteArray = PackedByteArray([2])
	packet.append_array(RagdollCodec.encode(first))
	packet.append_array(RagdollCodec.encode(second))
	var decoded: RagdollCodec.Snapshot = RagdollCodec.decode(packet, 1 + RagdollCodec.SIZE)
	assert_true(decoded.valid)
	assert_eq(decoded.player_id, 2)
	assert_almost_eq(decoded.pose[0], second.pose[0], MAX_POSITION_ERROR)


func test_time_difference_survives_the_16_bit_wrap() -> void:
	assert_eq(RagdollCodec.time_diff_ms(1033, 1000), 33)
	assert_eq(RagdollCodec.time_diff_ms(1000, 1033), -33)
	assert_eq(RagdollCodec.time_diff_ms(20, 65530), 26, "la hora dio la vuelta entre los dos")
	assert_eq(RagdollCodec.time_diff_ms(65530, 20), -26)
	assert_eq(RagdollCodec.time_diff_ms(500, 500), 0)
	# Con horas de red completas (sin recortar) da lo mismo.
	assert_eq(RagdollCodec.time_diff_ms(131092, 131072 - 6), 26)


func test_encoded_time_keeps_only_16_bits() -> void:
	var snapshot: RagdollCodec.Snapshot = _make_snapshot(1)
	snapshot.time_ms = 65536 + 1234
	assert_eq(RagdollCodec.decode(RagdollCodec.encode(snapshot)).time_ms, 1234)


## Pose con posiciones repartidas por +/-3000 px y rotaciones por varias vueltas, repetible.
func _make_snapshot(seed_value: int) -> RagdollCodec.Snapshot:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var snapshot: RagdollCodec.Snapshot = RagdollCodec.Snapshot.new()
	snapshot.valid = true
	snapshot.pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		snapshot.pose[id * 3] = rng.randf_range(-3000.0, 3000.0)
		snapshot.pose[id * 3 + 1] = rng.randf_range(-3000.0, 3000.0)
		snapshot.pose[id * 3 + 2] = rng.randf_range(-10.0, 10.0)
	return snapshot


func test_packet_round_trip() -> void:
	var first: PackedByteArray = RagdollCodec.encode(_make_snapshot(1))
	var second: PackedByteArray = RagdollCodec.encode(_make_snapshot(2))
	var packet: PackedByteArray = RagdollCodec.encode_packet([first, second])
	assert_eq(packet.size(), 1 + 2 * RagdollCodec.SIZE)
	assert_eq(RagdollCodec.get_packet_count(packet), 2)
	assert_eq(packet.slice(1 + RagdollCodec.SIZE), second)


func test_bad_packets_count_as_empty() -> void:
	var one: PackedByteArray = RagdollCodec.encode_packet([RagdollCodec.encode(_make_snapshot(1))])
	assert_eq(RagdollCodec.get_packet_count(PackedByteArray()), 0, "vacio")
	assert_eq(RagdollCodec.get_packet_count(PackedByteArray([0])), 0, "sin snapshots")
	assert_eq(RagdollCodec.get_packet_count(one.slice(0, one.size() - 1)), 0, "cortado")
	var lying: PackedByteArray = one.duplicate()
	lying[0] = 2
	assert_eq(RagdollCodec.get_packet_count(lying), 0, "dice 2 y trae 1")
	var too_many: PackedByteArray = PackedByteArray([Protocol.MAX_PLAYERS + 1])
	too_many.resize(1 + (Protocol.MAX_PLAYERS + 1) * RagdollCodec.SIZE)
	assert_eq(RagdollCodec.get_packet_count(too_many), 0, "mas jugadores de los que existen")
