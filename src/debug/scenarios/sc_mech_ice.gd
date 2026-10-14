extends TrapScenario
## Hielo rompible (MechIce + PropAuthority), por el camino de verdad, igual en local y en red (ver
## TrapScenario), en el nivel de prueba de la segunda tanda (201). Dos bloques de 26 de aguante: la
## trampa 10, una losa de 192 x 48 a 150 px del suelo (de x = 1950 a 2142), y la 11, un bloque de
## 64 x 64 en el suelo (de x = 2300 a 2364).
##
## Guion (ms de red desde el inicio de la ronda). Cada paso espera a algo que se ve (el estado del
## bloque en este proceso), nunca lee en un instante fijo lo que cambia por red:
##   A  el rival esta de pie en la losa; quien pega (--user), junto a ella, le da un jab (no le hace
##      nada: el host lo acepta sin efecto), un golpe fuerte (13 de aguante) y otro (0): se rompe y el
##      rival cae al suelo con ella rota.
##   B  quien pega coge una pistola y dispara cinco veces al bloque del suelo: 20, 14, 8, 2 y 0; roto,
##      ya no para a nadie.
## Todos los procesos deben tener los mismos cambios de estado en el mismo orden. Nadie recibe dano.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde a cada paso.

const LEVEL: int = LevelLoader.LEVEL_MECH2
const TRAP_SLAB: int = 10
const TRAP_BLOCK: int = 11
const PISTOL_KIND: int = 1
const BUTTON_ATTACK: StringName = &"attack"
const STRONG_HOLD_TICKS: int = 45
const SLAB_LEFT: float = 1950.0
const SLAB_TOP: float = -150.0
const SLAB_CENTER_X: float = 2046.0
const PUNCH_GAP: float = 38.0
const STAND_HEIGHT: float = 56.0
const BLOCK_CENTER: Vector2 = Vector2(2332.0, -32.0)
const SHOOT_X: float = 2080.0
const PARK_X: float = 1650.0
const DROP_Y: float = -200.0
const A_MS: int = 1000
const A_JAB_MS: int = 1700
const A_STRONG_MS: int = 2700
const A_STRONG2_MS: int = 4000
const B_MS: int = 7000
const B_SHOOT_MS: int = 8400
const SHOT_SPACING_TICKS: int = 50
const SHOTS: int = 5
const EXPECTED_BLOCK: Array[int] = [20, 14, 8, 2, 0]
## A: lo que tiene que caer el rival al romperse la losa (px) y en cuanto tiempo (ms).
const MIN_DROP: float = 120.0
const MAX_FALL_MS: int = 1000
const SHOT_VIEW: Rect2 = Rect2(1700.0, -420.0, 900.0, 520.0)

var _props: PropAuthority = null
var _weapons: WeaponAuthority = null
var _stats: Dictionary = { }


func max_ticks() -> int:
	return 2200


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_props = traps.get_props()
	_weapons = main_node.get_node("WeaponAuthority") as WeaponAuthority


## Captura: la losa agrietada por un golpe fuerte, con el rival encima.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	await wait(60)
	place(rival_id, Vector2(SLAB_CENTER_X, SLAB_TOP - STAND_HEIGHT))
	place(user_id, Vector2(SLAB_LEFT - PUNCH_GAP, STAND_Y))
	set_aim(user_id, Vector2(1.0, -0.4).normalized())
	await wait_tick(SHOT_ACTION_TICK - 120)
	await press(user_id, BUTTON_ATTACK, STRONG_HOLD_TICKS)
	await wait(120)


func run_plan() -> void:
	if not (_props.get_prop(TRAP_SLAB) is MechIce) or not (_props.get_prop(TRAP_BLOCK) is MechIce):
		await abort("el nivel no tiene los dos bloques de hielo")
	place(user_id, Vector2(PARK_X, STAND_Y))
	place(rival_id, Vector2(PARK_X - 200.0, STAND_Y))
	await _step_a()
	await _step_b()


## A: un jab no le hace nada; dos golpes fuertes rompen la losa y el rival cae.
func _step_a() -> void:
	await until_ms(A_MS)
	await _lag_behind()
	var slab: MechIce = _props.get_prop(TRAP_SLAB) as MechIce
	place(rival_id, Vector2(SLAB_CENTER_X, SLAB_TOP - STAND_HEIGHT))
	place(user_id, Vector2(SLAB_LEFT - PUNCH_GAP, STAND_Y))
	set_aim(user_id, Vector2(1.0, -0.4).normalized())
	await until_ms(A_JAB_MS)
	await press(user_id, BUTTON_ATTACK)
	await until_ms(A_STRONG_MS)
	expect(slab.get_toughness(0) == slab.frost.toughness, "A: el jab le quito aguante")
	await press(user_id, BUTTON_ATTACK, STRONG_HOLD_TICKS)
	await wait_until(_toughness_is.bind(slab, 13), WAIT_TICKS, "A: el primer golpe fuerte")
	await until_ms(A_STRONG2_MS)
	var hip_before: float = get_center(rival_id).y
	await press(user_id, BUTTON_ATTACK, STRONG_HOLD_TICKS)
	await wait_until(slab.is_broken, WAIT_TICKS, "A: que se rompa la losa")
	var broken_at: int = now_ms()
	await wait_until(
		_has_dropped.bind(hip_before),
		MAX_FALL_MS * 120 / 1000,
		"A: que caiga el rival",
	)
	_stat("a_fall_ms", now_ms() - broken_at)
	_stat("a_drop_px", snappedf(get_center(rival_id).y - hip_before, 0.1))
	await wait(60)
	place(user_id, Vector2(PARK_X, STAND_Y))
	# El rival, lejos de donde caera la pistola del paso B (si no, la coge el).
	place(rival_id, Vector2(PARK_X - 200.0, STAND_Y))


## B: cinco balas rompen el bloque del suelo con el aguante exacto.
func _step_b() -> void:
	await until_ms(B_MS)
	await _lag_behind()
	place(user_id, Vector2(SHOOT_X, STAND_Y))
	if NetManager.is_host():
		_weapons.host_spawn_weapon(PISTOL_KIND, Vector2(SHOOT_X, DROP_Y))
	var block: MechIce = _props.get_prop(TRAP_BLOCK) as MechIce
	await until_ms(B_SHOOT_MS)
	if owns(user_id):
		expect(
			_weapons.get_held_weapon_id(user_id) != WeaponMessages.NO_WEAPON,
			"B: quien dispara no cogio la pistola",
		)
		for shot: int in SHOTS:
			_aim_at(BLOCK_CENTER)
			await wait(2)
			await press(user_id, BUTTON_ATTACK)
			await wait(SHOT_SPACING_TICKS)
	await wait_until(block.is_broken, WAIT_TICKS, "B: que se rompa el bloque")
	var seen: Array[int] = []
	for entry: String in _props.state_log:
		if entry.begins_with("%d:0:" % TRAP_BLOCK):
			seen.append(int(entry.get_slice(":", 2)))
	_stat("b_block_toughness", str(seen))
	expect(
		seen == EXPECTED_BLOCK,
		"B: el bloque paso por %s (%s)" % [str(seen), str(EXPECTED_BLOCK)],
	)


func _toughness_is(ice: MechIce, value: int) -> bool:
	return ice.get_toughness(0) == value


func _has_dropped(hip_before: float) -> bool:
	return get_center(rival_id).y - hip_before >= MIN_DROP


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
	metrics["props"] = _props.describe()
	var slab_log: PackedStringArray = PackedStringArray()
	for entry: String in _props.state_log:
		if entry.begins_with("%d:0:" % TRAP_SLAB):
			slab_log.append(entry.get_slice("@", 0))
	metrics["slab_log"] = " ".join(slab_log)
	expect(
		slab_log == PackedStringArray(["10:0:13:%d" % user_id, "10:0:0:%d" % user_id]),
		"A: la losa paso por %s" % " ".join(slab_log),
	)
	expect(commit_log.is_empty(), "hubo golpes: %s" % " ".join(commit_log))
	expect(tenths_of(user_id) == 0 and tenths_of(rival_id) == 0, "alguien recibio dano")
	if NetManager.is_host():
		metrics["prop_discards"] = _props.describe_discards()
		metrics["prop_strikes_accepted"] = _props.strikes_accepted
		metrics["prop_strikes_without_effect"] = _props.strikes_without_effect
		expect(
			_props.describe_discards() == "",
			"el host descarto '%s'" % _props.describe_discards(),
		)
		expect(
			_props.strikes_without_effect == 1,
			"A: golpes sin efecto: %d (el jab)" % _props.strikes_without_effect,
		)
