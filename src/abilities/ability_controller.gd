class_name AbilityController
extends RefCounted
## La habilidad de un stickman simulado en este proceso: lee el boton, lleva el cooldown local y
## ejecuta la habilidad (Ability) tick a tick. Lo crea AbilityAuthority cuando el jugador aparece y
## se lo deja al stickman (`Stickman.ability`), que lo llama una vez por tick de fisica, despues de
## leer la entrada y antes del escudo y del ataque.
##
## Lo primero es la sensacion: la habilidad se dispara EN EL TICK de la pulsacion, sin esperar a
## nadie. Despues se avisa al host (peticion ABILITY). Si el host la acepta, difunde el evento y
## todos ven el efecto; el dueno ajusta su cooldown a la hora que el host dio por buena
## (on_accepted). Si la rechaza, responde solo al dueno, que corrige su cooldown con el del host
## (on_denied). El movimiento ya hecho no se deshace (el movimiento de cada jugador es de su PC):
## lo que el host le niega a un uso que no acepta es el efecto para los demas y sus golpes.
##
## Cuando NO se dispara (y el cooldown no empieza): con las habilidades apagadas en el lobby o fuera
## de la ronda, aturdido, con el cooldown en marcha, o si la propia habilidad dice que ahora no
## puede (Ability.prepare). Una pulsacion asi no se guarda para despues.
##
## Para las habilidades es ademas su contexto: lo que dura un uso (direccion, ticks, velocidad) se
## guarda aqui, y aqui estan las herramientas comunes (mover los 11 cuerpos a la vez, el hitbox
## propio de la habilidad, proponer golpes, mirar quien hay cerca).

## La habilidad se disparo en este tick, o llego a su segundo tiempo (`use.stage`). Se emite antes
## de avisar al host: es para los efectos inmediatos en la pantalla del dueno.
signal used(use: AbilityMessage)

const BUTTON: StringName = &"ability"

var stickman: Stickman = null
var ability: Ability = null
## Lo que hace falta de fuera, puesto por AbilityAuthority (o por un test):
##   gate() -> bool                      se pueden usar habilidades ahora (opcion del lobby y fase)
##   clock() -> int                      hora de red, en ms
##   sender(AbilityMessage) -> void      envia la peticion al host
##   targets() -> Array[AbilityTarget]   los demas jugadores en juego, como los ve este proceso
##   space_probe(Rect2) -> bool          ese rectangulo del mundo esta libre de geometria solida
##   blast_rect() -> Rect2               zona de muerte del nivel
var gate: Callable = Callable()
var clock: Callable = Callable()
var sender: Callable = Callable()
var targets: Callable = Callable()
var space_probe: Callable = Callable()
var blast_rect: Callable = Callable()

## Hay un uso en marcha (la embestida avanzando, el pisoton cayendo).
var active: bool = false
## Ticks que lleva el uso en marcha (0 en el tick de la pulsacion).
var elapsed_ticks: int = 0
## Lo que se anuncio al host del uso en marcha: donde estaba la cadera y el vector de la habilidad.
var use_origin: Vector2 = Vector2.ZERO
var use_vector: Vector2 = Vector2.ZERO
## Velocidad del conjunto (px/s) justo antes de empezar el uso.
var use_velocity: Vector2 = Vector2.ZERO
## Sitio libre para lo que cada habilidad necesite recordar de un uso.
var use_speed: float = 0.0
var use_flag: bool = false
## Numero del ultimo uso de esta vida (1-65535; 0 = aun ninguno).
var use_seq: int = 0

# --- Contadores (pruebas) ---
## Pulsaciones del boton, y las que no dispararon nada: por la opcion del lobby o la fase, por el
## cooldown, y porque la habilidad no podia (prepare).
var presses: int = 0
var presses_gated: int = 0
var presses_on_cooldown: int = 0
var presses_refused: int = 0
## Usos disparados, aceptados por el host y rechazados.
var uses: int = 0
var accepted: int = 0
var denied: int = 0
## Golpes propuestos por la habilidad.
var hits_proposed: int = 0
## Mayor correccion (ms) que una respuesta del host hizo al cooldown local.
var max_rebase_ms: int = 0

var _has_used: bool = false
var _last_use_ms: int = 0
var _used_this_tick: bool = false
var _hitbox: Hitbox = null


## Crea el controlador de la habilidad `p_ability` para ese stickman.
static func create(p_stickman: Stickman, p_ability: Ability) -> AbilityController:
	var controller: AbilityController = AbilityController.new()
	controller.stickman = p_stickman
	controller.ability = p_ability
	return controller


## Un tick. `stunned`: el stickman esta aturdido. Devuelve true si en este tick la habilidad le
## impide atacar y levantar el escudo (el tick de la pulsacion, o un uso en marcha que los bloquea).
func physics_update(stunned: bool) -> bool:
	_used_this_tick = false
	if ability == null or stickman == null:
		return false
	if active:
		if stunned:
			_stop(true)
		else:
			elapsed_ticks += 1
			if not ability.tick(self):
				_stop(false)
	elif not stunned and _is_pressed():
		_try_use()
	return _used_this_tick or (active and ability.blocks_actions())


## Ms de cooldown que faltan para poder usarla otra vez (0 = lista).
func get_cooldown_left_ms() -> int:
	return AbilityLedger.get_remaining_ms(
		_has_used,
		_last_use_ms,
		ability.get_cooldown_ms(),
		_now_ms(),
	)


## Cuanto se ha recuperado el cooldown: de 0 (recien usada) a 1 (lista).
func get_cooldown_fraction() -> float:
	return AbilityLedger.get_fraction(_has_used, _last_use_ms, ability.get_cooldown_ms(), _now_ms())


## Hora de red del ultimo uso (la que cuenta para el cooldown), o -1 si no hay.
func get_last_use_ms() -> int:
	return _last_use_ms if _has_used else -1


## El host acepto el uso `seq` y dio por buena la hora `time_ms`: el cooldown local cuenta desde
## ahi, para que los dos lleven la misma cuenta.
func on_accepted(seq: int, time_ms: int) -> void:
	if seq != use_seq:
		return
	accepted += 1
	if _has_used:
		max_rebase_ms = maxi(max_rebase_ms, absi(time_ms - _last_use_ms))
	_has_used = true
	_last_use_ms = time_ms


## El host rechazo el uso `seq`. El cooldown local pasa a ser el que lleva el host: desde su ultimo
## uso aceptado (`has_last`, `last_ms`) o, si no tiene ninguno, listo.
func on_denied(seq: int, has_last: bool, last_ms: int) -> void:
	if seq != use_seq:
		return
	denied += 1
	if _has_used and has_last:
		max_rebase_ms = maxi(max_rebase_ms, absi(last_ms - _last_use_ms))
	_has_used = has_last
	_last_use_ms = last_ms

# --- Herramientas para las habilidades ---


## Hacia donde apunta el jugador (unitaria); sin apuntado, hacia donde mira.
func get_aim() -> Vector2:
	var input: PlayerInput = stickman.input
	var aim: Vector2 = input.aim if input != null else Vector2.ZERO
	if aim.is_finite() and aim.length_squared() > 0.0001:
		return aim.normalized()
	return Vector2(float(stickman.facing), 0.0)


## Suma el mismo cambio de velocidad a los 11 cuerpos: el conjunto cambia de velocidad y cada hueso
## conserva su movimiento respecto a los demas (las articulaciones no se estiran).
func shift_velocity(change: Vector2) -> void:
	for segment: Segment in stickman.segments:
		segment.linear_velocity += change


## Deja la velocidad horizontal del conjunto en `speed_x` (px/s), sin tocar la vertical.
func set_horizontal_speed(speed_x: float) -> void:
	shift_velocity(Vector2(speed_x - stickman.get_velocity().x, 0.0))


## Deja la velocidad vertical del conjunto en `speed_y` (px/s, positiva = hacia abajo).
func set_vertical_speed(speed_y: float) -> void:
	shift_velocity(Vector2(0.0, speed_y - stickman.get_velocity().y))


## Que el conjunto no suba mas deprisa que `speed_y` (px/s; negativa = hacia arriba): si sube mas,
## se le quita lo que sobra. Si ya va mas despacio o baja, no cambia nada.
func limit_rise_speed(speed_y: float) -> void:
	var current: float = stickman.get_velocity().y
	if current < speed_y:
		shift_velocity(Vector2(0.0, speed_y - current))


## Gravedad del mundo (px/s^2).
static func get_gravity() -> float:
	var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
	return gravity


## Prepara el hitbox de la habilidad para un golpe nuevo (como Hitbox.arm): nadie golpeado aun y un
## numero de ataque nuevo, de la misma cuenta que los punetazos del stickman.
func arm_hitbox(attack: AttackData) -> void:
	if _hitbox == null:
		_hitbox = Hitbox.create(stickman.player_id)
		_hitbox.name = "AbilityHitbox"
		stickman.add_child(_hitbox)
		_hitbox.victim_hit.connect(_on_victim_hit)
	_hitbox.arm(attack, next_attack_seq())


func place_hitbox(origin: Vector2, facing: int, aim: Vector2) -> void:
	if _hitbox != null:
		_hitbox.place(origin, facing, aim)


func set_hitbox_active(enabled: bool) -> void:
	if _hitbox != null:
		_hitbox.set_active(enabled)


func get_hitbox() -> Hitbox:
	return _hitbox


## Siguiente numero de ataque del stickman. Los golpes de las habilidades comparten la cuenta con
## los punetazos: el host exige que los numeros de un atacante vayan siempre hacia delante.
func next_attack_seq() -> int:
	var attack: AttackController = stickman.get_attack_controller()
	attack.attack_seq = attack.attack_seq % AttackController.SEQ_MAX + 1
	return attack.attack_seq


## Propone un golpe de la habilidad a un jugador (para las que no golpean con un hitbox sino por
## geometria: la onda del pisoton, el cono). Va por la cadena de siempre: decide el host.
func propose_hit(
	target: AbilityTarget,
	attack: AttackData,
	attack_seq: int,
	hit_position: Vector2,
	facing: int,
) -> void:
	var proposal: HitProposal = HitProposal.new()
	proposal.attacker_id = stickman.player_id
	proposal.attacker_life = stickman.life_id
	proposal.victim_id = target.player_id
	proposal.victim_life = target.life_id
	proposal.attack_id = attack.id
	proposal.attack_seq = attack_seq
	proposal.hit_position = hit_position
	proposal.facing = -1 if facing < 0 else 1
	hits_proposed += 1
	stickman.hit_proposed.emit(proposal)


## Los demas jugadores en juego (nunca el propio), como los ve este proceso.
func get_targets() -> Array[AbilityTarget]:
	var others: Array[AbilityTarget] = []
	if not targets.is_valid():
		return others
	var listed: Array[AbilityTarget] = targets.call()
	for target: AbilityTarget in listed:
		if target.player_id != stickman.player_id:
			others.append(target)
	return others


## Verdadero si ese rectangulo del mundo no toca geometria solida. Sin sonda, todo esta libre.
func is_space_free(rect: Rect2) -> bool:
	if not space_probe.is_valid():
		return true
	var free: bool = space_probe.call(rect)
	return free


## Zona de muerte del nivel, o un rectangulo sin area si no se sabe.
func get_blast_rect() -> Rect2:
	if not blast_rect.is_valid():
		return Rect2()
	var rect: Rect2 = blast_rect.call()
	return rect


## Anuncia al host el segundo tiempo del uso en marcha (el aterrizaje del pisoton).
func send_impact(origin: Vector2, vector: Vector2 = Vector2.ZERO) -> void:
	_send(Ability.Stage.IMPACT, origin, vector, _now_ms())

# --- Interno ---


func _is_pressed() -> bool:
	return stickman.input != null and stickman.input.just_pressed(BUTTON)


func _try_use() -> void:
	presses += 1
	if not _is_gate_open():
		presses_gated += 1
		return
	var now_ms: int = _now_ms()
	var cooldown_ms: int = ability.get_cooldown_ms()
	if AbilityLedger.get_remaining_ms(_has_used, _last_use_ms, cooldown_ms, now_ms) > 0:
		presses_on_cooldown += 1
		return
	use_origin = stickman.get_center()
	use_vector = get_aim()
	use_velocity = stickman.get_velocity()
	use_speed = 0.0
	use_flag = false
	if not ability.prepare(self):
		presses_refused += 1
		return
	_has_used = true
	_last_use_ms = now_ms
	use_seq = use_seq % AbilityMessage.MAX_SEQ + 1
	uses += 1
	active = true
	elapsed_ticks = 0
	_used_this_tick = true
	ability.start(self)
	if not ability.tick(self):
		_stop(false)
	_send(Ability.Stage.START, use_origin, use_vector, now_ms)


func _is_gate_open() -> bool:
	if not gate.is_valid():
		return true
	var open: bool = gate.call()
	return open


func _stop(interrupted: bool) -> void:
	if not active:
		return
	active = false
	ability.finish(self, interrupted)


func _send(stage: int, origin: Vector2, vector: Vector2, time_ms: int) -> void:
	var message: AbilityMessage = AbilityMessage.new()
	message.valid = true
	message.player_id = stickman.player_id
	message.life_id = stickman.life_id
	message.ability_id = ability.id
	message.stage = stage
	message.use_seq = use_seq
	message.time_ms = time_ms
	message.origin = origin
	message.vector = vector
	# El efecto inmediato se apunta antes de pedir: en el host la respuesta llega dentro de la llamada.
	used.emit(message)
	if sender.is_valid():
		sender.call(message)


func _now_ms() -> int:
	if clock.is_valid():
		var now: int = clock.call()
		return now
	@warning_ignore("integer_division")
	return Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second


## El hitbox de la habilidad toco a otro jugador: propuesta de golpe, como las de un punetazo.
func _on_victim_hit(hurtbox: Hurtbox) -> void:
	var proposal: HitProposal = HitProposal.new()
	proposal.attacker_id = stickman.player_id
	proposal.attacker_life = stickman.life_id
	proposal.victim_id = hurtbox.player_id
	proposal.victim_life = hurtbox.life_id
	proposal.attack_id = _hitbox.attack_id
	proposal.attack_seq = _hitbox.attack_seq
	proposal.hit_position = _hitbox.get_contact_point(hurtbox.global_position)
	proposal.facing = _hitbox.facing
	hits_proposed += 1
	stickman.hit_proposed.emit(proposal)
