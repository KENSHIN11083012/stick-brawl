class_name MechCrusher
extends Trap
## Paredes que aplastan: dos bloques solidos, uno a cada lado, que se cierran de golpe en ciclo. A
## quien pillan entre ellos lo matan (Trap.LETHAL_KINDS, sub-fase P7; antes era un golpe del 30 %).
## Antes de cerrarse avisan: los dientes parpadean en rojo, tiemblan y el hueco se marca en rojo.
##
## Se colocan con un HazardAnchor de tipo CRUSHER: su rectangulo es todo lo que ocupan abiertas (de
## la cara de fuera de un bloque a la del otro, y el alto de los bloques) y su `params` (un
## MechCrush) da el ancho de los bloques, hasta donde se cierran y los tiempos.
##
## Lo abierto que esta el hueco es FUNCION PURA de la hora de la ronda (get_half_gap_at): no viaja
## nada. Los dos bloques son cuerpos cinematicos (MechSurface) que siguen esa funcion con el reloj
## de MechSurface; empujan a quien encuentran. El dano no sale del choque: la zona de dano es el
## hueco entre las dos caras mientras se cierran o estan cerradas y mide menos de `crush_gap`.
## Cerradas dejan `closed_gap` px (mas de lo que mide un stickman tumbado): dos cuerpos cinematicos
## que se tocaran estrujarian el ragdoll.

enum State {
	OPEN,
	WARNING,
	CLOSING,
	HELD,
	REOPENING,
}

const STATE_NAMES: PackedStringArray = ["open", "warning", "closing", "held", "reopening"]
## Lo menos que pueden dejar cerradas (px) y lo menos que deben avisar (ms).
const MIN_CLOSED_GAP: float = 112.0
const MIN_WARNING_MS: int = 500
const BLINK_MS: int = 160
const TOOTH_STEP: float = 20.0
const COLOR_TEETH: Color = Color(0.78, 0.8, 0.88)
const COLOR_TEETH_WARNING: Color = Color(1.0, 0.3, 0.35)
## Aviso: lo que tiemblan los dientes (px) y el rojo con que se marca el hueco.
const WARNING_SHAKE: float = 2.5
const COLOR_GAP_WARNING: Color = Color(1.0, 0.2, 0.25, 0.16)
const LEFT: int = 0
const RIGHT: int = 1

var crush: MechCrush = MechCrush.new()
## Hora de la ronda (ms, con decimales) a la que corresponden los cuerpos.
var shown_time_ms: float = 0.0

var _surfaces: Array[MechSurface] = []
var _teeth: Array[Polygon2D] = []
var _clock: MechSurface.Clock = MechSurface.Clock.new()
var _last_half_gap: float = 0.0
var _drawn_warning: bool = false


func configure(params: Resource) -> void:
	if params is MechCrush:
		crush = params as MechCrush


func _ready() -> void:
	# El nodo, a su sitio ANTES de colgarle los cuerpos: son cinematicos y, si se movieran despues
	# con el, barrerian medio nivel en un tick llevandose por delante a quien pillaran.
	global_position = zone.get_center()
	shown_time_ms = get_elapsed_ms()
	_last_half_gap = get_half_gap_at(shown_time_ms)
	for side: int in [LEFT, RIGHT]:
		var surface: MechSurface = MechSurface.create(get_block_size(), false, true)
		surface.keeper = self
		var body: StaticBody2D = surface.get_body()
		body.name = "Left" if side == LEFT else "Right"
		# Antes de entrar en el arbol: con sync_to_physics, despues solo vale lo que diga el motor.
		body.position = _get_block_center(side, _last_half_gap) - zone.get_center()
		var teeth: Polygon2D = _make_teeth(side)
		body.add_child(teeth)
		add_child(body)
		_surfaces.append(surface)
		_teeth.append(teeth)
	super._ready()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	shown_time_ms = _clock.advance(get_elapsed_ms(), delta)
	var half_gap: float = get_half_gap_at(shown_time_ms)
	var speed: float = 0.0 if _clock.snapped else (half_gap - _last_half_gap) / delta
	_last_half_gap = half_gap
	for side: int in [LEFT, RIGHT]:
		# El hueco crece: el bloque izquierdo se va a la izquierda y el derecho a la derecha.
		_surfaces[side].linear_velocity = Vector2(speed if side == RIGHT else -speed, 0.0)
		_surfaces[side].get_body().global_position = _get_block_center(side, half_gap)

# --- La funcion del reloj ---


## En que punto del ciclo estan a esa hora de la ronda.
func get_state_at(time_ms: float) -> State:
	var phase: float = fposmod(time_ms - crush.phase_ms, float(crush.get_cycle_ms()))
	if phase < crush.open_ms:
		return State.OPEN
	phase -= crush.open_ms
	if phase < crush.warning_ms:
		return State.WARNING
	phase -= crush.warning_ms
	if phase < crush.close_ms:
		return State.CLOSING
	phase -= crush.close_ms
	if phase < crush.hold_ms:
		return State.HELD
	return State.REOPENING


## Medio hueco (px) entre las caras de dentro a esa hora: de get_open_half_gap a closed_gap / 2.
## Se cierran acelerando (de golpe) y se abren despacio.
func get_half_gap_at(time_ms: float) -> float:
	var open_half: float = get_open_half_gap()
	var closed_half: float = crush.closed_gap * 0.5
	var phase: float = fposmod(time_ms - crush.phase_ms, float(crush.get_cycle_ms()))
	phase -= crush.open_ms + crush.warning_ms
	if phase < 0.0:
		return open_half
	if phase < crush.close_ms:
		var closing: float = phase / crush.close_ms
		return lerpf(open_half, closed_half, closing * closing)
	phase -= crush.close_ms
	if phase < crush.hold_ms:
		return closed_half
	phase -= crush.hold_ms
	return lerpf(closed_half, open_half, smoothstep(0.0, 1.0, phase / crush.reopen_ms))


## Medio hueco con las paredes abiertas del todo (px).
func get_open_half_gap() -> float:
	return maxf(zone.size.x * 0.5 - crush.block_width, crush.closed_gap * 0.5)


func get_block_size() -> Vector2:
	return Vector2(crush.block_width, zone.size.y)


## Rectangulo del hueco entre las dos caras de dentro a esa hora.
func get_gap_rect_at(time_ms: float) -> Rect2:
	var half_gap: float = get_half_gap_at(time_ms)
	return Rect2(zone.get_center().x - half_gap, zone.position.y, 2.0 * half_gap, zone.size.y)


## Verdadero si a esa hora avisan con los dientes encendidos (parpadean mientras dura el aviso).
func is_warning_lit_at(elapsed_ms: int) -> bool:
	if get_state_at(elapsed_ms) != State.WARNING:
		return false
	var into: int = posmod(elapsed_ms - crush.phase_ms, crush.get_cycle_ms()) - crush.open_ms
	return into % BLINK_MS < BLINK_MS / 2

# --- Lo que redefine de Trap ---


func is_clock_driven() -> bool:
	return true


## Solo el aviso (el color de los dientes, su temblor y el hueco en rojo): los bloques los mueve el
## tick de fisica. El temblor es de los dientes (dibujo), no de los bloques: no empuja a nadie.
func sync_to(elapsed_ms: int) -> void:
	var warning: bool = get_state_at(elapsed_ms) == State.WARNING
	for index: int in _teeth.size():
		var shake: float = 0.0
		if warning:
			shake = WARNING_SHAKE * sin(float(elapsed_ms) * 0.09 + index * PI)
		_teeth[index].position = Vector2(shake, 0.0)
	var lit: bool = is_warning_lit_at(elapsed_ms)
	if lit != _drawn_warning:
		_drawn_warning = lit
		for teeth: Polygon2D in _teeth:
			teeth.color = COLOR_TEETH_WARNING if lit else COLOR_TEETH
	queue_redraw()


## Hacen dano mientras se cierran o estan cerradas y el hueco ya es estrecho.
func is_active_at(elapsed_ms: int) -> bool:
	var state: State = get_state_at(elapsed_ms)
	if state != State.CLOSING and state != State.HELD:
		return false
	return 2.0 * get_half_gap_at(elapsed_ms) <= crush.crush_gap


func get_gap_at(point: Vector2, elapsed_ms: int) -> float:
	return Level.get_point_gap(point, get_gap_rect_at(elapsed_ms))


## El golpe viene de la pared mas cercana, a la altura de la cadera.
func get_source_point(hip: Vector2, elapsed_ms: int) -> Vector2:
	var gap: Rect2 = get_gap_rect_at(elapsed_ms)
	var x: float = gap.position.x if hip.x < gap.get_center().x else gap.end.x
	return Vector2(x, clampf(hip.y, gap.position.y, gap.end.y))


## La pared mas cercana empuja hacia el centro (el golpe es sobre todo hacia arriba).
func get_push_side(hip: Vector2, _elapsed_ms: int) -> int:
	return 1 if hip.x < zone.get_center().x else -1


func get_surface_transform_at(surface: MechSurface, time_ms: float) -> Transform2D:
	var side: int = RIGHT if surface == _surfaces[RIGHT] else LEFT
	return Transform2D(0.0, _get_block_center(side, get_half_gap_at(time_ms)))


## "estado,medio hueco" con dos decimales (px).
func describe_at(elapsed_ms: int) -> String:
	return "%s,%.2f" % [STATE_NAMES[get_state_at(elapsed_ms)], get_half_gap_at(elapsed_ms)]


## Lo que se apartan los bloques (px) de donde dice la funcion a la hora `shown_time_ms`.
func get_show_error() -> float:
	var half_gap: float = get_half_gap_at(shown_time_ms)
	var error: float = 0.0
	for side: int in [LEFT, RIGHT]:
		var wanted: Vector2 = _get_block_center(side, half_gap)
		error = maxf(error, _surfaces[side].get_body().global_position.distance_to(wanted))
	return error


## Los bloques los dibujan sus superficies; este nodo solo marca en rojo el hueco mientras avisan.
func draw_trap(_rect: Rect2) -> void:
	if get_state_at(shown_ms) != State.WARNING:
		return
	var gap: Rect2 = get_gap_rect_at(shown_ms)
	draw_rect(Rect2(gap.position - global_position, gap.size), COLOR_GAP_WARNING)


## Las dos superficies: [izquierda, derecha].
func get_surfaces() -> Array[MechSurface]:
	return _surfaces


func _get_block_center(side: int, half_gap: float) -> Vector2:
	var offset: float = half_gap + crush.block_width * 0.5
	return zone.get_center() + Vector2(offset if side == RIGHT else -offset, 0.0)


## Los dientes de la cara de dentro de un bloque: un zigzag que va con el. No chocan.
func _make_teeth(side: int) -> Polygon2D:
	var inward: float = -1.0 if side == RIGHT else 1.0
	var face_x: float = inward * crush.block_width * 0.5
	var top: float = -zone.size.y * 0.5
	var count: int = maxi(roundi(zone.size.y / TOOTH_STEP), 1)
	var step: float = zone.size.y / count
	var points: PackedVector2Array = PackedVector2Array()
	points.append(Vector2(face_x, top))
	for index: int in count:
		points.append(Vector2(face_x + inward * crush.spike_depth, top + (index + 0.5) * step))
		points.append(Vector2(face_x, top + (index + 1) * step))
	var teeth: Polygon2D = Polygon2D.new()
	teeth.name = "Teeth"
	teeth.polygon = points
	teeth.color = COLOR_TEETH
	return teeth
