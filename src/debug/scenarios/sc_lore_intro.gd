extends Scenario
## El lore en la sala (sub-fase L1, docs/LORE.md): el mural de la pared (CrownLoop) y la introduccion muda.
##   A  el mural esta en la sala local, detras de los jugadores, y se mueve (da la vuelta sin acabar).
##   B  la introduccion: con ella abierta los jugadores de este PC no reciben entrada; a mitad (hora de la
##      escena MID_SCENE_S), la corona esta en la cabeza de Azul; acaba sola (dura IntroOverlay.DURATION de
##      escena, mas la camara lenta y los parones), queda apuntada como vista y la entrada vuelve.
##   C  otra vez abierta, una tecla de verdad (por el viewport, como el teclado) la salta en el acto.
## Con --scenario la introduccion nunca sale sola (ArenaLobby.should_show_intro): aqui se abre a mano.
##
## CAPTURA (con ventana, fuera del gate): --frames=<carpeta> [--frames-every=N] [--frames-what=intro|mural]
## guarda un PNG cada N ticks (por defecto 6: 20 por segundo) de la introduccion entera o de una vuelta del
## mural, para revisar la animacion fotograma a fotograma.

const MAX_TICKS: int = 4200
## La intro va por su propia hora (con camara lenta y parones va mas despacio que el reloj): a mitad se mira a
## esta hora de la escena, y para acabar sola tiene, como mucho, END_WAIT_TICKS (1/120 s por tick).
const MID_SCENE_S: float = 8.7
const END_WAIT_TICKS: int = 2900
const SKIP_WAIT_TICKS: int = 10
const LOOP_WAIT_TICKS: int = 240
const FRAMES_EVERY_TICKS: int = 6

var _main: Main = null
var _arena: ArenaLobby = null
var _router: InputRouter = null
var _intro: IntroOverlay = null
var _step: StringName = &""
var _step_tick: int = 0
var _loop_time_before: float = 0.0
var _problems: PackedStringArray = PackedStringArray()
## Captura: carpeta, cada cuantos ticks, que y cuantas imagenes van.
var _frames_dir: String = ""
var _frames_every: int = FRAMES_EVERY_TICKS
var _frames_what: String = "intro"
var _frames_saved: int = 0
var _mid_checked: bool = false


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
	if CmdArgs.has_flag("frames"):
		_frames_dir = CmdArgs.get_string("frames")
		_frames_every = maxi(CmdArgs.get_int("frames-every", FRAMES_EVERY_TICKS), 1)
		_frames_what = CmdArgs.get_string("frames-what", "intro")
		DirAccess.make_dir_recursive_absolute(_frames_dir)
		_step = &"capture_wait"


func step(tick: int) -> void:
	match _step:
		&"capture_wait":
			var loop: CrownLoop = _arena.get_crown_loop()
			if loop == null or not loop.is_inside_tree():
				return
			if _frames_what == "mural":
				loop.play()
			else:
				Settings.set_progress(Settings.INTRO_SEEN, 0)
				_intro = _arena.show_intro()
			_step = &"capture"
			_step_tick = tick
		&"capture":
			_capture(tick)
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
	var open: bool = _arena.get_intro() != null
	if not _mid_checked and open and _intro.get_scene().time >= MID_SCENE_S:
		_mid_checked = true
		var scene: IntroOverlay.IntroScene = _intro.get_scene()
		var blue_head: Vector2 = ScenePose.get_head(scene.get_actor_pose(3, scene.time)) * scene.figure_scale
		var gap: float = scene.get_crown_point(scene.time).distance_to(blue_head)
		metrics["mid_crown_to_blue_px"] = snappedf(gap, 0.1)
		metrics["mid_time_s"] = snappedf(scene.time, 0.01)
		_expect(gap < 60.0, "B: a mitad, la corona no esta en la cabeza de Azul (%.0f px)" % gap)
	if open and since < END_WAIT_TICKS:
		return
	metrics["intro_ticks"] = since
	_expect(_mid_checked, "B: no se llego a mirar la mitad")
	_expect(not open, "B: la introduccion no acaba sola")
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


## Guarda un PNG cada `_frames_every` ticks hasta que acaba la introduccion (o una vuelta del mural).
func _capture(tick: int) -> void:
	var since: int = tick - _step_tick
	var done: bool = (
		_arena.get_intro() == null
		if _frames_what != "mural"
		else since > CrownLoop.LOOP_SECONDS * 120.0
	)
	if done:
		metrics["frames_saved"] = _frames_saved
		finish(_frames_saved > 0, "" if _frames_saved > 0 else "no se guardo ninguna imagen")
		return
	if since % _frames_every != 0:
		return
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png("%s/f_%04d.png" % [_frames_dir, _frames_saved])
	_frames_saved += 1


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)
