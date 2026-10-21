extends Scenario
## Arranca la partida rapida local (la de play.cmd --quick: el teclado KB1 entra solo y la partida
## empieza sin esperar en el lobby) y la maneja con teclas simuladas, sin saltarse ningun paso:
## tecla fisica -> InputRouter (KB1) -> PlayerInput -> Stickman.
## Comprueba que hay nivel, jugador y ayuda en pantalla, que D corre, que W salta, que el golpe de
## prueba aturde, que reaparecer crea un jugador nuevo y que F3 muestra los datos de red.
## Los ticks del guion cuentan desde que empieza la ronda (tras la carga y la cuenta atras).
## Semilla 2: como el juego exportado (DebugInput.test_tools_enabled apagado): K no aturde, R no crea otro
## jugador, F7 no cierra la partida, F3 si muestra los datos de red, y la ayuda ensena solo los controles de
## verdad (teclado 1, teclado 2 y mando), sin teclas ni datos de prueba.

const SETTLE_TICK: int = 120
const RUN_START_TICK: int = 130
const RUN_END_TICK: int = 250
const JUMP_TICK: int = 320
const KNOCK_TICK: int = 440
const RESPAWN_TICK: int = 640
const NET_OVERLAY_TICK: int = 700
const END_MATCH_TICK: int = 730
const EXPORTED_SEED: int = 2
const END_TICK: int = 780
const KEY_HOLD_TICKS: int = 4
## Lo que puede tardar en empezar la ronda: la cuenta atras son 3 s (360 ticks).
const START_WAIT_TICKS: int = 600
const MIN_RUN_DISTANCE: float = 250.0

var _main: Main = null
var _first_player: Stickman = null
var _stood_at_start: bool = false
var _run_start_x: float = 0.0
var _run_distance: float = 0.0
var _jumps: int = 0
var _stunned_after_knock: bool = false
var _net_overlay_hidden_at_start: bool = false
## (Semilla 2) Juega como el juego exportado: sin herramientas de prueba.
var _exported: bool = false
## Tick del harness en el que empezo la ronda, o -1 si aun no.
var _start_tick: int = -1


func max_ticks() -> int:
	return START_WAIT_TICKS + END_TICK


func setup() -> void:
	_main = get_tree().current_scene as Main
	_exported = seed_value == EXPORTED_SEED
	DebugInput.test_tools_enabled = not _exported
	metrics["test_tools"] = not _exported
	_main.enable_quick()
	_main.start_local_game()


func step(harness_tick: int) -> void:
	if _start_tick < 0:
		_wait_for_round(harness_tick)
		return
	var tick: int = harness_tick - _start_tick
	var player: Stickman = _main.get_player()
	if tick == SETTLE_TICK:
		_stood_at_start = player.is_grounded() and player.get_velocity().length() < 30.0
	elif tick == RUN_START_TICK:
		_run_start_x = player.get_center().x
		DebugInput.simulate_key(KEY_D, true)
	elif tick == RUN_END_TICK:
		_run_distance = player.get_center().x - _run_start_x
		DebugInput.simulate_key(KEY_D, false)
	elif tick == JUMP_TICK:
		DebugInput.simulate_key(KEY_W, true)
	elif tick == JUMP_TICK + KEY_HOLD_TICKS:
		DebugInput.simulate_key(KEY_W, false)
	elif tick == KNOCK_TICK:
		DebugInput.simulate_key(KEY_K, true)
	elif tick == KNOCK_TICK + KEY_HOLD_TICKS:
		DebugInput.simulate_key(KEY_K, false)
		_stunned_after_knock = player.is_stunned()
	elif tick == RESPAWN_TICK:
		DebugInput.simulate_key(KEY_R, true)
	elif tick == RESPAWN_TICK + KEY_HOLD_TICKS:
		DebugInput.simulate_key(KEY_R, false)
	elif tick == NET_OVERLAY_TICK:
		var net_overlay: NetDebugOverlay = _get_net_overlay()
		_net_overlay_hidden_at_start = net_overlay != null and not net_overlay.visible
		DebugInput.simulate_key(DebugInput.KEY_NET_OVERLAY, true)
	elif tick == NET_OVERLAY_TICK + KEY_HOLD_TICKS:
		DebugInput.simulate_key(DebugInput.KEY_NET_OVERLAY, false)
	elif tick == END_MATCH_TICK and _exported:
		DebugInput.simulate_key(DebugInput.KEY_END_MATCH, true)
	elif tick == END_MATCH_TICK + KEY_HOLD_TICKS and _exported:
		DebugInput.simulate_key(DebugInput.KEY_END_MATCH, false)
	elif tick == END_TICK:
		_report(player)


## La ronda empieza sola: KB1 entra, la partida rapida arranca, se carga el nivel y pasa la cuenta
## atras.
func _wait_for_round(harness_tick: int) -> void:
	if MatchState.phase == MatchState.Phase.PLAYING and _main.get_player() != null:
		_start_tick = harness_tick
		_first_player = _main.get_player()
		_first_player.jumped.connect(
			func(_air: bool) -> void:
				_jumps += 1,
		)
	elif harness_tick > START_WAIT_TICKS:
		finish(false, "la ronda no empezo: fase %s" % MatchState.get_phase_name())


func _report(player: Stickman) -> void:
	var overlay: DebugOverlay = _main.get_node_or_null("UI/DebugOverlay") as DebugOverlay
	var has_help: bool = (
		overlay != null and overlay.is_visible_in_tree() and overlay.text.contains("saltar")
	)
	var lobby: Lobby = _main.get_lobby()
	var menu: MainMenu = _main.get_menu()
	var only_match_on_screen: bool = (
		lobby != null and not lobby.visible and menu != null and not menu.visible
	)
	var respawned: bool = player != _first_player and _main.get_lives_spawned() == 2
	var standing_again: bool = player.is_grounded() and player.get_velocity().length() < 30.0
	metrics["level_loaded"] = _main.get_level() != null
	metrics["level_id"] = _main.get_level_loader().get_level_id()
	metrics["help_on_screen"] = has_help
	metrics["stood_at_start"] = _stood_at_start
	metrics["run_distance_px"] = snappedf(_run_distance, 0.1)
	metrics["jumps"] = _jumps
	metrics["stunned_after_knock"] = _stunned_after_knock
	metrics["respawned"] = respawned
	metrics["standing_at_end"] = standing_again
	var net_overlay: NetDebugOverlay = _get_net_overlay()
	var net_shown: bool = (
		_net_overlay_hidden_at_start and net_overlay.visible and net_overlay.text.contains("local")
	)
	metrics["net_overlay_on_f3"] = net_shown
	var problems: PackedStringArray = PackedStringArray()
	if not net_shown:
		problems.append("F3 no muestra los datos de red (o ya estaban a la vista)")
	if _main.get_level() == null:
		problems.append("no se cargo el nivel")
	if not has_help:
		problems.append("no hay ayuda en pantalla")
	if not only_match_on_screen:
		problems.append("en plena partida se ve el menu o el lobby")
	if not _stood_at_start:
		problems.append("el jugador no esta de pie al empezar")
	if _run_distance < MIN_RUN_DISTANCE:
		problems.append(
			"con la tecla D recorre %.0f px (min %.0f)" % [_run_distance, MIN_RUN_DISTANCE]
		)
	if _jumps != 1:
		problems.append("con la tecla W hay %d saltos (se esperaba 1)" % _jumps)
	if _exported:
		_check_exported(overlay, player, problems)
	else:
		if not _stunned_after_knock:
			problems.append("la tecla K no aturde")
		if not respawned:
			problems.append("la tecla R no crea un jugador nuevo")
	if not standing_again:
		problems.append("el jugador nuevo no acaba de pie")
	finish(problems.is_empty(), "; ".join(problems))


## (Semilla 2) Lo que no debe pasar en el juego exportado, y lo que se ve en su ayuda.
func _check_exported(overlay: DebugOverlay, player: Stickman, problems: PackedStringArray) -> void:
	metrics["match_phase_at_end"] = MatchState.get_phase_name()
	if _stunned_after_knock:
		problems.append("sin herramientas de prueba, la tecla K aturde")
	if player != _first_player or _main.get_lives_spawned() != 1:
		problems.append("sin herramientas de prueba, la tecla R crea otro jugador")
	if MatchState.phase != MatchState.Phase.PLAYING:
		problems.append("sin herramientas de prueba, F7 cierra la partida")
	var help: String = overlay.text if overlay != null else ""
	for wanted: String in ["Teclado 1", "Teclado 2", "Mando", "C atacar", "stick der. apuntar"]:
		if not help.contains(wanted):
			problems.append("la ayuda no dice '%s'" % wanted)
	for unwanted: String in ["golpe de prueba", "reaparecer", "F6", "velocidad", "dispositivos"]:
		if help.contains(unwanted):
			problems.append("la ayuda del juego exportado dice '%s'" % unwanted)


func _get_net_overlay() -> NetDebugOverlay:
	return _main.get_node_or_null("UI/NetDebugOverlay") as NetDebugOverlay
