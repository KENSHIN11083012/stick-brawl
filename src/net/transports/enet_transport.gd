class_name EnetTransport
extends Transport
## Conexion directa por UDP con ENet: localhost, red local o Tailscale. Es el UNICO archivo del
## proyecto que nombra clases de ENet.

## Tiempos de espera de ENet (ms): con los valores por defecto, un peer colgado tarda hasta 30 s en
## detectarse y los demas ven titeres congelados sin explicacion.
const TIMEOUT_LIMIT: int = 32
const TIMEOUT_MIN_MS: int = 3000
const TIMEOUT_MAX_MS: int = 8000


func create_host(port: int, bind_ip: String, max_clients: int) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	# Las pruebas automaticas escuchan solo en 127.0.0.1: asi Windows no muestra el aviso del Firewall.
	peer.set_bind_ip(bind_ip)
	if peer.create_server(port, max_clients, Protocol.CUSTOM_CHANNELS) != OK:
		return null
	return peer


func create_client(address: String, port: int) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_client(address, port, Protocol.CUSTOM_CHANNELS) != OK:
		return null
	return peer


func tune_peer(peer: MultiplayerPeer, peer_id: int) -> void:
	var enet: ENetMultiplayerPeer = peer as ENetMultiplayerPeer
	if enet == null:
		return
	var connection: ENetPacketPeer = enet.get_peer(peer_id)
	if connection != null:
		connection.set_timeout(TIMEOUT_LIMIT, TIMEOUT_MIN_MS, TIMEOUT_MAX_MS)


func pop_sent_bytes(peer: MultiplayerPeer) -> int:
	var enet: ENetMultiplayerPeer = peer as ENetMultiplayerPeer
	if enet == null or enet.host == null:
		return -1
	return int(enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA))


func get_display_name() -> String:
	return "ENet (IP directa)"
