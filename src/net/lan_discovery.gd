class_name LanDiscovery
extends Node
## Encontrar partidas en la red local sin escribir ninguna direccion. No es parte del protocolo del
## juego ni pasa por NetManager: son paquetes UDP sueltos ("balizas") que sirven para saber a quien
## conectarse; la conexion de verdad es la de siempre (NetManager.join).
##
##   quien hostea   set_announcement(true, ...): cada BEACON_INTERVAL_MS envia una baliza con el
##                  puerto de la partida, cuantos jugadores hay y si esta en el lobby. Quien decide
##                  cuando anunciar es quien lleva la partida (ArenaLobby: solo hosteando, en el
##                  lobby y con hueco).
##   quien busca    start_search(puerto): escucha en el puerto de balizas y se queda con la primera
##                  a la que se puede entrar (is_joinable: misma version del protocolo, en el lobby y
##                  con hueco). take_found() la entrega, con la direccion de quien la envio.
##
## Puerto: el de la partida + PORT_OFFSET (24566 con el puerto por defecto). Quien busca escucha en
## el de la partida que espera encontrar, que es el suyo por defecto (--port).
##
## Ademas, quien busca PREGUNTA: cada BEACON_INTERVAL_MS envia una pregunta (ASK_MAGIC y la version
## del protocolo, ASK_BYTES) desde su puerto de balizas al de preguntas (el de la partida +
## ASK_PORT_OFFSET: 24567) de toda la red, y quien anuncia contesta con su baliza solo a quien
## pregunto. La pregunta va a las mismas difusiones que las balizas y, una a una, a cada direccion
## de la red /24 de cada tarjeta de verdad de este PC (no la de WSL, VPN...: ver
## VIRTUAL_ADAPTER_HINTS). Asi se encuentra la partida aunque la red no deje pasar las difusiones
## en algun sentido (visto: anfitrion por cable y quien busca por Wi-Fi; unirse por IP si iba,
## buscar no), porque una pregunta y su respuesta directas pasan como la conexion de la partida.
##
## A donde van las balizas: a la difusion de la red (255.255.255.255 y la x.y.z.255 de cada
## direccion privada de este PC) y a 127.0.0.1, para que dos ventanas en el mismo PC se encuentren.
## Con `loopback_only` (--lan-loopback, y siempre en las pruebas automaticas) solo a 127.0.0.1, y
## quien busca escucha solo ahi: nada sale de este PC y Windows no pregunta por el Firewall. En el
## juego normal, la primera vez que se busca (escuchar en todas las redes) Windows si pregunta.
##
## Baliza (BEACON_HEADER_BYTES + nombre): MAGIC (6 bytes), version del protocolo (u16), puerto de la
## partida (u16), jugadores (u8), maximo (u8), banderas (u8: FLAG_IN_LOBBY) y nombre de quien hostea
## (u8 de longitud + hasta MAX_NAME_BYTES en UTF-8). Lo que no cuadre se cuenta y se tira.

const MAGIC: String = "SBLAN1"
const PORT_OFFSET: int = 1
const ASK_MAGIC: String = "SBASK1"
const ASK_PORT_OFFSET: int = 2
const ASK_BYTES: int = 8
const BEACON_INTERVAL_MS: int = 1000
const BEACON_HEADER_BYTES: int = 14
const MAX_NAME_BYTES: int = 24
const MAX_PORT: int = 65535
const FLAG_IN_LOBBY: int = 1
const BROADCAST_ADDRESS: String = "255.255.255.255"
const LOOPBACK_ADDRESS: String = "127.0.0.1"
const ARG_LOOPBACK: String = "lan-loopback"

## Nada sale de este PC: las balizas van solo a 127.0.0.1 y se escucha solo ahi.
var loopback_only: bool = CmdArgs.has_flag(ARG_LOOPBACK) or CmdArgs.has_flag("scenario")
## Las balizas de este proceso van solo a 127.0.0.1 aunque se pueda buscar en toda la red: la
## partida que anuncia solo escucha en este PC, y anunciarla fuera seria ofrecer algo a lo que no
## se puede entrar. Lo pone quien anuncia.
var announce_local_only: bool = false
## Balizas enviadas (una por tanda, no por destino), y lo que ha visto quien busca: balizas bien
## formadas, cuantas de ellas no valian (otra version, sin hueco, fuera del lobby) y paquetes rotos.
var beacons_sent: int = 0
var beacons_seen: int = 0
var beacons_rejected: int = 0
var packets_malformed: int = 0
## Tandas de preguntas enviadas por quien busca (una por tanda, no por destino) y preguntas
## contestadas por quien anuncia.
var asks_sent: int = 0
var asks_answered: int = 0
## Solo para pruebas: quien anuncia no envia balizas y solo contesta a las preguntas (para probar
## que basta con ellas).
var beacons_enabled: bool = true

var _sender: PacketPeerUDP = null
var _payload: PackedByteArray = PackedByteArray()
var _beacon_port: int = 0
var _next_send_ms: int = 0
var _listener: PacketPeerUDP = null
var _found: Beacon = null
## (Quien anuncia) Donde escucha las preguntas; null si no se pudo abrir el puerto (otra partida
## de este PC ya lo tiene): entonces solo valen sus balizas.
var _asks: PacketPeerUDP = null
## (Quien busca) Puerto de preguntas de la partida que busca y cuando toca la siguiente tanda.
var _ask_port: int = 0
var _next_ask_ms: int = 0
## Con --tick-clock (las corridas de un proceso con --fixed-fps, donde el juego va mas deprisa que
## el reloj de la maquina) el intervalo de las balizas se cuenta en ticks de fisica, como hace
## NetManager con la hora de la partida: una baliza cada 120 ticks, siempre.
var _tick_clock: bool = CmdArgs.has_flag("tick-clock")


## Lo que dice una baliza. `address` no viaja: es de donde llego.
class Beacon:
	extends RefCounted

	var valid: bool = false
	var protocol: int = 0
	## Puerto de la partida (no el de las balizas).
	var port: int = 0
	var players: int = 0
	var max_players: int = 0
	var in_lobby: bool = false
	var host_name: String = ""
	var address: String = ""


func _process(_delta: float) -> void:
	if _tick_clock:
		@warning_ignore("integer_division")
		step(Engine.get_physics_frames() * 1000 / NetManager.TICKS_PER_SECOND)
	else:
		step(Time.get_ticks_msec())


func _exit_tree() -> void:
	set_announcement(false)
	stop_search()

# --- Baliza ---


static func encode_beacon(
	protocol: int,
	port: int,
	players: int,
	max_players: int,
	in_lobby: bool,
	host_name: String,
) -> PackedByteArray:
	var name_bytes: PackedByteArray = host_name.to_utf8_buffer()
	if name_bytes.size() > MAX_NAME_BYTES:
		# Recortar por bytes puede partir un caracter: se recorta por caracteres hasta que quepa.
		var shorter: String = host_name
		while shorter.to_utf8_buffer().size() > MAX_NAME_BYTES:
			shorter = shorter.left(shorter.length() - 1)
		name_bytes = shorter.to_utf8_buffer()
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_data(MAGIC.to_ascii_buffer())
	buffer.put_u16(protocol & 0xFFFF)
	buffer.put_u16(port & 0xFFFF)
	buffer.put_u8(clampi(players, 0, 255))
	buffer.put_u8(clampi(max_players, 0, 255))
	buffer.put_u8(FLAG_IN_LOBBY if in_lobby else 0)
	buffer.put_u8(name_bytes.size())
	buffer.put_data(name_bytes)
	return buffer.data_array


## Datos que no son una baliza -> valid = false.
static func decode_beacon(data: PackedByteArray) -> Beacon:
	var beacon: Beacon = Beacon.new()
	if data.size() < BEACON_HEADER_BYTES or data.size() > BEACON_HEADER_BYTES + MAX_NAME_BYTES:
		return beacon
	var magic: PackedByteArray = MAGIC.to_ascii_buffer()
	if data.slice(0, magic.size()) != magic:
		return beacon
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	buffer.seek(magic.size())
	beacon.protocol = buffer.get_u16()
	beacon.port = buffer.get_u16()
	beacon.players = buffer.get_u8()
	beacon.max_players = buffer.get_u8()
	beacon.in_lobby = (buffer.get_u8() & FLAG_IN_LOBBY) != 0
	var name_size: int = buffer.get_u8()
	if name_size != data.size() - BEACON_HEADER_BYTES:
		return beacon
	beacon.host_name = data.slice(BEACON_HEADER_BYTES).get_string_from_utf8()
	beacon.valid = (
		beacon.port > 0 and beacon.max_players > 0 and beacon.players <= beacon.max_players
	)
	return beacon


## Pregunta de quien busca: ASK_MAGIC (6 bytes) y su version del protocolo (u16).
static func encode_ask(protocol: int) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_data(ASK_MAGIC.to_ascii_buffer())
	buffer.put_u16(protocol & 0xFFFF)
	return buffer.data_array


## Verdadero si esos datos son una pregunta bien formada.
static func is_ask(data: PackedByteArray) -> bool:
	var magic: PackedByteArray = ASK_MAGIC.to_ascii_buffer()
	return data.size() == ASK_BYTES and data.slice(0, magic.size()) == magic


## Verdadero si a la partida de esa baliza puede entrar un proceso con la version `protocol`: misma
## version, en el lobby y con hueco.
static func is_joinable(beacon: Beacon, protocol: int) -> bool:
	return (
		beacon != null and beacon.valid and beacon.protocol == protocol
		and beacon.in_lobby and beacon.players < beacon.max_players
	)


## Puerto de las balizas de una partida que escucha en `game_port`.
static func get_beacon_port(game_port: int) -> int:
	return clampi(game_port + PORT_OFFSET, 1, MAX_PORT)


## Puerto donde quien anuncia esa partida escucha las preguntas.
static func get_ask_port(game_port: int) -> int:
	return clampi(game_port + ASK_PORT_OFFSET, 1, MAX_PORT)


## Trozos del nombre de un adaptador de red que no es una tarjeta de verdad (WSL, Hyper-V, Docker,
## maquinas virtuales, VPN): su IP privada no la alcanza otro PC de la red (visto: con WSL, Windows da
## antes la 172.20.x del vEthernet que la 192.168.x de la Ethernet).
const VIRTUAL_ADAPTER_HINTS: Array[String] = [
	"vethernet",
	"wsl",
	"hyper-v",
	"docker",
	"virtualbox",
	"vmware",
	"vpn",
	"tap-",
	"tun",
	"loopback",
	"bluetooth",
]


## La IPv4 de este PC que hay que dar a otro de la red para que entre, o "" si no hay ninguna privada.
## `interfaces`: lo que da IP.get_local_interfaces() (diccionarios con "name", "friendly" y
## "addresses"). Primero las de adaptadores de verdad; entre ellas, 192.168.x, luego 10.x y luego
## 172.16-31.x (la que suelen usar WSL y Docker); a igualdad, la del primer adaptador.
static func pick_lan_address(interfaces: Array[Dictionary]) -> String:
	var best: String = ""
	var best_score: int = -1
	for interface: Dictionary in interfaces:
		var virtual: bool = is_virtual_adapter(interface)
		for address: String in get_interface_addresses(interface):
			if not is_private_ipv4(address):
				continue
			var score: int = (0 if virtual else 10) + _private_range_rank(address)
			if score > best_score:
				best = address
				best_score = score
	return best


## Verdadero si ese adaptador (uno de IP.get_local_interfaces()) no es una tarjeta de verdad.
static func is_virtual_adapter(interface: Dictionary) -> bool:
	var label: String = (
		"%s %s" % [str(interface.get("friendly", "")), str(interface.get("name", ""))]
	).to_lower()
	for hint: String in VIRTUAL_ADAPTER_HINTS:
		if label.contains(hint):
			return true
	return false


## Las direcciones de un adaptador de IP.get_local_interfaces().
static func get_interface_addresses(interface: Dictionary) -> PackedStringArray:
	var addresses: PackedStringArray = PackedStringArray()
	var listed: Variant = interface.get("addresses", PackedStringArray())
	if listed is PackedStringArray:
		addresses = listed as PackedStringArray
	elif listed is Array:
		for item: Variant in listed as Array:
			addresses.append(str(item))
	return addresses


## A donde van las preguntas de quien busca (ver la cabecera): las difusiones de get_destinations y
## cada direccion x.y.z.1-254 de la red /24 de cada IPv4 privada de una tarjeta de verdad (menos la
## propia). `interfaces`: lo que da IP.get_local_interfaces().
static func get_ask_destinations(
	only_loopback: bool,
	interfaces: Array[Dictionary],
) -> PackedStringArray:
	var local: PackedStringArray = PackedStringArray()
	for interface: Dictionary in interfaces:
		local.append_array(get_interface_addresses(interface))
	var destinations: PackedStringArray = get_destinations(only_loopback, local)
	if only_loopback:
		return destinations
	for interface: Dictionary in interfaces:
		if is_virtual_adapter(interface):
			continue
		for address: String in get_interface_addresses(interface):
			if not is_private_ipv4(address):
				continue
			var parts: PackedStringArray = address.split(".")
			var prefix: String = "%s.%s.%s." % [parts[0], parts[1], parts[2]]
			for host: int in range(1, 255):
				var target: String = prefix + str(host)
				if target != address and not destinations.has(target):
					destinations.append(target)
	return destinations


## 3 para 192.168.x, 2 para 10.x, 1 para 172.16-31.x (solo IPv4 privadas).
static func _private_range_rank(address: String) -> int:
	if address.begins_with("192.168."):
		return 3
	if address.begins_with("10."):
		return 2
	return 1


## Verdadero si `address` es una IPv4 de red privada (10.x, 172.16-31.x, 192.168.x).
static func is_private_ipv4(address: String) -> bool:
	var parts: PackedStringArray = address.split(".")
	if parts.size() != 4:
		return false
	for part: String in parts:
		if not part.is_valid_int() or part.to_int() < 0 or part.to_int() > 255:
			return false
	var first: int = parts[0].to_int()
	var second: int = parts[1].to_int()
	return (
		first == 10 or (first == 192 and second == 168)
		or (first == 172 and second >= 16 and second <= 31)
	)


## A donde van las balizas de este PC (ver la cabecera). `local_addresses`: las direcciones de este
## PC (IP.get_local_addresses()).
static func get_destinations(
	only_loopback: bool,
	local_addresses: PackedStringArray,
) -> PackedStringArray:
	var destinations: PackedStringArray = PackedStringArray()
	if not only_loopback:
		destinations.append(BROADCAST_ADDRESS)
		for address: String in local_addresses:
			if not is_private_ipv4(address):
				continue
			var parts: PackedStringArray = address.split(".")
			var subnet: String = "%s.%s.%s.255" % [parts[0], parts[1], parts[2]]
			if not destinations.has(subnet):
				destinations.append(subnet)
	destinations.append(LOOPBACK_ADDRESS)
	return destinations

# --- Quien hostea ---


## Empieza, actualiza o deja de anunciar la partida de este proceso. Con `active`, la baliza lleva
## esos datos desde la siguiente tanda (la primera sale en el siguiente frame).
func set_announcement(
	active: bool,
	game_port: int = 0,
	players: int = 0,
	max_players: int = 0,
	in_lobby: bool = true,
	host_name: String = "",
) -> void:
	if not active:
		if _sender != null:
			_sender.close()
			_sender = null
		_close_asks()
		_payload = PackedByteArray()
		return
	_payload = encode_beacon(
		NetManager.protocol_version,
		game_port,
		players,
		max_players,
		in_lobby,
		host_name,
	)
	_beacon_port = get_beacon_port(game_port)
	if _sender == null:
		_sender = PacketPeerUDP.new()
		_sender.set_broadcast_enabled(true)
		_next_send_ms = 0
	if _asks == null:
		var asks: PacketPeerUDP = PacketPeerUDP.new()
		var only_here: bool = loopback_only or announce_local_only
		if asks.bind(get_ask_port(game_port), LOOPBACK_ADDRESS if only_here else "*") == OK:
			_asks = asks


func is_announcing() -> bool:
	return _sender != null


func _close_asks() -> void:
	if _asks != null:
		_asks.close()
		_asks = null

# --- Quien busca ---


## Empieza a escuchar balizas de partidas que usan `game_port`. Devuelve el error si no se puede
## abrir el puerto (otro proceso de este PC ya esta buscando).
func start_search(game_port: int) -> Error:
	stop_search()
	var listener: PacketPeerUDP = PacketPeerUDP.new()
	var bind_address: String = LOOPBACK_ADDRESS if loopback_only else "*"
	var error: Error = listener.bind(get_beacon_port(game_port), bind_address)
	if error != OK:
		return error
	listener.set_broadcast_enabled(true)
	_listener = listener
	_found = null
	_ask_port = get_ask_port(game_port)
	_next_ask_ms = 0
	return OK


func stop_search() -> void:
	if _listener != null:
		_listener.close()
		_listener = null
	_found = null


func is_searching() -> bool:
	return _listener != null


## La primera partida encontrada a la que se puede entrar, o null si aun no hay ninguna. No deja de
## buscar: eso lo decide quien llama (stop_search).
func take_found() -> Beacon:
	var beacon: Beacon = _found
	_found = null
	return beacon

# --- Cada frame ---


## Envia la baliza si toca y atiende lo que haya llegado. `now_ms`: reloj local (ms). Lo llama
## _process; las pruebas, a mano.
func step(now_ms: int) -> void:
	if _sender != null and now_ms >= _next_send_ms:
		_next_send_ms = now_ms + BEACON_INTERVAL_MS
		if beacons_enabled:
			_send_beacon()
	if _asks != null:
		_answer_asks()
	if _listener != null:
		if now_ms >= _next_ask_ms:
			_next_ask_ms = now_ms + BEACON_INTERVAL_MS
			_send_asks()
		_read_beacons()


func _send_beacon() -> void:
	beacons_sent += 1
	var only_here: bool = loopback_only or announce_local_only
	for address: String in get_destinations(only_here, IP.get_local_addresses()):
		if _sender.set_dest_address(address, _beacon_port) == OK:
			# Un destino al que no se llega (sin red) no es un error del juego: se intenta el siguiente.
			_sender.put_packet(_payload)


## (Quien busca) Una tanda de preguntas, desde el puerto donde escucha: la respuesta llega ahi.
func _send_asks() -> void:
	asks_sent += 1
	var ask: PackedByteArray = encode_ask(NetManager.protocol_version)
	for address: String in get_ask_destinations(loopback_only, IP.get_local_interfaces()):
		if _listener.set_dest_address(address, _ask_port) == OK:
			_listener.put_packet(ask)


## (Quien anuncia) Contesta con la baliza a cada pregunta, solo a quien pregunto.
func _answer_asks() -> void:
	while _asks.get_available_packet_count() > 0:
		var data: PackedByteArray = _asks.get_packet()
		if not is_ask(data) or _payload.is_empty():
			continue
		var address: String = _asks.get_packet_ip()
		var port: int = _asks.get_packet_port()
		if _asks.set_dest_address(address, port) == OK:
			_asks.put_packet(_payload)
			asks_answered += 1


func _read_beacons() -> void:
	while _listener.get_available_packet_count() > 0:
		var data: PackedByteArray = _listener.get_packet()
		var beacon: Beacon = decode_beacon(data)
		if not beacon.valid:
			packets_malformed += 1
			continue
		beacon.address = _listener.get_packet_ip()
		beacons_seen += 1
		if not is_joinable(beacon, NetManager.protocol_version):
			beacons_rejected += 1
		elif _found == null:
			_found = beacon
