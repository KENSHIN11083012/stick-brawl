class_name ChargeGlow
extends Node
## Aviso de carga: mientras el jugador mantiene el boton de atacar, el brazo que golpea brilla y
## late, mas intenso al llegar a la carga completa (los `charge_ticks` del golpe fuerte, 0.30 s).
## Es un nodo pequeno que cuelga del stickman o del titere y solo toca el color y el grosor del
## brazo en su vista (StickmanView.set_charge_glow): ni la fisica, ni la pose, ni la entrada.
## Discreto: sin particulas ni sonido.
##
## De donde sale "esta cargando" y cuanto lleva:
##   - stickman simulado en este proceso: de su AttackController (ticks con el boton mantenido);
##   - titere: de la marca CHARGING del snapshot que se esta mostrando y de cuanto lleva viendola
##     (StickmanPuppet.get_charge_seconds; el tiempo de carga no viaja).

const NODE_NAME: String = "ChargeGlow"
## Brillo (0..1) nada mas empezar a cargar y justo antes de la carga completa; con ella, 1.
const PARTIAL_MIN: float = 0.25
const PARTIAL_MAX: float = 0.6
const FULL: float = 1.0
## Latido: periodo (ms de reloj de la maquina, es solo dibujo) y cuanto baja el brillo en su valle
## (fraccion del nivel), cargando y con la carga completa.
const PARTIAL_PERIOD_MS: int = 260
const FULL_PERIOD_MS: int = 130
const PARTIAL_DEPTH: float = 0.5
const FULL_DEPTH: float = 0.3

var _view: StickmanView = null
var _own: Stickman = null
var _other: StickmanPuppet = null
## Frames dibujados con brillo (para pruebas).
var _lit_frames: int = 0


## Cuelga un aviso de carga de `node` (Stickman o StickmanPuppet). Null si no tiene vista.
static func attach(node: Node2D) -> ChargeGlow:
	var view: StickmanView = node.get_node_or_null("View") as StickmanView
	if view == null:
		return null
	var glow: ChargeGlow = ChargeGlow.new()
	glow.name = NODE_NAME
	glow._view = view
	glow._own = node as Stickman
	glow._other = node as StickmanPuppet
	node.add_child(glow)
	return glow


## El aviso de carga de un nodo de jugador, o null si no lo tiene.
static func find(node: Node) -> ChargeGlow:
	if node == null:
		return null
	return node.get_node_or_null(NODE_NAME) as ChargeGlow


## Nivel de brillo (0..1) con el boton mantenido `held_ticks` ticks y una carga completa de
## `charge_ticks`: 0 sin cargar, de PARTIAL_MIN a PARTIAL_MAX mientras se carga, FULL al llegar.
static func level_at(held_ticks: int, charge_ticks: int) -> float:
	if held_ticks <= 0:
		return 0.0
	if charge_ticks <= 0 or held_ticks >= charge_ticks:
		return FULL
	return lerpf(PARTIAL_MIN, PARTIAL_MAX, float(held_ticks) / charge_ticks)


## Brillo que se dibuja a la hora `clock_ms` con ese nivel: late entre el nivel y su valle, mas
## deprisa y menos hondo con la carga completa. Nunca por debajo de la mitad del nivel.
static func glow_at(level: float, clock_ms: int) -> float:
	if level <= 0.0:
		return 0.0
	var full: bool = level >= FULL
	var period: int = FULL_PERIOD_MS if full else PARTIAL_PERIOD_MS
	var depth: float = FULL_DEPTH if full else PARTIAL_DEPTH
	var phase: float = TAU * float(clock_ms % period) / period
	return level * (1.0 - depth * 0.5 * (1.0 + cos(phase)))


func _process(_delta: float) -> void:
	var level: float = get_level()
	if level > 0.0:
		_lit_frames += 1
	_view.set_charge_glow(glow_at(level, Time.get_ticks_msec()), _get_limb())


## Nivel de brillo que toca ahora en este proceso (0 = no carga).
func get_level() -> float:
	if _other != null:
		var ticks: int = roundi(_other.get_charge_seconds() * Engine.physics_ticks_per_second)
		return level_at(ticks, _charge_ticks_of_strong())
	if _own == null:
		return 0.0
	var controller: AttackController = _own.get_attack_controller()
	# Con un arma en la mano no hay carga que ensenar: las armas no se cargan.
	if not _own.is_charging_punch():
		return 0.0
	return level_at(controller.get_held_ticks(), controller.get_charge_ticks())


## Brazo que brilla: el que va a golpear (un LimbPath.Limb). Los toques alternan de brazo; en un
## titere se deduce de su pose.
func _get_limb() -> int:
	var far: bool = false
	if _other != null:
		far = _other.is_striking_far()
	elif _own != null:
		far = _own.is_striking_far()
	return LimbPath.Limb.ARM_FAR if far else LimbPath.Limb.ARM_NEAR


func get_lit_frames() -> int:
	return _lit_frames


static func _charge_ticks_of_strong() -> int:
	var strong: AttackData = ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH)
	return strong.charge_ticks if strong != null else 0
