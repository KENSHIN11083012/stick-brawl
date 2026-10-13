class_name TrapLaser
extends Trap
## Laser: una columna fija que se enciende y se apaga. Encendida quema (10 % por tick de dano: otro
## golpe cada cooldown, 0.25 s, a quien siga dentro) y empuja hacia fuera de la columna. Apagada no
## hace nada, y antes de encenderse avisa un momento con una linea fina que parpadea.
##
## El ciclo es FUNCION PURA de la hora de la ronda (get_state_at): apagado OFF_MS, aviso WARNING_MS
## y encendido ON_MS, y vuelta a empezar. A la hora 0 esta apagado: el primer rayo llega a los 3 s de
## empezar la ronda. Las horas negativas (la cuenta atras) siguen la misma funcion. Como zona es la
## de Trap: el rectangulo de su HazardAnchor.

enum State {
	OFF,
	WARNING,
	ON,
}

const OFF_MS: int = 2200
const WARNING_MS: int = 800
const ON_MS: int = 1000
const CYCLE_MS: int = OFF_MS + WARNING_MS + ON_MS
## El aviso parpadea: visible la primera mitad de cada tramo de este largo.
const BLINK_MS: int = 160
const STATE_NAMES: PackedStringArray = ["off", "warning", "on"]
const COLOR_EMITTER: Color = Color(0.34, 0.35, 0.42)
const COLOR_LENS: Color = Color(1.0, 0.25, 0.35)
const COLOR_WARNING: Color = Color(1.0, 0.3, 0.4, 0.55)
const COLOR_HALO: Color = Color(1.0, 0.15, 0.3, 0.12)
## Por encima de 1: con el brillo (HDR 2D) el nucleo del rayo deslumbra un poco.
const COLOR_CORE: Color = Color(1.5, 0.4, 0.5)
const EMITTER_HEIGHT: float = 14.0
const CORE_WIDTH: float = 10.0
const WARNING_WIDTH: float = 2.0

## Lo que hay dibujado ahora: estado y, en el aviso, si la linea se ve.
var _drawn_state: int = State.OFF
var _drawn_lit: bool = false


## En que punto del ciclo esta el laser a esa hora de la ronda.
static func get_state_at(elapsed_ms: int) -> State:
	var phase: int = posmod(elapsed_ms, CYCLE_MS)
	if phase < OFF_MS:
		return State.OFF
	if phase < OFF_MS + WARNING_MS:
		return State.WARNING
	return State.ON


## Verdadero si a esa hora se ve la linea de aviso (parpadea mientras dura el aviso).
static func is_warning_lit_at(elapsed_ms: int) -> bool:
	if get_state_at(elapsed_ms) != State.WARNING:
		return false
	var into: int = posmod(elapsed_ms, CYCLE_MS) - OFF_MS
	return into % BLINK_MS < BLINK_MS / 2


## Ms de ronda que faltan, desde esa hora, para que empiece el siguiente rayo (0 = esta encendido).
static func get_ms_to_next_beam(elapsed_ms: int) -> int:
	if get_state_at(elapsed_ms) == State.ON:
		return 0
	return OFF_MS + WARNING_MS - posmod(elapsed_ms, CYCLE_MS)


func is_clock_driven() -> bool:
	return true


func is_active_at(elapsed_ms: int) -> bool:
	return get_state_at(elapsed_ms) == State.ON


## Solo se redibuja cuando cambia lo que hay que ver.
func sync_to(elapsed_ms: int) -> void:
	var state: int = get_state_at(elapsed_ms)
	var lit: bool = is_warning_lit_at(elapsed_ms)
	if state == _drawn_state and lit == _drawn_lit:
		return
	_drawn_state = state
	_drawn_lit = lit
	queue_redraw()


## "off", "warning" u "on".
func describe_at(elapsed_ms: int) -> String:
	return STATE_NAMES[get_state_at(elapsed_ms)]


func get_show_error() -> float:
	var same: bool = (
		_drawn_state == get_state_at(shown_ms) and _drawn_lit == is_warning_lit_at(shown_ms)
	)
	return 0.0 if same else 1.0


## Estado que hay dibujado ahora (State).
func get_drawn_state() -> int:
	return _drawn_state


## Dos emisores en los extremos, siempre a la vista (asi se sabe donde va a salir), y entre ellos la
## linea de aviso o el rayo.
func draw_trap(rect: Rect2) -> void:
	var center_x: float = rect.get_center().x
	if _drawn_state == State.ON:
		draw_rect(rect, COLOR_HALO)
		draw_rect(
			Rect2(center_x - CORE_WIDTH * 0.5, rect.position.y, CORE_WIDTH, rect.size.y),
			COLOR_CORE,
		)
	elif _drawn_state == State.WARNING and _drawn_lit:
		draw_rect(
			Rect2(center_x - WARNING_WIDTH * 0.5, rect.position.y, WARNING_WIDTH, rect.size.y),
			COLOR_WARNING,
		)
	var top: Rect2 = Rect2(rect.position, Vector2(rect.size.x, EMITTER_HEIGHT))
	var bottom: Rect2 = Rect2(
		rect.position.x,
		rect.end.y - EMITTER_HEIGHT,
		rect.size.x,
		EMITTER_HEIGHT,
	)
	draw_rect(top, COLOR_EMITTER)
	draw_rect(bottom, COLOR_EMITTER)
	draw_circle(Vector2(center_x, top.end.y), 4.0, COLOR_LENS)
	draw_circle(Vector2(center_x, bottom.position.y), 4.0, COLOR_LENS)
