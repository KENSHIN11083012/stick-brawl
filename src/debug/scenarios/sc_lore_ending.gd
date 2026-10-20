extends Scenario
## El final oculto (sub-fase L3, docs/LORE.md) en la sala de verdad:
##   A  sin desbloquear, no hay corona en la sala local.
##   B  con 9 victorias apuntadas, la decima (una partida que gana el jugador de este PC, cerrada por
##      RoundFlow como siempre) lo desbloquea; en los resultados no sale; al volver al lobby (solo, al acabar
##      MATCH_END), si, y con el abierto los jugadores de este PC no reciben entrada.
##   C  una tecla de verdad lo salta; queda apuntado como visto y aparece la corona (sin rotulo) en la sala.
##   D  golpear la corona lo vuelve a poner.
## Con --scenario los ajustes viven solo en memoria (Settings.boot): no se toca el settings.cfg de nadie.

const MAX_TICKS: int = 1800
const WAIT_TICKS: int = 30
## La sala entra en el mundo cuando hay sesion y lobby; MATCH_END dura 3 s (RoundFlow.match_end_ms).
const ROOM_WAIT_TICKS: int = 240
const LOBBY_WAIT_TICKS: int = 600
const HOST: int = 1

var _main: Main = null
var _arena: ArenaLobby = null
var _router: InputRouter = null
var _step: StringName = &""
var _step_tick: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return MAX_TICKS


func setup() -> void:
	_main = get_tree().current_scene as Main
	_main.arena_enabled = true
	_main.start_from_args()
	_arena = _main.get_arena()
	if _arena == null:
		finish(false, "con el vestibulo encendido, Main no crea ArenaLobby")
		return
	_router = _main.get_router()
	_step = &"room"


func step(tick: int) -> void:
	match _step:
		&"room":
			_wait_room(tick)
		&"results":
			_expect(
				Settings.get_progress(Settings.WINS) == LoreProgress.WINS_FOR_ENDING,
				"B: no cuenta la decima (%d)" % Settings.get_progress(Settings.WINS),
			)
			_expect(_arena.get_ending() == null, "B: el final sale en mitad de los resultados")
			_step = &"lobby"
			_step_tick = tick
		&"lobby":
			if MatchState.phase != MatchState.Phase.LOBBY:
				if tick - _step_tick > LOBBY_WAIT_TICKS:
					finish(false, "B: la partida no vuelve al lobby")
				return
			_step = &"ending"
			_step_tick = tick
		&"ending":
			if tick - _step_tick < WAIT_TICKS:
				return
			_expect(_arena.get_ending() != null, "B: al volver al lobby no sale el final")
			_expect(
				_arena.has_open_menu() and _router.suspended,
				"B: con el final abierto hay entrada",
			)
			var press: InputEventKey = InputEventKey.new()
			press.keycode = KEY_ENTER
			press.pressed = true
			get_viewport().push_input(press)
			_step = &"skipped"
			_step_tick = tick
		&"skipped":
			if tick - _step_tick < WAIT_TICKS:
				return
			_check_skipped()
			_step = &"again"
			_step_tick = tick
		&"again":
			if tick - _step_tick < WAIT_TICKS:
				return
			var ending: EndingOverlay = _arena.get_ending()
			if ending != null:
				ending.skip()
			PlayerRegistry.host_clear()
			metrics["problems"] = _problems.size()
			finish(_problems.is_empty(), "; ".join(_problems))


func _wait_room(tick: int) -> void:
	if not _arena.get_room().is_inside_tree() or not NetManager.is_host():
		if tick > ROOM_WAIT_TICKS:
			finish(false, "la sala no llega a estar lista")
		return
	_expect(not LoreProgress.is_unlocked(), "A: el final ya esta desbloqueado al empezar")
	_expect(
		_arena.get_room().get_crate(ArenaLobby.CRATE_ENDING) == null,
		"A: hay corona sin desbloquear",
	)
	Settings.set_progress(Settings.WINS, LoreProgress.WINS_FOR_ENDING - 1)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	# Por el camino de verdad (RoundFlow.host_end_match): MATCH_END dura lo de siempre y vuelve solo al lobby.
	MatchState.host_announce(MatchState.Phase.ROUND_END, 1, 0, 0, 0)
	if not _main.get_round_flow().host_end_match(0):
		finish(false, "RoundFlow no cierra la partida")
		return
	_step = &"results"


func _check_skipped() -> void:
	_expect(_arena.get_ending() == null, "C: una tecla no salta el final")
	_expect(Settings.get_progress(Settings.ENDING_SEEN) == 1, "C: no queda apuntado como visto")
	var crate: LobbyCrate = _arena.get_room().get_crate(ArenaLobby.CRATE_ENDING)
	_expect(crate != null, "C: no aparece la corona en la sala")
	if crate != null:
		_expect(crate.title.is_empty(), "C: la corona tiene rotulo: '%s'" % crate.title)
		var local: Rect2 = _arena.get_room().get_room_rect(ArenaRoom.ROOM_LOCAL)
		_expect(
			local.has_point(crate.position + Vector2(0.0, -1.0)),
			"C: la corona esta fuera de la sala local",
		)
	_expect(_arena.use_crate(ArenaLobby.CRATE_ENDING, 0), "D: no se puede golpear la corona")
	_expect(_arena.get_ending() != null, "D: golpear la corona no pone el final")


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)
