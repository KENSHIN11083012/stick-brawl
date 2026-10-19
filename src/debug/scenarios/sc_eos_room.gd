extends Scenario
## Prueba a mano de las salas de EOS (sub-fase 11c), fuera del gate (necesita internet y las credenciales):
## dos procesos de este PC, uno crea la sala y el otro la encuentra por su codigo. Los dos entran en EOS con el
## mismo Device ID, asi que el dueno que se encuentra es el propio jugador: lo que se prueba es crear, buscar y
## leer el dueno, no el P2P (eso pide dos PCs). Semilla 1: crea la sala, escribe el codigo en CODE_FILE y la
## mantiene HOLD_MS. Semilla 2: lee el codigo y la busca. Con muchos ticks (--fixed-fps va deprisa):
##   tools\run_scene.ps1 -Scenario eos_room -Seconds 900 -Seed 1   (y a la vez, con -Seed 2)

const CODE_FILE: String = "res://.out/eos_room_code.txt"
const HOLD_MS: int = 12000
const TIMEOUT_MS: int = 45000
const MAX_TICKS: int = 120 * 900
const PACE_MS: int = 8

var _room: EosRoom = null
var _started_ms: int = 0
var _ready_ms: int = -1
var _searching: bool = false
var _hosting: bool = false


func max_ticks() -> int:
	return MAX_TICKS


func setup() -> void:
	_room = EosRoom.new()
	add_child(_room)
	_room.room_ready.connect(_on_room_ready)
	_room.owner_found.connect(_on_owner_found)
	_room.failed.connect(_on_failed)
	_started_ms = Time.get_ticks_msec()
	_hosting = seed_value == 1
	if _hosting:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CODE_FILE))
		_room.host("Prueba sala")


func step(_tick: int) -> void:
	# Con --fixed-fps los ticks van mucho mas deprisa que el reloj (visto: ~10 000 por segundo) y el
	# escenario se quedaba sin ticks antes de HOLD_MS: cada tick espera lo que dura uno de verdad.
	OS.delay_msec(PACE_MS)
	var elapsed: int = Time.get_ticks_msec() - _started_ms
	if _hosting:
		if _ready_ms >= 0 and Time.get_ticks_msec() - _ready_ms > HOLD_MS:
			_room.close()
			finish(true, "")
		elif _ready_ms < 0 and elapsed > TIMEOUT_MS:
			finish(false, "EOS: la sala no se creo en %d ms" % TIMEOUT_MS)
		return
	if not _searching:
		var path: String = ProjectSettings.globalize_path(CODE_FILE)
		if FileAccess.file_exists(path):
			var code: String = FileAccess.get_file_as_string(path).strip_edges()
			if not code.is_empty():
				_searching = true
				metrics["code"] = code
				_room.find(code, "Prueba busca")
	if elapsed > TIMEOUT_MS:
		finish(false, "EOS: no se encontro la sala en %d ms" % TIMEOUT_MS)


func _on_room_ready(code: String) -> void:
	_ready_ms = Time.get_ticks_msec()
	metrics["code"] = code
	metrics["create_ms"] = _ready_ms - _started_ms
	var file: FileAccess = FileAccess.open(
		ProjectSettings.globalize_path(CODE_FILE),
		FileAccess.WRITE,
	)
	if file != null:
		file.store_string(code)
		file.close()
	print("EOS ROOM %s" % code)


func _on_owner_found(owner_id: String) -> void:
	metrics["find_ms"] = Time.get_ticks_msec() - _started_ms
	var same: bool = owner_id == _room.service.product_user_id
	metrics["owner_is_this_device"] = same
	print("EOS FOUND owner=%s same_device=%s" % [owner_id.left(6), same])
	finish(same, "EOS: el dueno no es el jugador de este PC")


func _on_failed(reason: String) -> void:
	print("EOS FAIL %s" % reason)
	finish(false, "EOS: %s" % reason)
