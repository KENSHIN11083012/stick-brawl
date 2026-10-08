class_name Main
extends Node
## Raiz de la unica escena del juego. Abre la sesion que pidan los argumentos y deja el juego en el
## lobby (MatchState.Phase.LOBBY):
##   sin argumentos                  sesion local
##   --host [--port=N] [--bind=IP]   hostea (por defecto solo en 127.0.0.1; --bind=* para otros PCs)
##   --join=IP [--port=N]            se une a un host
##   --quick[=N]                     partida rapida, sin esperar en el lobby (ver enable_quick)
## Con --scenario no arranca nada: el escenario monta lo que necesita (o llama a start_from_args).
##
## Este nodo no decide nada de la partida: las fases las lleva RoundFlow (en el host), el nivel
## LevelLoader y los jugadores SpawnManager. Aqui solo se junta lo que depende de la fase en cada
## proceso: en el lobby se puede entrar y salir pulsando un boton (DeviceJoin) y fuera de el no;
## durante la carga y la cuenta atras la entrada esta bloqueada (InputRouter.frozen); al cargar un
## nivel se encuadra la camara; jugando, el jugador de este proceso que se sale del nivel pide otra
## vida al host. Y las teclas de prueba: K golpe, R reaparecer, F3 datos de red y, en el anfitrion,
## F5 empezar la partida, F6 cerrar la ronda y F7 cerrar la partida.
##
## La entrada no se lee aqui: InputRouter (primer hijo de este nodo) lee todos los dispositivos al
## empezar cada tick, antes que los stickmen, y este nodo solo enlaza cada jugador local que entra con
## la entrada de su dispositivo. Las teclas K y R actuan sobre el jugador de indice local 0.
##
## Si la sesion se pierde (el host se fue, no se pudo conectar, la partida ya habia empezado), se
## avisa en pantalla y se sigue en una sesion local.

## Indice local del jugador al que siguen las teclas de prueba y la ayuda en pantalla: el primero de
## este PC, que en la partida rapida es el del teclado KB1.
const LOCAL_INDEX: int = 0
## Hostear solo para esta maquina no hace saltar el aviso del Firewall de Windows.
const DEFAULT_BIND_IP: String = "127.0.0.1"
const DEFAULT_JOIN_ADDRESS: String = "127.0.0.1"
const DEBUG_KNOCKBACK: Vector2 = Vector2(900.0, -500.0)
const DEBUG_HITSTUN_SECONDS: float = 0.6
## Jugadores que espera la partida rapida de un anfitrion antes de empezar sola.
const QUICK_HOST_PLAYERS: int = 2

var _debug_input: DebugInput = DebugInput.new()
var _overlay: DebugOverlay = null
var _net_overlay: NetDebugOverlay = null
var _lives_spawned: int = 0
## "ip:puerto" de la sesion pedida, para los avisos.
var _session_target: String = ""
var _started: bool = false
var _quick: bool = false
## Jugadores que espera la partida rapida (0 = lo normal: 1 en local, QUICK_HOST_PLAYERS hosteando).
var _quick_players: int = 0
## La partida rapida aun no ha empezado en esta sesion: empezara en cuanto pueda.
var _quick_armed: bool = false

@onready var _router: InputRouter = $InputRouter as InputRouter
@onready var _device_join: DeviceJoin = $DeviceJoin as DeviceJoin
@onready var _spawn_manager: SpawnManager = $SpawnManager as SpawnManager
@onready var _level_loader: LevelLoader = $LevelLoader as LevelLoader
@onready var _round_flow: RoundFlow = $RoundFlow as RoundFlow
@onready var _relay: RagdollRelay = $RagdollRelay as RagdollRelay
@onready var _camera: FixedCamera = $CameraRig as FixedCamera
@onready var _ui: CanvasLayer = $UI as CanvasLayer


func _ready() -> void:
	_spawn_manager.player_spawned.connect(_on_player_spawned)
	_level_loader.level_loaded.connect(_on_level_loaded)
	_round_flow.start_refused.connect(_on_start_refused)
	PlayerRegistry.player_added.connect(_on_player_added)
	MatchState.phase_changed.connect(_on_phase_changed)
	_device_join.join_refused.connect(_on_join_refused)
	NetManager.session_started.connect(_on_session_started)
	NetManager.session_ended.connect(_on_session_ended)
	if not CmdArgs.has_flag("scenario"):
		start_from_args()


func _physics_process(_delta: float) -> void:
	# Los datos de red se pueden mirar aunque no haya jugador (lobby, conectando).
	if _net_overlay != null and _debug_input.just_pressed(DebugInput.KEY_NET_OVERLAY):
		_net_overlay.toggle()
	if not _started:
		return
	if _quick_armed:
		_try_quick_start()
	_poll_host_keys()
	var level: Level = _level_loader.get_level()
	if level != null and MatchState.phase == MatchState.Phase.PLAYING:
		# Cualquier jugador de este proceso que se salga del nivel pide otra vida.
		for player_id: int in PlayerRegistry.get_local_player_ids():
			var stickman: Stickman = _spawn_manager.get_stickman(player_id)
			if stickman != null and not level.blast_rect.has_point(stickman.get_center()):
				_spawn_manager.request_respawn(player_id)
	var knock: bool = _debug_input.just_pressed(DebugInput.KEY_KNOCKBACK)
	var respawn: bool = _debug_input.just_pressed(DebugInput.KEY_RESPAWN)
	if get_player() == null:
		return
	if knock:
		debug_knockback()
	if respawn:
		request_respawn()


## Abre la sesion que pidan los argumentos: --host, --join=IP o, sin ninguno, local. Con --quick[=N],
## partida rapida.
func start_from_args() -> void:
	if CmdArgs.has_flag("quick"):
		enable_quick(CmdArgs.get_int("quick", 0))
	var port: int = CmdArgs.get_int("port", Protocol.DEFAULT_PORT)
	if CmdArgs.has_flag("host"):
		var bind_ip: String = CmdArgs.get_string("bind")
		start_host_game(port, bind_ip if not bind_ip.is_empty() else DEFAULT_BIND_IP)
	elif CmdArgs.has_flag("join"):
		var address: String = CmdArgs.get_string("join")
		start_join_game(address if not address.is_empty() else DEFAULT_JOIN_ADDRESS, port)
	else:
		start_local_game()


## Partida rapida, para probar sin pasar por el lobby: el teclado KB1 de este proceso entra solo y
## el anfitrion (o la sesion local) empieza la partida en cuanto hay `players` jugadores: por
## defecto 1 en local y 2 hosteando (el anfitrion espera a que entre alguien). Solo la primera
## partida de cada sesion; despues, el lobby normal. Llamar antes de abrir la sesion.
func enable_quick(players: int = 0) -> void:
	_quick = true
	_quick_players = maxi(players, 0)


## Abre una sesion local (sin red) y queda en el lobby.
func start_local_game() -> void:
	if _begin():
		_arm_quick()


## Hostea y queda en el lobby. Si no se puede (puerto ocupado), avisa y queda en una sesion local.
func start_host_game(port: int, bind_ip: String = DEFAULT_BIND_IP) -> Error:
	if not _begin():
		return ERR_ALREADY_IN_USE
	_session_target = "%s:%d" % [bind_ip, port]
	var error: Error = NetManager.host(port, bind_ip)
	if error == OK:
		_overlay.show_notice("Hosteando en %s. Los demas entran con join.cmd" % _session_target)
	else:
		_overlay.show_notice("No se pudo hostear en %s. Sesion local." % _session_target)
	_arm_quick()
	return error


## Empieza a conectarse. Cuando el host acepta se queda en su lobby; si la conexion falla, se avisa y
## se sigue en una sesion local.
func start_join_game(address: String, port: int) -> Error:
	if not _begin():
		return ERR_ALREADY_IN_USE
	_session_target = "%s:%d" % [address, port]
	var error: Error = NetManager.join(address, port)
	if error == OK:
		_overlay.show_notice("Conectando con %s ..." % _session_target, true)
	else:
		_overlay.show_notice("No se pudo conectar con %s. Sesion local." % _session_target)
		_arm_quick()
	return error


## Pide otra vida para el jugador de teclado de este proceso (tecla R). Decide el host.
func request_respawn() -> void:
	_spawn_manager.request_respawn(get_local_player_id())


## Golpe de prueba: lanza al jugador hacia atras y lo aturde.
func debug_knockback() -> void:
	var player: Stickman = get_player()
	if player == null:
		return
	var launch: Vector2 = Vector2(-player.facing * DEBUG_KNOCKBACK.x, DEBUG_KNOCKBACK.y)
	player.apply_knockback(launch, DEBUG_HITSTUN_SECONDS, player.get_center())


## player_id del jugador de indice local 0 de este proceso, o PlayerRegistry.NO_PLAYER si no lo hay.
func get_local_player_id() -> int:
	return PlayerRegistry.find_player(NetManager.get_local_peer_id(), LOCAL_INDEX)


## Stickman del jugador de este proceso, o null si no esta en juego.
func get_player() -> Stickman:
	return _spawn_manager.get_stickman(get_local_player_id())


## Nivel cargado ahora, o null (en el lobby no hay).
func get_level() -> Level:
	return _level_loader.get_level()


func get_router() -> InputRouter:
	return _router


func get_device_join() -> DeviceJoin:
	return _device_join


func get_round_flow() -> RoundFlow:
	return _round_flow


func get_level_loader() -> LevelLoader:
	return _level_loader


## Apariciones del jugador de este proceso desde que arranco.
func get_lives_spawned() -> int:
	return _lives_spawned


## Aviso que hay ahora en pantalla, o "" (sin sesion abierta, tambien "").
func get_notice() -> String:
	return _overlay.get_notice() if _overlay != null else ""


## Textos en pantalla y reparto por fases. Devuelve false si ya estaba arrancado.
func _begin() -> bool:
	if _started:
		return false
	_started = true
	_overlay = DebugOverlay.new()
	_overlay.name = "DebugOverlay"
	_overlay.set_router(_router)
	_ui.add_child(_overlay)
	_net_overlay = NetDebugOverlay.create(_relay)
	_ui.add_child(_net_overlay)
	_apply_phase(MatchState.phase)
	return true


## Lo que en este proceso depende de la fase: unirse y salir solo en el lobby, y la entrada
## bloqueada desde que se carga el nivel hasta que empieza la ronda.
func _apply_phase(phase: int) -> void:
	_device_join.join_enabled = phase == MatchState.Phase.LOBBY
	_router.frozen = phase == MatchState.Phase.LOADING or phase == MatchState.Phase.COUNTDOWN


## Prepara la partida rapida de la sesion que acaba de empezar: mete al teclado KB1 sin esperar a
## que pulse unirse y deja pendiente el arranque.
func _arm_quick() -> void:
	if not _quick:
		return
	_quick_armed = true
	_device_join.join_device(InputRouter.DeviceKind.KB1)


## (Anfitrion o local) Empieza la partida rapida en cuanto estan los jugadores que espera.
func _try_quick_start() -> void:
	if not NetManager.is_host() or MatchState.phase != MatchState.Phase.LOBBY:
		return
	var wanted: int = _quick_players
	if wanted <= 0:
		wanted = QUICK_HOST_PLAYERS if NetManager.mode == NetManager.Mode.HOSTING else 1
	if PlayerRegistry.get_player_count() < wanted:
		return
	_round_flow.min_players = mini(_round_flow.min_players, wanted)
	if _round_flow.host_start_match():
		_quick_armed = false


## Teclas de prueba del anfitrion: empezar la partida, cerrar la ronda, cerrar la partida.
func _poll_host_keys() -> void:
	var start: bool = _debug_input.just_pressed(DebugInput.KEY_START_MATCH)
	var end_round: bool = _debug_input.just_pressed(DebugInput.KEY_END_ROUND)
	var end_match: bool = _debug_input.just_pressed(DebugInput.KEY_END_MATCH)
	if not NetManager.is_host():
		return
	if start:
		_round_flow.host_start_match()
	if end_round:
		_round_flow.host_end_round()
	if end_match:
		_round_flow.host_end_match()


func _on_phase_changed(phase: int, _previous: int) -> void:
	if _started:
		_apply_phase(phase)


func _on_level_loaded(_level_id: int) -> void:
	_camera.frame(_level_loader.get_level().get_camera_rect())


## Alguien entro en la partida. Si es un jugador de este proceso, su stickman leera la entrada del
## dispositivo que tenga enlazado cuando aparezca.
func _on_player_added(player_id: int) -> void:
	if not _started:
		return
	var input: PlayerInput = _router.get_player_input(player_id)
	if input != null:
		_spawn_manager.set_player_input(player_id, input)


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	if not _started or not PlayerRegistry.is_local(player_id):
		return
	# Empieza sin entrada: lo que tuviera pulsado al aparecer no cuenta hasta que lo suelte.
	_router.reset_player(player_id)
	if player_id != get_local_player_id():
		return
	_lives_spawned += 1
	_overlay.set_target(node as Stickman)


## Un dispositivo de este PC quiso unirse y no hay sitio (4 jugadores aqui, o el host esta lleno).
func _on_join_refused(kind: InputRouter.DeviceKind, device_id: int) -> void:
	if _started:
		_overlay.show_notice(
			"La partida esta llena: no hay hueco para %s."
			% InputRouter.device_name(kind, device_id),
		)


## El anfitrion pidio empezar y no se puede.
func _on_start_refused(reason: StringName) -> void:
	if not _started:
		return
	if reason == RoundFlow.REFUSED_FEW_PLAYERS:
		_overlay.show_notice(
			"Para empezar hacen falta %d jugadores (hay %d)."
			% [_round_flow.min_players, PlayerRegistry.get_player_count()],
		)
	elif reason == RoundFlow.REFUSED_NOT_IN_LOBBY:
		_overlay.show_notice("La partida ya esta en marcha.")


## El host acepto a este proceso: ya esta en su lobby.
func _on_session_started(mode: int) -> void:
	if not _started or mode != NetManager.Mode.CLIENT:
		return
	_overlay.show_notice("Conectado a %s" % _session_target)
	_arm_quick()


## La sesion termino y ya se esta en modo local, en el lobby, con el registro y el mundo vacios (los
## vaciaron PlayerRegistry, MatchState y SpawnManager, que escuchan la misma senal antes que este
## nodo). Si no fue este proceso quien salio, se avisa y se sigue en una sesion local.
func _on_session_ended(reason: StringName) -> void:
	if not _started or reason == NetManager.REASON_LEFT:
		return
	if reason == NetManager.REASON_HOST_CLOSED:
		_overlay.show_notice(
			"El anfitrion cerro la partida o se perdio la conexion. Sigues en local."
		)
	elif reason == NetManager.REASON_VERSION_MISMATCH:
		_overlay.show_notice("El anfitrion usa otra version del juego. Sesion local.")
	elif reason == NetManager.REASON_MATCH_IN_PROGRESS:
		_overlay.show_notice(
			"La partida de %s ya ha empezado: no se puede entrar a mitad. Sesion local."
			% _session_target,
		)
	elif reason == NetManager.REASON_LOAD_TIMEOUT:
		_overlay.show_notice(
			"El anfitrion te saco de la partida: el nivel tardo demasiado en cargar. Sesion local."
		)
	elif reason == NetManager.REASON_KICKED:
		_overlay.show_notice("El anfitrion te saco de la partida. Sesion local.")
	else:
		_overlay.show_notice("No se pudo conectar con %s. Sesion local." % _session_target)
	_arm_quick()
