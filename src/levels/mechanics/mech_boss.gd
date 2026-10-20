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
## (is_attacking_at, get_attack_gap, get_attack_center_at) y su dibujo (draw_guardian). Sus numeros (aguante,
## mareo, ritmo) vienen de su MechGuardian.

const STARS: int = 3
const STAR_RADIUS: float = 9.0
const STAR_ORBIT: Vector2 = Vector2(46.0, 14.0)
const COLOR_STAR: Color = Color(1.0, 0.92, 0.4)

var spec: MechGuardian = MechGuardian.new()


func configure(params: Resource) -> void:
	var guardian: MechGuardian = params as MechGuardian
	if guardian != null:
		spec = guardian


func is_clock_driven() -> bool:
	return true


func sync_to(_elapsed_ms: int) -> void:
	queue_redraw()


## Fase del ataque a esa hora (ms desde que empezo la vuelta actual del patron).
func get_phase_at(elapsed_ms: int) -> int:
	return posmod(elapsed_ms, maxi(spec.period_ms, 1))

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


## Aguante, y si a esa hora ataca y si esta mareado: lo que debe salir igual en todos los procesos.
func describe_at(elapsed_ms: int) -> String:
	var attacking: String = "a" if is_attacking_at(elapsed_ms) else "-"
	var stunned: String = "s" if is_stunned_at(elapsed_ms) else "-"
	return "%s,%s%s" % [super.describe_at(elapsed_ms), attacking, stunned]


func draw_trap(_rect: Rect2) -> void:
	var stunned: bool = is_stunned_at(shown_ms)
	draw_guardian(shown_ms, stunned)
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


## Dibuja el guardian a esa hora (coordenadas del nodo, centrado en la zona).
func draw_guardian(_elapsed_ms: int, _stunned: bool) -> void:
	pass


func _draw_star(at: Vector2, radius: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for tip: int in 10:
		var reach: float = radius if tip % 2 == 0 else radius * 0.45
		points.append(at + Vector2.from_angle(TAU * tip / 10.0 - PI * 0.5) * reach)
	draw_colored_polygon(points, COLOR_STAR)
