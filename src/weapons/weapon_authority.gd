class_name WeaponAuthority
extends Node
## Las armas, de punta a punta (nodo `Main/WeaponAuthority`). El host es el dueno de la verdad:
## que armas existen, en que estado esta cada una y cuanta municion le queda. En partida local
## este proceso es su propio host y corre el mismo codigo.
##
## Cada arma tiene un numero (u16, desde 1) que no se repite en toda la sesion, y un tipo (el id de
## su WeaponData en ContentDB). Lo que no se puede perder viaja como evento fiable del host
## (WeaponMessages) y TODOS los procesos, el host incluido, cambian su tabla de armas solo al
## aplicar esos eventos: asi la tabla es la misma en todos y en el mismo orden.
##
## Arma suelta: la simula solo el host (LooseWeapon con cuerpo). Los demas procesos la dibujan con
## lo que el host envia por el canal de estado (no fiable, STATE_INTERVAL_TICKS: 15 veces por
## segundo, y solo mientras se mueve), mostrando la posicion de hace un momento y mezclando las dos
## que la rodean, como los titeres (y, si se pierde un paquete en plena caida, siguiendo la caida
## un momento: LooseWeapon.Track). Cuando se queda quieta el host la congela y lo dice con un
## evento fiable (WEAPON_REST): la posicion final es exacta en todos y deja de viajar estado.
##
## Aparicion: durante PLAYING el host suelta armas desde arriba (WeaponSpawner dice cuando, cual y
## donde), nunca mas de MAX_LOOSE sueltas a la vez. Lo anuncia SPAWN_LEAD_MS antes con la hora de
## red a la que aparece, y cada proceso la hace aparecer a esa hora: a la vez en todos.
## Al cargar una ronda y al volver al lobby cada proceso vacia sus armas por su cuenta.
##
## Nada se decide dentro del reparto de un evento: lo que hace el host sale de su
## _physics_process (o de una peticion), y los nodos se crean tambien ahi.
##
## Con --scenario las armas no caen solas (los escenarios de antes no las esperan): el escenario
## que las quiera pone `spawning_enabled = true`. Con --no-weapons tampoco caen.

## En que estado esta un arma.
enum WeaponState {
	## Anunciada por el host; aun no ha llegado su hora de aparecer.
	PENDING,
	## Suelta en el mundo.
	LOOSE,
	## En la mano de un jugador.
	HELD,
}

## Llego el anuncio de un arma nueva (aun no ha aparecido).
signal weapon_announced(weapon_id: int)
## El arma ya esta en el mundo de este proceso.
signal weapon_appeared(weapon_id: int)
## El arma se quedo quieta (posicion definitiva).
signal weapon_rested(weapon_id: int)
## El arma ya no existe. `reason`: WeaponMessages.GoneReason.
signal weapon_gone(weapon_id: int, reason: int)

## Armas sueltas a la vez como mucho (las que estan en la mano de alguien no cuentan).
const MAX_LOOSE: int = 3
## Lo que se adelanta el anuncio de un arma a su aparicion (ms de red): mas que cualquier latencia
## jugable, para que aparezca a la vez en todos.
const SPAWN_LEAD_MS: int = 400
## Estado de las armas que se mueven: cada 8 ticks de fisica = 15 veces por segundo.
const STATE_INTERVAL_TICKS: int = 8
## El estado de las armas llega la mitad de veces que el de los jugadores: para tener siempre la
## posicion siguiente hay que mostrar un intervalo mas atras. InterpDelay cuenta con un intervalo
## de 33 ms; el resto se le suma a la edad de cada paquete.
const STATE_AGE_EXTRA_MS: int = 34
## Estados que se guardan de un arma que aqui aun no esta suelta (se adelantaron a su evento).
const EARLY_STATES_PER_WEAPON: int = 8
const EARLY_WEAPONS: int = 16
const ARG_NO_WEAPONS: String = "no-weapons"
const NO_PLAYER: int = -1

## El host suelta armas durante la ronda. Ver la cabecera.
var spawning_enabled: bool = true
## (Host) Intentos de soltar un arma y cuantos no soltaron nada por estar ya el maximo.
var spawn_attempts: int = 0
var spawns_skipped: int = 0
## (Host) Paquetes de estado enviados (uno por cliente y turno) y posiciones de arma que llevaban.
var state_packets_sent: int = 0
var state_entries_sent: int = 0
## (Host) Paquetes enviados fuera de turno por un choque.
var kink_packets_sent: int = 0
## (Cliente) Paquetes de estado recibidos, posiciones aplicadas, posiciones de un arma que aqui no
## esta suelta (se guardan por si su evento llega despues) y paquetes que no valen.
var state_packets_received: int = 0
var state_entries_applied: int = 0
var state_entries_early: int = 0
var state_packets_malformed: int = 0
## (Cliente) Frames dibujados de armas en movimiento, y cuantos sin datos posteriores.
var mirror_frames: int = 0
var mirror_underrun_frames: int = 0
## Eventos de armas que no valian (bytes rotos, arma o tipo desconocidos).
var ignored_events: int = 0

var _records: Dictionary[int, Record] = { }
var _next_weapon_id: int = 1
var _spawner_logic: WeaponSpawner = WeaponSpawner.new()
var _delay: InterpDelay = InterpDelay.new()
var _render_ms: int = 0
var _render_started: bool = false
var _early_states: Dictionary[int, Array] = { }

@onready var _loader: LevelLoader = get_node("../LevelLoader") as LevelLoader
@onready var _relay: RagdollRelay = get_node("../RagdollRelay") as RagdollRelay
@onready var _entities: Node = get_node("../World/Entities")


func _ready() -> void:
	spawning_enabled = not (CmdArgs.has_flag("scenario") or CmdArgs.has_flag(ARG_NO_WEAPONS))
	NetManager.event_received.connect(_on_event)
	NetManager.state_received.connect(_on_state)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(delta: float) -> void:
	var now_ms: int = NetManager.now_ms()
	if NetManager.is_host():
		_host_step_spawner(now_ms)
	_appear_due(now_ms)
	if NetManager.is_host():
		_host_step_weapons(delta)


func _process(_delta: float) -> void:
	if NetManager.is_host():
		return
	# La misma hora para todas las armas: llegan en los mismos paquetes.
	var wanted_ms: int = NetManager.now_ms() - roundi(_delay.advance(Time.get_ticks_msec()))
	_render_ms = (
		PuppetDriver.next_render_ms(_render_ms, wanted_ms) if _render_started else wanted_ms
	)
	_render_started = true
	for record: Record in _records.values():
		if record.node == null or record.node.is_simulated():
			continue
		var was_resting: bool = record.node.is_resting()
		var fresh: bool = record.node.show_at(_render_ms)
		if not was_resting:
			mirror_frames += 1
			if not fresh:
				mirror_underrun_frames += 1

# --- Consultas ---


## Numeros de las armas que existen (anunciadas, sueltas o en mano), ordenados.
func get_weapon_ids() -> PackedInt32Array:
	var ids: PackedInt32Array = PackedInt32Array(_records.keys())
	ids.sort()
	return ids


func has_weapon(weapon_id: int) -> bool:
	return _records.has(weapon_id)


## Estado del arma (WeaponState), o -1 si no existe.
func get_weapon_state(weapon_id: int) -> int:
	var record: Record = _records.get(weapon_id)
	return record.state if record != null else -1


## Datos del arma (su tipo), o null si no existe.
func get_weapon_data(weapon_id: int) -> WeaponData:
	var record: Record = _records.get(weapon_id)
	return record.data if record != null else null


## Municion que le queda, o -1 si no existe.
func get_ammo(weapon_id: int) -> int:
	var record: Record = _records.get(weapon_id)
	return record.ammo if record != null else -1


## Nodo del arma suelta en este proceso, o null si no esta suelta aqui (o aun no ha aparecido).
func get_loose_node(weapon_id: int) -> LooseWeapon:
	var record: Record = _records.get(weapon_id)
	return record.node if record != null else null


## Armas sueltas, contando las anunciadas que aun no han aparecido. Es lo que limita MAX_LOOSE.
func get_loose_count() -> int:
	var count: int = 0
	for record: Record in _records.values():
		if record.state == WeaponState.PENDING or record.state == WeaponState.LOOSE:
			count += 1
	return count


## Hora de red a la que aparece (o aparecio) el arma, o -1 si no existe.
func get_appear_ms(weapon_id: int) -> int:
	var record: Record = _records.get(weapon_id)
	return record.appear_ms if record != null else -1


## Donde aparece (o aparecio) el arma: el centro de su caja. Cero si no existe.
func get_spawn_position(weapon_id: int) -> Vector2:
	var record: Record = _records.get(weapon_id)
	return record.spawn_position if record != null else Vector2.ZERO


## Ultimo aviso del host de que el arma se quedo quieta (hora y posicion definitiva), o null si
## no existe o se esta moviendo.
func get_rest(weapon_id: int) -> WeaponMessages.Rest:
	var record: Record = _records.get(weapon_id)
	return record.rest if record != null else null


## (Host) Posiciones de esa arma enviadas por el canal de estado.
func get_entries_sent(weapon_id: int) -> int:
	var record: Record = _records.get(weapon_id)
	return record.entries_sent if record != null else 0


## La tabla de armas en texto, igual en todos los procesos si estan de acuerdo:
## "1:1:LOOSE:15 2:1:PENDING:15".
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for weapon_id: int in get_weapon_ids():
		var record: Record = _records[weapon_id]
		var text: String = "%d:%d:%s:%d" % [
			weapon_id,
			record.data.id,
			WeaponState.keys()[record.state],
			record.ammo,
		]
		if record.holder_id != NO_PLAYER:
			text += ":P%d" % record.holder_id
		parts.append(text)
	return " ".join(parts)


## Quien decide cuando, cual y donde cae un arma (para fijarle la semilla en las pruebas).
func get_spawner() -> WeaponSpawner:
	return _spawner_logic


## (No host) Hora de red que se esta mostrando de las armas sueltas, y el retraso aplicado (ms).
func get_render_ms() -> int:
	return _render_ms


func get_delay_ms() -> int:
	return roundi(_delay.get_delay_ms())

# --- Lo que puede pedir el host ---


## (Host) Anuncia un arma nueva de ese tipo, que aparecera con el centro en `center` a la hora de
## red `appear_ms` (por defecto, SPAWN_LEAD_MS despues de ahora). Devuelve su numero, o 0 si no se
## pudo (no es el host, o el tipo no existe). No mira MAX_LOOSE: eso lo cuida quien llama.
func host_spawn_weapon(kind: int, center: Vector2, appear_ms: int = -1) -> int:
	var weapon: WeaponData = ContentDB.get_weapon(kind)
	if not NetManager.is_host() or weapon == null or not center.is_finite():
		return WeaponMessages.NO_WEAPON
	var spawn: WeaponMessages.Spawn = WeaponMessages.Spawn.new()
	spawn.weapon_id = _take_weapon_id()
	spawn.kind = weapon.id
	spawn.ammo = weapon.ammo
	spawn.position = center
	spawn.time_ms = appear_ms if appear_ms >= 0 else NetManager.now_ms() + SPAWN_LEAD_MS
	NetManager.broadcast_event(Protocol.Event.WEAPON_SPAWN, WeaponMessages.encode_spawn(spawn))
	return spawn.weapon_id


## (Host) Hace desaparecer un arma (pruebas, reglas). Devuelve false si no existe.
func host_remove_weapon(weapon_id: int, reason: int = WeaponMessages.GoneReason.REMOVED) -> bool:
	if not NetManager.is_host() or not _records.has(weapon_id):
		return false
	NetManager.broadcast_event(
		Protocol.Event.WEAPON_GONE,
		WeaponMessages.encode_gone(weapon_id, reason),
	)
	return true

# --- Host: aparicion ---


func _host_step_spawner(now_ms: int) -> void:
	if not spawning_enabled or MatchState.phase != MatchState.Phase.PLAYING:
		return
	var due_ms: int = _spawner_logic.get_next_ms()
	if due_ms == WeaponSpawner.NO_TIME or now_ms < due_ms - SPAWN_LEAD_MS:
		return
	spawn_attempts += 1
	_spawner_logic.advance()
	var level: Level = _loader.get_level()
	if level == null or get_loose_count() >= MAX_LOOSE:
		spawns_skipped += 1
		return
	var weapon: WeaponData = _spawner_logic.pick_weapon(ContentDB.get_weapons())
	var center: Vector2 = _spawner_logic.pick_drop_position(level)
	if weapon == null or not center.is_finite():
		spawns_skipped += 1
		return
	host_spawn_weapon(weapon.id, center, due_ms)


func _take_weapon_id() -> int:
	var weapon_id: int = _next_weapon_id
	_next_weapon_id = _next_weapon_id % WeaponMessages.MAX_WEAPON_ID + 1
	return weapon_id

# --- Todos: las armas anunciadas aparecen a su hora ---


func _appear_due(now_ms: int) -> void:
	for weapon_id: int in get_weapon_ids():
		var record: Record = _records[weapon_id]
		if record.state != WeaponState.PENDING or now_ms < record.appear_ms:
			continue
		record.state = WeaponState.LOOSE
		record.appeared_ms = now_ms
		if NetManager.is_host():
			# Cae plana y sin girar: al tocar el suelo se queda donde cayo. (Girando, el canto
			# convierte la caida en un salto de lado de mas de 100 px y puede sacarla de la pieza.)
			record.node = LooseWeapon.create_simulated(
				weapon_id,
				record.data,
				record.spawn_position,
				0.0,
				Vector2.ZERO,
				0.0,
			)
		else:
			record.node = LooseWeapon.create_mirrored(
				weapon_id,
				record.data,
				record.appear_ms,
				record.spawn_position,
				0.0,
			)
			_flush_early_states(record)
			if record.rest != null:
				record.node.push_rest(
					record.rest.time_ms,
					record.rest.position,
					record.rest.rotation,
				)
		_entities.add_child(record.node)
		weapon_appeared.emit(weapon_id)

# --- Host: fisica, reposo y estado ---


func _host_step_weapons(delta: float) -> void:
	var level: Level = _loader.get_level()
	var moving: Array[Record] = []
	var kink: bool = false
	for weapon_id: int in get_weapon_ids():
		var record: Record = _records.get(weapon_id)
		if record == null or record.node == null or not record.node.is_simulated():
			continue
		var node: LooseWeapon = record.node
		node.host_step(delta)
		if node.is_resting():
			continue
		if level != null and not level.blast_rect.has_point(node.get_center()):
			host_remove_weapon(weapon_id, WeaponMessages.GoneReason.OUT_OF_BOUNDS)
			continue
		if node.host_wants_rest():
			_host_rest(record)
			continue
		kink = node.host_pop_kink() or kink
		moving.append(record)
	_host_send_state(moving, kink)


## Congela el arma y avisa a todos de donde quedo.
func _host_rest(record: Record) -> void:
	record.node.host_freeze()
	var rest: WeaponMessages.Rest = WeaponMessages.Rest.new()
	rest.weapon_id = record.weapon_id
	rest.time_ms = roundi(_relay.get_tick_time_ms())
	rest.position = record.node.get_center()
	rest.rotation = record.node.get_angle()
	NetManager.broadcast_event(Protocol.Event.WEAPON_REST, WeaponMessages.encode_rest(rest))


## Envia a cada cliente donde estan las armas que se mueven: en su turno, o ya si alguna choco.
func _host_send_state(moving: Array[Record], kink: bool) -> void:
	if NetManager.mode != NetManager.Mode.HOSTING or moving.is_empty():
		return
	var on_turn: bool = Engine.get_physics_frames() % STATE_INTERVAL_TICKS == 0
	if not on_turn and not kink:
		return
	var peers: PackedInt32Array = NetManager.get_peers()
	if peers.is_empty():
		return
	var entries: Array[WeaponMessages.StateEntry] = []
	for record: Record in moving:
		var entry: WeaponMessages.StateEntry = WeaponMessages.StateEntry.new()
		entry.weapon_id = record.weapon_id
		entry.position = record.node.get_center()
		entry.rotation = record.node.get_angle()
		entries.append(entry)
		record.entries_sent += 1
	var packet: PackedByteArray = WeaponMessages.encode_state(
		roundi(_relay.get_tick_time_ms()),
		entries,
		kink,
	)
	for peer_id: int in peers:
		NetManager.send_state_to_peer(peer_id, packet)
		state_packets_sent += 1
	state_entries_sent += entries.size()
	if not on_turn:
		kink_packets_sent += 1

# --- Todos: eventos del host ---


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	match kind:
		Protocol.Event.WEAPON_SPAWN:
			_apply_spawn(WeaponMessages.decode_spawn(data))
		Protocol.Event.WEAPON_REST:
			_apply_rest(WeaponMessages.decode_rest(data))
		Protocol.Event.WEAPON_GONE:
			_apply_gone(WeaponMessages.decode_gone(data))


func _apply_spawn(spawn: WeaponMessages.Spawn) -> void:
	var weapon: WeaponData = ContentDB.get_weapon(spawn.kind) if spawn.valid else null
	if weapon == null or _records.has(spawn.weapon_id):
		ignored_events += 1
		return
	var record: Record = Record.new()
	record.weapon_id = spawn.weapon_id
	record.data = weapon
	record.ammo = spawn.ammo
	record.spawn_position = spawn.position
	record.appear_ms = spawn.time_ms
	_records[spawn.weapon_id] = record
	weapon_announced.emit(spawn.weapon_id)


func _apply_rest(rest: WeaponMessages.Rest) -> void:
	var record: Record = _records.get(rest.weapon_id) if rest.valid else null
	if record == null or record.state == WeaponState.HELD:
		ignored_events += 1
		return
	record.rest = rest
	if record.node != null:
		record.node.push_rest(rest.time_ms, rest.position, rest.rotation)
	weapon_rested.emit(rest.weapon_id)


func _apply_gone(gone: WeaponMessages.Gone) -> void:
	var record: Record = _records.get(gone.weapon_id) if gone.valid else null
	if record == null:
		ignored_events += 1
		return
	_free_node(record)
	_records.erase(gone.weapon_id)
	_early_states.erase(gone.weapon_id)
	weapon_gone.emit(gone.weapon_id, gone.reason)

# --- Clientes: estado de las armas que se mueven ---


func _on_state(_sender: int, data: PackedByteArray) -> void:
	if not WeaponMessages.is_state_packet(data):
		return
	state_packets_received += 1
	if NetManager.mode != NetManager.Mode.CLIENT or not NetManager.clock.is_synced():
		return
	var state: WeaponMessages.State = WeaponMessages.decode_state(data)
	if not state.valid:
		state_packets_malformed += 1
		return
	var now_ms: int = NetManager.now_ms()
	var time_ms: int = now_ms + RagdollCodec.time_diff_ms(state.time_ms, now_ms)
	# Lo tarde que llego: de ahi sale con cuanto retraso se dibujan las armas.
	_delay.add_sample(now_ms - time_ms + STATE_AGE_EXTRA_MS, Time.get_ticks_msec())
	for entry: WeaponMessages.StateEntry in state.entries:
		var record: Record = _records.get(entry.weapon_id)
		if record != null and record.node != null and not record.node.is_simulated():
			record.node.push_state(time_ms, entry.position, entry.rotation, state.contact)
			state_entries_applied += 1
		else:
			_keep_early_state(entry.weapon_id, time_ms, entry, state.contact)


## El estado de un arma que aqui todavia no esta suelta: su evento viaja por otro canal y puede
## llegar despues. Se guardan unos pocos por si acaso; si el evento no llega nunca, se olvidan.
func _keep_early_state(
	weapon_id: int,
	time_ms: int,
	entry: WeaponMessages.StateEntry,
	contact: bool,
) -> void:
	state_entries_early += 1
	if not _early_states.has(weapon_id) and _early_states.size() >= EARLY_WEAPONS:
		return
	var kept: Array = _early_states.get_or_add(weapon_id, [])
	kept.append([time_ms, entry.position, entry.rotation, contact])
	if kept.size() > EARLY_STATES_PER_WEAPON:
		kept.remove_at(0)


func _flush_early_states(record: Record) -> void:
	var kept: Array = _early_states.get(record.weapon_id, [])
	_early_states.erase(record.weapon_id)
	for item: Array in kept:
		var time_ms: int = item[0]
		var center: Vector2 = item[1]
		var angle: float = item[2]
		var contact: bool = item[3]
		# Lo anterior a su aparicion es de otra etapa del arma.
		if time_ms > record.appear_ms:
			record.node.push_state(time_ms, center, angle, contact)

# --- Limpieza ---


func _free_node(record: Record) -> void:
	if record.node == null:
		return
	var node: LooseWeapon = record.node
	record.node = null
	# Se saca del arbol ya y se libera al final del frame.
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.queue_free()


## Quita todas las armas de este proceso, sin eventos (cada proceso lo hace por su cuenta).
func _clear() -> void:
	for record: Record in _records.values():
		_free_node(record)
	_records.clear()
	_early_states.clear()
	_spawner_logic.stop()


## Al cargar una ronda y al volver al lobby el mundo se vacia. Al empezar a jugar, el host pone en
## marcha la cuenta de la primera arma.
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_clear()
	elif phase == MatchState.Phase.PLAYING:
		if NetManager.is_host():
			_spawner_logic.start_round(MatchState.start_time_ms)
	else:
		_spawner_logic.stop()


func _on_session_changed(_what: Variant) -> void:
	_clear()
	_next_weapon_id = 1
	_delay = InterpDelay.new()
	_render_started = false
	spawn_attempts = 0
	spawns_skipped = 0
	state_packets_sent = 0
	state_entries_sent = 0
	kink_packets_sent = 0
	state_packets_received = 0
	state_entries_applied = 0
	state_entries_early = 0
	state_packets_malformed = 0
	mirror_frames = 0
	mirror_underrun_frames = 0
	ignored_events = 0


## Lo que se sabe de un arma.
class Record:
	extends RefCounted

	var weapon_id: int = 0
	var data: WeaponData = null
	var state: WeaponState = WeaponState.PENDING
	var ammo: int = 0
	## Jugador que la lleva, o NO_PLAYER.
	var holder_id: int = NO_PLAYER
	## Donde y cuando aparece (hora de red).
	var spawn_position: Vector2 = Vector2.ZERO
	var appear_ms: int = 0
	## Hora de red de este proceso al aparecer aqui.
	var appeared_ms: int = 0
	## Nodo del arma suelta, o null.
	var node: LooseWeapon = null
	## Ultimo aviso de "se quedo quieta", o null si se mueve.
	var rest: WeaponMessages.Rest = null
	## (Host) Posiciones suyas enviadas por el canal de estado.
	var entries_sent: int = 0
