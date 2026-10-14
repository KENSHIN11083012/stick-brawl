extends GutTest
## Bytes de los mensajes de armas: ida y vuelta, tamanos exactos y datos rotos.

const MAX_POSITION_ERROR: float = 0.125
const MAX_ROTATION_ERROR: float = 0.0001


func test_message_numbers_start_at_80_and_do_not_collide() -> void:
	assert_eq(Protocol.Event.WEAPON_SPAWN, 80)
	assert_eq(Protocol.Event.WEAPON_REST, 81)
	assert_eq(Protocol.Event.WEAPON_GONE, 82)
	var seen: Dictionary[int, bool] = { }
	for value: int in Protocol.Event.values():
		assert_false(seen.has(value), "evento %d repetido" % value)
		seen[value] = true
	seen.clear()
	for value: int in Protocol.Request.values():
		assert_false(seen.has(value), "peticion %d repetida" % value)
		seen[value] = true


func test_spawn_round_trip() -> void:
	var spawn: WeaponMessages.Spawn = WeaponMessages.Spawn.new()
	spawn.weapon_id = 65535
	spawn.kind = 1
	spawn.ammo = 15
	spawn.position = Vector2(-431.25, -610.5)
	spawn.time_ms = 4000000000
	var data: PackedByteArray = WeaponMessages.encode_spawn(spawn)
	assert_eq(data.size(), WeaponMessages.SPAWN_BYTES)
	assert_eq(data.size(), 17)
	var decoded: WeaponMessages.Spawn = WeaponMessages.decode_spawn(data)
	assert_true(decoded.valid)
	assert_eq(decoded.weapon_id, 65535)
	assert_eq(decoded.kind, 1)
	assert_eq(decoded.ammo, 15)
	assert_eq(decoded.position, Vector2(-431.25, -610.5))
	assert_eq(decoded.time_ms, 4000000000)


func test_spawn_rejects_broken_data() -> void:
	var spawn: WeaponMessages.Spawn = WeaponMessages.Spawn.new()
	spawn.weapon_id = 3
	spawn.kind = 1
	var good: PackedByteArray = WeaponMessages.encode_spawn(spawn)
	assert_true(WeaponMessages.decode_spawn(good).valid)
	assert_false(WeaponMessages.decode_spawn(good.slice(0, 16)).valid, "corto")
	assert_false(WeaponMessages.decode_spawn(PackedByteArray()).valid, "vacio")
	spawn.weapon_id = 0
	assert_false(WeaponMessages.decode_spawn(WeaponMessages.encode_spawn(spawn)).valid, "arma 0")
	spawn.weapon_id = 3
	spawn.kind = 0
	assert_false(WeaponMessages.decode_spawn(WeaponMessages.encode_spawn(spawn)).valid, "tipo 0")
	spawn.kind = 1
	spawn.position = Vector2(NAN, 0.0)
	assert_false(WeaponMessages.decode_spawn(WeaponMessages.encode_spawn(spawn)).valid, "NaN")


func test_rest_round_trip_is_exact() -> void:
	var rest: WeaponMessages.Rest = WeaponMessages.Rest.new()
	rest.weapon_id = 12
	rest.time_ms = 123456
	rest.position = Vector2(100.125, -9.0)
	rest.rotation = -1.5
	var data: PackedByteArray = WeaponMessages.encode_rest(rest)
	assert_eq(data.size(), WeaponMessages.REST_BYTES)
	var decoded: WeaponMessages.Rest = WeaponMessages.decode_rest(data)
	assert_true(decoded.valid)
	assert_eq(decoded.weapon_id, 12)
	assert_eq(decoded.time_ms, 123456)
	assert_eq(decoded.position, Vector2(100.125, -9.0))
	assert_eq(decoded.rotation, -1.5)
	assert_false(WeaponMessages.decode_rest(data.slice(1)).valid)
	rest.rotation = INF
	assert_false(WeaponMessages.decode_rest(WeaponMessages.encode_rest(rest)).valid)


func test_gone_round_trip() -> void:
	var data: PackedByteArray = WeaponMessages.encode_gone(
		700,
		WeaponMessages.GoneReason.OUT_OF_BOUNDS,
	)
	assert_eq(data.size(), WeaponMessages.GONE_BYTES)
	var decoded: WeaponMessages.Gone = WeaponMessages.decode_gone(data)
	assert_true(decoded.valid)
	assert_eq(decoded.weapon_id, 700)
	assert_eq(decoded.reason, WeaponMessages.GoneReason.OUT_OF_BOUNDS)
	assert_false(WeaponMessages.decode_gone(PackedByteArray([1, 2])).valid)
	assert_false(WeaponMessages.decode_gone(WeaponMessages.encode_gone(0, 1)).valid, "arma 0")


func test_state_packet_round_trip() -> void:
	var entries: Array[WeaponMessages.StateEntry] = []
	for index: int in 3:
		var entry: WeaponMessages.StateEntry = WeaponMessages.StateEntry.new()
		entry.weapon_id = 10 + index
		entry.position = Vector2(-500.3 + 250.7 * index, -610.1 + 33.3 * index)
		entry.rotation = -3.0 + 2.9 * index
		entries.append(entry)
	var data: PackedByteArray = WeaponMessages.encode_state(70000, entries)
	assert_eq(data.size(), WeaponMessages.STATE_HEADER_BYTES + 3 * WeaponMessages.STATE_ENTRY_BYTES)
	assert_eq(data.size(), 28)
	assert_true(WeaponMessages.is_state_packet(data))
	var decoded: WeaponMessages.State = WeaponMessages.decode_state(data)
	assert_true(decoded.valid)
	assert_eq(decoded.time_ms, 70000 & 0xFFFF, "la hora viaja en 16 bits")
	assert_eq(decoded.entries.size(), 3)
	for index: int in 3:
		assert_eq(decoded.entries[index].weapon_id, 10 + index)
		assert_almost_eq(
			decoded.entries[index].position.x,
			entries[index].position.x,
			MAX_POSITION_ERROR,
		)
		assert_almost_eq(
			decoded.entries[index].position.y,
			entries[index].position.y,
			MAX_POSITION_ERROR,
		)
		assert_almost_eq(
			decoded.entries[index].rotation,
			entries[index].rotation,
			MAX_ROTATION_ERROR,
		)


func test_state_packet_carries_the_contact_flag_apart_from_the_count() -> void:
	var entries: Array[WeaponMessages.StateEntry] = []
	for index: int in WeaponMessages.MAX_STATE_ENTRIES:
		var entry: WeaponMessages.StateEntry = WeaponMessages.StateEntry.new()
		entry.weapon_id = index + 1
		entries.append(entry)
	var plain: WeaponMessages.State = WeaponMessages.decode_state(
		WeaponMessages.encode_state(9, entries),
	)
	var contact: WeaponMessages.State = WeaponMessages.decode_state(
		WeaponMessages.encode_state(9, entries, true),
	)
	assert_true(plain.valid and contact.valid)
	assert_false(plain.contact)
	assert_true(contact.contact)
	assert_eq(plain.entries.size(), WeaponMessages.MAX_STATE_ENTRIES)
	assert_eq(
		contact.entries.size(),
		WeaponMessages.MAX_STATE_ENTRIES,
		"la marca no cambia la cuenta",
	)
	assert_lte(WeaponMessages.MAX_STATE_ENTRIES, WeaponMessages.STATE_COUNT_MASK)


func test_state_packet_is_never_mistaken_for_ragdoll_snapshots() -> void:
	var none: Array[WeaponMessages.StateEntry] = []
	var data: PackedByteArray = WeaponMessages.encode_state(1, none)
	assert_eq(data[0], Protocol.STATE_PACKET_WEAPONS)
	assert_gt(Protocol.STATE_PACKET_WEAPONS, Protocol.MAX_PLAYERS, "no es una cuenta de snapshots")
	assert_eq(RagdollCodec.get_packet_count(data), 0)
	var snapshots: Array[PackedByteArray] = []
	assert_false(WeaponMessages.is_state_packet(RagdollCodec.encode_packet(snapshots)))
	assert_false(WeaponMessages.is_state_packet(PackedByteArray()))


func test_state_packet_rejects_broken_sizes_and_fits_the_limit() -> void:
	var entries: Array[WeaponMessages.StateEntry] = []
	for index: int in 150:
		var entry: WeaponMessages.StateEntry = WeaponMessages.StateEntry.new()
		entry.weapon_id = index + 1
		entries.append(entry)
	var data: PackedByteArray = WeaponMessages.encode_state(5, entries)
	assert_lte(data.size(), Protocol.MAX_UNRELIABLE_BYTES, "nunca pasa del tope no fiable")
	assert_eq(WeaponMessages.decode_state(data).entries.size(), WeaponMessages.MAX_STATE_ENTRIES)
	assert_false(WeaponMessages.decode_state(data.slice(0, data.size() - 1)).valid, "cortado")
	assert_false(WeaponMessages.decode_state(PackedByteArray([1, 2, 3, 4])).valid, "sin marca")
	data[3] = 3
	assert_false(WeaponMessages.decode_state(data).valid, "la cuenta no cuadra con el tamano")


func test_state_positions_out_of_range_are_clamped_not_wrapped() -> void:
	var entry: WeaponMessages.StateEntry = WeaponMessages.StateEntry.new()
	entry.weapon_id = 1
	entry.position = Vector2(20000.0, NAN)
	var entries: Array[WeaponMessages.StateEntry] = [entry]
	var decoded: WeaponMessages.State = WeaponMessages.decode_state(
		WeaponMessages.encode_state(0, entries),
	)
	assert_almost_eq(decoded.entries[0].position.x, RagdollCodec.MAX_POSITION, 0.01)
	assert_eq(decoded.entries[0].position.y, 0.0)
