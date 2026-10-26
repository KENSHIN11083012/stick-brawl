extends TrapScenario
## La lava del nivel 5 ("Islotes"), por el camino de verdad, igual en local y en red (ver
## TrapScenario). La lava es la trampa 1: una franja de x = -850 a 790 con la superficie en y = 190,
## bajo los islotes. El islote C (de x = 20 a 280) tiene la parte de arriba en y = 60.
##
## Desde la sub-fase P7 la lava MATA al tocarla (antes, 12 % y un rebote hacia arriba): el host decide
## el KO (MatchReferee.host_trap_ko, causa TRAP) y la victima reaparece donde diga el arbitro.
##
## El nivel no es simetrico: las semillas pares no espejan, dejan caer a la victima al otro lado del
## islote C (a su izquierda, en x = -60) en vez de a su derecha (x = 360).
##
## Guion (ms de red desde el inicio de la ronda):
##   0  la victima de pie en el islote C, 186 px por encima de la lava: no pasa nada.
##   A  se deja caer a la lava: pierde una vida (KO por trampa), sin golpe ni %, y reaparece.
##   B  cae con el escudo hacia abajo: el escudo no la salva, pierde otra vida.
## El otro jugador se queda en su islote: 0 % y todas sus vidas.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde al cierre del paso A. Lo medido no puede depender de eso.

const LEVEL: int = LevelLoader.LEVEL_05
const TRAP_LAVA: int = 1
const ISLAND_C_HIP: Vector2 = Vector2(150.0, 4.0)
const ISLAND_A_HIP: Vector2 = Vector2(-650.0, -96.0)
const DROP_Y: float = 100.0
const IN_LAVA_Y: float = 205.0
const DROP_RIGHT_X: float = 360.0
const DROP_LEFT_X: float = -60.0
const OUTSIDE_MS: int = 1000
const OUTSIDE_WATCH_TICKS: int = 90
const A_MS: int = 2000
const B_MS: int = 8000
const END_MS: int = 14000
const SHIELD_RAISE_TICKS: int = 12
const KOS: int = 2
const SHOT_VIEW: Rect2 = Rect2(-500.0, -330.0, 1280.0, 720.0)

var _drop: Vector2 = Vector2.ZERO


func max_ticks() -> int:
	return 3000


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	var left: bool = seed_value % 2 == 0
	_drop = Vector2(DROP_LEFT_X if left else DROP_RIGHT_X, DROP_Y)


## Captura: la victima cayendo a la lava.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	await wait(60)
	place(rival_id, ISLAND_C_HIP)
	await wait_tick(SHOT_ACTION_TICK)
	place(user_id, _drop)
	await wait(200)


func run_plan() -> void:
	var trap: Trap = get_trap(TRAP_LAVA)
	if trap == null or trap.kind != HazardAnchor.Kind.LAVA:
		await abort("el nivel no tiene la lava")
	metrics["trap_zone"] = trap.zone
	metrics["drop"] = _drop
	expect(trap.is_lethal(), "la lava no es mortal")
	var in_lava: Vector2 = Vector2(_drop.x, IN_LAVA_Y)
	# 0: en el islote.
	await until_ms(OUTSIDE_MS)
	place(user_id, ISLAND_C_HIP)
	place(rival_id, ISLAND_A_HIP)
	await wait(OUTSIDE_WATCH_TICKS)
	expect(traps.touches_sent == 0, "sobre el islote: %d avisos" % traps.touches_sent)
	expect(trap_kos.is_empty(), "sobre el islote: %d KO" % trap_kos.size())
	# A: cae a la lava y muere.
	await until_ms(A_MS)
	place(user_id, _drop)
	await lethal_touch(user_id, in_lava, "A")
	await _lag_behind()
	metrics["a_stocks"] = MatchState.get_stocks(user_id)
	# B: con el escudo hacia abajo tambien muere.
	await until_ms(B_MS)
	await respawn(user_id, ISLAND_C_HIP + Vector2(0.0, -14.0))
	await wait(60)
	set_aim(user_id, Vector2.DOWN)
	set_held(user_id, BUTTON_BLOCK, true)
	await wait(SHIELD_RAISE_TICKS)
	place(user_id, _drop)
	await lethal_touch(user_id, in_lava, "B (con escudo)")
	set_held(user_id, BUTTON_BLOCK, false)
	await until_ms(END_MS)


## (Corrutina) Con --late, el proceso que no es el host se queda atras esos ticks.
func _lag_behind() -> void:
	if not NetManager.is_host():
		await wait(CmdArgs.get_int("late", 0))

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	expect(
		traps.get_traps().size() == 1,
		"el nivel 5 tiene %d trampas (1)" % traps.get_traps().size(),
	)
	expect(trap_kos.size() == KOS, "KO por la lava: %d (%d)" % [trap_kos.size(), KOS])
	for entry: String in trap_kos:
		expect(entry.begins_with("%d:" % user_id), "KO por trampa de otro jugador: %s" % entry)
	expect(get_trap_hits() == 0, "la lava abrio %d golpes (no lanza: mata)" % get_trap_hits())
	expect(commit_log.is_empty(), "golpes: %s" % " ".join(commit_log))
	metrics["victim_stocks_lost"] = Protocol.MAX_STOCKS - MatchState.get_stocks(user_id)
	expect(
		MatchState.get_stocks(user_id) == Protocol.MAX_STOCKS - KOS,
		"la victima perdio %d vidas (%d)"
		% [Protocol.MAX_STOCKS - MatchState.get_stocks(user_id), KOS],
	)
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	expect(MatchState.get_stocks(rival_id) == Protocol.MAX_STOCKS, "el otro jugador perdio vidas")
	if owns(user_id):
		expect(applied_launches.is_empty(), "la lava lanzo %d veces" % applied_launches.size())
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
		expect(traps.ko_log.size() == KOS, "KO de trampa decididos: %d" % traps.ko_log.size())
