extends GutTest
## LanDiscovery: el formato de la baliza, el filtro de quien busca y a donde van las balizas; y de
## punta a punta dentro de este proceso (uno anuncia, otro busca), siempre por 127.0.0.1.

const VERSION: int = 9
const GAME_PORT: int = 24565

var _announcer: LanDiscovery = null
var _searcher: LanDiscovery = null
var _port: int = 0
var _now_ms: int = 0


func before_each() -> void:
	_announcer = LanDiscovery.new()
	_announcer.loopback_only = true
	add_child_autofree(_announcer)
	_announcer.set_process(false)
	_searcher = LanDiscovery.new()
	_searcher.loopback_only = true
	add_child_autofree(_searcher)
	_searcher.set_process(false)
	# Un puerto distinto por proceso de pruebas: puede haber varios a la vez en esta maquina.
	_port = 30000 + OS.get_process_id() % 20000
	_now_ms = 0
	NetManager.protocol_version = Protocol.VERSION


func after_each() -> void:
	NetManager.protocol_version = Protocol.VERSION

# --- La baliza ---


func test_beacon_round_trip() -> void:
	var data: PackedByteArray = LanDiscovery.encode_beacon(
		VERSION,
		GAME_PORT,
		2,
		4,
		true,
		"PORTATIL",
	)
	assert_eq(data.size(), LanDiscovery.BEACON_HEADER_BYTES + 8)
	var beacon: LanDiscovery.Beacon = LanDiscovery.decode_beacon(data)
	assert_true(beacon.valid)
	assert_eq(beacon.protocol, VERSION)
	assert_eq(beacon.port, GAME_PORT)
	assert_eq(beacon.players, 2)
	assert_eq(beacon.max_players, 4)
	assert_true(beacon.in_lobby)
	assert_eq(beacon.host_name, "PORTATIL")
	assert_eq(beacon.address, "", "la direccion no viaja: la pone quien recibe")


func test_beacon_out_of_lobby_and_empty_name() -> void:
	var beacon: LanDiscovery.Beacon = LanDiscovery.decode_beacon(
		LanDiscovery.encode_beacon(VERSION, 65535, 4, 4, false, "")
	)
	assert_true(beacon.valid)
	assert_false(beacon.in_lobby)
	assert_eq(beacon.port, 65535)
	assert_eq(beacon.host_name, "")


func test_long_names_are_cut_to_fit() -> void:
	var data: PackedByteArray = LanDiscovery.encode_beacon(
		VERSION,
		GAME_PORT,
		1,
		4,
		true,
		"N".repeat(60),
	)
	assert_eq(data.size(), LanDiscovery.BEACON_HEADER_BYTES + LanDiscovery.MAX_NAME_BYTES)
	assert_true(LanDiscovery.decode_beacon(data).valid)
	# Con caracteres de varios bytes no se parte ninguno por la mitad.
	var accents: PackedByteArray = LanDiscovery.encode_beacon(
		VERSION,
		GAME_PORT,
		1,
		4,
		true,
		"ñ".repeat(30),
	)
	var beacon: LanDiscovery.Beacon = LanDiscovery.decode_beacon(accents)
	assert_true(beacon.valid)
	assert_eq(beacon.host_name, "ñ".repeat(12), "24 bytes son 12 enes")


func test_malformed_packets_are_not_beacons() -> void:
	var good: PackedByteArray = LanDiscovery.encode_beacon(VERSION, GAME_PORT, 1, 4, true, "PC")
	assert_false(LanDiscovery.decode_beacon(PackedByteArray()).valid, "vacio")
	assert_false(LanDiscovery.decode_beacon(good.slice(0, 10)).valid, "cortado")
	var other_magic: PackedByteArray = good.duplicate()
	other_magic[0] = 0x58
	assert_false(LanDiscovery.decode_beacon(other_magic).valid, "otro juego")
	var extra: PackedByteArray = good.duplicate()
	extra.append(0)
	assert_false(LanDiscovery.decode_beacon(extra).valid, "le sobra un byte")
	var short_name: PackedByteArray = good.slice(0, good.size() - 1)
	assert_false(LanDiscovery.decode_beacon(short_name).valid, "le falta un byte del nombre")
	var too_long: PackedByteArray = good.duplicate()
	too_long.resize(LanDiscovery.BEACON_HEADER_BYTES + LanDiscovery.MAX_NAME_BYTES + 1)
	assert_false(LanDiscovery.decode_beacon(too_long).valid, "mas largo que la baliza mas larga")
	assert_false(LanDiscovery.decode_beacon(LanDiscovery.encode_beacon(VERSION, 0, 1, 4, true, "PC")).valid, "sin puerto")
	assert_false(
		LanDiscovery.decode_beacon(LanDiscovery.encode_beacon(VERSION, GAME_PORT, 5, 4, true, "PC")).valid,
		"mas jugadores que huecos",
	)
	assert_false(LanDiscovery.decode_beacon(LanDiscovery.encode_beacon(
			VERSION,
			GAME_PORT,
			0,
			0,
			true,
			"PC",
		)).valid, "sin huecos")

# --- El filtro ---


func test_the_shown_address_is_the_real_card_not_wsl() -> void:
	# Lo que daba este PC de Erick: el vEthernet de WSL antes que la Ethernet.
	var interfaces: Array[Dictionary] = [
		_interface("vEthernet (WSL (Hyper-V firewall))", ["fe80::1", "172.20.64.1"]),
		_interface("Ethernet 3", ["fe80::2", "192.168.20.45"]),
		_interface("PrivadoVPN (OpenVPN)", ["169.254.199.248"]),
		_interface("Loopback Pseudo-Interface 1", ["127.0.0.1", "::1"]),
	]
	assert_eq(LanDiscovery.pick_lan_address(interfaces), "192.168.20.45")


func test_a_vpn_address_loses_to_the_home_network() -> void:
	var interfaces: Array[Dictionary] = [
		_interface("PrivadoVPN (OpenVPN)", ["10.8.0.2"]),
		_interface("Wi-Fi", ["192.168.1.30"]),
	]
	assert_eq(LanDiscovery.pick_lan_address(interfaces), "192.168.1.30")
	var office: Array[Dictionary] = [
		_interface("vEthernet (Default Switch)", ["172.25.0.1"]),
		_interface("Ethernet", ["10.0.5.7"]),
	]
	assert_eq(
		LanDiscovery.pick_lan_address(office),
		"10.0.5.7",
		"una red 10.x de verdad gana a la virtual",
	)


func test_with_only_a_virtual_adapter_its_address_is_better_than_nothing() -> void:
	var only_wsl: Array[Dictionary] = [_interface("vEthernet (WSL)", ["172.20.64.1"])]
	assert_eq(LanDiscovery.pick_lan_address(only_wsl), "172.20.64.1")
	var none: Array[Dictionary] = [
		_interface("Loopback", ["127.0.0.1"]),
		_interface("Wi-Fi", ["8.8.8.8"]),
	]
	assert_eq(LanDiscovery.pick_lan_address(none), "", "sin IPv4 privada no hay nada que mostrar")


func test_only_open_lobbies_of_this_version_are_joinable() -> void:
	assert_true(
		LanDiscovery.is_joinable(_beacon(VERSION, 1, 4, true), VERSION),
		"en el lobby y con hueco",
	)
	assert_true(LanDiscovery.is_joinable(_beacon(VERSION, 3, 4, true), VERSION), "queda un hueco")
	assert_false(LanDiscovery.is_joinable(_beacon(VERSION, 4, 4, true), VERSION), "llena")
	assert_false(LanDiscovery.is_joinable(_beacon(VERSION, 2, 4, false), VERSION), "ya ha empezado")
	assert_false(
		LanDiscovery.is_joinable(_beacon(VERSION + 1, 1, 4, true), VERSION),
		"version mas nueva",
	)
	assert_false(
		LanDiscovery.is_joinable(_beacon(VERSION - 1, 1, 4, true), VERSION),
		"version mas vieja",
	)
	assert_false(LanDiscovery.is_joinable(null, VERSION), "sin baliza")
	assert_false(LanDiscovery.is_joinable(LanDiscovery.Beacon.new(), VERSION), "baliza no valida")


func test_beacon_port_is_next_to_the_game_port() -> void:
	assert_eq(LanDiscovery.get_beacon_port(24565), 24566)
	assert_eq(LanDiscovery.get_beacon_port(65535), 65535, "no se sale del rango de puertos")

# --- A donde van ---


func test_private_ipv4() -> void:
	for address: String in ["192.168.1.20", "10.0.0.7", "172.16.0.1", "172.31.255.1"]:
		assert_true(LanDiscovery.is_private_ipv4(address), address)
	for address: String in [
		"127.0.0.1",
		"8.8.8.8",
		"172.32.0.1",
		"169.254.1.1",
		"fe80::1",
		"10.0.0",
		"10.0.0.999",
	]:
		assert_false(LanDiscovery.is_private_ipv4(address), address)


func test_destinations() -> void:
	var local: PackedStringArray = PackedStringArray(
		["127.0.0.1", "192.168.1.20", "fe80::1", "192.168.1.33", "10.8.0.2"]
	)
	assert_eq(
		LanDiscovery.get_destinations(true, local),
		PackedStringArray(["127.0.0.1"]),
		"solo este PC",
	)
	assert_eq(
		LanDiscovery.get_destinations(false, local),
		PackedStringArray(["255.255.255.255", "192.168.1.255", "10.8.0.255", "127.0.0.1"]),
		"la difusion general, la de cada red privada (una vez) y este PC",
	)
	assert_eq(
		LanDiscovery.get_destinations(false, PackedStringArray()),
		PackedStringArray(["255.255.255.255", "127.0.0.1"]),
		"sin red",
	)

# --- De punta a punta, en este proceso ---


func test_searcher_finds_an_announced_lobby() -> void:
	assert_eq(_searcher.start_search(_port), OK, "no se pudo escuchar en el puerto de la prueba")
	_announcer.set_announcement(true, _port, 1, 4, true, "ANFITRION")
	assert_true(_announcer.is_announcing())
	var beacon: LanDiscovery.Beacon = await _exchange()
	assert_not_null(beacon, "quien busca no ve la baliza")
	if beacon == null:
		return
	assert_eq(beacon.port, _port)
	assert_eq(beacon.players, 1)
	assert_eq(beacon.host_name, "ANFITRION")
	assert_eq(beacon.address, LanDiscovery.LOOPBACK_ADDRESS)
	assert_eq(_announcer.beacons_sent, 1, "una baliza por tanda")
	assert_gte(_searcher.beacons_seen, 1)
	assert_eq(_searcher.beacons_rejected, 0)


func test_one_beacon_per_interval() -> void:
	_announcer.set_announcement(true, _port, 1, 4, true, "PC")
	_announcer.step(0)
	_announcer.step(LanDiscovery.BEACON_INTERVAL_MS - 1)
	assert_eq(_announcer.beacons_sent, 1, "antes del intervalo no sale otra")
	_announcer.step(LanDiscovery.BEACON_INTERVAL_MS)
	assert_eq(_announcer.beacons_sent, 2)
	_announcer.set_announcement(false)
	assert_false(_announcer.is_announcing())
	_announcer.step(10 * LanDiscovery.BEACON_INTERVAL_MS)
	assert_eq(_announcer.beacons_sent, 2, "sin anunciar no sale ninguna")


func test_full_started_or_other_version_lobbies_are_seen_but_not_offered() -> void:
	assert_eq(_searcher.start_search(_port), OK)
	_announcer.set_announcement(true, _port, 4, 4, true, "LLENA")
	assert_null(await _exchange(), "se ofrece una partida llena")
	_announcer.set_announcement(true, _port, 2, 4, false, "EMPEZADA")
	assert_null(await _exchange(), "se ofrece una partida empezada")
	NetManager.protocol_version = Protocol.VERSION + 1
	_announcer.set_announcement(true, _port, 1, 4, true, "OTRA VERSION")
	NetManager.protocol_version = Protocol.VERSION
	assert_null(await _exchange(), "se ofrece una partida de otra version")
	assert_gte(_searcher.beacons_seen, 3, "las balizas llegaron")
	assert_eq(_searcher.beacons_rejected, _searcher.beacons_seen, "y se rechazaron todas")
	# Y en cuanto se puede entrar, se ofrece.
	_announcer.set_announcement(true, _port, 2, 4, true, "ABIERTA")
	var beacon: LanDiscovery.Beacon = await _exchange()
	assert_not_null(beacon)
	if beacon != null:
		assert_eq(beacon.host_name, "ABIERTA")


func test_garbage_on_the_port_is_counted_and_ignored() -> void:
	assert_eq(_searcher.start_search(_port), OK)
	var noise: PacketPeerUDP = PacketPeerUDP.new()
	noise.set_dest_address(LanDiscovery.LOOPBACK_ADDRESS, LanDiscovery.get_beacon_port(_port))
	noise.put_packet("hola".to_utf8_buffer())
	assert_null(await _exchange(), "un paquete cualquiera no es una partida")
	assert_eq(_searcher.packets_malformed, 1)
	assert_eq(_searcher.beacons_seen, 0)
	noise.close()


func test_ask_round_trip() -> void:
	var ask: PackedByteArray = LanDiscovery.encode_ask(Protocol.VERSION)
	assert_eq(ask.size(), LanDiscovery.ASK_BYTES)
	assert_true(LanDiscovery.is_ask(ask))
	assert_false(
		LanDiscovery.is_ask("hola".to_utf8_buffer()),
		"un paquete cualquiera no es una pregunta",
	)
	var beacon: PackedByteArray = LanDiscovery.encode_beacon(
		Protocol.VERSION,
		GAME_PORT,
		1,
		4,
		true,
		"",
	)
	assert_false(LanDiscovery.is_ask(beacon), "una baliza no es una pregunta")
	assert_eq(LanDiscovery.get_ask_port(GAME_PORT), GAME_PORT + 2)


func test_asks_go_to_every_address_of_the_real_card_network() -> void:
	var interfaces: Array[Dictionary] = [
		_interface("vEthernet (WSL (Hyper-V firewall))", ["172.20.64.1"]),
		_interface("Ethernet 3", ["192.168.20.45"]),
		_interface("Loopback Pseudo-Interface 1", ["127.0.0.1"]),
	]
	var destinations: PackedStringArray = LanDiscovery.get_ask_destinations(false, interfaces)
	for wanted: String in [
		"255.255.255.255",
		"192.168.20.255",
		"192.168.20.1",
		"192.168.20.254",
		"127.0.0.1",
	]:
		assert_true(destinations.has(wanted), wanted)
	assert_false(destinations.has("192.168.20.45"), "a si mismo no")
	assert_false(destinations.has("192.168.20.0"), "la direccion de la red no")
	assert_false(destinations.has("172.20.64.2"), "la red de WSL no se recorre")
	# 253 direcciones de la red de la Ethernet + las difusiones (2 subredes + la general) + 127.0.0.1.
	assert_eq(destinations.size(), 253 + 3 + 1)
	var only_here: PackedStringArray = LanDiscovery.get_ask_destinations(true, interfaces)
	assert_eq(
		only_here,
		PackedStringArray([LanDiscovery.LOOPBACK_ADDRESS]),
		"en las pruebas, solo este PC",
	)


func test_a_searcher_finds_a_lobby_by_asking_alone() -> void:
	# Sin balizas (como si la red no dejara pasar las difusiones): basta con preguntar.
	_announcer.beacons_enabled = false
	assert_eq(_searcher.start_search(_port), OK)
	_announcer.set_announcement(true, _port, 1, 4, true, "SOLO PREGUNTAS")
	var beacon: LanDiscovery.Beacon = null
	for attempt: int in 20:
		_searcher.step(_now_ms)
		await wait_physics_frames(1)
		_announcer.step(_now_ms)
		await wait_physics_frames(1)
		_searcher.step(_now_ms)
		beacon = _searcher.take_found()
		if beacon != null:
			break
		_now_ms += LanDiscovery.BEACON_INTERVAL_MS
	assert_not_null(beacon, "preguntando no se encuentra la partida")
	if beacon == null:
		return
	assert_eq(beacon.host_name, "SOLO PREGUNTAS")
	assert_eq(beacon.port, _port)
	assert_eq(beacon.address, LanDiscovery.LOOPBACK_ADDRESS)
	assert_eq(_announcer.beacons_sent, 0, "no salio ninguna baliza")
	assert_gte(_announcer.asks_answered, 1)
	assert_gte(_searcher.asks_sent, 1)


func test_without_announcing_nobody_answers() -> void:
	_announcer.set_announcement(true, _port, 1, 4, true, "PC")
	_announcer.set_announcement(false)
	assert_eq(_searcher.start_search(_port), OK)
	_searcher.step(_now_ms)
	await wait_physics_frames(2)
	_announcer.step(_now_ms)
	await wait_physics_frames(2)
	_searcher.step(_now_ms)
	assert_null(_searcher.take_found())
	assert_eq(_announcer.asks_answered, 0)


func test_stopping_the_search_frees_the_port() -> void:
	assert_eq(_searcher.start_search(_port), OK)
	assert_true(_searcher.is_searching())
	var second: LanDiscovery = LanDiscovery.new()
	second.loopback_only = true
	add_child_autofree(second)
	second.set_process(false)
	assert_ne(second.start_search(_port), OK, "dos a la vez en el mismo puerto no caben")
	assert_false(second.is_searching())
	_searcher.stop_search()
	assert_false(_searcher.is_searching())
	assert_eq(second.start_search(_port), OK, "al dejar de buscar, el puerto queda libre")
	second.stop_search()


## Una tanda del que anuncia y unas cuantas lecturas del que busca. Devuelve lo que encuentra.
func _exchange() -> LanDiscovery.Beacon:
	_now_ms += LanDiscovery.BEACON_INTERVAL_MS
	_announcer.step(_now_ms)
	for attempt: int in 20:
		await wait_physics_frames(1)
		_searcher.step(_now_ms)
		var beacon: LanDiscovery.Beacon = _searcher.take_found()
		if beacon != null:
			return beacon
	return null


func _beacon(protocol: int, players: int, max_players: int, in_lobby: bool) -> LanDiscovery.Beacon:
	return LanDiscovery.decode_beacon(
		LanDiscovery.encode_beacon(protocol, GAME_PORT, players, max_players, in_lobby, "PC")
	)


func _interface(friendly: String, addresses: Array[String]) -> Dictionary:
	return {
		"index": "1",
		"name": "{%s}" % friendly.md5_text(),
		"friendly": friendly,
		"addresses": PackedStringArray(addresses),
	}
