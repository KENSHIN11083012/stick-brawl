class_name StrikeTrail
extends Node2D
## Estela del golpe (sub-fase P6b): mientras un golpe sale, se dibuja una media luna blanca alrededor
## del hombro que acaba en el puno, como el "swoosh" del original: gruesa en el centro, fina en las
## puntas, abierta SWEEP_DEGREES por detras del puno. Al acabar el golpe se apaga en FADE_TICKS
## (0.1 s). Solo adorno: lo crea FxRig bajo World/Fx, lee posiciones y no toca la fisica ni viaja por
## la red.
##
## FxRig llama a track() en cada tick de fisica con el puno y el hombro de cada jugador y si su golpe
## esta saliendo (hitbox encendido en los stickmen de este PC; en los titeres, la ventana de golpe que
## se deduce de su marca ATTACKING). Sin golpe, la estela envejece un tick por tick y se va sola.

## Ticks que tarda en apagarse al acabar el golpe (0.1 s a 120 Hz).
const FADE_TICKS: int = 12
## Grosor (px) del centro de la media luna.
const WIDTH: float = 12.0
## Lo que abarca el arco por detras del puno (grados).
const SWEEP_DEGREES: float = 80.0
## Puntos con que se dibuja cada borde del arco.
const ARC_STEPS: int = 14
## Un arco mas pequeno que esto (px, del hombro al puno) no se dibuja.
const MIN_RADIUS: float = 8.0
## Blanco con algo de HDR para que el glow lo recoja, como el humo y las chispas.
const COLOR: Color = Color(1.15, 1.15, 1.15, 0.95)


## La estela de un jugador: donde estaban su hombro y su puno la ultima vez que golpeaba, hacia que
## lado giraba el brazo y cuantos ticks hace de eso.
class Swoosh:
	extends RefCounted

	var shoulder: Vector2 = Vector2.ZERO
	var fist: Vector2 = Vector2.ZERO
	## +1 o -1: el arco queda del lado del que venia el puno.
	var turn: float = 1.0
	var age: int = 0
	## Ticks seguidos con el golpe saliendo.
	var active_ticks: int = 0


var _swooshes: Dictionary[int, Swoosh] = { }
## Ticks con golpe registrados desde que existe (pruebas).
var points_added: int = 0


static func create() -> StrikeTrail:
	var trail: StrikeTrail = StrikeTrail.new()
	trail.name = "StrikeTrail"
	return trail


## Un tick de un jugador: con `active`, su golpe esta saliendo con el puno en `fist` y el hombro en
## `shoulder` (mundo).
func track(player_id: int, fist: Vector2, shoulder: Vector2, active: bool) -> void:
	var swoosh: Swoosh = _swooshes.get(player_id) as Swoosh
	if not active or not fist.is_finite() or not shoulder.is_finite():
		if swoosh != null:
			swoosh.active_ticks = 0
		return
	if swoosh == null:
		swoosh = Swoosh.new()
		_swooshes[player_id] = swoosh
	if swoosh.active_ticks > 0:
		# El lado del arco: hacia donde venia girando el brazo.
		var before: Vector2 = swoosh.fist - swoosh.shoulder
		var now: Vector2 = fist - shoulder
		var cross: float = before.cross(now)
		if absf(cross) > 0.01:
			swoosh.turn = signf(cross)
	swoosh.shoulder = shoulder
	swoosh.fist = fist
	swoosh.age = 0
	swoosh.active_ticks += 1
	points_added += 1


## Quita la estela de un jugador (se va o reaparece).
func forget(player_id: int) -> void:
	_swooshes.erase(player_id)
	queue_redraw()


func clear() -> void:
	_swooshes.clear()
	queue_redraw()


## Verdadero si a ese jugador se le dibuja estela.
func is_drawing(player_id: int) -> bool:
	var swoosh: Swoosh = _swooshes.get(player_id) as Swoosh
	return swoosh != null and swoosh.fist.distance_to(swoosh.shoulder) >= MIN_RADIUS


## Ticks desde el ultimo tick de golpe de ese jugador; -1 si no tiene estela.
func get_age(player_id: int) -> int:
	var swoosh: Swoosh = _swooshes.get(player_id) as Swoosh
	return swoosh.age if swoosh != null else -1


## Lo que se ve de la estela de ese jugador (1 recien golpeado, 0 apagada o sin estela).
func get_alpha(player_id: int) -> float:
	var swoosh: Swoosh = _swooshes.get(player_id) as Swoosh
	if swoosh == null:
		return 0.0
	return clampf(1.0 - float(swoosh.age) / (FADE_TICKS + 1), 0.0, 1.0)


func _physics_process(_delta: float) -> void:
	if _swooshes.is_empty():
		return
	for player_id: int in _swooshes.keys():
		var swoosh: Swoosh = _swooshes[player_id]
		if swoosh.active_ticks > 0:
			continue
		swoosh.age += 1
		if swoosh.age > FADE_TICKS:
			_swooshes.erase(player_id)
	queue_redraw()


func _draw() -> void:
	for player_id: int in _swooshes:
		if is_drawing(player_id):
			_draw_swoosh(_swooshes[player_id], get_alpha(player_id))


## Media luna: el borde de fuera es el arco del puno; el de dentro, otro arco mas cerca del hombro
## que se junta con el de fuera en las dos puntas.
func _draw_swoosh(swoosh: Swoosh, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var center: Vector2 = to_local(swoosh.shoulder)
	var reach: Vector2 = to_local(swoosh.fist) - center
	var radius: float = reach.length()
	var end_angle: float = reach.angle()
	var sweep: float = deg_to_rad(SWEEP_DEGREES) * swoosh.turn
	var outer: PackedVector2Array = PackedVector2Array()
	var inner: PackedVector2Array = PackedVector2Array()
	for step: int in ARC_STEPS + 1:
		var t: float = float(step) / ARC_STEPS
		var angle: float = end_angle - sweep * (1.0 - t)
		# Grosor: cero en las puntas y entero un poco antes del puno.
		var thickness: float = WIDTH * sin(PI * pow(t, 0.7))
		outer.append(center + Vector2.from_angle(angle) * radius)
		inner.append(center + Vector2.from_angle(angle) * maxf(radius - thickness, 0.0))
	inner.reverse()
	var polygon: PackedVector2Array = outer + inner
	if Geometry2D.triangulate_polygon(polygon).is_empty():
		return
	draw_colored_polygon(polygon, Color(COLOR, COLOR.a * alpha))
