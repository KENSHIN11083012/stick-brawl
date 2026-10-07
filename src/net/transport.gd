class_name Transport
extends RefCounted
## Forma de conectar dos partidas. El juego solo conoce esta clase: cambiar de ENet a un relay
## (Steam, EOS) en la Fase 11 es anadir otra subclase, sin tocar nada fuera de src/net/.
##
## Topologia en estrella: los clientes solo hablan con el host (peer 1) y el host reenvia.


## Crea el peer del host, o null si no se pudo (puerto ocupado, etc.).
func create_host(_port: int, _bind_ip: String, _max_clients: int) -> MultiplayerPeer:
	return null


## Crea el peer de un cliente que se conecta a `address`, o null si no se pudo empezar.
func create_client(_address: String, _port: int) -> MultiplayerPeer:
	return null


## Ajustes por conexion (tiempos de espera) cuando un peer queda conectado.
func tune_peer(_peer: MultiplayerPeer, _peer_id: int) -> void:
	pass


## Falso si la conexion con ese peer ya esta cerrada o cerrandose (no se le puede enviar nada).
func is_peer_connected(_peer: MultiplayerPeer, _peer_id: int) -> bool:
	return true


## Bytes enviados desde la ultima llamada, contando cabeceras del transporte; -1 si no lo sabe.
func pop_sent_bytes(_peer: MultiplayerPeer) -> int:
	return -1


## Nombre para mostrar en el lobby y en los registros.
func get_display_name() -> String:
	return "desconocido"
