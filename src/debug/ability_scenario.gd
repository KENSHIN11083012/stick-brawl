class_name AbilityScenario
extends Scenario
## Base de los escenarios de las habilidades de color (sc_ability_*): lo comun para probar una
## habilidad por el camino de verdad (Main, lobby, RoundFlow, nivel de prueba, AbilityAuthority,
## CombatAuthority), igual en local y en red:
##
##   sin argumentos de red   partida local con dos jugadores (KB1 y KB2)
##   --host / --join=...     en red, un jugador por proceso
##   --user=<id> --rival=<id>   quien usa la habilidad y quien hace de rival (por defecto 0 y 1)
##   --plan=shot                guion corto para una captura (con ventana): la camara se acerca y
##                              la habilidad se usa en el tick SHOT_ACTION_TICK del escenario, para
##                              pedir la captura unos ticks despues (run_scene.ps1 -ShotTick)
##
## El que usa la habilidad entra con el color de esa habilidad y el rival con otro. Cada proceso
## maneja solo a sus jugadores, con entradas de guion, y todo va por la hora de red desde el inicio
## de la ronda (la misma en todos): el guion de cada escenario (run_plan) corre igual en todos los
## procesos y cada uno hace solo lo que le toca (lo de sus jugadores; el host, ademas, las
## reapariciones). Semillas pares: todo espejado (`side` = -1).
##
## El nivel de prueba: suelo de x = -600 a 600 con la parte de arriba en y = 0 (la cadera de quien
## esta de pie queda en y = -56) y dos plataformas atravesables de x = +-190 a +-470 con la parte de
## arriba en y = -160.

signal stepped
signal parked

const EXIT_TIMEOUT: int = 13
const WAIT_TICKS: int = 1200
const TICK_MS: float = 1000.0 / 120.0
const RESULT_NAMES: PackedStringArray = ["?", "HIT", "PARRIED", "REFLECTED", "VOID"]
const BUTTON_ABILITY: StringName = &"ability"
const BUTTON_JUMP: StringName = &"jump"
const BUTTON_BLOCK: StringName = &"block"
const TAP_TICKS: int = 2
const PLAYERS: int = 2
## Altura de la cadera de quien esta de pie en el suelo del nivel de prueba, y sobre una plataforma.
const STAND_Y: float = -56.0
const PLATFORM_STAND_Y: float = -216.0
## Un stickman recien colocado o reaparecido necesita un momento para asentarse.
const SETTLE_MS: int = 700
const LINGER_TICKS: int = 240
const PEAK_SEPARATION: float = 6.0
const PLAN_SHOT: String = "shot"
## Tick del escenario en el que el guion de captura usa la habilidad (la ronda ya ha empezado).
const SHOT_ACTION_TICK: int = 700
## Encuadre de la captura: 2x sobre el centro del nivel de prueba.
const SHOT_FRAME: Rect2 = Rect2(-320.0, -270.0, 640.0, 360.0)
## "De pie otra vez": en el suelo, con la cadera a su altura, el pecho derecho y casi parado.
const UPRIGHT_HIP_TOLERANCE: float = 10.0
const UPRIGHT_CHEST_RADIANS: float = 0.35
const UPRIGHT_SPEED: float = 80.0
## Lo que se hunde bajo la zona de muerte al jugador al que el guion le da un KO de verdad.
const KO_DEPTH: float = 150.0

var main_node: Main = null
var spawner: SpawnManager = null
var relay: RagdollRelay = null
var combat: CombatAuthority = null
var abilities: AbilityAuthority = null
var device_join: DeviceJoin = null
var flow: RoundFlow = null
var options: LobbyOptions = null
var lobby: Lobby = null
## "local", "host" o "client".
var role: String = "local"
## Mala red simulada: lo que depende de cuando llega cada mensaje se comprueba con mas margen.
var lag: bool = false
var user_id: int = 0
var rival_id: int = 1
## +1 o -1: las semillas pares espejan el guion.
var side: int = 1
var tick: int = 0
## Hora de red a la que empezo la ronda.
var start_ms: int = 0
var inputs: Dictionary[int, PlayerInput] = { }
var problems: PackedStringArray = PackedStringArray()
var peak_separation: float = 0.0
var invalid: bool = false
## Golpes confirmados, en todos los procesos: "numero:atacante>victima:RESULTADO:decimas".
var commit_log: PackedStringArray = PackedStringArray()
var commit_results: Array[int] = []
## Ids de ataque de los golpes aceptados por el host (en todos) y de los lanzamientos aplicados
## por este proceso a sus jugadores.
var confirmed_attacks: Array[int] = []
var applied_attacks: Array[int] = []
## Velocidad de lanzamiento (px/s) que traia cada golpe aplicado aqui.
var applied_launches: Array[Vector2] = []

var _leaving: bool = false
## Vida en la que debe estar cada jugador segun las reapariciones que ha pedido el guion.
var _expected_lives: Dictionary[int, int] = { }

# --- Lo que redefine cada escenario ---


## Color (0 amarillo, 1 rojo, 2 verde, 3 azul) con el que entra el que usa la habilidad.
func get_user_color() -> int:
	return 0


## Color del rival: cualquiera que no sea el del que usa la habilidad.
func get_rival_color() -> int:
	return (get_user_color() + 2) % Protocol.MAX_PLAYERS


## Nivel en el que se juega la ronda (LevelLoader.LEVEL_*). Por defecto, el de prueba.
func get_level_id() -> int:
	return LevelLoader.LEVEL_TEST


## (Corrutina) En el lobby, con los dos jugadores ya dentro y antes de marcarse listos.
func lobby_stage() -> void:
	pass


## (Corrutina) El guion, con la ronda ya en juego. Corre en todos los procesos.
func run_plan() -> void:
	pass


## (Corrutina) El guion de captura: colocar a los jugadores, esperar a SHOT_ACTION_TICK con
## wait_tick y usar la habilidad. No se comprueba nada: es para mirar el PNG.
func run_shot() -> void:
	pass


## Cada tick, antes de avanzar el guion: lo que haya que medir.
func on_tick() -> void:
	pass


## Al terminar el guion: medidas y comprobaciones propias del escenario.
func record() -> void:
	pass

# --- Arranque ---


func setup() -> void:
	main_node = get_tree().current_scene as Main
	spawner = main_node.get_node("SpawnManager") as SpawnManager
	relay = main_node.get_node("RagdollRelay") as RagdollRelay
	combat = main_node.get_node("CombatAuthority") as CombatAuthority
	abilities = main_node.get_abilities()
	device_join = main_node.get_device_join()
	flow = main_node.get_round_flow()
	options = main_node.get_lobby_options()
	# Despues de los conductores de los titeres: se mira lo que muestran en este mismo frame.
	process_priority = 100
	user_id = CmdArgs.get_int("user", 0)
	rival_id = CmdArgs.get_int("rival", 1)
	side = -1 if seed_value % 2 == 0 else 1
	metrics["side"] = side
	if CmdArgs.has_flag("host") or CmdArgs.has_flag("join"):
		main_node.start_from_args()
		role = "host" if CmdArgs.has_flag("host") else "client"
	else:
		main_node.start_local_game()
	lobby = main_node.get_lobby()
	if role == "host":
		if NetManager.mode != NetManager.Mode.HOSTING:
			finish(false, "Main no llego a hostear")
			return
		if not write_ready_file():
			return
	elif role == "client" and NetManager.mode != NetManager.Mode.CONNECTING:
		finish(false, "Main no empezo a conectarse")
		return
	lag = CmdArgs.has_flag("net-sim")
	metrics["role"] = role
	metrics["lag"] = lag
	NetManager.session_ended.connect(_on_session_ended)
	combat.hit_confirmed.connect(_on_hit_confirmed)
	combat.hit_applied.connect(_on_hit_applied)
	combat.hit_committed.connect(_on_hit_committed)
	_run()


func step(p_tick: int) -> void:
	tick = p_tick
	if is_done():
		return
	for player_id: int in inputs:
		inputs[player_id].end_tick()
	for player_id: int in PlayerRegistry.get_local_player_ids():
		var stickman: Stickman = spawner.get_stickman(player_id)
		if stickman == null:
			continue
		invalid = invalid or stickman.has_invalid_state()
		peak_separation = maxf(peak_separation, stickman.get_max_joint_separation())
	if start_ms != 0:
		on_tick()
	stepped.emit()


func _run() -> void:
	if role == "client":
		await wait_until(_is_client, WAIT_TICKS, "entrar en la sesion del host")
	# El primer jugador del host (o de la partida local) es el 0; el del cliente, el 1.
	var first_id: int = 1 if role == "client" else 0
	expect(
		device_join.join_device(InputRouter.DeviceKind.KB1, 0, _color_of(first_id)),
		"KB1 no pudo pedir su jugador",
	)
	var own_players: int = 1
	if role == "local":
		own_players = 2
		expect(
			device_join.join_device(InputRouter.DeviceKind.KB2, 0, _color_of(1)),
			"KB2 no pudo pedir su jugador",
		)
	await wait_until(_own_players_are.bind(own_players), WAIT_TICKS, "tener jugador")
	await wait_until(_players_are.bind(PLAYERS), WAIT_TICKS, "que entren los dos jugadores")
	for player_id: int in PlayerRegistry.get_player_ids():
		if PlayerRegistry.get_color_id(player_id) != _color_of(player_id):
			await abort(
				"el jugador %d tiene el color %d y debia tener el %d"
				% [player_id, PlayerRegistry.get_color_id(player_id), _color_of(player_id)],
			)
	await lobby_stage()
	for player_id: int in PlayerRegistry.get_local_player_ids():
		PlayerRegistry.request_set_ready(player_id, true)
	if role != "client":
		await wait_until(_all_ready.bind(PLAYERS), WAIT_TICKS, "los jugadores listos en el lobby")
		if not is_shot_plan():
			# Los guiones dan mas KO de los que aguanta una partida normal, y no van contra el
			# reloj. La captura se queda con las reglas de siempre (asi sale el HUD de verdad).
			main_node.get_referee().stocks_per_player = Protocol.MAX_STOCKS
			main_node.get_referee().time_limit_s = 0
		expect(flow.host_start_match(get_level_id()), "el host no pudo empezar la partida")
	await wait_until(is_phase.bind(MatchState.Phase.PLAYING), WAIT_TICKS, "que empiece la ronda")
	start_ms = MatchState.start_time_ms
	for player_id: int in PlayerRegistry.get_player_ids():
		_expected_lives[player_id] = spawner.get_life_id(player_id)
	for player_id: int in PlayerRegistry.get_local_player_ids():
		inputs[player_id] = PlayerInput.new()
		spawner.set_player_input(player_id, inputs[player_id])
	if is_shot_plan():
		frame_camera(SHOT_FRAME)
		await run_shot()
	else:
		# Con --frame=x,y,ancho,alto la camara se queda en ese rectangulo del mundo (grabar el guion de cerca).
		var framing: Rect2 = get_frame_arg()
		if framing.has_area():
			frame_camera(framing)
		await run_plan()
		_record_common()
		record()
	if role == "client":
		await wait(LINGER_TICKS)
	elif role == "host":
		await wait_until(_no_peers, WAIT_TICKS, "que se vayan los clientes")
	close()

# --- Herramientas del guion ---


func owns(player_id: int) -> bool:
	return PlayerRegistry.is_local(player_id)


func is_shot_plan() -> bool:
	return CmdArgs.get_string("plan") == PLAN_SHOT


## Rectangulo del mundo de --frame=x,y,ancho,alto (Rect2() si no se pide o no vale).
func get_frame_arg() -> Rect2:
	var parts: PackedStringArray = CmdArgs.get_string("frame").split(",")
	if parts.size() != 4:
		return Rect2()
	for part: String in parts:
		if not part.is_valid_float():
			return Rect2()
	return Rect2(parts[0].to_float(), parts[1].to_float(), parts[2].to_float(), parts[3].to_float())


## (Corrutina) Espera a que el escenario llegue a ese tick (contado desde que arranco).
func wait_tick(target: int) -> void:
	while tick < target:
		await stepped


## Stickman de un jugador si lo simula este proceso; si no, null.
func get_stickman(player_id: int) -> Stickman:
	return spawner.get_stickman(player_id)


func get_center(player_id: int) -> Vector2:
	return spawner.get_player_center(player_id)


## Controlador de la habilidad de un jugador de este proceso, o null.
func get_controller(player_id: int) -> AbilityController:
	return abilities.get_controller(player_id)


## Ms de red desde que empezo la ronda.
func now_ms() -> int:
	return NetManager.now_ms() - start_ms


## Pone hacia donde apunta un jugador de este proceso.
func set_aim(player_id: int, aim: Vector2) -> void:
	if inputs.has(player_id):
		inputs[player_id].aim = aim


func set_held(player_id: int, button: StringName, held: bool) -> void:
	if inputs.has(player_id):
		inputs[player_id].set_held(button, held)


## (Corrutina) Pulsa un boton de un jugador de este proceso durante `ticks` ticks y lo suelta.
## En los demas procesos solo espera lo mismo.
func press(player_id: int, button: StringName, ticks: int = TAP_TICKS) -> void:
	set_held(player_id, button, true)
	await wait(ticks)
	set_held(player_id, button, false)


## Lleva de golpe a un jugador de este proceso a ese sitio (la cadera) y lo deja quieto.
func place(player_id: int, hip: Vector2) -> void:
	var stickman: Stickman = get_stickman(player_id)
	if stickman == null:
		return
	stickman.teleport(hip - stickman.get_center())
	stickman.set_uniform_velocity(Vector2.ZERO)


## (Host) Hace reaparecer a un jugador en ese sitio: otra vida, con la habilidad lista y 0 %.
func host_respawn(player_id: int, hip: Vector2) -> void:
	if NetManager.is_host():
		spawner.host_spawn_player(player_id, hip)


## (Corrutina) Reaparicion pedida por el guion: el host hace reaparecer al jugador en ese sitio y
## todos los procesos esperan a verlo en su vida nueva. Cada proceso lleva la cuenta de las vidas
## por su lado (no mira la que hay al llegar aqui: el evento del host puede haberse adelantado).
func respawn(player_id: int, hip: Vector2) -> void:
	_expected_lives[player_id] = (_expected_lives.get(player_id, 0) + 1) % 256
	host_respawn(player_id, hip)
	await wait_until(
		has_reached_life.bind(player_id, _expected_lives[player_id]),
		WAIT_TICKS,
		"que reaparezca el jugador %d" % player_id,
	)


## (Corrutina) KO de verdad, por las reglas de la partida: quien simula al jugador lo saca de la
## zona de muerte, el arbitro (MatchReferee) le quita una vida y lo hace reaparecer
## MatchRules.RESPAWN_DELAY_MS despues, invencible MatchRules.INVINCIBLE_MS. Todos los procesos
## esperan a verlo en su vida nueva y ya invencible. Reaparece donde decide el arbitro.
func real_ko(player_id: int) -> void:
	_expected_lives[player_id] = (_expected_lives.get(player_id, 0) + 1) % 256
	if owns(player_id):
		var blast: Rect2 = main_node.get_referee().get_blast_rect()
		place(player_id, Vector2(blast.get_center().x, blast.end.y + KO_DEPTH))
	await wait_until(
		is_back_invincible.bind(player_id, _expected_lives[player_id]),
		WAIT_TICKS,
		"que el arbitro haga reaparecer al jugador %d" % player_id,
	)


## (Corrutina) El arbitro va a hacer reaparecer a un jugador que acaba de salir de la zona de
## muerte por su cuenta (lo lanzaron): todos esperan a verlo en su vida nueva y ya invencible.
func wait_real_respawn(player_id: int) -> void:
	_expected_lives[player_id] = (_expected_lives.get(player_id, 0) + 1) % 256
	await wait_until(
		is_back_invincible.bind(player_id, _expected_lives[player_id]),
		WAIT_TICKS,
		"que el arbitro haga reaparecer al jugador %d" % player_id,
	)


## Verdadero si el jugador ya esta en esa vida (o en una posterior) y es invencible ahora.
func is_back_invincible(player_id: int, life_id: int) -> bool:
	return (
		has_reached_life(player_id, life_id)
		and MatchState.is_invincible(player_id, NetManager.now_ms())
	)


## Ms que le quedan de invencible a un jugador (0 si no lo es).
func get_invincible_left_ms(player_id: int) -> int:
	return maxi(MatchState.get_invincible_until_ms(player_id) - NetManager.now_ms(), 0)


## Verdadero si el jugador esta en juego y en esa vida o en una posterior.
func has_reached_life(player_id: int, life_id: int) -> bool:
	var current: int = spawner.get_life_id(player_id)
	return current != SpawnManager.NO_LIFE and posmod(current - life_id, 256) < 128


## Envia al host, sin pasar por el controlador, un uso de habilidad con esos datos (para probar lo
## que el host rechaza). `seq_offset`: cuanto se suma al ultimo numero de uso de ese jugador.
func forge_use(player_id: int, ability_id: int, life_id: int, seq_offset: int = 1) -> void:
	var use: AbilityMessage = AbilityMessage.new()
	use.valid = true
	use.player_id = player_id
	use.life_id = life_id
	use.ability_id = ability_id
	use.stage = Ability.Stage.START
	var controller: AbilityController = get_controller(player_id)
	use.use_seq = (controller.use_seq if controller != null else 0) + seq_offset
	use.time_ms = NetManager.now_ms()
	use.origin = get_center(player_id)
	use.vector = Vector2(float(side), 0.0)
	NetManager.send_request(Protocol.Request.ABILITY, AbilityMessage.encode(use))


## Envia al host, sin pasar por CombatAuthority, una peticion de golpe por lo demas valida.
func forge_hit(attacker_id: int, victim_id: int, attack_id: int) -> void:
	var request: Protocol.HitRequest = Protocol.HitRequest.new()
	request.attacker_id = attacker_id
	request.attacker_life = spawner.get_life_id(attacker_id)
	request.victim_id = victim_id
	request.victim_life = spawner.get_life_id(victim_id)
	request.attack_id = attack_id
	var attacker: Stickman = get_stickman(attacker_id)
	request.attack_seq = (attacker.get_attack_seq() if attacker != null else 0) + 1
	request.hit_position = get_center(victim_id)
	request.facing = side
	NetManager.send_request(Protocol.Request.HIT, Protocol.encode_hit_request(request))


## De pie otra vez: en el suelo, con la cadera a `hip_y`, el pecho derecho y casi parado.
func is_upright(stickman: Stickman, hip_y: float = STAND_Y) -> bool:
	return (
		stickman.is_grounded() and absf(stickman.get_center().y - hip_y) <= UPRIGHT_HIP_TOLERANCE
		and absf(stickman.segments[Segment.Id.CHEST].global_rotation) <= UPRIGHT_CHEST_RADIANS
		and stickman.get_velocity().length() <= UPRIGHT_SPEED
	)


func expect(condition: bool, problem: String) -> void:
	if not condition:
		problems.append(problem)


func wait(ticks: int) -> void:
	for index: int in ticks:
		await stepped


## (Corrutina) Espera a que la hora de red llegue a `offset_ms` desde el inicio de la ronda.
func until_ms(offset_ms: int) -> void:
	while NetManager.now_ms() - start_ms < offset_ms:
		await stepped


func wait_until(condition: Callable, timeout_ticks: int, what: String) -> void:
	var waited: int = 0
	while true:
		var met: bool = condition.call()
		if met:
			return
		if waited >= timeout_ticks:
			exit_code = EXIT_TIMEOUT
			await abort(
				"tiempo agotado esperando %s: fase %s, registro '%s'"
				% [what, MatchState.describe(), PlayerRegistry.describe()],
			)
		await stepped
		waited += 1


## Cierra el escenario como fallido y deja la corrutina que lo llama parada para siempre.
func abort(problem: String) -> void:
	problems.append(problem)
	# Lo comun tambien al fallar: con ello se ve por que (rechazos del host, golpes descartados).
	_record_common()
	metrics["proposals_seen"] = combat.proposals_seen
	close()
	await parked


func close() -> void:
	if is_done():
		return
	_leaving = true
	NetManager.leave()
	if NetManager.mode != NetManager.Mode.OFFLINE or not NetManager.is_offline_peer():
		problems.append("tras salir no quedo en modo local")
	finish(problems.is_empty(), "; ".join(problems))


func is_phase(phase: int) -> bool:
	return MatchState.phase == phase


func is_life(player_id: int, life_id: int) -> bool:
	return spawner.get_life_id(player_id) == life_id


## Verdadero cuando un jugador ya esta en una vida posterior a `life_id` y su nodo existe.
func is_past_life(player_id: int, life_id: int) -> bool:
	var current: int = spawner.get_life_id(player_id)
	return current != SpawnManager.NO_LIFE and current != life_id

# --- Medidas comunes ---


func _record_common() -> void:
	metrics["percents"] = MatchState.describe_percents()
	metrics["commit_log"] = " ".join(commit_log)
	metrics["ability_log"] = " ".join(abilities.event_log)
	metrics["ability_fx"] = abilities.get_fx().describe()
	metrics["registry"] = PlayerRegistry.describe()
	metrics["colors"] = PlayerRegistry.describe_colors()
	metrics["last_event_seq"] = NetManager.get_last_event_seq()
	metrics["abilities_enabled"] = abilities.is_enabled()
	metrics["peak_separation_px"] = snappedf(peak_separation, 0.01)
	metrics["fx_predicted"] = abilities.get_fx().predicted
	metrics["fx_deduped"] = abilities.get_fx().deduped
	if NetManager.is_host():
		metrics["denials"] = abilities.describe_denials()
		metrics["discards"] = combat.describe_discards()
		metrics["uses_accepted"] = abilities.uses_accepted
	expect(not invalid, "estado no finito")
	expect(peak_separation <= PEAK_SEPARATION, "pico de separacion %.2f px" % peak_separation)


func _color_of(player_id: int) -> int:
	return get_user_color() if player_id == user_id else get_rival_color()


func _own_players_are(count: int) -> bool:
	return PlayerRegistry.get_local_player_ids().size() == count


func _players_are(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count


func _all_ready(count: int) -> bool:
	return PlayerRegistry.get_player_count() == count and PlayerRegistry.are_all_ready()


func _is_client() -> bool:
	return NetManager.mode == NetManager.Mode.CLIENT


func _no_peers() -> bool:
	return NetManager.get_peers().is_empty()


func _on_hit_confirmed(hit: Protocol.HitEvent) -> void:
	confirmed_attacks.append(hit.attack_id)


func _on_hit_applied(hit: Protocol.HitEvent) -> void:
	applied_attacks.append(hit.attack_id)
	applied_launches.append(hit.velocity)


func _on_hit_committed(commit: Protocol.HitCommit) -> void:
	commit_log.append(
		"%d:%d>%d:%s:%d"
		% [
			commit.hit_id,
			commit.attacker_id,
			commit.victim_id,
			RESULT_NAMES[commit.result],
			commit.percent_tenths,
		],
	)
	commit_results.append(commit.result)


func _on_session_ended(reason: StringName) -> void:
	if _leaving:
		return
	problems.append("la sesion termino cuando no tocaba: %s" % reason)
	close()
