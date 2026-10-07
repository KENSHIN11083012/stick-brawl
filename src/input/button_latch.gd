class_name ButtonLatch
extends RefCounted
## Un boton visto desde los ticks de fisica. Los eventos del dispositivo llegan entre tick y tick, y
## un toque puede bajar y subir sin que ningun tick lo vea pulsado. Esta clase recuerda los flancos
## que hubo desde la ultima lectura y garantiza que ninguno se pierde: lo que entrega cambia como
## mucho una vez por tick y siempre acaba igual que el boton real.
##   toque mas corto que un tick     -> pulsado 1 tick, suelto al siguiente
##   soltar y volver a pulsar        -> suelto 1 tick, pulsado al siguiente
## Lo usan todos los proveedores (teclado, mando y guion), para que se comporten igual.

var _reported: bool = false
var _pressed_edge: bool = false
var _released_edge: bool = false
var _muted: bool = false


## Hubo una pulsacion (true) o una suelta (false) desde la ultima lectura.
func note(pressed: bool) -> void:
	if pressed:
		_pressed_edge = true
	else:
		_released_edge = true


## Lectura del tick. `down` es el estado real del boton ahora mismo. Llamar una vez por tick.
func sample(down: bool) -> bool:
	var value: bool = false
	if _muted:
		# Silenciado: no cuenta hasta que se suelte.
		if _released_edge or not down:
			_muted = false
	elif _reported:
		value = down and not _released_edge
	else:
		value = down or _pressed_edge
	_pressed_edge = false
	_released_edge = false
	_reported = value
	return value


## Olvida lo pendiente. Si el boton esta pulsado ahora (`down`), no cuenta hasta que se suelte: asi
## el boton con el que alguien se une, o el que tenia pulsado al reaparecer, no dispara nada.
func reset(down: bool) -> void:
	_reported = false
	_pressed_edge = false
	_released_edge = false
	_muted = down
