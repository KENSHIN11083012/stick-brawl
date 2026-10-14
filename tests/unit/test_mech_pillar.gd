extends GutTest
## Pilar que se hunde (MechPillar, sus datos MechSink y PillarAuthority): entre dos cambios lo
## hundido que esta es funcion pura de la hora de la ronda; los cambios los decide el host mirando
## quien esta encima y viajan en un evento. Aqui, las cuentas, el mensaje y la decision del host con
## un arbol minimo como el de Main; que un stickman baje con el lo prueba el escenario mech_pillar.

const ZONE: Rect2 = Rect2(1845.0, -200.0, 110.0, 200.0)
const HOST: int = 1
const P0: int = 0
const ON_TOP: Vector2 = Vector2(1900.0, -256.0)
const AWAY: Vector2 = Vector2(1760.0, -56.0)

var _root: Node = null
var _spawner: SpawnManager = null
var _traps: TrapAuthority = null
var _pillars: PillarAuthority = null
var _pillar: MechPillar = null


func _make() -> MechPillar:
	var pillar: MechPillar = MechPillar.new()
	pillar.setup(7, HazardAnchor.Kind.PILLAR, ZONE, null)
	pillar.configure(MechSink.new())
	return pillar


## Arbol minimo: mundo con el nivel de prueba de las mecanicas, jugadores y autoridades.
func _build_match() -> void:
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
	var level: Level = LevelLoader.get_scene(LevelLoader.LEVEL_MECH).instantiate() as Level
	level.name = "Level"
	world.add_child(level)
	_spawner = SpawnManager.new()
	_spawner.name = "SpawnManager"
	_root.add_child(_spawner)
	var combat: CombatAuthority = CombatAuthority.new()
	combat.name = "CombatAuthority"
	_root.add_child(combat)
	_traps = TrapAuthority.create(_spawner, null)
	_root.add_child(_traps)
	add_child_autofree(_root)
	_traps.load_traps(level)
	_pillars = _traps.get_pillars()
	_pillar = _pillars.get_pillars()[0]
	PlayerRegistry.host_add_player(HOST, 0, 0)
	_spawner.host_spawn_player(P0, AWAY)


func after_each() -> void:
	NetManager.mode = NetManager.Mode.OFFLINE
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func test_sink_data_validation() -> void:
	var sink: MechSink = MechSink.new()
	assert_eq(sink.validate().size(), 0, "los valores por defecto valen")
	sink.sink_depth = 0.0
	assert_gt(sink.validate().size(), 0)
	sink.sink_depth = 140.0
	sink.sink_speed = MechPillar.MAX_SPEED + 1.0
	assert_gt(sink.validate().size(), 0)


func test_without_changes_it_stays_up() -> void:
	var pillar: MechPillar = _make()
	autofree(pillar)
	assert_false(pillar.hurts(), "no hace dano")
	assert_false(pillar.is_loaded())
	assert_eq(pillar.get_change_count(), 0)
	for time_ms: float in [-3000.0, 0.0, 5000.0, 99999.0]:
		assert_eq(pillar.get_depth_at(time_ms), 0.0)
	assert_eq(pillar.get_center_at(1000), ZONE.get_center())
	assert_eq(pillar.get_reach_rect(), Rect2(1845.0, -200.0, 110.0, 340.0))


func test_between_changes_depth_is_a_pure_function_of_the_clock() -> void:
	var pillar: MechPillar = _make()
	autofree(pillar)
	# A los 1000 ms empieza a bajar desde arriba: 70 px/s hasta 140.
	pillar.apply_state(true, 0.0, 1000)
	assert_true(pillar.is_loaded())
	assert_eq(pillar.get_depth_at(999.0), 0.0, "antes del cambio, lo de antes")
	assert_eq(pillar.get_depth_at(1000.0), 0.0)
	assert_almost_eq(pillar.get_depth_at(2000.0), 70.0, 0.001)
	assert_almost_eq(pillar.get_depth_at(3000.0), 140.0, 0.001)
	assert_eq(pillar.get_depth_at(9000.0), 140.0, "abajo del todo se queda")
	# A los 4000 ms, desde el fondo, empieza a subir: 50 px/s.
	pillar.apply_state(false, 140.0, 4000)
	assert_false(pillar.is_loaded())
	assert_almost_eq(pillar.get_depth_at(5000.0), 90.0, 0.001)
	assert_eq(pillar.get_depth_at(7000.0), 0.0, "arriba del todo se queda")
	assert_almost_eq(
		pillar.get_depth_at(3500.0),
		140.0,
		0.001,
		"la hora pasada usa el cambio de entonces",
	)
	assert_almost_eq(pillar.get_depth_at(2000.0), 70.0, 0.001)
	# A medio subir vuelve a bajar desde donde estaba.
	pillar.apply_state(true, 90.0, 5000)
	assert_almost_eq(pillar.get_depth_at(5500.0), 125.0, 0.001)
	assert_almost_eq(pillar.get_depth_at(4500.0), 115.0, 0.001)
	assert_eq(pillar.get_change_count(), 3)
	for time_ms: float in [0.0, 1500.0, 4200.0, 5100.0, 20000.0]:
		assert_eq(pillar.get_depth_at(time_ms), pillar.get_depth_at(time_ms), "misma hora")
	assert_eq(pillar.describe_at(2000), "70.0")
	var where: Transform2D = pillar.get_surface_transform_at(null, 2000.0)
	assert_almost_eq(where.origin.y, ZONE.get_center().y + 70.0, 0.001)


func test_two_processes_with_the_same_changes_agree() -> void:
	var here: MechPillar = _make()
	var there: MechPillar = _make()
	autofree(here)
	autofree(there)
	for pillar: MechPillar in [here, there]:
		pillar.apply_state(true, 0.0, 1150)
		pillar.apply_state(false, 140.0, 4900)
		pillar.apply_state(true, 85.0, 6160)
	for time_ms: int in range(0, 9000, 125):
		assert_eq(here.describe_at(time_ms), there.describe_at(time_ms))


func test_old_changes_are_forgotten_without_losing_the_present() -> void:
	var pillar: MechPillar = _make()
	autofree(pillar)
	for index: int in MechPillar.MAX_HISTORY + 10:
		pillar.apply_state(index % 2 == 0, 10.0, index * 1000)
	assert_eq(pillar.get_change_count(), MechPillar.MAX_HISTORY)
	var last_ms: float = (MechPillar.MAX_HISTORY + 9) * 1000.0
	assert_almost_eq(pillar.get_depth_at(last_ms + 100.0), 5.0, 0.001, "sube 50 px/s desde 10")


func test_state_message_round_trip() -> void:
	var data: PackedByteArray = PillarAuthority.encode_state(7, true, 85.34, 123456)
	assert_eq(data.size(), PillarAuthority.STATE_BYTES)
	var state: PillarAuthority.State = PillarAuthority.decode_state(data)
	assert_true(state.valid)
	assert_eq(state.trap_id, 7)
	assert_true(state.loaded)
	assert_almost_eq(state.depth, 85.3, 0.001, "viaja en decimas de px")
	assert_eq(state.time_ms, 123456)
	assert_false(PillarAuthority.decode_state(PillarAuthority.encode_state(7, false, 0.0, 5)).loaded)
	assert_false(PillarAuthority.decode_state(PackedByteArray([7, 1, 0])).valid, "tamano")
	assert_false(PillarAuthority.decode_state(PillarAuthority.encode_state(0, true, 1.0, 5)).valid)
	var odd: PackedByteArray = PillarAuthority.encode_state(7, true, 1.0, 5)
	odd[1] = 9
	assert_false(PillarAuthority.decode_state(odd).valid, "marca desconocida")
	assert_eq(Protocol.Event.MECH_STATE, 140)


func test_host_announces_after_the_delay_and_everyone_applies() -> void:
	_build_match()
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, LevelLoader.LEVEL_MECH, 0)
	assert_not_null(_pillar)
	assert_eq(_pillar.trap_id, 7)
	var start: int = MatchState.start_time_ms
	watch_signals(_pillars)
	# Nadie encima: nada.
	_pillars.host_watch(start + 1000)
	assert_eq(_pillars.state_log.size(), 0)
	# Alguien encima (su Balance lo dice tras unos ticks de pie sobre el pilar).
	var stickman: Stickman = _spawner.get_stickman(P0)
	stickman.teleport(ON_TOP - stickman.get_center())
	stickman.set_uniform_velocity(Vector2.ZERO)
	_pillars.set_physics_process(false)
	await wait_physics_frames(30)
	assert_eq(stickman.get_ground_surface(), _pillar.get_surface(), "de pie sobre el pilar")
	assert_true(_pillars.is_someone_on(_pillar))
	_pillars.host_watch(start + 2000)
	assert_eq(_pillars.state_log.size(), 0, "aun no ha pasado el retardo")
	_pillars.host_watch(start + 2100)
	assert_eq(_pillars.state_log.size(), 0)
	_pillars.host_watch(start + 2150)
	assert_eq(_pillars.state_log.size(), 1, "a los 150 ms lo anuncia")
	assert_eq(_pillars.state_log[0], "7:1:0@2150")
	assert_true(_pillar.is_loaded())
	assert_signal_emitted_with_parameters(_pillars, "pillar_changed", [7, true])
	assert_almost_eq(_pillar.get_depth_at(3150.0), 70.0, 0.001)
	_pillars.host_watch(start + 2600)
	assert_eq(_pillars.state_log.size(), 1, "mientras siga encima, nada nuevo")
	# Se va: tras 400 ms sin nadie, anuncia que sube, desde lo hundido que esta entonces.
	stickman.teleport(AWAY - stickman.get_center())
	await wait_physics_frames(30)
	assert_false(_pillars.is_someone_on(_pillar))
	_pillars.host_watch(start + 3150)
	_pillars.host_watch(start + 3500)
	assert_eq(_pillars.state_log.size(), 1)
	_pillars.host_watch(start + 3550)
	assert_eq(_pillars.state_log.size(), 2)
	assert_eq(_pillars.state_log[1], "7:0:980@3550", "98.0 px hundido a los 1.4 s de bajar")
	assert_false(_pillar.is_loaded())
	assert_eq(_pillars.changes_sent, 2)
