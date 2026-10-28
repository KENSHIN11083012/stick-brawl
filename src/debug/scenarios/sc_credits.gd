extends Scenario
## Pantalla de creditos (sub-fase P2) desde el menu de la sala, por el camino de verdad: Main con la
## sala de entrada (ArenaLobby) y su menu (LobbyMenu). Un jugador de teclado (KB1) y uno de mando en
## la sala, y en orden:
##   1. Con el teclado: Esc abre el menu, abajo dos veces lleva a "Creditos", Enter la abre (el menu
##      se oculta y "Volver" tiene el foco), se ve todo lo que debe decir (los tres integrantes, cada
##      dependencia con su licencia, la fuente, el arte y sonido por codigo y el uso de IA) y todo cabe
##      en la pantalla sin pisarse; Esc vuelve a la lista con el foco en "Creditos".
##   2. Con el mando: Start abre el menu, la cruceta lleva a "Creditos", A la abre y B vuelve; Start
##      cierra el menu entero desde los creditos.
##   Siempre hay exactamente una entrada con el foco mientras el menu esta abierto.
## Semilla 2: los creditos abiertos y quietos, para la captura (-Visual).

signal stepped

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1500
const KEY_TICKS: int = 6
const GAP_TICKS: int = 8
const REACT_TICKS: int = 30
const LAND_TICKS: int = 240
const SHOT_HOLD_TICKS: int = 60
const PAD_DEVICE: int = 5
## Lo que tiene que decir la pantalla (cada uno, en alguna linea).
const MUST_SAY: PackedStringArray = [
	"Erick Ocampo",
	"Daniel Arteaga",
	"Andres Rodriguez",
	"Godot Engine",
	"licencia MIT",
	"Godot Rapier Physics 2D",
	"Apache 2.0",
	"EOSG",
	"EOS SDK",
	"Epic Games",
	"xaudio2_9redist.dll",
	"Anton",
	"Barlow",
	"Open Sans",
	"SIL Open Font License 1.1",
	"Kenney",
	"CC0",
	"por codigo",
	"IA",
]

var _main: Main = null
var _menu: LobbyMenu = null
var _router: InputRouter = null
var _problems: PackedStringArray = PackedStringArray()
var _unfocused_ticks: int = 0
var _watch_focus: bool = false


func max_ticks() -> int:
	return 6000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_main.arena_enabled = true
	_main.start_from_args()
	var arena: ArenaLobby = _main.get_arena()
	if arena == null:
		finish(false, "con el vestibulo encendido, Main no crea ArenaLobby")
		return
	_menu = arena.get_menu()
	_router = _main.get_router()
	_run()


func step(_tick: int) -> void:
	if is_done():
		return
	if _watch_focus and _menu.is_open() and _menu.get_focused_count() != 1:
		_unfocused_ticks += 1
	stepped.emit()


func _run() -> void:
	await _join_players()
	_watch_focus = true
	await _check_with_keyboard()
	if seed_value == 2:
		await _hold_for_shot()
		return
	await _check_with_pad()
	metrics["unfocused_ticks"] = _unfocused_ticks
	_expect(
		_unfocused_ticks == 0,
		"%d ticks con el menu sin exactamente una entrada con el foco" % _unfocused_ticks,
	)
	_close()

# --- 1: teclado ---


func _check_with_keyboard() -> void:
	await _tap_key(KEY_ESCAPE)
	_expect(_menu.is_open(), "Esc no abre el menu de la sala")
	await _tap_key(KEY_DOWN)
	await _tap_key(KEY_DOWN)
	_expect(
		_menu.get_focused_text() == LobbyMenu.TEXT_CREDITS,
		"abajo dos veces no lleva a 'Creditos' (foco en '%s')" % _menu.get_focused_text(),
	)
	await _tap_key(KEY_ENTER)
	var credits: CreditsScreen = _menu.get_credits()
	_expect(credits.is_open(), "Enter sobre 'Creditos' no los abre")
	_expect(
		_menu.get_view_name() == "CREDITS",
		"con los creditos abiertos el menu no esta en CREDITS",
	)
	_expect(credits.has_focus_inside(), "con los creditos abiertos 'Volver' no tiene el foco")
	_expect(_router.suspended, "con los creditos abiertos los jugadores tienen entrada")
	await _wait(REACT_TICKS)
	_check_content(credits)
	_check_fits(credits)
	if seed_value == 2:
		return
	await _tap_key(KEY_ESCAPE)
	_expect(not credits.is_open(), "Esc no cierra los creditos")
	_expect(
		_menu.is_open() and _menu.get_view_name() == "LIST",
		"al cerrar los creditos no se vuelve a la lista",
	)
	_expect(
		_menu.get_focused_text() == LobbyMenu.TEXT_CREDITS,
		"al volver de los creditos el foco no esta en 'Creditos'",
	)
	await _tap_key(KEY_ESCAPE)
	_expect(not _menu.is_open(), "Esc no cierra el menu")
	await _wait(REACT_TICKS)

# --- 2: mando ---


func _check_with_pad() -> void:
	await _pad_tap(JOY_BUTTON_START)
	_expect(_menu.is_open(), "Start del mando no abre el menu de la sala")
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	await _pad_tap(JOY_BUTTON_DPAD_DOWN)
	_expect(_menu.get_focused_text() == LobbyMenu.TEXT_CREDITS, "la cruceta no lleva a 'Creditos'")
	await _pad_tap(JOY_BUTTON_A)
	var credits: CreditsScreen = _menu.get_credits()
	_expect(credits.is_open(), "A sobre 'Creditos' no los abre")
	await _pad_tap(JOY_BUTTON_B)
	_expect(not credits.is_open(), "B no cierra los creditos")
	_expect(_menu.is_open(), "B en los creditos cerro el menu entero")
	_expect(_menu.get_focused_text() == LobbyMenu.TEXT_CREDITS, "B no vuelve a 'Creditos'")
	await _pad_tap(JOY_BUTTON_A)
	_expect(credits.is_open(), "A no vuelve a abrir los creditos")
	await _pad_tap(JOY_BUTTON_START)
	_expect(
		not _menu.is_open() and not credits.is_open(),
		"Start no cierra todo desde los creditos",
	)
	_expect(not _router.suspended, "con el menu cerrado los jugadores siguen sin entrada")

# --- Comprobaciones ---


func _check_content(credits: CreditsScreen) -> void:
	var shown: String = "\n".join(credits.get_shown_text())
	var missing: PackedStringArray = PackedStringArray()
	for text: String in MUST_SAY:
		if not shown.contains(text):
			missing.append(text)
	metrics["credit_lines"] = credits.get_shown_text().size()
	_expect(missing.is_empty(), "los creditos no dicen: %s" % ", ".join(missing))


## Todo dentro de la pantalla visible y sin que dos lineas se pisen.
func _check_fits(credits: CreditsScreen) -> void:
	var screen: Rect2 = get_viewport().get_visible_rect()
	var rects: Array[Rect2] = credits.get_text_rects()
	var outside: int = 0
	var overlaps: int = 0
	for index: int in rects.size():
		var rect: Rect2 = rects[index]
		if not screen.encloses(rect):
			outside += 1
		if index > 0 and rect.intersects(rects[index - 1].grow(-1.0)):
			overlaps += 1
	metrics["outside"] = outside
	metrics["overlaps"] = overlaps
	_expect(outside == 0, "%d lineas de los creditos se salen de la pantalla" % outside)
	_expect(overlaps == 0, "%d lineas de los creditos se pisan" % overlaps)


func _hold_for_shot() -> void:
	await _wait(SHOT_HOLD_TICKS)
	_close()

# --- Ayudas ---


## KB1 y un mando entran en la sala y caen al suelo.
func _join_players() -> void:
	await _wait(REACT_TICKS)
	await _tap_key(KEY_D)
	await _wait_until(_players_are.bind(1), "KB1")
	DebugInput.simulate_joy_button_tap(PAD_DEVICE, JOY_BUTTON_A)
	await _wait_until(_players_are.bind(2), "el mando")
	await _wait(LAND_TICKS)


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _pad_tap(button: JoyButton) -> void:
	DebugInput.simulate_joy_button(PAD_DEVICE, button, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_joy_button(PAD_DEVICE, button, false)
	await _wait(GAP_TICKS)


func _tap_key(key: Key) -> void:
	DebugInput.simulate_key(key, true)
	await _wait(KEY_TICKS)
	DebugInput.simulate_key(key, false)
	await _wait(GAP_TICKS)


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, what: String) -> void:
	for tick: int in WAIT_TICKS:
		if condition.call():
			return
		await stepped
	exit_code = EXIT_TIMEOUT
	_problems.append("tiempo agotado esperando %s" % what)
	_close()


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _close() -> void:
	if is_done():
		return
	for key: Key in [KEY_D, KEY_DOWN, KEY_ENTER, KEY_ESCAPE]:
		DebugInput.simulate_key(key, false)
	DebugInput.release_joy(PAD_DEVICE)
	finish(_problems.is_empty(), "; ".join(_problems))
