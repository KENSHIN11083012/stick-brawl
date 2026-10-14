class_name MechGhost
extends Trap
## Plataforma fantasma: aparece y desaparece en ciclo. Firme un rato, avisa parpadeando (todavia
## sostiene) y desaparece: deja de chocar y quien estaba encima cae. Luego vuelve. No hace dano. Se
## coloca con un HazardAnchor de tipo GHOST (su rectangulo es la plataforma) y su `params` (un
## MechBlink) da los tiempos; sin el, 2.6 s firme, 0.9 s de aviso y 1.5 s fuera.
##
## En que punto del ciclo esta es FUNCION PURA de la hora de la ronda (get_state_at): no viaja nada.
##
## Es una plataforma ATRAVESABLE (capa world_oneway): se sube saltando a traves y, sobre todo, si
## reaparece con alguien dentro no lo expulsa: para cada stickman una atravesable solo es solida
## cuando tiene todo el cuerpo por encima. Desaparecida, su forma de colision esta desactivada (nada
## choca con ella, tampoco los cuerpos sueltos). Un poco antes de volver avisa a los stickmen de
## este proceso (Stickman.notice_oneway), para que el que este dentro ya la tenga por atravesable
## cuando la forma se active.

enum State {
	SOLID,
	WARNING,
	GONE,
}

const STATE_NAMES: PackedStringArray = ["solid", "warning", "gone"]
## Lo menos que debe avisar (ms).
const MIN_WARNING_MS: int = 400
## El aviso parpadea: apagada la segunda mitad de cada tramo de este largo.
const BLINK_MS: int = 180
const BLINK_FADE: float = 0.3
## Desaparecida se ve su hueco, muy tenue: se sabe donde va a volver.
const GONE_FADE: float = 0.1
## Color crema, para que no se confunda con una plataforma de las de siempre.
const COLOR_GHOST: Color = Color(0.94, 0.9, 0.74)
## Con cuanta antelacion (ms) avisa a los stickmen de que va a volver: una excepcion de colision
## tarda un tick en surtir efecto (escenario oneway_probe).
const NOTICE_MS: int = 50

var blink: MechBlink = MechBlink.new()

var _surface: MechSurface = null
var _noticed: bool = false


func configure(params: Resource) -> void:
	if params is MechBlink:
		blink = params as MechBlink


func _ready() -> void:
	# Antes que el _ready comun: ese ya pone el dibujo como toca a esta hora (sync_to).
	global_position = zone.get_center()
	_surface = MechSurface.create(zone.size, true, false)
	_surface.slab_color = COLOR_GHOST
	add_child(_surface.get_body())
	super._ready()
	if get_state_at(get_elapsed_ms()) == State.GONE:
		(_surface.get_body().get_node("Shape") as CollisionShape2D).disabled = true
	set_physics_process(true)


## El choque se enciende y se apaga en el tick de fisica; lo que se ve, en cada frame (sync_to).
func _physics_process(_delta: float) -> void:
	var elapsed_ms: int = get_elapsed_ms()
	var solid: bool = is_solid_at(elapsed_ms)
	if not solid and is_solid_at(elapsed_ms + NOTICE_MS):
		if not _noticed:
			_noticed = true
			_notice_stickmen()
	elif solid:
		_noticed = false
	_surface.set_solid(solid)


## En que punto del ciclo esta a esa hora de la ronda.
func get_state_at(elapsed_ms: int) -> State:
	var phase: int = posmod(elapsed_ms - blink.phase_ms, blink.get_cycle_ms())
	if phase < blink.solid_ms:
		return State.SOLID
	if phase < blink.solid_ms + blink.warning_ms:
		return State.WARNING
	return State.GONE


## Verdadero si a esa hora sostiene (firme o avisando).
func is_solid_at(elapsed_ms: int) -> bool:
	return get_state_at(elapsed_ms) != State.GONE


## Cuanto se ve a esa hora (1 = del todo): firme, parpadeando en el aviso, casi nada si no esta.
func get_fade_at(elapsed_ms: int) -> float:
	match get_state_at(elapsed_ms):
		State.GONE:
			return GONE_FADE
		State.WARNING:
			var into: int = posmod(elapsed_ms - blink.phase_ms, blink.get_cycle_ms()) - blink.solid_ms
			return 1.0 if into % BLINK_MS < BLINK_MS / 2 else BLINK_FADE
	return 1.0


## Ms de ronda que faltan, desde esa hora, para que desaparezca (0 = no esta).
func get_ms_to_gone(elapsed_ms: int) -> int:
	if get_state_at(elapsed_ms) == State.GONE:
		return 0
	return blink.solid_ms + blink.warning_ms - posmod(
		elapsed_ms - blink.phase_ms,
		blink.get_cycle_ms(),
	)


func get_surface() -> MechSurface:
	return _surface


func is_clock_driven() -> bool:
	return true


func sync_to(elapsed_ms: int) -> void:
	_surface.fade = get_fade_at(elapsed_ms)


## "solid", "warning" o "gone".
func describe_at(elapsed_ms: int) -> String:
	return STATE_NAMES[get_state_at(elapsed_ms)]


func get_show_error() -> float:
	return 0.0 if is_equal_approx(_surface.fade, get_fade_at(shown_ms)) else 1.0


## La plataforma la dibuja su superficie; este nodo no pinta nada.
func draw_trap(_rect: Rect2) -> void:
	pass


func _notice_stickmen() -> void:
	for node: Node in get_tree().get_nodes_in_group(Stickman.GROUP):
		(node as Stickman).notice_oneway(_surface.get_body())
