extends AbilityScenario
## El pisoton (verde), por el camino de verdad, igual en local y en red (ver AbilityScenario). El
## que pisa es verde; el rival, amarillo.
##
## Guion (ms de red desde el inicio de la ronda):
##   A  en el suelo: pulsar no hace nada y el cooldown no empieza.
##   B  salta y, en el aire, pisa: baja a la velocidad de la caida desde el primer tick, casi sin
##      moverse de lado, aterriza de pie y la onda golpea al rival, que esta a 100 px: +8.0 % exactos
##      en todos, y sale lanzado hacia fuera y hacia arriba en su PC.
##   C  a mitad del cooldown: pulsar no hace nada (una peticion falsa se rechaza). Despues salta a
##      la carrera machacando el boton: el siguiente pisoton sale a los 7.0 s del primero.
##   D  (reaparece en el aire cada vez) cuatro pisotones con el rival colocado: a 140 px (le da:
##      16.0 %), a 210 px (no), sobre una plataforma un piso mas arriba (no), y el ultimo cae sobre
##      la plataforma atravesable (aterriza en ella) con el rival debajo, en el suelo (no).
##   E  peticiones falsas: un segundo tiempo sin pisoton y un golpe de onda sin impacto.
##   F  las reglas de la partida: el rival sale de la zona de muerte, pierde una vida y el arbitro lo
##      hace reaparecer, invencible. Un pisoton a 100 px de el (como el del paso B): el host descarta
##      el golpe (INVINCIBLE), se queda en 0.0 % y no sale lanzado.
## El que pisa nunca recibe dano. Las listas de usos y de golpes deben ser iguales en todos los
## procesos (las cruza tools\run_net_pair.ps1).

const A_PLACE_MS: int = 1200
const A_PRESS_MS: int = 1900
const B_PLACE_MS: int = 2300
const B_JUMP_MS: int = 2700
const C_PRESS_MS: int = 6400
const C_PLACE_MS: int = 8500
const D_NEAR_MS: int = 11900
const D_FAR_MS: int = 13800
const D_ABOVE_MS: int = 15700
const D_PLATFORM_MS: int = 17600
const E_FORGE_MS: int = 19500
const F_KO_MS: int = 20000
const END_MS: int = 25000
## Lo mas tarde que puede acabar el paso F (ms antes del final).
const F_MARGIN_MS: int = 500
## Ticks que se deja asentarse al rival invencible, ya colocado; ticks que se le mira desde que el
## otro empieza a caer (la caida dura unos 18), y lo mas que puede moverse en ese rato.
const INVINCIBLE_SETTLE_TICKS: int = 60
const INVINCIBLE_WATCH_TICKS: int = 60
const MAX_INVINCIBLE_MOVE: float = 10.0
## Lo menos que le debe quedar de invencible al rival cuando el que pisa empieza a caer.
const MIN_INVINCIBLE_LEFT_MS: int = 700
## Ticks entre el salto y el pisoton del paso B (va subiendo, a unos 170 px del suelo).
const JUMP_DELAY_TICKS: int = 40
## Ms entre que reaparece en el aire y el pisoton.
const AIR_DELAY_MS: int = 250
## Lo que se adelanta el salto del paso C al final del cooldown, y lo que corre antes de saltar.
const C_JUMP_LEAD_MS: int = 160
const C_RUN_MS: int = 350
const AIR_SPAWN_HEIGHT: float = -300.0
const DIVE_TIMEOUT_TICKS: int = 360
const MASH_TIMEOUT_TICKS: int = 600
## Limites.
const MAX_SPEED_TICKS: int = 6
const MAX_DRIFT: float = 40.0
const UPRIGHT_TICKS: int = 120
const MAX_IDLE_MOVE: float = 10.0
const COOLDOWN_TOLERANCE_TICKS: int = 2
const COOLDOWN_SLACK_MS: int = 100
const MAX_RING_EXTRA_MS: int = 100
const DIVES: int = 7

var _stomp: AbilityStomp = null
var _first_use_tick: int = 0
var _first_use_ms: int = 0
var _stats: Dictionary = { }
## De cada pisoton medido: ticks hasta la velocidad de caida, lo que se movio de lado, si aterrizo
## y ticks hasta estar de pie.
var _speed_ticks: Array[int] = []
var _drifts: Array[float] = []
var _landed: Array[bool] = []
var _upright_ticks: Array[int] = []
var _dips: Array[float] = []
var _forged: int = 0
## (Quien simula al rival) Seguimiento del rival invencible desde que el otro empieza a caer: de
## donde partia, ticks que quedan por mirar y lo mas que se ha alejado.
var _still_from: Vector2 = Vector2.ZERO
var _still_ticks_left: int = 0
var _still_moved: float = 0.0


func max_ticks() -> int:
	return 4300


func get_user_color() -> int:
	return 2


func get_rival_color() -> int:
	return 0


func setup() -> void:
	_stomp = AbilityDB.get_by_id(Ability.Id.STOMP) as AbilityStomp
	super.setup()


## Captura: el instante despues de aterrizar, con la onda abriendose y el rival saliendo lanzado.
func run_shot() -> void:
	await wait(60)
	place(user_id, Vector2(-60.0 * side, STAND_Y))
	place(rival_id, Vector2(60.0 * side, STAND_Y))
	await wait_tick(SHOT_ACTION_TICK - JUMP_DELAY_TICKS)
	await press(user_id, BUTTON_JUMP)
	await wait_tick(SHOT_ACTION_TICK)
	await press(user_id, BUTTON_ABILITY)
	await wait(150)


func on_tick() -> void:
	if _still_ticks_left <= 0:
		return
	_still_ticks_left -= 1
	var rival: Stickman = get_stickman(rival_id)
	if rival != null:
		_still_moved = maxf(_still_moved, rival.get_center().distance_to(_still_from))


func run_plan() -> void:
	# A: en el suelo no sale.
	await until_ms(A_PLACE_MS)
	place(user_id, Vector2(0.0, STAND_Y))
	place(rival_id, Vector2(300.0 * side, STAND_Y))
	await until_ms(A_PRESS_MS)
	await _press_on_ground()
	# B: salta y pisa, con el rival a 100 px.
	await until_ms(B_PLACE_MS)
	place(rival_id, Vector2(100.0 * side, STAND_Y))
	await until_ms(B_JUMP_MS)
	await press(user_id, BUTTON_JUMP)
	await wait(JUMP_DELAY_TICKS - TAP_TICKS + seed_value % 5)
	await _dive("first", STAND_Y, false)
	await wait_until(_commits_are.bind(1), WAIT_TICKS, "el golpe de la primera onda")
	await wait(20)
	_check_first_hit()
	# C: a mitad del cooldown, y el siguiente a los 7.0 s.
	await until_ms(C_PRESS_MS)
	await _press_on_cooldown()
	await until_ms(C_PLACE_MS)
	place(rival_id, Vector2(-450.0 * side, STAND_Y))
	await _cooldown_dive()
	# D: cuatro pisotones con el rival colocado.
	await until_ms(D_NEAR_MS)
	await respawn(user_id, Vector2(0.0, AIR_SPAWN_HEIGHT))
	place(rival_id, Vector2(140.0 * side, STAND_Y))
	await until_ms(D_NEAR_MS + AIR_DELAY_MS)
	await _dive("near", STAND_Y, false)
	await wait_until(_commits_are.bind(2), WAIT_TICKS, "el golpe de la onda a 140 px")
	await until_ms(D_FAR_MS)
	await respawn(user_id, Vector2(0.0, AIR_SPAWN_HEIGHT))
	place(rival_id, Vector2(210.0 * side, STAND_Y))
	await until_ms(D_FAR_MS + AIR_DELAY_MS)
	await _dive("far", STAND_Y, false)
	await until_ms(D_ABOVE_MS)
	await respawn(user_id, Vector2(150.0 * side, AIR_SPAWN_HEIGHT))
	place(rival_id, Vector2(250.0 * side, PLATFORM_STAND_Y - 4.0))
	await until_ms(D_ABOVE_MS + AIR_DELAY_MS)
	await _dive("above", STAND_Y, false)
	await until_ms(D_PLATFORM_MS)
	await respawn(user_id, Vector2(330.0 * side, -450.0))
	place(rival_id, Vector2(330.0 * side, STAND_Y))
	await until_ms(D_PLATFORM_MS + AIR_DELAY_MS)
	await _dive("platform", PLATFORM_STAND_Y, false)
	# E: peticiones falsas.
	await until_ms(E_FORGE_MS)
	if owns(user_id):
		var impact: AbilityMessage = AbilityMessage.new()
		impact.valid = true
		impact.player_id = user_id
		impact.life_id = spawner.get_life_id(user_id)
		impact.ability_id = Ability.Id.STOMP
		impact.stage = Ability.Stage.IMPACT
		impact.use_seq = get_controller(user_id).use_seq + 1
		impact.time_ms = NetManager.now_ms()
		impact.origin = get_center(user_id)
		NetManager.send_request(Protocol.Request.ABILITY, AbilityMessage.encode(impact))
		forge_hit(user_id, rival_id, ContentDB.ATTACK_STOMP)
		_forged += 2
	# F: contra el rival recien reaparecido por las reglas de la partida.
	await until_ms(F_KO_MS)
	_check_second_hit()
	await _dive_at_invincible()
	metrics["f_end_ms"] = now_ms()
	expect(
		now_ms() <= END_MS - F_MARGIN_MS,
		"el paso F acabo a los %d ms: no cabe antes del final (%d)" % [now_ms(), END_MS],
	)
	await until_ms(END_MS)


## (Corrutina) El rival pierde una vida de verdad y reaparece invencible. El que pisa reaparece en
## el aire (para tener el pisoton listo) y cae a 100 px de el: la onda no le hace nada.
func _dive_at_invincible() -> void:
	await real_ko(rival_id)
	# El rival, a su sitio y quieto antes de que el otro aparezca en el aire.
	place(rival_id, Vector2(100.0 * side, STAND_Y))
	await wait(INVINCIBLE_SETTLE_TICKS)
	await respawn(user_id, Vector2(0.0, AIR_SPAWN_HEIGHT))
	await wait(roundi(AIR_DELAY_MS / TICK_MS))
	var applied_before: int = applied_attacks.size()
	var commits_before: int = commit_log.size()
	var proposals_before: int = combat.proposals_seen
	# La caida dura menos de 0.2 s: con esto de sobra, la onda le llega siendo aun invencible.
	var left_ms: int = get_invincible_left_ms(rival_id)
	metrics["invincible_left_ms"] = left_ms
	expect(
		left_ms >= MIN_INVINCIBLE_LEFT_MS,
		"al pisar al rival le quedaban %d ms de invencible: no se probaria nada" % left_ms,
	)
	# La caida y la onda caben de sobra en lo que se mira al rival (un golpe lo sacaria de ahi).
	_still_from = get_center(rival_id)
	_still_moved = 0.0
	_still_ticks_left = INVINCIBLE_WATCH_TICKS if owns(rival_id) else 0
	await _dive("invincible", STAND_Y, false)
	await wait(INVINCIBLE_WATCH_TICKS)
	expect(
		commit_log.size() == commits_before,
		"el pisoton junto al invencible dejo %d golpes" % (commit_log.size() - commits_before),
	)
	expect(
		MatchState.get_percent_tenths(rival_id) == 0,
		"el invencible quedo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	if owns(user_id):
		_stats_set("invincible_proposed", combat.proposals_seen - proposals_before)
	if owns(rival_id):
		_stats_set("invincible_move_px", snappedf(_still_moved, 0.1))
		_stats_set("invincible_applied", applied_attacks.size() - applied_before)
		expect(
			_still_moved <= MAX_INVINCIBLE_MOVE and applied_attacks.size() == applied_before,
			"el invencible se movio %.1f px y recibio %d lanzamientos"
			% [_still_moved, applied_attacks.size() - applied_before],
		)


## En todos, antes del paso F: los dos golpes de onda dejaron al rival con 16.0 % exactos.
func _check_second_hit() -> void:
	expect(
		MatchState.get_percent_tenths(rival_id) == 160,
		"tras los dos golpes el rival tiene %.1f %% (16.0)" % MatchState.get_percent(rival_id),
	)


## (Corrutina) De pie en el suelo: pulsar no hace nada y el cooldown no empieza.
func _press_on_ground() -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(TAP_TICKS + 20)
		return
	var controller: AbilityController = get_controller(user_id)
	var from: Vector2 = user.get_center()
	var sent_before: int = abilities.requests_sent
	_stats_set("ground_grounded", user.is_grounded())
	await press(user_id, BUTTON_ABILITY)
	await wait(20)
	_stats_set("ground_uses", controller.uses)
	_stats_set("ground_refused", controller.presses_refused)
	_stats_set("ground_requests", abilities.requests_sent - sent_before)
	_stats_set("ground_cooldown_left_ms", controller.get_cooldown_left_ms())
	_stats_set("ground_move_px", snappedf(user.get_center().distance_to(from), 0.1))


## (Corrutina) A mitad del cooldown: pulsar no hace nada; y una peticion falsa.
func _press_on_cooldown() -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(TAP_TICKS + 20)
		return
	var controller: AbilityController = get_controller(user_id)
	var uses_before: int = controller.uses
	var blocked_before: int = controller.presses_on_cooldown
	var sent_before: int = abilities.requests_sent
	await press(user_id, BUTTON_ABILITY)
	await wait(20)
	_stats_set("cooldown_press_uses", controller.uses - uses_before)
	_stats_set("cooldown_press_blocked", controller.presses_on_cooldown - blocked_before)
	_stats_set("cooldown_press_requests", abilities.requests_sent - sent_before)
	forge_use(user_id, Ability.Id.STOMP, spawner.get_life_id(user_id))
	_forged += 1


## (Corrutina) Justo antes de que acabe el cooldown salta, a la carrera, y machaca el boton: el
## pisoton sale en cuanto el cooldown lo deja.
func _cooldown_dive() -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		return
	var ready_ms: int = _first_use_ms + _stomp.get_cooldown_ms()
	while NetManager.now_ms() < ready_ms - C_JUMP_LEAD_MS - C_RUN_MS:
		await stepped
	inputs[user_id].move = Vector2(side, 0.0)
	while NetManager.now_ms() < ready_ms - C_JUMP_LEAD_MS:
		await stepped
	await press(user_id, BUTTON_JUMP)
	await _dive("second", STAND_Y, true)
	_stats_set("cooldown_gap_ticks", _stats.get("second_press_tick", 0) - _first_use_tick)
	_stats_set("cooldown_gap_ms", get_controller(user_id).get_last_use_ms() - _first_use_ms)


## (Corrutina) Un pisoton, con el que pisa ya en el aire. En el proceso del dueno mide la caida y
## el aterrizaje; `stand_y` es la altura de la cadera de quien esta de pie donde debe aterrizar.
## Con `mash` machaca el boton hasta que sale (para el cooldown).
func _dive(label: String, stand_y: float, mash: bool) -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(TAP_TICKS)
		return
	var controller: AbilityController = get_controller(user_id)
	var uses_before: int = controller.uses
	var waited: int = 0
	var from: Vector2 = user.get_center()
	_stats_set("%s_grounded_at_press" % label, user.is_grounded())
	if mash:
		while controller.uses == uses_before and waited < MASH_TIMEOUT_TICKS:
			from = user.get_center()
			set_held(user_id, BUTTON_ABILITY, waited % 2 == 0)
			await stepped
			waited += 1
		set_held(user_id, BUTTON_ABILITY, false)
		inputs[user_id].move = Vector2.ZERO
	else:
		set_held(user_id, BUTTON_ABILITY, true)
		await stepped
		set_held(user_id, BUTTON_ABILITY, false)
	expect(controller.uses == uses_before + 1, "%s: el pisoton no salio" % label)
	_stats_set("%s_press_tick" % label, tick - 1)
	if label == "first":
		_first_use_tick = tick - 1
		_first_use_ms = controller.get_last_use_ms()
	# La caida: cuando llega a la velocidad del dato y cuanto se mueve de lado.
	var speed_at: int = -1
	var drift: float = 0.0
	var ticks: int = 0
	while controller.active and ticks < DIVE_TIMEOUT_TICKS and is_instance_valid(user):
		ticks += 1
		if speed_at < 0 and user.get_velocity().y >= _stomp.dive_speed * 0.95:
			speed_at = ticks
		drift = maxf(drift, absf(user.get_center().x - from.x))
		await stepped
	_speed_ticks.append(speed_at)
	_drifts.append(drift)
	_landed.append(controller.use_flag)
	_stats_set("%s_dive_ticks" % label, ticks)
	_stats_set("%s_fall_px" % label, snappedf(user.get_center().y - from.y, 0.1))
	# El aterrizaje: de pie en UPRIGHT_TICKS, y cuanto se hunde la cadera.
	var upright_at: int = -1
	var dip: float = 0.0
	for after: int in UPRIGHT_TICKS:
		await stepped
		if not is_instance_valid(user):
			# Reaparecio antes de tiempo (en red lo decide el host): se mide lo que dio tiempo.
			break
		dip = maxf(dip, user.get_center().y - stand_y)
		if upright_at < 0 and is_upright(user, stand_y):
			upright_at = after + 1
	_upright_ticks.append(upright_at)
	_dips.append(dip)
	if is_instance_valid(user):
		_stats_set("%s_land_y" % label, snappedf(user.get_center().y, 0.1))


## En todos: tras la primera onda el rival tiene 8.0 % exactos; en su proceso, salio lanzado hacia
## fuera del impacto y hacia arriba.
func _check_first_hit() -> void:
	expect(
		MatchState.get_percent_tenths(rival_id) == 80,
		"tras el primer pisoton el rival tiene %.1f %% (8.0)" % MatchState.get_percent(rival_id),
	)
	if owns(rival_id) and not applied_launches.is_empty():
		var launch: Vector2 = applied_launches[0]
		metrics["launch"] = "%.0f,%.0f" % [launch.x, launch.y]
		expect(
			launch.x * side > 50.0 and launch.y < -50.0,
			"el rival salio lanzado a %s (debia ser hacia fuera y hacia arriba)" % launch,
		)


func _commits_are(count: int) -> bool:
	return commit_log.size() >= count


func _stats_set(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	var fx: AbilityFx = abilities.get_fx()
	var sfx: SfxPlayer = main_node.get_node_or_null("SfxPlayer") as SfxPlayer
	var sounds: int = sfx.get_request_count(AbilitySfx.STOMP) if sfx != null else -1
	metrics["stomp_sounds"] = sounds
	metrics["forged_sent"] = _forged
	expect(
		abilities.event_log.size() == DIVES * 2,
		"llegaron %d usos (%d: cada pisoton y su impacto)" % [abilities.event_log.size(), DIVES * 2],
	)
	expect(
		fx.get_count(AbilityFx.COUNT_STOMP) == DIVES
		and fx.get_count(AbilityFx.COUNT_STOMP_IMPACT) == DIVES and sounds == DIVES,
		"efectos %s y %d sonidos (%d de cada)" % [fx.describe(), sounds, DIVES],
	)
	expect(
		commit_results == [Protocol.HitResult.HIT, Protocol.HitResult.HIT],
		"golpes: %s (dos, los de 100 y 140 px)" % " ".join(commit_log),
	)
	expect(
		confirmed_attacks == [ContentDB.ATTACK_STOMP, ContentDB.ATTACK_STOMP],
		"ataques aceptados: %s" % [confirmed_attacks],
	)
	# El rival tenia 16.0 % (se comprueba antes del paso F) y despues perdio una vida: vuelve a 0.
	expect(
		MatchState.get_percent_tenths(rival_id) == 0,
		"el rival acaba con %.1f %% (0.0: reaparecio)" % MatchState.get_percent(rival_id),
	)
	expect(MatchState.get_percent_tenths(user_id) == 0, "el que pisa recibio dano")
	if owns(user_id):
		_record_user()
	elif role != "local":
		_record_viewer(fx)
	if NetManager.is_host():
		expect(
			abilities.describe_denials() == "COOLDOWN:1 NO_START:1",
			"el host rechazo '%s'" % abilities.describe_denials(),
		)
		# El golpe falso (sin impacto aceptado) y el de la onda contra el rival invencible.
		expect(
			combat.describe_discards() == "INVINCIBLE:1 ABILITY_UNUSED:1",
			"el host descarto los golpes '%s'" % combat.describe_discards(),
		)
		expect(abilities.uses_accepted == DIVES * 2, "el host acepto %d" % abilities.uses_accepted)


## El proceso que maneja al que pisa.
func _record_user() -> void:
	metrics["dive_speed_ticks"] = _speed_ticks
	metrics["dive_drift_px"] = _snap_all(_drifts)
	metrics["dive_landed"] = _landed
	metrics["upright_ticks"] = _upright_ticks
	metrics["hip_dip_px"] = _snap_all(_dips)
	# A: en el suelo.
	var ground_uses: int = _stats.get("ground_uses", -1)
	var ground_refused: int = _stats.get("ground_refused", -1)
	var ground_requests: int = _stats.get("ground_requests", -1)
	var ground_left: int = _stats.get("ground_cooldown_left_ms", -1)
	var ground_move: float = _stats.get("ground_move_px", 999.0)
	var was_grounded: bool = _stats.get("ground_grounded", false)
	expect(was_grounded, "el que pisa no estaba en el suelo en el paso A")
	expect(
		ground_uses == 0 and ground_refused == 1 and ground_requests == 0
		and ground_left == 0 and ground_move <= MAX_IDLE_MOVE,
		"en el suelo: %d usos, %d negadas, %d peticiones, cooldown %d ms, %.1f px"
		% [ground_uses, ground_refused, ground_requests, ground_left, ground_move],
	)
	# Las siete caidas.
	expect(
		_speed_ticks.size() == DIVES,
		"pisotones medidos: %d (%d)" % [_speed_ticks.size(), DIVES],
	)
	for index: int in _speed_ticks.size():
		expect(
			_speed_ticks[index] >= 1 and _speed_ticks[index] <= MAX_SPEED_TICKS,
			"pisoton %d: llega a la velocidad de caida a los %d ticks"
			% [index, _speed_ticks[index]],
		)
		expect(_drifts[index] <= MAX_DRIFT, "pisoton %d: %.1f px de lado" % [index, _drifts[index]])
		expect(_landed[index], "pisoton %d: no aterrizo" % index)
		expect(
			_upright_ticks[index] >= 0,
			"pisoton %d: no esta de pie %d ticks despues de aterrizar" % [index, UPRIGHT_TICKS],
		)
	# El ultimo aterrizo en la plataforma atravesable.
	var platform_y: float = _stats.get("platform_land_y", 999.0)
	expect(
		absf(platform_y - PLATFORM_STAND_Y) <= 12.0,
		"el ultimo pisoton acabo en y = %.1f (la plataforma: %.0f)" % [platform_y, PLATFORM_STAND_Y],
	)
	# C: cooldown.
	var idle_uses: int = _stats.get("cooldown_press_uses", -1)
	var idle_blocked: int = _stats.get("cooldown_press_blocked", -1)
	var idle_requests: int = _stats.get("cooldown_press_requests", -1)
	expect(
		idle_uses == 0 and idle_blocked == 1 and idle_requests == 0,
		"en pleno cooldown: %d usos, %d paradas, %d peticiones"
		% [idle_uses, idle_blocked, idle_requests],
	)
	var gap_ticks: int = _stats.get("cooldown_gap_ticks", -1)
	var gap_ms: int = _stats.get("cooldown_gap_ms", -1)
	var cooldown_ms: int = _stomp.get_cooldown_ms()
	expect(
		gap_ms >= cooldown_ms and gap_ms <= cooldown_ms + COOLDOWN_SLACK_MS,
		"el segundo pisoton salio a los %d ms del primero (cooldown %d)" % [gap_ms, cooldown_ms],
	)
	if role == "local":
		expect(
			absi(gap_ticks - _stomp.cooldown_ticks) <= COOLDOWN_TOLERANCE_TICKS,
			"el segundo pisoton salio a los %d ticks (%d)" % [gap_ticks, _stomp.cooldown_ticks],
		)
	# Los dos que entran y el de la onda contra el invencible (lo descarta el host, no el dueno).
	expect(combat.proposals_seen == 3, "golpes propuestos: %d (3)" % combat.proposals_seen)
	var invincible_proposed: int = _stats.get("invincible_proposed", -1)
	expect(
		invincible_proposed == 1,
		"contra el invencible se propusieron %d golpes (1)" % invincible_proposed,
	)


## Un proceso que ve al que pisa como titere: cada efecto sale poco despues de que el titere llegue
## a la hora del uso.
func _record_viewer(fx: AbilityFx) -> void:
	var late: PackedInt32Array = fx.remote_show_late_ms
	var delay: PackedInt32Array = fx.remote_show_delay_ms
	metrics["fx_late_ms"] = late
	metrics["fx_delay_ms"] = delay
	expect(late.size() == DIVES * 2, "efectos de titere: %d (%d)" % [late.size(), DIVES * 2])
	for index: int in late.size():
		expect(
			late[index] <= delay[index] + MAX_RING_EXTRA_MS,
			"el efecto %d salio a los %d ms del uso (retraso del titere %d)"
			% [index, late[index], delay[index]],
		)


func _snap_all(values: Array[float]) -> Array[float]:
	var snapped: Array[float] = []
	for value: float in values:
		snapped.append(snappedf(value, 0.1))
	return snapped
