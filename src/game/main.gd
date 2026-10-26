class_name Main
extends Node
## Raiz de la unica escena del juego. Lleva al jugador del menu a una sesion (local, hosteada o de
## otro) y de vuelta, y muestra en cada momento la pantalla que toca:
##   sin sesion                 menu principal (MainMenu)
##   sesion en la fase LOBBY    lobby (Lobby)
##   sesion en otra fase        la partida, con el HUD (Hud), la ayuda de prueba y, con F3, los
##                              datos de red; al acabar, el resultado (ResultsOverlay); con Esc o
##                              Start, el menu de la partida (MatchMenu) encima
## Argumentos:
##   sin argumentos                  abre el menu
##   --host [--port=N] [--bind=IP]   hostea y va directo al lobby (por defecto solo en 127.0.0.1;
##                                   --bind=* para otros PCs)
##   --join=IP [--port=N]            se une a un host y va directo a su lobby
##   --quick[=N]                     partida rapida, sin esperar en el lobby (ver enable_quick); sin
##                                   --host ni --join abre una sesion local
##   --level=N                       nivel de la partida rapida (sin el, el de prueba)
## Con --scenario no arranca nada: el escenario llama a open_menu, a start_from_args o a start_*.
##
## Este nodo no decide nada de la partida: las fases las lleva RoundFlow (en el host), el nivel
## LevelLoader, los jugadores SpawnManager, los botones del lobby DeviceJoin y el nivel elegido
## LobbyOptions (un hijo que crea este nodo al arrancar). Aqui solo se junta lo
## que depende de la fase en cada proceso: en el lobby se atienden los botones de unirse y fuera de
## el no; durante la carga y la cuenta atras la entrada esta bloqueada (InputRouter.frozen); al
## cargar un nivel se encuadra la camara. Las reglas de la partida (zona de muerte, vidas,
## reaparicion, quien gana) las lleva MatchReferee, otro hijo que crea este nodo. Y las teclas de
## prueba: F3 datos de red y F2 panel de analisis siempre; K golpe, R reaparecer y, en el anfitrion,
## F6 cerrar la ronda y F7 cerrar la partida, solo con DebugInput.test_tools_enabled (no en el juego
## exportado).
## Las habilidades de color las lleva AbilityAuthority (otro hijo que crea este nodo al arrancar);
## la opcion "sin habilidades" del lobby va en LobbyOptions.
## La teoria de decisiones aplicada a la partida (docs/DECISIONES.md) la lleva DecisionTracker, otro
## hijo que crea este nodo: solo observa (cadenas de Markov de las acciones y de las vidas, cruces del
## juego de suma cero). Lo que calcula se ve en el panel de analisis (AnalysisPanel), apagado por
## defecto, que se abre y pasa de pagina con F2 en cualquier pantalla.
## Las trampas de los niveles las lleva TrapAuthority (otro hijo que crea este nodo al arrancar).
##
## El menu de la partida es de cada proceso: mientras esta abierto, los jugadores de este PC se
## quedan sin entrada (InputRouter.suspended) y las teclas de prueba no hacen nada (F3 si). En una
## partida en este PC, ademas, la pone en pausa (_apply_pause); en red no para nada. "Reiniciar
## ronda" (anfitrion o partida en este PC) vuelve a empezar la ronda con RoundFlow.host_restart_round.
## "Salir al lobby" (anfitrion o partida en este PC) cierra la partida para todos con
## RoundFlow.host_end_match, con un MATCH_END corto (LEAVE_MATCH_END_MS); "Salir de la partida"
## (cliente) deja la sesion y vuelve a su sala.
##
## Si la sesion termina sin que este proceso lo pidiera (el host se fue, no se pudo conectar, la
## partida ya habia empezado), se vuelve al menu y el menu dice por que.
##
## Vestibulo jugable (`arena_enabled`: lo normal al jugar; apagado con --classic-menu y, salvo que
## el escenario lo encienda, con --scenario). Con el no hay menu principal ni lobby de paneles: el
## juego abre en una sala (ArenaLobby) donde siempre hay sesion, local si no hay otra. "Abrir el
## menu" pasa a ser "volver a la sala local", y el motivo se ve escrito en la sala.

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
## Lo que dura MATCH_END cuando la partida se cierra desde el menu ("Salir al lobby"): nadie ha
## ganado y no hay nada que ensenar, asi que no se esperan los 3 s de un final de partida normal.
const LEAVE_MATCH_END_MS: int = 1000
## Hueco entre la ayuda de prueba y el reloj del HUD cuando se ven los dos.
const HUD_HELP_GAP: float = 6.0

## El juego abre en el vestibulo jugable en vez de en el menu (ver la cabecera). Se decide antes de
## abrir nada: un escenario que lo quiera lo enciende antes de llamar a open_menu o start_*.
var arena_enabled: bool = (
	not CmdArgs.has_flag("scenario") and not CmdArgs.has_flag("classic-menu")
)

var _arena: ArenaLobby = null
var _debug_input: DebugInput = DebugInput.new()
var _menu: MainMenu = null
var _lobby: Lobby = null
var _lobby_options: LobbyOptions = null
var _referee: MatchReferee = null
var _abilities: AbilityAuthority = null
var _music: MusicPlayer = null
var _connection_marks: ConnectionMarks = null
var _decision: DecisionTracker = null
var _traps: TrapAuthority = null
var _overlay: DebugOverlay = null
var _net_overlay: NetDebugOverlay = null
var _analysis: AnalysisPanel = null
var _match_menu: MatchMenu = null
var _hud: Hud = null
var _results: ResultsOverlay = null
## Jugadores de este PC que acaban de entrar y aun no han pedido su nombre (se pide en el tick).
var _name_wishes: PackedInt32Array = PackedInt32Array()
var _lives_spawned: int = 0
## "ip:puerto" de la sesion pedida, para los avisos.
var _session_target: String = ""
var _started: bool = false
## Hay una sesion abierta (local, hosteando, conectando o conectado). Sin sesion se ve el menu.
var _in_session: bool = false
var _quick: bool = false
## Jugadores que espera la partida rapida (0 = lo normal: 1 en local, QUICK_HOST_PLAYERS hosteando).
var _quick_players: int = 0
## La partida rapida aun no ha empezado en esta sesion: empezara en cuanto pueda.
var _quick_armed: bool = false
var _quick_ready_asked: bool = false

@onready var _router: InputRouter = $InputRouter as InputRouter
@onready var _device_join: DeviceJoin = $DeviceJoin as DeviceJoin
@onready var _spawn_manager: SpawnManager = $SpawnManager as SpawnManager
@onready var _level_loader: LevelLoader = $LevelLoader as LevelLoader
@onready var _round_flow: RoundFlow = $RoundFlow as RoundFlow
@onready var _relay: RagdollRelay = $RagdollRelay as RagdollRelay
@onready var _camera: CameraRig = $CameraRig as CameraRig
@onready var _ui: CanvasLayer = $UI as CanvasLayer


func _ready() -> void:
	Settings.boot()
	# Todo lo que cuelgue de la capa de la interfaz hereda el tema comun.
	UiTheme.attach(_ui)
	# El raton apunta desde el centro del torso de su jugador: solo este nodo sabe donde esta.
	_router.aim_origin_source = _get_aim_origin
	_lobby_options = LobbyOptions.new()
	add_child(_lobby_options)
	_referee = MatchReferee.new()
	add_child(_referee)
	# Al jugar, las partidas se encadenan sin volver a la sala (P10). Los escenarios que lo quieran lo
	# encienden; los demas siguen volviendo a la sala, como esperan.
	_round_flow.chain_matches = not CmdArgs.has_flag("scenario")
	# Los sonidos de los menus y la musica siguen con la partida en pausa (ver _apply_pause).
	var sfx: SfxPlayer = SfxPlayer.create(_spawn_manager)
	sfx.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfx)
	if MusicPlayer.is_wanted_by_args():
		_music = MusicPlayer.create()
		_music.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_music)
	add_child(FxRig.create(_spawn_manager, _level_loader))
	add_child(HitFeel.new())
	_connection_marks = ConnectionMarks.create(_spawn_manager)
	add_child(_connection_marks)
	_abilities = AbilityAuthority.create(_spawn_manager, _level_loader, _lobby_options)
	add_child(_abilities)
	_decision = DecisionTracker.create(_spawn_manager)
	add_child(_decision)
	_traps = TrapAuthority.create(_spawn_manager, _level_loader)
	add_child(_traps)
	Settings.events.changed.connect(_on_setting_changed)
	_on_setting_changed(&"")
	# Los ids del contenido viajan por la red: si hay alguno repetido o roto, que se vea al arrancar.
	ContentDB.report_problems()
	_spawn_manager.player_spawned.connect(_on_player_spawned)
	_level_loader.level_loaded.connect(_on_level_loaded)
	_round_flow.start_refused.connect(_on_start_refused)
	PlayerRegistry.player_added.connect(_on_player_added)
	MatchState.phase_changed.connect(_on_phase_changed)
	_device_join.join_refused.connect(_on_join_refused)
	_device_join.start_pressed.connect(_on_start_pressed)
	_device_join.back_pressed.connect(_on_back_pressed)
	_device_join.level_step_pressed.connect(_on_level_step)
	_device_join.abilities_toggle_pressed.connect(_on_abilities_toggle)
	NetManager.session_started.connect(_on_session_started)
	NetManager.session_ended.connect(_on_session_ended)
	get_tree().physics_frame.connect(_poll_view_keys)
	if not CmdArgs.has_flag("scenario"):
		start_from_args()


## Teclas que solo miran (F3 datos de red, F2 panel de analisis): van en cualquier pantalla, tambien
## con la partida en pausa. Por eso no se leen en _physics_process (en pausa no corre) sino con la
## senal physics_frame del arbol, que llega en cada tick aunque el arbol este en pausa.
func _poll_view_keys() -> void:
	if _net_overlay != null and _debug_input.just_pressed(DebugInput.KEY_NET_OVERLAY):
		_net_overlay.toggle()
	if _analysis != null and _debug_input.just_pressed(DebugInput.KEY_ANALYSIS):
		_analysis.advance()


func _physics_process(_delta: float) -> void:
	if not _started:
		return
	if _quick_armed:
		_step_quick()
	if _lobby.visible:
		_lobby.set_status(_overlay.get_notice())
	_send_name_wishes()
	# El reloj del HUD va arriba en el centro; con la ayuda de prueba a la vista, justo debajo de ella.
	_hud.set_top(
		_overlay.get_global_rect().end.y + HUD_HELP_GAP if _overlay.visible else Hud.DEFAULT_TOP
	)
	# Con el menu de la partida abierto las teclas de prueba se leen (para no dispararse al cerrarlo
	# si siguen pulsadas) pero no hacen nada.
	var menu_open: bool = _match_menu.is_open() or _has_arena_menu()
	_poll_host_keys(menu_open)
	var knock: bool = _debug_input.just_pressed(DebugInput.KEY_KNOCKBACK)
	var respawn: bool = _debug_input.just_pressed(DebugInput.KEY_RESPAWN)
	if get_player() == null or menu_open or not DebugInput.test_tools_enabled:
		return
	if knock:
		debug_knockback()
	if respawn:
		request_respawn()


## Hace lo que pidan los argumentos: --host o --join=IP van directos a su lobby; sin ninguno se abre
## el menu (con --quick, una sesion local con partida rapida).
func start_from_args() -> void:
	if CmdArgs.has_flag("quick"):
		enable_quick(CmdArgs.get_int("quick", 0))
	if CmdArgs.has_flag("host"):
		start_host_game(_get_arg_port(), _get_arg_bind_ip())
	elif CmdArgs.has_flag("join"):
		start_join_game(_get_arg_address(), _get_arg_port())
	elif _quick:
		start_local_game()
	else:
		open_menu()


## Partida rapida, para probar sin pasar por el lobby: el teclado KB1 de este proceso entra solo y
## se marca listo, y el anfitrion (o la sesion local) empieza la partida en cuanto hay `players`
## jugadores listos: por defecto 1 en local y 2 hosteando (el anfitrion espera a que entre alguien).
## Solo la primera partida de cada sesion; despues, el lobby normal. Llamar antes de abrir la sesion.
func enable_quick(players: int = 0) -> void:
	_quick = true
	_quick_players = maxi(players, 0)


## Muestra el menu principal. `reason`: por que termino la sesion anterior ("" si no hay nada que
## contar). No hace nada con una sesion abierta.
func open_menu(reason: String = "") -> void:
	_begin()
	if _arena != null:
		# No hay menu: la sala local, con el motivo escrito en ella.
		_arena.show_reason(reason)
		start_local_game()
		return
	if _in_session:
		return
	_menu.open(reason)
	_update_view()


## Abre una sesion local (sin red) y queda en el lobby.
func start_local_game() -> void:
	_begin()
	if _in_session:
		return
	_in_session = true
	_lobby.set_session_text("partida en este PC")
	_update_view()
	_arm_quick()


## Hostea y queda en el lobby. Si no se puede (puerto ocupado), vuelve al menu con el motivo.
func start_host_game(port: int, bind_ip: String = DEFAULT_BIND_IP) -> Error:
	_begin()
	if _in_session and not _is_arena_local():
		return ERR_ALREADY_IN_USE
	_session_target = "%s:%d" % [bind_ip, port]
	var error: Error = NetManager.host(port, bind_ip)
	if error != OK:
		_notify("No se pudo hostear en %s." % _session_target)
		open_menu(get_notice())
		return error
	# NetManager ya aviso de que la sesion empezo (_on_session_started). En el vestibulo jugable
	# como se entra lo dice el rotulo de la sala online: no hace falta el aviso.
	if _arena == null:
		_notify("Hosteando en %s. Los demas entran con join.cmd" % _session_target)
	return error


## Empieza a conectarse y muestra el lobby. Cuando el host acepta se ve el suyo; si la conexion falla
## (o el host no admite a nadie), se vuelve al menu con el motivo.
func start_join_game(address: String, port: int) -> Error:
	_begin()
	if _in_session and not _is_arena_local():
		return ERR_ALREADY_IN_USE
	_session_target = "%s:%d" % [address, port]
	var error: Error = NetManager.join(address, port)
	if error != OK:
		_notify("No se pudo conectar con %s." % _session_target)
		open_menu(get_notice())
		return error
	_in_session = true
	_lobby.set_session_text("conectando con %s" % _session_target)
	_notify("Conectando con %s ..." % _session_target, true)
	_update_view()
	return error


## Cierra la sesion (si es de red, avisando a los demas) y vuelve al menu.
func leave_to_menu() -> void:
	if not _in_session:
		return
	if NetManager.mode != NetManager.Mode.OFFLINE:
		# El menu lo abre _on_session_ended.
		NetManager.leave()
		return
	PlayerRegistry.host_clear()
	_in_session = false
	_quick_armed = false
	open_menu()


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


## Punto del mundo desde el que apunta un jugador de este proceso (el centro de su torso), o
## InputRouter.NO_ORIGIN si no esta en juego. Se lo pregunta InputRouter para apuntar con el raton.
func _get_aim_origin(player_id: int) -> Vector2:
	var stickman: Stickman = _spawn_manager.get_stickman(player_id)
	return stickman.get_aim_origin() if stickman != null else InputRouter.NO_ORIGIN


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


## Lo elegido en el lobby para la partida (el nivel).
func get_lobby_options() -> LobbyOptions:
	return _lobby_options


## El arbitro de la partida: zona de muerte, vidas, reaparicion y fin de ronda.
func get_referee() -> MatchReferee:
	return _referee


## Las habilidades de color: validacion, cooldown de cada jugador y efectos.
func get_abilities() -> AbilityAuthority:
	return _abilities


## Los avisos de conexion perdida sobre los jugadores remotos.
func get_connection_marks() -> ConnectionMarks:
	return _connection_marks


## La teoria de decisiones aplicada a la partida: predictores, probabilidad de victoria e informe.
func get_decision() -> DecisionTracker:
	return _decision


## El panel de analisis (F2), o null si aun no se ha abierto nada.
func get_analysis() -> AnalysisPanel:
	return _analysis


## La musica, o null si esta corrida no la lleva (los escenarios, salvo con --music).
func get_music() -> MusicPlayer:
	return _music


## Las trampas de los niveles: las crea al cargar el nivel, avisa al host y valida los avisos.
func get_traps() -> TrapAuthority:
	return _traps


## Menu principal, o null si aun no se ha abierto nada.
func get_menu() -> MainMenu:
	return _menu


## Menu de la partida en marcha, o null si aun no se ha abierto nada.
func get_match_menu() -> MatchMenu:
	return _match_menu


## HUD de la partida (paneles de los jugadores y reloj), o null si aun no se ha abierto nada.
func get_hud() -> Hud:
	return _hud


## Pantalla de resultado de la partida, o null si aun no se ha abierto nada.
func get_results() -> ResultsOverlay:
	return _results


## Pantalla del lobby, o null si aun no se ha abierto nada.
func get_lobby() -> Lobby:
	return _lobby


## Vestibulo jugable, o null si no se usa (o aun no se ha abierto nada).
func get_arena() -> ArenaLobby:
	return _arena


## Reparte lo que depende de si hay un menu abierto en este PC (el de la partida o uno del
## vestibulo): con alguno abierto, los jugadores de este PC se quedan sin entrada y nadie se une.
## Lo llama quien abre o cierra un menu.
func refresh_input_gates() -> void:
	if not _started:
		return
	var arena_menu: bool = _has_arena_menu()
	_router.suspended = _match_menu.is_open() or arena_menu
	_device_join.join_enabled = _in_session and MatchState.is_in_lobby() and not arena_menu


func is_in_session() -> bool:
	return _in_session


## Apariciones del jugador de este proceso desde que arranco.
func get_lives_spawned() -> int:
	return _lives_spawned


## Ultimo aviso (mientras dura), o "" (sin nada abierto, tambien ""). En el lobby se ve en su linea
## de estado, en la partida bajo la ayuda, y el que explica por que termino una sesion, en el menu.
func get_notice() -> String:
	return _overlay.get_notice() if _overlay != null else ""


## Crea las pantallas (menu, lobby, ayuda de la partida y datos de red). Solo la primera vez.
func _begin() -> void:
	if _started:
		return
	_started = true
	_menu = MainMenu.new()
	_menu.visible = false
	_menu.set_target(_get_arg_address(), _get_arg_port())
	_ui.add_child(_menu)
	_lobby = Lobby.new()
	_lobby.visible = false
	_lobby.set_router(_router)
	_lobby.set_options(_lobby_options)
	_ui.add_child(_lobby)
	# El HUD y el resultado, por debajo de la ayuda de prueba y del menu de la partida.
	_hud = Hud.new()
	_ui.add_child(_hud)
	_abilities.attach_hud(_hud)
	_results = ResultsOverlay.new()
	_results.odds_source = _decision.get_results_line
	_ui.add_child(_results)
	_overlay = DebugOverlay.new()
	_overlay.name = "DebugOverlay"
	_overlay.set_router(_router)
	_ui.add_child(_overlay)
	_net_overlay = NetDebugOverlay.create(_relay)
	_ui.add_child(_net_overlay)
	_analysis = AnalysisPanel.create(_decision)
	_ui.add_child(_analysis)
	# El ultimo: se dibuja encima de todo lo demas.
	_match_menu = MatchMenu.new()
	# Con la partida en pausa (el propio menu, en local) el menu y sus opciones siguen vivos.
	_match_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	_ui.add_child(_match_menu)
	_match_menu.opened.connect(_on_match_menu_toggled)
	_match_menu.closed.connect(_on_match_menu_toggled)
	_match_menu.leave_confirmed.connect(_on_match_menu_leave)
	_match_menu.restart_confirmed.connect(_on_match_menu_restart)
	_menu.play_local_pressed.connect(start_local_game)
	_menu.host_pressed.connect(_on_menu_host)
	_menu.join_pressed.connect(_on_menu_join)
	_menu.quit_pressed.connect(_on_menu_quit)
	_lobby.start_pressed.connect(_on_start_pressed)
	_lobby.back_pressed.connect(leave_to_menu)
	_lobby.level_step_pressed.connect(_on_level_step)
	if arena_enabled:
		_arena = ArenaLobby.create(self)
		add_child(_arena)
	_update_view()


## Muestra la pantalla que toca y reparte lo que depende de la fase: unirse, listo, color y salir
## solo en el lobby, la entrada bloqueada desde que se carga el nivel hasta que empieza la ronda, y
## el menu de la partida solo con los jugadores en el nivel (cuenta atras, ronda y fin de ronda).
func _update_view() -> void:
	var phase: int = MatchState.phase
	var in_lobby: bool = _in_session and phase == MatchState.Phase.LOBBY
	_device_join.join_enabled = in_lobby
	_router.frozen = phase == MatchState.Phase.LOADING or phase == MatchState.Phase.COUNTDOWN
	if _in_session:
		_menu.close()
	# Con el vestibulo jugable, el lobby es la sala: la pantalla de paneles no se ve nunca.
	_lobby.visible = in_lobby and _arena == null
	# La ayuda de prueba se puede quitar en Opciones ("Ayuda en pantalla"), y no se ve mientras dura la
	# pantalla de resultados: el texto se colaba por detras de la banda del ganador.
	_overlay.visible = (
		_in_session and not in_lobby and phase != MatchState.Phase.MATCH_END
		and Settings.is_help_shown()
	)
	_match_menu.available = (
		_in_session
		and (
			phase == MatchState.Phase.COUNTDOWN or phase == MatchState.Phase.PLAYING
			or phase == MatchState.Phase.ROUND_END
		)
	)
	refresh_input_gates()


## Hay un menu del vestibulo jugable abierto en este PC.
func _has_arena_menu() -> bool:
	return _arena != null and _arena.has_open_menu()


## En el vestibulo jugable, la sesion local de la sala se puede cambiar por una de red (crear una
## partida o unirse a otra) sin cerrarla antes: no hay menu al que volver.
func _is_arena_local() -> bool:
	return (
		_arena != null and NetManager.mode == NetManager.Mode.OFFLINE and MatchState.is_in_lobby()
	)


## Aviso corto: se ve en el lobby y en la partida (ver get_notice).
func _notify(message: String, fixed: bool = false) -> void:
	_overlay.show_notice(message, fixed)


## Prepara la partida rapida de la sesion que acaba de empezar: mete al teclado KB1 sin esperar a
## que pulse unirse y deja pendiente el resto.
func _arm_quick() -> void:
	if not _quick:
		return
	_quick_armed = true
	_quick_ready_asked = false
	_device_join.join_device(InputRouter.DeviceKind.KB1)


## Partida rapida: marca listo al jugador de teclado de este proceso en cuanto entra y, si este
## proceso decide (anfitrion o local), empieza la partida cuando estan los jugadores que espera.
func _step_quick() -> void:
	if MatchState.phase != MatchState.Phase.LOBBY:
		# Ya empezo: la partida rapida es solo la primera de la sesion.
		_quick_armed = false
		return
	var own_id: int = get_local_player_id()
	if own_id != PlayerRegistry.NO_PLAYER and not _quick_ready_asked:
		_quick_ready_asked = true
		PlayerRegistry.request_set_ready(own_id, true)
	if not NetManager.is_host():
		return
	var wanted: int = _quick_players
	if wanted <= 0:
		wanted = QUICK_HOST_PLAYERS if NetManager.mode == NetManager.Mode.HOSTING else 1
	if PlayerRegistry.get_player_count() < wanted or not PlayerRegistry.are_all_ready():
		return
	_round_flow.min_players = mini(_round_flow.min_players, wanted)
	if _round_flow.host_start_match(_get_quick_level()):
		_quick_armed = false


## Nivel de la partida rapida: el de --level si existe; si no, el de prueba.
func _get_quick_level() -> int:
	var level_id: int = CmdArgs.get_int("level", LevelLoader.LEVEL_TEST)
	return level_id if LevelLoader.has_level(level_id) else LevelLoader.LEVEL_TEST


## Teclas de prueba del anfitrion: cerrar la ronda y cerrar la partida. `ignore`: solo se leen. En el
## juego exportado no hacen nada (DebugInput.test_tools_enabled).
func _poll_host_keys(ignore: bool) -> void:
	var end_round: bool = _debug_input.just_pressed(DebugInput.KEY_END_ROUND)
	var end_match: bool = _debug_input.just_pressed(DebugInput.KEY_END_MATCH)
	if ignore or not DebugInput.test_tools_enabled or not NetManager.is_host():
		return
	if end_round:
		_round_flow.host_end_round()
	if end_match:
		_round_flow.host_end_match()


func _get_arg_port() -> int:
	return CmdArgs.get_int("port", Protocol.DEFAULT_PORT)


func _get_arg_address() -> String:
	var address: String = CmdArgs.get_string("join")
	return address if not address.is_empty() else DEFAULT_JOIN_ADDRESS


func _get_arg_bind_ip() -> String:
	var bind_ip: String = CmdArgs.get_string("bind")
	return bind_ip if not bind_ip.is_empty() else DEFAULT_BIND_IP


func _on_menu_host(port: int) -> void:
	start_host_game(port, _get_arg_bind_ip())


func _on_menu_join(address: String, port: int) -> void:
	start_join_game(address, port)


func _on_menu_quit() -> void:
	get_tree().quit()


## Alguien pulso "empezar" en el lobby (F5, la Y de un mando o el boton de pantalla).
func _on_start_pressed() -> void:
	if not _in_session or MatchState.phase != MatchState.Phase.LOBBY:
		return
	if not NetManager.is_host():
		_notify("Solo el anfitrion puede empezar la partida.")
		return
	# Si no se puede, RoundFlow avisa con start_refused (y no se gasta una eleccion al azar).
	if not _round_flow.can_start_match():
		_round_flow.host_start_match()
		return
	_round_flow.host_start_match(_lobby_options.host_pick_level(), _lobby_options.host_pick_level)


## Alguien pidio en el lobby el nivel anterior (-1) o el siguiente (1): con arriba o abajo en su
## dispositivo, o con las flechas de pantalla. Solo lo cambia el anfitrion.
func _on_level_step(direction: int) -> void:
	if not _in_session or MatchState.phase != MatchState.Phase.LOBBY:
		return
	if not NetManager.is_host():
		_notify("Solo el anfitrion puede elegir el nivel.")
		return
	_lobby_options.request_step_level(direction)


## Alguien pidio en el lobby (H, o el LB de un mando) cambiar entre jugar con habilidades y sin
## ellas. Solo lo cambia el anfitrion.
func _on_abilities_toggle() -> void:
	if not _in_session or MatchState.phase != MatchState.Phase.LOBBY:
		return
	if not NetManager.is_host():
		_notify("Solo el anfitrion puede quitar o poner las habilidades.")
		return
	_lobby_options.request_toggle_abilities()


## El menu de la partida se abrio o se cerro: con el abierto, los jugadores de este PC no reciben
## entrada; al cerrarlo, lo que siga pulsado no cuenta hasta soltarlo. En una partida en este PC,
## ademas, la partida queda en pausa mientras esta abierto.
func _on_match_menu_toggled() -> void:
	refresh_input_gates()
	_apply_pause()


## Pausa de la partida: solo en este PC sin sesion de red (en red no hay pausa) y solo con el menu
## de la partida abierto. Se para el arbol (fisica, reglas, trampas, camara) y la hora de la partida
## (NetManager.set_clock_frozen), para que al seguir nada salte hacia delante: ni el reloj de la
## ronda, ni las reapariciones, ni los cooldowns, ni las trampas. El menu, los sonidos, la musica,
## NetManager, GameFeel y DebugHarness siguen (PROCESS_MODE_ALWAYS).
func _apply_pause() -> void:
	var paused: bool = _match_menu.is_open() and NetManager.mode == NetManager.Mode.OFFLINE
	NetManager.set_clock_frozen(paused)
	get_tree().paused = paused


## Se confirmo "Reiniciar ronda" en el menu de la partida (anfitrion o partida en este PC): la ronda
## vuelve a empezar para todos en el mismo nivel. El menu ya se cerro (y la pausa se quito).
func _on_match_menu_restart() -> void:
	if _in_session and NetManager.is_host():
		_round_flow.host_restart_round()


## Se confirmo la salida en el menu de la partida. Si este proceso decide (anfitrion o partida en
## este PC), la partida termina para todos y se vuelve al lobby con los mismos jugadores; un cliente
## deja la sesion y vuelve a su sala.
func _on_match_menu_leave() -> void:
	if not _in_session:
		return
	if NetManager.is_host():
		var usual_ms: int = _round_flow.match_end_ms
		_round_flow.match_end_ms = mini(usual_ms, LEAVE_MATCH_END_MS)
		# A la sala aunque las partidas se encadenen (P10): es lo que se ha pedido.
		_round_flow.host_end_match(MatchState.NO_WINNER, true)
		_round_flow.match_end_ms = usual_ms
	else:
		leave_to_menu()


## Un dispositivo sin jugador pulso su boton de salir en el lobby: volver al menu.
func _on_back_pressed(_kind: InputRouter.DeviceKind, _device_id: int) -> void:
	leave_to_menu()


func _on_phase_changed(_phase: int, _previous: int) -> void:
	if _started:
		_update_view()


func _on_level_loaded(_level_id: int) -> void:
	_camera.frame_level(_level_loader.get_level())


## Alguien entro en la partida. Si es un jugador de este proceso, su stickman leera la entrada del
## dispositivo que tenga enlazado cuando aparezca.
func _on_player_added(player_id: int) -> void:
	if not _started:
		return
	var input: PlayerInput = _router.get_player_input(player_id)
	if input != null:
		_spawn_manager.set_player_input(player_id, input)
	# El primer jugador de este PC lleva el nombre de los ajustes (o el de --name). Se pide en el
	# tick: esta llamada llega dentro del reparto del registro.
	if (
		PlayerRegistry.is_local(player_id)
		and PlayerRegistry.get_local_index(player_id) == LOCAL_INDEX
	):
		_name_wishes.append(player_id)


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
		_notify(
			"La partida esta llena: no hay hueco para %s."
			% InputRouter.device_name(kind, device_id),
		)


## El anfitrion pidio empezar y no se puede.
func _on_start_refused(reason: StringName) -> void:
	if not _started:
		return
	if reason == RoundFlow.REFUSED_FEW_PLAYERS:
		_notify(
			"Para empezar hacen falta %d jugadores (hay %d)."
			% [_round_flow.min_players, PlayerRegistry.get_player_count()],
		)
	elif reason == RoundFlow.REFUSED_NOT_READY:
		_notify("No se puede empezar: no todos estan listos.")
	elif reason == RoundFlow.REFUSED_NOT_IN_LOBBY:
		_notify("La partida ya esta en marcha.")


## Empezo una sesion de red: hosteando, o aceptado por el host. Se ve su lobby.
func _on_session_started(mode: int) -> void:
	if not _started:
		return
	_in_session = true
	if mode == NetManager.Mode.CLIENT:
		_lobby.set_session_text("conectado a %s" % _session_target)
		_notify("Conectado a %s" % _session_target)
	else:
		_lobby.set_session_text("anfitrion en %s" % _session_target)
	_update_view()
	_arm_quick()


## La sesion de red termino y ya se esta en modo local, en la fase LOBBY, con el registro y el mundo
## vacios (los vaciaron PlayerRegistry, MatchState y SpawnManager, que escuchan la misma senal antes
## que este nodo). Se vuelve al menu; si no fue este proceso quien salio, el menu dice por que.
func _on_session_ended(reason: StringName) -> void:
	if not _started:
		return
	_in_session = false
	_quick_armed = false
	var text: String = ""
	if reason == NetManager.REASON_HOST_CLOSED:
		text = "El anfitrion cerro la partida o se perdio la conexion."
	elif reason == NetManager.REASON_VERSION_MISMATCH:
		text = "El anfitrion usa otra version del juego."
	elif reason == NetManager.REASON_MATCH_IN_PROGRESS:
		text = (
			"La partida de %s ya ha empezado: no se puede entrar a mitad. Prueba cuando vuelvan al lobby."
			% _session_target
		)
	elif reason == NetManager.REASON_LOAD_TIMEOUT:
		text = "El anfitrion te saco de la partida: el nivel tardo demasiado en cargar."
	elif reason == NetManager.REASON_KICKED:
		text = "El anfitrion te saco de la partida."
	elif reason != NetManager.REASON_LEFT:
		text = "No se pudo conectar con %s." % _session_target
	if not text.is_empty():
		_notify(text)
	open_menu(text)


## Ajustes del jugador que lee alguien de la escena principal. Clave vacia = se recargaron todos.
func _on_setting_changed(_key: StringName) -> void:
	_camera.shake_intensity = Settings.get_screen_shake_scale()
	if _started:
		_update_view()


## Pide al host el nombre de los jugadores de este PC que acaban de entrar (ver _on_player_added).
func _send_name_wishes() -> void:
	if _name_wishes.is_empty():
		return
	var wish: String = PlayerNames.get_local_wish()
	for player_id: int in _name_wishes:
		if not wish.is_empty() and PlayerRegistry.is_local(player_id):
			PlayerRegistry.request_set_name(player_id, wish)
	_name_wishes.clear()
