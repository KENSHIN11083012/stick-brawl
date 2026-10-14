class_name LevelBuilder
extends RefCounted
## Construye un nivel (Level) por codigo a partir de un mapa de datos (LevelDef). Lo que sale es lo
## mismo que una escena de nivel hecha a mano: cuerpos estaticos con una forma rectangular (solidos
## en la capa world_solid, atravesables en world_oneway, mascara 0), 4 SpawnPoint y un HazardAnchor
## por pieza con sus parametros. Asi todo lo demas (Level.validate, TrapAuthority, la camara, el
## dibujo del lobby) vale igual para los mapas de datos y para los niveles de escena.
##
## Nombres de los nodos: "Solid0", "Solid1"... y "Plat0", "Plat1"... en el orden del mapa;
## "Spawn0".."Spawn3"; "Piece0", "Piece1"... (su numero de trampa es su posicion + 1).
## Todo se coloca antes de entrar en el arbol: un nivel no se mueve nunca despues.


## El nivel de `def`, sin meter en el arbol. No comprueba nada: un mapa mal escrito da un nivel
## incompleto (lo dicen LevelDef.validate y Level.validate).
static func build(def: LevelDef) -> Level:
	var level: Level = Level.new()
	level.name = "Level"
	level.display_name = def.display_name
	level.blast_rect = def.get_blast_rect()
	level.set_skin(LevelTheme.make_skin(def.get_theme_id()))
	for index: int in def.solids.size():
		level.add_child(make_body("Solid%d" % index, def.solids[index], Layers.WORLD_SOLID))
	for index: int in def.platforms.size():
		level.add_child(make_body("Plat%d" % index, def.platforms[index], Layers.WORLD_ONEWAY))
	for index: int in def.spawns.size():
		var point: SpawnPoint = SpawnPoint.new()
		point.name = "Spawn%d" % index
		point.index = index
		point.position = def.spawns[index] - Vector2(0.0, LevelDef.SPAWN_HIP_HEIGHT)
		level.add_child(point)
	for index: int in def.pieces.size():
		var rect: Rect2 = def.get_piece_rect(index)
		var anchor: HazardAnchor = HazardAnchor.new()
		anchor.name = "Piece%d" % index
		anchor.kind = def.get_piece_kind(index) as HazardAnchor.Kind
		anchor.size = rect.size
		anchor.position = rect.get_center()
		anchor.params = def.make_piece_params(index)
		level.add_child(anchor)
	return level


## Cuerpo estatico con una forma rectangular que ocupa `rect`, en esa capa y con mascara 0.
static func make_body(body_name: String, rect: Rect2, layer: int) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = body_name
	body.position = rect.get_center()
	body.collision_layer = layer
	body.collision_mask = 0
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = rect.size
	var shape_node: CollisionShape2D = CollisionShape2D.new()
	shape_node.name = "Shape"
	shape_node.shape = shape
	body.add_child(shape_node)
	return body
