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
##   WEAPON_PICKED  6 B  arma u16, jugador u8, vida u8, municion u16: ese jugador la lleva
##   WEAPON_DROPPED 34 B arma u16, jugador u8 (quien la llevaba), marcas u8 (b0 lanzada: hace dano),
##                       municion u16, x f32, y f32, giro f32, vx f32, vy f32, velocidad de giro f32,
##                       hora u32: vuelve a estar suelta, con esa posicion y esa velocidad
##   WEAPON_SAFE    3 B  arma u16, motivo u8 (SafeReason): el arma lanzada ya no hace dano
##   WEAPON_SHOT   29 B  arma u16, jugador u8 (quien dispara, o quien devuelve la bala), marcas u8
##                       (b0 bala devuelta por un escudo, b1 dio en algo), numero de disparo u16,
##                       municion que queda u16 (ABSOLUTA), origen f32 x, f32 y, direccion f32 x,
##                       f32 y, distancia f32 (hasta donde llega el trazo), victima u8 (255 = nadie)
##                       Con la marca b3 (bala que rebota) detras van: n u8 (1 a 8) y n x (f32 x, f32 y):
##                       los puntos de rebote y, el ultimo, donde acaba (30 + 8n bytes). La distancia
##                       es el recorrido entero y la direccion, la del primer tramo.
##
##   WEAPON_WAKE   10 B  arma u16, vx f32, vy f32: una bala empujo esa arma suelta (si estaba quieta,
##                       vuelve a moverse; la velocidad es la que el host le dio)
##
## Peticiones al host, fiables (si no valen se descartan en silencio):
##   WEAPON_PICKUP  4 B  jugador u8, vida u8, arma u16
##   WEAPON_THROW  12 B  jugador u8, vida u8, arma u16, direccion f32 x, f32 y
##   WEAPON_FIRE   30 B  jugador u8, vida u8, arma u16, numero de disparo u16, orden u16 (el numero
##                       de perdigon del disparo; con la marca b15, una bala de rafaga de orden 1 en
##                       adelante: b8-b14 el orden de la bala y b0-b7 el perdigon), origen f32 x, f32 y,
##                       direccion f32 x, f32 y, distancia f32 (donde
##                       acaba la bala segun el tirador; en una bala que rebota, el recorrido entero),
##                       victima u8 (255 = nadie) y su vida u8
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

## Por que un arma lanzada deja de hacer dano.
enum SafeReason {
	## Toco el mundo.
	LANDED = 1,
	## Dio a un jugador (le hiciera dano o lo parase su escudo).
	HIT = 2,
	## Paso su tiempo en el aire.
	TIMEOUT = 3,
}

const SPAWN_BYTES: int = 17
const PICKED_BYTES: int = 6
const DROPPED_BYTES: int = 34
const SAFE_BYTES: int = 3
const PICKUP_REQUEST_BYTES: int = 4
const THROW_REQUEST_BYTES: int = 12
const FIRE_REQUEST_BYTES: int = 30
const WAKE_BYTES: int = 10
const SHOT_BYTES: int = 29
const SHOT_FLAG_REFLECTED: int = 1
const SHOT_FLAG_IMPACT: int = 2
## El perdigon no es el primero de su disparo: trazo sin fogonazo ni sonido.
const SHOT_FLAG_FOLLOW_UP: int = 4
## La bala rebota: el aviso lleva el recorrido (puntos) detras de los 29 bytes de siempre.
const SHOT_FLAG_PATH: int = 8
const SHOT_PATH_HEADER_BYTES: int = 1
const SHOT_PATH_POINT_BYTES: int = 8
const MAX_PATH_POINTS: int = 8
## Campo "orden" de una peticion de disparo (u16). Sin la marca b15 es el numero de perdigon, tal cual.
## Con la marca (bala de rafaga de orden 1 o mas): b8-b14 el orden de la bala y b0-b7 el perdigon.
const FIRE_BURST_FLAG: int = 0x8000
const FIRE_BURST_SHIFT: int = 8
const FIRE_BURST_MASK: int = 0x7F
const FIRE_PELLET_MASK: int = 0xFF
const NO_PLAYER: int = -1
const DROPPED_FLAG_THROWN: int = 1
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


static func encode_wake(weapon_id: int, velocity: Vector2) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(weapon_id & MAX_WEAPON_ID)
	buffer.put_float(velocity.x)
	buffer.put_float(velocity.y)
	return buffer.data_array


static func decode_wake(data: PackedByteArray) -> Wake:
	var result: Wake = Wake.new()
	if data.size() != WAKE_BYTES:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.weapon_id = buffer.get_u16()
	result.velocity = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = result.weapon_id != NO_WEAPON and result.velocity.is_finite()
	return result


static func encode_picked(picked: Picked) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(picked.weapon_id & MAX_WEAPON_ID)
	buffer.put_u8(picked.player_id & 0xFF)
	buffer.put_u8(picked.life_id & 0xFF)
	buffer.put_u16(clampi(picked.ammo, 0, 0xFFFF))
	return buffer.data_array


static func decode_picked(data: PackedByteArray) -> Picked:
	var result: Picked = Picked.new()
	if data.size() != PICKED_BYTES or data[2] >= Protocol.MAX_PLAYERS:
		return result
	result.weapon_id = data.decode_u16(0)
	result.player_id = data[2]
	result.life_id = data[3]
	result.ammo = data.decode_u16(4)
	result.valid = result.weapon_id != NO_WEAPON
	return result


static func encode_dropped(dropped: Dropped) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(dropped.weapon_id & MAX_WEAPON_ID)
	buffer.put_u8(Protocol.NONE_BYTE if dropped.player_id < 0 else dropped.player_id)
	buffer.put_u8(DROPPED_FLAG_THROWN if dropped.thrown else 0)
	buffer.put_u16(clampi(dropped.ammo, 0, 0xFFFF))
	buffer.put_float(dropped.position.x)
	buffer.put_float(dropped.position.y)
	buffer.put_float(dropped.rotation)
	buffer.put_float(dropped.velocity.x)
	buffer.put_float(dropped.velocity.y)
	buffer.put_float(dropped.spin)
	buffer.put_u32(maxi(dropped.time_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


static func decode_dropped(data: PackedByteArray) -> Dropped:
	var result: Dropped = Dropped.new()
	if data.size() != DROPPED_BYTES:
		return result
	if data[2] >= Protocol.MAX_PLAYERS and data[2] != Protocol.NONE_BYTE:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.weapon_id = buffer.get_u16()
	var player_byte: int = buffer.get_u8()
	result.player_id = -1 if player_byte == Protocol.NONE_BYTE else player_byte
	result.thrown = buffer.get_u8() & DROPPED_FLAG_THROWN != 0
	result.ammo = buffer.get_u16()
	result.position = Vector2(buffer.get_float(), buffer.get_float())
	result.rotation = buffer.get_float()
	result.velocity = Vector2(buffer.get_float(), buffer.get_float())
	result.spin = buffer.get_float()
	result.time_ms = buffer.get_u32()
	result.valid = (
		result.weapon_id != NO_WEAPON and result.position.is_finite()
		and result.velocity.is_finite() and is_finite(result.rotation) and is_finite(result.spin)
	)
	return result


static func encode_safe(weapon_id: int, reason: int) -> PackedByteArray:
	return encode_gone(weapon_id, reason)


## Devuelve un Gone con el motivo (SafeReason) en `reason`.
static func decode_safe(data: PackedByteArray) -> Gone:
	return decode_gone(data)


static func encode_pickup_request(player_id: int, life_id: int, weapon_id: int) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(player_id & 0xFF)
	buffer.put_u8(life_id & 0xFF)
	buffer.put_u16(weapon_id & MAX_WEAPON_ID)
	return buffer.data_array


static func decode_pickup_request(data: PackedByteArray) -> HolderRequest:
	var result: HolderRequest = HolderRequest.new()
	if data.size() != PICKUP_REQUEST_BYTES or data[0] >= Protocol.MAX_PLAYERS:
		return result
	result.player_id = data[0]
	result.life_id = data[1]
	result.weapon_id = data.decode_u16(2)
	result.valid = result.weapon_id != NO_WEAPON
	return result


static func encode_throw_request(
	player_id: int,
	life_id: int,
	weapon_id: int,
	direction: Vector2,
) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(player_id & 0xFF)
	buffer.put_u8(life_id & 0xFF)
	buffer.put_u16(weapon_id & MAX_WEAPON_ID)
	buffer.put_float(direction.x)
	buffer.put_float(direction.y)
	return buffer.data_array


## La direccion no se comprueba aqui (que sea finita y no nula lo mira quien valida la peticion).
static func decode_throw_request(data: PackedByteArray) -> HolderRequest:
	var result: HolderRequest = HolderRequest.new()
	if data.size() != THROW_REQUEST_BYTES or data[0] >= Protocol.MAX_PLAYERS:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.player_id = buffer.get_u8()
	result.life_id = buffer.get_u8()
	result.weapon_id = buffer.get_u16()
	result.direction = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = result.weapon_id != NO_WEAPON
	return result


static func encode_fire_request(fire: Fire) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(fire.player_id & 0xFF)
	buffer.put_u8(fire.life_id & 0xFF)
	buffer.put_u16(fire.weapon_id & MAX_WEAPON_ID)
	buffer.put_u16(fire.shot_seq & 0xFFFF)
	buffer.put_u16(_pack_order(fire.pellet, fire.burst))
	buffer.put_float(fire.origin.x)
	buffer.put_float(fire.origin.y)
	buffer.put_float(fire.direction.x)
	buffer.put_float(fire.direction.y)
	buffer.put_float(fire.distance)
	buffer.put_u8(Protocol.NONE_BYTE if fire.victim_id < 0 else fire.victim_id)
	buffer.put_u8(fire.victim_life & 0xFF)
	return buffer.data_array


## Datos malformados (tamano, jugador o victima imposibles, numero de disparo 0, origen o distancia
## no finitos) -> valid = false. La direccion la mira quien valida el disparo.
static func decode_fire_request(data: PackedByteArray) -> Fire:
	var result: Fire = Fire.new()
	if data.size() != FIRE_REQUEST_BYTES or data[0] >= Protocol.MAX_PLAYERS:
		return result
	if data[28] >= Protocol.MAX_PLAYERS and data[28] != Protocol.NONE_BYTE:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.player_id = buffer.get_u8()
	result.life_id = buffer.get_u8()
	result.weapon_id = buffer.get_u16()
	result.shot_seq = buffer.get_u16()
	var order: int = buffer.get_u16()
	if order & FIRE_BURST_FLAG != 0:
		result.pellet = order & FIRE_PELLET_MASK
		result.burst = (order >> FIRE_BURST_SHIFT) & FIRE_BURST_MASK
	else:
		result.pellet = order
	result.origin = Vector2(buffer.get_float(), buffer.get_float())
	result.direction = Vector2(buffer.get_float(), buffer.get_float())
	result.distance = buffer.get_float()
	var victim_byte: int = buffer.get_u8()
	result.victim_id = NO_PLAYER if victim_byte == Protocol.NONE_BYTE else victim_byte
	result.victim_life = buffer.get_u8()
	result.valid = (
		result.weapon_id != NO_WEAPON and result.shot_seq > 0 and result.origin.is_finite()
		and is_finite(result.distance) and result.distance >= 0.0
	)
	return result


static func encode_shot(shot: Shot) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(shot.weapon_id & MAX_WEAPON_ID)
	buffer.put_u8(shot.player_id & 0xFF)
	var flags: int = SHOT_FLAG_REFLECTED if shot.reflected else 0
	if shot.impact:
		flags |= SHOT_FLAG_IMPACT
	if shot.follow_up:
		flags |= SHOT_FLAG_FOLLOW_UP
	var path_count: int = mini(shot.points.size(), MAX_PATH_POINTS)
	if path_count > 0:
		flags |= SHOT_FLAG_PATH
	buffer.put_u8(flags)
	buffer.put_u16(shot.shot_seq & 0xFFFF)
	buffer.put_u16(clampi(shot.ammo, 0, 0xFFFF))
	buffer.put_float(shot.origin.x)
	buffer.put_float(shot.origin.y)
	buffer.put_float(shot.direction.x)
	buffer.put_float(shot.direction.y)
	buffer.put_float(shot.distance)
	buffer.put_u8(Protocol.NONE_BYTE if shot.victim_id < 0 else shot.victim_id)
	if path_count > 0:
		buffer.put_u8(path_count)
		for index: int in path_count:
			buffer.put_float(shot.points[index].x)
			buffer.put_float(shot.points[index].y)
	return buffer.data_array


static func decode_shot(data: PackedByteArray) -> Shot:
	var result: Shot = Shot.new()
	if data.size() < SHOT_BYTES or data[2] >= Protocol.MAX_PLAYERS:
		return result
	var has_path: bool = data[3] & SHOT_FLAG_PATH != 0
	if not has_path and data.size() != SHOT_BYTES:
		return result
	var path_count: int = 0
	if has_path:
		if data.size() < SHOT_BYTES + SHOT_PATH_HEADER_BYTES:
			return result
		path_count = data[SHOT_BYTES]
		var expected: int = SHOT_BYTES + SHOT_PATH_HEADER_BYTES + path_count * SHOT_PATH_POINT_BYTES
		if path_count < 1 or path_count > MAX_PATH_POINTS or data.size() != expected:
			return result
	if data[28] >= Protocol.MAX_PLAYERS and data[28] != Protocol.NONE_BYTE:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.weapon_id = buffer.get_u16()
	result.player_id = buffer.get_u8()
	var flags: int = buffer.get_u8()
	result.reflected = flags & SHOT_FLAG_REFLECTED != 0
	result.impact = flags & SHOT_FLAG_IMPACT != 0
	result.follow_up = flags & SHOT_FLAG_FOLLOW_UP != 0
	result.shot_seq = buffer.get_u16()
	result.ammo = buffer.get_u16()
	result.origin = Vector2(buffer.get_float(), buffer.get_float())
	result.direction = Vector2(buffer.get_float(), buffer.get_float())
	result.distance = buffer.get_float()
	var victim_byte: int = buffer.get_u8()
	result.victim_id = NO_PLAYER if victim_byte == Protocol.NONE_BYTE else victim_byte
	result.valid = (
		result.weapon_id != NO_WEAPON and result.origin.is_finite()
		and result.direction.is_finite() and is_finite(result.distance)
	)
	if path_count > 0:
		buffer.get_u8()
	for index: int in path_count:
		var point: Vector2 = Vector2(buffer.get_float(), buffer.get_float())
		if not point.is_finite():
			result.valid = false
		result.points.append(point)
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


static func _pack_order(pellet: int, burst: int) -> int:
	if burst <= 0:
		return pellet & 0xFFFF
	return FIRE_BURST_FLAG | ((burst & FIRE_BURST_MASK) << FIRE_BURST_SHIFT) | (
		pellet & FIRE_PELLET_MASK
	)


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


class Wake:
	var valid: bool = false
	var weapon_id: int = 0
	var velocity: Vector2 = Vector2.ZERO


class Picked:
	var valid: bool = false
	var weapon_id: int = 0
	var player_id: int = 0
	var life_id: int = 0
	var ammo: int = 0


class Dropped:
	var valid: bool = false
	var weapon_id: int = 0
	## Quien la llevaba, o -1.
	var player_id: int = -1
	## Lanzada: hace dano al primer rival que toque hasta que llegue su WEAPON_SAFE.
	var thrown: bool = false
	var ammo: int = 0
	## Centro de su caja, giro y velocidades con que queda suelta.
	var position: Vector2 = Vector2.ZERO
	var rotation: float = 0.0
	var velocity: Vector2 = Vector2.ZERO
	var spin: float = 0.0
	## Hora de red a la que quedo suelta.
	var time_ms: int = 0


## Peticion de un jugador sobre un arma: recogerla, o lanzarla hacia `direction`.
class HolderRequest:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	var weapon_id: int = 0
	var direction: Vector2 = Vector2.ZERO


## Peticion de disparo: lo que el tirador vio al apretar el gatillo.
class Fire:
	extends HolderRequest

	## Numero de disparo del tirador (1-65535): con el se reconoce su propio disparo al volver.
	var shot_seq: int = 0
	## Que perdigon de su disparo es (0 = el primero, que gasta la municion y abre la cadencia).
	var pellet: int = 0
	## Que bala de la rafaga es (0 = la primera, la unica de un arma sin rafaga).
	var burst: int = 0
	## Boca del canon.
	var origin: Vector2 = Vector2.ZERO
	## Hasta donde llego la bala en la pantalla del tirador (px desde el origen).
	var distance: float = 0.0
	## A quien dice que dio y en que vida, o NO_PLAYER.
	var victim_id: int = NO_PLAYER
	var victim_life: int = 0


## Un disparo aceptado por el host, o una bala devuelta por un escudo.
class Shot:
	var valid: bool = false
	var weapon_id: int = 0
	## Quien dispara o, si es una bala devuelta, quien la devuelve.
	var player_id: int = 0
	var reflected: bool = false
	## La bala dio en algo (mundo o jugador): hay chispa donde acaba.
	var impact: bool = false
	## Perdigon que no es el primero de su disparo (escopeta): sin fogonazo ni sonido.
	var follow_up: bool = false
	var shot_seq: int = 0
	## Municion ABSOLUTA que le queda al arma tras este disparo.
	var ammo: int = 0
	var origin: Vector2 = Vector2.ZERO
	var direction: Vector2 = Vector2.RIGHT
	var distance: float = 0.0
	var victim_id: int = NO_PLAYER
	## (Bala que rebota) Los puntos de rebote y, el ultimo, donde acaba. Vacio en las demas.
	var points: PackedVector2Array = PackedVector2Array()


	## Donde acaba el trazo.
	func get_end() -> Vector2:
		if not points.is_empty():
			return points[points.size() - 1]
		return origin + direction * distance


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
