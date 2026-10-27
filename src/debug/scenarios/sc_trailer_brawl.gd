extends Scenario
## Pelea de cuatro para grabarla (video del parcial: `run_scene.ps1 -Visual -Movie`). Partida local de verdad
## (Main, RoundFlow, armas que caen, habilidades) en el mapa `--seed` (su id del catalogo), con cuatro pilotos
## que van a por el rival mas cercano: se acercan, saltan si esta arriba, dan jabs y golpes cargados, usan su
## habilidad a media distancia, disparan si llevan arma y vuelven al centro si se acercan al borde. Vidas sin
## limite y sin reloj, para que la pelea no se corte. Comprueba que la partida llega a jugarse PLAY_TICKS
## ticks con los cuatro y que hay golpes (si no, no sirve para el video): MIN_HITS subidas de %.

const PLAYERS: int = 4
const PLAY_TICKS: int = 4800
const WAIT_TICKS: int = 900
## Distancias (px) del piloto.
const MELEE_X: float = 120.0
const MELEE_Y: float = 90.0
const ABILITY_MIN: float = 140.0
const ABILITY_MAX: float = 520.0
const SHOOT_MAX: float = 900.0
const UP_JUMP: float = 90.0
const EDGE_MARGIN: float = 160.0
## Ritmos (ticks).
const JAB_HOLD: int = 3
const CHARGE_HOLD: int = 40
const ATTACK_REST: int = 14
const JUMP_HOLD: int = 10
## Ticks del salto en los que ya no se mantiene el boton (salto corto).
const JUMP_RELEASE: int = 5
const ABILITY_REST_MIN: int = 150
const ABILITY_REST_MAX: int = 330
const RETARGET_TICKS: int = 90
const MIN_HITS: int = 5
const BIG_HIT: float = 9.0

var _main: Main = null
var _pilots: Array[Pilot] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _phase: StringName = &"join"
var _phase_tick: int = 0
var _played: int = 0
var _hits: int = 0
var _kos: int = 0
var _last_percent: Dictionary[int, float] = { }
var _tick: int = 0
## Ticks (desde que arranca el escenario) de cada KO y de cada golpe fuerte (BIG_HIT % o mas): sirven para
## buscar en el video los mejores momentos (con Movie Maker, segundo del video = tick / 120).
var _ko_ticks: Array[int] = []
var _big_ticks: Array[int] = []


class Pilot:
	extends InputProvider

	var move: Vector2 = Vector2.ZERO
	var aim: Vector2 = Vector2.RIGHT
	var held: Dictionary[StringName, bool] = { }
	## Estado del piloto.
	var target: int = -1
	var attack_left: int = 0
	var attack_rest: int = 0
	var jump_left: int = 0
	var ability_rest: int = 120
	var last_x: float = 0.0
	var stuck: int = 0


	func poll(into: PlayerInput, _poll_tick: int) -> void:
		into.move = move
		into.aim = aim
		for button: StringName in PlayerInput.BUTTONS:
			var on: bool = held.get(button, false)
			into.set_held(button, on)


func max_ticks() -> int:
	return WAIT_TICKS * 3 + PLAY_TICKS


func setup() -> void:
	_main = get_tree().current_scene as Main
	_rng.seed = seed_value
	(_main.get_node("CameraRig") as CameraRig).auto_group = true
	GameFeel.slowmo_enabled = true
	if not LevelLoader.has_level(seed_value):
		finish(false, "no existe el mapa %d" % seed_value)
		return
	_main.start_local_game()
	var router: InputRouter = _main.get_router()
	for local_index: int in PLAYERS:
		var pilot: Pilot = Pilot.new()
		pilot.ability_rest = _rng.randi_range(60, ABILITY_REST_MAX)
		_pilots.append(pilot)
		if not router.bind_script(local_index, pilot):
			finish(false, "no se pudo enlazar el piloto %d" % local_index)
			return
		PlayerRegistry.request_add_player(local_index)
	MatchState.percent_changed.connect(_on_percent)
	MatchState.player_ko.connect(_on_ko)


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	match _phase:
		&"join":
			if PlayerRegistry.get_player_count() == PLAYERS:
				for player_id: int in PLAYERS:
					PlayerRegistry.request_set_ready(player_id, true)
				_go(&"ready", tick)
			elif tick - _phase_tick > WAIT_TICKS:
				finish(false, "no entran los 4 jugadores")
		&"ready":
			if PlayerRegistry.are_all_ready():
				var referee: MatchReferee = _main.get_referee()
				referee.stocks_per_player = Protocol.MAX_STOCKS
				referee.time_limit_s = 0
				if not _main.get_round_flow().host_start_match(seed_value):
					finish(false, "no empieza la partida en el mapa %d" % seed_value)
					return
				_go(&"start", tick)
			elif tick - _phase_tick > WAIT_TICKS:
				finish(false, "no estan todos listos")
		&"start":
			if MatchState.phase == MatchState.Phase.PLAYING:
				_go(&"play", tick)
			elif tick - _phase_tick > WAIT_TICKS:
				finish(false, "no empieza la ronda")
		&"play":
			_drive()
			_played += 1
			if _played >= PLAY_TICKS:
				metrics["hits"] = _hits
				metrics["kos"] = _kos
				metrics["ko_ticks"] = _ko_ticks
				metrics["big_hit_ticks"] = _big_ticks
				metrics["map"] = seed_value
				finish(_hits >= MIN_HITS, "" if _hits >= MIN_HITS else "solo %d golpes" % _hits)


func _go(phase: StringName, tick: int) -> void:
	_phase = phase
	_phase_tick = tick


## Cada vez que sube el % de alguien es un golpe que ha entrado.
func _on_percent(player_id: int, percent: float) -> void:
	var before: float = _last_percent.get(player_id, 0.0)
	if percent > before:
		_hits += 1
		if percent - before >= BIG_HIT:
			_big_ticks.append(_tick)
	_last_percent[player_id] = percent


func _on_ko(_ko: Protocol.KoEvent) -> void:
	_kos += 1
	_ko_ticks.append(_tick)


## Un tick de los cuatro pilotos.
func _drive() -> void:
	var spawner: SpawnManager = _main.get_node("SpawnManager") as SpawnManager
	var alive: PackedInt32Array = spawner.get_spawned_ids()
	var level: Level = _main.get_level()
	var bounds: Rect2 = level.get_bounds() if level != null else Rect2(-1000, -1000, 2000, 2000)
	for player_id: int in PLAYERS:
		var pilot: Pilot = _pilots[player_id]
		if not alive.has(player_id):
			_release(pilot)
			continue
		var me: Vector2 = spawner.get_player_center(player_id)
		if pilot.target < 0 or not alive.has(pilot.target) or _rng.randi() % RETARGET_TICKS == 0:
			pilot.target = _nearest(player_id, me, alive, spawner)
		if pilot.target < 0:
			_release(pilot)
			continue
		var other: Vector2 = spawner.get_player_center(pilot.target)
		var gap: Vector2 = other - me
		pilot.aim = gap.normalized() if gap.length() > 1.0 else Vector2.RIGHT
		_steer(pilot, me, gap, bounds)
		_fight(pilot, gap)


func _nearest(player_id: int, me: Vector2, alive: PackedInt32Array, spawner: SpawnManager) -> int:
	var best: int = -1
	var best_gap: float = INF
	for other: int in alive:
		if other == player_id:
			continue
		var gap: float = me.distance_to(spawner.get_player_center(other))
		if gap < best_gap:
			best_gap = gap
			best = other
	return best


## Andar hacia el rival (sin acercarse del todo), saltar si esta arriba o si se ha quedado atascado, y
## volver hacia el centro si esta cerca del borde del nivel.
func _steer(pilot: Pilot, me: Vector2, gap: Vector2, bounds: Rect2) -> void:
	var wanted: float = signf(gap.x) if absf(gap.x) > MELEE_X * 0.6 else 0.0
	if me.x < bounds.position.x + EDGE_MARGIN:
		wanted = 1.0
	elif me.x > bounds.end.x - EDGE_MARGIN:
		wanted = -1.0
	pilot.move = Vector2(wanted, 0.0)
	pilot.stuck = pilot.stuck + 1 if absf(me.x - pilot.last_x) < 0.5 and wanted != 0.0 else 0
	pilot.last_x = me.x
	if pilot.jump_left > 0:
		pilot.jump_left -= 1
	elif gap.y < -UP_JUMP or pilot.stuck > 20 or _rng.randi() % 240 == 0:
		pilot.jump_left = JUMP_HOLD
		pilot.stuck = 0
	pilot.held[&"jump"] = pilot.jump_left > JUMP_RELEASE


## Golpes (jab o cargado) de cerca, disparo o golpe de lejos, y la habilidad a media distancia.
func _fight(pilot: Pilot, gap: Vector2) -> void:
	var near: bool = absf(gap.x) < MELEE_X and absf(gap.y) < MELEE_Y
	if pilot.attack_left > 0:
		pilot.attack_left -= 1
		pilot.held[&"attack"] = pilot.attack_left > 0
		if pilot.attack_left == 0:
			pilot.attack_rest = ATTACK_REST + _rng.randi_range(0, 20)
	elif pilot.attack_rest > 0:
		pilot.attack_rest -= 1
		pilot.held[&"attack"] = false
	elif near or (gap.length() < SHOOT_MAX and _rng.randi() % 50 == 0):
		pilot.attack_left = CHARGE_HOLD if _rng.randi() % 3 == 0 else JAB_HOLD
		pilot.held[&"attack"] = true
	if pilot.ability_rest > 0:
		pilot.ability_rest -= 1
		pilot.held[&"ability"] = false
	elif gap.length() > ABILITY_MIN and gap.length() < ABILITY_MAX:
		pilot.held[&"ability"] = true
		pilot.ability_rest = _rng.randi_range(ABILITY_REST_MIN, ABILITY_REST_MAX)


func _release(pilot: Pilot) -> void:
	pilot.move = Vector2.ZERO
	pilot.held.clear()
	pilot.attack_left = 0
	pilot.jump_left = 0
