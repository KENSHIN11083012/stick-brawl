extends GutTest
## El lanzamiento de una trampa se aplica en el PC de la victima en cuanto detecta el toque, sin
## esperar la ida y vuelta al host (CombatAuthority.predict_trap_hit); el host solo lo confirma. Con
## los pinchos del nivel 4, en partida local con un arbol minimo como el de Main (el de
## test_trap_spikes). No se dejan pasar ticks de fisica: el paso de cada pieza se llama a mano.
##
## Para simular la red, la prediccion se hace a mano (predict_trap_hit) y el aviso le llega al host
## despues (o nunca); por el camino de verdad (_watch_own_players) los dos van juntos en el mismo tick.

const HOST: int = 1
const P0: int = 0
const P1: int = 1
const SPIKES_RIGHT: int = 3
const INSIDE: Vector2 = Vector2(300.0, -56.0)
const FAR: Vector2 = Vector2(-680.0, -56.0)
const SOURCE: Vector2 = Vector2(300.0, -24.0)

var _root: Node = null
var _spawner: SpawnManager = null
var _combat: CombatAuthority = null
var _traps: TrapAuthority = null
var _level: Level = null
var _hits: Array[Protocol.HitEvent] = []
var _commits: Array[Protocol.HitCommit] = []
var _applied: Array[Protocol.HitEvent] = []
var _launches: Array[Vector2] = []


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_root = Node.new()
	_root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	_root.add_child(world)
	var players: Node2D = Node2D.new()
	players.name = "Players"
	world.add_child(players)
	_level = LevelLoader.LEVELS[LevelLoader.LEVEL_04].instantiate() as Level
	_level.name = "Level"
	world.add_child(_level)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	_combat = CombatAuthority.new()
	_combat.name = "CombatAuthority"
	_root.add_child(_combat)
	_traps = TrapAuthority.create(_spawner, null)
	_root.add_child(_traps)
	add_child_autofree(_root)
	_traps.load_traps(_level)
	PlayerRegistry.host_add_player(HOST, 0, 0)
	PlayerRegistry.host_add_player(HOST, 1, 1)
	_spawner.host_spawn_player(P0, INSIDE)
	_spawner.host_spawn_player(P1, FAR)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, LevelLoader.LEVEL_04)
	_hits.clear()
	_commits.clear()
	_applied.clear()
	_launches.clear()
	_combat.hit_confirmed.connect(_on_hit)
	_combat.hit_committed.connect(_on_commit)
	_combat.hit_applied.connect(_on_applied)
	_spawner.get_stickman(P0).knocked_back.connect(_on_knocked_back)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func _on_hit(hit: Protocol.HitEvent) -> void:
	_hits.append(hit)


func _on_commit(commit: Protocol.HitCommit) -> void:
	_commits.append(commit)


func _on_applied(hit: Protocol.HitEvent) -> void:
	_applied.append(hit)


func _on_knocked_back(launch: Vector2) -> void:
	_launches.append(launch)


func _trap() -> Trap:
	return _traps.get_trap(SPIKES_RIGHT)


## Lo que hace el PC de la victima al detectar el toque: predecir (sin enviar nada).
func _predict(now_ms: int) -> int:
	var trap: Trap = _trap()
	return _combat.predict_trap_hit(
		P0,
		_spawner.get_life_id(P0),
		trap.attack,
		trap.trap_id,
		1,
		SOURCE,
		trap.get_max_hitstun_ticks(),
		now_ms,
	)


## El aviso de ese toque llega al host (tarde, como por la red).
func _deliver_touch(now_ms: int) -> void:
	var touch: TrapAuthority.Touch = TrapAuthority.Touch.new()
	touch.valid = true
	touch.player_id = P0
	touch.life_id = _spawner.get_life_id(P0)
	touch.trap_id = SPIKES_RIGHT
	touch.side = 1
	touch.time_ms = now_ms
	touch.source = SOURCE
	NetManager.request_received.emit(
		HOST,
		Protocol.Request.TRAP_HIT,
		TrapAuthority.encode_touch(touch),
	)


func test_the_real_touch_launches_once_in_the_same_tick() -> void:
	_traps._watch_own_players(NetManager.now_ms())
	assert_eq(_traps.touches_sent, 1)
	assert_eq(_combat.predictions_made, 1, "el toque se predice al detectarlo")
	assert_eq(_launches.size(), 1, "sale lanzada en el acto, antes de la confirmacion")
	assert_eq(_applied.size(), 1)
	assert_eq(_hits.size(), 1, "aqui el host es este proceso: el golpe llega en el mismo tick")
	assert_almost_eq(_applied[0].velocity.x, _hits[0].velocity.x, 0.001)
	assert_almost_eq(_applied[0].velocity.y, _hits[0].velocity.y, 0.001)
	assert_eq(_applied[0].hitstun_ticks, _hits[0].hitstun_ticks)
	assert_eq(MatchState.get_percent_tenths(P0), 0, "el % sigue siendo del host")
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(MatchState.get_percent_tenths(P0), 350)
	assert_eq(_launches.size(), 1, "el golpe del host no la vuelve a lanzar")
	assert_eq(_combat.hits_applied, 1)
	assert_eq(_combat.late_applies, 0)
	assert_eq(_combat.predictions_confirmed, 1)
	assert_eq(_combat.predictions_corrected, 0)
	assert_eq(_combat.get_prediction_count(), 0)
	assert_eq(_traps.hit_log.size(), 1, "el registro de golpes sigue saliendo del host")


func test_the_hit_that_arrives_later_confirms_without_launching_again() -> void:
	var now_ms: int = NetManager.now_ms()
	assert_eq(_predict(now_ms), Protocol.HitResult.HIT)
	assert_eq(_launches.size(), 1)
	assert_eq(_combat.get_prediction_count(), 1, "pendiente de confirmar")
	# Pasan unos ticks sin noticias del host: nada cambia.
	_combat._physics_process(0.0)
	_combat._physics_process(0.0)
	assert_eq(_launches.size(), 1)
	assert_eq(_combat.get_prediction_count(), 1)
	_deliver_touch(now_ms)
	assert_eq(_hits.size(), 1)
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT, "responde HIT por lo que ya aplico")
	assert_eq(MatchState.get_percent_tenths(P0), 350)
	assert_eq(_launches.size(), 1, "una sola vez")
	assert_eq(_combat.hits_applied, 1)
	assert_eq(_combat.late_applies, 0)
	assert_eq(_combat.predictions_confirmed, 1)
	assert_eq(_combat.predictions_corrected, 0, "mismos numeros que el host")
	assert_eq(_combat.prediction_worst_error, 0.0)


func test_a_commit_by_timeout_does_not_launch_again() -> void:
	var now_ms: int = NetManager.now_ms()
	_predict(now_ms)
	_combat.debug_never_answer = true
	_deliver_touch(now_ms)
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 0, "nadie responde")
	_combat.host_commit_expired(now_ms + CombatAuthority.RESULT_TIMEOUT_MS + 10)
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_commits[0].result, Protocol.HitResult.HIT)
	assert_eq(_launches.size(), 1, "el plazo del host tampoco la lanza otra vez")
	assert_eq(_combat.late_applies, 0)
	assert_eq(MatchState.get_percent_tenths(P0), 350)


func test_a_touch_the_host_rejects_keeps_its_launch_and_no_percent() -> void:
	var now_ms: int = NetManager.now_ms()
	_predict(now_ms)
	# El host lo descarta (aqui, porque para el es invencible): en silencio, sin golpe.
	_combat.host_set_invincible_until(P0, now_ms + 5000)
	_deliver_touch(now_ms)
	assert_eq(_traps.describe_discards(), "INVINCIBLE:1")
	_combat._physics_process(0.0)
	assert_eq(_hits.size(), 0)
	assert_eq(_commits.size(), 0)
	assert_eq(_launches.size(), 1, "ya estaba lanzada: no se deshace")
	assert_eq(MatchState.get_percent_tenths(P0), 0, "ni % ni registro: eso es del host")
	assert_eq(_traps.hit_log.size(), 0)
	# Antes de su plazo sigue esperando; pasado, se olvida.
	_combat.expire_predictions(now_ms + CombatAuthority.PREDICTION_TIMEOUT_MS - 1)
	assert_eq(_combat.get_prediction_count(), 1)
	_combat.expire_predictions(now_ms + CombatAuthority.PREDICTION_TIMEOUT_MS)
	assert_eq(_combat.get_prediction_count(), 0)
	assert_eq(_combat.predictions_expired, 1)
	assert_eq(_combat.predictions_confirmed, 0)
	# Un golpe posterior de la misma trampa sin prediccion (un aviso que no detecto este proceso)
	# va por el camino de siempre: se aplica al llegar.
	_combat.host_set_invincible_until(P0, 0)
	_deliver_touch(now_ms + 1000)
	_combat._physics_process(0.0)
	assert_eq(_commits.size(), 1)
	assert_eq(_launches.size(), 2, "este no estaba predicho: lo lanza el golpe del host")
	assert_eq(_combat.hits_applied, 2)
	assert_eq(MatchState.get_percent_tenths(P0), 350)


func test_a_prediction_far_from_the_host_numbers_is_corrected() -> void:
	var now_ms: int = NetManager.now_ms()
	_predict(now_ms)
	var predicted: Vector2 = _applied[0].velocity
	# Entre el toque y su golpe el host le subio el % (otro golpe que aqui aun no se sabia): su
	# lanzamiento es mas fuerte que el predicho.
	MatchState.host_set_percent(P0, 100.0)
	_deliver_touch(now_ms)
	assert_gt(
		_hits[0].velocity.length(),
		predicted.length() + CombatAuthority.PREDICTION_CORRECTION_SPEED,
	)
	_combat._physics_process(0.0)
	assert_eq(_launches.size(), 1, "se corrige la velocidad, no se lanza otra vez")
	assert_eq(_combat.predictions_corrected, 1)
	assert_almost_eq(_combat.prediction_worst_error, _hits[0].velocity.distance_to(predicted), 0.01)
	assert_eq(MatchState.get_percent_tenths(P0), 1350)


func test_a_small_difference_is_not_corrected() -> void:
	var now_ms: int = NetManager.now_ms()
	_predict(now_ms)
	MatchState.host_set_percent(P0, 1.0)
	_deliver_touch(now_ms)
	var error: float = _hits[0].velocity.distance_to(_applied[0].velocity)
	assert_gt(error, 0.0)
	assert_lt(error, CombatAuthority.PREDICTION_CORRECTION_SPEED)
	_combat._physics_process(0.0)
	assert_eq(_combat.predictions_corrected, 0)
	assert_eq(_combat.predictions_confirmed, 1)


func test_prediction_counts_the_hits_not_yet_confirmed() -> void:
	var now_ms: int = NetManager.now_ms()
	# Un golpe de la trampa ya abierto por el host y sin confirmar (35 %): el host lo cuenta al
	# calcular el siguiente, y la prediccion tambien.
	_combat.debug_never_answer = true
	_deliver_touch(now_ms)
	_combat._physics_process(0.0)
	_combat.debug_never_answer = false
	assert_eq(MatchState.get_percent_tenths(P0), 0)
	var trap: Trap = _traps.get_trap(2)
	_combat.predict_trap_hit(
		P0,
		_spawner.get_life_id(P0),
		trap.attack,
		trap.trap_id,
		1,
		SOURCE,
		trap.get_max_hitstun_ticks(),
		now_ms,
	)
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	var wanted: Vector2 = Knockback.get_launch_velocity(
		trap.attack.compute_knockback(70.0),
		trap.attack.angle_degrees,
		1,
		SpawnManager.CONFIG.max_launch_speed,
		gravity,
	)
	assert_almost_eq(_applied[_applied.size() - 1].velocity.x, wanted.x, 0.01)
	assert_almost_eq(_applied[_applied.size() - 1].velocity.y, wanted.y, 0.01)


func test_no_prediction_for_a_player_of_another_life_or_not_simulated_here() -> void:
	var trap: Trap = _trap()
	var stale: int = (_spawner.get_life_id(P0) + 1) % 256
	var result: int = _combat.predict_trap_hit(
		P0,
		stale,
		trap.attack,
		trap.trap_id,
		1,
		SOURCE,
		0,
		NetManager.now_ms(),
	)
	assert_eq(result, 0)
	assert_eq(_launches.size(), 0)
	assert_eq(_combat.get_prediction_count(), 0)


func test_new_round_forgets_the_predictions() -> void:
	_predict(NetManager.now_ms())
	assert_eq(_combat.get_prediction_count(), 1)
	MatchState.host_announce(MatchState.Phase.LOADING, 2, LevelLoader.LEVEL_04)
	assert_eq(_combat.get_prediction_count(), 0)
