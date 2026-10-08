extends AbilityScenario
## El blink (amarillo), por el camino de verdad, igual en local y en red (ver AbilityScenario). El
## que salta es amarillo; el rival (verde) solo esta.
##
## Guion (ms de red desde el inicio de la ronda):
##   A  de pie en el suelo, blink en horizontal: 200 px en un tick, sin romperse; el contador de
##      teletransportes sube 1. En el proceso que lo ve como titere, el titere nunca se dibuja a
##      medio camino: esta en el origen o en el destino, y llega al destino poco despues.
##   B  a mitad del cooldown: pulsar no hace nada; una peticion falsa antes de tiempo se rechaza.
##   C  machacando el boton: el siguiente blink sale a los 6.0 s del primero (de vuelta).
##   D  (reaparece en el aire, ocho veces) un blink hacia cada una de las 8 direcciones, en campo
##      abierto: 200 px a lo largo de donde se apunta, y la velocidad queda como dice el dato.
##   E  (reaparece en el aire, sobre el suelo) blink recto hacia abajo: se queda en el ultimo sitio
##      libre, encima del suelo, y nunca dentro.
##   F  (reaparece de pie) blink recto hacia abajo: no hay sitio, no sale y el cooldown no empieza.
##      Y en diagonal hacia abajo: resbala a ras de suelo.
##   G  (reaparece junto al canto del suelo, cayendo) blink hacia el canto: se queda pegado a el.
##   H  (reaparece cerca del borde de la zona de muerte) blink hacia fuera: se queda a su margen.
## La lista de usos debe ser igual en todos los procesos (la cruza tools\run_net_pair.ps1).

const A_PLACE_MS: int = 1200
const A_BLINK_MS: int = 1900
const B_PRESS_MS: int = 4900
const C_MASH_MS: int = 7500
const D_FIRST_MS: int = 9300
const D_PERIOD_MS: int = 900
const DIRECTIONS: int = 8
const E_SPAWN_MS: int = 16700
const F_SPAWN_MS: int = 17900
const F_DOWN_MS: int = 18900
const F_SLIDE_MS: int = 19300
const G_SPAWN_MS: int = 20400
const H_SPAWN_MS: int = 21400
const I_SPAWN_MS: int = 22400
const END_MS: int = 23400
## Ms entre que reaparece (en el aire) y el blink.
const AIR_DELAY_MS: int = 300
const AIR_SPAWN: Vector2 = Vector2(0.0, -520.0)
const WATCH_TICKS: int = 60
## Ticks que corre antes del primer blink el que salta, en las semillas que lo piden.
const RUN_UP_TICKS: int = 40
const MASH_TIMEOUT_TICKS: int = 1200
## El suelo del nivel de prueba.
const FLOOR_RECT: Rect2 = Rect2(-600.0, 0.0, 1200.0, 48.0)
const BLAST_RIGHT: float = 1260.0
## Lo que el titere tarda como mucho en verse en el destino, sobre su retraso de interpolacion.
const MAX_APPEAR_EXTRA_MS: int = 100
## Tiempo que se mira al titere alrededor de cada salto.
const PUPPET_WATCH_MS: int = 700
## Limites.
const DISTANCE_TOLERANCE: float = 0.1
const MAX_SIDE_ERROR: float = 12.0
const MAX_BETWEEN: float = 20.0
const COOLDOWN_TOLERANCE_TICKS: int = 2
const COOLDOWN_SLACK_MS: int = 100
const MAX_IDLE_MOVE: float = 10.0
const MAX_VELOCITY_ERROR: float = 25.0
const TOTAL_USES: int = 2 + DIRECTIONS + 4

var _blink: AbilityBlink = null
var _first_use_tick: int = 0
var _first_use_ms: int = 0
var _stats: Dictionary = { }
## Errores de los 8 blinks en campo abierto: lo recorrido a lo largo del apuntado y de lado.
var _along: Array[float] = []
var _aside: Array[float] = []
var _velocity_errors: Array[float] = []
## Ticks, tras algun blink, con una parte del cuerpo dentro del suelo.
var _inside_ticks: int = 0
var _watch_left: int = 0
var _seq_jumps: Array[int] = []
## (Quien lo ve como titere) Saltos que se estan mirando: [origen, destino, hora del uso, hora de
## llegada] y lo visto de cada uno.
var _puppet_jumps: Array[Dictionary] = []
var _between_worst: float = 0.0
var _appear_late_ms: Array[int] = []
var _appear_delay_ms: Array[int] = []


func max_ticks() -> int:
	return 4400


func get_user_color() -> int:
	return 0


func get_rival_color() -> int:
	return 2


func setup() -> void:
	_blink = AbilityDB.get_by_id(Ability.Id.BLINK) as AbilityBlink
	super.setup()
	abilities.ability_used.connect(_on_ability_used)


## Captura: el blink recien hecho, con el destello en el origen y en el destino.
func run_shot() -> void:
	await wait(60)
	place(user_id, Vector2(-150.0 * side, STAND_Y))
	place(rival_id, Vector2(260.0 * side, STAND_Y))
	await wait_tick(SHOT_ACTION_TICK)
	set_aim(user_id, Vector2(side, 0.0))
	await press(user_id, BUTTON_ABILITY)
	await wait(120)


func on_tick() -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null or _watch_left <= 0:
		return
	_watch_left -= 1
	# Ninguna parte del cuerpo dentro del suelo (con 2 px de margen: apoyarse no es estar dentro).
	var solid: Rect2 = FLOOR_RECT.grow(-2.0)
	for segment: Segment in user.segments:
		if solid.has_point(segment.global_position):
			_inside_ticks += 1
			break


func _process(_delta: float) -> void:
	if is_done() or _puppet_jumps.is_empty():
		return
	var shown: StickmanPuppet = spawner.get_player_node(user_id) as StickmanPuppet
	var driver: PuppetDriver = relay.get_driver(user_id)
	if shown == null or driver == null:
		return
	var at: Vector2 = shown.get_center()
	var now: int = NetManager.now_ms()
	for jump: Dictionary in _puppet_jumps:
		var arrived: int = jump["arrived"]
		if now - arrived > PUPPET_WATCH_MS:
			continue
		var origin: Vector2 = jump["origin"]
		var target: Vector2 = jump["target"]
		var nearest: float = minf(at.distance_to(origin), at.distance_to(target))
		_between_worst = maxf(_between_worst, nearest)
		var seen: bool = jump["seen"]
		if not seen and at.distance_to(target) <= MAX_BETWEEN:
			jump["seen"] = true
			var used: int = jump["time"]
			_appear_late_ms.append(now - used)
			_appear_delay_ms.append(driver.get_delay_ms())


func run_plan() -> void:
	# A: de pie, en horizontal.
	await until_ms(A_PLACE_MS)
	place(user_id, Vector2(-300.0 * side, STAND_Y))
	place(rival_id, Vector2(450.0 * side, STAND_Y))
	await until_ms(A_BLINK_MS)
	# La semilla 3 (y la 6...) llega al primer blink a la carrera.
	if seed_value % 3 == 0 and inputs.has(user_id):
		inputs[user_id].move = Vector2(side, 0.0)
		await wait(RUN_UP_TICKS)
		inputs[user_id].move = Vector2.ZERO
	# En un tick en el que sale snapshot: es el caso dificil para los demas procesos (el snapshot de
	# ese tick se toma con el salto ya pedido y los cuerpos aun en el sitio de antes).
	while Engine.get_physics_frames() % RagdollRelay.SEND_INTERVAL_TICKS != 0:
		await stepped
	await _blink_once("ground", Vector2(side, 0.0), true)
	# B: a mitad del cooldown.
	await until_ms(B_PRESS_MS)
	_check_cooldown_view()
	await _press_on_cooldown()
	# C: el siguiente sale a los 6.0 s, de vuelta.
	await until_ms(C_MASH_MS)
	await _mash_second_use()
	# D: las 8 direcciones, en el aire.
	for index: int in DIRECTIONS:
		await until_ms(D_FIRST_MS + index * D_PERIOD_MS)
		await respawn(user_id, AIR_SPAWN)
		# Cada semilla salta tras caer un rato distinto: otra velocidad al saltar.
		await until_ms(D_FIRST_MS + index * D_PERIOD_MS + AIR_DELAY_MS + (seed_value % 3) * 60)
		var aim: Vector2 = Vector2.from_angle(TAU * index / DIRECTIONS)
		await _blink_once("air%d" % index, Vector2(aim.x * side, aim.y), false)
	# E: recto hacia abajo, con el suelo a menos de un salto.
	await until_ms(E_SPAWN_MS)
	await respawn(user_id, Vector2(0.0, -180.0))
	await until_ms(E_SPAWN_MS + AIR_DELAY_MS)
	await _blink_once("floor", Vector2.DOWN, true)
	# F: de pie; recto hacia abajo no sale, y en diagonal resbala.
	await until_ms(F_SPAWN_MS)
	await respawn(user_id, Vector2(0.0, -70.0))
	await until_ms(F_DOWN_MS)
	await _refused_blink()
	await until_ms(F_SLIDE_MS)
	await _blink_once("slide", Vector2(side, 1.0).normalized(), true)
	# G: cayendo junto al canto del suelo, hacia el.
	await until_ms(G_SPAWN_MS)
	await respawn(user_id, Vector2(690.0 * side, -30.0))
	await until_ms(G_SPAWN_MS + AIR_DELAY_MS)
	await _blink_once("wall", Vector2(-side, 0.0), true)
	# H: junto al borde de la zona de muerte, hacia fuera.
	await until_ms(H_SPAWN_MS)
	await respawn(user_id, Vector2(1130.0 * side, -400.0))
	await until_ms(H_SPAWN_MS + AIR_DELAY_MS)
	await _blink_once("blast", Vector2(side, 0.0), false)
	# Y de vuelta al nivel, para acabar de pie.
	await until_ms(I_SPAWN_MS)
	await respawn(user_id, Vector2(0.0, -70.0))
	await until_ms(END_MS)


## (Corrutina) Un blink hacia `aim`. En el proceso del dueno mide lo que se mueve en el tick de la
## pulsacion (quitando lo que ya llevaba de velocidad), el contador de teletransportes y la
## velocidad que le queda; con `watch`, mira 60 ticks que no quede dentro del suelo.
func _blink_once(label: String, aim: Vector2, watch: bool) -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(TAP_TICKS)
		return
	var controller: AbilityController = get_controller(user_id)
	var uses_before: int = controller.uses
	var seq_before: int = user.teleport_seq
	var from: Vector2 = user.get_center()
	var speed_before: Vector2 = user.get_velocity()
	set_aim(user_id, aim)
	set_held(user_id, BUTTON_ABILITY, true)
	await stepped
	set_held(user_id, BUTTON_ABILITY, false)
	expect(controller.uses == uses_before + 1, "%s: el blink no salio" % label)
	_seq_jumps.append(user.teleport_seq - seq_before)
	var offset: Vector2 = controller.use_vector
	# Lo recorrido en ese tick, sin lo que ya se movia por su cuenta.
	var kept: Vector2 = speed_before * _blink.velocity_keep
	var moved: Vector2 = user.get_center() - from - kept / Engine.physics_ticks_per_second
	_stats_set("%s_offset" % label, "%.1f,%.1f" % [offset.x, offset.y])
	_stats_set("%s_moved" % label, "%.1f,%.1f" % [moved.x, moved.y])
	expect(
		moved.distance_to(offset) <= MAX_SIDE_ERROR,
		"%s: se movio %s y el blink era de %s" % [label, moved, offset],
	)
	if label.begins_with("air"):
		_along.append(moved.dot(aim))
		_aside.append(absf(moved.dot(aim.orthogonal())))
		var gravity_step: float = AbilityController.get_gravity() / Engine.physics_ticks_per_second
		var wanted: Vector2 = kept + Vector2(0.0, gravity_step)
		_velocity_errors.append(user.get_velocity().distance_to(wanted))
	if label == "ground":
		_first_use_tick = tick - 1
		_first_use_ms = controller.get_last_use_ms()
	if watch:
		_watch_left = WATCH_TICKS
		await wait(WATCH_TICKS)
		if is_instance_valid(user):
			_stats_set("%s_bottom_y" % label, snappedf(user.get_bottom_y(), 0.1))
			_stats_set("%s_upright" % label, is_upright(user))


## (Corrutina) A mitad del cooldown: pulsar no hace nada; y una peticion falsa.
func _press_on_cooldown() -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(TAP_TICKS + 12)
		return
	var controller: AbilityController = get_controller(user_id)
	var uses_before: int = controller.uses
	var seq_before: int = user.teleport_seq
	var sent_before: int = abilities.requests_sent
	var from: Vector2 = user.get_center()
	set_aim(user_id, Vector2(side, 0.0))
	await press(user_id, BUTTON_ABILITY)
	await wait(12)
	_stats_set("cooldown_press_move_px", snappedf(user.get_center().distance_to(from), 0.1))
	_stats_set("cooldown_press_uses", controller.uses - uses_before)
	_stats_set("cooldown_press_requests", abilities.requests_sent - sent_before)
	_stats_set("cooldown_press_seq", user.teleport_seq - seq_before)
	forge_use(user_id, Ability.Id.BLINK, spawner.get_life_id(user_id))


func _check_cooldown_view() -> void:
	var fraction: float = abilities.get_ability_cooldown_fraction(user_id)
	metrics["mid_cooldown_fraction"] = snappedf(fraction, 0.001)
	expect(fraction > 0.4 and fraction < 0.6, "a mitad del cooldown la fraccion es %.3f" % fraction)
	var shown: float = abilities.get_cooldown_view().get_shown_fraction(user_id)
	if owns(user_id):
		expect(absf(shown - fraction) <= 0.05, "el indicador ensena %.3f" % shown)
	else:
		expect(shown < 0.0, "el indicador de un jugador de otro PC se ve aqui")


## (Corrutina) Machaca el boton hasta que sale el segundo blink (de vuelta): a los 6.0 s del primero.
func _mash_second_use() -> void:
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
	expect(controller.uses == uses_before + 1, "machacando no salio el segundo blink")
	_stats_set("cooldown_gap_ticks", tick - 1 - _first_use_tick)
	_stats_set("cooldown_gap_ms", controller.get_last_use_ms() - _first_use_ms)
	_watch_left = WATCH_TICKS
	await wait(WATCH_TICKS)


## (Corrutina) De pie, apuntando recto hacia abajo: no hay sitio y no sale.
func _refused_blink() -> void:
	var user: Stickman = get_stickman(user_id)
	if user == null:
		await wait(TAP_TICKS + 12)
		return
	var controller: AbilityController = get_controller(user_id)
	var uses_before: int = controller.uses
	var refused_before: int = controller.presses_refused
	var seq_before: int = user.teleport_seq
	var sent_before: int = abilities.requests_sent
	var from: Vector2 = user.get_center()
	set_aim(user_id, Vector2.DOWN)
	await press(user_id, BUTTON_ABILITY)
	await wait(12)
	_stats_set("refused_uses", controller.uses - uses_before)
	_stats_set("refused_count", controller.presses_refused - refused_before)
	_stats_set("refused_requests", abilities.requests_sent - sent_before)
	_stats_set("refused_seq", user.teleport_seq - seq_before)
	_stats_set("refused_move_px", snappedf(user.get_center().distance_to(from), 0.1))
	_stats_set("refused_cooldown_left_ms", controller.get_cooldown_left_ms())


## Llega un uso aceptado. Quien ve al que salta como titere apunta los dos saltos hechos de pie
## para mirar por donde pasa su titere.
func _on_ability_used(use: AbilityMessage) -> void:
	if owns(user_id) or use.player_id != user_id or _puppet_jumps.size() >= 2:
		return
	_puppet_jumps.append(
		{
			"origin": use.origin,
			"target": use.origin + use.vector,
			"time": use.time_ms,
			"arrived": NetManager.now_ms(),
			"seen": false,
		}
	)


func _stats_set(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	var fx: AbilityFx = abilities.get_fx()
	var sfx: SfxPlayer = main_node.get_node_or_null("SfxPlayer") as SfxPlayer
	var sounds: int = sfx.get_request_count(AbilitySfx.BLINK) if sfx != null else -1
	metrics["blink_sounds"] = sounds
	metrics["denials_received"] = abilities.denials_received
	expect(
		abilities.event_log.size() == TOTAL_USES,
		"llegaron %d usos (%d)" % [abilities.event_log.size(), TOTAL_USES],
	)
	expect(
		fx.get_count(AbilityFx.COUNT_BLINK) == TOTAL_USES and sounds == TOTAL_USES,
		"efectos %s y %d sonidos (%d de cada)" % [fx.describe(), sounds, TOTAL_USES],
	)
	if owns(user_id):
		_record_user()
	elif role != "local":
		_record_viewer()
	if NetManager.is_host():
		expect(
			abilities.describe_denials() == "COOLDOWN:1",
			"el host rechazo '%s'" % abilities.describe_denials(),
		)
		expect(abilities.uses_accepted == TOTAL_USES, "el host acepto %d" % abilities.uses_accepted)


## El proceso que maneja al que salta.
func _record_user() -> void:
	var wanted: float = _blink.distance
	metrics["air_along_px"] = _snap_all(_along)
	metrics["air_aside_px"] = _snap_all(_aside)
	metrics["air_velocity_error"] = _snap_all(_velocity_errors)
	metrics["teleport_seq_jumps"] = _seq_jumps
	metrics["inside_floor_ticks"] = _inside_ticks
	expect(_along.size() == DIRECTIONS, "blinks en el aire medidos: %d" % _along.size())
	for index: int in _along.size():
		expect(
			absf(_along[index] - wanted) <= wanted * DISTANCE_TOLERANCE,
			"direccion %d: recorrio %.1f px (%.0f +-10 %%)" % [index, _along[index], wanted],
		)
		expect(
			_aside[index] <= MAX_SIDE_ERROR,
			"direccion %d: %.1f px de lado" % [index, _aside[index]],
		)
		expect(
			_velocity_errors[index] <= MAX_VELOCITY_ERROR,
			"direccion %d: la velocidad queda a %.1f px/s de lo que dice el dato"
			% [index, _velocity_errors[index]],
		)
	for jump: int in _seq_jumps:
		expect(jump == 1, "un blink subio el contador de teletransportes %d veces" % jump)
	# Todos menos el segundo (el que sale machacando el boton), que se mide de otra forma.
	expect(_seq_jumps.size() == TOTAL_USES - 1, "blinks medidos: %d" % _seq_jumps.size())
	expect(_inside_ticks == 0, "%d ticks con una parte del cuerpo dentro del suelo" % _inside_ticks)
	# A: en horizontal desde el suelo, el salto entero.
	var ground: PackedStringArray = str(_stats.get("ground_offset", "0,0")).split(",")
	expect(
		absf(absf(float(ground[0])) - wanted) <= wanted * DISTANCE_TOLERANCE,
		"de pie en horizontal salto %s px" % ground[0],
	)
	# B y C: cooldown.
	var idle_uses: int = _stats.get("cooldown_press_uses", -1)
	var idle_requests: int = _stats.get("cooldown_press_requests", -1)
	var idle_seq: int = _stats.get("cooldown_press_seq", -1)
	var idle_move: float = _stats.get("cooldown_press_move_px", 999.0)
	expect(
		idle_uses == 0 and idle_requests == 0 and idle_seq == 0 and idle_move <= MAX_IDLE_MOVE,
		"en pleno cooldown: %d usos, %d peticiones, %.1f px" % [idle_uses, idle_requests, idle_move],
	)
	var gap_ticks: int = _stats.get("cooldown_gap_ticks", -1)
	var gap_ms: int = _stats.get("cooldown_gap_ms", -1)
	var cooldown_ms: int = _blink.get_cooldown_ms()
	expect(
		gap_ms >= cooldown_ms and gap_ms <= cooldown_ms + COOLDOWN_SLACK_MS,
		"el segundo blink salio a los %d ms del primero (cooldown %d)" % [gap_ms, cooldown_ms],
	)
	if role == "local":
		expect(
			absi(gap_ticks - _blink.cooldown_ticks) <= COOLDOWN_TOLERANCE_TICKS,
			"el segundo blink salio a los %d ticks (%d)" % [gap_ticks, _blink.cooldown_ticks],
		)
	# E: hacia el suelo, se queda encima.
	var floor_offset: PackedStringArray = str(_stats.get("floor_offset", "0,0")).split(",")
	var floor_down: float = float(floor_offset[1])
	var floor_bottom: float = _stats.get("floor_bottom_y", 999.0)
	expect(
		floor_down >= _blink.min_distance and floor_down < wanted - 20.0,
		"hacia el suelo salto %.1f px (menos que el salto entero)" % floor_down,
	)
	expect(
		floor_bottom <= 3.0,
		"tras saltar hacia el suelo, los pies estan en y = %.1f" % floor_bottom,
	)
	# F: sin sitio no sale; en diagonal resbala.
	var refused_uses: int = _stats.get("refused_uses", -1)
	var refused_count: int = _stats.get("refused_count", -1)
	var refused_requests: int = _stats.get("refused_requests", -1)
	var refused_seq: int = _stats.get("refused_seq", -1)
	var refused_left: int = _stats.get("refused_cooldown_left_ms", -1)
	expect(
		refused_uses == 0 and refused_count == 1 and refused_requests == 0
		and refused_seq == 0 and refused_left == 0,
		"sin sitio: %d usos, %d negadas, %d peticiones, cooldown %d ms"
		% [refused_uses, refused_count, refused_requests, refused_left],
	)
	var slide: PackedStringArray = str(_stats.get("slide_offset", "0,0")).split(",")
	expect(
		absf(float(slide[0])) >= 100.0 and absf(float(slide[1])) <= 8.0,
		"en diagonal contra el suelo se movio %s, %s" % [slide[0], slide[1]],
	)
	# G: contra el canto del suelo se queda corto.
	var wall: PackedStringArray = str(_stats.get("wall_offset", "0,0")).split(",")
	expect(
		absf(float(wall[0])) >= _blink.min_distance and absf(float(wall[0])) <= 100.0,
		"hacia el canto del suelo salto %s px" % wall[0],
	)
	# H: junto a la zona de muerte se queda a su margen.
	var blast: PackedStringArray = str(_stats.get("blast_offset", "0,0")).split(",")
	expect(
		absf(float(blast[0])) >= _blink.min_distance and absf(float(blast[0])) <= 110.0,
		"hacia fuera de la zona de muerte salto %s px" % blast[0],
	)
	expect(
		abilities.denials_received == 1,
		"rechazos recibidos: %d (1)" % abilities.denials_received,
	)


## Un proceso que ve al que salta como titere: nunca a medio camino, y en el destino a tiempo.
func _record_viewer() -> void:
	metrics["puppet_between_worst_px"] = snappedf(_between_worst, 0.1)
	metrics["puppet_appear_late_ms"] = _appear_late_ms
	metrics["puppet_appear_delay_ms"] = _appear_delay_ms
	expect(_puppet_jumps.size() == 2, "saltos de titere mirados: %d (2)" % _puppet_jumps.size())
	expect(
		_between_worst <= MAX_BETWEEN,
		"el titere se dibujo a %.1f px del origen y del destino" % _between_worst,
	)
	expect(
		_appear_late_ms.size() == 2,
		"el titere llego al destino %d veces" % _appear_late_ms.size(),
	)
	for index: int in _appear_late_ms.size():
		expect(
			_appear_late_ms[index] <= _appear_delay_ms[index] + MAX_APPEAR_EXTRA_MS,
			"el titere tardo %d ms en verse en el destino (retraso %d)"
			% [_appear_late_ms[index], _appear_delay_ms[index]],
		)


func _snap_all(values: Array[float]) -> Array[float]:
	var snapped: Array[float] = []
	for value: float in values:
		snapped.append(snappedf(value, 0.1))
	return snapped
