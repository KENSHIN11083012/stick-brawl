class_name AbilityMessage
extends RefCounted
## Un uso de habilidad tal como viaja por la red. La peticion del dueno (Protocol.Request.ABILITY) y
## el evento del host (Protocol.Event.ABILITY) llevan los mismos 26 bytes:
##   0  u8   player_id (0-3)
##   1  u8   vida del jugador
##   2  u8   id de la habilidad (Ability.Id)
##   3  u8   tiempo (Ability.Stage): START al usarla, IMPACT en el segundo tiempo de las que lo tienen
##   4  u16  numero de uso de ese jugador en esa vida (1-65535; el segundo tiempo repite el del uso)
##   6  u32  hora de red del uso (ms). En la peticion, la del dueno; en el evento, la que el host da
##           por buena (la misma, salvo que llegara fuera de plazo): es la que cuenta para el cooldown
##  10  f32 x, f32 y   origen: donde estaba la cadera del jugador (en IMPACT, el punto de impacto)
##  18  f32 x, f32 y   vector: direccion unitaria (embestida, onda) o desplazamiento en px (blink)
##
## El rechazo (Protocol.Event.ABILITY_DENIED, solo a quien pidio) son 11 bytes: ver Denial.

const BYTES: int = 26
const DENIAL_BYTES: int = 11
const MAX_SEQ: int = 0xFFFF
const MAX_TIME_MS: int = 0xFFFFFFFF
## Marca del rechazo: el host tiene un uso aceptado de ese jugador (y su hora va en el mensaje).
const DENIAL_FLAG_HAS_LAST: int = 1

var valid: bool = false
var player_id: int = 0
var life_id: int = 0
var ability_id: int = 0
var stage: int = 0
var use_seq: int = 0
var time_ms: int = 0
var origin: Vector2 = Vector2.ZERO
var vector: Vector2 = Vector2.ZERO


static func encode(message: AbilityMessage) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(message.player_id & 0xFF)
	buffer.put_u8(message.life_id & 0xFF)
	buffer.put_u8(message.ability_id & 0xFF)
	buffer.put_u8(message.stage & 0xFF)
	buffer.put_u16(message.use_seq & MAX_SEQ)
	buffer.put_u32(clampi(message.time_ms, 0, MAX_TIME_MS))
	buffer.put_float(message.origin.x)
	buffer.put_float(message.origin.y)
	buffer.put_float(message.vector.x)
	buffer.put_float(message.vector.y)
	return buffer.data_array


## Datos malformados (tamano, jugador imposible, numero de uso 0, puntos no finitos) -> valid = false.
## Que la habilidad exista y sea la del jugador lo decide quien valida.
static func decode(data: PackedByteArray) -> AbilityMessage:
	var result: AbilityMessage = AbilityMessage.new()
	if data.size() != BYTES or data[0] >= Protocol.MAX_PLAYERS:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.player_id = buffer.get_u8()
	result.life_id = buffer.get_u8()
	result.ability_id = buffer.get_u8()
	result.stage = buffer.get_u8()
	result.use_seq = buffer.get_u16()
	result.time_ms = buffer.get_u32()
	result.origin = Vector2(buffer.get_float(), buffer.get_float())
	result.vector = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = result.use_seq > 0 and result.origin.is_finite() and result.vector.is_finite()
	return result


## Copia del mensaje (el host cambia la hora antes de difundirlo).
func duplicate() -> AbilityMessage:
	var copy: AbilityMessage = AbilityMessage.new()
	copy.valid = valid
	copy.player_id = player_id
	copy.life_id = life_id
	copy.ability_id = ability_id
	copy.stage = stage
	copy.use_seq = use_seq
	copy.time_ms = time_ms
	copy.origin = origin
	copy.vector = vector
	return copy


## El uso en una linea, igual en todos los procesos: "jugador:habilidad:tiempo:numero:hora".
func describe() -> String:
	return "%d:%d:%d:%d:%d" % [player_id, ability_id, stage, use_seq, time_ms]


## Rechazo de un uso, 11 bytes: jugador (u8), habilidad (u8), tiempo (u8), motivo (u8,
## AbilityAuthority.Denial), numero de uso (u16), marcas (u8: b0 = el host tiene un uso aceptado de
## ese jugador) y la hora de red de ese ultimo uso aceptado (u32; 0 sin la marca).
static func encode_denial(denial: Denial) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(denial.player_id & 0xFF)
	buffer.put_u8(denial.ability_id & 0xFF)
	buffer.put_u8(denial.stage & 0xFF)
	buffer.put_u8(denial.reason & 0xFF)
	buffer.put_u16(denial.use_seq & MAX_SEQ)
	buffer.put_u8(DENIAL_FLAG_HAS_LAST if denial.has_last else 0)
	buffer.put_u32(clampi(denial.last_time_ms, 0, MAX_TIME_MS) if denial.has_last else 0)
	return buffer.data_array


static func decode_denial(data: PackedByteArray) -> Denial:
	var result: Denial = Denial.new()
	if data.size() != DENIAL_BYTES or data[0] >= Protocol.MAX_PLAYERS:
		return result
	if data[6] > DENIAL_FLAG_HAS_LAST:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.player_id = buffer.get_u8()
	result.ability_id = buffer.get_u8()
	result.stage = buffer.get_u8()
	result.reason = buffer.get_u8()
	result.use_seq = buffer.get_u16()
	result.has_last = buffer.get_u8() == DENIAL_FLAG_HAS_LAST
	result.last_time_ms = buffer.get_u32()
	result.valid = true
	return result


class Denial:
	var valid: bool = false
	var player_id: int = 0
	var ability_id: int = 0
	var stage: int = 0
	## AbilityAuthority.Denial.
	var reason: int = 0
	var use_seq: int = 0
	## El host tiene un uso aceptado de ese jugador en esta vida, a la hora `last_time_ms`.
	var has_last: bool = false
	var last_time_ms: int = 0
