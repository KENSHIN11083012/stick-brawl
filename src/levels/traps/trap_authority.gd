class_name TrapAuthority
extends Node
## Las trampas de los niveles, de punta a punta. Nodo `Main/TrapAuthority`, que Main crea al
## arrancar; en cada proceso hace lo que le toca y en partida local, todo:
##
##   - al cargarse un nivel crea sus trampas (Trap), una por cada HazardAnchor y en su orden, y las
##     cuelga del nivel: se van con el;
##   - (quien simula a la victima) en cada tick mira si alguno de sus stickmen toca una trampa
##     activa y, si la toca, le aplica YA el lanzamiento (CombatAuthority.predict_trap_hit; el
##     escudo se decide ahi) y avisa al host (peticion TRAP_HIT). Despues no vuelve a avisar de esa
##     trampa para ese jugador hasta que pasa su cooldown;
##   - (host) valida el aviso y, si vale, abre un golpe sin atacante en CombatAuthority
##     (host_open_trap_hit) con los numeros de la trampa. Desde ahi es un golpe como cualquier otro:
##     evento HIT, respuesta del dueno de la victima (que, como ya lo aplico, solo confirma lo que
##     hizo) y HIT_COMMIT con el % absoluto. No hay evento propio de las trampas;
##   - (todos) apunta en `hit_log` los golpes de trampa que el host acepto.
##
## Los sonidos de lo que cambia con el reloj (un laser que se enciende, unas paredes que se cierran, una
## plataforma que va a irse, un pendulo que pasa cerca) los pone TrapSfx, otro hijo de este nodo; los de
## los golpes a jugadores, HitFeel.
##
## Las cajas rompibles (TrapCrate) no hacen dano y tienen estado: las lleva CrateAuthority, un hijo
## de este nodo (get_crates). Los pilares que se hunden (MechPillar) tambien tienen estado, que
## decide el host: los lleva PillarAuthority, otro hijo (get_pillars). Las cajas fisicas
## (MechBoxes) las simula el host y las lleva BoxAuthority, otro hijo (get_boxes). Las piezas con
## estado que reaccionan a golpes, balas y explosiones (MechProp: barriles, hielo, cadenas) las lleva PropAuthority,
## otro hijo (get_props).
##
## Las explosiones y las balas avisan aqui (host_notice_blast, host_notice_bullet) y este nodo se lo
## pasa a las piezas que reaccionan a ellas.
##
## Donde esta cada trampa y si esta activa es funcion pura de la hora de la ronda (Trap): no viaja
## nada. El host comprueba el aviso contra SU cuenta de esa misma funcion.
##
## Lo que el host comprueba de un aviso, en este orden (al primer fallo lo descarta en silencio y
## cuenta el motivo, Discard): mensaje bien formado, partida en PLAYING, que el jugador sea de quien
## envia, que hable de su vida actual, que la trampa exista en el nivel cargado y haga dano, que a la
## hora del aviso estuviera activa, el cooldown de esa trampa para ese jugador, que no sea
## invencible y que el host lo vea cerca de la trampa.
##
## La hora del aviso la dice el dueno (asi el cooldown se mide entre dos toques del mismo reloj y no
## depende de lo que tarde cada mensaje); el host solo la acota a su propia hora, como en las
## habilidades (MAX_AGE_MS, MAX_FUTURE_MS).

## Motivos por los que el host descarta un aviso de trampa, en el orden en que se comprueban.
enum Discard {
	## Bytes que no son un aviso de trampa.
	MALFORMED,
	## La partida no esta en PLAYING.
	PHASE,
	## El jugador no es de quien envia el aviso.
	NOT_OWNER,
	## El jugador no esta en juego o esta en otra vida.
	LIFE,
	## Esa trampa no existe en el nivel cargado, o no hace dano.
	UNKNOWN_TRAP,
	## A la hora del aviso la trampa estaba apagada.
	INACTIVE,
	## Aun no ha pasado el cooldown de esa trampa para ese jugador.
	COOLDOWN,
	## El jugador es invencible ahora.
	INVINCIBLE,
	## El host ve al jugador demasiado lejos de la trampa.
	DISTANCE,
}

## (Host) Una trampa mortal (Trap.is_lethal) mato a un jugador: el host decidio su KO.
signal trap_ko(trap_id: int, player_id: int)
## El host acepto un golpe de trampa. En todos los procesos.
signal trap_hit(trap_id: int, hit: Protocol.HitEvent)
## Salio de este proceso un aviso de trampa. `touch.time_ms` es su hora de red: la misma con la que
## este proceso cuenta el cooldown y la que el host acota y apunta.
signal touch_sent(touch: Touch)
## (Host) Se descarto un aviso de trampa.
signal touch_discarded(reason: Discard)
## Ya estan creadas (y colgadas del nivel) las trampas del nivel `level`, en todos los procesos.
signal traps_loaded(level: Level)
## Se olvidaron las trampas (se quito el nivel).
signal traps_cleared

const DISCARD_NAMES: PackedStringArray = [
	"MALFORMED",
	"PHASE",
	"NOT_OWNER",
	"LIFE",
	"UNKNOWN_TRAP",
	"INACTIVE",
	"COOLDOWN",
	"INVINCIBLE",
	"DISTANCE",
]
const NO_DISCARD: int = -1
## Ids de los golpes de las trampas (AttackData.id): del 40 en adelante. No estan en ContentDB a
## proposito: nadie puede pedir un golpe (peticion HIT) con el ataque de una trampa.
const ATTACK_SPIKES: int = 40
const ATTACK_LAVA: int = 41
const ATTACK_SAW: int = 42
const ATTACK_LASER: int = 43
const ATTACK_CRUSHER: int = 44
const ATTACK_SWEEP_LASER: int = 45
const ATTACK_PENDULUM: int = 46
const ATTACK_BOSS_DOORKEEPER: int = 47
const ATTACK_BOSS_ARMOUR: int = 48
const ATTACK_BOSS_JESTER: int = 49
const ATTACK_BOSS_THRONE: int = 50
## Numeros del golpe de cada tipo de trampa (HazardAnchor.Kind). Un tipo que no esta aqui no hace
## dano.
const ATTACKS: Dictionary[int, AttackData] = {
	HazardAnchor.Kind.SPIKES: preload("res://data/traps/spikes.tres"),
	HazardAnchor.Kind.LAVA: preload("res://data/traps/lava.tres"),
	HazardAnchor.Kind.SAW: preload("res://data/traps/saw.tres"),
	HazardAnchor.Kind.LASER: preload("res://data/traps/laser.tres"),
	HazardAnchor.Kind.CRUSHER: preload("res://data/traps/crusher.tres"),
	HazardAnchor.Kind.SWEEP_LASER: preload("res://data/traps/sweep_laser.tres"),
	HazardAnchor.Kind.PENDULUM: preload("res://data/traps/pendulum.tres"),
	HazardAnchor.Kind.BOSS_DOORKEEPER: preload("res://data/traps/boss_doorkeeper.tres"),
	HazardAnchor.Kind.BOSS_ARMOUR: preload("res://data/traps/boss_armour.tres"),
	HazardAnchor.Kind.BOSS_JESTER: preload("res://data/traps/boss_jester.tres"),
	HazardAnchor.Kind.BOSS_THRONE: preload("res://data/traps/boss_throne.tres"),
}
## Bytes del aviso (peticion TRAP_HIT).
const TOUCH_BYTES: int = 16
const TOUCH_FLAG_LEFT: int = 1
const MAX_TRAP_ID: int = 255
## Lo mas vieja y lo mas adelantada que puede ser la hora de un aviso respecto a la del host (ms),
## y lo que se perdona al cooldown. Los mismos numeros que en las habilidades (AbilityLedger).
const MAX_AGE_MS: int = 400
const MAX_FUTURE_MS: int = 100
const COOLDOWN_TOLERANCE_MS: int = 50
## Holgura al comparar con lo que ve el host (px): los titeres van con retraso. La misma que la de
## los golpes (CombatAuthority.REACH_MARGIN).
const REACH_MARGIN: float = 250.0
## Lo que se perdona al "estaba activa": el reloj de un cliente no es exactamente el del host.
const ACTIVE_TOLERANCE_MS: int = 100
## Lo que espera quien simula a un jugador, despues de acabarse su invencibilidad, antes de avisar de
## que toca una trampa (ms): el margen por si el reloj del host va algo por detras del suyo.
const INVINCIBLE_GUARD_MS: int = 50

## Avisos enviados por este proceso.
var touches_sent: int = 0
## (Host) Avisos aceptados, y cuantos de ellos no abrieron golpe (CombatAuthority no lo quiso).
var touches_accepted: int = 0
var hits_refused: int = 0
## (Host) KO decididos por trampas mortales: "trampa>jugador:vida".
var ko_log: PackedStringArray = PackedStringArray()
## Golpes de trampa aceptados por el host que han llegado a este proceso, en orden:
## "trampa>jugador:vida:decimas de dano".
var hit_log: PackedStringArray = PackedStringArray()

var _spawner: SpawnManager = null
var _loader: LevelLoader = null
var _combat: CombatAuthority = null
var _referee: MatchReferee = null
var _traps: Array[Trap] = []
var _discards: PackedInt32Array = PackedInt32Array()
var _crates: CrateAuthority = null
var _pillars: PillarAuthority = null
var _boxes: BoxAuthority = null
var _props: PropAuthority = null
## Hora de red del ultimo aviso enviado por este proceso: clave (jugador, vida, trampa).
var _sent_at: Dictionary[int, int] = { }
## (Host) Hora de red del ultimo aviso aceptado: misma clave.
var _accepted_at: Dictionary[int, int] = { }


## Crea el nodo. `spawn_manager`: de donde salen los jugadores; `level_loader`: el nivel.
static func create(spawn_manager: SpawnManager, level_loader: LevelLoader) -> TrapAuthority:
	var authority: TrapAuthority = TrapAuthority.new()
	authority.name = "TrapAuthority"
	authority._spawner = spawn_manager
	authority._loader = level_loader
	return authority


## Trampa (aun sin colocar) de ese tipo. Los tipos sin clase propia son la zona fija de Trap.
static func make_trap(kind: int) -> Trap:
	match kind:
		HazardAnchor.Kind.LAVA:
			return TrapLava.new()
		HazardAnchor.Kind.SAW:
			return TrapSaw.new()
		HazardAnchor.Kind.LASER:
			return TrapLaser.new()
		HazardAnchor.Kind.CRATES:
			return TrapCrate.new()
		HazardAnchor.Kind.PLATFORM:
			return MechPlatform.new()
		HazardAnchor.Kind.CONVEYOR:
			return MechConveyor.new()
		HazardAnchor.Kind.GHOST:
			return MechGhost.new()
		HazardAnchor.Kind.CRUSHER:
			return MechCrusher.new()
		HazardAnchor.Kind.PILLAR:
			return MechPillar.new()
		HazardAnchor.Kind.SWEEP_LASER:
			return MechSweepLaser.new()
		HazardAnchor.Kind.PENDULUM:
			return MechPendulum.new()
		HazardAnchor.Kind.BOXES:
			return MechBoxes.new()
		HazardAnchor.Kind.BARREL:
			return MechBarrel.new()
		HazardAnchor.Kind.ICE:
			return MechIce.new()
		HazardAnchor.Kind.CHAIN:
			return MechChain.new()
		HazardAnchor.Kind.CHAIN_PLATFORM:
			return MechHang.new()
		HazardAnchor.Kind.BOSS_DOORKEEPER:
			return BossDoorkeeper.new()
		HazardAnchor.Kind.BOSS_ARMOUR:
			return BossArmour.new()
		HazardAnchor.Kind.BOSS_JESTER:
			return BossJester.new()
		HazardAnchor.Kind.BOSS_THRONE:
			return BossThrone.new()
	return Trap.new()


## Las trampas de un nivel, una por HazardAnchor y en su orden, ya preparadas pero sin meter en el
## arbol. Vale sin Main (para las pruebas de validez de niveles).
static func build_traps(level: Level) -> Array[Trap]:
	var traps: Array[Trap] = []
	for anchor: HazardAnchor in level.get_hazard_anchors():
		if traps.size() >= MAX_TRAP_ID:
			break
		var trap: Trap = make_trap(anchor.kind)
		var attack: AttackData = ATTACKS.get(anchor.kind) as AttackData
		trap.setup(traps.size() + 1, anchor.kind, anchor.get_rect(), attack)
		trap.configure(anchor.params)
		traps.append(trap)
	return traps


## Problemas de los numeros de las trampas (ids fuera de sitio o repetidos, datos sin sentido).
static func validate_attacks() -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var seen: Dictionary[int, bool] = { }
	for kind: int in ATTACKS:
		var attack: AttackData = ATTACKS[kind]
		var label: String = "trampa '%s'" % HazardAnchor.get_name_of(kind)
		if attack == null:
			problems.append("%s: su recurso no se pudo cargar" % label)
			continue
		for problem: String in attack.validate():
			problems.append("%s: %s" % [label, problem])
		if attack.id < ATTACK_SPIKES:
			problems.append("%s: id %d por debajo de %d" % [label, attack.id, ATTACK_SPIKES])
		if seen.has(attack.id) or ContentDB.has_attack(attack.id):
			problems.append("%s: id %d repetido" % [label, attack.id])
		seen[attack.id] = true
		# Un golpe de trampa siempre lanza: con KB de flinch la victima se quedaria dentro.
		if Knockback.is_flinch(attack.compute_knockback(attack.damage)):
			problems.append("%s: al 0 %% no lanza (KB por debajo del flinch)" % label)
	return problems


func _ready() -> void:
	_discards.resize(Discard.size())
	for problem: String in validate_attacks():
		push_error("TrapAuthority: %s" % problem)
	_combat = get_node_or_null("../CombatAuthority") as CombatAuthority
	_referee = get_node_or_null("../MatchReferee") as MatchReferee
	if _combat != null:
		_combat.hit_confirmed.connect(_on_hit_confirmed)
	if _loader != null:
		_loader.level_loaded.connect(_on_level_loaded)
		_loader.level_unloaded.connect(_on_level_unloaded)
	NetManager.request_received.connect(_on_request)
	NetManager.session_started.connect(_on_session_changed)
	NetManager.session_ended.connect(_on_session_changed)
	MatchState.phase_changed.connect(_on_phase_changed)
	_crates = CrateAuthority.create(self, _spawner)
	add_child(_crates)
	_pillars = PillarAuthority.create(self, _spawner)
	add_child(_pillars)
	add_child(TrapSfx.create(self, _spawner))
	_boxes = BoxAuthority.create(self, _spawner)
	add_child(_boxes)
	_props = PropAuthority.create(self, _spawner)
	add_child(_props)


func _physics_process(_delta: float) -> void:
	if _traps.is_empty() or MatchState.phase != MatchState.Phase.PLAYING:
		return
	_watch_own_players(NetManager.now_ms())

# --- Consultas ---


## Las trampas del nivel cargado, en orden (la primera es la 1).
func get_traps() -> Array[Trap]:
	return _traps


## Trampa con ese numero en el nivel cargado, o null.
func get_trap(trap_id: int) -> Trap:
	if trap_id < 1 or trap_id > _traps.size():
		return null
	return _traps[trap_id - 1]


## Las cajas rompibles: avisos de golpe, validacion del host y su estado.
func get_crates() -> CrateAuthority:
	return _crates


## Los pilares que se hunden: lo que decide el host y su estado.
func get_pillars() -> PillarAuthority:
	return _pillars


## Las cajas fisicas: la simulacion del host, su estado y los golpes que reciben.
func get_boxes() -> BoxAuthority:
	return _boxes


## Las piezas con estado (barriles...): lo que decide el host y su estado.
func get_props() -> PropAuthority:
	return _props


## El nivel cargado, o null.
func get_level() -> Level:
	return _loader.get_level() if _loader != null else null


## (Host) Una explosion con el centro en `center`, ese radio y ese dano en el centro (puntos de %).
## `owner_id`: quien la causo, o -1. Lo avisan las explosiones de los proyectiles (y las de las
## piezas que explotan); aqui se pasa a las piezas que reaccionan.
func host_notice_blast(center: Vector2, radius: float, damage: float, owner_id: int) -> void:
	if not NetManager.is_host():
		return
	_boxes.host_notice_blast(center, radius)
	_props.host_notice_blast(center, radius, damage, owner_id)


## (Host) Una bala aceptada con ese dano: su recorrido (`line`: de donde sale a donde acaba, con los
## rebotes) y si acaba en el mundo (`on_world`; si no, en un jugador o en el aire). `owner_id`: quien
## disparo.
func host_notice_bullet(
	line: PackedVector2Array,
	damage: float,
	owner_id: int,
	on_world: bool,
) -> void:
	if not NetManager.is_host() or line.size() < 2:
		return
	if on_world:
		_boxes.host_notice_bullet(line[line.size() - 2], line[line.size() - 1], damage)
	_props.host_notice_bullet(line, damage, owner_id, on_world)


## Verdadero si ese id de ataque es el del golpe de alguna trampa.
static func is_trap_attack(attack_id: int) -> bool:
	for kind: int in ATTACKS:
		if ATTACKS[kind] != null and ATTACKS[kind].id == attack_id:
			return true
	return false


## (Host) Avisos descartados por ese motivo en esta sesion.
func get_discard_count(reason: Discard) -> int:
	return _discards[reason]


func get_total_discards() -> int:
	var total: int = 0
	for count: int in _discards:
		total += count
	return total


## (Host) Los descartes en texto, solo los motivos con alguno: "COOLDOWN:1 DISTANCE:2".
func describe_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in _discards.size():
		if _discards[reason] > 0:
			parts.append("%s:%d" % [DISCARD_NAMES[reason], _discards[reason]])
	return " ".join(parts)

# --- El aviso (peticion TRAP_HIT) ---


## Aviso de que un jugador propio toca una trampa, 16 bytes: jugador (u8), su vida (u8), numero de
## la trampa (u8), marcas (u8: b0 = sale lanzado hacia la izquierda), hora de red del toque (u32,
## ms) y de donde le viene el golpe (f32 x, f32 y).
static func encode_touch(touch: Touch) -> PackedByteArray:
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.put_u8(touch.player_id & 0xFF)
	buffer.put_u8(touch.life_id & 0xFF)
	buffer.put_u8(touch.trap_id & 0xFF)
	buffer.put_u8(TOUCH_FLAG_LEFT if touch.side < 0 else 0)
	buffer.put_u32(touch.time_ms & 0xFFFFFFFF)
	buffer.put_float(touch.source.x)
	buffer.put_float(touch.source.y)
	return buffer.data_array


## Datos malformados (tamano, jugador imposible, trampa 0, marca desconocida, punto no finito) ->
## valid = false.
static func decode_touch(data: PackedByteArray) -> Touch:
	var touch: Touch = Touch.new()
	if data.size() != TOUCH_BYTES or data[0] >= Protocol.MAX_PLAYERS or data[3] > TOUCH_FLAG_LEFT:
		return touch
	var buffer: StreamPeerBuffer = StreamPeerBuffer.new()
	buffer.data_array = data
	touch.player_id = buffer.get_u8()
	touch.life_id = buffer.get_u8()
	touch.trap_id = buffer.get_u8()
	touch.side = -1 if buffer.get_u8() == TOUCH_FLAG_LEFT else 1
	touch.time_ms = buffer.get_u32()
	touch.source = Vector2(buffer.get_float(), buffer.get_float())
	touch.valid = touch.trap_id > 0 and touch.source.is_finite()
	return touch


## Hora que el host da por buena para un aviso que dice ser de `claimed_ms`, a su hora `now_ms`.
static func clamp_time(claimed_ms: int, now_ms: int) -> int:
	return clampi(claimed_ms, maxi(now_ms - MAX_AGE_MS, 0), now_ms + MAX_FUTURE_MS)


static func make_key(player_id: int, life_id: int, trap_id: int) -> int:
	return (player_id << 16) | ((life_id & 0xFF) << 8) | (trap_id & 0xFF)

# --- Quien simula a la victima: detectar y avisar ---


## Mira los stickmen de este proceso contra las trampas, a la hora de red `now_ms`.
func _watch_own_players(now_ms: int) -> void:
	var elapsed_ms: int = now_ms - MatchState.start_time_ms
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id) if _spawner != null else null
		# A un invencible el host no le haria nada: todos lo saben (MatchState), no se avisa. Ni
		# justo despues: si el reloj del host fuera unos ms por detras lo descartaria, y este proceso
		# no volveria a avisar hasta pasado el cooldown.
		if stickman == null or MatchState.is_invincible(player_id, now_ms - INVINCIBLE_GUARD_MS):
			continue
		var pose: PackedFloat32Array = stickman.get_pose()
		for trap: Trap in _traps:
			if not trap.hurts():
				continue
			var key: int = make_key(player_id, stickman.life_id, trap.trap_id)
			if _sent_at.has(key) and now_ms - _sent_at[key] < trap.get_cooldown_ms():
				continue
			var source: Vector2 = trap.find_touch(pose, elapsed_ms)
			if source == Trap.NO_TOUCH:
				continue
			_sent_at[key] = now_ms
			var touch: Touch = Touch.new()
			touch.valid = true
			touch.player_id = player_id
			touch.life_id = stickman.life_id
			touch.trap_id = trap.trap_id
			touch.side = trap.get_push_side(stickman.get_center(), elapsed_ms)
			touch.time_ms = now_ms
			touch.source = source
			# El lanzamiento no espera al host: se aplica ya y el golpe del host solo lo confirma
			# (CombatAuthority.predict_trap_hit). Antes de enviar: en el host el golpe llega dentro.
			# Una trampa mortal no lanza: el host decide el KO y el jugador desaparece.
			if _combat != null and not trap.is_lethal_at(elapsed_ms):
				_combat.predict_trap_hit(
					player_id,
					touch.life_id,
					trap.attack,
					trap.trap_id,
					touch.side,
					source,
					trap.get_max_hitstun_ticks(),
					now_ms,
				)
			send_touch(touch)


## Envia un aviso al host. (Los escenarios lo usan tambien para enviar avisos falsos, que no se
## predicen: por aqui no se aplica nada.)
func send_touch(touch: Touch) -> void:
	touches_sent += 1
	touch_sent.emit(touch)
	NetManager.send_request(Protocol.Request.TRAP_HIT, encode_touch(touch))

# --- Host: validar y abrir el golpe ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Request.TRAP_HIT:
		return
	var touch: Touch = decode_touch(data)
	var now_ms: int = NetManager.now_ms()
	var reason: int = _find_discard_reason(sender, touch, now_ms)
	if reason != NO_DISCARD:
		_discards[reason] += 1
		touch_discarded.emit(reason as Discard)
		return
	var trap: Trap = get_trap(touch.trap_id)
	var touch_ms: int = clamp_time(touch.time_ms, now_ms)
	_accepted_at[make_key(touch.player_id, touch.life_id, touch.trap_id)] = touch_ms
	touches_accepted += 1
	# Mortal o no, a la hora del toque (un guardian solo mata con su ataque nuevo en la fase 3).
	if trap.is_lethal_at(touch_ms - MatchState.start_time_ms):
		_host_lethal(trap, touch)
		return
	var hit_id: int = _combat.host_open_trap_hit(
		touch.player_id,
		touch.life_id,
		trap.attack,
		trap.trap_id,
		touch.side,
		touch.source,
		trap.get_max_hitstun_ticks(),
	)
	if hit_id == 0:
		hits_refused += 1


## (Host) Una trampa mortal: el jugador pierde la vida ahi mismo (MatchReferee decide el KO; se
## acredita a quien le pego hace poco, como cualquier KO). El escudo no salva.
func _host_lethal(trap: Trap, touch: Touch) -> void:
	if _referee == null or not _referee.host_trap_ko(touch.player_id, touch.life_id, touch.source):
		hits_refused += 1
		return
	ko_log.append("%d>%d:%d" % [trap.trap_id, touch.player_id, touch.life_id])
	trap_ko.emit(trap.trap_id, touch.player_id)


## Por que no vale este aviso (Discard), o NO_DISCARD si vale. No cambia nada.
func _find_discard_reason(sender: int, touch: Touch, now_ms: int) -> int:
	if not touch.valid:
		return Discard.MALFORMED
	if MatchState.phase != MatchState.Phase.PLAYING:
		return Discard.PHASE
	if PlayerRegistry.get_owner_peer(touch.player_id) != sender:
		return Discard.NOT_OWNER
	if _spawner == null or _spawner.get_life_id(touch.player_id) != touch.life_id:
		return Discard.LIFE
	var trap: Trap = get_trap(touch.trap_id)
	if trap == null or not trap.hurts() or _combat == null:
		return Discard.UNKNOWN_TRAP
	var time_ms: int = clamp_time(touch.time_ms, now_ms)
	var elapsed_ms: int = time_ms - MatchState.start_time_ms
	if not _was_active(trap, elapsed_ms):
		return Discard.INACTIVE
	var key: int = make_key(touch.player_id, touch.life_id, touch.trap_id)
	if (
		_accepted_at.has(key)
		and time_ms - _accepted_at[key] < trap.get_cooldown_ms() - COOLDOWN_TOLERANCE_MS
	):
		return Discard.COOLDOWN
	if _combat.is_invincible(touch.player_id, now_ms):
		return Discard.INVINCIBLE
	var hip: Vector2 = _spawner.get_player_center(touch.player_id)
	if not trap.is_within_reach(hip, elapsed_ms, REACH_MARGIN):
		return Discard.DISTANCE
	return NO_DISCARD


## Verdadero si la trampa estaba activa a esa hora de la ronda, o lo estuvo o lo iba a estar a
## menos de ACTIVE_TOLERANCE_MS.
func _was_active(trap: Trap, elapsed_ms: int) -> bool:
	return (
		trap.is_active_at(elapsed_ms) or trap.is_active_at(elapsed_ms - ACTIVE_TOLERANCE_MS)
		or trap.is_active_at(elapsed_ms + ACTIVE_TOLERANCE_MS)
	)

# --- Todos ---


## Un golpe aceptado por el host. Si es de una trampa (sin atacante y con el ataque de una), se
## apunta: `attack_seq` lleva el numero de la trampa.
func _on_hit_confirmed(hit: Protocol.HitEvent) -> void:
	if hit.attacker_id >= 0 or not is_trap_attack(hit.attack_id):
		return
	hit_log.append(
		"%d>%d:%d:%d" % [hit.attack_seq, hit.victim_id, hit.victim_life, hit.damage_tenths],
	)
	trap_hit.emit(hit.attack_seq, hit)


func _on_level_loaded(_level_id: int) -> void:
	load_traps(_loader.get_level())


## Crea las trampas de `level` y las cuelga de el (olvidando las de antes). Lo llama la carga del
## nivel; las pruebas, a mano.
func load_traps(level: Level) -> void:
	_forget()
	if level == null:
		return
	_traps = build_traps(level)
	for trap: Trap in _traps:
		level.add_child(trap)
	traps_loaded.emit(level)


## Las trampas cuelgan del nivel: se liberan con el.
func _on_level_unloaded() -> void:
	_forget()


func _forget() -> void:
	var had_traps: bool = not _traps.is_empty()
	_traps.clear()
	_sent_at.clear()
	_accepted_at.clear()
	if had_traps:
		traps_cleared.emit()


## Al cargar una ronda y al volver al lobby los avisos apuntados ya no son de nadie. (Las trampas
## las pone y las quita la carga del nivel.)
func _on_phase_changed(phase: int, _previous: int) -> void:
	if phase == MatchState.Phase.LOADING or phase == MatchState.Phase.LOBBY:
		_sent_at.clear()
		_accepted_at.clear()


func _on_session_changed(_what: Variant) -> void:
	_sent_at.clear()
	_accepted_at.clear()
	_discards.fill(0)
	touches_sent = 0
	touches_accepted = 0
	hits_refused = 0
	hit_log.clear()


## Aviso de que un jugador toca una trampa.
class Touch:
	var valid: bool = false
	var player_id: int = 0
	var life_id: int = 0
	var trap_id: int = 0
	## Hacia donde sale lanzado: +1 derecha, -1 izquierda.
	var side: int = 1
	## Hora de red del toque (ms), segun quien avisa.
	var time_ms: int = 0
	## De donde le viene el golpe (Trap.get_source_point).
	var source: Vector2 = Vector2.ZERO
