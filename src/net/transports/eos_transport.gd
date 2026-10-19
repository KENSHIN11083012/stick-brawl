class_name EosTransport
extends Transport
## Conexion por el P2P de Epic Online Services (sub-fase 11c): el peer nativo EOSGMultiplayerPeer de EOSG, que
## pasa por relay de Epic cuando no hay conexion directa. Se usa para una sesion (NetManager.use_transport) y
## despues NetManager vuelve a ENet.
##
## No hay IP ni puerto: el host abre el socket SOCKET_NAME y el cliente se conecta al id de jugador de EOS del
## host (el dueno de la sala del codigo, ver EosRoom), que llega como `address`. `port` y `bind_ip` no se usan.
## El jugador de este proceso tiene que haber entrado ya en EOS (EosService READY): su id es `local_user_id`.
## Nunca nombra la clase del addon (regla 11 de la Fase 11): la crea por su nombre con ClassDB.

const SOCKET_NAME: String = "SSBGAME"

var local_user_id: String = ""


func _init(user_id: String = "") -> void:
	local_user_id = user_id


## Verdadero si el peer de EOSG existe en este proceso.
static func is_available() -> bool:
	return ClassDB.class_exists(EosService.PEER_CLASS)


func create_host(_port: int, _bind_ip: String, _max_clients: int) -> MultiplayerPeer:
	var peer: MultiplayerPeer = _make_peer()
	if peer == null:
		return null
	if (peer.call("create_server", SOCKET_NAME) as int) != OK:
		return null
	return peer


func create_client(address: String, _port: int) -> MultiplayerPeer:
	if address.strip_edges().is_empty():
		return null
	var peer: MultiplayerPeer = _make_peer()
	if peer == null:
		return null
	if (peer.call("create_client", SOCKET_NAME, address.strip_edges()) as int) != OK:
		return null
	return peer


func get_display_name() -> String:
	return "EOS"


## El peer de EOSG con el jugador de este proceso, o null si no hay extension o no se ha entrado en EOS.
func _make_peer() -> MultiplayerPeer:
	if local_user_id.is_empty() or not is_available():
		return null
	var peer: MultiplayerPeer = ClassDB.instantiate(EosService.PEER_CLASS) as MultiplayerPeer
	if peer == null:
		return null
	peer.call("set_local_user_id", local_user_id)
	return peer
