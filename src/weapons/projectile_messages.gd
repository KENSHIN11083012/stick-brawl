class_name ProjectileMessages
extends RefCounted
## Formato de los mensajes de los proyectiles y sus explosiones (little-endian). Los numeros de
## mensaje estan en Protocol (Request.WEAPON_LAUNCH y Event.PROJECTILE_*: 87, 88, 89 y 92; el 90 y
## el 91 son de las habilidades); aqui van sus bytes.
##
## Peticion al host, fiable (si no vale se descarta en silencio):
##   WEAPON_LAUNCH     22 B  jugador u8, vida u8, arma u16, numero de disparo u16, origen f32 x,
##                           f32 y (la boca del canon), direccion f32 x, f32 y
##
## Eventos del host, fiables y numerados:
##   PROJECTILE_FIRED  30 B  proyectil u16, arma u16, tipo de arma u8, jugador u8 (quien dispara;
##                           255 = nadie), numero de disparo u16, municion que queda u16
##                           (ABSOLUTA), origen f32 x, f32 y, velocidad f32 x, f32 y, hora de red
##                           u32 a la que sale: el primer tramo de su trayectoria
##   PROJECTILE_BOUNCE 24 B  proyectil u16, indice del tramo u8 (1 = el primer rebote), marcas u8
##                           (b0 rueda), origen f32 x, f32 y, velocidad f32 x, f32 y, hora de red
##                           u32 a la que empieza: un tramo nuevo de su trayectoria
##   PROJECTILE_END    16 B  proyectil u16, tipo de arma u8, motivo u8 (EndReason), x f32, y f32
##                           (donde acaba: el centro de la explosion), hora de red u32
##   PROJECTILE_STUCK  28 B  proyectil u16, jugador u8 (a quien se pega; 255 = al mundo), vida u8,
##                           x f32, y f32 (donde se clavo), direccion f32 x, f32 y (hacia donde
##                           empuja), hora de red u32 a la que se pego, hora de red u32 a la que
##                           explota

## Por que deja de existir un proyectil. Del 1 al 4 hay explosion; del 5 en adelante, no.
enum EndReason {
	## Choco con el mundo.
	WORLD = 1,
	## Choco con un jugador.
	PLAYER = 2,
	## Se le acabo la mecha.
	FUSE = 3,
	## Se le acabo el tiempo pegado a algo (propulsor).
	STUCK_TIMEOUT = 4,
	## Se salio de la zona de muerte del nivel.
	OUT_OF_BOUNDS = 5,
	## Desaparecio el jugador al que iba pegado.
	CARRIER_GONE = 6,
	## Lo quito el host a proposito (pruebas, reglas).
	REMOVED = 7,
}

const LAUNCH_REQUEST_BYTES: int = 22
const FIRED_BYTES: int = 30
const BOUNCE_BYTES: int = 24
const END_BYTES: int = 16
const STUCK_BYTES: int = 28
const BOUNCE_FLAG_RESTING: int = 1
const MAX_PROJECTILE_ID: int = 0xFFFF
const NO_PROJECTILE: int = 0
const NO_PLAYER: int = -1


## Verdadero si un proyectil que acaba por ese motivo explota.
static func is_explosion(reason: int) -> bool:
	return reason >= EndReason.WORLD and reason <= EndReason.STUCK_TIMEOUT


static func encode_launch_request(launch: Launch) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(launch.player_id & 0xFF)
	buffer.put_u8(launch.life_id & 0xFF)
	buffer.put_u16(launch.weapon_id & WeaponMessages.MAX_WEAPON_ID)
	buffer.put_u16(launch.shot_seq & 0xFFFF)
	buffer.put_float(launch.origin.x)
	buffer.put_float(launch.origin.y)
	buffer.put_float(launch.direction.x)
	buffer.put_float(launch.direction.y)
	return buffer.data_array


## Datos malformados (tamano, jugador imposible, arma 0, numero de disparo 0, origen no finito)
## -> valid = false. La direccion la mira quien valida el disparo.
static func decode_launch_request(data: PackedByteArray) -> Launch:
	var result: Launch = Launch.new()
	if data.size() != LAUNCH_REQUEST_BYTES or data[0] >= Protocol.MAX_PLAYERS:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.player_id = buffer.get_u8()
	result.life_id = buffer.get_u8()
	result.weapon_id = buffer.get_u16()
	result.shot_seq = buffer.get_u16()
	result.origin = Vector2(buffer.get_float(), buffer.get_float())
	result.direction = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = (
		result.weapon_id != WeaponMessages.NO_WEAPON
		and result.shot_seq > 0 and result.origin.is_finite()
	)
	return result


static func encode_fired(fired: Fired) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(fired.projectile_id & MAX_PROJECTILE_ID)
	buffer.put_u16(fired.weapon_id & WeaponMessages.MAX_WEAPON_ID)
	buffer.put_u8(fired.kind & 0xFF)
	buffer.put_u8(Protocol.NONE_BYTE if fired.player_id < 0 else fired.player_id)
	buffer.put_u16(fired.shot_seq & 0xFFFF)
	buffer.put_u16(clampi(fired.ammo, 0, 0xFFFF))
	buffer.put_float(fired.origin.x)
	buffer.put_float(fired.origin.y)
	buffer.put_float(fired.velocity.x)
	buffer.put_float(fired.velocity.y)
	buffer.put_u32(maxi(fired.time_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


## Datos malformados (tamano, proyectil 0, tipo 0, jugador imposible, origen o velocidad no
## finitos) -> valid = false. Que el tipo exista y sea un lanzador lo decide quien lo aplica.
static func decode_fired(data: PackedByteArray) -> Fired:
	var result: Fired = Fired.new()
	if data.size() != FIRED_BYTES:
		return result
	if data[5] >= Protocol.MAX_PLAYERS and data[5] != Protocol.NONE_BYTE:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.projectile_id = buffer.get_u16()
	result.weapon_id = buffer.get_u16()
	result.kind = buffer.get_u8()
	var player_byte: int = buffer.get_u8()
	result.player_id = NO_PLAYER if player_byte == Protocol.NONE_BYTE else player_byte
	result.shot_seq = buffer.get_u16()
	result.ammo = buffer.get_u16()
	result.origin = Vector2(buffer.get_float(), buffer.get_float())
	result.velocity = Vector2(buffer.get_float(), buffer.get_float())
	result.time_ms = buffer.get_u32()
	result.valid = (
		result.projectile_id != NO_PROJECTILE and result.kind != WeaponData.NO_ID
		and result.origin.is_finite() and result.velocity.is_finite()
	)
	return result


static func encode_bounce(bounce: Bounce) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(bounce.projectile_id & MAX_PROJECTILE_ID)
	buffer.put_u8(clampi(bounce.index, 0, 0xFF))
	buffer.put_u8(BOUNCE_FLAG_RESTING if bounce.resting else 0)
	buffer.put_float(bounce.origin.x)
	buffer.put_float(bounce.origin.y)
	buffer.put_float(bounce.velocity.x)
	buffer.put_float(bounce.velocity.y)
	buffer.put_u32(maxi(bounce.time_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


## Datos malformados (tamano, proyectil 0, tramo 0 o mas alla del ultimo posible, origen o velocidad
## no finitos) -> valid = false.
static func decode_bounce(data: PackedByteArray) -> Bounce:
	var result: Bounce = Bounce.new()
	if data.size() != BOUNCE_BYTES:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.projectile_id = buffer.get_u16()
	result.index = buffer.get_u8()
	result.resting = buffer.get_u8() & BOUNCE_FLAG_RESTING != 0
	result.origin = Vector2(buffer.get_float(), buffer.get_float())
	result.velocity = Vector2(buffer.get_float(), buffer.get_float())
	result.time_ms = buffer.get_u32()
	result.valid = (
		result.projectile_id != NO_PROJECTILE and result.index >= 1
		and result.index < ProjectilePath.MAX_LEGS
		and result.origin.is_finite() and result.velocity.is_finite()
	)
	return result


static func encode_end(end: End) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(end.projectile_id & MAX_PROJECTILE_ID)
	buffer.put_u8(end.kind & 0xFF)
	buffer.put_u8(end.reason & 0xFF)
	buffer.put_float(end.position.x)
	buffer.put_float(end.position.y)
	buffer.put_u32(maxi(end.time_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


## Datos malformados (tamano, proyectil 0, tipo 0, motivo desconocido, posicion no finita) ->
## valid = false.
static func decode_end(data: PackedByteArray) -> End:
	var result: End = End.new()
	if data.size() != END_BYTES:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.projectile_id = buffer.get_u16()
	result.kind = buffer.get_u8()
	result.reason = buffer.get_u8()
	result.position = Vector2(buffer.get_float(), buffer.get_float())
	result.time_ms = buffer.get_u32()
	result.valid = (
		result.projectile_id != NO_PROJECTILE and result.kind != WeaponData.NO_ID
		and EndReason.values().has(result.reason) and result.position.is_finite()
	)
	return result


static func encode_stuck(stuck: Stuck) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(stuck.projectile_id & MAX_PROJECTILE_ID)
	buffer.put_u8(Protocol.NONE_BYTE if stuck.player_id < 0 else stuck.player_id)
	buffer.put_u8(stuck.life_id & 0xFF)
	buffer.put_float(stuck.position.x)
	buffer.put_float(stuck.position.y)
	buffer.put_float(stuck.direction.x)
	buffer.put_float(stuck.direction.y)
	buffer.put_u32(maxi(stuck.time_ms, 0) & 0xFFFFFFFF)
	buffer.put_u32(maxi(stuck.until_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


## Datos malformados (tamano, proyectil 0, jugador imposible, posicion o direccion no finitas,
## direccion nula) -> valid = false.
static func decode_stuck(data: PackedByteArray) -> Stuck:
	var result: Stuck = Stuck.new()
	if data.size() != STUCK_BYTES:
		return result
	if data[2] >= Protocol.MAX_PLAYERS and data[2] != Protocol.NONE_BYTE:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.projectile_id = buffer.get_u16()
	var player_byte: int = buffer.get_u8()
	result.player_id = NO_PLAYER if player_byte == Protocol.NONE_BYTE else player_byte
	result.life_id = buffer.get_u8()
	result.position = Vector2(buffer.get_float(), buffer.get_float())
	result.direction = Vector2(buffer.get_float(), buffer.get_float())
	result.time_ms = buffer.get_u32()
	result.until_ms = buffer.get_u32()
	result.valid = (
		result.projectile_id != NO_PROJECTILE and result.position.is_finite()
		and result.direction.is_finite() and result.direction.length_squared() > 0.0001
	)
	return result


## Peticion de lanzar el proyectil del arma que lleva un jugador.
class Launch:
	extends WeaponMessages.HolderRequest

	## Numero de disparo del tirador (1-65535).
	var shot_seq: int = 0
	## De donde sale: la boca del canon.
	var origin: Vector2 = Vector2.ZERO


## Un proyectil lanzado: el primer tramo de su trayectoria.
class Fired:
	var valid: bool = false
	var projectile_id: int = 0
	## Numero del arma que lo dispara (0 = ninguna: lo lanzo el host a proposito).
	var weapon_id: int = 0
	## Id del arma en ContentDB (WeaponData.id): dice que proyectil es.
	var kind: int = 0
	## Quien lo dispara, o NO_PLAYER.
	var player_id: int = NO_PLAYER
	var shot_seq: int = 0
	## Municion ABSOLUTA que le queda al arma tras este disparo.
	var ammo: int = 0
	var origin: Vector2 = Vector2.ZERO
	var velocity: Vector2 = Vector2.ZERO
	## Hora de red a la que sale.
	var time_ms: int = 0


## Un tramo nuevo de la trayectoria de un proyectil (un rebote, echar a rodar, caerse).
class Bounce:
	var valid: bool = false
	var projectile_id: int = 0
	## Que tramo es (el 0 es el disparo).
	var index: int = 0
	var resting: bool = false
	var origin: Vector2 = Vector2.ZERO
	var velocity: Vector2 = Vector2.ZERO
	var time_ms: int = 0


## Un proyectil deja de existir; si el motivo es de los que explotan, ahi esta la explosion.
class End:
	var valid: bool = false
	var projectile_id: int = 0
	var kind: int = 0
	## EndReason.
	var reason: int = 0
	var position: Vector2 = Vector2.ZERO
	var time_ms: int = 0


## Un proyectil se queda pegado a un jugador o al mundo.
class Stuck:
	var valid: bool = false
	var projectile_id: int = 0
	## A quien se pega y en que vida, o NO_PLAYER (al mundo).
	var player_id: int = NO_PLAYER
	var life_id: int = 0
	## Donde se clavo (mundo) y hacia donde iba: hacia ahi empuja.
	var position: Vector2 = Vector2.ZERO
	var direction: Vector2 = Vector2.RIGHT
	## Horas de red a las que se pego y a la que explota.
	var time_ms: int = 0
	var until_ms: int = 0
