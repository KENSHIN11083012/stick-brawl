class_name CountdownOverlay
extends Control
## Texto grande en el centro de la pantalla al empezar y al acabar cada ronda: "3", "2", "1" durante
## la cuenta atras (con la hora de inicio comun de MatchState, asi que todos ven el mismo numero a la
## vez), el aviso de salida al empezar a jugar y "FIN DE RONDA" al cerrarse la ronda. Cada texto
## entra grande y se encoge, y se apaga al final.
##
## Solo escucha a MatchState y dibuja: no recibe raton ni foco (no tapa ningun boton). El texto va
## en la fuente de titulos (UiTheme.get_title_font(): mayusculas condensadas y gruesas), en blanco
## roto, liso y sin contorno; al ser claro, el glow le da un resplandor suave.

const TEXT_GO: String = "¡YA!"
const TEXT_ROUND_END: String = "FIN DE RONDA"
const GO_SECONDS: float = 0.8
const ROUND_END_SECONDS: float = 2.4
## Cada numero se ve durante un segundo; la cuenta empieza en COUNT_FROM.
const COUNT_FROM: int = 3
const DIGIT_SIZE: int = 300
const GO_SIZE: int = 260
const ROUND_END_SIZE: int = 170
## Altura del centro del texto, como fraccion de la pantalla. En el centro: mas arriba, el numero
## recien salido (que entra grande) rozaba la ayuda de prueba de la esquina.
const CENTER_HEIGHT: float = 0.5
## El texto entra con esta escala y baja a 1 en POP_FRACTION de su duracion.
const POP_SCALE: float = 1.35
const POP_FRACTION: float = 0.22
## Se apaga en el ultimo tramo de su duracion.
const FADE_FRACTION: float = 0.25
const COLOR_TEXT: Color = Color(0.92, 0.91, 0.88)

var _text: String = ""
## Avance del texto actual, de 0 (acaba de salir) a 1 (se va).
var _progress: float = 0.0
var _font_size: int = DIGIT_SIZE
## Aviso que se esta mostrando fuera de la cuenta atras (TEXT_GO o TEXT_ROUND_END) y lo que lleva.
var _banner: String = ""
var _banner_age: float = 0.0
var _banner_seconds: float = 0.0
## Textos distintos mostrados, en orden (para pruebas).
var _history: PackedStringArray = PackedStringArray()


func _init() -> void:
	name = "CountdownOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	MatchState.phase_changed.connect(_on_phase_changed)


func _process(delta: float) -> void:
	var text: String = ""
	var progress: float = 0.0
	if MatchState.phase == MatchState.Phase.COUNTDOWN:
		var left_ms: int = MatchState.get_countdown_left_ms()
		text = countdown_text(left_ms)
		progress = countdown_progress(left_ms)
	elif not _banner.is_empty():
		_banner_age += delta
		if _banner_age >= _banner_seconds:
			_banner = ""
		else:
			text = _banner
			progress = _banner_age / _banner_seconds
	if text.is_empty() and _text.is_empty():
		return
	if text != _text and not text.is_empty():
		_history.append(text)
	_text = text
	_progress = progress
	if text == TEXT_GO:
		_font_size = GO_SIZE
	elif text == TEXT_ROUND_END:
		_font_size = ROUND_END_SIZE
	else:
		_font_size = DIGIT_SIZE
	queue_redraw()


func _draw() -> void:
	if _text.is_empty():
		return
	var font: Font = UiTheme.get_title_font()
	var text_size: Vector2 = font.get_string_size(
		_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		_font_size,
	)
	var grow: float = pop_scale(_progress)
	var alpha: float = pop_alpha(_progress)
	# El origen de draw_string es la linea de base: se centra a mano.
	var origin: Vector2 = Vector2(
		-text_size.x * 0.5,
		-text_size.y * 0.5 + font.get_ascent(_font_size),
	)
	draw_set_transform(get_text_center(), 0.0, Vector2(grow, grow))
	draw_string(
		font,
		origin,
		_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		_font_size,
		Color(COLOR_TEXT, alpha),
	)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Texto que se ve ahora mismo, o "" si no se ve nada.
func get_shown_text() -> String:
	return _text


## Textos distintos mostrados desde que arranco, en orden: "3", "2", "1", el de salida...
func get_history() -> PackedStringArray:
	return _history


func get_text_center() -> Vector2:
	return Vector2(size.x * 0.5, size.y * CENTER_HEIGHT)


## Rectangulo de pantalla que ocupa el texto actual con su escala de este instante (sin area si no
## se ve nada).
func get_text_rect() -> Rect2:
	if _text.is_empty():
		return Rect2()
	var font: Font = UiTheme.get_title_font()
	var text_size: Vector2 = font.get_string_size(
		_text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1.0,
		_font_size,
	)
	var extent: Vector2 = text_size * pop_scale(_progress)
	return Rect2(global_position + get_text_center() - extent * 0.5, extent)


## Numero que toca con `left_ms` milisegundos de cuenta atras por delante: "3" de 3000 a 2001,
## "2" de 2000 a 1001, "1" de 1000 a 1. Con mas de COUNT_FROM segundos o sin tiempo, nada.
static func countdown_text(left_ms: int) -> String:
	if left_ms <= 0 or left_ms > COUNT_FROM * 1000:
		return ""
	@warning_ignore("integer_division")
	return str((left_ms + 999) / 1000)


## Avance (0-1) dentro del segundo del numero actual.
static func countdown_progress(left_ms: int) -> float:
	if left_ms <= 0 or left_ms > COUNT_FROM * 1000:
		return 0.0
	var into_second: int = (1000 - left_ms % 1000) % 1000
	return float(into_second) / 1000.0


## Escala del texto segun su avance: POP_SCALE al salir, 1 pasado POP_FRACTION.
static func pop_scale(progress: float) -> float:
	var t: float = clampf(progress / POP_FRACTION, 0.0, 1.0)
	# Frena al llegar (ease-out cubico).
	var eased: float = 1.0 - pow(1.0 - t, 3.0)
	return lerpf(POP_SCALE, 1.0, eased)


## Opacidad del texto segun su avance: entera hasta el ultimo FADE_FRACTION, donde baja a 0.
static func pop_alpha(progress: float) -> float:
	return clampf((1.0 - progress) / FADE_FRACTION, 0.0, 1.0)


func _show_banner(text: String, seconds: float) -> void:
	_banner = text
	_banner_age = 0.0
	_banner_seconds = seconds


func _on_phase_changed(phase: int, previous: int) -> void:
	if phase == MatchState.Phase.PLAYING and previous == MatchState.Phase.COUNTDOWN:
		_show_banner(TEXT_GO, GO_SECONDS)
	elif phase == MatchState.Phase.ROUND_END:
		_show_banner(TEXT_ROUND_END, ROUND_END_SECONDS)
	elif phase != MatchState.Phase.PLAYING:
		# Lobby, carga, cuenta atras o fin de partida: ningun aviso pendiente.
		_banner = ""
