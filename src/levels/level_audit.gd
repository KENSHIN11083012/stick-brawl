class_name LevelAudit
extends RefCounted
## Revision automatica de un nivel ya construido: las reglas que Level.validate() no mira porque
## necesitan las piezas de verdad (trampas y mecanicas con sus parametros) o un modelo del salto.
## La pasa todo el catalogo (test_level_catalog y el escenario maps_smoke); vale igual para los
## niveles de escena. audit() devuelve la lista de problemas, vacia si el nivel esta bien.
##
##   solapes      dos piezas fijas no se pisan; una pieza que hace de suelo (fantasma, cinta, pilar,
##                plataforma movil en todo su recorrido) no se mete en la geometria fija ni en otra,
##                no deja con ellas un hueco de los que atrapan un brazo, y dos atravesables una
##                sobre otra dejan sitio para estar de pie;
##   trampas      cada pieza, con todo lo que llega a ocupar a lo largo del tiempo, queda a la vista
##                y dentro de la zona de muerte, lejos de los puntos de aparicion, y quien aparece
##                no la toca en ningun instante de la ronda;
##   encuadre     la zona de muerte envuelve lo que ensena la camara fija, y la camara de grupo
##                puede encuadrar a jugadores en las dos puntas del mapa sin pasar de su zoom minimo;
##   caminos      desde cada punto de aparicion se llega a pie o saltando a todos los demas.
##
## El modelo del salto es prudente a proposito (ver docs/MAPAS.md): lo que aqui "se llega" lo hace
## cualquiera sin apurar; un jugador habil llega mas lejos. Sale de los numeros del stickman
## (velocidad de salto y de salto aereo) y de la gravedad del proyecto.

## Dos rectangulos "se pisan" si comparten mas que esto en los dos ejes (px): pegados no cuenta.
const OVERLAP_EPSILON: float = 0.5
## Ronda que se recorre al mirar las trampas (ms de ronda, cuenta atras incluida) y cada cuanto.
const SWEEP_FROM_MS: int = -3000
const SWEEP_TO_MS: int = 20000
const SWEEP_STEP_MS: int = 25
## Lo que la cadera queda sobre el suelo de pie (px): la altura de un punto de aparicion.
const HIP_HEIGHT: float = 80.0
## Lo que le sobra al salto por encima de lo que se da por alcanzable (px): los pies tienen que
## pasar del borde con margen.
const SINGLE_JUMP_CLEARANCE: float = 27.0
const DOUBLE_JUMP_CLEARANCE: float = 47.0
## Velocidad horizontal que se da por segura en el aire (px/s). Corriendo se va a ~375: aqui cuenta
## un 60 %, lo que avanza quien salta sin carrerilla.
const AIR_SPEED: float = 225.0
## Lo mas lejos (px, en horizontal) que se da por alcanzable con el salto aereo cuando hace falta
## para subir.
const DOUBLE_JUMP_REACH: float = 250.0
## Lo que ocupa un jugador alrededor de su cadera (px): lo que la camara de grupo tiene que ver de
## cada uno aunque este en una punta del mapa.
const GROUP_BODY_MARGIN: float = 100.0
## Tipos de pieza que hacen de suelo: se puede estar de pie encima.
const SURFACE_KINDS: Array[int] = [
	HazardAnchor.Kind.PLATFORM,
	HazardAnchor.Kind.CONVEYOR,
	HazardAnchor.Kind.GHOST,
	HazardAnchor.Kind.PILLAR,
	HazardAnchor.Kind.BOXES,
	HazardAnchor.Kind.ICE,
	HazardAnchor.Kind.CHAIN_PLATFORM,
]
## De esos, los que son solidos (no se atraviesan desde abajo).
const SOLID_SURFACE_KINDS: Array[int] = [
	HazardAnchor.Kind.PILLAR,
	HazardAnchor.Kind.BOXES,
	HazardAnchor.Kind.ICE,
]


## Un sitio donde se puede estar de pie: una pieza fija o una pieza que hace de suelo.
class Surface:
	extends RefCounted

	var rect: Rect2 = Rect2()
	var label: String = ""
	## Se atraviesa desde abajo (y se baja a traves).
	var oneway: bool = false
	## Es geometria fija (no una trampa ni una mecanica).
	var fixed: bool = true
	## Todo lo que llega a ocupar (una plataforma movil: de un extremo al otro).
	var swept: Rect2 = Rect2()


## Todos los problemas del nivel; vacio si pasa la revision. El nivel debe estar en el arbol.
static func audit(level: Level) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var surfaces: Array[Surface] = get_surfaces(level)
	problems.append_array(check_overlaps(surfaces))
	problems.append_array(check_traps(level))
	problems.append_array(check_frame(level, surfaces))
	problems.append_array(check_paths(level, surfaces))
	return problems

# --- Superficies ---


## Todo sitio donde se puede estar de pie: las piezas fijas y las piezas que hacen de suelo.
static func get_surfaces(level: Level) -> Array[Surface]:
	var surfaces: Array[Surface] = []
	for piece: Level.Piece in level.get_pieces():
		var surface: Surface = Surface.new()
		surface.rect = piece.rect
		surface.swept = piece.rect
		surface.label = piece.label
		surface.oneway = piece.oneway
		surfaces.append(surface)
	for anchor: HazardAnchor in level.get_hazard_anchors():
		if not SURFACE_KINDS.has(anchor.kind):
			continue
		var surface: Surface = Surface.new()
		surface.rect = anchor.get_rect()
		surface.swept = surface.rect
		surface.label = String(anchor.name)
		surface.fixed = false
		surface.oneway = not SOLID_SURFACE_KINDS.has(anchor.kind)
		var path: MechPath = anchor.params as MechPath
		if anchor.kind == HazardAnchor.Kind.PLATFORM:
			if path == null:
				path = MechPath.new()
			surface.oneway = path.is_oneway()
			surface.swept = _get_platform_sweep(surface.rect, path)
		var belt: MechBelt = anchor.params as MechBelt
		if belt != null:
			surface.oneway = belt.oneway
		var link: MechLink = anchor.params as MechLink
		if link != null and anchor.kind == HazardAnchor.Kind.CHAIN_PLATFORM:
			surface.oneway = link.oneway
		surfaces.append(surface)
	return surfaces


## Lo que barre una plataforma movil: de un extremo al otro de su recorrido y, si gira, el circulo
## de su diagonal.
static func _get_platform_sweep(rect: Rect2, path: MechPath) -> Rect2:
	var swept: Rect2 = rect
	if path.spins():
		var radius: float = rect.size.length() * 0.5
		swept = Rect2(rect.get_center() - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
	if path.period_ms > 0:
		swept = swept.merge(Rect2(swept.position + path.travel, swept.size))
	return swept

# --- Solapes ---


static func check_overlaps(surfaces: Array[Surface]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	for i: int in surfaces.size():
		for j: int in range(i + 1, surfaces.size()):
			var a: Surface = surfaces[i]
			var b: Surface = surfaces[j]
			var shared: Rect2 = a.swept.intersection(b.swept)
			if shared.size.x > OVERLAP_EPSILON and shared.size.y > OVERLAP_EPSILON:
				problems.append(
					"'%s' y '%s' se pisan (%d x %d px)"
					% [a.label, b.label, shared.size.x, shared.size.y]
				)
				continue
			if a.fixed and b.fixed:
				# Entre piezas fijas, huecos y plataformas apiladas ya los mira Level.validate().
				continue
			var gap: float = Level.get_rect_gap(a.swept, b.swept)
			if gap >= Level.MIN_WEDGE_GAP and gap <= Level.MAX_WEDGE_GAP:
				problems.append(
					"entre '%s' y '%s' queda un hueco de %d px (o menos de %d o mas de %d)"
					% [a.label, b.label, gap, Level.MIN_WEDGE_GAP, Level.MAX_WEDGE_GAP]
				)
			var step: float = absf(a.rect.position.y - b.rect.position.y)
			var same_column: bool = (
				a.swept.position.x < b.swept.end.x + Level.ONEWAY_STACK_MARGIN
				and b.swept.position.x < a.swept.end.x + Level.ONEWAY_STACK_MARGIN
			)
			var headroom: float = Level.get_oneway_headroom(a.swept, b.swept)
			if a.oneway and b.oneway and same_column and step >= Level.MIN_WEDGE_GAP \
					and headroom < Level.MIN_ONEWAY_HEADROOM:
				problems.append(
					"entre las atravesables '%s' y '%s', una sobre otra, quedan %d px libres (minimo %d)"
					% [a.label, b.label, headroom, Level.MIN_ONEWAY_HEADROOM]
				)
	return problems

# --- Trampas y mecanicas ---


## Las piezas de verdad contra los puntos de aparicion, a lo largo de una ronda.
static func check_traps(level: Level) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var view: Rect2 = level.get_camera_rect()
	var traps: Array[Trap] = TrapAuthority.build_traps(level)
	var points: Array[SpawnPoint] = level.get_spawn_points()
	for trap: Trap in traps:
		var label: String = "la pieza %d (%s)" % [trap.trap_id, HazardAnchor.get_name_of(trap.kind)]
		var reach: Rect2 = trap.get_reach_rect()
		if not view.encloses(reach):
			problems.append("%s se sale de lo que ensena la camara" % label)
		if not level.blast_rect.encloses(reach):
			problems.append("%s se sale de la zona de muerte" % label)
		for point: SpawnPoint in points:
			var hip: Vector2 = point.global_position
			var distance: float = Level.get_point_gap(hip, reach)
			if distance < Level.MIN_HAZARD_SPAWN_DISTANCE:
				problems.append(
					"%s llega a %d px del punto de aparicion %d (minimo %d)"
					% [label, distance, point.index, Level.MIN_HAZARD_SPAWN_DISTANCE]
				)
			if trap.hurts() and _touches_over_time(trap, hip):
				problems.append("%s toca a quien aparece en el punto %d" % [label, point.index])
	# Las cajas fisicas viajan con un numero de un byte: como mucho BoxAuthority.MAX_BOXES por mapa.
	var box_count: int = 0
	for trap: Trap in traps:
		var boxes: MechBoxes = trap as MechBoxes
		if boxes != null:
			box_count += boxes.stack.split(boxes.zone).size()
	if box_count > BoxAuthority.MAX_BOXES:
		problems.append("tiene %d cajas fisicas (maximo %d)" % [box_count, BoxAuthority.MAX_BOXES])
	for trap: Trap in traps:
		trap.free()
	return problems


## Verdadero si, en algun instante de la ronda, la trampa toca a un jugador de pie con la cadera en
## `hip` o pasa a menos de la distancia minima.
static func _touches_over_time(trap: Trap, hip: Vector2) -> bool:
	var pose: PackedFloat32Array = StickmanPuppet.make_standing_pose(SpawnManager.CONFIG, hip)
	for elapsed_ms: int in range(SWEEP_FROM_MS, SWEEP_TO_MS, SWEEP_STEP_MS):
		if trap.get_gap_at(hip, elapsed_ms) < Level.MIN_HAZARD_SPAWN_DISTANCE:
			return true
		if trap.find_touch(pose, elapsed_ms) != Trap.NO_TOUCH:
			return true
	return false

# --- Encuadre ---


static func check_frame(level: Level, surfaces: Array[Surface]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	if surfaces.is_empty():
		return problems
	if not level.blast_rect.encloses(level.get_camera_rect()):
		problems.append("la zona de muerte no envuelve lo que ensena la camara fija")
	# Jugadores de pie en las dos puntas de cada sitio pisable: la caja que tendria que ver la
	# camara de grupo.
	var points: PackedVector2Array = PackedVector2Array()
	for surface: Surface in surfaces:
		var hip_y: float = surface.swept.position.y - HIP_HEIGHT
		points.append(Vector2(surface.swept.position.x, hip_y))
		points.append(Vector2(surface.swept.end.x, hip_y))
	# Con el zoom minimo tienen que caber, de cuerpo entero, aunque se recorte el margen de la camara.
	var bodies: Rect2 = CameraFraming.bounds_of(points).grow(GROUP_BODY_MARGIN)
	if bodies.size.x > Level.MAX_CAMERA_SIZE.x or bodies.size.y > Level.MAX_CAMERA_SIZE.y:
		problems.append(
			"la camara de grupo no puede encuadrar el mapa entero: %d x %d px (maximo %d x %d)"
			% [bodies.size.x, bodies.size.y, Level.MAX_CAMERA_SIZE.x, Level.MAX_CAMERA_SIZE.y]
		)
	var box: Rect2 = CameraFraming.new().box_of(points)
	if not level.blast_rect.grow(CameraRig.LIMIT_MARGIN).encloses(box):
		problems.append("la camara de grupo se saldria de sus limites al encuadrar el mapa entero")
	return problems

# --- Caminos ---


## Lo mas alto (px) que se sube con un salto, y con salto mas salto aereo, dejando margen.
static func get_single_jump_rise() -> float:
	var speed: float = SpawnManager.CONFIG.jump_speed
	return speed * speed / (2.0 * _get_gravity()) - SINGLE_JUMP_CLEARANCE


static func get_double_jump_rise() -> float:
	var speed: float = SpawnManager.CONFIG.jump_speed
	var air_speed: float = SpawnManager.CONFIG.air_jump_speed
	return (speed * speed + air_speed * air_speed) / (2.0 * _get_gravity()) - DOUBLE_JUMP_CLEARANCE


## Lo mas lejos (px, en horizontal) que se da por alcanzable al saltar a un sitio que esta `rise` px
## mas alto (negativo: mas bajo). -1 si esta demasiado alto.
static func get_jump_reach(rise: float) -> float:
	if rise > get_double_jump_rise():
		return -1.0
	if rise > get_single_jump_rise():
		return DOUBLE_JUMP_REACH
	var speed: float = SpawnManager.CONFIG.jump_speed
	var gravity: float = _get_gravity()
	# Tiempo hasta volver a pasar, ya cayendo, por la altura de llegada.
	var flight: float = (speed + sqrt(maxf(speed * speed - 2.0 * gravity * rise, 0.0))) / gravity
	return AIR_SPEED * flight


## Verdadero si desde estar de pie en `from` se llega (andando, saltando o dejandose caer) a estar
## de pie en `to`.
static func can_reach(from: Surface, to: Surface) -> bool:
	var rise: float = from.swept.position.y - to.swept.position.y
	var gap: float = maxf(
		maxf(to.swept.position.x - from.swept.end.x, from.swept.position.x - to.swept.end.x),
		0.0,
	)
	var reach: float = get_jump_reach(rise)
	return reach >= 0.0 and gap <= reach


static func check_paths(level: Level, surfaces: Array[Surface]) -> PackedStringArray:
	var problems: PackedStringArray = PackedStringArray()
	var points: Array[SpawnPoint] = level.get_spawn_points()
	var starts: Array[int] = []
	for point: SpawnPoint in points:
		starts.append(_find_ground(point.global_position, surfaces))
	for i: int in points.size():
		if starts[i] < 0:
			# Sin suelo fijo debajo: ya lo dice Level.validate().
			continue
		var reached: Array[bool] = _flood(starts[i], surfaces)
		for j: int in points.size():
			if i != j and starts[j] >= 0 and not reached[starts[j]]:
				problems.append(
					"desde el punto de aparicion %d no se llega al %d ni a pie ni saltando"
					% [points[i].index, points[j].index]
				)
	return problems


## Sitio fijo sobre el que cae quien aparece con la cadera en `hip`: el mas cercano por debajo.
static func _find_ground(hip: Vector2, surfaces: Array[Surface]) -> int:
	var best: int = -1
	var best_drop: float = INF
	for index: int in surfaces.size():
		var surface: Surface = surfaces[index]
		if not surface.fixed:
			continue
		var drop: float = surface.rect.position.y - hip.y
		if drop >= 0.0 and drop < best_drop and hip.x >= surface.rect.position.x \
				and hip.x <= surface.rect.end.x:
			best = index
			best_drop = drop
	return best


## A que sitios se llega desde `start`, encadenando saltos.
static func _flood(start: int, surfaces: Array[Surface]) -> Array[bool]:
	var reached: Array[bool] = []
	reached.resize(surfaces.size())
	reached.fill(false)
	reached[start] = true
	var pending: Array[int] = [start]
	while not pending.is_empty():
		var current: int = pending.pop_back()
		for index: int in surfaces.size():
			if not reached[index] and can_reach(surfaces[current], surfaces[index]):
				reached[index] = true
				pending.append(index)
	return reached


static func _get_gravity() -> float:
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	return gravity
