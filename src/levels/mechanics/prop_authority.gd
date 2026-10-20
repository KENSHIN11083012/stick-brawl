class_name PropAuthority
extends Node
## Las piezas del nivel con estado que reaccionan a golpes, balas y explosiones (MechProp: barriles,
## hielo, cadenas), de punta a punta. Nodo hijo de TrapAuthority. El estado es del host:
##
##   - (quien maneja al que pega) si el ataque en curso de uno de sus stickmen toca una parte de una
##     pieza, avisa al host (peticion PROP_STRIKE). Cada ataque avisa como mucho de una parte, una vez;
##   - (host) valida el aviso (como las cajas rompibles) y, si a esa pieza ese ataque le hace algo
##     (MechProp.get_strike_loss), difunde el estado nuevo de la parte (evento PROP_STATE);
##   - (host) las balas y las explosiones le llegan a traves de TrapAuthority (host_notice_bullet,
##     host_notice_blast) y hacen lo mismo con lo que le quitan a cada parte;
##   - (todos) aplican el evento (MechProp.apply_state) y lo apuntan en `state_log`;
##   - (todos) en cada tick llevan el reloj de los barriles encendidos: a la hora que dijo el host
##     explotan en todos los procesos a la vez. El host, ademas, abre un golpe por jugador alcanzado
##     (Explosion, origen EXPLOSION, a nombre de quien encendio el barril) y avisa de la explosion a
##     las demas piezas (otros barriles se encienden en cadena, las cajas salen volando).
##
## Lo que el host comprueba de un aviso, en este orden (al primer fallo lo descarta en silencio y
## cuenta el motivo, Discard): mensaje bien formado, partida en PLAYING, que el jugador sea de quien
## envia, que hable de su vida actual, que el ataque exista, que la pieza y la parte existan, que la
## parte no este rota, que ese ataque no haya contado ya, el cooldown del anterior y la distancia.

enum Discard {
	MALFORMED,
	PHASE,
	NOT_OWNER,
	LIFE,
	UNKNOWN_ATTACK,
	## Esa trampa no existe, no es una de estas piezas o no tiene esa parte.
	UNKNOWN_PROP,
	## Esa parte ya esta rota (o el barril ya esta encendido).
	BROKEN,
	DUPLICATE,
	COOLDOWN,
	DISTANCE,
}

## Cambio el estado de una parte de una pieza (en todos los procesos).
signal prop_changed(trap_id: int, part: int, toughness: int, by: int)
## Un barril exploto (en todos los procesos, a la hora que dijo el host).
signal barrel_exploded(trap_id: int)

const DISCARD_NAMES: PackedStringArray = [
	"MALFORMED",
	"PHASE",
	"NOT_OWNER",
	"LIFE",
	"UNKNOWN_ATTACK",
	"UNKNOWN_PROP",
	"BROKEN",
	"DUPLICATE",
	"COOLDOWN",
	"DISTANCE",
]
const NO_DISCARD: int = -1
## Bytes del aviso (PROP_STRIKE) y del estado (PROP_STATE).
const STRIKE_BYTES: int = 7
const STATE_BYTES: int = 8
## Lo que viaja como "tipo de arma" en los golpes de la explosion de un barril (HitEvent.attack_id
## con origen EXPLOSION): fuera de los ids de las armas.
const BARREL_SOURCE_ID: int = 60
## Una explosion adelanta la hora de un barril ya encendido solo si la adelanta al menos esto (ms).
const RELIGHT_MARGIN_MS: int = 20
const COOLDOWN_TOLERANCE_MS: int = 100
const SEQ_HALF: int = 0x8000
const BLAST_VOLUME_DB: float = 0.0
const BREAK_VOLUME_DB: float = -4.0
const STRIKE_VOLUME_DB: float = -10.0
## (Plataformas colgadas) Lo que espera el host antes de anunciar otra vez que alguien cayo encima (ms).
const SWAY_COOLDOWN_MS: int = 300

## Avisos enviados por este proceso.
var strikes_sent: int = 0
## (Host) Avisos aceptados y, de ellos, los que no hicieron nada a la pieza (un jab al hielo).
var strikes_accepted: int = 0
var strikes_without_effect: int = 0
## Cambios que han llegado a este proceso, en orden: "trampa:parte:aguante:quien@ms de la ronda".
var state_log: PackedStringArray = PackedStringArray()
## Barriles que han explotado en este proceso, en orden: "trampa@ms de la ronda".
var explosion_log: PackedStringArray = PackedStringArray()
## (Host) A quien alcanzo cada explosion de barril: "trampa>Pjugador:distancia:decimas" (":x" si el
## golpe no se abrio, ":blocked" si lo tapaba el mundo).
var blast_log: PackedStringArray = PackedStringArray()

var _traps: TrapAuthority = null
var _spawner: SpawnManager = null
var _level: Level = null
var _props: Array[MechProp] = []
var _discards: PackedInt32Array = PackedInt32Array()
var _marks: Dictionary[int, int] = { }
var _last: Dictionary[int, CrateAuthority.Accepted] = { }
## (Host) Si habia alguien encima de cada plataforma colgada y cuando se anuncio el ultimo vaiven.
var _riders: Dictionary[int, bool] = { }
var _last_sway_ms: Dictionary[int, int] = { }
## (Host) Hora de red de la explosion de barril que se esta repartiendo, o -1: los barriles que
## enciende cuentan su mecha desde ella (asi una cadena va siempre a `chain_fuse_ms` justos).
var _blast_ms: int = -1


static func create(traps: TrapAuthority, spawn_manager: SpawnManager) -> PropAuthority:
	var authority: PropAuthority = PropAuthority.new()
	authority.name = "PropAuthority"
	authority._traps = traps
	authority._spawner = spawn_manager
	return authority


func _ready() -> void:
	_discards.resize(Discard.size())
	_traps.traps_loaded.connect(_on_traps_loaded)
	_traps.traps_cleared.connect(_on_traps_cleared)
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(_delta: float) -> void:
	if _props.is_empty():
		return
	var now_ms: int = NetManager.now_ms()
	step_barrels(now_ms)
	if MatchState.phase == MatchState.Phase.PLAYING:
		watch_own_attacks()
		if NetManager.is_host():
			_host_watch_hangs(now_ms)
			host_wake_bosses(now_ms)


## El reloj de los barriles encendidos a la hora de red `now_ms`: los que ya tocan explotan. Lo
## llama cada tick de fisica (las pruebas, con la hora que quieran).
func step_barrels(now_ms: int) -> void:
	for prop: MechProp in _props:
		var barrel: MechBarrel = prop as MechBarrel
		if barrel != null and barrel.step_clock(now_ms):
			_on_barrel_exploded(barrel)

# --- Consultas ---


func get_props() -> Array[MechProp]:
	return _props


## Pieza con ese numero de trampa, o null si no existe o no es de estas.
func get_prop(trap_id: int) -> MechProp:
	return _traps.get_trap(trap_id) as MechProp if _traps != null else null


## Como estan las piezas, en texto: "trampa:estado" separados por espacios. Igual en todos.
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for prop: MechProp in _props:
		parts.append("%d:%s" % [prop.trap_id, prop.describe_at(0)])
	return " ".join(parts)


func describe_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in _discards.size():
		if _discards[reason] > 0:
			parts.append("%s:%d" % [DISCARD_NAMES[reason], _discards[reason]])
	return " ".join(parts)

# --- Los mensajes ---


## Aviso de golpe a una pieza, 7 bytes: jugador (u8), su vida (u8), trampa (u8), parte (u8), id del
## ataque (u8) y numero de ataque (u16).
static func encode_strike(strike: Strike) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(strike.player_id & 0xFF)
	buffer.put_u8(strike.life_id & 0xFF)
	buffer.put_u8(strike.trap_id & 0xFF)
	buffer.put_u8(strike.part & 0xFF)
	buffer.put_u8(strike.attack_id & 0xFF)
	buffer.put_u16(strike.attack_seq & Protocol.MAX_SEQ_16)
	return buffer.data_array


## Datos malformados (tamano, jugador imposible, trampa 0, numero de ataque 0) -> valid = false.
static func decode_strike(data: PackedByteArray) -> Strike:
	var strike: Strike = Strike.new()
	if data.size() != STRIKE_BYTES or data[0] >= Protocol.MAX_PLAYERS:
		return strike
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	strike.player_id = buffer.get_u8()
	strike.life_id = buffer.get_u8()
	strike.trap_id = buffer.get_u8()
	strike.part = buffer.get_u8()
	strike.attack_id = buffer.get_u8()
	strike.attack_seq = buffer.get_u16()
	strike.valid = strike.trap_id > 0 and strike.attack_seq > 0
	return strike


## Estado de una parte, 8 bytes: trampa (u8), parte (u8), aguante ABSOLUTO (u8), quien fue (u8; 255
## = nadie) y una hora de red (u32, ms; en un barril encendido, la hora a la que explota).
static func encode_state(state: State) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(state.trap_id & 0xFF)
	buffer.put_u8(state.part & 0xFF)
	buffer.put_u8(clampi(state.toughness, 0, MechProp.MAX_TOUGHNESS))
	buffer.put_u8(Protocol.NONE_BYTE if state.by < 0 else state.by & 0xFF)
	buffer.put_u32(maxi(state.time_ms, 0) & 0xFFFFFFFF)
	return buffer.data_array


## Datos malformados (tamano, trampa 0, jugador imposible) -> valid = false.
static func decode_state(data: PackedByteArray) -> State:
	var state: State = State.new()
	if data.size() != STATE_BYTES or data[0] == 0:
		return state
	if data[3] >= Protocol.MAX_PLAYERS and data[3] != Protocol.NONE_BYTE:
		return state
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	state.trap_id = buffer.get_u8()
	state.part = buffer.get_u8()
	state.toughness = buffer.get_u8()
	var by: int = buffer.get_u8()
	state.by = -1 if by == Protocol.NONE_BYTE else by
	state.time_ms = buffer.get_u32()
	state.valid = true
	return state

# --- Carga del nivel ---


func _on_traps_loaded(level: Level) -> void:
	_forget()
	_level = level
	for trap: Trap in _traps.get_traps():
		var prop: MechProp = trap as MechProp
		if prop != null:
			_props.append(prop)


func _on_traps_cleared() -> void:
	_forget()


func _forget() -> void:
	_props.clear()
	_level = null
	_marks.clear()
	_last.clear()
	_riders.clear()
	_last_sway_ms.clear()

# --- Host: decidir ---


## (Host) A esa parte de esa pieza le quitan `loss` de aguante (`by`: quien, o -1). Si es un barril,
## se enciende (con `chain`, la mecha corta de las cadenas) o, si ya parpadeaba, puede adelantarse.
func host_damage(prop: MechProp, part: int, loss: int, by: int, chain: bool = false) -> void:
	if not NetManager.is_host() or loss <= 0 or prop == null:
		return
	var now_ms: int = NetManager.now_ms()
	var state: State = State.new()
	state.trap_id = prop.trap_id
	state.part = part
	state.by = by
	var barrel: MechBarrel = prop as MechBarrel
	if barrel != null:
		if barrel.is_exploded():
			return
		var fuse: int = barrel.keg.chain_fuse_ms if chain else barrel.keg.fuse_ms
		var explode_ms: int = (_blast_ms if _blast_ms >= 0 else now_ms) + fuse
		if barrel.is_lit():
			if explode_ms > barrel.get_explode_ms() - RELIGHT_MARGIN_MS:
				return
			# Ya estaba encendido: se adelanta, pero la explosion sigue siendo de quien lo encendio.
			state.by = barrel.last_by
		state.toughness = 0
		state.time_ms = explode_ms
	else:
		if prop.is_part_broken(part):
			return
		state.toughness = maxi(prop.get_toughness(part) - loss, 0)
		state.time_ms = now_ms
		# Un guardian que se queda sin aguante: la hora es la de red a la que se le pasa el mareo.
		var boss: MechBoss = prop as MechBoss
		if boss != null and state.toughness == 0:
			state.time_ms = now_ms + boss.spec.stun_ms
	NetManager.broadcast_event(Protocol.Event.PROP_STATE, encode_state(state))


## (Host) Los guardianes mareados cuya hora de despertar ya paso vuelven enteros (PROP_STATE con el aguante
## entero). Lo llama cada tick de fisica en el host (las pruebas, con la hora que quieran).
func host_wake_bosses(now_ms: int) -> void:
	if not NetManager.is_host():
		return
	for prop: MechProp in _props:
		var boss: MechBoss = prop as MechBoss
		if boss == null or boss.get_toughness(0) > 0 or now_ms < boss.last_change_ms:
			continue
		var state: State = State.new()
		state.trap_id = boss.trap_id
		state.part = 0
		state.toughness = boss.get_max_toughness(0)
		state.time_ms = now_ms
		state.by = -1
		NetManager.broadcast_event(Protocol.Event.PROP_STATE, encode_state(state))


## (Host) Una bala con ese recorrido y ese dano.
func host_notice_bullet(
	line: PackedVector2Array,
	damage: float,
	owner_id: int,
	on_world: bool,
) -> void:
	for prop: MechProp in _props:
		var part: int = prop.find_bullet_part(line, on_world)
		if part == MechProp.NO_PART or prop.is_part_broken(part):
			continue
		host_damage(prop, part, prop.get_bullet_loss(part, damage), owner_id)


## (Host) Una explosion con el centro en `center`, ese radio y ese dano en el centro.
func host_notice_blast(center: Vector2, radius: float, damage: float, owner_id: int) -> void:
	if radius <= 0.0:
		return
	for prop: MechProp in _props:
		for part: int in prop.get_part_count():
			var gap: float = prop.get_blast_gap(part, center)
			if gap > radius:
				continue
			var factor: float = 1.0 - gap / radius
			host_damage(prop, part, prop.get_blast_loss(part, factor, damage), owner_id, true)


## (Host) Cuando alguien cae encima de una plataforma colgada (antes no habia nadie y ahora si), lo
## anuncia con la hora: todos la balancean igual desde ahi (MechHang.SWAY_PART).
func _host_watch_hangs(now_ms: int) -> void:
	for prop: MechProp in _props:
		var hang: MechHang = prop as MechHang
		if hang == null or hang.is_falling():
			continue
		var rider: int = _find_rider(hang.get_surface())
		var was: bool = _riders.get(hang.trap_id, false)
		_riders[hang.trap_id] = rider >= 0
		if rider < 0 or was:
			continue
		if now_ms - _last_sway_ms.get(hang.trap_id, now_ms - SWAY_COOLDOWN_MS) < SWAY_COOLDOWN_MS:
			continue
		_last_sway_ms[hang.trap_id] = now_ms
		var state: State = State.new()
		state.trap_id = hang.trap_id
		state.part = MechHang.SWAY_PART
		state.by = rider
		state.time_ms = now_ms
		NetManager.broadcast_event(Protocol.Event.PROP_STATE, encode_state(state))


## Un jugador que este proceso ve de pie sobre esa superficie (sus stickmen, por su Balance; los
## titeres, en el suelo y con ella bajo la cadera), o -1. Como PillarAuthority.is_someone_on.
func _find_rider(surface: MechSurface) -> int:
	if _spawner == null:
		return -1
	for player_id: int in _spawner.get_spawned_ids():
		var node: Node2D = _spawner.get_player_node(player_id)
		var stickman: Stickman = node as Stickman
		if stickman != null:
			if stickman.get_ground_surface() == surface:
				return player_id
			continue
		var puppet_node: StickmanPuppet = node as StickmanPuppet
		if puppet_node != null and puppet_node.has_flag(RagdollCodec.Flag.GROUNDED) \
				and surface.is_under(puppet_node.get_center()):
			return player_id
	return -1


## Un barril acaba de explotar en este proceso (a la hora que dijo el host).
func _on_barrel_exploded(barrel: MechBarrel) -> void:
	explosion_log.append(
		"%d@%d" % [barrel.trap_id, barrel.get_explode_ms() - MatchState.start_time_ms]
	)
	_play(SfxLibrary.HIT_HEAVY, barrel.get_blast_center().x, BLAST_VOLUME_DB)
	barrel_exploded.emit(barrel.trap_id)
	if not NetManager.is_host():
		return
	var combat: CombatAuthority = get_node_or_null("../../CombatAuthority") as CombatAuthority
	var center: Vector2 = barrel.get_blast_center()
	if combat != null and _level != null and _spawner != null:
		var reached: Array[Explosion.Reach] = Explosion.host_open_hits(
			combat,
			_spawner,
			_level.get_world_2d().direct_space_state,
			barrel.keg.make_shape(),
			BARREL_SOURCE_ID,
			barrel.last_by,
			barrel.trap_id,
			center,
		)
		for reach: Explosion.Reach in reached:
			var tail: String = ""
			if reach.blocked:
				tail = ":blocked"
			elif reach.hit_id == 0:
				tail = ":x"
			blast_log.append(
				"%d>P%d:%d:%d%s"
				% [
					barrel.trap_id,
					reach.player_id,
					roundi(reach.distance),
					reach.damage_tenths,
					tail,
				],
			)
	# Lo demas que reacciona a las explosiones: otros barriles (en cadena), cajas, hielo, cadenas.
	_blast_ms = barrel.get_explode_ms()
	_traps.host_notice_blast(
		center,
		barrel.keg.blast_radius,
		barrel.keg.center_damage,
		barrel.last_by,
	)
	_blast_ms = -1

# --- Todos: lo que llega del host ---


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Event.PROP_STATE:
		return
	var state: State = decode_state(data)
	var prop: MechProp = get_prop(state.trap_id) if state.valid else null
	if prop == null:
		return
	var was_broken: bool = prop.is_part_broken(state.part)
	if not prop.apply_state(state.part, state.toughness, state.time_ms, state.by):
		return
	state_log.append(
		"%d:%d:%d:%d@%d"
		% [
			state.trap_id,
			state.part,
			state.toughness,
			state.by,
			state.time_ms - MatchState.start_time_ms,
		],
	)
	if not (prop is MechBarrel):
		var center_x: float = prop.zone.get_center().x
		if prop.is_part_broken(state.part) and not was_broken:
			_play(SfxLibrary.UI_BACK, center_x, BREAK_VOLUME_DB)
		elif not prop.is_part_broken(state.part):
			_play(SfxLibrary.UI_MOVE, center_x, STRIKE_VOLUME_DB)
	prop_changed.emit(state.trap_id, state.part, state.toughness, state.by)


func _play(sound: StringName, world_x: float, volume_db: float) -> void:
	var sfx: SfxPlayer = get_node_or_null("../../SfxPlayer") as SfxPlayer
	if sfx != null:
		sfx.play(sound, world_x, volume_db)

# --- Quien maneja al que pega: detectar y avisar ---


## Mira el ataque en curso de los stickmen de este proceso contra las piezas. Cada ataque avisa
## como mucho de una parte y una sola vez.
func watch_own_attacks() -> void:
	if _spawner == null:
		return
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var hitbox: Hitbox = stickman.get_hitbox()
		if not hitbox.is_active():
			continue
		var mark: int = (stickman.life_id << 16) | hitbox.attack_seq
		if _marks.get(player_id, -1) == mark:
			continue
		var found: bool = false
		for prop: MechProp in _props:
			for part: int in prop.get_part_count():
				if prop.is_part_broken(part):
					continue
				if not prop.touches_capsule(
					part,
					hitbox.global_position,
					hitbox.direction,
					hitbox.get_reach(),
					hitbox.get_radius(),
				):
					continue
				_marks[player_id] = mark
				var strike: Strike = Strike.new()
				strike.valid = true
				strike.player_id = player_id
				strike.life_id = stickman.life_id
				strike.trap_id = prop.trap_id
				strike.part = part
				strike.attack_id = hitbox.attack_id
				strike.attack_seq = hitbox.attack_seq
				send_strike(strike)
				found = true
				break
			if found:
				break


## Envia un aviso al host. (Los escenarios lo usan tambien para enviar avisos falsos.)
func send_strike(strike: Strike) -> void:
	strikes_sent += 1
	NetManager.send_request(Protocol.Request.PROP_STRIKE, encode_strike(strike))

# --- Host: validar el golpe ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.PROP_STRIKE:
		return
	var strike: Strike = decode_strike(data)
	var now_ms: int = NetManager.now_ms()
	var reason: int = _find_discard_reason(sender, strike, now_ms)
	if reason != NO_DISCARD:
		_discards[reason] += 1
		return
	var attack: AttackData = ContentDB.get_attack(strike.attack_id)
	var accepted: CrateAuthority.Accepted = CrateAuthority.Accepted.new()
	accepted.life_id = strike.life_id
	accepted.attack_seq = strike.attack_seq
	accepted.time_ms = now_ms
	accepted.cooldown_ms = roundi(attack.get_cooldown_seconds() * 1000.0)
	_last[strike.player_id] = accepted
	strikes_accepted += 1
	var prop: MechProp = get_prop(strike.trap_id)
	var loss: int = prop.get_strike_loss(strike.part, attack)
	if loss <= 0:
		strikes_without_effect += 1
		return
	host_damage(prop, strike.part, loss, strike.player_id)


func _find_discard_reason(sender: int, strike: Strike, now_ms: int) -> int:
	if not strike.valid:
		return Discard.MALFORMED
	if MatchState.phase != MatchState.Phase.PLAYING:
		return Discard.PHASE
	if PlayerRegistry.get_owner_peer(strike.player_id) != sender:
		return Discard.NOT_OWNER
	if _spawner == null or _spawner.get_life_id(strike.player_id) != strike.life_id:
		return Discard.LIFE
	var attack: AttackData = ContentDB.get_attack(strike.attack_id)
	if attack == null:
		return Discard.UNKNOWN_ATTACK
	var prop: MechProp = get_prop(strike.trap_id)
	if prop == null or strike.part >= prop.get_part_count():
		return Discard.UNKNOWN_PROP
	if prop.is_part_broken(strike.part):
		return Discard.BROKEN
	var last: CrateAuthority.Accepted = _last.get(strike.player_id)
	if last != null and last.life_id == strike.life_id:
		var ahead: int = (strike.attack_seq - last.attack_seq) & Protocol.MAX_SEQ_16
		if ahead == 0 or ahead >= SEQ_HALF:
			return Discard.DUPLICATE
		if now_ms - last.time_ms < last.cooldown_ms - COOLDOWN_TOLERANCE_MS:
			return Discard.COOLDOWN
	var center: Vector2 = _spawner.get_player_center(strike.player_id)
	if prop.get_blast_gap(strike.part, center) > attack.reach + TrapAuthority.REACH_MARGIN:
		return Discard.DISTANCE
	return NO_DISCARD

# --- Limpieza ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_marks.clear()
		_last.clear()


func _on_session_changed(_what: Variant) -> void:
	_marks.clear()
	_last.clear()
	_discards.fill(0)
	strikes_sent = 0
	strikes_accepted = 0
	strikes_without_effect = 0
	state_log.clear()
	explosion_log.clear()
	blast_log.clear()


## Aviso de que el ataque de un jugador toca una parte de una pieza.
class Strike:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	var trap_id: int = 0
	var part: int = 0
	var attack_id: int = 0
	var attack_seq: int = 0


## Estado de una parte de una pieza, tal como lo difunde el host.
class State:
	var valid: bool = false
	var trap_id: int = 0
	var part: int = 0
	## Aguante absoluto que le queda (0 = rota; en un barril, encendido).
	var toughness: int = 0
	## Quien fue, o -1.
	var by: int = -1
	## Hora de red del cambio (en un barril encendido, a la que explota).
	var time_ms: int = 0
