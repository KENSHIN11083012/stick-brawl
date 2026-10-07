class_name Protocol
extends RefCounted
## Constantes y formato de los mensajes de red. Ver docs/PROTOCOL.md.
##
## Los 6 RPC de NetManager llevan (tipo de mensaje, bytes) y sus firmas no cambian nunca: asi dos
## builds distintas siempre pueden saludarse y decirse que son incompatibles. Todo cambio de formato
## va dentro de los bytes y sube VERSION.

## Subir en cada cambio de formato de mensajes, de snapshot o de reglas que deban coincidir.
const VERSION: int = 4
const DEFAULT_PORT: int = 24565
## Un host y hasta 3 peers remotos (4 jugadores en total).
const MAX_REMOTE_PEERS: int = 3
## Canales de transferencia. En las anotaciones @rpc van como literal; estos nombres son para leer.
const CHANNEL_EVENTS: int = 0
const CHANNEL_STATE: int = 1
const CHANNEL_CLOCK: int = 2
## Ningun paquete no fiable puede pasar de este tamano (margen para Tailscale y Steam).
const MAX_UNRELIABLE_BYTES: int = 1000
## Numero de secuencia de un evento enviado a un solo peer, fuera del flujo numerado.
const SEQ_DIRECT: int = 0
const MAX_VERSION_TEXT_BYTES: int = 64
const MAX_PLAYERS: int = 4
## Bytes por jugador en la tabla del registro: ocupado (u8), peer (u32), indice local (u8), color (u8).
const REGISTRY_SLOT_BYTES: int = 7

## Peticiones de un peer al host (canal de eventos, fiable).
enum Request {
	HELLO = 1,
	## Anadir un jugador local de este peer: indice local (u8) y color preferido (u8).
	ADD_PLAYER = 2,
	## Quitar un jugador propio: player_id (u8).
	REMOVE_PLAYER = 3,
	## Pedir otra vida para un jugador propio (se salio del nivel): player_id (u8) y la vida que
	## tiene ahora (u8). Con otra vida la peticion llega tarde y se rechaza.
	RESPAWN = 4,
}

## Eventos del host (canal de eventos, fiable). Los numerados forman un unico flujo ordenado.
enum Event {
	WELCOME = 1,
	## Tabla completa de jugadores (se difunde entera en cada cambio).
	REGISTRY = 2,
	## Peticion rechazada, solo para quien la hizo: tipo de peticion (u8).
	DENIED = 3,
	## Aparece un jugador: player_id (u8), vida (u8), x e y de la cadera (f32).
	SPAWN_PLAYER = 4,
	## Desaparece un jugador: player_id (u8), vida (u8).
	DESPAWN_PLAYER = 5,
}


## Saludo del cliente: version de protocolo (u16) y version del juego (texto).
static func encode_hello(protocol_version: int, game_version: String) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(protocol_version)
	buffer.put_utf8_string(game_version.left(MAX_VERSION_TEXT_BYTES))
	return buffer.data_array


## Datos malformados -> valid = false.
static func decode_hello(data: PackedByteArray) -> Hello:
	var result: Hello = Hello.new()
	# u16 de protocolo + u32 de longitud del texto.
	if data.size() < 6:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	var protocol_version: int = buffer.get_u16()
	var text_bytes: int = buffer.get_u32()
	if text_bytes > MAX_VERSION_TEXT_BYTES or text_bytes > buffer.get_available_bytes():
		return result
	result.valid = true
	result.protocol = protocol_version
	result.game_version = buffer.get_utf8_string(text_bytes)
	return result


## Respuesta del host al saludo: sus versiones y el ultimo numero de secuencia de eventos ya emitido,
## para que el cliente empiece a contar desde ahi.
static func encode_welcome(
	protocol_version: int,
	game_version: String,
	last_event_seq: int,
) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(protocol_version)
	buffer.put_u32(last_event_seq)
	buffer.put_utf8_string(game_version.left(MAX_VERSION_TEXT_BYTES))
	return buffer.data_array


## Datos malformados -> valid = false.
static func decode_welcome(data: PackedByteArray) -> Welcome:
	var result: Welcome = Welcome.new()
	# u16 de protocolo + u32 de secuencia + u32 de longitud del texto.
	if data.size() < 10:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	var protocol_version: int = buffer.get_u16()
	var last_event_seq: int = buffer.get_u32()
	var text_bytes: int = buffer.get_u32()
	if text_bytes > MAX_VERSION_TEXT_BYTES or text_bytes > buffer.get_available_bytes():
		return result
	result.valid = true
	result.protocol = protocol_version
	result.last_event_seq = last_event_seq
	result.game_version = buffer.get_utf8_string(text_bytes)
	return result


class Hello:
	var valid: bool = false
	var protocol: int = -1
	var game_version: String = ""


class Welcome:
	var valid: bool = false
	var protocol: int = -1
	var last_event_seq: int = 0
	var game_version: String = ""


static func encode_add_player(local_index: int, color_preference: int) -> PackedByteArray:
	return PackedByteArray([local_index & 0xFF, color_preference & 0xFF])


static func decode_add_player(data: PackedByteArray) -> AddPlayer:
	var result: AddPlayer = AddPlayer.new()
	if data.size() != 2 or data[0] >= MAX_PLAYERS:
		return result
	result.valid = true
	result.local_index = data[0]
	result.color_preference = data[1] % MAX_PLAYERS
	return result


## Referencia a un jugador y a una de sus vidas (para quitar, aparecer y desaparecer).
static func encode_player_ref(player_id: int, life_id: int = 0) -> PackedByteArray:
	return PackedByteArray([player_id & 0xFF, life_id & 0xFF])


static func decode_player_ref(data: PackedByteArray) -> PlayerRef:
	var result: PlayerRef = PlayerRef.new()
	if data.size() != 2 or data[0] >= MAX_PLAYERS:
		return result
	result.valid = true
	result.player_id = data[0]
	result.life_id = data[1]
	return result


static func encode_spawn_player(
	player_id: int,
	life_id: int,
	hip_position: Vector2,
) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(player_id)
	buffer.put_u8(life_id)
	buffer.put_float(hip_position.x)
	buffer.put_float(hip_position.y)
	return buffer.data_array


static func decode_spawn_player(data: PackedByteArray) -> SpawnPlayer:
	var result: SpawnPlayer = SpawnPlayer.new()
	if data.size() != 10 or data[0] >= MAX_PLAYERS:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.player_id = buffer.get_u8()
	result.life_id = buffer.get_u8()
	result.hip_position = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = result.hip_position.is_finite()
	return result


## Tabla de jugadores: MAX_PLAYERS entradas en orden de player_id.
static func encode_registry(slots: Array[PlayerSlot]) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	for player_id: int in MAX_PLAYERS:
		var slot: PlayerSlot = slots[player_id] if player_id < slots.size() else PlayerSlot.new()
		buffer.put_u8(1 if slot.joined else 0)
		buffer.put_u32(slot.peer_id)
		buffer.put_u8(slot.local_index)
		buffer.put_u8(slot.color_id)
	return buffer.data_array


## Devuelve MAX_PLAYERS entradas, o una lista vacia si los datos no son validos.
static func decode_registry(data: PackedByteArray) -> Array[PlayerSlot]:
	var slots: Array[PlayerSlot] = []
	if data.size() != MAX_PLAYERS * REGISTRY_SLOT_BYTES:
		return slots
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	for player_id: int in MAX_PLAYERS:
		var slot: PlayerSlot = PlayerSlot.new()
		slot.joined = buffer.get_u8() != 0
		slot.peer_id = buffer.get_u32()
		slot.local_index = buffer.get_u8() % MAX_PLAYERS
		slot.color_id = buffer.get_u8() % MAX_PLAYERS
		slots.append(slot)
	return slots


class AddPlayer:
	var valid: bool = false
	var local_index: int = 0
	var color_preference: int = 0


class PlayerRef:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0


class SpawnPlayer:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	var hip_position: Vector2 = Vector2.ZERO


## Una entrada del registro de jugadores. El indice en la tabla es el player_id (0-3).
class PlayerSlot:
	var joined: bool = false
	## Peer dueno de este jugador (1 = host o partida local).
	var peer_id: int = 0
	## Que jugador local es dentro de su peer (0-3): enlaza con su dispositivo de entrada.
	var local_index: int = 0
	## Color elegido (0-3), unico por partida: decide tambien su habilidad.
	var color_id: int = 0


	func duplicate() -> PlayerSlot:
		var copy: PlayerSlot = PlayerSlot.new()
		copy.joined = joined
		copy.peer_id = peer_id
		copy.local_index = local_index
		copy.color_id = color_id
		return copy
