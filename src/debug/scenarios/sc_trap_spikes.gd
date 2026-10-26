extends TrapScenario
## Los pinchos del nivel 4 ("El puente"), por el camino de verdad, igual en local y en red (ver
## TrapScenario). Se usa la fila de pinchos del suelo del lado `side` (la 3 a la derecha, la 2 a la
## izquierda): x de 220 a 360, con la parte de arriba del suelo en y = 0.
##
## Guion (ms de red desde el inicio de la ronda):
##   0  la victima de pie a 40 px de los pinchos: no pasa nada.
##   A  de pie dentro: un golpe, +35.0 % exactos en todos (sub-fase P7; antes 15), sale lanzada hacia arriba y hacia su
##      lado (60 grados) con el aturdimiento recortado a 0.3 s. Un aviso repetido en el acto se
##      descarta (COOLDOWN).
##   B  sujeta dentro 1.3 s: un golpe cada 0.5 s, tres en total (105.0 %).
##   C  pierde una vida de verdad y reaparece invencible: sujeta dentro, no avisa y un aviso falso
##      se descarta (INVINCIBLE); en cuanto se le pasa, recibe el golpe.
##   D  con el escudo hacia abajo (hacia los pinchos): bloqueado, 0 %.
##   E  con el escudo hacia arriba: le da igual, +35.0 %.
##   F  avisos falsos: trampa que no existe, otra vida, el jugador de otro y desde lejos.
## El otro jugador no se acerca a ninguna trampa y acaba en 0 %.

const LEVEL: int = LevelLoader.LEVEL_04
const SPIKES_X: float = 290.0
const SPIKES_HALF_WIDTH: float = 70.0
const TRAP_RIGHT: int = 3
const TRAP_LEFT: int = 2
const DAMAGE_TENTHS: int = 350
## Sitio libre junto a los pinchos (entre ellos y el bloque), y dentro, algo hacia fuera del centro.
const OUTSIDE_OFFSET: float = 110.0
const INSIDE_OFFSET: float = 20.0
const FAR_X: float = -680.0
const SPAWN_HEIGHT: float = -70.0
const OUTSIDE_MS: int = 1000
const OUTSIDE_WATCH_TICKS: int = 90
const A_MS: int = 2000
const A_WATCH_TICKS: int = 40
const A_RESPAWN_MS: int = 3500
const B_MS: int = 4500
const B_HOLD_MS: int = 1300
const C_MS: int = 6500
const C_HOLD_AFTER_MS: int = 250
const D_MS: int = 11500
const E_MS: int = 13500
const F_MS: int = 15300
const END_MS: int = 16800
const SHIELD_RAISE_TICKS: int = 12
const SHIELD_WATCH_TICKS: int = 40
const MAX_ANGLE_ERROR_DEG: float = 1.0
const MAX_SPEED_ERROR: float = 1.0
const MIN_RISE: float = 10.0
## Lo que puede tardar el primer golpe tras acabarse la invencibilidad (ms).
const MAX_AFTER_INVINCIBLE_MS: int = 150
const COOLDOWN_SLACK_MS: int = 20
const NET_COOLDOWN_SLACK_MS: int = 60
const EXPECTED_RESULTS: Array[int] = [
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.PARRIED,
	Protocol.HitResult.HIT,
]
const EXPECTED_TENTHS: Array[int] = [350, 350, 700, 1050, 350, 0, 350]
const SHOT_VIEW: Rect2 = Rect2(-640.0, -480.0, 1280.0, 720.0)

var _trap_id: int = TRAP_RIGHT
var _inside: Vector2 = Vector2.ZERO
var _outside: Vector2 = Vector2.ZERO
var _far: Vector2 = Vector2.ZERO
var _hitstuns: Array[int] = []
var _stats: Dictionary = { }
## (Quien simula a la victima) Lo mas arriba que llego tras el golpe del paso A.
var _watch_top: float = INF
var _watching: bool = false


func max_ticks() -> int:
	return 3500


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_trap_id = TRAP_RIGHT if side > 0 else TRAP_LEFT
	_inside = Vector2((SPIKES_X + INSIDE_OFFSET) * side, STAND_Y)
	_outside = Vector2((SPIKES_X + OUTSIDE_OFFSET) * side, STAND_Y)
	_far = Vector2(FAR_X * side, STAND_Y)
	combat.hit_confirmed.connect(_on_confirmed)


## Captura: la victima recien pinchada, saliendo hacia arriba.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	await wait(60)
	place(rival_id, Vector2(-120.0 * side, STAND_Y - 72.0))
	place(user_id, _outside)
	await wait_tick(SHOT_ACTION_TICK)
	place(user_id, _inside)
	await wait(150)


func on_tick() -> void:
	if not _watching:
		return
	var victim: Stickman = get_stickman(user_id)
	if victim != null:
		_watch_top = minf(_watch_top, victim.get_center().y)


func run_plan() -> void:
	var trap: Trap = get_trap(_trap_id)
	if trap == null or trap.kind != HazardAnchor.Kind.SPIKES:
		await abort("el nivel no tiene los pinchos %d" % _trap_id)
	metrics["trap_zone"] = trap.zone
	# 0: de pie al lado.
	await until_ms(OUTSIDE_MS)
	place(user_id, _outside)
	place(rival_id, _far)
	await wait(OUTSIDE_WATCH_TICKS)
	expect(get_trap_hits() == 0, "al lado de los pinchos: %d golpes" % get_trap_hits())
	expect(traps.touches_sent == 0, "al lado de los pinchos: %d avisos" % traps.touches_sent)
	# A: dentro.
	await until_ms(A_MS)
	var from_y: float = get_center(user_id).y
	place(user_id, _inside)
	_watching = true
	await wait_commits(1, "A")
	_stat("a_tenths", tenths_of(user_id))
	forge_touch(user_id, user_id, _trap_id)
	await wait(A_WATCH_TICKS)
	_watching = false
	if owns(user_id):
		_stat("a_rise_px", snappedf(from_y - _watch_top, 0.1))
		# El de verdad y el falso: ninguno mas.
		_stat("a_touches", traps.touches_sent - 2)
	expect(commit_log.size() == 1, "A: %d golpes (1)" % commit_log.size())
	# B: sujeta dentro.
	await until_ms(A_RESPAWN_MS)
	await respawn(user_id, Vector2(_outside.x, SPAWN_HEIGHT))
	await until_ms(B_MS)
	await hold_until_ms(user_id, _inside, B_MS + B_HOLD_MS)
	place(user_id, _outside)
	await wait_commits(4, "B")
	_stat("b_tenths", tenths_of(user_id))
	# C: invencible.
	await until_ms(C_MS)
	await real_ko(user_id)
	var invincible_end: int = MatchState.get_invincible_until_ms(user_id) - start_ms
	var sent_before: int = traps.touches_sent
	place(user_id, _inside)
	await wait(2)
	forge_touch(user_id, user_id, _trap_id)
	await hold_until_ms(user_id, _inside, invincible_end - 100)
	if owns(user_id):
		# El aviso falso es el unico que salio mientras era invencible.
		_stat("c_touches_while_invincible", traps.touches_sent - sent_before - 1)
	expect(commit_log.size() == 4, "C: golpe a un invencible (%d golpes)" % commit_log.size())
	await hold_until_ms(user_id, _inside, invincible_end + C_HOLD_AFTER_MS)
	place(user_id, _outside)
	await wait_commits(5, "C")
	_stat("c_tenths", tenths_of(user_id))
	if owns(user_id) and touch_times_ms.size() > 0:
		_stat("c_after_invincible_ms", touch_times_ms[touch_times_ms.size() - 1] - invincible_end)
	# D: escudo hacia los pinchos.
	await until_ms(D_MS)
	await _shield_step(Vector2.DOWN, 6, "D")
	_stat("d_tenths", tenths_of(user_id))
	# E: escudo hacia arriba.
	await until_ms(E_MS)
	await _shield_step(Vector2.UP, 7, "E")
	_stat("e_tenths", tenths_of(user_id))
	# F: avisos falsos.
	await until_ms(F_MS)
	await respawn(user_id, Vector2(_outside.x, SPAWN_HEIGHT))
	await wait(60)
	forge_touch(user_id, user_id, 99)
	forge_touch(user_id, user_id, _trap_id, 1)
	forge_touch(user_id, rival_id, _trap_id)
	place(user_id, Vector2(_far.x + 80.0 * side, STAND_Y))
	await wait(30)
	forge_touch(user_id, user_id, _trap_id)
	await until_ms(END_MS)


## (Corrutina) La victima reaparece junto a los pinchos, levanta el escudo hacia `aim` y entra.
func _shield_step(aim: Vector2, commits_after: int, label: String) -> void:
	await respawn(user_id, Vector2(_outside.x, SPAWN_HEIGHT))
	await wait(60)
	set_aim(user_id, aim)
	set_held(user_id, BUTTON_BLOCK, true)
	await wait(SHIELD_RAISE_TICKS)
	place(user_id, _inside)
	await wait_commits(commits_after, label)
	await wait(SHIELD_WATCH_TICKS)
	set_held(user_id, BUTTON_BLOCK, false)
	place(user_id, _outside)
	expect(
		commit_log.size() == commits_after,
		"%s: %d golpes (%d)" % [label, commit_log.size(), commits_after],
	)


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value


func _on_confirmed(hit: Protocol.HitEvent) -> void:
	if hit.attacker_id < 0:
		_hitstuns.append(hit.hitstun_ticks)

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	metrics["hitstun_ticks"] = _hitstuns
	expect(
		traps.get_traps().size() == 3,
		"el nivel 4 tiene %d trampas (3)" % traps.get_traps().size(),
	)
	expect(
		commit_results == EXPECTED_RESULTS,
		"golpes: %s (se esperaba HIT x5, PARRIED y HIT)" % " ".join(commit_log),
	)
	for index: int in mini(commit_log.size(), EXPECTED_TENTHS.size()):
		var tenths: int = int(commit_log[index].get_slice(":", 3))
		expect(
			tenths == EXPECTED_TENTHS[index],
			"el golpe %d deja a la victima con %.1f %% (%.1f)"
			% [index, tenths / TENTHS, EXPECTED_TENTHS[index] / TENTHS],
		)
		# Sin atacante: "numero:-1>victima:...".
		var who: String = commit_log[index].get_slice(":", 1)
		expect(who == "-1>%d" % user_id, "el golpe %d es '%s'" % [index, who])
	expect(get_trap_hits() == EXPECTED_RESULTS.size(), "golpes de trampa: %d" % get_trap_hits())
	for entry: String in traps.hit_log:
		expect(
			entry.begins_with("%d>%d:" % [_trap_id, user_id])
			and entry.ends_with(":%d" % DAMAGE_TENTHS),
			"golpe de trampa inesperado: %s" % entry,
		)
	for ticks: int in _hitstuns:
		expect(ticks == Trap.MAX_HITSTUN_TICKS, "aturdimiento de %d ticks" % ticks)
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	expect(
		tenths_of(user_id) == 0,
		"la victima acabo con %.1f %%" % MatchState.get_percent(user_id),
	)
	if owns(user_id):
		_record_victim()
	if NetManager.is_host():
		var wanted: String = "LIFE:1 UNKNOWN_TRAP:1 COOLDOWN:1 INVINCIBLE:1 DISTANCE:2"
		if role != "local":
			wanted = "NOT_OWNER:1 LIFE:1 UNKNOWN_TRAP:1 COOLDOWN:1 INVINCIBLE:1 DISTANCE:1"
		expect(
			traps.describe_discards() == wanted,
			"el host descarto '%s' (%s)" % [traps.describe_discards(), wanted],
		)
		expect(
			combat.describe_discards() == "",
			"golpes descartados: %s" % combat.describe_discards(),
		)
		expect(traps.hits_refused == 0, "golpes de trampa sin abrir: %d" % traps.hits_refused)


## El proceso que simula a la victima: lanzamientos, avisos y tiempos.
func _record_victim() -> void:
	var trap: Trap = get_trap(_trap_id)
	metrics["launches"] = applied_launches.size()
	# Cada golpe confirmado como HIT se aplica una vez (el bloqueado, no).
	expect(applied_launches.size() == 6, "lanzamientos aplicados: %d (6)" % applied_launches.size())
	if applied_launches.size() > 0 and trap != null:
		var launch: Vector2 = applied_launches[0]
		var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
		var wanted: Vector2 = Knockback.get_launch_velocity(
			trap.attack.compute_knockback(trap.attack.damage),
			trap.attack.angle_degrees,
			side,
			SpawnManager.CONFIG.max_launch_speed,
			gravity,
		)
		metrics["launch"] = launch
		metrics["launch_speed"] = snappedf(launch.length(), 0.1)
		expect(
			absf(rad_to_deg(launch.angle_to(wanted))) <= MAX_ANGLE_ERROR_DEG
			and absf(launch.length() - wanted.length()) <= MAX_SPEED_ERROR,
			"lanzamiento %s (se esperaba %s)" % [launch, wanted],
		)
	var rise: float = _stats.get("a_rise_px", 0.0)
	expect(rise >= MIN_RISE, "tras el golpe la victima subio %.1f px" % rise)
	var extra: int = _stats.get("a_touches", -1)
	expect(extra == 0, "en el paso A salieron %d avisos de mas" % extra)
	var while_invincible: int = _stats.get("c_touches_while_invincible", -1)
	expect(while_invincible == 0, "invencible y dentro: %d avisos" % while_invincible)
	var after: int = _stats.get("c_after_invincible_ms", 9999)
	expect(
		after >= 0 and after <= MAX_AFTER_INVINCIBLE_MS,
		"el primer aviso tras la invencibilidad salio a los %d ms" % after,
	)
	# Los tres avisos del paso B: uno cada cooldown.
	var cooldown_ms: int = trap.get_cooldown_ms() if trap != null else 0
	var gaps: PackedInt32Array = PackedInt32Array()
	for index: int in range(2, mini(touch_times_ms.size(), 4)):
		gaps.append(touch_times_ms[index] - touch_times_ms[index - 1])
	metrics["b_gaps_ms"] = gaps
	expect(gaps.size() == 2, "avisos del paso B: %d huecos (2)" % gaps.size())
	# En red los ticks van con el reloj de la maquina: algo mas de holgura.
	var slack_ms: int = COOLDOWN_SLACK_MS if role == "local" else NET_COOLDOWN_SLACK_MS
	for gap: int in gaps:
		expect(
			gap >= cooldown_ms and gap <= cooldown_ms + slack_ms,
			"dos avisos seguidos a %d ms (cooldown %d)" % [gap, cooldown_ms],
		)
	expect(combat.hits_parried == 1, "golpes bloqueados: %d (1)" % combat.hits_parried)
