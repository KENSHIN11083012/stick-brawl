extends Scenario
## Armas que caen del cielo, por el camino de verdad (Main, lobby, RoundFlow, WeaponAuthority). El
## mismo guion corre en local y en red 1+1 (y con mala red): una partida de dos rondas, la primera
## de ROUND_ONE_MS y la segunda corta, con los jugadores quietos. El host es quien suelta las armas;
## todos anotan lo mismo y tools\run_net_pair.ps1 lo compara.
##
##   sin argumentos de red   partida local con dos jugadores (KB1 y KB2). Semillas 1 a 3: el azar
##                           del host cambia con la semilla. Semilla 4: sin partida, suelta
##                           armas sobre los 6 niveles (ver _run_levels). Semilla 5: lo mismo sobre
##                           los mapas del catalogo, y vigila que ningun arma quieta se quede
##                           flotando cuando lo que la sostiene desaparece o se va. Semilla 6: lo
##                           mismo que la 5 con todas las armas del juego, una tras otra (cada una
##                           con su margen a los bordes), en vez de solo pistolas. Semillas 500 + N y
##                           600 + N: lo mismo que la 5 y que la 6, solo con los mapas del tema N
##                           (LevelTheme.Id): es lo que corre el gate, un tema por semilla
##   --host / --join=...     lo mismo en red; cada proceso aporta un jugador
##
## Que se comprueba en la partida:
##   - la primera arma aparece a los 8 s de empezar la ronda (hora de red) en todos los procesos,
##     con el mismo numero y tipo; el registro de apariciones (hora, numero, tipo, x) es identico;
##   - entre un intento y el siguiente pasan entre 8 y 12 s; nunca hay mas de 3 sueltas (se mira en
##     cada tick en el host y en cada frame en los demas). Cuando un intento no suelta nada por
##     estar el maximo, el host quita la mas vieja: el siguiente intento vuelve a soltar;
##   - cada arma cae sobre suelo, no lo atraviesa y se queda quieta (congelada) a menos de 3 s de
##     tocarlo; desde entonces no viaja mas estado de ella;
##   - en los demas procesos el arma dibujada sigue al cuerpo del host (lo cruza el lanzador con las
##     trazas, a la misma hora de red) y, ya quieta, esta donde dijo el host;
##   - entre rondas y al volver al lobby no queda ningun arma, y bajo World hay los mismos nodos
##     que antes de la partida. Los numeros de arma no se repiten de una ronda a otra.
##
## El guion es una corrutina que avanza un paso cada vez que el harness llama a step().

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const LEVEL_MODE_SEED: int = 4
## Semilla del modo de niveles que recorre los mapas del catalogo (data/maps) en vez de los 6 de escena.
const CATALOG_MODE_SEED: int = 5
## Semilla del modo de catalogo que suelta todas las armas del juego, una tras otra.
const ALL_WEAPONS_SEED: int = 6
## Semillas que recorren solo los mapas de un tema (LevelTheme.Id): THEME_SEED_BASE + N con pistolas
## (como la 5) y ALL_WEAPONS_THEME_BASE + N con todas las armas (como la 6). Como en maps_smoke, el
## gate reparte el catalogo por temas.
const THEME_SEED_BASE: int = 500
const ALL_WEAPONS_THEME_BASE: int = 600
## Ticks que puede llevar un mapa del catalogo: soltar las armas (240), que se asienten (hasta
## LEVEL_WAIT_TICKS) y vigilarlas (WATCH_TICKS), con margen.
const LEVEL_BUDGET_TICKS: int = 2200
## Un arma que no se queda quieta porque va encima de una pieza que se mueve (un ascensor, una cinta,
## una giratoria) vale como asentada si lleva RIDE_TICKS ticks seguidos apoyada en esa pieza y
## moviendose con ella (su velocidad, a RIDE_SPEED_TOLERANCE px/s o menos de la del suelo que pisa).
const RIDE_TICKS: int = 60
const RIDE_SPEED_TOLERANCE: float = 60.0
## (Semilla 5) Despues de asentarse, cuanto se vigila cada mapa (ticks: mas que un ciclo entero de una
## plataforma fantasma, 5 s) y cuantos ticks seguidos puede estar un arma quieta sin nada debajo antes
## de que cuente como flotando (lo que tarda el host en mirarla y despertarla, con margen).
const WATCH_TICKS: int = 720
const MAX_UNSUPPORTED_TICKS: int = 3 * WeaponAuthority.SUPPORT_CHECK_TICKS
const ROUND_ONE_MS: int = 60000
## Lo que puede faltarle al reloj de red de un cliente para la hora de cierre de la ronda cuando le llega
## el cierre del host (desajuste admitido entre los relojes de dos procesos).
const ROUND_CLOCK_SLACK_MS: int = 40
const ROUND_TWO_MS: int = 11000
const SHORT_PAUSE_MS: int = 1500
const LINGER_TICKS: int = 240
const SETTLE_LOBBY_TICKS: int = 90
const FIRST_SPAWN_MS: int = 8000
## Lo que puede tardar un arma en verse desde su hora (ms de red).
const MAX_APPEAR_ERROR_MS: int = 100
## Ticks desde que toca el suelo hasta que debe estar quieta (3 s).
const MAX_SETTLE_TICKS: int = 360
## Lo que puede separarse la base de un arma quieta de la pieza sobre la que descansa (px).
const MAX_REST_GAP: float = 3.0
## Lo que puede separarse un arma ya quieta de donde el host dijo que quedo (px).
const MAX_REST_ERROR: float = 2.0
const MIN_SPAWNS_ROUND_ONE: int = 4
const WALL_WRAP_MS: float = 100000000.0
## Puntos por fila de traza: el formato de las trazas de los jugadores (11 segmentos).
const TRACE_POINTS: int = 11
const TRACE_ARM: float = 12.0
## (Niveles) Armas por nivel, ticks entre una y otra y lo que se espera a que se asienten todas.
const LEVEL_DROPS: int = 12
const LEVEL_DROP_SPACING_TICKS: int = 20
const LEVEL_WAIT_TICKS: int = 900

var _main: Main = null
var _spawner: SpawnManager = null
var _join: DeviceJoin = null
var _flow: RoundFlow = null
var _loader: LevelLoader = null
var _weapons: WeaponAuthority = null
var _relay: RagdollRelay = null
var _world: Node = null
var _entities: Node = null
var _role: String = "local"
var _tick: int = 0
var _leaving: bool = false
var _start_ms: int = 0
var _world_nodes_at_start: int = 0
var _spawn_log: PackedStringArray = PackedStringArray()
var _rest_log: PackedStringArray = PackedStringArray()
var _gone_log: PackedStringArray = PackedStringArray()
var _spawn_offsets: Array[int] = []
var _appear_errors: Array[int] = []
var _max_loose_seen: int = 0
var _seen_ids: Dictionary[int, bool] = { }
var _round_first_ids: Array[int] = []
## (Host) Hora de cada intento de soltar un arma, desde el inicio de su ronda.
var _attempts: Array[int] = []
var _last_next_ms: int = WeaponSpawner.NO_TIME
var _skips_handled: int = 0
## (Host) Por arma: ticks desde que toca el suelo hasta que se queda quieta.
var _settle_ticks: Dictionary[int, int] = { }
var _entries_at_rest: Dictionary[int, int] = { }
var _packets_last_tick: int = 0
var _moving_last_tick: bool = false
var _quiet_packets: int = 0
## Donde dijo el host que quedo cada arma, y cuantas se comprobaron ya quietas en este proceso.
var _rest_positions: Dictionary[int, Vector2] = { }
var _rest_checked: Dictionary[int, bool] = { }
var _worst_rest_error: float = 0.0
## Trazas: lo que simula este proceso (una fila por tick) y lo que dibuja de otro (una por frame).
var _owned: Dictionary[String, Array] = { }
var _mirrored: Dictionary[String, Array] = { }
var _problems: PackedStringArray = PackedStringArray()
## (Semilla 5) Mas ticks seguidos que un arma quieta paso sin nada debajo.
var _worst_unsupported: int = 0
## (Catalogo) Ticks seguidos que cada arma lleva viajando sobre una pieza que se mueve, armas que se
## han visto asi (pueden acabar fuera del nivel), y cuantas acabaron viajando o fuera del nivel.
var _riding_ticks: Dictionary[int, int] = { }
var _carried: Dictionary[int, bool] = { }
var _riding_seen: int = 0
var _carried_off: int = 0


func max_ticks() -> int:
	if _is_catalog_mode():
		return 2000 + LEVEL_BUDGET_TICKS * _get_catalog_levels().size()
	return 12600


func setup() -> void:
	_main = get_tree().current_scene as Main
	_spawner = _main.get_node("SpawnManager") as SpawnManager
	_weapons = _main.get_node("WeaponAuthority") as WeaponAuthority
	_relay = _main.get_node("RagdollRelay") as RagdollRelay
	_join = _main.get_device_join()
	_flow = _main.get_round_flow()
	_loader = _main.get_level_loader()
	_world = _main.get_node("World")
	_entities = _world.get_node("Entities")
	_world_nodes_at_start = _count_nodes(_world)
	# Despues de WeaponAuthority: la traza recoge lo que se dibuja en este mismo frame.
	process_priority = 100
	_weapons.spawning_enabled = true
	# Aqui solo se mira como caen: nadie recoge nada aunque le caiga encima.
	_weapons.auto_pickup_enabled = false
	_weapons.get_spawner().set_seed(seed_value * 7919 + 13)
	_weapons.weapon_announced.connect(_on_weapon_announced)
	_weapons.weapon_appeared.connect(_on_weapon_appeared)
	_weapons.weapon_rested.connect(_on_weapon_rested)
	_weapons.weapon_gone.connect(_on_weapon_gone)
	MatchState.phase_changed.connect(_on_phase_changed)
	NetManager.session_ended.connect(_on_session_ended)
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		_main.start_from_args()
		_role = "host" if CmdArgs.has_flag("host") else "client"
	elif seed_value >= LEVEL_MODE_SEED:
		_role = "levels"
	else:
		_main.start_local_game()
	if _role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif _role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	metrics["role"] = _role
	if _role == "levels":
		_run_levels()
	else:
		_run()


func step(tick: int) -> void:
	_tick = tick
	if is_done():
		return
	if _role != "levels":
		_check_tick()
	stepped.emit()


func _process(_delta: float) -> void:
	if is_done() or _role == "levels":
		return
	_max_loose_seen = maxi(_max_loose_seen, _weapons.get_loose_count())
	if _weapons.get_loose_count() > WeaponAuthority.MAX_LOOSE:
		_expect_once("mas de %d armas sueltas a la vez" % WeaponAuthority.MAX_LOOSE)
	if NetManager.is_host():
		return
	# Lo que se dibuja de cada arma que simula el host, con la hora de red que se muestra.
	var render_ms: float = float(_weapons.get_render_ms())
	for weapon_id: int in _weapons.get_weapon_ids():
		var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
		if node == null:
			continue
		if node.is_resting():
			_check_rest_position(weapon_id, node.get_shown_center())
		else:
			var rows: Array = _mirrored.get_or_add("w%d" % weapon_id, [])
			rows.append(_make_row(render_ms, node.get_shown_center(), node.get_shown_angle()))

# --- Guion de la partida ---


func _run() -> void:
	if _role == "client":
		await _wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	await _join_own_players()
	if _role != "client":
		_flow.rounds_per_match = 2
		_flow.round_end_ms = SHORT_PAUSE_MS
		_flow.match_end_ms = SHORT_PAUSE_MS
		var wanted: int = PlayerRegistry.get_local_player_ids().size()
		wanted += CmdArgs.get_int("expect-peers", 0)
		await _wait_until(_all_ready.bind(wanted), WAIT_TICKS, "los jugadores listos en el lobby")
		_expect(_flow.host_start_match(), "el host no pudo empezar la partida")
	await _play_round(1, ROUND_ONE_MS)
	_check_round_one()
	await _play_round(2, ROUND_TWO_MS)
	await _wait_until(_is_phase.bind(MatchState.Phase.LOBBY), WAIT_TICKS, "volver al lobby")
	_check_empty_world("en el lobby")
	# Detras del cambio de fase aun llega el registro con nadie "listo": se espera a que este todo.
	await _wait(SETTLE_LOBBY_TICKS)
	_expect(
		_count_nodes(_world) == _world_nodes_at_start,
		"bajo World hay %d nodos (al arrancar, %d)" % [_count_nodes(_world), _world_nodes_at_start],
	)
	_record_final()
	if _role == "client":
		await _wait(LINGER_TICKS)
	elif _role == "host":
		await _wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	_close()


## Una ronda: espera a que empiece, la deja correr `length_ms` de hora de red y el host la cierra.
func _play_round(round_number: int, length_ms: int) -> void:
	await _wait_until(_is_round_playing.bind(round_number), WAIT_TICKS * 2, "que empiece la ronda")
	_start_ms = MatchState.start_time_ms
	_last_next_ms = WeaponSpawner.NO_TIME
	var first_index: int = _spawn_offsets.size()
	while _round_clock_ms() < length_ms:
		if MatchState.phase != MatchState.Phase.PLAYING:
			# El host cierra la ronda cuando su reloj llega a la hora. A quien lee un reloj de red unos ms
			# por detras le llega el cierre antes de que el suyo la alcance: si falta menos que el
			# desajuste entre relojes que admite el resto de pares (StartSync, 40 ms), es a su hora.
			var missing_ms: int = length_ms - _round_clock_ms()
			if _role != "client" or missing_ms > ROUND_CLOCK_SLACK_MS:
				await _abort(
					"la ronda %d se acabo antes de tiempo (faltaban %d ms)"
					% [round_number, missing_ms],
				)
			break
		await stepped
	_expect(
		_spawn_offsets.size() > first_index,
		"en la ronda %d no se anuncio ningun arma" % round_number,
	)
	if _spawn_offsets.size() > first_index:
		_expect(
			_spawn_offsets[first_index] == FIRST_SPAWN_MS,
			"la primera arma de la ronda %d se anuncio para los %d ms (se esperaban %d)"
			% [round_number, _spawn_offsets[first_index], FIRST_SPAWN_MS],
		)
	if _role != "client":
		_expect(_flow.host_end_round(), "el host no pudo cerrar la ronda %d" % round_number)
	await _wait_until(_is_not_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "el fin de ronda")


## Hora de la ronda (ms de red desde su inicio) tal como la lee este proceso. Con --clock-behind=<ms>
## (prueba de regresion) el que NO es el host la lee esos ms por detras, como un reloj de red mal
## sincronizado: a el le llega el cierre de la ronda que hace el host antes de que su reloj llegue.
func _round_clock_ms() -> int:
	var behind: int = 0 if NetManager.is_host() else CmdArgs.get_int("clock-behind", 0)
	return NetManager.now_ms() - _start_ms - behind


## Lo que se mira en cada tick de la partida.
func _check_tick() -> void:
	var loose: int = _weapons.get_loose_count()
	_max_loose_seen = maxi(_max_loose_seen, loose)
	if loose > WeaponAuthority.MAX_LOOSE:
		_expect_once("mas de %d armas sueltas a la vez" % WeaponAuthority.MAX_LOOSE)
	if not NetManager.is_host():
		return
	_watch_attempts()
	var time_ms: float = _relay.get_tick_time_ms()
	var moving: bool = false
	for weapon_id: int in _weapons.get_weapon_ids():
		var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
		if node == null:
			continue
		if node.is_resting():
			_check_rest_position(weapon_id, node.get_center())
			# Ninguna posicion de un arma viaja despues de quedarse quieta.
			if _weapons.get_entries_sent(weapon_id) != _entries_at_rest.get(weapon_id, -1):
				_expect_once("el arma %d siguio enviando estado ya quieta" % weapon_id)
			continue
		moving = true
		if NetManager.is_online():
			var rows: Array = _owned.get_or_add("w%d" % weapon_id, [])
			rows.append(_make_row(time_ms, node.get_center(), node.get_angle()))
	# Con todo quieto (en el tick anterior y en este) no puede haber salido ningun paquete de estado.
	var packets: int = _weapons.state_packets_sent
	if not moving and not _moving_last_tick:
		_quiet_packets += packets - _packets_last_tick
	_packets_last_tick = packets
	_moving_last_tick = moving
	# Con el maximo de sueltas un intento no suelta nada: el host quita la mas vieja ya quieta.
	if _weapons.spawns_skipped > _skips_handled:
		_skips_handled = _weapons.spawns_skipped
		for weapon_id: int in _weapons.get_weapon_ids():
			var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
			if node != null and node.is_resting():
				_weapons.host_remove_weapon(weapon_id)
				break


## (Host) Cada vez que el intento siguiente cambia de hora, acaba de pasar uno.
func _watch_attempts() -> void:
	var next_ms: int = _weapons.get_spawner().get_next_ms()
	if next_ms == _last_next_ms:
		return
	if _last_next_ms != WeaponSpawner.NO_TIME and next_ms != WeaponSpawner.NO_TIME:
		_attempts.append(_last_next_ms - _start_ms)
		var interval: int = next_ms - _last_next_ms
		_expect(
			interval >= WeaponSpawner.MIN_INTERVAL_MS and interval <= WeaponSpawner.MAX_INTERVAL_MS,
			"entre dos intentos pasan %d ms (debe estar entre %d y %d)"
			% [interval, WeaponSpawner.MIN_INTERVAL_MS, WeaponSpawner.MAX_INTERVAL_MS],
		)
	_last_next_ms = next_ms


func _check_round_one() -> void:
	_expect(
		_spawn_log.size() >= MIN_SPAWNS_ROUND_ONE,
		"en la primera ronda cayeron %d armas (se esperaban al menos %d)"
		% [_spawn_log.size(), MIN_SPAWNS_ROUND_ONE],
	)
	_expect(
		_max_loose_seen == WeaponAuthority.MAX_LOOSE,
		"el maximo de armas sueltas visto es %d (se esperaba llegar a %d y no pasar)"
		% [_max_loose_seen, WeaponAuthority.MAX_LOOSE],
	)
	if NetManager.is_host():
		_expect(_weapons.spawns_skipped >= 1, "ningun intento se quedo sin soltar por el maximo")
	metrics["spawns_round_one"] = _spawn_log.size()

# --- Senales de WeaponAuthority ---


func _on_weapon_announced(weapon_id: int) -> void:
	if _role == "levels":
		return
	var weapon: WeaponData = _weapons.get_weapon_data(weapon_id)
	var offset: int = _weapons.get_appear_ms(weapon_id) - MatchState.start_time_ms
	var record_x: float = _weapons.get_spawn_position(weapon_id).x
	_spawn_offsets.append(offset)
	_spawn_log.append(
		"r%d:%d:%d:%d:%.2f" % [MatchState.round_number, offset, weapon_id, weapon.id, record_x],
	)
	_expect(not _seen_ids.has(weapon_id), "el numero de arma %d se repite" % weapon_id)
	_seen_ids[weapon_id] = true
	if _round_first_ids.size() < MatchState.round_number:
		_round_first_ids.append(weapon_id)
	# Las apariciones van separadas al menos lo que un intento del siguiente.
	if _spawn_offsets.size() >= 2 and _spawn_log[-2].begins_with("r%d:" % MatchState.round_number):
		var gap: int = offset - _spawn_offsets[-2]
		_expect(
			gap >= WeaponSpawner.MIN_INTERVAL_MS,
			"dos armas aparecen con %d ms de diferencia (min %d)"
			% [gap, WeaponSpawner.MIN_INTERVAL_MS],
		)
	var level: Level = _loader.get_level()
	if level == null:
		_problems.append("se anuncio el arma %d sin nivel cargado" % weapon_id)
		return
	_expect(
		WeaponSpawner.is_over_ground(level.get_pieces(), record_x, WeaponSpawner.EDGE_MARGIN - 0.01),
		"el arma %d cae en x = %.1f, donde no hay suelo" % [weapon_id, record_x],
	)


func _on_weapon_appeared(weapon_id: int) -> void:
	if _role == "levels":
		return
	var error_ms: int = NetManager.now_ms() - _weapons.get_appear_ms(weapon_id)
	_appear_errors.append(error_ms)
	_expect(
		error_ms >= 0 and error_ms <= MAX_APPEAR_ERROR_MS,
		"el arma %d aparecio a %d ms de su hora (max %d)"
		% [weapon_id, error_ms, MAX_APPEAR_ERROR_MS],
	)
	_expect(
		MatchState.phase == MatchState.Phase.PLAYING
		or MatchState.phase == MatchState.Phase.ROUND_END,
		"el arma %d aparecio en la fase %s" % [weapon_id, MatchState.get_phase_name()],
	)


func _on_weapon_rested(weapon_id: int) -> void:
	var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
	if node == null:
		_problems.append("el arma %d se quedo quieta sin estar en el mundo" % weapon_id)
		return
	var rest: WeaponMessages.Rest = _weapons.get_rest(weapon_id)
	if _role == "levels" or rest == null:
		return
	_rest_positions[weapon_id] = rest.position
	_rest_log.append(
		"%d:%.2f,%.2f,%.3f" % [weapon_id, rest.position.x, rest.position.y, rest.rotation],
	)
	if NetManager.is_host():
		# En el host el aviso sale en el tick en que la congela: su cuerpo esta exactamente ahi.
		_entries_at_rest[weapon_id] = _weapons.get_entries_sent(weapon_id)
		_check_settled(weapon_id, node)
		_check_on_ground(weapon_id, node.get_center(), node.get_angle(), _loader.get_level())


func _on_weapon_gone(weapon_id: int, reason: int) -> void:
	_gone_log.append("%d:%d" % [weapon_id, reason])
	# En los mapas del catalogo una pieza que se mueve puede llevarse un arma fuera del nivel.
	if _is_catalog_mode() and _carried.has(weapon_id):
		return
	_expect(
		reason == WeaponMessages.GoneReason.REMOVED,
		"el arma %d desaparecio por el motivo %d (se salio del nivel)" % [weapon_id, reason],
	)


## El arma, ya quieta en este proceso, esta donde el host dijo que quedo.
func _check_rest_position(weapon_id: int, shown: Vector2) -> void:
	if not _rest_positions.has(weapon_id):
		_expect_once("el arma %d se ve quieta sin aviso del host" % weapon_id)
		return
	var error: float = shown.distance_to(_rest_positions[weapon_id])
	_worst_rest_error = maxf(_worst_rest_error, error)
	_rest_checked[weapon_id] = true
	if error > MAX_REST_ERROR:
		_expect_once(
			"el arma %d, ya quieta, esta a %.1f px de donde quedo (max %.0f)"
			% [weapon_id, error, MAX_REST_ERROR],
		)


## (Host) Del primer choque a quedarse quieta, como mucho MAX_SETTLE_TICKS.
func _check_settled(weapon_id: int, node: LooseWeapon) -> bool:
	var contact: int = node.get_first_contact_tick()
	if contact < 0:
		_problems.append("el arma %d se quedo quieta sin haber tocado nada" % weapon_id)
		return false
	var settle: int = node.get_rest_tick() - contact
	_settle_ticks[weapon_id] = settle
	if settle > MAX_SETTLE_TICKS:
		_problems.append(
			"el arma %d tardo %d ticks en quedarse quieta tras tocar el suelo (max %d)"
			% [weapon_id, settle, MAX_SETTLE_TICKS],
		)
		return false
	return true


## El arma quieta descansa sobre una pieza del nivel: ni la atraveso ni flota.
func _check_on_ground(weapon_id: int, center: Vector2, angle: float, level: Level) -> bool:
	if level == null:
		_problems.append("el arma %d se quedo quieta sin nivel" % weapon_id)
		return false
	var size: Vector2 = _weapons.get_weapon_data(weapon_id).body_size
	var half_height: float = (absf(sin(angle)) * size.x + absf(cos(angle)) * size.y) * 0.5
	var half_width: float = (absf(cos(angle)) * size.x + absf(sin(angle)) * size.y) * 0.5
	var bottom: float = center.y + half_height
	var best_gap: float = INF
	for piece: Level.Piece in level.get_pieces():
		var over: bool = (
			center.x >= piece.rect.position.x - half_width
			and center.x <= piece.rect.end.x + half_width
		)
		if over:
			best_gap = minf(best_gap, absf(bottom - piece.rect.position.y))
	if best_gap > MAX_REST_GAP:
		_problems.append(
			"el arma %d quedo en (%.1f, %.1f) con la base a %.1f px de la pieza mas cercana (max %.0f)"
			% [weapon_id, center.x, center.y, best_gap, MAX_REST_GAP],
		)
		return false
	return true

# --- Fases ---


func _on_phase_changed(phase: int, _previous: int) -> void:
	if _role == "levels":
		return
	if phase == MatchState.Phase.COUNTDOWN:
		_check_empty_world("al empezar la ronda %d" % MatchState.round_number)


func _check_empty_world(moment: String) -> void:
	_expect(
		_weapons.get_weapon_ids().is_empty() and _entities.get_child_count() == 0,
		"%s quedan %d armas en la tabla y %d nodos en Entities"
		% [moment, _weapons.get_weapon_ids().size(), _entities.get_child_count()],
	)

# --- Medidas finales ---


func _record_final() -> void:
	var sim_on: bool = NetManager.is_online() and NetManager.get_net_sim().is_enabled()
	metrics["spawn_log"] = " ".join(_spawn_log)
	metrics["rest_log"] = " ".join(_rest_log)
	metrics["gone_log"] = " ".join(_gone_log)
	metrics["weapons_in_lobby"] = "'%s'" % _weapons.describe()
	metrics["registry"] = PlayerRegistry.describe()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["net_sim"] = NetManager.get_net_sim().describe() if sim_on else "apagado"
	metrics["appear_error_ms"] = _appear_errors
	metrics["max_loose_seen"] = _max_loose_seen
	metrics["world_nodes"] = _count_nodes(_world)
	metrics["rest_checked"] = _rest_checked.size()
	metrics["worst_rest_error_px"] = snappedf(_worst_rest_error, 0.01)
	metrics["ignored_events"] = _weapons.ignored_events
	_expect(_weapons.ignored_events == 0, "%d eventos de armas no valian" % _weapons.ignored_events)
	_expect(
		_round_first_ids.size() == 2 and _round_first_ids[1] > _round_first_ids[0],
		"los numeros de arma de la segunda ronda no siguen a los de la primera: %s"
		% str(_round_first_ids),
	)
	_expect(
		_rest_checked.size() >= MIN_SPAWNS_ROUND_ONE - 1,
		"solo se comprobaron %d armas ya quietas" % _rest_checked.size(),
	)
	if NetManager.is_host():
		_record_host()
	else:
		_record_mirror(sim_on)
	_write_traces()


func _record_host() -> void:
	metrics["attempts_ms"] = _attempts
	metrics["spawn_attempts"] = _weapons.spawn_attempts
	metrics["spawns_skipped"] = _weapons.spawns_skipped
	metrics["settle_ticks"] = _settle_ticks.values()
	metrics["state_packets_sent"] = _weapons.state_packets_sent
	metrics["state_entries_sent"] = _weapons.state_entries_sent
	metrics["kink_packets_sent"] = _weapons.kink_packets_sent
	metrics["packets_while_all_resting"] = _quiet_packets
	_expect(
		_quiet_packets == 0,
		"salieron %d paquetes de estado con todas las armas quietas" % _quiet_packets,
	)
	_expect(_settle_ticks.size() >= MIN_SPAWNS_ROUND_ONE - 1, "no se asentaron bastantes armas")
	if NetManager.is_online():
		_expect(_weapons.state_packets_sent > 0, "el host no envio estado de ninguna arma")
	else:
		_expect(_weapons.state_packets_sent == 0, "en local no debe viajar estado de armas")
	_expect(_mirrored.is_empty(), "el host no dibuja armas de otro")


func _record_mirror(sim_on: bool) -> void:
	var underrun: float = 0.0
	if _weapons.mirror_frames > 0:
		underrun = 100.0 * _weapons.mirror_underrun_frames / _weapons.mirror_frames
	metrics["state_packets_received"] = _weapons.state_packets_received
	metrics["state_entries_applied"] = _weapons.state_entries_applied
	metrics["state_entries_early"] = _weapons.state_entries_early
	metrics["mirror_underrun_percent"] = snappedf(underrun, 0.01)
	metrics["mirror_delay_ms"] = _weapons.get_delay_ms()
	metrics["rejected_malformed"] = _relay.rejected_malformed
	_expect(_weapons.state_packets_received > 0, "no llego estado de ninguna arma")
	_expect(_weapons.state_packets_malformed == 0, "llegaron paquetes de armas que no valen")
	_expect(
		_relay.rejected_malformed == 0,
		"RagdollRelay conto paquetes malformados (los de armas no son suyos)",
	)
	if not sim_on:
		_expect(
			_weapons.state_entries_early == 0,
			"%d posiciones llegaron antes que su arma sin mala red" % _weapons.state_entries_early,
		)


## Trazas para tools\_traces.ps1, con el formato de las de los jugadores: {"role", "owned",
## "puppets"}; cada fila [hora de red, hora del sistema, x0, y0, ...] con TRACE_POINTS puntos.
func _write_traces() -> void:
	var out_path: String = CmdArgs.get_string("out")
	if out_path.is_empty() or not NetManager.is_online():
		return
	var path: String = out_path.trim_suffix(".json") + ".trace.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_problems.append("no se pudo escribir %s" % path)
		return
	file.store_string(JSON.stringify({ "role": _role, "owned": _owned, "puppets": _mirrored }))
	file.close()


## Dos puntos del arma (el centro y un extremo, para que el giro tambien cuente), repetidos hasta
## llenar la fila.
func _make_row(time_ms: float, center: Vector2, angle: float) -> Array:
	var row: Array = [snappedf(time_ms, 0.01), _wall_ms()]
	var tip: Vector2 = center + Vector2(TRACE_ARM, 0.0).rotated(angle)
	for index: int in TRACE_POINTS:
		var point: Vector2 = center if index % 2 == 0 else tip
		row.append(snappedf(point.x, 0.01))
		row.append(snappedf(point.y, 0.01))
	return row


func _wall_ms() -> float:
	return snappedf(fmod(Time.get_unix_time_from_system() * 1000.0, WALL_WRAP_MS), 0.1)

# --- Los 6 niveles (sin partida) ---


## (Semilla 5) Vigila WATCH_TICKS ticks que ningun arma quieta se quede flotando: si lo que la sostiene
## desaparece o se va, el host la despierta y vuelve a caer (puede acabar fuera del nivel: entonces
## desaparece, y eso vale).
func _watch_support(level_id: int, ids: Array[int]) -> void:
	var unsupported: Dictionary[int, int] = { }
	var worst: int = 0
	for tick: int in WATCH_TICKS:
		await stepped
		for weapon_id: int in ids:
			var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
			if node == null or not node.is_resting() or _weapons.has_support(node):
				unsupported[weapon_id] = 0
				continue
			unsupported[weapon_id] = unsupported.get(weapon_id, 0) + 1
			worst = maxi(worst, unsupported[weapon_id])
			if unsupported[weapon_id] == MAX_UNSUPPORTED_TICKS + 1:
				_problems.append(
					"nivel %d: el arma %d flota en %s (quieta y sin nada debajo %d ticks)"
					% [level_id, weapon_id, node.get_center(), MAX_UNSUPPORTED_TICKS + 1],
				)
	_worst_unsupported = maxi(_worst_unsupported, worst)


## Semillas que recorren los mapas del catalogo (5: pistolas; 6: todas las armas; y las de tema).
func _is_catalog_mode() -> bool:
	return seed_value == CATALOG_MODE_SEED or seed_value == ALL_WEAPONS_SEED or _get_theme() >= 0


## Verdadero si esta semilla suelta todas las armas del juego (la 6 y las de tema 600 + N).
func _drops_all_weapons() -> bool:
	return seed_value == ALL_WEAPONS_SEED or seed_value >= ALL_WEAPONS_THEME_BASE


## Tema de una semilla de tema (LevelTheme.Id), o -1 si la semilla no es de tema.
func _get_theme() -> int:
	for base: int in [THEME_SEED_BASE, ALL_WEAPONS_THEME_BASE]:
		var theme: int = seed_value - base
		if theme >= 0 and theme < LevelTheme.COUNT:
			return theme
	return -1


## Mapas del catalogo que recorre esta semilla: todos (5 y 6) o los de su tema.
func _get_catalog_levels() -> PackedInt32Array:
	if _get_theme() >= 0:
		return LevelCatalog.get_theme_levels(_get_theme())
	return LevelCatalog.get_map_ids()


## El arma que toca soltar la `count`-esima vez (desde 0): una pistola, o con ALL_WEAPONS_SEED (o sus
## semillas de tema) todas las del juego por turno.
func _get_drop_kind(count: int) -> WeaponData:
	if not _drops_all_weapons():
		return ContentDB.get_weapon(ContentDB.WEAPON_PISTOL)
	var weapons: Array[WeaponData] = ContentDB.get_weapons()
	return weapons[count % weapons.size()]


## Niveles del modo de niveles: los 6 de escena (semilla 4) o los mapas del catalogo (semillas 5 y 6).
func _get_mode_levels() -> PackedInt32Array:
	if _is_catalog_mode():
		_expect(not LevelCatalog.get_map_ids().is_empty(), "el catalogo de mapas esta vacio")
		# Solo para medir: un mapa del catalogo (el gate los recorre por temas).
		if CmdArgs.get_int("only-level", -1) >= 0:
			return PackedInt32Array([CmdArgs.get_int("only-level", -1)])
		return _get_catalog_levels()
	var ids: PackedInt32Array = PackedInt32Array()
	for level_id: int in LevelLoader.get_level_count():
		ids.append(level_id)
	return ids


## Carga cada nivel, suelta LEVEL_DROPS armas donde diga WeaponSpawner y espera a que se asienten:
## todas deben caer sobre suelo, quedarse quietas a tiempo sobre una pieza y ninguna salir del nivel.
func _run_levels() -> void:
	var spawner: WeaponSpawner = _weapons.get_spawner()
	var settle_worst: int = 0
	var dropped: int = 0
	var level_ids: PackedInt32Array = _get_mode_levels()
	for level_id: int in level_ids:
		_expect(_loader.load_level(level_id), "no se pudo cargar el nivel %d" % level_id)
		var level: Level = _loader.get_level()
		var pieces: Array[Level.Piece] = level.get_pieces()
		var ids: Array[int] = []
		for index: int in LEVEL_DROPS:
			var kind: WeaponData = _get_drop_kind(dropped + ids.size())
			var center: Vector2 = spawner.pick_drop_position(
				level,
				WeaponSpawner.get_drop_margin(kind),
			)
			_expect(
				WeaponSpawner.is_over_ground(pieces, center.x, WeaponSpawner.EDGE_MARGIN - 0.01),
				"nivel %d: x = %.1f no tiene suelo debajo" % [level_id, center.x],
			)
			_expect(
				level.blast_rect.has_point(center),
				"nivel %d: el arma apareceria fuera de la zona de muerte" % level_id,
			)
			if _is_catalog_mode():
				_check_not_into_hazard(level_id, level, pieces, center.x)
			ids.append(_weapons.host_spawn_weapon(kind.id, center, NetManager.now_ms()))
			await _wait(LEVEL_DROP_SPACING_TICKS)
		if _is_catalog_mode():
			_riding_ticks.clear()
			await _wait_until(_all_placed.bind(ids), LEVEL_WAIT_TICKS, "que se asienten las armas")
		else:
			await _wait_until(_all_resting.bind(ids), LEVEL_WAIT_TICKS, "que se asienten las armas")
		for weapon_id: int in ids:
			var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
			if node == null and _is_catalog_mode() and _carried.has(weapon_id):
				# Una pieza que se mueve (una cinta, una plataforma) se la llevo fuera del nivel.
				_carried_off += 1
				dropped += 1
				continue
			if node == null:
				_problems.append("nivel %d: el arma %d ya no existe" % [level_id, weapon_id])
				continue
			dropped += 1
			if _is_catalog_mode() and not node.is_resting():
				# Va encima de una pieza que se mueve y con ella (ver _is_riding).
				_riding_seen += 1
				continue
			if _is_catalog_mode() and _carried.has(weapon_id):
				# Viajo sobre una pieza que se mueve y luego se quedo quieta: lo que tardo no es el
				# asentarse de un arma en el suelo (MAX_SETTLE_TICKS no cuenta), pero si el apoyo.
				_riding_seen += 1
				_expect(
					_weapons.has_support(node),
					"nivel %d: el arma %d quedo quieta en %s sin nada debajo"
					% [level_id, weapon_id, node.get_center()],
				)
				continue
			if _check_settled(weapon_id, node):
				settle_worst = maxi(settle_worst, _settle_ticks[weapon_id])
			if _is_catalog_mode():
				# En los mapas del catalogo un arma puede quedarse sobre una pieza que se mueve o que
				# desaparece (no son piezas fijas del nivel): basta con que tenga algo debajo.
				_expect(
					_weapons.has_support(node),
					"nivel %d: el arma %d quedo quieta en %s sin nada debajo"
					% [level_id, weapon_id, node.get_center()],
				)
			else:
				_check_on_ground(weapon_id, node.get_center(), node.get_angle(), level)
		if _is_catalog_mode():
			await _watch_support(level_id, ids)
		for weapon_id: int in ids:
			if _weapons.has_weapon(weapon_id):
				_weapons.host_remove_weapon(weapon_id)
		_expect(
			_weapons.get_weapon_ids().is_empty(),
			"nivel %d: quedan armas en la tabla" % level_id,
		)
		_loader.unload_level()
		await _wait(2)
		_expect(_entities.get_child_count() == 0, "nivel %d: quedan nodos en Entities" % level_id)
	metrics["levels"] = level_ids.size()
	metrics["weapons_riding"] = _riding_seen
	metrics["weapons_carried_off"] = _carried_off
	metrics["weapons_woken"] = _weapons.weapons_woken
	metrics["worst_unsupported_ticks"] = _worst_unsupported
	metrics["weapons_dropped"] = dropped
	metrics["worst_settle_ticks"] = settle_worst
	metrics["gone_log"] = " ".join(_gone_log)
	_expect(
		dropped == level_ids.size() * LEVEL_DROPS,
		"se asentaron %d armas de %d" % [dropped, level_ids.size() * LEVEL_DROPS],
	)
	_expect(
		_count_nodes(_world) == _world_nodes_at_start,
		"bajo World hay %d nodos (al arrancar, %d)" % [_count_nodes(_world), _world_nodes_at_start],
	)
	_close()


## (Catalogo) Cada arma esta quieta, va encima de una pieza que se mueve y con ella desde hace
## RIDE_TICKS ticks, o una pieza que se mueve ya se la llevo fuera del nivel. Se llama una vez por tick.
func _all_placed(ids: Array[int]) -> bool:
	var placed: bool = true
	for weapon_id: int in ids:
		var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
		if node == null:
			placed = placed and not _weapons.has_weapon(weapon_id)
			continue
		if node.is_resting():
			_riding_ticks.erase(weapon_id)
			continue
		if _is_riding(node):
			_carried[weapon_id] = true
			_riding_ticks[weapon_id] = _riding_ticks.get(weapon_id, 0) + 1
		else:
			_riding_ticks[weapon_id] = 0
		placed = placed and _riding_ticks[weapon_id] >= RIDE_TICKS
	return placed


## Verdadero si el arma esta apoyada en una pieza que se mueve y se mueve con ella.
func _is_riding(node: LooseWeapon) -> bool:
	if not _weapons.has_support(node):
		return false
	var angle: float = node.get_angle()
	var half: Vector2 = node.data.body_size * 0.5
	var below: float = absf(sin(angle)) * half.x + absf(cos(angle)) * half.y
	var foot: Vector2 = node.get_center() + Vector2(0.0, below)
	var surface: MechSurface = MechSurface.find_at(foot)
	if surface == null:
		return false
	var moving: bool = (
		surface.get_velocity_at(foot).length() > 1.0 or node.get_linear_velocity().length() > 1.0
	)
	var off: float = (node.get_linear_velocity() - surface.get_velocity_at(foot)).length()
	return moving and off <= RIDE_SPEED_TOLERANCE


## (Catalogo) Comprobacion independiente de la del spawner: quien fuera a recoger el arma no estaria
## dentro de una trampa que hace dano (pinchos, lava, laser, sierra, laser de barrido, pendulo, paredes
## que aplastan): ninguna ocupa los HAZARD_CLEARANCE px por encima del suelo donde se posara.
func _check_not_into_hazard(
	level_id: int,
	level: Level,
	pieces: Array[Level.Piece],
	x: float,
) -> void:
	var landing: float = INF
	for piece: Level.Piece in pieces:
		if x >= piece.rect.position.x and x <= piece.rect.end.x:
			landing = minf(landing, piece.rect.position.y)
	for anchor: HazardAnchor in level.get_hazard_anchors():
		if not WeaponSpawner.HARMFUL_KINDS.has(anchor.kind):
			continue
		var rect: Rect2 = anchor.get_rect()
		var over: bool = x >= rect.position.x and x <= rect.end.x
		var near: bool = (
			rect.end.y >= landing - WeaponSpawner.HAZARD_CLEARANCE and rect.position.y <= landing
		)
		if over and near:
			_problems.append(
				"nivel %d: un arma cae en x = %.1f, en la columna de %s %s (suelo en y = %.0f)"
				% [level_id, x, HazardAnchor.get_name_of(anchor.kind), rect, landing]
			)


func _all_resting(ids: Array[int]) -> bool:
	for weapon_id: int in ids:
		var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
		# Un arma que ya no existe (se salio del nivel) no se espera: se informa despues.
		if node != null and not node.is_resting():
			return false
		if node == null and _weapons.has_weapon(weapon_id):
			return false
	return true

# --- Jugadores y esperas ---


func _join_own_players() -> void:
	_expect(_join.join_device(InputRouter.DeviceKind.KB1), "KB1 no pudo pedir su jugador")
	var own: int = 1
	if _role == "local":
		_expect(_join.join_device(InputRouter.DeviceKind.KB2), "KB2 no pudo pedir su jugador")
		own = 2
	await _wait_until(_own_players_are.bind(own), WAIT_TICKS, "tener jugador en el registro")
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _all_ready(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()


func _is_round_playing(round_number: int) -> bool:
	return (
		MatchState.phase == MatchState.Phase.PLAYING and MatchState.round_number == round_number
	)


func _is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func _is_not_phase(phase: int) -> bool:
	return MatchState.phase != phase


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _count_nodes(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += _count_nodes(child)
	return total


func _expect(condition: bool, problem: String) -> void:
	if not condition:
		_problems.append(problem)


## Lo que se comprueba en cada tick o frame se apunta una sola vez.
func _expect_once(problem: String) -> void:
	if not _problems.has(problem):
		_problems.append(problem)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	_problems.append("la sesion termino cuando no tocaba: %s" % reason)
	_close()


func _wait(ticks: int) -> void:
	for tick: int in ticks:
		await stepped


func _wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await _abort(
				"tiempo agotado esperando %s: fase %s, armas '%s'"
				% [what, MatchState.describe(), _weapons.describe()],
			)
		await stepped
		waited += 1


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func _abort(problem: String) -> void:
	_problems.append(problem)
	_close()
	await parked


func _close() -> void:
	if is_done():
		return
	_leaving = true
	NetManager.leave()
	finish(_problems.is_empty(), "; ".join(_problems))
