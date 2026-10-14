extends GutTest
## Un arma quieta esta congelada. Si lo que la sostiene desaparece (una plataforma fantasma que se va,
## una caja que se rompe) o se aparta (una plataforma movil), el host la despierta y vuelve a caer, en
## vez de quedarse flotando (WeaponAuthority._host_wake_unsupported).

const PISTOL: int = 1

var _root: Node = null
var _weapons: WeaponAuthority = null
var _shelf_shape: CollisionShape2D = null


func before_each() -> void:
	PlayerRegistry.host_clear()
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	_root = Node.new()
	_root.name = "MiniMain"
	var world: Node2D = Node2D.new()
	world.name = "World"
	_root.add_child(world)
	for slot: String in ["LevelSlot", "Players", "Entities"]:
		var node: Node2D = Node2D.new()
		node.name = slot
		world.add_child(node)
	var spawner: SpawnManager = SpawnManager.new()
	spawner.name = "SpawnManager"
	_root.add_child(spawner)
	var loader: LevelLoader = LevelLoader.new()
	loader.name = "LevelLoader"
	_root.add_child(loader)
	var combat: CombatAuthority = CombatAuthority.new()
	combat.name = "CombatAuthority"
	_root.add_child(combat)
	var relay: RagdollRelay = RagdollRelay.new()
	relay.name = "RagdollRelay"
	_root.add_child(relay)
	_weapons = WeaponAuthority.new()
	_weapons.name = "WeaponAuthority"
	_root.add_child(_weapons)
	add_child_autofree(_root)
	_weapons.auto_pickup_enabled = false
	# Suelo abajo y, 200 px por encima, una repisa atravesable (como una plataforma fantasma).
	_add_box(Rect2(-400.0, 0.0, 800.0, 40.0), Layers.WORLD_SOLID)
	_shelf_shape = _add_box(Rect2(-100.0, -200.0, 200.0, 14.0), Layers.WORLD_ONEWAY)
	MatchState.host_announce(MatchState.Phase.PLAYING, 1, MatchState.NO_LEVEL)


func after_each() -> void:
	MatchState.host_announce(MatchState.Phase.LOBBY, 0, MatchState.NO_LEVEL)
	PlayerRegistry.host_clear()


func test_a_resting_weapon_falls_again_when_its_support_goes_away() -> void:
	var weapon_id: int = _weapons.host_spawn_weapon(
		PISTOL,
		Vector2(0.0, -300.0),
		NetManager.now_ms(),
	)
	var node: LooseWeapon = await _until_resting(weapon_id)
	assert_not_null(node, "se posa en la repisa")
	if node == null:
		return
	assert_almost_eq(node.get_center().y, -200.0 - 9.0, 4.0, "encima de la repisa")
	assert_true(_weapons.has_support(node), "tiene algo debajo")
	assert_eq(_weapons.weapons_woken, 0)
	# La repisa desaparece: el arma no se queda flotando.
	_shelf_shape.disabled = true
	await wait_physics_frames(WeaponAuthority.SUPPORT_CHECK_TICKS * 2)
	assert_eq(_weapons.weapons_woken, 1, "el host la desperto")
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.LOOSE)
	var fallen: LooseWeapon = await _until_resting(weapon_id)
	assert_not_null(fallen, "vuelve a posarse")
	if fallen == null:
		return
	assert_almost_eq(fallen.get_center().y, -9.0, 4.0, "ahora en el suelo")
	assert_true(_weapons.has_support(fallen))
	await wait_physics_frames(WeaponAuthority.SUPPORT_CHECK_TICKS * 3)
	assert_eq(_weapons.weapons_woken, 1, "con apoyo no se la vuelve a despertar")


func test_a_pushed_weapon_wakes_the_same_way_and_rests_again() -> void:
	# El laser (segunda tanda) despierta un arma posada con el mismo mensaje que la falta de apoyo:
	# WEAPON_DROPPED sin dueno, desde donde esta y con la velocidad del empujon.
	var weapon_id: int = _weapons.host_spawn_weapon(
		PISTOL,
		Vector2(-200.0, -60.0),
		NetManager.now_ms(),
	)
	var node: LooseWeapon = await _until_resting(weapon_id)
	assert_not_null(node, "se posa en el suelo")
	if node == null:
		return
	var rested_at: Vector2 = node.get_center()
	var drops: Array[int] = []
	_weapons.weapon_dropped.connect(
		func(dropped_id: int, holder_id: int, thrown: bool) -> void:
			assert_eq(holder_id, WeaponAuthority.NO_PLAYER, "sin dueno")
			assert_false(thrown, "no va lanzada: no hace dano")
			drops.append(dropped_id),
	)
	_weapons._host_push_loose_weapon(
		rested_at + Vector2(-300.0, 0.0),
		rested_at + Vector2(300.0, 0.0),
		700.0,
	)
	assert_eq(_weapons.objects_pushed, 1)
	assert_eq(drops.size(), 1, "un WEAPON_DROPPED")
	assert_eq(drops[0] if not drops.is_empty() else 0, weapon_id, "de esa arma")
	assert_eq(_weapons.get_weapon_state(weapon_id), WeaponAuthority.WeaponState.LOOSE)
	assert_null(_weapons.get_rest(weapon_id), "ya no esta quieta")
	var moving: LooseWeapon = _weapons.get_loose_node(weapon_id)
	assert_gt(moving.get_linear_velocity().x, 600.0, "sale con el empujon")
	var again: LooseWeapon = await _until_resting(weapon_id)
	assert_not_null(again, "y se vuelve a posar")
	if again == null:
		return
	assert_gt(again.get_center().x - rested_at.x, 40.0, "mas alla de donde estaba")
	assert_eq(_weapons.weapons_woken, 0, "no cuenta como falta de apoyo")


func _until_resting(weapon_id: int) -> LooseWeapon:
	for tick: int in 600:
		await wait_physics_frames(1)
		var node: LooseWeapon = _weapons.get_loose_node(weapon_id)
		if node != null and node.is_resting():
			return node
	return null


func _add_box(rect: Rect2, layer: int) -> CollisionShape2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = rect.get_center()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.shape = shape
	body.add_child(shape_node)
	add_child_autofree(body)
	return shape_node
