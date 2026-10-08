class_name WeaponMessages
extends RefCounted
## Formato de los mensajes de armas (little-endian). Los numeros de mensaje estan en Protocol
## (Protocol.Request.WEAPON_* y Protocol.Event.WEAPON_*, a partir del 80); aqui van sus bytes.
##
## Eventos del host, fiables y numerados (lo que no se puede perder):
##   WEAPON_SPAWN  17 B  arma u16, tipo u8, municion u16, x f32, y f32, hora de red a la que aparece
##                       u32 (el host lo anuncia un poco antes: aparece a la vez en todos)
##   WEAPON_REST   18 B  arma u16, hora u32, x f32, y f32, giro f32: se quedo quieta ahi. Desde ese
##                       momento el host no envia mas estado de ella
##   WEAPON_GONE    3 B  arma u16, motivo u8 (GoneReason): ya no existe
##
## Estado, no fiable (canal de estado, host -> cliente), solo de las armas sueltas que se mueven:
##   u8 marca (Protocol.STATE_PACKET_WEAPONS) | u16 hora de red (16 bits bajos) |
##   u8 (b0-b6: n; b7: alguna de estas armas acaba de chocar) | n x (arma u16, s16 x, s16 y, s16 giro)
## Posicion en cuartos de pixel y giro en 1/32767 de media vuelta, como el snapshot del ragdoll.

## Por que deja de existir un arma.
enum GoneReason {
	## Se salio de la zona de muerte del nivel.
	OUT_OF_BOUNDS = 1,
	## La quito el host a proposito (pruebas, reglas).
	REMOVED = 2,
}

const SPAWN_BYTES: int = 17
const REST_BYTES: int = 18
const GONE_BYTES: int = 3
const STATE_HEADER_BYTES: int = 4
const STATE_ENTRY_BYTES: int = 8
## Armas por paquete de estado: con 100 son 804 B, por debajo de Protocol.MAX_UNRELIABLE_BYTES.
const MAX_STATE_ENTRIES: int = 100
const STATE_COUNT_MASK: int = 0x7F
const STATE_FLAG_CONTACT: int = 0x80
const MAX_WEAPON_ID: int = 0xFFFF
const NO_WEAPON: int = 0


static func encode_spawn(spawn: Spawn) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(spawn.weapon_id & MAX_WEAPON_ID)
	buffer.put_u8(spawn.kind & 0xFF)
	buffer.put_u16(clampi(spawn.ammo, 0, 0xFFFF))
	buffer.put_float(spawn.position.x)
	buffer.put_float(spawn.position.y)
	buffer.put_u32(maxi(spawn.time_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


## Datos malformados (tamano, arma 0, tipo 0, posicion no finita) -> valid = false. Que el tipo
## exista lo decide quien lo aplica.
static func decode_spawn(data: PackedByteArray) -> Spawn:
	var result: Spawn = Spawn.new()
	if data.size() != SPAWN_BYTES:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.weapon_id = buffer.get_u16()
	result.kind = buffer.get_u8()
	result.ammo = buffer.get_u16()
	result.position = Vector2(buffer.get_float(), buffer.get_float())
	result.time_ms = buffer.get_u32()
	result.valid = (
		result.weapon_id != NO_WEAPON and result.kind != WeaponData.NO_ID
		and result.position.is_finite()
	)
	return result


static func encode_rest(rest: Rest) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(rest.weapon_id & MAX_WEAPON_ID)
	buffer.put_u32(maxi(rest.time_ms, 0) & 0xFFFFFFFF)
	buffer.put_float(rest.position.x)
	buffer.put_float(rest.position.y)
	buffer.put_float(rest.rotation)
	return buffer.data_array


static func decode_rest(data: PackedByteArray) -> Rest:
	var result: Rest = Rest.new()
	if data.size() != REST_BYTES:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.weapon_id = buffer.get_u16()
	result.time_ms = buffer.get_u32()
	result.position = Vector2(buffer.get_float(), buffer.get_float())
	result.rotation = buffer.get_float()
	result.valid = (
		result.weapon_id != NO_WEAPON and result.position.is_finite() and is_finite(result.rotation)
	)
	return result


static func encode_gone(weapon_id: int, reason: int) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(weapon_id & MAX_WEAPON_ID)
	buffer.put_u8(reason & 0xFF)
	return buffer.data_array


static func decode_gone(data: PackedByteArray) -> Gone:
	var result: Gone = Gone.new()
	if data.size() != GONE_BYTES:
		return result
	result.weapon_id = data.decode_u16(0)
	result.reason = data[2]
	result.valid = result.weapon_id != NO_WEAPON
	return result


## Paquete de estado con la posicion de las armas sueltas que se mueven a la hora `time_ms`.
## `contact`: alguna acaba de chocar (su movimiento anterior ya no sirve para adelantar el siguiente).
static func encode_state(
	time_ms: int,
	entries: Array[StateEntry],
	contact: bool = false,
) -> PackedByteArray:
	var count: int = mini(entries.size(), MAX_STATE_ENTRIES)
	var data: PackedByteArray = PackedByteArray()
	data.resize(STATE_HEADER_BYTES + count * STATE_ENTRY_BYTES)
	data.encode_u8(0, Protocol.STATE_PACKET_WEAPONS)
	data.encode_u16(1, time_ms & RagdollCodec.TIME_MASK)
	data.encode_u8(3, count | (STATE_FLAG_CONTACT if contact else 0))
	for index: int in count:
		var entry: StateEntry = entries[index]
		var at: int = STATE_HEADER_BYTES + index * STATE_ENTRY_BYTES
		data.encode_u16(at, entry.weapon_id & MAX_WEAPON_ID)
		data.encode_s16(at + 2, _pack_position(entry.position.x))
		data.encode_s16(at + 4, _pack_position(entry.position.y))
		data.encode_s16(at + 6, _pack_rotation(entry.rotation))
	return data


## Verdadero si un paquete del canal de estado es de armas (y no de snapshots de ragdoll).
static func is_state_packet(data: PackedByteArray) -> bool:
	return not data.is_empty() and data[0] == Protocol.STATE_PACKET_WEAPONS


## Paquete con un tamano que no cuadra -> valid = false.
static func decode_state(data: PackedByteArray) -> State:
	var result: State = State.new()
	if data.size() < STATE_HEADER_BYTES or not is_state_packet(data):
		return result
	var count: int = data.decode_u8(3) & STATE_COUNT_MASK
	if count > MAX_STATE_ENTRIES or data.size() != STATE_HEADER_BYTES + count * STATE_ENTRY_BYTES:
		return result
	result.valid = true
	result.time_ms = data.decode_u16(1)
	result.contact = data.decode_u8(3) & STATE_FLAG_CONTACT != 0
	for index: int in count:
		var at: int = STATE_HEADER_BYTES + index * STATE_ENTRY_BYTES
		var entry: StateEntry = StateEntry.new()
		entry.weapon_id = data.decode_u16(at)
		entry.position = Vector2(
			data.decode_s16(at + 2) / RagdollCodec.POSITION_SCALE,
			data.decode_s16(at + 4) / RagdollCodec.POSITION_SCALE,
		)
		entry.rotation = data.decode_s16(at + 6) / RagdollCodec.ROTATION_SCALE
		result.entries.append(entry)
	return result


static func _pack_position(pixels: float) -> int:
	if not is_finite(pixels):
		return 0
	return clampi(roundi(pixels * RagdollCodec.POSITION_SCALE), -32768, 32767)


static func _pack_rotation(radians: float) -> int:
	if not is_finite(radians):
		return 0
	return clampi(roundi(wrapf(radians, -PI, PI) * RagdollCodec.ROTATION_SCALE), -32767, 32767)


class Spawn:
	var valid: bool = false
	var weapon_id: int = 0
	## Id del arma en ContentDB (WeaponData.id).
	var kind: int = 0
	var ammo: int = 0
	## Donde aparece (el centro de su caja).
	var position: Vector2 = Vector2.ZERO
	## Hora de red a la que aparece.
	var time_ms: int = 0


class Rest:
	var valid: bool = false
	var weapon_id: int = 0
	## Hora de red a la que se quedo quieta.
	var time_ms: int = 0
	var position: Vector2 = Vector2.ZERO
	var rotation: float = 0.0


class Gone:
	var valid: bool = false
	var weapon_id: int = 0
	var reason: int = 0


class StateEntry:
	var weapon_id: int = 0
	var position: Vector2 = Vector2.ZERO
	var rotation: float = 0.0


class State:
	var valid: bool = false
	## Hora de red en ms, 16 bits: reconstruir con RagdollCodec.time_diff_ms.
	var time_ms: int = 0
	## Alguna de las armas del paquete acaba de chocar con algo.
	var contact: bool = false
	var entries: Array[StateEntry] = []
