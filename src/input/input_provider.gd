class_name InputProvider
extends RefCounted
## Fuente de entrada de un jugador local: teclado, mando o guion de test.
##
## Los botones pasan por un ButtonLatch: una pulsacion mas corta que un tick se ve igualmente como
## una pulsacion de un tick, en todos los proveedores.


## Escribe en `into` el estado de la entrada para el tick de fisica `tick`. Una vez por tick.
func poll(_into: PlayerInput, _tick: int) -> void:
	pass


## Evento del motor (tecla, boton de mando...) llegado entre dos ticks. Cada proveedor mira solo los
## de su dispositivo; sirve para no perder las pulsaciones cortas. Lo llama InputRouter.
func handle_event(_event: InputEvent) -> void:
	pass


## Olvida lo que recordaba. Los botones que esten pulsados ahora no cuentan hasta que se suelten
## (el boton de unirse, o el que se tenia pulsado al reaparecer, no dispara una accion).
func reset() -> void:
	pass
