class_name TrapScenario
extends AbilityScenario
## Base de los escenarios de las trampas de los niveles (sc_trap_*). Es el escenario de las
## habilidades (AbilityScenario: Main, lobby, RoundFlow, dos jugadores, igual en local y en red)
## jugado en el nivel de la trampa, mas lo comun para probar una trampa por el camino de verdad
## (TrapAuthority y la cadena de golpes de CombatAuthority):
##
##   --user=<id>    quien toca la trampa (la "victima"; por defecto el 0, del host)
##   --rival=<id>   el otro jugador, que no toca nada (por defecto el 1)
##   --plan=shot    guion corto para una captura (con ventana)
##
## Cada proceso maneja solo a sus jugadores; el guion corre igual en todos y cada uno hace lo que
## le toca. Semillas pares: todo espejado (`side` = -1).
##
## Lo que deben dar igual todos los procesos (lo cruza tools\run_net_pair.ps1): el % de cada
## jugador, la lista de golpes confirmados y la de golpes de trampa.

## Ticks que se espera, como mucho, a que un toque acabe en golpe confirmado (ida y vuelta al host).
const HIT_WAIT_TICKS: int = 90
const TENTHS: float = 10.0

var traps: TrapAuthority = null
## (Quien simula a la victima) Hora de red de cada aviso que salio de este proceso.
var touch_times_ms: PackedInt32Array = PackedInt32Array()
## Hora de red (de este proceso) a la que llego cada golpe de trampa aceptado.
var trap_hit_times_ms: PackedInt32Array = PackedInt32Array()

var _touches_seen: int = 0


func setup() -> void:
	traps = (get_tree().current_scene as Main).get_traps()
	traps.trap_hit.connect(_on_trap_hit)
	super.setup()


func step(p_tick: int) -> void:
	# Antes del guion: los avisos que salieron en el tick anterior.
	while _touches_seen < traps.touches_sent:
		_touches_seen += 1
		touch_times_ms.append(NetManager.now_ms() - start_ms)
	super.step(p_tick)

# --- Herramientas del guion ---


## Trampa con ese numero en el nivel cargado.
func get_trap(trap_id: int) -> Trap:
	return traps.get_trap(trap_id)


## Golpes de trampa aceptados por el host que han llegado a este proceso.
func get_trap_hits() -> int:
	return traps.hit_log.size()


## (Corrutina) Sujeta a un jugador de este proceso con la cadera en `hip` durante `ticks` ticks,
## recolocandolo en cada uno: lo que le lance no lo saca de ahi.
func hold_at(player_id: int, hip: Vector2, ticks: int) -> void:
	for index: int in ticks:
		place(player_id, hip)
		await stepped


## (Corrutina) Como hold_at, hasta que la hora de la ronda llega a `offset_ms`.
func hold_until_ms(player_id: int, hip: Vector2, offset_ms: int) -> void:
	while now_ms() < offset_ms:
		place(player_id, hip)
		await stepped


## (Corrutina) Espera a que hayan llegado `count` golpes de trampa; si no llegan a tiempo, lo
## apunta como problema.
func wait_trap_hits(count: int, what: String, timeout_ticks: int = HIT_WAIT_TICKS) -> void:
	var waited: int = 0
	while get_trap_hits() < count and waited < timeout_ticks:
		await stepped
		waited += 1
	expect(
		get_trap_hits() >= count,
		"%s: llegaron %d golpes de trampa (%d)" % [what, get_trap_hits(), count],
	)


## (Corrutina) Espera a que haya `count` golpes confirmados (HIT_COMMIT) en este proceso.
func wait_commits(count: int, what: String, timeout_ticks: int = HIT_WAIT_TICKS) -> void:
	var waited: int = 0
	while commit_log.size() < count and waited < timeout_ticks:
		await stepped
		waited += 1
	expect(
		commit_log.size() >= count,
		"%s: %d golpes confirmados (%d)" % [what, commit_log.size(), count],
	)


## Envia al host, sin pasar por la deteccion, un aviso de trampa por lo demas valido. Solo lo envia
## el proceso que maneja a `sender_id` (asi sale una sola vez en red).
func forge_touch(sender_id: int, player_id: int, trap_id: int, life_offset: int = 0) -> void:
	if not owns(sender_id):
		return
	var touch: TrapAuthority.Touch = TrapAuthority.Touch.new()
	touch.valid = true
	touch.player_id = player_id
	touch.life_id = (spawner.get_life_id(player_id) + life_offset) % 256
	touch.trap_id = trap_id
	touch.side = side
	touch.time_ms = NetManager.now_ms()
	touch.source = get_center(player_id)
	traps.send_touch(touch)
	# Un aviso falso no cuenta como toque de verdad.
	_touches_seen += 1


## % de un jugador en decimas, tal como lo lleva este proceso.
func tenths_of(player_id: int) -> int:
	return MatchState.get_percent_tenths(player_id)


## Lo comun de las trampas al terminar: llamar desde record().
func record_traps() -> void:
	metrics["level"] = MatchState.level_id
	metrics["trap_count"] = traps.get_traps().size()
	metrics["trap_log"] = " ".join(traps.hit_log)
	metrics["touches_sent"] = traps.touches_sent
	metrics["touch_times_ms"] = touch_times_ms
	metrics["trap_hit_times_ms"] = trap_hit_times_ms
	if NetManager.is_host():
		metrics["trap_discards"] = traps.describe_discards()
		metrics["touches_accepted"] = traps.touches_accepted
		metrics["trap_hits_refused"] = traps.hits_refused


func _on_trap_hit(_trap_id: int, _hit: Protocol.HitEvent) -> void:
	trap_hit_times_ms.append(NetManager.now_ms() - start_ms)
