class_name EnetTransport
extends Transport
## Conexion directa por UDP con ENet: localhost, red local o Tailscale. Es el UNICO archivo del
## proyecto que nombra clases de ENet.

## Tiempos de espera de ENet (ms): con los valores por defecto, un peer colgado tarda hasta 30 s en
## detectarse y los demas ven titeres congelados sin explicacion.
const TIMEOUT_LIMIT: int = 32
const TIMEOUT_MIN_MS: int = 3000
const TIMEOUT_MAX_MS: int = 8000
## Cada cuanto revisa ENet su limitador de paquetes no fiables (su valor por defecto).
const THROTTLE_INTERVAL_MS: int = 5000


func create_host(port: int, bind_ip: String, max_clients: int) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	# Las pruebas automaticas escuchan solo en 127.0.0.1: asi Windows no muestra el aviso del Firewall.
	peer.set_bind_ip(bind_ip)
	# Sin numero de canales a proposito (ENet reserva el maximo). En Godot 4.7.2, pedirlo aqui hace
	# que el servidor anuncie un ancho de banda de entrada de unos pocos bytes por segundo, y cada
	# cliente se pasa su primer segundo sin enviar casi ningun paquete no fiable (medido en 2e1).
	if peer.create_server(port, max_clients) != OK:
		return null
	return peer


func create_client(address: String, port: int) -> MultiplayerPeer:
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		return null
	return peer


func tune_peer(peer: MultiplayerPeer, peer_id: int) -> void:
	var enet: ENetMultiplayerPeer = peer as ENetMultiplayerPeer
	if enet == null:
		return
	var connection: ENetPacketPeer = enet.get_peer(peer_id)
	if connection != null:
		connection.set_timeout(TIMEOUT_LIMIT, TIMEOUT_MIN_MS, TIMEOUT_MAX_MS)
		# ENet descarta a proposito paquetes no fiables cuando el tiempo de ida y vuelta empeora, y en
		# localhost ese tiempo baila de 0 a 8 ms con cada frame: se perdian 2 de cada 3 snapshots.
		# Con deceleracion 0 el limitador se queda siempre abierto; a 30 paquetes por segundo no hace falta.
		connection.throttle_configure(THROTTLE_INTERVAL_MS, ENetPacketPeer.PACKET_THROTTLE_SCALE, 0)


func is_peer_connected(peer: MultiplayerPeer, peer_id: int) -> bool:
	var enet: ENetMultiplayerPeer = peer as ENetMultiplayerPeer
	if enet == null:
		return false
	var connection: ENetPacketPeer = enet.get_peer(peer_id)
	return connection != null and connection.get_state() == ENetPacketPeer.STATE_CONNECTED


func pop_sent_bytes(peer: MultiplayerPeer) -> int:
	var enet: ENetMultiplayerPeer = peer as ENetMultiplayerPeer
	if enet == null or enet.host == null:
		return -1
	return int(enet.host.pop_statistic(ENetConnection.HOST_TOTAL_SENT_DATA))


func get_display_name() -> String:
	return "ENet (IP directa)"
