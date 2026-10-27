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
## donde; con el modo del director de armas distinto de Azar, cual y donde lo decide
## WeaponDirectorNode con teoria de decisiones), nunca mas de MAX_LOOSE sueltas a la vez. Lo anuncia
## SPAWN_LEAD_MS antes con la hora de red a la que aparece, y cada proceso la hace aparecer a esa
## hora: a la vez en todos.
## Al cargar una ronda y al volver al lobby cada proceso vacia sus armas por su cuenta.
##
## Recoger: cada stickman simulado en este proceso lleva un sensor en la cadera (PickupArea); si no
## lleva arma y toca una suelta, su proceso la pide solo (peticion WEAPON_PICKUP). El host se la da
## a la primera peticion valida y lo anuncia (WEAPON_PICKED): el arma suelta desaparece y aparece en
## la mano de ese jugador en todos los procesos (HeldWeapon, solo dibujo).
## Lanzar (tambien es la manera de soltarla): con el boton de lanzar, el proceso del que la lleva lo
## pide (WEAPON_THROW, con hacia donde apunta) y el host crea el arma suelta en su mano, con
## velocidad hacia ahi (WEAPON_DROPPED, marcada como lanzada). Mientras va lanzada hace dano al
## primer OTRO jugador que toque: lo detecta el host (un sensor del arma contra los hurtbox, que
## existen tambien en los titeres) y abre el golpe con CombatAuthority.host_open_hit, asi que el
## dano, el lanzamiento y el escudo son los de cualquier golpe. Deja de estar lanzada (WEAPON_SAFE)
## al dar a alguien, al tocar el mundo o a los THROWN_MAX_MS; hasta entonces nadie puede recogerla.
## Si quien la lleva desaparece (KO, se va), el host la suelta donde estaba (WEAPON_DROPPED sin marca).
##
## Golpear (armas cuerpo a cuerpo, WeaponData.Kind.MELEE): con el boton de atacar el stickman da
## el ataque del arma (un AttackData, como los punetazos: mismo hitbox, misma peticion HIT y mismos
## 4 pasos). Aqui solo se comprueba, en el host, que quien golpea lleva esa arma (host_can_use_attack).
## Disparar (armas de fuego, WeaponData.Kind.HITSCAN): con el boton de atacar. El proceso del
## tirador lanza el rayo en su pantalla (Hitscan: mundo solido y hurtbox, lo primero que toca; no
## puede darse a si mismo), ensena el trazo al instante y envia el disparo (WEAPON_FIRE: origen,
## direccion y a quien dice que da). El host comprueba dueno, municion, cadencia, que el origen
## este cerca de la mano del tirador, que la victima este cerca de la linea de tiro tal como EL la
## ve y que no haya pared de por medio; si vale, resta una bala, lo anuncia (WEAPON_SHOT, con la
## municion absoluta: los demas dibujan el trazo) y abre el golpe con CombatAuthority.host_open_hit.
## Sin balas no dispara (un clic en seco, solo en el PC del tirador) y solo queda lanzarla.
## Lanzadores (WeaponData.Kind.LAUNCHER): el mismo gatillo, pero lo que sale es un proyectil del
## host que explota. Lo lleva ProjectileAuthority (un nodo hijo de este); aqui solo estan el
## gatillo, la validacion de la peticion y la municion (seccion "Lanzadores").
## Escudo: quien recibe un disparo con el escudo hacia el tirador responde REFLECTED (ni dano ni
## empujon). El host lanza entonces la bala de vuelta por la misma linea, desde donde dio, y a quien
## toque primero (el tirador, si no se ha movido ni hay pared) le abre un golpe de origen
## REFLECTED_SHOT con el mismo dano. Ese golpe ya no se devuelve: contra otro escudo es PARRIED.
##
## El host descarta en silencio y cuenta (Discard) las peticiones que no valen.
##
## Nada se decide dentro del reparto de un evento: lo que hace el host sale de su
## _physics_process (o de una peticion), y las armas anunciadas aparecen tambien ahi.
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

## Motivos por los que el host descarta una peticion de armas, en el orden en que se comprueban.
enum Discard {
	## Bytes que no son la peticion.
	MALFORMED,
	## No hay ronda en marcha (ni jugando ni en fin de ronda).
	PHASE,
	## El jugador no es de quien envia la peticion.
	NOT_OWNER,
	## El jugador no esta en juego o esta en otra vida.
	PLAYER_LIFE,
	## (Recoger) Ya lleva un arma.
	ALREADY_ARMED,
	## (Recoger) El arma no existe o no esta suelta (la lleva alguien, aun no ha aparecido).
	NOT_LOOSE,
	## (Recoger) El arma va lanzada: aun no se puede recoger.
	FLYING,
	## (Recoger) El jugador, tal como lo ve el host, esta a mas de PICKUP_MAX_DISTANCE del arma.
	DISTANCE,
	## (Lanzar) Ese jugador no lleva esa arma.
	NOT_HOLDER,
	## (Lanzar, disparar) Direccion no finita o nula.
	BAD_DIRECTION,
	## (Disparar) El arma que lleva no dispara.
	NOT_A_GUN,
	## (Disparar) No le quedan balas.
	NO_AMMO,
	## (Disparar) Antes de que pase la cadencia del arma desde el disparo anterior.
	FIRE_RATE,
	## (Disparar) El origen esta a mas de FIRE_ORIGIN_TOLERANCE de la mano del tirador que ve el host.
	ORIGIN,
	## (Disparar) La victima que dice el tirador esta lejos de la linea de tiro que ve el host.
	VICTIM_FAR,
	## (Disparar) Entre el origen y donde dice que dio hay mundo solido.
	BLOCKED,
	## (Disparar) Un perdigon que no sigue al primero de su disparo (orden o numero imposibles).
	PELLET,
	## (Disparar) Una bala de rafaga que no sigue a la primera (orden, plazo o municion imposibles).
	BURST,
}

## Llego el anuncio de un arma nueva (aun no ha aparecido).
signal weapon_announced(weapon_id: int)
## El arma ya esta en el mundo de este proceso.
signal weapon_appeared(weapon_id: int)
## El arma se quedo quieta (posicion definitiva).
signal weapon_rested(weapon_id: int)
## El arma ya no existe. `reason`: WeaponMessages.GoneReason.
signal weapon_gone(weapon_id: int, reason: int)
## Un jugador recogio el arma: ya la lleva en la mano.
signal weapon_picked(weapon_id: int, player_id: int)
## El arma dejo la mano de `player_id` y vuelve a estar suelta. `thrown`: lanzada (hace dano).
signal weapon_dropped(weapon_id: int, player_id: int, thrown: bool)
## El arma lanzada deja de hacer dano. `reason`: WeaponMessages.SafeReason.
signal weapon_safe(weapon_id: int, reason: int)
## (Host) Se descarto una peticion de armas.
signal request_discarded(reason: Discard)
## Un jugador de este proceso acaba de apretar el gatillo y su disparo sale hacia el host.
signal shot_triggered(player_id: int, shot_seq: int)
## Un jugador de este proceso apreto el gatillo sin balas.
signal dry_fired(player_id: int)
## Llego un disparo aceptado por el host (o una bala devuelta). En todos los procesos.
signal shot_fired(shot: WeaponMessages.Shot)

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
const DISCARD_NAMES: PackedStringArray = [
	"MALFORMED",
	"PHASE",
	"NOT_OWNER",
	"PLAYER_LIFE",
	"ALREADY_ARMED",
	"NOT_LOOSE",
	"FLYING",
	"DISTANCE",
	"NOT_HOLDER",
	"BAD_DIRECTION",
	"NOT_A_GUN",
	"NO_AMMO",
	"FIRE_RATE",
	"ORIGIN",
	"VICTIM_FAR",
	"BLOCKED",
	"PELLET",
	"BURST",
]
const NO_DISCARD: int = -1
const BUTTON_THROW: StringName = &"throw"
const BUTTON_FIRE: StringName = &"attack"
## Un arma que cae al suelo suena un poco por debajo de lo que sonaria (cae de a poco y a menudo).
const WEAPON_DROP_VOLUME_DB: float = -3.0
## Lo mas que se retrasa el golpe de un arma contra el suelo en un cliente (s).
const WEAPON_DROP_MAX_DELAY: float = 0.5
## Lo mas lejos de la mano del tirador que puede salir un disparo (px). La mano es la que el host
## dibuja o, si el tirador es de otro PC, la de su ultimo snapshot (ver _is_near_hand).
const FIRE_ORIGIN_TOLERANCE: float = 150.0
## Lo que el host perdona a la cadencia (ms): mide con la hora a la que le llega cada disparo.
const FIRE_RATE_TOLERANCE_MS: int = 100
## Lo mas lejos de la linea de tiro que puede estar, para el host, la victima que dice el tirador
## (px, hasta su cadera): medio cuerpo mas lo que se mueve un jugador en el retraso con que se ve.
const SHOT_VICTIM_TOLERANCE: float = 160.0
## Lo que el host perdona al comprobar que no hay pared antes de donde dio la bala (px).
const SHOT_WALL_TOLERANCE: float = 24.0
const MAX_SHOT_SEQ: int = 0xFFFF
const IMPACT_KIND: StringName = &"hit_light"
## Cuanto sube (en unidades del vector unitario) el empuje que una bala da a un arma suelta.
const PUSH_HOP: float = 0.12
const BLAST_KIND: StringName = &"hit_heavy"
const BLAST_COLOR: Color = Color(1.0, 0.82, 0.5)
## Cuando una rafaga lleva este tiempo sin sacar su bala siguiente (ticks), se da por perdida.
const BURST_LATE_TICKS: int = 12
## Cuanto espera el tirador el aviso del host de una bala suya antes de darla por rechazada (ticks).
const PENDING_ROUND_TICKS: int = 240
## Lo mas lejos que puede estar un jugador del arma que pide, tal como los ve el host (px). El
## sensor llega a 60: el resto es por el retraso con que el host ve a los jugadores de otros PCs.
const PICKUP_MAX_DISTANCE: float = 150.0
## Lo que espera un proceso antes de volver a pedir la misma arma para el mismo jugador (ms).
const PICKUP_RETRY_MS: int = 300
## Lo mas que un arma lanzada sigue haciendo dano sin tocar nada (ms de red).
const THROWN_MAX_MS: int = 1500
## Un arma lanzada sale un poco por delante de la mano (px), girando lo que diga su WeaponData.
const THROW_START_OFFSET: float = 12.0
## Por debajo de esta velocidad horizontal (px/s), un arma lanzada empuja a su victima hacia el
## lado contrario al que la lanzo, no hacia donde va el arma.
const THROW_SIDE_MIN_SPEED: float = 30.0
## (Host) Cada cuantos ticks se mira si un arma quieta sigue apoyada en algo, y hasta donde por debajo
## de su punto mas bajo se busca el apoyo (px). Un arma quieta esta congelada: si lo que la sostenia
## desaparece (una plataforma fantasma, una caja rota) o se va (una plataforma movil), se despierta
## y vuelve a caer (ver _host_wake_unsupported).
const SUPPORT_CHECK_TICKS: int = 12
const SUPPORT_PROBE: float = 6.0
## Si se despierta y vuelve a quedarse quieta a menos de esto (px) de donde se desperto, el apoyo no se
## ve con los rayos pero existe: no se vuelve a mirar (asi no se despierta una y otra vez).
const WAKE_SAME_SPOT: float = 2.0

## El host suelta armas durante la ronda. Ver la cabecera.
var spawning_enabled: bool = true
## Los jugadores de este proceso piden solos el arma suelta que tocan. Apagarlo es solo para pruebas.
var auto_pickup_enabled: bool = true
## Peticiones de recoger y de lanzar enviadas por este proceso.
var pickups_requested: int = 0
var throws_requested: int = 0
## (Host) Golpes abiertos por armas lanzadas.
var thrown_hits_opened: int = 0
## Disparos hechos por jugadores de este proceso, y veces que apretaron el gatillo sin balas.
var shots_triggered: int = 0
var dry_clicks: int = 0
## Disparos (y balas devueltas) anunciados por el host que llegaron a este proceso.
var shots_seen: int = 0
var reflected_seen: int = 0
## (Host) Golpes abiertos por disparos y por balas devueltas.
var shot_hits_opened: int = 0
var reflected_hits_opened: int = 0
## (Host) Armas quietas que se despertaron porque se quedaron sin apoyo.
var weapons_woken: int = 0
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
var _director: WeaponDirectorNode = null
var _delay: InterpDelay = InterpDelay.new()
var _render_ms: int = 0
var _render_started: bool = false
var _early_states: Dictionary[int, Array] = { }
var _discards: PackedInt32Array = PackedInt32Array()
## Arma que lleva cada jugador: player_id -> numero de arma.
var _held_by: Dictionary[int, int] = { }
## Sensor de recogida de cada stickman simulado en este proceso.
var _sensors: Dictionary[int, Area2D] = { }
## Ultima peticion de recoger de cada jugador de este proceso: [numero de arma, hora local].
var _pickup_asked: Dictionary[int, Array] = { }
## (Host) Armas cuyo dueno acaba de desaparecer: hay que soltarlas en el siguiente tick.
var _orphans: PackedInt32Array = PackedInt32Array()
## Tick de fisica desde el que cada jugador de este proceso puede volver a disparar, y numero de su
## ultimo disparo.
var _fire_ready_tick: Dictionary[int, int] = { }
var _shot_seq: Dictionary[int, int] = { }
## Disparos de este proceso que ya se dibujaron al apretar el gatillo (clave: _shot_key).
var _own_shots: Dictionary[int, bool] = { }
## (Host) Disparos cuyo golpe aun no esta cerrado: numero de golpe -> datos del disparo.
var _shot_hits: Dictionary[int, ShotInfo] = { }
## (Host) Disparos devueltos por un escudo, a la espera del siguiente tick.
var _reflections: Array[ShotInfo] = []
var _shot_fx: ShotFx = null
var _ammo_hud: AmmoHud = null
## Aviso de "sin balas" sobre la cabeza de los jugadores de este PC (P5).
var _empty_marker: EmptyGunMarker = null
## Los proyectiles de los lanzadores y sus explosiones (6d).
var _projectiles: ProjectileAuthority = null
## Armas de fuego de la segunda tanda (ver GunHost): lo que sabe el host de las rafagas y, en cada
## proceso, la rafaga que sigue saliendo de cada jugador propio (jugador -> BurstShooter).
var _gun_host: GunHost = GunHost.new()
var _bursts: Dictionary[int, BurstShooter] = { }
## (Pruebas) Los puntos del ultimo recorrido con rebotes que calculo este proceso al disparar.
var last_fire_path: PackedVector2Array = PackedVector2Array()
## (Host) Golpes de explosion de bala abiertos y armas sueltas empujadas por una bala.
var blast_hits_opened: int = 0
var objects_pushed: int = 0

@onready var _players: SpawnManager = get_node("../SpawnManager") as SpawnManager
@onready var _combat: CombatAuthority = get_node("../CombatAuthority") as CombatAuthority
@onready var _loader: LevelLoader = get_node("../LevelLoader") as LevelLoader
@onready var _relay: RagdollRelay = get_node("../RagdollRelay") as RagdollRelay
@onready var _entities: Node = get_node("../World/Entities")


func _ready() -> void:
	spawning_enabled = not (CmdArgs.has_flag("scenario") or CmdArgs.has_flag(ARG_NO_WEAPONS))
	_discards.resize(Discard.size())
	_shot_fx = ShotFx.create()
	add_child(_shot_fx)
	_projectiles = ProjectileAuthority.create(self, _players, _combat, _loader, _entities)
	add_child(_projectiles)
	_director = WeaponDirectorNode.create(self, _players)
	add_child(_director)
	_combat.host_hit_closed.connect(_on_host_hit_closed)
	_combat.attack_gate = host_can_use_attack
	_players.player_spawned.connect(_on_player_spawned)
	_players.player_despawned.connect(_on_player_despawned)
	NetManager.request_received.connect(_on_request)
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
		_host_drop_orphans()
		_host_track_holders()
		_host_step_weapons(delta)
		_host_reflect_shots()
	_step_local_players()


func _process(_delta: float) -> void:
	_ensure_ammo_hud()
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


## Municion que le queda segun este proceso, contando las balas que ha disparado y el host aun no ha
## anunciado (la que se ve en el HUD es la del host; esta es la que decide si se puede disparar). Nunca
## es mas que la del host. -1 si el arma no existe.
func get_predicted_ammo(weapon_id: int) -> int:
	var record: Record = _records.get(weapon_id)
	if record == null:
		return -1
	return predict_ammo(record.ammo, record.pending_rounds, Engine.get_physics_frames())


## La municion del host menos las balas pendientes de anunciar. Las que llevan mas de
## PENDING_ROUND_TICKS sin anunciarse se dan por rechazadas por el host y dejan de contar (se quitan).
static func predict_ammo(host_ammo: int, pending: Dictionary[int, int], now_frames: int) -> int:
	for seq: int in pending.keys():
		if now_frames - pending[seq] > PENDING_ROUND_TICKS:
			pending.erase(seq)
	return maxi(host_ammo - pending.size(), 0)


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


## Numero del arma que lleva ese jugador, o 0 si no lleva ninguna.
func get_held_weapon_id(player_id: int) -> int:
	return _held_by.get(player_id, WeaponMessages.NO_WEAPON)


## Jugador que lleva el arma, o NO_PLAYER.
func get_holder(weapon_id: int) -> int:
	var record: Record = _records.get(weapon_id)
	return record.holder_id if record != null else NO_PLAYER


## El dibujo del arma en la mano de ese jugador en este proceso, o null si no lleva ninguna.
func get_held_view(player_id: int) -> HeldWeapon:
	var record: Record = _records.get(get_held_weapon_id(player_id))
	if record == null or not is_instance_valid(record.held):
		return null
	return record.held


## Velocidad con la que quedo suelta el arma la ultima vez que dejo una mano (cero si nunca).
func get_drop_velocity(weapon_id: int) -> Vector2:
	var record: Record = _records.get(weapon_id)
	return record.drop_velocity if record != null else Vector2.ZERO


## Jugador que lanzo el arma si aun va lanzada (hace dano), o NO_PLAYER.
func get_thrown_by(weapon_id: int) -> int:
	var record: Record = _records.get(weapon_id)
	return record.thrown_by if record != null else NO_PLAYER


## (Host) Peticiones de armas descartadas por ese motivo en esta sesion.
func get_discard_count(reason: Discard) -> int:
	return _discards[reason]


## (Host) Los descartes en texto, solo los motivos con alguno: "NOT_LOOSE:1 DISTANCE:2".
func describe_discards() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for reason: int in _discards.size():
		if _discards[reason] > 0:
			parts.append("%s:%d" % [DISCARD_NAMES[reason], _discards[reason]])
	return " ".join(parts)


## (Host) Verdadero si ese jugador puede dar ahora ese ataque: el de un arma cuerpo a cuerpo solo
## con esa arma en la mano; los punetazos, solo sin arma. CombatAuthority lo pregunta al validar
## cada golpe (attack_gate).
func host_can_use_attack(player_id: int, attack_id: int) -> bool:
	var record: Record = _records.get(get_held_weapon_id(player_id))
	if record == null:
		return not ContentDB.is_weapon_attack(attack_id)
	var weapon_attack: AttackData = ContentDB.get_weapon_attack(record.data)
	return weapon_attack != null and weapon_attack.id == attack_id


## La mano con la que un jugador lleva las armas, tal como lo ve este proceso (stickman o titere);
## Vector2.INF si no esta en juego.
func get_hand_position(player_id: int) -> Vector2:
	var node: Node2D = _players.get_player_node(player_id)
	if node is Stickman:
		return (node as Stickman).get_fist_position()
	if node is StickmanPuppet:
		return HeldWeapon.get_hand((node as StickmanPuppet).get_pose(), SpawnManager.CONFIG)
	return Vector2.INF


## La tabla de armas en texto, igual en todos los procesos si estan de acuerdo:
## "1:1:LOOSE:15 2:1:PENDING:15 3:1:HELD:15:P0".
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


## (Host) Suelta el arma que lleva un jugador donde esta su mano, sin lanzarla (no hace dano).
## Devuelve false si no lleva ninguna.
func host_drop_weapon_of(player_id: int) -> bool:
	var record: Record = _records.get(get_held_weapon_id(player_id))
	if not NetManager.is_host() or record == null:
		return false
	_host_broadcast_drop(record, record.last_position, 0.0, Vector2.ZERO, 0.0, false)
	return true

# --- Los jugadores de este proceso: recoger y lanzar ---


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	var stickman: Stickman = node as Stickman
	if stickman == null:
		return
	# El sensor va en la cadera y se libera con el stickman.
	var sensor: Area2D = PickupArea.make_sensor()
	stickman.segments[Segment.Id.HIP].add_child(sensor)
	_sensors[player_id] = sensor


## Un jugador desaparece (KO, reaparicion, se va): su stickman y el arma dibujada en su mano se
## liberan solos. Si llevaba un arma, el host la suelta en su siguiente tick.
func _on_player_despawned(player_id: int) -> void:
	_sensors.erase(player_id)
	_pickup_asked.erase(player_id)
	_bursts.erase(player_id)
	var weapon_id: int = get_held_weapon_id(player_id)
	if weapon_id != WeaponMessages.NO_WEAPON and NetManager.is_host():
		_orphans.append(weapon_id)


## Un tick de los jugadores que simula este proceso: quien lleva un arma y pulsa lanzar, la lanza;
## quien no lleva y toca una suelta, la pide. Primero se mira lo que quiere cada uno, con el mundo
## como estaba al empezar el tick, y despues se envian las peticiones: si dos jugadores de este PC
## tocan la misma arma, salen las dos y decide el host, como si fueran de PCs distintos.
func _step_local_players() -> void:
	var pickups: Array[Vector2i] = []
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _players.get_stickman(player_id)
		if stickman == null or stickman.is_stunned():
			continue
		var held_id: int = get_held_weapon_id(player_id)
		if held_id != WeaponMessages.NO_WEAPON:
			if stickman.input != null and stickman.input.just_pressed(BUTTON_THROW):
				request_throw(player_id, stickman.get_aim_direction())
			elif not _step_burst(player_id, stickman, held_id):
				_step_trigger(player_id, stickman, held_id)
		elif auto_pickup_enabled:
			var wanted_id: int = _find_pickup(player_id, stickman)
			if wanted_id != WeaponMessages.NO_WEAPON:
				pickups.append(Vector2i(player_id, wanted_id))
	for pickup: Vector2i in pickups:
		request_pickup(pickup.x, pickup.y)


## Pide al host lanzar el arma que lleva un jugador de este proceso hacia `direction`. La respuesta
## llega como WEAPON_DROPPED. Devuelve false si ese jugador no lleva nada.
func request_throw(player_id: int, direction: Vector2) -> bool:
	var weapon_id: int = get_held_weapon_id(player_id)
	if weapon_id == WeaponMessages.NO_WEAPON or not PlayerRegistry.is_local(player_id):
		return false
	throws_requested += 1
	NetManager.send_request(
		Protocol.Request.WEAPON_THROW,
		WeaponMessages.encode_throw_request(
			player_id,
			_players.get_life_id(player_id),
			weapon_id,
			direction,
		),
	)
	return true


## Pide al host un arma suelta para un jugador de este proceso. La respuesta llega como
## WEAPON_PICKED (para el, o para otro que la pidio antes).
func request_pickup(player_id: int, weapon_id: int) -> void:
	pickups_requested += 1
	NetManager.send_request(
		Protocol.Request.WEAPON_PICKUP,
		WeaponMessages.encode_pickup_request(player_id, _players.get_life_id(player_id), weapon_id),
	)


## El arma que toca pedir para ese jugador en este tick: la mas cercana de las que toca su sensor y
## se pueden recoger, o 0 si no hay ninguna. La misma arma no se vuelve a pedir hasta pasado
## PICKUP_RETRY_MS.
func _find_pickup(player_id: int, stickman: Stickman) -> int:
	var sensor: Area2D = _sensors.get(player_id)
	if not is_instance_valid(sensor):
		return WeaponMessages.NO_WEAPON
	var center: Vector2 = stickman.get_center()
	var best_id: int = WeaponMessages.NO_WEAPON
	var best_distance: float = INF
	for area: Area2D in sensor.get_overlapping_areas():
		var pickup: PickupArea = area as PickupArea
		if pickup == null or not can_be_picked(pickup.weapon_id):
			continue
		var distance: float = pickup.global_position.distance_squared_to(center)
		if distance < best_distance:
			best_distance = distance
			best_id = pickup.weapon_id
	if best_id == WeaponMessages.NO_WEAPON:
		return best_id
	var local_ms: int = Time.get_ticks_msec()
	var asked: Array = _pickup_asked.get(player_id, [WeaponMessages.NO_WEAPON, 0])
	var asked_id: int = asked[0]
	var asked_ms: int = asked[1]
	if asked_id == best_id and local_ms - asked_ms < PICKUP_RETRY_MS:
		return WeaponMessages.NO_WEAPON
	_pickup_asked[player_id] = [best_id, local_ms]
	return best_id


## Verdadero si esa arma esta suelta y se puede recoger ahora (no va lanzada).
func can_be_picked(weapon_id: int) -> bool:
	var record: Record = _records.get(weapon_id)
	return (record != null and record.state == WeaponState.LOOSE and record.thrown_by == NO_PLAYER)

# --- Los jugadores de este proceso: disparar ---


## El gatillo de un jugador de este proceso que lleva un arma. Un arma de fuego dispara al pulsar
## atacar (o mientras se mantiene, si es automatica), no mas deprisa que su cadencia; con el escudo
## levantado no dispara. Sin balas, cada pulsacion es un clic en seco.
func _step_trigger(player_id: int, stickman: Stickman, weapon_id: int) -> void:
	var record: Record = _records.get(weapon_id)
	var input: PlayerInput = stickman.input
	if record == null or input == null or not _has_trigger(record.data):
		return
	var pressed: bool = input.just_pressed(BUTTON_FIRE)
	var wants: bool = input.is_held(BUTTON_FIRE) if record.data.auto_fire else pressed
	if not wants or stickman.is_shielding():
		return
	if Engine.get_physics_frames() < _fire_ready_tick.get(player_id, 0):
		return
	if get_predicted_ammo(weapon_id) <= 0 and not record.data.infinite_ammo:
		if pressed:
			dry_clicks += 1
			_play_sound(SfxLibrary.PISTOL_CLICK, stickman.get_center().x)
			dry_fired.emit(player_id)
		return
	_fire(player_id, stickman, record)


## Dispara: lanza el rayo aqui, lo ensena ya y se lo cuenta al host.
## `burst`: que bala de una rafaga es (0 = la primera, o la unica): solo la primera abre la cadencia.
func _fire(player_id: int, stickman: Stickman, record: Record, burst: int = 0) -> void:
	var aim: Vector2 = stickman.get_aim_direction()
	var origin: Vector2 = get_shot_origin(player_id, aim)
	if burst == 0:
		_fire_ready_tick[player_id] = Engine.get_physics_frames() + record.data.fire_cooldown_ticks
	shots_triggered += 1
	stickman.kick_arm(record.data.recoil_degrees)
	if record.data.recoil_push > 0.0:
		stickman.apply_knockback(-aim * record.data.recoil_push, 0.0)
	if record.data.recoil_thrust > 0.0:
		stickman.apply_thrust(-aim * record.data.recoil_thrust, record.data.recoil_thrust_max_speed)
	if record.data.kind == WeaponData.Kind.LAUNCHER:
		_launch(player_id, stickman, record, origin, aim)
		return
	for pellet: int in range(record.data.pellets):
		_fire_pellet(player_id, stickman, record, origin, aim, pellet, burst)
	if burst == 0 and record.data.is_burst():
		_start_burst(player_id, record)


## Un rayo del disparo: el unico de una pistola, o cada perdigon de una escopeta.
func _fire_pellet(
	player_id: int,
	stickman: Stickman,
	record: Record,
	origin: Vector2,
	aim: Vector2,
	pellet: int,
	burst: int = 0,
) -> void:
	var direction: Vector2 = record.data.get_pellet_direction(aim, pellet)
	var next_seq: int = _shot_seq.get(player_id, 0) % MAX_SHOT_SEQ + 1
	direction = direction.rotated(record.data.get_inaccuracy_offset(next_seq))
	var space: PhysicsDirectSpaceState2D = stickman.get_world_2d().direct_space_state
	var result: Hitscan.Result = null
	var path: PackedVector2Array = PackedVector2Array()
	# Del pecho a la boca del canon: si ahi hay pared (el brazo asoma al otro lado, o el canon esta
	# metido en ella), la bala se queda en la pared.
	if is_finite(Hitscan.get_wall_distance(space, stickman.get_aim_origin(), origin)):
		result = Hitscan.Result.new()
		result.point = origin
		result.blocked = true
	elif record.data.is_bouncing():
		var trace: BulletPath.Trace = BulletPath.trace(
			space,
			origin,
			direction,
			record.data.max_range,
			record.data.bounces,
			Hitscan.get_hurtbox_rids(stickman),
		)
		result = trace.to_result()
		path = trace.points
		last_fire_path = path
	else:
		result = Hitscan.cast(
			space,
			origin,
			direction,
			record.data.max_range,
			Hitscan.get_hurtbox_rids(stickman),
		)
	var fire: WeaponMessages.Fire = WeaponMessages.Fire.new()
	fire.player_id = player_id
	fire.life_id = _players.get_life_id(player_id)
	fire.weapon_id = record.weapon_id
	fire.shot_seq = _shot_seq.get(player_id, 0) % MAX_SHOT_SEQ + 1
	fire.pellet = pellet
	fire.burst = burst
	fire.origin = origin
	fire.direction = direction
	fire.distance = result.distance
	fire.victim_id = result.victim_id
	fire.victim_life = result.victim_life
	_shot_seq[player_id] = fire.shot_seq
	_own_shots[_shot_key(player_id, fire.shot_seq)] = true
	if pellet == 0 and not record.data.infinite_ammo:
		# Una bala mas en el aire: hasta que el host la anuncie se descuenta de la municion que se cree.
		record.pending_rounds[fire.shot_seq] = Engine.get_physics_frames()
	if path.is_empty():
		_show_shot(origin, result.point, pellet == 0, result.blocked, record.data)
	else:
		_show_path(origin, path, pellet == 0, result.blocked, record.data)
	shot_triggered.emit(player_id, fire.shot_seq)
	NetManager.send_request(Protocol.Request.WEAPON_FIRE, WeaponMessages.encode_fire_request(fire))


## Abre la rafaga de un jugador propio con su primera bala ya disparada.
func _start_burst(player_id: int, record: Record) -> void:
	var burst: BurstShooter = BurstShooter.new()
	burst.weapon_id = record.weapon_id
	burst.index = 1
	burst.next_tick = Engine.get_physics_frames() + record.data.burst_interval_ticks
	burst.ammo_left = get_predicted_ammo(record.weapon_id)
	_bursts[player_id] = burst


## Una rafaga en curso saca su siguiente bala a su hora. Devuelve true si la rafaga sigue abierta
## (entonces este tick no se atiende al gatillo); se cierra sola al sacar la ultima bala, al cambiar
## de arma, al levantar el escudo, sin municion o si el jugador estuvo aturdido y llega tarde.
func _step_burst(player_id: int, stickman: Stickman, weapon_id: int) -> bool:
	var burst: BurstShooter = _bursts.get(player_id)
	if burst == null:
		return false
	var record: Record = _records.get(weapon_id)
	var frames: int = Engine.get_physics_frames()
	var closed: bool = (
		record == null or burst.weapon_id != weapon_id or not record.data.is_burst()
		or burst.index >= record.data.burst_count or stickman.is_shielding()
		or frames > burst.next_tick + BURST_LATE_TICKS
		or (burst.ammo_left <= 0 and not record.data.infinite_ammo)
	)
	if closed:
		_bursts.erase(player_id)
		return false
	if frames < burst.next_tick:
		return true
	_fire(player_id, stickman, record, burst.index)
	burst.index += 1
	burst.ammo_left -= 1
	burst.next_tick += record.data.burst_interval_ticks
	if burst.index >= record.data.burst_count:
		_bursts.erase(player_id)
	return true


## De donde sale la bala de un jugador que apunta hacia `direction`: la boca del canon del arma que
## lleva, con la empunadura en su mano. Vector2.INF si no lleva arma o no esta en juego.
func get_shot_origin(player_id: int, direction: Vector2) -> Vector2:
	var record: Record = _records.get(get_held_weapon_id(player_id))
	var hand: Vector2 = get_hand_position(player_id)
	if record == null or not hand.is_finite():
		return Vector2.INF
	var node: Node2D = _players.get_player_node(player_id)
	var left: bool = HeldWeapon.is_facing_left(node)
	if absf(direction.x) > Stickman.AIM_SIDE_DEADZONE:
		left = direction.x < 0.0
	# "Arriba" del arma: la empunadura siempre queda hacia abajo, mire a donde mire.
	var up: Vector2 = Vector2(direction.y, -direction.x) * (-1.0 if left else 1.0)
	var muzzle: Vector2 = record.data.muzzle_offset
	return hand + direction * muzzle.x - up * muzzle.y


func _shot_key(player_id: int, shot_seq: int) -> int:
	return (player_id << 16) | shot_seq


## Lo que se ve y se oye de una bala de `from` a `to`: el trazo, el fogonazo y el disparo si sale
## de un canon (`from_muzzle`), y una chispa donde da (`impact`). El disparo es el del arma (SfxGuns).
func _show_shot(
	from: Vector2,
	to: Vector2,
	from_muzzle: bool,
	impact: bool,
	weapon: WeaponData = null,
) -> void:
	_shot_fx.show_shot(from, to, from_muzzle)
	if from_muzzle:
		_play_sound(SfxGuns.get_shot_sound(weapon), from.x)
	if impact:
		FxRig.spawn_burst(IMPACT_KIND, to, Color.WHITE, (from - to).normalized())


## Lo mismo para una bala que rebota: un trazo por tramo, chispa en cada rebote y donde acaba, y un
## "ping" suave en cada rebote, uno tras otro segun lo que ha recorrido la bala.
func _show_path(
	origin: Vector2,
	points: PackedVector2Array,
	from_muzzle: bool,
	impact: bool,
	weapon: WeaponData = null,
) -> void:
	var from: Vector2 = origin
	var travelled: float = 0.0
	for index: int in points.size():
		var to: Vector2 = points[index]
		_shot_fx.show_shot(from, to, from_muzzle and index == 0)
		if index < points.size() - 1 or impact:
			FxRig.spawn_burst(IMPACT_KIND, to, Color.WHITE, (from - to).normalized())
		travelled += from.distance_to(to)
		if from_muzzle and index < points.size() - 1:
			_play_sound(
				SfxGuns.BOUNCER_PING,
				to.x,
				SfxGuns.PING_VOLUME_DB,
				minf(travelled / SfxGuns.PING_SPEED, SfxGuns.PING_MAX_DELAY),
			)
		from = to
	if from_muzzle:
		_play_sound(SfxGuns.get_shot_sound(weapon), origin.x)


## La explosion diminuta de una bala (pistola dorada), en todos los procesos.
func _show_blast(point: Vector2) -> void:
	FxRig.spawn_burst(BLAST_KIND, point, BLAST_COLOR, Vector2.UP)
	_play_sound(SfxGuns.EXPLOSION_SMALL, point.x)


func _play_sound(
	sound: StringName,
	world_x: float,
	volume_db: float = 0.0,
	delay_s: float = 0.0,
) -> void:
	var sfx: SfxPlayer = get_node_or_null("../SfxPlayer") as SfxPlayer
	if sfx != null:
		sfx.play(sound, world_x, volume_db, delay_s)


## El nodo que dibuja los trazos de las balas.
func get_shot_fx() -> ShotFx:
	return _shot_fx


## El nodo que ensena la municion junto a los paneles del HUD, o null si no hay HUD (pruebas).
func get_ammo_hud() -> AmmoHud:
	return _ammo_hud


## Aviso de "sin balas" sobre la cabeza de los jugadores de este PC, o null si aun no existe.
func get_empty_marker() -> EmptyGunMarker:
	return _empty_marker


## Crea el numero de municion del HUD en cuanto existe el HUD de Main: como hermano suyo y justo
## encima, para que quede por debajo de los menus igual que el.
func _ensure_ammo_hud() -> void:
	if is_instance_valid(_ammo_hud):
		return
	var main: Main = get_parent() as Main
	if main != null and not is_instance_valid(_empty_marker):
		_empty_marker = EmptyGunMarker.create(self, _players, main.get_router())
		add_child(_empty_marker)
	var hud: Hud = main.get_hud() if main != null else null
	if hud == null or hud.get_parent() == null:
		return
	_ammo_hud = AmmoHud.create(hud, self)
	hud.get_parent().add_child(_ammo_hud)
	hud.get_parent().move_child(_ammo_hud, hud.get_index() + 1)


## (Pruebas) Todo lo que este proceso sabe de un arma, o null si no existe.
func get_record_for_tests(weapon_id: int) -> Record:
	return _records.get(weapon_id)

# --- Lanzadores (6d): el gatillo, la validacion y la municion. El resto, en ProjectileAuthority ---


## El nodo de los proyectiles y sus explosiones.
func get_projectiles() -> ProjectileAuthority:
	return _projectiles


## Verdadero si esa arma se usa con el gatillo (dispara balas o proyectiles).
func _has_trigger(weapon: WeaponData) -> bool:
	return weapon.kind == WeaponData.Kind.HITSCAN or weapon.kind == WeaponData.Kind.LAUNCHER


## El disparo de un lanzador: se lo pide al host, que es quien crea el proyectil.
func _launch(
	player_id: int,
	stickman: Stickman,
	record: Record,
	origin: Vector2,
	aim: Vector2,
) -> void:
	var space: PhysicsDirectSpaceState2D = stickman.get_world_2d().direct_space_state
	var from: Vector2 = origin
	# Del pecho a la boca del canon: si ahi hay pared (el brazo asoma al otro lado, o el canon esta
	# metido en ella), el proyectil sale del pecho y da en esa pared.
	if is_finite(Hitscan.get_wall_distance(space, stickman.get_aim_origin(), origin)):
		from = stickman.get_aim_origin()
	var shot_seq: int = _shot_seq.get(player_id, 0) % MAX_SHOT_SEQ + 1
	_shot_seq[player_id] = shot_seq
	shot_triggered.emit(player_id, shot_seq)
	_projectiles.request_launch(player_id, record.weapon_id, shot_seq, from, aim)


## (Host) Valida la peticion de disparar un lanzador. Si no vale la descarta (y cuenta el motivo)
## y devuelve -1. Si vale abre la cadencia del arma y devuelve la municion ABSOLUTA que le queda
## tras este disparo: quien llama la anuncia y la tabla cambia al aplicarla (apply_launch_ammo).
func host_accept_launch(sender: int, launch: ProjectileMessages.Launch) -> int:
	var now_ms: int = NetManager.now_ms()
	var reason: int = _find_holder_problem(sender, launch)
	var record: Record = _records.get(launch.weapon_id) if reason == NO_DISCARD else null
	if reason == NO_DISCARD:
		var holds: bool = (
			record != null and record.state == WeaponState.HELD
			and record.holder_id == launch.player_id
		)
		if not holds:
			reason = Discard.NOT_HOLDER
		elif not launch.direction.is_finite() or launch.direction.length_squared() < 0.0001:
			reason = Discard.BAD_DIRECTION
		elif record.data.kind != WeaponData.Kind.LAUNCHER:
			reason = Discard.NOT_A_GUN
		elif record.ammo <= 0:
			reason = Discard.NO_AMMO
		elif now_ms < record.fire_allowed_ms - FIRE_RATE_TOLERANCE_MS:
			reason = Discard.FIRE_RATE
		elif not _is_near_hand(launch.player_id, launch.origin):
			reason = Discard.ORIGIN
	if reason != NO_DISCARD:
		_discard(reason)
		return -1
	record.fire_allowed_ms = (
		maxi(record.fire_allowed_ms, now_ms - FIRE_RATE_TOLERANCE_MS)
		+ record.data.get_fire_cooldown_ms()
	)
	return record.ammo - 1


## Un disparo de lanzador aceptado por el host: la municion del arma pasa a ser la que dice.
func apply_launch_ammo(weapon_id: int, ammo: int) -> void:
	var record: Record = _records.get(weapon_id)
	if record == null:
		return
	record.ammo = ammo
	if is_instance_valid(record.held):
		record.held.ammo = ammo

# --- Host: peticiones de recoger, lanzar y disparar ---


func _on_request(sender: int, kind: int, data: PackedByteArray) -> void:
	if kind == Protocol.Request.WEAPON_PICKUP:
		_host_handle_pickup(sender, WeaponMessages.decode_pickup_request(data))
	elif kind == Protocol.Request.WEAPON_THROW:
		_host_handle_throw(sender, WeaponMessages.decode_throw_request(data))
	elif kind == Protocol.Request.WEAPON_FIRE:
		_host_handle_fire(sender, WeaponMessages.decode_fire_request(data))


func _discard(reason: int) -> void:
	_discards[reason] += 1
	request_discarded.emit(reason as Discard)


## Lo comun a todas las peticiones de un jugador sobre un arma: Discard, o NO_DISCARD si pasa.
func _find_holder_problem(sender: int, request: WeaponMessages.HolderRequest) -> int:
	if not request.valid:
		return Discard.MALFORMED
	var phase: int = MatchState.phase
	if phase != MatchState.Phase.PLAYING and phase != MatchState.Phase.ROUND_END:
		return Discard.PHASE
	if PlayerRegistry.get_owner_peer(request.player_id) != sender:
		return Discard.NOT_OWNER
	if _players.get_life_id(request.player_id) != request.life_id:
		return Discard.PLAYER_LIFE
	return NO_DISCARD


func _host_handle_pickup(sender: int, request: WeaponMessages.HolderRequest) -> void:
	var reason: int = _find_holder_problem(sender, request)
	var record: Record = _records.get(request.weapon_id) if reason == NO_DISCARD else null
	if reason == NO_DISCARD:
		if _held_by.has(request.player_id):
			reason = Discard.ALREADY_ARMED
		elif record == null or record.state != WeaponState.LOOSE or record.node == null:
			reason = Discard.NOT_LOOSE
		elif record.thrown_by != NO_PLAYER:
			reason = Discard.FLYING
		elif (
			_players.get_player_center(request.player_id).distance_to(record.node.get_center())
			> PICKUP_MAX_DISTANCE
		):
			reason = Discard.DISTANCE
	if reason != NO_DISCARD:
		_discard(reason)
		return
	var picked: WeaponMessages.Picked = WeaponMessages.Picked.new()
	picked.weapon_id = request.weapon_id
	picked.player_id = request.player_id
	picked.life_id = request.life_id
	picked.ammo = record.ammo
	NetManager.broadcast_event(Protocol.Event.WEAPON_PICKED, WeaponMessages.encode_picked(picked))


func _host_handle_throw(sender: int, request: WeaponMessages.HolderRequest) -> void:
	var reason: int = _find_holder_problem(sender, request)
	var record: Record = _records.get(request.weapon_id) if reason == NO_DISCARD else null
	if reason == NO_DISCARD:
		var holds: bool = (
			record != null and record.state == WeaponState.HELD
			and record.holder_id == request.player_id
		)
		if not holds:
			reason = Discard.NOT_HOLDER
		elif not request.direction.is_finite() or request.direction.length_squared() < 0.0001:
			reason = Discard.BAD_DIRECTION
	if reason != NO_DISCARD:
		_discard(reason)
		return
	var direction: Vector2 = request.direction.normalized()
	var hand: Vector2 = get_hand_position(request.player_id)
	var center: Vector2 = _clear_of_walls(
		_players.get_player_center(request.player_id),
		hand + direction * THROW_START_OFFSET,
	)
	var spin: float = record.data.throw_spin * (-1.0 if direction.x < 0.0 else 1.0)
	_host_broadcast_drop(
		record,
		center,
		direction.angle(),
		direction * record.data.throw_speed,
		spin,
		true,
	)


func _host_handle_fire(sender: int, fire: WeaponMessages.Fire) -> void:
	var now_ms: int = NetManager.now_ms()
	var reason: int = _find_fire_problem(sender, fire, now_ms)
	if reason != NO_DISCARD:
		_discard(reason)
		return
	var record: Record = _records[fire.weapon_id]
	var direction: Vector2 = fire.direction.normalized()
	var distance: float = minf(fire.distance, record.data.max_range)
	# Una victima que ya no esta en esa vida (acaba de reaparecer) no invalida el disparo: la bala
	# sale igual y no da a nadie.
	var victim_id: int = fire.victim_id
	if victim_id != NO_PLAYER and _players.get_life_id(victim_id) != fire.victim_life:
		victim_id = NO_PLAYER
	# Una bala que rebota: el recorrido lo calcula el host con el mundo, no el tirador.
	var path: PackedVector2Array = PackedVector2Array()
	var ended_on_world: bool = false
	if record.data.is_bouncing():
		var trace: BulletPath.Trace = _trace_for_host(fire, record.data, direction)
		distance = minf(distance, trace.length)
		path = BulletPath.cut(fire.origin, trace.points, distance)
		ended_on_world = trace.blocked and distance >= trace.length - 1.0
	if fire.pellet == 0:
		if fire.burst > 0:
			record.pellet_ammo = _gun_host.advance_burst(record.weapon_id, record.data, now_ms)
		else:
			var cooldown_ms: int = record.data.get_fire_cooldown_ms()
			record.fire_allowed_ms = (
				maxi(record.fire_allowed_ms, now_ms - FIRE_RATE_TOLERANCE_MS) + cooldown_ms
			)
			record.pellet_ammo = record.ammo if record.data.infinite_ammo else record.ammo - 1
			_gun_host.begin_burst(record.weapon_id, record.data, record.pellet_ammo, now_ms)
		record.pellets_left = record.data.pellets - 1
	else:
		record.pellets_left -= 1
	var shot: WeaponMessages.Shot = WeaponMessages.Shot.new()
	shot.weapon_id = fire.weapon_id
	shot.player_id = fire.player_id
	shot.impact = (
		victim_id != NO_PLAYER or ended_on_world
		or (path.is_empty() and distance < record.data.max_range - 1.0)
	)
	shot.follow_up = fire.pellet > 0
	shot.shot_seq = fire.shot_seq
	shot.ammo = record.pellet_ammo
	shot.origin = fire.origin
	shot.direction = direction
	shot.distance = distance
	shot.victim_id = victim_id
	shot.points = path
	NetManager.broadcast_event(Protocol.Event.WEAPON_SHOT, WeaponMessages.encode_shot(shot))
	if record.data.has_blast() and shot.impact:
		blast_hits_opened += GunHost.host_blast(
			_combat,
			_players,
			(_entities as Node2D).get_world_2d().direct_space_state,
			record.data,
			fire.player_id,
			fire.shot_seq,
			shot.get_end(),
			direction,
			victim_id,
		)
	if record.data.object_push > 0.0:
		_host_push_loose_weapon(fire.origin, shot.get_end(), record.data.object_push)
	# Las piezas del nivel que reaccionan a las balas (cajas fisicas, barriles...): el recorrido entero
	# y si acaba en el mundo (y no en un jugador ni en el aire).
	var traps: TrapAuthority = get_node_or_null("../TrapAuthority") as TrapAuthority
	if traps != null:
		var line: PackedVector2Array = PackedVector2Array([fire.origin])
		line.append_array(path if not path.is_empty() else PackedVector2Array([shot.get_end()]))
		traps.host_notice_bullet(
			line,
			record.data.damage,
			fire.player_id,
			victim_id == NO_PLAYER and shot.impact,
		)
	if victim_id == NO_PLAYER:
		return
	var info: ShotInfo = ShotInfo.new()
	info.shooter_id = fire.player_id
	info.victim_id = victim_id
	info.weapon_id = fire.weapon_id
	info.data = record.data
	info.shot_seq = fire.shot_seq
	info.direction = BulletPath.get_last_direction(fire.origin, path, direction)
	info.hit_position = shot.get_end()
	# A quien se dispara a si mismo con una bala que rebota no le devuelve la bala su escudo.
	var attacker_id: int = fire.player_id if victim_id != fire.player_id else -1
	var hit_id: int = _combat.host_open_hit(
		_make_shot_spec(info, attacker_id, victim_id, Protocol.HitSource.SHOT, info.direction),
	)
	if hit_id > 0:
		shot_hits_opened += 1
		if attacker_id >= 0:
			_shot_hits[hit_id] = info


## Por que no vale un disparo (Discard), o NO_DISCARD si vale. No cambia nada.
func _find_fire_problem(sender: int, fire: WeaponMessages.Fire, now_ms: int) -> int:
	var reason: int = _find_holder_problem(sender, fire)
	if reason != NO_DISCARD:
		return reason
	var record: Record = _records.get(fire.weapon_id)
	var holds: bool = (
		record != null and record.state == WeaponState.HELD and record.holder_id == fire.player_id
	)
	if not holds:
		return Discard.NOT_HOLDER
	if not fire.direction.is_finite() or fire.direction.length_squared() < 0.0001:
		return Discard.BAD_DIRECTION
	if record.data.kind != WeaponData.Kind.HITSCAN:
		return Discard.NOT_A_GUN
	if fire.pellet > 0:
		# Un perdigon mas del disparo en curso: ni municion ni cadencia, solo su orden.
		var expected: int = record.data.pellets - record.pellets_left
		if record.pellets_left <= 0 or fire.pellet != expected:
			return Discard.PELLET
	elif fire.burst > 0:
		# Una bala de rafaga que no sigue a la primera: ni cadencia ni municion propias (ver GunHost).
		if not _gun_host.is_follow_up_valid(record.weapon_id, record.data, fire.burst, now_ms):
			return Discard.BURST
	else:
		if record.ammo <= 0 and not record.data.infinite_ammo:
			return Discard.NO_AMMO
		if now_ms < record.fire_allowed_ms - FIRE_RATE_TOLERANCE_MS:
			return Discard.FIRE_RATE
	if not _is_near_hand(fire.player_id, fire.origin):
		return Discard.ORIGIN
	var direction: Vector2 = fire.direction.normalized()
	var distance: float = minf(fire.distance, record.data.max_range)
	if record.data.is_bouncing():
		return _find_path_problem(fire, record.data, direction, distance)
	if fire.victim_id != NO_PLAYER:
		if fire.victim_id == fire.player_id or not PlayerRegistry.is_joined(fire.victim_id):
			return Discard.VICTIM_FAR
		# Solo si esa victima sigue en juego en esa vida: si no, la bala sale sin dar a nadie.
		if _players.get_life_id(fire.victim_id) == fire.victim_life:
			var off_line: float = Hitscan.get_distance_to_ray(
				fire.origin,
				direction,
				record.data.max_range,
				_players.get_player_center(fire.victim_id),
			)
			var along_error: float = absf(
				(_players.get_player_center(fire.victim_id) - fire.origin).dot(direction) - distance
			)
			if off_line > SHOT_VICTIM_TOLERANCE or along_error > SHOT_VICTIM_TOLERANCE:
				return Discard.VICTIM_FAR
	var space: PhysicsDirectSpaceState2D = (_entities as Node2D).get_world_2d().direct_space_state
	var wall: float = Hitscan.get_wall_distance(
		space,
		fire.origin,
		fire.origin + direction * distance,
	)
	if wall < distance - SHOT_WALL_TOLERANCE:
		return Discard.BLOCKED
	return NO_DISCARD


## (Host) Una bala que empuja (laser) da con la primera arma suelta que cruza en su camino: se le suma
## una velocidad hacia donde iba la bala y todos los procesos lo saben (WEAPON_DROPPED sin dueno).
func _host_push_loose_weapon(from: Vector2, to: Vector2, push: float) -> void:
	var space: PhysicsDirectSpaceState2D = (_entities as Node2D).get_world_2d().direct_space_state
	var loose: LooseWeapon = GunHost.find_loose_weapon(space, from, to)
	if loose == null or not _records.has(loose.weapon_id):
		return
	var record: Record = _records[loose.weapon_id]
	if record.state != WeaponState.LOOSE or record.thrown_by != NO_PLAYER:
		return
	# Hacia donde iba la bala, pero nunca hacia el suelo (el choque se comeria el empuje con el
	# rozamiento) y con un saltito para que se deslice libre.
	var heading: Vector2 = (to - from).normalized()
	var velocity: Vector2 = Vector2(heading.x, minf(heading.y, 0.0) - PUSH_HOP).normalized() * push
	# El mismo despertar que el de un arma sin apoyo (_host_wake_unsupported): vuelve a quedar
	# suelta donde esta, con su velocidad mas el empujon. Cuando se pare se volvera a mirar su apoyo.
	record.woke_at = Vector2.INF
	record.support_known = false
	_host_broadcast_drop(
		record,
		loose.get_center(),
		loose.get_angle(),
		loose.get_linear_velocity() + velocity,
		loose.get_angular_velocity(),
		false,
	)
	objects_pushed += 1


## (Host) El recorrido de una bala que rebota tal como lo ve el host: solo con el mundo solido.
func _trace_for_host(
	fire: WeaponMessages.Fire,
	weapon: WeaponData,
	direction: Vector2,
) -> BulletPath.Trace:
	var space: PhysicsDirectSpaceState2D = (_entities as Node2D).get_world_2d().direct_space_state
	var none: Array[RID] = []
	return BulletPath.trace(
		space,
		fire.origin,
		direction,
		weapon.max_range,
		weapon.bounces,
		none,
		false,
	)


## (Host) Por que no vale un disparo que rebota (Discard), o NO_DISCARD: no puede haber llegado mas
## lejos de lo que llega el recorrido que ve el host, y la victima que dice el tirador tiene que
## estar cerca del punto del recorrido al que dice haber llegado. Darse a si mismo solo vale despues
## de al menos un rebote.
func _find_path_problem(
	fire: WeaponMessages.Fire,
	weapon: WeaponData,
	direction: Vector2,
	distance: float,
) -> int:
	var trace: BulletPath.Trace = _trace_for_host(fire, weapon, direction)
	if distance > trace.length + SHOT_WALL_TOLERANCE:
		return Discard.BLOCKED
	if fire.victim_id == NO_PLAYER:
		return NO_DISCARD
	if not PlayerRegistry.is_joined(fire.victim_id):
		return Discard.VICTIM_FAR
	if fire.victim_id == fire.player_id:
		var first_leg: float = fire.origin.distance_to(trace.points[0])
		if trace.bounces < 1 or distance <= first_leg + 1.0:
			return Discard.VICTIM_FAR
	if _players.get_life_id(fire.victim_id) == fire.victim_life:
		var at: Vector2 = BulletPath.get_point_at(
			fire.origin,
			trace.points,
			minf(distance, trace.length),
		)
		if _players.get_player_center(fire.victim_id).distance_to(at) > SHOT_VICTIM_TOLERANCE:
			return Discard.VICTIM_FAR
	return NO_DISCARD


## (Host) Verdadero si `origin` queda a FIRE_ORIGIN_TOLERANCE o menos de la mano de ese jugador: la
## que el host esta viendo o, si el jugador es de otro PC, la del ultimo snapshot que mando. A un
## titere se le dibuja con 0.1 s de retraso o mas: si su dueno acaba de teletransportarse (un blink
## son 200 px) o va muy deprisa, la mano dibujada queda mas lejos que la tolerancia de donde el
## tirador ya esta, y un disparo bueno se descartaria.
func _is_near_hand(player_id: int, origin: Vector2) -> bool:
	if origin.distance_to(get_hand_position(player_id)) <= FIRE_ORIGIN_TOLERANCE:
		return true
	var driver: PuppetDriver = _relay.get_driver(player_id)
	if driver == null:
		return false
	var newest: PackedFloat32Array = driver.get_newest_pose()
	if newest.size() != StickmanView.POSE_FLOATS:
		return false
	var hand: Vector2 = HeldWeapon.get_hand(newest, SpawnManager.CONFIG)
	return origin.distance_to(hand) <= FIRE_ORIGIN_TOLERANCE


## El golpe de una bala (la del disparo o la devuelta), con los numeros del arma.
func _make_shot_spec(
	info: ShotInfo,
	attacker_id: int,
	victim_id: int,
	source: int,
	direction: Vector2,
) -> CombatAuthority.HitSpec:
	var spec: CombatAuthority.HitSpec = CombatAuthority.HitSpec.new()
	spec.attacker_id = attacker_id
	spec.victim_id = victim_id
	spec.victim_life = _players.get_life_id(victim_id)
	spec.source = source
	spec.source_id = info.data.id
	spec.seq = info.shot_seq
	spec.hit_position = info.hit_position
	spec.damage = info.data.damage
	spec.base_knockback = info.data.base_knockback
	spec.knockback_growth = info.data.knockback_growth
	spec.angle_degrees = info.data.angle_degrees
	# La victima sale hacia donde iba la bala; si iba en vertical, alejandose de quien se la mando.
	if absf(direction.x) > Stickman.AIM_SIDE_DEADZONE:
		spec.facing = 1 if direction.x > 0.0 else -1
	else:
		var from_x: float = (
			_players.get_player_center(attacker_id).x if attacker_id >= 0 else info.hit_position.x
		)
		spec.facing = 1 if _players.get_player_center(victim_id).x >= from_x else -1
	return spec


## (Host) Se cerro un golpe. Si era un disparo y el escudo de la victima lo devolvio, la bala
## vuelve en el siguiente tick (aqui no se difunde nada: se esta cerrando el golpe).
func _on_host_hit_closed(hit: Protocol.HitEvent, result: int) -> void:
	var info: ShotInfo = _shot_hits.get(hit.hit_id)
	if info == null:
		return
	_shot_hits.erase(hit.hit_id)
	if result == Protocol.HitResult.REFLECTED:
		_reflections.append(info)


## (Host) Lanza de vuelta las balas que un escudo devolvio: desde donde dieron, por la misma linea
## y hacia atras. Lo primero que toque (sin contar a quien la devolvio): si es un jugador -el
## tirador, casi siempre-, se le abre un golpe con el mismo dano. Una bala devuelta no se vuelve a
## devolver (CombatAuthority._decide): contra otro escudo se queda en PARRIED.
func _host_reflect_shots() -> void:
	if _reflections.is_empty():
		return
	var batch: Array[ShotInfo] = _reflections.duplicate()
	_reflections.clear()
	var space: PhysicsDirectSpaceState2D = (_entities as Node2D).get_world_2d().direct_space_state
	for info: ShotInfo in batch:
		var reflector: Node2D = _players.get_player_node(info.victim_id)
		if reflector == null:
			continue
		var back: Vector2 = -info.direction
		var result: Hitscan.Result = Hitscan.cast(
			space,
			info.hit_position,
			back,
			info.data.max_range,
			Hitscan.get_hurtbox_rids(reflector),
		)
		var shot: WeaponMessages.Shot = WeaponMessages.Shot.new()
		shot.weapon_id = info.weapon_id
		shot.player_id = info.victim_id
		shot.reflected = true
		shot.impact = result.blocked
		shot.shot_seq = info.shot_seq
		shot.ammo = maxi(get_ammo(info.weapon_id), 0)
		shot.origin = info.hit_position
		shot.direction = back
		shot.distance = result.distance
		shot.victim_id = result.victim_id
		NetManager.broadcast_event(Protocol.Event.WEAPON_SHOT, WeaponMessages.encode_shot(shot))
		if result.victim_id == NO_PLAYER:
			continue
		var returned: ShotInfo = ShotInfo.new()
		returned.data = info.data
		returned.shot_seq = info.shot_seq
		returned.hit_position = result.point
		var spec: CombatAuthority.HitSpec = _make_shot_spec(
			returned,
			info.victim_id,
			result.victim_id,
			Protocol.HitSource.REFLECTED_SHOT,
			back,
		)
		if _combat.host_open_hit(spec) > 0:
			reflected_hits_opened += 1


## `to` si entre `from` y `to` no hay mundo solido; si lo hay, `from` (un arma que saliera del otro
## lado de una pared, o dentro de ella, la atravesaria).
func _clear_of_walls(from: Vector2, to: Vector2) -> Vector2:
	var space: PhysicsDirectSpaceState2D = (_entities as Node2D).get_world_2d().direct_space_state
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
		from,
		to,
		Layers.WORLD_SOLID,
	)
	return to if space.intersect_ray(query).is_empty() else from


## (Host) Anuncia que el arma deja la mano de quien la lleva y queda suelta con ese estado.
func _host_broadcast_drop(
	record: Record,
	center: Vector2,
	angle: float,
	velocity: Vector2,
	spin: float,
	thrown: bool,
) -> void:
	var dropped: WeaponMessages.Dropped = WeaponMessages.Dropped.new()
	dropped.weapon_id = record.weapon_id
	dropped.player_id = record.holder_id
	dropped.thrown = thrown
	dropped.ammo = record.ammo
	dropped.position = center
	dropped.rotation = angle
	dropped.velocity = velocity
	dropped.spin = spin
	dropped.time_ms = roundi(_relay.get_tick_time_ms())
	NetManager.broadcast_event(
		Protocol.Event.WEAPON_DROPPED,
		WeaponMessages.encode_dropped(dropped),
	)


## (Host) Suelta las armas cuyo dueno desaparecio desde el tick anterior, donde estaba su mano.
func _host_drop_orphans() -> void:
	if _orphans.is_empty():
		return
	var batch: PackedInt32Array = _orphans.duplicate()
	_orphans.clear()
	for weapon_id: int in batch:
		var record: Record = _records.get(weapon_id)
		if record == null or record.state != WeaponState.HELD:
			continue
		# Si su dueno sigue en la vida con la que la recogio, no ha desaparecido: nada que soltar.
		if _players.get_life_id(record.holder_id) == record.holder_life:
			continue
		_host_broadcast_drop(record, record.last_position, 0.0, Vector2.ZERO, 0.0, false)


## (Host) Apunta donde lleva cada jugador su arma: es donde quedara si su dueno desaparece.
func _host_track_holders() -> void:
	for player_id: int in _held_by:
		var record: Record = _records.get(_held_by[player_id])
		var hand: Vector2 = get_hand_position(player_id)
		if record != null and hand.is_finite():
			record.last_position = hand


## (Host) Un tick de un arma lanzada: si toca a otro jugador, abre el golpe; deja de hacer dano al
## dar a alguien, al tocar el mundo o cuando pasa su tiempo.
func _host_step_thrown(record: Record, now_ms: int) -> void:
	var node: LooseWeapon = record.node
	for hurtbox: Hurtbox in node.host_pop_touches():
		var victim_id: int = hurtbox.player_id
		if victim_id == record.thrown_by or record.touched.has(victim_id):
			continue
		if not hurtbox.is_targetable():
			continue
		record.touched[victim_id] = true
		var spec: CombatAuthority.HitSpec = CombatAuthority.HitSpec.new()
		spec.attacker_id = record.thrown_by
		spec.victim_id = victim_id
		spec.victim_life = hurtbox.life_id
		spec.source = Protocol.HitSource.THROWN_WEAPON
		spec.source_id = record.data.id
		spec.seq = record.weapon_id
		spec.facing = _get_throw_side(record, victim_id)
		spec.hit_position = node.get_center()
		spec.damage = record.data.throw_damage
		spec.base_knockback = record.data.throw_base_knockback
		spec.knockback_growth = record.data.throw_knockback_growth
		spec.angle_degrees = record.data.throw_angle_degrees
		# Si el golpe no se abre (victima invencible, de otra vida...), el arma sigue su camino.
		if _combat.host_open_hit(spec) > 0:
			thrown_hits_opened += 1
			node.host_bounce_back()
			_host_make_safe(record, WeaponMessages.SafeReason.HIT)
			return
	if node.get_first_contact_tick() >= 0:
		_host_make_safe(record, WeaponMessages.SafeReason.LANDED)
	elif now_ms >= record.thrown_until_ms:
		_host_make_safe(record, WeaponMessages.SafeReason.TIMEOUT)


## Hacia que lado sale la victima de un arma lanzada: hacia donde va el arma o, si casi no se mueve
## en horizontal, hacia el lado contrario a quien la lanzo.
func _get_throw_side(record: Record, victim_id: int) -> int:
	var speed_x: float = record.node.get_linear_velocity().x
	if absf(speed_x) >= THROW_SIDE_MIN_SPEED:
		return 1 if speed_x > 0.0 else -1
	var thrower_x: float = _players.get_player_center(record.thrown_by).x
	return 1 if _players.get_player_center(victim_id).x >= thrower_x else -1


func _host_make_safe(record: Record, reason: int) -> void:
	NetManager.broadcast_event(
		Protocol.Event.WEAPON_SAFE,
		WeaponMessages.encode_safe(record.weapon_id, reason),
	)

# --- Host: aparicion ---


func _host_step_spawner(now_ms: int) -> void:
	if not spawning_enabled or MatchState.phase != MatchState.Phase.PLAYING:
		return
	var due_ms: int = _spawner_logic.get_next_ms()
	if due_ms == WeaponSpawner.NO_TIME or now_ms < due_ms - SPAWN_LEAD_MS:
		return
	spawn_attempts += 1
	if not _director.is_random():
		_host_director_attempt(due_ms)
		return
	_spawner_logic.advance()
	var level: Level = _loader.get_level()
	if level == null or get_loose_count() >= MAX_LOOSE:
		spawns_skipped += 1
		return
	var weapon: WeaponData = _spawner_logic.pick_weapon(ContentDB.get_weapons())
	if weapon == null:
		spawns_skipped += 1
		return
	var center: Vector2 = _spawner_logic.pick_drop_position(
		level,
		WeaponSpawner.get_drop_margin(weapon),
	)
	if not center.is_finite():
		spawns_skipped += 1
		return
	host_spawn_weapon(weapon.id, center, due_ms)


## El director de armas atiende este intento: suelta, aplaza o se lo salta (WeaponDirectorNode.Plan).
func _host_director_attempt(due_ms: int) -> void:
	var plan: WeaponDirectorNode.Plan = _director.host_attempt(
		due_ms,
		_loader.get_level(),
		get_loose_count() >= MAX_LOOSE,
	)
	if plan.action == WeaponDirectorNode.Action.SKIP:
		spawns_skipped += 1
	elif plan.action == WeaponDirectorNode.Action.DROP:
		host_spawn_weapon(plan.weapon_id, plan.center, due_ms)


## El director de armas (modo, ultima decision, contadores).
func get_director() -> WeaponDirectorNode:
	return _director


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
			_host_wake_unsupported(record)
			continue
		if level != null and not level.blast_rect.has_point(node.get_center()):
			host_remove_weapon(weapon_id, WeaponMessages.GoneReason.OUT_OF_BOUNDS)
			continue
		if record.thrown_by != NO_PLAYER:
			_host_step_thrown(record, NetManager.now_ms())
		if node.host_wants_rest():
			_host_rest(record)
			continue
		kink = node.host_pop_kink() or kink
		moving.append(record)
	_host_send_state(moving, kink)


## (Host) Si un arma quieta ya no tiene nada debajo, la vuelve a soltar donde esta, parada: todos la
## ven caer otra vez. Se mira cada SUPPORT_CHECK_TICKS ticks (repartidas por numero de arma).
func _host_wake_unsupported(record: Record) -> void:
	if record.support_known or record.thrown_by != NO_PLAYER:
		return
	if (Engine.get_physics_frames() + record.weapon_id) % SUPPORT_CHECK_TICKS != 0:
		return
	var node: LooseWeapon = record.node
	if not node.is_inside_tree() or has_support(node):
		return
	record.woke_at = node.get_center()
	weapons_woken += 1
	_host_broadcast_drop(record, node.get_center(), node.get_angle(), Vector2.ZERO, 0.0, false)


## Verdadero si un arma suelta tiene mundo (solido o atravesable) justo debajo: tres rayos hacia abajo,
## desde su centro y desde cerca de cada punta, hasta SUPPORT_PROBE px por debajo de su punto mas bajo.
func has_support(node: LooseWeapon) -> bool:
	var space: PhysicsDirectSpaceState2D = node.get_world_2d().direct_space_state
	var angle: float = node.get_angle()
	var half: Vector2 = node.data.body_size * 0.5
	var below: float = absf(sin(angle)) * half.x + absf(cos(angle)) * half.y + SUPPORT_PROBE
	var axis: Vector2 = Vector2.RIGHT.rotated(angle)
	var center: Vector2 = node.get_center()
	for along: float in [-0.8, 0.0, 0.8]:
		var from: Vector2 = center + axis * half.x * along
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(
			from,
			Vector2(from.x, center.y + below),
			Layers.WORLD,
		)
		if not space.intersect_ray(query).is_empty():
			return true
	return false


## Congela el arma y avisa a todos de donde quedo.
func _host_rest(record: Record) -> void:
	# Si se desperto y se ha quedado en el mismo sitio, lo que la sostiene no se ve con los rayos:
	# no se vuelve a mirar.
	if record.woke_at.is_finite():
		record.support_known = record.node.get_center().distance_to(record.woke_at) < WAKE_SAME_SPOT
		record.woke_at = Vector2.INF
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
		Protocol.Event.WEAPON_PICKED:
			_apply_picked(WeaponMessages.decode_picked(data))
		Protocol.Event.WEAPON_DROPPED:
			_apply_dropped(WeaponMessages.decode_dropped(data))
		Protocol.Event.WEAPON_SAFE:
			_apply_safe(WeaponMessages.decode_safe(data))
		Protocol.Event.WEAPON_SHOT:
			_apply_shot(WeaponMessages.decode_shot(data))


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
	_play_sound(SfxGuns.WEAPON_DROP, rest.position.x, WEAPON_DROP_VOLUME_DB, _get_rest_delay(rest))
	weapon_rested.emit(rest.weapon_id)


## Cuanto falta (s) para que el arma que se queda quieta llegue a su sitio en la pantalla de este
## proceso. El host la simula en directo (0); los demas la ven con retraso (render_ms), asi que el golpe
## contra el suelo suena cuando se ve, no cuando llega el aviso.
func _get_rest_delay(rest: WeaponMessages.Rest) -> float:
	if NetManager.is_host() or not _render_started:
		return 0.0
	return clampf(float(rest.time_ms - _render_ms) / 1000.0, 0.0, WEAPON_DROP_MAX_DELAY)


func _apply_gone(gone: WeaponMessages.Gone) -> void:
	var record: Record = _records.get(gone.weapon_id) if gone.valid else null
	if record == null:
		ignored_events += 1
		return
	_free_node(record)
	_release_holder(record)
	_records.erase(gone.weapon_id)
	_early_states.erase(gone.weapon_id)
	weapon_gone.emit(gone.weapon_id, gone.reason)


## Un jugador recoge un arma suelta: desaparece del suelo y aparece en su mano.
func _apply_picked(picked: WeaponMessages.Picked) -> void:
	var record: Record = _records.get(picked.weapon_id) if picked.valid else null
	if record == null or record.state == WeaponState.HELD or _held_by.has(picked.player_id):
		ignored_events += 1
		return
	_free_node(record)
	record.state = WeaponState.HELD
	record.holder_id = picked.player_id
	record.holder_life = picked.life_id
	record.ammo = picked.ammo
	record.rest = null
	record.pending_rounds.clear()
	record.thrown_by = NO_PLAYER
	record.last_position = _players.get_player_center(picked.player_id)
	_held_by[picked.player_id] = picked.weapon_id
	_pickup_asked.erase(picked.player_id)
	_play_sound(SfxGuns.WEAPON_PICK, record.last_position.x)
	# El arma en la mano cuelga del nodo del jugador (si este proceso lo tiene en esa vida).
	var node: Node2D = _players.get_player_node(picked.player_id)
	if node != null and _players.get_life_id(picked.player_id) == picked.life_id:
		record.held = HeldWeapon.create(picked.weapon_id, record.data, SpawnManager.CONFIG)
		record.held.ammo = picked.ammo
		node.add_child(record.held)
		var stickman: Stickman = node as Stickman
		if stickman != null:
			stickman.set_held_weapon(record.data)
	weapon_picked.emit(picked.weapon_id, picked.player_id)


## Un arma deja la mano de quien la llevaba y vuelve a estar suelta, lanzada o no. Tambien, sin
## dueno (-1) y sin lanzar, un arma suelta que el host vuelve a poner en marcha desde donde esta:
## porque se quedo sin apoyo (_host_wake_unsupported: cae otra vez) o porque una bala la empujo
## (_host_push_loose_weapon, laser: sale con la velocidad que le da el host). Es el unico despertar.
func _apply_dropped(dropped: WeaponMessages.Dropped) -> void:
	var record: Record = _records.get(dropped.weapon_id) if dropped.valid else null
	var wake: bool = (
		record != null and record.state == WeaponState.LOOSE
		and dropped.player_id < 0 and not dropped.thrown
	)
	if record == null or (record.state != WeaponState.HELD and not wake):
		ignored_events += 1
		return
	var holder_id: int = record.holder_id
	_release_holder(record)
	if dropped.thrown:
		_play_sound(SfxGuns.WEAPON_THROW, dropped.position.x)
	if wake:
		_free_node(record)
	else:
		# Suelta de una mano (lanzada o no): donde quede quieta se volvera a mirar su apoyo.
		record.support_known = false
		record.woke_at = Vector2.INF
	record.state = WeaponState.LOOSE
	record.ammo = dropped.ammo
	record.rest = null
	record.pending_rounds.clear()
	record.spawn_position = dropped.position
	record.appear_ms = dropped.time_ms
	record.appeared_ms = NetManager.now_ms()
	record.drop_velocity = dropped.velocity
	record.thrown_by = holder_id if dropped.thrown else NO_PLAYER
	record.thrown_until_ms = dropped.time_ms + THROWN_MAX_MS
	record.touched.clear()
	if NetManager.is_host():
		record.node = LooseWeapon.create_simulated(
			dropped.weapon_id,
			record.data,
			dropped.position,
			dropped.rotation,
			dropped.velocity,
			dropped.spin,
		)
		record.node.host_set_thrown(record.thrown_by)
	else:
		record.node = LooseWeapon.create_mirrored(
			dropped.weapon_id,
			record.data,
			dropped.time_ms,
			dropped.position,
			dropped.rotation,
		)
		record.node.thrown_by = record.thrown_by
		_flush_early_states(record)
	_entities.add_child(record.node)
	weapon_dropped.emit(dropped.weapon_id, holder_id, dropped.thrown)


## Un arma lanzada deja de hacer dano: ya se puede recoger.
func _apply_safe(safe: WeaponMessages.Gone) -> void:
	var record: Record = _records.get(safe.weapon_id) if safe.valid else null
	if record == null or record.thrown_by == NO_PLAYER:
		ignored_events += 1
		return
	record.thrown_by = NO_PLAYER
	if record.node != null:
		if record.node.is_simulated():
			record.node.host_set_thrown(NO_PLAYER)
		else:
			record.node.thrown_by = NO_PLAYER
	weapon_safe.emit(safe.weapon_id, safe.reason)


## Un disparo aceptado por el host (o una bala devuelta por un escudo): la municion pasa a ser la
## que dice el evento y, salvo en el proceso que ya lo dibujo al apretar el gatillo, se ve y se oye.
func _apply_shot(shot: WeaponMessages.Shot) -> void:
	if not shot.valid:
		ignored_events += 1
		return
	var record: Record = _records.get(shot.weapon_id)
	if record != null and not shot.reflected:
		record.ammo = shot.ammo
		if is_instance_valid(record.held):
			record.held.ammo = shot.ammo
	if shot.reflected:
		reflected_seen += 1
	else:
		shots_seen += 1
	var own: bool = (
		not shot.reflected and _own_shots.erase(_shot_key(shot.player_id, shot.shot_seq))
	)
	if own and record != null:
		record.pending_rounds.erase(shot.shot_seq)
	if not own:
		var weapon: WeaponData = record.data if record != null else null
		if shot.points.is_empty():
			_show_shot(
				shot.origin,
				shot.get_end(),
				not shot.reflected and not shot.follow_up,
				shot.impact,
				weapon,
			)
		else:
			_show_path(shot.origin, shot.points, not shot.follow_up, shot.impact, weapon)
	if record != null and not shot.reflected and shot.impact and record.data.has_blast():
		_show_blast(shot.get_end())
	shot_fired.emit(shot)


## El arma deja de estar en la mano de nadie: se quita su dibujo y su dueno vuelve a los punos.
func _release_holder(record: Record) -> void:
	if record.holder_id == NO_PLAYER:
		return
	if is_instance_valid(record.held):
		record.held.get_parent().remove_child(record.held)
		record.held.queue_free()
	record.held = null
	if _held_by.get(record.holder_id, WeaponMessages.NO_WEAPON) == record.weapon_id:
		_held_by.erase(record.holder_id)
		# Solo si su stickman sigue siendo el de la vida que la recogio.
		var stickman: Stickman = _players.get_stickman(record.holder_id)
		if stickman != null and _players.get_life_id(record.holder_id) == record.holder_life:
			stickman.set_held_weapon(null)
	record.holder_id = NO_PLAYER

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
		_release_holder(record)
	_records.clear()
	_early_states.clear()
	_held_by.clear()
	_pickup_asked.clear()
	_orphans.clear()
	_fire_ready_tick.clear()
	_own_shots.clear()
	_shot_hits.clear()
	_reflections.clear()
	_bursts.clear()
	_gun_host.clear()
	if _shot_fx != null:
		_shot_fx.clear()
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
	pickups_requested = 0
	throws_requested = 0
	thrown_hits_opened = 0
	shots_triggered = 0
	dry_clicks = 0
	shots_seen = 0
	reflected_seen = 0
	shot_hits_opened = 0
	reflected_hits_opened = 0
	blast_hits_opened = 0
	objects_pushed = 0
	_shot_seq.clear()
	_discards.fill(0)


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
	## Vida del jugador que la lleva (la que tenia al recogerla).
	var holder_life: int = 0
	## El dibujo del arma en la mano de quien la lleva, en este proceso (o null).
	var held: HeldWeapon = null
	## Jugador que la lanzo mientras va lanzada (hace dano), o NO_PLAYER.
	var thrown_by: int = NO_PLAYER
	## (Host) Hora de red a la que deja de estar lanzada aunque no toque nada.
	var thrown_until_ms: int = 0
	## (Host) Jugadores a los que esta arma lanzada ya toco en este lanzamiento.
	var touched: Dictionary[int, bool] = { }
	## (Host) Ultimo sitio donde su dueno la llevaba: ahi queda si su dueno desaparece.
	var last_position: Vector2 = Vector2.ZERO
	## Velocidad con la que quedo suelta la ultima vez que dejo una mano.
	var drop_velocity: Vector2 = Vector2.ZERO
	## (Host) Hora de red desde la que acepta su siguiente disparo.
	var fire_allowed_ms: int = 0
	## (Host) Perdigones que faltan por llegar del disparo en curso, y la municion que anuncian.
	var pellets_left: int = 0
	var pellet_ammo: int = 0
	## (Tirador) Balas disparadas aqui que el host aun no ha anunciado: numero de disparo -> tick.
	var pending_rounds: Dictionary[int, int] = { }
	## (Host) Donde se desperto por quedarse sin apoyo (INF si no), y si ya se sabe que donde esta
	## quieta tiene apoyo aunque los rayos no lo vean (ver _host_rest).
	var woke_at: Vector2 = Vector2.INF
	var support_known: bool = false


## (Proceso del tirador) La rafaga que sigue saliendo de un jugador propio: las balas que faltan.
class BurstShooter:
	extends RefCounted

	var weapon_id: int = 0
	## Orden de la bala que toca ahora (1 = la segunda).
	var index: int = 1
	## Tick de fisica en que le toca.
	var next_tick: int = 0
	## Municion que queda (segun este proceso) tras las balas ya disparadas.
	var ammo_left: int = 0


## (Host) Un disparo que dio a alguien, mientras su golpe no se cierra (por si el escudo lo devuelve).
class ShotInfo:
	extends RefCounted

	var shooter_id: int = NO_PLAYER
	## A quien dio (y quien devolvera la bala, si su escudo la devuelve).
	var victim_id: int = NO_PLAYER
	var weapon_id: int = 0
	var data: WeaponData = null
	var shot_seq: int = 0
	## Hacia donde iba la bala (unitaria) y donde dio.
	var direction: Vector2 = Vector2.RIGHT
	var hit_position: Vector2 = Vector2.ZERO
