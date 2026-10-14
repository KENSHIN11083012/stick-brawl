class_name AttackController
extends RefCounted
## Decide, tick a tick, que hace el stickman con el boton de atacar. Solo decide: el hitbox y la pose
## los aplica Stickman con lo que esta clase le dice (como Jump y Locomotion).
##
## El ataque sale al SOLTAR el boton:
##   soltar antes de `charge_ticks` del ataque cargado (0.30 s)  -> ataque de toque (jab)
##   mantener ese tiempo o mas y soltar                           -> ataque cargado (golpe fuerte)
## Si el boton sigue pulsado pasados CHARGE_POSE_DELAY_TICKS, el stickman adopta la pose de
## preparacion (se le ve cargar: el brazo se recoge). Un toque rapido no llega a recogerlo: el jab
## sale directo desde donde este el brazo.
##
## Fases de un ataque, en ticks de fisica y con los numeros de su AttackData. El tick en que se suelta
## el boton es el primero de STARTUP:
##   STARTUP   el brazo sale hacia delante (ya es la pose de golpe); el hitbox aun no detecta
##   ACTIVE    el hitbox detecta
##   RECOVERY  ya no detecta; la pose de golpe sigue hasta cumplir `strike_pose_ticks`
## La pose de golpe empieza con el ataque, no con el hitbox: el brazo tarda unos 10 ticks en estirarse
## y asi llega estirado a los ticks activos (medido en 4c; con la pose de preparacion durante STARTUP
## el golpe se detectaba con el brazo aun recogido).
## El cooldown cuenta desde el tick en que se disparo: hasta que pasa, soltar el boton no hace nada
## (no se guarda para despues). Tampoco mientras dura un ataque.
##
## Aturdido o con el escudo levantado (`blocked`) no se ataca: el ataque en curso se corta y lo que
## se llevara cargado se pierde.
## Castigo (`lock`): tras un golpe bloqueado por un escudo, el atacante pasa unos ticks sin poder
## EMPEZAR otro ataque (el que estuviera en curso termina su animacion). Como el cooldown: soltar el
## boton mientras dura no hace nada y no se guarda.
##
## Apuntando (`aimed`, lo pone Stickman en cada tick cuando el jugador tiene direccion de apuntado),
## el torso se inclina segun `pitch_degrees` (por encima o por debajo de la horizontal) y el golpe
## es recto: el puno se recoge primero delante del hombro, sobre la linea del golpe (CHAMBER), y de
## ahi sale estirandose hacia donde se apunta (STRIKE). Se recoge mientras se mantiene el boton
## (PREP) y, si al soltarlo aun no esta recogido, durante el arranque: en cuanto lo esta
## (`arm_chambered`, lo dice Stickman) empieza a estirarse, y como muy tarde al acabar el arranque.
## Un clic de mas de unos 7 ticks ya sale estirandose. El brazo no lo llevan los musculos sino
## Stickman, que lo gira a velocidad fija hacia lo que diga get_arm_bend_degrees() (ver
## Stickman._drive_striking_arm). Sin apuntar, todo es como en 4c.

enum Phase {
	IDLE,
	STARTUP,
	ACTIVE,
	RECOVERY,
}

enum PoseStage {
	NONE,
	PREP,
	STRIKE,
	## (Solo apuntando) Arranque: el puno se recoge sobre la linea del golpe antes de salir.
	CHAMBER,
}

const BUTTON: StringName = &"attack"
## Ticks que hay que llevar manteniendo el boton para que se vea la pose de preparacion (0.1 s). Con
## menos, recoger el brazo solo retrasaria el jab: sale antes si parte de donde esta.
const CHARGE_POSE_DELAY_TICKS: int = 12
## El numero de ataque viaja en 16 bits. Va de 1 a SEQ_MAX y vuelve a 1: el 0 es "aun ninguno".
const SEQ_MAX: int = 0xFFFF
## (Apuntando) Codo del brazo estirado en el golpe, en grados (0 seria recto del todo).
const STRIKE_BEND: float = 5.0
## No hay brazo que llevar (no se apunta, o no toca pose de ataque).
const NO_BEND: float = -1.0

## Fase del ataque en curso (IDLE = ninguno).
var phase: Phase = Phase.IDLE
## Numero del ultimo ataque disparado: sube 1 con cada uno. 0 = aun ninguno.
var attack_seq: int = 0
## El jugador apunta: las poses del ataque van hacia `pitch_degrees`. Lo pone Stickman cada tick.
var aimed: bool = false
## Grados por encima (+) o por debajo (-) de la horizontal hacia los que va el ataque, visto desde
## el lado al que mira el stickman: 0 = al frente, 90 = arriba, -90 = abajo.
var pitch_degrees: float = 0.0
## (Apuntando) El brazo que golpea ya esta recogido sobre la linea del golpe. Lo pone Stickman en
## cada tick en que lleva el brazo.
var arm_chambered: bool = false

var _tap_attack: AttackData = null
var _hold_attack: AttackData = null
var _attack: AttackData = null
var _elapsed: int = 0
var _cooldown_left: int = 0
## Ticks de castigo que quedan (ver lock).
var _lock_left: int = 0
var _held_ticks: int = 0
var _was_held: bool = false
## El ataque en curso ya paso de recoger el brazo a estirarlo (no vuelve atras).
var _thrusting: bool = false


## `tap_attack`: el que sale con un toque. `hold_attack`: el que sale al soltar tras mantener
## `hold_attack.charge_ticks`.
func setup(tap_attack: AttackData, hold_attack: AttackData) -> void:
	_tap_attack = tap_attack
	_hold_attack = hold_attack


## Un tick. `input` puede ser null (nadie controla al stickman). `blocked`: aturdido.
func update(input: PlayerInput, blocked: bool) -> void:
	var held: bool = input != null and input.is_held(BUTTON)
	if _cooldown_left > 0:
		_cooldown_left -= 1
	if _lock_left > 0:
		_lock_left -= 1
	if blocked:
		_end_attack()
		_held_ticks = 0
		_was_held = false
		return
	if phase != Phase.IDLE:
		_elapsed += 1
		phase = _phase_at(_attack, _elapsed)
		if phase == Phase.IDLE:
			_end_attack()
	if held:
		_held_ticks += 1
	elif _was_held:
		if can_start():
			_start(_pick(_held_ticks))
		_held_ticks = 0
	if phase != Phase.IDLE and arm_chambered:
		_thrusting = true
	_was_held = held


## Corta el ataque en curso y olvida lo cargado: cambia lo que el stickman lleva en la mano (el
## ataque que estaba dando ya no es el suyo). El cooldown y el castigo siguen contando.
func cancel() -> void:
	_end_attack()
	_held_ticks = 0
	_was_held = false


## Verdadero durante todo el ataque: preparacion, activo y recuperacion.
func is_attacking() -> bool:
	return phase != Phase.IDLE


## Verdadero en los ticks en que el hitbox debe detectar.
func is_hitbox_active() -> bool:
	return phase == Phase.ACTIVE


## Verdadero mientras se mantiene el boton sin ningun ataque en curso.
func is_charging() -> bool:
	return phase == Phase.IDLE and _held_ticks > 0


## Verdadero si lo cargado ya da para el ataque cargado.
func is_charged() -> bool:
	return is_charging() and _hold_attack != null and _held_ticks >= _hold_attack.charge_ticks


## Verdadero si soltar el boton en este tick dispararia un ataque.
func can_start() -> bool:
	return (phase == Phase.IDLE and _cooldown_left == 0 and _lock_left == 0 and _tap_attack != null)


## Deja al stickman `ticks` ticks sin poder empezar un ataque (le bloquearon un golpe). No acorta
## un castigo mas largo que ya estuviera en curso.
func lock(ticks: int) -> void:
	_lock_left = maxi(_lock_left, ticks)


## Ticks de castigo que quedan (0 = ninguno).
func get_lock_left() -> int:
	return _lock_left


## Ataque en curso, o null.
func get_attack() -> AttackData:
	return _attack


## Id del ataque en curso (ContentDB), o AttackData.NO_ID si no hay ninguno.
func get_attack_id() -> int:
	return _attack.id if _attack != null else AttackData.NO_ID


## Ticks que faltan para poder disparar otro ataque por el cooldown (0 = ya se puede).
func get_cooldown_left() -> int:
	return _cooldown_left


## Ticks que lleva mantenido el boton.
func get_held_ticks() -> int:
	return _held_ticks


## Que pose de ataque toca en este tick.
func get_pose_stage() -> PoseStage:
	match phase:
		Phase.STARTUP:
			return PoseStage.STRIKE if _thrusting or not aimed else PoseStage.CHAMBER
		Phase.ACTIVE:
			return PoseStage.STRIKE
		Phase.RECOVERY:
			var strike_end: int = _attack.startup_ticks + _attack.strike_pose_ticks
			return PoseStage.STRIKE if _elapsed < strike_end else PoseStage.NONE
	# Apuntando, el brazo se recoge desde el primer tick: va hacia donde saldra el golpe.
	var delay: int = 0 if aimed else CHARGE_POSE_DELAY_TICKS
	if is_charging() and _held_ticks > delay:
		return PoseStage.PREP
	return PoseStage.NONE


## (Apuntando) Cuanto debe estar doblado el codo del brazo que golpea en este tick, en grados: lo
## que este recogido (PoseLibrary.PUNCH_CHAMBER_BEND) mientras se carga y al principio del
## arranque, STRIKE_BEND al golpear. NO_BEND si no se apunta o no hay pose de ataque: entonces el
## brazo es de los musculos.
func get_arm_bend_degrees() -> float:
	if not aimed:
		return NO_BEND
	match get_pose_stage():
		PoseStage.PREP, PoseStage.CHAMBER:
			return PoseLibrary.PUNCH_CHAMBER_BEND
		PoseStage.STRIKE:
			return STRIKE_BEND
	return NO_BEND


## Pose objetivo de este tick: `base` (la de la locomocion) con la del ataque encima. `with_legs`:
## verdadero si el stickman esta de pie y quieto; corriendo o en el aire las piernas siguen a lo suyo.
func apply_pose(base: PackedFloat32Array, with_legs: bool) -> PackedFloat32Array:
	var stage: PoseStage = get_pose_stage()
	if stage == PoseStage.NONE:
		return base
	var column: PoseLibrary.AttackPose = PoseLibrary.AttackPose.PUNCH
	if _attack != null:
		column = _attack.pose
	elif _tap_attack != null:
		column = _tap_attack.pose
	var overlay: PackedFloat32Array = PoseLibrary.attack_prep(column)
	if aimed and column == PoseLibrary.AttackPose.PUNCH:
		var bend: float = 0.0 if stage == PoseStage.STRIKE else PoseLibrary.PUNCH_CHAMBER_BEND
		overlay = PoseLibrary.punch_aimed(pitch_degrees, bend)
	elif stage == PoseStage.STRIKE:
		overlay = PoseLibrary.attack_strike(column)
	return PoseLibrary.overlay_attack(base, overlay, with_legs)


## Factor de velocidad de cada musculo en este tick (para Muscles.apply): mientras dura la pose de
## golpe, los segmentos que dan el golpe se mueven mas deprisa. Vacio si no hay nada que acelerar.
func get_muscle_scales(config: StickmanConfig) -> PackedFloat32Array:
	var scales: PackedFloat32Array = PackedFloat32Array()
	var stage: PoseStage = get_pose_stage()
	if stage == PoseStage.NONE or (stage == PoseStage.PREP and not aimed):
		return scales
	var column: PoseLibrary.AttackPose = PoseLibrary.AttackPose.PUNCH
	if _attack != null:
		column = _attack.pose
	elif _tap_attack != null:
		column = _tap_attack.pose
	scales.resize(Segment.COUNT)
	scales.fill(1.0)
	for id: int in PoseLibrary.get_striking_segments(column):
		# Apuntando, a ese brazo lo lleva Stickman: sus musculos se sueltan para no tirar en contra.
		scales[id] = 0.0 if aimed else config.attack_muscle_speed
	return scales


func _pick(held_ticks: int) -> AttackData:
	if _hold_attack != null and held_ticks >= _hold_attack.charge_ticks:
		return _hold_attack
	return _tap_attack


func _start(attack: AttackData) -> void:
	_attack = attack
	_elapsed = 0
	_thrusting = false
	_cooldown_left = attack.cooldown_ticks
	attack_seq = attack_seq % SEQ_MAX + 1
	phase = _phase_at(attack, 0)


func _end_attack() -> void:
	phase = Phase.IDLE
	_attack = null
	_elapsed = 0


static func _phase_at(attack: AttackData, elapsed: int) -> Phase:
	if elapsed < attack.startup_ticks:
		return Phase.STARTUP
	if elapsed < attack.startup_ticks + attack.active_ticks:
		return Phase.ACTIVE
	if elapsed < attack.get_total_ticks():
		return Phase.RECOVERY
	return Phase.IDLE
