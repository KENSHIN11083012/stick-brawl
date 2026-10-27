class_name MechBoss
extends MechProp
## Guardian del trono (pieza `boss`, tema Jefes; docs/LORE.md): una TRAMPA VIVA. Ataca a todos por igual con un
## patron que se aprende y que es FUNCION PURA de la hora de la ronda, como las demas trampas: el host y cada
## cliente calculan lo mismo sin enviar nada. No tiene vida ni se le mata: los golpes fuertes, las balas y las
## explosiones le quitan aguante (MechProp, PropAuthority) y, al quedarse sin el, queda MAREADO hasta la hora de
## red que anuncia el host (PROP_STATE: aguante 0 y la hora a la que despierta); mareado no ataca y se ve con
## estrellas. Al despertar, el host lo anuncia entero otra vez (PropAuthority.host_wake_bosses).
##
## No es solido: los jugadores le pasan por delante (su golpe es su ataque, no su cuerpo).
##
## Cada guardian hereda de aqui y define su cuerpo (get_body_rect_at, lo que reciben los golpes), su ataque
## (is_attacking_at, get_attack_gap, get_attack_center_at), su aviso (get_warning_at, draw_warning) y su dibujo
## (draw_guardian). Sus numeros (aguante, mareo, ritmo, fases) vienen de su MechGuardian.
##
## Fases (sub-fase P8a, ADR-010c): segun la hora de la ronda pasa por STAGES fases, cada una mas rapida
## (STAGE_PACE) y con su color en los ojos y un aura. La fase 2 empieza con la primera vuelta que arranca a
## partir de MechGuardian.stage_ms y la 3 a partir del doble: una vuelta nunca se corta a medias. Al cambiar
## de fase destella y ruge (TrapSfx). Los avisos duran lo mismo en todas las fases: solo se acorta la espera
## entre ataques. Mientras avisa marca en rojo donde va a pegar.
##
## Ataque nuevo (sub-fase P8b, ADR-010d): desde la fase 2 las vueltas impares del patron son de un ataque
## nuevo de cada guardian (is_new_attack_at), con su aviso en rojo. En la fase 2 castiga como el de
## siempre; en la fase 3 mata al tocarlo (is_lethal_at): lo decide el host, como la lava (P7).

const STARS: int = 3
const STAR_RADIUS: float = 9.0
const STAR_ORBIT: Vector2 = Vector2(46.0, 14.0)
const COLOR_STAR: Color = Color(1.0, 0.92, 0.4)
## Fases: cuantas hay y lo que dura cada vuelta del patron en cada una (fraccion de MechGuardian.period_ms).
const STAGES: int = 3
const STAGE_PACE: Array[float] = [1.0, 0.85, 0.7]
## Color de los ojos y del aura en cada fase (en la 1 cada guardian lleva el suyo y no hay aura).
const STAGE_COLORS: Array[Color] = [
	Color(1.0, 1.0, 1.0),
	Color(1.0, 0.55, 0.15),
	Color(1.0, 0.16, 0.1),
]
## El aura de las fases 2 y 3: cuanto sobresale del cuerpo (px) y su opacidad.
const AURA_GROW: Array[float] = [12.0, 26.0]
const AURA_ALPHA: Array[float] = [0.14, 0.24]
## El destello al cambiar de fase: lo que dura (ms), lo que crece el anillo (veces el cuerpo) y su grosor.
const STAGE_FLASH_MS: int = 700
const FLASH_RING_GROWTH: float = 1.6
const FLASH_RING_WIDTH: float = 12.0
## Las marcas rojas del aviso: opacidad al empezar y al acabar el aviso, y lo rapido que laten.
const COLOR_WARN: Color = Color(1.0, 0.12, 0.08)
const WARN_ALPHA_FROM: float = 0.18
const WARN_ALPHA_TO: float = 0.5
const WARN_PULSE: float = 0.025

var spec: MechGuardian = MechGuardian.new()


func configure(params: Resource) -> void:
	var guardian: MechGuardian = params as MechGuardian
	if guardian != null:
		spec = guardian


func is_clock_driven() -> bool:
	return true


func sync_to(_elapsed_ms: int) -> void:
	queue_redraw()

# --- Fases (P8a) ---


## Lo que dura cada vuelta del patron en la fase `stage` (0, 1 o 2), en ms.
func get_stage_period(stage: int) -> int:
	return maxi(roundi(spec.period_ms * STAGE_PACE[clampi(stage, 0, STAGES - 1)]), 1)


## Hora de la ronda (ms) a la que empieza la fase `stage`: la primera vuelta que arranca a partir de
## stage * MechGuardian.stage_ms (asi ninguna vuelta se corta). La 0 empieza al empezar la ronda.
func get_stage_start(stage: int) -> int:
	var start: int = 0
	for index: int in range(1, clampi(stage, 0, STAGES - 1) + 1):
		var period: int = get_stage_period(index - 1)
		var wanted: int = index * spec.stage_ms - start
		start += maxi(ceili(float(wanted) / period), 0) * period
	return start


## Fase (0, 1 o 2) a esa hora de la ronda. Durante la cuenta atras, la 0.
func get_stage_at(elapsed_ms: int) -> int:
	for stage: int in range(STAGES - 1, 0, -1):
		if elapsed_ms >= get_stage_start(stage):
			return stage
	return 0


## Lo que dura la vuelta del patron que corre a esa hora (ms).
func get_period_at(elapsed_ms: int) -> int:
	return get_stage_period(get_stage_at(elapsed_ms))


## Fase del ataque a esa hora (ms desde que empezo la vuelta actual del patron).
func get_phase_at(elapsed_ms: int) -> int:
	var stage: int = get_stage_at(elapsed_ms)
	return posmod(elapsed_ms - get_stage_start(stage), get_stage_period(stage))


## Numero de vuelta del patron a esa hora, seguido de una fase a otra (la primera de la ronda es la 0).
func get_turn_at(elapsed_ms: int) -> int:
	var stage: int = get_stage_at(elapsed_ms)
	var turns: int = 0
	for index: int in stage:
		var span: int = get_stage_start(index + 1) - get_stage_start(index)
		turns += roundi(float(span) / get_stage_period(index))
	var since: int = elapsed_ms - get_stage_start(stage)
	return turns + floori(float(since) / get_stage_period(stage))


## Cuanto queda del destello del cambio de fase a esa hora: 1 al cambiar, 0 pasados STAGE_FLASH_MS (y en
## la fase 1).
func get_stage_flash_at(elapsed_ms: int) -> float:
	var stage: int = get_stage_at(elapsed_ms)
	if stage == 0:
		return 0.0
	var since: int = elapsed_ms - get_stage_start(stage)
	return clampf(1.0 - float(since) / STAGE_FLASH_MS, 0.0, 1.0)


## Color de los ojos a esa hora: `own` (el del guardian) en la fase 1; despues, el de la fase.
func get_eye_color(elapsed_ms: int, own: Color) -> Color:
	var stage: int = get_stage_at(elapsed_ms)
	return own if stage == 0 else STAGE_COLORS[stage]


## Rojo de las marcas del aviso segun lo que lleva el aviso (0 al empezar, 1 al pegar): mas fuerte cuanto
## mas cerca del golpe, y latiendo.
func get_warn_color(progress: float, elapsed_ms: int) -> Color:
	var alpha: float = lerpf(WARN_ALPHA_FROM, WARN_ALPHA_TO, clampf(progress, 0.0, 1.0))
	alpha *= 0.8 + 0.2 * sin(elapsed_ms * WARN_PULSE)
	return Color(COLOR_WARN, alpha)


## Verdadero si la vuelta que corre a esa hora es de su ataque nuevo (P8b): las impares, desde la
## fase 2.
func is_new_attack_at(elapsed_ms: int) -> bool:
	return get_stage_at(elapsed_ms) > 0 and posmod(get_turn_at(elapsed_ms), 2) == 1


## Su ataque nuevo mata en la fase 3 (P8b); el de siempre nunca.
func is_lethal_at(elapsed_ms: int) -> bool:
	return get_stage_at(elapsed_ms) == STAGES - 1 and is_new_attack_at(elapsed_ms)


## Verdadero si a esa hora avisa de un ataque (y no esta mareado).
func is_warning_at(elapsed_ms: int) -> bool:
	return not is_stunned_at(elapsed_ms) and get_warning_at(elapsed_ms) >= 0.0

# --- Mareo ---


## Verdadero si a esa hora de la ronda esta mareado: sin aguante y antes de la hora de red a la que despierta.
func is_stunned_at(elapsed_ms: int) -> bool:
	return get_toughness(0) <= 0 and elapsed_ms + MatchState.start_time_ms < last_change_ms


## Hora de red a la que se le pasa el mareo, o -1 si no esta mareado.
func get_wake_ms() -> int:
	return last_change_ms if get_toughness(0) <= 0 else -1

# --- Lo que le quita aguante (MechProp) ---


func get_max_toughness(_part: int) -> int:
	return clampi(spec.toughness, 1, MAX_TOUGHNESS)


func get_strike_loss(_part: int, attack: AttackData) -> int:
	if attack.damage < spec.min_strike_damage:
		return 0
	return maxi(roundi(attack.damage), 1)


func get_blast_loss(_part: int, factor: float, damage: float) -> int:
	return maxi(roundi(damage * factor * spec.blast_factor), 1)


func touches_capsule(
	_part: int,
	center: Vector2,
	direction: Vector2,
	reach: float,
	radius: float,
) -> bool:
	var half_core: float = maxf(reach * 0.5 - radius, 0.0)
	return LobbyCrate.segment_rect_distance(
		center - direction * half_core,
		center + direction * half_core,
		get_body_rect_at(get_elapsed_ms()).grow(STRIKE_MARGIN),
	) <= radius


## Una bala le da si su recorrido le cruza el cuerpo (las balas no se paran en el: no es solido).
func find_bullet_part(line: PackedVector2Array, _on_world: bool) -> int:
	var body: Rect2 = get_body_rect_at(get_elapsed_ms())
	for index: int in range(1, line.size()):
		if LobbyCrate.segment_rect_distance(line[index - 1], line[index], body) <= 0.0:
			return 0
	return NO_PART


func get_blast_gap(_part: int, center: Vector2) -> float:
	return Level.get_point_gap(center, get_body_rect_at(get_elapsed_ms()))

# --- Su ataque (Trap) ---


func is_active_at(elapsed_ms: int) -> bool:
	return not is_stunned_at(elapsed_ms) and is_attacking_at(elapsed_ms)


func get_gap_at(point: Vector2, elapsed_ms: int) -> float:
	return get_attack_gap(point, elapsed_ms)


func get_center_at(elapsed_ms: int) -> Vector2:
	return get_attack_center_at(elapsed_ms)


func get_source_point(_hip: Vector2, elapsed_ms: int) -> Vector2:
	return get_attack_center_at(elapsed_ms)


func get_reach_rect() -> Rect2:
	return zone


## Su golpe aturde como un golpe de jugador (la formula, hasta Knockback.HITSTUN_MAX), no con el tope corto
## de las trampas fijas (Trap.MAX_HITSTUN_TICKS, pensado para quien cae sobre la misma trampa una y otra
## vez): con ese tope quien sale lanzado de lado recupera el control a los 0.3 s y frena en el aire, y el
## golpe no sacaria a nadie del nivel (P8a). Un guardian no vuelve a pegar hasta su vuelta siguiente.
func get_max_hitstun_ticks() -> int:
	return 0


## Aguante, si a esa hora ataca, si esta mareado y su fase: lo que debe salir igual en todos los procesos.
func describe_at(elapsed_ms: int) -> String:
	var attacking: String = "a" if is_attacking_at(elapsed_ms) else "-"
	var stunned: String = "s" if is_stunned_at(elapsed_ms) else "-"
	return "%s,%s%s%d" % [
		super.describe_at(elapsed_ms),
		attacking,
		stunned,
		get_stage_at(elapsed_ms),
	]


func draw_trap(_rect: Rect2) -> void:
	var stunned: bool = is_stunned_at(shown_ms)
	var body: Rect2 = get_body_rect_at(shown_ms)
	body.position -= zone.get_center()
	var stage: int = get_stage_at(shown_ms)
	if stage > 0 and not stunned:
		_draw_aura(body, stage)
	var warning: float = get_warning_at(shown_ms)
	if not stunned and warning >= 0.0:
		draw_warning(shown_ms, warning)
	draw_guardian(shown_ms, stunned)
	_draw_stage_flash(body, stage, get_stage_flash_at(shown_ms))
	if not stunned:
		return
	var head: Vector2 = get_head_point(shown_ms)
	for star: int in STARS:
		var angle: float = TAU * star / STARS + shown_ms * 0.006
		var at: Vector2 = head + Vector2(cos(angle) * STAR_ORBIT.x, sin(angle) * STAR_ORBIT.y)
		_draw_star(at, STAR_RADIUS)

# --- Lo que define cada guardian ---


## Lo que reciben los golpes, las balas y las explosiones a esa hora (coordenadas del mundo). Por defecto, la
## zona entera.
func get_body_rect_at(_elapsed_ms: int) -> Rect2:
	return zone


## Donde se dibujan las estrellas del mareo (coordenadas del nodo).
func get_head_point(_elapsed_ms: int) -> Vector2:
	return Vector2(0.0, -zone.size.y * 0.5)


## Verdadero si a esa hora su ataque esta en marcha (sin contar el mareo).
func is_attacking_at(_elapsed_ms: int) -> bool:
	return false


## Distancia (px) de un punto del mundo a lo que hace dano de su ataque a esa hora; 0 si esta dentro.
func get_attack_gap(_point: Vector2, _elapsed_ms: int) -> float:
	return INF


## De donde le viene el golpe a la victima a esa hora (coordenadas del mundo).
func get_attack_center_at(_elapsed_ms: int) -> Vector2:
	return zone.get_center()


## Lo que lleva el aviso de su proximo ataque a esa hora: 0 al empezar a avisar, 1 al pegar; -1 si no avisa.
func get_warning_at(_elapsed_ms: int) -> float:
	return -1.0


## Marca en rojo donde va a pegar (coordenadas del nodo). Se llama solo mientras avisa y esta despierto,
## debajo del guardian. `progress`: lo de get_warning_at.
func draw_warning(_elapsed_ms: int, _progress: float) -> void:
	pass


## Dibuja el guardian a esa hora (coordenadas del nodo, centrado en la zona).
func draw_guardian(_elapsed_ms: int, _stunned: bool) -> void:
	pass


## El aura de las fases 2 y 3: dos capas del color de la fase alrededor del cuerpo, latiendo.
func _draw_aura(body: Rect2, stage: int) -> void:
	var pulse: float = 0.75 + 0.25 * sin(shown_ms * 0.008)
	var grow: float = AURA_GROW[stage - 1]
	var alpha: float = AURA_ALPHA[stage - 1] * pulse
	draw_rect(body.grow(grow), Color(STAGE_COLORS[stage], alpha * 0.5))
	draw_rect(body.grow(grow * 0.5), Color(STAGE_COLORS[stage], alpha))


## El destello al cambiar de fase: el cuerpo en blanco que se apaga y un anillo del color de la fase que
## crece.
func _draw_stage_flash(body: Rect2, stage: int, flash: float) -> void:
	if flash <= 0.0:
		return
	draw_rect(body, Color(1.0, 1.0, 1.0, 0.6 * flash))
	var radius: float = body.size.length() * 0.5 * lerpf(1.0, FLASH_RING_GROWTH, 1.0 - flash)
	draw_arc(
		body.get_center(),
		radius,
		0.0,
		TAU,
		40,
		Color(STAGE_COLORS[stage], flash),
		FLASH_RING_WIDTH * flash + 2.0,
	)


func _draw_star(at: Vector2, radius: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for tip: int in 10:
		var reach: float = radius if tip % 2 == 0 else radius * 0.45
		points.append(at + Vector2.from_angle(TAU * tip / 10.0 - PI * 0.5) * reach)
	draw_colored_polygon(points, COLOR_STAR)
