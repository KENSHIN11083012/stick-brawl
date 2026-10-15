extends AbilityScenario
## La embestida (rojo) y el marco de las habilidades, por el camino de verdad, igual en local y en
## red (ver AbilityScenario). El que embiste es rojo; el rival, azul.
##
## Guion normal (ms de red desde el inicio de la ronda):
##   A  embestida en el suelo, sin nadie delante: se mueve en el mismo tick de la pulsacion, recorre
##      lo que dice su dato mientras dura, no se rompe y vuelve a estar de pie. Cada semilla llega
##      distinta: las pares, hacia el lado contrario al que mira; la 3, a la carrera.
##   B  a mitad del cooldown: pulsar otra vez no hace nada. Ademas, peticiones falsas al host: un
##      uso antes de tiempo, uno de otra vida, uno de una habilidad que no es la de su color (lo
##      pide el rival) y un golpe de embestida sin embestida aceptada. Todas rechazadas y contadas.
##      El indicador de cooldown se ve en el PC del dueno y el cooldown que cuenta cada proceso es
##      el mismo.
##   C  machacando el boton: la primera embestida que sale lo hace a los 5.0 s de la anterior, y
##      pilla al rival, que esta en su camino: +10.0 % exactos en todos y sale lanzado en su PC.
##   D  (reaparece: cooldown nuevo) el rival sobre una plataforma, un piso mas arriba: no le da.
##   E  (reaparece) el rival detras: no le da.
##   F  (reaparece) el rival de frente con el escudo levantado: bloqueado, 0 %, y el que embiste se
##      queda con el castigo de un golpe bloqueado.
##   G  (reaparece) en el aire, subiendo: no gana altura sobre la que ya llevaba y recorre menos.
##   R  las reglas de la partida. (reaparece) Embiste, y acto seguido sale de la zona de muerte: el
##      arbitro le quita una vida y lo hace reaparecer 1.5 s despues. Vuelve con la embestida lista
##      (cada vida empieza sin cooldown) y la usa al momento, sin que el host la rechace. Despues es
##      el rival el que pierde una vida y reaparece invencible: la embestida le pasa por encima, el
##      host descarta el golpe (INVINCIBLE), se queda en 0.0 % y no sale lanzado.
##   H  (reaparece) con el cooldown acortado a 0.5 s en todos los procesos, diez embestidas seguidas
##      machacando el boton: ninguna rechazada, y el cooldown del dueno y el del host no se separan.
##   I  termina la ronda y llega una peticion mas: rechazada (fuera de juego).
## Guion "sin habilidades" (--plan=off, o la semilla 4 en local): el anfitrion las apaga en el lobby
## con la tecla H (el cliente lo ve en su lobby, y no puede cambiarlo); en la partida, pulsar no
## mueve a nadie ni envia nada, y una peticion falsa se rechaza.
## Argumentos de prueba de regresion (en red): --forge-late=<ticks> (el proceso que no es el host llega
## esos ticks tarde a la peticion falsa del paso I) y --rival-late=<ticks> (el proceso del rival lo coloca
## esos ticks tarde, en el paso R, cuando reaparece invencible).
##
## Las listas de usos y de golpes deben ser iguales en todos los procesos (las cruza
## tools\run_net_pair.ps1).

const PLAN_OFF: String = "off"
const OFF_SEED: int = 4
const A_PLACE_MS: int = 1200
const A_DASH_MS: int = 1900
const B_PRESS_MS: int = 4400
const C_PLACE_MS: int = 6000
const C_MASH_MS: int = 6500
const D_SPAWN_MS: int = 8300
const D_DASH_MS: int = 9500
const E_SPAWN_MS: int = 10600
const E_DASH_MS: int = 11800
const F_SPAWN_MS: int = 12900
const F_BLOCK_MS: int = 14000
const F_DASH_MS: int = 14100
const G_SPAWN_MS: int = 15400
const G_JUMP_MS: int = 16600
const R_SPAWN_MS: int = 18200
const R_DASH_MS: int = 19300
## Para cuando empieza el paso H, el R (dos KO de verdad con sus reapariciones) ya ha acabado.
const H_SPAWN_MS: int = 27000
const H_START_MS: int = 28200
const H_END_MS: int = 34100
const I_END_MS: int = 34400
## Lo mas tarde que puede acabar el paso R (ms antes de que empiece el H).
const R_MARGIN_MS: int = 800
## Ticks que se deja asentarse al rival invencible, ya colocado, antes de embestirlo, y ticks que
## se le mira despues.
const INVINCIBLE_SETTLE_TICKS: int = 60
const INVINCIBLE_WATCH_TICKS: int = 60
## Lo que se espera, ademas, a ver al rival invencible en su sitio (la invencibilidad dura 2 s) y lo que
## puede separarse de el (px) para darlo por llegado.
const RIVAL_SEEN_TICKS: int = 90
const RIVAL_IN_PLACE_PX: float = 8.0
## Lo mas que puede moverse en ese rato un rival al que la embestida no le ha hecho nada.
const MAX_INVINCIBLE_MOVE: float = 10.0
const OFF_PLACE_MS: int = 1200
const OFF_PRESS_MS: int = 1900
const OFF_END_MS: int = 2800
## Cooldown acortado del paso H (ticks) y embestidas seguidas que se piden.
const SHORT_COOLDOWN_TICKS: int = 60
const DRIFT_USES: int = 10
## Ticks entre el salto y la embestida del paso G (aun esta subiendo).
const AIR_DELAY_TICKS: int = 12
const AIR_WATCH_TICKS: int = 120
const BLOCK_TICKS: int = 72
## Ticks que corre antes de la primera embestida el que embiste, en las semillas que lo piden.
const RUN_UP_TICKS: int = 40
const MASH_TIMEOUT_TICKS: int = 1200
const SPAWN_HEIGHT: float = -70.0
## Limites.
const MIN_FIRST_TICK_MOVE: float = 5.0
const DISTANCE_TOLERANCE: float = 0.2
const MAX_IDLE_MOVE: float = 10.0
const UPRIGHT_TICKS: int = 180
## Ticks tras una embestida en el suelo durante los que se mira que no levante al stickman.
const RISE_WATCH_TICKS: int = 60
const MAX_GROUND_RISE: float = 10.0
const COOLDOWN_TOLERANCE_TICKS: int = 2
## En red el tick no va clavado al reloj: de la hora de un uso a la del siguiente.
const COOLDOWN_SLACK_MS: int = 100
const MAX_HEIGHT_GAIN: float = 10.0
## Un tick (8.3 ms) de diferencia entre el cooldown del dueno y el del host.
const MAX_DRIFT_MS: int = 9
const MAX_TRAIL_EXTRA_MS: int = 100
const MIN_LAUNCH_SPEED: float = 100.0
const FRACTION_TOLERANCE: float = 0.05
const TOTAL_USES: int = 9 + DRIFT_USES

var _off: bool = false
var _dash: AbilityDash = null
var _usual_cooldown_ticks: int = 0
var _first_use_tick: int = 0
var _first_use_ms: int = 0
var _forged: int = 0
## Lo que midio el dueno del que embiste (ver record).
var _stats: Dictionary = { }
## Lo que subio la cadera en cada embestida hecha en el suelo.
var _rises: Array[float] = []
## Vida del que embiste al empezar la ronda.
var _first_life: int = 0


func max_ticks() -> int:
	return 5900


func get_user_color() -> int:
	return 1


func get_rival_color() -> int:
	return 3


func setup() -> void:
	_dash = AbilityDB.get_by_id(Ability.Id.DASH) as AbilityDash
	_usual_cooldown_ticks = _dash.cooldown_ticks
	# Antes de arrancar: en local el guion llega al lobby dentro de la propia llamada.
	var networked: bool = CmdArgs.has_flag("host") or CmdArgs.has_flag("join")
	_off = CmdArgs.get_string("plan") == PLAN_OFF or (not networked and seed_value == OFF_SEED)
	metrics["plan"] = PLAN_OFF if _off else "normal"
	super.setup()


func lobby_stage() -> void:
	if not _off:
		return
	expect(options.abilities_enabled, "las habilidades no empiezan encendidas")
	expect(
		lobby.describe_abilities().begins_with(Lobby.ABILITIES_ON),
		"el lobby dice '%s'" % lobby.describe_abilities(),
	)
	if role != "client":
		# La tecla de verdad: DeviceJoin -> Main -> LobbyOptions.
		DebugInput.simulate_key_tap(KEY_H)
	await wait_until(_abilities_are_off, WAIT_TICKS, "que el anfitrion apague las habilidades")
	await wait(4)
	metrics["lobby_line"] = lobby.describe_abilities()
	expect(
		lobby.describe_abilities().begins_with(Lobby.ABILITIES_OFF),
		"con las habilidades apagadas el lobby dice '%s'" % lobby.describe_abilities(),
	)
	if role != "client":
		return
	# El cliente no puede cambiarlo: ni con la tecla ni pidiendoselo al host a mano.
	DebugInput.simulate_key_tap(KEY_H)
	await wait(30)
	expect(not options.abilities_enabled, "el cliente encendio las habilidades con la tecla")
	metrics["client_notice"] = main_node.get_notice()
	expect(main_node.get_notice().contains("anfitrion"), "el cliente no vio el aviso")
	options.request_set_abilities_enabled(true)
	await wait(30)
	expect(not options.abilities_enabled, "el cliente encendio las habilidades pidiendolo")


func run_plan() -> void:
	_first_life = spawner.get_life_id(user_id)
	if _off:
		await _run_off()
	else:
		await _run_normal()


## Captura: el que embiste a media embestida, con la estela detras y el rival delante.
func run_shot() -> void:
	await wait(60)
	place(user_id, Vector2(-190.0 * side, STAND_Y))
	place(rival_id, Vector2(150.0 * side, STAND_Y))
	await wait_tick(SHOT_ACTION_TICK)
	set_aim(user_id, Vector2(side, 0.0))
	await press(user_id, BUTTON_ABILITY)
	await wait(120)

# --- Guion normal ---


func _run_normal() -> void:
	# A: en el suelo, sin nadie delante.
	await until_ms(A_PLACE_MS)
	place(user_id, Vector2(-300.0 * side, STAND_Y))
	place(rival_id, Vector2(450.0 * side, STAND_Y))
	await until_ms(A_DASH_MS)
	# Cada semilla llega a la primera embestida de otra forma: unos ticks despues y, la 3 (y la 6...),
	# a la carrera.
	await wait(seed_value % 5)
	if seed_value % 3 == 0 and inputs.has(user_id):
		inputs[user_id].move = Vector2(side, 0.0)
		await wait(RUN_UP_TICKS)
		inputs[user_id].move = Vector2.ZERO
	await _dash_once("ground", side, true)
	# B: a mitad del cooldown.
	await until_ms(B_PRESS_MS)
	_check_cooldown_view()
	await _press_on_cooldown()
	# C: la primera que sale machacando, con el rival en su camino.
	await until_ms(C_PLACE_MS)
	place(user_id, Vector2(0.0, STAND_Y))
	place(rival_id, Vector2(-120.0 * side, STAND_Y))
	await until_ms(C_MASH_MS)
	await _mash_first_use()
	await wait_until(_commits_are.bind(1), WAIT_TICKS, "el golpe de la embestida")
	await wait(30)
	_check_hit()
	# D: el rival un piso mas arriba.
	await until_ms(D_SPAWN_MS)
	await respawn(user_id, Vector2(150.0 * side, SPAWN_HEIGHT))
	place(rival_id, Vector2(330.0 * side, PLATFORM_STAND_Y - 4.0))
	await until_ms(D_DASH_MS)
	var rival: Stickman = get_stickman(rival_id)
	if rival != null:
		expect(
			rival.is_grounded() and absf(rival.get_center().y - PLATFORM_STAND_Y) < 12.0,
			"el rival no esta de pie en la plataforma (y %.0f)" % rival.get_center().y,
		)
	await _dash_once("above", side, false)
	# E: el rival detras.
	await until_ms(E_SPAWN_MS)
	await respawn(user_id, Vector2(0.0, SPAWN_HEIGHT))
	place(rival_id, Vector2(-90.0 * side, STAND_Y))
	await until_ms(E_DASH_MS)
	await _dash_once("behind", side, false)
	_stats_set("proposals_after_misses", _user_proposals())
	# F: el rival de frente, con el escudo levantado.
	await until_ms(F_SPAWN_MS)
	await respawn(user_id, Vector2(-200.0 * side, SPAWN_HEIGHT))
	place(rival_id, Vector2(0.0, STAND_Y))
	set_aim(rival_id, Vector2(-side, 0.0))
	await until_ms(F_BLOCK_MS)
	set_held(rival_id, BUTTON_BLOCK, true)
	await until_ms(F_DASH_MS)
	await _dash_once("shield", side, false)
	await wait_until(_commits_are.bind(2), WAIT_TICKS, "el golpe contra el escudo")
	await wait(BLOCK_TICKS)
	set_held(rival_id, BUTTON_BLOCK, false)
	_check_parry()
	# G: en el aire.
	await until_ms(G_SPAWN_MS)
	await respawn(user_id, Vector2(-300.0 * side, SPAWN_HEIGHT))
	place(rival_id, Vector2(520.0 * side, STAND_Y))
	await until_ms(G_JUMP_MS)
	await _air_dash()
	# R: las reglas de la partida (KO de verdad, reaparicion e invencibilidad).
	await until_ms(R_SPAWN_MS)
	await _rules_step()
	metrics["r_end_ms"] = now_ms()
	expect(
		now_ms() <= H_SPAWN_MS - R_MARGIN_MS,
		"el paso R acabo a los %d ms: se echa encima del H (%d)" % [now_ms(), H_SPAWN_MS],
	)
	# H: diez seguidas con el cooldown acortado.
	await until_ms(H_SPAWN_MS)
	_dash.cooldown_ticks = SHORT_COOLDOWN_TICKS
	await respawn(user_id, Vector2(-125.0 * side, SPAWN_HEIGHT))
	await until_ms(H_START_MS)
	await _mash_many()
	await until_ms(H_END_MS)
	_check_drift()
	_dash.cooldown_ticks = _usual_cooldown_ticks
	# I: fuera de la ronda.
	await until_ms(I_END_MS)
	if NetManager.is_host():
		expect(flow.host_end_round(), "el host no pudo cerrar la ronda")
	await wait_until(is_phase.bind(MatchState.Phase.ROUND_END), WAIT_TICKS, "el fin de ronda")
	# (--forge-late, prueba de regresion) el proceso que no es el host se retrasa antes de la peticion falsa.
	if not NetManager.is_host():
		await wait(CmdArgs.get_int("forge-late", 0))
	if owns(user_id):
		forge_use(user_id, Ability.Id.DASH, spawner.get_life_id(user_id))
		_forged += 1
	await wait(60)
	# El host tiene que haber rechazado esa peticion antes de contar los rechazos (record): llega de otro
	# proceso y puede tardar mas que los 60 ticks de arriba.
	if NetManager.is_host():
		await wait_until(
			_phase_denial_seen,
			WAIT_TICKS,
			"el rechazo de la peticion de fuera de juego",
		)


## (Corrutina) Una embestida hacia `direction` (+1 o -1 en x). En el proceso del dueno, mide: lo
## que se mueve en el tick de la pulsacion, lo que recorre mientras dura y, con `watch_upright`, lo
## que tarda en volver a estar de pie. Los demas procesos esperan lo mismo.
func _dash_once(label: String, direction: int, watch_upright: bool) -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(_dash.duration_ticks + 1)
		return
	var controller: AbilityController = get_controller(user_id)
	var uses_before: int = controller.uses
	var from: Vector2 = user.get_center()
	set_aim(user_id, Vector2(direction, 0.0))
	set_held(user_id, BUTTON_ABILITY, true)
	await stepped
	set_held(user_id, BUTTON_ABILITY, false)
	_stats_set(
		"%s_first_tick_px" % label,
		snappedf((user.get_center().x - from.x) * direction, 0.1),
	)
	expect(controller.uses == uses_before + 1, "%s: la embestida no salio" % label)
	if label == "ground":
		_first_use_tick = tick - 1
		_first_use_ms = controller.get_last_use_ms()
	var top_y: float = user.get_center().y
	for waited: int in _dash.duration_ticks - 1:
		await stepped
		if not is_instance_valid(user):
			# Reaparecio antes de tiempo (en red lo decide el host): se mide lo que dio tiempo.
			break
		top_y = minf(top_y, user.get_center().y)
	if not is_instance_valid(user):
		return
	_stats_set("%s_distance_px" % label, snappedf((user.get_center().x - from.x) * direction, 0.1))
	# Lo que sube la cadera y lo que tarda en volver a estar de pie, hasta 1.5 s despues.
	var upright_at: int = -1
	for waited: int in UPRIGHT_TICKS:
		if not watch_upright and waited >= RISE_WATCH_TICKS:
			break
		await stepped
		if not is_instance_valid(user):
			# Reaparecio antes de tiempo (en red lo decide el host): se mide lo que dio tiempo.
			break
		top_y = minf(top_y, user.get_center().y)
		if upright_at < 0 and is_upright(user):
			upright_at = _dash.duration_ticks + waited + 1
	_stats_set("%s_rise_px" % label, snappedf(from.y - top_y, 0.1))
	_rises.append(from.y - top_y)
	if watch_upright:
		_stats_set("%s_upright_ticks" % label, upright_at)


## (Corrutina) A mitad del cooldown: pulsar no hace nada, y las peticiones falsas.
func _press_on_cooldown() -> void:
	if owns(rival_id):
		# El rival (azul) pide una embestida: no es la habilidad de su color.
		forge_use(rival_id, Ability.Id.DASH, spawner.get_life_id(rival_id))
		_forged += 1
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(_dash.duration_ticks + TAP_TICKS)
		return
	var controller: AbilityController = get_controller(user_id)
	var uses_before: int = controller.uses
	var blocked_before: int = controller.presses_on_cooldown
	var sent_before: int = abilities.requests_sent
	var from: Vector2 = user.get_center()
	set_aim(user_id, Vector2(side, 0.0))
	await press(user_id, BUTTON_ABILITY)
	await wait(_dash.duration_ticks)
	_stats_set("cooldown_press_move_px", snappedf(user.get_center().distance_to(from), 0.1))
	_stats_set("cooldown_press_uses", controller.uses - uses_before)
	_stats_set("cooldown_press_blocked", controller.presses_on_cooldown - blocked_before)
	_stats_set("cooldown_press_requests", abilities.requests_sent - sent_before)
	_stats_set("cooldown_left_ms", controller.get_cooldown_left_ms())
	# Peticiones falsas del dueno: antes de tiempo, de otra vida y un golpe sin embestida aceptada.
	var life: int = spawner.get_life_id(user_id)
	forge_use(user_id, Ability.Id.DASH, life)
	forge_use(user_id, Ability.Id.DASH, (life + 1) % 256)
	forge_hit(user_id, rival_id, ContentDB.ATTACK_DASH)
	_forged += 3


## En todos los procesos, a mitad del cooldown: lo que cuenta cada uno y el indicador.
func _check_cooldown_view() -> void:
	var last: AbilityLedger.Entry = abilities.get_last_use(user_id)
	if last == null:
		problems.append("a mitad del cooldown este proceso no sabe del primer uso")
		return
	var expected: float = float(NetManager.now_ms() - last.time_ms) / _dash.get_cooldown_ms()
	var fraction: float = abilities.get_ability_cooldown_fraction(user_id)
	metrics["mid_cooldown_fraction"] = snappedf(fraction, 0.001)
	expect(
		absf(fraction - expected) <= FRACTION_TOLERANCE and fraction > 0.3 and fraction < 0.7,
		"a mitad del cooldown la fraccion es %.3f (se esperaba %.3f)" % [fraction, expected],
	)
	expect(
		abilities.get_ability_cooldown_fraction(rival_id) == 1.0,
		"el rival, que no ha usado su habilidad, no esta al 1.0",
	)
	_check_hud_line(fraction)
	var view: AbilityCooldownView = abilities.get_cooldown_view()
	var shown: float = view.get_shown_fraction(user_id)
	metrics["indicator_fraction"] = snappedf(shown, 0.001)
	if owns(user_id):
		expect(absf(shown - fraction) <= FRACTION_TOLERANCE, "el indicador ensena %.3f" % shown)
		var head: Vector2 = get_stickman(user_id).segments[Segment.Id.HEAD].global_position
		var gap: float = view.get_shown_position(user_id).distance_to(head)
		metrics["indicator_gap_px"] = snappedf(gap, 0.1)
		expect(gap < 40.0, "el indicador esta a %.0f px de la cabeza" % gap)
	else:
		expect(shown < 0.0, "el indicador de un jugador de otro PC se ve aqui")
	expect(view.get_shown_fraction(rival_id) < 0.0, "el rival tiene indicador")


## En todos los procesos, a mitad del cooldown: la linea del HUD del que embiste va por donde va su
## cooldown y esta en el borde de abajo de su panel; la del rival (que no ha usado la suya), llena.
func _check_hud_line(fraction: float) -> void:
	var hud: Hud = main_node.get_hud()
	var lines: AbilityHudView = abilities.get_hud_view()
	if hud == null or lines == null:
		problems.append("no hay HUD o no tiene las lineas de cooldown")
		return
	lines.refresh()
	var shown: float = lines.get_shown_fraction(user_id)
	metrics["hud_line_fraction"] = snappedf(shown, 0.001)
	metrics["hud_lines"] = lines.get_shown_count()
	expect(
		absf(shown - fraction) <= FRACTION_TOLERANCE,
		"la linea del HUD ensena %.3f (cooldown %.3f)" % [shown, fraction],
	)
	expect(lines.get_shown_count() == PLAYERS, "lineas en el HUD: %d" % lines.get_shown_count())
	expect(
		lines.get_shown_fraction(rival_id) == 1.0,
		"la linea del rival ensena %.3f (1.0: lista)" % lines.get_shown_fraction(rival_id),
	)
	var ids: PackedInt32Array = hud.get_panel_ids()
	var rects: Array[Rect2] = hud.get_panel_rects()
	var index: int = ids.find(user_id)
	if index < 0 or index >= rects.size():
		problems.append("el que embiste no tiene panel en el HUD")
		return
	var panel: Rect2 = rects[index]
	var line: Rect2 = lines.get_shown_rect(user_id)
	metrics["hud_line_rect"] = "%.0f,%.0f %.0fx%.0f" % [
		line.position.x - panel.position.x,
		line.position.y - panel.position.y,
		line.size.x,
		line.size.y,
	]
	expect(
		line.has_area() and panel.encloses(line) and is_equal_approx(line.end.y, panel.end.y)
		and is_equal_approx(line.size.y, AbilityHudView.BAR_HEIGHT),
		"la linea del HUD esta en %s y el panel en %s" % [line, panel],
	)


## (Corrutina) Machaca el boton hasta que sale una embestida hacia el rival: debe ser a los 5.0 s
## de la primera.
func _mash_first_use() -> void:
	var controller: AbilityController = get_controller(user_id)
	if controller == null:
		return
	set_aim(user_id, Vector2(-side, 0.0))
	var uses_before: int = controller.uses
	var waited: int = 0
	while controller.uses == uses_before and waited < MASH_TIMEOUT_TICKS:
		set_held(user_id, BUTTON_ABILITY, waited % 2 == 0)
		await stepped
		waited += 1
	set_held(user_id, BUTTON_ABILITY, false)
	expect(controller.uses == uses_before + 1, "machacando no salio la segunda embestida")
	_stats_set("cooldown_gap_ticks", tick - 1 - _first_use_tick)
	_stats_set("cooldown_gap_ms", controller.get_last_use_ms() - _first_use_ms)
	_stats_set("mash_presses_blocked", controller.presses_on_cooldown)


## En todos: el rival tiene 10.0 % exactos; en el proceso del rival, salio lanzado.
func _check_hit() -> void:
	expect(
		MatchState.get_percent_tenths(rival_id) == 100,
		"tras la embestida el rival tiene %.1f %% (10.0)" % MatchState.get_percent(rival_id),
	)
	expect(
		confirmed_attacks == [ContentDB.ATTACK_DASH],
		"golpes aceptados: %s (uno, de embestida)" % [confirmed_attacks],
	)
	if owns(rival_id):
		expect(
			applied_attacks.size() == 1,
			"al rival se le aplicaron %d golpes" % applied_attacks.size(),
		)
		if not applied_launches.is_empty():
			metrics["launch_speed"] = snappedf(applied_launches[0].length(), 0.1)
			expect(
				applied_launches[0].length() >= MIN_LAUNCH_SPEED
				and applied_launches[0].x * side < 0.0,
				"el rival salio a %s px/s" % applied_launches[0],
			)
	if owns(user_id):
		_stats_set("proposals_after_hit", _user_proposals())


## En todos: el golpe contra el escudo quedo bloqueado y el % no cambio.
func _check_parry() -> void:
	expect(
		commit_results == [Protocol.HitResult.HIT, Protocol.HitResult.PARRIED],
		"resultados %s (HIT y PARRIED)" % " ".join(commit_log),
	)
	expect(
		MatchState.get_percent_tenths(rival_id) == 100,
		"tras el bloqueo el rival tiene %.1f %%" % MatchState.get_percent(rival_id),
	)
	if owns(user_id):
		_stats_set("lockouts", combat.lockouts_applied)
	if owns(rival_id):
		metrics["parried_here"] = combat.hits_parried
		expect(combat.hits_parried == 1, "el rival bloqueo %d golpes (1)" % combat.hits_parried)


## (Corrutina) Salta y, todavia subiendo, embiste: no debe pasar de la altura a la que ya iba a llegar.
func _air_dash() -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(AIR_DELAY_TICKS + AIR_WATCH_TICKS)
		return
	await press(user_id, BUTTON_JUMP)
	await wait(AIR_DELAY_TICKS - TAP_TICKS)
	var controller: AbilityController = get_controller(user_id)
	var uses_before: int = controller.uses
	var from: Vector2 = user.get_center()
	var speed_y: float = user.get_velocity().y
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	# Hasta donde habria subido sin embestir (Y crece hacia abajo).
	var apex_y: float = from.y
	if speed_y < 0.0:
		apex_y -= speed_y * speed_y / (2.0 * gravity)
	_stats_set("air_grounded_at_start", user.is_grounded())
	_stats_set("air_speed_y_at_start", snappedf(speed_y, 0.1))
	set_aim(user_id, Vector2(side, 0.0))
	set_held(user_id, BUTTON_ABILITY, true)
	await stepped
	set_held(user_id, BUTTON_ABILITY, false)
	expect(controller.uses == uses_before + 1, "aire: la embestida no salio")
	var top_y: float = user.get_center().y
	for waited: int in AIR_WATCH_TICKS:
		if waited == _dash.duration_ticks - 1:
			_stats_set("air_distance_px", snappedf((user.get_center().x - from.x) * side, 0.1))
		await stepped
		if not is_instance_valid(user):
			# Reaparecio antes de tiempo (en red lo decide el host): se mide lo que dio tiempo.
			break
		top_y = minf(top_y, user.get_center().y)
	_stats_set("air_height_gain_px", snappedf(apex_y - top_y, 0.1))


## (Corrutina) El paso R: lo que pasa con la embestida cuando las reglas de la partida quitan una
## vida, primero al que embiste y despues al rival.
func _rules_step() -> void:
	await respawn(user_id, Vector2(-200.0 * side, SPAWN_HEIGHT))
	place(rival_id, Vector2(450.0 * side, STAND_Y))
	await until_ms(R_DASH_MS)
	var before_ms: int = await _quick_dash("before_ko", side)
	# El que embiste pierde una vida de verdad, con el cooldown recien empezado.
	await real_ko(user_id)
	expect(
		abilities.get_ability_cooldown_fraction(user_id) == 1.0,
		"recien reaparecido, este proceso le cuenta cooldown: %.3f"
		% abilities.get_ability_cooldown_fraction(user_id),
	)
	var controller: AbilityController = get_controller(user_id)
	if controller != null:
		_stats_set("ko_cooldown_left_ms", controller.get_cooldown_left_ms())
	# Donde lo dejo el arbitro puede haber una plataforma encima: al suelo, lejos del rival.
	place(user_id, Vector2(-200.0 * side, STAND_Y))
	await wait(INVINCIBLE_SETTLE_TICKS)
	var after_ms: int = await _quick_dash("after_ko", side)
	if owns(user_id):
		_stats_set("ko_reuse_gap_ms", after_ms - before_ms)
	await wait(INVINCIBLE_WATCH_TICKS)
	# Ahora el rival: reaparece invencible y la embestida no le hace nada.
	await real_ko(rival_id)
	await respawn(user_id, Vector2(-150.0 * side, SPAWN_HEIGHT))
	if owns(rival_id):
		await wait(CmdArgs.get_int("rival-late", 0))
	place(rival_id, Vector2(0.0, STAND_Y))
	await wait(INVINCIBLE_SETTLE_TICKS)
	# El titere del rival, si es de otro proceso, tarda en llegar a su sitio: antes de embestirlo se espera
	# (con plazo) a verlo alli, ademas de los ticks de siempre. Si no, la embestida pasaria de largo.
	await wait_until(_rival_in_place, RIVAL_SEEN_TICKS, "que el rival se vea en su sitio")
	var rival: Stickman = get_stickman(rival_id)
	var from: Vector2 = get_center(rival_id)
	var applied_before: int = applied_attacks.size()
	var commits_before: int = commit_log.size()
	var proposals_before: int = _user_proposals()
	metrics["invincible_left_ms"] = get_invincible_left_ms(rival_id)
	expect(
		MatchState.is_invincible(rival_id, NetManager.now_ms()),
		"al embestirlo el rival ya no era invencible",
	)
	await _quick_dash("invincible", side)
	await wait(INVINCIBLE_WATCH_TICKS)
	expect(
		commit_log.size() == commits_before,
		"la embestida contra el invencible dejo %d golpes" % (commit_log.size() - commits_before),
	)
	expect(
		MatchState.get_percent_tenths(rival_id) == 0,
		"el invencible quedo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	if owns(user_id):
		_stats_set("invincible_proposed", _user_proposals() - proposals_before)
	if rival != null and is_instance_valid(rival):
		var moved: float = rival.get_center().distance_to(from)
		_stats_set("invincible_move_px", snappedf(moved, 0.1))
		_stats_set("invincible_applied", applied_attacks.size() - applied_before)
		expect(
			moved <= MAX_INVINCIBLE_MOVE and applied_attacks.size() == applied_before,
			"el invencible se movio %.1f px y recibio %d lanzamientos"
			% [moved, applied_attacks.size() - applied_before],
		)
	# Fuera del camino de las diez embestidas del paso H.
	place(rival_id, Vector2(520.0 * side, STAND_Y))


## (Corrutina) Una embestida sin medir nada mas que si salio. Devuelve la hora de red del uso (en
## el proceso del dueno; en los demas, 0).
func _quick_dash(label: String, direction: int) -> int:
	var controller: AbilityController = get_controller(user_id)
	if controller == null:
		await wait(_dash.duration_ticks + 1)
		return 0
	var uses_before: int = controller.uses
	set_aim(user_id, Vector2(direction, 0.0))
	set_held(user_id, BUTTON_ABILITY, true)
	await stepped
	set_held(user_id, BUTTON_ABILITY, false)
	expect(controller.uses == uses_before + 1, "%s: la embestida no salio" % label)
	var time_ms: int = controller.get_last_use_ms()
	await wait(_dash.duration_ticks)
	return time_ms


## (Corrutina) Machaca el boton, cambiando de lado tras cada embestida, hasta juntar DRIFT_USES.
func _mash_many() -> void:
	var controller: AbilityController = get_controller(user_id)
	if controller == null:
		return
	var uses_before: int = controller.uses
	var denied_before: int = controller.denied
	var direction: int = side
	var last_uses: int = controller.uses
	var waited: int = 0
	set_aim(user_id, Vector2(direction, 0.0))
	while controller.uses < uses_before + DRIFT_USES and waited < MASH_TIMEOUT_TICKS:
		set_held(user_id, BUTTON_ABILITY, waited % 2 == 0)
		await stepped
		waited += 1
		if controller.uses != last_uses:
			last_uses = controller.uses
			direction = -direction
			set_aim(user_id, Vector2(direction, 0.0))
	set_held(user_id, BUTTON_ABILITY, false)
	_stats_set("drift_uses", controller.uses - uses_before)
	_stats_set("drift_denied", controller.denied - denied_before)
	_stats_set("drift_ticks", waited)


## Tras las diez seguidas: el cooldown del dueno y el que anuncio el host son el mismo.
func _check_drift() -> void:
	var last: AbilityLedger.Entry = abilities.get_last_use(user_id)
	var times: Array[int] = []
	for line: String in abilities.event_log:
		times.append(int(line.get_slice(":", 4)))
	var shortest: int = -1
	for index: int in range(maxi(times.size() - DRIFT_USES + 1, 1), times.size()):
		var gap: int = times[index] - times[index - 1]
		shortest = gap if shortest < 0 else mini(shortest, gap)
	metrics["drift_shortest_gap_ms"] = shortest
	var short_ms: int = roundi(SHORT_COOLDOWN_TICKS * TICK_MS)
	expect(
		shortest >= short_ms - AbilityLedger.TOLERANCE_MS,
		"dos embestidas aceptadas a %d ms (cooldown %d)" % [shortest, short_ms],
	)
	var controller: AbilityController = get_controller(user_id)
	if controller == null or last == null:
		return
	_stats_set("drift_ms", controller.get_last_use_ms() - last.time_ms)
	_stats_set("max_rebase_ms", controller.max_rebase_ms)


func _user_proposals() -> int:
	return combat.proposals_seen


func _commits_are(count: int) -> bool:
	return commit_log.size() >= count


func _stats_set(key: String, value: Variant) -> void:
	_stats[key] = value
	# Tambien al volcado, ya: si el guion se corta, lo medido hasta ahi se ve.
	metrics[key] = value

# --- Guion "sin habilidades" ---


func _run_off() -> void:
	await until_ms(OFF_PLACE_MS)
	place(user_id, Vector2(-300.0 * side, STAND_Y))
	place(rival_id, Vector2(300.0 * side, STAND_Y))
	await until_ms(OFF_PRESS_MS)
	var user: Stickman = get_stickman(user_id)
	if user != null:
		var controller: AbilityController = get_controller(user_id)
		var from: Vector2 = user.get_center()
		set_aim(user_id, Vector2(side, 0.0))
		await press(user_id, BUTTON_ABILITY)
		await wait(_dash.duration_ticks)
		_stats_set("off_move_px", snappedf(user.get_center().distance_to(from), 0.1))
		_stats_set("off_uses", controller.uses if controller != null else -1)
		_stats_set("off_gated", controller.presses_gated if controller != null else -1)
		_stats_set("off_requests", abilities.requests_sent)
		forge_use(user_id, Ability.Id.DASH, spawner.get_life_id(user_id))
		_forged += 1
	await until_ms(OFF_END_MS)


## Verdadero cuando el rival de la embestida invencible esta donde lo coloco su proceso (a 0 en x).
func _rival_in_place() -> bool:
	return absf(get_center(rival_id).x) <= RIVAL_IN_PLACE_PX


func _phase_denial_seen() -> bool:
	return abilities.describe_denials().contains("PHASE:")


func _abilities_are_off() -> bool:
	return not options.abilities_enabled

# --- Comprobaciones finales ---


func record() -> void:
	metrics["forged_sent"] = _forged
	metrics["denials_received"] = abilities.denials_received
	metrics["abilities_option"] = "si" if options.abilities_enabled else "no"
	var sfx: SfxPlayer = main_node.get_node_or_null("SfxPlayer") as SfxPlayer
	var sounds: int = sfx.get_request_count(AbilitySfx.DASH) if sfx != null else -1
	metrics["dash_sounds"] = sounds
	metrics["dash_trails"] = abilities.get_fx().get_count(AbilityFx.COUNT_TRAIL)
	for key: String in _stats:
		metrics[key] = _stats[key]
	if _off:
		_record_off(sounds)
	else:
		_record_normal(sounds)


func _record_normal(sounds: int) -> void:
	var fx: AbilityFx = abilities.get_fx()
	expect(
		abilities.event_log.size() == TOTAL_USES,
		"llegaron %d usos (%d)" % [abilities.event_log.size(), TOTAL_USES],
	)
	expect(
		fx.get_count(AbilityFx.COUNT_DASH) == TOTAL_USES and sounds == TOTAL_USES,
		"efectos %s y %d sonidos (%d de cada)" % [fx.describe(), sounds, TOTAL_USES],
	)
	expect(MatchState.get_percent_tenths(user_id) == 0, "el que embiste recibio dano")
	if owns(user_id):
		_record_user(fx)
	elif role != "local":
		_record_viewer(fx)
	if NetManager.is_host():
		expect(
			abilities.describe_denials() == "PHASE:1 LIFE:1 WRONG_ABILITY:1 COOLDOWN:1",
			"el host rechazo '%s'" % abilities.describe_denials(),
		)
		# El golpe falso (sin embestida aceptada) y el de la embestida contra el rival invencible.
		expect(
			combat.describe_discards() == "INVINCIBLE:1 ABILITY_UNUSED:1",
			"el host descarto los golpes '%s'" % combat.describe_discards(),
		)
		expect(
			abilities.uses_accepted == TOTAL_USES,
			"el host acepto %d usos" % abilities.uses_accepted,
		)


## El proceso que maneja al que embiste: lo que midio.
func _record_user(fx: AbilityFx) -> void:
	var wanted: float = _dash.get_ground_distance()
	var first: float = _stats.get("ground_first_tick_px", 0.0)
	var distance: float = _stats.get("ground_distance_px", 0.0)
	var upright: int = _stats.get("ground_upright_ticks", -1)
	expect(first >= MIN_FIRST_TICK_MOVE, "en el tick de la pulsacion se movio %.1f px" % first)
	expect(
		absf(distance - wanted) <= wanted * DISTANCE_TOLERANCE,
		"en el suelo recorrio %.1f px (%.0f +-20 %%)" % [distance, wanted],
	)
	expect(upright >= 0, "no volvio a estar de pie en %d ticks" % UPRIGHT_TICKS)
	for rise: float in _rises:
		expect(
			rise <= MAX_GROUND_RISE,
			"una embestida en el suelo levanto la cadera %.1f px" % rise,
		)
	expect(_rises.size() == 4, "embestidas en el suelo medidas: %d (4)" % _rises.size())
	var idle_move: float = _stats.get("cooldown_press_move_px", 999.0)
	var idle_uses: int = _stats.get("cooldown_press_uses", -1)
	var idle_requests: int = _stats.get("cooldown_press_requests", -1)
	expect(
		idle_uses == 0 and idle_requests == 0 and idle_move <= MAX_IDLE_MOVE,
		"en pleno cooldown: %d usos, %d peticiones, %.1f px" % [idle_uses, idle_requests, idle_move],
	)
	var gap_ticks: int = _stats.get("cooldown_gap_ticks", -1)
	var gap_ms: int = _stats.get("cooldown_gap_ms", -1)
	var cooldown_ms: int = roundi(_usual_cooldown_ticks * TICK_MS)
	expect(
		gap_ms >= cooldown_ms and gap_ms <= cooldown_ms + COOLDOWN_SLACK_MS,
		"la segunda embestida salio a los %d ms de la primera (cooldown %d)" % [gap_ms, cooldown_ms],
	)
	if role == "local":
		expect(
			absi(gap_ticks - _usual_cooldown_ticks) <= COOLDOWN_TOLERANCE_TICKS,
			"la segunda embestida salio a los %d ticks (%d)" % [gap_ticks, _usual_cooldown_ticks],
		)
	var after_hit: int = _stats.get("proposals_after_hit", -1)
	var after_misses: int = _stats.get("proposals_after_misses", -1)
	expect(after_hit == 1, "la embestida propuso %d golpes al rival (1)" % after_hit)
	expect(
		after_misses == 1,
		"con el rival arriba y detras hubo %d propuestas mas" % (after_misses - 1),
	)
	var lockouts: int = _stats.get("lockouts", -1)
	expect(lockouts == 1, "castigos por golpe bloqueado: %d (1)" % lockouts)
	var gain: float = _stats.get("air_height_gain_px", 999.0)
	var air: float = _stats.get("air_distance_px", 0.0)
	var air_grounded: bool = _stats.get("air_grounded_at_start", true)
	expect(not air_grounded, "la embestida del aire empezo en el suelo")
	expect(gain <= MAX_HEIGHT_GAIN, "en el aire gano %.1f px de altura" % gain)
	expect(
		air > 40.0 and air < distance,
		"en el aire recorrio %.1f px (suelo %.1f)" % [air, distance],
	)
	# R: reaparecer por las reglas deja la embestida lista, y contra un invencible propone el golpe
	# (el host es quien lo descarta).
	var ko_left: int = _stats.get("ko_cooldown_left_ms", -1)
	var ko_gap: int = _stats.get("ko_reuse_gap_ms", -1)
	expect(ko_left == 0, "recien reaparecido le quedaban %d ms de cooldown" % ko_left)
	expect(
		ko_gap > 0 and ko_gap < cooldown_ms,
		"la embestida tras reaparecer salio a los %d ms de la anterior (cooldown %d)"
		% [ko_gap, cooldown_ms],
	)
	var invincible_proposed: int = _stats.get("invincible_proposed", -1)
	expect(
		invincible_proposed == 1,
		"contra el invencible se propusieron %d golpes (1)" % invincible_proposed,
	)
	var drift_uses: int = _stats.get("drift_uses", 0)
	var drift_denied: int = _stats.get("drift_denied", -1)
	var drift_ms: int = _stats.get("drift_ms", 999)
	expect(
		drift_uses == DRIFT_USES and drift_denied == 0,
		"seguidas: %d embestidas y %d rechazadas" % [drift_uses, drift_denied],
	)
	expect(
		absi(drift_ms) <= MAX_DRIFT_MS,
		"tras %d usos el cooldown del dueno se separa %d ms del del host" % [DRIFT_USES, drift_ms],
	)
	expect(
		fx.predicted == TOTAL_USES and fx.deduped == TOTAL_USES,
		"efectos adelantados %d y no repetidos %d" % [fx.predicted, fx.deduped],
	)
	# Rechazos que le llegan: antes de tiempo, otra vida y fuera de la ronda.
	var expected_denials: int = 3 + (1 if owns(rival_id) else 0)
	expect(
		abilities.denials_received == expected_denials,
		"rechazos recibidos: %d (%d)" % [abilities.denials_received, expected_denials],
	)


## Un proceso que ve al que embiste como titere: la estela sale poco despues de que su titere
## empiece a moverse (el retraso con el que se le dibuja, y un margen).
func _record_viewer(fx: AbilityFx) -> void:
	var late: PackedInt32Array = fx.remote_show_late_ms
	var delay: PackedInt32Array = fx.remote_show_delay_ms
	metrics["trail_late_ms"] = late
	metrics["trail_delay_ms"] = delay
	expect(late.size() == TOTAL_USES, "estelas de titere: %d (%d)" % [late.size(), TOTAL_USES])
	for index: int in late.size():
		expect(
			late[index] <= delay[index] + MAX_TRAIL_EXTRA_MS,
			"la estela %d salio a los %d ms del uso (retraso del titere %d)"
			% [index, late[index], delay[index]],
		)
	expect(fx.predicted == 0, "este proceso adelanto %d efectos de otro" % fx.predicted)


func _record_off(sounds: int) -> void:
	var fx: AbilityFx = abilities.get_fx()
	expect(not options.abilities_enabled, "las habilidades acabaron encendidas")
	expect(abilities.event_log.is_empty(), "llegaron usos: %s" % " ".join(abilities.event_log))
	expect(fx.get_count(AbilityFx.COUNT_DASH) == 0 and sounds == 0, "hubo efectos de embestida")
	expect(
		abilities.get_ability_cooldown_fraction(user_id) == 1.0,
		"con las habilidades apagadas hay cooldown",
	)
	expect(abilities.get_cooldown_view().get_shown_count() == 0, "se ve un indicador de cooldown")
	var lines: AbilityHudView = abilities.get_hud_view()
	if lines != null:
		lines.refresh()
	expect(
		lines != null and lines.get_shown_count() == 0,
		"con las habilidades apagadas el HUD ensena lineas de cooldown",
	)
	if owns(user_id):
		var move: float = _stats.get("off_move_px", 999.0)
		var uses: int = _stats.get("off_uses", -1)
		var gated: int = _stats.get("off_gated", -1)
		var requests: int = _stats.get("off_requests", -1)
		expect(
			uses == 0 and gated == 1 and requests == 0 and move <= MAX_IDLE_MOVE,
			"apagadas: %d usos, %d pulsaciones paradas, %d peticiones, %.1f px"
			% [uses, gated, requests, move],
		)
	if NetManager.is_host():
		expect(
			abilities.describe_denials() == "DISABLED:1" and abilities.uses_accepted == 0,
			"el host rechazo '%s' y acepto %d"
			% [abilities.describe_denials(), abilities.uses_accepted],
		)
		if role == "host":
			metrics["lobby_denied"] = options.get_denied_count()
			expect(
				options.get_denied_count() == 1,
				"cambios de opciones rechazados: %d (1)" % options.get_denied_count(),
			)
