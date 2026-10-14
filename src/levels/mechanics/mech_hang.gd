class_name MechHang
extends MechChain
## Plataforma colgada de cadenas (Castillo y Lava): una plataforma (atravesable por defecto) que cuelga
## de una o dos cadenas, se balancea un poco cuando alguien cae encima y CAE cuando se rompen todas
## sus cadenas (a tiros, con explosiones o con golpes fuertes), con quien este encima. Se coloca con
## un HazardAnchor de tipo CHAIN_PLATFORM (su rectangulo es la plataforma; las cadenas suben
## `chain_length` desde su parte de arriba) y su `params` es un MechLink.
##
## Todo lo decide el host (PropAuthority) y viaja en PROP_STATE: el aguante de cada cadena (una
## parte por cadena) y, con la parte SWAY_PART, la hora a la que alguien cayo encima. Entre anuncio y
## anuncio, donde esta la plataforma es FUNCION PURA de la hora de la ronda (offset_at): el vaiven
## desde el ultimo "cayo alguien" y, rotas todas las cadenas, la caida libre desde la hora de la
## ultima rotura hasta el primer suelo fijo que tenga debajo (sale de la geometria del nivel, la misma
## en todos los procesos), o fuera del nivel. El cuerpo (MechSurface, cinematico) sigue esa funcion
## con el reloj de las piezas, como el pilar.

## Parte de PROP_STATE que no es una cadena: "alguien cayo encima" (con su hora).
const SWAY_PART: int = 254
## Periodo del vaiven (ms) y lo mas que se recuerda de el (despues, quieta).
const SWAY_PERIOD_MS: float = 900.0
const GRAVITY: float = 980.0
## Lo que se aparta de su sitio una cadena de cada punta (fraccion del ancho).
const CHAIN_INSET: float = 0.15

var landing_drop: float = INF

var _surface: MechSurface = null
var _clock: MechSurface.Clock = MechSurface.Clock.new()
var _offset: Vector2 = Vector2.ZERO
## Hora de la ronda (ms) del ultimo "cayo alguien" y de la rotura de la ultima cadena (-1 = no).
var _sway_from_ms: float = -1.0
var _fall_from_ms: float = -1.0
var _shown_time_ms: float = 0.0


func _ready() -> void:
	super._ready()
	landing_drop = _find_landing_drop()
	_surface = MechSurface.create(zone.size, link.oneway, true)
	_surface.keeper = self
	_surface.get_body().position = Vector2.ZERO
	add_child(_surface.get_body())
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_shown_time_ms = _clock.advance(get_elapsed_ms(), delta)
	var wanted: Vector2 = offset_at(_shown_time_ms)
	_surface.linear_velocity = Vector2.ZERO if _clock.snapped else (wanted - _offset) / delta
	_offset = wanted
	_surface.get_body().global_position = zone.get_center() + _offset
	if _offset != Vector2.ZERO or _is_dropping():
		queue_redraw()


func get_part_count() -> int:
	return link.chains


func get_surface() -> MechSurface:
	return _surface


## Verdadero si ya no la sostiene ninguna cadena.
func is_falling() -> bool:
	for part: int in get_part_count():
		if not is_part_broken(part):
			return false
	return true


## Donde esta la plataforma respecto a su sitio a esa hora de la ronda (ms): el vaiven o la caida.
func offset_at(time_ms: float) -> Vector2:
	if _fall_from_ms >= 0.0 and time_ms >= _fall_from_ms:
		var seconds: float = (time_ms - _fall_from_ms) / 1000.0
		return Vector2(0.0, minf(0.5 * GRAVITY * seconds * seconds, landing_drop))
	if _sway_from_ms < 0.0 or time_ms < _sway_from_ms or link.sway_px <= 0.0:
		return Vector2.ZERO
	var age: float = time_ms - _sway_from_ms
	if age > link.sway_ms:
		return Vector2.ZERO
	var fade: float = 1.0 - age / link.sway_ms
	return Vector2(link.sway_px * fade * fade * sin(TAU * age / SWAY_PERIOD_MS), 0.0)


func get_chain_top(part: int) -> Vector2:
	return Vector2(_get_chain_x(part), zone.position.y - link.chain_length)


func get_chain_bottom(part: int) -> Vector2:
	return Vector2(_get_chain_x(part), zone.position.y) + _offset


func _get_chain_x(part: int) -> float:
	if get_part_count() == 1:
		return zone.get_center().x
	var inset: float = zone.size.x * CHAIN_INSET
	return zone.position.x + inset if part == 0 else zone.end.x - inset


## La plataforma desde que puede estar (con las cadenas) hasta donde puede balancearse.
func get_reach_rect() -> Rect2:
	return zone.grow_individual(link.sway_px, link.chain_length, link.sway_px, 0.0)


func get_surface_transform_at(_surface_asked: MechSurface, time_ms: float) -> Transform2D:
	return Transform2D(0.0, zone.get_center() + offset_at(time_ms))


func get_center_at(elapsed_ms: int) -> Vector2:
	return zone.get_center() + offset_at(elapsed_ms)


## El aguante de cada cadena y donde esta la plataforma: lo que debe salir igual en todos.
func describe_at(elapsed_ms: int) -> String:
	var offset: Vector2 = offset_at(elapsed_ms)
	return "%s|%.1f,%.1f" % [super.describe_at(elapsed_ms), offset.x, offset.y]


func get_show_error() -> float:
	return _offset.distance_to(offset_at(_shown_time_ms))


## Ademas de las cadenas, el "alguien cayo encima" (SWAY_PART).
func apply_state(part: int, toughness: int, time_ms: int, by: int) -> bool:
	if part == SWAY_PART:
		if is_falling():
			return false
		_sway_from_ms = float(time_ms - MatchState.start_time_ms)
		last_by = by
		return true
	return super.apply_state(part, toughness, time_ms, by)


func on_state_changed(part: int, previous: int) -> void:
	super.on_state_changed(part, previous)
	if is_falling() and _fall_from_ms < 0.0:
		_fall_from_ms = float(last_change_ms - MatchState.start_time_ms)


## Lo que cae como mucho (px) antes de posarse en la geometria fija del nivel que tiene debajo: el
## suelo o la plataforma fija mas alta bajo ella. INF si no tiene nada debajo (cae fuera).
func _find_landing_drop() -> float:
	var level: Level = get_parent() as Level
	if level == null:
		return INF
	var best: float = INF
	for rect: Rect2 in level.get_world_rects():
		if rect.end.x <= zone.position.x or rect.position.x >= zone.end.x:
			continue
		if rect.position.y < zone.end.y:
			continue
		best = minf(best, rect.position.y - zone.end.y)
	return best


func draw_trap(_rect: Rect2) -> void:
	draw_chains()
