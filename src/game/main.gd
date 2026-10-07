class_name Main
extends Node
## Raiz de la unica escena del juego. De momento arranca una partida local de prueba: el nivel de
## prueba y un stickman controlado por teclado, con la ayuda en pantalla y los datos de red (F3).
## Con --scenario no arranca nada: el escenario monta lo que necesita.
##
## El jugador entra por el mismo camino que usara la partida en red: se pide un hueco al registro y
## el SpawnManager lo hace aparecer.
##
## Este nodo procesa antes que sus hijos, asi que la entrada del jugador se lee aqui al empezar cada
## tick y el stickman ya la encuentra lista.

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const LOCAL_PLAYER_ID: int = 0
const DEBUG_KNOCKBACK: Vector2 = Vector2(900.0, -500.0)
const DEBUG_HITSTUN_SECONDS: float = 0.6

var _level: Level = null
var _input: PlayerInput = PlayerInput.new()
var _provider: InputProvider = KeyboardInputProvider.new()
var _debug_input: DebugInput = DebugInput.new()
var _overlay: DebugOverlay = null
var _net_overlay: NetDebugOverlay = null
var _lives_spawned: int = 0

@onready var _level_slot: Node = $World/LevelSlot
@onready var _spawn_manager: SpawnManager = $SpawnManager as SpawnManager
@onready var _relay: RagdollRelay = $RagdollRelay as RagdollRelay
@onready var _camera: FixedCamera = $CameraRig as FixedCamera
@onready var _ui: CanvasLayer = $UI as CanvasLayer


func _ready() -> void:
	_spawn_manager.player_spawned.connect(_on_player_spawned)
	if not CmdArgs.has_flag("scenario"):
		start_local_game()


func _physics_process(_delta: float) -> void:
	# Los datos de red se pueden mirar aunque no haya jugador (reapareciendo, conectando).
	if _net_overlay != null and _debug_input.just_pressed(DebugInput.KEY_NET_OVERLAY):
		_net_overlay.toggle()
	var player: Stickman = get_player()
	if _level == null or player == null:
		return
	_input.end_tick()
	_provider.poll(_input, Engine.get_physics_frames())
	if _debug_input.just_pressed(DebugInput.KEY_KNOCKBACK):
		debug_knockback()
	var fell_out: bool = not _level.blast_rect.has_point(player.get_center())
	if _debug_input.just_pressed(DebugInput.KEY_RESPAWN) or fell_out:
		respawn_player()


## Carga el nivel de prueba y crea al jugador de teclado.
func start_local_game() -> void:
	if _level != null:
		return
	_level = LEVEL_SCENE.instantiate() as Level
	_level.name = "Level"
	_level_slot.add_child(_level)
	_camera.frame(_level.get_camera_rect())
	_overlay = DebugOverlay.new()
	_overlay.name = "DebugOverlay"
	_ui.add_child(_overlay)
	_net_overlay = NetDebugOverlay.create(_relay)
	_ui.add_child(_net_overlay)
	PlayerRegistry.request_add_player(0)
	_spawn_manager.set_player_input(LOCAL_PLAYER_ID, _input)
	respawn_player()


## Hace aparecer al jugador (otra vez, si ya estaba) en el siguiente punto de aparicion.
func respawn_player() -> void:
	var points: Array[SpawnPoint] = _level.get_spawn_points()
	var point: SpawnPoint = points[(_lives_spawned + 1) % points.size()]
	_input.clear()
	_spawn_manager.host_spawn_player(LOCAL_PLAYER_ID, point.global_position)


## Golpe de prueba: lanza al jugador hacia atras y lo aturde.
func debug_knockback() -> void:
	var player: Stickman = get_player()
	if player == null:
		return
	var launch: Vector2 = Vector2(-player.facing * DEBUG_KNOCKBACK.x, DEBUG_KNOCKBACK.y)
	player.apply_knockback(launch, DEBUG_HITSTUN_SECONDS, player.get_center())


func get_player() -> Stickman:
	return _spawn_manager.get_stickman(LOCAL_PLAYER_ID)


func get_level() -> Level:
	return _level


func get_lives_spawned() -> int:
	return _lives_spawned


func _on_player_spawned(player_id: int, node: Node2D) -> void:
	if _level == null or player_id != LOCAL_PLAYER_ID:
		return
	_lives_spawned += 1
	_overlay.set_target(node as Stickman)
