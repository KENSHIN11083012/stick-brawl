extends TrapScenario
## El ataque nuevo de los guardianes del trono (sub-fase P8b, ADR-010d) por el camino de verdad, en el mapa de
## cada uno: semilla 1 el Portero (160), 2 la Armadura (161), 3 el Bufon (162) y 4 el Trono (163). Todos tienen
## su zona de -480 a 480 y el suelo en y = 0. Para no esperar 80 s, el guion le pone a su guardian fases de
## STAGE_MS en todos los procesos (es funcion pura de la hora y de esos datos: todos calculan lo mismo).
##
## Guion (quien toca, --user, puesto LEAD_MS antes donde va a pegar el ataque buscado, de pie):
##   B  (solo local) el ataque nuevo en la fase 2: deja entre 25 y 30 % y no saca del nivel. Despues el guion
##      marea al guardian MUTE_MS para que nada mas le de mientras vuela.
##   C  el ataque nuevo en la fase 3, con el escudo levantado: el host lo mata (KO por trampa) en menos de
##      KO_WITHIN_MS desde que pega, y todos los procesos ven el mismo KO.
##   D  (solo local) el ataque de siempre en la fase 3: deja entre 25 y 30 % y no mata.
## En red solo corre C (B y D marean al guardian a mano, y eso solo vale en un proceso).
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de ticks
##                    tarde a cada paso.

const FIRST_LEVEL: int = 160
const TRAP_BOSS: int = 1
const STAGE_MS: int = 6000
const LEAD_MS: int = 300
const SEARCH_FROM_MS: int = 500
const SEARCH_SPAN_MS: int = 12000
const SEARCH_STEP_MS: int = 10
const SEARCH_STEP_X: float = 20.0
const PROBE_HEIGHTS: Array[float] = [-20.0, -56.0, -90.0, -120.0]
const BODY_CLEARANCE: float = 20.0
const BODY_HALF_WIDTH: float = 30.0
const EDGE_MARGIN: float = 40.0
const SAFE_X: float = 780.0
const MUTE_MS: int = 3000
const HIT_SETTLE_TICKS: int = 5
const KO_TICKS: int = 240
const KO_WITHIN_MS: int = 500
## C acaba a esta hora (ms tras el golpe) en todos los procesos: despues del KO, la reaparicion y su
## invencibilidad (eventos seguidos del host), para que todos midan con los mismos eventos.
const C_END_AFTER_MS: int = 3000
const MIN_DAMAGE_TENTHS: int = 250
const MAX_DAMAGE_TENTHS: int = 300

var _boss: MechBoss = null
var _kos: int = 0


func max_ticks() -> int:
	return 7200


func get_level_id() -> int:
	return FIRST_LEVEL + clampi(seed_value, 1, 4) - 1


func setup() -> void:
	super.setup()
	MatchState.player_ko.connect(_on_player_ko)


func run_plan() -> void:
	_boss = get_trap(TRAP_BOSS) as MechBoss
	if _boss == null:
		await abort("el nivel no tiene guardian")
	var spec: MechGuardian = _boss.spec.duplicate() as MechGuardian
	spec.stage_ms = STAGE_MS
	_boss.spec = spec
	metrics["boss"] = HazardAnchor.get_name_of(_boss.kind)
	metrics["stage_starts_ms"] = [_boss.get_stage_start(1), _boss.get_stage_start(2)]
	place(rival_id, Vector2(SAFE_X * side, STAND_Y))
	place(user_id, Vector2(-SAFE_X * side, STAND_Y))
	if role == "local":
		await _step_b()
	await _step_c()
	if role == "local":
		await _step_d()


## B: el ataque nuevo en la fase 2 castiga como el de siempre.
func _step_b() -> void:
	var target: Vector3 = _find_target(_boss.get_stage_start(1), true, 1)
	await _hit_at(target, "B")
	var tenths: int = tenths_of(user_id)
	metrics["b_tenths"] = tenths
	_expect_damage(tenths, "B: el ataque nuevo en la fase 2")
	var out: bool = await _knocked_out()
	expect(not out, "B: el ataque nuevo en la fase 2 lo saco del nivel")


## C: el ataque nuevo en la fase 3 mata, aunque lleve el escudo levantado.
func _step_c() -> void:
	var from_ms: int = maxi(_boss.get_stage_start(2), now_ms() + SEARCH_FROM_MS)
	var target: Vector3 = _find_target(from_ms, true, 2)
	if target.z < 0.0:
		await abort("C: el guardian no hace su ataque nuevo en la fase 3")
	metrics["c_target"] = [roundi(target.x), roundi(target.z)]
	await until_ms(roundi(target.z) - LEAD_MS)
	await _lag_behind()
	set_held(user_id, BUTTON_BLOCK, true)
	var kos_before: int = trap_kos.size()
	await lethal_touch(user_id, Vector2(target.x, STAND_Y), "C (con escudo)")
	set_held(user_id, BUTTON_BLOCK, false)
	if trap_kos.size() > kos_before:
		var late: int = trap_ko_times_ms[trap_ko_times_ms.size() - 1] - roundi(target.z)
		metrics["c_ko_after_ms"] = late
		expect(
			late <= KO_WITHIN_MS,
			"C: el KO llego %d ms despues del ataque (max %d)" % [late, KO_WITHIN_MS],
		)
	await until_ms(roundi(target.z) + C_END_AFTER_MS)


## D: el ataque de siempre en la fase 3 sigue sin matar.
func _step_d() -> void:
	await wait_until(_user_vulnerable, WAIT_TICKS, "D: que se le pase la invencibilidad")
	place(user_id, Vector2(-SAFE_X * side, STAND_Y))
	await wait_until(_user_is_upright, WAIT_TICKS, "D: que se levante")
	var target: Vector3 = _find_target(now_ms() + SEARCH_FROM_MS, false, 2)
	await _hit_at(target, "D")
	var tenths: int = tenths_of(user_id)
	metrics["d_tenths"] = tenths
	_expect_damage(tenths, "D: el ataque de siempre en la fase 3")
	expect(trap_kos.size() == 1, "D: el ataque de siempre en la fase 3 mato")
	var out: bool = await _knocked_out()
	expect(not out, "D: el ataque de siempre en la fase 3 lo saco del nivel")


## (Corrutina) Pone a quien toca (al 0 %) donde va a pegar el ataque de `target` y espera el golpe;
## despues marea al guardian MUTE_MS.
func _hit_at(target: Vector3, step_name: String) -> void:
	if target.z < 0.0:
		await abort("%s: el guardian no hace ese ataque" % step_name)
	metrics["%s_target" % step_name.to_lower()] = [roundi(target.x), roundi(target.z)]
	await until_ms(roundi(target.z) - LEAD_MS)
	MatchState.host_set_percent(user_id, 0.0)
	place(user_id, Vector2(target.x, STAND_Y))
	var hits: int = get_trap_hits()
	await wait_trap_hits(hits + 1, "%s: el golpe del guardian" % step_name)
	_boss.apply_state(0, 0, NetManager.now_ms() + MUTE_MS, user_id)
	await wait(HIT_SETTLE_TICKS)


func _expect_damage(tenths: int, what: String) -> void:
	expect(
		tenths >= MIN_DAMAGE_TENTHS and tenths <= MAX_DAMAGE_TENTHS,
		"%s deja %.1f %% (%d-%d)"
		% [what, tenths / TENTHS, MIN_DAMAGE_TENTHS / TENTHS, MAX_DAMAGE_TENTHS / TENTHS],
	)


## Donde (x) y cuando (z, ms de la ronda) pega por primera vez desde `from_ms`, en la fase `stage`, su
## ataque nuevo (`new_attack`) o el de siempre, a alguien de pie en el suelo de la zona y fuera del cuerpo
## del guardian; z = -1 si no lo hace en SEARCH_SPAN_MS.
func _find_target(from_ms: int, new_attack: bool, stage: int) -> Vector3:
	var body: Rect2 = _boss.get_body_rect_at(from_ms).grow(BODY_CLEARANCE)
	var zone: Rect2 = _boss.zone
	for at: int in range(from_ms, from_ms + SEARCH_SPAN_MS, SEARCH_STEP_MS):
		if _boss.get_stage_at(at) != stage or _boss.is_new_attack_at(at) != new_attack:
			continue
		if not _boss.is_active_at(at):
			continue
		var x: float = zone.position.x + EDGE_MARGIN
		while x <= zone.end.x - EDGE_MARGIN:
			if (x < body.position.x or x > body.end.x) and _covers(x, at):
				return Vector3(x, 0.0, at)
			x += SEARCH_STEP_X
	return Vector3(0.0, 0.0, -1.0)


## Verdadero si a esa hora el ataque cubre todo el ancho de un cuerpo de pie en `x` a alguna de las
## alturas de PROBE_HEIGHTS.
func _covers(x: float, at: int) -> bool:
	for height: float in PROBE_HEIGHTS:
		var inside: bool = true
		for offset: float in [-BODY_HALF_WIDTH, 0.0, BODY_HALF_WIDTH]:
			inside = inside and _boss.get_attack_gap(Vector2(x + offset, height), at) <= 0.0
		if inside:
			return true
	return false


## (Corrutina) Verdadero si quien toca sale del nivel en los KO_TICKS siguientes.
func _knocked_out() -> bool:
	var before: int = _kos
	for index: int in KO_TICKS:
		if _kos > before:
			return true
		await stepped
	return _kos > before


func _user_vulnerable() -> bool:
	return get_invincible_left_ms(user_id) <= 0


func _user_is_upright() -> bool:
	var stickman: Stickman = get_stickman(user_id)
	return stickman != null and is_upright(stickman)


func _lag_behind() -> void:
	if not NetManager.is_host():
		await wait(CmdArgs.get_int("late", 0))


func _on_player_ko(ko: Protocol.KoEvent) -> void:
	if ko.victim_id == user_id:
		_kos += 1


func record() -> void:
	record_traps()
	expect(trap_kos.size() == 1, "KO por el ataque nuevo: %d (uno)" % trap_kos.size())
	expect(tenths_of(rival_id) == 0, "el rival recibio dano")
