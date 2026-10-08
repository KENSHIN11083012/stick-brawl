extends AbilityScenario
## La onda de choque (azul), por el camino de verdad, igual en local y en red (ver AbilityScenario).
## El que empuja es azul; el rival, rojo.
##
## Guion (ms de red desde el inicio de la ronda). Antes de casi todos los pasos reaparecen los dos
## (habilidad lista, 0 % y de pie en su sitio):
##   A  en el centro de la plataforma, el rival a 100 px delante y de cara al que empuja: +5.0 %
##      exactos en todos, sale lanzado a lo largo del apuntado (un poco levantado) y acaba 250-350 px
##      mas alla, todavia sobre la plataforma.
##   B  a mitad del cooldown: pulsar no hace nada (una peticion falsa se rechaza); machacando, la
##      siguiente onda sale a los 8.0 s de la primera.
##   C  el rival a 150 px del borde de la plataforma, empujado hacia fuera: acaba fuera, pierde una
##      vida y el arbitro lo hace reaparecer, invencible. Recien reaparecido recibe otra onda (del
##      que empuja, que tambien reaparece para tenerla lista): el host la descarta (INVINCIBLE), se
##      queda en 0.0 % y no se mueve.
##   D  fuera del cono no le da: detras, a 45 grados del apuntado y a 220 px. Dentro, con un 10 %
##      de margen, si: a 153 px (el 90 % del largo) y a 31.5 grados (el 90 % del medio angulo).
##   E  el rival de frente con el escudo levantado: bloqueado, 0 %, y castigo al que empuja.
##   F  desde una plataforma, apuntando recto hacia abajo al rival que esta en el suelo: le da.
##   G  como A, pero el rival de espaldas al que empuja (la onda le llega por detras): le da, y
##      sigue sobre la plataforma. Cuanto se aleja no se acota por arriba: con los cuerpos blandos, el
##      que cae de cara a veces rebota y llega bastante mas lejos (se mide y se informa).
## Las listas de usos y de golpes deben ser iguales en todos los procesos (las cruza
## tools\run_net_pair.ps1).

const A_PLACE_MS: int = 1200
const A_FIRE_MS: int = 1900
const B_PRESS_MS: int = 5900
const B_MASH_MS: int = 9500
const C_SPAWN_MS: int = 10900
const C_FIRE_MS: int = 11900
## Para cuando empieza el paso D, el C (el KO, la reaparicion y la onda contra el invencible) ya ha
## acabado y al rival ya se le ha pasado la invencibilidad.
const D_FIRST_MS: int = 19000
const D_PERIOD_MS: int = 1600
const D_FIRE_AFTER_MS: int = 1000
const E_SPAWN_MS: int = 27000
const E_BLOCK_MS: int = 27950
const E_FIRE_MS: int = 28000
const F_SPAWN_MS: int = 29000
const F_FIRE_MS: int = 30100
const G_SPAWN_MS: int = 31200
const G_FIRE_MS: int = 32300
const END_MS: int = 35600
const SPAWN_HEIGHT: float = -70.0
## Altura de aparicion bajo una plataforma atravesable: de pie, sin tocarla con la cabeza.
const LOW_SPAWN_HEIGHT: float = -58.0
## Ticks que se sigue al rival tras cada golpe para ver donde acaba.
const PUSH_WATCH_TICKS: int = 360
## Ticks que se deja asentarse al rival invencible, ya colocado, antes de soltarle la onda, y ticks
## que se le mira despues.
const INVINCIBLE_SETTLE_TICKS: int = 60
const INVINCIBLE_WATCH_TICKS: int = 60
## Lo mas que puede moverse en ese rato un rival al que la onda no le ha hecho nada.
const MAX_INVINCIBLE_MOVE: float = 10.0
## Lo mas tarde que puede acabar el paso C (ms antes de que empiece el D).
const C_MARGIN_MS: int = 800
const BLOCK_TICKS: int = 72
const MASH_TIMEOUT_TICKS: int = 1200
const FLOOR_HALF_WIDTH: float = 600.0
## Limites.
const MIN_PUSH: float = 250.0
const MAX_PUSH: float = 350.0
const MAX_LAUNCH_ANGLE_ERROR_DEG: float = 2.0
const COOLDOWN_TOLERANCE_TICKS: int = 2
const COOLDOWN_SLACK_MS: int = 100
const MAX_FX_EXTRA_MS: int = 100
const TOTAL_USES: int = 12
## Golpes esperados, en orden: A, C, los dos de dentro del cono, el del escudo, F y G.
const EXPECTED_RESULTS: Array[int] = [
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.PARRIED,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
]
## Lanzamientos que recibe el rival: todos los golpes menos el bloqueado.
const EXPECTED_LAUNCHES: int = 6

var _wave: AbilityShockwave = null
var _first_use_tick: int = 0
var _first_use_ms: int = 0
var _stats: Dictionary = { }
## (Quien simula al rival) Seguimiento del ultimo golpe aplicado: de donde salio, hasta donde llego
## y si acabo fuera de la plataforma.
var _push_from: Vector2 = Vector2.ZERO
## Donde estaba el rival en el tick anterior (de ahi sale cada golpe).
var _rival_before: Vector2 = Vector2.ZERO
var _push_ticks_left: int = 0
## Vida del rival cuando recibio el ultimo golpe.
var _push_life: int = 0
var _push_far: float = 0.0
var _push_off_platform: bool = false
var _applied_seen: int = 0
## Apuntado de cada onda que debia dar, en orden, para comprobar hacia donde lanza.
var _hit_aims: Array[Vector2] = []
## Golpes confirmados despues de cada paso, por nombre del paso.
var _commits_after: Dictionary = { }


func max_ticks() -> int:
	return 5900


func get_user_color() -> int:
	return 3


func get_rival_color() -> int:
	return 1


func setup() -> void:
	_wave = AbilityDB.get_by_id(Ability.Id.SHOCKWAVE) as AbilityShockwave
	super.setup()


## Captura: la onda recien soltada, con sus arcos abriendose hacia el rival.
func run_shot() -> void:
	await wait(60)
	place(user_id, Vector2(-120.0 * side, STAND_Y))
	place(rival_id, Vector2(-10.0 * side, STAND_Y))
	await wait_tick(SHOT_ACTION_TICK)
	set_aim(user_id, Vector2(side, 0.0))
	await press(user_id, BUTTON_ABILITY)
	await wait(150)


func on_tick() -> void:
	# En el proceso del rival: cada golpe aplicado empieza un seguimiento de PUSH_WATCH_TICKS.
	if not owns(rival_id):
		return
	var rival: Stickman = get_stickman(rival_id)
	if rival == null:
		return
	var at: Vector2 = rival.get_center()
	if applied_attacks.size() != _applied_seen:
		_applied_seen = applied_attacks.size()
		# El lanzamiento se aplico en el tick anterior: se mide desde donde estaba antes de el.
		_push_from = _rival_before
		_push_life = spawner.get_life_id(rival_id)
		_push_ticks_left = PUSH_WATCH_TICKS
		_push_far = 0.0
		_push_off_platform = false
	_rival_before = at
	if spawner.get_life_id(rival_id) != _push_life:
		# Ya es otra vida (perdio la anterior): lo que haga ahora no es del golpe.
		_push_ticks_left = 0
	if _push_ticks_left <= 0:
		return
	_push_ticks_left -= 1
	_push_far = maxf(_push_far, absf(at.x - _push_from.x))
	if absf(at.x) > FLOOR_HALF_WIDTH and at.y > STAND_Y + 40.0:
		_push_off_platform = true


func run_plan() -> void:
	# A: en el centro, el rival a 100 px.
	await until_ms(A_PLACE_MS)
	place(user_id, Vector2(0.0, STAND_Y))
	place(rival_id, Vector2(100.0 * side, STAND_Y))
	_face(rival_id, -side)
	await until_ms(A_FIRE_MS)
	await wait(seed_value % 5)
	await _fire("center", Vector2(side, 0.0), true)
	await wait(PUSH_WATCH_TICKS)
	_record_push("center")
	# B: cooldown.
	await until_ms(B_PRESS_MS)
	await _press_on_cooldown()
	await until_ms(B_MASH_MS)
	await _mash_second_use()
	# C: junto al borde, hacia fuera.
	await until_ms(C_SPAWN_MS)
	await respawn(user_id, Vector2(350.0 * side, LOW_SPAWN_HEIGHT))
	await respawn(rival_id, Vector2(450.0 * side, LOW_SPAWN_HEIGHT))
	await until_ms(C_FIRE_MS)
	await _fire("edge", Vector2(side, 0.0), true)
	# Sale de la zona de muerte: el arbitro le quita una vida y lo hace reaparecer, invencible.
	await wait_real_respawn(rival_id)
	_record_push("edge")
	await _fire_at_invincible()
	metrics["c_end_ms"] = now_ms()
	expect(
		now_ms() <= D_FIRST_MS - C_MARGIN_MS,
		"el paso C acabo a los %d ms: se echa encima del D (%d)" % [now_ms(), D_FIRST_MS],
	)
	# D: fuera y dentro del cono. Cada paso: donde esta el rival respecto al que empuja y hacia
	# donde se apunta.
	var inside_angle: float = deg_to_rad(_wave.half_angle_degrees * 0.9)
	await _cone_step(0, "behind", Vector2(-100.0 * side, 0.0), Vector2(side, 0.0), false)
	await _cone_step(
		1,
		"off45",
		Vector2(100.0 * side, 0.0),
		Vector2(side, -1.0).normalized(),
		false,
	)
	await _cone_step(2, "far", Vector2(220.0 * side, 0.0), Vector2(side, 0.0), false)
	await _cone_step(
		3,
		"near_range",
		Vector2(_wave.cone_range * 0.9 * side, 0.0),
		Vector2(side, 0.0),
		true,
	)
	await _cone_step(
		4,
		"near_angle",
		Vector2(100.0 * side, 0.0),
		Vector2(cos(inside_angle) * side, -sin(inside_angle)),
		true,
	)
	# E: contra el escudo.
	await until_ms(E_SPAWN_MS)
	await respawn(user_id, Vector2(-100.0 * side, SPAWN_HEIGHT))
	await respawn(rival_id, Vector2(0.0, SPAWN_HEIGHT))
	set_aim(rival_id, Vector2(-side, 0.0))
	await until_ms(E_BLOCK_MS)
	set_held(rival_id, BUTTON_BLOCK, true)
	await until_ms(E_FIRE_MS)
	await _fire("shield", Vector2(side, 0.0), false)
	await wait(BLOCK_TICKS)
	set_held(rival_id, BUTTON_BLOCK, false)
	_commits_after["shield"] = commit_log.size()
	if owns(user_id):
		_stats_set("lockouts", combat.lockouts_applied)
	# F: desde la plataforma, recto hacia abajo.
	await until_ms(F_SPAWN_MS)
	await respawn(user_id, Vector2(330.0 * side, PLATFORM_STAND_Y - 14.0))
	await respawn(rival_id, Vector2(330.0 * side, LOW_SPAWN_HEIGHT))
	await until_ms(F_FIRE_MS)
	var user: Stickman = get_stickman(user_id)
	if user != null:
		_stats_set("down_user_y", snappedf(user.get_center().y, 0.1))
	await _fire("down", Vector2.DOWN, true)
	await until_ms(G_SPAWN_MS)
	_commits_after["down"] = commit_log.size()
	# G: como A, con el rival de espaldas.
	await respawn(user_id, Vector2(-100.0 * side, SPAWN_HEIGHT))
	await respawn(rival_id, Vector2(0.0, SPAWN_HEIGHT))
	_face(rival_id, side)
	await until_ms(G_FIRE_MS)
	await _fire("back", Vector2(side, 0.0), true)
	await wait(PUSH_WATCH_TICKS)
	_record_push("back")
	await until_ms(END_MS)


## (Corrutina) Un paso del cono: reaparecen los dos, el rival a `offset` del que empuja (que esta
## en el centro), y se suelta la onda hacia `aim`.
func _cone_step(index: int, label: String, offset: Vector2, aim: Vector2, hits: bool) -> void:
	var at_ms: int = D_FIRST_MS + index * D_PERIOD_MS
	await until_ms(at_ms)
	await respawn(user_id, Vector2(0.0, SPAWN_HEIGHT))
	await respawn(rival_id, Vector2(offset.x, SPAWN_HEIGHT + offset.y))
	await until_ms(at_ms + D_FIRE_AFTER_MS)
	var user: Stickman = get_stickman(user_id)
	var rival: Stickman = get_stickman(rival_id)
	if user != null and rival != null:
		# Solo en local se pueden mirar los dos de verdad: donde esta el rival respecto al cono.
		var to_rival: Vector2 = rival.get_center() - user.get_center()
		_stats_set("%s_distance_px" % label, snappedf(to_rival.length(), 0.1))
		_stats_set("%s_angle_deg" % label, snappedf(rad_to_deg(absf(aim.angle_to(to_rival))), 0.1))
	await _fire(label, aim, hits)
	await wait(60)
	_commits_after[label] = commit_log.size()


## Pone a un jugador de este proceso mirando hacia ese lado (+1 derecha, -1 izquierda).
func _face(player_id: int, direction: int) -> void:
	var stickman: Stickman = get_stickman(player_id)
	if stickman != null:
		stickman.set_facing(direction)


## (Corrutina) El rival acaba de reaparecer por las reglas de la partida y es invencible. El que
## empuja reaparece a su lado (para tener la onda lista) y se la suelta: no le hace nada.
func _fire_at_invincible() -> void:
	await respawn(user_id, Vector2(0.0, SPAWN_HEIGHT))
	place(rival_id, Vector2(100.0 * side, STAND_Y))
	_face(rival_id, -side)
	await wait(INVINCIBLE_SETTLE_TICKS)
	var rival: Stickman = get_stickman(rival_id)
	var from: Vector2 = get_center(rival_id)
	var applied_before: int = applied_attacks.size()
	var commits_before: int = commit_log.size()
	metrics["invincible_left_ms"] = get_invincible_left_ms(rival_id)
	expect(
		MatchState.is_invincible(rival_id, NetManager.now_ms()),
		"al soltar la onda el rival ya no era invencible",
	)
	await _fire("invincible", Vector2(side, 0.0), false)
	await wait(INVINCIBLE_WATCH_TICKS)
	_commits_after["invincible"] = commit_log.size()
	expect(
		commit_log.size() == commits_before,
		"la onda contra el invencible dejo %d golpes" % (commit_log.size() - commits_before),
	)
	expect(
		MatchState.get_percent_tenths(rival_id) == 0,
		"el invencible quedo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	if rival != null and is_instance_valid(rival):
		var moved: float = rival.get_center().distance_to(from)
		_stats_set("invincible_move_px", snappedf(moved, 0.1))
		_stats_set("invincible_applied", applied_attacks.size() - applied_before)
		expect(
			moved <= MAX_INVINCIBLE_MOVE and applied_attacks.size() == applied_before,
			"el invencible se movio %.1f px y recibio %d lanzamientos"
			% [moved, applied_attacks.size() - applied_before],
		)


## (Corrutina) Suelta la onda hacia `aim`. En el proceso del dueno comprueba que salio y cuantos
## golpes propuso.
func _fire(label: String, aim: Vector2, hits: bool) -> void:
	if hits:
		_hit_aims.append(aim)
	var controller: AbilityController = get_controller(user_id)
	if controller == null:
		await wait(TAP_TICKS)
		return
	var uses_before: int = controller.uses
	var proposed_before: int = controller.hits_proposed
	set_aim(user_id, aim)
	set_held(user_id, BUTTON_ABILITY, true)
	await stepped
	set_held(user_id, BUTTON_ABILITY, false)
	expect(controller.uses == uses_before + 1, "%s: la onda no salio" % label)
	var proposed: int = controller.hits_proposed - proposed_before
	_stats_set("%s_proposed" % label, proposed)
	expect(
		proposed == (1 if hits or label == "shield" or label == "invincible" else 0),
		"%s: la onda propuso %d golpes" % [label, proposed],
	)
	if label == "center":
		_first_use_tick = tick - 1
		_first_use_ms = controller.get_last_use_ms()


## (Quien simula al rival) Lo que midio el seguimiento del ultimo golpe.
func _record_push(label: String) -> void:
	_commits_after[label] = commit_log.size()
	var rival: Stickman = get_stickman(rival_id)
	if not owns(rival_id):
		return
	_stats_set("%s_push_far_px" % label, snappedf(_push_far, 0.1))
	_stats_set("%s_off_platform" % label, _push_off_platform)
	var life: int = spawner.get_life_id(rival_id)
	_stats_set("%s_rival_life" % label, life)
	_stats_set("%s_survived" % label, life == _push_life)
	# Donde acaba solo se mira si sigue en la misma vida (si no, este es el que reaparecio).
	if rival != null and life == _push_life:
		_stats_set(
			"%s_push_end_px" % label,
			snappedf(absf(rival.get_center().x - _push_from.x), 0.1),
		)
		_stats_set("%s_end_upright" % label, is_upright(rival))


## (Corrutina) A mitad del cooldown: pulsar no hace nada; y una peticion falsa.
func _press_on_cooldown() -> void:
	var controller: AbilityController = get_controller(user_id)
	if controller == null:
		await wait(TAP_TICKS + 20)
		return
	var uses_before: int = controller.uses
	var blocked_before: int = controller.presses_on_cooldown
	var sent_before: int = abilities.requests_sent
	set_aim(user_id, Vector2(-side, 0.0))
	await press(user_id, BUTTON_ABILITY)
	await wait(20)
	_stats_set("cooldown_press_uses", controller.uses - uses_before)
	_stats_set("cooldown_press_blocked", controller.presses_on_cooldown - blocked_before)
	_stats_set("cooldown_press_requests", abilities.requests_sent - sent_before)
	forge_use(user_id, Ability.Id.SHOCKWAVE, spawner.get_life_id(user_id))


## (Corrutina) Machaca el boton, apuntando hacia arriba (donde no hay nadie), hasta que sale la
## segunda onda: a los 8.0 s de la primera.
func _mash_second_use() -> void:
	var controller: AbilityController = get_controller(user_id)
	if controller == null:
		return
	set_aim(user_id, Vector2.UP)
	var uses_before: int = controller.uses
	var waited: int = 0
	while controller.uses == uses_before and waited < MASH_TIMEOUT_TICKS:
		set_held(user_id, BUTTON_ABILITY, waited % 2 == 0)
		await stepped
		waited += 1
	set_held(user_id, BUTTON_ABILITY, false)
	expect(controller.uses == uses_before + 1, "machacando no salio la segunda onda")
	_stats_set("cooldown_gap_ticks", tick - 1 - _first_use_tick)
	_stats_set("cooldown_gap_ms", controller.get_last_use_ms() - _first_use_ms)


func _stats_set(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	var fx: AbilityFx = abilities.get_fx()
	var sfx: SfxPlayer = main_node.get_node_or_null("SfxPlayer") as SfxPlayer
	var sounds: int = sfx.get_request_count(AbilitySfx.WAVE) if sfx != null else -1
	metrics["wave_sounds"] = sounds
	metrics["commits_after"] = _commits_after
	expect(
		abilities.event_log.size() == TOTAL_USES,
		"llegaron %d usos (%d)" % [abilities.event_log.size(), TOTAL_USES],
	)
	expect(
		fx.get_count(AbilityFx.COUNT_WAVE) == TOTAL_USES and sounds == TOTAL_USES,
		"efectos %s y %d sonidos (%d de cada)" % [fx.describe(), sounds, TOTAL_USES],
	)
	expect(
		commit_results == EXPECTED_RESULTS,
		"golpes: %s (se esperaba HIT x4, PARRIED y HIT x2)" % " ".join(commit_log),
	)
	# Cada golpe que entra suma 5.0 % a un rival recien reaparecido; el bloqueado, nada.
	for index: int in commit_log.size():
		var tenths: int = int(commit_log[index].get_slice(":", 3))
		var wanted: int = 0 if commit_results[index] == Protocol.HitResult.PARRIED else 50
		expect(tenths == wanted, "el golpe %d deja al rival con %.1f %%" % [index, tenths / 10.0])
	# Lo que habia tras cada paso: los de fuera del cono no suman golpes.
	var wanted_after: Dictionary = {
		"center": 1,
		"edge": 2,
		"invincible": 2,
		"behind": 2,
		"off45": 2,
		"far": 2,
		"near_range": 3,
		"near_angle": 4,
		"shield": 5,
		"down": 6,
		"back": 7,
	}
	for label: String in wanted_after:
		var seen: int = _commits_after.get(label, -1)
		var wanted_count: int = wanted_after[label]
		expect(seen == wanted_count, "tras '%s' habia %d golpes (%d)" % [label, seen, wanted_count])
	expect(MatchState.get_percent_tenths(user_id) == 0, "el que empuja recibio dano")
	if owns(user_id):
		_record_user()
	elif role != "local":
		_record_viewer(fx)
	if owns(rival_id):
		_record_rival()
	if NetManager.is_host():
		expect(
			abilities.describe_denials() == "COOLDOWN:1",
			"el host rechazo '%s'" % abilities.describe_denials(),
		)
		# El unico golpe que el host no deja pasar: el de la onda contra el rival invencible.
		expect(
			combat.describe_discards() == "INVINCIBLE:1",
			"el host descarto '%s' (INVINCIBLE:1)" % combat.describe_discards(),
		)
		expect(abilities.uses_accepted == TOTAL_USES, "el host acepto %d" % abilities.uses_accepted)


## El proceso que maneja al que empuja.
func _record_user() -> void:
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
	var cooldown_ms: int = _wave.get_cooldown_ms()
	expect(
		gap_ms >= cooldown_ms and gap_ms <= cooldown_ms + COOLDOWN_SLACK_MS,
		"la segunda onda salio a los %d ms de la primera (cooldown %d)" % [gap_ms, cooldown_ms],
	)
	if role == "local":
		expect(
			absi(gap_ticks - _wave.cooldown_ticks) <= COOLDOWN_TOLERANCE_TICKS,
			"la segunda onda salio a los %d ticks (%d)" % [gap_ticks, _wave.cooldown_ticks],
		)
	var lockouts: int = _stats.get("lockouts", -1)
	expect(lockouts == 1, "castigos por golpe bloqueado: %d (1)" % lockouts)
	var down_y: float = _stats.get("down_user_y", 999.0)
	expect(
		absf(down_y - PLATFORM_STAND_Y) <= 12.0,
		"en el paso F el que empuja no estaba sobre la plataforma (y %.1f)" % down_y,
	)


## El proceso que simula al rival: hacia donde salio lanzado cada vez y donde acabo.
func _record_rival() -> void:
	metrics["launches"] = applied_launches.size()
	expect(
		applied_launches.size() == EXPECTED_LAUNCHES,
		"lanzamientos aplicados: %d (%d)" % [applied_launches.size(), EXPECTED_LAUNCHES],
	)
	var errors: Array[float] = []
	for index: int in mini(applied_launches.size(), _hit_aims.size()):
		var wanted: Vector2 = AbilityShockwave.get_launch_direction(_hit_aims[index], _wave.lift)
		errors.append(snappedf(rad_to_deg(absf(applied_launches[index].angle_to(wanted))), 0.01))
	metrics["launch_angle_error_deg"] = errors
	metrics["launch_speed"] = snappedf(applied_launches[0].length(), 0.1) if errors.size() > 0 else 0.0
	for index: int in errors.size():
		expect(
			errors[index] <= MAX_LAUNCH_ANGLE_ERROR_DEG,
			"el lanzamiento %d se desvia %.2f grados del apuntado" % [index, errors[index]],
		)
	var push: float = _stats.get("center_push_end_px", 0.0)
	var survived: bool = _stats.get("center_survived", false)
	var off_center: bool = _stats.get("center_off_platform", true)
	expect(
		push >= MIN_PUSH and push <= MAX_PUSH,
		"desde el centro, al 0 %%, el rival acaba a %.1f px (%.0f-%.0f)"
		% [push, MIN_PUSH, MAX_PUSH],
	)
	expect(survived and not off_center, "desde el centro el rival no sobrevivio")
	var off_edge: bool = _stats.get("edge_off_platform", false)
	expect(off_edge, "a 150 px del borde, empujado hacia fuera, el rival sigue en la plataforma")
	var edge_survived: bool = _stats.get("edge_survived", true)
	expect(
		not edge_survived,
		"a 150 px del borde, empujado hacia fuera, el rival no perdio la vida",
	)
	# G: de espaldas. Le da, se aleja al menos lo mismo y sigue sobre la plataforma.
	var back_push: float = _stats.get("back_push_end_px", 0.0)
	var back_survived: bool = _stats.get("back_survived", false)
	var back_off: bool = _stats.get("back_off_platform", true)
	expect(
		back_push >= MIN_PUSH,
		"de espaldas, al 0 %%, el rival acaba a %.1f px (%.0f o mas)" % [back_push, MIN_PUSH],
	)
	expect(back_survived and not back_off, "de espaldas, desde el centro, el rival no sobrevivio")
	expect(combat.hits_parried == 1, "el rival bloqueo %d golpes (1)" % combat.hits_parried)


## Un proceso que ve al que empuja como titere: cada onda se ve poco despues de la hora del uso.
func _record_viewer(fx: AbilityFx) -> void:
	var late: PackedInt32Array = fx.remote_show_late_ms
	var delay: PackedInt32Array = fx.remote_show_delay_ms
	metrics["fx_late_ms"] = late
	metrics["fx_delay_ms"] = delay
	expect(late.size() == TOTAL_USES, "ondas de titere: %d (%d)" % [late.size(), TOTAL_USES])
	for index: int in late.size():
		expect(
			late[index] <= delay[index] + MAX_FX_EXTRA_MS,
			"la onda %d salio a los %d ms del uso (retraso del titere %d)"
			% [index, late[index], delay[index]],
		)
