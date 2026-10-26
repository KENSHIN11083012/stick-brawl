class_name Protocol
extends RefCounted
## Constantes y formato de los mensajes de red. Ver docs/PROTOCOL.md.
##
## Los 6 RPC de NetManager llevan (tipo de mensaje, bytes) y sus firmas no cambian nunca: asi dos
## builds distintas siempre pueden saludarse y decirse que son incompatibles. Todo cambio de formato
## va dentro de los bytes y sube VERSION.

## Subir en cada cambio de formato de mensajes, de snapshot o de reglas que deban coincidir.
const VERSION: int = 24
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
## Bytes por jugador en la tabla del registro: ocupado (u8), peer (u32), indice local (u8), color (u8)
## y listo (u8).
const REGISTRY_SLOT_BYTES: int = 8
## Bytes del mensaje de opciones del lobby: nivel elegido (u8), marcas (u8, ver LOBBY_FLAG_*), lista
## de mapas (u8, ver LOBBY_THEME_*) y temas excluidos (u16, un bit por tema).
const LOBBY_OPTIONS_BYTES: int = 5
## Lista de mapas en las opciones del lobby: un tema (0-253), todos al azar o todos en orden.
const LOBBY_THEME_ALL: int = 255
const LOBBY_THEME_ORDER: int = 254
## Marca de las opciones del lobby: la partida se juega sin habilidades.
const LOBBY_FLAG_NO_ABILITIES: int = 1
## Fases de partida que existen (MatchState.Phase): un mensaje con una fase mayor no vale.
const MATCH_PHASE_COUNT: int = 6
## "Ninguno" en los campos de un byte: sin nivel cargado, sin ganador.
const NONE_BYTE: int = 255
const MATCH_PHASE_BYTES: int = 8
## El % de dano viaja en decimas, en 16 bits: 25.0 % = 250. Tope 999.9 %.
const PERCENT_SCALE: int = 10
const MAX_PERCENT_TENTHS: int = 9999
const HIT_REQUEST_BYTES: int = 16
const HIT_EVENT_BYTES: int = 29
const HIT_RESULT_BYTES: int = 3
const HIT_COMMIT_BYTES: int = 8
const PLAYER_PERCENT_BYTES: int = 3
## El numero de golpe (lo pone el host) y el de ataque (lo pone el atacante) van de 1 a 65535 y dan
## la vuelta a 1: el 0 es "ninguno".
const MAX_SEQ_16: int = 0xFFFF
const HIT_FLAG_FLINCH: int = 1
const HIT_FLAG_FACING_LEFT: int = 2
## Mensajes de las reglas de partida (4f): aviso de KO, KO decidido, vidas y reloj, invencibilidad.
const KO_REPORT_BYTES: int = 10
const KO_EVENT_BYTES: int = 13
const MATCH_STOCKS_BYTES: int = 12
const INVINCIBLE_BYTES: int = 6
## Tope de vidas por jugador que cabe en la partida (el juego usa 3).
const MAX_STOCKS: int = 99
## Lo mas que puede ocupar el nombre de una peticion SET_NAME antes de limpiarlo: lo que escribe
## alguien con prisa (espacios de mas incluidos), no un archivo.
const MAX_NAME_REQUEST_BYTES: int = 256
## Bits 2 a 4 de las marcas de un golpe: de donde viene (HitSource). 0 = un ataque sin arma, que es
## lo que eran todos los golpes antes de las armas.
const HIT_FLAG_SOURCE_SHIFT: int = 2
const HIT_FLAG_SOURCE_MASK: int = 0x07
## Primer byte de un paquete del canal de estado que lleva armas sueltas y no snapshots de ragdoll
## (ver WeaponMessages). Como cuenta de snapshots seria imposible: nunca hay mas de MAX_PLAYERS.
const STATE_PACKET_WEAPONS: int = 0xF0
## Primer byte de un paquete del canal de estado que lleva la pose de las cajas fisicas que se mueven
## (ver BoxAuthority).
const STATE_PACKET_BOXES: int = 0xF1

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
	## Este peer ya tiene cargado el nivel de la ronda: ronda (u8) y nivel (u8). No lleva jugador:
	## lo envia cada proceso, tenga o no jugadores.
	LEVEL_LOADED = 5,
	## (Lobby) Cambiar el color de un jugador propio: player_id (u8) y color (u8). Si el color lo
	## tiene otro jugador, se rechaza.
	SET_COLOR = 6,
	## (Lobby) Cambiar las opciones de la partida: nivel elegido (u8; NONE_BYTE = automatico), marcas
	## (u8), lista de mapas (u8) y temas excluidos (u16). Solo vale si la envia el propio host (o la
	## partida local): a un cliente se le rechaza (DENIED).
	LOBBY_OPTIONS = 40,
	## (Lobby) Marcar o desmarcar "listo" a un jugador propio: player_id (u8) y listo (u8, 0 o 1).
	SET_READY = 7,
	## Golpe, paso 1: un ataque de un jugador propio ha tocado a otro jugador (ver HitRequest). El
	## host lo valida; si no vale lo descarta en silencio, sin DENIED.
	HIT = 8,
	## Golpe, paso 3: el dueno de la victima dice que paso con el golpe `hit_id` (u16): resultado
	## (u8, ver HitResult).
	HIT_RESULT = 9,
	## KO: un jugador propio se ha salido de la zona de muerte (ver KoReport): player_id (u8), su
	## vida (u8) y donde estaba (f32 x, f32 y). El host lo valida; si no vale lo descarta en silencio.
	KO = 70,
	## (Lobby) Poner nombre a un jugador propio: player_id (u8) y el nombre en UTF-8 (hasta
	## PlayerNames.MAX_BYTES bytes). El host lo limpia y lo recorta; vacio = el nombre por defecto.
	SET_NAME = 71,
	## (Trampas, del 120 en adelante; los bytes estan en TrapAuthority.) Un jugador propio toca una
	## trampa del nivel: jugador, vida, numero de trampa, lado, hora y de donde le viene. El host lo
	## valida y abre un golpe sin atacante (evento HIT); si no vale lo descarta en silencio.
	TRAP_HIT = 120,
	## El ataque de un jugador propio toca una caja rompible (los bytes estan en CrateAuthority):
	## jugador, vida, numero de trampa, id y numero de ataque. El host le quita aguante a la caja y
	## difunde el evento TRAP_STATE; si no vale lo descarta en silencio.
	TRAP_STRIKE = 121,
	## Habilidad del color: un jugador propio acaba de usarla (o, en las que tienen dos tiempos, de
	## llegar al segundo). Ver AbilityMessage. El dueno ya se ha movido: el host valida y difunde el
	## evento ABILITY, o responde ABILITY_DENIED solo a quien la pidio.
	ABILITY = 90,
	## (Armas; los bytes de cada una estan en WeaponMessages.) Un jugador propio sin arma toca un
	## arma suelta y la pide. El host se la da a la primera peticion valida; si no vale, la descarta
	## en silencio.
	WEAPON_PICKUP = 80,
	## Un jugador propio lanza (o suelta) el arma que lleva, hacia donde apunta.
	WEAPON_THROW = 81,
	## Un jugador propio dispara el arma que lleva: de donde sale la bala, hacia donde y a quien
	## dice que da. El host comprueba dueno, municion, cadencia, origen y linea de tiro.
	WEAPON_FIRE = 82,
	## (Proyectiles, 6d: del 87 al 94 menos el 90 y el 91, que son de las habilidades; los bytes
	## estan en ProjectileMessages.) Un jugador propio dispara el lanzador que lleva: de donde sale
	## el proyectil y hacia donde. El host comprueba dueno, municion, cadencia y origen.
	WEAPON_LAUNCH = 87,
	## (Mecanicas de mapa, segunda tanda: del 150 al 169; los bytes estan en cada autoridad.) El
	## ataque de un jugador propio toca una caja fisica (BoxAuthority): jugador, vida, caja, id y
	## numero de ataque, donde la toca y hacia donde. El host la empuja; si no vale, lo descarta.
	BOX_STRIKE = 150,
	## El ataque de un jugador propio toca una parte de una pieza con estado (barril, hielo, cadena;
	## PropAuthority): jugador, vida, trampa, parte, id y numero de ataque. Si vale y le hace algo, el
	## host difunde PROP_STATE; si no vale, lo descarta en silencio.
	PROP_STRIKE = 151,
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
	## Estado de la partida, entero en cada cambio: fase (u8), ronda (u8), nivel (u8), ganador (u8)
	## y hora de red a la que empieza la ronda (u32, ms). Ver MatchState.
	MATCH_PHASE = 6,
	## Opciones de la partida elegidas en el lobby, enteras en cada cambio: nivel (u8; NONE_BYTE =
	## automatico), marcas (u8), lista de mapas (u8) y temas excluidos (u16). Quien acaba de entrar
	## las recibe tambien, sin numerar. Ver LobbyOptions.
	LOBBY_OPTIONS = 40,
	## El host no admite (o deja de admitir) a este peer, solo para el: motivo (u8, ver Goodbye).
	## Quien lo recibe cierra su sesion y puede mostrar el motivo.
	GOODBYE = 7,
	## Golpe, paso 2: el host acepto un golpe y ya calculo dano, lanzamiento y aturdimiento (ver
	## HitEvent). El % aun no cambia: lo cambia HIT_COMMIT.
	HIT = 8,
	## Golpe, paso 4: resultado definitivo del golpe y % ABSOLUTO de la victima (ver HitCommit).
	HIT_COMMIT = 9,
	## % absoluto de un jugador, fijado por el host fuera de un golpe: player_id (u8) y % en decimas
	## (u16).
	PLAYER_PERCENT = 10,
	## KO decidido por el host (ver KoEvent): victima, su vida, las vidas ABSOLUTAS que le quedan, a
	## quien se acredita, por que se decidio y donde ocurrio.
	KO = 70,
	## Vidas y reloj de la partida, enteros en cada cambio (ver MatchStocks).
	MATCH_STOCKS = 71,
	## Un jugador es invencible hasta una hora de red: player_id (u8), vida (u8) y hora (u32, ms).
	INVINCIBLE = 72,
	## Quien lleva la corona (el ganador de la partida anterior): player_id (u8; 255 = nadie).
	CROWN = 73,
	## (Vestibulo jugable) El host da por eliminado a un jugador de la sala: player_id (u8), vida
	## (u8) y x e y de donde estaba (f32), con el mismo formato que SPAWN_PLAYER. Solo es el aviso
	## (estallido y sonido en todos); el jugador desaparece con DESPAWN_PLAYER y la partida empieza
	## con MATCH_PHASE, como siempre. Ver ArenaLobby.
	LOBBY_KO = 100,
	## (Trampas, del 120 en adelante.) Estado de una caja rompible tras un golpe aceptado: numero de
	## trampa (u8), aguante ABSOLUTO que le queda (u8; 0 = rota) y quien le dio (u8; 255 = nadie).
	## Ver CrateAuthority.
	TRAP_STATE = 120,
	## (Mecanicas de mapa, del 140 en adelante.) Un pilar que se hunde cambia de sentido: numero de
	## trampa (u8), marcas (u8: b0 = baja, hay alguien encima), lo hundido que esta en ese instante
	## (u16, decimas de px) y la hora de red (u32, ms). Ver PillarAuthority.
	MECH_STATE = 140,
	## Habilidad del color: el host acepto un uso (ver AbilityMessage, con la hora de red que cuenta
	## para el cooldown). Todos ensenan el efecto; el dueno ajusta su cooldown a esa hora.
	ABILITY = 90,
	## Uso de habilidad rechazado, solo para quien lo pidio (ver AbilityMessage.Denial): motivo y la
	## hora del ultimo uso que el host si acepto, para que el dueno corrija su cooldown.
	ABILITY_DENIED = 91,
	## (Armas; los bytes de cada uno estan en WeaponMessages.) El host anuncia un arma nueva: numero,
	## tipo, municion, donde y a que hora de red aparece.
	WEAPON_SPAWN = 80,
	## Un arma suelta se quedo quieta: su posicion definitiva.
	WEAPON_REST = 81,
	## Un arma deja de existir.
	WEAPON_GONE = 82,
	## Un jugador recoge un arma suelta: desde ahora la lleva en la mano.
	WEAPON_PICKED = 83,
	## Un arma deja la mano de quien la llevaba y vuelve a estar suelta: lanzada, o caida al
	## desaparecer su dueno.
	WEAPON_DROPPED = 84,
	## Un arma lanzada deja de hacer dano (toco el suelo, dio a alguien o paso su tiempo): ya es un
	## arma suelta cualquiera y se puede recoger.
	WEAPON_SAFE = 85,
	## Un disparo aceptado por el host (o una bala devuelta por un escudo): quien, de donde a donde
	## y la municion ABSOLUTA que le queda al arma.
	WEAPON_SHOT = 86,
	## (Proyectiles, 6d: 87, 88, 89 y 92; los bytes estan en ProjectileMessages.) Un proyectil sale:
	## quien, con que arma, de donde, con que velocidad y a que hora de red (el primer tramo de su
	## trayectoria), y la municion ABSOLUTA que le queda al arma.
	PROJECTILE_FIRED = 87,
	## Un tramo nuevo de la trayectoria de un proyectil (un rebote): de donde, con que velocidad y a
	## que hora de red.
	PROJECTILE_BOUNCE = 88,
	## Un proyectil deja de existir: donde, a que hora y por que. Si explota, ahi es la explosion
	## (los golpes a quien alcanza van aparte, como eventos HIT de origen EXPLOSION).
	PROJECTILE_END = 89,
	## Un proyectil se queda pegado a un jugador (al que empuja) o al mundo, hasta la hora de red a
	## la que explota.
	PROJECTILE_STUCK = 92,
	## (Mecanicas de mapa, segunda tanda: del 150 al 169.) Una caja fisica se quedo quieta: numero
	## (u8), hora de red (u32) y su pose exacta (f32 x, f32 y, f32 giro). Ver BoxAuthority.
	BOX_REST = 150,
	## Una caja fisica se salio del nivel y deja de existir: numero (u8).
	BOX_GONE = 151,
	## Estado de una parte de una pieza con estado (PropAuthority): trampa (u8), parte (u8), aguante
	## ABSOLUTO (u8), quien fue (u8; 255 = nadie) y una hora de red (u32; en un barril encendido, la
	## hora a la que explota en todos los procesos).
	PROP_STATE = 152,
}

## De donde viene un golpe (HitEvent.source). Decide que significan `attack_id` y `attack_seq` del
## golpe y como se defiende uno de el. Viaja en 3 bits: como mucho 8 valores.
enum HitSource {
	## Un ataque sin arma: `attack_id` es el ataque (ContentDB) y `attack_seq` su numero.
	ATTACK = 0,
	## Un arma lanzada: `attack_id` es el tipo de arma (ContentDB) y `attack_seq` el numero del arma.
	## Lo detecta el host.
	THROWN_WEAPON = 1,
	## Un disparo: `attack_id` es el tipo de arma y `attack_seq` el numero de disparo del tirador.
	SHOT = 2,
	## Un disparo devuelto por un escudo: el "atacante" es quien lo devolvio. No se devuelve otra vez.
	REFLECTED_SHOT = 3,
	## Una explosion: `attack_id` es el tipo de arma y `attack_seq` el numero del proyectil. El punto
	## de impacto es el centro de la explosion (de ahi viene el golpe, para el escudo). El atacante
	## es quien disparo, o nadie si la victima es el mismo. La abre el host.
	EXPLOSION = 4,
}

## Por que decidio el host un KO.
enum KoCause {
	## Lo aviso el PC que simula al jugador.
	REPORTED = 0,
	## El host lo vio fuera de la zona de muerte demasiado tiempo sin que su dueno avisara.
	HOST_OUTSIDE = 1,
	## El host lleva demasiado tiempo sin recibir datos de ese jugador.
	HOST_SILENCE = 2,
	## Toco una trampa mortal (lava, laser, paredes: sub-fase P7).
	TRAP = 3,
}

## Que paso con un golpe aceptado por el host. Lo decide el PC de la victima (paso 3) y lo confirma
## el host (paso 4). PARRIED y REFLECTED llegan con la defensa (Fase 5).
enum HitResult {
	## La victima recibe el dano y sale lanzada.
	HIT = 1,
	PARRIED = 2,
	REFLECTED = 3,
	## El golpe no cuenta (la victima ya no esta en esa vida): no cambia nada.
	VOID = 4,
}

## Motivos por los que el host despide a un peer (evento GOODBYE).
enum Goodbye {
	## La partida ya salio del lobby: no se entra a mitad.
	MATCH_IN_PROGRESS = 1,
	## No aviso a tiempo de que tenia el nivel cargado.
	LOAD_TIMEOUT = 2,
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


## Tabla de jugadores: MAX_PLAYERS entradas de REGISTRY_SLOT_BYTES en orden de player_id y, solo si
## algun jugador tiene nombre propio, un bloque de nombres detras: por cada player_id, longitud en
## bytes (u8) y el nombre en UTF-8. Sin nombres, la tabla ocupa lo de siempre.
static func encode_registry(slots: Array[PlayerSlot]) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	var names: Array[PackedByteArray] = []
	var any_name: bool = false
	for player_id: int in MAX_PLAYERS:
		var slot: PlayerSlot = slots[player_id] if player_id < slots.size() else PlayerSlot.new()
		buffer.put_u8(1 if slot.joined else 0)
		buffer.put_u32(slot.peer_id)
		buffer.put_u8(slot.local_index)
		buffer.put_u8(slot.color_id)
		buffer.put_u8(1 if slot.ready else 0)
		var text: String = PlayerNames.sanitize(slot.name) if slot.joined else ""
		names.append(text.to_utf8_buffer())
		any_name = any_name or not text.is_empty()
	if any_name:
		for bytes: PackedByteArray in names:
			buffer.put_u8(bytes.size())
			buffer.put_data(bytes)
	return buffer.data_array


## Devuelve MAX_PLAYERS entradas, o una lista vacia si los datos no son validos.
static func decode_registry(data: PackedByteArray) -> Array[PlayerSlot]:
	var slots: Array[PlayerSlot] = []
	var fixed_bytes: int = MAX_PLAYERS * REGISTRY_SLOT_BYTES
	if data.size() < fixed_bytes:
		return slots
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	for player_id: int in MAX_PLAYERS:
		var slot: PlayerSlot = PlayerSlot.new()
		slot.joined = buffer.get_u8() != 0
		slot.peer_id = buffer.get_u32()
		slot.local_index = buffer.get_u8() % MAX_PLAYERS
		slot.color_id = buffer.get_u8() % MAX_PLAYERS
		slot.ready = buffer.get_u8() != 0
		slots.append(slot)
	if data.size() == fixed_bytes:
		return slots
	# Detras viene el bloque de nombres, y tiene que cuadrar hasta el ultimo byte.
	for player_id: int in MAX_PLAYERS:
		if buffer.get_available_bytes() < 1:
			return []
		var length: int = buffer.get_u8()
		if length > PlayerNames.MAX_BYTES or length > buffer.get_available_bytes():
			return []
		var bytes: PackedByteArray = data.slice(
			buffer.get_position(),
			buffer.get_position() + length,
		)
		buffer.seek(buffer.get_position() + length)
		if slots[player_id].joined:
			slots[player_id].name = PlayerNames.from_utf8(bytes)
	if buffer.get_available_bytes() != 0:
		return []
	return slots


## Estado de la partida. `level_id` y `winner_id` admiten -1 (ninguno).
static func encode_match_phase(
	phase: int,
	round_number: int,
	level_id: int,
	winner_id: int,
	start_time_ms: int,
) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(phase)
	buffer.put_u8(round_number)
	buffer.put_u8(NONE_BYTE if level_id < 0 else level_id)
	buffer.put_u8(NONE_BYTE if winner_id < 0 else winner_id)
	buffer.put_u32(maxi(start_time_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


static func decode_match_phase(data: PackedByteArray) -> MatchPhase:
	var result: MatchPhase = MatchPhase.new()
	if data.size() != MATCH_PHASE_BYTES or data[0] >= MATCH_PHASE_COUNT:
		return result
	if data[3] != NONE_BYTE and data[3] >= MAX_PLAYERS:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.valid = true
	result.phase = buffer.get_u8()
	result.round_number = buffer.get_u8()
	var level_byte: int = buffer.get_u8()
	result.level_id = -1 if level_byte == NONE_BYTE else level_byte
	var winner_byte: int = buffer.get_u8()
	result.winner_id = -1 if winner_byte == NONE_BYTE else winner_byte
	result.start_time_ms = buffer.get_u32()
	return result


static func encode_level_loaded(round_number: int, level_id: int) -> PackedByteArray:
	return PackedByteArray([round_number & 0xFF, level_id & 0xFF])


static func decode_level_loaded(data: PackedByteArray) -> LevelLoaded:
	var result: LevelLoaded = LevelLoaded.new()
	if data.size() != 2 or data[1] == NONE_BYTE:
		return result
	result.valid = true
	result.round_number = data[0]
	result.level_id = data[1]
	return result


## Opciones del lobby. `level_choice`: un nivel, o -1 (automatico). `abilities_enabled`: la partida
## se juega con las habilidades de cada color. `theme_choice`: la lista de mapas (un tema, -1 =
## todos al azar, -2 = todos en orden). `excluded_themes`: temas que no entran en las listas de
## todos (bit N = tema N).
static func encode_lobby_options(
	level_choice: int,
	abilities_enabled: bool = true,
	theme_choice: int = -1,
	excluded_themes: int = 0,
) -> PackedByteArray:
	var theme_byte: int = theme_choice & 0xFF
	if theme_choice == -1:
		theme_byte = LOBBY_THEME_ALL
	elif theme_choice == -2:
		theme_byte = LOBBY_THEME_ORDER
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(NONE_BYTE if level_choice < 0 else level_choice & 0xFF)
	buffer.put_u8(0 if abilities_enabled else LOBBY_FLAG_NO_ABILITIES)
	buffer.put_u8(theme_byte)
	buffer.put_u16(excluded_themes & 0xFFFF)
	return buffer.data_array


static func decode_lobby_options(data: PackedByteArray) -> LobbyOptionsData:
	var result: LobbyOptionsData = LobbyOptionsData.new()
	if data.size() != LOBBY_OPTIONS_BYTES or data[1] > LOBBY_FLAG_NO_ABILITIES:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.valid = true
	var level_byte: int = buffer.get_u8()
	result.level_choice = -1 if level_byte == NONE_BYTE else level_byte
	result.abilities_enabled = buffer.get_u8() & LOBBY_FLAG_NO_ABILITIES == 0
	var theme_byte: int = buffer.get_u8()
	if theme_byte == LOBBY_THEME_ALL:
		result.theme_choice = -1
	elif theme_byte == LOBBY_THEME_ORDER:
		result.theme_choice = -2
	else:
		result.theme_choice = theme_byte
	result.excluded_themes = buffer.get_u16()
	return result


static func encode_goodbye(reason: int) -> PackedByteArray:
	return PackedByteArray([reason & 0xFF])


## Motivo de la despedida, o 0 si los datos no valen (0 nunca es un motivo).
static func decode_goodbye(data: PackedByteArray) -> int:
	return data[0] if data.size() == 1 else 0


## Un jugador y un valor de un byte: el color que pide (SET_COLOR) o si esta listo (SET_READY).
static func encode_player_value(player_id: int, value: int) -> PackedByteArray:
	return PackedByteArray([player_id & 0xFF, value & 0xFF])


## `value_count`: cuantos valores distintos admite el campo (4 colores, 2 estados de "listo").
static func decode_player_value(data: PackedByteArray, value_count: int) -> PlayerValue:
	var result: PlayerValue = PlayerValue.new()
	if data.size() != 2 or data[0] >= MAX_PLAYERS or data[1] >= value_count:
		return result
	result.valid = true
	result.player_id = data[0]
	result.value = data[1]
	return result


## Golpe propuesto por el PC del atacante (paso 1), 16 bytes: atacante (u8) y su vida (u8), victima
## (u8) y su vida (u8), id del ataque (u8), hacia donde mira el atacante (u8: 0 derecha, 1
## izquierda), numero de ataque (u16) y punto de impacto (f32 x, f32 y).
static func encode_hit_request(request: HitRequest) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(request.attacker_id & 0xFF)
	buffer.put_u8(request.attacker_life & 0xFF)
	buffer.put_u8(request.victim_id & 0xFF)
	buffer.put_u8(request.victim_life & 0xFF)
	buffer.put_u8(request.attack_id & 0xFF)
	buffer.put_u8(1 if request.facing < 0 else 0)
	buffer.put_u16(request.attack_seq & MAX_SEQ_16)
	buffer.put_float(request.hit_position.x)
	buffer.put_float(request.hit_position.y)
	return buffer.data_array


## Datos malformados (tamano, jugador imposible, numero de ataque 0, punto no finito) -> valid = false.
## El id del ataque no se comprueba aqui: que exista lo decide quien valida el golpe.
static func decode_hit_request(data: PackedByteArray) -> HitRequest:
	var result: HitRequest = HitRequest.new()
	if data.size() != HIT_REQUEST_BYTES or data[0] >= MAX_PLAYERS or data[2] >= MAX_PLAYERS:
		return result
	if data[5] > 1:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.attacker_id = buffer.get_u8()
	result.attacker_life = buffer.get_u8()
	result.victim_id = buffer.get_u8()
	result.victim_life = buffer.get_u8()
	result.attack_id = buffer.get_u8()
	result.facing = -1 if buffer.get_u8() == 1 else 1
	result.attack_seq = buffer.get_u16()
	result.hit_position = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = result.attack_seq > 0 and result.hit_position.is_finite()
	return result


## Golpe aceptado por el host (paso 2), 29 bytes: numero de golpe (u16), atacante (u8; 255 = nadie),
## victima (u8) y su vida (u8), id del ataque (u8), numero de ataque del atacante (u16), marcas (u8:
## b0 flinch, b1 el atacante miraba a la izquierda), dano en decimas de % (u16), aturdimiento en ticks
## de fisica (u16), velocidad de lanzamiento (f32 x, f32 y; cero si es flinch) y punto de impacto
## (f32 x, f32 y).
static func encode_hit_event(hit: HitEvent) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(hit.hit_id & MAX_SEQ_16)
	buffer.put_u8(NONE_BYTE if hit.attacker_id < 0 else hit.attacker_id)
	buffer.put_u8(hit.victim_id & 0xFF)
	buffer.put_u8(hit.victim_life & 0xFF)
	buffer.put_u8(hit.attack_id & 0xFF)
	buffer.put_u16(hit.attack_seq & MAX_SEQ_16)
	var flags: int = HIT_FLAG_FLINCH if hit.flinch else 0
	if hit.facing < 0:
		flags |= HIT_FLAG_FACING_LEFT
	flags |= (hit.source & HIT_FLAG_SOURCE_MASK) << HIT_FLAG_SOURCE_SHIFT
	buffer.put_u8(flags)
	buffer.put_u16(clampi(hit.damage_tenths, 0, MAX_PERCENT_TENTHS))
	buffer.put_u16(clampi(hit.hitstun_ticks, 0, MAX_SEQ_16))
	buffer.put_float(hit.velocity.x)
	buffer.put_float(hit.velocity.y)
	buffer.put_float(hit.hit_position.x)
	buffer.put_float(hit.hit_position.y)
	return buffer.data_array


static func decode_hit_event(data: PackedByteArray) -> HitEvent:
	var result: HitEvent = HitEvent.new()
	if data.size() != HIT_EVENT_BYTES:
		return result
	var attacker_ok: bool = data[2] < MAX_PLAYERS or data[2] == NONE_BYTE
	if not attacker_ok or data[3] >= MAX_PLAYERS:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.hit_id = buffer.get_u16()
	var attacker_byte: int = buffer.get_u8()
	result.attacker_id = -1 if attacker_byte == NONE_BYTE else attacker_byte
	result.victim_id = buffer.get_u8()
	result.victim_life = buffer.get_u8()
	result.attack_id = buffer.get_u8()
	result.attack_seq = buffer.get_u16()
	var flags: int = buffer.get_u8()
	result.flinch = flags & HIT_FLAG_FLINCH != 0
	result.facing = -1 if flags & HIT_FLAG_FACING_LEFT != 0 else 1
	result.source = (flags >> HIT_FLAG_SOURCE_SHIFT) & HIT_FLAG_SOURCE_MASK
	result.damage_tenths = buffer.get_u16()
	result.hitstun_ticks = buffer.get_u16()
	result.velocity = Vector2(buffer.get_float(), buffer.get_float())
	result.hit_position = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = (
		result.hit_id > 0 and result.damage_tenths <= MAX_PERCENT_TENTHS
		and result.velocity.is_finite() and result.hit_position.is_finite()
		and result.source < HitSource.size()
	)
	return result


## Respuesta del dueno de la victima (paso 3): numero de golpe (u16) y resultado (u8, HitResult).
static func encode_hit_result(hit_id: int, result: int) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(hit_id & MAX_SEQ_16)
	buffer.put_u8(result & 0xFF)
	return buffer.data_array


static func decode_hit_result(data: PackedByteArray) -> HitAnswer:
	var result: HitAnswer = HitAnswer.new()
	if data.size() != HIT_RESULT_BYTES or not is_hit_result(data[2]):
		return result
	result.hit_id = data.decode_u16(0)
	result.result = data[2]
	result.valid = result.hit_id > 0
	return result


## Resultado definitivo de un golpe (paso 4), 8 bytes: numero de golpe (u16), resultado (u8),
## atacante (u8; 255 = nadie), victima (u8) y su vida (u8), y el % ABSOLUTO con el que queda la
## victima, en decimas (u16). Si el resultado no es HIT, el % es el que ya tenia.
static func encode_hit_commit(commit: HitCommit) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u16(commit.hit_id & MAX_SEQ_16)
	buffer.put_u8(commit.result & 0xFF)
	buffer.put_u8(NONE_BYTE if commit.attacker_id < 0 else commit.attacker_id)
	buffer.put_u8(commit.victim_id & 0xFF)
	buffer.put_u8(commit.victim_life & 0xFF)
	buffer.put_u16(clampi(commit.percent_tenths, 0, MAX_PERCENT_TENTHS))
	return buffer.data_array


static func decode_hit_commit(data: PackedByteArray) -> HitCommit:
	var result: HitCommit = HitCommit.new()
	if data.size() != HIT_COMMIT_BYTES or not is_hit_result(data[2]):
		return result
	var attacker_ok: bool = data[3] < MAX_PLAYERS or data[3] == NONE_BYTE
	if not attacker_ok or data[4] >= MAX_PLAYERS:
		return result
	result.hit_id = data.decode_u16(0)
	result.result = data[2]
	result.attacker_id = -1 if data[3] == NONE_BYTE else data[3]
	result.victim_id = data[4]
	result.victim_life = data[5]
	result.percent_tenths = data.decode_u16(6)
	result.valid = result.hit_id > 0 and result.percent_tenths <= MAX_PERCENT_TENTHS
	return result


static func is_hit_result(value: int) -> bool:
	return value >= HitResult.HIT and value <= HitResult.VOID


## % absoluto de un jugador: player_id (u8) y % en decimas (u16).
static func encode_player_percent(player_id: int, percent_tenths: int) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(player_id & 0xFF)
	buffer.put_u16(clampi(percent_tenths, 0, MAX_PERCENT_TENTHS))
	return buffer.data_array


## Devuelve un PlayerValue con el % en decimas en `value`.
static func decode_player_percent(data: PackedByteArray) -> PlayerValue:
	var result: PlayerValue = PlayerValue.new()
	if data.size() != PLAYER_PERCENT_BYTES or data[0] >= MAX_PLAYERS:
		return result
	result.player_id = data[0]
	result.value = data.decode_u16(1)
	result.valid = result.value <= MAX_PERCENT_TENTHS
	return result


## Decimas de % de un % dado como numero (5.0 -> 50), dentro del rango que viaja.
static func percent_to_tenths(percent: float) -> int:
	return clampi(roundi(percent * PERCENT_SCALE), 0, MAX_PERCENT_TENTHS)


static func tenths_to_percent(tenths: int) -> float:
	return float(tenths) / PERCENT_SCALE


class HitRequest:
	var valid: bool = false
	var attacker_id: int = 0
	var attacker_life: int = 0
	var victim_id: int = 0
	var victim_life: int = 0
	var attack_id: int = 0
	## Numero de ataque del atacante (1-65535).
	var attack_seq: int = 0
	var hit_position: Vector2 = Vector2.ZERO
	## Hacia donde mira el atacante: +1 derecha, -1 izquierda.
	var facing: int = 1


class HitEvent:
	var valid: bool = false
	## Numero de golpe que le da el host (1-65535): con el se responde y se confirma.
	var hit_id: int = 0
	## -1 = nadie (trampas, mas adelante).
	var attacker_id: int = -1
	var victim_id: int = 0
	var victim_life: int = 0
	var attack_id: int = 0
	var attack_seq: int = 0
	## De donde viene el golpe (HitSource): dice que son `attack_id` y `attack_seq`.
	var source: int = HitSource.ATTACK
	## El golpe no lanza (KB bajo): velocidad cero y aturdimiento minimo.
	var flinch: bool = false
	var facing: int = 1
	## Dano que sumara a la victima si el golpe se confirma, en decimas de %.
	var damage_tenths: int = 0
	var hitstun_ticks: int = 0
	## Velocidad de lanzamiento (px/s).
	var velocity: Vector2 = Vector2.ZERO
	var hit_position: Vector2 = Vector2.ZERO


class HitAnswer:
	var valid: bool = false
	var hit_id: int = 0
	var result: int = 0


class HitCommit:
	var valid: bool = false
	var hit_id: int = 0
	## HitResult.
	var result: int = 0
	var attacker_id: int = -1
	var victim_id: int = 0
	var victim_life: int = 0
	## % absoluto de la victima tras el golpe, en decimas.
	var percent_tenths: int = 0


class PlayerValue:
	var valid: bool = false
	var player_id: int = 0
	var value: int = 0


class MatchPhase:
	var valid: bool = false
	var phase: int = 0
	var round_number: int = 0
	var level_id: int = -1
	var winner_id: int = -1
	var start_time_ms: int = 0


class LevelLoaded:
	var valid: bool = false
	var round_number: int = 0
	var level_id: int = 0


class LobbyOptionsData:
	var valid: bool = false
	## Nivel elegido, o -1 (automatico).
	var level_choice: int = -1
	## La partida se juega con habilidades (lo normal).
	var abilities_enabled: bool = true
	## Lista de mapas: un tema (LevelTheme.Id), -1 (todos al azar) o -2 (todos en orden).
	var theme_choice: int = -1
	## Temas excluidos de las listas de todos: bit N = tema N.
	var excluded_themes: int = 0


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
	## Listo para empezar (lobby). El host lo pone a false al volver al lobby.
	var ready: bool = false
	## Nombre propio, ya limpio (PlayerNames.sanitize); "" = el de por defecto ("Jugador N").
	var name: String = ""


	func duplicate() -> PlayerSlot:
		var copy: PlayerSlot = PlayerSlot.new()
		copy.joined = joined
		copy.peer_id = peer_id
		copy.local_index = local_index
		copy.color_id = color_id
		copy.ready = ready
		copy.name = name
		return copy


## Aviso de KO del dueno de un jugador (peticion KO), 10 bytes: player_id (u8), vida (u8) y donde
## estaba su centro al salir (f32 x, f32 y).
static func encode_ko_report(player_id: int, life_id: int, position: Vector2) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(player_id & 0xFF)
	buffer.put_u8(life_id & 0xFF)
	buffer.put_float(position.x)
	buffer.put_float(position.y)
	return buffer.data_array


static func decode_ko_report(data: PackedByteArray) -> KoReport:
	var result: KoReport = KoReport.new()
	if data.size() != KO_REPORT_BYTES or data[0] >= MAX_PLAYERS:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.player_id = buffer.get_u8()
	result.life_id = buffer.get_u8()
	result.position = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = result.position.is_finite()
	return result


## KO decidido por el host (evento KO), 13 bytes: victima (u8), su vida (u8), vidas ABSOLUTAS que le
## quedan (u8), a quien se acredita (u8; 255 = nadie), causa (u8, KoCause) y donde ocurrio (f32 x,
## f32 y).
static func encode_ko_event(ko: KoEvent) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(ko.victim_id & 0xFF)
	buffer.put_u8(ko.victim_life & 0xFF)
	buffer.put_u8(clampi(ko.stocks_left, 0, MAX_STOCKS))
	buffer.put_u8(NONE_BYTE if ko.attacker_id < 0 else ko.attacker_id)
	buffer.put_u8(ko.cause & 0xFF)
	buffer.put_float(ko.position.x)
	buffer.put_float(ko.position.y)
	return buffer.data_array


static func decode_ko_event(data: PackedByteArray) -> KoEvent:
	var result: KoEvent = KoEvent.new()
	if data.size() != KO_EVENT_BYTES or data[0] >= MAX_PLAYERS or data[2] > MAX_STOCKS:
		return result
	var attacker_ok: bool = data[3] < MAX_PLAYERS or data[3] == NONE_BYTE
	if not attacker_ok or data[4] > KoCause.TRAP:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.victim_id = buffer.get_u8()
	result.victim_life = buffer.get_u8()
	result.stocks_left = buffer.get_u8()
	var attacker_byte: int = buffer.get_u8()
	result.attacker_id = -1 if attacker_byte == NONE_BYTE else attacker_byte
	result.cause = buffer.get_u8()
	result.position = Vector2(buffer.get_float(), buffer.get_float())
	result.valid = result.position.is_finite()
	return result


## Vidas y reloj de la partida (evento MATCH_STOCKS), 12 bytes: jugadores que juegan la ronda (u8,
## un bit por player_id), vidas con las que empezo cada uno (u8), vidas que le quedan a cada
## player_id (4 x u8), limite de tiempo en segundos (u16; 0 = sin limite) y hora de red a la que se
## paro el reloj (u32, ms; 0 = sigue corriendo).
static func encode_match_stocks(state: MatchStocks) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(state.in_match_mask & ((1 << MAX_PLAYERS) - 1))
	buffer.put_u8(clampi(state.stocks_per_player, 0, MAX_STOCKS))
	for player_id: int in MAX_PLAYERS:
		var stocks: int = state.stocks[player_id] if player_id < state.stocks.size() else 0
		buffer.put_u8(clampi(stocks, 0, MAX_STOCKS))
	buffer.put_u16(clampi(state.time_limit_s, 0, 0xFFFF))
	buffer.put_u32(maxi(state.clock_stop_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


static func decode_match_stocks(data: PackedByteArray) -> MatchStocks:
	var result: MatchStocks = MatchStocks.new()
	if data.size() != MATCH_STOCKS_BYTES or data[0] >= (1 << MAX_PLAYERS) or data[1] > MAX_STOCKS:
		return result
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	result.in_match_mask = buffer.get_u8()
	result.stocks_per_player = buffer.get_u8()
	for player_id: int in MAX_PLAYERS:
		var stocks: int = buffer.get_u8()
		if stocks > MAX_STOCKS:
			return result
		result.stocks[player_id] = stocks
	result.time_limit_s = buffer.get_u16()
	result.clock_stop_ms = buffer.get_u32()
	result.valid = true
	return result


## Invencibilidad de un jugador (evento INVINCIBLE): player_id (u8), vida (u8) y hora de red hasta
## la que dura (u32, ms).
static func encode_invincible(player_id: int, life_id: int, until_ms: int) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(player_id & 0xFF)
	buffer.put_u8(life_id & 0xFF)
	buffer.put_u32(maxi(until_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


static func decode_invincible(data: PackedByteArray) -> Invincible:
	var result: Invincible = Invincible.new()
	if data.size() != INVINCIBLE_BYTES or data[0] >= MAX_PLAYERS:
		return result
	result.valid = true
	result.player_id = data[0]
	result.life_id = data[1]
	result.until_ms = data.decode_u32(2)
	return result


class KoReport:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	var position: Vector2 = Vector2.ZERO


class KoEvent:
	var valid: bool = false
	var victim_id: int = 0
	var victim_life: int = 0
	## Vidas que le quedan a la victima despues de este KO (valor absoluto).
	var stocks_left: int = 0
	## Ultimo jugador que le dio un golpe confirmado hace poco, o -1 (nadie: se cayo solo).
	var attacker_id: int = -1
	## KoCause.
	var cause: int = 0
	var position: Vector2 = Vector2.ZERO


class MatchStocks:
	var valid: bool = false
	## Un bit por player_id: juega la ronda en curso.
	var in_match_mask: int = 0
	var stocks_per_player: int = 0
	var stocks: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
	## 0 = sin limite de tiempo.
	var time_limit_s: int = 0
	## Hora de red a la que se paro el reloj de la ronda; 0 = corre.
	var clock_stop_ms: int = 0


class Invincible:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	var until_ms: int = 0


## Nombre que pide el dueno de un jugador (peticion SET_NAME): player_id (u8) y el nombre en UTF-8,
## que ocupa el resto del mensaje.
static func encode_set_name(player_id: int, player_name: String) -> PackedByteArray:
	var data: PackedByteArray = PackedByteArray([player_id & 0xFF])
	data.append_array(player_name.to_utf8_buffer())
	return data


## El nombre sale ya limpio y recortado. Un mensaje vacio, de un jugador imposible o mas largo de
## lo que puede ocupar un nombre sin limpiar razonable -> valid = false.
static func decode_set_name(data: PackedByteArray) -> PlayerName:
	var result: PlayerName = PlayerName.new()
	if data.is_empty() or data[0] >= MAX_PLAYERS or data.size() > 1 + MAX_NAME_REQUEST_BYTES:
		return result
	result.valid = true
	result.player_id = data[0]
	result.name = PlayerNames.from_utf8(data.slice(1))
	return result


## Quien lleva la corona (evento CROWN): player_id (u8), o NONE_BYTE si nadie.
static func encode_crown(player_id: int) -> PackedByteArray:
	return PackedByteArray([NONE_BYTE if player_id < 0 else player_id & 0xFF])


## Devuelve un PlayerName con el jugador en `player_id` (-1 = nadie) y sin nombre.
static func decode_crown(data: PackedByteArray) -> PlayerName:
	var result: PlayerName = PlayerName.new()
	if data.size() != 1 or (data[0] >= MAX_PLAYERS and data[0] != NONE_BYTE):
		return result
	result.valid = true
	result.player_id = -1 if data[0] == NONE_BYTE else data[0]
	return result


class PlayerName:
	var valid: bool = false
	var player_id: int = 0
	var name: String = ""
