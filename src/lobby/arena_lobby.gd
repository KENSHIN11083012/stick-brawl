class_name ArenaLobby
extends Node
## El vestibulo jugable: el juego abre dentro de una sala (ArenaRoom) y el lobby ES esa sala. Nodo
## `Main/ArenaLobby`, que Main crea si `arena_enabled`. Mientras hay sesion y la partida esta en la
## fase LOBBY, la sala esta en el mundo y los jugadores del registro estan dentro como stickmen de
## verdad (simulados por su dueno, titeres en los demas procesos: las mismas apariciones, los
## mismos snapshots y los mismos golpes validados por el host que en una partida).
##
## Como se usa la sala:
##   entrar     moverse o pulsar un boton en un dispositivo libre (DeviceJoin en `arena_mode`). El
##              host da de alta al jugador y lo hace aparecer arriba: cae dentro.
##   empezar    ELIMINANDO A UN AMIGO. Con 2 jugadores o mas, los golpes suben el % de cada uno
##              (MatchState, como en una partida) y, cuando el de alguien llega a
##              `elimination_percent`, el host lo da por eliminado: avisa a todos (evento LOBBY_KO:
##              estallido y sonido donde estaba), lo hace desaparecer y, START_DELAY_MS despues,
##              empieza la partida con TODOS los jugadores, el eliminado incluido. Solo lo decide el
##              host, con el % que el lleva: ningun cliente puede pedirlo. La partida empieza con
##              todos al 0 % (cada aparicion lo pone a cero) y al volver a la sala, tambien.
##   cajas      se activan a punetazos: NIVEL (solo los jugadores del anfitrion) y COLOR (el
##              siguiente color libre para quien pega). En NIVEL un golpe normal pasa a la opcion
##              siguiente dentro de la lista de mapas elegida (automatico, cada mapa y, con un tema
##              por lista, dejarlo fuera) y un GOLPE FUERTE (cargado) pasa a la lista siguiente
##              (todos, en orden, cada tema: LobbyOptions). El dibujo de encima dice la lista. Lo
##              detecta el proceso de quien pega, con la capsula del hitbox de su ataque; un ataque
##              activa una caja como mucho una vez.
##   salir      mantener el boton de salir del dispositivo (DeviceJoin), o el menu (Esc o Start).
##   online     a la derecha de la sala LOCAL hay una puerta (LobbyDoor) que se abre empujandola
##              (andando contra ella) y lleva a la sala ONLINE. Alli las cajas grandes (LobbyBox) no
##              se golpean: uno SE METE. Cuando un jugador de este PC lleva DWELL_TICKS quieto dentro
##              de una, la caja se cierra con el dentro (su stickman deja de recibir entrada) y
##              empieza lo suyo; atacar, saltar o bloquear la abre otra vez y lo cancela.
##                BUSCAR PARTIDA  busca en la red local (LanDiscovery) una partida creada, en el
##                                lobby y con hueco, y se une a la primera que aparece. Si en
##                                SEARCH_TICKS no hay ninguna, la caja se abre y lo dice.
##                CREAR PARTIDA   a los HOST_DELAY_TICKS de cerrarse, este proceso pasa a hostear
##                                (con los jugadores que ya habia) y la caja suelta al jugador.
##                                Mientras hostea en el lobby y con hueco, se anuncia en la red
##                                local para que los demas la encuentren con BUSCAR PARTIDA.
##                UNIRSE POR IP   (una caja pequena, de golpear) abre un recuadro para escribir la
##                                direccion y el puerto. Al confirmar, este proceso deja su sala
##                                local y se une; sus dispositivos vuelven a entrar solos en la sala
##                                del anfitrion.
##              Cuando una sesion de red termina (la cerro el anfitrion, no se pudo conectar, se
##              salio desde el menu) se vuelve a la sala local, los dispositivos que jugaban entran
##              otra vez solos y el rotulo dice por que.
## Nadie se puede salir de la sala (esta cerrada); si aun asi alguien acaba fuera, el host lo hace
## caer otra vez desde arriba. La camara encuadra la sala (o las dos) donde hay jugadores de este PC.
##
## Para otras piezas:
##   add_crate(id, titulo, accion)   una caja mas en la fila de la sala. `accion` es una funcion
##                                   `(player_id: int, crate: LobbyCrate) -> void` que se llama en
##                                   el proceso de quien pega: ahi se decide (crate.bump() o
##                                   crate.refuse(texto)) y se envia la peticion que toque.
##   is_active()                     la sala esta puesta (sesion abierta y fase LOBBY)
##   get_room()                      la sala: rotulos, cajas y medidas
## Nada de la sala viaja por la red salvo LOBBY_KO: lo demas son los mensajes de siempre.

## El host dio por eliminado a ese jugador (llega a todos los procesos).
signal player_eliminated(player_id: int)

const CRATE_LEVEL: StringName = &"level"
const CRATE_COLOR: StringName = &"color"
const CRATE_JOIN_IP: StringName = &"join_ip"
const CRATE_INTERNET: StringName = &"internet"
## La corona sin rotulo de la sala local: vuelve a poner el final oculto (sale al desbloquearlo).
const CRATE_ENDING: StringName = &"ending"
const ENDING_CROWN_WIDTH: float = 90.0
const BOX_HOST: StringName = &"host"
const BOX_SEARCH: StringName = &"search"
## Ticks entre que se cierra la caja de buscar y se empieza a escuchar (0.1 s), y lo que dura la
## busqueda antes de rendirse (4 s).
const SEARCH_DELAY_TICKS: int = 12
const SEARCH_TICKS: int = 480
## Ticks que un jugador tiene que llevar quieto dentro de una caja para que se cierre (0.4 s), y lo
## que cuenta como "quieto" (px/s). Correr por dentro de la caja no la cierra.
const DWELL_TICKS: int = 48
const DWELL_MAX_SPEED: float = 80.0
## Ticks entre que se cierra la caja de crear partida y se empieza a hostear (0.3 s): lo que se
## tiene para arrepentirse.
const HOST_DELAY_TICKS: int = 36
## Ticks sin volver a contar a un jugador al que una caja acaba de soltar o de negarse.
const BOX_COOLDOWN_TICKS: int = 150
## Donde van las cajas de la sala online, desde su centro.
const BOX_HOST_X: float = 330.0
const BOX_SEARCH_X: float = -330.0
const CRATE_JOIN_IP_X: float = 720.0
const CRATE_INTERNET_X: float = -720.0
## El mural del lore (CrownLoop): centrado en la sala local, a esta fraccion del alto desde el techo.
const CROWN_LOOP_HEIGHT: float = 0.31
## La introduccion no sale con estos argumentos (pruebas y arranques directos a una partida).
const NO_INTRO_FLAGS: Array[String] = ["scenario", "quick", "host", "join", "no-intro"]
## Rapidez con la que la camara pasa de un encuadre a otro (1/s).
const VIEW_OMEGA: float = 7.0
const DOOR_VOLUME_DB: float = -4.0
## % de dano con el que un jugador queda eliminado en la sala: 4 golpes fuertes o 10 jabs.
const ELIMINATION_PERCENT: float = 50.0
## Lo que se espera (ms de red) entre la eliminacion y el inicio de la partida: que se vea.
const START_DELAY_MS: int = 500
## Lo que puede asomar un centro fuera de la sala antes de que el host lo devuelva dentro.
const BOUNDS_MARGIN: float = 60.0
## Fondo de la sala: el del primer nivel, el gris azulado de los menus.
const DESIGN_ID: int = 0
## Donde va el numero de dano respecto a la cadera: encima de la cabeza.
const MARK_OFFSET: Vector2 = Vector2(0.0, -96.0)
const MARK_DARKEN: float = 0.3
const KO_TRAUMA: float = 0.45
const SPAWN_VOLUME_DB: float = -8.0
## Ticks que se ve en la sala por que termino la sesion anterior, y el rotulo de "a jugar".
const REASON_TICKS: int = 720
const STARTING_TICKS: int = 240
const TEXT_ROOM: String = "LOCAL"
const TEXT_ROOM_HOSTING: String = "TU PARTIDA"
const TEXT_ROOM_CLIENT: String = "PARTIDA DE %s"
const TEXT_ROOM_ONLINE: String = "ONLINE"
const TEXT_SIGN_ONLINE: String = "ONLINE >"
const TEXT_SIGN_LOCAL: String = "< LOCAL"
const TEXT_ONLINE: String = "JUGAR ONLINE"
const TEXT_ONLINE_SUB: String = "METETE EN UNA CAJA"
const TEXT_CONNECTING: String = "CONECTANDO"
const TEXT_HOSTING: String = "PARTIDA CREADA"
const TEXT_HOSTING_SUB: String = "TU IP: %s   PUERTO: %d"
const TEXT_HOSTING_NO_IP_SUB: String = "PUERTO: %d"
const TEXT_HOSTING_LOCAL_SUB: String = "SOLO ESTE PC: %s   PUERTO: %d"
const TEXT_SEARCHING: String = "BUSCANDO PARTIDA"
const TEXT_SEARCHING_SUB: String = "EN TU RED LOCAL"
const TEXT_NOT_FOUND: String = "NO SE ENCONTRO NINGUNA PARTIDA"
const TEXT_NOT_FOUND_SUB: String = "PRUEBA CON UNIRSE POR IP"
const TEXT_BOX_SEARCH: String = "BUSCAR\nPARTIDA"
const TEXT_BOX_SEARCHING: String = "BUSCANDO..."
const TEXT_BOX_FOUND: String = "PARTIDA\nENCONTRADA"
const TEXT_BOX_NOT_FOUND: String = "NO SE ENCONTRO\nNINGUNA PARTIDA"
const TEXT_BOX_SEARCH_FAILED: String = "NO SE PUDO\nBUSCAR"
const TEXT_CLIENT: String = "CONECTADO"
const TEXT_BOX_HOST: String = "CREAR\nPARTIDA"
const TEXT_BOX_HOSTED: String = "PARTIDA\nCREADA"
const TEXT_BOX_HOST_FAILED: String = "NO SE PUDO\nCREAR"
const TEXT_JOIN_IP: String = "UNIRSE\nPOR IP"
## Por internet (Epic Online Services, sub-fase 11c: EosRoom y EosTransport).
const TEXT_INTERNET: String = "INTERNET"
const TEXT_NO_INTERNET: String = "SIN EOS\nEN ESTA BUILD"
const TEXT_EOS_HOSTING: String = "CREANDO LA PARTIDA"
const TEXT_EOS_JOINING: String = "BUSCANDO LA PARTIDA"
const TEXT_EOS_SUB: String = "POR INTERNET (EPIC)"
const TEXT_EOS_JOINING_SUB: String = "CODIGO %s"
const TEXT_HOSTING_CODE_SUB: String = "CODIGO: %s   (LOS DEMAS: CAJA INTERNET)"
const TEXT_CLIENT_CODE: String = "CODIGO %s"
const TEXT_ALREADY_ONLINE: String = "YA ESTAS\nEN UNA PARTIDA"
const LOCAL_ONLY_IP: String = "127.0.0.1"
const TEXT_JOIN: String = "MUEVETE PARA ENTRAR"
const TEXT_JOIN_SUB: String = "CON DOS JUGADORES, ELIMINA A UN AMIGO PARA EMPEZAR"
const TEXT_NEED_FRIEND: String = "FALTA UN AMIGO: QUE SE MUEVA O PULSE UN BOTON"
const TEXT_FIGHT: String = "ELIMINA A UN AMIGO PARA EMPEZAR"
const TEXT_FIGHT_SUB: String = "PEGALE HASTA EL %d %%"
const TEXT_STARTING: String = "ELIMINADO"
const TEXT_STARTING_SUB: String = "EMPIEZA LA PARTIDA"
const TEXT_BACK_HOME: String = "HAS VUELTO A TU SALA"
const TEXT_LEVEL: String = "NIVEL"
## Lo que se lee bajo el dibujo del nivel: como se cambia de lista de mapas.
const TEXT_LIST_HINT: String = "GOLPE FUERTE: OTRA LISTA"
const TEXT_COLOR: String = "COLOR"
const TEXT_HOST_ONLY: String = "SOLO EL\nANFITRION"
const TEXT_NO_COLOR: String = "NO HAY\nOTRO LIBRE"
## Por que termino una sesion de red (los motivos de NetManager.session_ended), en corto.
const REASON_TEXTS: Dictionary[StringName, String] = {
	&"connect_failed": "NO SE PUDO CONECTAR",
	&"host_closed": "EL ANFITRION CERRO LA PARTIDA",
	&"version_mismatch": "EL ANFITRION USA OTRA VERSION",
	&"match_in_progress": "ESA PARTIDA YA HA EMPEZADO",
	&"load_timeout": "EL NIVEL TARDO DEMASIADO EN CARGAR",
	&"kicked": "EL ANFITRION TE SACO DE LA PARTIDA",
}

## % con el que el host da por eliminado a un jugador. Solo cuenta el valor del host.
var elimination_percent: float = ELIMINATION_PERCENT
## Avisos de eliminacion (LOBBY_KO) que ha visto este proceso, golpes a cajas detectados aqui y
## jugadores que el host tuvo que devolver a la sala (pruebas).
var ko_count: int = 0
var crate_hits: int = 0
var rescues: int = 0
## Donde escucha la partida que se crea desde la caja: "*" (todas las interfaces: otros PCs pueden
## entrar, y Windows pregunta por el Firewall la primera vez) salvo que se diga otra cosa con
## --bind; en las pruebas automaticas, solo este PC. Y en que puerto (--port).
var host_bind_ip: String = "*"
var host_port: int = Protocol.DEFAULT_PORT
## Solo para pruebas: la partida que hostea este proceso se anuncia en la red local tambien cuando
## no se puede entrar (llena, o fuera del lobby), para comprobar que quien busca no la ofrece.
var debug_announce_always: bool = false
## Partidas encontradas con la caja de buscar (pruebas).
var searches_found: int = 0

var _main: Main = null
var _router: InputRouter = null
var _device_join: DeviceJoin = null
var _flow: RoundFlow = null
var _options: LobbyOptions = null
var _spawner: SpawnManager = null
var _camera: CameraRig = null
var _slot: Node = null
var _sfx: SfxPlayer = null
var _room: ArenaRoom = null
var _menu: LobbyMenu = null
var _join_overlay: JoinOverlay = null
var _discovery: LanDiscovery = null
## Lo ultimo que se anuncio ("puerto/jugadores/en el lobby"): la baliza solo se rehace si cambia.
var _announced: String = ""
## Lo que hay dentro de cada caja de meterse: quien, y cuanto lleva.
var _box_states: Dictionary[StringName, BoxState] = { }
## Dispositivos de este PC que tenian jugador en el ultimo tick, y los que hay que volver a meter
## en cuanto se pueda (al cambiar de sesion el registro se vacia y los dispositivos quedan libres).
var _devices: Array[DeviceMemo] = []
var _rejoin: Array[DeviceMemo] = []
## A quien se esta conectando o esta conectado este proceso ("ip:puerto"), y donde escucha si hostea.
var _target: String = ""
var _hosted_bind: String = LOCAL_ONLY_IP
## Codigo de la partida por internet que hostea este proceso ("" si es por IP o no hay), y el que se esta
## buscando para unirse.
var _hosted_code: String = ""
var _wanted_code: String = ""
## Se esta creando o buscando una partida por internet (antes de que haya sesion de red).
var _eos_hosting: bool = false
var _eos_joining: bool = false
var _eos_room: EosRoom = null
var _code_overlay: CodeOverlay = null
## El lore (docs/LORE.md): el mural de la pared y la introduccion de la primera vez.
var _crown_loop: CrownLoop = null
var _intro: IntroOverlay = null
## Lo que lleva este PC del lore (victorias para el final oculto) y el final abierto ahora.
var _lore: LoreProgress = null
var _ending: EndingOverlay = null
## Lo que encuadra la camara ahora (va detras de lo que toca, suave).
var _view: Rect2 = Rect2()
var _preview: LevelPreview = null
## Ataque (AttackData.id) del golpe que esta activando una caja: lo lee la accion de la caja.
var _crate_attack_id: int = AttackData.NO_ID
var _design: BackdropDesign = null
var _crate_actions: Dictionary[StringName, Callable] = { }
## Ultimo ataque de cada jugador de este proceso que ya activo una caja: vida y numero de ataque.
var _punch_marks: Dictionary[int, int] = { }
## (Host) Hay una eliminacion en marcha: quien, y a que hora de red empieza la partida.
var _eliminating: bool = false
var _ko_player: int = PlayerRegistry.NO_PLAYER
var _start_at_ms: int = 0
## Color que tenia cada jugador la ultima vez que cambio el registro, y (host) jugadores que hay
## que volver a hacer aparecer porque lo cambiaron.
var _colors: Dictionary[int, int] = { }
var _recolored: PackedInt32Array = PackedInt32Array()
var _reason: String = ""
var _reason_sub: String = TEXT_BACK_HOME
var _reason_ticks_left: int = 0
var _starting_ticks_left: int = 0


## Crea el nodo. Hay que colgarlo de `main` despues.
static func create(main: Main) -> ArenaLobby:
	var arena: ArenaLobby = ArenaLobby.new()
	arena.name = "ArenaLobby"
	arena._main = main
	return arena


func _ready() -> void:
	_router = _main.get_router()
	_device_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_options = _main.get_lobby_options()
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_camera = _main.get_node("CameraRig") as CameraRig
	_slot = _main.get_node("World/LevelSlot")
	_sfx = _main.get_node_or_null("SfxPlayer") as SfxPlayer
	# En la sala: unirse es moverse, quien esta dentro ya esta listo y los golpes valen.
	_device_join.arena_mode = true
	_flow.require_ready = false
	(_main.get_node("CombatAuthority") as CombatAuthority).lobby_hits_enabled = true
	host_port = CmdArgs.get_int("port", Protocol.DEFAULT_PORT)
	_hosted_bind = CmdArgs.get_string("bind", LOCAL_ONLY_IP)
	if CmdArgs.has_flag("bind"):
		host_bind_ip = _hosted_bind
	elif CmdArgs.has_flag("scenario"):
		# Las pruebas no escuchan fuera de este PC: no debe saltar el aviso del Firewall.
		host_bind_ip = LOCAL_ONLY_IP
	_target = "%s:%d" % [CmdArgs.get_string("join", LOCAL_ONLY_IP), host_port]
	_design = BackdropDesign.build(DESIGN_ID)
	_room = ArenaRoom.new()
	_room.set_look(_design)
	add_crate(CRATE_COLOR, TEXT_COLOR, _on_color_crate)
	add_crate(CRATE_LEVEL, TEXT_LEVEL, _on_level_crate)
	var online_center: float = _room.get_room_rect(ArenaRoom.ROOM_ONLINE).get_center().x
	_add_box(BOX_SEARCH, TEXT_BOX_SEARCH, online_center + BOX_SEARCH_X)
	_add_box(BOX_HOST, TEXT_BOX_HOST, online_center + BOX_HOST_X)
	_discovery = LanDiscovery.new()
	_discovery.name = "LanDiscovery"
	add_child(_discovery)
	var join_crate: LobbyCrate = LobbyCrate.create(CRATE_JOIN_IP, TEXT_JOIN_IP)
	_room.add_crate_at(join_crate, online_center + CRATE_JOIN_IP_X)
	_crate_actions[CRATE_JOIN_IP] = _on_join_ip_crate
	var internet_crate: LobbyCrate = LobbyCrate.create(CRATE_INTERNET, TEXT_INTERNET)
	_room.add_crate_at(internet_crate, online_center + CRATE_INTERNET_X)
	_crate_actions[CRATE_INTERNET] = _on_internet_crate
	_eos_room = EosRoom.new()
	_eos_room.name = "EosRoom"
	add_child(_eos_room)
	_eos_room.room_ready.connect(_on_eos_room_ready)
	_eos_room.owner_found.connect(_on_eos_owner_found)
	_eos_room.failed.connect(_on_eos_failed)
	_room.get_door().opened.connect(_on_door_moved)
	_room.get_door().closed.connect(_on_door_moved)
	_preview = LevelPreview.new()
	UiTheme.apply(_preview)
	_preview.scale = Vector2(0.72, 0.72)
	_preview.size = LevelPreview.BOX_SIZE
	_preview.modulate = Color(1.0, 1.0, 1.0, 0.8)
	_preview.set_hint(TEXT_LIST_HINT)
	var level_crate: LobbyCrate = _room.get_crate(CRATE_LEVEL)
	_preview.position = level_crate.position + Vector2(
		-LevelPreview.BOX_SIZE.x * 0.36,
		-LobbyCrate.SIZE.y - 24.0 - LevelPreview.BOX_SIZE.y * 0.72,
	)
	_room.add_prop(_preview)
	_crown_loop = CrownLoop.new()
	_crown_loop.name = "CrownLoop"
	var local_rect: Rect2 = _room.get_room_rect(ArenaRoom.ROOM_LOCAL)
	_crown_loop.position = Vector2(
		local_rect.get_center().x,
		local_rect.position.y + local_rect.size.y * CROWN_LOOP_HEIGHT,
	)
	_room.add_prop(_crown_loop)
	_lore = LoreProgress.new()
	_lore.name = "LoreProgress"
	add_child(_lore)
	_lore.ending_due.connect(show_ending)
	if LoreProgress.is_unlocked():
		_add_ending_crate()
	_menu = LobbyMenu.new()
	_menu.router = _router
	_main.get_node("UI").add_child(_menu)
	_menu.opened.connect(_on_menu_toggled)
	_menu.closed.connect(_on_menu_toggled)
	_menu.leave_room_pressed.connect(_on_leave_room)
	_menu.leave_session_confirmed.connect(_on_leave_session)
	_menu.quit_confirmed.connect(_on_quit)
	_join_overlay = JoinOverlay.new()
	_main.get_node("UI").add_child(_join_overlay)
	_join_overlay.confirmed.connect(_on_join_confirmed)
	_join_overlay.cancelled.connect(_on_menu_toggled)
	_code_overlay = CodeOverlay.new()
	_main.get_node("UI").add_child(_code_overlay)
	_code_overlay.host_requested.connect(_on_internet_host_requested)
	_code_overlay.join_requested.connect(_on_internet_join_requested)
	_code_overlay.cancelled.connect(_on_menu_toggled)
	MatchState.phase_changed.connect(_on_phase_changed)
	PlayerRegistry.changed.connect(_on_registry_changed)
	NetManager.event_received.connect(_on_event)
	NetManager.peer_joined.connect(_on_peer_joined)
	NetManager.session_started.connect(_on_session_started)
	NetManager.session_ended.connect(_on_session_ended)
	_spawner.player_spawned.connect(_on_player_spawned)
	_options.changed.connect(_refresh_crates)
	_refresh_crates()
	_sync_room()
	if should_show_intro():
		show_intro()


func _exit_tree() -> void:
	# La sala solo cuelga del mundo durante el lobby: si ahora no cuelga de nadie, se libera aqui.
	if _room != null and not _room.is_inside_tree():
		_room.free()
		_room = null


func _physics_process(delta: float) -> void:
	_sync_room()
	_remember_devices()
	_update_announcement()
	if not is_active():
		return
	_rejoin_devices()
	if NetManager.is_host():
		_host_step()
	_check_crates()
	_step_door()
	_step_boxes()
	_reason_ticks_left = maxi(_reason_ticks_left - 1, 0)
	_starting_ticks_left = maxi(_starting_ticks_left - 1, 0)
	_refresh_texts()
	_step_camera(delta)


func _process(_delta: float) -> void:
	if is_active():
		_refresh_marks()

# --- Lo que pueden usar los demas ---


## La sala esta puesta: hay sesion y la partida esta en la fase LOBBY.
func is_active() -> bool:
	return _room != null and _room.is_inside_tree()


func get_room() -> ArenaRoom:
	return _room


func get_menu() -> LobbyMenu:
	return _menu


func get_join_overlay() -> JoinOverlay:
	return _join_overlay


func get_code_overlay() -> CodeOverlay:
	return _code_overlay


## El mural del lore de la sala local.
func get_crown_loop() -> CrownLoop:
	return _crown_loop


## La introduccion abierta ahora, o null.
func get_intro() -> IntroOverlay:
	return _intro


## Verdadero si toca la introduccion al abrir la sala: la primera vez en este PC, y nunca en las pruebas ni
## al arrancar directo a una partida.
static func should_show_intro() -> bool:
	if Settings.get_progress(Settings.INTRO_SEEN) != 0:
		return false
	for flag: String in NO_INTRO_FLAGS:
		if CmdArgs.has_flag(flag):
			return false
	return true


## Abre la introduccion encima de la sala (si no esta ya). Mientras dura, los jugadores de este PC no reciben
## entrada. Al cerrarse queda apuntada como vista.
func show_intro() -> IntroOverlay:
	if _intro != null:
		return _intro
	_intro = IntroOverlay.new()
	_main.get_node("UI").add_child(_intro)
	_intro.closed.connect(_on_intro_closed)
	_main.refresh_input_gates()
	return _intro


func _on_intro_closed() -> void:
	_intro = null
	Settings.set_progress(Settings.INTRO_SEEN, 1)
	Settings.save()
	_main.refresh_input_gates()


## El contador del lore de este PC.
func get_lore_progress() -> LoreProgress:
	return _lore


## El final oculto abierto ahora, o null.
func get_ending() -> EndingOverlay:
	return _ending


## Abre el final oculto encima de la sala (si no esta ya). Al cerrarse queda apuntado como visto y aparece la
## corona de la sala local para volver a verlo.
func show_ending() -> EndingOverlay:
	if _ending != null:
		return _ending
	_ending = EndingOverlay.new()
	_main.get_node("UI").add_child(_ending)
	_ending.closed.connect(_on_ending_closed)
	_main.refresh_input_gates()
	return _ending


func _on_ending_closed() -> void:
	_ending = null
	Settings.set_progress(Settings.ENDING_SEEN, 1)
	Settings.save()
	_add_ending_crate()
	_main.refresh_input_gates()


## La corona sin rotulo en la fila de cajas de la sala local (una vez).
func _add_ending_crate() -> void:
	if _room.get_crate(CRATE_ENDING) != null:
		return
	var crate: LobbyCrate = add_crate(CRATE_ENDING, "", _on_ending_crate)
	var crown: Control = Crown.make_icon(ENDING_CROWN_WIDTH)
	crown.name = "Crown"
	var crown_size: Vector2 = crown.custom_minimum_size
	crown.size = crown_size
	crown.position = Vector2(-crown_size.x * 0.5, -LobbyCrate.SIZE.y * 0.5 - crown_size.y * 0.5)
	crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crate.add_child(crown)


func _on_ending_crate(_player_id: int, crate: LobbyCrate) -> void:
	crate.bump()
	show_ending()


## Activa una caja como si la golpeara ese jugador (pruebas y escenarios). Falso si no existe.
func use_crate(crate_id: StringName, player_id: int) -> bool:
	var crate: LobbyCrate = _room.get_crate(crate_id)
	var action: Callable = _crate_actions.get(crate_id, Callable())
	if crate == null or not action.is_valid():
		return false
	action.call(player_id, crate)
	return true


## Las partidas por internet (la sala de EOS de este proceso).
func get_eos_room() -> EosRoom:
	return _eos_room


## Codigo de la partida por internet que hostea este proceso, o "".
func get_hosted_code() -> String:
	return _hosted_code


## El buscador de partidas de la red local (y quien anuncia la de este proceso).
func get_discovery() -> LanDiscovery:
	return _discovery


## Hay un menu del vestibulo abierto en este PC (los jugadores de aqui estan sin entrada).
func has_open_menu() -> bool:
	return (
		(_menu != null and _menu.is_open()) or (_join_overlay != null and _join_overlay.is_open())
		or (_code_overlay != null and _code_overlay.is_open()) or _intro != null or _ending != null
	)


## Jugador que esta dentro de esa caja cerrada, o PlayerRegistry.NO_PLAYER.
func get_box_occupant(box_id: StringName) -> int:
	var state: BoxState = _box_states.get(box_id)
	return state.occupant if state != null else PlayerRegistry.NO_PLAYER


## Deja la sala local y se une a la partida de `address`:`port`. Los dispositivos que tenian
## jugador entran solos en la sala del anfitrion cuando acepta (o vuelven a la local si no se puede
## conectar, y la sala dice por que). No hace nada con una sesion de red ya abierta.
func join(address: String, port: int) -> Error:
	if NetManager.mode != NetManager.Mode.OFFLINE or not is_active():
		return ERR_ALREADY_IN_USE
	_open_all_boxes()
	_rejoin = _devices.duplicate()
	# La sala local se queda sin nadie: los jugadores de este PC seran otros en la del anfitrion.
	PlayerRegistry.host_clear()
	_target = "%s:%d" % [address, port]
	return _main.start_join_game(address, port)


## Anade una caja a la fila de la sala. `action`: `(player_id: int, crate: LobbyCrate) -> void`, se
## llama en el proceso de quien la golpea (ver la cabecera).
func add_crate(crate_id: StringName, title: String, action: Callable) -> LobbyCrate:
	var crate: LobbyCrate = LobbyCrate.create(crate_id, title)
	_room.add_crate(crate)
	_crate_actions[crate_id] = action
	return crate


## Por que termino la sesion anterior, tal como lo dice Main: en la sala se ve el motivo corto
## (REASON_TEXTS) como rotulo y esta frase en la linea de avisos, que sale de Main.get_notice().
func show_reason(_text: String) -> void:
	pass


## (Host) Da por eliminado a un jugador de la sala y deja en marcha el inicio de la partida.
## Devuelve false, sin hacer nada, si no toca: no decide este proceso, la sala no esta puesta, ya
## hay una eliminacion en marcha, hay menos de 2 jugadores o ese jugador no esta en la sala. Lo
## llama este nodo cuando el % de alguien llega al tope.
func host_eliminate(player_id: int) -> bool:
	if not NetManager.is_host() or not is_active() or _eliminating:
		return false
	if _ko_player != PlayerRegistry.NO_PLAYER or PlayerRegistry.get_player_count() < 2:
		return false
	var life_id: int = _spawner.get_life_id(player_id)
	if life_id == SpawnManager.NO_LIFE:
		return false
	_eliminating = true
	_ko_player = player_id
	_start_at_ms = NetManager.now_ms() + START_DELAY_MS
	NetManager.broadcast_event(
		Protocol.Event.LOBBY_KO,
		Protocol.encode_spawn_player(player_id, life_id, _spawner.get_player_center(player_id)),
	)
	_spawner.host_despawn_player(player_id)
	return true


## (Host) Hay una eliminacion en marcha (la partida esta a punto de empezar).
func is_eliminating() -> bool:
	return _eliminating

# --- La sala y la fase ---


## Mete o saca la sala del mundo segun toque, y con ella su fondo, su encuadre y su menu.
func _sync_room() -> void:
	var wanted: bool = _main.is_in_session() and MatchState.is_in_lobby()
	if wanted != _room.is_inside_tree():
		if wanted:
			_room.get_door().reset()
			_slot.add_child(_room)
			_view = _get_target_view()
			_camera.frame(_view)
		else:
			_open_all_boxes()
			_join_overlay.cancel()
			_slot.remove_child(_room)
		_menu.available = wanted
	if not wanted:
		return
	# El fondo lo quita FxRig cada vez que se descarga un nivel: la sala pone el suyo.
	var rig: FxRig = FxRig.get_current()
	if rig != null and rig.get_backdrop().get_design() == null:
		rig.get_backdrop().show_design(_design)


## Lo que hay que encuadrar: la sala (o las dos) donde hay jugadores de este PC; sin ninguno, lo
## que ya se estaba viendo (al principio, la sala local).
func _get_target_view() -> Rect2:
	var target: Rect2 = Rect2()
	for player_id: int in PlayerRegistry.get_local_player_ids():
		if _spawner.get_player_node(player_id) == null:
			continue
		var room: int = _room.get_room_at(_spawner.get_player_center(player_id))
		var rect: Rect2 = _room.get_view_rect(room)
		target = rect if not target.has_area() else target.merge(rect)
	if target.has_area():
		return target
	return _view if _view.has_area() else _room.get_view_rect(ArenaRoom.ROOM_LOCAL)


## La camara va hacia su encuadre sin saltos (al pasar de una sala a otra, se desliza).
func _step_camera(delta: float) -> void:
	var target: Rect2 = _get_target_view()
	var blend: float = 1.0 - exp(-VIEW_OMEGA * delta)
	var corner: Vector2 = _view.position.lerp(target.position, blend)
	var far_corner: Vector2 = _view.end.lerp(target.end, blend)
	if corner.distance_to(target.position) < 0.5 and far_corner.distance_to(target.end) < 0.5:
		_view = target
	else:
		_view = Rect2(corner, far_corner - corner)
	_camera.frame(_view)


func _on_phase_changed(_phase: int, _previous: int) -> void:
	_eliminating = false
	_ko_player = PlayerRegistry.NO_PLAYER
	_starting_ticks_left = 0
	_punch_marks.clear()
	_recolored.clear()
	_sync_room()


func _on_session_started(mode: int) -> void:
	_reason_ticks_left = 0
	_open_all_boxes()
	if mode == NetManager.Mode.CLIENT:
		# La sala es ahora la del anfitrion: lo que hubiera en la de este PC ya no vale.
		_spawner.clear_world()


## La sesion de red termino: se vuelve a la sala local (lo hace Main) y la sala dice por que.
func _on_session_ended(reason: StringName) -> void:
	if not _hosted_code.is_empty():
		_eos_room.close()
		_hosted_code = ""
	_eliminating = false
	_ko_player = PlayerRegistry.NO_PLAYER
	_reason = REASON_TEXTS.get(reason, "")
	_reason_sub = TEXT_BACK_HOME
	_reason_ticks_left = REASON_TICKS if not _reason.is_empty() else 0
	_open_all_boxes()
	if _rejoin.is_empty():
		# Los dispositivos que jugaban vuelven a entrar, ahora en la sala local.
		_rejoin = _devices.duplicate()
	_sync_room()

# --- Host: quien esta en la sala y quien queda eliminado ---


func _host_step() -> void:
	_respawn_recolored()
	var bounds: Rect2 = _room.get_bounds().grow(BOUNDS_MARGIN)
	for player_id: int in PlayerRegistry.get_player_ids():
		if player_id == _ko_player:
			continue
		if _spawner.get_player_node(player_id) == null:
			# Recien llegado (o de vuelta de una partida): cae desde arriba.
			_spawner.host_spawn_player(player_id, _room.get_drop_point(player_id))
		elif not bounds.has_point(_spawner.get_player_center(player_id)):
			rescues += 1
			_spawner.host_spawn_player(player_id, _room.get_drop_point(player_id))
	if _eliminating:
		if NetManager.now_ms() >= _start_at_ms:
			_host_start_match()
		return
	if _ko_player != PlayerRegistry.NO_PLAYER or PlayerRegistry.get_player_count() < 2:
		return
	for player_id: int in _spawner.get_spawned_ids():
		if MatchState.get_percent(player_id) >= elimination_percent:
			host_eliminate(player_id)
			return


## (Host) Paso el tiempo de la eliminacion: empieza la partida. Si ya no se puede (se fue alguien y
## queda uno solo), el eliminado vuelve a caer en la sala y no pasa nada mas.
func _host_start_match() -> void:
	_eliminating = false
	if not _flow.can_start_match():
		_ko_player = PlayerRegistry.NO_PLAYER
		return
	_flow.host_start_match(_options.host_pick_level(), _options.host_pick_level)


## (Host) Quien cambio de color aparece otra vez donde estaba, ya con el nuevo, y con el % que tenia
## (una aparicion lo pone a cero: cambiar de color no cura).
func _respawn_recolored() -> void:
	if _recolored.is_empty():
		return
	var batch: PackedInt32Array = _recolored.duplicate()
	_recolored.clear()
	for player_id: int in batch:
		if player_id == _ko_player or _spawner.get_player_node(player_id) == null:
			continue
		var percent: float = MatchState.get_percent(player_id)
		_spawner.host_spawn_player(player_id, _spawner.get_player_center(player_id))
		if percent > 0.0:
			MatchState.host_set_percent(player_id, percent)


func _on_registry_changed() -> void:
	var seen: Dictionary[int, int] = { }
	for player_id: int in PlayerRegistry.get_player_ids():
		var color_id: int = PlayerRegistry.get_color_id(player_id)
		seen[player_id] = color_id
		var changed: bool = _colors.has(player_id) and _colors[player_id] != color_id
		if changed and NetManager.is_host() and is_active() and not _recolored.has(player_id):
			# Se atiende en el tick de este nodo, no en mitad del reparto del registro.
			_recolored.append(player_id)
	_colors = seen
	_refresh_crates()


## (Host) Quien entra en la sesion no vio los golpes de antes: se le dice el % de cada uno.
func _on_peer_joined(peer_id: int) -> void:
	if not is_active():
		return
	for player_id: int in PlayerRegistry.get_player_ids():
		var tenths: int = MatchState.get_percent_tenths(player_id)
		if tenths > 0:
			NetManager.send_event_to(
				peer_id,
				Protocol.Event.PLAYER_PERCENT,
				Protocol.encode_player_percent(player_id, tenths),
			)

# --- Todos: lo que se ve y se oye ---


func _on_event(_seq: int, kind: int, data: PackedByteArray) -> void:
	if kind != Protocol.Event.LOBBY_KO:
		return
	var knockout: Protocol.SpawnPlayer = Protocol.decode_spawn_player(data)
	if not knockout.valid:
		return
	ko_count += 1
	_starting_ticks_left = STARTING_TICKS
	var color: Color = PlayerRegistry.get_color(knockout.player_id)
	FxRig.spawn_burst(FxParticles.KIND_KO, knockout.hip_position, color, Vector2.UP)
	_play(SfxLibrary.KO, knockout.hip_position.x)
	_camera.add_trauma(KO_TRAUMA)
	player_eliminated.emit(knockout.player_id)


## Alguien aparece en la sala: un anillo y un sonido flojo donde cae.
func _on_player_spawned(player_id: int, node: Node2D) -> void:
	if not is_active():
		return
	var center: Vector2 = FxRig.get_node_center(node)
	FxRig.spawn_burst(FxParticles.KIND_SPAWN, center, PlayerRegistry.get_color(player_id))
	_play(SfxLibrary.RESPAWN, center.x, SPAWN_VOLUME_DB)


func _refresh_texts() -> void:
	var players: int = PlayerRegistry.get_player_count()
	var title: String = TEXT_JOIN
	var subtitle: String = TEXT_JOIN_SUB
	if _starting_ticks_left > 0:
		title = TEXT_STARTING
		subtitle = TEXT_STARTING_SUB
	elif _reason_ticks_left > 0:
		title = _reason
		subtitle = _reason_sub
	elif players >= 2:
		title = TEXT_FIGHT
		subtitle = TEXT_FIGHT_SUB % roundi(elimination_percent)
	elif players == 1:
		subtitle = TEXT_NEED_FRIEND
	var room: int = ArenaRoom.ROOM_LOCAL
	_room.set_text(room, ArenaRoom.TEXT_TITLE, title)
	_room.set_text(room, ArenaRoom.TEXT_SUBTITLE, subtitle)
	_room.set_text(room, ArenaRoom.TEXT_LABEL, _get_room_label())
	_room.set_text(room, ArenaRoom.TEXT_SIGN, TEXT_SIGN_ONLINE)
	# La sala online: como esta la sesion de red.
	var online_title: String = TEXT_ONLINE
	var online_subtitle: String = TEXT_ONLINE_SUB
	if _discovery.is_searching():
		online_title = TEXT_SEARCHING
		online_subtitle = TEXT_SEARCHING_SUB
	elif _eos_hosting:
		online_title = TEXT_EOS_HOSTING
		online_subtitle = TEXT_EOS_SUB
	elif _eos_joining:
		online_title = TEXT_EOS_JOINING
		online_subtitle = TEXT_EOS_JOINING_SUB % _wanted_code
	elif _reason_ticks_left > 0:
		online_title = _reason
		online_subtitle = _reason_sub
	else:
		match NetManager.mode:
			NetManager.Mode.CONNECTING:
				online_title = TEXT_CONNECTING
				online_subtitle = _target
			NetManager.Mode.CLIENT:
				online_title = TEXT_CLIENT
				online_subtitle = TEXT_ROOM_CLIENT % _target
			NetManager.Mode.HOSTING:
				online_title = TEXT_HOSTING
				online_subtitle = _get_hosting_text()
	room = ArenaRoom.ROOM_ONLINE
	_room.set_text(room, ArenaRoom.TEXT_TITLE, online_title)
	_room.set_text(room, ArenaRoom.TEXT_SUBTITLE, online_subtitle)
	_room.set_text(room, ArenaRoom.TEXT_LABEL, TEXT_ROOM_ONLINE)
	_room.set_text(room, ArenaRoom.TEXT_SIGN, TEXT_SIGN_LOCAL)
	for index: int in ArenaRoom.ROOM_COUNT:
		_room.set_text(index, ArenaRoom.TEXT_NOTICE, _main.get_notice())
		_room.set_text(index, ArenaRoom.TEXT_COUNT, "%d/%d" % [players, Protocol.MAX_PLAYERS])


## El rotulo de la esquina de la sala principal: de quien es la sala.
func _get_room_label() -> String:
	match NetManager.mode:
		NetManager.Mode.HOSTING:
			return TEXT_ROOM_HOSTING
		NetManager.Mode.CLIENT:
			return TEXT_ROOM_CLIENT % _target
		NetManager.Mode.CONNECTING:
			return TEXT_CONNECTING
	return TEXT_ROOM


## Como se entra por IP en la partida que hostea este proceso, en una linea: la direccion de este PC
## en su red local (la que tienen que escribir los demas) y el puerto, o que solo se puede desde
## este PC. Quien esta en la misma red no necesita ni eso: le sale en BUSCAR PARTIDA.
func _get_hosting_text() -> String:
	if not _hosted_code.is_empty():
		return TEXT_HOSTING_CODE_SUB % _hosted_code
	if _hosted_bind == LOCAL_ONLY_IP:
		return TEXT_HOSTING_LOCAL_SUB % [LOCAL_ONLY_IP, host_port]
	var address: String = get_lan_address()
	if address.is_empty():
		return TEXT_HOSTING_NO_IP_SUB % host_port
	return TEXT_HOSTING_SUB % [address, host_port]


## Direccion IPv4 de este PC en su red local (192.168.x.x, 10.x.x.x, 172.16-31.x.x), o "" si no
## tiene ninguna: la de la tarjeta de red de verdad, no la de un adaptador virtual (ver
## LanDiscovery.pick_lan_address).
static func get_lan_address() -> String:
	return LanDiscovery.pick_lan_address(IP.get_local_interfaces())


## Verdadero si `address` es una IPv4 de red privada.
static func is_lan_address(address: String) -> bool:
	return LanDiscovery.is_private_ipv4(address)


## Anuncia en la red local la partida que hostea este proceso mientras se puede entrar en ella (en
## el lobby y con hueco), y deja de anunciarla en cuanto no. Una partida que solo escucha en este
## PC se anuncia solo en este PC.
func _update_announcement() -> void:
	# Una partida por internet (EOS) no escucha por IP: no se anuncia en la red local.
	var hosting: bool = NetManager.mode == NetManager.Mode.HOSTING and _hosted_code.is_empty()
	var players: int = PlayerRegistry.get_player_count()
	var in_lobby: bool = MatchState.is_in_lobby()
	var open: bool = hosting and in_lobby and players < Protocol.MAX_PLAYERS
	if not (open or (hosting and debug_announce_always)):
		if _discovery.is_announcing():
			_discovery.set_announcement(false)
		_announced = ""
		return
	var signature: String = "%d/%d/%s" % [host_port, players, in_lobby]
	if signature == _announced:
		return
	_announced = signature
	_discovery.announce_local_only = _hosted_bind == LOCAL_ONLY_IP
	_discovery.set_announcement(
		true,
		host_port,
		players,
		Protocol.MAX_PLAYERS,
		in_lobby,
		get_host_name(),
	)


## Nombre con el que se anuncia este PC.
static func get_host_name() -> String:
	var computer: String = OS.get_environment("COMPUTERNAME").strip_edges()
	return computer if not computer.is_empty() else "PC"


## El numero de dano de cada jugador de la sala, pequeno y encima de su cabeza. Sin dano, nada.
func _refresh_marks() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var texts: PackedStringArray = PackedStringArray()
	var colors: PackedColorArray = PackedColorArray()
	for player_id: int in _spawner.get_spawned_ids():
		var percent: float = MatchState.get_percent(player_id)
		if percent <= 0.0:
			continue
		points.append(_spawner.get_player_center(player_id) + MARK_OFFSET)
		texts.append("%d%%" % roundi(percent))
		colors.append(PlayerRegistry.get_color(player_id).darkened(MARK_DARKEN))
	_room.set_marks(points, texts, colors)


func _play(sound: StringName, world_x: float = NAN, volume_db: float = 0.0) -> void:
	if _sfx != null:
		_sfx.play(sound, world_x, volume_db)

# --- Cajas ---


## Mira si el ataque en curso de algun jugador de este proceso toca una caja. Cada ataque activa
## como mucho una caja y una sola vez, aunque el golpe siga dentro de ella varios ticks.
func _check_crates() -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			continue
		var hitbox: Hitbox = stickman.get_hitbox()
		if not hitbox.is_active():
			continue
		var mark: int = (stickman.life_id << 16) | hitbox.attack_seq
		if _punch_marks.get(player_id, -1) == mark:
			continue
		for crate: LobbyCrate in _room.get_crates():
			if crate.touches_capsule(
				hitbox.global_position,
				hitbox.direction,
				hitbox.get_reach(),
				hitbox.get_radius(),
			):
				_punch_marks[player_id] = mark
				_hit_crate(crate, player_id, hitbox)
				break


func _hit_crate(crate: LobbyCrate, player_id: int, hitbox: Hitbox) -> void:
	crate_hits += 1
	var contact: Vector2 = hitbox.get_contact_point(crate.get_rect().get_center())
	FxRig.spawn_burst(
		FxParticles.KIND_HIT_LIGHT,
		contact,
		PlayerRegistry.get_color(player_id),
		hitbox.direction,
	)
	var refusals_before: int = crate.refusals
	_crate_attack_id = hitbox.attack_id
	var action: Callable = _crate_actions.get(crate.crate_id, Callable())
	if action.is_valid():
		action.call(player_id, crate)
	var refused: bool = crate.refusals != refusals_before
	_play(SfxLibrary.UI_BACK if refused else SfxLibrary.UI_MOVE, contact.x)


## Caja NIVEL. Con un golpe normal, el siguiente de la lista de mapas elegida (automatico, sus
## niveles y, con un tema por lista, "fuera"); con un golpe fuerte, la lista siguiente (todos, en
## orden y cada tema). Lo elige el anfitrion (o cualquiera en la sala local).
func _on_level_crate(_player_id: int, crate: LobbyCrate) -> void:
	if not NetManager.is_host():
		crate.refuse(TEXT_HOST_ONLY)
		return
	crate.bump()
	if _crate_attack_id == ContentDB.ATTACK_STRONG_PUNCH:
		_options.request_step_theme(1)
	else:
		_options.request_step_map()


## Lo que ensena el dibujo cuando no hay un nivel concreto elegido: al azar, en orden o tema fuera.
func _get_preview_symbol() -> String:
	if _options.is_theme_excluded(_options.theme_choice):
		return LevelPreview.SYMBOL_EXCLUDED
	if _options.theme_choice == LevelPicker.THEME_ORDER:
		return LevelPreview.SYMBOL_ORDER
	return LevelPreview.SYMBOL_RANDOM


## Caja COLOR: el siguiente color libre para quien la golpea.
func _on_color_crate(player_id: int, crate: LobbyCrate) -> void:
	var wanted: int = PlayerRegistry.get_next_free_color(player_id, 1)
	if wanted == PlayerRegistry.get_color_id(player_id):
		crate.refuse(TEXT_NO_COLOR)
		return
	crate.bump()
	PlayerRegistry.request_set_color(player_id, wanted)


## Lo que dicen las cajas: el nivel elegido (con su dibujo) y que colores estan cogidos.
func _refresh_crates() -> void:
	var level_crate: LobbyCrate = _room.get_crate(CRATE_LEVEL)
	if level_crate != null:
		level_crate.value = _options.get_level_choice_name()
	if _preview != null:
		_preview.set_choice(_options.level_choice)
		_preview.set_caption(_options.get_theme_choice_name().to_upper())
		_preview.set_symbol(_get_preview_symbol())
	var color_crate: LobbyCrate = _room.get_crate(CRATE_COLOR)
	if color_crate != null:
		var taken: Array[bool] = []
		for color_id: int in PlayerRegistry.COLORS.size():
			taken.append(not PlayerRegistry.is_color_free(color_id))
		color_crate.set_swatches(PackedColorArray(PlayerRegistry.COLORS), taken)


## Caja UNIRSE POR IP: abre el recuadro para escribir a donde. Solo sin sesion de red.
func _on_join_ip_crate(_player_id: int, crate: LobbyCrate) -> void:
	if NetManager.mode != NetManager.Mode.OFFLINE:
		crate.refuse(TEXT_ALREADY_ONLINE)
		return
	crate.bump()
	_join_overlay.open(CmdArgs.get_string("join", LOCAL_ONLY_IP), host_port)
	_main.refresh_input_gates()


func _on_join_confirmed(address: String, port: int) -> void:
	_main.refresh_input_gates()
	join(address, port)

# --- Por internet (EOS) ---


func _on_internet_crate(_player_id: int, crate: LobbyCrate) -> void:
	if NetManager.mode != NetManager.Mode.OFFLINE or _eos_hosting or _eos_joining:
		crate.refuse(TEXT_ALREADY_ONLINE)
		return
	if not EosRoom.is_available():
		crate.refuse(TEXT_NO_INTERNET)
		return
	crate.bump()
	_code_overlay.open()
	_main.refresh_input_gates()


func _on_internet_host_requested() -> void:
	_main.refresh_input_gates()
	if NetManager.mode != NetManager.Mode.OFFLINE:
		return
	_eos_hosting = true
	_eos_room.host(get_host_name())


func _on_internet_join_requested(code: String) -> void:
	_main.refresh_input_gates()
	if NetManager.mode != NetManager.Mode.OFFLINE:
		return
	_eos_joining = true
	_wanted_code = code
	_eos_room.find(code, get_host_name())


## La sala de EOS esta creada: este proceso hostea por EOS con los jugadores que ya tiene.
func _on_eos_room_ready(code: String) -> void:
	_eos_hosting = false
	if NetManager.mode != NetManager.Mode.OFFLINE or not is_active():
		_eos_room.close()
		return
	NetManager.use_transport(EosTransport.new(_eos_room.service.product_user_id))
	_hosted_code = code
	var error: Error = _main.start_host_game(host_port, host_bind_ip)
	if error != OK:
		_hosted_code = ""
		_eos_room.close()
		_show_eos_failure(EosRoom.TEXT_CREATE_FAILED)


## Se encontro la partida del codigo: este proceso se une al dueno de la sala por EOS.
func _on_eos_owner_found(owner_id: String) -> void:
	_eos_joining = false
	NetManager.use_transport(EosTransport.new(_eos_room.service.product_user_id))
	var error: Error = join(owner_id, host_port)
	if error != OK:
		NetManager.use_transport(null)
		_show_eos_failure(EosRoom.TEXT_NOT_FOUND)
		return
	_target = TEXT_CLIENT_CODE % _wanted_code


func _on_eos_failed(reason: String) -> void:
	_eos_hosting = false
	_eos_joining = false
	_show_eos_failure(reason)


func _show_eos_failure(reason: String) -> void:
	_reason = reason
	_reason_sub = TEXT_EOS_SUB
	_reason_ticks_left = REASON_TICKS

# --- Puerta ---


## Un tick de la puerta: quien la empuja (un stickman de este PC, despierto, pegado a ella y con
## el mando hacia ella) y si hay alguien en el hueco. Un titere en el hueco la tiene abierta: su
## dueno ya la abrio en su PC.
func _step_door() -> void:
	var door: LobbyDoor = _room.get_door()
	var pushing: PackedInt32Array = PackedInt32Array()
	var occupied: bool = false
	var crossing: bool = false
	for player_id: int in _spawner.get_spawned_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		if stickman == null:
			var center: Vector2 = _spawner.get_player_center(player_id)
			occupied = occupied or door.is_near(center)
			crossing = crossing or door.get_rect().has_point(center)
			continue
		var move_x: float = stickman.input.move.x if stickman.input != null else 0.0
		if not stickman.is_stunned() and door.is_pushing(stickman.get_center(), move_x):
			pushing.append(player_id)
		for segment: Segment in stickman.segments:
			if door.is_near(segment.global_position):
				occupied = true
				break
	door.step(pushing, occupied, crossing)


func _on_door_moved() -> void:
	_play(SfxLibrary.LAND, _room.get_door().get_rect().get_center().x, DOOR_VOLUME_DB)

# --- Cajas de meterse dentro ---


## Lo que pasa dentro de una caja de meterse.
class BoxState:
	extends RefCounted

	## Jugador que esta dentro con la caja cerrada (y su vida), o NO_PLAYER.
	var occupant: int = PlayerRegistry.NO_PLAYER
	var life_id: int = SpawnManager.NO_LIFE
	## Ticks que lleva cerrada.
	var closed_ticks: int = 0
	## Ticks que lleva quieto dentro cada jugador de este PC (negativo: aun no se le cuenta).
	var dwell: Dictionary[int, int] = { }


func _add_box(box_id: StringName, title: String, x: float) -> LobbyBox:
	var box: LobbyBox = LobbyBox.create(box_id, title)
	_room.add_box(box, x)
	_box_states[box_id] = BoxState.new()
	return box


func _step_boxes() -> void:
	for box: LobbyBox in _room.get_boxes():
		var state: BoxState = _box_states[box.box_id]
		if box.is_closed():
			_step_closed_box(box, state)
		else:
			_step_open_box(box, state)


## Caja abierta: cuenta cuanto lleva quieto dentro cada jugador de este PC y, al llegar a
## DWELL_TICKS, se cierra con el dentro (o se niega, si ahora no puede hacer lo suyo).
func _step_open_box(box: LobbyBox, state: BoxState) -> void:
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = _spawner.get_stickman(player_id)
		var counted: int = state.dwell.get(player_id, 0)
		if counted < 0:
			state.dwell[player_id] = counted + 1
			continue
		var still_inside: bool = (
			stickman != null and stickman.input != null and box.contains(stickman.get_center())
			and stickman.is_grounded() and not stickman.is_stunned()
			and absf(stickman.get_velocity().x) <= DWELL_MAX_SPEED
		)
		if not still_inside:
			state.dwell.erase(player_id)
			continue
		state.dwell[player_id] = counted + 1
		if counted + 1 < DWELL_TICKS:
			continue
		var problem: String = _get_box_problem(box)
		if not problem.is_empty():
			box.refuse(problem)
			_play(SfxLibrary.UI_BACK, box.global_position.x)
			state.dwell[player_id] = -BOX_COOLDOWN_TICKS
			continue
		_close_box(box, state, stickman)
		return


## Por que esa caja no puede hacer lo suyo ahora (el texto que ensena), o "" si puede.
func _get_box_problem(_box: LobbyBox) -> String:
	return TEXT_ALREADY_ONLINE if NetManager.mode != NetManager.Mode.OFFLINE else ""


## La caja se cierra con ese jugador dentro: su stickman deja de recibir entrada y se queda de pie.
func _close_box(box: LobbyBox, state: BoxState, stickman: Stickman) -> void:
	state.occupant = stickman.player_id
	state.life_id = stickman.life_id
	state.closed_ticks = 0
	state.dwell.clear()
	stickman.input = null
	stickman.move_target_speed = 0.0
	stickman.set_target_pose(PoseLibrary.stand())
	box.set_closed(true)
	_play(SfxLibrary.UI_ACCEPT, box.global_position.x)


## Caja cerrada: se abre si quien esta dentro pulsa atacar, saltar o bloquear, o si ya no esta
## dentro (lo sacaron de un golpe, se fue). Si sigue, la caja hace lo suyo.
func _step_closed_box(box: LobbyBox, state: BoxState) -> void:
	var stickman: Stickman = _spawner.get_stickman(state.occupant)
	var inside: bool = (
		stickman != null and stickman.life_id == state.life_id
		and box.contains(stickman.get_center())
	)
	var raw: PlayerInput = _router.get_player_input(state.occupant)
	var wants_out: bool = (
		raw != null
		and (raw.just_pressed(&"attack") or raw.just_pressed(&"jump") or raw.just_pressed(&"block"))
	)
	if not inside or wants_out:
		_open_box(box, state)
		_play(SfxLibrary.UI_BACK, box.global_position.x)
		return
	state.closed_ticks += 1
	if box.box_id == BOX_HOST and state.closed_ticks >= HOST_DELAY_TICKS:
		_host_from_box(box, state)
	elif box.box_id == BOX_SEARCH:
		_search_from_box(box, state)


## La caja de buscar partida, cerrada: escucha las balizas de la red local y se une a la primera
## partida en la que se puede entrar. Si en SEARCH_TICKS no aparece ninguna, se abre y lo dice (y
## senala la alternativa: unirse por IP).
func _search_from_box(box: LobbyBox, state: BoxState) -> void:
	if state.closed_ticks == SEARCH_DELAY_TICKS:
		if _discovery.start_search(host_port) != OK:
			_open_box(box, state)
			box.refuse(TEXT_BOX_SEARCH_FAILED)
			_play(SfxLibrary.UI_BACK, box.global_position.x)
			return
		_reason_ticks_left = 0
		box.title = TEXT_BOX_SEARCHING
	if not _discovery.is_searching():
		return
	var beacon: LanDiscovery.Beacon = _discovery.take_found()
	if beacon != null:
		searches_found += 1
		_open_box(box, state)
		box.flash(TEXT_BOX_FOUND)
		join(beacon.address, beacon.port)
		return
	if state.closed_ticks >= SEARCH_DELAY_TICKS + SEARCH_TICKS:
		_open_box(box, state)
		box.refuse(TEXT_BOX_NOT_FOUND)
		_play(SfxLibrary.UI_BACK, box.global_position.x)
		_reason = TEXT_NOT_FOUND
		_reason_sub = TEXT_NOT_FOUND_SUB
		_reason_ticks_left = REASON_TICKS


## La caja de crear partida, pasado su tiempo: este proceso hostea con los jugadores que ya tiene y
## la caja suelta a quien estaba dentro.
func _host_from_box(box: LobbyBox, state: BoxState) -> void:
	_hosted_bind = host_bind_ip
	_hosted_code = ""
	var error: Error = _main.start_host_game(host_port, host_bind_ip)
	_open_box(box, state)
	if error == OK:
		box.flash(TEXT_BOX_HOSTED)
	else:
		box.refuse(TEXT_BOX_HOST_FAILED)
		_play(SfxLibrary.UI_BACK, box.global_position.x)


## Abre una caja y devuelve la entrada a quien estaba dentro. Lo que tenga pulsado no cuenta hasta
## soltarlo, y la caja no vuelve a contarle hasta dentro de un rato.
func _open_box(box: LobbyBox, state: BoxState) -> void:
	var player_id: int = state.occupant
	state.occupant = PlayerRegistry.NO_PLAYER
	state.life_id = SpawnManager.NO_LIFE
	state.closed_ticks = 0
	state.dwell.clear()
	box.set_closed(false)
	if box.box_id == BOX_SEARCH:
		# Abierta no se busca nada.
		_discovery.stop_search()
		box.title = TEXT_BOX_SEARCH
	if player_id == PlayerRegistry.NO_PLAYER:
		return
	state.dwell[player_id] = -BOX_COOLDOWN_TICKS
	var stickman: Stickman = _spawner.get_stickman(player_id)
	if stickman != null and stickman.input == null:
		stickman.input = _router.get_player_input(player_id)
		_router.reset_player(player_id)


## Abre todas las cajas (la sala se quita, cambia la sesion): nadie se queda dentro de una.
func _open_all_boxes() -> void:
	if _room == null:
		return
	for box: LobbyBox in _room.get_boxes():
		_open_box(box, _box_states[box.box_id])

# --- Dispositivos que vuelven a entrar al cambiar de sesion ---


## Un dispositivo de este PC que tenia jugador: cual, y de que color.
class DeviceMemo:
	extends RefCounted

	var kind: InputRouter.DeviceKind = InputRouter.DeviceKind.NONE
	var device_id: int = 0
	var color_id: int = 0


## Apunta que dispositivos de este PC tienen jugador ahora mismo. Mientras se conecta no se apunta
## nada: el registro ya se vacio y lo que vale es lo de antes.
func _remember_devices() -> void:
	if NetManager.mode == NetManager.Mode.CONNECTING or not _rejoin.is_empty():
		return
	var peer_id: int = NetManager.get_local_peer_id()
	var found: Array[DeviceMemo] = []
	for local_index: int in _router.get_bound_indexes():
		var kind: InputRouter.DeviceKind = _router.get_device_kind(local_index)
		var player_id: int = PlayerRegistry.find_player(peer_id, local_index)
		if kind == InputRouter.DeviceKind.SCRIPT or player_id == PlayerRegistry.NO_PLAYER:
			continue
		var memo: DeviceMemo = DeviceMemo.new()
		memo.kind = kind
		memo.device_id = _router.get_device_id(local_index)
		memo.color_id = PlayerRegistry.get_color_id(player_id)
		found.append(memo)
	_devices = found


## Mete otra vez a los dispositivos apuntados, en cuanto hay a quien pedirselo (la sala local, o el
## anfitrion que ya acepto a este proceso).
func _rejoin_devices() -> void:
	if _rejoin.is_empty() or NetManager.mode == NetManager.Mode.CONNECTING:
		return
	var batch: Array[DeviceMemo] = _rejoin
	_rejoin = []
	for memo: DeviceMemo in batch:
		_device_join.join_device(memo.kind, memo.device_id, memo.color_id)

# --- Menu ---


func _on_menu_toggled() -> void:
	_main.refresh_input_gates()


## "Salir de la sala": sale el jugador de quien abrio el menu.
func _on_leave_room(kind: InputRouter.DeviceKind, device_id: int) -> void:
	_device_join.leave_device(kind, device_id)


## "Cerrar la partida" o "Salir de la partida": se deja la sesion de red y se vuelve a la sala local.
func _on_leave_session() -> void:
	_main.leave_to_menu()


func _on_quit() -> void:
	get_tree().quit()
