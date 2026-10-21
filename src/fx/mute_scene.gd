class_name MuteScene
extends Node2D
## Reproductor de las escenas mudas del lore (docs/LORE.md): stickmen dibujados con la misma StickmanView del
## juego, sin fisica, movidos por fotogramas clave, y la corona. Sin una sola palabra.
##
## Quien hace una escena hereda de aqui y en _compose() anade actores (add_actor), fotogramas de cada actor
## (key: hora, posicion de la cadera, hacia donde mira y pose de ScenePose), de la corona (crown_at,
## crown_on_head, crown_in_hand), sacudidas (shake_at), parones de impacto (hitstop), efectos (impact, dust,
## wave, trail, swoosh, crown_trail, screen_flash, twinkle) y el fondo que quiera dibujar (_draw_backdrop).
##
## Para que se mueva con vida (principios de animacion):
##   - entre dos fotogramas la pose acelera y frena (Frame.pose_ease, por defecto SMOOTH; BACK se pasa un
##     poco y vuelve) y la cadera va en linea recta salvo que se diga otra cosa (Frame.hip_ease);
##   - la cabeza y las puntas de brazos y piernas llegan un poco tarde (LAG): seguimiento e inercia;
##   - Frame.tilt gira el cuerpo entero (volteretas, caidas como un tronco) y Frame.arc hace volar la cadera
##     por una parabola hasta el siguiente fotograma; al aterrizar nada atraviesa el suelo (floor_y);
##   - hitstop congela la escena un instante en el impacto (solo al reproducir).
##
## Lo que se ve a una hora es FUNCION PURA de esa hora (seek), salvo el paron del hitstop, que solo retrasa el
## reloj al reproducir. Asi las pruebas miran cualquier instante sin esperar. Al reproducir (play) el tiempo
## avanza con el reloj del juego; los destellos (flash) y las apariciones salen al pasar por su hora. Con
## `looping` vuelve a empezar al acabar; si no, emite `finished` una vez.
##
## Coordenadas: las de este nodo. Los stickmen se dibujan `figure_scale` veces mas grandes que en el juego.

signal finished

enum Ease {
	LINEAR,
	SMOOTH,
	OUT,
	IN,
	BACK,
}

enum Fx {
	IMPACT,
	DUST,
	WAVE,
	TRAIL,
	SWOOSH,
	CROWN_TRAIL,
	SCREEN_FLASH,
	TWINKLE,
	GHOSTS,
	BLINK,
	SHOCK,
	CRACKS,
	SPEED_LINES,
}

## Que parte de quien pega toca a quien recibe (mark_contact): la mano, el pie, el cuerpo (embestida) o una
## onda (su frente llega a donde esta).
enum Touch {
	HAND,
	FOOT,
	BODY,
	WAVE,
}

## Cuanto suben las curvas de la corona entre dos fotogramas, en fraccion de la distancia (salto).
const CROWN_ARC: float = 0.35
const CROWN_SIZE: Vector2 = Vector2(24.0, 15.0)
## Retraso (s) con el que cada segmento sigue al cuerpo, en orden de Segment.Id.
const LAG: Array[float] = [0.04, 0.0, 0.0, 0.03, 0.06, 0.03, 0.06, 0.015, 0.035, 0.015, 0.035]
## Lo que se pasa BACK antes de volver.
const BACK_OVERSHOOT: float = 1.70158
const IMPACT_COLOR: Color = Color(1.0, 0.97, 0.85)
const DUST_COLOR: Color = Color(0.78, 0.74, 0.66)
const WAVE_COLOR: Color = Color(0.9, 0.85, 0.7)
## Intervalo con el que se miran hacia atras la mano o la corona para dibujar su estela (s) y cuantas veces.
const TRAIL_STEP: float = 0.012
const TRAIL_SAMPLES: int = 9
## Del inicio de un punetazo (act_punch) a que el puno llega y toca; hueco entre el puno y el pecho (escala 1).
const PUNCH_HIT: float = 0.29
const CHEST_GAP: float = 6.0
## Imagenes fantasma: cuantas, cada cuanto (s) y lo que se ve la primera.
const GHOST_COUNT: int = 4
const GHOST_STEP: float = 0.035
const GHOST_ALPHA: float = 0.45
## El fondo se acerca con la camara menos que las figuras (profundidad): esta parte del zoom.
const BACKDROP_DEPTH: float = 0.5
const BLINK_COLOR: Color = Color(1.0, 0.92, 0.45)
const SHOCK_COLOR: Color = Color(0.62, 0.82, 1.0)
const CRACK_COLOR: Color = Color(0.05, 0.05, 0.04)
const SHADOW_COLOR: Color = Color(0.0, 0.0, 0.0, 0.45)
## Sombra: lo ancha que es (escala 1) y a que altura sobre el suelo deja de verse.
const SHADOW_RADIUS: float = 15.0
const SHADOW_FADE_HEIGHT: float = 110.0

var duration: float = 1.0
var looping: bool = false
var figure_scale: float = 1.0
var time: float = 0.0
var playing: bool = false
## Suelo de la escena (coordenadas de este nodo): nada en el aire baja de aqui. INF = sin suelo.
var floor_y: float = INF
## Donde se ve el centro de la camara (coordenadas de este nodo). Sin fotogramas de camara (camera_at) no hay
## camara: se ve tal cual.
var screen_center: Vector2 = Vector2.ZERO
## Con ellos, la escena suena (sound) y dibuja sombras bajo los stickmen y el brillo de la corona.
var plays_sounds: bool = false
var draws_shadows: bool = false
var crown_glows: bool = false

var _actors: Array[Actor] = []
var _crown_keys: Array[CrownKey] = []
var _shakes: PackedVector3Array = PackedVector3Array()
var _hitstops: PackedVector2Array = PackedVector2Array()
var _effects: Array[Effect] = []
var _crown: CrownSprite = null
var _fx_layer: EffectLayer = null
var _done: bool = false
var _freeze_left: float = 0.0
var _config: StickmanConfig = SpawnManager.CONFIG
var _tint: Color = Color.WHITE
var _shown_at: float = 0.0
var _camera_keys: Array[CameraKey] = []
var _slowmos: PackedVector3Array = PackedVector3Array()
var _contacts: Array[Contact] = []
var _falls: PackedVector3Array = PackedVector3Array()
var _backdrop_xf: Transform2D = Transform2D.IDENTITY
var _ground_xf: Transform2D = Transform2D.IDENTITY
var _sound_at: PackedFloat32Array = PackedFloat32Array()
var _sound_names: Array[StringName] = []
var _sound_db: PackedFloat32Array = PackedFloat32Array()
var _sfx: SfxPlayer = null


## Un stickman de la escena.
class Actor:
	extends RefCounted

	var color: Color = Color.WHITE
	var view: StickmanView = null
	var keys: Array[Frame] = []
	## Pose que se ve ahora (33 numeros), para colocar la corona.
	var pose: PackedFloat32Array = PackedFloat32Array()
	## Sus imagenes fantasma (si tiene algun efecto GHOSTS).
	var ghosts: Array[StickmanView] = []


## Un fotograma de un actor. Lo que dice de como se llega al SIGUIENTE (pose_ease, hip_ease, arc) vale desde
## este hasta aquel.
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
	## Giro del cuerpo entero (grados hacia delante; negativo, hacia atras).
	var tilt: float = 0.0
	## Hasta el siguiente fotograma la cadera sube por una parabola de esta altura (px de la escena).
	var arc: float = 0.0
	var hip_ease: MuteScene.Ease = MuteScene.Ease.LINEAR
	var pose_ease: MuteScene.Ease = MuteScene.Ease.SMOOTH


	## Gira el cuerpo entero `degrees` (hacia delante; negativo, hacia atras).
	func turned(degrees: float) -> Frame:
		tilt = degrees
		return self


	## Hasta el siguiente fotograma vuela por un arco de `height` px.
	func flying(height: float) -> Frame:
		arc = height
		return self


	## Como acelera y frena hasta el siguiente: la cadera y la pose.
	func eased(hip_kind: MuteScene.Ease, pose_kind: MuteScene.Ease) -> Frame:
		hip_ease = hip_kind
		pose_ease = pose_kind
		return self


	## Se aclara un instante al pasar por el (aparecer, recibir un golpe).
	func flashing() -> Frame:
		flash = true
		return self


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
	## Como acelera y frena hasta el siguiente sitio (OUT: sale disparada y frena; IN: cae acelerando).
	var ease: MuteScene.Ease = MuteScene.Ease.LINEAR


## Un efecto de la escena (Fx): a la hora `at`, durante `length`.
class Effect:
	extends RefCounted

	var kind: MuteScene.Fx = MuteScene.Fx.IMPACT
	var at: float = 0.0
	var length: float = 0.2
	var point: Vector2 = Vector2.ZERO
	var to: Vector2 = Vector2.ZERO
	var actor: int = -1
	var size: float = 1.0


## Un fotograma de la camara: a la hora `at` mira a `center` (coordenadas de la escena) con `zoom`.
class CameraKey:
	extends RefCounted

	var at: float = 0.0
	var center: Vector2 = Vector2.ZERO
	var zoom: float = 1.0
	var ease: MuteScene.Ease = MuteScene.Ease.SMOOTH


## Un golpe que debe tocar (para las pruebas): a la hora `at`, `part` de `attacker` toca a `victim`.
class Contact:
	extends RefCounted

	var at: float = 0.0
	var attacker: int = -1
	var victim: int = -1
	var part: MuteScene.Touch = MuteScene.Touch.HAND
	## Con WAVE: el frente de la onda (coordenadas de la escena).
	var front: Vector2 = Vector2.ZERO


## La corona dibujada (la misma forma y los mismos colores que Crown).
class CrownSprite:
	extends Node2D

	var size: Vector2 = CROWN_SIZE


	func _draw() -> void:
		draw_colored_polygon(Crown.make_points(size), Crown.COLOR)
		var band: float = size.y * Crown.BAND_FRACTION
		draw_rect(Rect2(-size.x * 0.5, -band, size.x, band), Crown.COLOR_BAND)


## La capa de los efectos, por encima de los stickmen.
class EffectLayer:
	extends Node2D

	var scene: MuteScene = null


	func _draw() -> void:
		if scene != null:
			scene.draw_effects(self)


## Lo que se mezcla de un actor a una hora (antes de los retrasos de cada segmento).
class Blend:
	extends RefCounted

	var angles: PackedFloat32Array = PackedFloat32Array()
	var tilt: float = 0.0
	var facing: int = 1
	## En el suelo: `hip.x` es la cadera y `hip.y` el suelo. Si no, `hip` es la cadera (escala 1).
	var grounded: bool = true
	var hip: Vector2 = Vector2.ZERO


func _ready() -> void:
	_crown = CrownSprite.new()
	_crown.name = "Crown"
	_crown.size = CROWN_SIZE * figure_scale
	_compose()
	for index: int in _actors.size():
		var actor: Actor = _actors[index]
		if _has_ghosts(index):
			for ghost: int in GHOST_COUNT:
				var view: StickmanView = StickmanView.new()
				view.name = "Actor%dGhost%d" % [index, ghost]
				view.setup(_config, actor.color)
				view.visible = false
				actor.ghosts.append(view)
				add_child(view)
		add_child(actor.view)
	add_child(_crown)
	_fx_layer = EffectLayer.new()
	_fx_layer.name = "Effects"
	_fx_layer.scene = self
	_fx_layer.z_index = 1
	add_child(_fx_layer)
	seek(0.0)


func _process(delta: float) -> void:
	if not playing:
		return
	if _freeze_left > 0.0:
		_freeze_left -= delta
		return
	var previous: float = time
	var next: float = time + delta * get_time_rate(time)
	for stop: Vector2 in _hitstops:
		if time < stop.x and stop.x <= next:
			next = stop.x
			_freeze_left = stop.y
			break
	time = next
	if time >= duration:
		if looping:
			time = fmod(time, duration)
			previous = -1.0
		else:
			time = duration
			playing = false
	_fire_flashes(previous, time)
	_fire_sounds(previous, time)
	seek(time)
	if not playing and not _done:
		_done = true
		finished.emit()


func _draw() -> void:
	draw_set_transform_matrix(_backdrop_xf)
	_draw_backdrop()
	draw_set_transform_matrix(_ground_xf)
	_draw_ground()
	if draws_shadows:
		_draw_shadows()
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Empieza a reproducir desde el principio.
func play() -> void:
	time = 0.0
	_done = false
	_freeze_left = 0.0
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


## Coloca todo como esta a la hora `at` (funcion pura de la hora), visto por la camara.
func seek(at: float) -> void:
	var xf: Transform2D = get_view_transform(at)
	var zoom: float = xf.get_scale().x
	for index: int in _actors.size():
		var actor: Actor = _actors[index]
		var shown: Frame = _actor_key(actor, at)
		actor.pose = _actor_pose(actor, at)
		actor.view.visible = shown.visible
		actor.view.scale = Vector2.ONE * figure_scale * zoom
		actor.view.set_pose(_to_view(actor.pose, xf))
		_place_ghosts(index, at, xf)
	_place_crown(at, xf)
	_shown_at = at
	var camera: Vector3 = get_camera(at)
	var back_zoom: float = 1.0 + (camera.z - 1.0) * BACKDROP_DEPTH
	var back_origin: Vector2 = get_shake(at) * BACKDROP_DEPTH
	if not _camera_keys.is_empty():
		back_origin += screen_center - Vector2(camera.x, camera.y) * back_zoom
	_backdrop_xf = Transform2D(0.0, Vector2(back_zoom, back_zoom), 0.0, back_origin)
	_ground_xf = xf
	queue_redraw()
	if _fx_layer != null:
		_fx_layer.transform = xf
		_fx_layer.queue_redraw()


## Camara a esa hora: x, y = a donde mira (escena) y z = zoom. Sin fotogramas: el centro de la pantalla, 1.
func get_camera(at: float) -> Vector3:
	if _camera_keys.is_empty():
		return Vector3(screen_center.x, screen_center.y, 1.0)
	var before: CameraKey = _camera_keys[0]
	var after: CameraKey = _camera_keys[0]
	for frame: CameraKey in _camera_keys:
		if frame.at <= at:
			before = frame
			after = frame
		elif after == before:
			after = frame
			break
	var t: float = 0.0
	if after != before and after.at > before.at:
		t = ease_value(before.ease, (at - before.at) / (after.at - before.at))
	var center: Vector2 = before.center.lerp(after.center, t)
	return Vector3(center.x, center.y, lerpf(before.zoom, after.zoom, t))


## De coordenadas de la escena a las de este nodo a esa hora: la camara y la sacudida.
func get_view_transform(at: float) -> Transform2D:
	var camera: Vector3 = get_camera(at)
	var origin: Vector2 = get_shake(at)
	if not _camera_keys.is_empty():
		origin += screen_center - Vector2(camera.x, camera.y) * camera.z
	return Transform2D(0.0, Vector2(camera.z, camera.z), 0.0, origin)


## Transformacion de una capa de fondo a `depth` de profundidad (0 = el cielo, quieto; 1 = a la altura de las
## figuras, como el suelo; entre medias se acerca y se mueve menos con la camara). Para _draw_backdrop.
func get_layer_transform(depth: float) -> Transform2D:
	var camera: Vector3 = get_camera(_shown_at)
	var zoom: float = 1.0 + (camera.z - 1.0) * depth
	var looked: Vector2 = Vector2(camera.x, camera.y) * depth + screen_center * (1.0 - depth)
	var origin: Vector2 = get_shake(_shown_at) * depth
	if not _camera_keys.is_empty():
		origin += screen_center - looked * zoom
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, origin)


## Lo deprisa que pasa la escena a esa hora (camara lenta: menos de 1).
func get_time_rate(at: float) -> float:
	for slow: Vector3 in _slowmos:
		if at >= slow.x and at < slow.x + slow.y:
			return slow.z
	return 1.0


## Los golpes que deben tocar (pruebas).
func get_contacts() -> Array[Contact]:
	return _contacts


## Las caidas (x = actor, y = desde, z = hasta), para comprobar que nadie se dobla (pruebas).
func get_falls() -> PackedVector3Array:
	return _falls


func get_actor_count() -> int:
	return _actors.size()


## Pose del actor a esa hora, en coordenadas de la escena a escala 1 (sin sacudida).
func get_actor_pose(index: int, at: float) -> PackedFloat32Array:
	return _actor_pose(_actors[index], at)


## Pie cercano (final de la espinilla) del actor a esa hora, en coordenadas de la escena.
func get_foot(index: int, at: float) -> Vector2:
	var pose: PackedFloat32Array = _actor_pose(_actors[index], at)
	var at_shin: int = Segment.Id.SHIN_NEAR * 3
	var half: Vector2 = Vector2(0.0, _config.bone_lengths[Segment.Id.SHIN_NEAR] * 0.5)
	return (Vector2(pose[at_shin], pose[at_shin + 1]) + half.rotated(pose[at_shin + 2])) * figure_scale


## Mano cercana del actor a esa hora, en coordenadas de la escena.
func get_hand(index: int, at: float) -> Vector2:
	return ScenePose.get_near_hand(_config, _actor_pose(_actors[index], at)) * figure_scale


## Centro del pecho del actor a esa hora, en coordenadas de la escena.
func get_chest(index: int, at: float) -> Vector2:
	return ScenePose.get_chest(_actor_pose(_actors[index], at)) * figure_scale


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


## Los parones de impacto (x = hora, y = lo que dura).
func get_hitstops() -> PackedVector2Array:
	return _hitstops


## Los efectos de un tipo (pruebas).
func get_effects(kind: Fx) -> Array[Effect]:
	var found: Array[Effect] = []
	for effect: Effect in _effects:
		if effect.kind == kind:
			found.append(effect)
	return found


## Valor de 0 a 1 con la forma de `kind` (aceleracion y frenado) para un avance `t` de 0 a 1.
static func ease_value(kind: Ease, t: float) -> float:
	var x: float = clampf(t, 0.0, 1.0)
	match kind:
		Ease.SMOOTH:
			return x * x * (3.0 - 2.0 * x)
		Ease.OUT:
			return 1.0 - (1.0 - x) * (1.0 - x)
		Ease.IN:
			return x * x
		Ease.BACK:
			var y: float = x - 1.0
			return 1.0 + (BACK_OVERSHOOT + 1.0) * y * y * y + BACK_OVERSHOOT * y * y
	return x

# --- Para las escenas ---


## Lo que monta cada escena: actores, fotogramas, corona, sacudidas y efectos. Por defecto, nada.
func _compose() -> void:
	pass


## Lo que dibuja cada escena de fondo lejano (cielo, arboles), con menos zoom que las figuras (profundidad).
## En coordenadas de la escena. Por defecto, nada.
func _draw_backdrop() -> void:
	pass


## Lo que dibuja cada escena a la altura de las figuras (el suelo): se mueve igual que ellas con la camara.
## En coordenadas de la escena. Por defecto, nada.
func _draw_ground() -> void:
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
## recta, girando `spin` rad/s, con la aceleracion de `ease`.
func crown_at(
	at: float,
	point: Vector2,
	spin: float = 0.0,
	arc: bool = true,
	ease: Ease = Ease.LINEAR,
) -> void:
	var frame: CrownKey = _add_crown_key(at, CrownKey.Hold.WORLD, -1)
	frame.point = point
	frame.spin = spin
	frame.arc = arc
	frame.ease = ease


func crown_on_head(at: float, actor: int) -> void:
	_add_crown_key(at, CrownKey.Hold.HEAD, actor)


func crown_in_hand(at: float, actor: int) -> void:
	_add_crown_key(at, CrownKey.Hold.HAND, actor)


func crown_hidden(at: float) -> void:
	_add_crown_key(at, CrownKey.Hold.HIDDEN, -1)


## Sacudida de la escena desde `at`, de `strength` px, que se apaga en `length` s.
func shake_at(at: float, strength: float, length: float) -> void:
	_shakes.append(Vector3(at, strength, length))


## Al reproducir, la escena se congela `seconds` al llegar a `at` (el impacto se nota).
func hitstop(at: float, seconds: float) -> void:
	_hitstops.append(Vector2(at, seconds))


## Destello de impacto (circulo blanco y rayos) en `point`; `size` lo agranda.
func impact(at: float, point: Vector2, size: float = 1.0) -> void:
	_add_effect(Fx.IMPACT, at, 0.22, point, Vector2.ZERO, -1, size)


## Nube de polvo en el suelo, en `point`.
func dust(at: float, point: Vector2, size: float = 1.0) -> void:
	_add_effect(Fx.DUST, at, 0.6, point, Vector2.ZERO, -1, size)


## Onda por el suelo de `from` a `to` en `length` s (la del pisoton).
func wave(at: float, length: float, from: Vector2, to: Vector2) -> void:
	_add_effect(Fx.WAVE, at, length, from, to, -1, 1.0)


## Lineas de velocidad detras de un actor durante `length` s.
func trail(actor: int, at: float, length: float) -> void:
	_add_effect(Fx.TRAIL, at, length, Vector2.ZERO, Vector2.ZERO, actor, 1.0)


## Estela de la mano cercana de un actor durante `length` s (un punetazo).
func swoosh(actor: int, at: float, length: float) -> void:
	_add_effect(Fx.SWOOSH, at, length, Vector2.ZERO, Vector2.ZERO, actor, 1.0)


## Estela de la corona durante `length` s.
func crown_trail(at: float, length: float) -> void:
	_add_effect(Fx.CROWN_TRAIL, at, length, Vector2.ZERO, Vector2.ZERO, -1, 1.0)


## Destello de toda la pantalla (el golpe mas fuerte).
func screen_flash(at: float, length: float) -> void:
	_add_effect(Fx.SCREEN_FLASH, at, length, Vector2.ZERO, Vector2.ZERO, -1, 1.0)


## Un brillo de estrella en `point` (la corona perdiendose en el cielo).
func twinkle(at: float, point: Vector2, length: float = 0.6) -> void:
	_add_effect(Fx.TWINKLE, at, length, point, Vector2.ZERO, -1, 1.0)


## Distancia de la cadera de quien pega a la de quien recibe para que el puno de PUNCH toque el pecho.
func get_punch_reach() -> float:
	return absf(get_reach_x(0.0, 1, ScenePose.PUNCH)) + CHEST_GAP * figure_scale


## (Para las escenas) Un punetazo de `actor` de pie en `x` (sobre floor_y), mirando a `facing`: carga el brazo
## atras (anticipacion), lo suelta de golpe pasandose un poco (BACK) y vuelve. Empieza a `start`; el puno
## llega (y toca) a `start + PUNCH_HIT`, que devuelve. `turn`: el giro que ya lleva el cuerpo (Frame.tilt).
func act_punch(actor: int, x: float, facing: int, start: float, turn: float = 0.0) -> float:
	key(actor, start, x, floor_y, facing, ScenePose.STAND).turned(turn)
	key(actor, start + 0.18, x, floor_y, facing, ScenePose.PUNCH_WINDUP).turned(turn).eased(
		Ease.LINEAR,
		Ease.BACK,
	)
	key(actor, start + PUNCH_HIT - 0.05, x, floor_y, facing, ScenePose.PUNCH).turned(turn)
	key(actor, start + PUNCH_HIT + 0.3, x, floor_y, facing, ScenePose.PUNCH).turned(turn)
	key(actor, start + PUNCH_HIT + 0.55, x, floor_y, facing, ScenePose.STAND).turned(turn)
	swoosh(actor, start + 0.2, PUNCH_HIT - 0.12)
	return start + PUNCH_HIT


## (Para las escenas) El impacto en `point` a la hora `at`: parada, destello y sacudida (`shake`, en px a la
## escala de la intro: se ajusta a figure_scale).
func act_hit(at: float, point: Vector2, size: float, stop: float, shake: float) -> void:
	impact(at, point, size)
	sound(at, SfxLibrary.HIT_HEAVY if size >= 1.2 else SfxLibrary.HIT_LIGHT)
	hitstop(at, stop)
	shake_at(at, shake * figure_scale / 3.0, 0.35)


## (Para las escenas) `actor` recibe un golpe de frente a la hora `at` (estaba en `x`, mirando a `facing`) y
## sale volando de espaldas hasta `land_x` por un arco de `height` px; cae entero en `land_pose`, rebota y
## levanta polvo. Devuelve donde se queda tumbado.
func act_knock_back(
	actor: int,
	at: float,
	x: float,
	facing: int,
	land_x: float,
	height: float,
	land_pose: StringName,
) -> float:
	var flight: float = 0.55
	key(actor, at - 0.01, x, floor_y, facing, ScenePose.STAND)
	key(actor, at + 0.04, x, floor_y, facing, ScenePose.HURT).flashing().flying(height)
	trail(actor, at + 0.05, flight - 0.1)
	var lands: float = at + 0.04 + flight
	key(actor, lands, land_x, floor_y, facing, land_pose).flying(9.0 * figure_scale)
	dust(lands, Vector2(land_x, floor_y), 1.2)
	shake_at(lands, 2.7 * figure_scale, 0.2)
	sound(lands, SfxLibrary.LAND)
	var rest_x: float = land_x - facing * 8.0 * figure_scale
	key(actor, lands + 0.22, rest_x, floor_y, facing, land_pose)
	dust(lands + 0.22, Vector2(rest_x, floor_y), 0.7)
	return rest_x


## (Para las escenas) `actor`, lanzado desde atras a la hora `at` (estaba en `x` mirando a la derecha): sube
## `apex` px dando una voltereta hacia delante y cae boca abajo en `land_x`. Sus fotogramas siguientes deben
## llevar `turned(360.0)` (ya ha dado la vuelta).
func act_flip_forward(actor: int, at: float, x: float, land_x: float, apex: float) -> void:
	key(actor, at + 0.03, x, floor_y, 1, ScenePose.HURT).flashing().eased(Ease.OUT, Ease.SMOOTH)
	trail(actor, at + 0.05, 0.7)
	var top: float = at + 0.4
	key(actor, top, lerpf(x, land_x, 0.5), floor_y - apex, 1, ScenePose.FLY, false) \
			.turned(210.0) \
			.eased(Ease.IN, Ease.SMOOTH)
	var lands: float = at + 0.8
	key(actor, lands, land_x, floor_y, 1, ScenePose.LIE_FRONT).turned(360.0).flying(
		8.0 * figure_scale,
	)
	dust(lands, Vector2(land_x, floor_y), 1.3)
	shake_at(lands, 3.3 * figure_scale, 0.25)
	sound(lands, SfxLibrary.LAND)
	key(actor, lands + 0.22, land_x + 6.0 * figure_scale, floor_y, 1, ScenePose.LIE_FRONT).turned(
		360.0
	)


## La camara mira a `center` con `zoom` a la hora `at`; de ahi va al siguiente con la aceleracion de `ease`.
func camera_at(at: float, center: Vector2, zoom: float = 1.0, ease: Ease = Ease.SMOOTH) -> void:
	var frame: CameraKey = CameraKey.new()
	frame.at = at
	frame.center = center
	frame.zoom = zoom
	frame.ease = ease
	_camera_keys.append(frame)
	_camera_keys.sort_custom(
		func(a: CameraKey, b: CameraKey) -> bool:
			return a.at < b.at,
	)


## Que suene `name` (SfxLibrary, AbilitySfx...) al pasar por `at` (solo con plays_sounds, al reproducir).
func sound(at: float, name: StringName, volume_db: float = 0.0) -> void:
	_sound_at.append(at)
	_sound_names.append(name)
	_sound_db.append(volume_db)


## Los sonidos de la escena, en orden de hora (pruebas).
func get_sound_names() -> Array[StringName]:
	return _sound_names


## Camara lenta: de `at` durante `length` s de escena, el reloj va a `rate` (0.25 = cuatro veces mas lento).
func slowmo(at: float, length: float, rate: float) -> void:
	_slowmos.append(Vector3(at, length, rate))


## Imagenes fantasma detras de `actor` durante `length` s (un movimiento muy rapido).
func ghosts(actor: int, at: float, length: float) -> void:
	_add_effect(Fx.GHOSTS, at, length, Vector2.ZERO, Vector2.ZERO, actor, 1.0)


## El Blink: destello donde se va (`from`) y donde aparece (`to`), con un rastro entre los dos.
func blink(at: float, from: Vector2, to: Vector2) -> void:
	_add_effect(Fx.BLINK, at, 0.32, from, to, -1, 1.0)


## Onda de choque: tres arcos que viajan de `from` a `to` en `length` s (llega a su objetivo al acabar).
func shock(at: float, length: float, from: Vector2, to: Vector2) -> void:
	_add_effect(Fx.SHOCK, at, length, from, to, -1, 1.0)


## Lineas de velocidad alrededor de `point` (estilo anime) durante `length` s: el momento clave.
func speed_lines(at: float, length: float, point: Vector2) -> void:
	_add_effect(Fx.SPEED_LINES, at, length, point, Vector2.ZERO, -1, 1.0)


## Grietas en el suelo desde `point` que duran `length` s.
func cracks(at: float, point: Vector2, length: float = 2.5) -> void:
	_add_effect(Fx.CRACKS, at, length, point, Vector2.ZERO, -1, 1.0)


## (Pruebas) A la hora `at`, `part` de `attacker` toca a `victim`. Con WAVE, `front` es el frente de la onda.
func mark_contact(
	at: float,
	attacker: int,
	victim: int,
	part: Touch,
	front: Vector2 = Vector2.ZERO,
) -> void:
	var contact: Contact = Contact.new()
	contact.at = at
	contact.attacker = attacker
	contact.victim = victim
	contact.part = part
	contact.front = front
	_contacts.append(contact)


## (Pruebas) `actor` cae entre `from` y `to` (y acaba tumbado).
func mark_fall(actor: int, from: float, to: float) -> void:
	_falls.append(Vector3(actor, from, to))


## X de la mano cercana de un actor de pie en `x` con esa pose (escala de la escena): para colocar a la
## victima de un golpe justo donde llega el puno.
func get_reach_x(x: float, facing: int, pose: StringName) -> float:
	var built: PackedFloat32Array = ScenePose.build_on_ground(
		_config,
		x / figure_scale,
		0.0,
		facing,
		ScenePose.preset(pose),
	)
	return ScenePose.get_near_hand(_config, built).x * figure_scale

# --- Efectos (los dibuja EffectLayer) ---


## Dibuja los efectos vivos a la hora que se ve, en `canvas`.
func draw_effects(canvas: Node2D) -> void:
	if crown_glows and is_crown_visible(_shown_at):
		_draw_glow(canvas, _crown_point(_shown_at), 26.0 * figure_scale, Crown.COLOR, 0.07)
	for effect: Effect in _effects:
		var since: float = _shown_at - effect.at
		if since < 0.0 or since > effect.length:
			continue
		var k: float = since / maxf(effect.length, 0.001)
		match effect.kind:
			Fx.IMPACT:
				_draw_impact(canvas, effect, k)
			Fx.DUST:
				_draw_dust(canvas, effect, k)
			Fx.WAVE:
				_draw_wave(canvas, effect, k)
			Fx.TRAIL:
				_draw_trail(canvas, effect, k)
			Fx.SWOOSH:
				_draw_swoosh(canvas, effect, k)
			Fx.CROWN_TRAIL:
				_draw_crown_trail(canvas, k)
			Fx.SCREEN_FLASH:
				var flash: Color = Color(IMPACT_COLOR, 0.45 * (1.0 - k) * (1.0 - k))
				canvas.draw_rect(Rect2(-4000.0, -4000.0, 8000.0, 8000.0), flash)
			Fx.TWINKLE:
				_draw_twinkle(canvas, effect, k)
			Fx.BLINK:
				_draw_blink(canvas, effect, k)
			Fx.SHOCK:
				_draw_shock(canvas, effect, k)
			Fx.CRACKS:
				_draw_cracks(canvas, effect, k)
			Fx.SPEED_LINES:
				_draw_speed_lines(canvas, effect, k)


func _draw_impact(canvas: Node2D, effect: Effect, k: float) -> void:
	var s: float = figure_scale * effect.size
	var center: Vector2 = effect.point
	var fade: float = 1.0 - k
	# El fogonazo ilumina alrededor.
	_draw_glow(canvas, center, 70.0 * s, IMPACT_COLOR, 0.1 * fade)
	canvas.draw_circle(center, 15.0 * s * (0.5 + 0.9 * k), Color(IMPACT_COLOR, 0.85 * fade * fade))
	for ray: int in 10:
		var direction: Vector2 = Vector2.RIGHT.rotated(TAU * ray / 10.0 + 0.35)
		var inner: float = 10.0 * s * (0.6 + 1.4 * k)
		var outer: float = inner + 20.0 * s * (1.0 - 0.6 * k) * (1.0 if ray % 2 == 0 else 0.55)
		canvas.draw_line(
			center + direction * inner,
			center + direction * outer,
			Color(IMPACT_COLOR, fade),
			maxf(1.5 * s * fade, 1.0),
		)


func _draw_dust(canvas: Node2D, effect: Effect, k: float) -> void:
	var s: float = figure_scale * effect.size
	var base: Vector2 = effect.point
	var fade: float = 1.0 - k
	for puff: int in 6:
		var side: float = -1.0 if puff % 2 == 0 else 1.0
		var spread: float = (4.0 + 3.0 * float(puff >> 1)) * s * (0.3 + k)
		var lift: float = (2.0 + float(puff % 3)) * s * k
		var radius: float = (2.5 + 1.2 * float(puff % 3)) * s * (0.6 + 0.8 * k)
		canvas.draw_circle(
			base + Vector2(side * spread, -lift - radius * 0.5),
			radius,
			Color(DUST_COLOR, 0.45 * fade),
		)


func _draw_wave(canvas: Node2D, effect: Effect, k: float) -> void:
	var s: float = figure_scale * effect.size
	var front: Vector2 = effect.point.lerp(effect.to, ease_value(Ease.OUT, k))
	var start: Vector2 = effect.point
	canvas.draw_line(start, front, Color(WAVE_COLOR, 0.35 * (1.0 - k)), 1.5 * s)
	canvas.draw_arc(front, 18.0 * s, PI, TAU, 18, Color(WAVE_COLOR, 0.9), 3.0 * s)
	canvas.draw_arc(front, 11.0 * s, PI, TAU, 14, Color(WAVE_COLOR, 0.6), 2.0 * s)
	canvas.draw_arc(front, 5.0 * s, PI, TAU, 10, Color(WAVE_COLOR, 0.4), 1.4 * s)
	# Polvo que va dejando detras.
	for puff: int in 5:
		var back: float = float(puff) / 5.0
		var at: Vector2 = start.lerp(front, 1.0 - back * 0.6)
		canvas.draw_circle(
			at + Vector2(0.0, -2.0 * s),
			(2.0 + 1.5 * back) * s,
			Color(DUST_COLOR, 0.35 * (1.0 - back) * (1.0 - k * 0.5)),
		)


func _draw_trail(canvas: Node2D, effect: Effect, k: float) -> void:
	if effect.actor < 0 or effect.actor >= _actors.size():
		return
	var now: Vector2 = get_chest(effect.actor, _shown_at)
	var before: Vector2 = get_chest(effect.actor, _shown_at - 0.05)
	var motion: Vector2 = now - before
	if motion.length() < 2.0:
		return
	var back: Vector2 = -motion.normalized()
	var across: Vector2 = back.orthogonal()
	var length: float = clampf(motion.length() * 2.2, 10.0 * figure_scale, 40.0 * figure_scale)
	var color: Color = Color(_actors[effect.actor].color, 0.55 * (1.0 - k))
	for line: int in 4:
		var side: float = (float(line) - 1.5) * 5.0 * figure_scale
		var origin: Vector2 = now + across * side + back * 8.0 * figure_scale
		var reach: float = length * (1.0 if line % 2 == 0 else 0.7)
		canvas.draw_line(origin, origin + back * reach, color, 1.2 * figure_scale)


func _draw_swoosh(canvas: Node2D, effect: Effect, k: float) -> void:
	if effect.actor < 0 or effect.actor >= _actors.size():
		return
	var points: PackedVector2Array = PackedVector2Array()
	for sample: int in TRAIL_SAMPLES:
		points.append(get_hand(effect.actor, _shown_at - sample * TRAIL_STEP))
	for index: int in range(1, points.size()):
		var left: float = 1.0 - float(index) / points.size()
		canvas.draw_line(
			points[index - 1],
			points[index],
			Color(IMPACT_COLOR, 0.7 * left * (1.0 - k)),
			maxf(3.0 * figure_scale * left, 1.0),
		)


func _draw_crown_trail(canvas: Node2D, k: float) -> void:
	var previous: Vector2 = _crown_point(_shown_at)
	for sample: int in range(1, TRAIL_SAMPLES + 3):
		var point: Vector2 = _crown_point(_shown_at - sample * TRAIL_STEP * 2.0)
		var left: float = 1.0 - float(sample) / (TRAIL_SAMPLES + 3)
		canvas.draw_line(
			previous,
			point,
			Color(Crown.COLOR, 0.6 * left * (1.0 - k * 0.5)),
			maxf(5.0 * figure_scale * left, 1.0),
		)
		previous = point


func _draw_twinkle(canvas: Node2D, effect: Effect, k: float) -> void:
	var center: Vector2 = effect.point
	var grow: float = sin(k * PI)
	var arm: float = 14.0 * figure_scale * grow
	var color: Color = Color(Crown.COLOR.lightened(0.5), grow)
	canvas.draw_line(
		center - Vector2(arm, 0.0),
		center + Vector2(arm, 0.0),
		color,
		1.2 * figure_scale,
	)
	canvas.draw_line(
		center - Vector2(0.0, arm),
		center + Vector2(0.0, arm),
		color,
		1.2 * figure_scale,
	)
	canvas.draw_circle(center, 2.0 * figure_scale * grow, color)


## Un halo de luz: circulos que se apagan hacia fuera.
func _draw_glow(
	canvas: Node2D,
	center: Vector2,
	radius: float,
	color: Color,
	strength: float,
) -> void:
	for ring: int in 6:
		var t: float = float(ring + 1) / 6.0
		canvas.draw_circle(center, radius * t, Color(color, strength * (1.0 - t * 0.8)))


func _draw_blink(canvas: Node2D, effect: Effect, k: float) -> void:
	var s: float = figure_scale
	var fade: float = 1.0 - k
	for end: Vector2 in [effect.point, effect.to]:
		var radius: float = 10.0 * s * (0.4 + 1.6 * k)
		canvas.draw_arc(end, radius, 0.0, TAU, 24, Color(BLINK_COLOR, fade), 1.6 * s)
		for ray: int in 6:
			var direction: Vector2 = Vector2.RIGHT.rotated(TAU * ray / 6.0)
			canvas.draw_line(
				end + direction * radius * 0.6,
				end + direction * radius * 1.3,
				Color(BLINK_COLOR, fade),
				maxf(1.2 * s * fade, 1.0),
			)
	var dashes: int = 10
	for dash: int in dashes:
		if dash % 2 == 1:
			continue
		var a: Vector2 = effect.point.lerp(effect.to, float(dash) / dashes)
		var b: Vector2 = effect.point.lerp(effect.to, float(dash + 1) / dashes)
		canvas.draw_line(a, b, Color(BLINK_COLOR, 0.5 * fade), 1.0 * s)


func _draw_shock(canvas: Node2D, effect: Effect, k: float) -> void:
	var s: float = figure_scale
	var direction: Vector2 = (effect.to - effect.point).normalized()
	var front: Vector2 = effect.point.lerp(effect.to, k)
	var heading: float = direction.angle()
	for ring: int in 3:
		var center: Vector2 = front - direction * ring * 7.0 * s
		var radius: float = (12.0 + ring * 4.0) * s
		canvas.draw_arc(
			center - direction * radius,
			radius,
			heading - 0.9,
			heading + 0.9,
			14,
			Color(SHOCK_COLOR, 0.9 - ring * 0.25),
			(2.4 - ring * 0.5) * s,
		)
	# Donde sale: un destello que se apaga enseguida.
	var start_fade: float = clampf(1.0 - k * 4.0, 0.0, 1.0)
	if start_fade > 0.0:
		canvas.draw_circle(
			effect.point,
			8.0 * s * (1.0 + k * 3.0),
			Color(SHOCK_COLOR, 0.6 * start_fade),
		)


func _draw_speed_lines(canvas: Node2D, effect: Effect, k: float) -> void:
	var fade: float = minf(k * 6.0, 1.0) * (1.0 - k)
	# Cambian cada 1/30 s (parpadean, como dibujadas a mano).
	var frame: int = floori(_shown_at * 30.0)
	for line: int in 40:
		var angle: float = TAU * fposmod(float(line * 97 + frame * 31), 360.0) / 360.0
		var inner: float = (110.0 + fposmod(float(line * 53 + frame * 17), 60.0)) * figure_scale
		var outer: float = inner + (90.0 + fposmod(float(line * 29), 120.0)) * figure_scale
		var direction: Vector2 = Vector2.RIGHT.rotated(angle)
		canvas.draw_line(
			effect.point + direction * inner,
			effect.point + direction * outer,
			Color(IMPACT_COLOR, 0.35 * fade),
			(0.6 + fposmod(float(line), 3.0) * 0.4) * figure_scale,
		)


func _draw_cracks(canvas: Node2D, effect: Effect, k: float) -> void:
	var alpha: float = 1.0 if k < 0.7 else (1.0 - k) / 0.3
	var grow: float = clampf(k * 12.0, 0.0, 1.0)
	for crack: int in 5:
		var side: float = -1.0 if crack % 2 == 0 else 1.0
		var points: PackedVector2Array = PackedVector2Array([effect.point])
		var at: Vector2 = effect.point
		for step: int in 4:
			var jitter: float = sin(float(crack * 7 + step * 13)) * 3.0 * figure_scale
			at += Vector2(side * (6.0 + crack * 1.5) * figure_scale * grow, jitter * 0.4 + 0.5)
			points.append(at)
		canvas.draw_polyline(points, Color(CRACK_COLOR, 0.85 * alpha), 1.2 * figure_scale)

# --- Por dentro ---


## Una sombra en el suelo bajo cada stickman a la vista, mas debil y pequena cuanto mas alto esta.
func _draw_shadows() -> void:
	if floor_y >= INF:
		return
	for actor: Actor in _actors:
		if not actor.view.visible or actor.pose.is_empty():
			continue
		var lowest: float = ScenePose.get_lowest_y(_config, actor.pose) * figure_scale
		var height: float = maxf(floor_y - lowest, 0.0)
		var left: float = clampf(1.0 - height / (SHADOW_FADE_HEIGHT * figure_scale), 0.0, 1.0)
		if left <= 0.0:
			continue
		var x: float = actor.pose[Segment.Id.HIP * 3] * figure_scale
		var radius: float = SHADOW_RADIUS * figure_scale * (0.6 + 0.4 * left)
		draw_set_transform_matrix(
			_ground_xf * Transform2D(0.0, Vector2(1.0, 0.22), 0.0, Vector2(x, floor_y))
		)
		draw_circle(Vector2.ZERO, radius, Color(SHADOW_COLOR, SHADOW_COLOR.a * left))
	draw_set_transform_matrix(_ground_xf)


func _fire_sounds(from: float, to: float) -> void:
	if not plays_sounds:
		return
	if _sfx == null:
		var root: Node = get_tree().current_scene if is_inside_tree() else null
		_sfx = root.get_node_or_null("SfxPlayer") as SfxPlayer if root != null else null
		if _sfx == null:
			return
	for index: int in _sound_at.size():
		if _sound_at[index] > from and _sound_at[index] <= to:
			_sfx.play(_sound_names[index], NAN, _sound_db[index])


func _has_ghosts(actor: int) -> bool:
	for effect: Effect in _effects:
		if effect.kind == Fx.GHOSTS and effect.actor == actor:
			return true
	return false


## Las imagenes fantasma de un actor a esa hora: poses de un poco antes, cada vez mas tenues.
func _place_ghosts(index: int, at: float, xf: Transform2D) -> void:
	var actor: Actor = _actors[index]
	if actor.ghosts.is_empty():
		return
	var strength: float = 0.0
	for effect: Effect in _effects:
		if effect.kind != Fx.GHOSTS or effect.actor != index:
			continue
		var since: float = at - effect.at
		if since >= 0.0 and since <= effect.length:
			strength = maxf(strength, 1.0 - since / effect.length * 0.5)
	for ghost: int in actor.ghosts.size():
		var view: StickmanView = actor.ghosts[ghost]
		view.visible = strength > 0.0 and actor.view.visible
		if not view.visible:
			continue
		var pose: PackedFloat32Array = _actor_pose(actor, at - (ghost + 1) * GHOST_STEP)
		view.scale = actor.view.scale
		view.set_pose(_to_view(pose, xf))
		var fade: float = GHOST_ALPHA * strength * (1.0 - float(ghost) / GHOST_COUNT)
		view.modulate = Color(_tint.r, _tint.g, _tint.b, _tint.a * fade)


func _add_effect(
	kind: Fx,
	at: float,
	length: float,
	point: Vector2,
	to: Vector2,
	actor: int,
	size: float,
) -> void:
	var effect: Effect = Effect.new()
	effect.kind = kind
	effect.at = at
	effect.length = length
	effect.point = point
	effect.to = to
	effect.actor = actor
	effect.size = size
	_effects.append(effect)


func _actor_key(actor: Actor, at: float) -> Frame:
	var shown: Frame = actor.keys[0]
	for frame: Frame in actor.keys:
		if frame.at <= at:
			shown = frame
	return shown


## Lo que se mezcla del actor a esa hora: el fotograma de antes y el de despues.
func _blend(actor: Actor, at: float) -> Blend:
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
	var blend: Blend = Blend.new()
	var pose_t: float = ease_value(before.pose_ease, t)
	var hip_t: float = ease_value(before.hip_ease, t)
	blend.angles = ScenePose.blend(before.angles, after.angles, pose_t)
	blend.tilt = lerpf(before.tilt, after.tilt, pose_t)
	blend.facing = before.facing if t < 0.5 else after.facing
	if before.grounded and (after.grounded or t <= 0.0) and before.arc == 0.0:
		blend.grounded = true
		blend.hip = Vector2(lerpf(before.hip.x, after.hip.x, hip_t), before.hip.y)
		if after.grounded:
			blend.hip.y = lerpf(before.hip.y, after.hip.y, hip_t)
		return blend
	# En el aire (o entre el suelo y el aire): la cadera de verdad de cada fotograma, mezclada.
	var from: Vector2 = _frame_hip(before)
	var to: Vector2 = _frame_hip(after)
	var hip: Vector2 = from.lerp(to, hip_t)
	hip.y -= before.arc / figure_scale * 4.0 * t * (1.0 - t)
	blend.grounded = false
	blend.hip = hip
	return blend


## La cadera de un fotograma (escala 1): la suya si va en el aire, la que le deja en el suelo si no.
func _frame_hip(frame: Frame) -> Vector2:
	var scaled: Vector2 = frame.hip / figure_scale
	if not frame.grounded:
		return scaled
	var built: PackedFloat32Array = ScenePose.build_on_ground(
		_config,
		scaled.x,
		scaled.y,
		frame.facing,
		frame.angles,
		frame.tilt,
	)
	return Vector2(built[Segment.Id.HIP * 3], built[Segment.Id.HIP * 3 + 1])


func _actor_pose(actor: Actor, at: float) -> PackedFloat32Array:
	var blend: Blend = _blend(actor, at)
	# Seguimiento: cada segmento toma su angulo de un poco antes (si en ese instante miraba al mismo lado).
	var angles: PackedFloat32Array = blend.angles.duplicate()
	for segment: int in Segment.COUNT:
		if LAG[segment] <= 0.0 or at - LAG[segment] < 0.0:
			continue
		var late: Blend = _blend(actor, at - LAG[segment])
		if late.facing == blend.facing:
			angles[segment] = late.angles[segment]
	if blend.grounded:
		var ground: float = blend.hip.y / figure_scale
		return ScenePose.build_on_ground(
			_config,
			blend.hip.x / figure_scale,
			ground,
			blend.facing,
			angles,
			blend.tilt,
		)
	var pose: PackedFloat32Array = ScenePose.build(
		_config,
		blend.hip,
		blend.facing,
		angles,
		blend.tilt,
	)
	if floor_y < INF:
		var lowest: float = ScenePose.get_lowest_y(_config, pose)
		var floor_scaled: float = floor_y / figure_scale
		if lowest > floor_scaled:
			pose = ScenePose.build(
				_config,
				blend.hip - Vector2(0.0, lowest - floor_scaled),
				blend.facing,
				angles,
				blend.tilt,
			)
	return pose


## La pose de la escena (a escala 1) pasada a lo que dibuja la vista (que lleva la escala y el zoom), vista por
## la camara `xf` y movida a donde esta este nodo.
func _to_view(pose: PackedFloat32Array, xf: Transform2D) -> PackedFloat32Array:
	var shown: PackedFloat32Array = pose.duplicate()
	var view_scale: float = figure_scale * xf.get_scale().x
	for segment: int in Segment.COUNT:
		var point: Vector2 = Vector2(pose[segment * 3], pose[segment * 3 + 1]) * figure_scale
		var placed: Vector2 = (xf * point + global_position) / view_scale
		shown[segment * 3] = placed.x
		shown[segment * 3 + 1] = placed.y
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
		var t: float = ease_value(
			current.ease,
			(at - current.at) / maxf(upcoming.at - current.at, 0.001),
		)
		var there: Vector2 = _crown_spot(upcoming, at)
		var straight: Vector2 = current.point.lerp(there, t)
		if not current.arc:
			return straight
		var hop: float = current.point.distance_to(there) * CROWN_ARC * 4.0 * t * (1.0 - t)
		return straight - Vector2(0.0, hop)
	return here


func _place_crown(at: float, xf: Transform2D) -> void:
	var pair: Array[CrownKey] = _crown_pair(at)
	var current: CrownKey = pair[0]
	_crown.visible = current != null and current.hold != CrownKey.Hold.HIDDEN
	if not _crown.visible:
		return
	_crown.position = xf * _crown_point(at)
	_crown.scale = xf.get_scale()
	_crown.rotation = current.spin * (at - current.at)


func _fire_flashes(from: float, to: float) -> void:
	for actor: Actor in _actors:
		for frame: Frame in actor.keys:
			if frame.flash and frame.at > from and frame.at <= to:
				actor.view.flash_for(0.25)
