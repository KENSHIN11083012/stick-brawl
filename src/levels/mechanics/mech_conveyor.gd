class_name MechConveyor
extends Trap
## Cinta transportadora: una plataforma quieta que arrastra a velocidad constante a quien tiene
## encima. No hace dano. Se coloca con un HazardAnchor de tipo CONVEYOR (su rectangulo es la cinta)
## y su `params` (un MechBelt) dice la velocidad; sin el, 140 px/s hacia la derecha.
##
## El cuerpo es un StaticBody2D con constant_linear_velocity (lo que arrastra a los cuerpos sueltos;
## con un AnimatableBody2D no funciona: escenario mech_probe), y su MechSurface dice esa velocidad a
## Balance: para el stickman, "quieto" es quieto respecto a la cinta, asi que parado viaja con ella
## y corriendo en contra avanza a su velocidad de carrera menos la de la cinta.
##
## No tiene estado. Lo unico que cambia con el reloj son las marcas que se ven correr por encima,
## que salen de la hora de la ronda (lo mismo en todos los procesos).

## Tope de velocidad de una cinta (px/s): por encima, quien corre en contra no avanza (se corre a
## 420 px/s).
const MAX_SPEED: float = 360.0
const MARK_SPACING: float = 40.0
const MARK_WIDTH: float = 3.0
const COLOR_MARK: Color = Color(0.95, 0.9, 0.3, 0.7)
const COLOR_ROLLER: Color = Color(0.3, 0.32, 0.4)

var belt: MechBelt = MechBelt.new()

var _surface: MechSurface = null
var _drawn_shift: float = -1.0


func configure(params: Resource) -> void:
	if params is MechBelt:
		belt = params as MechBelt


func _ready() -> void:
	super._ready()
	_surface = MechSurface.create(zone.size, belt.oneway, false)
	_surface.belt_speed = belt.speed
	var body: StaticBody2D = _surface.get_body()
	body.constant_linear_velocity = Vector2(belt.speed, 0.0)
	# Las marcas (lo que dibuja este nodo) van por encima de la cinta.
	body.show_behind_parent = true
	add_child(body)


func is_clock_driven() -> bool:
	return true


func get_surface() -> MechSurface:
	return _surface


## Lo que han avanzado las marcas (px, de 0 a MARK_SPACING) a esa hora de la ronda.
func get_mark_shift_at(elapsed_ms: int) -> float:
	return fposmod(belt.speed * elapsed_ms / 1000.0, MARK_SPACING)


## Solo se redibuja cuando las marcas se han movido medio pixel.
func sync_to(elapsed_ms: int) -> void:
	var shift: float = snappedf(get_mark_shift_at(elapsed_ms), 0.5)
	if shift != _drawn_shift:
		_drawn_shift = shift
		queue_redraw()


## "avance de las marcas" con dos decimales (px).
func describe_at(elapsed_ms: int) -> String:
	return "%.2f" % get_mark_shift_at(elapsed_ms)


func get_show_error() -> float:
	return absf(_drawn_shift - snappedf(get_mark_shift_at(shown_ms), 0.5))


## Dos rodillos en los extremos y unas marcas que corren por encima a la velocidad de la cinta.
func draw_trap(rect: Rect2) -> void:
	var radius: float = minf(rect.size.y * 0.5, 10.0)
	var top: float = rect.position.y
	draw_circle(Vector2(rect.position.x + radius, top + radius), radius, COLOR_ROLLER)
	draw_circle(Vector2(rect.end.x - radius, top + radius), radius, COLOR_ROLLER)
	var x: float = rect.position.x + maxf(_drawn_shift, 0.0)
	while x < rect.end.x - MARK_WIDTH:
		draw_rect(Rect2(x, top, MARK_WIDTH, MechSurface.EDGE_HEIGHT + 2.0), COLOR_MARK)
		x += MARK_SPACING
