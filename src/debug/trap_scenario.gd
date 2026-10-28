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
## jugador, la lista de golpes confirmados, la de golpes de trampa y la de KO por trampa mortal
## (`trap_kos`, sub-fase P7: lava, laseres y paredes matan al tocarlos).

## Ticks que se espera, como mucho, a que un toque acabe en golpe confirmado (ida y vuelta al host).
const HIT_WAIT_TICKS: int = 90
const TENTHS: float = 10.0
## Lo que se escribe en una lista que se cruza entre procesos cuando no tiene nada.
const NONE_TEXT: String = "(ninguno)"
## Seguimiento de una trampa movil: lo mas que puede apartarse el nodo de su funcion (px) y lo mas
## vieja que puede ser la hora que ensena (ms): dos frames en local; en red, un tiron de la maquina.
const MAX_SHOW_ERROR: float = 0.01
const MAX_SHOW_AGE_MS: int = 20
const MAX_NET_SHOW_AGE_MS: int = 120

var traps: TrapAuthority = null
## (Quien simula a la victima) Hora de red de cada aviso de verdad que salio de este proceso, en ms
## de la ronda: la que lleva el aviso (TrapAuthority.touch_sent), que es con la que se cuenta el
## cooldown. No la del tick en que el guion se entera: esa llega a ir 12-15 ms tarde con frames
## cargados, y dos avisos a 500 ms justos parecian estar a 491.
var touch_times_ms: PackedInt32Array = PackedInt32Array()
## (Solo se anota) Lo que tardo el guion en enterarse de cada aviso: hora de red de su step
## siguiente menos la del aviso. Es lo que antes se sumaba, desigual, a cada hora de touch_times_ms.
var touch_seen_late_ms: PackedInt32Array = PackedInt32Array()
## Hora de red (de este proceso) a la que llego cada golpe de trampa aceptado.
var trap_hit_times_ms: PackedInt32Array = PackedInt32Array()
## % (decimas) que ESTE proceso llevaba para la victima de cada golpe confirmado, mirado en el
## mismo instante en que se confirma (uno por entrada de `commit_log`). Ver tenths_at_commit.
var commit_tenths: PackedInt32Array = PackedInt32Array()
## KO por trampa mortal que llegaron a este proceso, en orden: "victima:vida".
var trap_kos: PackedStringArray = PackedStringArray()
## Avisos de verdad que salieron de este proceso hacia una trampa mortal (no se predicen).
var lethal_touches: int = 0
## Hora de la ronda (ms) a la que llego a este proceso cada KO de `trap_kos`.
var trap_ko_times_ms: PackedInt32Array = PackedInt32Array()

## Seguimiento de una trampa que cambia con el reloj (track): lo que dice su funcion pura en cada
## marca de la hora de la ronda ("ms:descripcion"; debe salir igual en todos los procesos) y, de
## este proceso, cuanto mas tarde de cada marca paso su reloj por ella, lo mas que se aparto el
## nodo de lo que tocaba ensenar y lo mas vieja que llego a ser la hora ensenada.
var track_points: PackedStringArray = PackedStringArray()
var track_late_ms: PackedInt32Array = PackedInt32Array()
var track_show_error: float = 0.0
var track_show_age_ms: int = 0

## Horas de red de los avisos de verdad que el guion aun no ha visto en un step.
var _touches_unseen: PackedInt64Array = PackedInt64Array()
## forge_touch esta enviando un aviso falso: no cuenta como aviso de verdad.
var _forging: bool = false
## Golpes de trampa que llegaron a este proceso, por el sonido que les toca (SfxTraps.get_hit_sound).
var expected_hit_sounds: Dictionary[StringName, int] = { }
var _tracked: Trap = null
var _track_every_ms: int = 0
var _track_next_ms: int = 0
var _track_end_ms: int = 0


func setup() -> void:
	traps = (get_tree().current_scene as Main).get_traps()
	traps.trap_hit.connect(_on_trap_hit)
	traps.touch_sent.connect(_on_touch_sent)
	super.setup()
	# Despues del de AbilityScenario (que apunta `commit_log`): las dos listas van a la par.
	if combat != null:
		combat.hit_committed.connect(_on_commit_seen)
	MatchState.player_ko.connect(_on_ko_seen)


func step(p_tick: int) -> void:
	# Antes del guion: lo que tardo en verse cada aviso que salio en el tick anterior (solo se anota).
	for sent_ms: int in _touches_unseen:
		touch_seen_late_ms.append(NetManager.now_ms() - sent_ms)
	_touches_unseen.clear()
	if _tracked != null and start_ms != 0 and is_instance_valid(_tracked):
		_track_step()
	super.step(p_tick)


## Empieza a seguir una trampa: una marca cada `every_ms` desde `from_ms` hasta `until_ms` (ms de
## la ronda).
func track(trap: Trap, every_ms: int, from_ms: int, until_ms: int) -> void:
	_tracked = trap
	_track_every_ms = maxi(every_ms, 1)
	_track_next_ms = from_ms
	_track_end_ms = until_ms


func _track_step() -> void:
	var elapsed_ms: int = now_ms()
	while _track_next_ms <= _track_end_ms and _track_next_ms <= elapsed_ms:
		track_points.append("%d:%s" % [_track_next_ms, _tracked.describe_at(_track_next_ms)])
		track_late_ms.append(elapsed_ms - _track_next_ms)
		_track_next_ms += _track_every_ms
	if elapsed_ms < 0:
		return
	track_show_error = maxf(track_show_error, _tracked.get_show_error())
	track_show_age_ms = maxi(track_show_age_ms, elapsed_ms - _tracked.shown_ms)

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


## (Corrutina) KO por una trampa mortal: quien simula al jugador lo sujeta con la cadera en `hip`
## (dentro de la trampa) hasta que el host lo mata; todos los procesos esperan a verlo reaparecer en
## su vida nueva, donde decida el arbitro. Apunta un problema si no muere en
## `timeout_ticks`.
##
## Se espera ESE KO (el de esa vida del jugador), no "uno mas que antes": en red, el proceso que no
## simula al jugador puede ir un tick por detras y recibir el KO antes de llegar aqui.
func lethal_touch(
	player_id: int,
	hip: Vector2,
	what: String,
	timeout_ticks: int = WAIT_TICKS,
) -> void:
	var dying_life: int = _expected_lives.get(player_id, 0)
	_expected_lives[player_id] = (dying_life + 1) % 256
	var ko: String = "%d:%d" % [player_id, dying_life]
	var waited: int = 0
	while not trap_kos.has(ko) and waited < timeout_ticks:
		if owns(player_id) and spawner.get_player_node(player_id) != null:
			place(player_id, hip)
		await stepped
		waited += 1
	expect(trap_kos.has(ko), "%s: la trampa no lo mato" % what)
	# Solo que haya reaparecido (el KO ya lo dice trap_kos): si el guion pide otra reaparicion justo
	# despues, la vida nueva llega sin invencibilidad y "reaparecido e invencible" no se cumpliria.
	await wait_until(
		has_reached_life.bind(player_id, _expected_lives[player_id]),
		WAIT_TICKS,
		"%s: que reaparezca el jugador %d" % [what, player_id],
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
	# Un aviso falso no cuenta como toque de verdad.
	_forging = true
	traps.send_touch(touch)
	_forging = false


## % de un jugador en decimas, tal como lo lleva este proceso AHORA. Ojo en red: una reaparicion
## que pide el guion la hace el host a su hora, y pone el % a 0; si este proceso llega a esa misma
## hora un frame mas tarde que el host, ya lee 0. Para "el % tras el golpe N" usar tenths_at_commit.
func tenths_of(player_id: int) -> int:
	return MatchState.get_percent_tenths(player_id)


## % (decimas) que este proceso llevaba para la victima justo al confirmarse el golpe numero
## `count` de `commit_log` (el primero es el 1), o -1 si ese golpe aun no ha llegado. Es el estado
## de este proceso (MatchState), no lo que dice el mensaje; se apunta en el instante de la
## confirmacion, asi que no depende de cuando se mire: lo que pase despues (una reaparicion) no lo
## cambia.
func tenths_at_commit(count: int) -> int:
	if count < 1 or count > commit_tenths.size():
		return -1
	return commit_tenths[count - 1]


## La lista de golpes confirmados, que se cruza entre procesos, nunca va vacia (run_net_pair toma
## un valor vacio por una medida que falta): con una trampa mortal no hay golpes, y eso se escribe.
func _record_common() -> void:
	super._record_common()
	if commit_log.is_empty():
		metrics["commit_log"] = NONE_TEXT


## Lo comun de las trampas al terminar: llamar desde record().
func record_traps() -> void:
	_check_trap_sounds()
	metrics["level"] = MatchState.level_id
	metrics["trap_count"] = traps.get_traps().size()
	metrics["trap_log"] = " ".join(traps.hit_log) if not traps.hit_log.is_empty() else NONE_TEXT
	# Con el numero delante: una lista vacia no se puede cruzar entre procesos (run_net_pair).
	metrics["trap_kos"] = ("%d %s" % [trap_kos.size(), " ".join(trap_kos)]).strip_edges()
	metrics["trap_ko_times_ms"] = trap_ko_times_ms
	metrics["touches_sent"] = traps.touches_sent
	metrics["touch_times_ms"] = touch_times_ms
	metrics["touch_seen_late_ms"] = touch_seen_late_ms
	metrics["trap_hit_times_ms"] = trap_hit_times_ms
	_record_predictions()
	if _tracked != null:
		metrics["track"] = " ".join(track_points)
		metrics["track_marks"] = track_points.size()
		var worst_late: int = 0
		for late: int in track_late_ms:
			worst_late = maxi(worst_late, late)
		metrics["track_worst_late_ms"] = worst_late
		metrics["track_show_error_px"] = snappedf(track_show_error, 0.001)
		metrics["track_show_age_ms"] = track_show_age_ms
		# Lo que se ve es lo que dice la funcion del reloj, y de hace un frame o dos como mucho.
		expect(
			track_show_error <= MAX_SHOW_ERROR,
			"el nodo de la trampa se aparta %.3f px de su funcion" % track_show_error,
		)
		var max_age: int = MAX_SHOW_AGE_MS if role == "local" else MAX_NET_SHOW_AGE_MS
		expect(
			track_show_age_ms <= max_age,
			"la trampa llego a ensenar una hora de hace %d ms" % track_show_age_ms,
		)
	if NetManager.is_host():
		metrics["trap_discards"] = traps.describe_discards()
		metrics["touches_accepted"] = traps.touches_accepted
		metrics["trap_hits_refused"] = traps.hits_refused


## Los golpes de trampa que este proceso predijo (lanzamiento aplicado al detectar el toque): hechos,
## confirmados por su golpe del host, corregidos, olvidados sin golpe y la mayor diferencia de
## velocidad con el host. Cada toque de verdad es un golpe aceptado en estos guiones: ninguna
## prediccion se queda sin su golpe, y todas las que ya lo tienen salen con los numeros del host.
func _record_predictions() -> void:
	metrics["trap_predictions"] = (
		"hechas=%d confirmadas=%d corregidas=%d olvidadas=%d error=%.2f"
		% [
			combat.predictions_made,
			combat.predictions_confirmed,
			combat.predictions_corrected,
			combat.predictions_expired,
			combat.prediction_worst_error,
		]
	)
	# Los avisos falsos (forge_touch) no se predicen: solo cuentan los de verdad. Tampoco los de una
	# trampa mortal, que no lanza: el host decide el KO.
	var predictable: int = touch_times_ms.size() - lethal_touches
	expect(
		combat.predictions_made == predictable,
		"%d predicciones para %d toques" % [combat.predictions_made, predictable],
	)
	expect(
		combat.predictions_expired == 0,
		"%d predicciones sin golpe del host" % combat.predictions_expired,
	)
	expect(
		combat.predictions_corrected == 0,
		"%d predicciones corregidas (error %.2f px/s)"
		% [combat.predictions_corrected, combat.prediction_worst_error],
	)


## El reproductor de efectos de la partida.
func get_sfx() -> SfxPlayer:
	return (get_tree().current_scene as Main).get_node_or_null("SfxPlayer") as SfxPlayer


## Cada golpe de trampa que llego sono una vez con el sonido de su trampa (SfxTraps), y ninguno sono
## a golpe de puno: los sonidos de la lista se piden exactamente tantas veces como golpes hubo.
func _check_trap_sounds() -> void:
	var sfx: SfxPlayer = get_sfx()
	if sfx == null:
		expect(false, "Main no tiene SfxPlayer")
		return
	var parts: PackedStringArray = PackedStringArray()
	var hit_sounds: Array[StringName] = [
		SfxTraps.SPIKES,
		SfxTraps.LAVA,
		SfxTraps.SAW,
		SfxTraps.LASER_HIT,
		SfxTraps.PENDULUM_HIT,
		SfxTraps.BOSS_HIT,
	]
	for sound: StringName in hit_sounds:
		var wanted: int = expected_hit_sounds.get(sound, 0)
		var got: int = sfx.get_request_count(sound)
		if wanted > 0 or got > 0:
			parts.append("%s=%d" % [sound, got])
		expect(got == wanted, "%s sono %d veces para %d golpes" % [sound, got, wanted])
	for sound: StringName in [
		SfxTraps.LASER_ON,
		SfxTraps.CRUSH,
		SfxTraps.GHOST_WARN,
		SfxTraps.PENDULUM_WHOOSH,
		SfxTraps.BOSS_ROAR,
	]:
		var got: int = sfx.get_request_count(sound)
		if got > 0:
			parts.append("%s=%d" % [sound, got])
	metrics["trap_sounds"] = " ".join(parts)


## Ese sonido se ha pedido al menos `minimum` veces.
func expect_sound_at_least(sound: StringName, minimum: int, what: String) -> void:
	var sfx: SfxPlayer = get_sfx()
	var got: int = sfx.get_request_count(sound) if sfx != null else -1
	expect(got >= minimum, "%s: %s sono %d veces (minimo %d)" % [what, sound, got, minimum])


## Un aviso de verdad sale de este proceso: se apunta con la hora que lleva.
func _on_touch_sent(touch: TrapAuthority.Touch) -> void:
	if _forging:
		return
	touch_times_ms.append(touch.time_ms - start_ms)
	_touches_unseen.append(touch.time_ms)
	var trap: Trap = get_trap(touch.trap_id)
	if trap != null and trap.is_lethal_at(touch.time_ms - start_ms):
		lethal_touches += 1


func _on_ko_seen(ko: Protocol.KoEvent) -> void:
	if ko.cause == Protocol.KoCause.TRAP:
		trap_kos.append("%d:%d" % [ko.victim_id, ko.victim_life])
		trap_ko_times_ms.append(now_ms())


func _on_trap_hit(_trap_id: int, hit: Protocol.HitEvent) -> void:
	trap_hit_times_ms.append(NetManager.now_ms() - start_ms)
	var sound: StringName = SfxTraps.get_hit_sound(hit.attack_id)
	if sound != &"":
		expected_hit_sounds[sound] = expected_hit_sounds.get(sound, 0) + 1


## MatchState (autoload) ya aplico este mismo evento: el % que se lee es el de despues del golpe.
func _on_commit_seen(commit: Protocol.HitCommit) -> void:
	commit_tenths.append(MatchState.get_percent_tenths(commit.victim_id))
