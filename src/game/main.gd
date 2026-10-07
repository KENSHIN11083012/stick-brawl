class_name Main
extends Node
## Raiz de la unica escena del juego. De momento arranca una partida de prueba en el nivel de prueba,
## con un stickman de teclado (KB1) por proceso, la ayuda en pantalla y los datos de red (F3):
##   sin argumentos              partida local
##   --host [--port=N] [--bind=IP]   hostea (por defecto solo en 127.0.0.1; --bind=* para otros PCs)
##   --join=IP [--port=N]        se une a un host
## Con --scenario no arranca nada: el escenario monta lo que necesita (o llama a start_from_args).
##
## Los tres modos usan el mismo camino: cada proceso pide un hueco al registro para su jugador, y
## quien decide (el host, o este proceso en local) hace aparecer a cada jugador registrado en un
## punto de aparicion libre, tambien a los que llegan mas tarde. Durante toda la partida de prueba
## cualquier otro dispositivo de este PC (KB2, un mando) puede unirse o salir pulsando su boton
## (DeviceJoin). Para reaparecer (salirse del nivel o
## tecla R), el dueno del jugador se lo pide al host. Si la sesion se pierde (el host se fue, no se
## pudo conectar), se avisa en pantalla y se sigue en una partida local.
##
## La entrada no se lee aqui: InputRouter (primer hijo de este nodo) lee todos los dispositivos al
## empezar cada tick, antes que los stickmen, y este nodo solo enlaza cada jugador local que entra con
## la entrada de su dispositivo. Las teclas de prueba (K, R) actuan sobre el jugador de indice local 0
## (el del teclado KB1, salvo que haya salido y otro dispositivo ocupe su sitio).

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
## Indice local del jugador al que siguen las teclas de prueba y la ayuda en pantalla: el primero de
## este PC, que al arrancar es el del teclado KB1.
const LOCAL_INDEX: int = 0
## Hostear solo para esta maquina no hace saltar el aviso del Firewall de Windows.
const DEFAULT_BIND_IP: String = "127.0.0.1"
const DEFAULT_JOIN_ADDRESS: String = "127.0.0.1"
const DEBUG_KNOCKBACK: Vector2 = Vector2(900.0, -500.0)
const DEBUG_HITSTUN_SECONDS: float = 0.6

var _level: Level = null
var _debug_input: DebugInput = DebugInput.new()
var _overlay: DebugOverlay = null
var _net_overlay: NetDebugOverlay = null
var _lives_spawned: int = 0
## Cuenta las apariciones decididas aqui: reparte los puntos de aparicion por turnos.
var _spawn_turn: int = 1
## "ip:puerto" de la sesion pedida, para los avisos.
var _session_target: String = ""

@onready var _router: InputRouter = $InputRouter as InputRouter
@onready var _device_join: DeviceJoin = $DeviceJoin as DeviceJoin
@onready var _level_slot: Node = $World/LevelSlot
@onready var _spawn_manager: SpawnManager = $SpawnManager as SpawnManager
@onready var _relay: RagdollRelay = $RagdollRelay as RagdollRelay
@onready var _camera: FixedCamera = $CameraRig as FixedCamera
@onready var _ui: CanvasLayer = $UI as CanvasLayer


func _ready() -> void:
	_spawn_manager.player_spawned.connect(_on_player_spawned)
	_spawn_manager.respawn_requested.connect(_on_respawn_requested)
	PlayerRegistry.player_added.connect(_on_player_added)
	_device_join.join_refused.connect(_on_join_refused)
	NetManager.session_started.connect(_on_session_started)
	NetManager.session_ended.connect(_on_session_ended)
	if not CmdArgs.has_flag("scenario"):
		start_from_args()


func _physics_process(_delta: float) -> void:
	# Los datos de red se pueden mirar aunque no haya jugador (reapareciendo, conectando).
	if _net_overlay != null and _debug_input.just_pressed(DebugInput.KEY_NET_OVERLAY):
		_net_overlay.toggle()
	if _level == null:
		return
	# Cualquier jugador de este proceso que se salga del nivel pide otra vida.
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawn_manager.get_stickman(player_id)
		if stickman != null and not _level.blast_rect.has_point(stickman.get_center()):
			_spawn_manager.request_respawn(player_id)
	if get_player() == null:
		return
	if _debug_input.just_pressed(DebugInput.KEY_KNOCKBACK):
		debug_knockback()
	if _debug_input.just_pressed(DebugInput.KEY_RESPAWN):
		request_respawn()


## Arranca la partida que pidan los argumentos: --host, --join=IP o, sin ninguno, local.
func start_from_args() -> void:
	var port: int = CmdArgs.get_int("port", Protocol.DEFAULT_PORT)
	if CmdArgs.has_flag("host"):
		var bind_ip: String = CmdArgs.get_string("bind")
		start_host_game(port, bind_ip if not bind_ip.is_empty() else DEFAULT_BIND_IP)
	elif CmdArgs.has_flag("join"):
		var address: String = CmdArgs.get_string("join")
		start_join_game(address if not address.is_empty() else DEFAULT_JOIN_ADDRESS, port)
	else:
		start_local_game()


## Carga el nivel de prueba y crea al jugador de teclado, sin red.
func start_local_game() -> void:
	if _load_level():
		_add_own_player()


## Carga el nivel y hostea. Si no se puede (puerto ocupado), avisa y queda en partida local.
func start_host_game(port: int, bind_ip: String = DEFAULT_BIND_IP) -> Error:
	if not _load_level():
		return ERR_ALREADY_IN_USE
	_session_target = "%s:%d" % [bind_ip, port]
	var error: Error = NetManager.host(port, bind_ip)
	if error == OK:
		_overlay.show_notice("Hosteando en %s. Los demas entran con join.cmd" % _session_target)
	else:
		_overlay.show_notice("No se pudo hostear en %s. Partida local." % _session_target)
	_add_own_player()
	return error


## Carga el nivel y empieza a conectarse. El jugador propio se pide cuando el host acepta; si la
## conexion falla, se avisa y se sigue en partida local.
func start_join_game(address: String, port: int) -> Error:
	if not _load_level():
		return ERR_ALREADY_IN_USE
	_session_target = "%s:%d" % [address, port]
	var error: Error = NetManager.join(address, port)
	if error == OK:
		_overlay.show_notice("Conectando con %s ..." % _session_target, true)
	else:
		_overlay.show_notice("No se pudo conectar con %s. Partida local." % _session_target)
		_add_own_player()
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


## player_id del jugador de teclado de este proceso, o PlayerRegistry.NO_PLAYER si aun no tiene hueco.
func get_local_player_id() -> int:
	return PlayerRegistry.find_player(NetManager.get_local_peer_id(), LOCAL_INDEX)


## Stickman del jugador de este proceso, o null si no esta en juego.
func get_player() -> Stickman:
	return _spawn_manager.get_stickman(get_local_player_id())


func get_level() -> Level:
	return _level


func get_router() -> InputRouter:
	return _router


func get_device_join() -> DeviceJoin:
	return _device_join


## Apariciones del jugador de este proceso desde que arranco.
func get_lives_spawned() -> int:
	return _lives_spawned


## Aviso que hay ahora en pantalla, o "" (sin partida arrancada, tambien "").
func get_notice() -> String:
	return _overlay.get_notice() if _overlay != null else ""


## Nivel, camara y textos en pantalla. Devuelve false si la partida ya estaba arrancada.
func _load_level() -> bool:
	if _level != null:
		return false
	_level = LEVEL_SCENE.instantiate() as Level
	_level.name = "Level"
	_level_slot.add_child(_level)
	_camera.frame(_level.get_camera_rect())
	_overlay = DebugOverlay.new()
	_overlay.name = "DebugOverlay"
	_overlay.set_router(_router)
	_ui.add_child(_overlay)
	_net_overlay = NetDebugOverlay.create(_relay)
	_ui.add_child(_net_overlay)
	# En la partida de prueba se puede entrar y salir en cualquier momento.
	_device_join.join_enabled = true
	return true


## Mete al teclado KB1 de este proceso sin esperar a que pulse unirse.
func _add_own_player() -> void:
	_device_join.join_device(InputRouter.DeviceKind.KB1)


## Punto de aparicion mas alejado de los demas jugadores en juego. Sin nadie mas (o a igual
## distancia) van por turnos, para que reaparecer no caiga siempre en el mismo sitio.
func _pick_spawn_position(player_id: int) -> Vector2:
	var points: Array[SpawnPoint] = _level.get_spawn_points()
	var first: int = _spawn_turn % points.size()
	_spawn_turn += 1
	var best: Vector2 = points[first].global_position
	var best_distance: float = -1.0
	for offset: int in points.size():
		var spot: Vector2 = points[(first + offset) % points.size()].global_position
		var nearest: float = INF
		for other_id: int in _spawn_manager.get_spawned_ids():
			if other_id != player_id:
				var center: Vector2 = _spawn_manager.get_player_center(other_id)
				nearest = minf(nearest, spot.distance_to(center))
		if nearest > best_distance:
			best = spot
			best_distance = nearest
	return best


## Alguien entro en la partida. Si es un jugador de este proceso, su stickman leera la entrada del
## dispositivo que tenga enlazado; y quien decide (host o partida local) lo hace aparecer.
func _on_player_added(player_id: int) -> void:
	if _level == null:
		return
	var input: PlayerInput = _router.get_player_input(player_id)
	if input != null:
		_spawn_manager.set_player_input(player_id, input)
	if NetManager.is_host():
		_spawn_manager.host_spawn_player(player_id, _pick_spawn_position(player_id))


## (Host o local) El dueno de un jugador pide otra vida para el: reaparece en un punto libre.
func _on_respawn_requested(player_id: int) -> void:
	if _level != null:
		_spawn_manager.host_spawn_player(player_id, _pick_spawn_position(player_id))


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	if _level == null or not PlayerRegistry.is_local(player_id):
		return
	# Empieza sin entrada: lo que tuviera pulsado al aparecer no cuenta hasta que lo suelte.
	_router.reset_player(player_id)
	if player_id != get_local_player_id():
		return
	_lives_spawned += 1
	_overlay.set_target(node as Stickman)


## Un dispositivo de este PC quiso unirse y no hay sitio (4 jugadores aqui, o el host esta lleno).
func _on_join_refused(kind: InputRouter.DeviceKind, device_id: int) -> void:
	if _level != null:
		_overlay.show_notice(
			"La partida esta llena: no hay hueco para %s."
			% InputRouter.device_name(kind, device_id),
		)


## El host acepto a este proceso: ya puede pedir su jugador.
func _on_session_started(mode: int) -> void:
	if _level == null or mode != NetManager.Mode.CLIENT:
		return
	_overlay.show_notice("Conectado a %s" % _session_target)
	_add_own_player()


## La sesion termino y ya se esta en modo local, con el registro y el mundo vacios (los vaciaron
## PlayerRegistry y SpawnManager, que escuchan la misma senal antes que este nodo). Si no fue este
## proceso quien salio, se avisa y se sigue jugando en local.
func _on_session_ended(reason: StringName) -> void:
	if _level == null or reason == NetManager.REASON_LEFT:
		return
	if reason == NetManager.REASON_HOST_CLOSED:
		_overlay.show_notice(
			"El anfitrion cerro la partida o se perdio la conexion. Sigues en local."
		)
	elif reason == NetManager.REASON_VERSION_MISMATCH:
		_overlay.show_notice("El anfitrion usa otra version del juego. Partida local.")
	else:
		_overlay.show_notice("No se pudo conectar con %s. Partida local." % _session_target)
	_add_own_player()
