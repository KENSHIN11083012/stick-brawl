extends Scenario
## El lore en la sala (sub-fase L1, docs/LORE.md): el mural de la pared (CrownLoop) y la introduccion muda.
##   A  el mural esta en la sala local, detras de los jugadores, y se mueve (da la vuelta sin acabar).
##   B  la introduccion: con ella abierta los jugadores de este PC no reciben entrada; a mitad, la corona esta
##      en la cabeza de Azul; acaba sola a los 15 s, queda apuntada como vista y la entrada vuelve.
##   C  otra vez abierta, una tecla de verdad (por el viewport, como el teclado) la salta en el acto.
## Con --scenario la introduccion nunca sale sola (ArenaLobby.should_show_intro): aqui se abre a mano.

const MAX_TICKS: int = 3600
## Ticks para los pasos: la escena usa el reloj del juego (1/120 s por tick con --fixed-fps).
const MID_TICK: int = 960
const END_TICKS: int = 1920
const SKIP_WAIT_TICKS: int = 10
const LOOP_WAIT_TICKS: int = 240

var _main: Main = null
var _arena: ArenaLobby = null
var _router: InputRouter = null
var _intro: IntroOverlay = null
var _step: StringName = &""
var _step_tick: int = 0
var _loop_time_before: float = 0.0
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
	_step = &"loop"


func step(tick: int) -> void:
	match _step:
		&"loop":
			_check_loop(tick)
		&"loop_moving":
			if tick - _step_tick >= 30:
				var loop: CrownLoop = _arena.get_crown_loop()
				_expect(loop.time != _loop_time_before, "A: el mural no se mueve")
				_open_intro(tick)
		&"intro":
			_check_intro(tick)
		&"skip":
			if tick - _step_tick >= SKIP_WAIT_TICKS:
				_expect(_arena.get_intro() == null, "C: una tecla no salta la introduccion")
				_expect(
					not _arena.has_open_menu(),
					"C: tras saltarla sigue habiendo un menu abierto",
				)
				metrics["problems"] = _problems.size()
				finish(_problems.is_empty(), "; ".join(_problems))


func _check_loop(tick: int) -> void:
	var loop: CrownLoop = _arena.get_crown_loop()
	if loop == null:
		finish(false, "A: no hay mural en la sala")
		return
	# La sala (y con ella el mural) entra en el mundo cuando hay sesion y lobby: se espera a eso.
	if not loop.is_inside_tree():
		if tick > LOOP_WAIT_TICKS:
			finish(false, "A: el mural no llega a estar en la sala")
		return
	var local: Rect2 = _arena.get_room().get_room_rect(ArenaRoom.ROOM_LOCAL)
	_expect(
		local.has_point(loop.position),
		"A: el mural esta fuera de la sala local (%s)" % loop.position,
	)
	_expect(loop.z_index < 0, "A: el mural no esta detras de los jugadores")
	_expect(loop.playing and loop.looping, "A: el mural no esta en marcha")
	_expect(not ArenaLobby.should_show_intro(), "A: con --scenario la introduccion saldria sola")
	_loop_time_before = loop.time
	_step = &"loop_moving"
	_step_tick = tick


func _open_intro(tick: int) -> void:
	Settings.set_progress(Settings.INTRO_SEEN, 0)
	_intro = _arena.show_intro()
	_expect(_intro != null, "B: no se abre la introduccion")
	_expect(_arena.has_open_menu(), "B: con la introduccion abierta no cuenta como menu")
	_expect(_router.suspended, "B: con la introduccion abierta los jugadores reciben entrada")
	_step = &"intro"
	_step_tick = tick


func _check_intro(tick: int) -> void:
	var since: int = tick - _step_tick
	if since == MID_TICK and _intro != null:
		var scene: IntroOverlay.IntroScene = _intro.get_scene()
		var blue_head: Vector2 = ScenePose.get_head(scene.get_actor_pose(3, scene.time)) * scene.figure_scale
		var gap: float = scene.get_crown_point(scene.time).distance_to(blue_head)
		metrics["mid_crown_to_blue_px"] = snappedf(gap, 0.1)
		metrics["mid_time_s"] = snappedf(scene.time, 0.01)
		_expect(gap < 60.0, "B: a mitad, la corona no esta en la cabeza de Azul (%.0f px)" % gap)
	if since < END_TICKS:
		return
	_expect(_arena.get_intro() == null, "B: la introduccion no acaba sola")
	_expect(Settings.get_progress(Settings.INTRO_SEEN) == 1, "B: no queda apuntada como vista")
	_expect(not _router.suspended, "B: al acabar, los jugadores siguen sin entrada")
	# C: otra vez, y una tecla de verdad la salta.
	_intro = _arena.show_intro()
	var press: InputEventKey = InputEventKey.new()
	press.keycode = KEY_SPACE
	press.pressed = true
	get_viewport().push_input(press)
	_step = &"skip"
	_step_tick = tick


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)
