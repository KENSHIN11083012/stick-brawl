class_name CrateAuthority
extends Node
## Las cajas rompibles (TrapCrate), de punta a punta. Nodo hijo de TrapAuthority, que es quien
## tiene las trampas del nivel. Son las unicas trampas con estado, y el estado es del host:
##
##   - (quien maneja al que pega) en cada tick mira si el ataque en curso de alguno de sus stickmen
##     toca una caja entera y, si la toca, avisa al host (peticion TRAP_STRIKE). Cada ataque avisa
##     como mucho de una caja y una sola vez;
##   - (host) valida el aviso, le quita a la caja tanto aguante como dano hace ese ataque y difunde
##     el aguante ABSOLUTO que le queda (evento TRAP_STATE, numerado). A 0, la caja esta rota;
##   - (todos) aplican el evento: la caja tiembla o se rompe (deja de ser solida), y se apunta en
##     `state_log`.
##
## Lo que el host comprueba de un aviso, en este orden (al primer fallo lo descarta en silencio y
## cuenta el motivo, Discard): mensaje bien formado, partida en PLAYING, que el jugador sea de quien
## envia, que hable de su vida actual, que el ataque exista, que la trampa sea una caja, que no este
## ya rota, que ese ataque no haya contado ya (o sea anterior al ultimo que conto), el cooldown del
## ataque anterior y que el host vea al jugador cerca de la caja.
##
## Las cajas no hacen dano. Una caja rota sigue rota hasta que se carga el nivel otra vez (la ronda
## siguiente): cada proceso crea las suyas enteras al cargar, sin mensajes. Nadie entra a mitad de
## partida, asi que no hace falta enviar el estado a quien llega.

## Motivos por los que el host descarta un aviso de golpe a una caja, en el orden en que se miran.
enum Discard {
	## Bytes que no son un aviso de golpe a una caja.
	MALFORMED,
	## La partida no esta en PLAYING.
	PHASE,
	## El jugador no es de quien envia el aviso.
	NOT_OWNER,
	## El jugador no esta en juego o esta en otra vida.
	LIFE,
	## Id de ataque que no existe.
	UNKNOWN_ATTACK,
	## Esa trampa no existe en el nivel cargado, o no es una caja.
	UNKNOWN_TRAP,
	## La caja ya esta rota.
	BROKEN,
	## Ese ataque de ese jugador ya conto, o su numero es anterior al ultimo que conto.
	DUPLICATE,
	## Ataque nuevo antes de que pase el cooldown del anterior.
	COOLDOWN,
	## El host ve al jugador demasiado lejos de la caja.
	DISTANCE,
}

## Cambio el aguante de una caja (0 = rota). En todos los procesos.
signal crate_changed(trap_id: int, toughness: int, player_id: int)
## (Host) Se descarto un aviso de golpe a una caja.
signal strike_discarded(reason: Discard)

const DISCARD_NAMES: PackedStringArray = [
	"MALFORMED",
	"PHASE",
	"NOT_OWNER",
	"LIFE",
	"UNKNOWN_ATTACK",
	"UNKNOWN_TRAP",
	"BROKEN",
	"DUPLICATE",
	"COOLDOWN",
	"DISTANCE",
]
const NO_DISCARD: int = -1
## Bytes del aviso (peticion TRAP_STRIKE) y del estado (evento TRAP_STATE).
const STRIKE_BYTES: int = 6
const STATE_BYTES: int = 3
## Lo que se perdona al cooldown del ataque: el host mide con la hora a la que le llegan los
## avisos. El mismo margen que en los golpes (CombatAuthority.COOLDOWN_TOLERANCE_MS).
const COOLDOWN_TOLERANCE_MS: int = 100
## Un numero de ataque esta "por delante" de otro si le saca menos de media vuelta.
const SEQ_HALF: int = 0x8000
const STRIKE_VOLUME_DB: float = -3.0
const BREAK_VOLUME_DB: float = 0.0

## Avisos enviados por este proceso.
var strikes_sent: int = 0
## (Host) Avisos aceptados.
var strikes_accepted: int = 0
## Cambios de aguante que han llegado a este proceso, en orden: "trampa:aguante:jugador".
var state_log: PackedStringArray = PackedStringArray()

var _traps: TrapAuthority = null
var _spawner: SpawnManager = null
var _discards: PackedInt32Array = PackedInt32Array()
## Ultimo ataque de cada jugador de este proceso que ya aviso de una caja: (vida << 16) | numero.
var _marks: Dictionary[int, int] = { }
## (Host) Ultimo aviso aceptado de cada jugador.
var _last: Dictionary[int, Accepted] = { }


## Crea el nodo. `traps`: quien tiene las trampas del nivel; `spawn_manager`: los jugadores.
static func create(traps: TrapAuthority, spawn_manager: SpawnManager) -> CrateAuthority:
	var authority: CrateAuthority = CrateAuthority.new()
	authority.name = "CrateAuthority"
	authority._traps = traps
	authority._spawner = spawn_manager
	return authority


func _ready() -> void:
	_discards.resize(Discard.size())
	NetManager.request_received.connect(_on_request)
	NetManager.event_received.connect(_on_event)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)


func _physics_process(_delta: float) -> void:
	if MatchState.phase == MatchState.Phase.PLAYING:
		watch_own_attacks()

# --- Consultas ---


## Caja con ese numero de trampa en el nivel cargado, o null si no existe o no es una caja.
func get_crate(trap_id: int) -> TrapCrate:
	return _traps.get_trap(trap_id) as TrapCrate if _traps != null else null


## Las cajas del nivel cargado, en orden de trampa.
func get_crates() -> Array[TrapCrate]:
	var crates: Array[TrapCrate] = []
	if _traps == null:
		return crates
	for trap: Trap in _traps.get_traps():
		var crate: TrapCrate = trap as TrapCrate
		if crate != null:
			crates.append(crate)
	return crates


## Como estan las cajas, en texto: "1:20 2:20 3:0" (trampa:aguante). Igual en todos los procesos.
func describe() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for crate: TrapCrate in get_crates():
		parts.append("%d:%d" % [crate.trap_id, crate.toughness])
	return " ".join(parts)


## (Host) Avisos descartados por ese motivo en esta sesion.
func get_discard_count(reason: Discard) -> int:
	return _discards[reason]


## (Host) Los descartes en texto, solo los motivos con alguno: "BROKEN:1 DISTANCE:2".
func describe_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in _discards.size():
		if _discards[reason] > 0:
			parts.append("%s:%d" % [DISCARD_NAMES[reason], _discards[reason]])
	return " ".join(parts)

# --- Los mensajes ---


## Aviso de que el ataque de un jugador propio toca una caja, 6 bytes: jugador (u8), su vida (u8),
## numero de la trampa (u8), id del ataque (u8) y numero de ataque (u16).
static func encode_strike(strike: Strike) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(strike.player_id & 0xFF)
	buffer.put_u8(strike.life_id & 0xFF)
	buffer.put_u8(strike.trap_id & 0xFF)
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
	strike.attack_id = buffer.get_u8()
	strike.attack_seq = buffer.get_u16()
	strike.valid = strike.trap_id > 0 and strike.attack_seq > 0
	return strike


## Estado de una caja, 3 bytes: numero de la trampa (u8), aguante ABSOLUTO que le queda (u8; 0 =
## rota) y quien le dio el golpe (u8; NONE_BYTE = nadie).
static func encode_state(trap_id: int, toughness: int, player_id: int) -> PackedByteArray:
	return PackedByteArray(
		[
			trap_id & 0xFF,
			clampi(toughness, 0, TrapCrate.MAX_TOUGHNESS),
			Protocol.NONE_BYTE if player_id < 0 else player_id & 0xFF,
		]
	)


## Datos malformados (tamano, trampa 0, aguante imposible, jugador imposible) -> valid = false.
static func decode_state(data: PackedByteArray) -> State:
	var state: State = State.new()
	if data.size() != STATE_BYTES or data[0] == 0 or data[1] > TrapCrate.MAX_TOUGHNESS:
		return state
	if data[2] >= Protocol.MAX_PLAYERS and data[2] != Protocol.NONE_BYTE:
		return state
	state.valid = true
	state.trap_id = data[0]
	state.toughness = data[1]
	state.player_id = -1 if data[2] == Protocol.NONE_BYTE else data[2]
	return state

# --- Quien maneja al que pega: detectar y avisar ---


## Mira el ataque en curso de los stickmen de este proceso contra las cajas enteras. Cada ataque
## avisa como mucho de una caja y una sola vez, aunque el golpe siga dentro de ella varios ticks.
func watch_own_attacks() -> void:
	var crates: Array[TrapCrate] = get_crates()
	if crates.is_empty() or _spawner == null:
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
		for crate: TrapCrate in crates:
			if crate.touches_capsule(
				hitbox.global_position,
				hitbox.direction,
				hitbox.get_reach(),
				hitbox.get_radius(),
			):
				_marks[player_id] = mark
				var strike: Strike = Strike.new()
				strike.valid = true
				strike.player_id = player_id
				strike.life_id = stickman.life_id
				strike.trap_id = crate.trap_id
				strike.attack_id = hitbox.attack_id
				strike.attack_seq = hitbox.attack_seq
				send_strike(strike)
				break


## Envia un aviso al host. (Los escenarios lo usan tambien para enviar avisos falsos.)
func send_strike(strike: Strike) -> void:
	strikes_sent += 1
	NetManager.send_request(Protocol.Request.TRAP_STRIKE, encode_strike(strike))

# --- Host: validar y difundir ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.TRAP_STRIKE:
		return
	var strike: Strike = decode_strike(data)
	var now_ms: int = NetManager.now_ms()
	var reason: int = _find_discard_reason(sender, strike, now_ms)
	if reason != NO_DISCARD:
		_discards[reason] += 1
		strike_discarded.emit(reason as Discard)
		return
	var attack: AttackData = ContentDB.get_attack(strike.attack_id)
	var accepted: Accepted = Accepted.new()
	accepted.life_id = strike.life_id
	accepted.attack_seq = strike.attack_seq
	accepted.time_ms = now_ms
	accepted.cooldown_ms = roundi(attack.get_cooldown_seconds() * 1000.0)
	_last[strike.player_id] = accepted
	strikes_accepted += 1
	var crate: TrapCrate = get_crate(strike.trap_id)
	NetManager.broadcast_event(
		Protocol.Event.TRAP_STATE,
		encode_state(strike.trap_id, crate.get_toughness_after(attack.damage), strike.player_id),
	)


## Por que no vale este aviso (Discard), o NO_DISCARD si vale. No cambia nada.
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
	var crate: TrapCrate = get_crate(strike.trap_id)
	if crate == null:
		return Discard.UNKNOWN_TRAP
	if crate.is_broken():
		return Discard.BROKEN
	var last: Accepted = _last.get(strike.player_id)
	if last != null and last.life_id == strike.life_id:
		var ahead: int = (strike.attack_seq - last.attack_seq) & Protocol.MAX_SEQ_16
		if ahead == 0 or ahead >= SEQ_HALF:
			return Discard.DUPLICATE
		if now_ms - last.time_ms < last.cooldown_ms - COOLDOWN_TOLERANCE_MS:
			return Discard.COOLDOWN
	var center: Vector2 = _spawner.get_player_center(strike.player_id)
	if Level.get_point_gap(center, crate.zone) > attack.reach + TrapAuthority.REACH_MARGIN:
		return Discard.DISTANCE
	return NO_DISCARD

# --- Todos: lo que llega del host ---


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Event.TRAP_STATE:
		return
	var state: State = decode_state(data)
	var crate: TrapCrate = get_crate(state.trap_id) if state.valid else null
	if crate == null:
		return
	if not crate.set_toughness(state.toughness):
		return
	state_log.append("%d:%d:%d" % [state.trap_id, state.toughness, state.player_id])
	_play_feedback(crate)
	crate_changed.emit(state.trap_id, state.toughness, state.player_id)


## Lo que se oye: un golpe de madera al recibir un golpe (SfxTraps.CRATE_HIT) y la rotura con
## astillas al romperse (SfxTraps.CRATE_BREAK). No se usan los sonidos ni las chispas de golpe, ni el
## polvo: esos son solo de los golpes a jugadores, los saltos y los aterrizajes (y hay pruebas que
## los cuentan).
## Lo que se ve lo pone la propia caja: tiembla, se agrieta y, rota, deja unos restos.
func _play_feedback(crate: TrapCrate) -> void:
	var sfx: SfxPlayer = get_node_or_null("../../SfxPlayer") as SfxPlayer
	if sfx == null:
		return
	var center_x: float = crate.zone.get_center().x
	if crate.is_broken():
		sfx.play(SfxTraps.CRATE_BREAK, center_x, BREAK_VOLUME_DB)
	else:
		sfx.play(SfxTraps.CRATE_HIT, center_x, STRIKE_VOLUME_DB)

# --- Limpieza ---


## Al cargar una ronda y al volver al lobby los avisos apuntados ya no son de nadie. (Las cajas
## las pone enteras la carga del nivel.)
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
	state_log.clear()


## Aviso de que el ataque de un jugador toca una caja.
class Strike:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	var trap_id: int = 0
	var attack_id: int = 0
	## Numero de ataque del jugador (1-65535).
	var attack_seq: int = 0


## Estado de una caja, tal como lo difunde el host.
class State:
	var valid: bool = false
	var trap_id: int = 0
	## Aguante absoluto que le queda (0 = rota).
	var toughness: int = 0
	## Quien le dio el golpe, o -1.
	var player_id: int = -1


## (Host) Lo que se recuerda del ultimo aviso aceptado de un jugador.
class Accepted:
	var life_id: int = 0
	var attack_seq: int = 0
	## Hora de red a la que llego.
	var time_ms: int = 0
	## Cooldown del ataque con el que se dio (ms).
	var cooldown_ms: int = 0
