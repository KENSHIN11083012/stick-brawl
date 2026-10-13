class_name SilenceWatch
extends RefCounted
## Vigila cuanto lleva cada peer sin enviar nada. Un proceso que muere de golpe no se despide: quien
## lo espera solo puede notar que ha dejado de hablar. El transporte tambien lo acaba notando, pero a
## su ritmo (con ENet, entre 3 y mas de 6 s segun como iba la conexion); con esto el plazo es fijo.
##
## En una sesion siempre hay trafico: cada cliente envia un ping cada medio segundo y el host le
## responde, ademas de los snapshots. TIMEOUT_MS seguidos sin oir nada es una caida.
##
## El silencio se acumula con el tiempo que ESTE proceso ha estado funcionando: un frame propio de
## mas de MAX_STEP_MS cuenta solo eso. Si quien se quedo parado fue este proceso, no ha dejado de oir
## a nadie: lo que le enviaron esta esperando y lo leera en cuanto vuelva.
##
## Logica pura: no lee la hora ni sabe de red. NetManager le dice cuando oye a alguien y cuanto
## tiempo ha pasado.

const TIMEOUT_MS: int = 4000
## Desde aqui se avisa en pantalla (ConnectionMarks) de que un peer lleva callado un rato, dos ticks de
## ping de margen despues del primero perdido y bastante antes de darlo por caido.
const WARN_MS: int = 2000
const MAX_STEP_MS: int = 100

## peer_id -> ms acumulados sin oir nada de el.
var _silence_ms: Dictionary[int, int] = { }


## Empieza a vigilar a un peer (se le acaba de oir).
func track(peer_id: int) -> void:
	_silence_ms[peer_id] = 0


func forget(peer_id: int) -> void:
	_silence_ms.erase(peer_id)


func clear() -> void:
	_silence_ms.clear()


func is_tracking(peer_id: int) -> bool:
	return _silence_ms.has(peer_id)


## Ha llegado algo de ese peer. De uno que no se vigila no hace nada.
func heard(peer_id: int) -> void:
	if _silence_ms.has(peer_id):
		_silence_ms[peer_id] = 0


## Ms que lleva callado un peer vigilado, o -1 si no se le vigila.
func get_silence_ms(peer_id: int) -> int:
	return _silence_ms.get(peer_id, -1)


## Un silencio de `silence_ms` es ya motivo de aviso (pero aun no una caida). -1 (no vigilado) no lo es.
static func is_warning(silence_ms: int) -> bool:
	return silence_ms >= WARN_MS


## Han pasado `elapsed_ms` desde la llamada anterior. Devuelve los peers que acaban de superar el
## plazo, y deja de vigilarlos: cada caida se avisa una sola vez.
func advance(elapsed_ms: int) -> PackedInt32Array:
	var step_ms: int = clampi(elapsed_ms, 0, MAX_STEP_MS)
	var silent: PackedInt32Array = PackedInt32Array()
	for peer_id: int in _silence_ms.keys():
		_silence_ms[peer_id] += step_ms
		if _silence_ms[peer_id] >= TIMEOUT_MS:
			silent.append(peer_id)
	for peer_id: int in silent:
		_silence_ms.erase(peer_id)
	return silent
