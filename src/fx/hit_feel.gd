class_name HitFeel
extends Node
## Lo que se ve y se oye cuando un golpe conecta. Nodo `Main/HitFeel`, de cada proceso: escucha a
## CombatAuthority y a los stickmen de este PC y pide chispas (FxRig), sonidos (SfxPlayer), pausa de
## golpe (StickmanView.hold_for), destello y sacudida (CameraRig). No decide nada del juego, no
## viaja nada por la red y no toca cuerpos, entrada ni %: si este nodo no existiera, la partida
## seria la misma.
##
## Que pasa con cada cosa:
##   un stickman de este PC dispara un ataque   PUNCH_WHOOSH flojo, una vez por ataque (de o no)
##   su ataque toca a alguien (propuesta)       chispas y sonido de contacto YA, sin esperar al
##                                              host: el que pega no se queda a ciegas la ida y
##                                              vuelta. Es una prediccion: si el host descarta el
##                                              golpe, no pasa nada mas (y no se deshace nada: una
##                                              chispa de 0.2 s ya se ha ido sola)
##   llega el golpe aceptado (hit_confirmed)    en todos los procesos: chispas en el color del
##                                              atacante, hacia donde sale la victima, y sonido de
##                                              contacto. En el proceso que ya lo predijo no se
##                                              repiten (mismo atacante, numero de ataque y victima)
##   ... y en los dos casos, manchas del color de la victima (FxParticles.KIND_SPLAT): una rafaga
##                                              si es flojo y dos si es fuerte (sub-fase P6b)
##   ... y si es fuerte (dano >= 8 %, no flinch) pausa de golpe en la vista del atacante y de la
##                                              victima, destello blanco corto de la victima y un
##                                              poco de sacudida de camara
## Golpe flojo = flinch o dano por debajo de HEAVY_MIN_DAMAGE: hit_light y HIT_LIGHT, sin pausa,
## destello ni sacudida. El KO no es de aqui (lo lleva quien lleva las vidas).
##
## La pausa es solo de dibujo y por personaje: la fisica, la entrada y la red siguen debajo. La
## victima que simula este PC y el atacante (simulado o titere) se clavan en el acto. Una victima
## que es un titere se dibuja con retraso (100-300 ms): se clava cuando su titere EMPIEZA a
## ensenar el golpe (pasa a aturdido), no antes, que aun estaria quieto y la pausa no se veria. Si
## ya estaba aturdido, cuando su reloj llega a la hora del golpe; si en PUPPET_HOLD_WINDOW_MS no lo
## ensena, se descarta.
##
## Los contadores publicos son para las pruebas (y cuentan igual sin pantalla ni audio).

# --- Ajustes: todos los numeros de este acabado ---

## Dano (%) desde el que un golpe es "fuerte" (plan 5.4).
const HEAVY_MIN_DAMAGE: float = 8.0
## Pausa de golpe: de HITSTOP_MIN_SECONDS con HEAVY_MIN_DAMAGE a HITSTOP_MAX_SECONDS con
## HITSTOP_FULL_DAMAGE o mas, en linea recta (plan 5.4: 60-120 ms). El golpe fuerte (13 %): 85 ms.
const HITSTOP_MIN_SECONDS: float = 0.06
const HITSTOP_MAX_SECONDS: float = 0.12
const HITSTOP_FULL_DAMAGE: float = 20.0
## Sacudida (trauma de CameraRig, 0..1; lo que se mueve la imagen va con su cuadrado): TRAUMA_BASE
## con HEAVY_MIN_DAMAGE, mas TRAUMA_PER_DAMAGE por punto de dano de mas. Los golpes nunca dejan la
## camara por encima de TRAUMA_MAX, tampoco varios seguidos (0.5 = 7 px de 28, y se va en 0.25 s).
## El golpe fuerte: 0.35 = 3.4 px.
const TRAUMA_BASE: float = 0.25
const TRAUMA_PER_DAMAGE: float = 0.02
const TRAUMA_MAX: float = 0.5
## Destello blanco de la victima de un golpe fuerte (6 frames a 120 fps, 3 a 60).
const FLASH_SECONDS: float = 0.05
## El silbido del punetazo, respecto a su volumen normal: suena en cada ataque, asi que muy flojo.
const WHOOSH_VOLUME_DB: float = -12.0
## Ticks que se recuerda una prediccion a la espera de su confirmacion (2 s: el plazo del host
## son 0.4 s). Pasados, se olvida.
const PREDICTION_TICKS: int = 240
## Lo que se espera (ms del reloj del titere, desde que este proceso supo del golpe) a que el
## titere de la victima ensene el golpe antes de dar la pausa por perdida.
const PUPPET_HOLD_WINDOW_MS: int = 250

const VIEW_NODE: NodePath = ^"View"

# --- Contadores (pruebas) ---

## Rafagas de chispas y sonidos de contacto pedidos, por tamano.
var sparks_light: int = 0
var sparks_heavy: int = 0
## Rafagas de manchas pedidas (pruebas).
var splats: int = 0
var sounds_light: int = 0
var sounds_heavy: int = 0
## Golpes de trampa, que suenan a su trampa (SfxTraps) y no cuentan como flojos ni fuertes.
var sounds_trap: int = 0
var whooshes: int = 0
## Contactos adelantados por un atacante de este proceso, y confirmaciones que por eso no repitieron.
var predicted: int = 0
var deduped: int = 0
## Contactos que no se adelantaron porque la victima es invencible (el host lo va a descartar).
var skipped_invincible: int = 0
## Golpes aceptados cuya victima ya no estaba en esa vida al llegar aqui: sin efecto.
var stale_hits: int = 0
## Pausas empezadas: segundos de cada una, y el dano del golpe, en orden.
var victim_holds: PackedFloat32Array = PackedFloat32Array()
var attacker_holds: PackedFloat32Array = PackedFloat32Array()
var hold_damages: PackedFloat32Array = PackedFloat32Array()
## Pausas de titere que no llegaron a empezar (desaparecio o no enseno el golpe a tiempo).
var dropped_holds: int = 0
var flashes: int = 0
## Trauma sumado a la camara por cada golpe fuerte, y el mayor trauma que quedo tras sumarlo.
var trauma_adds: PackedFloat32Array = PackedFloat32Array()
var peak_trauma: float = 0.0

var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _camera: CameraRig = null
var _sfx: SfxPlayer = null
var _relay: RagdollRelay = null
## Stickmen simulados aqui, por jugador, y el ultimo numero de ataque visto de cada uno.
var _stickmen: Dictionary[int, Stickman] = { }
var _attack_seqs: Dictionary[int, int] = { }
## Contactos adelantados que esperan confirmacion: clave del golpe -> tick en que se olvida.
var _predictions: Dictionary[int, int] = { }
var _pending_holds: Array[PendingHold] = []


## Pausa de una victima que es un titere, a la espera de que su titere ensene el golpe.
class PendingHold:
	extends RefCounted

	var player_id: int = -1
	var node: StickmanPuppet = null
	var seconds: float = 0.0
	## Hora de red a la que este proceso supo del golpe.
	var learnt_ms: int = 0
	## El titere ya se veia aturdido entonces (por un golpe anterior).
	var was_stunned: bool = false


func _init() -> void:
	name = "HitFeel"


func _ready() -> void:
	_spawner = get_node_or_null("../SpawnManager") as SpawnManager
	_combat = get_node_or_null("../CombatAuthority") as CombatAuthority
	_camera = get_node_or_null("../CameraRig") as CameraRig
	_sfx = get_node_or_null("../SfxPlayer") as SfxPlayer
	_relay = get_node_or_null("../RagdollRelay") as RagdollRelay
	if _sfx != null:
		# Los golpes los anuncia este nodo: el apano de SfxPlayer sonaria ademas de el.
		_sfx.knockback_sounds_enabled = false
	if _spawner != null:
		_spawner.player_spawned.connect(_on_player_spawned)
		_spawner.player_despawned.connect(_on_player_despawned)
	if _combat != null:
		_combat.hit_proposed.connect(_on_hit_proposed)
		_combat.hit_confirmed.connect(_on_hit_confirmed)


func _physics_process(_delta: float) -> void:
	for player_id: int in _stickmen:
		var seq: int = _stickmen[player_id].get_attack_seq()
		if seq != _attack_seqs[player_id]:
			_attack_seqs[player_id] = seq
			_play_whoosh(_stickmen[player_id])
	if not _predictions.is_empty():
		var now: int = Engine.get_physics_frames()
		for key: int in _predictions.keys():
			if now >= _predictions[key]:
				_predictions.erase(key)


func _process(_delta: float) -> void:
	if not _pending_holds.is_empty():
		_step_pending_holds()

# --- Reglas (puras) ---


## Golpe fuerte: hace dano de sobra y lanza. Un flinch nunca lo es.
static func is_heavy(damage: float, flinch: bool) -> bool:
	return damage >= HEAVY_MIN_DAMAGE and not flinch


## Segundos de pausa de golpe (0 si no es fuerte). No baja al subir el dano.
static func get_hitstop_seconds(damage: float, flinch: bool = false) -> float:
	if not is_heavy(damage, flinch):
		return 0.0
	var span: float = maxf(HITSTOP_FULL_DAMAGE - HEAVY_MIN_DAMAGE, 0.001)
	var weight: float = clampf((damage - HEAVY_MIN_DAMAGE) / span, 0.0, 1.0)
	return lerpf(HITSTOP_MIN_SECONDS, HITSTOP_MAX_SECONDS, weight)


## Trauma de camara que pide un golpe (0 si no es fuerte), nunca mas de TRAUMA_MAX.
static func get_trauma(damage: float, flinch: bool = false) -> float:
	if not is_heavy(damage, flinch):
		return 0.0
	return minf(TRAUMA_BASE + TRAUMA_PER_DAMAGE * (damage - HEAVY_MIN_DAMAGE), TRAUMA_MAX)


static func get_spark_kind(damage: float, flinch: bool) -> StringName:
	return FxParticles.KIND_HIT_HEAVY if is_heavy(damage, flinch) else FxParticles.KIND_HIT_LIGHT


## Rafagas de manchas de un golpe: una si es flojo, dos si es fuerte.
static func get_splat_bursts(damage: float, flinch: bool) -> int:
	return 2 if is_heavy(damage, flinch) else 1


static func get_contact_sound(damage: float, flinch: bool) -> StringName:
	return SfxLibrary.HIT_HEAVY if is_heavy(damage, flinch) else SfxLibrary.HIT_LIGHT


## El sonido propio de un golpe de trampa (SfxTraps), o "" si el golpe no es de una trampa o esa
## trampa no lleva sonido de golpe propio.
static func get_trap_sound(hit: Protocol.HitEvent) -> StringName:
	if hit.attacker_id >= 0 or not TrapAuthority.is_trap_attack(hit.attack_id):
		return &""
	return SfxTraps.get_hit_sound(hit.attack_id)


## Lo que identifica un golpe en el proceso del atacante y en el evento del host.
static func make_key(attacker_id: int, attack_seq: int, victim_id: int) -> int:
	return (attack_seq << 8) | ((attacker_id & 0xF) << 4) | (victim_id & 0xF)

# --- Consultas (pruebas) ---


func get_spark_count() -> int:
	return sparks_light + sparks_heavy


func get_contact_sound_count() -> int:
	return sounds_light + sounds_heavy + sounds_trap


## Pausas de titere que aun esperan a que su titere ensene el golpe.
func get_pending_hold_count() -> int:
	return _pending_holds.size()


## Predicciones que aun esperan su confirmacion.
func get_open_prediction_count() -> int:
	return _predictions.size()


## Todos los contadores en una linea, iguales en todos los procesos que ven los mismos golpes.
func describe() -> String:
	return "chispas %d+%d sonidos %d+%d pausas %d/%d destellos %d sacudidas %d" % [
		sparks_light,
		sparks_heavy,
		sounds_light,
		sounds_heavy,
		victim_holds.size(),
		attacker_holds.size(),
		flashes,
		trauma_adds.size(),
	]

# --- Golpes ---


## Un stickman de este proceso ha tocado a alguien: el contacto se ve y se oye ya. Llega en mitad
## de los avisos del motor de fisicas: aqui no se toca ningun cuerpo.
func _on_hit_proposed(proposal: HitProposal) -> void:
	# Fuera de la ronda el host lo va a descartar seguro.
	if MatchState.phase != MatchState.Phase.PLAYING:
		return
	var attack: AttackData = ContentDB.get_attack(proposal.attack_id)
	if attack == null:
		return
	# Una victima recien reaparecida es invencible, y todos lo saben (MatchState): el host va a
	# descartar el golpe, asi que no hay contacto que adelantar.
	if MatchState.is_invincible(proposal.victim_id, NetManager.now_ms()):
		skipped_invincible += 1
		return
	# Lo mismo que calculara el host, con el % que este proceso conoce de la victima.
	var percent_after: float = MatchState.get_percent(proposal.victim_id) + attack.damage
	var flinch: bool = Knockback.is_flinch(attack.compute_knockback(percent_after))
	var direction: Vector2 = Vector2(float(proposal.facing), 0.0)
	if not flinch:
		direction = Knockback.get_launch_direction(attack.angle_degrees, proposal.facing)
	var key: int = make_key(proposal.attacker_id, proposal.attack_seq, proposal.victim_id)
	_predictions[key] = Engine.get_physics_frames() + PREDICTION_TICKS
	predicted += 1
	_play_contact(
		attack.damage,
		flinch,
		proposal.attacker_id,
		proposal.hit_position,
		direction,
		&"",
		proposal.victim_id,
	)


## El host acepto un golpe. En todos los procesos.
func _on_hit_confirmed(hit: Protocol.HitEvent) -> void:
	var life: int = _spawner.get_life_id(hit.victim_id) if _spawner != null else SpawnManager.NO_LIFE
	if life == SpawnManager.NO_LIFE or life != hit.victim_life:
		stale_hits += 1
		return
	var damage: float = Protocol.tenths_to_percent(hit.damage_tenths)
	var key: int = make_key(hit.attacker_id, hit.attack_seq, hit.victim_id)
	if _predictions.erase(key):
		deduped += 1
	else:
		var direction: Vector2 = hit.velocity
		if hit.flinch or direction == Vector2.ZERO:
			direction = Vector2(float(hit.facing), 0.0)
		_play_contact(
			damage,
			hit.flinch,
			hit.attacker_id,
			hit.hit_position,
			direction,
			get_trap_sound(hit),
			hit.victim_id,
		)
	var seconds: float = get_hitstop_seconds(damage, hit.flinch)
	if seconds <= 0.0:
		return
	hold_damages.append(damage)
	_hold_attacker(hit.attacker_id, seconds)
	_hold_victim(hit.victim_id, seconds)
	_shake(get_trauma(damage, hit.flinch))


func _play_contact(
	damage: float,
	flinch: bool,
	attacker_id: int,
	at: Vector2,
	direction: Vector2,
	sound: StringName = &"",
	victim_id: int = -1,
) -> void:
	var heavy: bool = is_heavy(damage, flinch)
	var color: Color = Color.WHITE
	if PlayerRegistry.is_joined(attacker_id):
		color = PlayerRegistry.get_color(attacker_id)
	if heavy:
		sparks_heavy += 1
	else:
		sparks_light += 1
	# Un golpe de trampa suena a su trampa (SfxTraps); el resto, a golpe flojo o fuerte.
	if sound != &"":
		sounds_trap += 1
	elif heavy:
		sounds_heavy += 1
		sound = get_contact_sound(damage, flinch)
	else:
		sounds_light += 1
		sound = get_contact_sound(damage, flinch)
	FxRig.spawn_burst(get_spark_kind(damage, flinch), at, color, direction)
	if PlayerRegistry.is_joined(victim_id):
		var victim_color: Color = PlayerRegistry.get_color(victim_id)
		for _burst: int in get_splat_bursts(damage, flinch):
			splats += 1
			FxRig.spawn_burst(FxParticles.KIND_SPLAT, at, victim_color, direction)
	if _sfx != null:
		_sfx.play(sound, at.x)


## El golpe de un ataque al aire: el silbido del punetazo o, con una espada o una lanza en la mano,
## su tajo o su estocada (SfxGuns).
func _play_whoosh(stickman: Stickman) -> void:
	whooshes += 1
	if _sfx == null:
		return
	var weapon: WeaponData = stickman.get_held_weapon()
	_sfx.play(
		SfxGuns.get_swing_sound(weapon),
		stickman.get_center().x,
		SfxGuns.get_swing_volume_db(weapon, WHOOSH_VOLUME_DB),
	)

# --- Pausa, destello y sacudida ---


## La vista de un nodo de jugador (Stickman o StickmanPuppet), o null.
static func get_view(node: Node) -> StickmanView:
	if node == null or not is_instance_valid(node):
		return null
	return node.get_node_or_null(VIEW_NODE) as StickmanView


## El atacante se clava en el acto, sea simulado aqui o un titere: en la pantalla de la victima el
## golpe "es" cuando llega, y los dos se paran a la vez.
func _hold_attacker(player_id: int, seconds: float) -> void:
	var view: StickmanView = get_view(_spawner.get_player_node(player_id))
	if view == null:
		return
	view.hold_for(seconds)
	attacker_holds.append(seconds)


func _hold_victim(player_id: int, seconds: float) -> void:
	var node: Node2D = _spawner.get_player_node(player_id)
	var other: StickmanPuppet = node as StickmanPuppet
	if other == null:
		_start_victim_hold(get_view(node), seconds)
		return
	var pending: PendingHold = PendingHold.new()
	pending.player_id = player_id
	pending.node = other
	pending.seconds = seconds
	pending.learnt_ms = NetManager.now_ms()
	pending.was_stunned = other.is_stunned()
	_pending_holds.append(pending)


func _start_victim_hold(view: StickmanView, seconds: float) -> void:
	if view == null:
		return
	view.hold_for(seconds)
	view.flash_for(FLASH_SECONDS)
	victim_holds.append(seconds)
	flashes += 1


## Una vez por frame, despues de que cada titere reciba su pose: empieza las pausas cuyo titere ya
## ensena el golpe y descarta las que ya no tienen a quien.
func _step_pending_holds() -> void:
	var waiting: Array[PendingHold] = []
	for pending: PendingHold in _pending_holds:
		if not is_instance_valid(pending.node) or not pending.node.is_inside_tree():
			dropped_holds += 1
			continue
		var render_ms: int = NetManager.now_ms()
		var driver: PuppetDriver = _relay.get_driver(pending.player_id) if _relay != null else null
		if driver != null:
			render_ms = driver.get_render_ms()
		var shows_hit: bool = pending.node.is_stunned() and not pending.was_stunned
		if shows_hit or (pending.was_stunned and render_ms >= pending.learnt_ms):
			_start_victim_hold(get_view(pending.node), pending.seconds)
		elif render_ms >= pending.learnt_ms + PUPPET_HOLD_WINDOW_MS:
			dropped_holds += 1
		else:
			waiting.append(pending)
	_pending_holds = waiting


## Suma sacudida sin dejar la camara por encima de TRAUMA_MAX (el ajuste del jugador la escala).
func _shake(amount: float) -> void:
	if _camera == null or amount <= 0.0:
		return
	var room: float = TRAUMA_MAX - _camera.get_trauma()
	var added: float = clampf(amount, 0.0, maxf(room, 0.0))
	if added > 0.0:
		_camera.add_trauma(added)
	trauma_adds.append(added)
	peak_trauma = maxf(peak_trauma, _camera.get_trauma())

# --- Jugadores ---


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	_forget_player(player_id)
	var stickman: Stickman = node as Stickman
	if stickman != null:
		_stickmen[player_id] = stickman
		_attack_seqs[player_id] = stickman.get_attack_seq()
		# Al salir del arbol (lo quite quien lo quite) deja de seguirse: nunca queda uno liberado.
		stickman.tree_exiting.connect(_on_stickman_exiting.bind(player_id, stickman))


func _on_player_despawned(player_id: int) -> void:
	_forget_player(player_id)


func _on_stickman_exiting(player_id: int, stickman: Stickman) -> void:
	if _stickmen.get(player_id) == stickman:
		_stickmen.erase(player_id)
		_attack_seqs.erase(player_id)


## Otra vida (o ninguna): sus numeros de ataque vuelven a empezar y sus pausas pendientes ya no son
## de nadie.
func _forget_player(player_id: int) -> void:
	_stickmen.erase(player_id)
	_attack_seqs.erase(player_id)
	for key: int in _predictions.keys():
		if ((key >> 4) & 0xF) == player_id:
			_predictions.erase(key)
	var waiting: Array[PendingHold] = []
	for pending: PendingHold in _pending_holds:
		if pending.player_id == player_id:
			dropped_holds += 1
		else:
			waiting.append(pending)
	_pending_holds = waiting
