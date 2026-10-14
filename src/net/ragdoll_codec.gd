class_name RagdollCodec
extends RefCounted
## Empaqueta el estado visible de un stickman en 74 bytes para enviarlo por red, y lo desempaqueta.
## Formato (little-endian), ver docs/PROTOCOL.md:
##   0  u8   player_id (0-3)
##   1  u8   vida (los snapshots de otra vida se descartan)
##   2  u16  hora de red del tick muestreado, en ms, solo los 16 bits bajos
##   4  u8   flags (ver Flag)
##   5  u8   contador de teletransportes: si cambia, el titere no interpola
##   6  u8   ultimo golpe ya aplicado por el dueno
##   7  u8   direccion del escudo en 256 pasos (0 = derecha, 64 = abajo, 128 = izquierda, 192 =
##           arriba); solo cuenta con la marca BLOCKING, si no va a 0
##   8  11 x (s16 x, s16 y, s16 rotacion), en orden de Segment.Id
## Posicion en cuartos de pixel (error maximo 0.125 px por eje, rango +/-8191 px); rotacion en
## 1/32767 de media vuelta.

const SIZE: int = 74
const HEADER_SIZE: int = 8
const SEGMENT_SIZE: int = 6
const POSITION_SCALE: float = 4.0
const ROTATION_SCALE: float = 32767.0 / PI
## Posicion mas lejana del origen que cabe (px). Lo que se salga se recorta, no da la vuelta.
const MAX_POSITION: float = 32767.0 / POSITION_SCALE
const TIME_MASK: int = 0xFFFF
const TIME_HALF_RANGE: int = 0x8000
## Pasos por vuelta de una direccion guardada en un byte (1.4 grados por paso).
const DIRECTION_STEPS: int = 256

## Bits del byte de flags. ATTACKING: durante todo un ataque (preparacion, golpe y recuperacion).
## BLOCKING: mientras el escudo se ve (levantandose o levantado); su direccion va en el byte 7.
## ARMED: mientras lleva un arma en la mano. INVINCIBLE se rellena cuando exista la invencibilidad.
## CHARGING: mientras el dueno mantiene el boton de atacar sin ataque en curso y sin arma en la
## mano (el titere hace brillar el brazo; cuanto lleva cargando lo estima contando desde que ve la
## marca). Nunca va junto con ARMED: las armas no se cargan.
enum Flag {
	GROUNDED = 1,
	FACING_LEFT = 2,
	HITSTUN = 4,
	ATTACKING = 8,
	BLOCKING = 16,
	ARMED = 32,
	INVINCIBLE = 64,
	CHARGING = 128,
}


## Toma el estado de un stickman simulado en este tick.
static func capture(stickman: Stickman, life_id: int, time_ms: int) -> Snapshot:
	var snapshot: Snapshot = Snapshot.new()
	snapshot.valid = true
	snapshot.player_id = stickman.player_id
	snapshot.life_id = life_id
	snapshot.time_ms = time_ms & TIME_MASK
	if stickman.is_grounded():
		snapshot.flags |= Flag.GROUNDED
	if stickman.facing < 0:
		snapshot.flags |= Flag.FACING_LEFT
	if stickman.is_stunned():
		snapshot.flags |= Flag.HITSTUN
	if stickman.is_attacking():
		snapshot.flags |= Flag.ATTACKING
	if stickman.is_armed():
		snapshot.flags |= Flag.ARMED
	if stickman.is_charging_punch():
		snapshot.flags |= Flag.CHARGING
	if stickman.is_shielding():
		snapshot.flags |= Flag.BLOCKING
		snapshot.shield_direction = pack_direction(stickman.get_shield_direction())
	snapshot.teleport_seq = stickman.get_pose_teleport_seq() & 0xFF
	snapshot.pose = stickman.get_pose()
	return snapshot


static func encode(snapshot: Snapshot) -> PackedByteArray:
	var data: PackedByteArray = PackedByteArray()
	data.resize(SIZE)
	data.encode_u8(0, snapshot.player_id & 0xFF)
	data.encode_u8(1, snapshot.life_id & 0xFF)
	data.encode_u16(2, snapshot.time_ms & TIME_MASK)
	data.encode_u8(4, snapshot.flags & 0xFF)
	data.encode_u8(5, snapshot.teleport_seq & 0xFF)
	data.encode_u8(6, snapshot.hit_ack & 0xFF)
	data.encode_u8(7, snapshot.shield_direction & 0xFF)
	var has_pose: bool = snapshot.pose.size() == StickmanView.POSE_FLOATS
	for id: int in Segment.COUNT:
		var at: int = HEADER_SIZE + id * SEGMENT_SIZE
		var x: float = snapshot.pose[id * 3] if has_pose else 0.0
		var y: float = snapshot.pose[id * 3 + 1] if has_pose else 0.0
		var rotation: float = snapshot.pose[id * 3 + 2] if has_pose else 0.0
		data.encode_s16(at, _pack_position(x))
		data.encode_s16(at + 2, _pack_position(y))
		data.encode_s16(at + 4, _pack_rotation(rotation))
	return data


## Lee un snapshot que empieza en `offset` (un paquete lleva varios seguidos). Datos cortos o con un
## player_id imposible -> valid = false.
static func decode(data: PackedByteArray, offset: int = 0) -> Snapshot:
	var snapshot: Snapshot = Snapshot.new()
	if offset < 0 or data.size() < offset + SIZE or data.decode_u8(offset) >= Protocol.MAX_PLAYERS:
		return snapshot
	snapshot.valid = true
	snapshot.player_id = data.decode_u8(offset)
	snapshot.life_id = data.decode_u8(offset + 1)
	snapshot.time_ms = data.decode_u16(offset + 2)
	snapshot.flags = data.decode_u8(offset + 4)
	snapshot.teleport_seq = data.decode_u8(offset + 5)
	snapshot.hit_ack = data.decode_u8(offset + 6)
	snapshot.shield_direction = data.decode_u8(offset + 7)
	snapshot.pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		var at: int = offset + HEADER_SIZE + id * SEGMENT_SIZE
		snapshot.pose[id * 3] = data.decode_s16(at) / POSITION_SCALE
		snapshot.pose[id * 3 + 1] = data.decode_s16(at + 2) / POSITION_SCALE
		snapshot.pose[id * 3 + 2] = data.decode_s16(at + 4) / ROTATION_SCALE
	return snapshot


## Junta varios snapshots ya codificados en un paquete: u8 con cuantos son + sus bytes seguidos.
static func encode_packet(snapshots: Array[PackedByteArray]) -> PackedByteArray:
	var packet: PackedByteArray = PackedByteArray([snapshots.size()])
	for snapshot: PackedByteArray in snapshots:
		packet.append_array(snapshot)
	return packet


## Cuantos snapshots lleva un paquete (el primero empieza en el byte 1), o 0 si el paquete no es
## valido: vacio, con mas jugadores de los que existen o con un tamano que no cuadra.
static func get_packet_count(packet: PackedByteArray) -> int:
	if packet.is_empty():
		return 0
	var count: int = packet[0]
	if count > Protocol.MAX_PLAYERS or packet.size() != 1 + count * SIZE:
		return 0
	return count


## Milisegundos de `earlier_ms` a `later_ms` (negativo si en realidad es anterior), con las dos horas
## en 16 bits. Vale mientras la diferencia real sea menor de 32 s.
static func time_diff_ms(later_ms: int, earlier_ms: int) -> int:
	var diff: int = (later_ms - earlier_ms) & TIME_MASK
	return diff - (TIME_MASK + 1) if diff >= TIME_HALF_RANGE else diff


## Una direccion en un byte: 256 pasos por vuelta desde la derecha, en el sentido de las agujas del
## reloj en pantalla (0 = derecha, 64 = abajo). Error maximo: medio paso, 0.7 grados. Sin direccion
## (cero o no finita) da 0.
static func pack_direction(direction: Vector2) -> int:
	if not direction.is_finite() or direction.length_squared() < 0.000001:
		return 0
	return posmod(roundi(direction.angle() * DIRECTION_STEPS / TAU), DIRECTION_STEPS)


static func unpack_direction(value: int) -> Vector2:
	return Vector2.from_angle((value & 0xFF) * TAU / DIRECTION_STEPS)


static func _pack_position(pixels: float) -> int:
	if not is_finite(pixels):
		return 0
	return clampi(roundi(pixels * POSITION_SCALE), -32768, 32767)


static func _pack_rotation(radians: float) -> int:
	if not is_finite(radians):
		return 0
	return clampi(roundi(wrapf(radians, -PI, PI) * ROTATION_SCALE), -32767, 32767)


class Snapshot:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	## Hora de red en ms, 16 bits: comparar siempre con RagdollCodec.time_diff_ms.
	var time_ms: int = 0
	var flags: int = 0
	var teleport_seq: int = 0
	var hit_ack: int = 0
	## Direccion del escudo (0-255, ver pack_direction). Solo cuenta con la marca BLOCKING.
	var shield_direction: int = 0
	## 33 numeros: x, y y rotacion global de cada segmento (lo que dibuja StickmanView.set_pose).
	var pose: PackedFloat32Array = PackedFloat32Array()


	func has_flag(flag: int) -> bool:
		return flags & flag != 0
