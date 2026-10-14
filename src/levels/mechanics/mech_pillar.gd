class_name MechPillar
extends Trap
## Pilar que se hunde: un bloque solido que baja mientras hay alguien encima y vuelve a subir cuando
## no hay nadie. No hace dano (lo que haya debajo, si acaso). Se coloca con un HazardAnchor de tipo
## PILLAR (su rectangulo es el pilar arriba del todo) y su `params` (un MechSink) dice cuanto baja y
## a que velocidad.
##
## Es la unica de estas piezas que NO es funcion pura del reloj: depende de donde estan los
## jugadores. Lo decide el host (PillarAuthority): cuando alguien lleva un momento encima, o cuando
## lleva un momento sin nadie, difunde un cambio (evento MECH_STATE) con el sentido nuevo, lo
## hundido que estaba y a que hora de la ronda. Entre cambio y cambio, lo hundido que esta SI es
## funcion pura de la hora (get_depth_at): baja o sube a velocidad constante desde ese punto, con
## tope arriba y abajo. Cada proceso guarda la lista de cambios (pocos por ronda), asi que tambien
## sabe donde estaba el pilar a una hora pasada (para los titeres que van subidos).
##
## El cuerpo es cinematico (MechSurface) y sigue esa funcion con el reloj de MechSurface, sin pasar
## nunca de MAX_BODY_SPEED: si un cambio llega tarde (el cliente lo recibe unos ms despues de la
## hora que dice), el cuerpo recorre la diferencia en vez de saltar.

## Topes de los datos: lo que cabe en el mensaje (decimas de px en 16 bits) y lo que aguanta el
## sosten del stickman sin despegarse.
const MAX_DEPTH: float = 2000.0
const MAX_SPEED: float = 240.0
## Lo mas rapido que se mueve el cuerpo (px/s): el doble de la velocidad mas alta de sus datos.
const BODY_SPEED_FACTOR: float = 2.0
## Cambios que se recuerdan como mucho.
const MAX_HISTORY: int = 64
const COLOR_SLOT: Color = Color(0.1, 0.11, 0.15, 0.55)

var sink: MechSink = MechSink.new()
## Hora de la ronda (ms, con decimales) a la que corresponde el cuerpo.
var shown_time_ms: float = 0.0

var _surface: MechSurface = null
var _clock: MechSurface.Clock = MechSurface.Clock.new()
## Lo hundido que esta el cuerpo ahora (px).
var _body_depth: float = 0.0
## Cambios decididos por el host, en orden: hora de la ronda (ms), lo hundido que estaba (px) y si
## desde entonces baja (1.0) o sube (0.0). Tres numeros por cambio.
var _history: PackedFloat32Array = PackedFloat32Array()


func configure(params: Resource) -> void:
	if params is MechSink:
		sink = params as MechSink


func _ready() -> void:
	super._ready()
	_surface = MechSurface.create(zone.size, false, true)
	_surface.keeper = self
	shown_time_ms = get_elapsed_ms()
	_body_depth = get_depth_at(shown_time_ms)
	# Antes de entrar en el arbol: con sync_to_physics, despues solo vale lo que diga el motor.
	_surface.get_body().position = Vector2(0.0, _body_depth)
	add_child(_surface.get_body())
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	shown_time_ms = _clock.advance(get_elapsed_ms(), delta)
	shown_ms = roundi(shown_time_ms)
	var wanted: float = get_depth_at(shown_time_ms)
	var next: float = wanted
	if not _clock.snapped:
		next = move_toward(_body_depth, wanted, get_max_body_speed() * delta)
	_surface.linear_velocity = Vector2(0.0, 0.0 if _clock.snapped else (next - _body_depth) / delta)
	_body_depth = next
	_surface.get_body().global_position = zone.get_center() + Vector2(0.0, _body_depth)
	# Lo que queda por debajo de donde apoya el pilar esta hundido en el suelo: no se ve.
	_surface.clip_bottom = snappedf(zone.size.y * 0.5 - _body_depth, 0.5)

# --- El estado (lo decide el host) ---


## Aplica un cambio decidido por el host: desde la hora `from_ms` de la ronda, con el pilar hundido
## `from_depth` px, baja (`loaded`) o sube. Los cambios llegan en orden.
func apply_state(loaded: bool, from_depth: float, from_ms: int) -> void:
	if _history.size() >= MAX_HISTORY * 3:
		_history = _history.slice(3)
	_history.append(float(from_ms))
	_history.append(clampf(from_depth, 0.0, sink.sink_depth))
	_history.append(1.0 if loaded else 0.0)


## Verdadero si, segun el ultimo cambio, hay alguien encima (esta bajando o abajo del todo).
func is_loaded() -> bool:
	return not _history.is_empty() and _history[_history.size() - 1] > 0.5


## Cambios aplicados hasta ahora.
func get_change_count() -> int:
	@warning_ignore("integer_division")
	return _history.size() / 3


## Lo hundido que esta (px, de 0 a sink_depth) a esa hora de la ronda: desde el cambio que mandaba
## entonces, a velocidad constante y con tope. Antes del primer cambio esta arriba del todo.
func get_depth_at(time_ms: float) -> float:
	var at: int = _history.size() - 3
	while at >= 0 and _history[at] > time_ms:
		at -= 3
	if at < 0:
		return 0.0
	var seconds: float = (time_ms - _history[at]) / 1000.0
	var speed: float = sink.sink_speed if _history[at + 2] > 0.5 else -sink.rise_speed
	return clampf(_history[at + 1] + speed * seconds, 0.0, sink.sink_depth)


func get_max_body_speed() -> float:
	return maxf(sink.sink_speed, sink.rise_speed) * BODY_SPEED_FACTOR


## Lo hundido que esta el cuerpo ahora mismo (px).
func get_body_depth() -> float:
	return _body_depth


func get_surface() -> MechSurface:
	return _surface

# --- Lo que redefine de Trap ---


func get_surface_transform_at(_surface_asked: MechSurface, time_ms: float) -> Transform2D:
	return Transform2D(0.0, zone.get_center() + Vector2(0.0, get_depth_at(time_ms)))


func get_center_at(elapsed_ms: int) -> Vector2:
	return zone.get_center() + Vector2(0.0, get_depth_at(elapsed_ms))


## El pilar arriba y abajo del todo.
func get_reach_rect() -> Rect2:
	return zone.grow_individual(0.0, 0.0, 0.0, sink.sink_depth)


## "hundido" con un decimal (px).
func describe_at(elapsed_ms: int) -> String:
	return "%.1f" % get_depth_at(elapsed_ms)


## Lo que se aparta el cuerpo (px) de donde dice la funcion a la hora `shown_time_ms`.
func get_show_error() -> float:
	return absf(_body_depth - get_depth_at(shown_time_ms))


## El hueco que deja al bajar: una sombra donde esta el pilar cuando esta arriba.
func draw_trap(rect: Rect2) -> void:
	draw_rect(rect, COLOR_SLOT)
