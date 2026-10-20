extends TrapScenario
## Los guardianes del trono (tema Jefes, docs/LORE.md) por el camino de verdad, igual en local y en red (ver
## TrapScenario), en "La puerta del castillo" (160): el Portero (trampa 1) en el centro, con su zona de -480 a
## 480 y el suelo en y = 0. Golpea el suelo a los 2400 ms de cada vuelta de 4000 y sus dos ondas corren a ras
## de suelo hasta 480 px (llegan a 250 px a los ~360 ms y acaban a los ~790).
##
## Guion (ms de red desde el inicio de la ronda). Cada paso espera a algo que se ve, nunca lee en un instante
## fijo lo que cambia por red:
##   A  quien toca (--user) esta de pie en el camino de la onda: le da UNA vez (golpe de trampa del Portero).
##   B  quien toca, pegado al gigante y en los huecos entre ondas, le da cinco golpes fuertes: 47, 34, 21, 8 y
##      0 de aguante. El host lo marea hasta 3000 ms despues (la hora va en el PROP_STATE).
##   C  mareado, su siguiente onda no da a nadie (quien toca esta en su camino) y todos los procesos lo ven
##      mareado; pasada la hora, el host lo despierta entero (60) y todos lo ven.
## El rival no toca nada. Todos los procesos deben tener los mismos cambios de estado y el mismo golpe.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde a cada paso.

const LEVEL: int = 160
const TRAP_BOSS: int = 1
const BUTTON_ATTACK: StringName = &"attack"
const STRONG_HOLD_TICKS: int = 45
## Donde se pone quien toca: en el camino de la onda, pegado al gigante para pegarle, y fuera de la zona.
const WAVE_X: float = 250.0
const PUNCH_X: float = 113.0
const SAFE_X: float = 700.0
const RIVAL_X: float = -900.0
const A_MS: int = 600
## Los golpes fuertes, en los huecos entre ondas (las de los 2400 y 6400 ms acaban a los ~3190 y ~7190).
const B_FIRST_MS: int = 3400
const B_FIRST_STRIKES: Array[int] = [3600, 4300, 5000]
const B_AWAY_MS: int = 5500
const B_SECOND_MS: int = 7300
const B_SECOND_STRIKES: Array[int] = [7500, 8200]
const EXPECTED_TOUGHNESS: Array[int] = [47, 34, 21, 8, 0]
## C: la onda de los 10400 ms llega mareado; la de los 14400 ya no se espera.
const C_MS: int = 8800
const C_SLAM_MS: int = 10400
const C_AFTER_SLAM_MS: int = 11000
const END_MS: int = 13400
const SHOT_VIEW: Rect2 = Rect2(-700.0, -560.0, 1400.0, 640.0)

var _props: PropAuthority = null
var _boss: MechBoss = null
var _hits_before_c: int = 0


func max_ticks() -> int:
	return 2600


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_props = traps.get_props()


## Captura: el Portero con los brazos arriba, a punto de pegar.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	place(user_id, Vector2(SAFE_X * side, STAND_Y))
	place(rival_id, Vector2(RIVAL_X * side, STAND_Y))
	await until_ms(2200)
	await wait(30)


func run_plan() -> void:
	_boss = _props.get_prop(TRAP_BOSS) as MechBoss
	if _boss == null:
		await abort("el nivel no tiene al Portero")
	place(rival_id, Vector2(RIVAL_X * side, STAND_Y))
	place(user_id, Vector2(SAFE_X * side, STAND_Y))
	await _step_a()
	await _step_b()
	await _step_c()


## A: de pie en el camino de la onda, le da una vez.
func _step_a() -> void:
	await until_ms(A_MS)
	await _lag_behind()
	place(user_id, Vector2(WAVE_X * side, STAND_Y))
	await wait_until(_has_trap_hits.bind(1), WAIT_TICKS * 3, "A: que la onda de")


## B: cinco golpes fuertes, en dos tandas entre ondas, lo dejan sin aguante.
func _step_b() -> void:
	await until_ms(B_FIRST_MS)
	await _lag_behind()
	_ready_to_punch()
	for strike_ms: int in B_FIRST_STRIKES:
		await until_ms(strike_ms)
		await press(user_id, BUTTON_ATTACK, STRONG_HOLD_TICKS)
	await wait_until(_toughness_is.bind(21), WAIT_TICKS, "B: los tres primeros golpes")
	await until_ms(B_AWAY_MS)
	place(user_id, Vector2(SAFE_X * side, STAND_Y))
	await until_ms(B_SECOND_MS)
	await _lag_behind()
	_ready_to_punch()
	for strike_ms: int in B_SECOND_STRIKES:
		await until_ms(strike_ms)
		await press(user_id, BUTTON_ATTACK, STRONG_HOLD_TICKS)
	await wait_until(_toughness_is.bind(0), WAIT_TICKS, "B: que se quede sin aguante")
	metrics["b_wake_ms"] = _boss.get_wake_ms() - MatchState.start_time_ms


## C: mareado no da; al pasar la hora vuelve entero.
func _step_c() -> void:
	await until_ms(C_MS)
	await _lag_behind()
	place(user_id, Vector2(WAVE_X * side, STAND_Y))
	_hits_before_c = traps.hit_log.size()
	await until_ms(C_SLAM_MS + 300)
	expect(_boss.is_stunned_at(Trap.get_elapsed_ms()), "C: no esta mareado al llegar su onda")
	expect(not _boss.is_active_at(Trap.get_elapsed_ms()), "C: mareado sigue atacando")
	await until_ms(C_AFTER_SLAM_MS)
	expect(traps.hit_log.size() == _hits_before_c, "C: la onda de un Portero mareado dio")
	place(user_id, Vector2(SAFE_X * side, STAND_Y))
	await wait_until(
		_toughness_is.bind(_boss.get_max_toughness(0)),
		WAIT_TICKS * 4,
		"C: que despierte",
	)
	metrics["c_woke_ms"] = Trap.get_elapsed_ms()
	expect(not _boss.is_stunned_at(Trap.get_elapsed_ms()), "C: entero y aun mareado")
	await until_ms(END_MS)


func _ready_to_punch() -> void:
	place(user_id, Vector2(PUNCH_X * side, STAND_Y))
	set_aim(user_id, Vector2(-side, -0.3).normalized())


func _has_trap_hits(count: int) -> bool:
	return traps.hit_log.size() >= count


func _toughness_is(value: int) -> bool:
	return _boss.get_toughness(0) == value


func _lag_behind() -> void:
	if not NetManager.is_host():
		await wait(CmdArgs.get_int("late", 0))

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	metrics["prop_log"] = " ".join(_props.state_log)
	metrics["props"] = _props.describe()
	var boss_log: PackedStringArray = PackedStringArray()
	for entry: String in _props.state_log:
		if entry.begins_with("%d:0:" % TRAP_BOSS):
			boss_log.append(entry.get_slice("@", 0))
	metrics["boss_log"] = " ".join(boss_log)
	var wanted: PackedStringArray = PackedStringArray()
	for value: int in EXPECTED_TOUGHNESS:
		wanted.append("%d:0:%d:%d" % [TRAP_BOSS, value, user_id])
	wanted.append("%d:0:%d:-1" % [TRAP_BOSS, MechGuardian.new().toughness])
	expect(
		boss_log == wanted,
		"B/C: el Portero paso por %s (%s)" % [" ".join(boss_log), " ".join(wanted)],
	)
	expect(traps.hit_log.size() == 1, "A/C: golpes de trampa: %d (uno)" % traps.hit_log.size())
	expect(tenths_of(rival_id) == 0, "el rival recibio dano")
	expect(tenths_of(user_id) > 0, "A: la onda no le hizo dano")
	if NetManager.is_host():
		metrics["prop_discards"] = _props.describe_discards()
		metrics["prop_strikes_accepted"] = _props.strikes_accepted
		expect(
			_props.describe_discards() == "",
			"el host descarto '%s'" % _props.describe_discards(),
		)
