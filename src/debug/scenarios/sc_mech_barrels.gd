extends TrapScenario
## Barriles explosivos (MechBarrel + PropAuthority), por el camino de verdad, igual en local y en red
## (ver TrapScenario), en el nivel de prueba de la segunda tanda (201). Barriles de 48 x 64 sobre el
## suelo: la trampa 6 en x = 700 (A), la 7 en x = 1300 (B), la 8 en x = 1420 (C, a 96 px de B) y la 9
## en x = 1700 (D, a 256 px de C: fuera del radio de 170).
##
## Guion (ms de red desde el inicio de la ronda). Cada paso espera a algo que se ve (la explosion en
## este proceso, el golpe confirmado), nunca lee en un instante fijo lo que cambia por red:
##   A  quien pega (--user) da un jab a A y se va; el otro (el rival) se queda pegado al barril. A
##      parpadea y explota 1.2 s despues: el rival recibe el dano entero del centro (25.0 %) a nombre
##      de quien encendio el barril; quien pego, lejos, nada.
##   B  quien pega coge una pistola y dispara a B: B se enciende y explota 1.2 s despues; C, a 96 px,
##      se enciende con la explosion y explota 250 ms mas tarde (en cadena); D, mas lejos, sigue
##      entero. Nadie esta cerca: nadie recibe dano.
## Todos los procesos deben tener los mismos cambios de estado, las mismas explosiones a la misma
## hora de red y los mismos golpes con el mismo %.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde a cada paso.

const LEVEL: int = LevelLoader.LEVEL_MECH2
const TRAP_A: int = 6
const TRAP_B: int = 7
const TRAP_C: int = 8
const TRAP_D: int = 9
const PISTOL_KIND: int = 1
const BUTTON_ATTACK: StringName = &"attack"
const A_X: float = 700.0
const B_CENTER: Vector2 = Vector2(1300.0, -32.0)
const BARREL_HALF: float = 24.0
const PUNCH_GAP: float = 38.0
## El rival, pegado al barril A: su cadera a 46.6 px del centro (dentro del radio de dano entero).
const VICTIM_X: float = 740.0
const PARK_X: float = 300.0
const SHOOT_X: float = 900.0
const DROP_Y: float = -200.0
const A_MS: int = 1000
const A_STRIKE_MS: int = 1600
const B_MS: int = 6000
const B_SHOOT_MS: int = 7500
const END_WAIT_TICKS: int = 600
const CENTER_TENTHS: int = 250
const FUSE_MS: int = 1200
const CHAIN_MS: int = 250
## Lo que puede tardar el host en encender el barril desde que se aprieta el boton (ms): el golpe sale
## unos ticks despues y, en red, viaja hasta el host.
const MAX_LIGHT_DELAY_MS: int = 400
const SHOT_VIEW: Rect2 = Rect2(400.0, -500.0, 1500.0, 640.0)

var _props: PropAuthority = null
var _weapons: WeaponAuthority = null
var _stats: Dictionary = { }


func max_ticks() -> int:
	return 2400


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_props = traps.get_props()
	_weapons = main_node.get_node("WeaponAuthority") as WeaponAuthority


## Captura: B explotando y C parpadeando al lado.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	await wait(60)
	place(user_id, Vector2(B_CENTER.x - BARREL_HALF - PUNCH_GAP, STAND_Y))
	place(rival_id, Vector2(PARK_X, STAND_Y))
	set_aim(user_id, Vector2(1.0, 0.0))
	await wait_tick(SHOT_ACTION_TICK - 180)
	await press(user_id, BUTTON_ATTACK)
	await wait(20)
	place(user_id, Vector2(SHOOT_X, STAND_Y))
	await wait(200)


func run_plan() -> void:
	if _props.get_props().size() < 4 or not (_props.get_prop(TRAP_D) is MechBarrel):
		await abort("el nivel no tiene los cuatro barriles")
	place(user_id, Vector2(PARK_X, STAND_Y))
	place(rival_id, Vector2(PARK_X - 200.0, STAND_Y))
	await _step_a()
	await _step_b()


## A: jab al barril A; el rival, pegado a el, recibe el dano del centro.
func _step_a() -> void:
	await until_ms(A_MS)
	await _lag_behind()
	place(user_id, Vector2(A_X - BARREL_HALF - PUNCH_GAP, STAND_Y))
	set_aim(user_id, Vector2(1.0, 0.0))
	var barrel: MechBarrel = _props.get_prop(TRAP_A) as MechBarrel
	await until_ms(A_STRIKE_MS)
	await press(user_id, BUTTON_ATTACK)
	# Quien pega se va en cuanto el barril se enciende; el rival se queda pegado hasta que explota.
	await wait_until(barrel.is_lit, WAIT_TICKS, "A: que se encienda el barril")
	var lit_at: int = now_ms()
	place(user_id, Vector2(PARK_X, STAND_Y))
	while not barrel.is_exploded():
		place(rival_id, Vector2(VICTIM_X, STAND_Y))
		await stepped
	var exploded_at: int = barrel.get_explode_ms() - start_ms
	_stat("a_explode_after_strike_ms", exploded_at - A_STRIKE_MS)
	_stat("a_seen_lit_to_explode_ms", exploded_at - lit_at)
	expect(
		exploded_at - A_STRIKE_MS >= FUSE_MS
		and exploded_at - A_STRIKE_MS <= FUSE_MS + MAX_LIGHT_DELAY_MS,
		"A: exploto %d ms despues del golpe" % (exploded_at - A_STRIKE_MS),
	)
	await wait_commits(1, "A: el golpe de la explosion")
	var tenths: int = tenths_at_commit(1)
	_stat("a_tenths", tenths)
	expect(
		tenths == CENTER_TENTHS,
		"A: el rival quedo con %d decimas (%d)" % [tenths, CENTER_TENTHS],
	)
	expect(
		commit_log[0].contains(":%d>%d:HIT:" % [user_id, rival_id]),
		"A: el golpe no es de quien encendio el barril: %s" % commit_log[0],
	)
	await wait(60)
	await respawn(rival_id, Vector2(PARK_X - 200.0, STAND_Y))


## B: una bala enciende B; C explota en cadena; D sigue entero.
func _step_b() -> void:
	await until_ms(B_MS)
	await _lag_behind()
	place(user_id, Vector2(SHOOT_X, STAND_Y))
	if NetManager.is_host():
		_weapons.host_spawn_weapon(PISTOL_KIND, Vector2(SHOOT_X, DROP_Y))
	await until_ms(B_SHOOT_MS)
	var barrel_b: MechBarrel = _props.get_prop(TRAP_B) as MechBarrel
	var barrel_c: MechBarrel = _props.get_prop(TRAP_C) as MechBarrel
	if owns(user_id):
		expect(
			_weapons.get_held_weapon_id(user_id) != WeaponMessages.NO_WEAPON,
			"B: quien dispara no cogio la pistola",
		)
		_aim_at(B_CENTER)
		await wait(2)
		await press(user_id, BUTTON_ATTACK)
	await wait_until(barrel_c.is_exploded, WAIT_TICKS, "B: que explote C")
	await wait(10)
	var b_ms: int = barrel_b.get_explode_ms() - start_ms
	var c_ms: int = barrel_c.get_explode_ms() - start_ms
	_stat("b_explode_after_shot_ms", b_ms - B_SHOOT_MS)
	_stat("b_chain_ms", c_ms - b_ms)
	expect(barrel_b.is_exploded(), "B: B no exploto")
	expect(
		c_ms - b_ms == CHAIN_MS,
		"B: C exploto %d ms despues de B (%d)" % [c_ms - b_ms, CHAIN_MS],
	)
	var barrel_d: MechBarrel = _props.get_prop(TRAP_D) as MechBarrel
	await wait(60)
	expect(not barrel_d.is_lit(), "B: D tambien se encendio")
	expect(commit_log.size() == 1, "B: hubo golpes: %s" % " ".join(commit_log))


## (Proceso del tirador) Apunta a `target` desde la boca del canon: unas vueltas bastan.
func _aim_at(target: Vector2) -> void:
	var direction: Vector2 = (target - get_center(user_id)).normalized()
	for pass_index: int in 12:
		var origin: Vector2 = _weapons.get_shot_origin(user_id, direction)
		if origin.is_finite():
			direction = (direction + (target - origin).normalized()).normalized()
	set_aim(user_id, direction)


func _lag_behind() -> void:
	if not NetManager.is_host():
		await wait(CmdArgs.get_int("late", 0))


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	metrics["prop_log"] = " ".join(_props.state_log)
	metrics["explosion_log"] = " ".join(_props.explosion_log)
	metrics["props"] = _props.describe()
	metrics["prop_strikes_sent"] = _props.strikes_sent
	expect(_props.explosion_log.size() == 3, "explosiones: %s" % " ".join(_props.explosion_log))
	if NetManager.is_host():
		metrics["prop_discards"] = _props.describe_discards()
		metrics["prop_strikes_accepted"] = _props.strikes_accepted
		metrics["barrel_blast_log"] = " ".join(_props.blast_log)
		expect(
			_props.describe_discards() == "",
			"el host descarto '%s'" % _props.describe_discards(),
		)
		expect(
			_props.blast_log.size() == 1
			and _props.blast_log[0].begins_with("%d>P%d:" % [TRAP_A, rival_id]),
			"a quien alcanzo cada explosion: %s" % " ".join(_props.blast_log),
		)
