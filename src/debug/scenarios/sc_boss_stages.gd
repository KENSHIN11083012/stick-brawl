extends TrapScenario
## Fases y castigo de los guardianes del trono (sub-fase P8a, ADR-010c) por el camino de verdad, en local y
## en el mapa de cada uno: semilla 1 el Portero (160), 2 la Armadura (161), 3 el Bufon (162) y 4 el Trono
## (163). Todos tienen su zona de -480 a 480 y el suelo en y = 0.
##
## Para no esperar 80 s, el guion le pone a su guardian fases de STAGE_MS (solo en este proceso: en red
## todos tendrian que tener los mismos datos, por eso este escenario es solo local).
##
## Guion (cada golpe, con quien toca puesto LEAD_MS antes donde va a pegar el siguiente ataque del
## guardian; tras cada golpe el guion marea al guardian MUTE_MS para que nada mas le de mientras vuela):
##   A  llega a la fase 3: ha destellado y rugido dos veces.
##   B  al 0 %: le da entre MIN_DAMAGE y MAX_DAMAGE y no sale del nivel.
##   C  al 30 %: le da y no sale del nivel en KO_TICKS.
##   D  al 90 %: le da y sale del nivel en menos de KO_TICKS, y el arbitro cuenta el KO en menos de
##      KO_COUNTED_TICKS.
## "Sale del nivel": el arbitro ya conto el KO, o su centro esta mas alla del borde del suelo (FLOOR_HALF_WIDTH,
## sin nada debajo: cae a la zona de muerte) o por encima de la zona de muerte. Quien sale de lado cae ~700 px
## antes de que se cuente el KO; por eso se cuenta aparte, con mas tiempo.

const FIRST_LEVEL: int = 160
const TRAP_BOSS: int = 1
const STAGE_MS: int = 3000
## Lo que se adelanta quien toca al ataque, y desde cuando se busca el ataque siguiente (ms).
const LEAD_MS: int = 300
const SEARCH_FROM_MS: int = 500
const SEARCH_SPAN_MS: int = 9000
const SEARCH_STEP_MS: int = 10
const SEARCH_STEP_X: float = 20.0
## Alturas (y del mundo) a las que se busca donde pega el ataque: pies, cadera, pecho y cabeza.
const PROBE_HEIGHTS: Array[float] = [-20.0, -56.0, -90.0, -120.0]
## Lo que se aparta la busqueda del cuerpo del guardian (px) y de los bordes de su zona.
const BODY_CLEARANCE: float = 20.0
const EDGE_MARGIN: float = 40.0
const BODY_HALF_WIDTH: float = 30.0
const SAFE_X: float = 780.0
const MUTE_MS: int = 3000
const HIT_SETTLE_TICKS: int = 5
const KO_TICKS: int = 240
const KO_COUNTED_TICKS: int = 600
## Mitad del ancho del suelo de los cuatro mapas de Jefes (de -1040 a 1040).
const FLOOR_HALF_WIDTH: float = 1040.0
const MIN_DAMAGE_TENTHS: int = 250
const MAX_DAMAGE_TENTHS: int = 300
const MID_PERCENT: float = 30.0
const HIGH_PERCENT: float = 90.0
const SHOT_VIEW: Rect2 = Rect2(-700.0, -560.0, 1400.0, 640.0)

var _boss: MechBoss = null
var _kos: int = 0
## Lo mas lejos que llego quien toca tras cada golpe: "x mas lejos del centro, y mas alta".
var _flights: PackedStringArray = PackedStringArray()


func max_ticks() -> int:
	return 6000


func get_level_id() -> int:
	return FIRST_LEVEL + clampi(seed_value, 1, 4) - 1


func setup() -> void:
	super.setup()
	MatchState.player_ko.connect(_on_player_ko)


## Captura: el guardian en la fase 3, avisando de su ataque (las marcas rojas).
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	if not _take_boss():
		return
	place(user_id, Vector2(-SAFE_X * side, STAND_Y))
	place(rival_id, Vector2(SAFE_X * side, STAND_Y))
	await until_ms(_boss.get_stage_start(2) + MechBoss.STAGE_FLASH_MS)
	while not _boss.is_warning_at(now_ms()) or _boss.get_warning_at(now_ms()) < 0.6:
		await stepped
	await wait(2)


func run_plan() -> void:
	if role != "local":
		await abort("boss_stages es solo local (cambia los datos del guardian en este proceso)")
	if not _take_boss():
		await abort("el nivel no tiene guardian")
	metrics["boss"] = HazardAnchor.get_name_of(_boss.kind)
	place(rival_id, Vector2(SAFE_X * side, STAND_Y))
	place(user_id, Vector2(-SAFE_X * side, STAND_Y))
	await _step_a()
	await _hit_at(0.0, "B")
	var after_b: int = tenths_of(user_id)
	metrics["b_tenths"] = after_b
	expect(
		after_b >= MIN_DAMAGE_TENTHS and after_b <= MAX_DAMAGE_TENTHS,
		"B: al 0 %% le dejo en %.1f %% (%d-%d)"
		% [after_b / TENTHS, MIN_DAMAGE_TENTHS / TENTHS, MAX_DAMAGE_TENTHS / TENTHS],
	)
	var out_b: bool = await _knocked_out()
	expect(not out_b, "B: al 0 % salio del nivel")
	await _hit_at(MID_PERCENT, "C")
	metrics["c_tenths"] = tenths_of(user_id)
	var out_c: bool = await _knocked_out()
	expect(not out_c, "C: al 30 % salio del nivel")
	await _hit_at(HIGH_PERCENT, "D")
	metrics["d_tenths"] = tenths_of(user_id)
	var kos_before_d: int = _kos
	var out: bool = await _knocked_out()
	expect(out, "D: al 90 %% no salio del nivel en %d ticks" % KO_TICKS)
	var waited: int = KO_TICKS
	while _kos == kos_before_d and waited < KO_COUNTED_TICKS:
		await stepped
		waited += 1
	metrics["d_ko_ticks"] = waited
	expect(_kos > kos_before_d, "D: el arbitro no conto el KO en %d ticks" % KO_COUNTED_TICKS)
	if _kos > kos_before_d:
		await wait_real_respawn(user_id)


## Toma al guardian del nivel y le pone fases cortas. Falso si el nivel no tiene.
func _take_boss() -> bool:
	_boss = get_trap(TRAP_BOSS) as MechBoss
	if _boss == null:
		return false
	var spec: MechGuardian = _boss.spec.duplicate() as MechGuardian
	spec.stage_ms = STAGE_MS
	_boss.spec = spec
	return true


## A: llega a la fase 3, con su destello y sus dos rugidos.
func _step_a() -> void:
	var second: int = _boss.get_stage_start(1)
	var third: int = _boss.get_stage_start(2)
	metrics["stage_starts_ms"] = [second, third]
	await until_ms(second)
	expect(_boss.get_stage_flash_at(now_ms()) > 0.5, "A: no destello al pasar a la fase 2")
	await until_ms(third + MechBoss.STAGE_FLASH_MS)
	expect(_boss.get_stage_at(now_ms()) == 2, "A: no llego a la fase 3")
	expect_sound_at_least(SfxTraps.BOSS_ROAR, 2, "A: rugidos al cambiar de fase")


## (Corrutina) Pone a quien toca al `percent` donde va a pegar el siguiente ataque, espera el golpe y
## marea al guardian para que nada mas le de mientras vuela.
func _hit_at(percent: float, step_name: String) -> void:
	# De pie, como al llegar: tumbado, la espada de la Armadura le pasa por encima.
	place(user_id, Vector2(-SAFE_X * side, STAND_Y))
	await wait_until(_user_is_upright, WAIT_TICKS, "%s: que se levante" % step_name)
	var target: Vector3 = _find_target(now_ms() + SEARCH_FROM_MS)
	if target.z < 0.0:
		await abort("%s: el guardian no ataca en %d ms" % [step_name, SEARCH_SPAN_MS])
	metrics["%s_target" % step_name.to_lower()] = [roundi(target.x), roundi(target.z)]
	await until_ms(roundi(target.z) - LEAD_MS)
	MatchState.host_set_percent(user_id, percent)
	place(user_id, Vector2(target.x, STAND_Y))
	var hits: int = get_trap_hits()
	await wait_trap_hits(hits + 1, "%s: el golpe del guardian" % step_name)
	var wake_ms: int = NetManager.now_ms() + MUTE_MS
	_boss.apply_state(0, 0, wake_ms, user_id)
	# Lo que le dejo el golpe, ya aplicado.
	await wait(HIT_SETTLE_TICKS)


## Donde (x) y cuando (z, ms de la ronda) pega el primer ataque a partir de `from_ms` a alguien de pie
## en el suelo de la zona, fuera del cuerpo del guardian; z = -1 si no ataca en SEARCH_SPAN_MS.
func _find_target(from_ms: int) -> Vector3:
	var body: Rect2 = _boss.get_body_rect_at(from_ms).grow(BODY_CLEARANCE)
	var zone: Rect2 = _boss.zone
	for at: int in range(from_ms, from_ms + SEARCH_SPAN_MS, SEARCH_STEP_MS):
		# Se mide el ataque de siempre: el nuevo (P8b, vueltas impares desde la fase 2) lo mide
		# boss_attacks, y en la fase 3 mata.
		if not _boss.is_active_at(at) or _boss.is_new_attack_at(at):
			continue
		var x: float = zone.position.x + EDGE_MARGIN
		while x <= zone.end.x - EDGE_MARGIN:
			if x < body.position.x or x > body.end.x:
				if _covers(x, at):
					return Vector3(x, 0.0, at)
			x += SEARCH_STEP_X
	return Vector3(0.0, 0.0, -1.0)


## Verdadero si a esa hora el ataque cubre todo el ancho de un cuerpo de pie en `x` (BODY_HALF_WIDTH a cada
## lado) a alguna de las alturas de PROBE_HEIGHTS: rozarlo por el borde no basta (los segmentos no estan
## todos en la vertical de la cadera).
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
	var top: float = main_node.get_referee().get_blast_rect().position.y
	var reach: Vector2 = Vector2.ZERO
	var out: bool = false
	for index: int in KO_TICKS:
		out = _kos > before
		if out:
			break
		var center: Vector2 = get_center(user_id)
		reach = Vector2(maxf(reach.x, absf(center.x)), minf(reach.y, center.y))
		out = absf(center.x) > FLOOR_HALF_WIDTH or center.y < top
		if out:
			break
		await stepped
	_flights.append("%d,%d" % [roundi(reach.x), roundi(reach.y)])
	return out


func _user_is_upright() -> bool:
	var stickman: Stickman = get_stickman(user_id)
	return stickman != null and is_upright(stickman)


func _on_player_ko(ko: Protocol.KoEvent) -> void:
	if ko.victim_id == user_id:
		_kos += 1


func record() -> void:
	record_traps()
	metrics["kos"] = _kos
	metrics["flights"] = " ".join(_flights)
	var blast: Rect2 = main_node.get_referee().get_blast_rect()
	metrics["blast_rect"] = [blast.position.x, blast.position.y, blast.end.x, blast.end.y]
	expect(tenths_of(rival_id) == 0, "el rival recibio dano")
	expect(traps.hit_log.size() == 3, "golpes del guardian: %d (tres)" % traps.hit_log.size())
