class_name AbilityLedger
extends RefCounted
## Las cuentas del cooldown de las habilidades, sin nodos ni reloj propio (la hora siempre llega de
## fuera): lo que se recuerda del ultimo uso aceptado de cada jugador, si un uso nuevo respeta el
## cooldown y cuanto le falta. Lo usan el host (para validar), todos los procesos (para saber como va
## el cooldown de cada jugador) y el controlador del dueno (para el suyo, con las mismas funciones).
##
## Las horas son de red (NetManager.now_ms), en ms. La hora de un uso la dice su dueno, que es quien
## lo vivio: asi el cooldown se mide entre dos pulsaciones del mismo reloj y no depende de lo que
## tarde cada mensaje en llegar (con latencia, jugar bien nunca se rechaza). El host solo la acota:
## si llega mas vieja que MAX_AGE_MS o mas adelantada que MAX_FUTURE_MS respecto a su propia hora,
## da por buena la mas cercana dentro de ese margen (clamp_time). Lo que un tramposo puede rascar
## mintiendo con la hora es, como mucho, MAX_AGE_MS + MAX_FUTURE_MS + TOLERANCE_MS por uso.

enum Verdict {
	OK,
	## Aun no ha pasado el cooldown desde el ultimo uso aceptado.
	COOLDOWN,
}

## Lo mas vieja que puede ser la hora de un uso al llegar al host (ms): cubre la latencia y un
## reenvio. Mas vieja, cuenta como si se hubiera usado hace este tiempo.
const MAX_AGE_MS: int = 400
## Lo mas adelantada (ms): el error del reloj de red de un cliente.
const MAX_FUTURE_MS: int = 100
## Lo que se perdona al cooldown (ms): el reloj de un cliente se corrige unos ms entre dos usos.
const TOLERANCE_MS: int = 50

var _entries: Dictionary[int, Entry] = { }


## Hora que el host da por buena para un uso que dice ser de `claimed_ms`, a su hora `now_ms`.
static func clamp_time(claimed_ms: int, now_ms: int) -> int:
	return clampi(claimed_ms, maxi(now_ms - MAX_AGE_MS, 0), now_ms + MAX_FUTURE_MS)


## Ms que faltan para poder usar otra vez (0 = ya). `has_used`: hubo un uso, a la hora `last_ms`.
static func get_remaining_ms(has_used: bool, last_ms: int, cooldown_ms: int, now_ms: int) -> int:
	if not has_used:
		return 0
	return clampi(last_ms + cooldown_ms - now_ms, 0, cooldown_ms)


## Cuanto se ha recuperado el cooldown: de 0 (recien usada) a 1 (lista).
static func get_fraction(has_used: bool, last_ms: int, cooldown_ms: int, now_ms: int) -> float:
	if not has_used or cooldown_ms <= 0:
		return 1.0
	return clampf(float(now_ms - last_ms) / float(cooldown_ms), 0.0, 1.0)


## Que pasaria con un uso nuevo de ese jugador a la hora (ya acotada) `time_ms`. No cambia nada.
## Cada vida empieza con la habilidad lista: lo apuntado en otra vida no cuenta.
func check(player_id: int, life_id: int, time_ms: int, cooldown_ms: int) -> Verdict:
	var entry: Entry = _entries.get(player_id)
	if entry == null or entry.life_id != life_id:
		return Verdict.OK
	if time_ms - entry.time_ms < cooldown_ms - TOLERANCE_MS:
		return Verdict.COOLDOWN
	return Verdict.OK


## Apunta un uso aceptado (sustituye al anterior de ese jugador) y lo devuelve.
func record(use: AbilityMessage) -> Entry:
	var entry: Entry = Entry.new()
	entry.life_id = use.life_id
	entry.ability_id = use.ability_id
	entry.use_seq = use.use_seq
	entry.time_ms = use.time_ms
	entry.origin = use.origin
	entry.vector = use.vector
	_entries[use.player_id] = entry
	return entry


## Ultimo uso aceptado de ese jugador, o null.
func get_entry(player_id: int) -> Entry:
	return _entries.get(player_id)


## Ultimo uso aceptado de ese jugador si es de esa vida; si no, null.
func get_entry_of_life(player_id: int, life_id: int) -> Entry:
	var entry: Entry = _entries.get(player_id)
	return entry if entry != null and entry.life_id == life_id else null


func forget(player_id: int) -> void:
	_entries.erase(player_id)


func clear() -> void:
	_entries.clear()


## Un uso aceptado.
class Entry:
	var life_id: int = 0
	var ability_id: int = 0
	var use_seq: int = 0
	## Hora de red del uso (la que cuenta para el cooldown).
	var time_ms: int = 0
	var origin: Vector2 = Vector2.ZERO
	var vector: Vector2 = Vector2.ZERO
	## Segundo tiempo (Ability.Stage.IMPACT) ya aceptado, a que hora y donde.
	var impact_done: bool = false
	var impact_time_ms: int = 0
	var impact_origin: Vector2 = Vector2.ZERO
