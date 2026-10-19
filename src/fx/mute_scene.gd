class_name MuteScene
extends Node2D
## Reproductor de las escenas mudas del lore (docs/LORE.md): stickmen dibujados con la misma StickmanView del
## juego, sin fisica, movidos por fotogramas clave, y la corona. Sin una sola palabra.
##
## Quien hace una escena hereda de aqui y en _compose() anade actores (add_actor), fotogramas de cada actor
## (key: hora, posicion de la cadera, hacia donde mira y pose de ScenePose), de la corona (crown_at,
## crown_on_head, crown_in_hand), sacudidas (shake_at) y el fondo que quiera dibujar (_draw_backdrop).
##
## Lo que se ve a una hora es FUNCION PURA de esa hora (seek): entre dos fotogramas, la posicion y la pose se
## mezclan en linea recta y la corona va de un sitio a otro por un arco. Asi las pruebas miran cualquier
## instante sin esperar. Al reproducir (play) el tiempo avanza con el reloj del juego; los destellos (flash)
## y las apariciones salen al pasar por su hora. Con `looping` vuelve a empezar al acabar; si no, emite
## `finished` una vez.
##
## Coordenadas: las de este nodo. Los stickmen se dibujan `figure_scale` veces mas grandes que en el juego.

signal finished

## Cuanto suben las curvas de la corona entre dos fotogramas, en fraccion de la distancia (salto).
const CROWN_ARC: float = 0.35
const CROWN_SIZE: Vector2 = Vector2(24.0, 15.0)

var duration: float = 1.0
var looping: bool = false
var figure_scale: float = 1.0
var time: float = 0.0
var playing: bool = false

var _actors: Array[Actor] = []
var _crown_keys: Array[CrownKey] = []
var _shakes: PackedVector3Array = PackedVector3Array()
var _crown: CrownSprite = null
var _done: bool = false
var _config: StickmanConfig = SpawnManager.CONFIG
var _tint: Color = Color.WHITE


## Un stickman de la escena.
class Actor:
	extends RefCounted

	var color: Color = Color.WHITE
	var view: StickmanView = null
	var keys: Array[Frame] = []
	## Pose que se ve ahora (33 numeros), para colocar la corona.
	var pose: PackedFloat32Array = PackedFloat32Array()


## Un fotograma de un actor.
class Frame:
	extends RefCounted

	var at: float = 0.0
	var hip: Vector2 = Vector2.ZERO
	var facing: int = 1
	var angles: PackedFloat32Array = PackedFloat32Array()
	## Con el, `hip.y` es la altura del suelo y la cadera se pone a la altura que toca.
	var grounded: bool = true
	var visible: bool = true
	## Al pasar por este fotograma el actor se aclara un instante (aparecer, golpe).
	var flash: bool = false


## Donde esta la corona a una hora: suelta en un punto, en la cabeza o en la mano de un actor.
class CrownKey:
	extends RefCounted

	enum Hold {
		WORLD,
		HEAD,
		HAND,
		HIDDEN,
	}

	var at: float = 0.0
	var hold: Hold = Hold.WORLD
	var point: Vector2 = Vector2.ZERO
	var actor: int = -1
	var spin: float = 0.0
	## Del punto suelto al siguiente sitio: por un arco (un salto) o en linea recta (una caida).
	var arc: bool = true


## La corona dibujada (la misma forma y los mismos colores que Crown).
class CrownSprite:
	extends Node2D

	var size: Vector2 = CROWN_SIZE


	func _draw() -> void:
		draw_colored_polygon(Crown.make_points(size), Crown.COLOR)
		var band: float = size.y * Crown.BAND_FRACTION
		draw_rect(Rect2(-size.x * 0.5, -band, size.x, band), Crown.COLOR_BAND)


func _ready() -> void:
	_crown = CrownSprite.new()
	_crown.name = "Crown"
	_crown.size = CROWN_SIZE * figure_scale
	_compose()
	for actor: Actor in _actors:
		add_child(actor.view)
	add_child(_crown)
	seek(0.0)


func _process(delta: float) -> void:
	if not playing:
		return
	var previous: float = time
	time += delta
	if time >= duration:
		if looping:
			time = fmod(time, duration)
			previous = -1.0
		else:
			time = duration
			playing = false
	_fire_flashes(previous, time)
	seek(time)
	if not playing and not _done:
		_done = true
		finished.emit()


func _draw() -> void:
	_draw_backdrop()


## Empieza a reproducir desde el principio.
func play() -> void:
	time = 0.0
	_done = false
	playing = true
	seek(0.0)


## Salta al final (lo que pasa al saltarse la escena): emite `finished` si no lo habia hecho.
func skip() -> void:
	playing = false
	time = duration
	seek(time)
	if not _done:
		_done = true
		finished.emit()


func is_done() -> bool:
	return _done


## Tinte de todo lo que se ve (las figuras se dibujan aparte de este nodo: no heredan su modulate).
func set_tint(tint: Color) -> void:
	_tint = tint
	modulate = tint
	for actor: Actor in _actors:
		actor.view.modulate = tint


## Coloca todo como esta a la hora `at` (funcion pura de la hora).
func seek(at: float) -> void:
	var offset: Vector2 = get_shake(at)
	for actor: Actor in _actors:
		var shown: Frame = _actor_key(actor, at)
		actor.pose = _actor_pose(actor, at)
		actor.view.visible = shown.visible
		actor.view.set_pose(_to_view(actor.pose, offset))
	_place_crown(at, offset)
	queue_redraw()


func get_actor_count() -> int:
	return _actors.size()


## Pose del actor a esa hora, en coordenadas de la escena (sin sacudida).
func get_actor_pose(index: int, at: float) -> PackedFloat32Array:
	return _actor_pose(_actors[index], at)


func is_actor_visible(index: int, at: float) -> bool:
	return _actor_key(_actors[index], at).visible


## Donde esta la corona a esa hora (coordenadas de la escena), y si se ve.
func get_crown_point(at: float) -> Vector2:
	return _crown_point(at)


func is_crown_visible(at: float) -> bool:
	var pair: Array[CrownKey] = _crown_pair(at)
	return pair[0] != null and pair[0].hold != CrownKey.Hold.HIDDEN


## Desplazamiento de la sacudida a esa hora (decae en linea recta en su duracion).
func get_shake(at: float) -> Vector2:
	var offset: Vector2 = Vector2.ZERO
	for shake: Vector3 in _shakes:
		var since: float = at - shake.x
		if since < 0.0 or since > shake.z:
			continue
		var strength: float = shake.y * (1.0 - since / shake.z)
		offset += Vector2(sin(since * 61.0), cos(since * 47.0)) * strength
	return offset

# --- Para las escenas ---


## Lo que monta cada escena: actores, fotogramas, corona y sacudidas. Por defecto, nada.
func _compose() -> void:
	pass


## Lo que dibuja cada escena de fondo (en coordenadas de este nodo). Por defecto, nada.
func _draw_backdrop() -> void:
	pass


## Anade un stickman de ese color y devuelve su numero.
func add_actor(color: Color) -> int:
	var actor: Actor = Actor.new()
	actor.color = color
	actor.view = StickmanView.new()
	actor.view.name = "Actor%d" % _actors.size()
	actor.view.setup(_config, color)
	actor.view.scale = Vector2.ONE * figure_scale
	actor.view.modulate = _tint
	_actors.append(actor)
	return _actors.size() - 1


## Fotograma de un actor: a la hora `at`, con la cadera en `x` (y, si `grounded`, de pie sobre el suelo
## `y`; si no, con la cadera en `y`), mirando a `facing` y con la pose `pose` (ScenePose).
func key(
	actor: int,
	at: float,
	x: float,
	y: float,
	facing: int,
	pose: StringName,
	grounded: bool = true,
) -> Frame:
	var frame: Frame = Frame.new()
	frame.at = at
	frame.hip = Vector2(x, y)
	frame.facing = facing
	frame.angles = ScenePose.preset(pose)
	frame.grounded = grounded
	var keys: Array[Frame] = _actors[actor].keys
	keys.append(frame)
	keys.sort_custom(
		func(a: Frame, b: Frame) -> bool:
			return a.at < b.at,
	)
	return frame


## La corona suelta en `point` a la hora `at`; de ahi va al siguiente sitio por un arco (`arc`) o en linea
## recta, girando `spin` rad/s.
func crown_at(at: float, point: Vector2, spin: float = 0.0, arc: bool = true) -> void:
	var frame: CrownKey = _add_crown_key(at, CrownKey.Hold.WORLD, -1)
	frame.point = point
	frame.spin = spin
	frame.arc = arc


func crown_on_head(at: float, actor: int) -> void:
	_add_crown_key(at, CrownKey.Hold.HEAD, actor)


func crown_in_hand(at: float, actor: int) -> void:
	_add_crown_key(at, CrownKey.Hold.HAND, actor)


func crown_hidden(at: float) -> void:
	_add_crown_key(at, CrownKey.Hold.HIDDEN, -1)


## Sacudida de la escena desde `at`, de `strength` px, que se apaga en `length` s.
func shake_at(at: float, strength: float, length: float) -> void:
	_shakes.append(Vector3(at, strength, length))

# --- Por dentro ---


func _actor_key(actor: Actor, at: float) -> Frame:
	var shown: Frame = actor.keys[0]
	for frame: Frame in actor.keys:
		if frame.at <= at:
			shown = frame
	return shown


func _actor_pose(actor: Actor, at: float) -> PackedFloat32Array:
	var before: Frame = actor.keys[0]
	var after: Frame = actor.keys[0]
	for frame: Frame in actor.keys:
		if frame.at <= at:
			before = frame
			after = frame
		elif after == before:
			after = frame
			break
	var t: float = 0.0
	if after != before and after.at > before.at:
		t = clampf((at - before.at) / (after.at - before.at), 0.0, 1.0)
	var angles: PackedFloat32Array = ScenePose.blend(before.angles, after.angles, t)
	var hip: Vector2 = before.hip.lerp(after.hip, t)
	var facing: int = before.facing if t < 0.5 else after.facing
	var scaled: Vector2 = hip / figure_scale
	if before.grounded:
		return ScenePose.build_on_ground(_config, scaled.x, scaled.y, facing, angles)
	return ScenePose.build(_config, scaled, facing, angles)


## La pose de la escena (a escala 1) pasada a lo que dibuja la vista (que lleva la escala) y movida.
func _to_view(pose: PackedFloat32Array, offset: Vector2) -> PackedFloat32Array:
	var shown: PackedFloat32Array = pose.duplicate()
	var origin: Vector2 = (global_position + offset) / figure_scale
	for segment: int in Segment.COUNT:
		shown[segment * 3] += origin.x
		shown[segment * 3 + 1] += origin.y
	return shown


func _add_crown_key(at: float, hold: CrownKey.Hold, actor: int) -> CrownKey:
	var frame: CrownKey = CrownKey.new()
	frame.at = at
	frame.hold = hold
	frame.actor = actor
	_crown_keys.append(frame)
	_crown_keys.sort_custom(
		func(a: CrownKey, b: CrownKey) -> bool:
			return a.at < b.at,
	)
	return frame


## El fotograma de la corona vigente a esa hora y el siguiente (o null).
func _crown_pair(at: float) -> Array[CrownKey]:
	var current: CrownKey = null
	var upcoming: CrownKey = null
	for frame: CrownKey in _crown_keys:
		if frame.at <= at:
			current = frame
		elif upcoming == null:
			upcoming = frame
	return [current, upcoming]


func _crown_spot(frame: CrownKey, at: float) -> Vector2:
	match frame.hold:
		CrownKey.Hold.HEAD:
			var pose: PackedFloat32Array = _actor_pose(_actors[frame.actor], at)
			var lift: float = _config.radii[Segment.Id.HEAD] + 2.0
			return Crown.get_anchor(pose, lift) * figure_scale
		CrownKey.Hold.HAND:
			var held: PackedFloat32Array = _actor_pose(_actors[frame.actor], at)
			return ScenePose.get_near_hand(_config, held) * figure_scale
	return frame.point


func _crown_point(at: float) -> Vector2:
	var pair: Array[CrownKey] = _crown_pair(at)
	var current: CrownKey = pair[0]
	var upcoming: CrownKey = pair[1]
	if current == null:
		return Vector2.ZERO
	var here: Vector2 = _crown_spot(current, at)
	# Suelta, va hasta el siguiente sitio (un punto, o la cabeza o la mano de un actor que se mueve).
	var moving: bool = upcoming != null and upcoming.hold != CrownKey.Hold.HIDDEN
	if current.hold == CrownKey.Hold.WORLD and moving:
		var t: float = clampf((at - current.at) / maxf(upcoming.at - current.at, 0.001), 0.0, 1.0)
		var there: Vector2 = _crown_spot(upcoming, at)
		var straight: Vector2 = current.point.lerp(there, t)
		if not current.arc:
			return straight
		var hop: float = current.point.distance_to(there) * CROWN_ARC * 4.0 * t * (1.0 - t)
		return straight - Vector2(0.0, hop)
	return here


func _place_crown(at: float, offset: Vector2) -> void:
	var pair: Array[CrownKey] = _crown_pair(at)
	var current: CrownKey = pair[0]
	_crown.visible = current != null and current.hold != CrownKey.Hold.HIDDEN
	if not _crown.visible:
		return
	_crown.position = _crown_point(at) + offset
	_crown.rotation = current.spin * (at - current.at)


func _fire_flashes(from: float, to: float) -> void:
	for actor: Actor in _actors:
		for frame: Frame in actor.keys:
			if frame.flash and frame.at > from and frame.at <= to:
				actor.view.flash_for(0.25)
