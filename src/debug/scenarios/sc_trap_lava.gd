extends TrapScenario
## La lava del nivel 5 ("Islotes"), por el camino de verdad, igual en local y en red (ver
## TrapScenario). La lava es la trampa 1: una franja de x = -850 a 790 con la superficie en y = 190,
## bajo los islotes. El islote C (de x = 20 a 280) tiene la parte de arriba en y = 60.
##
## El nivel no es simetrico: las semillas pares no espejan, dejan caer a la victima al otro lado del
## islote C (a su izquierda, en x = -60) en vez de a su derecha (x = 360).
##
## Guion (ms de red desde el inicio de la ronda):
##   0  la victima de pie en el islote C, 186 px por encima de la lava: no pasa nada.
##   A  se deja caer a la lava sin tocar nada: +12.0 % exactos y sale recta hacia arriba; cae otra
##      vez y otra: tres golpes (12.0, 24.0, 36.0 %), cada uno mas fuerte, y nunca se hunde: la lava
##      sola no le quita la vida. La medida va del momento en que se deja caer al momento en que
##      este proceso aplica el HIT_COMMIT del tercer golpe (ver _on_watch_commit).
##   B  cae y, al recuperar el control (0.3 s), se mueve hacia el islote: acaba de pie en el, con
##      un solo golpe.
##   C  cae con el escudo hacia abajo: bloqueado, no la lanza... y se hunde (pierde la vida). Es lo
##      que hace hoy la cadena de golpes; queda anotado para Erick.
## El otro jugador se queda en su islote y acaba en 0 %.
##
##   --late=<ticks>   (prueba de regresion, en red) el proceso que NO es el host llega ese numero de
##                    ticks tarde al cierre del paso A, cuando el host ya ha hecho reaparecer a la
##                    victima (otra vida, 0 %). Lo medido en A no puede depender de eso.

const LEVEL: int = LevelLoader.LEVEL_05
const TRAP_LAVA: int = 1
const DAMAGE_TENTHS: int = 120
const ISLAND_C_HIP: Vector2 = Vector2(150.0, 4.0)
const ISLAND_C_LEFT: float = 20.0
const ISLAND_C_RIGHT: float = 280.0
const ISLAND_A_HIP: Vector2 = Vector2(-650.0, -96.0)
const DROP_Y: float = 100.0
const DROP_RIGHT_X: float = 360.0
const DROP_LEFT_X: float = -60.0
const OUTSIDE_MS: int = 1000
const OUTSIDE_WATCH_TICKS: int = 90
const A_MS: int = 2000
const A_HITS: int = 3
const A_TIMEOUT_TICKS: int = 900
const B_MS: int = 10000
const B_STEER_TICKS: int = 330
## Deja de empujar cuando a la cadera le falta menos que esto para el centro del islote.
const STEER_STOP_DISTANCE: float = 40.0
const C_MS: int = 14500
const END_MS: int = 20500
const SHIELD_RAISE_TICKS: int = 12
const MAX_SIDE_SPEED: float = 1.0
const MAX_SPEED_ERROR: float = 1.0
const MIN_RISE: float = 150.0
## Lo mas abajo que puede llegar la cadera de quien rebota en la lava (la franja acaba en y = 270).
const MAX_SINK_Y: float = 270.0
const EXPECTED_RESULTS: Array[int] = [
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.HIT,
	Protocol.HitResult.PARRIED,
]
const EXPECTED_TENTHS: Array[int] = [120, 240, 360, 120, 0]
const SHOT_VIEW: Rect2 = Rect2(-500.0, -330.0, 1280.0, 720.0)

var _drop: Vector2 = Vector2.ZERO
## Hacia donde queda el islote C desde donde cae la victima.
var _steer: float = -1.0
var _stats: Dictionary = { }
var _watching: bool = false
var _watch_top: float = INF
var _watch_bottom: float = -INF
var _life_at_watch: int = 0
var _life_changed: bool = false
## Lo que separa en este proceso el HIT_COMMIT del tercer rebote de la reaparicion que pide el guion
## del host justo despues: reloj de la maquina (usec) y tick en que llego cada cosa. Solo se anota
## (a_commit_to_respawn_*): con 0 ticks, los dos llegaron en el mismo frame.
var _commit_usec: PackedInt64Array = PackedInt64Array()
var _commit_ticks: PackedInt32Array = PackedInt32Array()
var _respawn_usec: int = -1
var _respawn_tick: int = -1


func max_ticks() -> int:
	return 3900


func get_level_id() -> int:
	return LEVEL


func setup() -> void:
	super.setup()
	var left: bool = seed_value % 2 == 0
	_drop = Vector2(DROP_LEFT_X if left else DROP_RIGHT_X, DROP_Y)
	_steer = 1.0 if left else -1.0
	# Despues de super.setup(): commit_log ya cuenta el golpe cuando corre _on_watch_commit.
	combat.hit_committed.connect(_on_watch_commit)
	spawner.player_spawned.connect(_note_spawn)


## Captura: la victima rebotando en la lava.
func run_shot() -> void:
	frame_camera(SHOT_VIEW)
	await wait(60)
	place(rival_id, ISLAND_C_HIP)
	await wait_tick(SHOT_ACTION_TICK)
	place(user_id, _drop)
	await wait(200)


func on_tick() -> void:
	if _watching:
		_sample_watch()


## Una muestra de la medida de los rebotes: lo mas arriba y lo mas abajo que ha estado la cadera, y
## si la victima sigue en la vida con la que se dejo caer.
func _sample_watch() -> void:
	var victim: Stickman = get_stickman(user_id)
	if victim == null:
		return
	_watch_top = minf(_watch_top, victim.get_center().y)
	_watch_bottom = maxf(_watch_bottom, victim.get_center().y)
	_life_changed = _life_changed or spawner.get_life_id(user_id) != _life_at_watch


func run_plan() -> void:
	var trap: Trap = get_trap(TRAP_LAVA)
	if trap == null or trap.kind != HazardAnchor.Kind.LAVA:
		await abort("el nivel no tiene la lava")
	metrics["trap_zone"] = trap.zone
	metrics["drop"] = _drop
	# 0: en el islote.
	await until_ms(OUTSIDE_MS)
	place(user_id, ISLAND_C_HIP)
	place(rival_id, ISLAND_A_HIP)
	await wait(OUTSIDE_WATCH_TICKS)
	expect(get_trap_hits() == 0, "sobre el islote: %d golpes" % get_trap_hits())
	expect(traps.touches_sent == 0, "sobre el islote: %d avisos" % traps.touches_sent)
	# A: tres rebotes sin tocar nada.
	await until_ms(A_MS)
	place(user_id, _drop)
	_start_watch()
	await wait_trap_hits(1, "A, primer rebote", A_TIMEOUT_TICKS)
	await wait(80)
	if owns(user_id):
		_stat("a_rise_px", snappedf(trap.zone.position.y - _watch_top, 0.1))
	await wait_trap_hits(A_HITS, "A", A_TIMEOUT_TICKS)
	await wait_commits(A_HITS, "A")
	await _lag_behind()
	# La medida se cerro al aplicar el tercer HIT_COMMIT (_on_watch_commit). Si sigue abierta es
	# que ese golpe no llego en su plazo (wait_commits ya lo apunto): se cierra con lo que haya.
	if _watching:
		_close_watch()
	await respawn(user_id, ISLAND_C_HIP + Vector2(0.0, -14.0))
	# B: cae y vuelve al islote.
	await until_ms(B_MS)
	place(user_id, _drop)
	await wait_commits(A_HITS + 1, "B", A_TIMEOUT_TICKS)
	await _steer_to_island()
	_stat("b_tenths", tenths_at_commit(A_HITS + 1))
	var victim: Stickman = get_stickman(user_id)
	if victim != null:
		_stat("b_end", victim.get_center().snappedf(0.1))
		_stat("b_grounded", victim.is_grounded())
	expect(commit_log.size() == A_HITS + 1, "B: %d golpes" % commit_log.size())
	# C: con el escudo hacia abajo.
	await until_ms(C_MS)
	await respawn(user_id, ISLAND_C_HIP + Vector2(0.0, -14.0))
	await wait(60)
	set_aim(user_id, Vector2.DOWN)
	set_held(user_id, BUTTON_BLOCK, true)
	await wait(SHIELD_RAISE_TICKS)
	place(user_id, _drop)
	await wait_commits(A_HITS + 2, "C", A_TIMEOUT_TICKS)
	_stat("c_tenths", tenths_at_commit(A_HITS + 2))
	# Sin lanzamiento sigue cayendo y sale por abajo: el arbitro la hace reaparecer.
	await wait_real_respawn(user_id)
	set_held(user_id, BUTTON_BLOCK, false)
	await until_ms(END_MS)


## (Corrutina) Con --late, el proceso que no es el host se queda atras esos ticks.
func _lag_behind() -> void:
	if not NetManager.is_host():
		await wait(CmdArgs.get_int("late", 0))


## (Corrutina) Quien maneja a la victima la lleva hacia el centro del islote C y la para alli; los
## demas esperan lo mismo.
func _steer_to_island() -> void:
	for index: int in B_STEER_TICKS:
		var victim: Stickman = get_stickman(user_id)
		if victim != null:
			var left_to_go: float = (ISLAND_C_HIP.x - victim.get_center().x) * _steer
			_set_move(_steer if left_to_go > STEER_STOP_DISTANCE else 0.0)
		await stepped
	_set_move(0.0)


func _start_watch() -> void:
	_watching = true
	_watch_top = INF
	_watch_bottom = -INF
	_life_at_watch = spawner.get_life_id(user_id)
	_life_changed = false


## Llega un HIT_COMMIT. Con el del tercer rebote se cierra la medida de la fase A aqui mismo, dentro
## del reparto del evento, y no en el tick siguiente del guion: el guion del host pide la
## reaparicion de la victima en cuanto ve ese mismo golpe confirmado, y sus dos eventos
## (DESPAWN_PLAYER y SPAWN_PLAYER) pueden llegar a este proceso en el mismo frame que el HIT_COMMIT.
## Leidos un tick despues, el % seria ya 0 y la vida la nueva, y pareceria que la lava se la quito.
## Los eventos se aplican en orden: lo que se lee aqui es lo que habia al confirmarse el golpe.
func _on_watch_commit(_commit: Protocol.HitCommit) -> void:
	_commit_usec.append(Time.get_ticks_usec())
	_commit_ticks.append(tick)
	if _watching and commit_log.size() >= A_HITS:
		_close_watch()


## Cierra la medida de los rebotes con una ultima muestra y anota lo que dio. El % es el que este
## proceso llevaba al confirmarse el tercer golpe (TrapScenario.tenths_at_commit).
func _close_watch() -> void:
	_sample_watch()
	_watching = false
	_stat("a_tenths", tenths_at_commit(A_HITS))
	if owns(user_id):
		_stat("a_lowest_y", snappedf(_watch_bottom, 0.1))
		_stat("a_life_changed", _life_changed)


## La primera aparicion de la victima despues del tercer golpe confirmado: la reaparicion del guion.
func _note_spawn(player_id: int, _node: Node2D) -> void:
	if player_id != user_id or _commit_ticks.size() != A_HITS or _respawn_tick >= 0:
		return
	_respawn_usec = Time.get_ticks_usec()
	_respawn_tick = tick
	metrics["a_commit_to_respawn_usec"] = _respawn_usec - _commit_usec[A_HITS - 1]
	metrics["a_commit_to_respawn_ticks"] = _respawn_tick - _commit_ticks[A_HITS - 1]


func _set_move(direction: float) -> void:
	if inputs.has(user_id):
		inputs[user_id].move = Vector2(direction, 0.0)


func _stat(key: String, value: Variant) -> void:
	_stats[key] = value
	metrics[key] = value

# --- Comprobaciones finales ---


func record() -> void:
	record_traps()
	expect(
		traps.get_traps().size() == 1,
		"el nivel 5 tiene %d trampas (1)" % traps.get_traps().size(),
	)
	expect(
		commit_results == EXPECTED_RESULTS,
		"golpes: %s (se esperaba HIT x4 y PARRIED)" % " ".join(commit_log),
	)
	for index: int in mini(commit_log.size(), EXPECTED_TENTHS.size()):
		var tenths: int = int(commit_log[index].get_slice(":", 3))
		expect(
			tenths == EXPECTED_TENTHS[index],
			"el golpe %d deja a la victima con %.1f %% (%.1f)"
			% [index, tenths / TENTHS, EXPECTED_TENTHS[index] / TENTHS],
		)
	expect(get_trap_hits() == EXPECTED_RESULTS.size(), "golpes de trampa: %d" % get_trap_hits())
	for entry: String in traps.hit_log:
		expect(
			entry.begins_with("%d>%d:" % [TRAP_LAVA, user_id])
			and entry.ends_with(":%d" % DAMAGE_TENTHS),
			"golpe de trampa inesperado: %s" % entry,
		)
	expect(
		tenths_of(rival_id) == 0,
		"el otro jugador acabo con %.1f %%" % MatchState.get_percent(rival_id),
	)
	expect(MatchState.get_stocks(rival_id) == Protocol.MAX_STOCKS, "el otro jugador perdio vidas")
	# La unica vida que pierde la victima es la del paso C (bloqueo el golpe que la habria sacado).
	metrics["victim_stocks_lost"] = Protocol.MAX_STOCKS - MatchState.get_stocks(user_id)
	expect(
		MatchState.get_stocks(user_id) == Protocol.MAX_STOCKS - 1,
		"la victima perdio %d vidas (1)" % (Protocol.MAX_STOCKS - MatchState.get_stocks(user_id)),
	)
	if owns(user_id):
		_record_victim()
	if NetManager.is_host():
		expect(traps.describe_discards() == "", "el host descarto '%s'" % traps.describe_discards())
		expect(traps.hits_refused == 0, "golpes de trampa sin abrir: %d" % traps.hits_refused)


## El proceso que simula a la victima: hacia donde y con que fuerza salio cada vez, y donde acabo.
func _record_victim() -> void:
	var trap: Trap = get_trap(TRAP_LAVA)
	metrics["launches"] = applied_launches.size()
	expect(applied_launches.size() == 4, "lanzamientos aplicados: %d (4)" % applied_launches.size())
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var speeds: Array[float] = []
	for index: int in mini(applied_launches.size(), A_HITS):
		var launch: Vector2 = applied_launches[index]
		var percent_after: float = trap.attack.damage * (index + 1)
		var wanted: float = Knockback.get_launch_speed(
			trap.attack.compute_knockback(percent_after),
			SpawnManager.CONFIG.max_launch_speed,
			gravity,
		)
		speeds.append(snappedf(launch.length(), 0.1))
		expect(
			absf(launch.x) <= MAX_SIDE_SPEED and launch.y < 0.0
			and absf(launch.length() - wanted) <= MAX_SPEED_ERROR,
			"rebote %d: %s (recto hacia arriba a %.1f px/s)" % [index, launch, wanted],
		)
	metrics["launch_speeds"] = speeds
	var rise: float = _stats.get("a_rise_px", 0.0)
	expect(rise >= MIN_RISE, "el primer rebote sube la cadera %.1f px sobre la lava" % rise)
	var lowest: float = _stats.get("a_lowest_y", 9999.0)
	var died: bool = _stats.get("a_life_changed", true)
	expect(
		lowest <= MAX_SINK_Y and not died,
		"rebotando, la cadera llego a y = %.1f (vida perdida: %s)" % [lowest, died],
	)
	var end: Vector2 = _stats.get("b_end", Vector2.INF)
	var grounded: bool = _stats.get("b_grounded", false)
	expect(
		grounded and end.x > ISLAND_C_LEFT and end.x < ISLAND_C_RIGHT
		and absf(end.y - ISLAND_C_HIP.y) <= UPRIGHT_HIP_TOLERANCE,
		"tras rebotar y moverse hacia el islote acaba en %s (en el suelo: %s)" % [end, grounded],
	)
	expect(combat.hits_parried == 1, "golpes bloqueados: %d (1)" % combat.hits_parried)
