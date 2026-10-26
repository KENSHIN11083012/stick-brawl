class_name Stickman
extends Node2D
## Un stickman simulado por fisicas: 11 cuerpos y 10 articulaciones, hijos directos de este nodo.
##
## Este nodo NO se mueve nunca despues de crearse (en Godot 4.7 mover un ancestro de un RigidBody2D
## lo congela o le da tirones). Su `position` es solo donde aparecio: para saber donde esta el
## personaje hay que usar get_center(). Reaparecer = liberar este nodo y crear otro.

## Emitida al saltar; `air` es verdadero si fue un salto aereo.
signal jumped(air: bool)
## Emitida al dejarse caer a traves de una plataforma atravesable.
signal dropped
## Emitida al recibir un knockback, con la velocidad de lanzamiento ya recortada al tope.
signal knocked_back(launch: Vector2)
## Emitida al recibir un golpe que no lanza (flinch): hacia donde empuja (+1 derecha, -1 izquierda).
signal flinched(direction: int)
## Emitida cuando un ataque de este stickman toca a otro jugador: como mucho una vez por ataque y
## victima. Es una propuesta: no hace dano ni lanza a nadie (eso lo decide el host, sub-fase 4d).
signal hit_proposed(proposal: HitProposal)
## Emitida cuando el escudo empieza a levantarse (ya se ve) y cuando se baja, por lo que sea.
signal shield_raised
signal shield_dropped
## Emitida cuando su escudo bloquea un golpe: de donde venia (el centro del atacante, o el punto de
## impacto si no hay atacante). Solo en el proceso que simula a este stickman.
signal hit_parried(from_point: Vector2)

## Grupo en el que estan todos los stickmen simulados por este proceso (los titeres no).
const GROUP: StringName = &"stickmen"
## Por debajo de esta velocidad vertical (px/s, negativa = hacia arriba) el stickman "esta subiendo".
const ONEWAY_RISING_SPEED: float = -20.0
## Plataformas atravesables: se siguen las que tocan una caja centrada en la cadera que cubre el
## cuerpo en cualquier postura (ONEWAY_BODY_REACH) mas un margen. La caja se consulta cada
## ONEWAY_SCAN_EVERY_TICKS ticks (es lo que mas cuesta de la regla); el margen da de sobra para eso:
## a la velocidad maxima de un cuerpo (27 px por tick) una plataforma se ve como mucho 54 px mas
## tarde y aun le quedan 66 px, y su excepcion surte efecto al tick siguiente de ponerla.
const ONEWAY_BODY_REACH: float = 90.0
const ONEWAY_SCAN_MARGIN: float = 120.0
const ONEWAY_SCAN_MAX: int = 16
const ONEWAY_SCAN_EVERY_TICKS: int = 3
## Una plataforma que ya se sigue no se olvida hasta quedar esto mas lejos que la caja de busqueda:
## sin esa holgura, una que esta justo en el borde entraria y saldria con cada vaiven del cuerpo.
const ONEWAY_FORGET_MARGIN: float = 80.0
## Por debajo de esta componente horizontal, apuntar no cambia el lado al que mira (apuntando recto
## hacia arriba o hacia abajo sigue mirando a donde miraba).
const AIM_SIDE_DEADZONE: float = 0.05
## (Golpe apuntado) Lo mas que gira por tick, en grados, cada hueso del brazo que golpea. El tope
## de velocidad angular de un cuerpo son 40 rad/s (19 grados por tick).
const ARM_DRIVE_DEGREES_PER_TICK: float = 18.0
## (Golpe apuntado) El brazo cuenta como recogido cuando al hombro y al codo les falta menos que
## esto, en grados, para la pose recogida.
const ARM_CHAMBERED_DEGREES: float = 4.0
## (Golpe apuntado) Entre el tope del hombro hacia delante (175) y hacia atras (-60) queda un arco
## por el que el brazo no pasa: un objetivo ahi se lleva al tope mas cercano. Este es su centro.
const SHOULDER_GAP_CENTER_DEGREES: float = -122.5
## (Arma en la mano) Lo que baja por tick el brazo levantado por el retroceso de un disparo, en grados.
const ARM_KICK_RECOVER_DEGREES_PER_TICK: float = 1.5
## Cuerpos que un flinch empuja hacia atras (y la cadera, hacia delante, lo que haga falta para que
## el conjunto no se desplace): el golpe se nota arriba y el personaje no se mueve del sitio.
const FLINCH_SEGMENTS: Array[int] = [Segment.Id.CHEST]
## Los dos brazos: van "firmes" (sin blandura) mientras dura un ataque y un poco despues.
const ARM_SEGMENTS: Array[int] = [
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
]
## Brazos y piernas: al salir lanzado se quedan atras respecto al torso (ver apply_knockback).
const LIMB_SEGMENTS: Array[int] = [
	Segment.Id.UPPER_ARM_NEAR,
	Segment.Id.FOREARM_NEAR,
	Segment.Id.UPPER_ARM_FAR,
	Segment.Id.FOREARM_FAR,
	Segment.Id.THIGH_NEAR,
	Segment.Id.SHIN_NEAR,
	Segment.Id.THIGH_FAR,
	Segment.Id.SHIN_FAR,
]
## Los que se abren hacia un lado y hacia el otro al salir lanzado (ver apply_knockback).
const SPLAY_NEAR: Array[int] = [Segment.Id.UPPER_ARM_NEAR, Segment.Id.THIGH_NEAR]
const SPLAY_FAR: Array[int] = [Segment.Id.UPPER_ARM_FAR, Segment.Id.THIGH_FAR]
## Cuerpos que un flinch lanza hacia el lado contrario: las manos se quedan atras respecto al pecho.
const FLING_SEGMENTS: Array[int] = [Segment.Id.FOREARM_NEAR, Segment.Id.FOREARM_FAR]
## Ticks que separan las ondas de reposo (PoseMotion) de un jugador y las del siguiente.
const MOTION_PLAYER_OFFSET_TICKS: int = 73
## Impulso del golpe (ver _apply_lunge): ademas del empujon a todo el cuerpo, el pecho se adelanta
## esta fraccion mas (la cadera compensa) para que el torso se lance primero, y el cuerpo se pone
## asi de blando. Mientras dura el arranque y el golpe, el freno de quien esta quieto se afloja
## como con un flinch (`soft_brake_scale`) para que el avance no se corte en seco.
const LUNGE_LEAN_RATIO: float = 0.35
## Al golpear, distancia (px) desde el origen del apuntado del punto al que apunta el brazo (P6c).
const STRIKE_TARGET_DISTANCE: float = 70.0
const LUNGE_SOFTNESS: float = 0.5
## Freno de borde: de pie, el impulso no debe sacar al atacante de su plataforma (docs/ESTILO.md). El
## avance que dara el impulso se estima en LUNGE_SLIDE_SECONDS x lunge_speed (medido: jab 220 px/s =
## 36 px, fuerte 380 px/s = 74 px, es decir ~0.19 s) y se mira el suelo hasta ahi mas
## LUNGE_EDGE_MARGIN px de la cadera, de LUNGE_EDGE_STEP en LUNGE_EDGE_STEP px. Si el suelo se acaba
## antes, el impulso se recorta para que la cadera pare LUNGE_EDGE_MARGIN px antes del borde (y se
## anula si ya esta mas cerca). En el aire no cuenta. Para quitarlo: LUNGE_EDGE_BRAKE = false.
const LUNGE_EDGE_BRAKE: bool = true
const LUNGE_SLIDE_SECONDS: float = 0.2
const LUNGE_EDGE_MARGIN: float = 12.0
const LUNGE_EDGE_STEP: float = 6.0
## En el aire, la parte del impulso que va hacia ARRIBA se queda en esta fraccion (decision de Erick,
## 2026-10-13: el golpe cargado hacia arriba no debe sustituir al doble salto). Lo horizontal y lo que
## va hacia abajo no cambian, ni nada en el suelo. 1 = sin recorte.
const LUNGE_AIR_UP_SCALE: float = 0.4

var player_id: int = -1
## Vida del jugador a la que pertenece este nodo (la pone SpawnManager). Sus hurtbox la llevan.
var life_id: int = 0:
	set = set_life_id
var segments: Array[Segment] = []
var joints: Array[PinJoint2D] = []
## Hacia donde mira: +1 derecha, -1 izquierda. Voltear espeja la pose objetivo; los cuerpos no se tocan.
var facing: int = 1
## Fuerza de los musculos: 1 = normal, 0 = ragdoll flojo (hitstun, KO). Los limites no dependen de ella.
var muscle_strength: float = 1.0
## Velocidad horizontal pedida (px/s) mientras hay suelo; 0 = quedarse quieto.
var move_target_speed: float = 0.0
## Entrada del jugador que lo controla, o null si nadie lo controla. Es lo unico que lee de fuera.
var input: PlayerInput = null
## Habilidad de su color (Fase 7), o null si no tiene. La pone AbilityAuthority al aparecer.
var ability: AbilityController = null
## Veces que se ha teletransportado (teleport). Viaja en el snapshot (ver get_pose_teleport_seq):
## si cambia entre dos, el titere no cruza el hueco interpolando.
var teleport_seq: int = 0

var _config: StickmanConfig = null
var _view: StickmanView = null
var _muscles: Muscles = null
var _limits: JointLimits = null
var _balance: Balance = null
var _locomotion: Locomotion = Locomotion.new()
## Capa de animacion sobre la pose de la locomocion (respiracion, inclinacion, aire, aterrizaje).
var _motion: PoseMotion = PoseMotion.new()
var _jump: Jump = Jump.new()
var _attack: AttackController = AttackController.new()
var _hitbox: Hitbox = null
var _hurtboxes: Array[Hurtbox] = []
## De donde sale el hitbox respecto al centro de la cadera: a la altura del pecho.
var _hitbox_offset: Vector2 = Vector2.ZERO
## Cuanto mas abajo que el golpe (a la altura del pecho) va la capsula baja del hitbox: hasta los
## tobillos estando de pie. Con ella un golpe casi horizontal alcanza a un rival tumbado.
var _hitbox_low_drop: float = 0.0
## Direccion (unitaria) hacia la que va el ataque que se carga o esta en curso, si el jugador apunta
## (`_attack_aimed`). Mientras carga sigue al apuntado; al dispararse el ataque se queda fija.
var _attack_aim: Vector2 = Vector2.RIGHT
var _attack_aimed: bool = false
var _shield: ShieldController = ShieldController.new()
var _shield_view: ShieldView = null
## Hacia donde mira el escudo (unitaria): sigue al apuntado mientras esta levantado.
var _shield_direction: Vector2 = Vector2.RIGHT
## Arma que lleva en la mano (se la pone WeaponAuthority), o null. Con arma no da punetazos y el
## brazo cercano apunta hacia donde apunta el jugador.
var _held_weapon: WeaponData = null
## Grados que el brazo del arma esta levantado ahora mismo por el retroceso de un disparo.
var _arm_kick_degrees: float = 0.0
var _drop_ticks_left: int = 0
## Plataformas atravesables que tiene cerca, por el id de su cuerpo, con lo que son para el ahora
## mismo (ver _update_oneway). Las que no estan aqui estan lejos y son solidas (sin excepcion).
var _oneways: Dictionary[int, OnewayPlatform] = { }
var _oneway_query: PhysicsShapeQueryParameters2D = null
## Veces que una plataforma cambio de solida a atravesable o al reves para este stickman (cada una
## son 11 llamadas al motor de fisicas).
var _oneway_toggles: int = 0
## Ticks que faltan para volver a buscar plataformas atravesables cercanas.
var _oneway_scan_wait: int = 0
var _hitstun_ticks_left: int = 0
var _recover_ticks_left: int = 0
## Ticks que dura la recuperacion en curso (mas corta tras un lanzamiento flojo).
var _recover_total: int = 0
## Verdadero si el aturdimiento en curso es el de un lanzamiento (cuerpo flojo); un flinch aturde sin aflojar.
var _stun_limp: bool = false
## Lo flojo que deja el ultimo lanzamiento (0 = se tambalea de pie, 1 = cae como un trapo): sale de la
## velocidad del golpe y vale tambien mientras se recupera de el.
var _stun_limpness: float = 1.0
## Blandura actual (0..1, ver StickmanConfig "Blandura") y ticks que le quedan en su maximo.
var _softness: float = 0.0
var _soft_hold_left: int = 0
## Parte de la blandura que viene de un flinch: solo esa afloja el freno horizontal (el cuerpo cede y
## vuelve). Baja al mismo ritmo que la blandura.
var _sway: float = 0.0
## Segmentos que van "firmes" (los brazos, al atacar) y ticks que les quedan tras acabar el ataque.
var _firm_segments: Array[int] = []
var _firm_ticks_left: int = 0
var _soft_was_grounded: bool = false
var _soft_was_hitting: bool = false
## Ticks que quedan de peso muerto (todos los musculos a 0) tras un lanzamiento fuerte.
var _dead_ticks_left: int = 0
## Fraccion de la fuerza de mantenerse derecho que queda por estar en el aire (ver
## _update_air_upright): `air_upright_strength` en el aire, sube a 1 al tocar suelo o al atacar.
var _air_upright: float = 1.0
## Ticks seguidos de pie y quieto (ver _update_calm).
var _still_ticks: int = 0
## Ticks que quedan con el freno aflojado por el impulso de un golpe (ver _apply_lunge).
var _lunge_brake_left: int = 0
## Lo que se empujo al cuerpo en el ultimo impulso de golpe (px/s), para pruebas y escenarios.
var _last_lunge: Vector2 = Vector2.ZERO
var _soft_fall_speed: float = 0.0
var _target_pose: PackedFloat32Array = PoseLibrary.stand()
var _total_mass: float = 0.0
## Pivote de cada articulacion en coordenadas locales del padre y del hijo, para medir su separacion.
var _anchors_parent: PackedVector2Array = PackedVector2Array()
var _anchors_child: PackedVector2Array = PackedVector2Array()
## Tick de fisica del ultimo teletransporte y cuantos hubo en ese tick (ver get_pose_teleport_seq).
var _teleport_frame: int = -1
var _teleports_in_frame: int = 0


## Crea un stickman de pie con la cadera en `hip_position`. Hay que anadirlo al arbol despues.
static func create(
	config: StickmanConfig,
	p_player_id: int,
	hip_position: Vector2,
	color: Color,
) -> Stickman:
	var stickman: Stickman = Stickman.new()
	stickman.player_id = p_player_id
	stickman.position = hip_position
	stickman._config = config
	stickman._total_mass = config.get_total_mass()
	stickman.segments = StickmanBuilder.build_segments(stickman, config, p_player_id)
	stickman.joints = StickmanBuilder.build_joints(stickman, config, stickman.segments)
	stickman._store_anchors()
	stickman._muscles = Muscles.new()
	stickman._muscles.setup(config, stickman.segments)
	stickman._limits = JointLimits.new()
	stickman._limits.setup(config, stickman.segments, stickman._muscles)
	stickman._balance = Balance.new()
	stickman._balance.setup(config, stickman.segments)
	# Cada jugador empieza en un punto distinto de la respiracion: no se mueven al unisono.
	stickman._motion.set_tick_offset(maxi(p_player_id, 0) * MOTION_PLAYER_OFFSET_TICKS)

	stickman._view = StickmanView.new()
	stickman._view.name = "View"
	stickman._view.setup(config, color)
	stickman.add_child(stickman._view)
	stickman._build_combat(config)
	stickman._shield_view = ShieldView.create(color)
	stickman.add_child(stickman._shield_view)
	return stickman


func _ready() -> void:
	add_to_group(GROUP)
	_view.set_pose(get_pose())


func _process(_delta: float) -> void:
	_view.set_pose(get_pose())
	_shield_view.show_state(
		is_shielding(),
		get_aim_origin(),
		_shield_direction,
		_shield.get_time_left_ratio(),
	)


func _physics_process(delta: float) -> void:
	# Con entrada de jugador, la locomocion decide velocidad, orientacion y pose. Sin ella (titeres de
	# prueba, escenarios que fijan la pose a mano) se respetan los valores puestos desde fuera.
	var stunned: bool = _hitstun_ticks_left > 0
	var standing_still: bool = false
	if stunned:
		# Aturdido: la entrada del jugador se ignora por completo (tampoco se guarda en el buffer de salto).
		move_target_speed = 0.0
		_target_pose = PoseLibrary.stand()
		if _stun_limp and _stun_limpness >= 0.5:
			_target_pose = PoseLibrary.tumble()
	elif input != null:
		_apply_jump_action(_jump.update(_config, input, is_grounded(), _balance.is_on_oneway()))
		# La animacion mira la velocidad respecto al suelo que pisa (sobre una plataforma que se
		# mueve, quieto es quieto): en el aire y sobre suelo fijo es la de siempre.
		var relative_velocity: Vector2 = get_velocity() - _balance.get_ground_velocity()
		_locomotion.update(_config, input, is_grounded(), relative_velocity, delta)
		move_target_speed = _locomotion.target_speed
		facing = _locomotion.facing
		_target_pose = _motion.update(
			_config,
			_locomotion.pose,
			is_grounded(),
			move_target_speed != 0.0,
			relative_velocity,
			facing,
		)
		standing_still = is_grounded() and move_target_speed == 0.0
		# Agachado (P9): la pose agachada manda sobre la de reposo de PoseMotion.
		if _locomotion.crouching:
			_target_pose = PoseLibrary.crouch()
	if stunned or input == null:
		_motion.rest(_target_pose)
	# La habilidad va despues de leer la entrada y antes del escudo y del ataque: en el tick en que
	# se dispara, y mientras dure si asi lo pide, no se puede ni bloquear ni atacar.
	var ability_busy: bool = ability != null and ability.physics_update(stunned)
	_update_shield(stunned or ability_busy)
	var animated_pose: PackedFloat32Array = _target_pose
	_update_attack(stunned or ability_busy, standing_still)
	if standing_still and _target_pose != animated_pose:
		# De pie, un ataque (o su carga) pone la pose entera, piernas incluidas: la animacion espera
		# y al acabar brazos y piernas se mezclan desde esa pose en vez de saltar a la de reposo. El
		# torso no: vuelve de golpe, como antes, y de ese latigazo sale el retroceso de quien golpea.
		_motion.hold(PoseMotion.with_torso(_target_pose, animated_pose), _config.attack_blend_ticks)
	_update_armed_facing(stunned)
	_update_oneway()
	_update_softness(stunned)
	# Orden fijo: limites, musculos y equilibrio.
	var strength: float = get_effective_strength()
	var upright: float = get_upright_strength() * _update_air_upright()
	_limits.apply(facing)
	# Flojo por un lanzamiento, la blandura no cuenta: el cuerpo ya esta suelto. Vuelve al levantarse.
	_muscles.softness = 0.0 if stunned and _stun_limp else _softness
	# La de base (la que tienen siempre el pecho y la cabeza, y en el aire los brazos) la da la
	# animacion; aturdido, 0.
	_muscles.base_softness = _motion.get_base_softness(_config)
	_muscles.base_segments = _motion.get_soft_segments()
	_muscles.upright_strength = upright
	_muscles.max_error = get_recover_max_error()
	_muscles.firm_segments = _update_firm_segments()
	# De pie y quieto, cabeza y brazos firmes (como en el original); un golpe los ablanda igual.
	_muscles.calm_zeta = _update_calm(standing_still and not stunned)
	_muscles.hold_zeta = _config.recover_hold_zeta if _recover_ticks_left > 0 else 0.0
	_muscles.apply(_target_pose, facing, strength, _get_muscle_scales())
	# El freno solo se afloja por un flinch; recuperandose de un lanzamiento vuelve antes que el resto.
	var brake_softness: float = minf(_sway, _softness) if _recover_ticks_left <= 0 else 0.0
	if _lunge_brake_left > 0:
		_lunge_brake_left -= 1
		brake_softness = 1.0
	_balance.softness = brake_softness
	_balance.brake_strength = get_brake_strength()
	_balance.drive_limit = get_drive_limit()
	# Con un ataque en marcha o cargandose no hay ancla de reposo: el golpe adelanta el cuerpo.
	if _attack.is_attacking() or _attack.is_charging():
		_balance.release_anchor()
	_balance.height_offset = _motion.hip_offset
	if is_crouching():
		_balance.height_offset -= _config.crouch_drop
	_balance.apply(upright, move_target_speed)
	if not stunned:
		_drive_striking_arm()
	if _dead_ticks_left > 0:
		_dead_ticks_left -= 1
	if stunned:
		_hitstun_ticks_left -= 1
		if _hitstun_ticks_left == 0:
			if _stun_limp:
				_recover_total = compute_recover_ticks(_config, _stun_limpness)
				_recover_ticks_left = _recover_total
			_stun_limp = false
	elif _recover_ticks_left > 0:
		_recover_ticks_left -= 1


## Lanza al stickman (knockback) y lo deja aturdido `hitstun_seconds`. Con `whole_spin` en falso (un
## golpe del nivel, sin atacante) el cuerpo no gira entero: solo el torso, como antes de P6a.
## El centro de masas sale con `velocity` (recortada al tope) mas una pequena parte de la que ya
## llevaba, y el cuerpo gira alrededor de el (Stickman.compute_spin): las articulaciones no se
## estiran y el resultado depende solo del golpe. El cuerpo mas cercano a `hit_point` recibe un extra
## y el torso gira algo mas, para que se note donde dio.
func apply_knockback(
	velocity: Vector2,
	hitstun_seconds: float,
	hit_point: Vector2 = Vector2.INF,
	whole_spin: bool = true,
) -> void:
	var launch: Vector2 = velocity.limit_length(_config.max_launch_speed)
	# Un golpe hacia abajo a alguien que esta en el suelo rebota hacia arriba, amortiguado (como en Smash).
	# Lanzar un cuerpo contra el suelo que ya pisa lo hunde en el y el motor lo expulsa con mas velocidad
	# de la que traia (medido en 1i: salia a 2310 px/s hacia arriba).
	if launch.y > 0.0 and is_grounded():
		launch.y = -launch.y * _config.knockback_ground_bounce
	var base: Vector2 = launch + get_velocity() * _config.knockback_carry
	var stuns: bool = hitstun_seconds > 0.0
	# Un empujon que no aturde (el retroceso de un arma) no hace girar al cuerpo entero: sale recto y
	# solo el torso gira un poco, como antes de P6a. Si girase como un golpe, el que dispara la
	# escopeta daba vueltas y se caia del nivel (medido en `guns`).
	var spin: float = compute_spin(_config, launch) if stuns and whole_spin else 0.0
	var torso: float = _config.knockback_torso_spin * (1.0 if launch.x >= 0.0 else -1.0)
	# Todo el cuerpo gira como una pieza alrededor de su centro de masas (cada cuerpo con la velocidad
	# que le toca por el giro): las articulaciones no se estiran y el centro de masas sale igual.
	var center: Vector2 = get_center_of_mass()
	for segment: Segment in segments:
		var arm: Vector2 = segment.global_position - center
		segment.linear_velocity = base + Vector2(-arm.y, arm.x) * spin
		segment.angular_velocity = spin
	# Y el torso gira algo mas que el resto (como antes de P6a).
	segments[Segment.Id.CHEST].angular_velocity += torso
	segments[Segment.Id.HIP].angular_velocity += torso
	if stuns:
		# Brazos y piernas se quedan atras y los de un lado se abren hacia un lado y los del otro al
		# reves: sale despatarrado, como en el original (un muneco sin musculos que gira en el aire no
		# cambia de forma solo). Menos en los lanzamientos mas fuertes: contra el suelo a 2600 px/s
		# separaba las articulaciones 6.6 px (`knockback`, max 6), y a esa velocidad no se ve.
		var amount: float = get_splay_ratio(_config, launch.length())
		for id: int in LIMB_SEGMENTS:
			segments[id].angular_velocity -= torso * _config.knockback_leg_lag * amount
		for id: int in SPLAY_NEAR:
			segments[id].angular_velocity += _config.knockback_limb_splay * amount
		for id: int in SPLAY_FAR:
			segments[id].angular_velocity -= _config.knockback_limb_splay * amount
	if hit_point.is_finite():
		get_nearest_segment(hit_point).linear_velocity += launch * _config.knockback_hit_bonus
	_hitstun_ticks_left = maxi(roundi(hitstun_seconds * Engine.physics_ticks_per_second), 0)
	_recover_ticks_left = 0
	_stun_limp = _hitstun_ticks_left > 0
	_stun_limpness = compute_limpness(_config, launch.length())
	# Lanzado fuerte, peso muerto un rato: la fisica sola decide como gira y cae.
	_dead_ticks_left = 0
	if _stun_limpness >= 1.0:
		var room: int = _hitstun_ticks_left - _config.hitstun_dead_margin_ticks
		_dead_ticks_left = clampi(room, 0, _config.hitstun_dead_ticks)
	add_softness(1.0)
	knocked_back.emit(launch)


## Corrige un lanzamiento ya aplicado: suma `delta` (px/s) a la velocidad de todos los cuerpos, lo que
## le faltaba o le sobraba. No toca el aturdimiento ni el giro. Lo usa CombatAuthority cuando el golpe
## de una trampa que se predijo en este proceso llega del host con otra velocidad.
func correct_launch(delta: Vector2) -> void:
	for segment: Segment in segments:
		segment.linear_velocity += delta


## Golpe flojo ("flinch", KB por debajo de Knockback.FLINCH_KB): no lanza. El stickman conserva la
## velocidad que llevaba (ni se frena ni sale despedido) y el torso no gira como en un lanzamiento.
## Solo se dobla un momento: el pecho recibe un empujon corto hacia `direction` (+1 derecha, -1
## izquierda: hacia donde miraba el atacante), los antebrazos salen hacia el lado contrario y la
## cadera recibe lo que haga falta para que el centro de masas no se mueva; la cabeza va detras con
## retraso (ver _bend). Queda aturdido `hitstun_seconds` (el minimo): sin
## control, pero NO flojo como en un lanzamiento; el cuerpo se pone blando (`flinch_softness`) y se
## bambolea hasta recuperar la forma. Un flinch no acorta un aturdimiento mas largo que ya estuviera
## en curso, ni le quita lo flojo, ni interrumpe una recuperacion.
func apply_flinch(direction: int, hitstun_seconds: float) -> void:
	var side: int = -1 if direction < 0 else 1
	_bend(side, _config.flinch_recoil_speed, _config.flinch_arm_fling_speed)
	var ticks: int = maxi(roundi(hitstun_seconds * Engine.physics_ticks_per_second), 0)
	_hitstun_ticks_left = maxi(_hitstun_ticks_left, ticks)
	add_softness(_config.flinch_softness)
	_sway = maxf(_sway, clampf(_config.flinch_softness, 0.0, 1.0))
	flinched.emit(side)


## Sube la blandura del cuerpo a `level` (0..1) si no estaba ya mas alta; despues baja sola en rampa.
func add_softness(level: float) -> void:
	if level <= 0.0:
		return
	_softness = maxf(_softness, minf(level, 1.0))
	_soft_hold_left = _config.soft_hold_ticks


## Blandura actual del cuerpo (0 = normal, 1 = recien golpeado).
func get_softness() -> float:
	return _softness


func is_stunned() -> bool:
	return _hitstun_ticks_left > 0


## Ticks de aturdimiento que le quedan (0 = no esta aturdido).
func get_hitstun_ticks_left() -> int:
	return _hitstun_ticks_left


## Verdadero durante todo un ataque: preparacion, golpe y recuperacion (no mientras solo se carga).
func is_attacking() -> bool:
	return _attack.is_attacking()


## Verdadero mientras mantiene el boton de atacar sin ningun ataque en curso.
## Agachado en este tick (sub-fase P9): de pie, sin moverse, sin aturdir y con el mando hacia abajo.
func is_crouching() -> bool:
	return input != null and _hitstun_ticks_left <= 0 and _locomotion.crouching


func is_charging() -> bool:
	return _attack.is_charging()


## Verdadero mientras carga un golpe que se puede cargar: lo que hace brillar el brazo y viaja en el
## snapshot (marca CHARGING). Con un arma en la mano nunca: las armas no se cargan (mantener el
## boton solo recoge el brazo).
func is_charging_punch() -> bool:
	return _attack.is_charging() and not is_armed()


## Id (ContentDB) del ataque en curso, o AttackData.NO_ID si no hay ninguno.
func get_attack_id() -> int:
	return _attack.get_attack_id()


## Numero del ultimo ataque que disparo (sube 1 con cada uno; 0 = aun ninguno).
func get_attack_seq() -> int:
	return _attack.attack_seq


func get_attack_controller() -> AttackController:
	return _attack


func get_hitbox() -> Hitbox:
	return _hitbox


## Los hurtbox (uno por segmento), en el orden de Hurtbox.SEGMENTS.
func get_hurtboxes() -> Array[Hurtbox]:
	return _hurtboxes


func set_life_id(value: int) -> void:
	life_id = value
	for hurtbox: Hurtbox in _hurtboxes:
		hurtbox.life_id = value


## Hace que mire a un lado (+1 derecha, -1 izquierda) sin moverse. Con un jugador al mando vale
## hasta que mueva el mando hacia el otro lado.
func set_facing(direction: int) -> void:
	facing = -1 if direction < 0 else 1
	_locomotion.facing = facing


## Un tick del ataque: lee el boton, enciende o apaga el hitbox y pone la pose de ataque sobre la de
## la locomocion. `standing_still`: de pie y sin moverse (entonces el ataque tambien coloca las piernas).
func _update_attack(stunned: bool, standing_still: bool) -> void:
	var previous_seq: int = _attack.attack_seq
	# Con el escudo levantado no se puede empezar un ataque. Con un arma en la mano no se dan
	# punetazos: el boton de atacar es del arma (si es cuerpo a cuerpo, da el ataque del arma).
	var no_attack: bool = is_armed() and ContentDB.get_weapon_attack(_held_weapon) == null
	_attack.update(input, stunned or _shield.is_active() or no_attack)
	var started: bool = _attack.attack_seq != previous_seq
	_update_attack_aim(started)
	if started:
		_hitbox.arm(_attack.get_attack(), _attack.attack_seq)
		_apply_lunge(_attack.get_attack())
	var active: bool = _attack.is_hitbox_active()
	if active:
		_hitbox.place(
			_get_hitbox_origin(),
			facing,
			_attack_aim if _attack_aimed else Vector2.ZERO,
			_hitbox_low_drop,
		)
	_hitbox.set_active(active)
	_attack.aimed = _attack_aimed
	_attack.pitch_degrees = get_attack_pitch_degrees()
	if not stunned:
		_target_pose = _attack.apply_pose(_target_pose, standing_still, not is_grounded())


## Un tick del escudo: lee el boton de bloquear y, si esta levantado, lo orienta hacia donde se
## apunta (sin apuntado, hacia donde mira). No se levanta aturdido ni atacando (tampoco con el boton
## de atacar mantenido); aturdido, ademas, se baja.
func _update_shield(stunned: bool) -> void:
	var was_active: bool = _shield.is_active()
	_shield.update(input, stunned or _attack.is_attacking() or _attack.is_charging())
	var active: bool = _shield.is_active()
	if active:
		var aim: Vector2 = input.aim if input != null else Vector2.ZERO
		if aim.is_finite() and aim.length_squared() > 0.0001:
			_shield_direction = aim.normalized()
		else:
			_shield_direction = Vector2(facing, 0.0)
	if active and not was_active:
		shield_raised.emit()
	elif was_active and not active:
		shield_dropped.emit()


## Verdadero mientras el escudo se ve: levantandose o levantado. Es lo que viaja en el snapshot.
## Aturdido no hay escudo: un golpe que aturde lo quita en el acto, sin esperar al tick siguiente
## (que es cuando ShieldController lo da por bajado y sale `shield_dropped`).
func is_shielding() -> bool:
	return _shield.is_active() and _hitstun_ticks_left == 0


## Verdadero mientras el escudo protege (pasados los ticks de levantarlo).
func is_shield_up() -> bool:
	return _shield.is_up() and _hitstun_ticks_left == 0


## Hacia donde mira el escudo (unitaria). Solo tiene sentido con el escudo levantado.
func get_shield_direction() -> Vector2:
	return _shield_direction


## Lo que le queda al escudo antes de agotarse: de 1 (recien levantado) a 0.
func get_shield_time_left() -> float:
	return _shield.get_time_left_ratio()


## Ticks que faltan para poder levantar el escudo otra vez (0 = ya se puede).
func get_shield_cooldown_left() -> int:
	return _shield.get_cooldown_left()


func get_shield_controller() -> ShieldController:
	return _shield


func get_shield_view() -> ShieldView:
	return _shield_view


## Verdadero si el escudo esta levantado y cubre lo que viene de `from_point` (un punto del mundo:
## el centro de un atacante, o donde esta un proyectil). Lo usa CombatAuthority para decidir si un
## golpe queda bloqueado; los proyectiles (Fase 6) preguntaran lo mismo para rebotar.
func is_shield_blocking(from_point: Vector2) -> bool:
	if not is_shield_up():
		return false
	return ContentDB.get_shield().covers(_shield_direction, from_point - get_center())


## Su escudo acaba de bloquear un golpe que venia de `from_point`. No cambia nada (ni lo mueve ni lo
## aturde): solo avisa, para los efectos.
func notify_parried(from_point: Vector2) -> void:
	hit_parried.emit(from_point)


## Le bloquearon un golpe: `ticks` ticks sin poder empezar otro ataque.
func lock_attack(ticks: int) -> void:
	_attack.lock(ticks)


## Ticks que le quedan sin poder empezar un ataque por un golpe bloqueado (0 = ninguno).
func get_attack_lock_left() -> int:
	return _attack.get_lock_left()


## Hacia donde va el ataque. Si el jugador apunta (PlayerInput.aim distinto de cero), el ataque va
## hacia ahi: mientras mantiene el boton sigue al apuntado y, al dispararse, la direccion se queda
## fija hasta que el ataque termina; el stickman mira al lado horizontal de esa direccion. Sin
## apuntado (guiones de prueba, o un dispositivo que aun no ha dado ninguna direccion), el ataque va
## en horizontal hacia donde mira, y gira con el si se da la vuelta (como en 4c).
func _update_attack_aim(started: bool) -> void:
	if not (_attack.is_attacking() or _attack.is_charging()):
		_attack_aimed = false
		return
	if started or not _attack.is_attacking():
		var aim: Vector2 = input.aim if input != null else Vector2.ZERO
		_attack_aimed = aim.is_finite() and aim.length_squared() > 0.0001
		if _attack_aimed:
			_attack_aim = aim.normalized()
		elif is_armed():
			# Con un arma el golpe siempre va apuntado (al frente si no hay apuntado): el brazo
			# del arma lo lleva _drive_striking_arm, no la pose del punetazo.
			_attack_aimed = true
			_attack_aim = Vector2(facing, 0.0)
	if _attack_aimed and absf(_attack_aim.x) > AIM_SIDE_DEADZONE:
		set_facing(1 if _attack_aim.x > 0.0 else -1)


## Impulso del golpe: al empezar un ataque el atacante se lanza hacia donde golpea (como en el
## original: un mini-dash con el cuerpo blando, no un punetazo tieso de frente). Todo el cuerpo
## recibe `lunge_speed` px/s en la direccion del ataque (las articulaciones no se estiran), el
## pecho un poco mas que la cadera (se lanza el torso primero) y el cuerpo se ablanda. De pie solo
## cuenta la componente horizontal del apuntado (hacia arriba no salta; hacia abajo no se hunde);
## en el aire va en la direccion entera. El alcance efectivo crece con el avance porque el hitbox
## sale del centro de masas, que se mueve con el.
func _apply_lunge(attack: AttackData) -> void:
	_last_lunge = Vector2.ZERO
	if attack == null or attack.lunge_speed <= 0.0:
		return
	var direction: Vector2 = get_attack_direction()
	if is_grounded():
		direction = Vector2(direction.x, 0.0)
	var push: Vector2 = direction * attack.lunge_speed
	if LUNGE_EDGE_BRAKE and is_grounded():
		push *= _get_edge_brake(push.x)
	elif not is_grounded() and push.y < 0.0:
		push.y *= LUNGE_AIR_UP_SCALE
	if push.length_squared() < 1.0:
		return
	for segment: Segment in segments:
		segment.linear_velocity += push
	if is_grounded():
		_bend(1 if push.x > 0.0 else -1, absf(push.x) * LUNGE_LEAN_RATIO, 0.0)
	add_softness(LUNGE_SOFTNESS)
	_lunge_brake_left = attack.startup_ticks + attack.active_ticks
	_last_lunge = push


## Que parte (0..1) del impulso horizontal `push_x` (px/s) se puede dar sin que la cadera pase del
## borde de la plataforma en la que esta (ver LUNGE_EDGE_BRAKE).
func _get_edge_brake(push_x: float) -> float:
	var slide: float = absf(push_x) * LUNGE_SLIDE_SECONDS
	if slide <= 0.0:
		return 1.0
	var reach: float = slide + LUNGE_EDGE_MARGIN
	var run: float = _balance.get_ground_run(signf(push_x), reach, LUNGE_EDGE_STEP)
	if run >= reach:
		return 1.0
	return clampf((run - LUNGE_EDGE_MARGIN) / slide, 0.0, 1.0)


## Lo que empujo al cuerpo el ultimo impulso de golpe (px/s; cero si el ataque no tenia o no salio).
func get_last_lunge() -> Vector2:
	return _last_lunge


## Direccion (unitaria) del ataque que se carga o esta en curso: la del apuntado, o en horizontal
## hacia donde mira si el jugador no apunta.
func get_attack_direction() -> Vector2:
	return _attack_aim if _attack_aimed else Vector2(facing, 0.0)


## Grados por encima (+) o por debajo (-) de la horizontal hacia los que va el ataque, visto desde
## el lado al que mira: 0 al frente, 90 arriba, -90 abajo.
func get_attack_pitch_degrees() -> float:
	if not _attack_aimed:
		return 0.0
	return rad_to_deg(atan2(-_attack_aim.y, absf(_attack_aim.x)))


## Punto del que salen el apuntado y los golpes: el centro del torso (ver _get_hitbox_origin).
func get_aim_origin() -> Vector2:
	return _get_hitbox_origin()


## Punta del antebrazo del brazo que golpea: el puno.
func get_fist_position() -> Vector2:
	var forearm: int = _get_striking_forearm()
	var half: float = _config.bone_lengths[forearm] * 0.5
	return segments[forearm].to_global(Vector2(0.0, half))


## Hombro del brazo que golpea (el extremo de arriba de su brazo).
func get_shoulder_position() -> Vector2:
	var upper: int = _get_striking_upper_arm()
	var half: float = _config.bone_lengths[upper] * 0.5
	return segments[upper].to_global(Vector2(0.0, -half))


## Verdadero si el brazo que golpea (o que golpeara) es el lejano: los toques alternan de brazo.
## Con un arma en la mano nunca: el arma va siempre en el brazo cercano (set_held_weapon deja la
## cuenta de brazos en el cercano y los ataques de las armas no alternan).
func is_striking_far() -> bool:
	return not is_armed() and _attack.is_striking_far()


func _get_striking_upper_arm() -> int:
	return Segment.Id.UPPER_ARM_FAR if is_striking_far() else Segment.Id.UPPER_ARM_NEAR


func _get_striking_forearm() -> int:
	return Segment.Id.FOREARM_FAR if is_striking_far() else Segment.Id.FOREARM_NEAR


## Le pone (o le quita, con null) un arma en la mano. Solo cambia como se mueve el stickman: quien
## lleva la cuenta de las armas es WeaponAuthority.
func set_held_weapon(weapon: WeaponData) -> void:
	if weapon != _held_weapon:
		_attack.cancel()
		# El arma va en el brazo cercano, y al soltarla el primer punetazo lo da ese mismo brazo.
		_attack.reset_arm()
	_held_weapon = weapon
	_arm_kick_degrees = 0.0
	# El boton de atacar da el ataque del arma cuerpo a cuerpo (un toque; no se carga) o, sin arma,
	# los punetazos de siempre.
	var weapon_attack: AttackData = ContentDB.get_weapon_attack(weapon)
	if weapon_attack != null:
		_attack.setup(weapon_attack, null)
	else:
		_attack.setup(
			ContentDB.get_attack(ContentDB.ATTACK_JAB),
			ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH),
		)


func get_held_weapon() -> WeaponData:
	return _held_weapon


## Verdadero mientras lleva un arma en la mano. Es lo que viaja en el snapshot (marca ARMED).
func is_armed() -> bool:
	return _held_weapon != null


## Hacia donde apunta el jugador (unitaria): su apuntado o, si no tiene, en horizontal hacia donde
## mira. Es hacia donde va el arma que lleve (disparo o lanzamiento).
func get_aim_direction() -> Vector2:
	var aim: Vector2 = input.aim if input != null else Vector2.ZERO
	if aim.is_finite() and aim.length_squared() > 0.0001:
		return aim.normalized()
	return Vector2(facing, 0.0)


## Retroceso de un disparo: levanta el brazo del arma `degrees` grados de golpe; vuelve solo.
## Solo se ve: no empuja al cuerpo.
func kick_arm(degrees: float) -> void:
	_arm_kick_degrees = maxf(_arm_kick_degrees, degrees)


## Empuje del retroceso de un arma de fuego (segunda tanda): suma `change` (px/s) a la velocidad de
## todo el cuerpo, sin giro, sin blandura y sin aturdir (a diferencia de apply_knockback). La velocidad
## del cuerpo no pasa de `max_speed` por culpa de este empuje, pero tampoco se frena si ya iba mas
## deprisa (un lanzamiento).
func apply_thrust(change: Vector2, max_speed: float) -> void:
	var current: Vector2 = get_velocity()
	var wanted: Vector2 = current + change
	var cap: float = maxf(max_speed, current.length())
	if wanted.length() > cap:
		wanted = wanted.normalized() * cap
	var delta: Vector2 = wanted - current
	if delta.length_squared() < 0.0001:
		return
	for segment: Segment in segments:
		segment.linear_velocity += delta


## Con un arma en la mano el stickman mira al lado horizontal de donde apunta (como al atacar).
func _update_armed_facing(stunned: bool) -> void:
	if not is_armed() or stunned:
		return
	var aim: Vector2 = get_aim_direction()
	if absf(aim.x) > AIM_SIDE_DEADZONE:
		set_facing(1 if aim.x > 0.0 else -1)


## Factor de cada musculo en este tick: los del ataque en curso o, con un arma en la mano, el brazo
## cercano suelto (lo lleva _drive_striking_arm hacia donde se apunta).
func _get_muscle_scales() -> PackedFloat32Array:
	var scales: PackedFloat32Array = _attack.get_muscle_scales(_config)
	if not is_armed() or not scales.is_empty():
		return scales
	scales.resize(Segment.COUNT)
	scales.fill(1.0)
	for id: int in PoseLibrary.PUNCH_STRIKING_SEGMENTS:
		scales[id] = 0.0
	return scales


## Golpe apuntado: lleva el brazo que golpea hacia donde se apunta, girando hombro y codo a
## velocidad fija (ARM_DRIVE_DEGREES_PER_TICK) y los dos a la vez, de modo que el puno queda siempre
## sobre la linea que va del hombro hacia donde se apunta: recogido primero y estirado despues. Asi
## el golpe es recto y dura lo mismo apunte a donde apunte, y no depende de lo blandos que sean los
## musculos del brazo (que mientras tanto van sueltos: ver AttackController.get_muscle_scales).
## Se fijan las velocidades de los dos huesos como si giraran sobre el hombro y el codo: las
## articulaciones no se estiran y el resto del cuerpo no recibe la reaccion.
## Con un arma en la mano hace lo mismo todo el rato: el brazo, casi recto, sigue al apuntado.
func _drive_striking_arm() -> void:
	var bend_degrees: float = _attack.get_arm_bend_degrees()
	var aim: Vector2 = get_attack_direction()
	# El arco del golpe (AttackData.swing_arc_degrees): la linea del brazo parte girada hacia arriba y
	# por detras (+) o hacia abajo (-) de la del apuntado y se deshace durante el arranque.
	var arc: float = _attack.get_arm_line_offset_degrees()
	if bend_degrees < 0.0 and is_armed():
		# Con un arma y sin golpe en curso el brazo solo la sostiene hacia donde se apunta: sin arco.
		bend_degrees = _held_weapon.hold_bend_degrees
		arc = 0.0
		# El retroceso levanta el brazo sobre la linea de apuntado y se va en unos ticks.
		aim = get_aim_direction().rotated(-facing * deg_to_rad(_arm_kick_degrees))
		_arm_kick_degrees = maxf(_arm_kick_degrees - ARM_KICK_RECOVER_DEGREES_PER_TICK, 0.0)
	if bend_degrees < 0.0:
		_attack.arm_chambered = false
		return
	if bend_degrees == AttackController.STRIKE_BEND and not is_armed():
		# Al golpear, el brazo apunta a un punto de la linea de apuntado (P6c): el cuerpo se tumba y el
		# hombro baja, y con el brazo solo paralelo a la linea el puno salia hacia abajo.
		var target: Vector2 = get_aim_origin() + aim * STRIKE_TARGET_DISTANCE
		var from_shoulder: Vector2 = target - get_shoulder_position()
		if from_shoulder.length_squared() > 1.0:
			aim = from_shoulder.normalized()
	var chest: Segment = segments[Segment.Id.CHEST]
	var upper_id: int = _get_striking_upper_arm()
	var upper: Segment = segments[upper_id]
	var forearm: Segment = segments[_get_striking_forearm()]
	# +1 si "hacia delante" es rotacion positiva de Godot para este brazo mirando a donde mira.
	var side: float = _config.get_forward_sign(upper_id) * facing
	if arc != 0.0:
		var up_sign: float = 1.0 if aim.x >= 0.0 else -1.0
		if absf(aim.x) < AIM_SIDE_DEADZONE:
			up_sign = float(facing)
		aim = aim.rotated(-up_sign * deg_to_rad(arc))
	# Rotacion de un hueso que cuelga del hombro y apunta hacia `aim` (rotacion 0 = hacia abajo).
	var line: float = atan2(-aim.x, aim.y)
	var bend: float = deg_to_rad(bend_degrees)
	# El puno queda en la bisectriz del codo: el brazo va medio codo por detras de la linea.
	var shoulder_goal: float = _to_shoulder_range(
		side * angle_difference(chest.global_rotation, line - side * bend * 0.5)
	)
	var shoulder_now: float = _to_shoulder_range(
		side * angle_difference(chest.global_rotation, upper.global_rotation)
	)
	var elbow_now: float = side * angle_difference(upper.global_rotation, forearm.global_rotation)
	var shoulder_error: float = shoulder_goal - shoulder_now
	var elbow_error: float = bend - elbow_now
	# Los dos giros acaban a la vez, y ni el brazo ni el antebrazo giran mas que el tope por tick.
	var widest: float = maxf(
		maxf(absf(shoulder_error), absf(elbow_error)),
		absf(shoulder_error + elbow_error),
	)
	_attack.arm_chambered = (
		bend_degrees == PoseLibrary.PUNCH_CHAMBER_BEND
		and widest < deg_to_rad(ARM_CHAMBERED_DEGREES)
	)
	var ticks: float = maxf(widest / deg_to_rad(ARM_DRIVE_DEGREES_PER_TICK), 1.0)
	var rate: float = Engine.physics_ticks_per_second / ticks
	var half_upper: float = _config.bone_lengths[upper_id] * 0.5
	var shoulder_at: Vector2 = upper.to_global(Vector2(0.0, -half_upper))
	var elbow_at: Vector2 = upper.to_global(Vector2(0.0, half_upper))
	var anchor_velocity: Vector2 = chest.linear_velocity + _spin_velocity(
		chest.angular_velocity,
		shoulder_at - chest.global_position,
	)
	var upper_spin: float = chest.angular_velocity + side * shoulder_error * rate
	upper.angular_velocity = upper_spin
	upper.linear_velocity = anchor_velocity + _spin_velocity(
		upper_spin,
		upper.global_position - shoulder_at,
	)
	var elbow_velocity: Vector2 = anchor_velocity + _spin_velocity(
		upper_spin,
		elbow_at - shoulder_at,
	)
	var forearm_spin: float = upper_spin + side * elbow_error * rate
	forearm.angular_velocity = forearm_spin
	forearm.linear_velocity = elbow_velocity + _spin_velocity(
		forearm_spin,
		forearm.global_position - elbow_at,
	)


## Angulo del hombro (rad, hacia delante positivo) llevado al rango de la articulacion.
func _to_shoulder_range(angle: float) -> float:
	var forward: float = angle
	if forward < deg_to_rad(SHOULDER_GAP_CENTER_DEGREES):
		forward += TAU
	return clampf(
		forward,
		deg_to_rad(PoseLibrary.PUNCH_SHOULDER_MIN),
		deg_to_rad(PoseLibrary.PUNCH_SHOULDER_MAX),
	)


## Velocidad de un punto a distancia `arm` del centro de un cuerpo que gira a `spin` rad/s.
static func _spin_velocity(spin: float, arm: Vector2) -> Vector2:
	return Vector2(-spin * arm.y, spin * arm.x)


## De donde sale el hitbox: en horizontal, del centro de masas; en vertical, de la altura del pecho.
## No se usa la cadera en horizontal porque retrocede varios px cuando el brazo sale disparado hacia
## delante (el cuerpo compensa), y el alcance del ataque se acortaria justo al golpear. El centro de
## masas no se mueve por eso; de pie y quieto queda a menos de 2 px de la cadera.
## Punto del que sale el golpe: el centro del atacante a la altura del pecho (para pruebas).
func get_hitbox_origin() -> Vector2:
	return _get_hitbox_origin()


## Cuanto mas abajo que el golpe va la capsula baja del hitbox (para pruebas).
func get_hitbox_low_drop() -> float:
	return _hitbox_low_drop


func _get_hitbox_origin() -> Vector2:
	return Vector2(get_center_of_mass().x, get_center().y + _hitbox_offset.y)


func _on_victim_hit(hurtbox: Hurtbox) -> void:
	var proposal: HitProposal = HitProposal.new()
	proposal.attacker_id = player_id
	proposal.attacker_life = life_id
	proposal.victim_id = hurtbox.player_id
	proposal.victim_life = hurtbox.life_id
	proposal.attack_id = _hitbox.attack_id
	proposal.attack_seq = _hitbox.attack_seq
	proposal.hit_position = _hitbox.get_contact_point(hurtbox.global_position)
	proposal.facing = _hitbox.facing
	hit_proposed.emit(proposal)


## Un hurtbox por segmento (siguen a sus cuerpos), el hitbox y los ataques sin arma.
func _build_combat(config: StickmanConfig) -> void:
	_hurtboxes = Hurtbox.create_set(config, player_id, self)
	for hurtbox: Hurtbox in _hurtboxes:
		hurtbox.life_id = life_id
		segments[hurtbox.segment_id].add_child(hurtbox)
	_hitbox = Hitbox.create(player_id)
	add_child(_hitbox)
	_hitbox.victim_hit.connect(_on_victim_hit)
	var centers: PackedVector2Array = config.get_center_offsets()
	_hitbox_offset = Vector2(0.0, centers[Segment.Id.CHEST].y)
	var ankle_y: float = (
		centers[Segment.Id.SHIN_NEAR].y + config.bone_lengths[Segment.Id.SHIN_NEAR] * 0.5
	)
	_hitbox_low_drop = ankle_y - _hitbox_offset.y
	_attack.setup(
		ContentDB.get_attack(ContentDB.ATTACK_JAB),
		ContentDB.get_attack(ContentDB.ATTACK_STRONG_PUNCH),
	)
	_shield.setup(ContentDB.get_shield())


## Fuerza muscular que se aplica de verdad en este tick: la base, reducida por el aturdimiento de un
## lanzamiento (un flinch no afloja).
func get_effective_strength() -> float:
	if _dead_ticks_left > 0:
		return minf(muscle_strength, _config.hitstun_dead_strength)
	return ramp_strength(
		muscle_strength,
		_config.hitstun_strength,
		_get_limp_ticks(),
		_recover_ticks_left,
		_recover_total,
	)


## Fuerza de lo que mantiene derecho al stickman en este tick (musculos en espacio mundo y sosten).
## Como la muscular, pero aturdido por un lanzamiento cae a `hitstun_upright_strength` si el golpe fue
## fuerte, a `hitstun_light_upright` si fue flojo, y a algo intermedio entre los dos.
func get_upright_strength() -> float:
	if _dead_ticks_left > 0:
		return 0.0
	return ramp_strength(
		muscle_strength,
		lerpf(_config.hitstun_light_upright, _config.hitstun_upright_strength, _stun_limpness),
		_get_limp_ticks(),
		_recover_ticks_left,
		_recover_total,
	)


## Giro (rad/s, con el signo del lado al que sale) que da un lanzamiento: crece con su velocidad,
## de `knockback_spin_min_ratio` x `knockback_spin` a `knockback_spin` desde `knockback_spin_full_speed`
## px/s. Un golpe flojo lo hace girar poco; uno fuerte, como en el original, da vueltas.
static func compute_spin(config: StickmanConfig, launch: Vector2) -> float:
	var ratio: float = 1.0
	if config.knockback_spin_full_speed > 0.0:
		ratio = clampf(
			launch.length() / config.knockback_spin_full_speed,
			config.knockback_spin_min_ratio,
			1.0,
		)
	return config.knockback_spin * ratio * (1.0 if launch.x >= 0.0 else -1.0)


## Parte (0..1) del retraso y la apertura de los miembros que da un lanzamiento a `launch_speed`
## px/s: entera hasta `knockback_spin_full_speed`, y baja en linea hasta `knockback_splay_min_ratio`
## a `max_launch_speed`.
static func get_splay_ratio(config: StickmanConfig, launch_speed: float) -> float:
	var span: float = config.max_launch_speed - config.knockback_spin_full_speed
	if span <= 0.0:
		return 1.0
	var over: float = (launch_speed - config.knockback_spin_full_speed) / span
	return lerpf(1.0, config.knockback_splay_min_ratio, clampf(over, 0.0, 1.0))


## Fraccion de la fuerza de mantenerse derecho que deja el aire en este tick (y la pone al dia): en el
## aire, sin atacar, cargar ni bloquear, `air_upright_strength` (el cuerpo gira libre, como en el
## original); en el suelo o atacando sube en rampa a 1 en `air_upright_return_ticks`, para que al caer
## de lado o de cabeza se enderece sin latigazo.
func _update_air_upright() -> float:
	var busy: bool = _attack.is_attacking() or _attack.is_charging() or _shield.is_active()
	if not is_grounded() and not busy:
		_air_upright = clampf(_config.air_upright_strength, 0.0, 1.0)
	elif _air_upright < 1.0:
		var ticks: int = maxi(_config.air_upright_return_ticks, 1)
		var step: float = (1.0 - _config.air_upright_strength) / ticks
		_air_upright = minf(_air_upright + maxf(step, 0.0001), 1.0)
	return _air_upright


## Amortiguamiento minimo de cabeza y brazos en este tick (y pone al dia cuanto lleva quieto): 0 al
## pararse, para que los brazos aun se bamboleen un poco al frenar (cuerpos de gelatina), y sube a
## `idle_calm_zeta` entre `idle_calm_delay_ticks` e `idle_calm_delay_ticks + idle_calm_ramp_ticks`.
func _update_calm(still: bool) -> float:
	_still_ticks = _still_ticks + 1 if still else 0
	var ramp: float = float(_still_ticks - _config.idle_calm_delay_ticks)
	var weight: float = clampf(ramp / maxi(_config.idle_calm_ramp_ticks, 1), 0.0, 1.0)
	return _config.idle_calm_zeta * weight


## Fraccion de la fuerza de mantenerse derecho que deja el aire ahora (1 en el suelo).
func get_air_upright() -> float:
	return _air_upright


## Lo flojo que deja un lanzamiento a `launch_speed` px/s: 0 hasta `limp_min_speed`, 1 desde
## `limp_full_speed`. Un jab que apenas lanza hace tambalearse; un golpe fuerte tumba.
static func compute_limpness(config: StickmanConfig, launch_speed: float) -> float:
	var span: float = config.limp_full_speed - config.limp_min_speed
	if span <= 0.0:
		return 1.0
	return clampf((launch_speed - config.limp_min_speed) / span, 0.0, 1.0)


## Ticks que tarda en recuperarse de un lanzamiento que lo dejo `limpness` de flojo: de
## `hitstun_light_recover_ticks` (se tambaleo de pie) a `hitstun_recover_ticks` (tiene que levantarse).
static func compute_recover_ticks(config: StickmanConfig, limpness: float) -> int:
	return roundi(
		lerpf(
			config.hitstun_light_recover_ticks,
			config.hitstun_recover_ticks,
			clampf(limpness, 0.0, 1.0),
		)
	)


## Fuerza del freno horizontal (y del empuje al correr) en este tick. Aturdido por un lanzamiento es
## la de mantenerse derecho (nada); en cuanto se le pasa vuelve entera, sin rampa: quien sigue
## resbalando se frena primero y se levanta despues. Lo que va en rampa es su tope (get_drive_limit).
func get_brake_strength() -> float:
	if _get_limp_ticks() > 0:
		return minf(muscle_strength, _config.hitstun_upright_strength)
	return muscle_strength


## Tope (px/s^2) del freno y del empuje horizontal en este tick. Mientras se recupera de un
## lanzamiento sube en rampa de `recover_brake_accel` al normal: frenar de golpe a un cuerpo tumbado
## le daba un latigazo en brazos y piernas.
func get_drive_limit() -> float:
	if _recover_ticks_left <= 0 or _recover_total <= 0:
		return _config.move_accel_ground
	var progress: float = 1.0 - float(_recover_ticks_left) / _recover_total
	return lerpf(_config.recover_brake_accel, _config.move_accel_ground, progress)


## Tope del error angular de los musculos en este tick. Mientras se recupera de un lanzamiento vale
## `recover_max_error` (el cuerpo vuelve a su pose a velocidad limitada, sin tirones) y solo en la
## segunda mitad de la recuperacion sube, cada vez mas deprisa, hasta el normal.
func get_recover_max_error() -> float:
	if _get_limp_ticks() > 0:
		return _config.recover_max_error
	if _recover_ticks_left <= 0 or _recover_total <= 0:
		return INF
	var progress: float = 1.0 - float(_recover_ticks_left) / _recover_total
	var late: float = clampf(progress * 2.0 - 1.0, 0.0, 1.0)
	return lerpf(_config.recover_max_error, _config.muscle_max_error, late * late)


## Un tick de blandura: sube al aterrizar con fuerza y al acabar de golpear, se mantiene mientras
## dura el aturdimiento de un lanzamiento y, si no, baja en rampa.
func _update_softness(stunned: bool) -> void:
	var grounded: bool = is_grounded()
	if grounded and not _soft_was_grounded and not stunned:
		var span: float = _config.land_soft_full_speed - _config.land_soft_min_speed
		var impact: float = (_soft_fall_speed - _config.land_soft_min_speed) / maxf(span, 1.0)
		add_softness(_config.land_softness * clampf(impact, 0.0, 1.0))
		_motion.notify_landing(_config, impact)
	_soft_was_grounded = grounded
	_soft_fall_speed = get_velocity().y
	var hitting: bool = _attack.is_hitbox_active()
	if _soft_was_hitting and not hitting and not stunned:
		# Retroceso de quien golpea, al apagarse el hitbox (haya dado o no): el pecho hacia atras y el
		# cuerpo, blando un momento.
		_bend(-facing, _config.attack_recoil_speed, 0.0)
		add_softness(_config.attack_recoil_softness)
	_soft_was_hitting = hitting
	if stunned and _stun_limp:
		_softness = 1.0
		_soft_hold_left = _config.soft_hold_ticks
	elif _soft_hold_left > 0:
		_soft_hold_left -= 1
	else:
		_softness = maxf(_softness - 1.0 / _config.soft_recover_ticks, 0.0)
		_sway = maxf(_sway - 1.0 / _config.soft_recover_ticks, 0.0)


## Un tick de los segmentos "firmes" (sin blandura, con los musculos de 4c): los dos brazos, durante
## todo el ataque y `attack_firm_ticks` mas. Asi vuelven a su sitio sin quedarse oscilando y el golpe
## siguiente sale igual que antes de ablandarlos. Con los brazos blandos, lo que se estiraba el puno
## dependia de por donde iba la oscilacion (medido: de 17 a 44 px) y el vaiven del otro brazo movia
## al que golpea mas de lo que admite la prueba de punetazos (1.5 px entre un golpe y el siguiente).
func _update_firm_segments() -> Array[int]:
	var attack: AttackData = _attack.get_attack()
	if attack != null and _attack.is_attacking():
		_firm_segments = ARM_SEGMENTS
		_firm_ticks_left = _config.attack_firm_ticks
	elif _firm_ticks_left > 0:
		_firm_ticks_left -= 1
	else:
		_firm_segments = PoseLibrary.NO_SEGMENTS
	return _firm_segments


## Dobla el cuerpo sin desplazarlo: el pecho recibe `speed` px/s hacia `side` (+1 derecha, -1
## izquierda), los antebrazos `arm_speed` hacia el lado contrario (se quedan atras y salen despedidos
## hacia delante) y la cadera lo que haga falta para que el centro de masas no se mueva. La cabeza no
## recibe nada: va detras del pecho con retraso, como un latigazo.
func _bend(side: int, speed: float, arm_speed: float) -> void:
	if speed == 0.0 and arm_speed == 0.0:
		return
	var momentum: Vector2 = Vector2.ZERO
	for id: int in FLINCH_SEGMENTS:
		var push: Vector2 = Vector2(side * speed, 0.0)
		segments[id].linear_velocity += push
		momentum += push * segments[id].mass
	for id: int in FLING_SEGMENTS:
		var fling: Vector2 = Vector2(-side * arm_speed, 0.0)
		segments[id].linear_velocity += fling
		momentum += fling * segments[id].mass
	var hip: Segment = segments[Segment.Id.HIP]
	hip.linear_velocity -= momentum / hip.mass


## Ticks de aturdimiento "flojo" que quedan: los de un lanzamiento. El de un flinch no cuenta.
func _get_limp_ticks() -> int:
	return _hitstun_ticks_left if _stun_limp else 0


## Aturdido: fuerza minima. Al terminar, sube en rampa lineal hasta la base durante `hitstun_recover_ticks`.
static func compute_strength(
	config: StickmanConfig,
	base: float,
	hitstun_ticks_left: int,
	recover_ticks_left: int,
) -> float:
	return ramp_strength(
		base,
		config.hitstun_strength,
		hitstun_ticks_left,
		recover_ticks_left,
		config.hitstun_recover_ticks,
	)


## La rampa de compute_strength con el suelo del aturdimiento (`floor_strength`) y la duracion de la
## recuperacion como parametros. El aturdimiento nunca sube una fuerza base mas baja.
static func ramp_strength(
	base: float,
	floor_strength: float,
	hitstun_ticks_left: int,
	recover_ticks_left: int,
	recover_ticks: int,
) -> float:
	var stunned: float = minf(base, floor_strength)
	if hitstun_ticks_left > 0:
		return stunned
	if recover_ticks_left <= 0 or recover_ticks <= 0:
		return base
	var progress: float = 1.0 - float(recover_ticks_left) / recover_ticks
	return lerpf(stunned, base, progress)


## Segmento cuyo centro esta mas cerca de un punto del mundo.
func get_nearest_segment(point: Vector2) -> Segment:
	var nearest: Segment = segments[0]
	for segment: Segment in segments:
		if segment.global_position.distance_squared_to(point) < nearest \
				.global_position \
				.distance_squared_to(point):
			nearest = segment
	return nearest


func _apply_jump_action(action: Jump.Action) -> void:
	match action:
		Jump.Action.GROUND_JUMP:
			# Desde un suelo que sube o baja (un ascensor) el salto se suma a su velocidad.
			_set_vertical_speed(_balance.get_ground_velocity().y - _config.jump_speed)
			jumped.emit(false)
		Jump.Action.AIR_JUMP:
			_set_vertical_speed(-_config.air_jump_speed)
			jumped.emit(true)
		Jump.Action.DROP:
			_drop_ticks_left = _config.drop_ticks
			dropped.emit()


## Fija la velocidad vertical de los 11 cuerpos a la vez (conservando la horizontal de cada uno):
## todos salen igual y las articulaciones no se estiran.
func _set_vertical_speed(speed_y: float) -> void:
	for segment: Segment in segments:
		segment.linear_velocity = Vector2(segment.linear_velocity.x, speed_y)


## Lo que se recuerda de una plataforma atravesable cercana.
class OnewayPlatform:
	extends RefCounted

	var body: PhysicsBody2D = null
	## Lo que ocupan sus formas, en coordenadas del propio cuerpo.
	var local_rect: Rect2 = Rect2()
	## Es solida para este stickman (sus cuerpos no tienen excepcion de colision con ella).
	var solid: bool = true
	## El stickman pidio bajar estando encima: no es solida mientras dure la bajada.
	var dropping: bool = false
	## Sigue tocando la caja de busqueda en este tick.
	var seen: bool = false


## Plataformas atravesables, decididas UNA A UNA: cada plataforma es solida para el stickman solo
## mientras todo su cuerpo esta por encima de la parte de arriba de ESA plataforma, sin mirar a las
## demas. Asi se sube saltando a traves, se camina por debajo sin chocar, dos plataformas una sobre
## otra no se estorban (la de abajo sostiene mientras se cruza la de arriba) y, al pedir "bajar",
## solo se sueltan las que se pisan, durante `drop_ticks`.
##   solida -> atravesable   el punto mas bajo del cuerpo queda mas de `oneway_release_depth` por
##                           debajo de su parte de arriba (se cayo por un lado, o se esta bajando)
##   atravesable -> solida   todo el cuerpo esta por encima (con `oneway_rest_tolerance`) y no sube
## No se tocan las mascaras: cada cuerpo del stickman tiene una excepcion de colision con cada
## plataforma que no es solida para el (Rapier las respeta: escenario `oneway_probe`), y se ponen o
## se quitan solo cuando el estado de esa plataforma cambia, nunca en cada tick. Las consultas con
## que Balance mide el suelo excluyen esas mismas plataformas.
func _update_oneway() -> void:
	var changed: bool = false
	if _oneway_scan_wait <= 0:
		_oneway_scan_wait = ONEWAY_SCAN_EVERY_TICKS
		changed = _scan_oneways()
	_oneway_scan_wait -= 1
	var dropping: bool = _drop_ticks_left > 0
	# El primer tick de una bajada (lo marca _apply_jump_action en este mismo tick).
	var drop_started: bool = _drop_ticks_left == _config.drop_ticks
	if dropping:
		_drop_ticks_left -= 1
	if _oneways.is_empty():
		if changed:
			_sync_oneway_exclusions()
		return
	# El punto mas bajo del cuerpo cuesta de calcular (11 cuerpos): solo se mide si hace falta. Esta
	# entre la cadera y ONEWAY_BODY_REACH por debajo de ella, y con eso basta casi siempre: una
	# plataforma que queda muy por debajo sigue solida y una que queda por encima de la cadera
	# sigue atravesable, este como este el resto del cuerpo.
	var hip_y: float = get_center().y
	var bottom: float = NAN
	for id: int in _oneways:
		var platform: OnewayPlatform = _oneways[id]
		if not is_instance_valid(platform.body):
			# Se quito de la escena: la proxima busqueda la olvida.
			continue
		var top: float = _get_oneway_top(platform)
		if not dropping:
			platform.dropping = false
		if platform.dropping:
			# Se esta bajando a traves de ella: atravesable hasta que acabe la bajada.
			changed = _set_oneway_solid(platform, false) or changed
			continue
		if not drop_started:
			if platform.solid and hip_y + ONEWAY_BODY_REACH - top <= _config.oneway_release_depth:
				continue
			if not platform.solid and hip_y - top > _config.oneway_rest_tolerance:
				continue
		if is_nan(bottom):
			bottom = get_bottom_y()
		# Cuanto queda el punto mas bajo del cuerpo por debajo de la parte de arriba de la plataforma.
		var depth: float = bottom - top
		if drop_started and platform.solid and depth >= -_config.oneway_release_depth:
			# Las que se pisan (las que quedan mas abajo siguen solidas: sobre ellas se aterriza).
			platform.dropping = true
		var solid: bool = false
		if platform.dropping:
			solid = false
		elif platform.solid:
			solid = depth <= _config.oneway_release_depth
		elif depth <= _config.oneway_rest_tolerance:
			solid = get_velocity().y >= ONEWAY_RISING_SPEED
		changed = _set_oneway_solid(platform, solid) or changed
	if changed:
		_sync_oneway_exclusions()


## Pone al dia la lista de plataformas atravesables cercanas: entran las que tocan la caja de
## busqueda (solidas si todo el cuerpo esta por encima; si no, atravesables desde ya) y salen las
## que quedan a mas de ONEWAY_FORGET_MARGIN de ella (sin excepcion: lejos, todas son solidas).
## Devuelve true si alguna excepcion cambio.
func _scan_oneways() -> bool:
	if _oneway_query == null:
		var box: RectangleShape2D = RectangleShape2D.new()
		box.size = Vector2.ONE * 2.0 * (ONEWAY_BODY_REACH + ONEWAY_SCAN_MARGIN)
		_oneway_query = PhysicsShapeQueryParameters2D.new()
		_oneway_query.shape = box
		_oneway_query.collision_mask = Layers.WORLD_ONEWAY
		_oneway_query.collide_with_areas = false
		_oneway_query.collide_with_bodies = true
	var center: Vector2 = get_center()
	_oneway_query.transform = Transform2D(0.0, center)
	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(
		_oneway_query,
		ONEWAY_SCAN_MAX,
	)
	if hits.is_empty() and _oneways.is_empty():
		return false
	var changed: bool = false
	for id: int in _oneways:
		_oneways[id].seen = false
	for hit: Dictionary in hits:
		var body: PhysicsBody2D = hit.get("collider") as PhysicsBody2D
		if body == null:
			continue
		var id: int = body.get_instance_id()
		var platform: OnewayPlatform = _oneways.get(id)
		if platform == null:
			platform = OnewayPlatform.new()
			platform.body = body
			platform.local_rect = _get_local_rect(body)
			_oneways[id] = platform
			# Recien vista: lejos aun. Solida si todo el cuerpo esta por encima; si no, se atraviesa.
			var depth: float = get_bottom_y() - _get_oneway_top(platform)
			changed = _set_oneway_solid(platform, depth <= _config.oneway_rest_tolerance) or changed
		platform.seen = true
	var keep_half: float = ONEWAY_BODY_REACH + ONEWAY_SCAN_MARGIN + ONEWAY_FORGET_MARGIN
	var keep: Rect2 = Rect2(center - Vector2.ONE * keep_half, Vector2.ONE * 2.0 * keep_half)
	for id: int in _oneways.keys():
		var platform: OnewayPlatform = _oneways[id]
		if not is_instance_valid(platform.body):
			# El cuerpo ya no existe (se quito el nivel): no queda nada que excluir.
			changed = changed or not platform.solid
			_oneways.erase(id)
		elif not platform.seen and not keep.intersects(_get_oneway_rect(platform)):
			changed = _set_oneway_solid(platform, true) or changed
			_oneways.erase(id)
	return changed


## Hace solida o atravesable una plataforma para este stickman, si no lo era ya: quita o pone la
## excepcion de colision de sus 11 cuerpos con ella. Devuelve true si cambio.
func _set_oneway_solid(platform: OnewayPlatform, solid: bool) -> bool:
	if platform.solid == solid:
		return false
	platform.solid = solid
	_oneway_toggles += 1
	for segment: Segment in segments:
		if solid:
			segment.remove_collision_exception_with(platform.body)
		else:
			segment.add_collision_exception_with(platform.body)
	return true


## Dice a Balance que plataformas no son solidas ahora: sus barridos de suelo las ignoran.
func _sync_oneway_exclusions() -> void:
	var excluded: Array[RID] = []
	for id: int in _oneways:
		var platform: OnewayPlatform = _oneways[id]
		if not platform.solid and is_instance_valid(platform.body):
			excluded.append(platform.body.get_rid())
	_balance.set_excluded(excluded)


## Coordenada Y global de la parte de arriba de una plataforma.
func _get_oneway_top(platform: OnewayPlatform) -> float:
	return _get_oneway_rect(platform).position.y


## Rectangulo global que ocupa una plataforma.
func _get_oneway_rect(platform: OnewayPlatform) -> Rect2:
	return platform.body.global_transform * platform.local_rect


## Rectangulo que envuelve las formas de un cuerpo, en sus propias coordenadas.
static func _get_local_rect(body: PhysicsBody2D) -> Rect2:
	var rect: Rect2 = Rect2()
	var first: bool = true
	for owner_id: int in body.get_shape_owners():
		var owner_transform: Transform2D = body.shape_owner_get_transform(owner_id)
		for index: int in body.shape_owner_get_shape_count(owner_id):
			var shape_rect: Rect2 = owner_transform * body \
					.shape_owner_get_shape(owner_id, index) \
					.get_rect()
			rect = shape_rect if first else rect.merge(shape_rect)
			first = false
	return rect


## Verdadero si hay suelo bajo la cadera a la altura de estar de pie.
func is_grounded() -> bool:
	return _balance.is_grounded()


## Velocidad (px/s) del suelo que pisa: (0, 0) en el aire y sobre suelo fijo; la de la plataforma,
## el ascensor o la cinta si esta de pie en una pieza que se mueve.
func get_ground_velocity() -> Vector2:
	return _balance.get_ground_velocity()


## Pieza movil del nivel sobre la que esta de pie (MechSurface), o null.
func get_ground_surface() -> MechSurface:
	return _balance.get_surface()


## Distancia (px) de la cadera al suelo que tiene debajo, o INF si no hay suelo al alcance.
func get_ground_distance() -> float:
	return _balance.get_ground_distance()


## Fija la pose objetivo (11 angulos de PoseLibrary). Los musculos tiran hacia ella en cada tick.
func set_target_pose(pose: PackedFloat32Array) -> void:
	if pose.size() != Segment.COUNT:
		push_error("Stickman: la pose necesita %d angulos" % Segment.COUNT)
		return
	_target_pose = pose


## Hace solidas (true) o atravesables (false) de golpe todas las plataformas atravesables que tiene
## cerca. Vale hasta el siguiente tick de fisica, en que la regla de _update_oneway vuelve a
## decidir una a una. No se usa one_way_collision: un ragdoll de 11 cuerpos quedaria a horcajadas.
func set_oneway_enabled(enabled: bool) -> void:
	var changed: bool = false
	for id: int in _oneways:
		var platform: OnewayPlatform = _oneways[id]
		if is_instance_valid(platform.body):
			changed = _set_oneway_solid(platform, enabled) or changed
	if changed:
		_sync_oneway_exclusions()


## Verdadero si alguna plataforma atravesable cercana es solida para el stickman ahora mismo (la que
## pisa, o una que tiene debajo).
func is_oneway_enabled() -> bool:
	for id: int in _oneways:
		if _oneways[id].solid:
			return true
	return false


## Verdadero si esa plataforma atravesable es solida para el stickman ahora mismo. Una que esta
## lejos (no se sigue) lo es: no hay excepcion con ella.
func is_oneway_solid(body: PhysicsBody2D) -> bool:
	var platform: OnewayPlatform = _oneways.get(body.get_instance_id())
	return platform == null or platform.solid


## Un cuerpo que era atravesable vuelve a ser solido (una caja fisica que se queda quieta, ver
## MechBoxes): se deja de seguir y se quita la excepcion de colision que tuviera con el. Quien llama
## se asegura de que el stickman no esta dentro.
func forget_oneway(body: PhysicsBody2D) -> void:
	var id: int = body.get_instance_id()
	var platform: OnewayPlatform = _oneways.get(id)
	if platform == null:
		return
	var changed: bool = _set_oneway_solid(platform, true)
	_oneways.erase(id)
	if changed:
		_sync_oneway_exclusions()


## Una plataforma atravesable cercana va a aparecer de golpe (una fantasma que vuelve, con la forma
## de colision aun desactivada: la busqueda periodica no la ve). Se empieza a seguir ya, y se decide
## como cualquier otra: solida solo si todo el cuerpo esta por encima. Asi, cuando su forma se
## active, quien este dentro ya tiene puesta la excepcion (tarda un tick en surtir efecto) y no sale
## despedido. Lejos de la plataforma no hace nada.
func notice_oneway(body: PhysicsBody2D) -> void:
	var id: int = body.get_instance_id()
	if _oneways.has(id):
		return
	var platform: OnewayPlatform = OnewayPlatform.new()
	platform.body = body
	platform.local_rect = _get_local_rect(body)
	var keep_half: float = ONEWAY_BODY_REACH + ONEWAY_SCAN_MARGIN
	var keep: Rect2 = Rect2(get_center() - Vector2.ONE * keep_half, Vector2.ONE * 2.0 * keep_half)
	if not keep.intersects(_get_oneway_rect(platform)):
		return
	_oneways[id] = platform
	var depth: float = get_bottom_y() - _get_oneway_top(platform)
	if _set_oneway_solid(platform, depth <= _config.oneway_rest_tolerance):
		_sync_oneway_exclusions()


## Veces que una plataforma atravesable cambio de estado para este stickman desde que aparecio.
func get_oneway_toggle_count() -> int:
	return _oneway_toggles


## Desplaza los 11 cuerpos a la vez sin cambiar sus velocidades (Blink). La raiz no se mueve: se
## escribe el transform de cada cuerpo en el servidor de fisicas, todos en el mismo tick, para que
## las articulaciones no vean un estiron. Llamar desde _physics_process.
func teleport(offset: Vector2) -> void:
	var frame: int = Engine.get_physics_frames()
	if frame != _teleport_frame:
		_teleport_frame = frame
		_teleports_in_frame = 0
	_teleports_in_frame += 1
	teleport_seq += 1
	_balance.release_anchor()
	for segment: Segment in segments:
		var moved: Transform2D = segment.global_transform.translated(offset)
		PhysicsServer2D.body_set_state(
			segment.get_rid(),
			PhysicsServer2D.BODY_STATE_TRANSFORM,
			moved,
		)


## Contador de teletransportes que corresponde a la pose que da get_pose() AHORA. Un teletransporte
## se pide al motor de fisicas y los nodos no cambian de sitio hasta el paso de fisica de ese tick:
## durante el resto del tick get_pose() sigue dando el sitio de antes, y con el este contador sigue
## dando el valor de antes. Asi un snapshot nunca lleva el contador nuevo con la pose vieja (el
## titere mezclaria esa pose con la siguiente y cruzaria el hueco).
func get_pose_teleport_seq() -> int:
	if Engine.get_physics_frames() == _teleport_frame:
		return teleport_seq - _teleports_in_frame
	return teleport_seq


## Coordenada Y global del punto mas bajo del cuerpo (Y crece hacia abajo), contando la forma de
## colision de cada segmento en su orientacion actual.
func get_bottom_y() -> float:
	var bottom: float = -INF
	for id: int in Segment.COUNT:
		var segment: Segment = segments[id]
		var radius: float = _config.radii[id]
		var reach: float = radius
		if id != Segment.Id.HEAD:
			# Una capsula es un segmento de largo (altura - 2 radios) engordado un radio.
			var half_core: float = _config.capsule_heights[id] * 0.5 - radius
			reach += absf(cos(segment.global_rotation)) * half_core
		bottom = maxf(bottom, segment.global_position.y + reach)
	return bottom


## Fija la misma velocidad lineal en todos los cuerpos: el ragdoll se traslada rigido y las
## articulaciones no se estiran.
func set_uniform_velocity(velocity: Vector2) -> void:
	for segment: Segment in segments:
		segment.linear_velocity = velocity


## Error angular medio (rad) entre la pose actual y la objetivo.
func get_pose_error() -> float:
	return _muscles.get_mean_error(_target_pose, facing)


## Mayor exceso (rad) de una articulacion fuera de su rango permitido.
func get_max_limit_excess() -> float:
	return _limits.get_max_excess(facing)


## Velocidad angular media (rad/s, en valor absoluto) de los segmentos.
func get_mean_angular_speed() -> float:
	var total: float = 0.0
	for segment: Segment in segments:
		total += absf(segment.angular_velocity)
	return total / segments.size()


## Posicion del personaje: el centro de la cadera.
func get_center() -> Vector2:
	return segments[Segment.Id.HIP].global_position


## Centro de masas de los 11 cuerpos. No cambia porque el stickman mueva un brazo o una pierna.
func get_center_of_mass() -> Vector2:
	var weighted: Vector2 = Vector2.ZERO
	for segment: Segment in segments:
		weighted += segment.global_position * segment.mass
	return weighted / _total_mass


## Velocidad del centro de masas.
func get_velocity() -> Vector2:
	var momentum: Vector2 = Vector2.ZERO
	for segment: Segment in segments:
		momentum += segment.linear_velocity * segment.mass
	return momentum / _total_mass


## Pose que se esta DIBUJANDO: la de get_pose(), salvo mientras la vista la tiene clavada por un golpe
## (StickmanView.hold_for) o vuelve de ahi. Lo que va pegado al dibujo (el arma en la mano) se coloca
## con esta: si no, mientras la figura esta clavada el arma seguiria al cuerpo de verdad y se saldria
## de la mano (con el impulso del golpe, decenas de px).
func get_drawn_pose() -> PackedFloat32Array:
	if _view != null and _view.is_catching_up():
		var drawn: PackedFloat32Array = _view.get_drawn_pose()
		if drawn.size() == StickmanView.POSE_FLOATS:
			return drawn
	return get_pose()


## Pose actual: x, y y rotacion global de cada segmento, en orden de Segment.Id.
func get_pose() -> PackedFloat32Array:
	var pose: PackedFloat32Array = PackedFloat32Array()
	pose.resize(StickmanView.POSE_FLOATS)
	for id: int in Segment.COUNT:
		var segment: Segment = segments[id]
		pose[id * 3] = segment.global_position.x
		pose[id * 3 + 1] = segment.global_position.y
		pose[id * 3 + 2] = segment.global_rotation
	return pose


## Distancia (px) entre los dos lados de la articulacion que mas se ha separado. 0 = ragdoll intacto.
func get_max_joint_separation() -> float:
	var worst: float = 0.0
	for index: int in StickmanConfig.JOINT_COUNT:
		worst = maxf(worst, get_joint_separation(index))
	return worst


## Distancia (px) entre los dos lados de una articulacion (indice de StickmanConfig.Joint).
func get_joint_separation(index: int) -> float:
	var parent: Segment = segments[StickmanConfig.JOINT_PARENT[index]]
	var child: Segment = segments[StickmanConfig.JOINT_CHILD[index]]
	return parent.to_global(_anchors_parent[index]).distance_to(
		child.to_global(_anchors_child[index])
	)


## Velocidad lineal mas alta entre todos los segmentos.
func get_max_segment_speed() -> float:
	var fastest: float = 0.0
	for segment: Segment in segments:
		fastest = maxf(fastest, segment.linear_velocity.length())
	return fastest


## Verdadero si algun cuerpo tiene posicion, rotacion o velocidad no finita (NaN o infinito).
func has_invalid_state() -> bool:
	for segment: Segment in segments:
		var position_ok: bool = (
			segment.global_position.is_finite() and is_finite(segment.global_rotation)
		)
		var velocity_ok: bool = (
			segment.linear_velocity.is_finite() and is_finite(segment.angular_velocity)
		)
		if not (position_ok and velocity_ok):
			return true
	return false


func _store_anchors() -> void:
	var centers: PackedVector2Array = _config.get_center_offsets()
	var pivots: PackedVector2Array = _config.get_pivot_offsets()
	_anchors_parent.resize(StickmanConfig.JOINT_COUNT)
	_anchors_child.resize(StickmanConfig.JOINT_COUNT)
	for index: int in StickmanConfig.JOINT_COUNT:
		# De pie todos los cuerpos tienen rotacion 0: el ancla local es la diferencia de posiciones.
		_anchors_parent[index] = pivots[index] - centers[StickmanConfig.JOINT_PARENT[index]]
		_anchors_child[index] = pivots[index] - centers[StickmanConfig.JOINT_CHILD[index]]
