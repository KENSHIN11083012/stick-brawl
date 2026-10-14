class_name MechPlatform
extends Trap
## Plataforma que se mueve: va y viene entre dos puntos (en horizontal, en vertical: el "ascensor",
## o en diagonal), gira sobre su centro, o las dos cosas. No hace dano. Quien esta de pie encima
## viaja con ella (Balance trabaja en el sistema de referencia del suelo que pisa, MechSurface).
##
## Se coloca con un HazardAnchor de tipo PLATFORM: su rectangulo es la plataforma en reposo y su
## `params` (un MechPath) dice como se mueve. Sin `params`, va y viene 240 px en 4 s.
##
## Donde esta es FUNCION PURA de la hora de la ronda (get_body_transform_at): no viaja nada, y sale
## lo mismo en el host y en cada cliente. El cuerpo sigue esa funcion con el reloj de MechSurface
## (un tick exacto por tick de fisica, acercandose a la hora de red): `shown_time_ms` dice a que
## hora corresponde el cuerpo.

const COLOR_TRACK: Color = Color(0.7, 0.75, 0.9, 0.16)
const TRACK_WIDTH: float = 2.0
const PIVOT_RADIUS: float = 5.0

var path: MechPath = MechPath.new()
## Hora de la ronda (ms, con decimales) a la que corresponde el cuerpo.
var shown_time_ms: float = 0.0

var _surface: MechSurface = null
var _clock: MechSurface.Clock = MechSurface.Clock.new()
var _last: Transform2D = Transform2D.IDENTITY


func configure(params: Resource) -> void:
	if params is MechPath:
		path = params as MechPath


func _ready() -> void:
	super._ready()
	_surface = MechSurface.create(zone.size, path.is_oneway(), true)
	_surface.keeper = self
	_surface.two_sided = path.spins()
	shown_time_ms = get_elapsed_ms()
	shown_ms = roundi(shown_time_ms)
	_last = get_body_transform_at(shown_time_ms)
	var body: StaticBody2D = _surface.get_body()
	# Antes de entrar en el arbol: con sync_to_physics, despues solo vale lo que diga el motor.
	body.position = _last.origin - zone.get_center()
	body.rotation = _last.get_rotation()
	add_child(body)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	shown_time_ms = _clock.advance(get_elapsed_ms(), delta)
	shown_ms = roundi(shown_time_ms)
	var next: Transform2D = get_body_transform_at(shown_time_ms)
	if _clock.snapped:
		_surface.linear_velocity = Vector2.ZERO
		_surface.angular_velocity = 0.0
	else:
		_surface.linear_velocity = (next.origin - _last.origin) / delta
		_surface.angular_velocity = angle_difference(_last.get_rotation(), next.get_rotation()) \
				/ delta
	_last = next
	_surface.get_body().global_transform = next


## Donde esta el cuerpo (centro y giro, en el mundo) a esa hora de la ronda.
func get_body_transform_at(time_ms: float) -> Transform2D:
	return Transform2D(path.get_angle_at(time_ms), zone.get_center() + path.get_offset_at(time_ms))


func get_surface() -> MechSurface:
	return _surface


func get_surface_transform_at(_surface_asked: MechSurface, time_ms: float) -> Transform2D:
	return get_body_transform_at(time_ms)


func get_center_at(elapsed_ms: int) -> Vector2:
	return get_body_transform_at(elapsed_ms).origin


## Todo lo que llega a ocupar: el rectangulo en los dos extremos (o, si gira, el circulo que barre).
func get_reach_rect() -> Rect2:
	var from: Vector2 = zone.get_center()
	var to: Vector2 = from + (path.travel if path.period_ms > 0 else Vector2.ZERO)
	var reach: Rect2 = Rect2(from, Vector2.ZERO).expand(to)
	if path.spins():
		return reach.grow(zone.size.length() * 0.5)
	return reach.grow_individual(
		zone.size.x * 0.5,
		zone.size.y * 0.5,
		zone.size.x * 0.5,
		zone.size.y * 0.5,
	)


## "x,y,giro" con dos decimales (px y grados).
func describe_at(elapsed_ms: int) -> String:
	var xf: Transform2D = get_body_transform_at(elapsed_ms)
	return "%.2f,%.2f,%.2f" % [xf.origin.x, xf.origin.y, rad_to_deg(xf.get_rotation())]


## Lo que se aparta el cuerpo (px) de donde dice la funcion a la hora `shown_time_ms`.
func get_show_error() -> float:
	var wanted: Transform2D = get_body_transform_at(shown_time_ms)
	var shown: Transform2D = _surface.get_body().global_transform
	var turn: float = absf(angle_difference(shown.get_rotation(), wanted.get_rotation()))
	return maxf(shown.origin.distance_to(wanted.origin), turn * zone.size.length() * 0.5)


## Lo que no se mueve: una linea fina por donde va el centro y, si gira, su eje.
func draw_trap(_rect: Rect2) -> void:
	if path.period_ms > 0:
		draw_line(Vector2.ZERO, path.travel, COLOR_TRACK, TRACK_WIDTH)
	if path.spins() and path.period_ms <= 0:
		draw_circle(Vector2.ZERO, PIVOT_RADIUS, COLOR_TRACK)
