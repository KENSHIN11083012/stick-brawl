extends TrapScenario
## Cadenas (MechHang, MechChain + PropAuthority), por el camino de verdad, igual en local y en red
## (ver TrapScenario), en el nivel de prueba de la segunda tanda (201). La trampa 12 es una plataforma
## atravesable de 240 x 48 (de x = 2550 a 2790, parte de arriba en y = -260) colgada de dos cadenas de
## 260 px (en x = 2586 y 2754), de 12 de aguante cada una; la 13, una cadena suelta en x = 2924, de
## y = -560 a -200.
##
## Guion (ms de red desde el inicio de la ronda). Cada paso espera a algo que se ve (el estado de la
## pieza en este proceso), nunca lee en un instante fijo lo que cambia por red:
##   A  el rival cae sobre la plataforma: el host lo ve y lo anuncia; la plataforma se balancea un
##      poco (unos px de lado) y se para.
##   B  quien dispara (--user) coge una pistola y dispara dos veces a cada cadena (6 + 6 = 12): con la
##      primera rota la plataforma sigue colgada; con la segunda cae con el rival encima, de pie, y se
##      posa en el suelo.
##   C  dos balas a la cadena suelta: se rompe.
## Todos los procesos deben tener los mismos cambios de estado en el mismo orden y la plataforma en
## el mismo sitio en cada marca. Nadie recibe dano.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde a cada paso.

const LEVEL: int = LevelLoader.LEVEL_MECH2
const TRAP_HANG: int = 12
const TRAP_CHAIN: int = 13
const PISTOL_KIND: int = 1
const BUTTON_ATTACK: StringName = &"attack"
const STAND_HEIGHT: float = 56.0
const HANG_TOP: float = -260.0
const RIDER_X: float = 2740.0
const SHOOT_X: float = 2300.0
const DROP_Y: float = -200.0
const PARK_X: float = 2000.0
## A donde se apunta para cortar cada cadena (por encima de la plataforma y de la cabeza del rival).
const TARGETS: Array[Vector2] = [Vector2(2586.0, -400.0), Vector2(2754.0, -480.0)]
const LOOSE_TARGET: Vector2 = Vector2(2924.0, -400.0)
const A_MS: int = 1000
const A_END_MS: int = 4000
const B_MS: int = 4300
const B_SHOOT_MS: int = 5600
const SHOT_SPACING_TICKS: int = 50
const END_MS: int = 13000
const TRACK_EVERY_MS: int = 100
## A: lo minimo que se balancea (px) y lo mas que puede seguir apartada al acabar.
const MIN_SWAY: float = 3.0
## B: lo que baja el rival con la plataforma (px).
const MIN_DROP: float = 180.0
const SHOT_VIEW: Rect2 = Rect2(2200.0, -640.0, 900.0, 720.0)

var _props: PropAuthority = null
var _weapons: WeaponAuthority = null
var _hang: MechHang = null
var _stats: Dictionary = { }
var _sway_watch: bool = false
var _sway_max: float = 0.0


func max_ticks() -> int:
	return 2400


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	_props = traps.get_props()
	_weapons = main_node.get_node("WeaponAuthority") as WeaponAuthority


## Captura: la plataforma con una cadena rota y el rival encima.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	_hang = _props.get_prop(TRAP_HANG) as MechHang
	await wait(60)
	place(rival_id, Vector2(RIDER_X, HANG_TOP - STAND_HEIGHT))
	place(user_id, Vector2(SHOOT_X, STAND_Y))
	await wait_tick(SHOT_ACTION_TICK)


func on_tick() -> void:
	if _hang != null and _sway_watch:
		_sway_max = maxf(
			_sway_max,
			absf(_hang.get_surface().get_body().global_position.x - _hang.zone.get_center().x),
		)


func run_plan() -> void:
	_hang = _props.get_prop(TRAP_HANG) as MechHang
	if _hang == null or not (_props.get_prop(TRAP_CHAIN) is MechChain):
		await abort("el nivel no tiene las cadenas")
	place(user_id, Vector2(PARK_X, STAND_Y))
	place(rival_id, Vector2(PARK_X - 200.0, STAND_Y))
	await _step_a()
	await _step_b()
	await _step_c()


## A: el rival cae encima y la plataforma se balancea.
func _step_a() -> void:
	await until_ms(A_MS)
	await _lag_behind()
	_sway_watch = true
	place(rival_id, Vector2(RIDER_X, HANG_TOP - STAND_HEIGHT - 30.0))
	await wait_until(_has_sway, WAIT_TICKS, "A: el aviso de que alguien cayo encima")
	await until_ms(A_END_MS)
	_sway_watch = false
	_stat("a_sway_px", snappedf(_sway_max, 0.01))
	expect(_sway_max >= MIN_SWAY, "A: la plataforma solo se aparto %.2f px" % _sway_max)
	expect(_hang.offset_at(now_ms()).length() < 0.01, "A: sigue balanceandose al acabar")


## B: dos balas por cadena; con la segunda rota cae con el rival.
func _step_b() -> void:
	await until_ms(B_MS)
	await _lag_behind()
	place(user_id, Vector2(SHOOT_X, STAND_Y))
	if NetManager.is_host():
		_weapons.host_spawn_weapon(PISTOL_KIND, Vector2(SHOOT_X, DROP_Y))
	await until_ms(B_SHOOT_MS)
	var hip_before: float = get_center(rival_id).y
	if owns(user_id):
		expect(
			_weapons.get_held_weapon_id(user_id) != WeaponMessages.NO_WEAPON,
			"B: quien dispara no cogio la pistola",
		)
		for target: Vector2 in TARGETS:
			for shot: int in 2:
				_aim_at(target)
				await wait(2)
				await press(user_id, BUTTON_ATTACK)
				await wait(SHOT_SPACING_TICKS)
	await wait_until(_hang.is_falling, WAIT_TICKS * 2, "B: que se rompan las dos cadenas")
	await wait_until(_has_landed, WAIT_TICKS, "B: que la plataforma llegue al suelo")
	await wait(60)
	var drop: float = get_center(rival_id).y - hip_before
	_stat("b_drop_px", snappedf(drop, 0.1))
	expect(drop >= MIN_DROP, "B: el rival bajo %.1f px con la plataforma" % drop)
	if owns(rival_id):
		var stickman: Stickman = get_stickman(rival_id)
		expect(
			stickman != null and stickman.get_ground_surface() == _hang.get_surface(),
			"B: el rival no acaba de pie sobre la plataforma",
		)


## C: dos balas rompen la cadena suelta.
func _step_c() -> void:
	var chain: MechChain = _props.get_prop(TRAP_CHAIN) as MechChain
	if owns(user_id):
		for shot: int in 2:
			_aim_at(LOOSE_TARGET)
			await wait(2)
			await press(user_id, BUTTON_ATTACK)
			await wait(SHOT_SPACING_TICKS)
	await wait_until(chain.is_part_broken.bind(0), WAIT_TICKS, "C: que se rompa la cadena suelta")
	await until_ms(END_MS)


func _has_sway() -> bool:
	for entry: String in _props.state_log:
		if entry.begins_with("%d:%d:" % [TRAP_HANG, MechHang.SWAY_PART]):
			return true
	return false


func _has_landed() -> bool:
	return _hang.is_falling() and _hang.offset_at(now_ms()).y >= _hang.landing_drop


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
	var chain_log: PackedStringArray = PackedStringArray()
	for entry: String in _props.state_log:
		chain_log.append(entry.get_slice("@", 0))
	metrics["prop_log"] = " ".join(_props.state_log)
	metrics["chain_log"] = " ".join(chain_log)
	metrics["props"] = _props.describe()
	var expected: PackedStringArray = PackedStringArray(
		[
			"12:254:0:%d" % rival_id,
			"12:0:6:%d" % user_id,
			"12:0:0:%d" % user_id,
			"12:1:6:%d" % user_id,
			"12:1:0:%d" % user_id,
			"13:0:6:%d" % user_id,
			"13:0:0:%d" % user_id,
		]
	)
	expect(chain_log == expected, "cambios: %s" % " ".join(chain_log))
	# Con la lista de cambios completa, donde estaba la plataforma en cada marca: igual en todos.
	var marks: PackedStringArray = PackedStringArray()
	for mark_ms: int in range(0, END_MS, TRACK_EVERY_MS):
		marks.append("%d:%s" % [mark_ms, _hang.describe_at(mark_ms)])
	metrics["mech_marks"] = "%d:%08x" % [marks.size(), " ".join(marks).hash()]
	metrics["hang_show_error_px"] = snappedf(_hang.get_show_error(), 0.001)
	expect(commit_log.is_empty(), "hubo golpes: %s" % " ".join(commit_log))
	expect(tenths_of(user_id) == 0 and tenths_of(rival_id) == 0, "alguien recibio dano")
	if NetManager.is_host():
		metrics["prop_discards"] = _props.describe_discards()
		expect(
			_props.describe_discards() == "",
			"el host descarto '%s'" % _props.describe_discards(),
		)
