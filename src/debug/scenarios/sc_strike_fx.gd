extends Scenario
## Efectos de golpe como el original (sub-fase P6b), por el camino de verdad: partida en este PC con
## un jugador de teclado (KB1) que golpea con el clic izquierdo.
##   1. Media luna del golpe (StrikeTrail): no se dibuja antes de que el golpe salga; mientras el
##      hitbox esta encendido se dibuja; y desaparece en StrikeTrail.FADE_TICKS (0.1 s) despues. Tres
##      golpes.
##   2. Manchas (FxParticles.KIND_SPLAT): una rafaga salen SPLAT_COUNT manchas del color pedido, que
##      caen (bajan en 0.3 s), siguen vivas a SPLAT_MIN_LIFE y se han ido a SPLAT_MAX_LIFE.
##   3. Tope: cuatro KO y sus manchas a la vez no pasan de FxParticles.MAX_PARTICLES.

signal stepped

const WAIT_TICKS: int = 1200
const SETTLE_TICKS: int = 120
const PUNCHES: int = 3
const PRESS_TICKS: int = 2
const PUNCH_WATCH_TICKS: int = 90
const GAP_TICKS: int = 60
const CLICK_AT: Vector2 = Vector2(1100.0, 400.0)
const SPLAT_COLOR: Color = Color(0.9, 0.2, 0.25)
const FALL_TICKS: int = 36
## Margen (ticks) para "antes de" y "despues de" la vida de las manchas.
const LIFE_MARGIN_TICKS: int = 4
const KO_BURSTS: int = 4

var _main: Main = null
var _rig: FxRig = null
var _trail: StrikeTrail = null
var _particles: FxParticles = null
var _player_id: int = 0
var _problems: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6000


func setup() -> void:
	_main = get_tree().current_scene as Main
	_rig = _main.get_node_or_null("FxRig") as FxRig
	if _rig == null:
		finish(false, "Main no tiene FxRig")
		return
	_trail = _rig.get_strike_trail()
	_particles = _rig.get_particles()
	_particles.set_seed(seed_value)
	_main.enable_quick(1)
	_main.start_local_game()
	_run()


func step(_tick: int) -> void:
	if not is_done():
		stepped.emit()


func _run() -> void:
	await _wait_until(_is_playing_with_player, "que empiece la partida")
	_player_id = _main.get_player().player_id
	await _wait(SETTLE_TICKS)
	for punch: int in PUNCHES:
		await _check_punch(punch)
		await _wait(GAP_TICKS)
	await _check_splat()
	await _check_cap()
	_finish()

# --- 1: la estela ---


func _check_punch(index: int) -> void:
	var stickman: Stickman = _main.get_player()
	var controller: AttackController = stickman.get_attack_controller()
	var drawn_before: int = 0
	var drawn_striking: int = 0
	var striking_ticks: int = 0
	var off_tick: int = -1
	var gone_tick: int = -1
	var struck: bool = false
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, true)
	for tick: int in PUNCH_WATCH_TICKS:
		if tick == PRESS_TICKS:
			DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, false)
		await stepped
		var striking: bool = controller.is_hitbox_active()
		var drawing: bool = _trail.is_drawing(_player_id)
		if striking:
			struck = true
			striking_ticks += 1
			if drawing:
				drawn_striking += 1
		elif not struck and drawing:
			drawn_before += 1
		elif struck and off_tick < 0:
			off_tick = tick
		if off_tick >= 0 and gone_tick < 0 and not _trail.is_drawing(_player_id):
			gone_tick = tick
	var label: String = "golpe %d" % (index + 1)
	metrics["punch_%d" % (index + 1)] = {
		"striking_ticks": striking_ticks,
		"drawn_striking": drawn_striking,
		"fade_ticks": gone_tick - off_tick if gone_tick >= 0 and off_tick >= 0 else -1,
	}
	_expect(struck, "%s: el golpe no llego a salir" % label)
	_expect(
		drawn_before == 0,
		"%s: la estela se dibujo %d ticks antes del golpe" % [label, drawn_before],
	)
	_expect(
		drawn_striking == striking_ticks,
		"%s: con el golpe saliendo solo se dibujo %d de %d ticks"
		% [label, drawn_striking, striking_ticks],
	)
	var fade: int = gone_tick - off_tick
	_expect(
		gone_tick >= 0 and fade <= StrikeTrail.FADE_TICKS + 1,
		"%s: la estela tarda %d ticks en irse (max %d)" % [label, fade, StrikeTrail.FADE_TICKS + 1],
	)

# --- 2: las manchas ---


func _check_splat() -> void:
	_particles.clear()
	var at: Vector2 = _main.get_player().get_center() + Vector2(0.0, -300.0)
	var made: int = _particles.burst(FxParticles.KIND_SPLAT, at, SPLAT_COLOR, Vector2.RIGHT)
	_expect(
		made == FxParticles.SPLAT_COUNT,
		"la rafaga de manchas saco %d (y no %d)" % [made, FxParticles.SPLAT_COUNT],
	)
	var colored: int = 0
	var start_y: float = 0.0
	for index: int in made:
		var color: Color = _particles.get_particle_color(index)
		if color.is_equal_approx(Color(SPLAT_COLOR, 1.0)):
			colored += 1
		start_y += _particles.get_particle_position(index).y
	_expect(colored == made, "solo %d de %d manchas tienen el color del golpeado" % [colored, made])
	await _wait(FALL_TICKS)
	var end_y: float = 0.0
	for index: int in _particles.get_live_count():
		end_y += _particles.get_particle_position(index).y
	var fall: float = (end_y - start_y) / maxi(made, 1)
	metrics["splat_fall_px"] = snappedf(fall, 0.1)
	_expect(
		fall > 0.0,
		"las manchas no caen (bajan %.1f px de media en %d ticks)" % [fall, FALL_TICKS],
	)
	var min_ticks: int = roundi(FxParticles.SPLAT_MIN_LIFE * 120.0) - LIFE_MARGIN_TICKS
	await _wait(min_ticks - FALL_TICKS)
	var alive: int = _particles.get_live_count()
	_expect(alive == made, "a %.2f s quedan %d de %d manchas" % [min_ticks / 120.0, alive, made])
	var max_ticks: int = roundi(FxParticles.SPLAT_MAX_LIFE * 120.0) + LIFE_MARGIN_TICKS
	await _wait(max_ticks - min_ticks)
	_expect(
		_particles.get_live_count() == 0,
		"a %.2f s aun quedan %d manchas" % [max_ticks / 120.0, _particles.get_live_count()],
	)

# --- 3: el tope ---


func _check_cap() -> void:
	_particles.clear()
	var dropped: int = _particles.get_dropped_count()
	var at: Vector2 = _main.get_player().get_center()
	for index: int in KO_BURSTS:
		_particles.burst(FxParticles.KIND_KO, at, Color.WHITE, Vector2.UP)
		_particles.burst(FxParticles.KIND_SPLAT, at, SPLAT_COLOR, Vector2.UP)
	metrics["ko_live"] = _particles.get_live_count()
	_expect(
		_particles.get_live_count() <= FxParticles.MAX_PARTICLES,
		"%d particulas vivas (tope %d)" % [_particles.get_live_count(), FxParticles.MAX_PARTICLES],
	)
	_expect(
		_particles.get_dropped_count() == dropped,
		"cuatro KO con sus manchas no caben: se perdieron %d"
		% (_particles.get_dropped_count() - dropped),
	)
	_particles.clear()

# --- Ayudas ---


func _is_playing_with_player() -> bool:
	return MatchState.phase == MatchState.Phase.PLAYING and _main.get_player() != null


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, what: String) -> void:
	for tick: int in WAIT_TICKS:
		if condition.call():
			return
		await stepped
	_expect(false, "no se llego a tiempo a %s" % what)
	_finish()


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


func _finish() -> void:
	if is_done():
		return
	DebugInput.simulate_mouse_button(get_viewport(), CLICK_AT, MOUSE_BUTTON_LEFT, false)
	finish(_problems.is_empty(), "; ".join(_problems))
