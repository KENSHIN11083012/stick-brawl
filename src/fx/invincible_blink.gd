class_name InvincibleBlink
extends Node
## Hace parpadear a un jugador mientras es invencible (los 2 s de despues de reaparecer). Es un nodo
## pequeno que cuelga del stickman o del titere y solo toca la transparencia de su vista: ni la
## fisica ni la pose.
##
## De donde sale "es invencible", para que lo que se ve cuadre con la pose que se ve:
##   - stickman simulado en este proceso: de MatchState (lo que anuncio el host) y el reloj de red;
##   - titere: de la marca INVINCIBLE del snapshot que se esta mostrando (la pone su dueno, y llega
##     con el mismo retraso que la pose).

## Lo que dura cada mitad del parpadeo (ms de reloj de la maquina: es solo dibujo).
const HALF_PERIOD_MS: int = 90
## Transparencia de la mitad apagada.
const DIM_ALPHA: float = 0.25
const NODE_NAME: String = "InvincibleBlink"

var _player_id: int = -1
var _view: CanvasItem = null
var _other: StickmanPuppet = null
## Frames dibujados con el parpadeo activo (para pruebas).
var _active_frames: int = 0


## Cuelga un parpadeo de `node` (Stickman o StickmanPuppet). Devuelve null si el nodo no tiene vista.
static func attach(node: Node2D, player_id: int) -> InvincibleBlink:
	var view: CanvasItem = node.get_node_or_null("View") as CanvasItem
	if view == null:
		return null
	var blink: InvincibleBlink = InvincibleBlink.new()
	blink.name = NODE_NAME
	blink._player_id = player_id
	blink._view = view
	blink._other = node as StickmanPuppet
	node.add_child(blink)
	return blink


## El parpadeo de un nodo de jugador, o null si no lo tiene.
static func find(node: Node) -> InvincibleBlink:
	if node == null:
		return null
	return node.get_node_or_null(NODE_NAME) as InvincibleBlink


## Transparencia de la vista a la hora `clock_ms`: entera si no es invencible; si lo es, alterna.
static func alpha_at(active: bool, clock_ms: int) -> float:
	if not active:
		return 1.0
	@warning_ignore("integer_division")
	var half: int = clock_ms / HALF_PERIOD_MS
	return DIM_ALPHA if half % 2 == 0 else 1.0


func _process(_delta: float) -> void:
	var active: bool = is_active()
	if active:
		_active_frames += 1
	var alpha: float = alpha_at(active, Time.get_ticks_msec())
	if not is_equal_approx(_view.modulate.a, alpha):
		_view.modulate.a = alpha


## Verdadero mientras el jugador se ve invencible en este proceso.
func is_active() -> bool:
	if _other != null:
		return _other.has_flag(RagdollCodec.Flag.INVINCIBLE)
	return MatchState.is_invincible(_player_id, NetManager.now_ms())


func get_active_frames() -> int:
	return _active_frames


## Transparencia que tiene ahora la vista del jugador.
func get_view_alpha() -> float:
	return _view.modulate.a
