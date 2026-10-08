class_name AbilityAuthority
extends Node
## Las habilidades de color, de punta a punta. Nodo `Main/AbilityAuthority`, que Main crea al
## arrancar; en cada proceso hace lo que le toca y en partida local, todo:
##
##   - a cada stickman simulado aqui le da su AbilityController con la habilidad de su color
##     (AbilityDB), y le presta lo que necesita de fuera (reloj de red, envio, quien hay cerca...);
##   - (host) valida cada uso que le anuncian (peticion ABILITY) y, si vale, lo difunde (evento
##     ABILITY) con la hora que da por buena; si no, lo cuenta (Denial) y responde solo a quien lo
##     pidio (ABILITY_DENIED) con el cooldown que lleva el, para que el dueno corrija el suyo;
##   - (todos) con cada evento apunta el ultimo uso de cada jugador: de ahi salen el cooldown que
##     se ensena (get_ability_cooldown_fraction) y los efectos (AbilityFx escucha ability_used);
##   - (host) es la puerta de los golpes de las habilidades en CombatAuthority: un golpe con un
##     ataque de habilidad solo vale si ese jugador tiene un uso aceptado hace poco (el cooldown lo
##     vigila este nodo, asi que a esos golpes no se les aplica el de los punetazos).
##
## Lo que el host comprueba de un uso, en este orden: que el mensaje este bien formado, que las
## habilidades esten encendidas (opcion del lobby), que se este jugando (PLAYING), que el jugador
## sea de quien lo envia, que hable de su vida actual, que esa sea la habilidad de su color y que
## haya pasado el cooldown desde el ultimo uso aceptado (AbilityLedger: con la hora que dice el
## dueno, acotada). Un segundo tiempo (IMPACT) solo vale una vez y tras su uso aceptado.
##
## El movimiento no se valida ni se deshace: cada PC mueve a sus jugadores (plan 5.6). A un uso que
## el host no acepta le niega lo que depende de el: que los demas vean el efecto y que cuenten sus
## golpes.
##
## Cada vida empieza con la habilidad lista. Al cargar una ronda y al volver al lobby se olvida todo.

## Motivos por los que el host rechaza un uso, en el orden en que se comprueban.
enum Denial {
	## Bytes que no son un uso de habilidad.
	MALFORMED,
	## Las habilidades estan apagadas para esta partida.
	DISABLED,
	## La partida no esta en PLAYING.
	PHASE,
	## El jugador no es de quien envia la peticion.
	NOT_OWNER,
	## El jugador no esta en juego o esta en otra vida.
	LIFE,
	## Esa no es la habilidad del color de ese jugador (o su color no tiene ninguna).
	WRONG_ABILITY,
	## Aun no ha pasado el cooldown desde su ultimo uso aceptado.
	COOLDOWN,
	## Segundo tiempo sin un uso aceptado al que pertenezca, repetido o fuera de plazo.
	NO_START,
}

## Un jugador de este proceso disparo su habilidad (o llego a su segundo tiempo), antes de que el
## host diga nada.
signal ability_predicted(use: AbilityMessage)
## El host acepto un uso. En todos los procesos.
signal ability_used(use: AbilityMessage)
## El host rechazo un uso de un jugador de este proceso.
signal ability_denied(denial: AbilityMessage.Denial)
## (Host) Se rechazo una peticion de uso.
signal request_denied(reason: Denial)

const DENIAL_NAMES: PackedStringArray = [
	"MALFORMED",
	"DISABLED",
	"PHASE",
	"NOT_OWNER",
	"LIFE",
	"WRONG_ABILITY",
	"COOLDOWN",
	"NO_START",
]
const NO_DENIAL: int = -1

## Peticiones enviadas por los jugadores de este proceso y rechazos recibidos.
var requests_sent: int = 0
var denials_received: int = 0
## (Host) Usos aceptados (cada tiempo cuenta).
var uses_accepted: int = 0
## Usos aceptados que han llegado a este proceso, en orden: "jugador:habilidad:tiempo:numero:hora".
var event_log: PackedStringArray = PackedStringArray()

var _spawner: SpawnManager = null
var _loader: LevelLoader = null
var _options: LobbyOptions = null
var _denials: PackedInt32Array = PackedInt32Array()
## (Host) Usos aceptados, para validar. Lo apunta antes de difundir.
var _host_ledger: AbilityLedger = AbilityLedger.new()
## Usos aceptados que este proceso ha visto llegar, para el cooldown de los demas y los efectos.
var _seen: AbilityLedger = AbilityLedger.new()
var _controllers: Dictionary[int, AbilityController] = { }
var _fx: AbilityFx = null
var _cooldown_view: AbilityCooldownView = null
var _hud_view: AbilityHudView = null
## Para preguntar al motor de fisicas si un rectangulo del mundo esta libre de geometria solida.
var _probe_shape: RectangleShape2D = RectangleShape2D.new()
var _probe_query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()


## Crea el nodo. `spawn_manager`: de donde salen los jugadores; `level_loader`: el nivel (para las
## habilidades que miran la geometria); `options`: la opcion "sin habilidades" (null = encendidas).
static func create(
	spawn_manager: SpawnManager,
	level_loader: LevelLoader,
	options: LobbyOptions,
) -> AbilityAuthority:
	var authority: AbilityAuthority = AbilityAuthority.new()
	authority.name = "AbilityAuthority"
	authority._spawner = spawn_manager
	authority._loader = level_loader
	authority._options = options
	return authority


func _ready() -> void:
	_denials.resize(Denial.size())
	_probe_query.shape = _probe_shape
	_probe_query.collision_mask = Layers.WORLD_SOLID
	_probe_query.collide_with_bodies = true
	_probe_query.collide_with_areas = false
	# Los ids de las habilidades viajan por la red: si hay algo roto, que se vea al arrancar.
	AbilityDB.report_problems()
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)
	if _spawner != null:
		_spawner.player_spawned.connect(_on_player_spawned)
		_spawner.player_despawned.connect(_on_player_despawned)
	var combat: CombatAuthority = get_node_or_null("../CombatAuthority") as CombatAuthority
	if combat != null:
		combat.ability_gate = self
	_fx = AbilityFx.create(self, _spawner)
	add_child(_fx)
	_cooldown_view = AbilityCooldownView.create(self, _spawner)
	add_child(_cooldown_view)

# --- Consultas ---


## Las habilidades cuentan en esta partida (opcion del lobby "sin habilidades").
func is_enabled() -> bool:
	return _options == null or _options.abilities_enabled


## Se puede disparar una habilidad ahora: encendidas y con la ronda en juego.
func can_use_now() -> bool:
	return is_enabled() and MatchState.phase == MatchState.Phase.PLAYING


## Habilidad del jugador (la de su color), o null si no tiene.
func get_ability_of(player_id: int) -> Ability:
	if not PlayerRegistry.is_joined(player_id):
		return null
	return AbilityDB.get_for_color(PlayerRegistry.get_color_id(player_id))


## Cuanto se ha recuperado el cooldown de la habilidad de un jugador: de 0 (recien usada) a 1
## (lista). Vale en todos los procesos y para cualquier jugador: el de los jugadores de este PC sale
## de su controlador (al instante); el de los demas, de los usos que anuncio el host. Sin habilidad,
## sin estar en juego o con las habilidades apagadas: 1.
func get_ability_cooldown_fraction(player_id: int) -> float:
	var ability: Ability = get_ability_of(player_id)
	if ability == null or not is_enabled():
		return 1.0
	var controller: AbilityController = _controllers.get(player_id)
	if controller != null:
		return controller.get_cooldown_fraction()
	var entry: AbilityLedger.Entry = _get_seen_entry(player_id)
	if entry == null:
		return 1.0
	return AbilityLedger.get_fraction(
		true,
		entry.time_ms,
		ability.get_cooldown_ms(),
		NetManager.now_ms(),
	)


## Ms que le faltan a la habilidad de un jugador para estar lista (0 = lista). Como la fraccion.
func get_ability_cooldown_left_ms(player_id: int) -> int:
	var ability: Ability = get_ability_of(player_id)
	if ability == null or not is_enabled():
		return 0
	var controller: AbilityController = _controllers.get(player_id)
	if controller != null:
		return controller.get_cooldown_left_ms()
	var entry: AbilityLedger.Entry = _get_seen_entry(player_id)
	if entry == null:
		return 0
	return AbilityLedger.get_remaining_ms(
		true,
		entry.time_ms,
		ability.get_cooldown_ms(),
		NetManager.now_ms(),
	)


## Controlador de la habilidad de un jugador simulado en este proceso, o null.
func get_controller(player_id: int) -> AbilityController:
	return _controllers.get(player_id)


## Ultimo uso aceptado de un jugador que ha llegado a este proceso (de su vida actual), o null.
func get_last_use(player_id: int) -> AbilityLedger.Entry:
	return _get_seen_entry(player_id)


func get_fx() -> AbilityFx:
	return _fx


func get_cooldown_view() -> AbilityCooldownView:
	return _cooldown_view


## Pone en el HUD de la partida la linea de cooldown de cada jugador (ver AbilityHudView). La llama
## quien crea el HUD (Main), una vez.
func attach_hud(hud: Hud) -> void:
	if hud == null or _hud_view != null:
		return
	_hud_view = AbilityHudView.create(self, hud)
	hud.add_child(_hud_view)


## Las lineas de cooldown del HUD, o null si aun no hay HUD.
func get_hud_view() -> AbilityHudView:
	return _hud_view


## (Host) Peticiones de uso rechazadas por ese motivo en esta sesion.
func get_denial_count(reason: Denial) -> int:
	return _denials[reason]


func get_total_denials() -> int:
	var total: int = 0
	for count: int in _denials:
		total += count
	return total


## (Host) Los rechazos en texto, solo los motivos con alguno: "COOLDOWN:1 LIFE:2".
func describe_denials() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in _denials.size():
		if _denials[reason] > 0:
			parts.append("%s:%d" % [DENIAL_NAMES[reason], _denials[reason]])
	return " ".join(parts)

# --- La puerta de los golpes de habilidad (la usa CombatAuthority, en el host) ---


## Verdadero si ese ataque es el golpe de alguna habilidad.
func is_ability_attack(attack_id: int) -> bool:
	return AbilityDB.get_for_attack(attack_id) != null


## (Host) Vale ahora un golpe de ese atacante con ese ataque de habilidad? Solo si tiene, en esa
## vida, un uso aceptado de la habilidad a la que pertenece el ataque y sigue dentro de su plazo.
func host_allows_hit(attacker_id: int, attacker_life: int, attack_id: int, now_ms: int) -> bool:
	var ability: Ability = AbilityDB.get_for_attack(attack_id)
	if ability == null:
		return false
	var entry: AbilityLedger.Entry = _host_ledger.get_entry_of_life(attacker_id, attacker_life)
	if entry == null or entry.ability_id != ability.id:
		return false
	return ability.host_allows_hit(entry, now_ms)


## (Host) Velocidad de lanzamiento de un golpe de habilidad ya aceptado: la habilidad puede
## cambiarla (la onda empuja hacia donde se apunto). `velocity`: la de la formula de siempre.
func host_get_launch(request: Protocol.HitRequest, velocity: Vector2) -> Vector2:
	var ability: Ability = AbilityDB.get_for_attack(request.attack_id)
	if ability == null:
		return velocity
	var entry: AbilityLedger.Entry = _host_ledger.get_entry_of_life(
		request.attacker_id,
		request.attacker_life,
	)
	if entry == null or entry.ability_id != ability.id:
		return velocity
	return ability.host_get_launch(entry, request, velocity)

# --- Gancho para los proyectiles (lo usaran las armas) ---


## Jugador cuya onda de choque cubre ese punto del mundo a la hora de red `now_ms`, o -1 si no
## hay ninguna. Una onda cubre su cono (AbilityShockwave.is_in_cone, desde donde se uso y
## hacia donde se apunto) durante sus `active_ticks`. Vale en cualquier proceso: sale de los
## usos que anuncio el host. Pensado para que un proyectil que entre en una onda se desvie o
## se destruya; hoy nadie lo llama.
func find_shockwave_at(point: Vector2, now_ms: int) -> int:
	for player_id: int in PlayerRegistry.get_player_ids():
		var entry: AbilityLedger.Entry = _get_seen_entry(player_id)
		if entry == null:
			continue
		var wave: AbilityShockwave = AbilityDB.get_by_id(entry.ability_id) as AbilityShockwave
		if wave == null:
			continue
		var age_ms: int = now_ms - entry.time_ms
		if age_ms < -AbilityLedger.MAX_FUTURE_MS or age_ms > wave.get_active_ms():
			continue
		if wave.covers_point(entry, point):
			return player_id
	return -1


## Verdadero si ese punto del mundo esta dentro de la onda de choque de alguien ahora.
func is_point_in_shockwave(point: Vector2, now_ms: int) -> bool:
	return find_shockwave_at(point, now_ms) >= 0

# --- Host: validar y difundir ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.ABILITY:
		return
	var use: AbilityMessage = AbilityMessage.decode(data)
	var now_ms: int = NetManager.now_ms()
	var reason: int = _find_denial(sender, use, now_ms)
	if reason != NO_DENIAL:
		_denials[reason] += 1
		request_denied.emit(reason as Denial)
		_send_denial(sender, use, reason)
		return
	var accepted: AbilityMessage = use.duplicate()
	accepted.time_ms = AbilityLedger.clamp_time(use.time_ms, now_ms)
	if use.stage == Ability.Stage.START:
		_host_ledger.record(accepted)
	else:
		var entry: AbilityLedger.Entry = _host_ledger.get_entry(use.player_id)
		entry.impact_done = true
		entry.impact_time_ms = accepted.time_ms
		entry.impact_origin = use.origin
	uses_accepted += 1
	NetManager.broadcast_event(Protocol.Event.ABILITY, AbilityMessage.encode(accepted))


## Por que no vale este uso (Denial), o NO_DENIAL si vale. No cambia nada.
func _find_denial(sender: int, use: AbilityMessage, now_ms: int) -> int:
	if not use.valid or use.stage > Ability.Stage.IMPACT:
		return Denial.MALFORMED
	if not is_enabled():
		return Denial.DISABLED
	if MatchState.phase != MatchState.Phase.PLAYING:
		return Denial.PHASE
	if PlayerRegistry.get_owner_peer(use.player_id) != sender:
		return Denial.NOT_OWNER
	if _spawner == null or _spawner.get_life_id(use.player_id) != use.life_id:
		return Denial.LIFE
	var ability: Ability = get_ability_of(use.player_id)
	if ability == null or ability.id != use.ability_id:
		return Denial.WRONG_ABILITY
	if use.stage == Ability.Stage.START:
		var time_ms: int = AbilityLedger.clamp_time(use.time_ms, now_ms)
		var verdict: AbilityLedger.Verdict = _host_ledger.check(
			use.player_id,
			use.life_id,
			time_ms,
			ability.get_cooldown_ms(),
		)
		return Denial.COOLDOWN if verdict == AbilityLedger.Verdict.COOLDOWN else NO_DENIAL
	var entry: AbilityLedger.Entry = _host_ledger.get_entry_of_life(use.player_id, use.life_id)
	var window_ms: int = ability.get_impact_window_ms()
	if (
		entry == null or entry.use_seq != use.use_seq or entry.impact_done
		or window_ms <= 0 or now_ms - entry.time_ms > window_ms
	):
		return Denial.NO_START
	return NO_DENIAL


## Responde solo a quien pidio: el motivo y el cooldown que lleva el host de ese jugador. Un mensaje
## que no se entiende no dice de que jugador habla: se responde con el rechazo generico.
func _send_denial(sender: int, use: AbilityMessage, reason: int) -> void:
	if reason == Denial.MALFORMED:
		NetManager.send_event_to(
			sender,
			Protocol.Event.DENIED,
			PackedByteArray([Protocol.Request.ABILITY & 0xFF]),
		)
		return
	var denial: AbilityMessage.Denial = AbilityMessage.Denial.new()
	denial.player_id = use.player_id
	denial.ability_id = use.ability_id
	denial.stage = use.stage
	denial.reason = reason
	denial.use_seq = use.use_seq
	var entry: AbilityLedger.Entry = _host_ledger.get_entry_of_life(use.player_id, use.life_id)
	if entry != null and reason != Denial.NOT_OWNER:
		denial.has_last = true
		denial.last_time_ms = entry.time_ms
	NetManager.send_event_to(
		sender,
		Protocol.Event.ABILITY_DENIED,
		AbilityMessage.encode_denial(denial),
	)

# --- Todos: lo que llega del host ---


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind == Protocol.Event.ABILITY:
		var use: AbilityMessage = AbilityMessage.decode(data)
		if use.valid:
			_apply_use(use)
	elif kind == Protocol.Event.ABILITY_DENIED:
		var denial: AbilityMessage.Denial = AbilityMessage.decode_denial(data)
		if denial.valid:
			_apply_denial(denial)


func _apply_use(use: AbilityMessage) -> void:
	event_log.append(use.describe())
	if use.stage == Ability.Stage.START:
		_seen.record(use)
		var controller: AbilityController = _controllers.get(use.player_id)
		if controller != null and controller.stickman.life_id == use.life_id:
			controller.on_accepted(use.use_seq, use.time_ms)
	else:
		var entry: AbilityLedger.Entry = _seen.get_entry_of_life(use.player_id, use.life_id)
		if entry != null and entry.use_seq == use.use_seq:
			entry.impact_done = true
			entry.impact_time_ms = use.time_ms
			entry.impact_origin = use.origin
	ability_used.emit(use)


func _apply_denial(denial: AbilityMessage.Denial) -> void:
	denials_received += 1
	var controller: AbilityController = _controllers.get(denial.player_id)
	if controller != null and denial.stage == Ability.Stage.START:
		controller.on_denied(denial.use_seq, denial.has_last, denial.last_time_ms)
	ability_denied.emit(denial)


func _get_seen_entry(player_id: int) -> AbilityLedger.Entry:
	if _spawner == null:
		return null
	return _seen.get_entry_of_life(player_id, _spawner.get_life_id(player_id))

# --- Jugadores de este proceso ---


## Un jugador aparece (otra vida): su habilidad empieza lista. Si lo simula este proceso y su color
## tiene habilidad, se le da su controlador.
func _on_player_spawned(player_id: int, node: Node2D) -> void:
	_controllers.erase(player_id)
	_host_ledger.forget(player_id)
	_seen.forget(player_id)
	var stickman: Stickman = node as Stickman
	if stickman == null:
		return
	var ability: Ability = get_ability_of(player_id)
	if ability == null:
		return
	var controller: AbilityController = AbilityController.create(stickman, ability)
	controller.gate = can_use_now
	controller.clock = NetManager.now_ms
	controller.sender = _send_use
	controller.targets = _get_targets
	controller.space_probe = is_space_free
	controller.blast_rect = get_blast_rect
	controller.used.connect(_on_controller_used)
	stickman.ability = controller
	_controllers[player_id] = controller


func _on_player_despawned(player_id: int) -> void:
	_controllers.erase(player_id)


func _on_controller_used(use: AbilityMessage) -> void:
	ability_predicted.emit(use)


func _send_use(use: AbilityMessage) -> void:
	requests_sent += 1
	NetManager.send_request(Protocol.Request.ABILITY, AbilityMessage.encode(use))


## Verdadero si ese rectangulo del mundo no toca geometria solida (suelos y paredes; las
## plataformas atravesables no cuentan). Lo pregunta al motor de fisicas: llamar desde un tick
## de fisica. Vale para cualquier solido del mundo, no solo para las piezas del nivel.
func is_space_free(rect: Rect2) -> bool:
	if not is_inside_tree() or not rect.has_area():
		return true
	_probe_shape.size = rect.size
	_probe_query.transform = Transform2D(0.0, rect.get_center())
	var space: PhysicsDirectSpaceState2D = get_viewport().find_world_2d().direct_space_state
	return space.intersect_shape(_probe_query, 1).is_empty()


## Zona de muerte del nivel cargado, o un rectangulo sin area si no hay nivel.
func get_blast_rect() -> Rect2:
	var level: Level = _loader.get_level() if _loader != null else null
	return level.blast_rect if level != null else Rect2()


## Todos los jugadores en juego, como los ve este proceso (stickman simulado o titere).
func _get_targets() -> Array[AbilityTarget]:
	var list: Array[AbilityTarget] = []
	if _spawner == null:
		return list
	for player_id: int in _spawner.get_spawned_ids():
		list.append(
			AbilityTarget.create(
				player_id,
				_spawner.get_life_id(player_id),
				_spawner.get_player_center(player_id),
			)
		)
	return list

# --- Limpieza ---


## Al cargar una ronda y al volver al lobby el mundo se vacia: los usos apuntados ya no son de nadie.
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_host_ledger.clear()
		_seen.clear()


func _on_session_changed(_what: Variant) -> void:
	_host_ledger.clear()
	_seen.clear()
	_denials.fill(0)
	requests_sent = 0
	denials_received = 0
	uses_accepted = 0
	event_log.clear()
