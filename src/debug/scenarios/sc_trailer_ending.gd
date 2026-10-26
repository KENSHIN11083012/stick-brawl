extends Scenario
## El final oculto entero, para grabarlo (video del parcial: `run_scene.ps1 -Visual -Movie`). En la sala de
## verdad (Main con ArenaLobby), con un jugador, se abre el final como al golpear la corona y se deja correr
## solo hasta que se cierra. Comprueba que se abre y que se cierra solo en su duracion (mas un margen).

const ROOM_WAIT_TICKS: int = 240
const TICKS_PER_SECOND: int = 120
const CLOSE_MARGIN_S: float = 3.0
const HOST: int = 1

var _main: Main = null
var _arena: ArenaLobby = null
var _opened_tick: int = -1
var _closed: bool = false


func max_ticks() -> int:
	return ROOM_WAIT_TICKS + roundi(
		(EndingOverlay.DURATION + CLOSE_MARGIN_S * 2.0) * TICKS_PER_SECOND
	)


func setup() -> void:
	_main = get_tree().current_scene as Main
	_main.arena_enabled = true
	_main.start_from_args()
	_arena = _main.get_arena()
	if _arena == null:
		finish(false, "con el vestibulo encendido, Main no crea ArenaLobby")


func step(tick: int) -> void:
	if _opened_tick < 0:
		if not _arena.get_room().is_inside_tree() or not NetManager.is_host():
			if tick > ROOM_WAIT_TICKS:
				finish(false, "la sala no llega a estar lista")
			return
		PlayerRegistry.host_add_player(HOST, 0, 0)
		var ending: EndingOverlay = _arena.show_ending()
		if ending == null:
			finish(false, "no se abre el final")
			return
		ending.closed.connect(_on_closed)
		_opened_tick = tick
		return
	var open_s: float = float(tick - _opened_tick) / TICKS_PER_SECOND
	if _closed:
		metrics["open_s"] = snappedf(open_s, 0.01)
		PlayerRegistry.host_clear()
		finish(true)
	elif open_s > EndingOverlay.DURATION + CLOSE_MARGIN_S:
		finish(false, "el final sigue abierto a los %.1f s" % open_s)


func _on_closed() -> void:
	_closed = true
