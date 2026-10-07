class_name Protocol
extends RefCounted
## Constantes y formato de los mensajes de red. Ver docs/PROTOCOL.md.
##
## Los 6 RPC de NetManager llevan (tipo de mensaje, bytes) y sus firmas no cambian nunca: asi dos
## builds distintas siempre pueden saludarse y decirse que son incompatibles. Todo cambio de formato
## va dentro de los bytes y sube VERSION.

## Subir en cada cambio de formato de mensajes, de snapshot o de reglas que deban coincidir.
const VERSION: int = 1
const DEFAULT_PORT: int = 24565
## Un host y hasta 3 peers remotos (4 jugadores en total).
const MAX_REMOTE_PEERS: int = 3
## Canales de transferencia. En las anotaciones @rpc van como literal; estos nombres son para leer.
const CHANNEL_EVENTS: int = 0
const CHANNEL_STATE: int = 1
const CHANNEL_CLOCK: int = 2
## Canales que hay que pedir a ENet ademas de los que Godot reserva (1 y 2).
const CUSTOM_CHANNELS: int = 2
## Ningun paquete no fiable puede pasar de este tamano (margen para Tailscale y Steam).
const MAX_UNRELIABLE_BYTES: int = 1000
## Numero de secuencia de un evento enviado a un solo peer, fuera del flujo numerado.
const SEQ_DIRECT: int = 0
const MAX_VERSION_TEXT_BYTES: int = 64

## Peticiones de un peer al host (canal de eventos, fiable).
enum Request {
	HELLO = 1,
}

## Eventos del host (canal de eventos, fiable). Los numerados forman un unico flujo ordenado.
enum Event {
	WELCOME = 1,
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
