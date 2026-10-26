class_name CombatAuthority
extends Node
## Los golpes, de punta a punta. Detecta el PC del atacante, decide el host y aplica el PC que simula
## a la victima. En partida local este proceso hace los tres papeles con el mismo codigo.
##
## Los 4 pasos (docs/PROTOCOL.md), con valores absolutos:
##   1. Un stickman de este proceso toca a otro jugador (Stickman.hit_proposed) -> peticion HIT.
##   2. El host la valida. Si no vale la descarta en silencio y cuenta el motivo (Discard). Si vale,
##      calcula dano, lanzamiento y aturdimiento con el % que el lleva de la victima y difunde el
##      evento HIT con un numero de golpe.
##   3. El proceso que simula a la victima lo recibe y decide: si la victima sigue en esa vida, le
##      aplica el lanzamiento EN ESE MOMENTO y responde HIT; si no, responde VOID y no aplica nada.
##      Si la victima tiene el escudo levantado y el atacante esta del lado que cubre, no le aplica
##      nada y responde PARRIED: la defensa se decide en la pantalla del que se defiende (ver
##      _decide). Si lo que llega es un disparo, responde REFLECTED: el host devuelve la bala
##      (WeaponAuthority) como un golpe nuevo, que ya no se puede devolver otra vez.
##   4. El host, con la respuesta -o a los RESULT_TIMEOUT_MS sin ella, dando por bueno HIT- difunde
##      HIT_COMMIT con el resultado y el % ABSOLUTO de la victima. Solo entonces cambia el % en todos
##      (MatchState). Si para entonces la victima ya no esta en esa vida, el resultado es VOID.
##
## Cuando sale lanzada la victima: en el paso 3, al aceptar el golpe su dueno (sin esperar la vuelta
## al host). Y el paso 4 lo cierra: si llega un HIT_COMMIT con HIT de un golpe que este proceso NO
## habia aplicado (no respondio a tiempo, o respondio otra cosa y llego tarde), lo aplica entonces.
## Asi, en una vida que sigue en juego: golpe confirmado como HIT = % subido y victima lanzada, una
## sola vez; golpe VOID = ni % ni lanzamiento. El unico VOID con lanzamiento ya aplicado es el de una
## victima que el host hizo desaparecer o reaparecer entre medias: esa vida ya no existe.
##
## Golpes de trampa: el PC de la victima no espera al paso 3. Al detectar el toque (TrapAuthority)
## aplica YA el lanzamiento con los numeros de la trampa y el % que conoce (predict_trap_hit), y
## decide tambien ahi el escudo. Cuando le llega el HIT que abrio el host para ese toque responde lo
## que ya hizo (HIT o PARRIED) sin lanzar otra vez; solo corrige la velocidad si la del host se
## aparta mas de PREDICTION_CORRECTION_SPEED. Si el host descarta el aviso (no llega ningun HIT en
## PREDICTION_TIMEOUT_MS) el lanzamiento se queda como esta: ni % ni registro, que son del host.
##
## Golpe bloqueado (PARRIED): el % no cambia y a la victima no le pasa nada. El castigo es para el
## atacante, 0.5 s sin poder empezar otro ataque (ShieldData.attacker_lockout_ticks), y se aplica en
## dos sitios: el proceso que maneja al atacante se lo pone a su stickman al llegarle el HIT_COMMIT
## (Stickman.lock_attack), y el host, por si ese proceso no lo hace, descarta los golpes de ese
## atacante que le lleguen en los 500 ms siguientes a confirmar el bloqueo (PARRY_LOCKOUT).
##
## Nada se hace dentro del reparto de un evento ni de los avisos del motor de fisicas: las propuestas
## y los golpes recibidos se apuntan y se atienden en el _physics_process de este nodo (ahi si se
## pueden tocar los cuerpos, y un evento difundido desde ahi no se cuela delante de otro).

## Motivos por los que el host descarta una peticion de golpe, en el orden en que se comprueban.
enum Discard {
	## Bytes que no son una peticion de golpe.
	MALFORMED,
	## La partida no esta en PLAYING.
	PHASE,
	## El atacante no es un jugador de quien envia la peticion.
	NOT_OWNER,
	## Atacante y victima son el mismo jugador.
	SELF,
	## Id de ataque que no existe.
	UNKNOWN_ATTACK,
	## El atacante no esta en juego o esta en otra vida.
	ATTACKER_LIFE,
	## La victima no esta en juego.
	VICTIM_GONE,
	## La victima esta en otra vida.
	VICTIM_LIFE,
	## Ese (atacante, numero de ataque, victima) ya se acepto, o el numero de ataque es viejo.
	DUPLICATE_SEQ,
	## Ataque nuevo antes de que pase el cooldown del anterior.
	COOLDOWN,
	## La victima es invencible ahora.
	INVINCIBLE,
	## Atacante y victima, tal como los ve el host, estan mas lejos que el alcance + REACH_MARGIN.
	DISTANCE,
	## A ese atacante le acaban de bloquear un golpe: aun no puede atacar.
	PARRY_LOCKOUT,
	## Golpe con el ataque de una habilidad sin un uso de esa habilidad aceptado hace poco.
	ABILITY_UNUSED,
	## Ese ataque no se puede dar con lo que el atacante lleva en la mano (el de un arma sin
	## llevarla, o un punetazo llevando un arma). Lo dice `attack_gate`.
	WRONG_WEAPON,
}

## Un stickman de este proceso ha tocado a otro jugador con un ataque (paso 1, antes de enviarlo).
signal hit_proposed(proposal: HitProposal)
## Llego un golpe aceptado por el host (paso 2). En todos los procesos.
signal hit_confirmed(hit: Protocol.HitEvent)
## Este proceso aplico el lanzamiento de ese golpe a una victima que simula el.
signal hit_applied(hit: Protocol.HitEvent)
## El escudo de una victima que simula este proceso bloqueo ese golpe (paso 3).
signal hit_parried(hit: Protocol.HitEvent)
## Llego el resultado definitivo de un golpe (paso 4). En todos los procesos; MatchState ya tiene el %.
signal hit_committed(commit: Protocol.HitCommit)
## (Host) Se descarto una peticion de golpe.
signal hit_discarded(reason: Discard)
## (Host) El resultado definitivo de un golpe con el golpe entero (origen, punto de impacto...), que
## en el HIT_COMMIT no viaja. Sale justo antes de difundir el HIT_COMMIT: quien lo escuche no debe
## difundir nada desde dentro (que lo apunte y lo atienda en su _physics_process).
signal host_hit_closed(hit: Protocol.HitEvent, result: int)

const DISCARD_NAMES: PackedStringArray = [
	"MALFORMED",
	"PHASE",
	"NOT_OWNER",
	"SELF",
	"UNKNOWN_ATTACK",
	"ATTACKER_LIFE",
	"VICTIM_GONE",
	"VICTIM_LIFE",
	"DUPLICATE_SEQ",
	"COOLDOWN",
	"INVINCIBLE",
	"DISTANCE",
	"PARRY_LOCKOUT",
	"ABILITY_UNUSED",
	"WRONG_WEAPON",
]
## Sin respuesta del dueno de la victima en este tiempo (ms de red), el host da el golpe por bueno.
const RESULT_TIMEOUT_MS: int = 400
## Lo que se perdona al cooldown: el host mide con la hora a la que le llega cada golpe, y entre que
## se dispara un ataque y toca a alguien pasan de 8 a 15 ticks, mas el vaiven de la red.
const COOLDOWN_TOLERANCE_MS: int = 100
## Holgura sobre el alcance del ataque al comparar con lo que ve el host (px): los titeres van con
## retraso y un jugador a la carrera recorre 420 px por segundo.
const REACH_MARGIN: float = 250.0
const NO_DISCARD: int = -1
## (Golpes de trampa predichos) Lo que puede apartarse la velocidad predicha de la que manda el host
## (px/s) sin corregirla. Con el mismo % salen identicas (0.0); solo difieren si entre el toque y el
## golpe el host conto otro golpe que aqui aun no se sabia (un punetazo de 5 % a la vez que la lava
## mueve su lanzamiento ~8 px/s; uno de 13 %, ~20).
const PREDICTION_CORRECTION_SPEED: float = 40.0
## Lo que espera una prediccion a su golpe (ms de red). El HIT tarda una ida y vuelta (100-150 ms con
## 50 ms de latencia); si en este plazo no ha llegado, el host descarto el aviso: se olvida.
const PREDICTION_TIMEOUT_MS: int = 1000

## Propuestas de los stickmen de este proceso y peticiones enviadas al host.
var proposals_seen: int = 0
var requests_sent: int = 0
## Lanzamientos aplicados por este proceso a sus victimas; cuantos de ellos al llegar el HIT_COMMIT
## porque el paso 3 no se habia aplicado.
var hits_applied: int = 0
var late_applies: int = 0
## Golpes que bloqueo el escudo de una victima de este proceso, y castigos puestos a atacantes de
## este proceso al confirmarse un bloqueo.
var hits_parried: int = 0
var lockouts_applied: int = 0
## Golpes de trampa predichos por este proceso (aplicados o parados al detectar el toque), cuantos
## confirmo un HIT del host, cuantos hubo que corregir, cuantos no llegaron nunca (el host descarto el
## aviso) y la mayor diferencia de velocidad entre lo predicho y lo del host (px/s).
var predictions_made: int = 0
var predictions_confirmed: int = 0
var predictions_corrected: int = 0
var predictions_expired: int = 0
var prediction_worst_error: float = 0.0
## (Host) Golpes aceptados, confirmados por plazo vencido, y respuestas que no se atendieron (golpe
## ya cerrado o desconocido, quien responde no es el dueno, o un resultado que aun no existe).
var hits_accepted: int = 0
var timeout_commits: int = 0
var ignored_answers: int = 0
## (Host) Ms de red que tardo en cerrarse cada golpe, del paso 2 al 4, en orden.
var commit_delays_ms: PackedInt32Array = PackedInt32Array()
## (Host) Golpes abiertos por el propio host (host_open_hit: armas lanzadas, disparos) y cuantos no
## se abrieron por no valer (fase, victima fuera de juego o de otra vida, invencible, a si mismo).
var host_hits_opened: int = 0
var host_hits_refused: int = 0
## Solo para pruebas: este proceso no atiende el paso 3 de los golpes a sus jugadores (ni aplica ni
## responde), como un PC que se ha quedado colgado. El paso 4 si lo atiende.
var debug_never_answer: bool = false
## (Host) Los golpes valen tambien en la fase LOBBY. Lo enciende el vestibulo jugable (ArenaLobby),
## donde los jugadores ya estan en el mundo y se pegan para empezar la partida; con el lobby de
## paneles no hay nadie a quien pegar y sigue apagado. Es el mismo camino de 4 pasos, sin atajos.
var lobby_hits_enabled: bool = false
## (Habilidades, Fase 7) Quien decide si vale un golpe hecho con el ataque de una habilidad y hacia
## donde lanza. Lo pone AbilityAuthority al arrancar; sin el, esos ataques son como cualquier otro.
var ability_gate: AbilityAuthority = null
## (Host) Si esta puesta, dice si un jugador puede dar ahora ese ataque: (player_id, attack_id) ->
## bool. La pone WeaponAuthority (los ataques de un arma solo valen con esa arma en la mano, y con
## un arma no hay punetazos). Sin ella vale cualquier ataque que exista.
var attack_gate: Callable = Callable()

var _discards: PackedInt32Array = PackedInt32Array()
var _ledger: AttackLedger = AttackLedger.new()
var _next_hit_id: int = 1
## (Host) Golpes difundidos que esperan la respuesta del dueno de la victima: numero de golpe -> datos.
var _pending: Dictionary[int, PendingHit] = { }
## (Host) Hora de red hasta la que cada jugador es invencible.
var _invincible_until_ms: Dictionary[int, int] = { }
## (Host) Hora de red hasta la que no valen los golpes de cada atacante (le bloquearon uno).
var _parry_lock_until_ms: Dictionary[int, int] = { }
## Origen (Protocol.HitSource) de cada golpe difundido y aun sin cerrar: numero de golpe -> origen.
## En todos los procesos (el HIT_COMMIT no lo lleva).
var _sources: Dictionary[int, int] = { }
## Propuestas de este tick, a la espera del _physics_process de este nodo.
var _outbox: Array[HitProposal] = []
## Golpes a jugadores de este proceso que aun no estan cerrados: numero de golpe -> datos.
var _own: Dictionary[int, OwnHit] = { }
## Numeros de golpe de _own con algo que hacer en el siguiente _physics_process.
var _todo: PackedInt32Array = PackedInt32Array()
## Golpes de trampa predichos que aun esperan su HIT del host, del mas viejo al mas nuevo.
var _predicted: Array[PredictedHit] = []

@onready var _spawner: SpawnManager = get_node("../SpawnManager") as SpawnManager


func _ready() -> void:
	_discards.resize(Discard.size())
	_spawner.player_spawned.connect(_on_player_spawned)
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(_delta: float) -> void:
	_send_proposals()
	_resolve_own_hits()
	if not _predicted.is_empty():
		expire_predictions(NetManager.now_ms())
	if NetManager.is_host() and not _pending.is_empty():
		host_commit_expired(NetManager.now_ms())

# --- Consultas ---


## (Host) Peticiones de golpe descartadas por ese motivo en esta sesion.
func get_discard_count(reason: Discard) -> int:
	return _discards[reason]


func get_total_discards() -> int:
	var total: int = 0
	for count: int in _discards:
		total += count
	return total


## (Host) Los descartes en texto, solo los motivos con alguno: "DUPLICATE_SEQ:1 DISTANCE:2".
func describe_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in _discards.size():
		if _discards[reason] > 0:
			parts.append("%s:%d" % [DISCARD_NAMES[reason], _discards[reason]])
	return " ".join(parts)


## (Host) Golpes difundidos que aun esperan respuesta.
func get_pending_count() -> int:
	return _pending.size()


## (Host) Hace invencible a un jugador hasta esa hora de red: los golpes que le lleguen antes se
## descartan (INVINCIBLE). Lo usara la reaparicion (4f). 0 = ya no lo es.
func host_set_invincible_until(player_id: int, time_ms: int) -> void:
	if time_ms <= 0:
		_invincible_until_ms.erase(player_id)
	else:
		_invincible_until_ms[player_id] = time_ms


func is_invincible(player_id: int, now_ms: int) -> bool:
	return now_ms < _invincible_until_ms.get(player_id, 0)


## (Host) Hora de red hasta la que se descartan los golpes de ese atacante por un bloqueo (0 = no
## tiene castigo).
func host_get_parry_lock_until_ms(attacker_id: int) -> int:
	return _parry_lock_until_ms.get(attacker_id, 0)

# --- Golpes sin atacante: las trampas de los niveles ---


## (Host) Abre el golpe de una trampa del nivel a un jugador: nadie lo propone con la peticion HIT
## (TrapAuthority ya valido el aviso del dueno de la victima). Desde aqui es un golpe mas, con los
## mismos pasos 2 a 4: evento HIT sin atacante, decide el dueno de la victima (escudo incluido) y
## el host confirma el % absoluto. `attack`: los numeros de la trampa; `trap_id` viaja en el campo
## del numero de ataque; `side`: hacia donde sale la victima (+1 derecha, -1 izquierda);
## `max_hitstun_ticks`: tope del aturdimiento (0 = el de la formula).
## Devuelve el numero de golpe, o 0 si no se abre: no es el host, la partida no esta en PLAYING, la
## victima no esta en juego o es de otra vida, o es invencible.
func host_open_trap_hit(
	victim_id: int,
	victim_life: int,
	attack: AttackData,
	trap_id: int,
	side: int,
	source: Vector2,
	max_hitstun_ticks: int = 0,
) -> int:
	var now_ms: int = NetManager.now_ms()
	var valid: bool = (
		NetManager.is_host() and MatchState.phase == MatchState.Phase.PLAYING
		and attack != null and victim_life != SpawnManager.NO_LIFE
		and _spawner.get_life_id(victim_id) == victim_life and not is_invincible(victim_id, now_ms)
	)
	if not valid:
		return 0
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = -1
	request.victim_id = victim_id
	request.victim_life = victim_life
	request.attack_id = attack.id
	request.attack_seq = trap_id
	request.facing = -1 if side < 0 else 1
	request.hit_position = source
	var pending: PendingHit = PendingHit.new()
	pending.hit = _build_hit(request, attack)
	if max_hitstun_ticks > 0:
		pending.hit.hitstun_ticks = mini(pending.hit.hitstun_ticks, max_hitstun_ticks)
	pending.created_ms = now_ms
	_pending[pending.hit.hit_id] = pending
	hits_accepted += 1
	NetManager.broadcast_event(Protocol.Event.HIT, Protocol.encode_hit_event(pending.hit))
	return pending.hit.hit_id


## (Quien simula a la victima) Un stickman de este proceso acaba de tocar una trampa: se le aplica
## YA el golpe que le dara el host, sin esperar la ida y vuelta (con mala red, ~100 ms en los que la
## lava se lo tragaba). Mismos argumentos que host_open_trap_hit y la misma cuenta (_fill_launch),
## con el % que este proceso conoce de la victima mas el de sus golpes aun sin confirmar. El escudo
## se decide aqui, con lo que se ve en el instante del toque. La prediccion queda pendiente de su
## golpe (el HIT del host para ese toque), que la confirma sin lanzar otra vez (_resolve_own_hits).
## Hay que llamarlo ANTES de enviar el aviso: en el host y en local el golpe llega dentro del envio.
## Devuelve lo que se hizo (Protocol.HitResult.HIT o PARRIED), o 0 si no se predijo nada (la victima
## no es de este proceso o no esta en esa vida).
func predict_trap_hit(
	victim_id: int,
	victim_life: int,
	attack: AttackData,
	trap_id: int,
	side: int,
	source: Vector2,
	max_hitstun_ticks: int,
	now_ms: int,
) -> int:
	var hit: Protocol.HitEvent = Protocol.HitEvent.new()
	hit.valid = true
	hit.victim_id = victim_id
	hit.victim_life = victim_life
	var victim: Stickman = _get_victim(hit)
	if victim == null or attack == null:
		return 0
	hit.hit_id = 0
	hit.attacker_id = -1
	hit.source = Protocol.HitSource.ATTACK
	hit.attack_id = attack.id
	hit.attack_seq = trap_id
	hit.facing = -1 if side < 0 else 1
	hit.hit_position = source
	hit.damage_tenths = Protocol.percent_to_tenths(attack.damage)
	_fill_launch(hit, _make_attack_spec(attack), _get_predicted_tenths_before(victim_id))
	if max_hitstun_ticks > 0:
		hit.hitstun_ticks = mini(hit.hitstun_ticks, max_hitstun_ticks)
	var prediction: PredictedHit = PredictedHit.new()
	prediction.hit = hit
	prediction.created_ms = now_ms
	if victim.is_shield_blocking(_get_attacker_point(hit)):
		prediction.result = Protocol.HitResult.PARRIED
		_notify_parry(victim, hit)
	else:
		prediction.result = Protocol.HitResult.HIT
		_launch(victim, hit)
	predictions_made += 1
	_predicted.append(prediction)
	return prediction.result


## Golpes de trampa predichos que aun esperan su HIT del host.
func get_prediction_count() -> int:
	return _predicted.size()


## Olvida las predicciones que llevan PREDICTION_TIMEOUT_MS (ms de red) sin su golpe: el host
## descarto el aviso. La victima se queda como esta (ya salio lanzada; no se deshace) y su % no cambia.
## Lo llama este nodo en cada tick.
func expire_predictions(now_ms: int) -> void:
	while not _predicted.is_empty() and now_ms - _predicted[0].created_ms >= PREDICTION_TIMEOUT_MS:
		_predicted.remove_at(0)
		predictions_expired += 1


## % (decimas) con el que el host calculara el siguiente golpe a esa victima, segun lo que sabe este
## proceso: el confirmado mas el de sus golpes abiertos sin confirmar y el de los toques predichos que
## aun no tienen golpe (el host los cuenta como pendientes; ver _build_hit_from).
func _get_predicted_tenths_before(victim_id: int) -> int:
	var tenths: int = MatchState.get_percent_tenths(victim_id)
	for own: OwnHit in _own.values():
		if own.hit.victim_id == victim_id and own.commit_result == 0:
			tenths += own.hit.damage_tenths
	for prediction: PredictedHit in _predicted:
		if prediction.hit.victim_id == victim_id:
			tenths += prediction.hit.damage_tenths
	return tenths


## La prediccion mas vieja que corresponde a ese golpe (misma victima y vida, misma trampa y mismo
## ataque), quitandola de la lista; o null. Los golpes con atacante nunca se predicen.
func _take_prediction(hit: Protocol.HitEvent) -> PredictedHit:
	if hit.attacker_id >= 0 or hit.source != Protocol.HitSource.ATTACK:
		return null
	for index: int in _predicted.size():
		var prediction: PredictedHit = _predicted[index]
		if (
			prediction.hit.victim_id == hit.victim_id
			and prediction.hit.victim_life == hit.victim_life
			and prediction.hit.attack_id == hit.attack_id
			and prediction.hit.attack_seq == hit.attack_seq
		):
			_predicted.remove_at(index)
			return prediction
	return null


## Llego el golpe de un toque predicho y la victima sigue en esa vida: el lanzamiento ya esta
## aplicado (o el escudo ya lo paro). Si la velocidad del host se aparta de la predicha mas de
## PREDICTION_CORRECTION_SPEED, se le suma la diferencia a la que lleva (no se lanza otra vez).
func _confirm_prediction(own: OwnHit) -> void:
	predictions_confirmed += 1
	if own.prediction.result != Protocol.HitResult.HIT:
		return
	own.applied = true
	var victim: Stickman = _get_victim(own.hit)
	if victim == null or own.hit.flinch or own.prediction.hit.flinch:
		return
	var limit: float = SpawnManager.CONFIG.max_launch_speed
	var delta: Vector2 = (
		own.hit.velocity.limit_length(limit) - own.prediction.hit.velocity.limit_length(limit)
	)
	prediction_worst_error = maxf(prediction_worst_error, delta.length())
	if delta.length() > PREDICTION_CORRECTION_SPEED:
		predictions_corrected += 1
		victim.correct_launch(delta)

# --- Paso 1: el PC del atacante propone ---


func _on_player_spawned(_player_id: int, node: Node2D) -> void:
	var stickman: Stickman = node as Stickman
	if stickman != null:
		stickman.hit_proposed.connect(_on_hit_proposed)


## Llega en mitad de los avisos del motor de fisicas: solo se apunta.
func _on_hit_proposed(proposal: HitProposal) -> void:
	proposals_seen += 1
	hit_proposed.emit(proposal)
	_outbox.append(proposal)


func _send_proposals() -> void:
	if _outbox.is_empty():
		return
	var batch: Array[HitProposal] = _outbox.duplicate()
	_outbox.clear()
	for proposal: HitProposal in batch:
		var request: Protocol.HitRequest = Protocol.HitRequest.new()
		request.attacker_id = proposal.attacker_id
		request.attacker_life = proposal.attacker_life
		request.victim_id = proposal.victim_id
		request.victim_life = proposal.victim_life
		request.attack_id = proposal.attack_id
		request.attack_seq = proposal.attack_seq
		request.hit_position = proposal.hit_position
		request.facing = proposal.facing
		requests_sent += 1
		NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))

# --- Pasos 2 y 4: el host valida y confirma ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind == Protocol.Request.HIT:
		_host_handle_hit(sender, data)
	elif kind == Protocol.Request.HIT_RESULT:
		_host_handle_answer(sender, data)


func _host_handle_hit(sender: int, data: PackedByteArray) -> void:
	var request: Protocol.HitRequest = Protocol.decode_hit_request(data)
	var now_ms: int = NetManager.now_ms()
	var reason: int = _find_discard_reason(sender, request, now_ms)
	if reason != NO_DISCARD:
		_discards[reason] += 1
		hit_discarded.emit(reason as Discard)
		return
	var attack: AttackData = ContentDB.get_attack(request.attack_id)
	_ledger.record(
		request.attacker_id,
		request.attacker_life,
		request.attack_seq,
		request.victim_id,
		roundi(attack.get_cooldown_seconds() * 1000.0),
		now_ms,
	)
	hits_accepted += 1
	_host_broadcast_hit(_build_hit(request, attack), now_ms)


## (Host) Abre un golpe que no viene de la peticion HIT de un atacante: lo detecto el propio host
## (un arma lanzada) o lo valido otro nodo del host (un disparo). Pasa por los mismos pasos 2 a 4
## que cualquier golpe: el dueno de la victima decide (escudo incluido) y el host confirma el %.
## Devuelve el numero de golpe, o 0 si no se abre: no es el host, la partida no esta en PLAYING, la
## victima no esta en juego o es de otra vida, es invencible, o es el propio "atacante".
func host_open_hit(spec: HitSpec) -> int:
	var now_ms: int = NetManager.now_ms()
	var victim_life: int = _spawner.get_life_id(spec.victim_id)
	var valid: bool = (
		NetManager.is_host() and MatchState.phase == MatchState.Phase.PLAYING
		and spec.attacker_id != spec.victim_id and victim_life != SpawnManager.NO_LIFE
		and victim_life == spec.victim_life and not is_invincible(spec.victim_id, now_ms)
	)
	if not valid:
		host_hits_refused += 1
		return 0
	host_hits_opened += 1
	var hit: Protocol.HitEvent = _build_hit_from(spec)
	_host_broadcast_hit(hit, now_ms)
	return hit.hit_id


## (Host) Apunta el golpe como pendiente de respuesta y lo difunde (paso 2).
func _host_broadcast_hit(hit: Protocol.HitEvent, now_ms: int) -> void:
	var pending: PendingHit = PendingHit.new()
	pending.hit = hit
	pending.created_ms = now_ms
	_pending[hit.hit_id] = pending
	NetManager.broadcast_event(Protocol.Event.HIT, Protocol.encode_hit_event(hit))


## Por que no vale esta peticion (Discard), o NO_DISCARD si vale. No cambia nada.
func _find_discard_reason(sender: int, request: Protocol.HitRequest, now_ms: int) -> int:
	if not request.valid:
		return Discard.MALFORMED
	if MatchState.phase != MatchState.Phase.PLAYING and not _is_lobby_brawl():
		return Discard.PHASE
	if PlayerRegistry.get_owner_peer(request.attacker_id) != sender:
		return Discard.NOT_OWNER
	if request.attacker_id == request.victim_id:
		return Discard.SELF
	var attack: AttackData = ContentDB.get_attack(request.attack_id)
	if attack == null:
		return Discard.UNKNOWN_ATTACK
	if _spawner.get_life_id(request.attacker_id) != request.attacker_life:
		return Discard.ATTACKER_LIFE
	if attack_gate.is_valid():
		var allowed: bool = attack_gate.call(request.attacker_id, request.attack_id)
		if not allowed:
			return Discard.WRONG_WEAPON
	var victim_life: int = _spawner.get_life_id(request.victim_id)
	if victim_life == SpawnManager.NO_LIFE:
		return Discard.VICTIM_GONE
	if victim_life != request.victim_life:
		return Discard.VICTIM_LIFE
	# Un golpe de habilidad solo vale con un uso de esa habilidad aceptado hace poco. Su ritmo lo
	# vigila AbilityAuthority (el cooldown de la habilidad), no el cooldown de los punetazos.
	var from_ability: bool = (
		ability_gate != null and ability_gate.is_ability_attack(request.attack_id)
	)
	if (
		from_ability
		and not ability_gate.host_allows_hit(
			request.attacker_id,
			request.attacker_life,
			request.attack_id,
			now_ms,
		)
	):
		return Discard.ABILITY_UNUSED
	var verdict: AttackLedger.Verdict = _ledger.check(
		request.attacker_id,
		request.attacker_life,
		request.attack_seq,
		request.victim_id,
		now_ms,
		COOLDOWN_TOLERANCE_MS,
	)
	if verdict == AttackLedger.Verdict.DUPLICATE:
		return Discard.DUPLICATE_SEQ
	if verdict == AttackLedger.Verdict.TOO_FAST and not from_ability:
		return Discard.COOLDOWN
	if is_invincible(request.victim_id, now_ms):
		return Discard.INVINCIBLE
	var attacker_center: Vector2 = _spawner.get_player_center(request.attacker_id)
	var victim_center: Vector2 = _spawner.get_player_center(request.victim_id)
	if attacker_center.distance_to(victim_center) > attack.reach + REACH_MARGIN:
		return Discard.DISTANCE
	if now_ms < _parry_lock_until_ms.get(request.attacker_id, 0):
		return Discard.PARRY_LOCKOUT
	return NO_DISCARD


## Verdadero si ahora se aceptan golpes fuera de una ronda: en la sala del vestibulo jugable.
func _is_lobby_brawl() -> bool:
	return lobby_hits_enabled and MatchState.phase == MatchState.Phase.LOBBY


## El golpe de un ataque sin arma, con sus numeros ya calculados.
func _build_hit(request: Protocol.HitRequest, attack: AttackData) -> Protocol.HitEvent:
	var spec: HitSpec = HitSpec.new()
	spec.attacker_id = request.attacker_id
	spec.victim_id = request.victim_id
	spec.victim_life = request.victim_life
	spec.source = Protocol.HitSource.ATTACK
	spec.source_id = request.attack_id
	spec.seq = request.attack_seq
	spec.facing = request.facing
	spec.hit_position = request.hit_position
	_copy_attack_numbers(spec, attack)
	return _build_hit_from(spec, request)


## Los numeros del lanzamiento de un ataque (dano, bkb, kbg, angulo) en un HitSpec.
static func _copy_attack_numbers(spec: HitSpec, attack: AttackData) -> void:
	spec.damage = attack.damage
	spec.base_knockback = attack.base_knockback
	spec.knockback_growth = attack.knockback_growth
	spec.angle_degrees = attack.angle_degrees


## Un HitSpec con solo los numeros del lanzamiento de ese ataque (para predecir un golpe de trampa).
static func _make_attack_spec(attack: AttackData) -> HitSpec:
	var spec: HitSpec = HitSpec.new()
	_copy_attack_numbers(spec, attack)
	return spec


## Un golpe con sus numeros ya calculados, venga de donde venga. El KB usa el % que tendra la
## victima con este golpe y con los que aun esperan respuesta (como si todos fueran a contar).
## `request`: la peticion del atacante si es un ataque sin arma (una habilidad puede cambiar hacia
## donde lanza); null en los golpes que abre el host (disparos y armas lanzadas).
func _build_hit_from(spec: HitSpec, request: Protocol.HitRequest = null) -> Protocol.HitEvent:
	var hit: Protocol.HitEvent = Protocol.HitEvent.new()
	hit.valid = true
	hit.hit_id = _next_hit_id
	_next_hit_id = _next_hit_id % Protocol.MAX_SEQ_16 + 1
	hit.attacker_id = spec.attacker_id
	hit.victim_id = spec.victim_id
	hit.victim_life = spec.victim_life
	hit.source = spec.source
	hit.attack_id = spec.source_id
	hit.attack_seq = spec.seq
	hit.facing = spec.facing
	hit.hit_position = spec.hit_position
	hit.damage_tenths = Protocol.percent_to_tenths(spec.damage)
	var before_tenths: int = MatchState.get_percent_tenths(spec.victim_id)
	for other: PendingHit in _pending.values():
		if other.hit.victim_id == spec.victim_id:
			before_tenths += other.hit.damage_tenths
	_fill_launch(hit, spec, before_tenths)
	if ability_gate != null and request != null and not hit.flinch:
		# Una habilidad puede decidir hacia donde lanza su golpe (la onda: hacia donde se apunto).
		hit.velocity = ability_gate.host_get_launch(request, hit.velocity)
	return hit


## Pone en `hit` el flinch, la velocidad de lanzamiento y el aturdimiento de un golpe con los numeros
## de `spec` (y su `hit.facing`) a una victima que tenia `before_tenths` decimas de % antes de el. La
## misma cuenta en el host (golpes) y en el PC de la victima (golpes de trampa predichos).
func _fill_launch(hit: Protocol.HitEvent, spec: HitSpec, before_tenths: int) -> void:
	var after_tenths: int = mini(before_tenths + hit.damage_tenths, Protocol.MAX_PERCENT_TENTHS)
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var result: Knockback.Result = Knockback.resolve(
		Knockback.compute(
			Protocol.tenths_to_percent(after_tenths),
			spec.damage,
			Knockback.DEFAULT_WEIGHT,
			spec.knockback_growth,
			spec.base_knockback,
		),
		spec.angle_degrees,
		hit.facing,
		SpawnManager.CONFIG.max_launch_speed,
		gravity,
	)
	hit.flinch = result.flinch
	hit.velocity = result.velocity
	hit.hitstun_ticks = roundi(result.hitstun_seconds * Engine.physics_ticks_per_second)


func _host_handle_answer(sender: int, data: PackedByteArray) -> void:
	var answer: Protocol.HitAnswer = Protocol.decode_hit_result(data)
	var pending: PendingHit = _pending.get(answer.hit_id) if answer.valid else null
	var accepted: bool = (
		pending != null and PlayerRegistry.get_owner_peer(pending.hit.victim_id) == sender
		and _is_result_enabled(answer.result, pending.hit.source)
	)
	if not accepted:
		# El plazo decidira (o ya decidio) por ese golpe.
		ignored_answers += 1
		return
	_host_commit(answer.hit_id, answer.result, NetManager.now_ms())


## Resultados que el dueno de una victima puede dar a un golpe de ese origen. REFLECTED solo vale
## para un disparo: es el unico golpe que un escudo devuelve.
func _is_result_enabled(result: int, source: int) -> bool:
	if result == Protocol.HitResult.REFLECTED:
		return source == Protocol.HitSource.SHOT
	return (
		result == Protocol.HitResult.HIT or result == Protocol.HitResult.VOID
		or result == Protocol.HitResult.PARRIED
	)


## (Host) Da por buenos (HIT) los golpes que llevan RESULT_TIMEOUT_MS sin respuesta a la hora de red
## `now_ms`. Lo llama este nodo en cada tick.
func host_commit_expired(now_ms: int) -> void:
	for hit_id: int in _pending.keys():
		var pending: PendingHit = _pending.get(hit_id)
		if pending != null and now_ms - pending.created_ms >= RESULT_TIMEOUT_MS:
			timeout_commits += 1
			_host_commit(hit_id, Protocol.HitResult.HIT, now_ms)


## Cierra un golpe: difunde el resultado y el % absoluto de la victima. Si la victima ya no esta en
## la vida que recibio el golpe (desaparecio, reaparecio o se fue), el golpe no cuenta.
func _host_commit(hit_id: int, result: int, now_ms: int) -> void:
	var pending: PendingHit = _pending[hit_id]
	_pending.erase(hit_id)
	var hit: Protocol.HitEvent = pending.hit
	if _spawner.get_life_id(hit.victim_id) != hit.victim_life:
		result = Protocol.HitResult.VOID
	if result == Protocol.HitResult.PARRIED and hit.source == Protocol.HitSource.ATTACK:
		# Castigo al atacante: el host no le acepta golpes hasta que pase. Solo cuerpo a cuerpo:
		# a quien le paran un arma lanzada o un disparo no se le castiga.
		var lockout_ms: int = ContentDB.get_shield().get_attacker_lockout_ms()
		_parry_lock_until_ms[hit.attacker_id] = now_ms + lockout_ms
	var commit: Protocol.HitCommit = Protocol.HitCommit.new()
	commit.hit_id = hit_id
	commit.result = result
	commit.attacker_id = hit.attacker_id
	commit.victim_id = hit.victim_id
	commit.victim_life = hit.victim_life
	commit.percent_tenths = MatchState.get_percent_tenths(hit.victim_id)
	if result == Protocol.HitResult.HIT:
		commit.percent_tenths = mini(
			commit.percent_tenths + hit.damage_tenths,
			Protocol.MAX_PERCENT_TENTHS,
		)
	commit_delays_ms.append(now_ms - pending.created_ms)
	host_hit_closed.emit(hit, result)
	NetManager.broadcast_event(Protocol.Event.HIT_COMMIT, Protocol.encode_hit_commit(commit))

# --- Paso 3 (y cierre del 4): el PC que simula a la victima ---


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind == Protocol.Event.HIT:
		var hit: Protocol.HitEvent = Protocol.decode_hit_event(data)
		if not hit.valid:
			return
		_sources[hit.hit_id] = hit.source
		if PlayerRegistry.is_local(hit.victim_id):
			var own: OwnHit = OwnHit.new()
			own.hit = hit
			# Si es el golpe de un toque de trampa ya predicho, lo apunta (solo cuentas: los cuerpos
			# se tocan en _resolve_own_hits).
			own.prediction = _take_prediction(hit)
			_own[hit.hit_id] = own
			_todo.append(hit.hit_id)
		hit_confirmed.emit(hit)
	elif kind == Protocol.Event.HIT_COMMIT:
		var commit: Protocol.HitCommit = Protocol.decode_hit_commit(data)
		if not commit.valid:
			return
		var own: OwnHit = _own.get(commit.hit_id)
		if own != null:
			own.commit_result = commit.result
			if not _todo.has(commit.hit_id):
				_todo.append(commit.hit_id)
		var source: int = _sources.get(commit.hit_id, Protocol.HitSource.ATTACK)
		_sources.erase(commit.hit_id)
		if commit.result == Protocol.HitResult.PARRIED and source == Protocol.HitSource.ATTACK:
			_lock_attacker(commit.attacker_id)
		hit_committed.emit(commit)


## Se confirmo que a ese jugador le bloquearon un golpe. Si lo maneja este proceso, su stickman pasa
## un rato sin poder empezar otro ataque. (Solo cambia un contador: se puede hacer en pleno reparto.)
func _lock_attacker(attacker_id: int) -> void:
	var attacker: Stickman = _spawner.get_stickman(attacker_id)
	if attacker == null:
		return
	attacker.lock_attack(ContentDB.get_shield().attacker_lockout_ticks)
	lockouts_applied += 1


func _resolve_own_hits() -> void:
	if _todo.is_empty():
		return
	var batch: PackedInt32Array = _todo.duplicate()
	_todo.clear()
	for hit_id: int in batch:
		var own: OwnHit = _own.get(hit_id)
		if own == null:
			continue
		var victim_here: bool = _get_victim(own.hit) != null
		if own.prediction != null and not own.prediction_checked:
			own.prediction_checked = true
			if victim_here:
				_confirm_prediction(own)
		if own.commit_result == 0 and not own.answered and not debug_never_answer:
			own.answered = true
			var result: int = Protocol.HitResult.VOID
			if own.prediction != null:
				# Toque de trampa predicho: ya se aplico (o lo paro el escudo) al detectarlo.
				if victim_here:
					result = own.prediction.result
			else:
				result = _decide(own.hit)
				if result == Protocol.HitResult.HIT:
					_apply(own)
				elif result == Protocol.HitResult.PARRIED or result == Protocol.HitResult.REFLECTED:
					_parry(own)
			# En el host o en local la respuesta se atiende en el acto y el HIT_COMMIT llega antes de
			# volver de esta llamada.
			NetManager.send_request(
				Protocol.Request.HIT_RESULT,
				Protocol.encode_hit_result(hit_id, result),
			)
		if own.commit_result == 0:
			continue
		if own.commit_result == Protocol.HitResult.HIT and not own.applied:
			# El host dio el golpe por bueno y aqui no se habia aplicado: se aplica ahora.
			if _apply(own):
				late_applies += 1
		_own.erase(hit_id)
		var again: int = _todo.find(hit_id)
		if again >= 0:
			_todo.remove_at(again)


## Que le pasa a una victima de este proceso con un golpe recien llegado. La defensa se decide
## aqui, con lo que ve este proceso en este tick: si la victima tiene el escudo levantado y el
## atacante esta del lado que cubre, PARRIED. Con latencia, el atacante pudo ver el escudo bajado
## cuando golpeo; manda lo que ve quien se defiende.
func _decide(hit: Protocol.HitEvent) -> int:
	var victim: Stickman = _get_victim(hit)
	if victim == null:
		return Protocol.HitResult.VOID
	if victim.is_shield_blocking(_get_attacker_point(hit)):
		# Un disparo no se para: el escudo lo devuelve (REFLECTED) y el host lanza la bala de vuelta
		# como un golpe nuevo de origen REFLECTED_SHOT. Ese ya no se devuelve (aqui daria PARRIED):
		# una bala rebota como mucho una vez y dos escudos no se la pasan sin fin.
		if hit.source == Protocol.HitSource.SHOT:
			return Protocol.HitResult.REFLECTED
		return Protocol.HitResult.PARRIED
	return Protocol.HitResult.HIT


## De donde viene un golpe, para el escudo: el centro del atacante tal como lo ve este proceso
## (stickman o titere) o, si no hay atacante en juego, el punto de impacto. Un arma lanzada viene de
## donde ella esta al tocar (el punto de impacto), no de quien la lanzo. Y una explosion, de su
## centro (que tambien es el punto de impacto), no de quien disparo.
func _get_attacker_point(hit: Protocol.HitEvent) -> Vector2:
	if hit.source == Protocol.HitSource.THROWN_WEAPON:
		return hit.hit_position
	if hit.source == Protocol.HitSource.EXPLOSION:
		return hit.hit_position
	if _spawner.get_player_node(hit.attacker_id) != null:
		return _spawner.get_player_center(hit.attacker_id)
	return hit.hit_position


## El escudo de la victima bloqueo el golpe: no se le aplica nada. Solo se avisa.
func _parry(own: OwnHit) -> void:
	var victim: Stickman = _get_victim(own.hit)
	if victim == null:
		return
	_notify_parry(victim, own.hit)


func _notify_parry(victim: Stickman, hit: Protocol.HitEvent) -> void:
	hits_parried += 1
	victim.notify_parried(_get_attacker_point(hit))
	hit_parried.emit(hit)


## Lanza y aturde a la victima (o, si el golpe es un flinch, solo la sacude). Devuelve false si ya no esta en la vida que recibio el golpe.
func _apply(own: OwnHit) -> bool:
	var victim: Stickman = _get_victim(own.hit)
	if victim == null:
		return false
	own.applied = true
	_launch(victim, own.hit)
	return true


func _launch(victim: Stickman, hit: Protocol.HitEvent) -> void:
	hits_applied += 1
	var hitstun_seconds: float = float(hit.hitstun_ticks) / Engine.physics_ticks_per_second
	if hit.flinch:
		# Un golpe flojo no lanza: sacude a la victima en el sitio.
		victim.apply_flinch(hit.facing, hitstun_seconds)
	else:
		# Un golpe de otro jugador (punos, armas) hace girar el cuerpo entero, como en el original; uno del
		# nivel (trampas, sin atacante) no: con el giro la victima volvia a caer sobre los pinchos o la
		# sierra y se llevaba golpes de mas (medido en `trap_spikes` y `trap_saw`).
		victim.apply_knockback(
			hit.velocity,
			hitstun_seconds,
			hit.hit_position,
			hit.attacker_id >= 0,
		)
	hit_applied.emit(hit)


## Stickman de la victima si este proceso lo simula y sigue en la vida del golpe; si no, null.
func _get_victim(hit: Protocol.HitEvent) -> Stickman:
	if _spawner.get_life_id(hit.victim_id) != hit.victim_life:
		return null
	return _spawner.get_stickman(hit.victim_id)

# --- Limpieza ---


## Al cargar una ronda y al volver al lobby el mundo se vacia: los golpes a medias ya no son de nadie.
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_forget_hits()


func _on_session_changed(_what: Variant) -> void:
	_forget_hits()
	_discards.fill(0)
	_next_hit_id = 1
	proposals_seen = 0
	requests_sent = 0
	hits_applied = 0
	late_applies = 0
	hits_parried = 0
	lockouts_applied = 0
	predictions_made = 0
	predictions_confirmed = 0
	predictions_corrected = 0
	predictions_expired = 0
	prediction_worst_error = 0.0
	hits_accepted = 0
	host_hits_opened = 0
	host_hits_refused = 0
	timeout_commits = 0
	ignored_answers = 0
	commit_delays_ms.clear()


func _forget_hits() -> void:
	_outbox.clear()
	_own.clear()
	_todo.clear()
	_predicted.clear()
	_pending.clear()
	_sources.clear()
	_ledger.clear()
	_invincible_until_ms.clear()
	_parry_lock_until_ms.clear()


class PendingHit:
	var hit: Protocol.HitEvent = null
	## Hora de red a la que el host difundio el golpe.
	var created_ms: int = 0


## Lo que hace falta para abrir un golpe desde el host (host_open_hit).
class HitSpec:
	## Quien lo causa, o -1 (nadie).
	var attacker_id: int = -1
	var victim_id: int = 0
	var victim_life: int = 0
	## Protocol.HitSource, y lo que viaja en `attack_id` y `attack_seq` del golpe (ver HitSource).
	var source: int = Protocol.HitSource.ATTACK
	var source_id: int = 0
	var seq: int = 0
	## Hacia donde sale la victima: +1 derecha, -1 izquierda.
	var facing: int = 1
	var hit_position: Vector2 = Vector2.ZERO
	## Dano en puntos de % y numeros del knockback (ver Knockback).
	var damage: float = 0.0
	var base_knockback: float = 0.0
	var knockback_growth: float = 0.0
	var angle_degrees: float = 0.0


class OwnHit:
	var hit: Protocol.HitEvent = null
	## Este proceso ya respondio al host (paso 3).
	var answered: bool = false
	## Este proceso ya aplico el lanzamiento.
	var applied: bool = false
	## Resultado del HIT_COMMIT (Protocol.HitResult), o 0 si aun no ha llegado.
	var commit_result: int = 0
	## (Golpes de trampa) La prediccion del toque que abrio este golpe, o null si no se predijo.
	var prediction: PredictedHit = null
	## Ya se miro la prediccion contra el golpe del host (_confirm_prediction).
	var prediction_checked: bool = false


## Un golpe de trampa que este proceso aplico (o paro con el escudo) al detectar el toque, a la
## espera del HIT del host para ese toque.
class PredictedHit:
	## Los numeros que se aplicaron, calculados aqui (hit_id 0: aun no tiene numero de golpe).
	var hit: Protocol.HitEvent = null
	## Lo que se hizo: Protocol.HitResult.HIT (lanzada) o PARRIED (el escudo lo paro).
	var result: int = 0
	## Hora de red del toque.
	var created_ms: int = 0
