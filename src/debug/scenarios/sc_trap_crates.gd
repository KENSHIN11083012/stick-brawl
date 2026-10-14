extends TrapScenario
## Las cajas rompibles del nivel 1 ("Clasico"), por el camino de verdad, igual en local y en red
## (ver TrapScenario). Son tres cajas de 64 px: la 1 sobre la plataforma de arriba y la 2 y la 3 en
## el suelo, a 40 px de cada borde (de x = 536 a 600 la de la derecha). Se usa la del lado `side`.
## Aqui "la victima" es quien pega (--user) y el otro jugador solo mira.
##
## Guion (ms de red desde el inicio de la ronda):
##   0  corre contra la caja: es solida, no la atraviesa.
##   M  un jab desde lejos (116 px): no la toca, no sale ningun aviso.
##   A  cuatro jabs junto a ella: 15, 10, 5 y 0 de aguante, anunciado por el host a todos; rota.
##      Tras el primero, dos avisos falsos: el mismo ataque otra vez y otro antes de su cooldown.
##   B  corre hacia donde estaba: ya no hay caja, pasa.
##   C  avisos falsos: caja rota, trampa que no existe, ataque que no existe, jugador de otro y
##      desde lejos.
## Nadie recibe dano: las cajas no hacen dano. Las otras dos cajas acaban enteras.

const LEVEL: int = LevelLoader.LEVEL_01
const CRATE_TOP: int = 1
const CRATE_LEFT: int = 2
const CRATE_RIGHT: int = 3
const CRATE_NEAR_EDGE: float = 536.0
const CRATE_CENTER_X: float = 568.0
const FLOOR_EDGE: float = 640.0
const RUN_FROM_X: float = 440.0
const PUNCH_X: float = 490.0
const MISS_X: float = 420.0
const RIVAL_X: float = -300.0
const BUTTON_ATTACK: StringName = &"attack"
const SETUP_MS: int = 1000
const RUN_MS: int = 1300
const RUN_TICKS: int = 150
const MISS_MS: int = 3000
const A_MS: int = 4200
const JABS: int = 4
const JAB_SPACING_TICKS: int = 70
const B_MS: int = 7600
const B_TICKS: int = 200
const C_MS: int = 9800
const END_MS: int = 10800
const EXPECTED_TOUGHNESS: Array[int] = [15, 10, 5, 0]
## Hasta donde llega la cadera de quien corre contra la caja (px del borde de la caja; negativo =
## no llega a el), y lo que tiene que pasar de su centro cuando ya esta rota.
const MAX_INTO_CRATE: float = 6.0
const MIN_RUN_ADVANCE: float = 40.0
const SHOT_VIEW: Rect2 = Rect2(-640.0, -470.0, 1280.0, 720.0)

var _crate_id: int = CRATE_RIGHT
var _crates: CrateAuthority = null
var _stats: Dictionary = { }
var _watching: bool = false
var _farthest: float = -INF
var _forged: int = 0


func max_ticks() -> int:
	return 2700


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_crates = traps.get_crates()
	_crate_id = CRATE_RIGHT if side > 0 else CRATE_LEFT


## Captura: la caja ya agrietada por dos jabs, con quien pega al lado.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	await wait(60)
	place(rival_id, Vector2(RIVAL_X * side, STAND_Y))
	place(user_id, Vector2(PUNCH_X * side, STAND_Y))
	set_aim(user_id, Vector2(side, 0.0))
	await wait_tick(SHOT_ACTION_TICK - 150)
	for jab: int in 3:
		await press(user_id, BUTTON_ATTACK)
		await wait(JAB_SPACING_TICKS)
	await wait(120)


func on_tick() -> void:
	if not _watching:
		return
	var puncher: Stickman = get_stickman(user_id)
	if puncher != null:
		_farthest = maxf(_farthest, puncher.get_center().x * side)


func run_plan() -> void:
	var crate: TrapCrate = _crates.get_crate(_crate_id)
	if crate == null:
		await abort("el nivel no tiene la caja %d" % _crate_id)
	metrics["trap_zone"] = crate.zone
	await until_ms(SETUP_MS)
	place(rival_id, Vector2(RIVAL_X * side, STAND_Y))
	place(user_id, Vector2(RUN_FROM_X * side, STAND_Y))
	# 0: correr contra la caja.
	await until_ms(RUN_MS)
	_farthest = -INF
	_watching = true
	_set_move(float(side))
	await wait(RUN_TICKS)
	_set_move(0.0)
	_watching = false
	if owns(user_id):
		_stat("run_into_px", snappedf(_farthest - CRATE_NEAR_EDGE, 0.1))
	# M: un jab que no llega.
	await until_ms(MISS_MS)
	place(user_id, Vector2(MISS_X * side, STAND_Y))
	set_aim(user_id, Vector2(side, 0.0))
	await wait(40)
	await press(user_id, BUTTON_ATTACK)
	await wait(JAB_SPACING_TICKS)
	expect(_crates.strikes_sent == 0, "un jab desde lejos: %d avisos" % _crates.strikes_sent)
	expect(_crates.state_log.size() == 0, "un jab desde lejos cambio la caja")
	# A: cuatro jabs junto a ella.
	place(user_id, Vector2(PUNCH_X * side, STAND_Y))
	await until_ms(A_MS)
	for jab: int in JABS:
		await press(user_id, BUTTON_ATTACK)
		await _wait_states(jab + 1)
		if jab == 0:
			_forge_repeats()
		await wait(JAB_SPACING_TICKS)
	_stat("a_states", _crates.state_log.size())
	_stat("a_broken", crate.is_broken())
	_stat("a_solid", crate.is_solid())
	# B: ya no esta.
	await until_ms(B_MS)
	await _run_past()
	# C: avisos falsos.
	await until_ms(C_MS)
	_forge(user_id, _crate_id, ContentDB.ATTACK_JAB, 10)
	_forge(user_id, 99, ContentDB.ATTACK_JAB, 11)
	_forge(user_id, CRATE_TOP, 77, 12)
	_forge(rival_id, CRATE_TOP, ContentDB.ATTACK_JAB, 13)
	_forge(user_id, CRATE_TOP, ContentDB.ATTACK_JAB, 14)
	await until_ms(END_MS)


## (Corrutina) Espera a que hayan llegado `count` cambios de estado de las cajas.
func _wait_states(count: int) -> void:
	var waited: int = 0
	while _crates.state_log.size() < count and waited < HIT_WAIT_TICKS:
		await stepped
		waited += 1
	expect(
		_crates.state_log.size() >= count,
		"jab %d: llegaron %d cambios de la caja" % [count, _crates.state_log.size()],
	)


## Tras el primer jab aceptado: el mismo ataque otra vez (repetido) y el siguiente, antes de que
## pase su cooldown.
func _forge_repeats() -> void:
	_forge(user_id, _crate_id, ContentDB.ATTACK_JAB, 0)
	_forge(user_id, _crate_id, ContentDB.ATTACK_JAB, 1)


## Envia un aviso de golpe a una caja sin pasar por la deteccion. Lo envia solo el proceso que
## maneja al que pega (asi sale una sola vez en red). `seq_offset`: cuanto se suma al numero de su
## ultimo ataque.
func _forge(player_id: int, trap_id: int, attack_id: int, seq_offset: int) -> void:
	var puncher: Stickman = get_stickman(user_id)
	if puncher == null:
		return
	var strike: CrateAuthority.Strike = CrateAuthority.Strike.new()
	strike.valid = true
	strike.player_id = player_id
	strike.life_id = spawner.get_life_id(player_id)
	strike.trap_id = trap_id
	strike.attack_id = attack_id
	strike.attack_seq = puncher.get_attack_seq() + seq_offset
	_crates.send_strike(strike)
	_forged += 1


## (Corrutina) Quien pega corre hacia donde estaba la caja y se para al pasar su centro; los demas
## esperan lo mismo.
func _run_past() -> void:
	for index: int in B_TICKS:
		var puncher: Stickman = get_stickman(user_id)
		if puncher != null:
			var x: float = puncher.get_center().x * side
			_set_move(float(side) if x < CRATE_CENTER_X + 8.0 else 0.0)
		await stepped
	_set_move(0.0)
	var puncher: Stickman = get_stickman(user_id)
	if puncher != null:
		_stat("b_end_x", snappedf(puncher.get_center().x * side, 0.1))
		_stat("b_grounded", puncher.is_grounded())


func _set_move(direction: float) -> void:
	if inputs.has(user_id):
		inputs[user_id].move = Vector2(direction, 0.0)


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	metrics["crate_log"] = " ".join(_crates.state_log)
	metrics["crates"] = _crates.describe()
	expect(
		traps.get_traps().size() == 3,
		"el nivel 1 tiene %d trampas (3)" % traps.get_traps().size(),
	)
	var wanted_log: PackedStringArray = PackedStringArray()
	for toughness: int in EXPECTED_TOUGHNESS:
		wanted_log.append("%d:%d:%d" % [_crate_id, toughness, user_id])
	expect(
		_crates.state_log == wanted_log,
		"cambios de las cajas: '%s' (se esperaba '%s')"
		% [" ".join(_crates.state_log), " ".join(wanted_log)],
	)
	# Cada cambio de una caja suena una vez: un golpe de madera mientras aguanta y la rotura al romperse.
	var breaks: int = 0
	for entry: String in _crates.state_log:
		if int(entry.get_slice(":", 1)) <= 0:
			breaks += 1
	var sfx: SfxPlayer = get_sfx()
	expect(
		sfx != null and sfx.get_request_count(SfxTraps.CRATE_BREAK) == breaks
		and sfx.get_request_count(SfxTraps.CRATE_HIT) == _crates.state_log.size() - breaks,
		"sonidos de caja: %d golpes y %d roturas para '%s'"
		% [
			sfx.get_request_count(SfxTraps.CRATE_HIT) if sfx != null else -1,
			sfx.get_request_count(SfxTraps.CRATE_BREAK) if sfx != null else -1,
			" ".join(_crates.state_log),
		],
	)
	var wanted_crates: String = "1:20 2:20 3:0" if _crate_id == CRATE_RIGHT else "1:20 2:0 3:20"
	expect(_crates.describe() == wanted_crates, "las cajas acaban '%s'" % _crates.describe())
	var crate: TrapCrate = _crates.get_crate(_crate_id)
	expect(
		crate != null and crate.is_broken() and not crate.is_solid(),
		"la caja golpeada no acabo rota y sin cuerpo",
	)
	# Las cajas no hacen dano: ni golpes ni %.
	expect(commit_log.size() == 0, "golpes confirmados: %s" % " ".join(commit_log))
	expect(get_trap_hits() == 0 and traps.touches_sent == 0, "las cajas dieron golpes de trampa")
	for player_id: int in [user_id, rival_id]:
		expect(tenths_of(player_id) == 0, "el jugador %d acabo con dano" % player_id)
	if owns(user_id):
		_record_puncher()
	if NetManager.is_host():
		metrics["crate_discards"] = _crates.describe_discards()
		metrics["strikes_accepted"] = _crates.strikes_accepted
		var wanted: String = "UNKNOWN_ATTACK:1 UNKNOWN_TRAP:1 BROKEN:1 DUPLICATE:1 COOLDOWN:1 DISTANCE:2"
		if role != "local":
			wanted = (
				"NOT_OWNER:1 UNKNOWN_ATTACK:1 UNKNOWN_TRAP:1 BROKEN:1 DUPLICATE:1 COOLDOWN:1"
				+ " DISTANCE:1"
			)
		expect(
			_crates.describe_discards() == wanted,
			"el host descarto '%s' (%s)" % [_crates.describe_discards(), wanted],
		)
		expect(_crates.strikes_accepted == JABS, "avisos aceptados: %d" % _crates.strikes_accepted)
		expect(traps.describe_discards() == "", "avisos de trampa descartados")


## El proceso que maneja al que pega: la caja lo paro, sus avisos y por donde paso despues.
func _record_puncher() -> void:
	metrics["strikes_sent"] = _crates.strikes_sent
	expect(
		_crates.strikes_sent == JABS + _forged and _forged == 7,
		"avisos: %d (%d de verdad y %d falsos)" % [_crates.strikes_sent, JABS, _forged],
	)
	var into: float = _stats.get("run_into_px", 999.0)
	expect(
		into <= MAX_INTO_CRATE and into >= -MIN_RUN_ADVANCE,
		"corriendo contra la caja, la cadera llego a %.1f px de su borde" % into,
	)
	var solid: bool = _stats.get("a_solid", true)
	var broken: bool = _stats.get("a_broken", false)
	expect(broken and not solid, "tras cuatro jabs: rota %s, solida %s" % [broken, solid])
	var end_x: float = _stats.get("b_end_x", 0.0)
	var grounded: bool = _stats.get("b_grounded", false)
	expect(
		end_x >= CRATE_CENTER_X and end_x < FLOOR_EDGE and grounded,
		"con la caja rota acaba en x = %.1f (en el suelo: %s)" % [end_x, grounded],
	)
