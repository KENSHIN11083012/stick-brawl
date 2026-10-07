class_name Main
extends Node
## Raiz de la unica escena del juego. De momento arranca una partida local de prueba: el nivel de
## prueba y un stickman controlado por teclado. Con --scenario no arranca nada: el escenario monta
## lo que necesita.
##
## Este nodo procesa antes que sus hijos, asi que la entrada del jugador se lee aqui al empezar cada
## tick y el stickman ya la encuentra lista.

const LEVEL_SCENE: PackedScene = preload("res://src/levels/level_test.tscn")
const CONFIG: StickmanConfig = preload("res://data/stickman_config.tres")
const PLAYER_COLOR: Color = Color(1.0, 0.85, 0.2)
const DEBUG_KNOCKBACK: Vector2 = Vector2(900.0, -500.0)
const DEBUG_HITSTUN_SECONDS: float = 0.6

var _level: Level = null
var _player: Stickman = null
var _input: PlayerInput = PlayerInput.new()
var _provider: InputProvider = KeyboardInputProvider.new()
var _debug_input: DebugInput = DebugInput.new()
var _overlay: DebugOverlay = null
var _lives_spawned: int = 0

@onready var _level_slot: Node = $World/LevelSlot
@onready var _players: Node = $World/Players
@onready var _camera: FixedCamera = $CameraRig as FixedCamera
@onready var _ui: CanvasLayer = $UI as CanvasLayer


func _ready() -> void:
	if not CmdArgs.has_flag("scenario"):
		start_local_game()


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	_input.end_tick()
	_provider.poll(_input, Engine.get_physics_frames())
	if _debug_input.just_pressed(DebugInput.KEY_KNOCKBACK):
		debug_knockback()
	var fell_out: bool = not _level.blast_rect.has_point(_player.get_center())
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
	respawn_player()


## Libera al jugador actual (si lo hay) y crea otro en el siguiente punto de aparicion.
func respawn_player() -> void:
	if _player != null:
		_player.queue_free()
	var points: Array[SpawnPoint] = _level.get_spawn_points()
	var point: SpawnPoint = points[(_lives_spawned + 1) % points.size()]
	_input.clear()
	_player = Stickman.create(CONFIG, 0, point.global_position, PLAYER_COLOR)
	_player.name = "P0_L%d" % _lives_spawned
	_player.input = _input
	_players.add_child(_player)
	_overlay.set_target(_player)
	_lives_spawned += 1


## Golpe de prueba: lanza al jugador hacia atras y lo aturde.
func debug_knockback() -> void:
	if _player == null:
		return
	var launch: Vector2 = Vector2(-_player.facing * DEBUG_KNOCKBACK.x, DEBUG_KNOCKBACK.y)
	_player.apply_knockback(launch, DEBUG_HITSTUN_SECONDS, _player.get_center())


func get_player() -> Stickman:
	return _player


func get_level() -> Level:
	return _level


func get_lives_spawned() -> int:
	return _lives_spawned
