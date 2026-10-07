class_name InputProvider
extends RefCounted
## Fuente de entrada de un jugador local: teclado, mando o guion de test.


## Escribe en `into` el estado de la entrada para el tick de fisica `tick`.
func poll(_into: PlayerInput, _tick: int) -> void:
	pass
